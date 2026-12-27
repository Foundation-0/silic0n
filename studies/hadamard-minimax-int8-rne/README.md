# Walsh-Hadamard Maximin Phase Break and Signed int8 RNE Collisions

This study proves the exact `m = 5 -> 7` phase break of the continuous Walsh-Hadamard box maximin problem and settles whether signed int8 vectors survive binary16 rounding. It builds explicit `[-125, 125]^256` pairs that collide on GPU and CPU ties-to-even (RNE) hardware while recovering on the Apple H13 Neural Engine (RNA). It is built for Lean 4.36.0 and Apple Silicon verification.

## Continuous Walsh-Hadamard Maximin Phase Diagram

Let `H_(2^m)` be the unnormalized Walsh-Hadamard matrix with entries `(-1)^popcount(i & j)`. Define the continuous box maximin `rho_cont(H_(2^m)) = max_{||u||_inf <= 1} min_i |(H_(2^m) u)_i|` and the Boolean vertex maximin `rho_bool(H_(2^m)) = max_{r in {-1, 1}^(2^m)} min_i |(H_(2^m) r)_i|`.

For every even `m = 2k`, Parseval's identity and bent functions give `rho_bool(H_(2^m)) = rho_cont(H_(2^m)) = 2^k`. For odd `m = 2k + 1`, the continuous value stays pinned to `2^k` through `m = 5`, then breaks strictly upward at `m = 7` while `rho_bool(H_128)` stays pinned at `8` (`m = 1` already has `rho_bool(H_2) = 0 < 1` because `H_2(a, b) = (a + b, a - b)` hits `0` on `{-1, 1}^2`):

| Dimension `m` (`N = 2^m`) | Boolean `rho_bool(H_N)` | Continuous `rho_cont(H_N)` | Ratio to `2^floor(m/2)` | Proof Method |
| --- | ---: | ---: | ---: | --- |
| Even `m = 2k` | `2^k` | `2^k = sqrt(N)` (exact) | `1.000000` | Parseval + bent functions |
| `m = 1` (`N = 2`) | `0` (exact) | `1 = 2^0` (exact) | `1.000000` | Trivial 1-flat dual (`(1, 0)` witness) |
| `m = 3` (`N = 8`) | `2` (exact) | `2 = 2^1` (exact) | `1.000000` | Every 3-bit function affine on a 2-flat |
| `m = 5` (`N = 32`) | `4` (exact) | `4 = 2^2` (exact) | `1.000000` | Directional 8-point lifting + 3-flat dual |
| `m = 7` (`N = 128`) | `8` (exact) | `2704/327 <= rho_cont < 513/47` | `>= 1.033639` | Mod-8 Parseval + 44-orbit LP + analytic cap |
| `m = 9` (`N = 512`) | open | `>= 58/3 = 19.3333...` | `>= 1.208333` | Solver-free 8-orbit `X^7 mod (X^9+X^4+1)` |
| Odd `m >= 7` | `8` (`m=7`), open (`m>=9`) | `>= (338/327)*2^k` | `>= 1.033639` | Kronecker tensoring with `bent2` from `m = 7` |
| Odd `m >= 9` | open | `>= (29/24)*2^k` | `>= 1.208333` | Kronecker tensoring with `bent2` from `m = 9` |

At `m = 5`, any 8 points in `F_2^5` contain 4 points with zero XOR sum (the Eight-Point Lemma). Lifting an affine 2-flat of the derivative `f(x) + f(x + a)` yields an affine 3-flat in every nonzero direction `a`, and uniform dual mass on that 3-flat proves `rho_cont(H_32) = 4`. Exhaustive enumeration over all `2^26` normalized cosets confirms the exact minimum is `15` affine 3-flats out of `620` (attained by `0x1b3c00e8` and `208,320` cosets).

At `m = 7`, mod-8 Parseval proves `rho_bool(H_128) = 8`, whereas a 44-orbit `GL(7, 2)` rational vector `a7 / 327` attains `2704 / 327 = 8.269113...` (`80` tight rows, `52` saturated inputs, matching exact dual `p7`). That establishes the exact `m = 5 -> 7` upward break above `2^k` and the first Boolean-vs-continuous gap for odd `m >= 3` (`8 < 2704/327`).

