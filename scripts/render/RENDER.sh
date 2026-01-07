#!/bin/bash

# --- Configuration Variables ---

# 1. Path to the PBRT executable
PBRT_EXECUTABLE=""

# 2. Samples Per Pixel (Use "true" or "false" to include --spp)
# If true, it uses SPP_VALUE and adds "--spp <SPP_VALUE>" to the command.
# If false, it expects 'pixelsamples' to be defined in the .pbrt file.
#USE_SPP="true"
USE_SPP="false"
SPP_VALUE="256"

# 3. GPU Flag (Use "true" or "false")
# If true, it adds "--gpu"
#USE_GPU="true"
USE_GPU="false"

# 4. Display Server Flag (Use "true" or "false")
# If true, it adds "--display-server localhost:14158"
USE_DISPLAY_SERVER="true"
DISPLAY_SERVER_ADDRESS="localhost:14158"

# 5. Path to the .pbrt scene file (Input file)
# path/to/scene.pbrt
PBRT_SCENE_PATH="../../scenes/pocillopora-coral/scene.pbrt"

# 6. Path to the output directory (The script will handle the filename)
OUTPUT_DIR="./"

# 7. Output file extension (usually .exr for PBRT)
OUTPUT_EXT="exr"

# ----------------------------------------------------------------------
# --- Shared Utility Regex for Numbers ---
#
# REGEX_FLOAT_OR_INT: [+-]?[0-9]*\.?[0-9]+
# Matches: 50, -20, 3.123, +.5, -1.0
# We define a pattern for a single coordinate: one or more spaces, followed by the number pattern.
# ----------------------------------------------------------------------
COORD_PATTERN="[[:space:]]+[+-]?[0-9]*\.?[0-9]+"

# ----------------------------------------------------------------------
# --- Determine Camera LookAt Parameters for Filename ---
# ----------------------------------------------------------------------

#CAMERA_FOR_FILENAME="E_UNKNOWN-L_UNKNOWN" # Default fallback string
CAMERA_FOR_FILENAME="E_-L_" # Default fallback string

# LookAt line structure: LookAt Ex Ey Ez Lx Ly Lz Ux Uy Uz
# We only care about the first 6 coordinates (Eye and LookAt)
# We need 6 consecutive matches of COORD_PATTERN
LOOKAT_REGEX="LookAt(${COORD_PATTERN}){6}"

# Find the active LookAt line
LOOKAT_LINE=$(grep -v '^\s*#' "${PBRT_SCENE_PATH}" |
  grep -E "${LOOKAT_REGEX}" |
  head -n 1)

if [ -n "${LOOKAT_LINE}" ]; then
  echo "Parsing LookAt Line: ${LOOKAT_LINE}"

  # Extract the 6 coordinates (Eye X, Y, Z and Look X, Y, Z)
  # The regex finds LookAt followed by 6 coordinates. It uses sed to extract these 6 groups.
  # Group 1 (E_X), Group 2 (E_Y), Group 3 (E_Z), Group 4 (L_X), Group 5 (L_Y), Group 6 (L_Z)

  # Define the pattern to capture the 6 coordinates (C1 to C6)
  CAPTURE_REGEX="LookAt[[:space:]]+([+-]?[0-9]*\.?[0-9]+)[[:space:]]+([+-]?[0-9]*\.?[0-9]+)[[:space:]]+([+-]?[0-9]*\.?[0-9]+)[[:space:]]+([+-]?[0-9]*\.?[0-9]+)[[:space:]]+([+-]?[0-9]*\.?[0-9]+)[[:space:]]+([+-]?[0-9]*\.?[0-9]+)"

  # Use sed to capture and format the 6 numbers using backreferences \1 through \6
  CAMERA_FOR_FILENAME=$(echo "${LOOKAT_LINE}" | sed -E "s/${CAPTURE_REGEX}.*/E_\1_\2_\3-L_\4_\5_\6/")

  echo "Camera Parsed: ${CAMERA_FOR_FILENAME}"
else
  echo "WARNING: Active 'LookAt' line not found in scene file. Using fallback name." >&2
fi

# ----------------------------------------------------------------------
# --- Determine the SPP Value for Filename (Final Logic) ---
# ----------------------------------------------------------------------

SPP_FOR_FILENAME=""
DEFAULT_SPP_VALUE="16"

if [ "${USE_SPP}" = "true" ]; then
  # Case 1: SPP is set via command line (--spp)
  SPP_FOR_FILENAME="${SPP_VALUE}"
  echo "SPP Source: Command line (--spp ${SPP_VALUE})"
