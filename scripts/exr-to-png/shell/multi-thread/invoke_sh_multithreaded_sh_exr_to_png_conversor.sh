#!/bin/bash

# ======================================================================
# Shell Script to Run the EXR to PNG Conversion Script
# ----------------------------------------------------------------------
# This script defines variables for the necessary paths and then executes
# the main conversion script with those arguments.
#
# To use:
# 1. Update the variable values below with your actual paths.
# 2. Save the file.
# 3. Make the script executable: chmod +x run_exr_converter.sh
# 4. Run the script from your terminal: ./run_exr_converter.sh
# ======================================================================

# --- Variables ---
#
# IMPORTANT: Replace the placeholder paths below with your actual file paths.

# Path to the main conversion script (the shell script we just finished editing).
# Example: CONVERTER_SCRIPT="/home/user/my_scripts/exr_to_png_converter.sh"
# CONVERTER_SCRIPT="/path/to/your/exr_to_png_converter.sh"
CONVERTER_SCRIPT="./multithreaded_exr_to_png_conversor.sh"

# Path to the imgtool executable.
# Example: IMGTOOL_PATH="/usr/local/pbrt/bin/imgtool"
# IMGTOOL_PATH="/path/to/your/imgtool"
IMGTOOL_PATH=""

# Path to the directory containing the .exr images.
# Example: SOURCE_DIR="/home/user/projects/renders/exrs"
# SOURCE_DIR="/path/to/your/source/directory"
SOURCE_DIR=""

# Path to the directory where the .png files will be saved.
# Example: OUTPUT_DIR="/home/user/projects/renders/pngs"
# OUTPUT_DIR="/path/to/your/output/directory"
OUTPUT_DIR=""

# --- Script Execution ---
#
# This command runs the main conversion script with the variables defined above.
# The arguments are passed to the script in the correct order.

echo "Starting image conversion..."
echo "Conversion script: $CONVERTER_SCRIPT"
echo "Imgtool path:      $IMGTOOL_PATH"
echo "Source path:       $SOURCE_DIR"
echo "Output path:       $OUTPUT_DIR"
echo "----------------------------------------"

# Execute the main conversion script with the arguments.
"$CONVERTER_SCRIPT" "$IMGTOOL_PATH" "$SOURCE_DIR" "$OUTPUT_DIR"

echo "----------------------------------------"
echo "Script finished."