At `m = 9`, the finite-field map `X^7 mod (X^9 + X^4 + 1)` partitions `F_2^9` into one singleton and seven 73-element transpose orbits. Assigning `(3, -1, 3, 3, 3, -3, -3, -3) / 3` gives an exact two-valued normalized spectrum `{+58/3 (292 times), -70/3 (220 times)}` (integer numerator vector `a9` has spectrum `{+58 (292 times), -70 (220 times)}`) with matching dual `p9` (`rho_cont(H_512) >= 58/3`). Neither `2704/327` nor `58/3` is claimed as a global optimum.

## Signed int8 Hardware Separation (`95 <= B_min <= 125`)

Fix `N = 256` and binary16 (`t = 11`) rounding under any `+-1` diagonal `D` (including `H_256` and `H_256 x bent4`). Under the precision-`11` dyadic model (and finite IEEE-754 binary16 whenever coordinates stay below overflow), any binary16 RNE collision inside `[-B, B]^256` for `B <= 127` must satisfy `||x' - x||_2^2 = 2`. Reducing by signed permutation to `e_0 - e_1` forces a 128-point vector with `rho_cont(H_128) >= 1026 / B`.

Combining that reduction with the proved analytic cap `rho_cont(H_128) < 513 / 47` proves that binary16 RNE is injective on `[-B, B]^256` for every `B <= 94` (`B_min >= 95`). Conversely, from an explicit 44-orbit integer pair `x125, xp125 in [-125, 125]^256` (`||x125||^2 = 2,675,905`, `||xp125||^2 = 2,676,321`), the diagonal-modulated pair `(D x125, D xp125)` lies in `[-125, 125]^256` and collides on all `256/256` coordinates under `H_256 D` with RNE for every `+-1` diagonal `D`.

For the same `(D x125, D xp125)` pair, RNA separates `128/256` coordinates and recovers both vectors with zero error and zero side bits (total cell width `W = 128 < 256`). A second witness `(D x126, D xp126)` at `B = 126` (`2,719,529` and `2,719,961`) also collides `256/256` under `H_256 D` with RNE while RNA separates `127/256` (`W = 130 < 256`) and recovers both. The unrestricted single-endpoint minimum squared norm is `2,103,301` (`(1026, -1025, 0...)` vs `(1027, -1026, 0...)`), while `95 <= B_min <= 124` remains open.

## Live Apple M1 Max 3-Engine Results (`H_256 x bent4`, `S = 1,024` Vectors)

Each of the `7` power-of-two weight gauges `p in {0, -1, -2, -8, -15, -16, -17}` runs the same `1,024` binary16-exact integer vectors (`262,144` outputs per gauge) across three engines under `.bench_lock` serialization. The batch includes `200` symmetry-generated `B = 125` signed int8 pairs (`400` vectors), `600` signed int8 vectors, the `B = 126` pair, a `B = 94` negative control (`max |x| = 93`), and Q15.16 boundary canaries.

The Core ML probe pairs `conv_h256_bent4` with five random-weight anchor convolutions and one concat so `MLComputePlan` preferred-device placement assigns all `7` ops to ANE (`ANE: 7, CPU: 0, GPU: 0`, `ANE0 DCS RD` `6934.2..6959.0 KiB/iter`, mostly anchor-weight reads). All `1,835,008 / 1,835,008` probe outputs match the inferred signed Q15.16 two-stage integer model (`0` raw `uint16` diffs, `0` negative zeros `0x8000`).

Across all `5` measured lossless gauges `p in {-16, -15, -8, -2, -1}` (inside `[-16, -1]`, where `-32768 * 2^(-p) <= S < 32768 * 2^(-p)` holds on every inner product), H13 ANE matches ideal `R_RNA` bit for bit. The 32-core Apple7 Metal GPU (`simdgroup_float8x8`, `MTLMathModeSafe`, `356.38 us` at `p = -2`) and 2P-AMX CPU (`cblas_sgemm` `+128 B` pad + FP16 cast, `180.29 us` at `p = -2`) match ideal `R_RNE` with `0` raw `uint16` diffs and `0` negative zeros.

