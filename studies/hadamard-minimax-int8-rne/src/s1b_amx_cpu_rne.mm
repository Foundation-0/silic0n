// s1b_amx_cpu_rne.mm — Production Apple M1 Max 2P-AMX (+128 B Padded FP32 SGEMM -> Single FP16 RNE Cast)
// Part of Track S1: Universal Sharp l2 Injectivity Radii & RNA-vs-RNE Parity Dichotomy.
// Uses Apple Accelerate cblas_sgemm on +128 B (32-float) padded row strides (avoiding 64 KiB
// L1D alias stalls on power-of-2 strides!) followed by ONE single IEEE-754 binary16 RNE cast.

#include <Accelerate/Accelerate.h>
#include <mach/mach_time.h>

#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

static inline double now_us() {
    static mach_timebase_info_data_t tb = {0, 0};
    if (tb.denom == 0) mach_timebase_info(&tb);
    return (double)mach_absolute_time() * ((double)tb.numer / (double)tb.denom) * 1e-3;
}

static inline uint16_t f32_to_f16_bits(float x) {
    __fp16 h = (__fp16)x;
    uint16_t b = 0;
    std::memcpy(&b, &h, 2);
    return b;
}

static inline float f16_bits_to_f32(uint16_t b) {
    __fp16 h = 0;
    std::memcpy(&h, &b, 2);
    return (float)h;
}

static bool parse_pos_int(const char *s, int max_val, int &out) {
    if (!s || *s == '\0') return false;
    errno = 0;
    char *end = nullptr;
    long long v = std::strtoll(s, &end, 10);
    if (errno != 0 || end == s || *end != '\0' || v <= 0 || v > (long long)max_val) return false;
    out = (int)v;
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

static int run_selftest() {
    const int M = 16, K = 16, S = 16;
    const int ldA = K + 32; // +128 B stride pad
    const int ldB = S + 32;
    const int ldC = S + 32;
    std::vector<float> A((size_t)M * ldA, 0.0f);
    std::vector<float> B((size_t)K * ldB, 0.0f);
    std::vector<float> C((size_t)M * ldC, 0.0f);
    for (int r = 0; r < M; ++r) {
        for (int c = 0; c < K; ++c) {
            A[(size_t)r * ldA + c] = (__builtin_popcount((uint32_t)(r & c)) & 1) ? -0.5f : 0.5f;
        }
    }
    float w0[4] = {0.0f, 1.0f, 1026.0f, -1026.0f};
    float w1[4] = {1.0f, 0.0f, 1026.0f, -1026.0f};
    for (int k = 0; k < 4; ++k) {
        B[(size_t)k * ldB + 0] = w0[k];
        B[(size_t)k * ldB + 1] = w1[k];
    }
    cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, M, S, K, 1.0f,
                A.data(), ldA, B.data(), ldB, 0.0f, C.data(), ldC);
    int diffs_01 = 0, mismatches = 0, nonfin = 0;
    for (int r = 0; r < M; ++r) {
        float exp0 = 0.0f, exp1 = 0.0f;
        for (int k = 0; k < 4; ++k) {
            float a = A[(size_t)r * ldA + k];
            exp0 += a * w0[k];
            exp1 += a * w1[k];
        }
        uint16_t b0 = f32_to_f16_bits(C[(size_t)r * ldC + 0]);
        uint16_t b1 = f32_to_f16_bits(C[(size_t)r * ldC + 1]);
        uint16_t e0 = f32_to_f16_bits(exp0);
        uint16_t e1 = f32_to_f16_bits(exp1);
        if (b0 != b1) diffs_01++;
        if (b0 != e0 || b1 != e1) mismatches++;
        if ((b0 & 0x7C00u) == 0x7C00u || (b1 & 0x7C00u) == 0x7C00u) nonfin++;
    }
    if (diffs_01 != 0 || mismatches != 0 || nonfin != 0) {
        std::fprintf(stderr, "SELFTEST FAIL: diffs_01=%d mismatches=%d nonfin=%d\n", diffs_01, mismatches, nonfin);
        return 1;
    }
    std::printf("SELFTEST PASS: s1b_amx_cpu_rne cblas_sgemm_pad128B=OK rne_witness_diffs=0/16 mismatches=0/32 nans=0.\n");
    return 0;
}

int main(int argc, char **argv) {
    if (argc == 2 && std::strcmp(argv[1], "--selftest") == 0) {
        return run_selftest();
    }
    if (argc != 7) {
        std::fprintf(stderr, "Usage: %s --selftest | <M> <K> <S> <A.f32> <X.f16> <Y_out.f16>\n", argv[0]);
        return 1;
    }
    int M = 0, K = 0, S = 0;
    if (!parse_pos_int(argv[1], 16384, M) || !parse_pos_int(argv[2], 16384, K) ||
        !parse_pos_int(argv[3], 16384, S)) {
        std::fprintf(stderr, "ERROR: M, K, S must be positive integers (<= 16384)\n");
        return 1;
    }

    std::vector<float> A_raw((size_t)M * K);
    std::vector<uint16_t> X_f16((size_t)K * S);
    if (!read_exact(argv[4], A_raw.data(), A_raw.size() * 4u)) return 1;
    if (!read_exact(argv[5], X_f16.data(), X_f16.size() * 2u)) return 1;

    // +128 B (+32 floats) row-stride padding on all three GEMM matrices
    const int ldA = K + 32;
    const int ldB = S + 32;
    const int ldC = S + 32;
    std::vector<float> A((size_t)M * ldA, 0.0f);
    std::vector<float> B((size_t)K * ldB, 0.0f);
    std::vector<float> C((size_t)M * ldC, 0.0f);

    for (int r = 0; r < M; ++r) {
        std::memcpy(A.data() + (size_t)r * ldA, A_raw.data() + (size_t)r * K, (size_t)K * 4u);
    }
    for (int k = 0; k < K; ++k) {
        for (int c = 0; c < S; ++c) {
            B[(size_t)k * ldB + c] = f16_bits_to_f32(X_f16[(size_t)k * S + c]);
        }
    }

    std::vector<uint16_t> Y_f16((size_t)M * S);
    double t0 = now_us();
    cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, M, S, K, 1.0f,
                A.data(), ldA, B.data(), ldB, 0.0f, C.data(), ldC);
    for (int r = 0; r < M; ++r) {
        for (int c = 0; c < S; ++c) {
            Y_f16[(size_t)r * S + c] = f32_to_f16_bits(C[(size_t)r * ldC + c]);
        }
    }
    double t1 = now_us();

    std::ofstream ofs(argv[6], std::ios::binary);
    ofs.write((const char *)Y_f16.data(), (std::streamsize)(Y_f16.size() * 2u));
    if (!ofs) { std::fprintf(stderr, "ERROR: write %s failed\n", argv[6]); return 1; }

    std::printf("{\"engine\":\"accelerate_amx_sgemm\",\"pad_bytes\":128,\"M\":%d,\"K\":%d,\"S\":%d,\"amx_us\":%.2f}\n",
                M, K, S, t1 - t0);
    return 0;
}
