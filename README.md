# TensorRT-LLM v0.21 on Jetson Orin 설치 가이드

Jetson Orin (JetPack 6.2.1)에서 TensorRT-LLM v0.21을 빌드하고 실행하기 위한 가이드입니다.

## 📊 전체 설치 순서

```
┌─────────────────────────────────────────────────────────────┐
│                    Installation Flow                         │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  1. CUDA 12.9 설치                     [~10분]              │
│       ↓                                                     │
│  2. CMake 3.31 설치                    [~5분]               │
│       ↓                                                     │
│  3. GCC 13 설치                        [~10분]              │
│       ↓                                                     │
│  4. TensorRT 10.11.0 소스 빌드         [~1시간]             │
│       ├── Dockerfile 수정 (apt 설치 주석)                   │
│       ├── Docker 이미지 빌드                                │
│       ├── CMake 빌드 (-DBUILD_PARSERS=OFF)                  │
│       ├── Python wheel 빌드                                 │
│       └── 호스트에 wheel 설치 + 헤더 복사                   │
│       ↓                                                     │
│  5. PyTorch 2.7.1 설치                 [~10분]              │
│       ↓                                                     │
│  6. NCCL 스텁 헤더 설치                [~1분]               │
│       ↓                                                     │
│  7. TensorRT-LLM v0.21 빌드            [1-2시간]            │
│       ├── requirements.txt 수정                             │
│       ├── CMakeLists.txt NCCL 제거                          │
│       └── wheel 빌드                                        │
│       ↓                                                     │
│  8. 모델 실행 (Phi-4 등)                                    │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## 🎯 목표

Jetson Orin에서 Phi-4 Multimodal 등 LLM 모델을 TensorRT-LLM으로 실행

## ⚠️ 왜 이 가이드가 필요한가?

JetPack 6.2.1 기본 버전과 TensorRT-LLM v0.21 요구사항이 맞지 않습니다:

| 항목 | JetPack 6.2.1 기본값 | TensorRT-LLM v0.21 요구 |
|------|---------------------|------------------------|
| CUDA | 12.6 | 12.9 |
| TensorRT | 10.3 | 10.11.0 |
| CMake | 3.27 | 3.31+ |
| GCC | 11.4 | 13+ (권장) |

또한 Jetson은 **NCCL을 지원하지 않아** 별도의 스텁 헤더가 필요합니다.

## 📋 환경

- **하드웨어**: Jetson Orin
- **OS**: Ubuntu 22.04 (JetPack 6.2.1)
- **Python**: 3.10

## 🚀 설치 순서

### 1단계: CUDA 12.9 설치

```bash
cd ~/Downloads
wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/arm64/cuda-keyring_1.1-1_all.deb
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt-get update
sudo apt-get -y install cuda-toolkit-12-9 cuda-compat-12-9

# 환경변수 설정
echo 'export PATH=/usr/local/cuda-12.9/bin:$PATH' >> ~/.bashrc
echo 'export LD_LIBRARY_PATH=/usr/local/cuda-12.9/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
source ~/.bashrc

# cuda-python 설치
pip3 install cuda-python==12.9

# 확인
nvcc --version  # 12.9 확인
```

### 2단계: CMake 3.31+ 설치

```bash
cd ~/Downloads
wget https://github.com/Kitware/CMake/releases/download/v3.31.4/cmake-3.31.4-linux-aarch64.tar.gz
tar -xzf cmake-3.31.4-linux-aarch64.tar.gz
sudo mv cmake-3.31.4-linux-aarch64 /opt/cmake
echo 'export PATH=/opt/cmake/bin:$PATH' >> ~/.bashrc
source ~/.bashrc

# 확인
cmake --version  # 3.31.4 확인
```

### 3단계: GCC 13 설치

```bash
sudo add-apt-repository ppa:ubuntu-toolchain-r/test -y
sudo apt update
sudo apt install -y gcc-13 g++-13
sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-13 100
sudo update-alternatives --install /usr/bin/g++ g++ /usr/bin/g++-13 100

# 확인
gcc --version  # 13.x 확인
```

### 4단계: TensorRT 10.11.0 소스 빌드

```bash
# 클론 및 체크아웃
cd ~/Documents
git clone https://github.com/NVIDIA/TensorRT.git
cd TensorRT
git checkout v10.11
git submodule update --init --recursive

# Dockerfile 수정 (패치 적용)
cp docker/ubuntu-22.04-aarch64.Dockerfile docker/ubuntu-22.04-aarch64.Dockerfile.backup
sed -i '71,83s/^/#/' docker/ubuntu-22.04-aarch64.Dockerfile  # TensorRT apt 설치 주석
sed -i '102s/^/#/' docker/ubuntu-22.04-aarch64.Dockerfile    # NGC CLI 주석

# Docker 이미지 빌드
./docker/build.sh --file docker/ubuntu-22.04-aarch64.Dockerfile --tag tensorrt-jetpack-cuda12.9

# 컨테이너 진입
./docker/launch.sh --tag tensorrt-jetpack-cuda12.9 --gpus none

# 컨테이너 안에서 CMake 빌드 (ONNX parser 제외)
cd $TRT_OSSPATH
mkdir -p build && cd build
cmake .. -DTRT_LIB_DIR=$TRT_LIBPATH -DTRT_OUT_DIR=`pwd`/out -DTRT_PLATFORM_ID=aarch64 -DCUDA_VERSION=12.9 -DBUILD_PARSERS=OFF
CC=/usr/bin/gcc make -j$(nproc)

