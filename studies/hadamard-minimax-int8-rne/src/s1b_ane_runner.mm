// s1b_ane_runner.mm — Production 16-Core Apple M1 Max H13 ANE Runner for Track S1-B.
// Portable -DHAVE_M1MAX_SENSE=0/1 builds with -Wall -Wextra -Werror.
// Features:
//   - MLComputePlan exact per-op ANE / GPU / CPU preferred-device audit
//   - Explicit MLMultiArray.strides pack/unpack (zero V023 stride bug)
//   - Live IOReport AMC Stats (ANE0 DCS RD & fabric bytes, CPU DCS RD) when SENSE=1
//   - Built-in CPU-only --selftest (verifies H_256 x bent4 orthogonality + RNA/RNE scalar laws + live telemetry probe)

#import <Foundation/Foundation.h>
#import <CoreML/CoreML.h>
#include <mach/mach_time.h>

#include <algorithm>
#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#ifndef HAVE_M1MAX_SENSE
#define HAVE_M1MAX_SENSE 0
#endif

#if HAVE_M1MAX_SENSE
#include "m1max_sense.h"
#endif

static NSString *device_name(id<MLComputeDeviceProtocol> dev) {
    if (!dev) return @"none";
    if ([dev isKindOfClass:[MLNeuralEngineComputeDevice class]]) return @"ANE";
    if ([dev isKindOfClass:[MLGPUComputeDevice class]]) return @"GPU";
    if ([dev isKindOfClass:[MLCPUComputeDevice class]]) return @"CPU";
    return NSStringFromClass([dev class]);
}

static NSDictionary *inspect_compute_plan(NSURL *compiledURL, MLModelConfiguration *cfg) {
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    __block MLComputePlan *plan = nil;
    __block NSError *planErr = nil;
    [MLComputePlan loadContentsOfURL:compiledURL
                       configuration:cfg
                   completionHandler:^(MLComputePlan * _Nullable cp, NSError * _Nullable err) {
        plan = cp;
        planErr = err;
        dispatch_semaphore_signal(sem);
    }];
    dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
    if (!plan) return @{@"error": planErr ? [planErr localizedDescription] : @"unknown"};

    NSMutableArray *opsList = [NSMutableArray array];
    int n_ane = 0, n_gpu = 0, n_cpu = 0, n_other = 0;
    NSInteger ane_cores = -1;
    MLModelStructure *st = plan.modelStructure;
    if (st.program) {
        for (NSString *fname in st.program.functions) {
            MLModelStructureProgramFunction *fn = st.program.functions[fname];
            for (MLModelStructureProgramOperation *op in fn.block.operations) {
                if ([op.operatorName isEqualToString:@"const"]) continue;
                MLComputePlanDeviceUsage *du = [plan computeDeviceUsageForMLProgramOperation:op];
                NSString *pref = du ? device_name(du.preferredComputeDevice) : @"none";
                if (du && [du.preferredComputeDevice isKindOfClass:[MLNeuralEngineComputeDevice class]]) {
                    ane_cores = ((MLNeuralEngineComputeDevice *)du.preferredComputeDevice).totalCoreCount;
                }
                if ([pref isEqualToString:@"ANE"]) n_ane++;
                else if ([pref isEqualToString:@"GPU"]) n_gpu++;
                else if ([pref isEqualToString:@"CPU"]) n_cpu++;
                else n_other++;
                [opsList addObject:@{@"op": op.operatorName, @"preferred": pref}];
            }
        }
    }
    return @{
        @"ane_total_cores": @(ane_cores),
        @"counts": @{@"ANE": @(n_ane), @"GPU": @(n_gpu), @"CPU": @(n_cpu), @"other": @(n_other)},
        @"ops": opsList,
    };
}

static int64_t round_int_t11(int64_t a, bool is_rna) {
    if (a == 0) return 0;
    int64_t sgn = (a < 0) ? -1 : 1;
    uint64_t m = (uint64_t)(a < 0 ? -a : a);
    int bl = 64 - __builtin_clzll(m);
    if (bl <= 11) return a;
    int sh = bl - 11;
    uint64_t q = m >> sh;
    uint64_t rem = m & ((1ULL << sh) - 1ULL);
    uint64_t half = 1ULL << (sh - 1);
    if (rem > half || (rem == half && (is_rna || (q & 1ULL)))) q++;
    return sgn * (int64_t)(q << sh);
}

