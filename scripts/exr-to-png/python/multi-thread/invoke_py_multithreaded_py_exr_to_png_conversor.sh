#!/bin/bash

# ======================================================================
# Shell Script to Run the Image Conversion Python Script
# ----------------------------------------------------------------------
# This script defines variables for the necessary paths and then executes
# the Python conversion script with those arguments.
#
# To use:
# 1. Update the variable values below with your actual paths.
# 2. Save the file.
# 3. Make the script executable: chmod +x multithreaded_exr_to_png_conversor.py
# 4. Run the script from your terminal: ./multithreaded_exr_to_png_conversor.py
# ======================================================================

# --- Variables ---
#
# IMPORTANT: Replace the placeholder paths below with your actual file paths.

# Path to the Python script you want to run.
# Example: python_script="/home/user/my_scripts/convert_pbrt_images.py"
# PYTHON_SCRIPT="/path/to/your/convert_pbrt_images.py"
PYTHON_SCRIPT="./multithreaded_exr_to_png_conversor.py"

# Path to the imgtool executable.
# Example: imgtool_path="/usr/local/pbrt/bin/imgtool"
# IMGTOOL_PATH="/path/to/your/imgtool"
IMGTOOL_PATH=""

# Path to the directory containing the .exr images.
# Example: source_dir="/home/user/projects/renders/exrs"
# SOURCE_DIR="/path/to/your/source/directory"
SOURCE_DIR=""

# Path to the directory where the .png files will be saved.
# Example: output_dir="/home/user/projects/renders/pngs"
# OUTPUT_DIR="/path/to/your/output/directory"
OUTPUT_DIR=""
# --- Script Execution ---
#
# This command runs the Python script with the variables defined above.

echo "Starting image conversion..."
echo "Python script: $PYTHON_SCRIPT"
echo "Imgtool path:  $IMGTOOL_PATH"
echo "Source path:   $SOURCE_DIR"
echo "Output path:   $OUTPUT_DIR"
echo "----------------------------------------"

# Use 'python3' to ensure compatibility.
python3 "$PYTHON_SCRIPT" "$IMGTOOL_PATH" "$SOURCE_DIR" "$OUTPUT_DIR"

echo "----------------------------------------"
echo "Script finished."
