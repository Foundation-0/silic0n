// s1b_metal_gpu_rne.mm — Production 32-Core Apple7 Metal GPU (simdgroup_float8x8 -> single FP16 RNE cast)
// Part of Track S1: Universal Sharp l2 Injectivity Radii & RNA-vs-RNE Parity Dichotomy.
// Explicitly uses simdgroup_float8x8 (FP32 accumulation) followed by ONE single half(acc) RNE cast,
// NOT simdgroup_half8x8. Compiled with MTLMathModeSafe.

#import <Foundation/Foundation.h>
#import <Metal/Metal.h>

#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

static NSString *const kMetalRneSrc = @R"METAL(
#include <metal_stdlib>
using namespace metal;

// 256x256 A (float32, exact 2^p * (+1/-1)) x 256xS X (half -> promoted to float32)
// Accumulated strictly in simdgroup_float8x8, then cast ONCE to IEEE-754 binary16 (RNE).
kernel void matmul_sg_f32_to_f16_rne(
    device const float *A    [[buffer(0)]],
    device const half  *X    [[buffer(1)]],
    device half        *Y    [[buffer(2)]],
    constant uint      &M    [[buffer(3)]],
    constant uint      &K    [[buffer(4)]],
    constant uint      &S    [[buffer(5)]],
    uint2 tg_id              [[threadgroup_position_in_grid]],
    uint lane                [[thread_index_in_simdgroup]]
) {
    uint row0 = tg_id.y * 8u;
    uint col0 = tg_id.x * 8u;
    if (row0 >= M || col0 >= S) return;

    threadgroup float sA[64];
    threadgroup float sB[64];
    threadgroup float sC[64];

    simdgroup_float8x8 acc = make_filled_simdgroup_matrix<float, 8, 8>(0.0f);

    for (uint k0 = 0u; k0 < K; k0 += 8u) {
        for (uint e = lane; e < 64u; e += 32u) {
            uint r = e >> 3u;
            uint c = e & 7u;
            sA[e] = A[(row0 + r) * K + (k0 + c)];
            sB[e] = float(X[(k0 + r) * S + (col0 + c)]);
        }
        simdgroup_barrier(mem_flags::mem_threadgroup);

        simdgroup_float8x8 mA;
        simdgroup_float8x8 mB;
        simdgroup_load(mA, sA, 8);
        simdgroup_load(mB, sB, 8);
        simdgroup_multiply_accumulate(acc, mA, mB, acc);
        simdgroup_barrier(mem_flags::mem_threadgroup);
    }

    simdgroup_store(acc, sC, 8);
    simdgroup_barrier(mem_flags::mem_threadgroup);

    for (uint e = lane; e < 64u; e += 32u) {
        uint r = e >> 3u;
        uint c = e & 7u;
        Y[(row0 + r) * S + (col0 + c)] = half(sC[e]);
    }
}
)METAL";

static inline uint16_t f32_to_f16_bits(float x) {
    __fp16 h = (__fp16)x;
    uint16_t b = 0;
    std::memcpy(&b, &h, 2);
    return b;
}

static bool parse_pos_u32(const char *s, uint32_t max_val, uint32_t &out) {
    if (!s || *s == '\0') return false;
    errno = 0;
    char *end = nullptr;
    long long v = std::strtoll(s, &end, 10);
    if (errno != 0 || end == s || *end != '\0' || v <= 0 || v > (long long)max_val) return false;
    out = (uint32_t)v;
    return true;
}

static bool read_exact(const std::string &path, void *dst, size_t expected) {
    std::ifstream ifs(path, std::ios::binary);
    if (!ifs) { std::fprintf(stderr, "ERROR: cannot open %s\n", path.c_str()); return false; }
    ifs.read((char *)dst, (std::streamsize)expected);
    if ((size_t)ifs.gcount() != expected) {
        std::fprintf(stderr, "ERROR: %s size mismatch (read %zu bytes, expected %zu)\n",
                     path.c_str(), (size_t)ifs.gcount(), expected);
        return false;
    }
    char extra = 0;
    if (ifs.read(&extra, 1)) {
        std::fprintf(stderr, "ERROR: %s has trailing bytes beyond expected %zu\n", path.c_str(), expected);
        return false;
    }
    return true;
}

