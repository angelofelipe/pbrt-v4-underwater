#!/usr/bin/env python3

import os
import subprocess
import argparse
import sys
import multiprocessing

def convert_single_image(args):
    """
    Converts a single .exr image to .png.
    This function is designed to be run by a worker process in the pool.
    """
    imgtool_path, exr_path, source_dir, output_dir = args

    # Determine the relative path to maintain the directory structure
    relative_path = os.path.relpath(os.path.dirname(exr_path), source_dir)
    output_sub_dir = os.path.join(output_dir, relative_path)
    
    # Create the corresponding subdirectory in the output path if it doesn't exist
    if not os.path.exists(output_sub_dir):
        os.makedirs(output_sub_dir, exist_ok=True)
    
    # Define the output file name
    file_name = os.path.basename(exr_path)
    file_name_without_ext = os.path.splitext(file_name)[0]
    png_path = os.path.join(output_sub_dir, f"{file_name_without_ext}.png")
    
    # Check if the PNG file already exists to prevent overwriting
    if os.path.exists(png_path):
        print(f"Skipping: {png_path} already exists.")
        return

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
        
        # subprocess.run is thread-safe and is the recommended way to run external commands.
        subprocess.run(command, check=True, capture_output=True, text=True)
        print(f"Successfully converted {file_name}.")
        
    except subprocess.CalledProcessError as e:
        print(f"Error converting {file_name}: {e}")
        print(f"Stdout: {e.stdout}")
        print(f"Stderr: {e.stderr}")
    except FileNotFoundError:
        print(f"Error: imgtool not found at {imgtool_path}. Please check the path.")
        return # Do not exit the entire program, just this worker.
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
    if not os.path.isfile(imgtool_path) or not os.access(imgtool_path, os.X_OK):
        print(f"Error: imgtool executable not found or is not executable at {imgtool_path}.")
        sys.exit(1)

    if not os.path.isdir(source_dir):
        print(f"Error: Source directory not found at {source_dir}.")
        sys.exit(1)

    # Gather a list of all .exr files and their arguments
    tasks = []
    has_exr = False
    for root, _, files in os.walk(source_dir):
        for file in files:
            if file.lower().endswith('.exr'):
                has_exr = True
                exr_path = os.path.join(root, file)
                tasks.append((imgtool_path, exr_path, source_dir, output_dir))
    
    if not has_exr:
        print(f"Error: No .exr files found in the source directory or its subdirectories: {source_dir}.")
        sys.exit(1)
        
    print(f"All validation checks passed. Found {len(tasks)} images to convert.")
    print("Starting conversion using all available CPU cores...")
    
    # Use a multiprocessing Pool to distribute the tasks
    # The number of processes will match the number of CPU cores
    with multiprocessing.Pool(multiprocessing.cpu_count()) as pool:
        pool.map(convert_single_image, tasks)
        
    print("----------------------------------------")
    print("Conversion script finished.")

if __name__ == "__main__":
    main()