else
  # Case 2: SPP is read from the .pbrt file (pixelsamples)

  # Robustly finds the first active 'pixelsamples' value, ignoring commented lines.
  SCENE_SPP=$(grep -v '^\s*#' "${PBRT_SCENE_PATH}" |
    grep -E '.*"integer pixelsamples"\s*\[\s*[0-9]+\s*\]' |
    head -n 1 |
    sed -E 's/.*\[\s*([0-9]+)\s*\].*/\1/')

  if [[ "$SCENE_SPP" =~ ^[0-9]+$ ]]; then
    SPP_FOR_FILENAME="${SCENE_SPP}"
  else
    SPP_FOR_FILENAME="DEFAULT-${DEFAULT_SPP_VALUE}"
    echo "WARNING: 'pixelsamples' not found or is commented out. Using PBRT default (16). Filename tag: ${SPP_FOR_FILENAME}" >&2
  fi
fi

# ----------------------------------------------------------------------
# --- Dynamic Filename Generation ---
# ----------------------------------------------------------------------

# Extract the basename of the .pbrt scene file (e.g., "dambreak0")
SCENE_BASENAME=$(basename "${PBRT_SCENE_PATH}" .pbrt)

# Define the pattern to search for existing files
# Search needs to be generalized to ignore the camera parameters
SEARCH_PATTERN="${OUTPUT_DIR}/${SCENE_BASENAME}-[0-9][0-9]-spp-*${OUTPUT_EXT}"

# Find the highest number used so far
LAST_NUMBER=0
for file in ${SEARCH_PATTERN}; do
  if [ -e "${file}" ]; then
    # Extract the number (e.g., dambreak0-01-spp-64-E...L...exr -> 01)
    # Regex extracts digits after the last hyphen and before the next "-spp"
    current_num=$(echo "${file}" | sed -E 's/.*-([0-9]+)-spp-.*/\1/')
    if [[ "$current_num" =~ ^[0-9]+$ ]]; then
      if ((10#$current_num > LAST_NUMBER)); then
        LAST_NUMBER=$((10#$current_num))
      fi
    fi
  fi
done

# Calculate the next number (successor)
NEXT_NUMBER=$((LAST_NUMBER + 1))

# Format the next number with two digits (e.g., 00, 01, 10, etc.)
FORMATTED_NUMBER=$(printf "%02d" ${NEXT_NUMBER})

# Construct the final output filename with the NEW FORMAT:
# <basename>-<successor>-spp-<spp>-<CAMERA_FOR_FILENAME>.<ext>
OUTPUT_FILENAME="${SCENE_BASENAME}-${FORMATTED_NUMBER}-spp-${SPP_FOR_FILENAME}-${CAMERA_FOR_FILENAME}.${OUTPUT_EXT}"
FINAL_OUTFILE_PATH="${OUTPUT_DIR}/${OUTPUT_FILENAME}"

echo "Scene Base Name: ${SCENE_BASENAME}"
echo "Next File Number: ${FORMATTED_NUMBER}"
echo "Final SPP for Name: ${SPP_FOR_FILENAME}"
echo "Final Output Path: ${FINAL_OUTFILE_PATH}"

# ----------------------------------------------------------------------
# --- Constructing the Command ---
# ----------------------------------------------------------------------

# Start with the executable
PBRT_COMMAND="${PBRT_EXECUTABLE}"

# Add optional GPU argument
if [ "${USE_GPU}" = "true" ]; then
  PBRT_COMMAND="${PBRT_COMMAND} --gpu"
fi

# Add optional SPP argument
if [ "${USE_SPP}" = "true" ]; then
  PBRT_COMMAND="${PBRT_COMMAND} --spp ${SPP_VALUE}"
fi

# Add optional Display Server argument
if [ "${USE_DISPLAY_SERVER}" = "true" ]; then
  PBRT_COMMAND="${PBRT_COMMAND} --display-server ${DISPLAY_SERVER_ADDRESS}"
fi

# Add the input .pbrt scene path
PBRT_COMMAND="${PBRT_COMMAND} ${PBRT_SCENE_PATH}"

# Add the output file argument
PBRT_COMMAND="${PBRT_COMMAND} --outfile ${FINAL_OUTFILE_PATH}"

# ----------------------------------------------------------------------
# --- Execution ---
# ----------------------------------------------------------------------

echo ""
echo "Executing Command:"
echo "${PBRT_COMMAND}"
echo ""

# Execute the final command
eval ${PBRT_COMMAND}

# Check the exit status of pbrt
if [ $? -eq 0 ]; then
  echo "✅ Rendering completed successfully. Output saved to: ${FINAL_OUTFILE_PATH}"
else
  echo "❌ Rendering failed. Check PBRT output for errors."
fi
