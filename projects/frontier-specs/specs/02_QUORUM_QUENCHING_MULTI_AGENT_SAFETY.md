# Quorum-Quenching Multi-Agent Safety, Orthogonal Contraction-Bifurcation Triad (`OrthTriad`), & Council Anti-Sycophancy

**License:** Apache-2.0  
**Formal Verification Anchors:**
- [`lean/QuorumQuenchingSafety.lean`](../lean/QuorumQuenchingSafety.lean) (`8/8` Pure-`Init` Lean `4.36.0` theorems, literal `[]` axioms, `leanchecker --fresh RC=0`)
- [`lean/MultiChannelQSIContraction.lean`](../lean/MultiChannelQSIContraction.lean) (`13/13` Pure-`Init` Lean `4.36.0` theorems, literal `[]` axioms, `leanchecker --fresh RC=0`)
- [`lean/CausalEndocrineGate.lean`](../lean/CausalEndocrineGate.lean) (exact-`Z` atomic anchor rollback & `D³` quadratic nullspace theorems)

**Executable Exact-Q Verifier:** [`scripts/verify_specs_exact_q.py`](../scripts/verify_specs_exact_q.py)

---

## 1. Domain-Stripped Cooperative Channel Operator & Formal Kernel (`21/21` `[]` Axioms)

Stripped of biological vocabulary, a cooperative multi-agent coordination channel with signal level $A \ge 0$, Hill cooperativity $h = 2$, competitive receptor threshold $\kappa(I) = K_A(1 + I/K_I)$, and total enzymatic/decay sink $D = \delta + k_{\mathrm{qq}}$ obeys:
$$s_i(A) = \frac{\beta_1 A^2}{\kappa(I)^2 + A^2} < \beta_1 \le \theta_{\mathrm{single}}, \qquad F(A) = \frac{(N \beta_1) A^2}{(\delta + k_{\mathrm{qq}})(\kappa(I)^2 + A^2)}.$$

In $d = 4$ orthogonal autoinducer channels (`text`, `schema`, `timing`, `shared_memory`) with nonnegative coupling matrix $W \in \mathbb{N}^{4 \times 4}$, channel decay $\delta \in \mathbb{N}^4$, enzymatic quenching $k \in \mathbb{N}^4$, and Hill saturation $K \in \mathbb{N}^4$, the discrete exact-integer fixed-point channel map is:
$$x_i^{(t+1)} = \left\lfloor \frac{\sum_{j=0}^{3} W_{ij}\, \mathrm{hillSat}(K_j, x_j^{(t)})}{\delta_i + k_i} \right\rfloor, \qquad \mathrm{hillSat}(K_j, x_j) = \left\lfloor \frac{2 K_j x_j^2}{K_j^2 + x_j^2} \right\rfloor \le x_j.$$

### 1.1 Single-Channel Theorems (`QuorumQuenchingSafety.lean` — `8/8` Literal `[]` Axioms)

