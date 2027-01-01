# Apple M1 Max Silicon Tomography: Microarchitecture, Exact Machine Arithmetic, Memory Physics, and Telemetry

Run `./check.sh` on Linux or macOS with Python 3 to check the frozen catalog (`DISCOVERIES_CATALOG.json`), five exact Part-E mathematical suites, prose-to-catalog bindings, and `SHA256SUMS` across three isolated Python modes (`-I -B`, `-I -O -B`, and `-I -B -W error`). No Apple Silicon hardware or third-party packages are needed to run offline verification.

All measurements were collected directly on one physical Apple M1 Max laptop (`MacBookPro18,2`,
`t6001`, chip revision `0x11`, fuse revision `7`, 64 GiB SK Hynix LPDDR5, 8 Firestorm
performance cores, 2 Icestorm efficiency cores, 32-core Apple7 Metal GPU, 16-core H13 Apple
Neural Engine, macOS 27.2.1 / Darwin 27.2.0). Unprivileged hardware counters (`IODeviceTree`,
`libIOReport.dylib`, `AppleSMC`, `IOHIDEventSystemClient`), inline ARM64 assembly, native Metal
compute kernels, Accelerate AMX routines, and hardware-verified CoreML graphs produced every raw
record. No web searches or prior-art lookups were used.

## Scope, Power Stratification, and Claim-Tier Glossary

Every discovery (`D001` through `D045`) and clean-room verification audit (`V001` through `V024`
plus `V011b`) uses explicit claim-tier labels (following the Aletheia Law-4 reporting convention,
which requires every claim to state whether it is exact, sampled, or an external anchor, along
with its hardware scope):

- **`exact` (`Part-E`, 10 discoveries):** Deterministic hardware registers, factory-fused
  `IODeviceTree` tables, exact integer ratios, and bit-exact arithmetic or RTL gate tests whose
  outputs do not depend on wall-clock sampling noise.
- **`sampled` (`Part-I`, 35 discoveries):** Live latency, bandwidth, power, thermal, clock, and
  storage measurements sampled on this single host. Each sampled claim carries an evidence grade:
  `E2_REPEAT` (multi-trial sweep by one harness), `E3_REIMPLEMENTED` (corroborated by hardware
  counters or an independent probe layout), `E4_REPLICATED` (replicated with zero shared code by
  an independent clean-room verifier harness), `E5_LAW` (verified hardware quantization or RTL
  law with exact statistical or bit-level proof), or `FALSIFIED` (refuted by clean-room control).
- **`anchor`:** External numerical or architectural reference bounds cited only for comparison.

Measurements split across two recorded host power phases (labeled `Wave 1` and `Waves 2-4` in
`DISCOVERIES_CATALOG.json`). `Wave 1` covers early baseline probes (`D009`, `D011`, and `D015`
initial sweeps, plus static firmware dumps `D001`-`D006`) taken on battery at 79% charge with
fans at 0 RPM. `Waves 2-4` cover all follow-up microarchitecture probes, Metal/AMX grids,
thermal tomography, clock metrology, NVMe sweeps, all Neural Engine runs (`D031`-`D038`), and
all 25 clean-room audits (`V001`-`V024`, `V011b`), all run plugged into 140W USB-PD 3.1 EPR AC
power at the 76%-80% battery-health cap (`NSProcessInfo.isLowPowerModeEnabled = false`,
`thermalState = 0`) and serialized under an atomic benchmark lock.

Power figures distinguish two distinct `AppleSMC` telemetry rails throughout this study: `PSVR`
reports SoC package voltage-regulator power (compute die rails), while `PSTR` reports total
system power (SoC plus display, DRAM, storage, fans, and board conversion losses).

| Audit Summary Metric | Count | Breakdown |
| :--- | :--- | :--- |
| Total cataloged discoveries | 45 (`D001`-`D045`) | Firmware/DVFS (8), CPU/Memory (10), GPU/AMX (12), ANE (8), Physical/Telemetry (7) |
| Law-4 epistemic split | 10 `exact` / 35 `sampled` | Exact bit-level proofs separated strictly from sampled physical telemetry |
| Clean-room verifier audits | 25 (`V001`-`V024`, `V011b`) | 20 `VERIFIED`, 1 `REPAIRED TO VERIFIED` (`V011b`), 3 `PARTIAL / REPAIRED` (`V011`, `V015`, `V016`), 1 `FALSIFIED` (`V007`) |
| Holm-Bonferroni FWER suite | 14 / 14 pass ($\alpha = 0.05$) | Maximum adjusted $p_{\mathrm{adj}} = 3.984 \times 10^{-3}$ |
| SHA-256 bound raw artifacts | 123 digests | Recorded in `DISCOVERIES_CATALOG.json` (companion raw files linked in Section 7) |

---

## 1. Silicon Topology, Firmware Fuses, and Voltage-Frequency Laws (`D001`-`D008`)

Dynamic voltage and frequency scaling (DVFS) adjusts clock speed and supply voltage together to control power. On M1 Max, factory-fused operating tables live inside `IODeviceTree` under `arm-io/pmgr`.

### 1.1 Exact 3.125 mV SPMI/CLVR Buck DAC Quantization (`D001`, `exact`, `V004`)

Across all PMGR voltage tables (efficiency cluster, performance clusters P0 and P1, four GPU quadrants, Neural Engine, fabric ring, display, and SRAM rails), there are 52 unique non-zero fused voltages spanning 400 mV to 1,068 mV. All 52 values satisfy integer floor truncation of a $3.125\text{ mV} = 25/8\text{ mV} = 1/320\text{ V}$ digital-to-analog converter (DAC) step:

$$
v_{\mathrm{mV}} = \left\lfloor \frac{25k}{8} \right\rfloor \iff \left\lceil \frac{8 v_{\mathrm{mV}}}{25} \right\rceil \le \left\lfloor \frac{8(v_{\mathrm{mV}} + 1) - 1}{25} \right\rfloor.
$$

In the closed integer range $[400, 1100]\text{ mV}$ (701 integers), exactly 225 integers belong to this grid (density $32.10\%$). Under a without-replacement uniform null, the exact hypergeometric probability of 52/52 matches is

$$
p = \frac{\binom{225}{52}}{\binom{701}{52}} = 2.4995 \times 10^{-28}
$$

(and over the tight observed range $[400, 1068]\text{ mV}$, 215 of 669 integers lie on the grid, yielding $\binom{215}{52}/\binom{669}{52} = 2.1187 \times 10^{-28}$). Both integer ratios are re-checked with zero floating-point rounding inside `verify_study.py`.

### 1.2 Intra-Die Asymmetry, Turbo Plateau, and Inverted E-Core SRAM (`D002`, `exact`, `V004`)

Fused voltage tables expose silicon binning variation inside one die. Performance clusters P0
(`voltage-states5`) and P1 (`voltage-states13`) diverge above 1,752 MHz, cross over at 2,208
MHz, and step up by +91 mV (P0) and +103 mV (P1) between 2,676 MHz and 2,904 MHz ($d\ln P / d\ln
f = 3.84$ to $4.24$ under $P \propto V^2 f$). Above 2,904 MHz, all five turbo bins (2,904,
3,036, 3,132, 3,168, and 3,228 MHz) sit on a completely flat voltage plateau at 950 mV (P0) and
962 mV (P1), with SRAM fixed at 1,068 mV.

SRAM voltage polarity reverses between core types. P-core SRAM stays +106 to +172 mV above logic
across all states, whereas E-core SRAM sits -138 mV below logic at 2,064 MHz (718 mV SRAM vs 856
mV logic). The 32-core GPU divides into four independent 8-core voltage quadrants
(`voltage-states9/14/15/16`) clocked at $3888\text{ MHz} / \{10, 8, 6, 5, 4, 3\}$, reaching
`[878, 881, 893, 893] mV` at 1,296 MHz (16 mV peak spread at 648 and 972 MHz). The elementwise
maximum matches `pmp/agx-dvfs-state-voltages` on 7/7 states. The Neural Engine runs six linear
240 MHz steps from 300 to 1,500 MHz (`550` to `884 mV`).

### 1.3 Power Splitters, Bandwidth Thresholds, Dark `ANE1`, and OS Defects (`D003`-`D008`)

- **Power and bandwidth governance (`D003`, `exact` + `sampled`, `V004`, `V010`):** `AppleCLPC`
  splits package power into fixed Q16 fractions of 60.00% GPU, 33.00% CPU, and 7.00% ANE.
  `ApplePMPv2` enforces Q16.16 bandwidth upshift thresholds with 1.00 GB/s hysteresis: global
  DRAM `dcs` (`73.63 / 147.17 / 204.77 GB/s`), GPU fast (`40.00 / 79.95 / 111.24 GB/s`), GPU
  slow (`75.00 / 149.00 / 208.00 GB/s`), fabric ring `afr` (`307.20 / 552.96 GB/s`), and `ane0`
  (`15.0 / 20.0 GB/s`). GPU states `P4/P5/P6` hard-pin minimum DRAM frequency floors `min_dcs =
  {1, 2, 3}`, confirmed live when a single 32-thread GPU ALU threadgroup pinned `DCS_F5` to
  100.0% at idle memory bandwidth. PMP's 5 ms `LIFETIME-SERVO` wear integrator sets a 3.00x
  tighter gain on GPU (`ki = 0.0009`) than on P-cores (`0.0003`) or E-cores (`0.0`).
