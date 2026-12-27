# Asymmetric Weight-Bypass Pebbling, Layer-Barrier Obstructions, and Spill Phase Transitions

This study proves exact DRAM traffic laws for unified-memory accelerators where read-only weights bypass a shared cache while activations allocate in it, motivated by Apple M1 Max Neural Engine measurements.

It pairs a Pure-Init Lean `4.36.0` formalization (`0` Mathlib, `0` `Classical.choice`, `0` authored `unsafe`/`partial`, `1485` printed receipt targets out of `4,007` library declarations: `696` zero-axiom + `789` `propext`/`Quot.sound`, `leanchecker --fresh` clean) with an exact-rational verifier, vendored `counterfactual-harness` 4-gate grading, and a 50-case fault suite.

Compiler engineers and theorists can use these proofs to separate layer-barrier GEMM execution from cross-layer fusion and to compute exact three-tier activation spill transitions.

## Main Results

- **Projection, lifting, and bypass separation (`W1-E2.1`):** For ordered scalar MACs (`d, L >= 2`, `R, S >= 1`, `T = L R`), cold SRAM `3 + b` (`K = b + 1` weights), activation-only Green cache `p >= 3 d S`, and arbitrary recomputation, `Q* = 2 d S + H*`. At `b = 0`, bypass costs `2 d S + T d^2`, while weight caching costs `2 d S + L d^2` when `p >= L d^2 + 3 d S`.
- **Barrier obstruction vs fusion (`W1-E2.2`):** At `K = 2`, a layer barrier forces alternating hit gaps (`>= L - 1`, never two tight gaps in a row), giving `H_barrier = T d^2 - m(L, R)`. Cross-layer fusion achieves `H_fused = T d^2 - ceil((T-L)/(L-1))` for `(d, L) != (2, 2)`, strictly beating barrier whenever `L(R-1) > 2(L-1)^2` (`322` vs `334` at `(3,2,20)`).
- **Exact 7-layer exception and `K = 1..8` periods (`W1-E2.3`):** At `d = L = 2, K = 2`, exact 34-state translation `v_9 = v_2 + 22` proves `Q* = 4 S + 6 R + 2 + floor((2 R - 2)/7)` for all `R >= 1` (`33` vs barrier `34`, cut `32` at `R = 5`). Periods for `K = 1..8` are `1, 7, 5, 4, 6, 7, 3, 1`. Trimming at `min + d(d - 1) + K` proves eventual affine periodicity.
- **Three-tier spill phase transition (`W1-E1`):** For `c = 1, k >= 1, N = k + p` with free exchange, `B >= max(0, S(T-1) - N(Lr-1) - delta, (L-1)(SR-Nr) - delta)`. For `S = G N` (`k >= 1`), equality holds for `H >= T`, and `G >= 2, R >= 2` yields strict hybrid window `N(L-1)/L < w/(2a) < N`. At `(3,3,3,1,1,1)`, `w/a = 3/4`, `(14,1)` wins the 5-point frontier (`50 < 52 < 54 < 89 < 91`).
- **Scoped `N1` corollary and refinements (`W1-E3`):** Disjoint prefix fan-out (`B_0` branches, prefix `P`, suffix `T`) obeys `H* = min_{ceil(B_0/N) <= q <= B_0} (T q + P max(1, B_0 - q(N - 1)))`, distinct from staged Weft `Spec8`. Exact Python search confirms dynamic SRAM beats static (`5` vs `6` at `(3,1,3,M1=3)`) and removing swaps raises spill-free `(2,2,2,1,1,1)` from `4` to `6`.

## Prior Art and Novelty Boundary

Earlier work establishes classical baselines and neighbouring frameworks cited explicitly as `N0`:

- **Tool switching with order constraints:** M. Iori, A. Locatelli, M. Locatelli, and J.-J. Salazar-Gonzalez (*Discrete Appl. Math.* 347:249-262, 2024) and Locatelli, Cote, and Coelho (`arXiv:2609.03219`) add magazine-slot ordering atop Tang and Denardo (*OR* 1988), Crama et al. (1994), and Calmels (2018). Those models differ from unordered weight caching on ordered scalar MAC DAGs.
- **LLM weight offloading (`N0` subordinating raw atomic batching):** Y. Sheng et al., FlexGen (*ICML* 2023, `arXiv:2303.06865` App. A.2), drops activation I/O under an infinite-stream approximation. Raw atomic cyclic batching (`F(L, c, R ceil(S/N))`) stays subordinated to `N0`/`N1`, while `W1-E2` and `W1-E1` remain distinct.
- **Red-blue pebbling and asymmetric memory:** J.-W. Hong and H. T. Kung (*STOC* 1981), J. E. Savage (*COCOON* 1995), V. Elango et al. (*POPL* 2015), G. Bilardi and L. De Stefani (`arXiv:2210.01897`), P. A. Papp, A. Sobczyk, and A.-J. N. Yzelman (*SPAA* 2025, `arXiv:2506.10854`), and G. E. Blelloch et al. `(M, omega)`-ARAM (*ESA* 2016 `arXiv:1511.01038`, *ESA* 2018 `arXiv:1806.10370`).
- **Tropical periodicity and reversible rollback:** B. Charron-Bost, M. Fuegger, and T. Nowak (`arXiv:1209.3342`) cover general irreducible max-plus periodicity, and D. Maclaurin, D. Duvenaud, and R. P. Adams (*ICML* 2015, `arXiv:1502.03492`) cover stored contraction residues (killing Angle A in `AUDIT_LOG.md`).

## Exact `d = L = 2` All-Capacity Period Table (`K = 1..8`)

| `K` | Transient `s` | Period `p` | Step `Delta` | States at `s` | Boundary Minima (`j = 0 .. s + p - 1`) |
| ---: | ---: | ---: | ---: | ---: | --- |
| `1` | `1` | `1` | `4` | `5` | `0, 4` |
| `2` | `2` | `7` | `22` | `34` | `0, 4, 8, 11, 14, 17, 20, 23, 26` |
| `3` | `6` | `5` | `12` | `99` | `0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26` |
| `4` | `5` | `4` | `7` | `160` | `0, 4, 8, 9, 10, 12, 14, 16, 17` |
| `5` | `6` | `6` | `7` | `155` | `0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18` |
| `6` | `5` | `7` | `5` | `90` | `0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14` |
| `7` | `2` | `3` | `1` | `29` | `0, 4, 8, 8, 8` |
| `8` | `2` | `1` | `0` | `4` | `0, 4, 8` |

## Barrier-vs-Fusion Certificate Panel (`16` Cases)

