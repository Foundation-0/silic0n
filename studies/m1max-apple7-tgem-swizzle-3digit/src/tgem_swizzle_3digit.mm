/*
 * tgem_swizzle_3digit.mm
 *
 * Wave-6/7 Study: Live M1 Max Apple7 Metal TGEM 3-Digit SRAM Swizzle Benchmark & Falsification
 * Evaluates Foundation-0/silic0n#11's 3-digit odd-radix swizzle:
 *     bank(x) = (x + 23*(x >> 5) + 31*(x >> 10)) & 31
 * its source-level ushort shift-subtract form (d1=(x>>5)&31, d2=(x>>10)&31, (x-((d1<<3)+d1)-d2)&31)
 * and ushort multiply-add form, plus Foundation-0/silic0n#12's SoA 256B/512B vs packed AoS 264B
 * layouts, plus zero-padding rectangular XOR p(r,c) = 512*r + (c ^ (2*r)) on 16x512, against
 * linear, row padding (+1/+2/+4), 2D-XOR, 3D-XOR, and symmetric hoisted/precomputed controls.
 *
 * Structure:
 *   Part E (Exact):
 *     - Exhaustive CPU + GPU bit-exact equivalence over x in [0..32767] (0 mismatches, CB status checked)
 *     - Unified exhaustive 1024x1024 conflict sweep across ALL 5 swizzles (32-lane & 16-lane)
 *       plus explicit base=0 vs unaligned power-of-two witnesses and 16x512 rect_xor_2r 32-bank proof
 *     - Bit-exact functional verification across ALL tiles (0 mismatches) on all 4 transpose shapes
 *   Experiment 1 (tgem_bank_law_apple7.csv):
 *     - Zero-broadcast K-way conflict ladder (K=1..32, all 32 distinct addresses/instr)
 *     - Separate explicit broadcast controls (32x, 16x, 8x, 8B-pair)
 *     - Matched-scalar ILP-4 crossbar overlap (+0,+1024,+2048,+3072 vs +0,+1025,+2050,+3075)
 *       separated cleanly from compiler-merged contiguous uint4 (+0,+1,+2,+3)
 *     - Race-free 4-SIMDgroup volatile store stride ladder (disjoint 2048-word slices/SIMDgroup)
 *     - Element-width stride matrix (ushort 2B, uint 4B, uint2 8B, uint4 16B)
 *   Experiment 2 (tgem_swizzle_grid.csv + tgem_silic0n12_aos_soa.csv):
 *     - 11 specialized branch-free swizzles (incl. u16sub, u16mad, xor_2d_precomp, swizzle_3d_precomp)
 *       x 17 strides across:
 *         (A) tput_repeat_ilp4 (repeated word/lane, zero cross-bank rotation, exact base=0 conflict)
 *         (B) lat_dep_adv8     (TRUE advancing 8-hop pointer chase via bit0=1, step=(step+1)&7,
 *                               +step*1024 preserving bank-conflict multiplicity across all arms!)
 *         (C) tput_ilp4_rot    (+0,+32,+64,+96 with exact 4-offset mean/max conflict logged!)
 *     - Direct silic0n#12 SoA 256B (s=64), SoA 512B (s=128), AoS 264B (s=66), and s=33 comparison
 *   Experiment 3 (tgem_tile_kernels.csv + tgem_reuse_sweep.csv):
 *     - Real dynamic-TGEM (setThreadgroupMemoryLength:) functionally verified transposes where ALL
 *       4 shapes (32x32, 64x64, 32x128, 16x512) perform genuine row-write -> col-read exchange
 *       every round and verify 100% of tiles bit-for-bit after timed runs!
 *     - Symmetric hoisted controls (xor_2d_precomp, xor_3d_precomp, swizzle_3d_precomp,
 *       rect_xor_2r_precomp) + realistic reuse-distance sweep (rounds in {1, 2, 4, 8, 32})!
 *     - Sustained >=50 ms IOReport windows (<=54 CBs) + strict Tick-2 AppleSMC PHPC+PMVR rail check.
 */

#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#ifndef HAVE_M1MAX_SENSE
#define HAVE_M1MAX_SENSE 1
#endif

#if HAVE_M1MAX_SENSE
#include "m1max_sense.h"
#else
typedef struct m1max_sense_ctx m1max_sense_ctx_t;
typedef struct { int unused; } m1max_ior_snapshot_t;
typedef struct {
    double duration_s;
    int64_t gfx_dcs_rd_bytes;
    int64_t gfx_dcs_wr_bytes;
    int64_t gpu_energy_nj;
    double gpu_avg_watts;
    double gpuph_weighted_mhz;
    double gpuph_active_duty;
    double gpuph_p6_active_fraction;
    int32_t gpuph_p6_locked;
} m1max_ior_delta_t;
static inline m1max_sense_ctx_t *m1max_sense_create(void) { return nullptr; }
static inline void m1max_sense_destroy(m1max_sense_ctx_t *c) { (void)c; }
static inline int m1max_ior_snapshot(m1max_sense_ctx_t *c, m1max_ior_snapshot_t *o) {
    (void)c;
    if (o) memset(o, 0, sizeof(*o));
    return -1;
}
static inline int m1max_ior_compute_delta(const m1max_ior_snapshot_t *a,
                                          const m1max_ior_snapshot_t *b,
                                          int64_t t,
                                          m1max_ior_delta_t *o) {
    (void)a; (void)b; (void)t;
    if (o) memset(o, 0, sizeof(*o));
    return -1;
}
static inline uint64_t m1max_read_cntfrq(void) {
    uint64_t f = 0;
    __asm__ __volatile__("mrs %0, cntfrq_el0" : "=r"(f));
    return f ? f : 24000000ULL;
}
#endif

static inline uint64_t read_cntvct_ser(void) {
    uint64_t v = 0;
    __asm__ __volatile__("isb\n\tmrs %0, cntvct_el0\n\tisb" : "=r"(v) :: "memory");
    return v;
}

static bool check_cb_ok(id<MTLCommandBuffer> cb, const char *label) {
    if ([cb status] != MTLCommandBufferStatusCompleted) {
        NSError *e = [cb error];
        fprintf(stderr, "ERROR: Metal CB failed (%s): status=%ld err=%s\n",
                label, (long)[cb status], e ? [[e localizedDescription] UTF8String] : "nil");
        return false;
    }
    return true;
}

/* ---------- Tick-2 Synchronized AppleSMC Rail Power Tracker (Strict PHPC + PMVR!) ---------- */

struct SmcPowerReading {
    double phpc_w = 0.0;
    double pmvr_w = 0.0;
    double soc_compute_w = 0.0;
    int valid = 0;
};

struct SmcTickTracker {
    uint32_t last_raw = 0u;
    int ticks_seen = 0;
    SmcPowerReading reading;
};

static SmcTickTracker smc_tracker_start(m1max_sense_ctx_t *sense) {
    SmcTickTracker tr;
#if HAVE_M1MAX_SENSE
    if (sense) {
        float v = 0.0f;
        (void)m1max_smc_read_f32(sense, "PHPC", &v, &tr.last_raw);
    }
#else
    (void)sense;
#endif
    return tr;
}

static bool smc_tracker_poll(m1max_sense_ctx_t *sense, SmcTickTracker &tr) {
#if HAVE_M1MAX_SENSE
    if (!sense) return true;
    float phpc = 0.0f;
    uint32_t raw = 0u;
    if (m1max_smc_read_f32(sense, "PHPC", &phpc, &raw) == 0 && std::isfinite(phpc) && phpc > 0.0f) {
        if (raw != tr.last_raw) {
            tr.last_raw = raw;
            tr.ticks_seen++;
            if (tr.ticks_seen >= 2) {
                float pmvr = 0.0f;
                /* Strict: BOTH PHPC and PMVR must succeed and be positive finite rails! */
                if (m1max_smc_read_f32(sense, "PMVR", &pmvr, nullptr) == 0 &&
                    std::isfinite(pmvr) && pmvr > 0.0f) {
                    tr.reading = {(double)phpc, (double)pmvr, (double)phpc + (double)pmvr, 1};
                    return true;
                }
            }
        }
    }
    return false;
#else
    (void)sense; (void)tr;
    return true;
#endif
}

/* ---------- Metal Shader Library ---------- */

static NSString *const kMetalSource = @R"(
#include <metal_stdlib>
using namespace metal;

constant uint SW_MODE  [[function_constant(0)]];
constant uint LAW_MODE [[function_constant(1)]];

/* P6 warmup kernel (~10.0 TFLOPS @ 1296 MHz on 32c M1 Max) */
kernel void p6_ref_fma(device float *out [[buffer(0)]],
                       constant uint &iters [[buffer(1)]],
                       uint tid [[thread_position_in_grid]]) {
    float a = 1.0000001f + float(tid & 31u) * 1e-7f;
    float b = 0.9999999f;
    float c0 = 0.1f, c1 = 0.2f, c2 = 0.3f, c3 = 0.4f;
    float c4 = 0.5f, c5 = 0.6f, c6 = 0.7f, c7 = 0.8f;
    for (uint i = 0; i < iters; ++i) {
        #pragma unroll
        for (int u = 0; u < 8; ++u) {
            c0 = fma(c0, a, b); c1 = fma(c1, a, b);
            c2 = fma(c2, a, b); c3 = fma(c3, a, b);
            c4 = fma(c4, a, b); c5 = fma(c5, a, b);
            c6 = fma(c6, a, b); c7 = fma(c7, a, b);
        }
    }
    if (tid < 256u) out[tid] = c0 + c1 + c2 + c3 + c4 + c5 + c6 + c7;
}

/* ---------- Exact 1D Swizzle Address Mappers (Compile-Time Specialized via SW_MODE) ----------
 *  0: linear            (x & 8191)
 *  1: pad_p1            (r*33 + c, r=(x>>5)&127, c=x&31; wraps at 4,096 logical words)
 *  2: pad_p2            (r*34 + c, r=(x>>5)&127, c=x&31; wraps at 4,096 logical words)
 *  3: pad_p4            (r*36 + c, r=(x>>5)&127, c=x&31; wraps at 4,096 logical words)
 *  4: xor_2d            ((xm & ~31) | ((xm ^ (xm>>5)) & 31))
 *  5: xor_3d            ((xm & ~31) | ((xm ^ (xm>>5) ^ (xm>>10)) & 31))
 *  6: swizzle_3d_int32  ((xm & ~31) | ((xm + 23*(xm>>5) + 31*(xm>>10)) & 31))
 *  7: swizzle_3d_u16sub (source shift-sub ushort; Apple Metal backend may fold to 16-bit imadd)
 *  8: swizzle_3d_u16mad (explicit 16-bit ushort multiply-add control)
 *  9: xor_2d_precomp    (hoisted xor_2d control, symmetric with swizzle_3d_precomp!)
 * 10: swizzle_3d_precomp (hoisted 3-digit swizzle control)
 */
inline uint map_swizzle_u32(uint x, uint mode) {
    if (mode == 0u) {
        return x & 8191u;
    } else if (mode == 1u) {
        uint r = (x >> 5) & 127u;
        return (r << 5) + r + (x & 31u);
    } else if (mode == 2u) {
        uint r = (x >> 5) & 127u;
        return (r << 5) + (r << 1) + (x & 31u);
    } else if (mode == 3u) {
        uint r = (x >> 5) & 127u;
        return (r << 5) + (r << 2) + (x & 31u);
    } else if (mode == 4u || mode == 9u) {
        uint xm = x & 8191u;
        return (xm & ~31u) | ((xm ^ (xm >> 5)) & 31u);
    } else if (mode == 5u) {
        uint xm = x & 8191u;
        return (xm & ~31u) | ((xm ^ (xm >> 5) ^ (xm >> 10)) & 31u);
    } else if (mode == 6u) {
        uint xm = x & 8191u;
        uint bank = (xm + 23u * (xm >> 5) + 31u * (xm >> 10)) & 31u;
        return (xm & ~31u) | bank;
    } else if (mode == 8u) {
        ushort xm = ushort(x & 8191u);
        ushort d1 = (xm >> 5) & ushort(31);
        ushort d2 = (xm >> 10) & ushort(31);
        ushort bank = (xm + ushort(23) * d1 + ushort(31) * d2) & ushort(31);
        return uint((xm & ushort(~31)) | bank);
    } else {
        ushort xm = ushort(x & 8191u);
        ushort d1 = (xm >> 5) & ushort(31);
        ushort d2 = (xm >> 10) & ushort(31);
        ushort bank = (xm - ((d1 << 3) + d1) - d2) & ushort(31);
        return uint((xm & ushort(~31)) | bank);
    }
}

/* Part E GPU equivalence proof across x in [0..32767] */
kernel void verify_3digit_equiv_gpu(device atomic_uint *mismatches [[buffer(0)]],
                                    uint tid [[thread_position_in_grid]]) {
    if (tid >= 32768u) return;
    uint x = tid;
    uint b_i32 = (x + 23u * (x >> 5) + 31u * (x >> 10)) & 31u;
    ushort xs = ushort(x);
    ushort d1 = (xs >> 5) & ushort(31);
    ushort d2 = (xs >> 10) & ushort(31);
    uint b_u16_sub = uint((xs - ((d1 << 3) + d1) - d2) & ushort(31));
    uint b_u16_mad = uint((xs + ushort(23) * d1 + ushort(31) * d2) & ushort(31));
    ushort q = xs >> 5;
    ushort r = xs >> 10;
    uint b_u16_dir = uint((xs - (q << 3) - q - r) & ushort(31));
    if (b_i32 != b_u16_sub || b_i32 != b_u16_mad || b_i32 != b_u16_dir) {
        atomic_fetch_add_explicit(mismatches, 1u, memory_order_relaxed);
    }
}