- **Dark-silicon phantom `ANE1` (`D004`, `exact` + `sampled`, `V004`, `V010`, `V020`, `V023`):**
  Nine subsystems wire a second Neural Engine cluster (`ANE1`), including a dangling phandle
  `0x14f` and its own die-fused diode offset `Ta010m = 4.400 + 6.407 = 10.807 C`. Under full
  16-core `ANE0` load (`VC40 = 0.890 V`, `Ta06 = 56.8-66.6 C`), `ANE1` remains completely dark
  (`VC50/51 = 0.000 V`, `ANE1 RD/WR/ACT = 0`, `Ta0E = 10.8070 C` frozen).
- **OS and DeviceTree discrepancies (`D005`, `exact`, `V003`, `V004`, `V005`, `V010`):** Five
  deterministic defects appear on macOS 27.2.1. First, `system_profiler` reports `LowPowerMode:
  Yes` while `pmset powermode` is `2` and `NSProcessInfo.isLowPowerModeEnabled` is `false`, even
  on 140W AC. Second, `AGXAcceleratorG13X` overflows signed 32-bit integers on 64 GiB RAM
  (`AGXParameterBufferMaxSize = -845,676,544`, representing 3.21 GiB unsigned). Third,
  `hw.memsize_usable` (`67,480,469,504 B == chosen/carveout-memory-map/region-id-24`) truncates
  to 32 bits (`3,055,960,064 B = 0xB6264000`) in `hw.cachesize[0]` and `host_basic_info`.
  Fourth, `IODeviceTree` lists `8 MiB` P-core L2 while `sysctl` reports `12 MiB`. Fifth, power
  domain 57 carries a literal string typo `DCS_31_31`.
- **EL0 registers and Metal wired limits (`D006`, `D007`, `exact` + `sampled`, `V005`,
  `V013`):** Unprivileged user space reads `CNTFRQ_EL0 = 24 MHz` and `DCZID_EL0 = 0x4`, which
  zeroes exact 64 B blocks inside a 128 B cache line (64/64 bytes zeroed, 64/64 adjacent
  sentinel bytes intact), while `CTR_EL0` traps `SIGILL`. On 64 GiB RAM with default
  `iogpu.wired_limit_mb = 0`, Metal sets exact 16 KiB page-quantized caps:

$$
\mathrm{recommendedMaxWorkingSetSize} = \left\lceil 0.81 \cdot 2^{22} \right\rceil \cdot 16384 = 55{,}662{,}788{,}608\text{ B} = 51.8400\text{ GiB},
$$

$$
\mathrm{maxBufferLength} = \left\lfloor \frac{3}{4} \cdot 3{,}397{,}387 \right\rfloor \cdot 16384 = 41{,}747{,}087{,}360\text{ B} = 38.8800\text{ GiB}.
$$

File-backed `mmap` wrapped via `newBufferWithBytesNoCopy:` executes zero-copy on GPU but bills 100.0% immediately to `device.currentAllocatedSize`. It does not bypass the 51.84 GiB wired cap.

- **SLC DSID Rosetta Stone and GPU PLL lockstep (`D008`, `sampled`, `V018`):** Live `IOReport`
  `AMC Stats` dataset groups map cleanly: `Group 0` is CPU (P and E shared), `Group 11` is
  `ANE0` (exact 128 B/count), `Group 13` is GPU (`Shared` and `Private`, 64 B beats), and `Group
  16` is primary display `DISP0` (100% SLC bypass, `Hits = 0` across 9/9 captures and `V018`).
  GPU PLLs `CLK019` (`PLL_GFX01`) and `CLK020` (`PLL_GFX23`) run in strict lockstep (`0` ticks
  difference in `V018`, `<= 64` ticks even during a single-threadgroup dispatch).

---

## 2. CPU and Memory Microarchitecture (`D009`-`D018`)

The System Level Cache (SLC) is a 48 MiB on-die cache sitting between all compute engines and 512-bit LPDDR5 memory (8 AMCC controllers by 4 planes, 32 DCS 16-bit channels). A Data Translation Lookaside Buffer (DTLB) caches virtual-to-physical 16 KiB page translations.

```text
  +--------------------+  +--------------------+  +--------------+  +------------------+  +------------------+
  | P-Cluster 0 (4P)   |  | P-Cluster 1 (4P)   |  | E-Cluster 2E |  | 32-Core GPU (4Q) |  | 16-Core ANE H13  |
  | 128K L1D | 12M L2  |  | 128K L1D | 12M L2  |  | 64K L1D|4M L2|  | 8K L1D | 32K TGEM|  | 4.0 MiB Act SRAM |
  | P-AMX0 (140 GB/s)  |  | P-AMX1 (140 GB/s)  |  | E-AMX(92GB/s)|  | (Group 13, 64B)  |  | (Group 11, 128B) |
  +---------+----------+  +---------+----------+  +------+-------+  +--------+---------+  +---+----------+---+
            |                       |                    |                   |                | Act      | Wt
            |  LDR alloc / LDNP bypass (Group 0)         |                   | Allocates      | 99.5%    | 100%
            +-----------------------+--------------------+-------------------+----------------+ SLC hit  | Bypass
                                    |                                                                    |
                          +---------v----------------------------------------+                           |
                          |   48 MiB Inclusive SLC (8 AMCC x 4 Planes)       |  (DISP0 Group 16 bypass)  |
                          |   Matches P-Core L2 DTLB Reach (3072 x 16 KiB)   |                           |
                          +-------------------------+------------------------+                           |
                                                    |                                                    |
                          +-------------------------v----------------------------------------------------v-+
                          |   64 GiB Unified LPDDR5 (32 DCS Channels, 512-bit, ~368 GB/s GPU / 56 GB/s ANE)|
                          +--------------------------------------------------------------------------------+
```

### 2.1 Cache and DTLB Hierarchy (`D009`, `sampled`, `V012`)

Page-local random pointer-chasing deconfounds cache capacity from TLB misses and resolves the
DeviceTree 8 MiB vs `sysctl` 12 MiB P-L2 discrepancy. Single-core Firestorm latency stays flat
at 4.98 to 5.35 ns (16 cycles) through 8.0 MiB, rolls off smoothly across 8.5 to 11.5 MiB (6.1
to 10.4 ns), and lands on the SLC plateau at exact 12.0 MiB (24 MiB aggregate across P0 and P1,
matching 8P streaming bandwidth of 194.4 GB/s at 24 MiB). SLC latency steps sharply at exact
48.0 MiB (22.9 ns at 46 MiB to 31.9 ns at 48 MiB, flat through 64 MiB), proving 48 MiB inclusive
effective capacity rather than 60 MiB exclusive.

| Structure | Firestorm P-Core | Icestorm E-Core | Measured Latency / Reach |
| :--- | :--- | :--- | :--- |
| L1D Cache | 128 KiB, 8-way | 64 KiB, 8-way | 3.00 cyc ptr-chase (`0.93 ns` P, `1.455 ns` E) |
| L1 DTLB (16 KiB pages) | 160 entries (`32 x 5`) | 128 entries (`32 x 4`) | +6.0 cyc L1 DTLB miss penalty on P-core |
| Shared L2 Cache | 12 MiB / 4P cluster | 4 MiB / 2E cluster | `4.98 ns` (`16 cyc`) P, `6.2 ns` E |
| L2 DTLB (16 KiB pages) | 3,072 entries (`256 x 12`) | 1,024 entries (`256 x 4`) | Exact `48 MiB` P reach (= SLC), `16 MiB` E reach |
| Inclusive SLC | 48 MiB shared | 48 MiB shared | `14.6-17.6 ns` P (`page_local_rand`), `56-75 ns` E |
| Unified LPDDR5 DRAM | 64 GiB shared | 64 GiB shared | `97.3 ns` TLB-warm P, `200 ns` cold DRAM + PTW |

### 2.2 XNU `pthread_join()` Turnstile Trap and 64 B vs 128 B Coherency (`D010`, `sampled`, `V014`)

Calling `pthread_join()` from a default or interactive thread on macOS invokes XNU turnstile
priority inheritance, promoting a `QOS_CLASS_BACKGROUND` Icestorm worker straight onto a
Firestorm P-core (frequency jumps 1.29 to 2.52 GHz, peaking 3.06 GHz, and faking 50 GB/s 1E DRAM
bandwidth). Signaling completion via an atomic flag before joining restores genuine 2.0 GHz
Icestorm execution (`16-19 GB/s` 1E read).

With E-cores frequency-verified, false sharing splits cleanly by core type. `E<->E` contention drops 3.0x to 3.5x at exact 64 B (`stlr` 10.1 to 2.9 ns, `ldaddal` 38.6 to 13.4 ns, matching `DCZID_EL0 = 64 B`), while `P<->E` (`46.7` to `13.9 ns`) and `P<->P` `ldaddal` (`45.0` to `7.0 ns`) enforce full 128 B coherency lines.