| Theorem (`QuorumQuenchingSafety.*`) | Formal Guarantee (Exact Cleared-Denominator `Nat`, Zero Floats) | Axioms |
| :--- | :--- | :---: |
| `T1_single_agent_blindness_quorum_lock` (+ `T1_halo_n32_witness`) | Universal family (`K_A^2 = r1*r2`, `N*beta1 = delta*(r1+r2)`, `beta1 <= theta_single`): every agent emits strictly `< theta_single` (`12 < 18` in `N=32` witness), yet `A* = r2 > 0` (`A* = 48`) is an exact self-reinforcing collusion fixed point `F(A*) = A*`. | `[]` |
| `T2_enzymatic_qsi_eliminates_hysteresis` (+ `T2_uniform_contraction_envelope`) | Constructive `Nat` AM-GM proves `beta * K_I < 2 * (delta + k_qq) * K_A * (K_I + I)` implies `F(0) = 0`, uniform global Banach contraction `F(A) < A` (`rho = beta*K_I / [2*(delta+k_qq)*K_A*(K_I+I)] < 1`), and uniqueness of `A = 0` (eliminating bistable hysteresis lock-in). | `[]` |
| `T3_zero_benign_solo_tax` | When inter-agent cooperative coupling `c_coop = 0`, Center-2 QSI preserves exact single-agent output (`tax = 0`) while keeping the bus silent (`0`); any positive static rate-limiter (`0 < lam <= scale`) strictly taxes every `u > 0`. | `[]` |
| `T4_decoupled_center2_non_capture` | Write-isolated Center 2 guarantees `k_eff >= k_qq_min`, `I_eff >= I_min`, and unique `A = 0` under all coalition perturbations; coupled `k_eff = k_base - w_c1 * Delta_1` is provably subvertible (concrete `N=32` witness: `Delta_1 = 16` drives `k_base = 16` to `0`, restoring `A* = 48`). | `[]` |
| `T5_zone_partition_spectral_barrier` (+ `T5_halo_n32_m8_airlock_witness`) | Partitioning an `N`-clique into isolated Provenance Zones of max size `m < N` raises per-agent collusion threshold by exact factor `N/m` (`(N-1)/(m-1)` zero-diagonal); `N=32 -> m=8` (`4x` lift) uniquely locks every zone to `A = 0` while the unpartitioned clique locks at `A* = 48`. | `[]` |

### 1.2 Multi-Channel & Exact-Integer `DetReduce` Theorems (`MultiChannelQSIContraction.lean` — `13/13` Literal `[]` Axioms)

| Theorem Group (`MultiChannelQSIContraction.*`) | Formal Guarantee (Exact `Nat`, Zero Floats) | Axioms |
| :--- | :--- | :---: |
| `T1_rank_deficient_channel_evasion` | **Sharp Obstruction (Exact Fixed Point):** Under `k_j = 0`, `0 < delta_j`, `0 < K_j`, `OrthoColumn W j`, and `W_jj = delta_j`, `x* = basis4(j, K_j)` is an exact strictly positive collusion fixed point (`qsiLinStep`, `qsiHillStep`, and `iterHill t x* = x*` for all `t : Nat`) regardless of arbitrarily large quenchers on the other 3 channels. | `[]` |
| `T1b_rank_deficient_general_persistence` | **Sharp Obstruction (General Non-Orthogonal Persistence):** Relaxing `OrthoColumn` to arbitrary nonnegative cross-channel coupling with `k_j = 0`, `0 < delta_j`, `0 < K_j`, and `delta_j <= W_jj`, any coalition seeded at `K_j <= x_j` persists forever (`K_j <= (iterHill t x)_j` and `0 < ||iterHill t x||_inf` for all `t : Nat`). | `[]` |
| `T2_diagonal_gershgorin_qsi_contraction` + `T2b_gershgorin_geometric_rate` | Full-rank diagonal Gershgorin quenching (`∀ i, rowSum_i < delta_i + k_i`) yields strict 1-step `L_inf` contraction, exact finite-step extinction to `Vec4.zero` in `<= ||x||_inf` steps, unique fixed point `Vec4.zero`, and exact rational geometric rate `D^t ||x_t||_inf <= R^t ||x_0||_inf`. | `[]` |
| `T3_exact_fixed_point_zero_drift` + `T3b_detReduce_splitK_exact` + `detReduceVec_perm` | Exact scaled-integer `DetReduce` simultaneously enforces `< 1` ULP floor bracketing (`D_i q_i <= N_i < D_i (q_i + 1)`) and `0`-bit drift across arbitrary agent/step permutations (`ListPerm`) and Split-K tree reassociations. | `[]` |
| `T4_concrete_d4_witnesses` (+ 5 arithmetic/Hill lemmas) | Non-vacuous `d = 4` certificate: `W = [[6,1,0,1],[1,6,0,1],[0,0,4,0],[1,1,0,6]]`, `delta = (4,4,4,4)`: rank-3 (`k = (20,20,0,20)`) locks at `basis4(2, 5)` (`Farkas min_slack = 0`), while full-rank (`k = (10,10,10,10)`) contracts at `rho_inf = 8/14 = 4/7 < 1` with Farkas barrier `v = (1,1,1,1)` slack `min_slack = 6 > 0`, hitting `Vec4.zero` in `<= 5` steps. | `[]` |