/* ---------- EXPERIMENT 1: Confound-Free Apple7 TGEM Hardware Bank-Law Tomography ----------
 * LAW_MODE:
 *   0: Zero-broadcast ADJACENT-bank K-way ladder (K = param0 in {1,2,4,8,16,32}):
 *        nb = 32 / K; bank = lane & (nb - 1); slot = lane / nb; base = slot*32 + bank.
 *        Active banks are adjacent (0..nb-1), 32 DISTINCT addresses per instruction (0 broadcast).
 *        Compare against spaced-bank zero-broadcast loads in LAW_MODE 12 (u32_s4/s8/s16).
 *   1: Bank-0 broadcast control (W = param0 in {1,2,4,8,16,32} unique words on bank 0):
 *        base = (lane % W) * 32 -> 32/W-fold broadcast on bank 0.
 *   2: cross16_same_bank: lane i & i+16 hit same bank mod 32, 32 distinct addresses (2-way, 0 bcast)
 *   3: cross8_same_bank:  4 lanes per bank across quarter-warps, 32 distinct addresses (4-way, 0 bcast)
 *   4: intra16_split2:    lanes 0..15 hit bank 0, lanes 16..31 hit bank 1, 32 distinct addresses (16-way)
 *   5: broadcast_all32:   all 32 lanes read identical word (32x broadcast)
 *   6: pair_8b_diff_4b:   even lanes read word 0, odd lanes read word 1 (16x broadcast x 2 banks)
 *   7: ilp4_same_bank0:        4 non-contiguous SCALAR loads (+0,+1024,+2048,+3072) all bank 0
 *   8: ilp4_disjoint_4_scalar: 4 non-contiguous SCALAR loads (+0,+1025,+2050,+3075) on 4 disjoint banks!
 *                              4100-byte spacing prevents uint4 vector load merging!
 *   9: ilp4_contig_vec4:       4 contiguous loads (+0,+1,+2,+3) -> compiler-vectorized uint4 control
 *  10: store_stride_4B_clean:  RACE-FREE 4-SIMDgroup volatile stores (128 thr/TG; sg owns [sg*2048..+2047]
 *                              = 2 disjoint 1024-word sub-slices per sg; 0 inter/intra-sg write races!)
 *  11: load_stride_u16:   16-bit ushort loads at addr = (lane * param0) & 16383
 *  12: load_stride_u32:   32-bit uint loads   at addr = (lane * param0) & 8191
 *  13: load_stride_u64:   64-bit uint2 loads  at addr = (lane * param0) & 4095
 *  14: load_stride_u128: 128-bit uint4 loads  at addr = (lane * param0) & 2047
 */
kernel void tgem_bank_law(device const uint *init_data [[buffer(0)]],
                          device uint *out             [[buffer(1)]],
                          constant uint &param0        [[buffer(2)]],
                          constant uint &iters         [[buffer(3)]],
                          uint tid                     [[thread_position_in_grid]],
                          uint ltid                    [[thread_index_in_threadgroup]],
                          uint lane                    [[thread_index_in_simdgroup]]) {
    threadgroup uint smem[8192];
    const uint tg_thr = (LAW_MODE == 10u) ? 128u : 256u;
    for (uint i = ltid; i < 8192u; i += tg_thr) {
        smem[i] = init_data[i];
    }
    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint a0 = 0u, a1 = 0u, a2 = 0u, a3 = 0u;
    if (LAW_MODE == 0u) {
        /* TRUE ZERO-BROADCAST K-way ladder (32 distinct words for EVERY K in {1,2,4,8,16,32}) */
        uint nb = 32u / param0;
        uint bank = lane & (nb - 1u);
        uint slot = lane / nb;
        uint base = slot * 32u + bank;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 1u) {
        /* Explicit broadcast control: W distinct words on bank 0 (32/W broadcast factor) */
        uint base = (lane % param0) * 32u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 2u) {
        uint base = (lane & 15u) + ((lane >> 4) * 32u);
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 3u) {
        uint base = (lane & 7u) + ((lane >> 3) * 32u);
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 4u) {
        uint base = (lane < 16u) ? (lane * 32u) : (((lane - 16u) * 32u) + 1u);
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 5u) {
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[hi + 0u];
            a1 ^= smem[hi + 1024u];
            a2 ^= smem[hi + 2048u];
            a3 ^= smem[hi + 3072u];
        }
    } else if (LAW_MODE == 6u) {
        uint base = lane & 1u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[base + hi + 0u];
            a1 ^= smem[base + hi + 1024u];
            a2 ^= smem[base + hi + 2048u];
            a3 ^= smem[base + hi + 3072u];
        }
    } else if (LAW_MODE == 7u) {
        /* 4 non-contiguous scalar loads ALL hitting bank 0 (stride 32) */
        uint base = (lane * 32u) & 8191u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 8u) {
        /* 4 non-contiguous scalar loads hitting 4 DISJOINT banks {0,1,2,3} (+1025 word spacing -> NO uint4 merge!) */
        uint base = (lane * 32u) & 8191u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1025u) & 8191u];
            a2 ^= smem[(base + hi + 2050u) & 8191u];
            a3 ^= smem[(base + hi + 3075u) & 8191u];
        }
    } else if (LAW_MODE == 9u) {
        /* Contiguous +0,+1,+2,+3 control (compiler merges into 1x uint4 load!) */
        uint base = (lane * 32u) & 8191u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u) & 8191u];
            a1 ^= smem[(base + hi + 1u) & 8191u];
            a2 ^= smem[(base + hi + 2u) & 8191u];
            a3 ^= smem[(base + hi + 3u) & 8191u];
        }
    } else if (LAW_MODE == 10u) {
        /* 100% RACE-FREE TGEM store stride probe: 4 SIMDgroups (128 thr/TG), each owns [sg*2048..sg*2048+2047] */
        threadgroup volatile uint *vsmem = (threadgroup volatile uint *)smem;
        uint sg = ltid >> 5; /* 0..3 */
        uint off = (lane * param0) & 1023u; /* 32 distinct words for every param0 in {1,2,4,8,16,32} */
        uint base0 = sg * 2048u + off;
        uint base1 = base0 + 1024u;
        for (uint it = 0; it < iters; ++it) {
            uint v = it + ltid;
            vsmem[base0] = v;
            vsmem[base1] = v ^ 1u;
            vsmem[base0] = v ^ 2u;
            vsmem[base1] = v ^ 3u;
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        a0 = smem[base0] ^ smem[base1];
    } else if (LAW_MODE == 11u) {
        threadgroup ushort *sm16 = (threadgroup ushort *)smem;
        uint base = (lane * param0) & 16383u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 13;
            a0 ^= uint(sm16[(base + hi + 0u)    & 16383u]);
            a1 ^= uint(sm16[(base + hi + 2048u) & 16383u]);
            a2 ^= uint(sm16[(base + hi + 4096u) & 16383u]);
            a3 ^= uint(sm16[(base + hi + 6144u) & 16383u]);
        }
    } else if (LAW_MODE == 12u) {
        uint base = (lane * param0) & 8191u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 12;
            a0 ^= smem[(base + hi + 0u)    & 8191u];
            a1 ^= smem[(base + hi + 1024u) & 8191u];
            a2 ^= smem[(base + hi + 2048u) & 8191u];
            a3 ^= smem[(base + hi + 3072u) & 8191u];
        }
    } else if (LAW_MODE == 13u) {
        threadgroup uint2 *sm64 = (threadgroup uint2 *)smem;
        uint base = (lane * param0) & 4095u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 11;
            uint2 v0 = sm64[(base + hi + 0u)    & 4095u];
            uint2 v1 = sm64[(base + hi + 512u)  & 4095u];
            uint2 v2 = sm64[(base + hi + 1024u) & 4095u];
            uint2 v3 = sm64[(base + hi + 1536u) & 4095u];
            a0 ^= v0.x ^ v0.y; a1 ^= v1.x ^ v1.y; a2 ^= v2.x ^ v2.y; a3 ^= v3.x ^ v3.y;
        }
    } else if (LAW_MODE == 14u) {
        threadgroup uint4 *sm128 = (threadgroup uint4 *)smem;
        uint base = (lane * param0) & 2047u;
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 1u) << 10;
            uint4 v0 = sm128[(base + hi + 0u)   & 2047u];
            uint4 v1 = sm128[(base + hi + 256u) & 2047u];
            uint4 v2 = sm128[(base + hi + 512u) & 2047u];
            uint4 v3 = sm128[(base + hi + 768u) & 2047u];
            a0 ^= v0.x ^ v0.y ^ v0.z ^ v0.w;
            a1 ^= v1.x ^ v1.y ^ v1.z ^ v1.w;
            a2 ^= v2.x ^ v2.y ^ v2.z ^ v2.w;
            a3 ^= v3.x ^ v3.y ^ v3.z ^ v3.w;
        }
    }
    if (tid < 256u) out[tid] = a0 ^ a1 ^ a2 ^ a3;
}

/* ---------- EXPERIMENT 2: Swizzle Grid (Repeat-Word ILP-4, Advancing 8-Hop Lat, Rotated ILP-4) ---------- */

/* Repeated-word ILP-4 throughput: init_data_even has bit0==0 -> all 4 streams hit exact (stride, base=0)
 * conflict with zero artificial cross-bank rotation. Symmetric hoisted controls (9=xor2_pre, 10=3d_pre). */
kernel void swizzle_tput_repeat_ilp4(device const uint *init_even [[buffer(0)]],
                                     device uint *out             [[buffer(1)]],
                                     constant uint &stride        [[buffer(2)]],
                                     constant uint &base_off      [[buffer(3)]],
                                     constant uint &iters         [[buffer(4)]],
                                     uint tid                     [[thread_position_in_grid]],
                                     uint ltid                    [[thread_index_in_threadgroup]],
                                     uint lane                    [[thread_index_in_simdgroup]]) {
    threadgroup uint smem[8192];
    for (uint i = ltid; i < 8192u; i += 256u) smem[i] = init_even[i];
    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint a0 = 0u, a1 = 0u, a2 = 0u, a3 = 0u;
    uint s0 = 0u, s1 = 0u, s2 = 0u, s3 = 0u;
    uint lb = base_off + lane * stride;
    if (SW_MODE == 9u || SW_MODE == 10u) {
        uint p0 = map_swizzle_u32(lb, (SW_MODE == 9u) ? 4u : 7u);
        for (uint it = 0; it < iters; ++it) {
            uint v0 = smem[(p0 + s0) & 8191u]; s0 = (v0 & 1u); a0 ^= v0;
            uint v1 = smem[(p0 + s1) & 8191u]; s1 = (v1 & 1u); a1 ^= v1;
            uint v2 = smem[(p0 + s2) & 8191u]; s2 = (v2 & 1u); a2 ^= v2;
            uint v3 = smem[(p0 + s3) & 8191u]; s3 = (v3 & 1u); a3 ^= v3;
        }
    } else {
        for (uint it = 0; it < iters; ++it) {
            uint v0 = smem[map_swizzle_u32(lb + s0, SW_MODE)]; s0 = (v0 & 1u); a0 ^= v0;
            uint v1 = smem[map_swizzle_u32(lb + s1, SW_MODE)]; s1 = (v1 & 1u); a1 ^= v1;
            uint v2 = smem[map_swizzle_u32(lb + s2, SW_MODE)]; s2 = (v2 & 1u); a2 ^= v2;
            uint v3 = smem[map_swizzle_u32(lb + s3, SW_MODE)]; s3 = (v3 & 1u); a3 ^= v3;
        }
    }
    if (tid < 256u) out[tid] = a0 ^ a1 ^ a2 ^ a3;
}

/* TRUE advancing 8-hop dependent pointer chase: init_odd has bit0 == 1, so step genuinely advances
 * 0->1->2->3->4->5->6->7->0 on EVERY hop! Shifting by (step << 10) (+0,+1024,...,+7168) visits
 * 8 distinct 1,024-word regions on 8,192-word swizzles (4 distinct regions on 4,096-word padded
 * arms) and preserves base-0 conflict ways on 181/187 grid rows (varying across hops on xor_3d at
 * strides 66, 744, 992 and in-loop 3-digit arms at stride 744). Symmetric hoisted controls
 * (9=xor2_pre, 10=3d_pre) apply the same (step << 10) offset inside the inner loop. */
kernel void swizzle_lat_dep_adv8(device const uint *init_odd [[buffer(0)]],
                                 device uint *out            [[buffer(1)]],
                                 constant uint &stride       [[buffer(2)]],
                                 constant uint &base_off     [[buffer(3)]],
                                 constant uint &iters        [[buffer(4)]],
                                 uint tid                    [[thread_position_in_grid]],
                                 uint ltid                   [[thread_index_in_threadgroup]],
                                 uint lane                   [[thread_index_in_simdgroup]]) {
    threadgroup uint smem[8192];
    for (uint i = ltid; i < 8192u; i += 128u) smem[i] = init_odd[i];
    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint lb = base_off + lane * stride;
    uint step = 0u, acc = 0u;
    if (SW_MODE == 9u || SW_MODE == 10u) {
        uint p0 = map_swizzle_u32(lb, (SW_MODE == 9u) ? 4u : 7u);
        for (uint it = 0; it < iters; ++it) {
            #pragma unroll
            for (int u = 0; u < 8; ++u) {
                uint v = smem[(p0 + (step << 10)) & 8191u];
                step = (step + (v & 1u)) & 7u;
                acc ^= v;
            }
        }
    } else {
        for (uint it = 0; it < iters; ++it) {
            #pragma unroll
            for (int u = 0; u < 8; ++u) {
                uint v = smem[map_swizzle_u32(lb + (step << 10), SW_MODE)];
                step = (step + (v & 1u)) & 7u;
                acc ^= v;
            }
        }
    }
    if (tid < 256u) out[tid] = acc + step;
}

/* Rotated ILP-4 (+0,+32,+64,+96) with per-iter base shift: (it & 7) << 7 (128 words) in-loop,
 * and (it & 7) << 10 (1,024 words) on hoisted controls (9=xor2_pre, 10=3d_pre). */
kernel void swizzle_tput_ilp4_rot(device const uint *init_odd [[buffer(0)]],
                                  device uint *out            [[buffer(1)]],
                                  constant uint &stride       [[buffer(2)]],
                                  constant uint &base_off     [[buffer(3)]],
                                  constant uint &iters        [[buffer(4)]],
                                  uint tid                    [[thread_position_in_grid]],
                                  uint ltid                   [[thread_index_in_threadgroup]],
                                  uint lane                   [[thread_index_in_simdgroup]]) {
    threadgroup uint smem[8192];
    for (uint i = ltid; i < 8192u; i += 256u) smem[i] = init_odd[i];
    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint a0 = 0u, a1 = 0u, a2 = 0u, a3 = 0u;
    uint lb = base_off + lane * stride;
    if (SW_MODE == 9u || SW_MODE == 10u) {
        uint base_mode = (SW_MODE == 9u) ? 4u : 7u;
        uint p0 = map_swizzle_u32(lb + 0u,  base_mode);
        uint p1 = map_swizzle_u32(lb + 32u, base_mode);
        uint p2 = map_swizzle_u32(lb + 64u, base_mode);
        uint p3 = map_swizzle_u32(lb + 96u, base_mode);
        for (uint it = 0; it < iters; ++it) {
            uint hi = (it & 7u) << 10;
            a0 ^= smem[(p0 + hi) & 8191u];
            a1 ^= smem[(p1 + hi) & 8191u];
            a2 ^= smem[(p2 + hi) & 8191u];
            a3 ^= smem[(p3 + hi) & 8191u];
        }
    } else {
        for (uint it = 0; it < iters; ++it) {
            uint s = (it & 7u) << 7;
            a0 ^= smem[map_swizzle_u32(lb + s + 0u,  SW_MODE)];
            a1 ^= smem[map_swizzle_u32(lb + s + 32u, SW_MODE)];
            a2 ^= smem[map_swizzle_u32(lb + s + 64u, SW_MODE)];
            a3 ^= smem[map_swizzle_u32(lb + s + 96u, SW_MODE)];
        }
    }
    if (tid < 256u) out[tid] = a0 ^ a1 ^ a2 ^ a3;
}