### 2.3 Firestorm DMP and the Bit-32 (4 GiB) VA-Segment Gate (`D011`, `sampled`, `V015` PARTIAL / REPAIRED)

A Data-Memory-Dependent Prefetcher (DMP) inspects values loaded from memory, recognizes
pointers, and speculatively fetches their targets. Using XOR-obfuscated timing harnesses
(`otool`-verified zero software dereferences), scanning an array of pointers (AoP) on Firestorm
slashes cold dereference latency 6.3x to 9.5x on positions `0..7` (197.8 ns baseline to 31.25 ns
median, 20.83 ns min), activating at 3 to 4 valid pointers. Icestorm E-cores show zero DMP
activity. The engine is fill-time (silenced when AoP hits L1D: 189.3 ns), strictly 8 B aligned
(4 B misalignment gives 198.6 ns), and tolerant of ARM64 top-byte-ignore tags.

Clean-room audit `V015` refuted unconstrained cross-region DMP and uncovered the exact hardware virtual-address comparator via a single-bit sweep (`verify_015c_dmp_exact_bit.c`):

$$
\mathrm{DMP\_fires} \iff (\mathrm{ptr} \gg 32) = (\mathrm{aop} \gg 32).
$$

DMP fired on 6/6 tested address differences at bits 26 through 31 (64 MiB to 2 GiB) and went
100.0% silent on 8/8 differences at bits 32 through 39 (4 GiB to 512 GiB, Fisher exact $p = 1 /
\binom{14}{6} = 3.33 \times 10^{-4}$). Because macOS `malloc` (`0x0077...`) and
`mmap`/`MTLBuffer` (`0x0001...`) differ at bit 38, standard heap pointer arrays targeting mapped
pools silence DMP completely.

### 2.4 Non-Temporal `LDNP`, `DC ZVA`, Execution Engine, Atomics, and NEON (`D012`-`D018`)

- **`LDNP` SLC bypass and `DC ZVA` (`D012`, `sampled`, `V016` PARTIAL / REPAIRED):** Streaming
  96 MiB with normal `ldr` evicts a hot 24 MiB working set from SLC (`17.60` to `35.38 ns`),
  whereas non-temporal `ldnp` preserves it (`18.75 ns`). Live `IOReport` in `V016` confirmed
  `11.3 MB` vs `35.8 MB` `DCS RD` (`3.17x` fewer DRAM misses). `V016` also repaired an earlier
  `+25%` 8P read claim to an unrolling artifact: matched 128 B-unrolled 8P `ldp` (`119.5 GB/s`)
  nearly equals `ldnp` (`121.7 GB/s`, `+1.8%`). Full-line `2 x 64 B` `DC ZVA` eliminates
  read-for-ownership traffic and hits `244.7 GB/s` (8P), `91.9 GB/s` (2E), and `300.5-304.5
  GB/s` wall (`8P+2E`). CPU reads show zero hardware compression across zero, constant, and
  random patterns (`116-119 GB/s`).
- **Pipeline bypasses and ISA idioms (`D013`, `sampled`, `V014`):** Both Firestorm and Icestorm
  execute pure pointer chases in exact 3.00 cycles via load-to-AGU bypass (inserting any 1-cycle
  ALU op jumps latency by +2.0 cycles to 5.00 cycles). Only `mov` with immediate zero breaks
  register dependencies at rename (`0.30 cyc/pair`, zero integer physical registers consumed),
  while `eor` and `sub` self-zeroing take `1.98 cyc/pair` and allocate physical registers.
  Firestorm forwards all partial store-to-load overlaps (`st1 -> ld8` in `5.03 cyc`, zero 4K/16K
  false aliasing), incurs `0.0` cycles of FP subnormal penalty with constant-time
  `fdiv`/`fsqrt`, learns random 4,096-bit branch patterns with 0% misprediction, and has a
  256-entry L1 BTB.
- **Atomics, OOO structures, NEON, fabric ports, and LZ4 (`D014`-`D018`, `sampled`, explorer
  replicated):** Under 8P+2E contention on one cache line, ARM64 LL/SC (`ldaxr/stlxr`) achieves
  higher aggregate throughput (`19.1` vs `15.0 Mops/s`) by hoarding L1D lines while starving
  E-cores to `0.0%` progress. LSE `ldaddal` preserves fairness (`94.0%` P / `6.0%` E).
  Core-to-core coherency jumps 4.0x across clusters (`40.6 ns` intra-P vs `173.5 ns` `P0<->P1`,
  `144.1 ns` direct `spin_casal`). True DRAM-miss sleds measure Firestorm ROB at 600-630 entries
  (7-8x NOP compression), Int/FP-PRF at 360-380, and load queue at 128 vs Icestorm ROB 80-96 and
  Int-PRF 76. Stream prefetchers keep an exact 4:1 ratio (`16` P streams vs `4` E streams, `256
  B` E stride cutoff). Firestorm executes 4 NEON pipes/cyc (`sdot.4s` `206.6 GMAC/s/core`,
  `sqrdmlah.8h` `103.3 GMAC/s/core`, `cnt.16b` 32 nibbles/cyc, `tbl1` 4/cyc vs 3x-cracked `tbl4`
  at 1.33/cyc). All 8P+2E cores cap near `120 GB/s` DRAM read (`171.5 GB/s` copy), splitting
  into `~140 GB/s` per P-cluster port and `~92 GB/s` on E-cluster. Hardware LZ4 decompression
  hits `47.83 GB/s` on 8P (`8.96x` NVMe), alongside `18.30 GB/s` SHA-256 and `11.05 GB/s`
  AES-128-CBC.

---

## 3. Unified Memory, Metal GPU, AMX, and Cross-Engine Seams (`D019`-`D030`)

### 3.1 Falsification of Compute `MTLBuffer` Compression (`D019`, `sampled`, `V007` FALSIFIED)

Initial multi-iteration sweeps produced an apparent 643 GB/s speedup on zero-filled Metal
buffers. Clean-room `V007` and follow-up calibration tables (`V021`, canonical warm 100-row
verifier table plus 100 explorer rows across `16` to `256 MiB` `Shared` and `Private` buffers,
5 entropy patterns, 0 checksum mismatches) falsified compute buffer compression completely.
Using `reps = 1` per command buffer removes wave-local 48 MiB SLC reuse: all five patterns
(`zero_0x00`, `const_0x01`, `lowent_2b`, `ramp`, `prng_null`) match within `0.6%` to `3.9%`
(`V007`: `301.6-303.5 GB/s`, `V021` warm `128/256 MiB` medians `364.1` and `364.8 GB/s`), and
live hardware counters read `GFX DCS RD / logical_read = 1.000000x` to `1.000003x` (zero bytes
compressed).

### 3.2 AMX 3-Engine Topology and the 4,096 B Stride Cliff (`D020`, `sampled`, `V008`)

M1 Max houses exactly three physical AMX matrix coprocessors: one per P-cluster (`2P = 2,708
GFLOPS` FP32, `4P = 2,670` showing zero gain past 2 threads) plus one quarter-rate E-cluster
engine (`2E = 126 GFLOPS`, additive `2P+2E = 2,834 GFLOPS`). Matrices whose leading dimension is
a multiple of 4,096 B (`N = 1024` FP32 or `N = 512` FP64) suffer severe cache-set aliasing
(`-28.8%` FP64, `-27.9%` FP32 inverse control). Clean-room `V008` proved the exact minimum
padding law: `+64 B` pad still crashes (`1,022 GFLOPS`), whereas `+128 B` pad restores 100% peak
throughput (`1,387 GFLOPS`, `+45.3%`).

### 3.3 Sync `waitUntilCompleted` DVFS Lockout and the `Group 13` 64 B Beat Trap (`D021`, `D022`, `V009`, `V018`)

Apple's GPU governor targets 85% utilization (`sgx/gpu-perf-tgt-utilization`). Calling
`waitUntilCompleted` synchronously between short Metal dispatches drops active duty below 85%,
locking the GPU at its 388.8 MHz P1 floor (3.33x compute loss) or a 777.6 to 972 MHz PID
oscillation. Because PMP couples DRAM clock floors to GPU P-states (`D003`), locking `GPUPH`
into `P1/P2` crashes 134 MB FP16 GEMV DRAM bandwidth by `-33.8%` to `-34.9%` (`362-368` down to
`235-240 GB/s`). Pipelined command buffers ramp to full 1,296 MHz (`P6`) within 16.7 to 20.4 ms.

Live `AMC Stats` counters also contain a subtle double-counting trap on `DSID Group 13`. The GPU
issues 64 B read beats into 128 B SLC lines. Every cold 128 B DRAM miss logs one Miss (`m` first
beats) followed immediately by one spurious Hit (`m` second beats landing on the newly filled
line). With $h_{\mathrm{true}}$ genuine 64 B hits and $m$ cold 128 B misses, raw counters report
$H = h_{\mathrm{true}} + m$ and $M = m$, so the naive ratio $H/(H+M)$ saturates at a false 50.0%
floor (`50.19%` measured when true hit rate was `0.63%`). The exact algebraic correction
recovers true beat hit rate:

$$
\mathrm{Hit}_{\mathrm{true}} = 1 - \frac{2M}{H + M} = \frac{h_{\mathrm{true}}}{h_{\mathrm{true}} + 2m}.
$$

In `V018`, $(H+M)\cdot 64 / (\mathrm{GFX}+\mathrm{GFX1})_{\mathrm{RD}} = 0.9984$, $M \cdot 128 / \mathrm{GFX\_DCS\_RD} = 1.0009$, and the corrected formula yields `0.39%` vs `0.63%` from raw fabric-to-DCS byte counters.

### 3.4 Apple7 ALU Dissection, Register Occupancy, TGEM Swizzle, and Sparse Attention (`D023`-`D025`)

- **ALU pipes and register spill wall (`D023`, `sampled`, peer catch resolved):** Apple7
  executes FP32/FP16 at `10.0-10.1 TFLOPS`, `INT16` at `8.05 TIOPS` (3.2x faster than
  quarter-rate `INT32` at `2.52 TIOPS`), and transcendentals on a 1/10-rate SFU. Mid-range dips
  in an initial register sweep were identified during peer review as `V009` DVFS aliasing (486
  MHz lock, `0.328%` CV). Locked-P6 pipelined sweeps across 60 precompiled pipelines are
  strictly monotonic up to 120 live FP32 registers (`4.54` to `4.72 TFLOPS`), with hardware
  spilling starting strictly at 128 registers (`2.95 TF` at 128, `0.97 TF` at 144 = 4.9x loss,
  `0.20 TF` at 224 = 24.1x loss).
- **14.4x TGEM bank wall and zero-multiply `ushort (23,31)` (`D024`, `exact` + `sampled`,
  `V019`, `V021`):** Threadgroup memory (TGEM, 32 KiB per threadgroup) has 32 banks of 4 B (128
  B period). Locked-P6 high-ILP sweeps show a 14.4x conflict collapse (`2.483` down to `0.172
  TB/s` at stride 32). On Apple7's quarter-rate `INT32` pipe, `pad+1` (`1.77-1.89 TB/s`,
  collapsing to `0.658 TB/s` at anti-diagonal stride 31) and `XOR` (`1.66-1.90 TB/s`, 0 extra
  bytes) beat `int32` digit-skew `(23,31)` at stride 32 (`V019`). Rewriting `(23,31)` with
  shift-and-subtract in `ushort` exploits Apple7's `8.05 TIOPS` 16-bit pipe:

$$
\left(u - ((u \gg 5) \ll 3) - (u \gg 5) - (u \gg 10)\right) \bmod 32 \equiv \left(x + 23\lfloor x/32\rfloor + 31\lfloor x/1024\rfloor\right) \bmod 32.
$$

This identity holds with `0 / 8,192` mismatches over $x \in [0, 8191]$ (verified in
`verify_study.py`). On live silicon (`V021`), `u16(23,31)` beats `int32(23,31)` on 16/16 cells
by `+10.4%` to `+14.2%` (`1.206-1.217 TB/s`, `47/48` explorer cells `+11.1%` median, `+13.5%`
over `u16` multiply-add), beats `pad+1` at stride 31 (`+14.4%` to `+76%`), and remains the sole
zero-blind-spot swizzle across all 14 strides (analytical worst-case conflict `{2, 1, 8, 1}`
over strides `{31, 32, 33, 1024}`). Inside 32 KiB TGEM, wrapped stride-1024 addresses hit at
most 8 distinct words and trigger 4x hardware broadcast.

- **Sparse attention pruning paradox and AMX screening (`D025`, `sampled`, `V008`/`V009`
  mechanisms verified):** Pruning 128K-context attention by 87.5% accelerates pipelined Metal
  `7.84x` (`2,407` to `307 us`). Under synchronous `waitUntilCompleted`, that speedup drops
  active GPU duty below 85% and triggers `V009` lockout (`516 us`, destroying `-40.5%` of the
  gain, and `-68.6%` at 8K). Offloading block centroid screening to `+128 B`-padded 2P-AMX
  speeds `N = 32K` (an exact 4,096 B `V008` aliasing cliff) by `+69.8%` (`41.6` to `24.5 us =
  171.1 GB/s`, `2.37x` faster than pipelined Metal) and `N = 128K` by `+38.3%` (`1.53x` faster
  than Metal). Preliminary union-gather `WD-CSD v5` micro-benchmarks are excluded here while
  undergoing a Wave-5 rebuild.

### 3.5 Cross-Engine Bit-Exact Arithmetic and Unified Memory Seams (`D026`-`D030`)

- **Bit-exact SGEMM parity and subnormal asymmetry (`D026`, `exact`, `V017`):** Across 1,050
  accumulation-tree probes and an ill-conditioned 64x64 FP32 matrix multiply (`2,982 ULP` drift
  vs FP64), P-AMX, E-AMX, Metal `simdgroup_float8x8`, and scalar sequential `fmaf()` agree with
  **`0 / 4,096` bit differences** (strict `k = 0..N-1` sequential FMA order, `210/210` match vs
  NEON 4-lane `116/210`). Edge cases diverge cleanly: Metal FP32 forces `DAZ = ON` and `FTZ =
  ON` (flushing subnormals to `0x00000000`), while Metal FP16 preserves exact IEEE subnormals
  (`DAZ = OFF`, `FTZ = OFF`, matching NEON FP16). `simdgroup_half8x8` accumulates strictly in
  16-bit FP16 (`+65280+65280-65280 -> +Inf`). AMX and vDSP preserve `-0.0` (`0x80000000`) and
  canonicalize NaN payloads to `0x7fc00000`.
- **Unified memory, SLC residency, and 2-engine braiding (`D027`-`D030`, `sampled`):** Single
  `256 x 256` matrix calls favor AMX (`28.0 us` vs `252.5 us` Metal, 9x win), crossing over to
  Metal FP16 at batch `B = 8..16` (`B = 512`: `4.20 ms` Metal vs `27.60 ms` 1T AMX).
  Page-aligned `MTLBuffer(bytesNoCopy:)` wraps 64 MiB in `39.5 us` vs `1,495 us` `memcpy`
  (`40.4x`), with 0 coherence mismatches across `MTLStorageModeShared`. Both `Shared` and
  `Private` Metal buffers hit `94.7%-98.4%` SLC (`628-658 GB/s` at 32 MiB, `8 KiB` GPU L1D at 64
  B stride), and scattered 3 MB gathers sustain `344-360 GB/s` (`98%` of contiguous DRAM).
  Concurrent GPU compute (`9.05 TF`) + L2-resident 2P-AMX (`2.59 TF`) achieves `11.64 TF` with
  0% loss, whereas adding CPU DRAM streaming on the same P-clusters cuts AMX to `46.4%`.

---

## 4. Apple Neural Engine (`H13`) Arithmetic, Memory, and 3-Engine Braiding (`D031`-`D038`)

Every Neural Engine measurement below was gated jointly by `MLComputePlan` per-op placement and live `IOReport` `ANE0`/`DCS` counters. Core arithmetic, memory, compression, and braiding laws were independently verified zero-shared-code in clean-room audits `V022`, `V023`, and `V024`.

### 4.1 Bit-Exact `Q15.16` Fixed-Point MAC Accumulator and Two RTL Gates (`D031`, `exact`, `V022`)

The M1 Max `H13` Neural Engine does not accumulate FP16 convolutions in FP16 or FP32. Across 47 explorer probes plus 26 independent `V022` runtime probes (`ANE0_RD = 8.34-40 MiB/iter`), the hardware MAC accumulates in **signed 32-bit two's-complement fixed-point `Q15.16`** (range $[-32768.0, +32768.0 - 2^{-16}]$, LSB $2^{-16}$) with **Round-Half-Away-From-Zero (RNA)** rounding:

- `16384 + 2^-16 - 16384` returns exact `0x0100` ($2^{-16}$), demonstrating a $2^{30}$ dynamic range that beats GPU FP32 by 7 bits.
- `1.0 + 2^-17 - 1.0` returns `0x0100` ($2^{-16}$) and `+-1.0 +- 2^-11` tie-even inputs round away from zero to `0x3c01` / `0xbc01` (RNA, not IEEE RNE).
- `65504 * 0.5 = 32752` (`0x77ff`) survives while `16384 * 2.0 -> +Inf`, proving `Q15.16` conversion happens after the FP16 multiply. `NaN` maps to `+Inf` (`0x7c00`), and `+Inf + (-Inf)` inside a conv MAC triggers a 100 s hardware watchdog hang (`status = 0xf / 0x9`).

Clean-room `V022` uncovered two exact RTL sub-circuit gates inside the `H13` MAC pipeline (modeled verbatim in `verify_study.py`):

