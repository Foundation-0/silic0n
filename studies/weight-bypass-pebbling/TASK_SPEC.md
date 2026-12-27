# Frozen Formalization Specification: Track W1 — Asymmetric Weight-Bypass Pebbling, Layer-Barrier Obstructions, and Spill Phase Transitions

**Target Directory:** `10_breakthroughs/w1_weight_bypass_pebbling/lean/`
**Toolchain:** Pure-`Init` Lean `v4.36.0` (`leanprover/lean4:v4.36.0`), zero Mathlib, zero external Lake dependencies, `warningAsError = true`.
**Axiom & Kernel Purity Mandate:**
- Every theorem and definition MUST compile with ZERO `sorry`, ZERO `admit`, ZERO `sorryAx`, ZERO `axiom`, ZERO `native_decide`, ZERO `unsafe`, ZERO `implemented_by`, ZERO `Float`, ZERO `Classical.choice`!
- Target literal `[]` axioms wherever possible, and strictly within `{propext, Quot.sound}` across every single declaration in the entire library!
- Verify before finishing: `LEAN_NUM_THREADS=1 lake build` (exit 0, 0 warnings), `LEAN_NUM_THREADS=1 lake env lean CheckSignatures.lean` (exit 0), `LEAN_NUM_THREADS=1 lake env lean VerifyAxioms.lean` (exit 0, EVERY public theorem & def printed and checked), and `LEAN_NUM_THREADS=1 lake env leanchecker --fresh WeightBypassPebbling` (exit 0).

---

## Pillar 1 (`W1-E2`): Ordered-MAC Tiled Weight-Tied Matrix Chains under Asymmetric Weight SLC-Bypass

### Exact Typed Model (`Model.lean`)
Fix integers `d >= 2`, `L >= 2`, `R >= 1`, `S >= 1`, `T = L * R`, and cold SRAM scalar capacity `M_1 = 3 + b` (`b >= 0`, so at most `K = b + 1` weight scalars coexist beside an active MAC).
- `L` distinguishable dense `d x d` weight matrices recur cyclically every `L` layers (`layer t` uses matrix `t mod L`, for `t in {0, ..., T - 1}` or `1..T`).
- For each sample `s < S`, layer `t < T`, and output row `i < d`, a private accumulator updates from zero in strictly increasing column order `k = 0, ..., d - 1` (ordered scalar MAC chain; no reassociation or extra registers).
- Each MAC `(s, t, i, k)` requires its weight entry `(t mod L, i, k)`, its preceding activation `(s, t - 1, k)` (or input `(s, 0, k)`), and its accumulator simultaneously in cold SRAM (`M_1 = 3 + b`), overwriting the accumulator in place.
- **Tier 2 (Activation-Only Green SLC):** holds `p >= 3 * d * S` scalar slots for activations/accumulators ONLY and **strictly forbids weight entries** (modeling hardware weight SLC-bypass). Green transfers are free in the DRAM objective.
- **Tier 3 (Blue DRAM):** initially holds all inputs and weight matrices and must receive all final outputs `(s, T, i)`. Arbitrary copying, spilling, and recomputation are allowed. Count 1 DRAM transfer per scalar read/written.
- Include an **explicit completion predicate** requiring every final output `(s, T, i)` to be legally computed and emitted to DRAM (preventing empty-run vacuity).

### Required Theorems (`ProjectLift.lean`, `BarrierObstruction.lean`, `FusionSchedule.lean`, `PeriodicProfiles.lean`)

1. **Theorem E2.1 — Projection, Lifting, and Unbounded Bypass Separation (`ProjectLift.lean`):**
   - Every complete schedule over `S` samples projects via first executions of sample `0`'s MACs to a valid topological order of a single sample's scalar MAC DAG with at most `K = b + 1` simultaneously resident weights (shortening each weight residency to first-to-last selected use), proving `2 * d * S + H_opt <= dramCost`.
   - Conversely, executing any single-sample topological order lockstep across all `S` samples uses at most `3 * d * S` Green activation slots, reads each input once, and writes each output once, proving exact equality `Q_opt = 2 * d * S + H_opt`.
   - **Unbounded Bypass Separation:** When Green memory of size `p >= L * d * d + 3 * d * S` is allowed to cache weights, total DRAM traffic is `2 * d * S + L * d * d`, whereas weight-bypassing at `b = 0` (`K = 1`) requires `2 * d * S + T * d * d` even with arbitrary recomputation.