/* ---------- EXPERIMENT 3: Dynamic-TGEM Functionally Verified Metal Tile Transposes ----------
 * Tile SW_MODE (0..13):
 *   0: linear
 *   1: pad_p1
 *   2: pad_p2
 *   3: pad_p4
 *   4: xor_2d
 *   5: xor_2d_precomp      (symmetric hoisted!)
 *   6: xor_3d
 *   7: xor_3d_precomp      (symmetric hoisted!)
 *   8: swizzle_3d_int32
 *   9: swizzle_3d_u16sub
 *  10: swizzle_3d_u16mad
 *  11: swizzle_3d_precomp  (symmetric hoisted!)
 *  12: rect_xor_2r         (Astra 16x512 zero-padding 32-bank 1-way: 512*r + (c ^ (2*r)))
 *  13: rect_xor_2r_precomp (symmetric hoisted!)
 */
inline uint tile_base_mode(uint mode) {
    if (mode == 5u)  return 4u;
    if (mode == 7u)  return 6u;
    if (mode == 11u) return 9u;
    if (mode == 13u) return 12u;
    return mode;
}

inline bool tile_is_precomp(uint mode) {
    return (mode == 5u || mode == 7u || mode == 11u || mode == 13u);
}

inline uint map_tile_2d(uint r, uint c, uint W, uint mode) {
    uint m = tile_base_mode(mode);
    if (m == 0u) return r * W + c;
    if (m == 1u) return r * (W + 1u) + c;
    if (m == 2u) return r * (W + 2u) + c;
    if (m == 3u) return r * (W + 4u) + c;
    if (m == 12u) {
        /* Rectangular XOR: p(r, c) = W*r + (c ^ (2*r)) -> 32 distinct banks (1-way) on 16x512, 0 B extra! */
        return r * W + (c ^ ((r & 15u) << 1));
    }
    uint x = r * W + c;
    if (m == 4u) {
        return (x & ~31u) | ((x ^ (x >> 5)) & 31u);
    } else if (m == 6u) {
        return (x & ~31u) | ((x ^ (x >> 5) ^ (x >> 10)) & 31u);
    } else if (m == 8u) {
        uint bank = (x + 23u * (x >> 5) + 31u * (x >> 10)) & 31u;
        return (x & ~31u) | bank;
    } else if (m == 10u) {
        ushort xs = ushort(x);
        ushort d1 = (xs >> 5) & ushort(31);
        ushort d2 = (xs >> 10) & ushort(31);
        ushort bank = (xs + ushort(23) * d1 + ushort(31) * d2) & ushort(31);
        return uint((xs & ushort(~31)) | bank);
    } else {
        ushort xs = ushort(x);
        ushort d1 = (xs >> 5) & ushort(31);
        ushort d2 = (xs >> 10) & ushort(31);
        ushort bank = (xs - ((d1 << 3) + d1) - d2) & ushort(31);
        return uint((xs & ushort(~31)) | bank);
    }
}

/* Tile A: 32x32 FP32 Transpose (dynamic [[threadgroup(0)]] allocation!) */
kernel void tile_32x32_transpose(device const float *in_tiles  [[buffer(0)]],
                                 device float *out_tiles       [[buffer(1)]],
                                 constant uint &rounds         [[buffer(2)]],
                                 threadgroup float *tile       [[threadgroup(0)]],
                                 uint tg_id                    [[threadgroup_position_in_grid]],
                                 uint ltid                     [[thread_index_in_threadgroup]]) {
    uint tx = ltid & 31u;
    uint ty = ltid >> 5;
    device const float *src = in_tiles  + tg_id * 1024u;
    device float       *dst = out_tiles + tg_id * 1024u;

    uint wr_a[4], rd_a[4];
    if (tile_is_precomp(SW_MODE)) {
        #pragma unroll
        for (uint k = 0; k < 4u; ++k) {
            wr_a[k] = map_tile_2d(ty + k * 8u, tx, 32u, SW_MODE);
            rd_a[k] = map_tile_2d(tx, ty + k * 8u, 32u, SW_MODE);
        }
    }

    float v0 = src[(ty + 0u)  * 32u + tx];
    float v1 = src[(ty + 8u)  * 32u + tx];
    float v2 = src[(ty + 16u) * 32u + tx];
    float v3 = src[(ty + 24u) * 32u + tx];

    for (uint r = 0; r < rounds; ++r) {
        if (tile_is_precomp(SW_MODE)) {
            tile[wr_a[0]] = v0; tile[wr_a[1]] = v1; tile[wr_a[2]] = v2; tile[wr_a[3]] = v3;
        } else {
            tile[map_tile_2d(ty + 0u,  tx, 32u, SW_MODE)] = v0;
            tile[map_tile_2d(ty + 8u,  tx, 32u, SW_MODE)] = v1;
            tile[map_tile_2d(ty + 16u, tx, 32u, SW_MODE)] = v2;
            tile[map_tile_2d(ty + 24u, tx, 32u, SW_MODE)] = v3;
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if (tile_is_precomp(SW_MODE)) {
            v0 = tile[rd_a[0]]; v1 = tile[rd_a[1]]; v2 = tile[rd_a[2]]; v3 = tile[rd_a[3]];
        } else {
            v0 = tile[map_tile_2d(tx, ty + 0u,  32u, SW_MODE)];
            v1 = tile[map_tile_2d(tx, ty + 8u,  32u, SW_MODE)];
            v2 = tile[map_tile_2d(tx, ty + 16u, 32u, SW_MODE)];
            v3 = tile[map_tile_2d(tx, ty + 24u, 32u, SW_MODE)];
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }

    dst[(ty + 0u)  * 32u + tx] = v0;
    dst[(ty + 8u)  * 32u + tx] = v1;
    dst[(ty + 16u) * 32u + tx] = v2;
    dst[(ty + 24u) * 32u + tx] = v3;
}

/* Tile B: 64x64 FP32 Transpose (dynamic [[threadgroup(0)]] allocation!) */
kernel void tile_64x64_transpose(device const float *in_tiles  [[buffer(0)]],
                                 device float *out_tiles       [[buffer(1)]],
                                 constant uint &rounds         [[buffer(2)]],
                                 threadgroup float *tile       [[threadgroup(0)]],
                                 uint tg_id                    [[threadgroup_position_in_grid]],
                                 uint ltid                     [[thread_index_in_threadgroup]]) {
    uint tx = ltid & 31u;
    uint sg = ltid >> 5;
    device const float *src = in_tiles  + tg_id * 4096u;
    device float       *dst = out_tiles + tg_id * 4096u;

    float v[16];
    for (uint c2 = 0; c2 < 2u; ++c2) {
        uint col = tx + c2 * 32u;
        for (uint k = 0; k < 8u; ++k) {
            v[c2 * 8u + k] = src[(sg + k * 8u) * 64u + col];
        }
    }

    uint wr_a[16], rd_a[16];
    if (tile_is_precomp(SW_MODE)) {
        for (uint c2 = 0; c2 < 2u; ++c2) {
            uint col = tx + c2 * 32u;
            for (uint k = 0; k < 8u; ++k) {
                uint row = sg + k * 8u;
                wr_a[c2 * 8u + k] = map_tile_2d(row, col, 64u, SW_MODE);
                rd_a[c2 * 8u + k] = map_tile_2d(col, row, 64u, SW_MODE);
            }
        }
    }

    for (uint rd = 0; rd < rounds; ++rd) {
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint i = 0; i < 16u; ++i) tile[wr_a[i]] = v[i];
        } else {
            for (uint c2 = 0; c2 < 2u; ++c2) {
                uint col = tx + c2 * 32u;
                for (uint k = 0; k < 8u; ++k) {
                    tile[map_tile_2d(sg + k * 8u, col, 64u, SW_MODE)] = v[c2 * 8u + k];
                }
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint i = 0; i < 16u; ++i) v[i] = tile[rd_a[i]];
        } else {
            for (uint c2 = 0; c2 < 2u; ++c2) {
                uint col = tx + c2 * 32u;
                for (uint k = 0; k < 8u; ++k) {
                    v[c2 * 8u + k] = tile[map_tile_2d(col, sg + k * 8u, 64u, SW_MODE)];
                }
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }

    for (uint c2 = 0; c2 < 2u; ++c2) {
        uint col = tx + c2 * 32u;
        for (uint k = 0; k < 8u; ++k) {
            dst[(sg + k * 8u) * 64u + col] = v[c2 * 8u + k];
        }
    }
}

/* Tile C: 32x128 FP32 Attention/WD-CSD Transpose (GENUINE row-write -> col-read exchange EVERY round!)
 * On every round r:
 *   1) Row-major write v[0..15] to (row = sg + p*8, col = c4*32 + tx)
 *   2) Barrier
 *   3) Column-major S=128 read v[0..15] from (row = tx, col = sg + k*8) -> feeds next round!
 * For rounds==1, output is exact standard [32,128]->[128,32] transpose. For rounds>1, output is the
 * exact R-fold permutation verified bit-for-bit against CPU across ALL n_tiles tiles! */
kernel void tile_32x128_attn_transpose(device const float *in_tiles  [[buffer(0)]],
                                       device float *out_tiles       [[buffer(1)]],
                                       constant uint &rounds         [[buffer(2)]],
                                       threadgroup float *tile       [[threadgroup(0)]],
                                       uint tg_id                    [[threadgroup_position_in_grid]],
                                       uint ltid                     [[thread_index_in_threadgroup]]) {
    uint tx = ltid & 31u;
    uint sg = ltid >> 5;
    device const float *src = in_tiles  + tg_id * 4096u;
    device float       *dst = out_tiles + tg_id * 4096u;

    float v[16];
    for (uint p = 0; p < 4u; ++p) {
        uint row = sg + p * 8u;
        for (uint c4 = 0; c4 < 4u; ++c4) {
            v[p * 4u + c4] = src[row * 128u + c4 * 32u + tx];
        }
    }

    uint wr_a[16], rd_a[16];
    if (tile_is_precomp(SW_MODE)) {
        for (uint p = 0; p < 4u; ++p) {
            uint row = sg + p * 8u;
            for (uint c4 = 0; c4 < 4u; ++c4) {
                wr_a[p * 4u + c4] = map_tile_2d(row, c4 * 32u + tx, 128u, SW_MODE);
            }
        }
        for (uint k = 0; k < 16u; ++k) {
            uint col = sg + k * 8u;
            rd_a[k] = map_tile_2d(tx, col, 128u, SW_MODE);
        }
    }

    for (uint r = 0; r < rounds; ++r) {
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint i = 0; i < 16u; ++i) tile[wr_a[i]] = v[i];
        } else {
            for (uint p = 0; p < 4u; ++p) {
                uint row = sg + p * 8u;
                for (uint c4 = 0; c4 < 4u; ++c4) {
                    tile[map_tile_2d(row, c4 * 32u + tx, 128u, SW_MODE)] = v[p * 4u + c4];
                }
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint k = 0; k < 16u; ++k) v[k] = tile[rd_a[k]];
        } else {
            for (uint k = 0; k < 16u; ++k) {
                uint col = sg + k * 8u;
                v[k] = tile[map_tile_2d(tx, col, 128u, SW_MODE)];
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }

    for (uint k = 0; k < 16u; ++k) {
        uint col = sg + k * 8u;
        dst[col * 32u + tx] = v[k];
    }
}

/* Tile D: 16x512 FP32 Wide-Row Transpose (EXACT 32,768 B ceiling! GENUINE row-write -> col-read EVERY round!) */
kernel void tile_16x512_wide_transpose(device const float *in_tiles  [[buffer(0)]],
                                       device float *out_tiles       [[buffer(1)]],
                                       constant uint &rounds         [[buffer(2)]],
                                       threadgroup float *tile       [[threadgroup(0)]],
                                       uint tg_id                    [[threadgroup_position_in_grid]],
                                       uint ltid                     [[thread_index_in_threadgroup]]) {
    uint tx = ltid & 31u;
    uint sg = ltid >> 5;
    device const float *src = in_tiles  + tg_id * 8192u;
    device float       *dst = out_tiles + tg_id * 8192u;

    float v[32];
    for (uint r2 = 0; r2 < 2u; ++r2) {
        uint row = sg + r2 * 8u;
        for (uint c16 = 0; c16 < 16u; ++c16) {
            v[r2 * 16u + c16] = src[row * 512u + c16 * 32u + tx];
        }
    }

    uint row_r = tx & 15u;
    uint half_c = tx >> 4;
    uint wr_a[32], rd_a[32];
    if (tile_is_precomp(SW_MODE)) {
        for (uint r2 = 0; r2 < 2u; ++r2) {
            uint row = sg + r2 * 8u;
            for (uint c16 = 0; c16 < 16u; ++c16) {
                wr_a[r2 * 16u + c16] = map_tile_2d(row, c16 * 32u + tx, 512u, SW_MODE);
            }
        }
        for (uint k = 0; k < 32u; ++k) {
            uint col = (sg * 64u) + (k * 2u) + half_c;
            rd_a[k] = map_tile_2d(row_r, col, 512u, SW_MODE);
        }
    }

    for (uint r = 0; r < rounds; ++r) {
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint i = 0; i < 32u; ++i) tile[wr_a[i]] = v[i];
        } else {
            for (uint r2 = 0; r2 < 2u; ++r2) {
                uint row = sg + r2 * 8u;
                for (uint c16 = 0; c16 < 16u; ++c16) {
                    tile[map_tile_2d(row, c16 * 32u + tx, 512u, SW_MODE)] = v[r2 * 16u + c16];
                }
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
        if (tile_is_precomp(SW_MODE)) {
            #pragma unroll
            for (uint k = 0; k < 32u; ++k) v[k] = tile[rd_a[k]];
        } else {
            for (uint k = 0; k < 32u; ++k) {
                uint col = (sg * 64u) + (k * 2u) + half_c;
                v[k] = tile[map_tile_2d(row_r, col, 512u, SW_MODE)];
            }
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }

    for (uint k = 0; k < 32u; ++k) {
        uint col = (sg * 64u) + (k * 2u) + half_c;
        dst[col * 16u + row_r] = v[k];
    }
}
)";

/* ---------- CPU Exact Swizzle Analytics & Multi-Round Permutation Reference ---------- */

static inline uint32_t cpu_map_swizzle_1d(uint32_t x, uint32_t mode) {
    if (mode == 0u) return x & 8191u;
    if (mode == 1u) { uint32_t r = (x >> 5) & 127u; return (r << 5) + r + (x & 31u); }
    if (mode == 2u) { uint32_t r = (x >> 5) & 127u; return (r << 5) + (r << 1) + (x & 31u); }
    if (mode == 3u) { uint32_t r = (x >> 5) & 127u; return (r << 5) + (r << 2) + (x & 31u); }
    if (mode == 4u || mode == 9u) { uint32_t xm = x & 8191u; return (xm & ~31u) | ((xm ^ (xm >> 5)) & 31u); }
    if (mode == 5u) { uint32_t xm = x & 8191u; return (xm & ~31u) | ((xm ^ (xm >> 5) ^ (xm >> 10)) & 31u); }
    if (mode == 6u) { uint32_t xm = x & 8191u; return (xm & ~31u) | ((xm + 23u * (xm >> 5) + 31u * (xm >> 10)) & 31u); }
    uint16_t xm = (uint16_t)(x & 8191u);
    uint16_t d1 = (uint16_t)((xm >> 5) & 31u);
    uint16_t d2 = (uint16_t)((xm >> 10) & 31u);
    uint16_t bank = (mode == 8u)
        ? (uint16_t)((xm + 23u * d1 + 31u * d2) & 31u)
        : (uint16_t)((xm - ((d1 << 3) + d1) - d2) & 31u);
    return (uint32_t)((xm & (uint16_t)(~31u)) | bank);
}

struct ConflictMetrics {
    int uniq32 = 0;
    int uniq16 = 0;
    int ways32_raw = 0;
    int ways32_nobcast = 0;
    int ways16_nobcast = 0;
    double avg_ways32_rot = 0.0;
    int max_ways32_rot = 0;
};

static ConflictMetrics analyze_pattern(uint32_t mode, uint32_t stride, uint32_t base, bool is_rot) {
    ConflictMetrics m;
    auto eval_one = [&](uint32_t b_off, int &u32, int &u16, int &w32r, int &w32n, int &w16n) {
        int c32_r[32] = {0}, c32_n[32] = {0}, c16_n[32] = {0};
        std::vector<uint32_t> a32, a16;
        for (uint32_t l = 0; l < 32u; ++l) {
            uint32_t phys = cpu_map_swizzle_1d(b_off + l * stride, mode);
            c32_r[phys & 31u]++;
            if (std::find(a32.begin(), a32.end(), phys) == a32.end()) { a32.push_back(phys); c32_n[phys & 31u]++; }
            if (l < 16u && std::find(a16.begin(), a16.end(), phys) == a16.end()) { a16.push_back(phys); c16_n[phys & 31u]++; }
        }
        u32 = (int)a32.size(); u16 = (int)a16.size();
        w32r = w32n = w16n = 0;
        for (int b = 0; b < 32; ++b) {
            w32r = std::max(w32r, c32_r[b]);
            w32n = std::max(w32n, c32_n[b]);
            w16n = std::max(w16n, c16_n[b]);
        }
    };
    eval_one(base, m.uniq32, m.uniq16, m.ways32_raw, m.ways32_nobcast, m.ways16_nobcast);
    if (!is_rot) {
        m.avg_ways32_rot = (double)m.ways32_nobcast;
        m.max_ways32_rot = m.ways32_nobcast;
    } else {
        /* Exact average & max across all 8 iterations x 4 offsets (+0,+32,+64,+96) */
        double sum = 0.0;
        int mx = 0;
        int n_eval = (mode == 9u || mode == 10u) ? 4 : 32;
        for (int idx = 0; idx < n_eval; ++idx) {
            uint32_t s_off = (mode == 9u || mode == 10u) ? ((uint32_t)idx * 32u) : ((uint32_t)(idx / 4) * 128u + (uint32_t)(idx % 4) * 32u);
            int u32, u16, w32r, w32n, w16n;
            eval_one(base + s_off, u32, u16, w32r, w32n, w16n);
            sum += (double)w32n;
            mx = std::max(mx, w32n);
        }
        m.avg_ways32_rot = sum / (double)n_eval;
        m.max_ways32_rot = mx;
    }
    return m;
}

static inline uint32_t bank_pure_3digit(uint32_t x) { return (x + 23u * (x >> 5) + 31u * (x >> 10)) & 31u; }
static inline uint32_t bank_pure_xor2d(uint32_t x)  { return (x ^ (x >> 5)) & 31u; }
static inline uint32_t bank_pure_xor3d(uint32_t x)  { return (x ^ (x >> 5) ^ (x >> 10)) & 31u; }
static inline uint32_t bank_pure_fib(uint32_t x)    { return (x + 21u * (x >> 5) + 13u * (x >> 10)) & 31u; }
static inline uint32_t bank_pure_pad1(uint32_t x)   { return (((x >> 5) * 33u) + (x & 31u)) & 31u; }

template <typename Fn>
static int pure_bank_ways(Fn fn, uint32_t stride, uint32_t base, uint32_t lanes) {
    int c[32] = {0};
    for (uint32_t l = 0; l < lanes; ++l) c[fn(base + l * stride)]++;
    int mx = 0;
    for (int b = 0; b < 32; ++b) mx = std::max(mx, c[b]);
    return mx;
}

/* Exact bit-preserving CPU reference for R-round transpose permutation (handles square & rectangular!) */
static void cpu_reference_tile(const float *src, float *dst, uint32_t rows, uint32_t cols, uint32_t rounds) {
    const size_t N = (size_t)rows * cols;
    std::vector<float> cur(src, src + N);
    std::vector<float> nxt(N);
    if (rows == cols) {
        /* Square tile: odd rounds -> transpose, even rounds -> identity */
        if (rounds & 1u) {
            for (uint32_t r = 0; r < rows; ++r)
                for (uint32_t c = 0; c < cols; ++c)
                    dst[c * rows + r] = src[r * cols + c];
        } else {
            memcpy(dst, src, N * sizeof(float));
        }
        return;
    }
    /* Rectangular tile exact R-round simulation matching kernel thread mapping */
    if (rows == 32u && cols == 128u) {
        /* Per thread (sg=0..7, tx=0..31): holds v[16] */
        std::vector<float> reg(256u * 16u);
        for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
            uint32_t tx = ltid & 31u, sg = ltid >> 5;
            for (uint32_t p = 0; p < 4u; ++p)
                for (uint32_t c4 = 0; c4 < 4u; ++c4)
                    reg[ltid * 16u + p * 4u + c4] = src[(sg + p * 8u) * 128u + c4 * 32u + tx];
        }
        for (uint32_t rd = 0; rd < rounds; ++rd) {
            for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
                uint32_t tx = ltid & 31u, sg = ltid >> 5;
                for (uint32_t p = 0; p < 4u; ++p)
                    for (uint32_t c4 = 0; c4 < 4u; ++c4)
                        nxt[(sg + p * 8u) * 128u + c4 * 32u + tx] = reg[ltid * 16u + p * 4u + c4];
            }
            for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
                uint32_t tx = ltid & 31u, sg = ltid >> 5;
                for (uint32_t k = 0; k < 16u; ++k)
                    reg[ltid * 16u + k] = nxt[tx * 128u + (sg + k * 8u)];
            }
        }
        for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
            uint32_t tx = ltid & 31u, sg = ltid >> 5;
            for (uint32_t k = 0; k < 16u; ++k)
                dst[(sg + k * 8u) * 32u + tx] = reg[ltid * 16u + k];
        }
    } else if (rows == 16u && cols == 512u) {
        std::vector<float> reg(256u * 32u);
        for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
            uint32_t tx = ltid & 31u, sg = ltid >> 5;
            for (uint32_t r2 = 0; r2 < 2u; ++r2)
                for (uint32_t c16 = 0; c16 < 16u; ++c16)
                    reg[ltid * 32u + r2 * 16u + c16] = src[(sg + r2 * 8u) * 512u + c16 * 32u + tx];
        }
        for (uint32_t rd = 0; rd < rounds; ++rd) {
            for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
                uint32_t tx = ltid & 31u, sg = ltid >> 5;
                for (uint32_t r2 = 0; r2 < 2u; ++r2)
                    for (uint32_t c16 = 0; c16 < 16u; ++c16)
                        nxt[(sg + r2 * 8u) * 512u + c16 * 32u + tx] = reg[ltid * 32u + r2 * 16u + c16];
            }
            for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
                uint32_t tx = ltid & 31u, sg = ltid >> 5;
                uint32_t row_r = tx & 15u, half_c = tx >> 4;
                for (uint32_t k = 0; k < 32u; ++k) {
                    uint32_t col = sg * 64u + k * 2u + half_c;
                    reg[ltid * 32u + k] = nxt[row_r * 512u + col];
                }
            }
        }
        for (uint32_t ltid = 0; ltid < 256u; ++ltid) {
            uint32_t tx = ltid & 31u, sg = ltid >> 5;
            uint32_t row_r = tx & 15u, half_c = tx >> 4;
            for (uint32_t k = 0; k < 32u; ++k) {
                uint32_t col = sg * 64u + k * 2u + half_c;
                dst[col * 16u + row_r] = reg[ltid * 32u + k];
            }
        }
    }
}