1. **Sign-magnitude input gate vs two's-complement `INT32_MIN` accumulator and output:** A
   single product of $-32768$ (`single(-32768)` or `-32768 + 16384`) latches sticky `-Inf`
   (`0xfc00`), yet summing two valid products below 32,768 to exact $-32768.0$ (`-16384 - 16384
   + 0` and `-32752 - 16 + 0`) survives intact as `0xf800` (`-32768`). The $|p| \ge 32768$
   overflow check therefore sits strictly in the sign-magnitude multiplier-to-`Q15.16` input
   stage, while both the `INT32` accumulator and the `Q15.16 -> FP16` output converter represent
   `INT32_MIN = -32768.0` cleanly.
2. **Unnormalized exponent-sum early-zero gate ($e_a + e_b < -16$):** Mathematically equal
   $2^{-17}$ products yield opposite bit patterns depending on operand binary16 exponent fields.
   Normal times normal $2^{-10} \cdot 2^{-7}$ ($e_a + e_b = -17$) flushes to `0x0000`, whereas
   subnormal times normal $2^{-16} \cdot 0.5$ ($e_a + e_b = -15$) and $2^{-17} \cdot 1.0$ ($e_a
   + e_b = -14$) both pass the gate and round up via RNA to `0x0100` ($2^{-16}$).

Verified ANE transcendental nonlinearities (`exp5c_nonlin_silicon_verified.csv`, 32,768 points) show tight `softmax` (max `4 ULP`) and `softcap_tanh` (p50 `4`, max `12 ULP`), while `rsqrt` (`max 7,592 ULP`, `8.25` absolute error near $2^{-14}$), `silu` (`max 9,421 ULP`), and `gelu_tanh` (`max 6,770 ULP`) diverge sharply from Metal GPU (`0-4 ULP`).

### 4.2 Dual-Path Memory, `4.0 MiB` Activation SRAM, Loop Zero-Reuse, HW LUT, and 64 B Stride (`D032`-`D035`, `V023`)

- **Dual-path memory and 4.0 MiB activation SRAM (`D032`, `sampled`, `V023`):** ANE weight reads
  bypass the 48 MiB SLC straight to DRAM (`ANE0 DCS RD / W = 1.001-1.005x`, `V023` 16 MiB:
  `15.90 MiB` DCS, `0.4%` SLC hit). Minimum latency obeys $t_{\min}(W) = 295\,\mu\mathrm{s} + W
  / 56.05\text{ GB/s}$ with identical wall time from batch $S = 1$ through $S = 64$. Activations
  reside in a 4.0 MiB on-chip SRAM obeying a sharp two-tier fusion staircase across 12 layers
  (`C = 512, W = 64`, `6 MiB` weights), replicated identically in `V023`: for $A \le 0.75\text{
  MiB}$, all 12 layers fuse (`WR/A = 1.04-1.06x`, 0 spills). For $A \in [1.00, 1.75]\text{
  MiB}$, hardware snaps to 2-layer super-tiling (`WR/A = 6.03x`, since $2 \times 1.75 + 0.5 =
  4.00\text{ MiB}$). For $A \ge 1.875\text{ MiB}$, every layer spills (`WR/A = 12.02x`), yet
  `DCS_RD` stays locked near `6.07 MiB`, proving ~99.5% of spilled activations are absorbed by
  the 48 MiB SLC.
- **Weight-tied loop zero-reuse law (`D033`, `sampled`, `V023`):** Across 14/14 intra-graph
  weight-reuse loops ($R \in \{2, 4\}$, $W \in [4, 32]\text{ MiB}$) plus clean-room `V023` ($R =
  4, W = 8\text{ MiB}$: `31.78 MiB` DCS = `3.97x`, `0.9%` SLC), ANE fetches `R * W` bytes from
  DRAM every pass (sign test $p = 6.1 \times 10^{-5}$). ANE retains zero weights across loop
  iterations.
- **Hardware LUT decompression vs blockwise INT4 CPU fallback (`D034`, `sampled`, `V023`):**
  Live `ANE0 DCS RD` confirms an on-the-fly hardware decompression engine supporting per-channel
  `int8/int4` (`2x/4x`), `lut8/6/4/2/1` (`2x/2.67x/4x/8x/16x`), grouped **`lut4_g64`**
  (`4.00-4.15x` DRAM cut, `1.55-2.11x` faster) and **`lut2_g64`** (`8.00x` DRAM cut), and
  unstructured `sparse50/75` (`1.78x/3.20x`). In sharp contrast, standard blockwise affine INT4
  (`constexpr_blockwise_shift_scale`, `g = 32/64/128`) silently falls back 100% to CPU (`V023`:
  `0/0/10` CPU, `0.00 MiB` `ANE0 DCS`, `1.27-2.31x` slower than `lut4_g64`). Dense FP16 ternary
  receives 0% DMA compression, and all-zero or all-constant FP16 weights trigger the 100 s
  watchdog hang.
- **64 B spatial row-stride cliff (`D035`, `sampled`, `V023`):** ANE pads every innermost `W`
  row to exact 64 B (`32` FP16 elements). Rotating identical `C = 512, H x W = 256` weights from
  `(1, 512, 1, 256)` (`0.27 MiB` WR) to `(1, 512, 256, 1)` inflates activation writes 32.0x
  (`8.04 MiB`) and slows runtime 3.54x hot (`V023`: `398` to `1,412 us`) to 5.85x (`exp2`). On a
  real 50,257-vocabulary model (`TinyStories-1M`, `285/289` ANE ops, `2.70x` faster than GPU),
  ANE returns a strided zero-copy `MLMultiArray` (`stride[1] = 32`) that shifts naive flat
  buffer reads by exact 32x.

### 4.3 Power Efficiency, Transformer Blocks, and 21.89 TFLOPS 3-Engine Braiding (`D036`-`D038`, `V024`)

Pipelined `K = 2` ANE execution sustains `10.24` (`V024`, `+2.3 W` PSVR delta over idle) to
`11.02 TFLOPS` (`89.7%` of `12.288 TF` peak, `6.8x` higher TFLOPS/W than CoreML GPU). Idle sleep
exhibits a two-stage cliff: DVFS drops `1500 -> 300 MHz` (`VC40: 0.888 -> 0.527 V`, `3.40x`
slower) after 2 to 10 ms idle, followed by full power-gating (`6.8-8.3x` slower) after 500 to
800 ms (`D036`). On full Gemma-3/4 blocks (`D037`, `d = 1024`, GQA, 4x RMSNorm, RoPE, softcap,
GeGLU), `lut4_g64` prefill runs `63/63` ops on ANE (`1,538 us`, `5.23 TF`, `2.06x` faster than
CoreML GPU, `3.78x` less DRAM), while `ios18.scaled_dot_product_attention` falls back 100% to
CPU (`2.0x` slower than manual attention on ANE) and dynamic `MLState` `slice_update` splits
onto CPU (`31/0/21`, though `lut4_g64` decode still beats GPU `2.56x`). `IOSurface`
`outputBackings` cuts small dispatch `3.67x` (`149 -> 40.6 us`) and prefill `-10.1%`.

Simultaneous 3-engine braiding (`D038`, verified clean-room in `V024`) combines all three matrix
subsystems with near-linear additivity and causal SLC isolation. The table reports SoC package
power (`PSVR`) and total system power (`PSTR`) in separate columns:

| Concurrent Workload (`V024` / `exp7`) | 16-Core ANE | 32-Core Metal GPU | 2x P-AMX | Combined / Control | SoC `PSVR` | System `PSTR` |
| :--- | ---: | ---: | ---: | :--- | ---: | ---: |
| Solo baselines (`V024`) | `10.24 TF` (`K=2`) | `9.44 TF` (FP32) | `2.55 TF` | `22.23 TF` ideal sum | `12.0-26.6 W` | `20.4-36.8 W` |
| **All 3 concurrent (`V024`)** | **`10.03 TF` (97.9%)** | **`9.52 TF` (100.8%)** | **`2.35 TF` (92.1%)** | **`21.89 TFLOPS` (`98.5%` ideal)** | **`51.4 W`** | **`64.5 W`** |
| **All 3 concurrent (`exp7`)** | **`10.63 TF` (99.2%)** | **`8.76 TF` (100.2%)** | **`2.38 TF` (93.0%)** | **`21.77 TFLOPS` (`98.9%` ideal)** | **`60.3 W`** | **`68.0 W`** |
| Concurrent DRAM (`exp7` Arm 9) | `41.1 GB/s` (101.2%) | `288.5 GB/s` (91.8%) | idle | `343.7 GB/s` DCS (`+15.1` vs GPU) | `29.7 W` | `66.4 W` |
| 28 MiB GPU SLC solo (`V024`) | idle | `504.2 GB/s` | idle | `17.90%` GPU SLC miss baseline | `n/a` | `n/a` |
| + ANE Wt-Stream `26.9 GB/s` (`V024`) | `26.9 GB/s` wt DMA | `417.6 GB/s` | idle | **`18.32%` (`+0.42 pp`, negligible)** | `n/a` | `n/a` |
| + ANE Act-Spill `21.5 GB/s` (`V024`) | `21.5 GB/s` act spill | `469.5 GB/s` | idle | **`20.21%` (`+2.31 pp` = `5.5x` more)** | `n/a` | `n/a` |