2. **Theorem E2.2 — Exact First/Last-Column Layer-Barrier Obstruction vs Cross-Layer Fusion (`BarrierObstruction.lean` & `FusionSchedule.lean`):**
   - Define `n = T - L = L * (R - 1)` and
     ```
     mBarrier(L, R) = 0                                                   if n = 0
                    = max { s >= 1 : (s - 1)*(L - 1) + (s - 1)/2 <= n - 1 }  if n > 0
     ```
     (equivalently closed form in `Nat`: check `mBarrier` matches `(2,2,5) -> 6` (`H = 34`), `(3,2,3) -> 3` (`H = 51`), `(3,2,20) -> 26` (`H = 334`), `(2,3,10) -> 11` (`H = 109`)).
   - **Layer-Barrier Lower Bound (`K = 2, b = 1`):** Formalize the exact first/last-column collision lemma: under a layer barrier (all outputs of layer `j` complete before any MAC of layer `j + 1`), any two consecutive weight-retention starts have gap `>= L - 1`; if a gap equals `L - 1`, the older retained entry must sit in column `0` (first MAC of its layer) and the newer entry in column `d - 1` (last MAC of its layer), so two consecutive tight gaps `L - 1` are impossible for `d >= 2`. Deduce `LegalGaps (L - 1)` -> `s * (L - 1) + s / 2 <= sum_gaps` -> **`T * d * d - mBarrier L R <= H_barrier`**.
   - **Layer-Barrier Attainment (`K = 2, b = 1`):** Construct the explicit alternating-gap `(L - 1, L)` row-1/row-2 barrier schedule attaining **`H_barrier = T * d * d - mBarrier L R`** for all `d, L >= 2, R >= 1`.
   - **Fusion Cut Lower Bound (General `b >= 0`):** Prove **`T * d * d - b * ceilDiv n (L - 1) <= H_fused`** for every topological order of the ordered MAC DAG (partitioning starts `1..n` into blocks of length `L - 1`, each crossing the first-completion cut one layer after its last start).
   - **Fusion Attainment & Linear-in-`R` Strict Separation:** Construct the explicit fused schedule attaining **`H_fused = T * d * d - b * ceilDiv n (L - 1)`** whenever `1 <= r < d` satisfies `b <= r * (d - r)` (for `L >= 3`) or `b <= r * ((d - r) / 2)` (for `L = 2`), which covers **every `(d, L) != (2, 2)` at `b = 1`**. Prove explicitly that `H_fused < H_barrier` with gap growing linearly in `R` (and instantiate `(3,2,3): 50 < 51`, `(3,2,20): 322 < 334`, `(2,3,10): 106 < 109`).

3. **Theorem E2.3 — Exact 7-Layer Periodic Exception (`d = L = 2`), Complete Non-Monotonic `K = 1..8` Table, and General Finite-State Periodicity (`PeriodicProfiles.lean`):**
   - Formalize the exact stationary single-layer boundary-state DP for `d = L = 2` and `K in {1, ..., 8}` weight slots (state = `(a, b, mask)` with two lookahead prefix lengths `a, b in {0, 1}` and cache bitmask `mask` of `<= K` of the 8 pages; advancing both current rows to completion, swapping matrix labels by XOR 4, taking `Option Nat` minima).
   - Prove the exact correspondence between boundary-state DP values (at zero lookahead) and single-sample topological DAG optimum `H_opt` for `d = L = 2`.
   - Prove the **general translation-invariance periodicity lemma**: if `step^p v_s = shift Δ v_s`, then for all `q, r : Nat`, `minZero (step^(s + p*q + r) v_0) = minZero (step^(s + r) v_0) + q * Δ`.
   - **Kernel-check the exact finite profile equalities** (`step^p v_s = shift Δ v_s`, using pure kernel reduction — ZERO `native_decide`!) for ALL 8 capacities `K = 1..8`:
     - `K = 1`: `(s, p, Δ) = (1, 1, 4)`, minima `[0, 4]` (`5` states at `s=1`)
     - `K = 2`: `(s, p, Δ) = (2, 7, 22)`, minima `[0, 4, 8, 11, 14, 17, 20, 23, 26]` (`34` states at `s=2`) -> deduce exact closed form **`H*(2*R) = 6*R + 2 + (2*R - 2)/7`** for ALL `R >= 1` (so `Q* = 4*S + 6*R + 2 + (2*R - 2)/7`, and at `R = 5`, `H* = 33 < 34 = H_barrier` while cut = `32`!)
     - `K = 3`: `(s, p, Δ) = (6, 5, 12)`, minima `[0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26]`
     - `K = 4`: `(s, p, Δ) = (5, 4, 7)`, minima `[0, 4, 8, 9, 10, 12, 14, 16, 17]`
     - `K = 5`: `(s, p, Δ) = (6, 6, 7)`, minima `[0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18]`
     - `K = 6`: `(s, p, Δ) = (5, 7, 5)`, minima `[0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14]`
     - `K = 7`: `(s, p, Δ) = (2, 3, 1)`, minima `[0, 4, 8, 8, 8]`
     - `K = 8`: `(s, p, Δ) = (2, 1, 0)`, minima `[0, 4, 8]`
   - **General Finite-State Trimming & Eventual Affine Periodicity Theorem (All Fixed `d, L, K`):** Formalize the general `C = d * (d - 1) + K` trimming bound on normalized finite-state profiles (`Option Nat` values capped at `min + C`), prove trimming preserves all positive-horizon optima, and prove via constructive pigeonhole over finite bounded functions that every fixed `(d, L, K)` profile sequence is eventually affine periodic (`∃ s p Δ, p > 0 ∧ ∀ j >= s, f(j + p) = f(j) + Δ`), with ZERO irreducibility assumption!

