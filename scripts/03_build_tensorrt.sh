#!/bin/bash
# TensorRT 10.11.0 소스 빌드 스크립트
# Jetson Orin (Ubuntu 22.04) 용

set -e

WORK_DIR=${1:-~/Documents}
TENSORRT_DIR="$WORK_DIR/TensorRT"

echo "=========================================="
echo "Building TensorRT 10.11.0 from source"
echo "=========================================="

# 1. 클론 (없으면)
if [ ! -d "$TENSORRT_DIR" ]; then
    echo "[1/5] Cloning TensorRT..."
    cd "$WORK_DIR"
    git clone https://github.com/NVIDIA/TensorRT.git
    cd TensorRT
    git checkout v10.11
    git submodule update --init --recursive
else
    echo "[1/5] TensorRT directory exists, skipping clone..."
    cd "$TENSORRT_DIR"
fi

# 2. Dockerfile 패치
echo "[2/5] Patching Dockerfile..."
DOCKERFILE="docker/ubuntu-22.04-aarch64.Dockerfile"
if [ ! -f "$DOCKERFILE.backup" ]; then
    cp "$DOCKERFILE" "$DOCKERFILE.backup"
    # TensorRT apt 설치 주석 (71-83줄) - 줄 번호는 버전에 따라 다를 수 있음
    sed -i '71,83s/^/#/' "$DOCKERFILE"
    # NGC CLI 주석 (102줄)
    sed -i '102s/^/#/' "$DOCKERFILE"
    echo "Dockerfile patched"
else
    echo "Dockerfile already patched (backup exists)"
fi

# 3. Docker 이미지 빌드
echo "[3/5] Building Docker image..."
./docker/build.sh --file docker/ubuntu-22.04-aarch64.Dockerfile --tag tensorrt-jetpack-cuda12.9

echo ""
echo "=========================================="
echo "Docker image built successfully!"
echo "=========================================="
echo ""
echo "Next steps (run manually inside container):"
echo ""
echo "1. Launch container:"
echo "   ./docker/launch.sh --tag tensorrt-jetpack-cuda12.9 --gpus none"
echo ""
echo "2. Inside container, run:"
echo "   cd \$TRT_OSSPATH"
echo "   mkdir -p build && cd build"
echo "   cmake .. -DTRT_LIB_DIR=\$TRT_LIBPATH -DTRT_OUT_DIR=\`pwd\`/out -DTRT_PLATFORM_ID=aarch64 -DCUDA_VERSION=12.9 -DBUILD_PARSERS=OFF"
echo "   CC=/usr/bin/gcc make -j\$(nproc)"
echo ""
echo "3. Build Python wheels:"
echo "   cd /workspace/TensorRT/python"
echo "   sudo apt-get install -y python3-dev  # password: nvidia"
echo "   sed -i 's/PYTHON_MINOR_VERSION:-8/PYTHON_MINOR_VERSION:-10/' build.sh"
echo "   sed -i 's/TARGET_ARCHITECTURE:-x86_64/TARGET_ARCHITECTURE:-aarch64/' build.sh"
echo "   mkdir -p build/bindings_wheel/tensorrt_dispatch/plugin"
echo "   mkdir -p build/bindings_wheel/tensorrt_lean/plugin"
echo "   TENSORRT_MODULE=\"tensorrt\" ./build.sh"
echo "   TENSORRT_MODULE=\"tensorrt_dispatch\" ./build.sh"
echo "   TENSORRT_MODULE=\"tensorrt_lean\" ./build.sh"
echo ""
echo "4. Exit container and install wheels:"
echo "   exit"
echo "   pip3 install python/build/bindings_wheel/dist/*.whl --user"
echo "   sudo cp -r include/* /usr/include/aarch64-linux-gnu/"
