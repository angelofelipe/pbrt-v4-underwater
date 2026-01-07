#!/bin/bash

# ======================================================================
# Robust Parallel .exr to .png Converter
# ----------------------------------------------------------------------
# This script converts .exr images to .png using all CPU cores.
# It uses a job queue to manage background processes safely, avoiding
# the issues of the previous script.
# ======================================================================

# --- Argument Parsing and Validation ---
if [ "$#" -ne 3 ]; then
  echo "Error: Invalid number of arguments."
  echo "Usage: $0 <path_to_imgtool> <source_dir> <output_dir>"
  exit 1
fi

IMGTOOL_PATH="$1"
SOURCE_DIR="$2"
OUTPUT_DIR="$3"

# Check if imgtool executable exists
if [ ! -x "$IMGTOOL_PATH" ]; then
  echo "Error: imgtool executable not found or is not executable at '$IMGTOOL_PATH'."
  exit 1
fi

# Check if the source directory exists
if [ ! -d "$SOURCE_DIR" ]; then
  echo "Error: Source directory not found at '$SOURCE_DIR'."
  exit 1
fi

# Check for .exr files
if ! find "$SOURCE_DIR" -type f -iname "*.exr" | read -r; then
  echo "Error: No .exr files found in '$SOURCE_DIR' or its subdirectories."
  exit 1
fi

echo "All validation checks passed. Starting conversion..."
echo "Imgtool path: $IMGTOOL_PATH"
echo "Source path:  $SOURCE_DIR"
echo "Output path:  $OUTPUT_DIR"
echo "----------------------------------------"

# Create the output directory if it doesn't exist
mkdir -p "$OUTPUT_DIR"

# Determine the number of CPU cores for parallelism
NUM_CORES=$(nproc) # Use 'sysctl -n hw.ncpu' for macOS
echo "Using $NUM_CORES CPU cores for parallel conversion."

# Use a job queue to manage background processes
job_queue=()

convert_image_task() {
  # This function performs the conversion for a single file.
  local exr_path="$1"

  local relative_path="${exr_path#$SOURCE_DIR/}"
  local sub_dir=$(dirname "$relative_path")
  mkdir -p "$OUTPUT_DIR/$sub_dir"

  local filename=$(basename -- "$exr_path" .exr)
  local png_path="$OUTPUT_DIR/$sub_dir/$filename.png"

  if [ -f "$png_path" ]; then
    echo "Skipping: $png_path already exists."
    return 0
  fi

  echo "Converting $exr_path to $png_path..."
  if "$IMGTOOL_PATH" convert --tonemap "$exr_path" --outfile "$png_path"; then
    echo "Successfully converted $filename."
  else
    echo "Error converting $filename."
  fi
}

# Find all .exr files and process them
find "$SOURCE_DIR" -type f -iname "*.exr" -print0 | while IFS= read -r -d $'\0' exr_file; do
  # Add the file to the job queue
  job_queue+=("$exr_file")

  # If the queue is full, run the tasks in the background
  if [ "${#job_queue[@]}" -ge "$NUM_CORES" ]; then
    for file_to_process in "${job_queue[@]}"; do
      convert_image_task "$file_to_process" &
    done
    job_queue=() # Reset the queue
    wait         # Wait for all current jobs to finish
  fi
done

# Process any remaining files in the queue
for file_to_process in "${job_queue[@]}"; do
  convert_image_task "$file_to_process" &
done
wait # Wait for the last batch of jobs to finish

echo "----------------------------------------"
echo "Conversion script finished."