static int run_selftest() {
    // Verify H_256 x bent4 orthogonality (A^T A = 256 I) + exact RNA vs RNE witness separation
    int8_t d[256];
    for (int j = 0; j < 256; ++j) {
        int b = __builtin_popcount((uint32_t)((j & 3) & ((j >> 2) & 3))) & 1;
        d[j] = b ? -1 : 1;
    }
    for (int j1 = 0; j1 < 256; ++j1) {
        for (int j2 = 0; j2 < 256; ++j2) {
            int dot = 0;
            for (int i = 0; i < 256; ++i) {
                int h1 = (__builtin_popcount((uint32_t)(i & j1)) & 1) ? -1 : 1;
                int h2 = (__builtin_popcount((uint32_t)(i & j2)) & 1) ? -1 : 1;
                dot += (h1 * d[j1]) * (h2 * d[j2]);
            }
            if (dot != ((j1 == j2) ? 256 : 0)) {
                std::fprintf(stderr, "SELFTEST FAIL: A^T A mismatch at (%d,%d)=%d\n", j1, j2, dot);
                return 1;
            }
        }
    }
    // Verify 2051 vs 2053 RNE collision vs RNA separation, and 4095 vs 4097 RNA collision
    if (round_int_t11(2051, false) != 2052 || round_int_t11(2053, false) != 2052 ||
        round_int_t11(2051, true)  != 2052 || round_int_t11(2053, true)  != 2054 ||
        round_int_t11(4095, true)  != 4096 || round_int_t11(4097, true)  != 4096) {
        std::fprintf(stderr, "SELFTEST FAIL: scalar RNA/RNE law mismatch\n");
        return 1;
    }
    const char *telem = "OFF";
#if HAVE_M1MAX_SENSE
    m1max_sense_ctx_t *sc = m1max_sense_create();
    if (!sc) { std::fprintf(stderr, "SELFTEST FAIL: m1max_sense_create\n"); return 1; }
    m1max_ior_snapshot_t sn = {};
    if (m1max_ior_snapshot(sc, &sn) != 0) {
        m1max_sense_destroy(sc);
        std::fprintf(stderr, "SELFTEST FAIL: m1max_ior_snapshot\n");
        return 1;
    }
    m1max_sense_destroy(sc);
    telem = "OK";
#endif
    std::printf("SELFTEST PASS: s1b_ane_runner HAVE_M1MAX_SENSE=%d h256_bent4_ortho=256I rna_rne_scalar=OK telemetry=%s.\n",
                HAVE_M1MAX_SENSE, telem);
    return 0;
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

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc == 2 && std::strcmp(argv[1], "--selftest") == 0) {
            return run_selftest();
        }
        if (argc != 7) {
            std::fprintf(stderr, "Usage: %s --selftest | <model.mlmodelc> <cpuAndNE|cpuOnly> <C_probe> <iters> <X_in.f16> <Y_probe_out.f16>\n", argv[0]);
            return 1;
        }
        NSString *modelPath = [NSString stringWithUTF8String:argv[1]];
        NSString *unitsStr  = [NSString stringWithUTF8String:argv[2]];
        int c_probe = 0;
        int iters   = 0;
        std::string xPath = argv[5];
        std::string yPath = argv[6];
        if (!parse_pos_int(argv[3], 65536, c_probe) || !parse_pos_int(argv[4], 100000, iters)) {
            std::fprintf(stderr, "ERROR: c_probe (1..65536) and iters (1..100000) must be valid positive integers\n");
            return 1;
        }

        MLModelConfiguration *cfg = [[MLModelConfiguration alloc] init];
        if ([unitsStr isEqualToString:@"cpuAndNE"]) cfg.computeUnits = MLComputeUnitsCPUAndNeuralEngine;
        else if ([unitsStr isEqualToString:@"cpuOnly"]) cfg.computeUnits = MLComputeUnitsCPUOnly;
        else { std::fprintf(stderr, "ERROR: bad units %s\n", argv[2]); return 1; }

        NSURL *url = [NSURL fileURLWithPath:modelPath];
        NSDictionary *planDict = inspect_compute_plan(url, cfg);

        NSError *err = nil;
        MLModel *model = [MLModel modelWithContentsOfURL:url configuration:cfg error:&err];
        if (!model) {
            std::fprintf(stderr, "ERROR: load model: %s\n", [[err description] UTF8String]);
            return 1;
        }

        MLFeatureDescription *inDesc = model.modelDescription.inputDescriptionsByName[@"x"];
        MLMultiArrayConstraint *inC = inDesc.multiArrayConstraint;
        NSInteger C_in = [inC.shape[1] integerValue];
        NSInteger S    = [inC.shape[3] integerValue];
        MLMultiArray *inArr = [[MLMultiArray alloc] initWithShape:inC.shape dataType:inC.dataType error:&err];
        if (!inArr) { std::fprintf(stderr, "ERROR: inArr alloc failed\n"); return 1; }

        std::vector<uint16_t> x_host((size_t)C_in * (size_t)S);
        {
            std::ifstream ifs(xPath, std::ios::binary);
            if (!ifs) { std::fprintf(stderr, "ERROR: open %s\n", xPath.c_str()); return 1; }
            ifs.read((char *)x_host.data(), (std::streamsize)(x_host.size() * 2u));
            char extra = 0;
            if ((size_t)ifs.gcount() != x_host.size() * 2u || ifs.read(&extra, 1)) {
                std::fprintf(stderr, "ERROR: exact byte size mismatch on %s\n", xPath.c_str());
                return 1;
            }
        }

        const uint16_t *xh_ptr = x_host.data();
        __block NSArray<NSNumber *> *inStrides = nil;
        [inArr getMutableBytesWithHandler:^(void *mutableBytes, NSInteger size, NSArray<NSNumber *> *strides) {
            (void)size;
            inStrides = strides;
            uint16_t *dst = (uint16_t *)mutableBytes;
            NSInteger sC = [strides[1] integerValue];
            NSInteger sW = [strides[3] integerValue];
            for (NSInteger c = 0; c < C_in; ++c) {
                for (NSInteger w = 0; w < S; ++w) {
                    dst[c * sC + w * sW] = xh_ptr[(size_t)c * (size_t)S + (size_t)w];
                }
            }
        }];

        MLDictionaryFeatureProvider *prov = [[MLDictionaryFeatureProvider alloc]
            initWithDictionary:@{@"x": [MLFeatureValue featureValueWithMultiArray:inArr]} error:&err];
        if (!prov) { std::fprintf(stderr, "ERROR: provider failed\n"); return 1; }

        MLPredictionOptions *predOpts = [[MLPredictionOptions alloc] init];
        NSMutableDictionary<NSString *, id> *outBackings = [NSMutableDictionary dictionary];
        NSString *outName = nil;
        NSInteger expected_C_out = 0;
        NSInteger expected_S_out = 0;
        for (NSString *nm in model.modelDescription.outputDescriptionsByName) {
            MLFeatureDescription *fd = model.modelDescription.outputDescriptionsByName[nm];
            if (fd.type == MLFeatureTypeMultiArray) {
                outName = nm;
                NSArray<NSNumber *> *os = fd.multiArrayConstraint.shape;
                if (os.count >= 4) {
                    expected_C_out = [os[1] integerValue];
                    expected_S_out = [os[3] integerValue];
                }
                MLMultiArray *oa = [[MLMultiArray alloc] initWithShape:fd.multiArrayConstraint.shape
                                                              dataType:fd.multiArrayConstraint.dataType error:&err];
                if (oa) outBackings[nm] = oa;
            }
        }
        if (!outName || expected_C_out <= 0 || (NSInteger)c_probe > expected_C_out || expected_S_out != S) {
            std::fprintf(stderr, "ERROR: c_probe=%d exceeds model output channels C_out=%ld or S mismatch (%ld != %ld)\n",
                         c_probe, (long)expected_C_out, (long)expected_S_out, (long)S);
            return 1;
        }
        predOpts.outputBackings = outBackings;

        id<MLFeatureProvider> out = nil;
        for (int w = 0; w < 2; ++w) {
            out = [model predictionFromFeatures:prov options:predOpts error:&err];
            if (!out) { std::fprintf(stderr, "ERROR: warmup failed: %s\n", [[err description] UTF8String]); return 1; }
        }

        double ane_dcs_rd_kib = -1.0, ane_fab_rd_kib = -1.0, cpu_dcs_rd_kib = -1.0;
        int64_t ane_dcs_rd_total = -1;