| Gauge `p` | ANE Ops (`A/C/G`) | `ANE0 DCS` (KiB/it) | ANE vs `R_RNA` / 2-Stage | GPU & AMX vs `R_RNE` | 200 `B=125` Pairs (GPU coll / AMX coll / ANE 128-row sep) | ANE Exact Recovery (`int8 / b125`) |
| ---: | --- | ---: | --- | --- | --- | --- |
| `+0` | `7/0/0` | `6934.2` | `1 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-1` | `7/0/0` | `6950.5` | `0 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-2` | `7/0/0` | `6935.2` | `0 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-8` | `7/0/0` | `6947.0` | `0 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-15` | `7/0/0` | `6949.0` | `0 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-16` | `7/0/0` | `6959.0` | `0 / 0` | `0 / 0` | `200/200` / `200/200` / `200/200` | `600/600`, `400/400` |
| `-17` | `7/0/0` | `6936.5` | `253889 / 0` | `0 / 0` | `200/200` / `200/200` / `0/200` | `0/600`, `0/400` |

Across all `5` lossless gauges `p in {-16, -15, -8, -2, -1}`, live Metal GPU and live 2P-AMX collide on `200/200` distinct `B = 125` signed int8 pairs (`0/256` diffs), while live H13 ANE separates `200/200` pairs on `128/256` rows and recovers `5,000 / 5,000` vectors (`600/600` int8 and `400/400` `B = 125` per gauge) with zero side bits.

At `p = 0`, `+32768` overflows Q15.16 to `+Inf` (`0x7c00`) while `-32768` stays finite (`0xf800`). At `p = -17`, per-product Q15.16 rounding produces `253,889` ideal `R_RNA` diffs and `0/1000` recoveries (`0/200` counts exact 128-row separation, as all `200/200` pairs differ on `256/256` rows), yet `0` raw `uint16` diffs against the two-stage H13 model. Unit `e_0` returns `0x0100` at both `p = -16` and `p = -17`.

### Witness Pairs at `p = -2` (Identical Across All 5 Lossless Gauges)

| Witness Pair | Max `|x|` | `||x||^2` / `||x'||^2` | Metal GPU RNE Diffs | 2P-AMX RNE Diffs | H13 ANE RNA Diffs | ANE Exact Recovery (`c0 & c1`) |
| --- | ---: | --- | ---: | ---: | ---: | --- |
| `B=125` base signed int8 pair | `125` | `2,675,905` / `2,676,321` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `B=125` negated pair | `125` | `2,675,905` / `2,676,321` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `B=125` Walsh-character modulated pair | `125` | `2,675,905` / `2,676,321` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `B=125` XOR-shifted pair | `125` | `2,675,905` / `2,676,321` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `B=125` even-row shifted pair | `125` | `2,695,905` / `2,696,321` | `0/256` | `0/256` | `128/256` | `True` & `True` |
| `B=126` signed int8 pair | `126` | `2,719,529` / `2,719,961` | `0/256` | `0/256` | `127/256` | `True` & `True` |
| `B<=94` negative control (`max |x| = 93`) | `93` | `1,493,281` / `1,493,593` | `110/256` | `110/256` | `128/256` | `True` & `True` |

## Pure-Init Lean 4.36.0 Formalization and Counterfactual Verification

The five-module library `S1BMinimax` (`Core`, `SmallOdd`, `Dim7`, `Dim9`, `Int8Box`, `4,311` module lines and `4,715` total Lean lines with `S1BMinimax.lean` and `Check.lean`) is machine-checked in Pure-Init Lean `4.36.0` (`lean/`) with zero Mathlib, zero `sorry`, zero `native_decide`, zero `Classical.choice`, and zero floats. Across all `381` audited declarations (`282` theorems, `99` defs/instances/inductives), only `[Quot.sound, propext]` appear.

