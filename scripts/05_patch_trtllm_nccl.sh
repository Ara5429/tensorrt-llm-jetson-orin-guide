#!/bin/bash
# TensorRT-LLM NCCL 제거 스크립트 for Jetson Orin
# 
# Jetson은 NCCL(멀티 GPU 통신)을 지원하지 않습니다.
# 이 스크립트는 모든 CMakeLists.txt에서 NCCL 참조를 제거합니다.
#
# 사용법:
#   ./patch_trtllm_nccl.sh /path/to/TensorRT-LLM

set -e

TRTLLM_DIR=${1:-~/Documents/TensorRT-LLM}

if [ ! -d "$TRTLLM_DIR/cpp" ]; then
    echo "Error: TensorRT-LLM directory not found at $TRTLLM_DIR"
    echo "Usage: $0 /path/to/TensorRT-LLM"
    exit 1
fi

echo "=========================================="
echo "Removing NCCL dependencies from TensorRT-LLM"
echo "Directory: $TRTLLM_DIR"
echo "=========================================="

cd "$TRTLLM_DIR"

# 1. 메인 CMakeLists.txt - find_package(NCCL) 주석처리
echo "[1/4] Patching cpp/CMakeLists.txt..."
if grep -q "^  find_package(NCCL" cpp/CMakeLists.txt 2>/dev/null; then
    sed -i 's/find_package(NCCL 2 REQUIRED)/##find_package(NCCL 2 REQUIRED)/' cpp/CMakeLists.txt
    echo "  - Commented out find_package(NCCL)"
else
    echo "  - find_package(NCCL) already commented or not found"
fi

# 2. 메인 CMakeLists.txt - NCCL_LIB 빈 문자열로 설정
if grep -q "set(NCCL_LIB NCCL::nccl)" cpp/CMakeLists.txt 2>/dev/null; then
    sed -i 's/set(NCCL_LIB NCCL::nccl)/set(NCCL_LIB "")/' cpp/CMakeLists.txt
    echo "  - Set NCCL_LIB to empty string"
else
    echo "  - NCCL_LIB already empty or not found"
fi

# 3. 모든 하위 CMakeLists.txt에서 NCCL::nccl 제거
echo "[2/4] Removing NCCL::nccl from all CMakeLists.txt files..."
NCCL_FILES=$(grep -rl "NCCL::nccl" cpp/ --include="CMakeLists.txt" 2>/dev/null || true)
if [ -n "$NCCL_FILES" ]; then
    for file in $NCCL_FILES; do
        sed -i 's/NCCL::nccl//g' "$file"
        echo "  - Patched: $file"
    done
else
    echo "  - No files with NCCL::nccl found"
fi

# 4. ${NCCL_LIB} 참조 제거 (이미 빈 문자열이지만 혹시 모르니)
echo "[3/4] Removing \${NCCL_LIB} references..."
NCCL_LIB_FILES=$(grep -rl '\${NCCL_LIB}' cpp/ --include="CMakeLists.txt" 2>/dev/null || true)
if [ -n "$NCCL_LIB_FILES" ]; then
    for file in $NCCL_LIB_FILES; do
        sed -i 's/${NCCL_LIB}//g' "$file"
        echo "  - Patched: $file"
    done
else
    echo "  - No files with \${NCCL_LIB} found"
fi

# 5. requirements.txt 수정 (이미 설치된 패키지 주석)
echo "[4/4] Patching requirements.txt..."
if [ -f "requirements.txt" ]; then
    if grep -q "^torch" requirements.txt 2>/dev/null; then
        sed -i 's/^torch/#torch/' requirements.txt
        echo "  - Commented out torch"
    fi
    if grep -q "^torchvision" requirements.txt 2>/dev/null; then
        sed -i 's/^torchvision/#torchvision/' requirements.txt
        echo "  - Commented out torchvision"
    fi
    if grep -q "^tensorrt" requirements.txt 2>/dev/null; then
        sed -i 's/^tensorrt/#tensorrt/' requirements.txt
        echo "  - Commented out tensorrt"
    fi
else
    echo "  - requirements.txt not found, skipping"
fi

echo ""
echo "=========================================="
echo "NCCL removal complete!"
echo "=========================================="
echo ""
echo "Verification - searching for remaining NCCL references:"
REMAINING=$(grep -r "NCCL" cpp/ --include="CMakeLists.txt" 2>/dev/null | grep -v "^#" | grep -v "##" || true)
if [ -n "$REMAINING" ]; then
    echo "$REMAINING"
    echo ""
    echo "WARNING: Some NCCL references may still exist. Please review."
else
    echo "  None found - all NCCL references removed!"
fi

echo ""
echo "Next step: Build TensorRT-LLM"
echo "  python3 ./scripts/build_wheel.py --cuda_architectures \"87-real\" --clean"
