#!/bin/bash

cd "$(dirname "$0")"

BUILD_DIR="${BUILD_DIR:-"build"}"
#rm -r "$BUILD_DIR"
HIPCXX="$(hipconfig -l)/clang" HIP_PATH="$(hipconfig -R)" cmake -S . -B "$BUILD_DIR" \
	-DCMAKE_BUILD_TYPE=Release \
	-DLLAMA_BUILD_TOOLS=ON -DLLAMA_BUILD_EXAMPLES=OFF \
	-DLLAMA_BUILD_SERVER=ON \
	-DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1151 \
	-DGGML_RPC=OFF -DLLAMA_BUILD_TESTS=OFF \
	-DGGML_HIP_ROCWMMA_FATTN=ON

cmake --build "$BUILD_DIR" --config Release -- -j 64 # you have a monster machine, who needs $(nproc)
