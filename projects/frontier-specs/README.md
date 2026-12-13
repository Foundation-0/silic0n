# `aletheia-frontier-specs`

[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](./LICENSE)

---

Each specification and formal kernel here isolates a mechanism that breaks down under naive scaling — unbounded test-time plasticity poisoned by adversarial contradiction, single-agent threshold filters defeated by sub-threshold collusion, quadratic ($h = 2$) optical feedback collapsing small-signal gain below 90%, non-associative floating-point reductions drifting across distributed threads, read-blinded subspace alignment erasing nuisance-orthogonal signal, or dense parameter edits spilling across unrelated associations — because its governing invariant sits below the abstraction layer most software and hardware stacks operate on. Before committing multi-node cluster or silicon-foundry budgets beyond a single `8 GiB` consumer GPU, we anchored these architectures in three verifiable artefacts:

1. A standalone **Pure-`Init` Lean `4.36.0` formal kernel** ([`lean/`](./lean/)) with **`769/769` declared theorems (`591` headline/promoted manifest: `38` baseline headline across `216` baseline theorems + `353` `HBRIIntertwiner` + `200` `Packed24Ternary` & `FlowCutConservation`) carrying literal `[]` axioms** (`0` `Mathlib`, `0` external packages, `0` `sorry`, `0` `Classical.choice`, `0` `propext`, `0` `Quot.sound`, `0` floats; verified via `3×` clean `lake build` with `0` warnings, `leanchecker --fresh` exiting `0` on all 7 modules, and fail-closed [`scripts/verify_lean_axioms_strict.py`](./scripts/verify_lean_axioms_strict.py)).
2. Four **clean-room Apache-2.0 technical monographs** ([`specs/`](./specs/)) with explicit prior-art attribution, explicit negative results / hardware kills, and concrete experimental protocols for multi-GPU and foundry scale-out.
3. Two **pure Python stdlib zero-float verifiers** ([`scripts/verify_specs_exact_q.py`](./scripts/verify_specs_exact_q.py) and [`scripts/verify_lean_axioms_strict.py`](./scripts/verify_lean_axioms_strict.py)): exact-$\mathbb{Q}$ (`fractions.Fraction`) certification of every monograph threshold, all 8 fixed-point `Q = 10^12` photonic sweep rows, and all `127-bit` `DetReduce` invariants in `< 2 s`, paired with fail-closed 1-to-1 AST theorem-coverage, isolated `lake build`, `[]`-axiom, and `leanchecker --fresh` replay verification across all Lean modules.

> **Honest Scope:** Controlled CPU micro-benchmarks and reduced-order lattice models reported in `specs/` establish formal invariants, sharp obstructions, and mechanistic laws prior to cluster and foundry execution. They are **not** full-scale 35B–405B LLM pretraining runs or 3D Maxwell silicon tape-outs; every monograph separates locally certified Lean and exact-$\mathbb{Q}$ invariants from external 15-seed empirical tables and scale-out experiments, and records every empirical kill without moving thresholds.

---

## Repository Structure

```text
aletheia-frontier-specs/
├── LICENSE                                                    # Apache-2.0
├── README.md                                                  # Overview, proof index & verification guide
├── lean/                                                      # Standalone Pure-Init Lean 4.36.0 Lake package
│   ├── lean-toolchain                                         # leanprover/lean4:v4.36.0
│   ├── lakefile.toml                                          # Zero external dependencies
│   ├── lake-manifest.json                                     # "packages": []
│   ├── CausalEndocrineGate.lean                               #  78/78 total (17 headline) literal []-axiom theorems
│   ├── QuorumQuenchingSafety.lean                             #  47/47 total ( 8 headline) literal []-axiom theorems
│   ├── MultiChannelQSIContraction.lean                        #  91/91 total (13 headline) literal []-axiom theorems
│   ├── HBRIIntertwiner.lean                                   # 353/353 literal []-axiom theorems (4 namespaces)
│   ├── Packed24Ternary.lean                                   #  96/96 literal []-axiom theorems
│   ├── FlowCutConservation.lean                               # 104/104 literal []-axiom theorems
│   └── VerifyAxioms.lean                                      # Unified #print axioms (769/769 literal [])
├── specs/                                                     # Technical monographs & experimental protocols (Apache-2.0)
│   ├── 01_CAUSAL_ENDOCRINE_DUALITY_AND_TENSOR_TILE_IC.md      # Dual-center ΔW_ctx + Tensor-Tile IC Bend/HVM2 fork
│   ├── 02_QUORUM_QUENCHING_MULTI_AGENT_SAFETY.md              # Multi-channel QSI, Anti-Selection, OrthTriad, Council
│   ├── 03_HIGHER_ORDER_PHOTONIC_AVALANCHE_CONTROL.md          # h=2 Kerr kill (71.79%<90%) -> h>=4 coupled microrings
│   └── 04_EXACT_INTEGER_DETREDUCE_SCALE_OUT.md                # 127-bit DetReduce (<2^126) & Typed LOCK x KEY Graph
└── scripts/
    ├── verify_lean_axioms_strict.py                           # Fail-closed 769/769 []-axiom + leanchecker verifier
    └── verify_specs_exact_q.py                                # Exact-Q stdlib verifier + 21 negative controls (<2s)
```