static id<MTLComputePipelineState> make_pso(id<MTLDevice> dev, id<MTLLibrary> lib,
                                            NSString *name, uint32_t sw_mode, uint32_t law_mode) {
    MTLFunctionConstantValues *fc = [[MTLFunctionConstantValues alloc] init];
    [fc setConstantValue:&sw_mode  type:MTLDataTypeUInt atIndex:0];
    [fc setConstantValue:&law_mode type:MTLDataTypeUInt atIndex:1];
    NSError *err = nil;
    id<MTLFunction> fn = [lib newFunctionWithName:name constantValues:fc error:&err];
    if (!fn) {
        fprintf(stderr, "ERROR: newFunctionWithName(%s) failed: %s\n",
                [name UTF8String], err ? [[err localizedDescription] UTF8String] : "nil");
        exit(1);
    }
    id<MTLComputePipelineState> pso = [dev newComputePipelineStateWithFunction:fn error:&err];
    if (!pso) {
        fprintf(stderr, "ERROR: PSO(%s) failed: %s\n",
                [name UTF8String], err ? [[err localizedDescription] UTF8String] : "nil");
        exit(1);
    }
    return pso;
}

static id<MTLComputePipelineState> make_pso_plain(id<MTLDevice> dev, id<MTLLibrary> lib, NSString *name) {
    NSError *err = nil;
    id<MTLFunction> fn = [lib newFunctionWithName:name];
    id<MTLComputePipelineState> pso = [dev newComputePipelineStateWithFunction:fn error:&err];
    if (!pso) {
        fprintf(stderr, "ERROR: plain PSO(%s) failed: %s\n",
                [name UTF8String], err ? [[err localizedDescription] UTF8String] : "nil");
        exit(1);
    }
    return pso;
}