| Case | `(d, L, R, b)` | Barrier `H` | Fused `H` | Cut Lower | Waste | Bypass Ratio (`b=0, S=4`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `s1_d2_l2_r1` | `(2, 2, 1, 1)` | `8` | `8` | `8` | `0` | `1` |
| `s1_d2_l2_r2` | `(2, 2, 2, 1)` | `14` | `14` | `14` | `0` | `4/3` |
| `s1_d2_l2_r5` | `(2, 2, 5, 1)` | `34` | `33` | `32` | `1` | `7/3` |
| `s1_d2_l2_r11` | `(2, 2, 11, 1)` | `74` | `70` | `68` | `4` | `13/3` |
| `s1_d3_l2_r3` | `(3, 2, 3, 1)` | `51` | `50` | `50` | `1` | `13/7` |
| `s1_d3_l2_r10` | `(3, 2, 10, 1)` | `168` | `162` | `162` | `6` | `34/7` |
| `s1_d3_l2_r20` | `(3, 2, 20, 1)` | `334` | `322` | `322` | `12` | `64/7` |
| `s1_d2_l3_r4` | `(2, 3, 4, 1)` | `44` | `43` | `43` | `1` | `16/7` |
| `s1_d2_l3_r10` | `(2, 3, 10, 1)` | `109` | `106` | `106` | `3` | `34/7` |
| `s1_d3_l3_r8` | `(3, 3, 8, 1)` | `207` | `205` | `205` | `2` | `80/17` |
| `s1_d4_l2_r10` | `(4, 2, 10, 1)` | `308` | `302` | `302` | `6` | `11/2` |
| `s1_d4_l3_r12` | `(4, 3, 12, 1)` | `562` | `559` | `559` | `3` | `38/5` |
| `s1_d3_l4_r10` | `(3, 4, 10, 1)` | `349` | `348` | `348` | `1` | `32/5` |
| `s1_d4_l2_r6_b2` | `(4, 2, 6, 2)` | `n/a` | `172` | `172` | `n/a` | `7/2` |
| `s1_d4_l3_r6_b4` | `(4, 3, 6, 4)` | `n/a` | `256` | `256` | `n/a` | `4` |
| `s1_d5_l3_r5_b6` | `(5, 3, 5, 6)` | `n/a` | `339` | `339` | `n/a` | `83/23` |

## Independent 4-Gate Counterfactual Verdict and Hardening

The verifier recomputes all `89` raw frames independently (zero producer-authored scores), checks shipped `data/w1_verdict.json` byte-for-byte read-only, and grades through the vendored `counterfactual-harness` (`12/12` SHA-256 pinned, including MIT `LICENSE`):

- **`decoy_collapse`:** passed = `True`, metric = `0` (bound `<= 1/10`, 12 distinct decoys score `0/12`, 12 inverses recover `12/12`).
- **`equivariance`:** passed = `True`, worst drop = `0` (bound `<= 0`, 3 required arms: `barrier_time_reversal`, `page_id_bijection_xor5`, `byte_unit_scaling_x64` scaling `(w, a) -> (64w, 64a)` with invariant normalized ratios and 64x absolute byte totals, `33/33` held).
- **`positive_control`:** passed = `True`, score = `1` (bound `>= 1`, 4 distinct controls incl. historical M1 Max bypass ratios `64.035/128.076 MiB` and GPU SLC `17.034%/17.421%/24.354%`).
- **`frame_parity`:** passed = `True`, actual frames = `89` (bound `== 89`).
- **Smoothed geometric mean (`eps = 1/20`, `4` slices):** ungated = `1.000000000000`, gated final score = `1.000000000000`.

## Provenance and Reproducibility

- **Tri-family routing (`ant-router`):** domain `combinatorics`, route `ROUTE_GREEN`, `task_sha256 = 229b34812b32f0bcf60e21a891a7d25035d8932d8b3ff4fa79d1ed9f769ffd65`, `task_modified = false`.
- **Authoring and clean-room split:** Lean authored by `claude-opus-5-6` (`44` Lean files + `lean/checks/check_w1.py`, receipt `2eaeb80c...`), oracle authored by `gemini-ane`, verification reserved for `regular-codex-gpt-6.3-astra-and-gpt-6.2-sol`.
- **Manifest, exact-rational oracle, and 50-case fault replay (`./r4.sh`), followed by separate Lean kernel replay:**

```bash
./r4.sh
cd lean
LEAN_NUM_THREADS=1 lake build
LEAN_NUM_THREADS=1 lake env lean CheckSignatures.lean
LEAN_NUM_THREADS=1 lake env lean VerifyAxioms.lean
LEAN_NUM_THREADS=1 lake env leanchecker --fresh WeightBypassPebbling
```

## Scope and Limitations

The combinatorial theorems assume ordered scalar MAC chains without reassociation, activation-only Green capacity `p >= 3 d S` for `W1-E2` (`p >= L d^2 + 3 d S` for cached comparison), and spill-free activation residency for the Python no-swap comparison.

Core ML cannot enforce 4 scalar SRAM slots, so historical Apple M1 Max ratios validate only the weight-bypass premise. Tracked without binaries or weights (Apache-2.0, with vendored `counterfactual-harness` under MIT in `vendor/counterfactual_harness/LICENSE`).