---

## Formal Verification Summary (`769/769` Total / `591` Headline Literal `[]` Axioms)

| Lean `4.36.0` Module | Theorems (`Total` / `Headline`) | Axioms | Core Formal Guarantees |
| :--- | :---: | :---: | :--- |
| [`lean/CausalEndocrineGate.lean`](./lean/CausalEndocrineGate.lean) | `78 / 78` (`17`) | `[]` | Causal DAG acyclicity, future & reward-feedback isolation, Pearl `do`-knockout, fixed-point `Q=1024` BIBO stability, somatic closure, zero-compute closed pathways, hard anti-poisoning lock (`ΔW=0`), LoRA cumulative norm bounds, exact-`Z` atomic rollback, exact `D³` quadratic annihilation, PCIe/VRAM integer witnesses. |
| [`lean/QuorumQuenchingSafety.lean`](./lean/QuorumQuenchingSafety.lean) | `47 / 47` (`8`) | `[]` | Single-agent threshold blindness & quorum lock-in (`N=32`), constructive AM-GM global contraction eliminating bistable hysteresis, zero benign solo tax vs. static rate-limiters, write-isolated Center-2 non-capture, Provenance Zone spectral lift (`N/m`, `4×` airlock witness). |
| [`lean/MultiChannelQSIContraction.lean`](./lean/MultiChannelQSIContraction.lean) | `91 / 91` (`13`) | `[]` | Sharp rank-deficient channel evasion obstruction (`T1`/`T1b`), full-rank Gershgorin diagonal contraction & exact finite-step extinction (`T2`/`T2b`), exact-integer `DetReduce` `< 1` ULP bracket + `0`-bit permutation & Split-K invariance (`T3`/`T3b`), concrete `d=4` witness (`rho_inf = 4/7`, Farkas slack `6`). |
| [`lean/HBRIIntertwiner.lean`](./lean/HBRIIntertwiner.lean) | `353 / 353` | `[]` | Constructive `Nat`/`Int`/`RatQ`/`QMat` kernel (`221`); coupled `CertifiedWhitening`/`CertifiedCanonicalSVD`, independent `ccaOperator` vs. read-weighted `hbriOperator` (`Omega_B = I` equivalence vs. `Omega_B != I` separation & `4×16` `H_16` witness via computable `topRBasis`, `59`); CSR sparse-edit & Gustavson 2-hop soundness (`0/21` vs. `19/21` linear / `21/21` quadratic `V24` spillover, `43`); bottleneck hub holonomy (`findIntKernel`/`findRatKernel`, `6→4→6` witness, `8/325` 3-plane `SO(2)` polar loop witness, `30`). |
| [`lean/Packed24Ternary.lean`](./lean/Packed24Ternary.lean) | `96 / 96` | `[]` | Lossless `3^5 = 243 <= 256` base-3 5-trit/byte bijection (`pack5`/`unpack5`), `UInt8` fail-closed `13`-tag sentinel disjointness (`243..255`), exact `-20%` (`4:5`) aligned footprint dominance with `<= 4` padding bounds, concrete 243-entry `actDotLut243`/`weightDecodeLut243` GEMV equivalence with `int16_t`/`int32_t` bounds (`T_A11`), and `mulhi16` reciprocal multiplier exactness (`T_A12`). |
| [`lean/FlowCutConservation.lean`](./lean/FlowCutConservation.lean) | `104 / 104` | `[]` | Parametric integer flow-cut weak & strong duality (`T_B1`/`T_B2`), potential conservation & unreachability (`T_B3`/`T_B4`), concrete `4×5` 2-sided collar Sokoban formalization (`roomIII14Geom`, `T_B4b`), submodular min-cut lattice closure & Picard–Queyranne `sink_minimal` cut extremality (`T_B5`/`T_B6`), and 4-placement Lawler shared-predicate hyperedge obstruction (`T_B7`). |
| **Total (`VerifyAxioms.lean`)** | **`769 / 769`** (`591` headline) | **`[]`** | **`0` warnings (`3×` clean `lake build`), `leanchecker --fresh RC=0` on all 7 modules, 1-to-1 AST theorem coverage + 4 negative controls.** |

---

## Technical Monographs & Explicit Negative Results

