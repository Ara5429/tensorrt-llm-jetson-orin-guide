#!/bin/bash
# TensorRT-LLM v0.21 빌드 스크립트
# Jetson Orin (Ubuntu 22.04) 용

set -e

WORK_DIR=${1:-~/Documents}
TRTLLM_DIR="$WORK_DIR/TensorRT-LLM"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCHES_DIR="$SCRIPT_DIR/../patches"

echo "=========================================="
echo "Building TensorRT-LLM v0.21"
echo "=========================================="

# 0. NCCL 스텁 헤더 설치
echo "[0/5] Installing NCCL stub header..."
if [ -f "$PATCHES_DIR/nccl_stub.h" ]; then
    sudo cp "$PATCHES_DIR/nccl_stub.h" /usr/local/cuda-12.9/include/nccl.h
    sudo cp "$PATCHES_DIR/nccl_stub.h" /usr/include/nccl.h
    sudo cp "$PATCHES_DIR/nccl_stub.h" /usr/local/include/nccl.h
    echo "NCCL stub installed"
else
    echo "Warning: nccl_stub.h not found at $PATCHES_DIR"
    echo "Please install it manually before building"
fi

# 1. 클론 (없으면)
if [ ! -d "$TRTLLM_DIR" ]; then
    echo "[1/5] Cloning TensorRT-LLM..."
    cd "$WORK_DIR"
    git clone https://github.com/NVIDIA/TensorRT-LLM.git
    cd TensorRT-LLM
    git checkout v0.21.0
else
    echo "[1/5] TensorRT-LLM directory exists..."
    cd "$TRTLLM_DIR"
fi

# 2. requirements.txt 수정 (이미 설치된 패키지 주석)
echo "[2/5] Patching requirements.txt..."
if ! grep -q "^#torch" requirements.txt 2>/dev/null; then
    sed -i 's/^torch/#torch/' requirements.txt
    sed -i 's/^torchvision/#torchvision/' requirements.txt
    sed -i 's/^tensorrt/#tensorrt/' requirements.txt
    echo "requirements.txt patched"
else
    echo "requirements.txt already patched"
fi

# 3. CMakeLists.txt에서 NCCL 제거 (별도 스크립트 사용)
echo "[3/5] Removing NCCL from CMakeLists.txt..."
if [ -f "$SCRIPT_DIR/05_patch_trtllm_nccl.sh" ]; then
    bash "$SCRIPT_DIR/05_patch_trtllm_nccl.sh" "$TRTLLM_DIR"
else
    # 스크립트 없으면 직접 실행
    # 메인 CMakeLists.txt
    sed -i 's/find_package(NCCL 2 REQUIRED)/##find_package(NCCL 2 REQUIRED)/' cpp/CMakeLists.txt
    sed -i 's/set(NCCL_LIB NCCL::nccl)/set(NCCL_LIB "")/' cpp/CMakeLists.txt
    
    # 모든 하위 CMakeLists.txt에서 NCCL::nccl 제거
    find cpp/ -name "CMakeLists.txt" -exec sed -i 's/NCCL::nccl//g' {} \;
    find cpp/ -name "CMakeLists.txt" -exec sed -i 's/${NCCL_LIB}//g' {} \;
    echo "Removed NCCL references from all CMakeLists.txt"
fi

# 4. PyTorch 설치 (없으면)
echo "[4/5] Checking PyTorch..."
if ! python3 -c "import torch" 2>/dev/null; then
    echo "Installing PyTorch..."
    pip3 install torch torchvision --index-url https://download.pytorch.org/whl/cu129 --user
else
    echo "PyTorch already installed: $(python3 -c 'import torch; print(torch.__version__)')"
fi

# 5. 빌드
echo "[5/5] Building TensorRT-LLM (this will take 1-2 hours)..."
echo ""
echo "Starting build at $(date)"
echo ""

python3 ./scripts/build_wheel.py --cuda_architectures "87-real" --clean

echo ""
echo "=========================================="
echo "Build complete at $(date)"
echo "=========================================="
echo ""
echo "Install with:"
echo "  pip3 install ./build/tensorrt_llm*.whl --user"
echo ""
echo "Verify with:"
echo "  python3 -c \"import tensorrt_llm; print(tensorrt_llm.__version__)\""