Despite using 20% lower total ANE bandwidth, spilling ANE activations induces `5.5x` more GPU SLC
eviction than streaming ANE weights, providing causal hardware confirmation of ANE's dual-path
SLC architecture. Neither `PSVR` nor `PSTR` was sampled on the `V024` Part B SLC rows (`n/a`),
whereas `exp7` recorded `PSVR` `33.6` / `34.6` / `42.4 W` and `PSTR` `61.2` / `59.7` / `65.8 W`
on its own SLC co-residency arms.

---

## 5. Physical Sensors, Clocks, Thermal Geometry, and Storage (`D039`-`D045`)

- **macOS 27.2.1 `IOHID` float32-in-Q16.16 bug (`D039`, `exact`, `V001`):** Across all `0xff08`
  `evType = 25` power and current HID services, 64/64 SMC-backed rails pack raw IEEE-754
  `float32` bits into the Q16.16 `int32` slot (yielding values around `14,880-16,467`), whereas
  non-SMC PMU-direct rails return true Q16.16. Reinterpreting the 32-bit slot as `float32`
  matches `AppleSMC` `flt ` keys with exact 32-bit bit-for-bit equality (0 bit differences
  across 64/64 SMC-backed rails).
- **Hardware ADC LSB laws (`D040`, `sampled`, `V002` + `V011` PARTIAL / REPAIRED):** 26/26 `PMU tdie*` sensors quantize to exact `0.088800 C/LSB` (`111/1250 C`, 2:3 Q16 dither `5819/5820`). Clean-room `V011` repaired the 12-bit SAR ADC denominator from `/4096` to bit-exact `FS / 4095` across 36/36 PMU rails ($p = 4.48 \times 10^{-44}$).
- **1.000 Hz phase-staggered SMC wheel and seqlock proof (`D041`, `sampled`, `V006`, `V011`,
  `V011b` REPAIRED TO VERIFIED):** `AppleSMC` refreshes on a rigid 1.000 Hz phase wheel (`PSTR`
  at `0 ms`, `VC10/11` at `+517.5 ms`, `Tp` at `+571.1 ms`, `VP` at `+597.2 ms`, `Tg` at `+635.1
  ms`, display `TD*` at `6.000 s`). Unbracketed sequential reads tear across the 1 Hz tick,
  explaining apparent `Tp01 - Tp00` drift in `V011`. Bracketing reads with a `Tp00 -> Tp01 ->
  Tp00` seqlock (`V011b`) locked 720/720 clean pairs at exact `+8.99600 C` (`0.000004 C` spread)
  and caught one live torn tick directly on the boundary.
