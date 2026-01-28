#!/bin/bash
# TensorRT Dockerfile 패치 스크립트
# 사용법: ./patch_tensorrt_dockerfile.sh /path/to/TensorRT

set -e

TENSORRT_DIR=${1:-~/Documents/TensorRT}
DOCKERFILE="$TENSORRT_DIR/docker/ubuntu-22.04-aarch64.Dockerfile"

if [ ! -f "$DOCKERFILE" ]; then
    echo "Error: Dockerfile not found at $DOCKERFILE"
    exit 1
fi

# 백업
cp "$DOCKERFILE" "$DOCKERFILE.backup"
echo "Backup created: $DOCKERFILE.backup"

# 1. TensorRT apt 설치 부분 주석처리 (71-83줄)
# 이 부분은 apt로 TensorRT를 설치하려고 하는데, Jetson aarch64용 패키지가 없음
sed -i '71,83s/^/#/' "$DOCKERFILE"
echo "Commented out lines 71-83 (TensorRT apt installation)"

# 2. NGC CLI 주석처리 (102줄)
# NGC CLI 바이너리가 aarch64와 호환되지 않음
sed -i '102s/^/#/' "$DOCKERFILE"
echo "Commented out line 102 (NGC CLI)"

echo ""
echo "Dockerfile patched successfully!"
echo ""
echo "Note: Line numbers may vary depending on TensorRT version."
echo "If build fails, manually check and comment out:"
echo "  - Lines containing 'libnvinfer' apt installation"
echo "  - Lines containing 'ngc-cli' installation"
