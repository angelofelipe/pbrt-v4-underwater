#!/bin/bash
GCC_COMPILER=/usr/bin/gcc-10
GPP_COMPILER=/usr/bin/g++-10
PBRT_SRC_DIR="" # path/to/pbrt-v4
OPTIX_PATH="" # path/to/NVIDIA-OptiX-SDK-9.0.0-linux64-x86_64
PBRT_OUT_DIR=build_ninja

export CC="$GCC_COMPILER" \
       CXX="$GPP_COMPILER" \
       CUDAHOSTCXX="$GPP_COMPILER" \
       CUDA_HOST_COMPILER="$GPP_COMPILER"

# --- Clean and Setup Build Directory ---
cd 	$PBRT_SRC_DIR
rm -rf	$PBRT_OUT_DIR
mkdir 	$PBRT_OUT_DIR
cd 	$PBRT_OUT_DIR

# --- Confirm your architecture type with the command ---
# nvidia-smi --query-gpu=name,compute_cap --format=csv

cmake -G Ninja \
      -DCMAKE_C_COMPILER="$CC" \
      -DCMAKE_CXX_COMPILER="$CXX" \
      -DCMAKE_CUDA_HOST_COMPILER="$CUDA_HOST_COMPILER" \
      -DCMAKE_CUDA_ARCHITECTURES=86 \
      -DPBRT_OPTIX_PATH="$OPTIX_PATH" \
      -S "$PBRT_SRC_DIR" \
      -B "." \
#      -DCMAKE_BUILD_TYPE=Debug \
      
# ninja -j$(nproc)
ninja -j7