#if HAVE_M1MAX_SENSE
        m1max_sense_ctx_t *sense = m1max_sense_create();
        m1max_ior_snapshot_t s0 = {}, s1 = {};
        if (sense) m1max_ior_snapshot(sense, &s0);
#endif
        for (int it = 0; it < iters; ++it) {
            out = [model predictionFromFeatures:prov options:predOpts error:&err];
            if (!out) {
                std::fprintf(stderr, "ERROR: iter failed\n");
#if HAVE_M1MAX_SENSE
                m1max_sense_destroy(sense);
#endif
                return 1;
            }
        }
#if HAVE_M1MAX_SENSE
        if (sense) {
            m1max_ior_snapshot(sense, &s1);
            m1max_ior_delta_t d = {};
            m1max_ior_compute_delta(&s0, &s1, (int64_t)iters, &d);
            ane_dcs_rd_total = d.ane0_dcs_rd_bytes;
            ane_dcs_rd_kib = ((double)d.ane0_dcs_rd_bytes / (double)std::max(iters, 1)) / 1024.0;
            ane_fab_rd_kib = ((double)d.ane0_fabric_rd_bytes / (double)std::max(iters, 1)) / 1024.0;
            cpu_dcs_rd_kib = ((double)d.cpu_dcs_rd_bytes / (double)std::max(iters, 1)) / 1024.0;
            m1max_sense_destroy(sense);
        }
