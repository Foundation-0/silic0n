# Apple7 Metal TGEM 3-Digit SRAM Swizzle Study

This study tests threadgroup memory (TGEM) bank conflicts and address swizzles on an Apple M1 Max GPU (32-core Apple7, 32,768 B max TGEM per threadgroup). It measures the 3-digit base-32 swizzle `(x + 23*(x>>5) + 31*(x>>10)) & 31` from Foundation-0/silic0n#11 alongside linear, row-padded, 2D-XOR, 3D-XOR, and rectangular XOR layouts. It also tests the packed array-of-structures (AoS) 264 B layout against structure-of-arrays (SoA) 256 B and 512 B layouts from Foundation-0/silic0n#12.

## Summary of Live Hardware Findings

All 700 benchmark rows across 5 CSV files ran with the GPU frequency residency classifier locked at `P6 = 1296.0 MHz` (`>= 85%` active duty and `>= 90%` P6 residency among active ticks). All 70 functional transpose self-test runs and all 47 timed tile runs passed with zero bit mismatches across 100% of tiles.

1. **Apple7 TGEM bank law (conflict ways and bank spacing):** With 32 unique 4 B words per SIMDgroup instruction, conflict cost depends on both conflict ways and active bank spacing. On adjacent banks (`0..nb-1`), 2-way costs `1.03x` (`122.7 us` vs `119.6 us` at 1-way), rising to `1.87x` (`223.5 us`, 4-way), `3.56x` (`426.2 us`, 8-way), `6.94x` (`830.3 us`, 16-way), and `11.38x` (`1361.8 us`, 32-way). On evenly spaced zero-broadcast banks (`u32_s4`, `u32_s8`, `u32_s16`), 4-way (`175.0 us`, `1.46x`), 8-way (`354.6 us`, `2.96x`), and 16-way (`742.3 us`, `6.20x`) take `10.6%–21.7%` lower time than adjacent banks, matching the bank-0 broadcast control `W4..W16` (`185.6 us`, `352.4 us`, `687.7 us`, `17.0%–17.3%` lower time than `K4..K16`). Bank spacing, rather than hardware broadcast alone, accounts for the `K` versus `W` gap. Four non-contiguous scalar loads to disjoint banks (`+0, +1025, +2050, +3075`) run `3.34x` faster than four same-bank scalar loads (`426.5 us` vs `1424.2 us`), matching the `uint4`-merged contiguous control (`425.5 us`).
2. **In-loop arithmetic versus precomputed addresses:** On `32x32`, in-loop 3-digit swizzles (`2.66x`) match hoisted `swizzle_3d_precomp` (`2.67x`). On larger tiles, in-loop 3-digit indexing loses to linear on `64x64` (`0.72x` for `int32`, `0.71x` for `u16mad`, `0.94x` for `u16sub`), splits on `32x128` (`1.08x` for `u16sub`, `0.93x` for `int32` and `u16mad`), and gives modest gains on `16x512` (`1.06x` for `int32` and `u16mad`, `1.11x` for `u16sub`). Hoisting addresses out of the inner loop (`swizzle_3d_precomp`) reaches `2.67x` on `32x32`, `2.46x` on `64x64`, `2.42x` on `32x128`, and `2.05x` on `16x512`.
3. **Rectangular XOR at the 32,768 B ceiling (`16x512`):** Padding by +1 column needs `32,832 B` and cannot fit in Apple7 TGEM. Rectangular XOR `512*r + (c ^ (2*r))` uses `0 B` extra memory, visits all 32 banks (`1`-way) across all 256 column pairs, and runs unhoisted at `1110.1 us` (`1.83x` vs linear, `1.26x` over this kernel's linear-index `xor_2d` form at `1398.8 us`; unhoisted `xor_2d` cost varies with source expression form). Across reuse counts `{1, 2, 4, 8, 32}`, unhoisted `rect_xor_2r` leads at `rounds = 2` (`1.07x`) and `rounds = 4` (`1.17x`), while hoisted `swizzle_3d_precomp` overtakes it at `rounds = 8` (`1.40x` vs `1.33x`) and reaches `2.05x` at `rounds = 513`.
4. **Packed AoS 264 B negative control:** At stride 66 words (`264 B`), raw linear indexing is `2`-way (`1.996 TB/s`, `106.7 ns`). Applying any swizzle degrades throughput by `2.59x` to `10.04x` (`0.770 TB/s` for 3-digit `u16sub`, `0.327 TB/s` for `2D-XOR`, `0.199 TB/s` for `3D-XOR`).

## Exact Certificates (Unified 1024 x 1024 Domain)

Both the C++ harness and the pure-Python verifier exhaustively sweep all `1,048,576` pairs (`stride` in `1..1024`, `base` in `0..1023`) for all five swizzles and record exact witnesses in `data/tgem_swizzle_exact_certs.json`.

- **32,768-address equivalence:** `(x + 23*(x>>5) + 31*(x>>10)) & 31` matches the `ushort` shift-subtract form `(x - ((d1<<3) + d1) - d2) & 31` with `0` CPU and `0` GPU mismatches across all `32,768` addresses.
- **Power-of-two base-alignment qualifier:** Every power-of-two stride `1..1024` is `1`-way for `swizzle_3d` at `base = 0`. Non-zero bases can collide. At `(stride=1, base=1)`, words `23` and `32` both map to bank `23` (`2`-way). At `(stride=64, base=64)`, words `576` and `2048` both map to bank `30` (`2`-way), and only `64 / 1024` (`6.25%`) of bases satisfy `base mod 1024 < 64` for `1`-way.
- **Unified `1024 x 1024` worst-case conflict ways:** `swizzle_3d` peaks at `8`-way (32-lane at `(33, 0)`, 16-lane at `(66, 0)`). `fib_21_13` peaks at `16`-way at `(527, 15)` (`15`-way at `base = 0`). `pad_p1` peaks at `32`-way at `(31, 31)` (also `32`-way at `(993, 0)` and `(1024, 0)`, `31`-way at `(31, 0)`). Both `xor_2d` and `xor_3d` peak at `32`-way at `(31, 31)`.
- **`16x512` column-pair enumeration (256 pairs):** `rect_xor_2r` visits `32` distinct banks (`1`-way) on every pair, while `swizzle_3d` visits `18` distinct banks (`2`-way).

## Experiment 1: Apple7 TGEM Bank Law

Full 51-row dataset: `data/tgem_bank_law_apple7.csv`. Each probe launches `32,768` threads (`128` threadgroups x `256` threads, or `256` x `128` for race-free 4-SIMDgroup `volatile` stores where each SIMDgroup owns a disjoint 2,048-word slice). `ladder_nobcast` packs active banks contiguously (`0..nb-1`), while `width_4B_uint` (`u32_s4/s8/s16`) spaces active banks evenly across all 32 banks with zero broadcast.

| Category | Case | Uniq/32 | Median (us) | Slowdown | Eff BW (TB/s) | B / core-cyc |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `ladder_nobcast` | `K1_nobcast_32uniq` | 32 | 119.6 | 1.000x | 2.244 | 54.11 |
| `ladder_nobcast` | `K2_nobcast_32uniq` | 32 | 122.7 | 1.026x | 2.187 | 52.73 |
| `ladder_nobcast` | `K4_nobcast_32uniq` | 32 | 223.5 | 1.869x | 1.201 | 28.96 |
| `ladder_nobcast` | `K8_nobcast_32uniq` | 32 | 426.2 | 3.563x | 0.630 | 15.19 |
| `ladder_nobcast` | `K16_nobcast_32uniq` | 32 | 830.3 | 6.941x | 0.323 | 7.80 |
| `ladder_nobcast` | `K32_nobcast_32uniq` | 32 | 1361.8 | 11.384x | 0.197 | 4.75 |
| `ladder_broadcast` | `W1_bcast32x_1uniq` | 1 | 122.4 | 1.023x | 2.193 | 52.89 |
| `ladder_broadcast` | `W4_bcast8x_4uniq` | 4 | 185.6 | 1.552x | 1.446 | 34.87 |
| `ladder_broadcast` | `W8_bcast4x_8uniq` | 8 | 352.4 | 2.946x | 0.762 | 18.37 |
| `ladder_broadcast` | `W16_bcast2x_16uniq` | 16 | 687.7 | 5.749x | 0.390 | 9.41 |
| `ladder_broadcast` | `W32_bcast1x_32uniq` | 32 | 1359.8 | 11.367x | 0.197 | 4.76 |
| `arbitration_probe` | `cross16_same_bank` | 32 | 122.2 | 1.021x | 2.197 | 52.98 |
| `arbitration_probe` | `cross8_same_bank` | 32 | 223.5 | 1.868x | 1.201 | 28.96 |
| `arbitration_probe` | `intra16_split2_banks` | 32 | 829.6 | 6.935x | 0.324 | 7.80 |
| `ilp4_crossbar` | `ilp4_same_bank0_scalar` | 32 | 1424.2 | 11.906x | 0.189 | 4.54 |
| `ilp4_crossbar` | `ilp4_disjoint_4_scalar` | 32 | 426.5 | 3.566x | 0.629 | 15.17 |
| `ilp4_crossbar` | `ilp4_contig_vec4_merged` | 32 | 425.5 | 3.557x | 0.631 | 15.21 |
| `store_stride_4B` | `store_u32_s1_racefree` | 32 | 249.2 | 2.083x | 1.077 | 25.98 |
| `store_stride_4B` | `store_u32_s32_racefree` | 32 | 1446.8 | 12.094x | 0.185 | 4.47 |
| `width_2B_ushort` | `u16_s1` | 32 | 123.4 | 1.000x | 1.088 | 26.23 |
| `width_2B_ushort` | `u16_s64` | 32 | 1527.4 | 12.380x | 0.088 | 2.12 |
| `width_4B_uint` | `u32_s1` | 32 | 124.3 | 1.039x | 2.159 | 52.06 |
| `width_4B_uint` | `u32_s2` | 32 | 126.4 | 1.056x | 2.124 | 51.22 |
| `width_4B_uint` | `u32_s4` | 32 | 175.0 | 1.463x | 1.534 | 36.99 |
| `width_4B_uint` | `u32_s8` | 32 | 354.6 | 2.964x | 0.757 | 18.25 |
| `width_4B_uint` | `u32_s16` | 32 | 742.3 | 6.205x | 0.362 | 8.72 |
| `width_4B_uint` | `u32_s32` | 32 | 1475.4 | 12.333x | 0.182 | 4.39 |
| `width_4B_uint` | `u32_s64` | 32 | 1531.4 | 12.801x | 0.175 | 4.23 |
| `width_8B_uint2` | `u64_s1` | 32 | 137.4 | 1.000x | 3.907 | 94.21 |
| `width_8B_uint2` | `u64_s16` | 32 | 1645.2 | 11.972x | 0.326 | 7.87 |
| `width_16B_uint4` | `u128_s1` | 32 | 223.6 | 1.000x | 4.801 | 115.78 |
| `width_16B_uint4` | `u128_s8` | 32 | 1656.4 | 7.407x | 0.648 | 15.63 |

The adjacent-bank `K4 -> K8 -> K16 -> K32` step ratios are `1.91x`, `1.95x`, and `1.64x`. Across the `4 B`, `8 B`, and `16 B` width sweeps, conflict time plateaus at a `128 B` stride (`u32_s32` vs `u32_s64`, `u64_s16` vs `u64_s32`, `u128_s8` vs `u128_s16`), consistent with 32 banks of 4 B words. The `2 B` sweep reaches `128 B` at its final point `u16_s64` (`1527.4 us`).

## Experiment 2: 11-Swizzle Grid and AoS vs SoA Layouts

Full datasets: `data/tgem_swizzle_grid.csv` (473 rows across 11 arms and 3 regimes) and `data/tgem_silic0n12_aos_soa.csv` (64 rows). In `tput_repeat_ilp4`, each lane issues 4 repeated loads per iteration. In `tput_ilp4_rot`, the 4 loads step across `+0, +32, +64, +96` words with a per-iteration shift (`(it & 7) << 7` in-loop or `(it & 7) << 10` hoisted), and the CSV logs the exact offset-averaged (`avg_ways_32_rot`) and peak (`max_ways_32_rot`) conflict ways.

In `lat_dep_adv8`, odd word values (`bit 0 = 1`) advance `step = (step + (v & 1)) & 7` across `+(step << 10)`, visiting 8 distinct 1,024-word regions on 8,192-word swizzles and 4 distinct regions on 4,096-word padded arms. Hoisted controls (`xor_2d_precomp` and `swizzle_3d_precomp`) apply the same `+(step << 10)` shift inside the loop. The shift preserves base-0 conflict ways on 181 of 187 grid rows, while 6 rows vary across hops (`xor_3d` alternates `32`-way and `16`-way at `s = 66` and varies at `s = 744, 992`, and in-loop 3-digit arms vary `6`-way to `7`-way at `s = 744`). Reported latency divides whole-dispatch GPU time by `8,192` dependent steps (`4` dispatch waves).

In-loop `swizzle_3d_u16sub` (`1.149 TB/s`, `130.4 ns` at `s = 1`) beats both `swizzle_3d_int32` (`1.018 TB/s`, `138.9 ns`) and `swizzle_3d_u16mad` (`1.018 TB/s`, `138.6 ns`). The Apple Metal backend can fold `-(d1<<3)-d1` into a 16-bit `imadd` by `23`, so the difference comes from replacing `+ ushort(31)*d2` with `- d2` rather than avoiding multiply instructions completely. The 8,192-word swizzles wrap at `8,192` logical words (creating 2x/4x intra-warp reuse for `linear` at `s = 512` and `1024`), while row-padding wraps at `4,096` logical words (`128` rows of `32` words).

### AoS 264 B vs SoA 256 B / 512 B (Matched 4 B Loads, Base = 0)

| Layout | Stride (B / w) | Swizzle | Ways (b=0) | Tput (TB/s) | Tput Ratio | Lat (ns/step) | Lat Ratio |
| :--- | :---: | :--- | :---: | :---: | :---: | :---: | :---: |
| `ctrl_132B_s33` | 132 / 33 | `linear` | 1 | 2.032 | 1.000x | 104.8 | 1.000x |
| `ctrl_132B_s33` | 132 / 33 | `xor_2d` | 32 | 0.173 | 0.085x | 215.4 | 0.487x |
| `ctrl_132B_s33` | 132 / 33 | `swizzle_3d_u16sub` | 8 | 0.776 | 0.382x | 144.4 | 0.726x |
| `soa_256B_s64` | 256 / 64 | `linear` | 32 | 0.177 | 1.000x | 230.4 | 1.000x |
| `soa_256B_s64` | 256 / 64 | `xor_2d` | 2 | 1.418 | 8.028x | 125.4 | 1.838x |
| `soa_256B_s64` | 256 / 64 | `swizzle_3d_u16sub` | 1 | 1.149 | 6.507x | 130.4 | 1.766x |
| `soa_256B_s64` | 256 / 64 | `xor_2d_precomp` | 2 | 2.044 | 11.575x | 106.7 | 2.159x |
| `soa_256B_s64` | 256 / 64 | `swizzle_3d_precomp` | 1 | 2.001 | 11.332x | 105.1 | 2.192x |
| `aos_264B_s66` | 264 / 66 | `linear` | 2 | 1.996 | 1.000x | 106.7 | 1.000x |
| `aos_264B_s66` | 264 / 66 | `xor_2d` | 16 | 0.327 | 0.164x | 206.1 | 0.517x |
| `aos_264B_s66` | 264 / 66 | `xor_3d` | 32 | 0.199 | 0.100x | 193.3 | 0.552x |
| `aos_264B_s66` | 264 / 66 | `swizzle_3d_u16sub` | 8 | 0.770 | 0.386x | 146.0 | 0.730x |
| `aos_264B_s66` | 264 / 66 | `swizzle_3d_precomp` | 8 | 0.735 | 0.368x | 122.6 | 0.870x |
| `soa_512B_s128` | 512 / 128 | `linear` | 32 | 0.183 | 1.000x | 230.5 | 1.000x |
| `soa_512B_s128` | 512 / 128 | `xor_2d` | 4 | 1.380 | 7.532x | 132.5 | 1.739x |
| `soa_512B_s128` | 512 / 128 | `xor_2d_precomp` | 4 | 1.473 | 8.043x | 109.7 | 2.101x |
| `soa_512B_s128` | 512 / 128 | `swizzle_3d_precomp` | 1 | 2.001 | 10.926x | 104.8 | 2.199x |

On `aos_264B_s66`, `xor_3d` is `32`-way at `base = 0` (`tput_repeat_ilp4`) and alternates `32`-way and `16`-way across the 8 `lat_dep_adv8` hops (mean `24`-way, yielding `193.3 ns`).

## Experiment 3A: Functional Multi-Round Tile Kernels and Energy

Full 47-row dataset: `data/tgem_tile_kernels.csv`. All four shapes (`32x32`, `64x64`, `32x128`, `16x512`) perform genuine row-write to column-read register exchanges on every round and allocate TGEM dynamically via `setThreadgroupMemoryLength:` (`metal_alloc_tgem_bytes`). Every arm passes bit-exact verification against a CPU reference across 100% of tiles (`1024/1024`, `256/256`, `256/256`, `128/128`). `pso_max_threads_per_tg` is Metal's static `maxTotalThreadsPerThreadgroup` dispatch limit while every measured kernel dispatches `256` threads per threadgroup.

Energy values are rail-based estimates. `IOReport` GPU energy is collected over bursts of `52.91–191.06 ms` (`50` measured command buffers). Tick-2 `AppleSMC` SoC compute power (`PHPC + PMVR`, both strictly positive on all 12 rows) is collected in a separate sustained burst and multiplied by median dispatch time.

| Tile Kernel | Swizzle | Alloc (B) | MaxThr | Median (us) | Speedup | Eff BW (TB/s) | IOR Win (ms) | IOR GPU (mJ) | SMC SoC (mJ) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `tile_32x32_tgem` | `linear` | 4096 | 1024 | 2687.8 | 1.00x | 2.001 | 139.8 | 60.24 | - |
| `tile_32x32_tgem` | `pad_p1` | 4224 | 1024 | 1016.8 | 2.64x | 5.288 | 54.7 | 47.79 | - |
| `tile_32x32_tgem` | `xor_2d` | 4096 | 1024 | 1000.3 | 2.69x | 5.375 | 53.5 | 45.55 | - |
| `tile_32x32_tgem` | `swizzle_3d_u16sub` | 4096 | 1024 | 1009.6 | 2.66x | 5.326 | 53.7 | 50.83 | - |
| `tile_32x32_tgem` | `swizzle_3d_precomp` | 4096 | 1024 | 1006.4 | 2.67x | 5.343 | 53.5 | 52.10 | - |
| `tile_64x64_tgem` | `linear` | 16384 | 1024 | 2645.8 | 1.00x | 2.032 | 136.3 | 53.83 | - |
| `tile_64x64_tgem` | `pad_p1` | 16640 | 1024 | 1067.6 | 2.48x | 5.037 | 56.5 | 44.73 | - |
| `tile_64x64_tgem` | `xor_2d_precomp` | 16384 | 768 | 1239.6 | 2.13x | 4.338 | 65.4 | 46.66 | - |
| `tile_64x64_tgem` | `xor_3d_precomp` | 16384 | 768 | 1077.2 | 2.46x | 4.992 | 56.9 | 46.13 | - |
| `tile_64x64_tgem` | `swizzle_3d_u16sub` | 16384 | 768 | 2825.9 | 0.94x | 1.903 | 145.2 | 103.45 | - |
| `tile_64x64_tgem` | `swizzle_3d_u16mad` | 16384 | 704 | 3736.7 | 0.71x | 1.439 | 190.9 | 121.21 | - |
| `tile_64x64_tgem` | `swizzle_3d_precomp` | 16384 | 768 | 1075.2 | 2.46x | 5.001 | 56.1 | 44.61 | - |
| `tile_32x128_attn` | `linear` | 16384 | 1024 | 2631.2 | 1.00x | 2.044 | 136.5 | 44.18 | 83.39 |
| `tile_32x128_attn` | `pad_p1` | 16512 | 1024 | 1057.4 | 2.49x | 5.085 | 55.3 | 33.23 | - |
| `tile_32x128_attn` | `xor_2d` | 16384 | 832 | 1636.9 | 1.61x | 3.285 | 84.8 | 72.83 | 90.75 |
| `tile_32x128_attn` | `xor_2d_precomp` | 16384 | 896 | 1609.6 | 1.63x | 3.341 | 83.5 | 52.22 | 77.28 |
| `tile_32x128_attn` | `xor_3d_precomp` | 16384 | 896 | 1082.1 | 2.43x | 4.969 | 57.3 | 46.35 | - |
| `tile_32x128_attn` | `swizzle_3d_int32` | 16384 | 1024 | 2843.5 | 0.93x | 1.891 | 149.1 | 115.58 | - |
| `tile_32x128_attn` | `swizzle_3d_u16sub` | 16384 | 1024 | 2445.0 | 1.08x | 2.199 | 126.6 | 101.88 | 146.87 |
| `tile_32x128_attn` | `swizzle_3d_precomp` | 16384 | 896 | 1086.8 | 2.42x | 4.948 | 57.5 | 46.07 | 61.79 |
| `tile_16x512_32kb` | `linear` | 32768 | 768 | 2027.4 | 1.00x | 2.123 | 104.9 | 36.05 | 59.89 |
| `tile_16x512_32kb` | `xor_2d` | 32768 | 576 | 1398.8 | 1.45x | 3.077 | 73.0 | 55.89 | 68.46 |
| `tile_16x512_32kb` | `xor_2d_precomp` | 32768 | 512 | 1178.8 | 1.72x | 3.651 | 62.0 | 40.66 | 58.84 |
| `tile_16x512_32kb` | `xor_3d_precomp` | 32768 | 512 | 1081.7 | 1.87x | 3.978 | 57.4 | 38.73 | - |
| `tile_16x512_32kb` | `swizzle_3d_u16sub` | 32768 | 640 | 1822.4 | 1.11x | 2.361 | 94.2 | 68.27 | 95.13 |
| `tile_16x512_32kb` | `swizzle_3d_precomp` | 32768 | 512 | 990.1 | 2.05x | 4.346 | 53.2 | 35.29 | 52.69 |
| `tile_16x512_32kb` | `rect_xor_2r` | 32768 | 640 | 1110.1 | 1.83x | 3.877 | 59.0 | 47.49 | 59.57 |
| `tile_16x512_32kb` | `rect_xor_2r_precomp` | 32768 | 384 | 1180.0 | 1.72x | 3.647 | 62.6 | 36.74 | 51.10 |

## Experiment 3B: Reuse-Distance Amortization Sweep

Full 65-row dataset: `data/tgem_reuse_sweep.csv` (`rounds` in `{1, 2, 4, 8, 32}`, `0` mismatches, `100%` P6 locked). On single-use staging (`rounds = 1`), global memory traffic dominates and hoisting adds overhead. On `16x512`, unhoisted `rect_xor_2r` leads at `rounds = 2` and `rounds = 4`, and hoisted `swizzle_3d_precomp` overtakes it at `rounds = 8`.

| Tile Kernel | Rounds | `linear` (us) | `xor_2d` (us) | `xor_2d_precomp` (us) | `swizzle_3d_u16sub` (us) | `swizzle_3d_precomp` (us) | `pad_p1` / `rect_xor_2r` (us) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `tile_32x128_attn` | 1 | 53.4 | 53.6 | 53.9 | 54.5 | 54.7 | 52.4 (`pad_p1`) |
| `tile_32x128_attn` | 2 | 63.6 | 55.4 | 54.6 | 56.5 | 56.0 | 53.3 (`pad_p1`) |
| `tile_32x128_attn` | 4 | 93.5 | 65.4 | 62.9 | 76.8 | 57.1 | 55.5 (`pad_p1`) |
| `tile_32x128_attn` | 8 | 156.8 | 101.1 | 98.2 | 134.4 | 73.6 | 72.5 (`pad_p1`) |
| `tile_32x128_attn` | 32 | 539.5 | 336.2 | 333.3 | 485.4 | 226.2 | 225.9 (`pad_p1`) |
| `tile_16x512_32kb` | 1 | 54.8 | 56.1 | 57.6 | 58.4 | 58.8 | 55.5 (`rect_xor_2r`) |
| `tile_16x512_32kb` | 2 | 63.3 | 64.0 | 62.6 | 69.9 | 62.0 | 59.0 (`rect_xor_2r`) |
| `tile_16x512_32kb` | 4 | 83.2 | 79.2 | 75.2 | 88.8 | 73.7 | 71.2 (`rect_xor_2r`) |
| `tile_16x512_32kb` | 8 | 133.9 | 117.9 | 104.2 | 141.8 | 95.8 | 100.4 (`rect_xor_2r`) |
| `tile_16x512_32kb` | 32 | 490.2 | 363.4 | 312.0 | 466.9 | 270.9 | 281.4 (`rect_xor_2r`) |

## Build and Verification

All compiled binaries and build mode markers are written outside this study folder into `../bin/`. Switching between telemetry mode (`HAVE_M1MAX_SENSE=1`) and standalone Metal mode (`SENSE_DIR=/nonexistent`, `HAVE_M1MAX_SENSE=0`) triggers an automatic rebuild without `make clean`. Standalone Metal mode still requires macOS on Apple Silicon.

```bash
# 1. Offline verification (pure Python 3 stdlib, 3-mode -I parity + SHA256SUMS + full 1024^2 sweep)
./r4.sh

# 2. Build and run live functional selftest (standalone Metal mode, no telemetry helper required)
make SENSE_DIR=/nonexistent selftest

# 3. Build and run live functional selftest (with IOReport/SMC telemetry helper auto-detected)
make selftest
```
