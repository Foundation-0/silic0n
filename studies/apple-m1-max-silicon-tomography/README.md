# Apple M1 Max Silicon Tomography

This study measures the physical microarchitecture, machine arithmetic, memory hierarchy, accelerator concurrency, and hardware telemetry of a single Apple M1 Max laptop (`MacBookPro18,2`, `t6001`, 64 GiB LPDDR5, macOS 27.2.1).

It catalogs 45 empirical discoveries (`D001`-`D045`) backed by 25 independent clean-room verification audits (`V001`-`V024` plus `V011b`), 123 SHA-256 artifact digests, and an offline verifier that checks all exact mathematical and RTL identities without Apple Silicon hardware.

Run `./check.sh` on Linux or macOS (Python 3 standard library only) to verify `DISCOVERIES_CATALOG.json`, every exact `Part-E` (deterministic mathematical and bit-level) identity, prose-to-catalog bindings, and `SHA256SUMS` across three isolated Python modes (`-I -B`, `-I -O -B`, `-I -B -W error`).

## Headline Verified Results

Every claim carries a Law-4 classification label (an explicit claim-tier tag separating deterministic proofs from sampled measurements): `exact` (`Part-E`: deterministic hardware registers, fused tables, and bit-exact arithmetic) or `sampled` (`Part-I`: timed silicon measurements on one `MacBookPro18,2` under macOS 27.2.1, graded `E4` when independently replicated by a clean-room verifier harness).

| Finding | Law-4 Label | Audit ID | Measured Result |
| :--- | :--- | :--- | :--- |
| SPMI/CLVR voltage DAC grid (`D001`) | `exact` | `V004` | 52/52 unique fused voltages satisfy $\lfloor k \cdot 3.125\text{ mV}\rfloor$ ($p = 2.500 \times 10^{-28}$) |
| Metal wired working set and buffer cap (`D007`) | `exact` | `V013` | `51.84 GiB` default working set (81% of 64 GiB), `38.88 GiB` max single buffer (75%) |
| P-core L2 and inclusive SLC (`D009`) | `sampled` (`E4`) | `V012` | `12 MiB` per-cluster P-L2 (resolving `8 MiB` DT entry), `48 MiB` inclusive SLC matching P L2 DTLB reach |
| Firestorm DMP VA-segment gate (`D011`) | `sampled` (`E4`) | `V015` | Exact Bit-32 (`4 GiB`) comparator `(ptr >> 32) == (aop >> 32)` (`6/6` bits `26..31` fire, `8/8` bits `32..39` silent) |
| Compute `MTLBuffer` compression (`D019`) | `sampled` (Refuted) | `V007` | Falsified at `1.0000015x` to `1.000003x` `GFX DCS RD` bytes (0 B compressed) |
| AMX 4,096 B stride cliff (`D020`) | `sampled` (`E4`) | `V008` | `-28.8%` FP64 / `-27.9%` FP32 drop, `+64 B` fails, `+128 B` restores `100%` peak (`+45.3%`) |
| GPU sync DVFS lockout and Group 13 (`D021`, `D022`) | `sampled` (`E4`) | `V009`, `V018` | Sync `waitUntilCompleted` drops DRAM GEMV `-33.8%` to `-34.9%`, Group 13 true hit is $1 - 2M/(H+M)$ |
| `ushort` shift-sub `(23,31)` swizzle (`D024`) | `exact` + `sampled` | `V019`, `V021` | `0/8,192` exact bijection, beats `int32` on `16/16` cells by `+10.4%` to `+14.2%` (`1.215 TB/s`) |
| Cross-engine FP32/FP16 parity (`D026`) | `exact` | `V017` | `0/4,096` bit diffs across P-AMX, E-AMX, Metal `simdgroup_float8x8`, and `fmaf()`, GPU FP32 flushes subnormals |
| ANE `H13` `Q15.16` MAC + 2 RTL gates (`D031`) | `exact` | `V022` | Signed 32-bit `Q15.16` + RNA (`2^30` range), sign-magnitude input gate `|prod| >= 32768`, early-zero `e_a+e_b < -16` |
| ANE dual-path memory and HW LUT (`D032`-`D035`) | `sampled` (`E4`) | `V023` | `100%` SLC-bypass weight DMA (`56 GB/s`), `4.0 MiB` activation SRAM cliff, `lut4_g64` `4.15x` DRAM cut vs `int4_blk64` CPU fallback |
| 3-engine simultaneous braiding (`D038`) | `sampled` (`E4`) | `V024` | `21.89 TF` (`V024`: `51.4 W` SoC `PSVR`, `64.5 W` sys `PSTR`) and `21.77 TF` (`exp7`: `60.3 W` `PSVR`, `68.0 W` `PSTR`) |
| Rootless hardware telemetry cadence (`D042`) | `sampled` (`E4`) | `V020` | `IOReport AMC` `1,215.1 Hz` (`0.82 ms`), `GPU Energy (nJ)` `120.4 Hz`, `IOHID PMU` `33.0 Hz`, `0%` E-core jitter |

## Study Files

| File | Purpose |
| :--- | :--- |
| [STUDY.md](STUDY.md) | Full monograph covering all 45 discoveries (`D001`-`D045`), 25 audits, falsifications, and Appendix A register |
| [DISCOVERIES_CATALOG.json](DISCOVERIES_CATALOG.json) | Machine-readable catalog with Law-4 labels, scopes, 25 audit verdicts, 14 Holm-Bonferroni tests, and 123 SHA-256 digests |
| [verify_study.py](verify_study.py) | Offline pure-stdlib Python 3 verifier for catalog invariants, 5 exact Part-E mathematical suites, prose bindings, and `SHA256SUMS` |
| [check.sh](check.sh) | Portable POSIX shell runner invoking `verify_study.py` under 3 isolated Python modes plus checksum verification |
| [SHA256SUMS](SHA256SUMS) | SHA-256 digests for all study files in this folder |
| [LICENSE](LICENSE) | Apache License 2.0 |

## Cross-Links

- Sibling studies in this repository: [conductive-medium-elmore-sram-certs](../../studies/conductive-medium-elmore-sram-certs/STUDY.md), [causal endocrine duality and tensor-tile IC](../../projects/frontier-specs/specs/01_CAUSAL_ENDOCRINE_DUALITY_AND_TENSOR_TILE_IC.md), and [exact integer deterministic reduction](../../projects/frontier-specs/specs/04_EXACT_INTEGER_DETREDUCE_SCALE_OUT.md).
- Companion raw CSVs, C/ObjC++/Metal/CoreML harnesses, and ML-specific workload studies live in `Moissanite-Labs`:
  - GPU, AMX, TGEM swizzle, and sparse attention harnesses: https://github.com/Moissanite-Labs/kernels/pull/51
  - Unprivileged `IOReport`, `AppleSMC`, and `IOHID` telemetry portals and C/Python reproducers: https://github.com/Moissanite-Labs/sense/pull/22
  - Full synthesis records, Neural Engine runs, and telemetry design notes: https://github.com/Moissanite-Labs/weft-loom/pull/54

## License

Apache License 2.0. `WEIGHTS=0` (this directory contains only text, JSON metadata, and pure-stdlib verification scripts, with zero model weights or binary artifacts).