static int run_selftest(id<MTLDevice> dev, id<MTLCommandQueue> queue, id<MTLComputePipelineState> pso) {
    // Live GPU selftest on 16x16 H_16 verifying BOTH exact RNE collision on (0,1,1026,-1026) vs (1,0,1026,-1026)
    // AND zero NaN/bit mismatches against exact host IEEE-754 RNE cast.
    const uint32_t M = 16u, K = 16u, S = 16u;
    id<MTLBuffer> bA = [dev newBufferWithLength:(size_t)M * K * 4u options:MTLResourceStorageModeShared];
    id<MTLBuffer> bX = [dev newBufferWithLength:(size_t)K * S * 2u options:MTLResourceStorageModeShared];
    id<MTLBuffer> bY = [dev newBufferWithLength:(size_t)M * S * 2u options:MTLResourceStorageModeShared];
    float *pA = (float *)bA.contents;
    uint16_t *pX = (uint16_t *)bX.contents;
    std::memset(pX, 0, (size_t)K * S * 2u);

    for (uint32_t r = 0; r < M; ++r) {
        for (uint32_t c = 0; c < K; ++c) {
            int pc = __builtin_popcount(r & c) & 1;
            pA[r * K + c] = pc ? -0.5f : 0.5f; // p = -1 gauge
        }
    }
    // Col 0: (0, 1, 1026, -1026, 0...), Col 1: (1, 0, 1026, -1026, 0...)
    float w0[4] = {0.0f, 1.0f, 1026.0f, -1026.0f};
    float w1[4] = {1.0f, 0.0f, 1026.0f, -1026.0f};
    for (uint32_t k = 0; k < 4u; ++k) {
        pX[k * S + 0u] = f32_to_f16_bits(w0[k]);
        pX[k * S + 1u] = f32_to_f16_bits(w1[k]);
    }

    id<MTLCommandBuffer> cb = [queue commandBuffer];
    id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];
    [enc setComputePipelineState:pso];
    [enc setBuffer:bA offset:0 atIndex:0];
    [enc setBuffer:bX offset:0 atIndex:1];
    [enc setBuffer:bY offset:0 atIndex:2];
    [enc setBytes:&M length:4 atIndex:3];
    [enc setBytes:&K length:4 atIndex:4];
    [enc setBytes:&S length:4 atIndex:5];
    [enc dispatchThreadgroups:MTLSizeMake(S / 8u, M / 8u, 1) threadsPerThreadgroup:MTLSizeMake(32, 1, 1)];
    [enc endEncoding]; [cb commit]; [cb waitUntilCompleted];
    if ([cb status] != MTLCommandBufferStatusCompleted) return 1;

    const uint16_t *pY = (const uint16_t *)bY.contents;
    int diffs_01 = 0, mismatches = 0, nonfin = 0;
    for (uint32_t r = 0; r < M; ++r) {
        if (pY[r * S + 0u] != pY[r * S + 1u]) diffs_01++;
        for (uint32_t c = 0; c < S; ++c) {
            uint16_t got = pY[r * S + c];
            if ((got & 0x7C00u) == 0x7C00u) nonfin++;
            double acc = 0.0;
            for (uint32_t k = 0; k < K; ++k) {
                __fp16 hx; uint16_t bx = pX[k * S + c]; std::memcpy(&hx, &bx, 2);
                acc += (double)pA[r * K + k] * (double)(float)hx;
            }
            uint16_t exp = f32_to_f16_bits((float)acc);
            if (((got & 0x7FFFu) == 0 ? 0u : got) != ((exp & 0x7FFFu) == 0 ? 0u : exp)) mismatches++;
        }
    }
    if (diffs_01 != 0 || mismatches != 0 || nonfin != 0) {
        std::fprintf(stderr, "SELFTEST FAIL: diffs_01=%d mismatches=%d nonfin=%d\n", diffs_01, mismatches, nonfin);
        return 1;
    }
    std::printf("SELFTEST PASS: s1b_metal_gpu_rne device=%s simdgroup_float8x8_rne=OK rne_witness_diffs=0/16 mismatches=0/256 nans=0.\n",
                [dev.name UTF8String]);
    return 0;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        id<MTLDevice> dev = MTLCreateSystemDefaultDevice();
        if (!dev) { std::fprintf(stderr, "ERROR: no Metal device\n"); return 1; }
        id<MTLCommandQueue> queue = [dev newCommandQueue];
        NSError *err = nil;
        MTLCompileOptions *opts = [[MTLCompileOptions alloc] init];
        if (@available(macOS 15.0, *)) opts.mathMode = MTLMathModeSafe;
        id<MTLLibrary> lib = [dev newLibraryWithSource:kMetalRneSrc options:opts error:&err];
        if (!lib) { std::fprintf(stderr, "ERROR: Metal compile failed: %s\n", [[err localizedDescription] UTF8String]); return 1; }
        id<MTLFunction> fn = [lib newFunctionWithName:@"matmul_sg_f32_to_f16_rne"];
        id<MTLComputePipelineState> pso = [dev newComputePipelineStateWithFunction:fn error:&err];
        if (!pso) { std::fprintf(stderr, "ERROR: PSO failed\n"); return 1; }

        if (argc == 2 && std::strcmp(argv[1], "--selftest") == 0) {
            return run_selftest(dev, queue, pso);
        }
        if (argc != 7) {
            std::fprintf(stderr, "Usage: %s --selftest | <M> <K> <S> <A.f32> <X.f16> <Y_out.f16>\n", argv[0]);
            return 1;
        }
        uint32_t M = 0u, K = 0u, S = 0u;
        if (!parse_pos_u32(argv[1], 16384u, M) || !parse_pos_u32(argv[2], 16384u, K) ||
            !parse_pos_u32(argv[3], 16384u, S) || (M % 8u) != 0u || (K % 8u) != 0u || (S % 8u) != 0u) {
            std::fprintf(stderr, "ERROR: M, K, S must be positive multiples of 8 (<= 16384)\n");
            return 1;
        }

        id<MTLBuffer> bA = [dev newBufferWithLength:(size_t)M * K * 4u options:MTLResourceStorageModeShared];
        id<MTLBuffer> bX = [dev newBufferWithLength:(size_t)K * S * 2u options:MTLResourceStorageModeShared];
        id<MTLBuffer> bY = [dev newBufferWithLength:(size_t)M * S * 2u options:MTLResourceStorageModeShared];
        if (!read_exact(argv[4], bA.contents, (size_t)M * K * 4u)) return 1;
        if (!read_exact(argv[5], bX.contents, (size_t)K * S * 2u)) return 1;

        id<MTLCommandBuffer> cb = [queue commandBuffer];
        id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];
        [enc setComputePipelineState:pso];
        [enc setBuffer:bA offset:0 atIndex:0];
        [enc setBuffer:bX offset:0 atIndex:1];
        [enc setBuffer:bY offset:0 atIndex:2];
        [enc setBytes:&M length:4 atIndex:3];
        [enc setBytes:&K length:4 atIndex:4];
        [enc setBytes:&S length:4 atIndex:5];
        [enc dispatchThreadgroups:MTLSizeMake(S / 8u, M / 8u, 1) threadsPerThreadgroup:MTLSizeMake(32, 1, 1)];
        [enc endEncoding]; [cb commit]; [cb waitUntilCompleted];
        if ([cb status] != MTLCommandBufferStatusCompleted) {
            std::fprintf(stderr, "ERROR: Metal CB failed\n");
            return 1;
        }

        std::ofstream ofs(argv[6], std::ios::binary);
        ofs.write((const char *)bY.contents, (std::streamsize)((size_t)M * S * 2u));
        if (!ofs) { std::fprintf(stderr, "ERROR: write %s failed\n", argv[6]); return 1; }

        double gpu_us = (cb.GPUEndTime - cb.GPUStartTime) * 1e6;
        std::printf("{\"device\":\"%s\",\"kernel\":\"matmul_sg_f32_to_f16_rne\",\"math_mode\":\"safe\",\"M\":%u,\"K\":%u,\"S\":%u,\"gpu_us\":%.2f}\n",
                    [dev.name UTF8String], M, K, S, gpu_us);
        return 0;
    }
}