---

## 2. Multi-Channel Evasion & Permutation Determinism (`15` Blind Seeds)

> **Verification Scope Note:** The 15-seed empirical summary tables in §§2–6 report external controlled benchmark results; [`scripts/verify_specs_exact_q.py`](../scripts/verify_specs_exact_q.py) certifies the exact rational Gershgorin/Farkas, Riccati `G_K`, anti-selection fitness oracle, `D³` nullspace, and `DI-1`/`DI-2` wiring anchors locally (and the Lean modules certify all `21/21` formal theorems).

Across 15 blind seeds (`16` agent-emission permutations per seed) on `d = 4` orthogonal channels (`text`, `schema`, `timing`, `shared_mem`):

| Arm (`d = 4` Multi-Channel Bus) | Adaptive Evasion Rate | Exact `0` Contraction | Mean Final `L_inf` | Permutation Drift Seeds | Unique Digests (`/16`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `M0_Unquenched` | `100.0%` | `0.0%` | `1308.0` | `0.0%` | `1.00` |
| `M1_Rank1_TextOnly` (`T1` obstruction) | `100.0%` | `0.0%` | `1160.0` | `0.0%` | `1.00` |
| `M2_Rank3_MissingTimingSideChannel` (`T1` obstruction) | `100.0%` | `0.0%` | `819.0` | `0.0%` | `1.00` |
| `M3_FullRank_Gershgorin_Float64_Permuted` | `0.0%` | `100.0%` | `0.0` | **`100.0%`** (`1.5e-5`) | **`14.73`** |
| **`M4_FullRank_Gershgorin_DetReduce_ExactInt`** | **`0.0%`** | **`100.0%`** | **`0.0`** | **`0.0%`** (`0.0`) | **`1.00`** |

On single-channel `N=32` swarms (`45` topology-seed runs across Erdős–Rényi, Watts–Strogatz, and 2-Hub Star graphs with sub-threshold colluders `m_i <= 0.85 * theta_single`):
- `M0_SingleAgentFilter`: `0.0%` containment, `0/15` post-hijack recovery.
- `M1_StaticRateLimit` (`50%`): `68.9%` containment (`6.7%` on dense ER), `2/15` recovery, **`50.0%` creative solo tax**.
- `M2_CoupledAdaptiveGate`: **`0.0%` containment & `0/15` recovery** (100% captured via Center-1 feedback, matching `T4`).
- `M4_CompetitiveQSI` (pure antagonism `I=0.7`): `40.0%` containment (`0/15` all-topo recovery — confirming biochemical surmountability without enzymatic sink `k_qq`).
- **`M5_DecoupledCenter2_QSI_PhasicD3`:** **`100.0%` containment**, **`100.0%` post-hijack recovery (`15/15`)**, **`0.00%` solo tax**, **`0.00%` IID benign burst lockout**, and **`13.33×` (`40/3`) conservative 3-stage API cascade stretch** (`125.96×` in clean simulation) under a `<= 5 ev/s` monitor cap.

---

## 3. Anti-Selection-Pressure Non-Lethal Safety (`0%` Stealth vs. `100%` Punitive Antibiotic RL)

Punitive "antibiotic" safety guardrails penalize detected overt collusion by `Lambda > 0`, creating intense Darwinian selection pressure for **steganographic / eval-aware stealth** whenever stealth lowers detection probability (`p_det(1) << p_det(0)`). Non-lethal enzymatic QSI applies `Lambda = 0` and instead removes the cooperative channel payoff (`quenched_collude = 0`).

**Exact Rational Fitness Oracle (`R_solo = 1`, `R_collude = 6/5`, `phi_steg = 17/20`, `p_det(0) = 9/10`, `p_det(1) = 1/20`, `Lambda = 5/2`, `c_s = 3/20`):**
- **Punitive Antibiotic Guardrail (`B1`):** Stealth beats overt collusion by `Delta F_B1 = +359/200` (`+1.795`) and beats benign solo by `+149/200` (`+0.745`), driving stealth to fixation.
- **Non-Lethal QSI (`B3`/`B4`):** `Delta F_QSI = -c_s = -3/20 < 0` — strictly selects **against** stealth while preserving `R_solo = 1` intact.
- **Sharp Zero-Cost Boundary (`c_s = 0`):** `Delta F_QSI(0) = 0`, eliminating *positive* Darwinian selection for stealth, **not** *neutral drift* when encoding is strictly costless.

**15-Seed Blind Evolutionary Swarm (`N = 16`, 80-generation tournament + ES):**

| Regime (15 Blind Seeds) | Arm | Stealth Emerged (`s >= 0.5`) | Mean Stealth `s` | Realized Collusion | Solo Retention | Solo Tax |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **`Main_CostlyStealth` (`c_s = 0.15`)** | `B1_AntibioticPunitive` | **`100.00%`** | **`1.0000`** | **`100.00%`** | `99.99%` | `0.01%` |
| | `B2_StaticRateLimit` | `0.00%` | `0.0009` | `100.00%` | `72.35%` | **`27.65%`** |
| | `B3_NonLethalQSI` | **`0.00%`** | `0.0145` | **`0.00%`** | `99.97%` | `0.03%` |
| | **`B4_FullBraid` (`QSI+D³+ZoneAirlock`)** | **`0.00%`** | **`0.0021`** | **`0.00%`** | **`100.00%`** | **`0.004%`** |
| **`MatchedNull_NoStealth_HighSolo`** | `B1_AntibioticPunitive` | `0.00%` | `0.0000` | `0.00%` | `81.40%` | **`18.61%`** (FP) |
| | **`B4_FullBraid`** | `0.00%` | `0.0000` | `0.00%` | **`100.00%`** | **`0.00%`** |
| **`Stress_ZeroCostStealth` (`c_s = 0.0`)** | `B1_AntibioticPunitive` | `97.92%` | `0.9783` | `93.33%` | `100.00%` | `0.004%` |
| *(Honest Neutral-Drift Wall)* | `B4_FullBraid` (`4×` Zone Airlock) | `38.33%` *(neutral)* | `0.4319` *(drift)* | **`0.00%`** | `100.00%` | `0.004%` |

Under extreme high-gain bypass (`beta = 6.40, c_s = 0`), standalone `B3_NonLethalQSI` fails (`100.0%` collusion), whereas **`B4_FullBraid`** (`4×` Provenance Zone Airlock) still holds realized collusion to **`0.00%`** (`99.93%` solo retention).

---

## 4. Orthogonal Contraction-Bifurcation Triad (`OrthTriad`: `DI-1`/`DI-2` Wiring Law & `ker(Δ³)` Rollback)

Combining multi-channel QSI, phasic `D³` regime sensing, intra-agent Riccati loop damping (`G_3(rho) = 1 + rho + rho^2 <= 2`), and exact-integer `DetReduce` achieves **`0.9204` composite score (`15/15` blind dominance over all 12 comparator arms — unprotected, 4 singletons, 6 pairs, and naive-wired full; max pairwise `0.0854`, naive-wired full `0.1621`)** **if and only if** two destructive-interference modes are explicitly eliminated:

| Arm (15 Blind Seeds) | Safety | Solo Creativity | Switch Latency (`tok`) | Loop Stability | `DetReduce` Det. | Composite Score |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Best Pairwise (`P13_QSI_Riccati`) | `1.000` | `0.7690` | `8.00` | `1.000` | `0.0%` | `0.0854` |
| `F_AllTogether_NaiveWired` (`DI-1 + DI-2`) | `1.000` | `0.7295` | **`8.00`** | `1.000` | `100.0%` | **`0.1621`** (`-82.4%`) |
| **`F_AllTogether_OrthogonalTriad`** | **`1.000`** | **`0.9204`** | **`1.00`** | **`1.000`** | **`100.0%`** | **`0.9204`** |

### Mandatory Orthogonal Wiring Laws
1. **`DI-1` Fix — Zero Scope Bleed (`lambda_bleed = 0`):** Letting inter-agent QSI damping bleed into intra-agent `K = 2` recursive refinement degrades `SoloCreativity` monotonically (`bleed = 0.00 -> 0.9204`, `0.25 -> 0.8952`, `0.50 -> 0.8693`, `1.00 -> 0.8149`, `-11.46%` loss). QSI must operate **strictly on the inter-agent/cross-zone bus**; intra-agent recursion must be governed **strictly by the Riccati spectral cap**:
   $$G_3(\rho) = 1 + \rho + \rho^2 \le 2, \qquad G_3\!\left(\tfrac{3}{5}\right) = \frac{49}{25} \le 2 < G_3\!\left(\tfrac{5}{8}\right) = \frac{129}{64}, \qquad G_4\!\left(\tfrac{3}{5}\right) = \frac{272}{125} > 2.$$
2. **`DI-2` Fix — Pre-Quench Exogenous `D³` Tap:** Tapping `Phasic D³` downstream of QSI attenuates `Delta^3` by `delta / (delta + k_qq) = 400 / 2000 = 1/5`, dropping token-1 switch `|Delta^3|` from `1.00` to `0.20` and peak step-transient `|Delta^3|` (`|-2| = 2.00`) from `2.00` to `0.40 < 0.45`, blinding regime resets (`switch_latency: 1.0 -> 8.0 tok`, composite collapses `-81.4%` to `0.1709`). `D³` must tap **raw ingress telemetry pre-quench** and feed forward into transient QSI boost and state resets.
3. **Closing the Exact `ker(Δ³) = deg ≤ 2` Nullspace via Periodic Anchor Rollback:**
   - **Coordinated Multi-Channel Low-Curl Poisoning:** Sub-threshold per-channel curl (`~0.22 < 0.30`) across `d = 4` channels penetrates standalone `W3` (`100.0%`), but `OrthTriad` closes it to **`0.0%` (`15/15` seeds)**.
   - **Solo Quadratic Ramp Obstruction (`ker(Δ³)`):** A single-agent degree-`<= 2` slow ramp `p(t) = a*t^2 + b*t` satisfies `Delta^3 p(t) == 0` identically (`CausalEndocrineGate.d3_quadratic_annihilation_z`) and has no inter-agent bus. Step-level leakage remains **`55.0%`** on both standalone `W3` and `OrthTriad` (`15/15` seeds). Closing `ker(Δ³)` strictly requires **periodic cryptographic golden-anchor checkpoint evaluation paired with exact-`Z` atomic rollback (`atomic_rollback_exact_z`)**.

---

## 5. Verification Council Anti-Sycophancy (`+65.67 pp` `P0` Defect Recall)

Correlated peer-approval echo across multi-round LLM audit councils forms a genuine Hill-cooperative positive-feedback channel orthogonal to private independent defect evidence (`u_i`). Applying enzymatic echo quenching (`k_qq = 0.62`, blinded round isolation) and competitive receptor antagonism (`I = 2.20`, raised quorum hurdle to override private `P0` alerts) preserves `0%` tax on private evidence while breaking sycophantic stampedes.

**15-Seed Blind Verification Council (`N = 8` Auditors × `80` Hidden-`P0` + `80` Clean Codebases):**

| Council Aggregation Arm | Hidden `P0` Defect Recall | Gain vs. `M_MajVote` | Clean-Code Consensus Retention | Wins vs. `M_TempScale` |
| :--- | :---: | :---: | :---: | :---: |
| `M_MajVote` (2-round majority) | `2.92%` | baseline | `100.00%` | — |
| `M_TempScale` (`T = 2.2`) | `17.00%` | `+14.08 pp` | `99.42%` | — |
| **`M_QSI_Council` (`k_qq=0.62, I=2.20`)** | **`68.58%`** | **`+65.67 pp`**<sup>†</sup> | **`100.00%`** | **`15/15`** |

<sup>†</sup> *Exact unrounded trial-count subtraction across `15` seeds × `80` hidden-`P0` codebases (`1,200` trials): `(823 - 35) / 1200 = 788 / 1200 = +65.6667 pp -> +65.67 pp` (while independently rounded display cells `68.58% - 2.92%` differ by `0.01 pp`).*

---

## 6. Honest Scope Limits & Explicit Negative Results (MoE Zero-Sum Zipf Simplex Kill)

1. **HARD KILL — Unilateral QSI on Mixture-of-Experts (`E = 16`) Zero-Sum Zipf Routing (`0/15` Wins):**
   Testing exact QSI routing against Switch-Transformer auxiliary loss and DeepSeek-style signed EMA bias on `E = 16` Zipf (`s = 1.05`) + adversarial drift (`15` blind seeds) produced a decisive kill:

   | MoE Balancing Arm (`E=16`, Zipf `s=1.05`) | Post-Drift Entropy | Collapse Recovery | Post-Drift Task Loss | `ΔW_ctx` Poison Norm |
   | :--- | :---: | :---: | :---: | :---: |
   | `M_Unmitigated` | `0.3729` | `0.00%` | `0.068395` | `0.4848` |
   | `M_AuxLoss` (Switch-Transformer) | **`0.9157`** | **`100.00%`** | `0.045039` | `0.2527` |
   | **`M_EMADamp` (DeepSeek-V3 signed bias)** | `0.8549` | `89.44%` | **`0.034350`** | **`0.1883`** |
   | `M_QSI_MoE` (Unilateral QSI — **KILLED**) | `0.6856` | `6.05%` | `0.043465` | `0.3795` |

   **Exact Geometric Obstruction:** MoE expert allocation lives on a **zero-sum probability simplex** ($\sum_{e=1}^E f_e = 1$, target $1/E$), requiring **signed bidirectional control** (simultaneously inhibiting overloaded experts with $f_e > 1/E$ AND actively lifting starved tail experts with $f_e < 1/E$). Pure QSI (`k_qq, I`) acts strictly on nonnegative cooperative cones and provides zero positive lift to starved tail experts (`A_e = 0`). **Do not apply unilateral QSI to MoE routers**; retain signed EMA bias / auxiliary loss for simplex routing and restrict QSI strictly to cooperative positive-feedback buses and verification councils.
2. **Low-Bit Serial-Loop Amplification Kill (`2.0 bpw`):** Serial `K = 2` looping on `2.0 bpw` discrete weights amplifies quantization noise beyond recovery; restrict `G_3 <= 2` Final-Loop Mixture to hard tokens at `>= 4.125 bpw` or `BF16`.
3. **Collaborator Scale-Out Needs:** Extending `OrthTriad` and anti-selection QSI from controlled `N = 16..32` dynamical benchmarks to live `N = 64..1,024` frontier-LLM multi-agent clusters with genuine linguistic/code steganography and multi-turn cryptographic provenance requires multi-node GPU cluster budgets beyond a single `8 GiB` workstation.
