# 버전 호환성 정보

이 가이드에서 사용된 버전들과 호환성 정보입니다.

## 테스트 환경

| 컴포넌트 | 버전 |
|----------|------|
| 하드웨어 | Jetson Orin |
| JetPack | 6.2.1 |
| Ubuntu | 22.04 |
| 아키텍처 | aarch64 (sm_87) |

## 설치된 버전

| 컴포넌트 | JetPack 기본값 | 설치한 버전 | 비고 |
|----------|---------------|-------------|------|
| CUDA | 12.6 | 12.9 | cuda-toolkit-12-9 |
| TensorRT | 10.3 | 10.11.0 | 소스 빌드 |
| PyTorch | - | 2.7.1+cu128 | pip (cu129 wheel) |
| CMake | 3.27 | 3.31.4 | 수동 설치 |
| GCC | 11.4 | 13.x | PPA |
| Python | 3.10.12 | 3.10.12 | 기본값 유지 |
| TensorRT-LLM | - | 0.21.0 | 소스 빌드 |

## 버전 선택 이유

### CUDA 12.9

TensorRT-LLM v0.21은 CUDA 12.x를 요구하며, TensorRT 10.11.0과의 호환성을 위해 12.9 선택

### TensorRT 10.11.0

TensorRT-LLM v0.21의 requirements.txt에 명시된 버전

### PyTorch 2.7.1

- TensorRT-LLM v0.21이 PyTorch 2.x 필요
- `cu128` wheel은 CUDA 12.9와 호환됨 (12.8 wheel이 12.9에서 동작)

### GCC 13

- `std::ios_base::Init` 심볼이 GCC 13에서 추가됨
- 런타임 에러 방지를 위해 권장
- 없어도 빌드는 되지만 실행 시 에러 가능성

## 호환성 매트릭스

```
TensorRT-LLM v0.21
    ├── TensorRT 10.11.0 (필수)
    │       └── CUDA 12.9 (호환)
    ├── PyTorch 2.x (필수)
    │       └── 2.7.1+cu128 (테스트됨)
    └── GCC 13+ (권장)
            └── 런타임 에러 방지
```

## Jetson 특이사항

### NCCL 미지원

Jetson은 단일 GPU 환경이므로 NCCL(멀티 GPU 통신)을 지원하지 않습니다.
→ 스텁 헤더로 대체

### GPU 아키텍처

Jetson Orin = sm_87 (Ampere)

빌드 시 `--cuda_architectures "87-real"` 사용

### 메모리 제약

Jetson의 통합 메모리(Unified Memory) 특성상 큰 모델 실행 시 주의 필요

## 참고 링크

- [TensorRT-LLM GitHub](https://github.com/NVIDIA/TensorRT-LLM)
- [TensorRT GitHub](https://github.com/NVIDIA/TensorRT)
- [NVIDIA CUDA Toolkit](https://developer.nvidia.com/cuda-downloads)
- [JetPack SDK](https://developer.nvidia.com/embedded/jetpack)