# Python wheel 빌드
cd /workspace/TensorRT/python
sudo apt-get install -y python3-dev  # 비밀번호: nvidia
sed -i 's/PYTHON_MINOR_VERSION:-8/PYTHON_MINOR_VERSION:-10/' build.sh
sed -i 's/TARGET_ARCHITECTURE:-x86_64/TARGET_ARCHITECTURE:-aarch64/' build.sh
mkdir -p build/bindings_wheel/tensorrt_dispatch/plugin
mkdir -p build/bindings_wheel/tensorrt_lean/plugin
TENSORRT_MODULE="tensorrt" ./build.sh
TENSORRT_MODULE="tensorrt_dispatch" ./build.sh
TENSORRT_MODULE="tensorrt_lean" ./build.sh

# 컨테이너 나가기
exit

# Jetson에 설치
pip3 install python/build/bindings_wheel/dist/*.whl --user
sudo cp -r include/* /usr/include/aarch64-linux-gnu/

# 확인
python3 -c "import tensorrt as trt; print(trt.__version__)"  # 10.11.0
```

### 5단계: PyTorch 설치

```bash
pip3 install torch torchvision --index-url https://download.pytorch.org/whl/cu129 --user

# 확인
python3 -c "import torch; print(torch.__version__); print(torch.cuda.is_available())"
```

### 6단계: NCCL 스텁 헤더 설치

Jetson은 NCCL을 지원하지 않으므로 스텁 헤더가 필요합니다:

```bash
sudo cp patches/nccl_stub.h /usr/local/cuda-12.9/include/nccl.h
sudo cp patches/nccl_stub.h /usr/include/nccl.h
sudo cp patches/nccl_stub.h /usr/local/include/nccl.h
```

### 7단계: TensorRT-LLM 빌드

```bash
# 클론 및 체크아웃
cd ~/Documents
git clone https://github.com/NVIDIA/TensorRT-LLM.git
cd TensorRT-LLM
git checkout v0.21.0

# requirements.txt 수정 (이미 설치된 패키지 주석)
sed -i 's/^torch/#torch/' requirements.txt
sed -i 's/^torchvision/#torchvision/' requirements.txt
sed -i 's/^tensorrt/#tensorrt/' requirements.txt

# NCCL 제거 (패치 적용)
sed -i 's/set(NCCL_LIB NCCL::nccl)/set(NCCL_LIB "")/' cpp/CMakeLists.txt
sed -i 's/find_package(NCCL/#find_package(NCCL/g' cpp/CMakeLists.txt
find cpp/ -name "CMakeLists.txt" -exec sed -i 's/NCCL::nccl//g' {} \;

# 빌드 (1-2시간 소요)
python3 ./scripts/build_wheel.py --cuda_architectures "87-real" --clean

# 설치
pip3 install ./build/tensorrt_llm*.whl --user

# 확인
python3 -c "import tensorrt_llm; print(tensorrt_llm.__version__)"
```

## 🔧 트러블슈팅

### 1. TensorRT apt 패키지 없음
```
E: Version '10.11.0.33-1+cuda12.9' for 'libnvinfer10' was not found
```
**해결**: Dockerfile 71-83줄 주석처리 → 소스에서 직접 빌드

### 2. ONNX Parser 빌드 실패
```
fatal error: NvInferPythonPlugin.h: No such file or directory
```
**해결**: `-DBUILD_PARSERS=OFF` 옵션 사용 (TensorRT-LLM은 ONNX parser 불필요)

### 3. NCCL 관련 에러
```
Could NOT find NCCL
```
또는
```
'ncclGroupStart' was not declared in this scope
```
**해결**: `patches/nccl_stub.h` 설치 + CMakeLists.txt에서 NCCL 참조 제거

### 4. Python.h 없음
```
fatal error: Python.h: No such file or directory
```
**해결**: `sudo apt-get install -y python3-dev` (Docker 비밀번호: nvidia)

### 5. std::ios_base_library_init() 에러
**해결**: GCC 13 이상 설치 필요

### 6. GLIBC 버전 불일치
```
GLIBC_2.38 not found
```
**해결**: `ubuntu-22.04-aarch64.Dockerfile` 사용 (ubuntu-24.04 아님)

## 📁 파일 구조

```
patches/
├── nccl_stub.h              # NCCL 스텁 헤더
├── dockerfile.patch         # TensorRT Dockerfile 수정
└── cmakelists_nccl.patch    # TensorRT-LLM NCCL 제거
```

## 🔗 참고

- [TensorRT GitHub](https://github.com/NVIDIA/TensorRT)
- [TensorRT-LLM GitHub](https://github.com/NVIDIA/TensorRT-LLM)
- [NVIDIA CUDA Downloads](https://developer.nvidia.com/cuda-downloads)

## 📝 버전 정보

| 컴포넌트 | 버전 |
|----------|------|
| JetPack | 6.2.1 |
| CUDA | 12.9 |
| TensorRT | 10.11.0 |
| PyTorch | 2.7.1+cu128 |
| TensorRT-LLM | 0.21.0 |
| CMake | 3.31.4 |
| GCC | 13.x |

## 📜 라이선스

이 가이드는 MIT 라이선스입니다. TensorRT, TensorRT-LLM은 NVIDIA 라이선스를 따릅니다.
