#!/usr/bin/env python3

import os
import subprocess
import argparse
import sys

def convert_images(imgtool_path, source_dir, output_dir):
    """
    Converts .exr images to .png, mirroring the source directory structure.
    """
    if not os.path.exists(output_dir):
        print(f"Creating output directory: {output_dir}")
        os.makedirs(output_dir)

    for root, _, files in os.walk(source_dir):
        for file in files:
            if file.lower().endswith('.exr'):
                exr_path = os.path.join(root, file)
                
                # Determine the relative path to maintain directory structure
                relative_path = os.path.relpath(root, source_dir)
                output_sub_dir = os.path.join(output_dir, relative_path)
                
                # Create corresponding subdirectory in the output path if it doesn't exist
                if not os.path.exists(output_sub_dir):
                    os.makedirs(output_sub_dir)
                
                # Define the output file name
                file_name_without_ext = os.path.splitext(file)[0]
                png_path = os.path.join(output_sub_dir, f"{file_name_without_ext}.png")
                
                # Check if the PNG file already exists to prevent overwriting
                if os.path.exists(png_path):
                    print(f"Skipping: {png_path} already exists.")
                    continue

                print(f"Converting {exr_path} to {png_path}")
                
                try:
                    # Execute the imgtool command
                    command = [
                        imgtool_path,
                        'convert',
                        '--tonemap',
                        exr_path,
                        '--outfile',
                        png_path
                    ]
                    
                    subprocess.run(command, check=True, capture_output=True, text=True)
                    print(f"Successfully converted {file}.")
                    
                except subprocess.CalledProcessError as e:
                    print(f"Error converting {file}: {e}")
                    print(f"Stdout: {e.stdout}")
                    print(f"Stderr: {e.stderr}")
                except FileNotFoundError:
                    print(f"Error: imgtool not found at {imgtool_path}. Please check the path.")
                    sys.exit(1)
                except Exception as e:
                    print(f"An unexpected error occurred: {e}")

def main():
    """
    Main function to parse arguments and run the conversion.
    """
    parser = argparse.ArgumentParser(description="Convert .exr images to .png using imgtool from pbrt-v4.")
    parser.add_argument("imgtool_path", help="Path to the imgtool executable.")
    parser.add_argument("source_dir", help="Path to the source directory containing .exr files.")
    parser.add_argument("output_dir", help="Path to the output directory for .png files.")

    args = parser.parse_args()
    
    imgtool_path = args.imgtool_path
    source_dir = args.source_dir
    output_dir = args.output_dir
    
    # Validation checks
    
    # 1. Check if imgtool executable exists
    if not os.path.isfile(imgtool_path) or not os.access(imgtool_path, os.X_OK):
        print(f"Error: imgtool executable not found or is not executable at {imgtool_path}.")
        sys.exit(1)

    # 2. Check if source directory exists and contains .exr files
    if not os.path.isdir(source_dir):
        print(f"Error: Source directory not found at {source_dir}.")
        sys.exit(1)

    has_exr = False
    for root, _, files in os.walk(source_dir):
        if any(f.lower().endswith('.exr') for f in files):
            has_exr = True
            break
    
    if not has_exr:
        print(f"Error: No .exr files found in the source directory or its subdirectories: {source_dir}.")
        sys.exit(1)

    # 3. Check if output directory exists. If not, it will be created in the conversion function.

    # If all checks pass, start the conversion
    print("All validation checks passed. Starting conversion...")
    convert_images(imgtool_path, source_dir, output_dir)
    print("Conversion script finished.")

if __name__ == "__main__":
    main()
