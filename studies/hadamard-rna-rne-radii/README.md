# Sharp l2 Recovery Radii for Rounded Hadamard Transforms: RNA vs RNE

This study proves and measures exact integer vector recovery after a Walsh-Hadamard transform is rounded to binary floating point. It compares ties-away-from-zero rounding (RNA, used by the Apple H13 Neural Engine) against IEEE-754 ties-to-even rounding (RNE, used by GPU and CPU). It is built for engineers and researchers verifying exact arithmetic on Apple Silicon and in Lean 4.36.0.

## Main Theorem

Fix significand precision `t >= 3` and dimension `N = 2^m >= 4`. Let `A = H_N D` be the unnormalized Walsh-Hadamard matrix with any `+-1` column signs `D` (including `H_256 x bent4`). Let `R_RNA` and `R_RNE` round each integer coordinate of `A x` to the unbounded-exponent precision-`t` dyadic grid.

For finite IEEE-754 formats (`t = 4` FP8 E4M3, `t = 8` BF16, `t = 11` FP16, `t = 24` FP32, `t = 53` FP64), the same theorem holds whenever no transform coordinate overflows the format exponent range. Under the precision-`t` dyadic model, the smallest squared Euclidean norm where two distinct integer vectors collide is independent of `N`:

| Recovery Domain | Exact Sharp `R^2_RNA` (H13 ANE) | Exact Sharp `R^2_RNE` (IEEE GPU/CPU) | FP16 (`t = 11`) RNA vs RNE | Asymptotic Radius Ratio |
| --- | ---: | ---: | --- | ---: |
| Full lattice `Z^N` (0 side bits) | `(2^t + 2)^2` | `2(2^(t-1) + 2)^2 + 1` | `4,202,500` (`2050^2`) vs `2,105,353` (`1450.98^2`) | `sqrt(2)` (`2^(N/2)` volume) |
| Known parity `sum x_j mod 2` (1 bit) | `2^(2t+1) + 1` | `2(2^(t-1) + 2)^2 + 1` | `8,388,609` (`2896.31^2`) vs `2,105,353` (0 gain) | `2` (`2^N` volume) |

Knowing the single sum-parity bit nearly doubles the squared recovery energy under RNA at binary16 (`1.9961x`, from `4,202,500` to `8,388,609`). That parity bit gives IEEE-754 RNE zero gain because its minimal colliding pair `D * (0, 1, 2^(t-1)+2, -(2^(t-1)+2), 0...)` and `D * (1, 0, 2^(t-1)+2, -(2^(t-1)+2), 0...)` already shares odd parity.

Inside the open RNA ball, an exact integer decoder recovers every coordinate using only additions, subtractions, and bit shifts via the fast Walsh-Hadamard transform (`O(N log N)` algorithm). Runtime complexity is not formalized in Lean, and the Python reference runner uses dense matrix multiply at `N = 256`. With zero side bits, it uses full-cell midpoints and switches to odd sub-cells when total width `W >= N`.

Formal Lean verification uncovered that plain midpoints fail with known parity at `||x||^2 = 2^(2t+1) - 2^(t+1) + 1`. That bound is tight at `(8, 7, 0, 0)` (energy `113`) for `t = 3`, and at `(2048, 2047, 0...)` for binary16. At `t = 3, N = 16`, an energy-`127` vector gives a non-tie error `274/32 = 8.5625` vs `8`.

Shifting the single critical odd cell `{2^(t+1) +- 1}` toward zero by `2^-t` (`repRNAPar`) repairs the decoder across the full sharp open ball `||x||^2 < 2^(2t+1) + 1`.

## Exact Two-Stage H13 Neural Engine Circuit Law

On Apple M1 Max silicon, live 1x1 convolutions on the 16-core H13 Neural Engine match an inferred signed Q15.16 two-stage integer circuit model (`[-32768, 32767.99998]`, step `2^-16`). Across all `7` tested power-of-two weight gauges `p in {0, -1, -2, -8, -15, -16, -17}`, all `1,835,008 / 1,835,008` live binary16 outputs match this model with `0` raw `uint16` mismatches and `0` negative zeros (`0x8000`):

