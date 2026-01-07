#!/bin/bash

# ======================================================================
# Shell Script to Convert .exr to .png Recursively
# ----------------------------------------------------------------------
# This script finds all .exr files in a source directory, converts them
# to .png using the specified imgtool, and places them in a corresponding
# output directory structure. This version includes a fix for path
# concatenation errors.
# ======================================================================

# --- Argument Parsing and Validation ---
#
# Check if the correct number of arguments are provided.
if [ "$#" -ne 3 ]; then
  echo "Error: Invalid number of arguments."
  echo "Usage: $0 <path_to_imgtool> <source_dir> <output_dir>"
  exit 1
fi

# Assign arguments to descriptive variables.
IMGTOOL_PATH="$1"
SOURCE_DIR="$2"
OUTPUT_DIR="$3"

# 1. Check if imgtool executable exists and is executable.
if [ ! -x "$IMGTOOL_PATH" ]; then
  echo "Error: imgtool executable not found or is not executable at '$IMGTOOL_PATH'."
  exit 1
fi

# 2. Check if the source directory exists.
if [ ! -d "$SOURCE_DIR" ]; then
  echo "Error: Source directory not found at '$SOURCE_DIR'."
  exit 1
fi

# 3. Check for .exr files in the source directory.
if ! find "$SOURCE_DIR" -type f -iname "*.exr" | read -r; then
  echo "Error: No .exr files found in '$SOURCE_DIR' or its subdirectories."
  exit 1
fi

echo "All validation checks passed. Starting conversion..."
echo "Imgtool path: $IMGTOOL_PATH"
echo "Source path:  $SOURCE_DIR"
echo "Output path:  $OUTPUT_DIR"
echo "----------------------------------------"

# --- Main Conversion Logic ---
# Use 'find' to locate all .exr files and loop through them.
find "$SOURCE_DIR" -type f -iname "*.exr" | while read -r EXR_PATH; do
  # This is the corrected line.
  # It removes the source directory prefix from the full path.
  # The double-quotes are crucial for paths with spaces.
  RELATIVE_PATH="${EXR_PATH#$SOURCE_DIR/}"

  # Get the directory of the relative path.
  SUB_DIR=$(dirname "$RELATIVE_PATH")

  # Create the output directory, including any necessary parent directories.
  mkdir -p "$OUTPUT_DIR/$SUB_DIR"

  # Get the file's base name without the .exr extension.
  FILENAME=$(basename -- "$EXR_PATH" .exr)

  # Construct the full path for the output .png file.
  PNG_PATH="$OUTPUT_DIR/$SUB_DIR/$FILENAME.png"

  # Check if the output file already exists to prevent overwriting.
  if [ -f "$PNG_PATH" ]; then
    echo "Skipping: $PNG_PATH already exists."
    continue
  fi

  echo "Converting $EXR_PATH to $PNG_PATH..."

  # Execute the imgtool command.
  if "$IMGTOOL_PATH" convert --tonemap "$EXR_PATH" --outfile "$PNG_PATH"; then
    echo "Successfully converted $FILENAME."
  else
    echo "Error converting $FILENAME. Please check the imgtool output for details."
  fi
done

echo "----------------------------------------"
echo "Conversion script finished."