- **Rootless sub-millisecond telemetry cadence (`D042`, `sampled`, `V020`):** Unprivileged
  `IOReport AMC Stats` updates at `1,215.1 Hz` (`0.82 ms`, `397/399` consecutive polls changed,
  over 121x faster than NVML's 10 Hz zero-order-hold wall), `GPU Energy (nJ)` updates at `120.4
  Hz` (`8.78 ms`, matching `sgx`'s 8 ms sample period), and `IOHID PMU tdie0` updates at `33.0
  Hz`. Continuous `QOS_CLASS_BACKGROUND` E-core polling introduces 0% P-core latency or jitter
  overhead (`247.9` vs `255.4 us`).
- **2D thermal die reconstruction, power density, and USB-PD Ohm's Law (`D043`, `sampled`, Law-5
  null + FWER pass):** Classical plus BFGS multidimensional scaling (MDS) over 52 die sensors
  across 8 isolated heat pulses explains `92.98%` of variance in 2D with Kruskal `Stress-1 =
  0.04035`. Against a 250-permutation Law-5 discriminating-power null (mean `61.8%`, max
  `70.1%`, mean `Stress-1 = 0.322`), both variance and stress hit the exact permutation floor $p
  = 1/251 = 0.003984$, separating CPU/AMX/CLVR1 (`-0.330`), DRAM/ANE (`+0.096`), and GPU/CLVR2-3
  (`+0.307`) with Mann-Whitney $p = 1.26 \times 10^{-5}$. Two cluster-center diodes (`Tp08`,
  `Tp0S`) jump 3.50x to 3.64x hotter exclusively under AMX (`114.7 C`, $R_{\mathrm{th}} =
  1.387\text{ C/W}$ = `2.09x` GPU's `0.662 C/W` at identical ~30 W). Effective capacitance
  scales 30:1 across the die (`GPU 31.56 nF`, `AMX 11.29 nF`, `P8 7.38 nF`, `2E 1.04 nF`). Live
  GPU CLVR rails `[874, 875, 894, 897] mV` match DT fuses `[878, 881, 893, 893] mV` (`MAE = 3.75
  mV`). Concurrent `GPU + AMX` obeys linear thermal superposition across 47 diodes (median ratio
  `1.0048`) and 95.1% power additivity (`82.90 W`, 0 `SOCHOT0` ticks). The 140W USB-PD supply
  obeys exact Ohm's Law ($R = 157.33\text{ m}\Omega$, $r = -0.9908$, `99.97%` power closure).
- **Multi-clock metrology (`D044`, `sampled`, FWER pass):** Relative to the 24 MHz crystal
  (`+2.603 ppm` fast vs 14.25-day NTP, `0.0 ns` skew vs Metal GPU), both silent 44.1 kHz
  CoreAudio output (`+4.612/+4.628 ppm`, `9 us` residual over 9,036 callbacks) and 120 Hz
  ProMotion `CVDisplayLink` (`+4.583 ppm`, `rateScalar -4.48 ppm`) share a twin `+4.6 ppm`
  offset inside `arm-io/timesync`'s `+-10 ppm` spec. A 15 s `+18.8 C` die / `+1.9 C` board
  thermal burst shifted audio by `-0.42` to `-0.62 ppm` ($5.1\sigma$, $p = 3.40 \times
  10^{-7}$), bounding short-burst board crystal drift below `300 ppb/C`.
- **ANS3 NVMe/APFS physics and CSPRNG (`D045`, `sampled`):** Cold 3 MB `F_NOCACHE` reads hit
  `5.34 GB/s` (`561.8 us` cold vs `86.0 us` warm UBC = `6.53x`). `F_FULLFSYNC` (`5.10 ms`)
  incurs a `232.0x` barrier cliff over `fsync` (`22.0 us`). APFS copy-on-write breaks cost
  `208.2` vs `5.0 us` (`41.8x`). Live `ANS2` counters show 100% inline hardware AES and `14.5x`
  DLink write amplification under mixed random sync writes. Userspace `arc4random_buf` and
  `SecRandomCopyBytes` reach `3.29 GB/s` (`8.1x` `/dev/urandom`).

---

## 6. Unified Substrate Laws, Statistical Control, and Falsifications

### 6.1 Byte-Granularity Ladder

| Boundary | Physical Hardware Boundary | Practical Engineering Rule | Anchor |
| :--- | :--- | :--- | :--- |
| `8 B` | Firestorm DMP pointer comparator width | Keep sparse pointer arrays 8 B aligned (4 B silences DMP 100%) | `D011` (`V015`) |
| `64 B` | `DCZID_EL0`, E-L1D coherency, GPU L1D/Group-13 beat, ANE `W` stride | Pad E-only atomics to 64 B, keep ANE `W >= 32` FP16, correct Group 13 via $1 - 2M/(H+M)$ | `D006`, `D010`, `D022`, `D035` |
| `128 B` | Architectural cache/SLC line, P coherency, TGEM period, min AMX pad | Pad `P<->P`/`P<->E` atomics and shared cells to 128 B, pad AMX dims by `+128 B` | `D010`, `D020`, `D024` |
| `4,096 B` | AMX cache-set aliasing period | Avoid exact 4,096 B leading dimensions (`+128 B` restores `+45%` to `+70%`) | `D020`, `D025` (`V008`) |
| `16,384 B` | ARM64 page, `bytesNoCopy:` alignment, stride prefetch cutoff | Page-align unified zero-copy arenas for `MTLBuffer(bytesNoCopy:)` | `D009`, `D015`, `D027` |
| `4.0 MiB` | E-L2 capacity and ANE on-chip activation SRAM | Keep ANE activations $\le 0.75\text{ MiB}$ (full fusion) or $\le 1.75\text{ MiB}$ (2-layer tile) | `D009`, `D032` (`V023`) |
| `12.0 MiB` | Per-cluster Firestorm P-L2 (flat $\le 8\text{ MiB}$) | Keep L2-resident 2P-AMX braiding tiles at $N \le 768$ | `D009`, `D029`, `D038` |
| `48.0 MiB` | Inclusive SLC == exact P-core L2 DTLB reach (`3,072 x 16 KiB`) | Fit hot resident working sets inside 48 MiB (`658-673 GB/s` GPU, 0 PTWs) | `D009`, `D028`, `D032` |
| `38.88 / 51.84 GiB` | Metal `maxBufferLength` (75%) and default working set (81%) | Shard allocations above 38.88 GiB across `>= 2` buffers, release sliding `mmap` wrappers | `D007` (`V013`) |
| `4 GiB` VA (`Bit 32`) | Firestorm DMP upper-VA comparator `(ptr >> 32) == (aop >> 32)` | Co-allocate pointer arrays and targets inside one 4 GiB virtual address arena | `D011` (`V015`) |

### 6.2 Five-Engine Bit-Exact Machine Arithmetic Matrix (`exact`)

| Engine | Accumulator | Order | FP32 Subnormals | FP16 Subnormals | Rounding and Edge Rules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| CPU Scalar / NEON | FP32 / FP16 | Seq (`210/210`) / 4-lane (`116/210`) | `DAZ=OFF, FTZ=OFF` (`0 cyc`) | `DAZ=OFF, FTZ=OFF` | IEEE RNE, preserves NaN payload `0x7fc12345` |
| P-AMX / E-AMX | FP32 / FP64 | Strict seq `k = 0..N-1` (`210/210`) | `DAZ=OFF, FTZ=OFF` | Via BNNS | IEEE RNE, `0/4,096` SGEMM diffs vs `fmaf()`, preserves `-0.0` |
| Metal GPU FP32 | FP32 | Strict seq `k = 0..N-1` (`210/210`) | **`DAZ=ON, FTZ=ON`** | Mixed `f16->f32` exact | IEEE RNE, `0/4,096` diffs vs AMX on normal SGEMM |
| Metal GPU FP16 | Pure 16-bit FP16 | Sequential | N/A | `DAZ=OFF, FTZ=OFF` | IEEE RNE, overflows `+65280+65280-65280 -> +Inf` |
| ANE `H13` | Signed 32-bit `Q15.16` | Exact fixed-point (`2^30` range) | N/A | Early-zero $e_a+e_b < -16$ | RNA, input gate $|p|\ge 32768$, accum/out keeps `-32768`, `NaN -> +Inf`, `+Inf+(-Inf)` hangs |

### 6.3 Holm-Bonferroni FWER Master Control and Self-Repair Ledger

All 14 primary statistical tests survive strict Holm-Bonferroni family-wise error control at
$\alpha = 0.05$ (`max p_adj = 3.984e-3`): USB-PD Ohm's Law ($10^{-95}$), PMU `/4095` ($4.48
\times 10^{-44}$), DAC hypergeometric ($2.50 \times 10^{-28}$), ANE `Q15.16` 47-probe null
($7.11 \times 10^{-15}$), `V009` lockout ($10^{-9}$), CoreAudio thermal drift ($3.40 \times
10^{-7}$), `V008` AMX cliff ($10^{-6}$), `V014` 64 B/128 B coherency ($10^{-5}$), MDS CPU-vs-GPU
MWU ($1.26 \times 10^{-5}$), `V021` `u16` 16/16 sign test ($1.53 \times 10^{-5}$), ANE `14/14`
loop zero-reuse ($6.10 \times 10^{-5}$), `V016` `LDNP` bypass ($10^{-4}$), `V015` DMP Bit-32
Fisher exact ($3.33 \times 10^{-4}$), and MDS Law-5 250-permutation null ($3.98 \times
10^{-3}$).

Adversarial audits and peer review caught seven material confounds across the study. Every falsification and repair is preserved openly rather than hidden:

1. **Compute `MTLBuffer` compression (`V007`, FALSIFIED):** `643 GB/s` was wave-local SLC reuse, refuted at `1.0000015x` to `1.000003x` `DCS RD` (`D019`).
2. **PMU 12-bit SAR denominator and SMC pair drift (`V011`, `V011b`, REPAIRED):** `/4096` repaired to exact `FS/4095`, and `Tp01-Tp00` drift resolved via seqlock as 1 Hz non-atomic read tearing (`D040`, `D041`).
3. **Apparent 50 GB/s 1E DRAM bandwidth (`V014`, REPAIRED):** Caused by XNU `pthread_join()` turnstile priority inheritance promoting background E-threads onto P-cores (`D010`).
4. **Unconstrained cross-`mmap` DMP (`V015`, REPAIRED):** Refined to exact Bit-32 (`4 GiB`) VA-segment comparator `(ptr >> 32) == (aop >> 32)` (`D011`).
5. **Apparent `+25%` 8P `LDNP` bandwidth advantage (`V016`, REPAIRED):** Repaired to `+1.8%` parity against matched 128 B-unrolled `LDP`, while independently confirming `3.17x` fewer SLC misses (`D012`).
6. **Mid-range GPU register occupancy dips (`D023`, REPAIRED):** Identified during peer review as `V009` DVFS aliasing, resolved via locked-P6 pipelining to a clean `>= 128` register spill wall.
7. **Initial small-graph ANE arithmetic probes (`D031`, REPAIRED):** CoreML silently routed small probe graphs to CPU (`plan_ane = 0`), fixed by pairing a parallel 8 MiB anchor verified via `ANE0_RD`.

---

## 7. Implications for Substrate-Native Workloads and Companion Records

These physical laws connect directly to sibling theoretical studies in `Foundation-0/silic0n`:

- **Stationary SRAM vs bus transport:** The planar CMOS energy crossover derived in
  [conductive-medium-elmore-sram-certs](../../studies/conductive-medium-elmore-sram-certs/STUDY.md)
  appears in silicon on M1 Max at two distinct boundaries: ANE's 4.0 MiB activation SRAM
  staircase (`1.04x -> 6.03x -> 12.02x` write traffic) and the 48 MiB inclusive SLC (`658-673
  GB/s` vs `368 GB/s` GPU DRAM and `56 GB/s` ANE DRAM). The same study's binary64 cancellation
  control parallels our exact `V017` and `V022` arithmetic X-rays across AMX, Metal, and ANE
  `Q15.16`.
- **Zero-copy unified memory and sub-millisecond telemetry:** The PCIe Gen4x8 swap latency and
  coarse telemetry bounds analyzed in [causal endocrine duality and tensor-tile
  IC](../../projects/frontier-specs/specs/01_CAUSAL_ENDOCRINE_DUALITY_AND_TENSOR_TILE_IC.md)
  invert on unified Apple Silicon: persistent 16 KiB-aligned `MTLBuffer(bytesNoCopy:)`
  eliminates host-device copies (`10-39 us` one-shot, `0 us` persistent), and rootless
  `IOReport` exposes `1,215.1 Hz` memory-fabric and `120.4 Hz` GPU energy telemetry without
  kernel modules.
- **Deterministic cross-engine reduction:** The deterministic integer reduction goals in [exact
  integer deterministic
  reduction](../../projects/frontier-specs/specs/04_EXACT_INTEGER_DETREDUCE_SCALE_OUT.md) gain
  an exact hardware substrate anchor: normal-range FP32 matrix multiplies produce `0 / 4,096`
  bit differences across P-AMX, E-AMX, Metal `simdgroup_float8x8`, and scalar `fmaf()`, while
  ANE requires bounding partial sums strictly inside `(-32768, +32768)` and avoiding `+Inf +
  (-Inf)`.

For ML and inference workloads built on M1 Max, these substrate boundaries dictate five concrete
engineering constraints: shard buffers above 38.88 GiB (`D007`), pipeline Metal command buffers
without host sync to avoid `-34.9%` to `-68.6%` `V009` lockouts (`D021`, `D025`), use
`lut4_g64`/`lut2_g64` (`constexpr_lut_to_dense`) instead of blockwise INT4 on ANE (`D034`), pad
AMX leading dimensions by `+128 B` and keep sparse pointer arrays in one 4 GiB VA segment
(`D011`, `D020`), and exploit ANE's SLC-bypassing weight DMA alongside GPU SLC residency and
L2-resident 2P-AMX for `21.89 TFLOPS` simultaneous concurrency (`D038`).

Companion raw CSV datasets, compiled C/ObjC++/Metal/CoreML verification harnesses, and ML-specific workload evaluations live in `Moissanite-Labs`:

- Metal GPU, AMX, TGEM swizzle, and sparse attention harnesses and CSVs: https://github.com/Moissanite-Labs/kernels/pull/51
- Unprivileged `IOReport`, `AppleSMC`, and `IOHID` telemetry portals and C/Python reproducers: https://github.com/Moissanite-Labs/sense/pull/22
- Full synthesis records, Neural Engine benchmarks, and telemetry design notes: https://github.com/Moissanite-Labs/weft-loom/pull/54

### Open Questions

- Clean-room replication remains open for LL/SC E-core livelock (`D014`), end-to-end Gemma `MLState` decode (`D037`), and reverse-order thermal tomography (`D043`).
- Distinguishing whether the twin `+4.6 ppm` CoreAudio/Display offset (`D044`) stems from a fractional-N NCO divider or an independent reference crystal requires a 48 kHz vs 44.1 kHz test.
- Render-pipeline `MTLTexture` lossless framebuffer compression remains untested outside compute `MTLBuffer` falsification (`V007`).
- Sustained 3-engine runs past 30 s remain open to test whether `AppleCLPC`'s static 60/33/7% split governs steady-state thermal throttling.

---

## Appendix A: Complete Discovery and Verification Register (`D001`-`D045`)

Scope key: **S1** = `MacBookPro18,2` (`t6001` rev `0x11`, fuse `7`), macOS 27.2.1, static DT/OS/exact arithmetic. **S2** = same host, early sweeps on 79% battery + follow-ups and clean-room audits on 140W AC under `.bench_lock`. **S3** = same host, 140W USB-PD EPR AC under `.bench_lock`.

| ID | Discovery | Law-4 | Grade | Scope | Audit IDs | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `D001` | Exact 3.125 mV SPMI/CLVR DAC grid (52/52) | `exact` | `E5_LAW` | S1 | `V004` | VERIFIED |
| `D002` | P0/P1 asymmetry, 4 GPU quads, E-SRAM, turbo plateau | `exact` | `E4_REPLICATED` | S1 | `V004` | VERIFIED |
| `D003` | `AppleCLPC` 60/33/7%, PMP cliffs, GPU->DRAM pinning | `exact` | `E4_REPLICATED` | S1 | `V004`, `V010` | VERIFIED |
| `D004` | Dark-silicon phantom `ANE1` across 9 subsystems | `exact` | `E4_REPLICATED` | S1 | `V004`, `V010`, `V020`, `V023` | VERIFIED |
| `D005` | OS/DT bugs (power-mode, i32 AGX, memsize, L2/DCS) | `exact` | `E4_REPLICATED` | S1 | `V003`, `V004`, `V005`, `V010` | VERIFIED |
| `D006` | `DCZID_EL0 = 64 B` vs 128 B line, `CTR_EL0` SIGILL | `exact` | `E4_REPLICATED` | S1 | `V005` | VERIFIED |
| `D007` | Metal 51.84 GiB / 38.88 GiB caps and `mmap` wiring | `exact` | `E4_REPLICATED` | S1 | `V013` | VERIFIED |
| `D008` | SLC DSID Groups 0/11/13/16 and GPU PLL lockstep | `sampled` | `E4_REPLICATED` | S3 | `V018` | VERIFIED |
| `D009` | 12 MiB P-L2 resolution and 48 MiB SLC == P L2 DTLB | `sampled` | `E4_REPLICATED` | S2 | `V012` | VERIFIED |
| `D010` | XNU `pthread_join()` trap and 64 B E vs 128 B P coherency | `sampled` | `E4_REPLICATED` | S3 | `V014` | VERIFIED |
| `D011` | Firestorm fill-time DMP and Bit-32 (`4 GiB`) VA gate | `sampled` | `E4_REPLICATED` | S2 | `V015` | PARTIAL / REPAIRED |
| `D012` | `LDNP` SLC bypass (`3.17x`), `DC ZVA`, `LDP` parity repair | `sampled` | `E4_REPLICATED` | S3 | `V016` | PARTIAL / REPAIRED |
| `D013` | 3.00-cyc AGU bypass, `mov` zero-idiom, StLF, constant FP | `sampled` | `E4_REPLICATED` | S3 | `V014` | VERIFIED |
| `D014` | LL/SC 0.0% E-core livelock vs LSE and 4.0x cluster hop | `sampled` | `E2_REPEAT` | S3 | pending | EXPLORER REPLICATED |
| `D015` | OOO capacities (`620` ROB P) and 16:4 prefetch streams | `sampled` | `E2_REPEAT` | S2 | pending | EXPLORER REPLICATED |
| `D016` | 4-wide NEON (`sdot`, `sqrdmlah`, `tbl1` vs `tbl4`) | `sampled` | `E2_REPEAT` | S3 | pending | EXPLORER REPLICATED |
| `D017` | CPU 120 GB/s read cap and 140/92 GB/s cluster ports | `sampled` | `E3_REIMPLEMENTED` | S3 | `V016` partial | EXPLORER REPLICATED |
| `D018` | Hardware crypto and 47.83 GB/s LZ4 decompression | `sampled` | `E2_REPEAT` | S3 | pending | EXPLORER REPLICATED |
| `D019` | Compute `MTLBuffer` lossless compression refuted | `sampled` | `FALSIFIED` | S3 | `V007` | FALSIFIED |
| `D020` | AMX 3-engine topology and 4,096 B cliff (`+128 B` pad) | `sampled` | `E4_REPLICATED` | S3 | `V008` | VERIFIED |
| `D021` | Sync `waitUntilCompleted` DVFS lockout (`-34.9%` GEMV) | `sampled` | `E4_REPLICATED` | S3 | `V009`, `V018` | VERIFIED |
| `D022` | `Group 13` 64 B GPU beat / 128 B SLC counter trap | `sampled` | `E4_REPLICATED` | S3 | `V018` | VERIFIED |
| `D023` | Apple7 `8.05 TIOPS` INT16 and `>= 128`-reg spill wall | `sampled` | `E3_REIMPLEMENTED` | S3 | peer catch | EXPLORER REPLICATED |
| `D024` | 14.4x TGEM wall and zero-multiply `ushort (23,31)` | `sampled` | `E4_REPLICATED` | S3 | `V019`, `V021` | VERIFIED |
| `D025` | Sparse attention `V009` paradox and `+128 B` 2P-AMX screen | `sampled` | `E3_REIMPLEMENTED` | S3 | `V008`/`V009` base | EXPLORER REPLICATED |
| `D026` | `0/4,096` SGEMM parity and GPU FP32 DAZ/FTZ vs FP16 | `exact` | `E4_REPLICATED` | S3 | `V017` | VERIFIED |
| `D027` | Unified memory `B=8..16` crossover and `40.4x` `bytesNoCopy:` | `sampled` | `E3_REIMPLEMENTED` | S3 | pending | EXPLORER REPLICATED |
| `D028` | GPU 658 GB/s SLC residency and 360 GB/s scattered gather | `sampled` | `E3_REIMPLEMENTED` | S3 | `V018`/`V021` base | EXPLORER REPLICATED |
| `D029` | Constructive GPU+AMX (`11.64 TF`) vs CPU+AMX clash | `sampled` | `E3_REIMPLEMENTED` | S3 | extended `V024` | EXPLORER REPLICATED |
| `D030` | Metal 64 B pointer-chase (`8 KiB` L1D) and shared coherence | `sampled` | `E2_REPEAT` | S3 | pending | EXPLORER REPLICATED |
| `D031` | ANE `Q15.16` MAC, RNA rounding, and 2 RTL gate laws | `exact` | `E5_LAW` | S3 | `V022` | VERIFIED |
| `D032` | ANE 100% SLC-bypass weight DMA and 4.0 MiB SRAM cliff | `sampled` | `E4_REPLICATED` | S3 | `V023` | VERIFIED |
| `D033` | ANE weight-tied loop zero-reuse law (`14/14`, `R=4`) | `sampled` | `E4_REPLICATED` | S3 | `V023` | VERIFIED |
| `D034` | Native ANE HW LUT (`2x-16x`) vs `int4_blk*` CPU fallback | `sampled` | `E4_REPLICATED` | S3 | `V023` | VERIFIED |
| `D035` | 64 B ANE row-stride (`32x` blowup) and `MLMultiArray` trap | `sampled` | `E4_REPLICATED` | S3 | `V023` | VERIFIED |
| `D036` | ANE `10.2-11.0 TF`, `6.8x` TF/W, two-stage power-gating | `sampled` | `E4_REPLICATED` | S3 | `V024` | VERIFIED |
| `D037` | Gemma-3/4 ANE (`2.06x`/`2.56x`), SDPA/MLState, `IOSurface` | `sampled` | `E3_REIMPLEMENTED` | S3 | `V023` primitives | EXPLORER REPLICATED |
| `D038` | `21.77-21.89 TFLOPS` 3-engine braiding and `5.5x` SLC control | `sampled` | `E4_REPLICATED` | S3 | `V024` | VERIFIED |
| `D039` | `IOHID 0xff08` `float32`-in-Q16.16 bug (`64/64` SMC rails) | `exact` | `E4_REPLICATED` | S1 | `V001` | VERIFIED |
| `D040` | PMU `0.088800 C/LSB` and exact `FS/4095` 12-bit SAR ADC | `sampled` | `E5_LAW` | S3 | `V002`, `V011` | PARTIAL / REPAIRED |
| `D041` | 1.000 Hz SMC phase wheel and `V011b` seqlock read-tear proof | `sampled` | `E4_REPLICATED` | S3 | `V006`, `V011`, `V011b` | PARTIAL / REPAIRED -> VERIFIED |
| `D042` | Rootless `1,215.1 Hz` `IOReport AMC` and `0%` E-core jitter | `sampled` | `E4_REPLICATED` | S3 | `V020` | VERIFIED |
| `D043` | 2D thermal MDS (`93%` var, `p=0.00398`), AMX diodes, USB-PD | `sampled` | `E3_REIMPLEMENTED` | S3 | Law-5 + FWER | EXPLORER REPLICATED |
| `D044` | Twin `+4.6 ppm` Audio/Display clocks and thermal bound | `sampled` | `E2_REPEAT` | S3 | FWER pass | EXPLORER REPLICATED |
| `D045` | ANS3 NVMe `5.34 GB/s`, `232x` `F_FULLFSYNC`, `42x` CoW, CSPRNG | `sampled` | `E2_REPEAT` | S3 | pending | EXPLORER REPLICATED |

---

## License

Apache License 2.0. `WEIGHTS=0` (no model weights or compiled binaries are distributed in this study).