```text
H13_ANE(2^p A, x)_i = RNA_FP16( sat_Q15.16( sum_j RNA_Q15.16( 2^p * A_ij * x_j ) ) )
```

Both the per-product Q15.16 rounding stage and the final Q15.16-to-FP16 cast round ties away from zero (RNA). For every gauge `p in [-16, -1]` (including subnormal binary16 weights `2^-15` and `2^-16`), every integer product `2^p * A_ij * x_j` is exact in Q15.16. Whenever the exact inner product `S` satisfies `-32768 * 2^(-p) <= S < 32768 * 2^(-p)`, `H13_ANE` matches ideal mathematical `R_RNA` bit for bit.

At the upper boundary `p = 0`, `+32768` overflows Q15.16 to `+Inf` (`0x7c00`) while `-32768` stays finite (`0xf800`). At the lower boundary `p = -17`, odd terms like `-1 * 2^-17 = -0.5 * 2^-16` round per product to `-1 * 2^-16`, turning `2051 * 2^-17` into `1025 * 2^-16` (`0x2401`) instead of `1026 * 2^-16` (`0x2402`).

## Live Apple M1 Max 3-Engine Results (`H_256 x bent4`, `S = 1,024` Vectors)

Each gauge runs the same `1,024` binary16-exact integer vectors (`262,144` outputs per gauge) on three engines under atomic `.bench_lock` serialization. H13 ANE runs with `MLComputePlan` showing `ANE: 7, CPU: 0, GPU: 0`, `ANE0 DCS RD` in `6930.5..6959.2 KiB/iter`, and explicit `MLMultiArray.strides`.

The 32-core Apple7 Metal GPU uses `simdgroup_float8x8` FP32 accumulation with one `half(acc)` RNE cast under `MTLMathModeSafe` (single-run `377.29 us` at `p = -2`). The 2P-AMX CPU runs `cblas_sgemm` with `+128 B` row padding plus one FP16 RNE cast (single-run `184.33 us` at `p = -2`). All three engines produce `0` raw `uint16` mismatches and `0` negative zeros (`0x8000`) against their exact integer oracles.