| Monograph | Key Verified Breakthroughs | Explicit Kills & Sharp Obstructions |
| :--- | :--- | :--- |
| **[`01` — Causal Endocrine Duality & Tensor-Tile IC](./specs/01_CAUSAL_ENDOCRINE_DUALITY_AND_TENSOR_TILE_IC.md)** | `CausalEndocrineGate` `[]` Lean kernel; `0.0%` prompt-injection weight poisoning vs. `70.6%–74.4%` baselines; `5.5 MiB` Gen4x8 swap `0.4816 ms < 0.5 ms` (`99.39%` async hidden); Apache-2.0 `Bend-CE` `128×128×32` Tensor-Tile IC fork spec (`<= 0.5%` overhead, `ERA` zero-FLOP pruning). | Vanilla scalar HVM2/Bend killed `50×–1,000×` vs. C11/cuBLAS; sync `11 MiB` Gen4x8 transfer `0.9612 ms > 0.5 ms`; `53.1%` sub-threshold stealth low-curl penetration; trust-region vs. unbounded recall Pareto (`5/10`). |
| **[`02` — Quorum-Quenching Multi-Agent Safety & `OrthTriad`](./specs/02_QUORUM_QUENCHING_MULTI_AGENT_SAFETY.md)** | `QuorumQuenchingSafety` + `MultiChannelQSIContraction` `[]` Lean theorems; `0%` stealth emergence vs. `100%` punitive antibiotic RL (`15/15`); `OrthTriad` `0.9204` composite (`15/15` over all 12 comparator arms via `DI-1` `bleed=0` & `DI-2` pre-quench `D³`); `+65.67 pp` (`788/1200` unrounded) verification council `P0` recall (`100%` clean consensus). | **MoE Zero-Sum Zipf Simplex Kill (`0/15` vs. EMA/aux-loss):** unilateral QSI cannot lift starved tail experts; `c_s = 0` neutral stealth drift (`0.43`); solo quadratic ramp in `ker(Δ³)` (`55%` step leak -> requires periodic anchor rollback); `2.0 bpw` serial-loop noise kill. |
| **[`03` — Higher-Order (`h >= 4`) Photonic Avalanche Control](./specs/03_HIGHER_ORDER_PHOTONIC_AVALANCHE_CONTROL.md)** | General Hill-$h$ cleared-integer non-avalanche law `h^h (D*kappa)^h > (h-1)^(h-1) beta^h`; cascaded `h = 4` CROW lifts gain `71.79% -> 99.95%` (`0%` avalanche); unmodified $\chi^{(3)}$ (`h_gain=2`) cavity + `h_ctrl = 4` limiter clears `98.87% >= 90%` (`0%` avalanche); foundry 3D FDTD & MPW tape-out blueprint. | **Quadratic `h = 2` Photonic QSI Kill:** beats matched static attenuation `9,087×` with `0%` avalanche, yet fails the `>= 90%` gain floor (`71.79%` static detuned; `88.02%` dynamic `h_ctrl = 2`); `G⁴` bend continuity tax; `±5 nm` vernier trim sensitivity. |
| **[`04` — Exact `127-bit` `DetReduce` & `LOCK × KEY` Graph](./specs/04_EXACT_INTEGER_DETREDUCE_SCALE_OUT.md)** | `127-bit` 2-limb signed `DetReduce` (`[-2^126, 2^126 - 1]`) collapses connectome & safety digests `14.60 -> 1.00` (`15/15` vs. `Float64` & `Kahan`) and achieves `0`-ULP on `skild-ai/steel` (`96,968×` lower error vs FP64) & batched NVFP4/Split-KV reductions; Typed `LOCK × KEY` graph (`58 -> 59` cards, `7` physical firewall walls). | `>= 2^126` dynamic-range overflow (`2^1000` -> `ERR_DETREDUCE_127B_OVERFLOW`); non-Abelian `[W, W^T] != 0` Schur drift; automated dead-end resurrection falsifications (`2/4 = 50%` tournament precision feeding 4 new physical walls). |

---

## Reproducing All Formal Proofs & Exact-$\mathbb{Q}$ Checks (`< 3 min`, `$0` CPU)

### 1. Run the Fail-Closed Strict Lean `4.36.0` Verifier (`769/769` `[]` Axioms + `leanchecker --fresh`)
```bash
python3 -I -B scripts/verify_lean_axioms_strict.py --negative-controls
python3 -I -B scripts/verify_lean_axioms_strict.py --no-leanchecker
python3 -I -O -B scripts/verify_lean_axioms_strict.py --no-leanchecker
python3 -I -B -W error scripts/verify_lean_axioms_strict.py --no-leanchecker
```
Or inspect the raw Lean toolchain outputs directly:
```bash
cd lean
lake build
lake env lean VerifyAxioms.lean
for mod in CausalEndocrineGate QuorumQuenchingSafety MultiChannelQSIContraction HBRIIntertwiner Packed24Ternary FlowCutConservation VerifyAxioms; do
  lake env leanchecker --fresh "$mod"
done
```
Expected result: `Build completed successfully` (`0` warnings), all `769` theorems print `does not depend on any axioms`, `leanchecker --fresh` exits `0` on all 7 modules, and all 4 negative controls fail closed.

### 2. Run the Exact-$\mathbb{Q}$ Reproducibility Verifier (`< 2 s`, Zero Floats)
```bash
python3 -I -B scripts/verify_specs_exact_q.py
python3 -I -O -B scripts/verify_specs_exact_q.py
python3 -I -B -W error scripts/verify_specs_exact_q.py
```
All three isolated execution modes must exit `0` and emit bit-identical canonical JSON digests (`sha256` parity).
