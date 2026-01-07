# pbrt-v4-underwater
This repository features example scenes for a PBRT-v4 fork supporting underwater spectral rendering. It includes technical documentation on the underlying physics, along with comprehensive instructions for compilation and execution. Explore the provided files to simulate light transport in complex aquatic environments.

## 🛠 Dependencies
The source code for this fork is available at the repo: [pbrt-v4](https://github.com/angelofelipe/pbrt-v4).

Ensure you have the following libraries installed:
Bash
```bash
sudo apt update
sudo apt install build-essential cmake ninja-build pkg-config git gcc-10 g++-10 zlib1g-dev libopenexr-dev libgoogle-perftools-dev libx11-dev libxrandr-dev libxcursor-dev libxinerama-dev libxi-dev libxxf86vm-dev mesa-common-dev libgl1-mesa-dev libwayland-dev libxkbcommon-dev doxygen
```

## NVIDIA OptiX (Optional)

Required only for GPU rendering. Please note that while this fork currently lacks GPU support, the original pbrt-v4 codebase fully utilizes it. To explore GPU-accelerated integrators, please refer to the primary pbrt-v4 repository. If you will not be compiling for the GPU, leave the OptiX path variable empty in the script file.

* [Download NVIDIA OptiX SDK](https://developer.nvidia.com/rtx/ray-tracing/optix)

# ⚙️ Compiling

We provide automated scripts to simplify the build process. Navigate to the **[scripts/build/](./scripts/build/)** directory. Open the script corresponding to your build type (e.g., build_ninja.sh).
Important: Adjust the global variables (like paths to GCC or OptiX) to match your system.

Execute the script:
```bash
./scripts/build/NINJA_build_gpu_production_pbrt.sh
```

# 🚀 Rendering

To render the flagship Pocillopora Coral scene:
Locate the rendering script in **[scripts/render/](./scripts/render/)**. Update the PBRT_PATH variable inside the script to point to your compiled executable.

Run the script:
```Bash
./scripts/render/RENDER.sh
```

Real-time Preview: We recommend using [tev](https://github.com/Tom94/tev) to view the .exr output in real-time as it renders.

# 📚 Documentation

For technical details on the physics of underwater light transport and spectral rendering implemented in this fork, please refer to the PDF located inside the **[paper/](./paper/)** folder.