| Gauge `p` | ANE Ops (`A/C/G`) | `ANE0 DCS` (KiB/it) | ANE vs Ideal `R_RNA` | ANE vs 2-Stage H13 | GPU & AMX vs `R_RNE` | Stress Recovered (`i8 / near / known-par`) |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| `+0` | `7/0/0` | `6932.0` | `1` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-1` | `7/0/0` | `6941.0` | `0` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-2` | `7/0/0` | `6959.2` | `0` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-8` | `7/0/0` | `6954.0` | `0` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-15` | `7/0/0` | `6930.5` | `0` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-16` | `7/0/0` | `6945.5` | `0` | `0` | `0 / 0` | `350/350`, `350/350` (`odd=32`), `300/300` |
| `-17` | `7/0/0` | `6942.8` | `219087` | `0` | `0 / 0` | `0/350`, `5/350` (`odd=32`), `2/300` |

Across the `5` lossless gauges `p in {-16, -15, -8, -2, -1}`, H13 ANE gives `0 / 1,310,720` raw `uint16` mismatches against ideal `R_RNA`. It recovers `5,000 / 5,000` stress vectors (`350/350` int8, `350/350` near-radius including `32/32` automatic `W = 256 -> W_1 = 0` odd-parity triggers, and `300/300` known-parity vectors with `156` odd and `144` even per gauge).

At `p = -17`, ideal `R_RNA` shows `219,087` mismatches and stress recovery drops to `0/350`, `5/350`, and `2/300`. The two-stage H13 per-product `RNA_Q15.16` law matches all `262,144` hardware outputs with `0` raw `uint16` mismatches.

### Witness Pair Separation at `p = -2` (Identical Across All 5 Lossless Gauges)

| Witness Pair | `||x||^2` | Metal GPU RNE Diffs | 2P-AMX RNE Diffs | H13 ANE RNA Diffs | ANE Exact Recovery (`c0 & c1`) |
| --- | ---: | ---: | ---: | ---: | --- |
| `(0,1,1026,-1026)` vs `(1,0,1026,-1026)` | `2,105,353` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| Negated RNE-vs-RNA witness | `2,105,353` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `bent4`-signed cols `12..15` `(+,-,-,+)` witness | `2,105,353` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| Character-permuted cols `64..67` witness | `2,105,353` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| Parity-1 interior `(0,1,2046,-2046)` | `8,372,233` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| Parity-1 sharpness `(0,1,2048,-2048)` | `8,388,609` | `0/256` | `0/256` | `0/256` | `False` & `False` |
| Odd-branch `(1025,1025,1025,-1024)` (`W=256`) | `4,200,451` | `256/256` | `256/256` | `256/256` | `True` & `True` |
| Parity-1 repair `(2048,2047,0...)` (`repRNAPar`) | `8,384,513` | `256/256` | `256/256` | `256/256` | `True` & `True` |

## Pure-Init Lean 4.36.0 Formalization and Counterfactual Verification

All theorem claims and the conditional H13 two-stage circuit model are machine-checked in Pure-Init Lean `4.36.0` (`lean/`). The proof uses zero Mathlib, zero `sorry`, zero `native_decide`, zero `Classical.choice`, and zero floats across all `316` explicitly named declarations (`241` theorems, `75` defs/abbrevs/inductives) audited by `Check.lean` and `lake env leanchecker --fresh` (axioms: `[Quot.sound, propext]`). Lean generates ordinary compiler `ctorIdx` helpers.

Unit-vector boundary check `e_0` returns `0x0100` (`2^-16`) at `p = -16` and `0x0100` (`2^-16`, rounded away from zero) at `p = -17`.

The offline verifier builds `data/s1_counterfactual_verdict.json` in exact `Fraction` arithmetic (zero floats anywhere in the verifier) and grades four hard-zeroing gates. `decoy_collapse` checks `200/200` real vs `0/200` shuffled and `0/200` wrong-diagonal decoys, and `equivariance` checks `char_perm`, `diag_sign_flip`, `negation`, and `gauge_shift` with `max_drop = 0`.

`positive_control` recomputes `N = 1` (`4,198,401 = 2049^2`), `N = 2` (`2,107,405`), and `t = 2` (`33 < 36` RNA, `25 < 33` RNE) controls, and validates the recorded live H13 ANE midpoint-vs-`repRNAPar` results (`45/90` plain midpoint with `0/45` on positive sign vs `90/90` `repRNAPar`). `frame_parity` checks `77/77` unique ordered frames. Smoothed geometric mean (`eps = 1/20`): `final_score = 1.000000000000` (`all_gates_passed = True`).

## Prior Art and Scope Boundaries

Lossless recovery of integer vectors from unnormalized Walsh-Hadamard transforms after fixed-point least-significant-bit truncation is classical (Philips, Denecker, De Neve, and Van Assche, IEEE Trans. Image Processing 2000). Consistent quantized frame recovery (Goyal, Vetterli, and Thao, IEEE Trans. Information Theory 1998) and the `[128, 8]` Reed-Muller covering radius `56` (Mykkeltveit 1980) are also classical.

The new contribution here is the floating-point binade `l2` injectivity radii, the zero-gain RNE vs `2x` RNA 1-parity-bit dichotomy, the `repRNAPar` parity-decoder repair, and the conditional two-stage H13 per-product `RNA_Q15.16` circuit theorem.

This study proves binary16 RNA recovery on signed 8-bit (`[-128, 127]^256`) vectors without proving an RNE collision inside that box here. Although the enclosing ball has radius `2048 > 1450.98`, whether `[-128, 127]^256` admits an RNE collision depends on the continuous minimax problem `max_{||u||_inf <= 1} min_i |(H_128 u)_i|` rather than the `l2` radius alone.

## Reproducing All Checks

```sh
# Full offline verification: bidirectional SHA256SUMS, 3-mode Python -I parity, 57 kind-pinned faults, Lean 4.36.0 leanchecker --fresh
./r4.sh

# Build all 3 native Apple Silicon runners (SENSE_DIR=0 portable or default relative SENSE_DIR helper)
make clean && make build SENSE_DIR=0 && make build
```
