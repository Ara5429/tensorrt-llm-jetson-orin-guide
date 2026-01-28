#!/bin/bash
# CUDA 12.9 및 기본 도구 설치 스크립트
# Jetson Orin (Ubuntu 22.04) 용

set -e

echo "=========================================="
echo "Installing CUDA 12.9 and dependencies"
echo "=========================================="

# 1. CUDA 12.9 설치
echo "[1/4] Installing CUDA 12.9..."
cd ~/Downloads
wget -nc https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/arm64/cuda-keyring_1.1-1_all.deb || true
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt-get update
sudo apt-get -y install cuda-toolkit-12-9 cuda-compat-12-9

# 2. 환경변수 설정
echo "[2/4] Setting up environment variables..."
if ! grep -q "cuda-12.9" ~/.bashrc; then
    echo 'export PATH=/usr/local/cuda-12.9/bin:$PATH' >> ~/.bashrc
    echo 'export LD_LIBRARY_PATH=/usr/local/cuda-12.9/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
fi
export PATH=/usr/local/cuda-12.9/bin:$PATH
export LD_LIBRARY_PATH=/usr/local/cuda-12.9/lib64:$LD_LIBRARY_PATH

# 3. CMake 3.31 설치
echo "[3/4] Installing CMake 3.31.4..."
cd ~/Downloads
wget -nc https://github.com/Kitware/CMake/releases/download/v3.31.4/cmake-3.31.4-linux-aarch64.tar.gz || true
tar -xzf cmake-3.31.4-linux-aarch64.tar.gz
sudo rm -rf /opt/cmake
sudo mv cmake-3.31.4-linux-aarch64 /opt/cmake
if ! grep -q "/opt/cmake/bin" ~/.bashrc; then
    echo 'export PATH=/opt/cmake/bin:$PATH' >> ~/.bashrc
fi
export PATH=/opt/cmake/bin:$PATH

# 4. GCC 13 설치
echo "[4/4] Installing GCC 13..."
sudo add-apt-repository ppa:ubuntu-toolchain-r/test -y
sudo apt update
sudo apt install -y gcc-13 g++-13
sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-13 100
sudo update-alternatives --install /usr/bin/g++ g++ /usr/bin/g++-13 100

# 5. Python 패키지 설치
echo "[5/5] Installing Python packages..."
pip3 install cuda-python==12.9 --user

echo ""
echo "=========================================="
echo "Installation complete! Verifying..."
echo "=========================================="
echo ""
echo "CUDA version:"
nvcc --version | grep release
echo ""
echo "CMake version:"
cmake --version | head -1
echo ""
echo "GCC version:"
gcc --version | head -1
echo ""
echo "Please run: source ~/.bashrc"