#endif

        MLMultiArray *outArr = [out featureValueForName:outName].multiArrayValue;
        NSArray<NSNumber *> *outStrides = outArr.strides;
        NSInteger C_out = [outArr.shape[1] integerValue];
        NSInteger S_out = [outArr.shape[3] integerValue];
        if ((NSInteger)c_probe > C_out || S_out != S) {
            std::fprintf(stderr, "ERROR: runtime output shape mismatch (c_probe=%d, C_out=%ld, S_out=%ld, S=%ld)\n",
                         c_probe, (long)C_out, (long)S_out, (long)S);
            return 1;
        }
        std::vector<uint16_t> y_probe((size_t)c_probe * (size_t)S, 0);
        uint16_t *yp_ptr = y_probe.data();
        __block int64_t anchor_nonfin = 0;
        [outArr getBytesWithHandler:^(const void *bytes, NSInteger size) {
            (void)size;
            const uint16_t *src = (const uint16_t *)bytes;
            NSInteger sC = [outStrides[1] integerValue];
            NSInteger sW = [outStrides[3] integerValue];
            for (NSInteger c = 0; c < c_probe; ++c) {
                for (NSInteger w = 0; w < S; ++w) {
                    yp_ptr[(size_t)c * (size_t)S + (size_t)w] = src[c * sC + w * sW];
                }
            }
            for (NSInteger c = c_probe; c < C_out; ++c) {
                for (NSInteger w = 0; w < S; ++w) {
                    uint16_t bits = src[c * sC + w * sW];
                    if ((bits & 0x7C00u) == 0x7C00u) anchor_nonfin++;
                }
            }
        }];

        {
            std::ofstream ofs(yPath, std::ios::binary);
            ofs.write((const char *)y_probe.data(), (std::streamsize)(y_probe.size() * 2u));
            if (!ofs) { std::fprintf(stderr, "ERROR: write %s failed\n", yPath.c_str()); return 1; }
        }

        NSDictionary *res = @{
            @"have_m1max_sense": @(HAVE_M1MAX_SENSE),
            @"units": unitsStr,
            @"iters": @(iters),
            @"in_shape": inArr.shape,
            @"in_strides": inStrides ?: @[],
            @"out_shape": outArr.shape,
            @"out_strides": outStrides ?: @[],
            @"anchor_nonfinite": @(anchor_nonfin),
            @"compute_plan": planDict,
            @"ane0_dcs_rd_kib_per_iter": @(ane_dcs_rd_kib),
            @"ane0_fabric_rd_kib_per_iter": @(ane_fab_rd_kib),
            @"cpu_dcs_rd_kib_per_iter": @(cpu_dcs_rd_kib),
            @"ane0_dcs_rd_total_bytes": @(ane_dcs_rd_total),
        };
        NSData *js = [NSJSONSerialization dataWithJSONObject:res options:NSJSONWritingSortedKeys error:&err];
        fwrite(js.bytes, 1, js.length, stdout);
        printf("\n");
        return 0;
    }
}