---

## Pillar 2 (`W1-E1` + Optional Corollary `W1-E3`): Exact Three-Tier Asymmetric Bypass-Cache Spill Phase Transitions (`SpillFrontier.lean`)

In the atomic 3-tier asymmetric model (`L >= 2`, `R >= 1`, `T = L * R`, `c = 1` weight slot in SRAM, `N = k + p >= 1` total activation slots across SRAM + SLC with free exchange, weights strictly Green-forbidden, activations allowed to spill to DRAM at `2 * a` bytes per spill-reload pair `B`):

1. **Theorem E1.1 — Exact Spill Lower Bound & Divisible (`S = G * N`) Three-Regime Phase Transition:**
   - For any integer weight-load budget `H >= T`, write `H = L * r + t` (`0 <= t < L`) and `delta = N * (if t >= 1 then t - 1 else 0)`.
   - Formalize run-histogram compression (`q_i` = number of maximal `i`-runs in the traced compute word, `sum q_i = h <= H`), path & cycle variation inequalities (`sum_{i<L} min(q_i, q_{i+1}) <= h - max_i q_i`, wrap loss `>= 1`), and prove:
     - `S * (T - 1) <= B + N * (L * r - 1) + delta` and `(L - 1) * (S * R) <= B + (L - 1) * (N * r) + delta` (natural-number cleared form of `B >= max(0, S(T-1) - N(Lr-1) - delta, (L-1)(SR-Nr) - delta)`).
   - For `S = G * N` (`G >= 1`), prove explicit attainment of equality for every `H >= T` via staggered private prefixes + common shared stream, and prove that for all `w, a >= 1`, `min (w * H + 2 * a * B)` is achieved on the 3-vertex hull:
     - Full streaming: `(T, (S - N) * (T - 1))`
     - Hybrid: `(L * ((R - 1) * G + 1), (S - N) * (L - 1))`
     - Fully pinned: `(T * G, 0)`
   - Prove the **strict 3-regime hybrid optimality window** for `G >= 2, R >= 2`:
     `2 * a * N * (L - 1) < w * L ∧ w < 2 * a * N  ↔  hybridCost < streamCost ∧ hybridCost < pinnedCost`!

2. **Theorem E1.2 — Non-Divisible Exact Slices & Partial-Pass 4th Regime:**
   - Prove the single-pass (`R = 1`, arbitrary `S`) exact law: `B*(H) = (L - 1) * z - (if t >= 1 then t - 1 else 0) * min z N` where `z = S - N * r` (in `Nat` truncated subtraction).
   - Prove the two-pass (`R = 2`, `S = N + h`, `1 <= 2 * h <= N`) exact law across `[2L, 3L)`, `[3L, 4L)`, and `[4L, ∞)`.
   - Prove the **4th Partial-Pass Regime Witness** at `(L, R, S, c, k, p) = (3, 3, 3, 1, 1, 1)` (`N = 2`): construct an explicit legal schedule attaining `(H, B) = (14, 1)` and prove that at `w = 3, a = 4` (`w / a = 3 / 4`), `(14, 1)` costs `3 * 14 + 8 * 1 = 50`, strictly beating pinned `(18, 0)` (`54`), hybrid `(12, 2)` (`52`), and streaming `(9, 8)` (`91`)!

3. **Corollary E3 (Optional `N1` Fan-Out Corollary):**
   - For `B_0 >= 1` distinguishable branches sharing a `P >= 1`-step unique-weight prefix followed by identical `T = L * R` suffix words (`c = 1`, `N` activation slots, no DRAM spills), prove `H* = min_{ceilDiv B_0 N <= q <= B_0} (T * q + P * max 1 (B_0 - q * (N - 1)))` (exact lower bound + explicit attaining schedule).

---

## Verification & Signature-Pinning Deliverables

- `lean/CheckSignatures.lean`: Imports `WeightBypassPebbling` and checks exact type signatures of all headline theorems (`#check` / typed `example` bindings — preventing `True := trivial` weakening!).
- `lean/VerifyAxioms.lean`: Imports `WeightBypassPebbling` and runs `#print axioms <name>` for EVERY public theorem and definition in the library (zero duplicate targets, zero `Classical.choice`, zero `sorryAx`, zero `native_decide`).
- Clean `lean/.lake` ONLY after confirming `LEAN_NUM_THREADS=1 lake build`, `CheckSignatures.lean`, `VerifyAxioms.lean`, and `lake env leanchecker --fresh WeightBypassPebbling` all pass with exit 0 and 0 warnings!
