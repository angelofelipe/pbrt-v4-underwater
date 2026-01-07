import os
import sys
import csv
import argparse
import subprocess
import shutil
import time

# =============================================================================
# GLOBAL CONFIGURATION
# =============================================================================

PBRT_BIN = "path/to/pbrt"
SCENE_FILE = "path/to/scene.pbrt"
CSV_FILE = "../../assets/data_sets/measured_IOPs/jerlov-water-types-coefficients-CSV.csv"
OUTPUT_DIR = ""

# Maximum number of parallel PBRT processes
MAX_PARALLEL_JOBS = 1

# =============================================================================

def load_jerlov_data(csv_path):
    data = {}
    types = ['IB', 'II', 'III', '1C', '3C', '5C']
    
    if not os.path.exists(csv_path):
        print(f"Error: CSV file not found at {csv_path}")
        sys.exit(1)

    with open(csv_path, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for row in reader:
            try:
                wl = int(row['wavelength'])
                data[wl] = {}
                for t in types:
                    data[wl][t] = {
                        'kd': float(row[f'kd_{t}']),
                        'a': float(row[f'a_{t}']),
                        'b': float(row[f'b_{t}'])
                    }
            except ValueError:
                continue 
                
    sorted_wavelengths = sorted(data.keys())
    return data, sorted_wavelengths

def get_interpolated_spectrum(data, sorted_wls, type_start, type_end, t):
    spectrum_kd = []
    spectrum_a = []
    spectrum_b = []
    
    for wl in sorted_wls:
        s_kd = data[wl][type_start]['kd']
        s_a = data[wl][type_start]['a']
        s_b = data[wl][type_start]['b']
        
        e_kd = data[wl][type_end]['kd']
        e_a = data[wl][type_end]['a']
        e_b = data[wl][type_end]['b']
        
        val_kd = s_kd * (1.0 - t) + e_kd * t
        val_a = s_a * (1.0 - t) + e_a * t
        val_b = s_b * (1.0 - t) + e_b * t
        
        spectrum_kd.extend([wl, val_kd])
        spectrum_a.extend([wl, val_a])
        spectrum_b.extend([wl, val_b])
        
    return {'kd': spectrum_kd, 'a': spectrum_a, 'b': spectrum_b}

def create_unique_job_file(job_filepath, spectrum_data, scene_file_name):
    """
    Creates a unique .pbrt file.
    CRITICAL: This file is now created in the SCENE directory to fix relative path issues.
    """
    def fmt_spec(lst):
        return " ".join([f"{x:.4f}" if isinstance(x, float) else str(x) for x in lst])

    # We Include only the filename (e.g. "scene.pbrt") because we will run PBRT
    # from the scene directory.
    content = f"""# Auto-generated Job File
MakeNamedMedium "dynamic_media" 
    "string type" "underwaterhomogeneous"
    "float scale" [1.0]
    "float g" [0.0]
    "spectrum sigma_a" [ {fmt_spec(spectrum_data['a'])} ]
    "spectrum sigma_s" [ {fmt_spec(spectrum_data['b'])} ]
    "spectrum sigma_kd" [ {fmt_spec(spectrum_data['kd'])} ]

Include "{scene_file_name}"
"""
    with open(job_filepath, 'w') as f:
        f.write(content)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("x_frames", type=int, nargs='?')
    parser.add_argument("y_frames", type=int, nargs='?')
    parser.add_argument("--fps30", action="store_true")
    parser.add_argument("--reverse-too", action="store_true")
    parser.add_argument("--start-frame", type=int, default=0, help="Frame number to begin rendering from")

    args = parser.parse_args()

    if args.x_frames is None or args.y_frames is None:
        print("Usage: python script.py <x_frames> <y_frames> [--start-frame N] ...")
        sys.exit(1)

    # 1. SETUP
    jerlov_data, sorted_wls = load_jerlov_data(CSV_FILE)
    types_sequence = ['IB', 'II', 'III', '1C', '3C', '5C']
    
    fps = 30 if args.fps30 else 60
    caustics_increment = 1.0 / float(fps)
    current_caustics_time = 0.0
    playlist = []

    # 2. BUILD PLAYLIST
    def add_static_frames(w_type, count):
        nonlocal current_caustics_time
        coeffs = get_interpolated_spectrum(jerlov_data, sorted_wls, w_type, w_type, 0.0)
        for _ in range(count):
            playlist.append({'coeffs': coeffs, 'caustics_time': current_caustics_time, 'type_label': w_type})
            current_caustics_time += caustics_increment

    def add_interp_frames(type_a, type_b, count):
        nonlocal current_caustics_time
        label = f"{type_a}-{type_b}"
        for i in range(1, count + 1):
            t = i / float(count)
            coeffs = get_interpolated_spectrum(jerlov_data, sorted_wls, type_a, type_b, t)
            playlist.append({'coeffs': coeffs, 'caustics_time': current_caustics_time, 'type_label': label})
            current_caustics_time += caustics_increment

    for i in range(len(types_sequence)):
        current_type = types_sequence[i]
        add_static_frames(current_type, args.x_frames)
        if i < len(types_sequence) - 1:
            add_interp_frames(current_type, types_sequence[i+1], args.y_frames)

    if args.reverse_too:
        reversed_types = types_sequence[::-1]
        for i in range(len(reversed_types)):
            current_type = reversed_types[i]
            if i < len(reversed_types) - 1:
                add_interp_frames(current_type, reversed_types[i+1], args.y_frames)
                add_static_frames(reversed_types[i+1], args.x_frames)

    # 3. PATHS & EXECUTION
    total_images = len(playlist)
    max_time = playlist[-1]['caustics_time']
    int_padding = len(str(int(max_time)))
    digit_padding = len(str(total_images))
    
    # CRITICAL: Use Scene Directory for temporary files to ensure PBRT finds textures/includes
    SCENE_DIR = os.path.dirname(SCENE_FILE)
    SCENE_FILENAME = os.path.basename(SCENE_FILE)
    
    if not os.path.exists(OUTPUT_DIR):
        os.makedirs(OUTPUT_DIR)

    print(f"Total Playlist Size: {total_images}")
    print(f"Resuming from Frame: {args.start_frame}")
    print(f"Parallel Jobs: {MAX_PARALLEL_JOBS}")
    print(f"Scene Directory: {SCENE_DIR}")
    
    active_jobs = [] # format: (Popen_Object, temp_filepath, frame_index)
    
    start_time_global = time.time()

    # 4. PROCESSING LOOP
    # We use a while loop combined with an index 'next_frame_to_queue'
    next_frame_to_queue = 0
    
    # Main Loop: runs until all frames are queued AND all active jobs are finished
    while next_frame_to_queue < total_images or len(active_jobs) > 0:
        
        # --- A. CHECK FOR FINISHED JOBS ---
        # We identify finished jobs, print their status/errors, and remove them
        still_running = []
        for p, tmp_file, idx in active_jobs:
            if p.poll() is not None:
                # Job finished! Retrieve output/errors
                stdout_data, stderr_data = p.communicate()
                
                if p.returncode != 0:
                    print(f"\n[ERROR] Frame {idx} Failed with code {p.returncode}")
                    print("----- PBRT ERROR OUTPUT -----")
                    print(stderr_data) 
                    print("-----------------------------")
                    # Cleanup even on fail
                    if os.path.exists(tmp_file): os.remove(tmp_file)
                    # We continue to let others finish, or you can sys.exit(1) here
                else:
                    # Success
                    if os.path.exists(tmp_file): os.remove(tmp_file)
            else:
                still_running.append((p, tmp_file, idx))
        
        active_jobs = still_running

        # --- B. QUEUE NEW JOBS ---
        # Only if we have capacity and frames left
        while len(active_jobs) < MAX_PARALLEL_JOBS and next_frame_to_queue < total_images:
            
            i = next_frame_to_queue
            next_frame_to_queue += 1
            
            # Skip frames if utilizing --start-frame
            if i < args.start_frame:
                continue

            task = playlist[i]
            
            # Formatting
            seq_str = str(i).zfill(digit_padding)
            time_str = f"{task['caustics_time']:0{int_padding+5}.4f}" 
            outfile_name = f"underwater-{seq_str}-{task['type_label']}-{time_str}.exr"
            outfile_path = os.path.join(OUTPUT_DIR, outfile_name)
            
            # CREATE TEMP JOB FILE IN SCENE DIRECTORY
            # This makes "Include scene.pbrt" work, and all relative paths inside scene.pbrt work
            unique_job_filename = f"job_temp_{seq_str}.pbrt"
            unique_job_fullpath = os.path.join(SCENE_DIR, unique_job_filename)
            
            create_unique_job_file(unique_job_fullpath, task['coeffs'], SCENE_FILENAME)

            cmd = [
                PBRT_BIN, unique_job_filename, # PBRT runs this file
                "--outfile", outfile_path,
                "--caustics-time", str(task['caustics_time'])
            ]
            
            print(f"[{i}/{total_images-1}] Queuing: {outfile_name}")

            try:
                # CRITICAL: cwd=SCENE_DIR ensures PBRT runs "inside" that folder
                p = subprocess.Popen(
                    cmd, 
                    stdout=subprocess.DEVNULL, # Hide standard log (or use PIPE if you want to capture it)
                    stderr=subprocess.PIPE,    # Capture Errors
                    text=True,                 # Return strings not bytes
                    cwd=SCENE_DIR              # Run from the scene directory
                )
                active_jobs.append((p, unique_job_fullpath, i))
            except Exception as e:
                print(f"Failed to launch job {i}: {e}")
                sys.exit(1)
        
        # --- C. SLEEP ---
        # If full, wait a bit before checking again to save CPU
        if len(active_jobs) >= MAX_PARALLEL_JOBS:
            time.sleep(0.1)

    total_duration = time.time() - start_time_global
    print(f"\nAll renders completed in {time.strftime('%H:%M:%S', time.gmtime(total_duration))}")

if __name__ == "__main__":
    main()
