/**
 * NCCL Stub Header for Jetson Orin
 * 
 * Jetson doesn't support NCCL (multi-GPU communication library).
 * This stub provides dummy definitions to allow TensorRT-LLM compilation.
 * 
 * Note: Multi-device features will not work with this stub.
 * 
 * Installation:
 *   sudo cp nccl_stub.h /usr/local/cuda-12.9/include/nccl.h
 *   sudo cp nccl_stub.h /usr/include/nccl.h
 *   sudo cp nccl_stub.h /usr/local/include/nccl.h
 */

#ifndef NCCL_H_
#define NCCL_H_

#include <cuda_runtime.h>
#include <cstddef>

// ncclComm_t as struct pointer (TensorRT-LLM compatible)
struct ncclComm;
typedef struct ncclComm* ncclComm_t;

typedef enum { 
    ncclSuccess = 0, 
    ncclUnhandledCudaError = 1, 
    ncclSystemError = 2,
    ncclInternalError = 3,
    ncclInvalidArgument = 4,
    ncclInvalidUsage = 5
} ncclResult_t;

typedef enum { 
    ncclInt8 = 0, ncclChar = 0,
    ncclUint8 = 1, 
    ncclInt32 = 2, ncclInt = 2,
    ncclUint32 = 3, 
    ncclInt64 = 4, 
    ncclUint64 = 5, 
    ncclFloat16 = 6, ncclHalf = 6,
    ncclFloat32 = 7, ncclFloat = 7,
    ncclFloat64 = 8, ncclDouble = 8,
    ncclBfloat16 = 9,
    ncclFp8E4M3 = 10,
    ncclFp8E5M2 = 11
} ncclDataType_t;

typedef enum { 
    ncclSum = 0, 
    ncclProd = 1, 
    ncclMax = 2, 
    ncclMin = 3, 
    ncclAvg = 4 
} ncclRedOp_t;

#define NCCL_UNIQUE_ID_BYTES 128
typedef struct { char internal[NCCL_UNIQUE_ID_BYTES]; } ncclUniqueId;

// Stub functions - return success but do nothing
inline const char* ncclGetErrorString(ncclResult_t result) { 
    return "NCCL not supported on Jetson"; 
}

inline ncclResult_t ncclGetUniqueId(ncclUniqueId* id) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclCommInitRank(ncclComm_t* comm, int nranks, ncclUniqueId id, int rank) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclCommDestroy(ncclComm_t comm) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclCommAbort(ncclComm_t comm) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclCommGetAsyncError(ncclComm_t comm, ncclResult_t* asyncError) { 
    *asyncError = ncclSuccess; 
    return ncclSuccess; 
}

inline ncclResult_t ncclGroupStart() { 
    return ncclSuccess; 
}

inline ncclResult_t ncclGroupEnd() { 
    return ncclSuccess; 
}

inline ncclResult_t ncclSend(const void* buf, size_t count, ncclDataType_t type, 
                             int peer, ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclRecv(void* buf, size_t count, ncclDataType_t type, 
                             int peer, ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclAllReduce(const void* sendbuf, void* recvbuf, size_t count, 
                                   ncclDataType_t type, ncclRedOp_t op, 
                                   ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclBroadcast(const void* sendbuf, void* recvbuf, size_t count, 
                                   ncclDataType_t type, int root, 
                                   ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclReduce(const void* sendbuf, void* recvbuf, size_t count, 
                                ncclDataType_t type, ncclRedOp_t op, int root, 
                                ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclAllGather(const void* sendbuf, void* recvbuf, size_t count, 
                                   ncclDataType_t type, 
                                   ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

inline ncclResult_t ncclReduceScatter(const void* sendbuf, void* recvbuf, size_t count, 
                                       ncclDataType_t type, ncclRedOp_t op, 
                                       ncclComm_t comm, cudaStream_t stream) { 
    return ncclSuccess; 
}

#endif // NCCL_H_
