# Non-Monotonic Double Phase Transition on Coupling-Weighted 34-Track Interconnects

This study proves a non-monotonic ordering reversal between delay-insensitive (DI) codes and causal 1-strobe codes on a 34-track deep sub-micron interconnect (`n = 33` data wires, `M = 256` messages, 1 acknowledgment track).

Under the uniform-message codebook mean at low and moderate wire-to-wire coupling (`0 <= lambda < 8.324713`), DI codes beat every causal history-dependent 1-strobe encoder in the long-run average (and past a sufficient horizon, `T >= 41` at `lambda = 8` vs `1-of-16 x2`).

Above a finite coupling threshold, a strict zero-crosstalk-slowdown (`q = 0`, Miller delay at most `1 + 2*lambda`) causal 1-strobe encoder re-captures the frontier. Starting inside the certified closed set and running past an explicit horizon (`T >= 14,391` at `lambda = 115`), or in the long-run average, it provably beats every static, stateful, or history-dependent DI code on 33 wires.

The two certified regimes prove an ordering reversal without fixing the exact number of policy transitions inside the intervening range.

All main theorems in Part E use pure integer and rational arithmetic with zero floating-point rounding, zero Monte Carlo sampling, and zero matrix inversion. Verification combines pure-`Init` Lean `v4.36.0` proofs (`leanchecker --fresh`, no Mathlib, no `sorry`, no `native_decide`), a zero-shared-code exact-`Fraction` Python verifier, a 4-gate `counterfactual-harness` grader, and a `78`-case fault suite.

## 1. Prior Art Boundary and Novelty Scope

Every component below is separated into established background (`N0`) and new verified claims (`N2`).

Established background (`N0`) cited here:

- **DSM coupling energy model:** P. P. Sotiriadis, V. Tarokh, and A. P. Chandrakasan (*IEEE Trans. Inf. Theory* 49(4):790-808, 2003, DOI `10.1109/tit.2003.809601`) and P. P. Sotiriadis (MIT PhD Thesis, 2002) derived the quadratic inter-wire coupling energy model `E_lam(u, v) = w + 2*lam*r + 4*lam*q`.
- **DI codes as Sperner antichains:** T. Verhoeff (*Distributed Computing* 3(1):1-8, 1988, DOI `10.1007/BF01788562`) characterized static delay-insensitive codebooks as inclusion antichains, and W. J. Bainbridge and S. B. Furber (CHAIN) studied asynchronous multi-rail on-chip links.
- **Synchronous crosstalk-avoidance coding:** M. R. Stan and W. P. Burleson (*IEEE TVLSI* 3(1):49-58, 1995) introduced Bus-Invert coding, and B. Victor and K. Keutzer (*ICCAD* 2001) introduced memoryless and stateful self-shielding codes preventing worst-case Miller delay.
- **Interval-inclusion width lemma:** In pure order theory (proper interval poset and the Clarke-Cormack-Burkowski lattice), an inclusion antichain of nonempty contiguous intervals of `{0, ..., n-1}` has size at most `n` because distinct intervals cannot share a left endpoint.
- **Upstream benchmark baseline:** `Foundation-0/silic0n` PR #14 (`async-vlsi-interconnect`) established the 34-track problem setup, the `lambda = 0` lower bound `734/256`, and the open question on coupling-weighted separation for `lambda >= 5`.

New verified contributions (`N2`) in this bundle:

1. **Universal DI interval-antichain energy floor (general `n, M >= n`, zero delay cap):** In every bus state, the uniform-message codebook mean of every static, stateful, or history-dependent DI codebook satisfies `E_lam >= (2 - n/M)*(1 + 2*lam)`. At `n = 33, M = 256`, every DI codebook mean is at least `479/256 + (958/256)*lam = 1.87109375 + 3.7421875*lam`.
2. **Phase I exact DI dominance (`0 <= lam < 8.324713`):** Exact `2^32`-mask `k = 5` Bellman duals across `s = 0..16` (reflected live across `s = 17..32` in Python) prove `1-of-16 x2` beats every causal 1-strobe encoder for `0 <= lam < 17458189/2097152 = 8.324713` (`T >= 41` at `lam = 8`, and static `503/256` wins for `0 <= lam < 8.646261`). At `T = 1, lam = 8`, all-zeros gives `8067/256 < 8143/256`.
3. **Phase II exact 1-strobe reversal:** Exact integer Bellman upper potentials on closed `q = 0` sets (`S_{<=3}`, `S_{<=4}`) exploit nested 1-runs forbidden to every antichain. Under separate row maxima, `S_{<=4}` beats `1-of-16 x2` for `lam > 29.973724` (`176284667/5881307`), static `503/256` for `lam > 37.6196`, and every DI code for `lam > 114.6885` (`T >= 14,391` at `lam = 115`).
4. **Exact static `q = 0` DI optimum and stateful DI separation:** Under `q = 0`, the static DI minimum on `n = 33, M = 256` is `503/256 * (1 + 2*lam)` (`9` singletons, `247` pairs). Twin-wire contraction uses 9-bit twin status (10 lumped classes) with weight `503/256` and coupling bound `32640851/8388608 = 3.891093 < 503/128` (exact stationary `3.891088`), beating static `503/256` for all `lam > 0` (`T >= 6`).

## 2. Part E (Exact): Double Phase Transition Summary

All bounds in this section are exact rational numbers certified in pure integer arithmetic with zero floating-point dependency.

| Regime or Code Family | Exact Metric or Bound | Exact Rational Value | Decimal Value | Proof Engine |
| --- | --- | --- | --- | --- |
| Universal DI floor (uniform codebook mean, all DI) | `E_lam >= w_min + s_min * lam` | `479/256 + (479/128)*lam` | `1.871094 + 3.742188*lam` | Lean kernel + Python |
| Static `q = 0` DI optimum (9 singletons + 247 pairs) | `E_lam = w + 2*w*lam` | `503/256 + (503/128)*lam` | `1.964844 + 3.929688*lam` | Lean kernel + Python |
| Stateful 10-class twin-wire DI (`q = 0`, all `2^33` states) | `U_w + U_inf * lam` (upper bound) | `503/256 + (32640851/8388608)*lam` | `1.964844 + 3.891093*lam` | Lean kernel + Python |
| Phase I causal 1-strobe LB (`k = 3, lam = 0`, `s = 0..16`) | `min_s LB(s)` | `367/128` (`734/256`) | `2.867188 > 2` | Sound Lean exe + Python |
| Phase I causal 1-strobe LB (`k = 3, lam = 5`, `s = 0..16`) | `min_s LB(s)` (`s = 15, 16`) | `192703/8192` | `23.523315 > 22` | Sound Lean exe + Python |
| Phase I causal 1-strobe LB (`k = 3, lam = 7`, `s = 0..16`) | `min_s LB(s)` (`s = 16`) | `7985903/262144` | `30.463802 > 30` | Sound Lean exe + Python |
| Phase I causal 1-strobe LB (`k = 5, lam = 8`, `s = 0..16`) | `min_s LB(s)` (`s = 16`) | `36332557/1048576` | `34.649426 > 34` | Sound Lean exe + Python |
| Phase I DI dominance endpoint vs `1-of-16 x2` | `0 <= lam < lam_I` | `17458189/2097152` | `8.324713` | Concavity + `E_inf >= 2` |
| Phase I DI dominance endpoint vs static `503/256` | `0 <= lam < lam_I` | `17495053/2023424` | `8.646261` | Concavity + `E_inf >= 2` |
| Phase II causal 1-strobe `S_{<=2}` (`529` states, `q = 0`) | `U_inf`, `U_w` | `16164183/4194304`, `149746323/8388608` | `3.853842`, `17.851153` | Sound Lean exe + Python |
| Phase II causal 1-strobe `S_{<=3}` (`5,489` states, `q = 0`) | `U_inf`, `U_w` | `31390097/8388608`, `73418187/4194304` | `3.741991`, `17.504260` | Beats EVERY DI code |
| Phase II causal 1-strobe `S_{<=4}` (`41,449` states, `q = 0`) | `U_inf`, `U_w` | `61227557/16777216`, `209839099/16777216` | `3.649447`, `12.507385` | Beats EVERY DI code |