Lean upper bounds (`m = 1, 3, 5` and `< 513/47`) are formalized over scaled integer vectors `u / M` (covering all rational points in `[-1, 1]^N`). Because each sign-pattern polytope `{u in [-1, 1]^128 : s_i (H u)_i >= 513/47}` has rational coefficients, any real point implies a rational point (contradicting Lean's rational bound), and compactness gives strict `< 513/47` over `R^128`.

`roundRNE` and `roundRNA` model precision-`t` dyadic rounding, `decodeRNA_zeroBits` is proved sound whenever total width `W < 2^m` (`128 < 256` at `B = 125`), and `s7_optimum`, `s9_optimum`, and `box_bracket_95_125` are kernel-checked.

The standalone verifier checks all mathematical certificates and hardware tables in exact `Fraction` arithmetic (zero floats anywhere in the verifier) and builds `data/s1b_counterfactual_verdict.json`. `decoy_collapse` checks `200/200` real vs `0/200` shuffled and `0/200` wrong-diagonal decoys, and `equivariance` checks `negation`, `char_mod`, `xor_shift`, `even_shift`, and `gauge_shift` with `max_drop = 0`.

`positive_control` checks all live witnesses and recomputed exact certificates (`m = 5`, `m = 7`, `m = 9`, `B = 125`, `B = 126`, `B = 94`, `2,103,301`), and `frame_parity` checks `70/70` unique ordered frames. Smoothed geometric mean (`eps = 1/20`): `final_score = 1.000000000000` (`all_gates_passed = True`).

## Prior Art and Scope Boundaries

Weak 3-normality of every 5-variable Boolean function (existence of at least one affine 3-flat) was established by S. Dubuc (Ph.D. thesis, Univ. de Caen, 2001) and P. Charpin (Journal of Complexity 20(2-3):245-265, 2004, DOI `10.1016/j.jco.2003.08.010`). Here, the Eight-Point Derivative-Lifting proof strengthens that to an affine 3-flat in every nonzero direction `a` (exact exhaustive minimum `15`), paired with flat-dual LP bounds proving `rho_cont(H_32) = 4`.

Classical baselines for Boolean Walsh-Hadamard nonlinearity include J. Mykkeltveit (IEEE Trans. Information Theory, 1980, `RM(1, 7)` covering radius `56`), N. J. Patterson and D. H. Wiedemann (IEEE Trans. Information Theory, 1983, `m = 15`), S. Kavut, S. Maitra, and M. D. Yucel (2006/2007), and S. Kavut and M. D. Yucel (2010, `m = 9`).

For the odd-dimensional asymptotic limit `k -> infinity`, K.-U. Schmidt (Journal of Combinatorial Theory, Series A, 2019, `arXiv:1711.08215`) established Boolean signs with spectral maximum approaching `sqrt(N)`. Fixed-point reversible Walsh-Hadamard integer transforms are classical (W. Philips, K. Denecker, P. De Neve, and S. Van Assche, IEEE Trans. Image Processing, 2000).

The new contribution here is the exact `m = 5 -> 7` continuous box maximin transition and first Boolean-vs-continuous gap for odd `m >= 3` (`8 < 2704/327 < 513/47`), the solver-free 8-orbit two-valued `{+58/3, -70/3}` witness at `m = 9` (`>= 58/3`, bent-tensoring to all odd `m >= 9`), and the `||x' - x||_2^2 = 2` reduction proving `95 <= B_min <= 125` with explicit live signed int8 GPU/AMX RNE collisions versus zero-bit H13 ANE RNA recovery.

## Reproducing All Checks

```sh
# Full offline verification: bidirectional SHA256SUMS, 3-mode Python -I parity, 60 kind-pinned faults, Lean 4.36.0 leanchecker --fresh
./r4.sh

# Build all 3 native Apple Silicon runners (SENSE_DIR=0 portable or default relative SENSE_DIR helper)
make clean && make build SENSE_DIR=0 && make build
```
