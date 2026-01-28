# 트러블슈팅 가이드

TensorRT-LLM v0.21을 Jetson Orin에서 빌드할 때 발생할 수 있는 문제들과 해결 방법입니다.

## 목차

1. [CUDA 관련](#cuda-관련)
2. [TensorRT 빌드 관련](#tensorrt-빌드-관련)
3. [TensorRT-LLM 빌드 관련](#tensorrt-llm-빌드-관련)
4. [런타임 에러](#런타임-에러)

---

## CUDA 관련

### nvcc 버전이 12.6으로 나옴

**증상:**
```bash
nvcc --version
# cuda 12.6 표시
```

**원인:** PATH에서 기본 CUDA가 먼저 찾아짐

**해결:**
```bash
# ~/.bashrc에 추가 (순서 중요 - 12.9가 먼저 오도록)
export PATH=/usr/local/cuda-12.9/bin:$PATH
export LD_LIBRARY_PATH=/usr/local/cuda-12.9/lib64:$LD_LIBRARY_PATH
source ~/.bashrc
```

---

## TensorRT 빌드 관련

### apt 패키지 없음

**증상:**
```
E: Version '10.11.0.33-1+cuda12.9' for 'libnvinfer10' was not found
```

**원인:** NVIDIA apt 저장소에 Jetson(aarch64)용 TensorRT 10.11.0 패키지가 없음

**해결:** Dockerfile에서 apt 설치 부분 주석처리
```bash
# 줄 번호는 버전에 따라 다를 수 있음 - 직접 확인 필요
sed -i '71,83s/^/#/' docker/ubuntu-22.04-aarch64.Dockerfile
```

### NGC CLI 아키텍처 불일치

**증상:**
```
cannot execute binary file: Exec format error
```

**원인:** NGC CLI 바이너리가 x86_64용

**해결:** Dockerfile에서 NGC CLI 설치 주석처리
```bash
sed -i '102s/^/#/' docker/ubuntu-22.04-aarch64.Dockerfile
```

### ONNX Parser 빌드 실패

**증상:**
```
fatal error: NvInferPythonPlugin.h: No such file or directory
```

**원인:** apt로 TensorRT 설치 안 해서 헤더 파일 없음

**해결:** ONNX parser 빌드 제외
```bash
cmake .. -DBUILD_PARSERS=OFF ...
```

**참고:** TensorRT-LLM은 ONNX parser를 사용하지 않음 (자체 Python 변환 스크립트 사용)

### Python.h 없음

**증상:**
```
fatal error: Python.h: No such file or directory
```

**해결:**
```bash
sudo apt-get install -y python3-dev
# Docker 컨테이너 비밀번호: nvidia
```

### GLIBC 버전 불일치

**증상:**
```
/lib/aarch64-linux-gnu/libc.so.6: version `GLIBC_2.38' not found
```

**원인:** Docker 이미지(Ubuntu 24.04)와 호스트(Ubuntu 22.04) 불일치

**해결:** `ubuntu-22.04-aarch64.Dockerfile` 사용 (ubuntu-24.04 아님)

---

## TensorRT-LLM 빌드 관련

### NCCL not found

**증상:**
```
Could NOT find NCCL (missing: NCCL_INCLUDE_DIRS NCCL_LIBRARIES)
```

**원인:** Jetson은 NCCL 미지원

**해결:**
1. NCCL 스텁 헤더 설치
2. CMakeLists.txt에서 NCCL 참조 제거

```bash
# 스텁 헤더 설치
sudo cp patches/nccl_stub.h /usr/local/cuda-12.9/include/nccl.h
sudo cp patches/nccl_stub.h /usr/include/nccl.h

# NCCL 참조 제거
sed -i 's/find_package(NCCL/#find_package(NCCL/g' cpp/CMakeLists.txt
sed -i 's/set(NCCL_LIB NCCL::nccl)/set(NCCL_LIB "")/' cpp/CMakeLists.txt
find cpp/ -name "CMakeLists.txt" -exec sed -i 's/NCCL::nccl//g' {} \;
```

### ncclGroupStart/ncclSend 등 선언 안 됨

**증상:**
```
error: 'ncclGroupStart' was not declared in this scope
error: 'ncclSend' was not declared in this scope
```

**원인:** NCCL 스텁 헤더가 불완전하거나 설치 안 됨

**해결:** 완전한 `nccl_stub.h` 설치 (patches 폴더 참조)
```bash
sudo cp patches/nccl_stub.h /usr/local/cuda-12.9/include/nccl.h
sudo cp patches/nccl_stub.h /usr/include/nccl.h
sudo cp patches/nccl_stub.h /usr/local/include/nccl.h
```

### ncclInternalError 선언 안 됨

**증상:**
```
error: 'ncclInternalError' was not declared in this scope
```

**원인:** NCCL 스텁 헤더의 enum에 ncclInternalError 누락

**해결:** 최신 `nccl_stub.h` 사용 (ncclInternalError 포함된 버전)

### ncclComm_t 타입 충돌

**증상:**
```
error: conflicting declaration 'typedef struct ncclComm* ncclComm_t'
note: previous declaration as 'typedef void* ncclComm_t'
```

**원인:** nccl_stub.h의 ncclComm_t 정의가 TensorRT-LLM 코드와 불일치

**해결:** `typedef void*` 대신 `typedef struct ncclComm*` 사용
```c
struct ncclComm;
typedef struct ncclComm* ncclComm_t;
```

### 빌드 중 메모리 부족

**증상:**
```
c++: fatal error: Killed signal terminated program cc1plus
```

**원인:** 병렬 빌드로 메모리 부족

**해결:** 병렬 수 줄이기
```bash
python3 ./scripts/build_wheel.py --cuda_architectures "87-real" -j4
```

---

## 런타임 에러

### std::ios_base_library_init() 에러

**증상:**
```
undefined symbol: _ZNSt8ios_base4InitC1Ev (std::ios_base::Init::Init())
```

**원인:** GCC 버전이 낮음 (해당 심볼은 GCC 13에서 추가됨)

**해결:** GCC 13 설치 후 재빌드
```bash
sudo add-apt-repository ppa:ubuntu-toolchain-r/test -y
sudo apt update
sudo apt install -y gcc-13 g++-13
sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-13 100
sudo update-alternatives --install /usr/bin/g++ g++ /usr/bin/g++-13 100

# 재빌드
python3 ./scripts/build_wheel.py --cuda_architectures "87-real" --clean
```

### CUDA out of memory

**증상:**
```
RuntimeError: CUDA out of memory
```

**해결:** 배치 크기 줄이기 또는 모델 양자화 사용

---

## 빌드 팁

### screen 사용 (SSH 끊김 방지)

```bash
screen -S trtllm
python3 ./scripts/build_wheel.py --cuda_architectures "87-real" --clean
# Ctrl+A, D 로 분리
# screen -r trtllm 으로 다시 연결
```

### 빌드 시간 단축

- `--clean` 옵션은 처음 빌드할 때만 사용
- 수정 후 재빌드 시 `--clean` 제외하면 변경된 부분만 컴파일

```bash
# 첫 빌드
python3 ./scripts/build_wheel.py --cuda_architectures "87-real" --clean

# 수정 후 재빌드 (더 빠름)
python3 ./scripts/build_wheel.py --cuda_architectures "87-real"
```