Exact rigorous finite crossover thresholds from the `S_{<=4}` (`w_wt = 1/50`, `q = 0`, Miller delay at most `1 + 2*lam`) integer Bellman upper potential (separate row maxima, states ordered by popcount and bit-position combinations):

| Target DI Baseline | Exact Crossover Threshold `lam_0` | Decimal `lam_0` | Margin in Coupling Slope `U_inf - s_DI` |
| --- | --- | --- | --- |
| `1-of-16 x2` (`2 + 4*lam`) | `176284667/5881307` | `29.973723` | `-5881307/16777216` (`-0.350553`) |
| Static optimal `503/256` (`503/256 + (503/128)*lam`) | `176874491/4701659` | `37.619592` | `-4701659/16777216` (`-0.280241`) |
| Universal DI floor (`479/256 + (958/256)*lam`) | `178447355/1555931` | `114.688476` | `-1555931/16777216` (`-0.092741`) |

For `S_{<=3}` (`5,489` states), the exact coupling slope `31390097/8388608 = 3.741991` already sits `-1647/8388608` (`-0.000196`) below `958/256`. That gives rigorous crossovers `60.09` (`1-of-16 x2`), `82.79` (`503/256`), and `79623.86` (universal DI floor). Moving to `S_{<=4}` widens the negative slope margin by `472x` and cuts the rigorous universal-DI crossover to `114.6885`.

### Local Window Relaxation Diagnosis (`E_inf = 2r + 4q` at `s = 16`)

Local `k`-window relaxations on pure coupling energy stay below `4` (`k = 3`: `2470233/1048576 = 2.355798`, `k = 4`: `648987/262144 = 2.475689`, `k = 5`: `674055/262144 = 2.571316`). This diagnostic prompted the Phase II test that falsified all-`lambda` DI dominance and uncovered the ordering reversal.

## 3. Part I (Sampled): Unrestricted 33-Wire Empirical Tightness

This section reports sampled Monte Carlo rollouts (`4,000` measured steps after `500` burn-in steps, RNG seed `777`, direct `d = v - u` Miller delay verified at `1 + 2*lam` on every step) on the unrestricted 33-wire bus. These runs are labeled `oracle_class: sampled` in `data/part_i_fullbus_empirical.json` and are never used in any Part E proof.

| Weight Penalty `g_w` | Mean `E_inf` | Mean `w` | Mean Walls | Max Miller Delay | Empirical `xo` vs `1-of-16 x2` | Empirical `xo` vs `503/256` | Empirical `xo` vs Universal DI |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `0.00` | `3.49208` | `13.850` | `5.17` | `1 + 2*lam` | `23.33` | `27.16` | `47.90` |
| `0.05` | `3.48121` | `12.543` | `5.14` | `1 + 2*lam` | `20.32` | `23.59` | `40.89` |
| `0.10` | `3.57745` | `10.726` | `5.16` | `1 + 2*lam` | `20.65` | `24.87` | `53.75` |

Combining Part E and Part I narrows the asymptotic crossover region against `1-of-16 x2` to `[8.324713, 29.973724]` rigorously and `[8.324713, 20.32]` empirically.

## 4. Formal Verification, Scope Boundaries, and Authorship Split

Authoring and verification are split cleanly across model families:

- **Pure-`Init` Lean `v4.36.0` package (`lean/`):** Authored by Claude Code `claude-opus-5-6` (`--effort high`), routed as `ROUTE_GREEN` by `ant-router` (`task_sha256: 6261b0dd78b963804a2960781690fa37c5f2fad791819219062bbf834ed93938`, logged in `data/ant_router_log.json`). Zero Mathlib, zero `sorry`, zero `native_decide`, zero `Float`.
- **C++20 certificate generator (`src/gen_s2_certs.cpp`), exact-`Fraction` Python verifier (`verify_s2_double_phase.py`), and write-up:** Authored by Gemini Neon.
- **Reserved clean-room verifier family:** Regular Codex (`gpt-6.3-astra` / `gpt-6.2-sol`) had zero authoring involvement and performs independent verification.

Exact Lean `v4.36.0` verification boundary (`lean/InterconnectDoublePhase/Check.lean` and `data/lean_receipt.json`):

- **Kernel-checked proofs (`leanchecker --fresh InterconnectDoublePhase.Check`):** `41/41` audited theorems (`2` `[]`, `1` `[propext]`, `38` `[propext, Quot.sound]`, `0` `Classical.choice`). All `977` proof-library constants (`966` namespace, `11` private) and `647` theorems use zero `Classical.choice`. `CertRunner` IO helpers use `Classical.choice`, while both verified checkers use `[propext]`.
- **Kernel-checked concrete theorems:** The universal DI floor, exact DP-vs-binomial equivalence (`L = 0..32`), static `503/256` optimum plus 256-word witness, 10-class stateful DI beating static `503/256` for every `lam > 0` (`T >= 6`), and soundness of both Phase I and Phase II checkers on the real 33-wire energy are kernel-checked.
- **Compiled sound checker boundary:** Large Phase I (`k = 3, 5`, `s = 0..16`) and Phase II (`S_{<=2}`..`S_{<=4}`, `12,151,552` transitions) certificates run in the soundness-proved executable `check_s2_certs` and in `verify_s2_double_phase.py`. Strobe reflection (`s = 0..16` to `s = 17..32`) runs live across all `17,480` Phase I rows in Python and is not separately formalized in Lean.

Embedded `counterfactual-harness` (`vendor/counterfactual_harness/`, MIT license, 11 pinned SHA-256 digests) grades the grader-authored exact-`Fraction` verdict `data/s2_verdict.json` (`eps = 1/20`, `FLOAT_FORBIDDEN`):

- **Decoy collapse:** `10/10` deterministic derangements of the Phase I `k = 3, lam = 7` potential fail certification (`decoy_score = 0 <= 1/10`), while `1/1` real certificate passes.
- **Equivariance (non-vacuous, `max_drop = 0`):** Live execution of all four physical bus symmetries (`wire_reverse` across all `17,480` reflected Phase I rows plus Phase II `S_{<=2}`, `bus_complement`, `msg_relabel`, `energy_scale`) yields exact zero drop.
- **Positive control:** `6/6` independent live-evaluated exact anchors pass (`control_score = 1 >= 9/10`).
- **Frame parity:** Live row count matches the structural constant `65,213` (`17,480` Phase I + `47,467` Phase II + `266` Pillar 4 DI).
- **Combined smoothed score:** `all_gates_passed = true`, `final_score = 0.826407416976` (hard-zeroed if any gate fails, and on-disk `data/s2_verdict.json` is pinned byte-for-byte against live regeneration).

## 5. Reproduction

Run the full isolated verification suite from this directory:

```sh
./r4.sh
```

`r4.sh` verifies bidirectional `SHA256SUMS` completeness, symlink absence, and hygiene (`0` banned Lean tokens, `0` CRLF, `0` host leaks, `0` `__pycache__`, `0` bare asserts, `0` float literals or calls).

It then builds Lean `v4.36.0`, replays `lake env leanchecker --fresh`, verifies `lake exe check_s2_certs ../data` stdout digest, checks 3-mode `-I` parity of `verify_s2_double_phase.py`, runs `78/78` kind-pinned planted faults across `45` distinct error codes, and grades `data/s2_verdict.json`.