static inline uint64_t sm64_next(uint64_t *s) {
    uint64_t z = (*s += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

static inline uint32_t align16(uint32_t b) { return (b + 15u) & ~15u; }

int main(int argc, char **argv) {
    @autoreleasepool {
        std::string out_dir = "data";
        bool selftest_only = false;
        if (argc > 1) out_dir = argv[1];
        if (argc > 2 && strcmp(argv[2], "selftest") == 0) selftest_only = true;

        id<MTLDevice> dev = MTLCreateSystemDefaultDevice();
        if (!dev) {
            fprintf(stderr, "ERROR: No Metal device found.\n");
            return 1;
        }
        id<MTLCommandQueue> queue = [dev newCommandQueue];
        NSError *err = nil;
        MTLCompileOptions *opts = [[MTLCompileOptions alloc] init];
        id<MTLLibrary> lib = [dev newLibraryWithSource:kMetalSource options:opts error:&err];
        if (!lib) {
            fprintf(stderr, "ERROR: Metal shader compile failed: %s\n",
                    err ? [[err localizedDescription] UTF8String] : "nil");
            return 1;
        }

        const uint32_t max_tg_bytes = (uint32_t)[dev maxThreadgroupMemoryLength];
        printf("[Device] %s | maxThreadgroupMemoryLength = %u B | HAVE_M1MAX_SENSE = %d\n",
               [[dev name] UTF8String], max_tg_bytes, HAVE_M1MAX_SENSE);

        id<MTLComputePipelineState> pRef   = make_pso_plain(dev, lib, @"p6_ref_fma");
        id<MTLComputePipelineState> pEquiv = make_pso_plain(dev, lib, @"verify_3digit_equiv_gpu");

        /* =====================================================================
         * PART E: Exhaustive Equivalence (CPU + GPU) & Unified 1024x1024 Proof
         * ===================================================================== */
        uint32_t cpu_equiv_mm = 0u;
        for (uint32_t x = 0; x < 32768u; ++x) {
            uint32_t b_i32 = (x + 23u * (x >> 5) + 31u * (x >> 10)) & 31u;
            uint16_t xs = (uint16_t)x;
            uint16_t d1 = (uint16_t)((xs >> 5) & 31u);
            uint16_t d2 = (uint16_t)((xs >> 10) & 31u);
            uint32_t b_u16s = (uint32_t)((xs - ((d1 << 3) + d1) - d2) & 31u);
            uint32_t b_u16m = (uint32_t)((xs + 23u * d1 + 31u * d2) & 31u);
            uint16_t q = (uint16_t)(xs >> 5), r = (uint16_t)(xs >> 10);
            uint32_t b_u16d = (uint32_t)((xs - (q << 3) - q - r) & 31u);
            if (b_i32 != b_u16s || b_i32 != b_u16m || b_i32 != b_u16d) cpu_equiv_mm++;
        }

        id<MTLBuffer> mmBuf = [dev newBufferWithLength:64 options:MTLResourceStorageModeShared];
        *(uint32_t *)mmBuf.contents = 0xDEADBEEFu; /* non-zero sentinel cleared before GPU run */
        *(uint32_t *)mmBuf.contents = 0u;
        {
            id<MTLCommandBuffer> cb = [queue commandBuffer];
            id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];
            [enc setComputePipelineState:pEquiv];
            [enc setBuffer:mmBuf offset:0 atIndex:0];
            [enc dispatchThreadgroups:MTLSizeMake(128, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
            [enc endEncoding];
            [cb commit];
            [cb waitUntilCompleted];
            if (!check_cb_ok(cb, "verify_3digit_equiv_gpu")) return 1;
        }
        uint32_t gpu_equiv_mm = *(uint32_t *)mmBuf.contents;
        printf("[Part E] 3-digit (23,31) int32 vs ushort sub/mad over 32,768 addrs: CPU_mm=%u GPU_mm=%u\n",
               cpu_equiv_mm, gpu_equiv_mm);
        if (cpu_equiv_mm != 0u || gpu_equiv_mm != 0u) return 1;

        /* Unified exhaustive 1024x1024 sweep across ALL 5 swizzles (s in 1..1024, b in 0..1023) */
        int row_bijective_ok = 1;
        for (uint32_t r = 0; r < 32u; ++r) {
            uint32_t mask = 0u;
            for (uint32_t c = 0; c < 32u; ++c) mask |= (1u << bank_pure_3digit(r * 32u + c));
            if (mask != 0xFFFFFFFFu) row_bijective_ok = 0;
        }
        int pow2_base0_1way = 1;
        for (uint32_t k = 0; k <= 10u; ++k) {
            if (pure_bank_ways(bank_pure_3digit, 1u << k, 0u, 32u) != 1) pow2_base0_1way = 0;
        }
        /* Check non-zero base witnesses: (s=1,b=1) and (s=64,b=64) -> both 2-way!
         * Also count exact 1-way bases at s=64 across b in 0..1023 (exact condition b mod 1024 < 64 -> 64/1024 = 6.25%). */
        int pow2_s1_b1_ways = pure_bank_ways(bank_pure_3digit, 1u, 1u, 32u);
        int pow2_s64_b64_ways = pure_bank_ways(bank_pure_3digit, 64u, 64u, 32u);
        int pow2_s64_1way_bases = 0;
        for (uint32_t b = 0u; b < 1024u; ++b) {
            if (pure_bank_ways(bank_pure_3digit, 64u, b, 32u) == 1) pow2_s64_1way_bases++;
        }

        struct SweepMax { int max32 = 0, max16 = 0; uint32_t s32 = 0, b32 = 0, s16 = 0, b16 = 0; int max32_b0 = 0, max32_b0_s1023 = 0; };
        auto run_sweep = [](auto fn) -> SweepMax {
            SweepMax sm;
            for (uint32_t s = 1u; s <= 1024u; ++s) {
                int v32_0 = pure_bank_ways(fn, s, 0u, 32u);
                sm.max32_b0 = std::max(sm.max32_b0, v32_0);
                if (s < 1024u) sm.max32_b0_s1023 = std::max(sm.max32_b0_s1023, v32_0);
                for (uint32_t b = 0u; b < 1024u; ++b) {
                    int v32 = pure_bank_ways(fn, s, b, 32u);
                    int v16 = pure_bank_ways(fn, s, b, 16u);
                    if (v32 > sm.max32) { sm.max32 = v32; sm.s32 = s; sm.b32 = b; }
                    if (v16 > sm.max16) { sm.max16 = v16; sm.s16 = s; sm.b16 = b; }
                }
            }
            return sm;
        };
        SweepMax sw3d  = run_sweep(bank_pure_3digit);
        SweepMax swx2  = run_sweep(bank_pure_xor2d);
        SweepMax swx3  = run_sweep(bank_pure_xor3d);
        SweepMax swfib = run_sweep(bank_pure_fib);
        SweepMax swp1  = run_sweep(bank_pure_pad1);

        /* Exact 16x512 rectangular XOR vs 3-digit enumeration over all 256 column pairs (col0 = 2*k) */
        int rect_xor_min_banks = 32, rect_xor_max_ways = 0;
        int d3_16x512_min_banks = 32, d3_16x512_max_ways = 0;
        for (uint32_t k = 0; k < 256u; ++k) {
            int cr[32] = {0}, c3[32] = {0};
            for (uint32_t lane = 0; lane < 32u; ++lane) {
                uint32_t r = lane & 15u;
                uint32_t c = k * 2u + (lane >> 4);
                uint32_t br = (c ^ (r << 1)) & 31u;
                uint32_t b3 = bank_pure_3digit(r * 512u + c);
                cr[br]++; c3[b3]++;
            }
            int dr = 0, mr = 0, d3 = 0, m3 = 0;
            for (int b = 0; b < 32; ++b) {
                if (cr[b]) { dr++; mr = std::max(mr, cr[b]); }
                if (c3[b]) { d3++; m3 = std::max(m3, c3[b]); }
            }
            rect_xor_min_banks = std::min(rect_xor_min_banks, dr);
            rect_xor_max_ways  = std::max(rect_xor_max_ways, mr);
            d3_16x512_min_banks = std::min(d3_16x512_min_banks, d3);
            d3_16x512_max_ways  = std::max(d3_16x512_max_ways, m3);
        }

        printf("[Part E] Unified 1024^2: 3d=(%d@%u,%u | 16L=%d@%u,%u) xor2=%d xor3=%d fib=(%d@%u,%u, b0=%d) pad1=(%d@%u,%u, b0=%d)\n",
               sw3d.max32, sw3d.s32, sw3d.b32, sw3d.max16, sw3d.s16, sw3d.b16,
               swx2.max32, swx3.max32, swfib.max32, swfib.s32, swfib.b32, swfib.max32_b0,
               swp1.max32, swp1.s32, swp1.b32, swp1.max32_b0);
        printf("[Part E] 16x512 col-pair banks (256/256): rect_xor_2r=%d banks (%dw) vs 3digit=%d banks (%dw) | s=1,b=1 unaligned=%dw\n",
               rect_xor_min_banks, rect_xor_max_ways, d3_16x512_min_banks, d3_16x512_max_ways, pow2_s1_b1_ways);
        if (!row_bijective_ok || !pow2_base0_1way || sw3d.max32 != 8 || sw3d.max16 != 8 ||
            swfib.max32 != 16 || swp1.max32 != 32 || rect_xor_min_banks != 32 || rect_xor_max_ways != 1) {
            return 1;
        }

        /* Precompile all Tile PSOs (14 tile modes!) */
        const uint32_t NTILE_MODES = 14u;
        const char *tile_sw_names[NTILE_MODES] = {
            "linear", "pad_p1", "pad_p2", "pad_p4",
            "xor_2d", "xor_2d_precomp", "xor_3d", "xor_3d_precomp",
            "swizzle_3d_int32", "swizzle_3d_u16sub", "swizzle_3d_u16mad", "swizzle_3d_precomp",
            "rect_xor_2r", "rect_xor_2r_precomp"
        };
        id<MTLComputePipelineState> pTile32[NTILE_MODES], pTile64[NTILE_MODES], pTile128[NTILE_MODES], pTile512[NTILE_MODES];
        for (uint32_t m = 0; m < NTILE_MODES; ++m) {
            pTile32[m]  = (m < 12u) ? make_pso(dev, lib, @"tile_32x32_transpose",       m, 0u) : nil;
            pTile64[m]  = (m < 12u) ? make_pso(dev, lib, @"tile_64x64_transpose",       m, 0u) : nil;
            pTile128[m] = (m < 12u) ? make_pso(dev, lib, @"tile_32x128_attn_transpose", m, 0u) : nil;
            pTile512[m] = (m == 0u || m >= 4u) ? make_pso(dev, lib, @"tile_16x512_wide_transpose", m, 0u) : nil;
        }

        auto tile_logical_bytes = [](uint32_t rows, uint32_t cols, uint32_t m) -> uint32_t {
            uint32_t pad = (m == 1u) ? 1u : (m == 2u) ? 2u : (m == 3u) ? 4u : 0u;
            return rows * (cols + pad) * 4u;
        };

        auto verify_tile_functional = [&](const char *tname, id<MTLComputePipelineState> pso,
                                          uint32_t rows, uint32_t cols, uint32_t n_tiles,
                                          uint32_t rounds, uint32_t sw_m) -> int {
            const size_t n_elem = (size_t)n_tiles * rows * cols;
            id<MTLBuffer> bIn  = [dev newBufferWithLength:n_elem * sizeof(float) options:MTLResourceStorageModeShared];
            id<MTLBuffer> bOut = [dev newBufferWithLength:n_elem * sizeof(float) options:MTLResourceStorageModeShared];
            float *pin = (float *)bIn.contents;
            uint64_t rng = 0x51C001100ULL ^ ((uint64_t)rows << 16) ^ ((uint64_t)cols << 4) ^ sw_m ^ ((uint64_t)rounds << 24);
            for (size_t i = 0; i < n_elem; ++i) {
                /* Exact dyadic FP32 values (no float->double->float distortion) */
                pin[i] = (float)((int32_t)(sm64_next(&rng) & 0xFFFFu) - 32768) * (1.0f / 32768.0f);
            }
            memset(bOut.contents, 0, n_elem * sizeof(float));

            uint32_t alloc_b = align16(tile_logical_bytes(rows, cols, sw_m));
            id<MTLCommandBuffer> cb = [queue commandBuffer];
            id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];
            [enc setComputePipelineState:pso];
            [enc setBuffer:bIn  offset:0 atIndex:0];
            [enc setBuffer:bOut offset:0 atIndex:1];
            [enc setBytes:&rounds length:sizeof(uint32_t) atIndex:2];
            [enc setThreadgroupMemoryLength:alloc_b atIndex:0];
            [enc dispatchThreadgroups:MTLSizeMake(n_tiles, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
            [enc endEncoding];
            [cb commit];
            [cb waitUntilCompleted];
            if (!check_cb_ok(cb, tname)) return 1;

            const float *pout = (const float *)bOut.contents;
            std::vector<float> ref((size_t)rows * cols);
            int mismatches = 0;
            for (uint32_t t = 0; t < n_tiles; ++t) {
                const float *s = pin  + (size_t)t * rows * cols;
                const float *o = pout + (size_t)t * rows * cols;
                cpu_reference_tile(s, ref.data(), rows, cols, rounds);
                for (size_t i = 0; i < (size_t)rows * cols; ++i) {
                    uint32_t u_ref = 0, u_got = 0;
                    memcpy(&u_ref, &ref[i], 4);
                    memcpy(&u_got, &o[i], 4);
                    if (u_ref != u_got) mismatches++;
                }
            }
            if (mismatches != 0) {
                fprintf(stderr, "ERROR: Functional mismatch on %s mode=%s rounds=%u: %d\n",
                        tname, tile_sw_names[sw_m], rounds, mismatches);
            }
            return mismatches;
        };

        int total_tile_checks = 0, passed_tile_checks = 0, total_tile_mm = 0;
        for (uint32_t m = 0; m < NTILE_MODES; ++m) {
            if (pTile32[m]) {
                int mm = verify_tile_functional("32x32", pTile32[m], 32u, 32u, 4u, 3u, m);
                total_tile_checks++; total_tile_mm += mm; if (mm == 0) passed_tile_checks++;
            }
            if (pTile64[m]) {
                int mm = verify_tile_functional("64x64", pTile64[m], 64u, 64u, 4u, 3u, m);
                total_tile_checks++; total_tile_mm += mm; if (mm == 0) passed_tile_checks++;
            }
            if (pTile128[m]) {
                int mm1 = verify_tile_functional("32x128_r1", pTile128[m], 32u, 128u, 4u, 1u, m);
                int mm3 = verify_tile_functional("32x128_r3", pTile128[m], 32u, 128u, 4u, 3u, m);
                total_tile_checks += 2; total_tile_mm += (mm1 + mm3);
                if (mm1 == 0) passed_tile_checks++;
                if (mm3 == 0) passed_tile_checks++;
            }
            if (pTile512[m]) {
                int mm1 = verify_tile_functional("16x512_r1", pTile512[m], 16u, 512u, 4u, 1u, m);
                int mm3 = verify_tile_functional("16x512_r3", pTile512[m], 16u, 512u, 4u, 3u, m);
                total_tile_checks += 2; total_tile_mm += (mm1 + mm3);
                if (mm1 == 0) passed_tile_checks++;
                if (mm3 == 0) passed_tile_checks++;
            }
        }
        printf("[Part E] Functional bit-exact transpose checks: %d / %d passed (total_mismatches = %d)\n",
               passed_tile_checks, total_tile_checks, total_tile_mm);
        if (passed_tile_checks != total_tile_checks || total_tile_mm != 0) return 1;

        if (selftest_only) {
            printf("SELFTEST PASS: equiv_32768=0, 1024x1024_3d=(%d,%d), fib=%d, pad1=%d, rect_xor_2r=32b/1w, tile_checks=%d/%d (0 mismatches).\n",
                   sw3d.max32, sw3d.max16, swfib.max32, swp1.max32, passed_tile_checks, total_tile_checks);
            return 0;
        }

        /* Write Part E exact certificates JSON (unified 1024x1024 domain!) */
        {
            std::string path = out_dir + "/tgem_swizzle_exact_certs.json";
            FILE *fp = fopen(path.c_str(), "w");
            if (!fp) { fprintf(stderr, "ERROR: cannot open %s\n", path.c_str()); return 1; }
            fprintf(fp, "{\n");
            fprintf(fp, "  \"schema\": \"apple7_tgem_3digit_swizzle_exact_certs_v2\",\n");
            fprintf(fp, "  \"device\": \"%s\",\n", [[dev name] UTF8String]);
            fprintf(fp, "  \"max_threadgroup_memory_bytes\": %u,\n", max_tg_bytes);
            fprintf(fp, "  \"pad_p1_16x512_required_bytes\": %u,\n", 16u * 513u * 4u);
            fprintf(fp, "  \"pad_p1_16x512_exceeds_tgem\": true,\n");
            fprintf(fp, "  \"equiv_domain_size\": 32768,\n");
            fprintf(fp, "  \"equiv_cpu_mismatches\": %u,\n", cpu_equiv_mm);
            fprintf(fp, "  \"equiv_gpu_mismatches\": %u,\n", gpu_equiv_mm);
            fprintf(fp, "  \"row_bijective_32x32\": %s,\n", row_bijective_ok ? "true" : "false");
            fprintf(fp, "  \"pow2_strides_1_to_1024_base0_all_1way\": %s,\n", pow2_base0_1way ? "true" : "false");
            fprintf(fp, "  \"pow2_unaligned_s1_b1_ways\": %d,\n", pow2_s1_b1_ways);
            fprintf(fp, "  \"pow2_s64_b64_ways\": %d,\n", pow2_s64_b64_ways);
            fprintf(fp, "  \"pow2_s64_1way_bases_of_1024\": %d,\n", pow2_s64_1way_bases);
            fprintf(fp, "  \"exhaustive_1024x1024\": {\n");
            fprintf(fp, "    \"domain\": \"s in 1..1024, b in 0..1023 (all 1,048,576 pairs for every swizzle)\",\n");
            fprintf(fp, "    \"swizzle_3d_max_ways_32lane\": %d,\n", sw3d.max32);
            fprintf(fp, "    \"swizzle_3d_witness_32lane\": {\"stride\": %u, \"base\": %u},\n", sw3d.s32, sw3d.b32);
            fprintf(fp, "    \"swizzle_3d_max_ways_16lane\": %d,\n", sw3d.max16);
            fprintf(fp, "    \"swizzle_3d_witness_16lane\": {\"stride\": %u, \"base\": %u},\n", sw3d.s16, sw3d.b16);
            fprintf(fp, "    \"xor_2d_max_ways_32lane\": %d,\n", swx2.max32);
            fprintf(fp, "    \"xor_2d_witness_32lane\": {\"stride\": %u, \"base\": %u},\n", swx2.s32, swx2.b32);
            fprintf(fp, "    \"xor_3d_max_ways_32lane\": %d,\n", swx3.max32);
            fprintf(fp, "    \"xor_3d_witness_32lane\": {\"stride\": %u, \"base\": %u},\n", swx3.s32, swx3.b32);
            fprintf(fp, "    \"fib_21_13_max_ways_32lane\": %d,\n", swfib.max32);
            fprintf(fp, "    \"fib_21_13_witness_32lane\": {\"stride\": %u, \"base\": %u},\n", swfib.s32, swfib.b32);
            fprintf(fp, "    \"fib_21_13_max_ways_base0\": %d,\n", swfib.max32_b0);
            fprintf(fp, "    \"pad_p1_max_ways_32lane\": %d,\n", swp1.max32);
            fprintf(fp, "    \"pad_p1_witness_32lane\": {\"stride\": %u, \"base\": %u},\n", swp1.s32, swp1.b32);
            fprintf(fp, "    \"pad_p1_max_ways_base0_s1_1023\": %d,\n", swp1.max32_b0_s1023);
            fprintf(fp, "    \"pad_p1_max_ways_base0_s1_1024\": %d\n", swp1.max32_b0);
            fprintf(fp, "  },\n");
            fprintf(fp, "  \"tile_16x512_col_pair_256_enum\": {\n");
            fprintf(fp, "    \"rect_xor_2r_min_distinct_banks\": %d,\n", rect_xor_min_banks);
            fprintf(fp, "    \"rect_xor_2r_max_ways\": %d,\n", rect_xor_max_ways);
            fprintf(fp, "    \"swizzle_3d_min_distinct_banks\": %d,\n", d3_16x512_min_banks);
            fprintf(fp, "    \"swizzle_3d_max_ways\": %d\n", d3_16x512_max_ways);
            fprintf(fp, "  },\n");
            fprintf(fp, "  \"functional_tile_transpose_checks\": %d,\n", total_tile_checks);
            fprintf(fp, "  \"functional_tile_transpose_passed\": %d,\n", passed_tile_checks);
            fprintf(fp, "  \"functional_tile_transpose_mismatches\": %d\n", total_tile_mm);
            fprintf(fp, "}\n");
            fclose(fp);
        }

        /* =====================================================================
         * Shared Telemetry & Homogeneous Pipelined Burst Harness
         * ===================================================================== */
        m1max_sense_ctx_t *sense = m1max_sense_create();
        uint64_t cntfrq = m1max_read_cntfrq();
        id<MTLBuffer> refOut   = [dev newBufferWithLength:65536 options:MTLResourceStorageModeShared];
        id<MTLBuffer> initEven = [dev newBufferWithLength:8192 * sizeof(uint32_t) options:MTLResourceStorageModeShared];
        id<MTLBuffer> initOdd  = [dev newBufferWithLength:8192 * sizeof(uint32_t) options:MTLResourceStorageModeShared];
        id<MTLBuffer> sinkBuf  = [dev newBufferWithLength:65536 options:MTLResourceStorageModeShared];

        uint32_t *pEven = (uint32_t *)initEven.contents;
        uint32_t *pOdd  = (uint32_t *)initOdd.contents;
        for (uint32_t i = 0; i < 8192u; ++i) {
            uint32_t v = (i * 2654435761u) ^ 0xA5A5A5A4u;
            pEven[i] = v & ~1u; /* bit 0 == 0 for repeat-word stream */
            pOdd[i]  = v | 1u;  /* bit 0 == 1 for genuine advancing 8-hop pointer chase! */
        }

        uint32_t refIt = 256u;
        auto warm_p6 = [&](int count) -> double {
            NSMutableArray<id<MTLCommandBuffer>> *w = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
            for (int i = 0; i < count; ++i) {
                id<MTLCommandBuffer> cb = [queue commandBuffer];
                id<MTLComputeCommandEncoder> e = [cb computeCommandEncoder];
                [e setComputePipelineState:pRef];
                [e setBuffer:refOut offset:0 atIndex:0];
                [e setBytes:&refIt length:4 atIndex:1];
                [e dispatchThreadgroups:MTLSizeMake(2048, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                [e endEncoding];
                [cb commit];
                [w addObject:cb];
            }
            [[w lastObject] waitUntilCompleted];
            double ns = (w[(NSUInteger)(count - 1)].GPUEndTime - w[(NSUInteger)(count - 1)].GPUStartTime) * 1e9;
            return (2048.0 * 256.0 * (double)refIt * 128.0) / (ns * 1e3);
        };

        struct BurstStats {
            double med_ns = 0.0;
            double min_ns = 0.0;
            double ior_window_ms = 0.0;
            m1max_ior_delta_t dlt;
        };

        auto run_homogeneous_burst = [&](int lead_cbs, int meas_cbs,
                                         void (^encode_fn)(id<MTLComputeCommandEncoder> enc),
                                         bool require_energy = false) -> BurstStats {
            BurstStats bs;
            for (int attempt = 0; attempt < 6; ++attempt) {
                memset(&bs.dlt, 0, sizeof(bs.dlt));
                NSMutableArray<id<MTLCommandBuffer>> *lead = [NSMutableArray arrayWithCapacity:(NSUInteger)lead_cbs];
                for (int k = 0; k < lead_cbs; ++k) {
                    id<MTLCommandBuffer> cb = [queue commandBuffer];
                    id<MTLComputeCommandEncoder> e = [cb computeCommandEncoder];
                    encode_fn(e);
                    [e endEncoding];
                    [cb commit];
                    [lead addObject:cb];
                }
                NSMutableArray<id<MTLCommandBuffer>> *cbs = [NSMutableArray arrayWithCapacity:(NSUInteger)meas_cbs];
                for (int k = 0; k < meas_cbs; ++k) {
                    id<MTLCommandBuffer> cb = [queue commandBuffer];
                    id<MTLComputeCommandEncoder> e = [cb computeCommandEncoder];
                    encode_fn(e);
                    [e endEncoding];
                    [cb commit];
                    [cbs addObject:cb];
                }
                [[lead lastObject] waitUntilCompleted];
                m1max_ior_snapshot_t s0, s1;
                memset(&s0, 0, sizeof(s0)); memset(&s1, 0, sizeof(s1));
                uint64_t tv0 = read_cntvct_ser();
                if (sense) m1max_ior_snapshot(sense, &s0);
                [[cbs lastObject] waitUntilCompleted];
                uint64_t tv1 = read_cntvct_ser();
                if (sense) {
                    m1max_ior_snapshot(sense, &s1);
                    m1max_ior_compute_delta(&s0, &s1, (int64_t)meas_cbs, &bs.dlt);
                    bs.ior_window_ms = bs.dlt.duration_s * 1e3;
                } else {
                    bs.ior_window_ms = ((double)(tv1 - tv0) / (double)cntfrq) * 1e3;
                }
                std::vector<double> durs;
                durs.reserve((size_t)meas_cbs);
                for (int k = 0; k < meas_cbs; ++k) {
                    if (!check_cb_ok(cbs[(NSUInteger)k], "burst")) exit(1);
                    durs.push_back((cbs[(NSUInteger)k].GPUEndTime - cbs[(NSUInteger)k].GPUStartTime) * 1e9);
                }
                std::sort(durs.begin(), durs.end());
                bs.med_ns = durs[durs.size() / 2];
                bs.min_ns = durs.front();
                bool ok_p6 = (!sense || bs.dlt.gpuph_p6_locked);
                bool ok_en = (!sense || !require_energy || (bs.dlt.gpu_avg_watts >= 5.0 && bs.dlt.gpu_avg_watts <= 65.0 && bs.ior_window_ms >= 50.0));
                if (ok_p6 && ok_en) return bs;
                if (require_energy && sense) usleep(15000);
                warm_p6(14);
            }
            fprintf(stderr, "ERROR: Failed P6/energy telemetry gate after 6 attempts (mhz=%.1f, duty=%.3f, gpu_w=%.3f, win=%.1fms)\n",
                    bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpu_avg_watts, bs.ior_window_ms);
            exit(1);
        };

        double warm_tf = warm_p6(24);
        printf("[Warmup] P6 residency primed: %.3f TFLOPS\n", warm_tf);

        /* =====================================================================
         * EXPERIMENT 1: Confound-Free Apple7 TGEM Hardware Bank-Law Tomography
         * ===================================================================== */
        {
            id<MTLComputePipelineState> pLaw[15];
            for (uint32_t lm = 0; lm < 15u; ++lm) {
                pLaw[lm] = make_pso(dev, lib, @"tgem_bank_law", 0u, lm);
            }

            struct LawCase {
                const char *category;
                const char *name;
                uint32_t law_mode;
                uint32_t param0;
                uint32_t elem_bytes;
                uint32_t uniq_addrs;
            };
            std::vector<LawCase> cases = {
                {"ladder_nobcast",     "K1_nobcast_32uniq",    0,  1, 4, 32},
                {"ladder_nobcast",     "K2_nobcast_32uniq",    0,  2, 4, 32},
                {"ladder_nobcast",     "K4_nobcast_32uniq",    0,  4, 4, 32},
                {"ladder_nobcast",     "K8_nobcast_32uniq",    0,  8, 4, 32},
                {"ladder_nobcast",     "K16_nobcast_32uniq",   0, 16, 4, 32},
                {"ladder_nobcast",     "K32_nobcast_32uniq",   0, 32, 4, 32},

                {"ladder_broadcast",   "W1_bcast32x_1uniq",    1,  1, 4,  1},
                {"ladder_broadcast",   "W2_bcast16x_2uniq",    1,  2, 4,  2},
                {"ladder_broadcast",   "W4_bcast8x_4uniq",     1,  4, 4,  4},
                {"ladder_broadcast",   "W8_bcast4x_8uniq",     1,  8, 4,  8},
                {"ladder_broadcast",   "W16_bcast2x_16uniq",   1, 16, 4, 16},
                {"ladder_broadcast",   "W32_bcast1x_32uniq",   1, 32, 4, 32},

                {"arbitration_probe",  "cross16_same_bank",    2,  0, 4, 32},
                {"arbitration_probe",  "cross8_same_bank",     3,  0, 4, 32},
                {"arbitration_probe",  "intra16_split2_banks", 4,  0, 4, 32},
                {"arbitration_probe",  "broadcast_all32_same", 5,  0, 4,  1},
                {"arbitration_probe",  "pair_8b_diff_4b",      6,  0, 4,  2},

                {"ilp4_crossbar",      "ilp4_same_bank0_scalar",   7, 32, 4, 32},
                {"ilp4_crossbar",      "ilp4_disjoint_4_scalar",   8, 32, 4, 32},
                {"ilp4_crossbar",      "ilp4_contig_vec4_merged",  9, 32, 4, 32},

                {"store_stride_4B",    "store_u32_s1_racefree",   10,  1, 4, 32},
                {"store_stride_4B",    "store_u32_s2_racefree",   10,  2, 4, 32},
                {"store_stride_4B",    "store_u32_s4_racefree",   10,  4, 4, 32},
                {"store_stride_4B",    "store_u32_s8_racefree",   10,  8, 4, 32},
                {"store_stride_4B",    "store_u32_s16_racefree",  10, 16, 4, 32},
                {"store_stride_4B",    "store_u32_s32_racefree",  10, 32, 4, 32},

                {"width_2B_ushort",    "u16_s1",              11,  1, 2, 32},
                {"width_2B_ushort",    "u16_s2",              11,  2, 2, 32},
                {"width_2B_ushort",    "u16_s4",              11,  4, 2, 32},
                {"width_2B_ushort",    "u16_s8",              11,  8, 2, 32},
                {"width_2B_ushort",    "u16_s16",             11, 16, 2, 32},
                {"width_2B_ushort",    "u16_s32",             11, 32, 2, 32},
                {"width_2B_ushort",    "u16_s64",             11, 64, 2, 32},

                {"width_4B_uint",      "u32_s1",              12,  1, 4, 32},
                {"width_4B_uint",      "u32_s2",              12,  2, 4, 32},
                {"width_4B_uint",      "u32_s4",              12,  4, 4, 32},
                {"width_4B_uint",      "u32_s8",              12,  8, 4, 32},
                {"width_4B_uint",      "u32_s16",             12, 16, 4, 32},
                {"width_4B_uint",      "u32_s32",             12, 32, 4, 32},
                {"width_4B_uint",      "u32_s64",             12, 64, 4, 32},

                {"width_8B_uint2",     "u64_s1",              13,  1, 8, 32},
                {"width_8B_uint2",     "u64_s2",              13,  2, 8, 32},
                {"width_8B_uint2",     "u64_s4",              13,  4, 8, 32},
                {"width_8B_uint2",     "u64_s8",              13,  8, 8, 32},
                {"width_8B_uint2",     "u64_s16",             13, 16, 8, 32},
                {"width_8B_uint2",     "u64_s32",             13, 32, 8, 32},

                {"width_16B_uint4",    "u128_s1",             14,  1, 16, 32},
                {"width_16B_uint4",    "u128_s2",             14,  2, 16, 32},
                {"width_16B_uint4",    "u128_s4",             14,  4, 16, 32},
                {"width_16B_uint4",    "u128_s8",             14,  8, 16, 32},
                {"width_16B_uint4",    "u128_s16",            14, 16, 16, 32},
            };

            std::string path = out_dir + "/tgem_bank_law_apple7.csv";
            FILE *fp = fopen(path.c_str(), "w");
            if (!fp) return 1;
            fprintf(fp, "category,case_name,elem_bytes,param0,uniq_addrs_32,threads_per_tg,med_gpu_ns,min_gpu_ns,eff_tbps,bytes_per_core_cyc_1296mhz,slowdown_vs_base,ior_gpuph_mhz,ior_gpuph_duty,ior_gpuph_p6_locked\n");

            uint32_t law_iters = 512u;
            double ref_base_ns[17] = {0.0};
            printf("\n=== EXPERIMENT 1: Confound-Free Apple7 TGEM Bank-Law Tomography ===\n");
            warm_p6(10);
            for (const auto &lc : cases) {
                uint32_t p0 = lc.param0;
                id<MTLComputePipelineState> pso = pLaw[lc.law_mode];
                uint32_t tg_thr = (lc.law_mode == 10u) ? 128u : 256u;
                uint32_t n_tgs  = (lc.law_mode == 10u) ? 256u : 128u; /* identical 32,768 total threads! */
                int meas_cbs = ((lc.law_mode == 0u || lc.law_mode == 1u) && p0 >= 16u) ? 12 : 32;
                if (lc.law_mode == 12u && p0 >= 16u) meas_cbs = 12;
                if (lc.law_mode == 13u && p0 >= 8u)  meas_cbs = 12;
                if (lc.law_mode == 14u && p0 >= 4u)  meas_cbs = 12;
                if (lc.law_mode == 7u || lc.law_mode == 8u) meas_cbs = 12;

                BurstStats bs = run_homogeneous_burst(8, meas_cbs, ^(id<MTLComputeCommandEncoder> e) {
                    [e setComputePipelineState:pso];
                    [e setBuffer:initOdd offset:0 atIndex:0];
                    [e setBuffer:sinkBuf offset:0 atIndex:1];
                    [e setBytes:&p0 length:4 atIndex:2];
                    [e setBytes:&law_iters length:4 atIndex:3];
                    [e dispatchThreadgroups:MTLSizeMake(n_tgs, 1, 1) threadsPerThreadgroup:MTLSizeMake(tg_thr, 1, 1)];
                });

                double logical_bytes = (double)n_tgs * (double)tg_thr * (double)law_iters * 4.0 * (double)lc.elem_bytes;
                double tbps = (logical_bytes / bs.med_ns) / 1e3;
                double b_per_core_cyc = (tbps * 1e3) / (32.0 * 1.296);
                if (strcmp(lc.name, "K1_nobcast_32uniq") == 0) ref_base_ns[4] = bs.med_ns;
                if (strcmp(lc.name, "u16_s1") == 0) ref_base_ns[2] = bs.med_ns;
                if (strcmp(lc.name, "u64_s1") == 0) ref_base_ns[8] = bs.med_ns;
                if (strcmp(lc.name, "u128_s1") == 0) ref_base_ns[16] = bs.med_ns;
                double slow = (ref_base_ns[lc.elem_bytes] > 0.0) ? (bs.med_ns / ref_base_ns[lc.elem_bytes]) : 1.0;

                fprintf(fp, "%s,%s,%u,%u,%u,%u,%.1f,%.1f,%.4f,%.2f,%.3f,%.1f,%.4f,%d\n",
                        lc.category, lc.name, lc.elem_bytes, lc.param0, lc.uniq_addrs, tg_thr,
                        bs.med_ns, bs.min_ns, tbps, b_per_core_cyc, slow,
                        bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpuph_p6_locked);
                printf("  %-18s %-24s (u=%2u): med=%7.1f us (%5.2fx) | %6.3f TB/s | P6=%.1f(L=%d)\n",
                       lc.category, lc.name, lc.uniq_addrs,
                       bs.med_ns / 1e3, slow, tbps,
                       bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_p6_locked);
            }
            fclose(fp);
        }

        /* =====================================================================
         * EXPERIMENT 2: 11-Swizzle Grid + Advancing 8-Hop Lat + silic0n#12 AoS/SoA
         * ===================================================================== */
        {
            const uint32_t NSW1D = 11u;
            const char *sw1d_names[NSW1D] = {
                "linear", "pad_p1", "pad_p2", "pad_p4",
                "xor_2d", "xor_3d", "swizzle_3d_int32", "swizzle_3d_u16sub",
                "swizzle_3d_u16mad", "xor_2d_precomp", "swizzle_3d_precomp"
            };
            id<MTLComputePipelineState> pRep[NSW1D], pAdv[NSW1D], pRot[NSW1D];
            for (uint32_t m = 0; m < NSW1D; ++m) {
                pRep[m] = make_pso(dev, lib, @"swizzle_tput_repeat_ilp4", m, 0u);
                pAdv[m] = make_pso(dev, lib, @"swizzle_lat_dep_adv8",     m, 0u);
                pRot[m] = make_pso(dev, lib, @"swizzle_tput_ilp4_rot",    m, 0u);
            }

            std::vector<uint32_t> strides = {
                1, 2, 4, 8, 15, 16, 31, 32, 33, 64, 66, 128, 256, 512, 744, 992, 1024
            };
            std::vector<uint32_t> rot_strides = {1, 31, 32, 33, 66, 128, 256, 512, 1024};

            std::string path = out_dir + "/tgem_swizzle_grid.csv";
            FILE *fp = fopen(path.c_str(), "w");
            if (!fp) return 1;
            fprintf(fp, "regime,swizzle,stride,base_off,uniq_addrs_32,uniq_addrs_16,ways_32_raw,ways_32_nobcast,ways_16_nobcast,avg_ways_32_rot,max_ways_32_rot,med_gpu_ns,min_gpu_ns,metric_val,dispatch_waves,per_wave_cyc_1296mhz,ior_gpuph_mhz,ior_gpuph_duty,ior_gpuph_p6_locked\n");

            /* Also write dedicated silic0n#12 AoS/SoA table (s in {64, 128, 66, 33}) */
            std::string path12 = out_dir + "/tgem_silic0n12_aos_soa.csv";
            FILE *fp12 = fopen(path12.c_str(), "w");
            if (!fp12) return 1;
            fprintf(fp12, "layout_name,byte_stride,word_stride,regime,swizzle,uniq_addrs_32,ways_32_nobcast,med_gpu_ns,metric_val,ratio_vs_linear,ior_gpuph_mhz,ior_gpuph_p6_locked\n");

            auto layout_label = [](uint32_t s) -> const char * {
                if (s == 64u)  return "soa_256B_s64";
                if (s == 128u) return "soa_512B_s128";
                if (s == 66u)  return "aos_264B_s66";
                if (s == 33u)  return "ctrl_132B_s33";
                return nullptr;
            };

            /* (A) Repeat-word ILP-4 Throughput */
            printf("\n=== EXPERIMENT 2A: Repeat-Word ILP-4 Throughput (TB/s, base=0, zero cross-bank rot) ===\n");
            printf("  %4s | %5s %5s %5s %5s %5s %5s %5s %5s %5s %5s %5s\n",
                   "Str", "lin", "pad1", "pad2", "pad4", "xor2", "xor3", "3di32", "3du16", "3dmad", "x2pre", "3dpre");
            uint32_t unm_iters = 1024u;
            double unm_bytes = 128.0 * 256.0 * (double)unm_iters * 4.0 * 4.0;
            uint32_t base0 = 0u;
            warm_p6(12);
            for (uint32_t s : strides) {
                double row_tb[NSW1D] = {0};
                warm_p6(4);
                for (uint32_t m = 0; m < NSW1D; ++m) {
                    id<MTLComputePipelineState> pso = pRep[m];
                    uint32_t sc = s;
                    int meas_cbs = 24;
                    if ((m == 0u && (s == 16u || s == 32u || s == 64u || s == 128u || s == 256u || s == 992u)) ||
                        (m == 1u && s == 31u) || ((m == 4u || m == 9u) && (s == 31u || s == 33u)) ||
                        (m == 5u && (s == 31u || s == 33u || s == 66u))) {
                        meas_cbs = 10;
                    }
                    BurstStats bs = run_homogeneous_burst(8, meas_cbs, ^(id<MTLComputeCommandEncoder> e) {
                        [e setComputePipelineState:pso];
                        [e setBuffer:initEven offset:0 atIndex:0];
                        [e setBuffer:sinkBuf offset:0 atIndex:1];
                        [e setBytes:&sc length:4 atIndex:2];
                        [e setBytes:&base0 length:4 atIndex:3];
                        [e setBytes:&unm_iters length:4 atIndex:4];
                        [e dispatchThreadgroups:MTLSizeMake(128, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                    });
                    double tbps = (unm_bytes / bs.med_ns) / 1e3;
                    row_tb[m] = tbps;
                    ConflictMetrics cm = analyze_pattern(m, s, base0, false);
                    fprintf(fp, "tput_repeat_ilp4,%s,%u,%u,%d,%d,%d,%d,%d,%.2f,%d,%.1f,%.1f,%.4f,4,0.00,%.1f,%.4f,%d\n",
                            sw1d_names[m], s, base0, cm.uniq32, cm.uniq16,
                            cm.ways32_raw, cm.ways32_nobcast, cm.ways16_nobcast,
                            cm.avg_ways32_rot, cm.max_ways32_rot,
                            bs.med_ns, bs.min_ns, tbps,
                            bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpuph_p6_locked);
                    if (const char *lbl = layout_label(s)) {
                        if (m == 0u || m >= 4u) {
                            fprintf(fp12, "%s,%u,%u,tput_repeat_ilp4,%s,%d,%d,%.1f,%.4f,%.4f,%.1f,%d\n",
                                    lbl, s * 4u, s, sw1d_names[m], cm.uniq32, cm.ways32_nobcast,
                                    bs.med_ns, tbps, tbps / row_tb[0],
                                    bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_p6_locked);
                        }
                    }
                }
                printf("  %4u | %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f %5.3f\n",
                       s, row_tb[0], row_tb[1], row_tb[2], row_tb[3], row_tb[4],
                       row_tb[5], row_tb[6], row_tb[7], row_tb[8], row_tb[9], row_tb[10]);
            }

            /* (B) TRUE Advancing 8-Hop Dependent Pointer-Chase Latency */
            printf("\n=== EXPERIMENT 2B: Advancing 8-Hop Dependent Latency (dispatch ns/step, 4 waves, bit0=1) ===\n");
            printf("  %4s | %6s %6s %6s %6s %6s %6s %6s %6s %6s %6s %6s\n",
                   "Str", "lin", "pad1", "pad2", "pad4", "xor2", "xor3", "3di32", "3du16", "3dmad", "x2pre", "3dpre");
            uint32_t lat_iters = 1024u;
            warm_p6(12);
            for (uint32_t s : strides) {
                double row_ns[NSW1D] = {0};
                warm_p6(4);
                for (uint32_t m = 0; m < NSW1D; ++m) {
                    id<MTLComputePipelineState> pso = pAdv[m];
                    uint32_t sc = s;
                    BurstStats bs = run_homogeneous_burst(4, 10, ^(id<MTLComputeCommandEncoder> e) {
                        [e setComputePipelineState:pso];
                        [e setBuffer:initOdd offset:0 atIndex:0];
                        [e setBuffer:sinkBuf offset:0 atIndex:1];
                        [e setBytes:&sc length:4 atIndex:2];
                        [e setBytes:&base0 length:4 atIndex:3];
                        [e setBytes:&lat_iters length:4 atIndex:4];
                        [e dispatchThreadgroups:MTLSizeMake(128, 1, 1) threadsPerThreadgroup:MTLSizeMake(128, 1, 1)];
                    });
                    double disp_ns_step = bs.med_ns / (double)(lat_iters * 8u);
                    double per_wave_cyc = (disp_ns_step / 4.0) * 1.296; /* 128 TGs / 32 cores = 4 waves */
                    row_ns[m] = disp_ns_step;
                    ConflictMetrics cm = analyze_pattern(m, s, base0, false);
                    fprintf(fp, "lat_dep_adv8,%s,%u,%u,%d,%d,%d,%d,%d,%.2f,%d,%.1f,%.1f,%.4f,4,%.2f,%.1f,%.4f,%d\n",
                            sw1d_names[m], s, base0, cm.uniq32, cm.uniq16,
                            cm.ways32_raw, cm.ways32_nobcast, cm.ways16_nobcast,
                            cm.avg_ways32_rot, cm.max_ways32_rot,
                            bs.med_ns, bs.min_ns, disp_ns_step, per_wave_cyc,
                            bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpuph_p6_locked);
                    if (const char *lbl = layout_label(s)) {
                        if (m == 0u || m >= 4u) {
                            fprintf(fp12, "%s,%u,%u,lat_dep_adv8,%s,%d,%d,%.1f,%.4f,%.4f,%.1f,%d\n",
                                    lbl, s * 4u, s, sw1d_names[m], cm.uniq32, cm.ways32_nobcast,
                                    bs.med_ns, disp_ns_step, row_ns[0] / disp_ns_step,
                                    bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_p6_locked);
                        }
                    }
                }
                printf("  %4u | %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f\n",
                       s, row_ns[0], row_ns[1], row_ns[2], row_ns[3], row_ns[4],
                       row_ns[5], row_ns[6], row_ns[7], row_ns[8], row_ns[9], row_ns[10]);
            }

            /* (C) Rotated ILP-4 (+0,+32,+64,+96) with exact 4-offset conflict analytics logged */
            printf("\n=== EXPERIMENT 2C: Rotated ILP-4 (+0,+32,+64,+96) Crossbar Contrast (TB/s) ===\n");
            warm_p6(12);
            for (uint32_t s : rot_strides) {
                double row_tb[NSW1D] = {0};
                warm_p6(4);
                for (uint32_t m = 0; m < NSW1D; ++m) {
                    id<MTLComputePipelineState> pso = pRot[m];
                    uint32_t sc = s;
                    int meas_cbs = (m == 0u && (s == 32u || s == 128u || s == 256u)) ? 10 : 24;
                    BurstStats bs = run_homogeneous_burst(8, meas_cbs, ^(id<MTLComputeCommandEncoder> e) {
                        [e setComputePipelineState:pso];
                        [e setBuffer:initOdd offset:0 atIndex:0];
                        [e setBuffer:sinkBuf offset:0 atIndex:1];
                        [e setBytes:&sc length:4 atIndex:2];
                        [e setBytes:&base0 length:4 atIndex:3];
                        [e setBytes:&unm_iters length:4 atIndex:4];
                        [e dispatchThreadgroups:MTLSizeMake(128, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                    });
                    double tbps = (unm_bytes / bs.med_ns) / 1e3;
                    row_tb[m] = tbps;
                    ConflictMetrics cm = analyze_pattern(m, s, base0, true);
                    fprintf(fp, "tput_ilp4_rot,%s,%u,%u,%d,%d,%d,%d,%d,%.2f,%d,%.1f,%.1f,%.4f,4,0.00,%.1f,%.4f,%d\n",
                            sw1d_names[m], s, base0, cm.uniq32, cm.uniq16,
                            cm.ways32_raw, cm.ways32_nobcast, cm.ways16_nobcast,
                            cm.avg_ways32_rot, cm.max_ways32_rot,
                            bs.med_ns, bs.min_ns, tbps,
                            bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpuph_p6_locked);
                }
                printf("  s=%4u | lin=%5.3f pad1=%5.3f xor2=%5.3f x2pre=%5.3f 3di32=%5.3f 3du16=%5.3f 3dmad=%5.3f 3dpre=%5.3f\n",
                       s, row_tb[0], row_tb[1], row_tb[4], row_tb[9], row_tb[6], row_tb[7], row_tb[8], row_tb[10]);
            }
            fclose(fp);
            fclose(fp12);
        }

        /* =====================================================================
         * EXPERIMENT 3A: Dynamic-TGEM Real Multi-Round Transposes (Guaranteed >=50 ms Windows!)
         *   + Symmetric Precomp Controls + Astra rect_xor_2r + ALL-Tile Verification
         * ===================================================================== */
        const size_t max_buf_bytes = 1024ULL * 1024ULL * sizeof(float) * 4ULL;
        id<MTLBuffer> bTileIn  = [dev newBufferWithLength:max_buf_bytes options:MTLResourceStorageModeShared];
        id<MTLBuffer> bTileOut = [dev newBufferWithLength:max_buf_bytes options:MTLResourceStorageModeShared];
        float *ptIn = (float *)bTileIn.contents;
        uint64_t rng = 0xCAFE51C0ULL;
        for (size_t i = 0; i < max_buf_bytes / sizeof(float); ++i) {
            ptIn[i] = (float)((int32_t)(sm64_next(&rng) & 0xFFFFu) - 32768) * (1.0f / 32768.0f);
        }

        {
            struct TileSpec {
                const char *name;
                uint32_t rows;
                uint32_t cols;
                uint32_t n_tiles;
                uint32_t rounds;
                int meas_cbs;
                bool measure_smc;
            };
            std::vector<TileSpec> tspecs = {
                {"tile_32x32_tgem",   32,  32, 1024, 641, 50, false}, /* >=50 ms guaranteed, 54 CBs <= 64 */
                {"tile_64x64_tgem",   64,  64,  256, 641, 50, false}, /* >=55 ms guaranteed */
                {"tile_32x128_attn",  32, 128,  256, 641, 50, true},  /* >=55 ms guaranteed */
                {"tile_16x512_32kb",  16, 512,  128, 513, 50, true},  /* >=52 ms guaranteed */
            };

            std::string path = out_dir + "/tgem_tile_kernels.csv";
            FILE *fp = fopen(path.c_str(), "w");
            if (!fp) return 1;
            fprintf(fp, "tile_kernel,swizzle,rows,cols,logical_tgem_bytes,metal_alloc_tgem_bytes,pso_max_threads_per_tg,n_tiles,rounds,med_gpu_us,min_gpu_us,eff_tgem_tbps,speedup_vs_linear,func_tiles_checked,func_mismatches,ior_window_ms,ior_gpu_avg_w,ior_gpu_mj_per_dispatch,ior_gpuph_mhz,ior_gpuph_duty,ior_gpuph_p6_locked,smc_phpc_w,smc_pmvr_w,smc_soc_w,smc_soc_mj_per_dispatch,smc_valid\n");

            printf("\n=== EXPERIMENT 3A: Dynamic-TGEM Verified Tile Transposes (Guaranteed >=50 ms, Symmetric Precomp) ===\n");
            warm_p6(12);
            for (const auto &ts : tspecs) {
                double linear_us = 0.0;
                /* Precompute exact CPU reference for ALL n_tiles tiles ONCE per shape! */
                std::vector<float> all_ref((size_t)ts.n_tiles * ts.rows * ts.cols);
                for (uint32_t t = 0; t < ts.n_tiles; ++t) {
                    cpu_reference_tile(ptIn + (size_t)t * ts.rows * ts.cols,
                                       all_ref.data() + (size_t)t * ts.rows * ts.cols,
                                       ts.rows, ts.cols, ts.rounds);
                }

                for (uint32_t m = 0; m < NTILE_MODES; ++m) {
                    id<MTLComputePipelineState> pso = (ts.cols == 32u) ? pTile32[m]
                                                    : (ts.cols == 64u) ? pTile64[m]
                                                    : (ts.cols == 128u) ? pTile128[m] : pTile512[m];
                    if (!pso) continue;

                    uint32_t log_b = tile_logical_bytes(ts.rows, ts.cols, m);
                    uint32_t alloc_b = align16(log_b);
                    uint32_t pso_max_thr = (uint32_t)[pso maxTotalThreadsPerThreadgroup];
                    uint32_t rds = ts.rounds;
                    uint32_t nt  = ts.n_tiles;
                    int lead_cbs = 4;
                    int meas_cbs = ts.meas_cbs;

                    memset(bTileOut.contents, 0, (size_t)nt * ts.rows * ts.cols * sizeof(float));
                    BurstStats bs = run_homogeneous_burst(lead_cbs, meas_cbs, ^(id<MTLComputeCommandEncoder> e) {
                        [e setComputePipelineState:pso];
                        [e setBuffer:bTileIn offset:0 atIndex:0];
                        [e setBuffer:bTileOut offset:0 atIndex:1];
                        [e setBytes:&rds length:4 atIndex:2];
                        [e setThreadgroupMemoryLength:alloc_b atIndex:0];
                        [e dispatchThreadgroups:MTLSizeMake(nt, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                    }, true);

                    double med_us = bs.med_ns / 1e3;
                    double min_us = bs.min_ns / 1e3;
                    if (m == 0u) linear_us = med_us;
                    double spdup = (linear_us > 0.0) ? (linear_us / med_us) : 1.0;

                    double tgem_moved = 2.0 * (double)ts.rounds * (double)ts.n_tiles * (double)ts.rows * (double)ts.cols * 4.0;
                    double eff_tbps = (tgem_moved / (med_us * 1e-6)) / 1e12;

                    /* Verify ALL n_tiles tiles (100% of output floats!) bit-for-bit! */
                    const float *po = (const float *)bTileOut.contents;
                    int mm_check = 0;
                    const size_t tot_elems = (size_t)ts.n_tiles * ts.rows * ts.cols;
                    for (size_t i = 0; i < tot_elems; ++i) {
                        uint32_t u_ref = 0, u_got = 0;
                        memcpy(&u_ref, &all_ref[i], 4);
                        memcpy(&u_got, &po[i], 4);
                        if (u_ref != u_got) mm_check++;
                    }

                    /* Tick-2 AppleSMC on key arms (linear, xor_2d, xor_2d_precomp, swizzle_3d_u16sub, swizzle_3d_precomp, rect_xor_2r, rect_xor_2r_precomp) */
                    SmcPowerReading smc_r;
                    bool want_smc = ts.measure_smc && (m == 0u || m == 4u || m == 5u || m == 9u || m == 11u || m == 12u || m == 13u);
                    if (sense && want_smc) {
                        SmcTickTracker tr = smc_tracker_start(sense);
                        uint64_t t_start = read_cntvct_ser();
                        while (!tr.reading.valid) {
                            NSMutableArray<id<MTLCommandBuffer>> *scbs = [NSMutableArray arrayWithCapacity:24];
                            for (int k = 0; k < 24; ++k) {
                                id<MTLCommandBuffer> cb = [queue commandBuffer];
                                id<MTLComputeCommandEncoder> e = [cb computeCommandEncoder];
                                [e setComputePipelineState:pso];
                                [e setBuffer:bTileIn offset:0 atIndex:0];
                                [e setBuffer:bTileOut offset:0 atIndex:1];
                                [e setBytes:&rds length:4 atIndex:2];
                                [e setThreadgroupMemoryLength:alloc_b atIndex:0];
                                [e dispatchThreadgroups:MTLSizeMake(nt, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                                [e endEncoding];
                                [cb commit];
                                [scbs addObject:cb];
                            }
                            [[scbs lastObject] waitUntilCompleted];
                            if (smc_tracker_poll(sense, tr)) break;
                            double elap = (double)(read_cntvct_ser() - t_start) / (double)cntfrq;
                            if (elap > 2.6) break;
                        }
                        smc_r = tr.reading;
                        /* Drain IOReport 120 Hz energy accumulator after the 1-2s SMC2 burst */
                        usleep(15000);
                        m1max_ior_snapshot_t drain_s;
                        m1max_ior_snapshot(sense, &drain_s);
                    }

                    double gpu_mj_disp = ((double)bs.dlt.gpu_energy_nj / 1e6) / (double)meas_cbs;
                    double soc_mj_disp = smc_r.valid ? (smc_r.soc_compute_w * (med_us * 1e-3)) : 0.0;

                    fprintf(fp, "%s,%s,%u,%u,%u,%u,%u,%u,%u,%.2f,%.2f,%.4f,%.4f,%u,%d,%.2f,%.3f,%.4f,%.1f,%.4f,%d,%.3f,%.3f,%.3f,%.4f,%d\n",
                            ts.name, tile_sw_names[m], ts.rows, ts.cols, log_b, alloc_b, pso_max_thr, ts.n_tiles, ts.rounds,
                            med_us, min_us, eff_tbps, spdup, ts.n_tiles, mm_check, bs.ior_window_ms,
                            bs.dlt.gpu_avg_watts, gpu_mj_disp,
                            bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_active_duty, bs.dlt.gpuph_p6_locked,
                            smc_r.phpc_w, smc_r.pmvr_w, smc_r.soc_compute_w, soc_mj_disp, smc_r.valid);

                    printf("  %-17s %-19s (alloc=%5u maxT=%4u) | %6.1f us (%4.2fx) | %5.3f TB/s | mm=%d/%u | win=%5.1fms GPU=%5.2fW%s\n",
                           ts.name, tile_sw_names[m], alloc_b, pso_max_thr, med_us, spdup, eff_tbps,
                           mm_check, ts.n_tiles, bs.ior_window_ms, bs.dlt.gpu_avg_watts,
                           smc_r.valid ? " [SMC2]" : "");
                    if (mm_check != 0) return 1;
                }
            }
            fclose(fp);
        }

        /* =====================================================================
         * EXPERIMENT 3B: Realistic Tile Reuse-Distance Sweep (rounds in {1, 2, 4, 8, 32})
         *   Tests exact amortization crossover of hoisting vs single-use staging (rounds=1)!
         * ===================================================================== */
        {
            std::string path = out_dir + "/tgem_reuse_sweep.csv";
            FILE *fp = fopen(path.c_str(), "w");
            if (!fp) return 1;
            fprintf(fp, "tile_kernel,rounds,swizzle,metal_alloc_tgem_bytes,med_gpu_us,min_gpu_us,speedup_vs_linear,func_mismatches,ior_gpuph_mhz,ior_gpuph_p6_locked\n");

            struct ReuseSpec {
                const char *name;
                uint32_t rows;
                uint32_t cols;
                uint32_t n_tiles;
                std::vector<uint32_t> modes;
            };
            std::vector<ReuseSpec> rspecs = {
                {"tile_32x128_attn", 32, 128, 1024, {0, 1, 4, 5, 9, 11}},
                {"tile_16x512_32kb", 16, 512,  512, {0, 4, 5, 9, 11, 12, 13}},
            };
            std::vector<uint32_t> reuse_rounds = {1u, 2u, 4u, 8u, 32u};

            printf("\n=== EXPERIMENT 3B: Tile Reuse-Distance Sweep (rounds in {1, 2, 4, 8, 32}) ===\n");
            warm_p6(10);
            for (const auto &rs : rspecs) {
                for (uint32_t rds : reuse_rounds) {
                    /* Compute exact reference on tile 0..n_tiles-1 for functional check */
                    std::vector<float> ref_all((size_t)rs.n_tiles * rs.rows * rs.cols);
                    for (uint32_t t = 0; t < rs.n_tiles; ++t) {
                        cpu_reference_tile(ptIn + (size_t)t * rs.rows * rs.cols,
                                           ref_all.data() + (size_t)t * rs.rows * rs.cols,
                                           rs.rows, rs.cols, rds);
                    }
                    double lin_us = 0.0;
                    for (uint32_t m : rs.modes) {
                        id<MTLComputePipelineState> pso = (rs.cols == 128u) ? pTile128[m] : pTile512[m];
                        uint32_t alloc_b = align16(tile_logical_bytes(rs.rows, rs.cols, m));
                        uint32_t nt = rs.n_tiles;
                        uint32_t rr = rds;
                        int meas_cbs = (rds <= 4u) ? 48 : 36;
                        warm_p6(8);
                        BurstStats bs = run_homogeneous_burst(8, meas_cbs, ^(id<MTLComputeCommandEncoder> e) {
                            [e setComputePipelineState:pso];
                            [e setBuffer:bTileIn offset:0 atIndex:0];
                            [e setBuffer:bTileOut offset:0 atIndex:1];
                            [e setBytes:&rr length:4 atIndex:2];
                            [e setThreadgroupMemoryLength:alloc_b atIndex:0];
                            [e dispatchThreadgroups:MTLSizeMake(nt, 1, 1) threadsPerThreadgroup:MTLSizeMake(256, 1, 1)];
                        });
                        double med_us = bs.med_ns / 1e3, min_us = bs.min_ns / 1e3;
                        if (m == 0u) lin_us = med_us;
                        double spdup = (lin_us > 0.0) ? (lin_us / med_us) : 1.0;

                        const float *po = (const float *)bTileOut.contents;
                        int mm = 0;
                        const size_t tot = (size_t)rs.n_tiles * rs.rows * rs.cols;
                        for (size_t i = 0; i < tot; ++i) {
                            uint32_t ur = 0, ug = 0;
                            memcpy(&ur, &ref_all[i], 4);
                            memcpy(&ug, &po[i], 4);
                            if (ur != ug) mm++;
                        }
                        fprintf(fp, "%s,%u,%s,%u,%.2f,%.2f,%.4f,%d,%.1f,%d\n",
                                rs.name, rds, tile_sw_names[m], alloc_b, med_us, min_us, spdup, mm,
                                bs.dlt.gpuph_weighted_mhz, bs.dlt.gpuph_p6_locked);
                        if (mm != 0) {
                            fprintf(stderr, "ERROR: Reuse sweep mismatch %s r=%u m=%s\n", rs.name, rds, tile_sw_names[m]);
                            return 1;
                        }
                    }
                    printf("  %-17s rounds=%2u complete (all 0 mismatches)\n", rs.name, rds);
                }
            }
            fclose(fp);
        }

        if (sense) m1max_sense_destroy(sense);
        printf("\ntgem_swizzle_3digit complete.\n");
        return 0;
    }
}
