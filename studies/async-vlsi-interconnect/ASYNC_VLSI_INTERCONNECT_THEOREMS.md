# Asynchronous wire codes vs synchronous line codes: exact theorems

Every number here is printed by `verify_async_vlsi_interconnect.py` (tags in brackets, e.g. [O1]). Arithmetic is integer, `Fraction` or SymPy.

## 0. Answer

**Do self-timed codes strictly dominate synchronous codes? No, not in general.** The result depends on who pays for timing.

| accounting | what is charged | result |
|---|---|---|
| A | clock is free | Every DI code is strictly dominated. **Theorem** [O1] |
| B | sync pays one strobe wire, one toggle per word | DI wins for short words (b <= 8 in the cases below), and loses once a strobe is shared by about 2 byte lanes [S1, X8-X10, F2, F4] |
| C | as B, but DI also pays its ack while sync needs no back-pressure | DI loses again. **Corollary of O1** [F3] |

What only the DI codes provide is correct operation under arbitrary wire skew. Section 5 gives the exact price of that.

**Scope.** "DI code" means a 2-phase code with a state-independent alphabet, or a 4-phase (return-to-zero) code. The Pareto tables rank a finite candidate list, not all possible codes. No literature search was done, so no novelty is claimed. Sperner, Verhoeff (DI = antichain), Berger, Borden, Bus-Invert and the Fibonacci CACs are classical results.

## 1. Model

There are n wires between two grounded shields. C is tridiagonal with C_ii = 1+2λ, C_i,i±1 = -λ, in units of C_g. A transition is d in {-1,0,1}^n. Energy is (1/2)V² dᵀCd.
W counts signal wires, internal shields and one boundary shield. T is the number of time slots per word.

**P1 (what dᵀCd measures).** For u -> v, supply energy is vᵀCd and stored energy changes by (vᵀCv - uᵀCu)/2. The difference is (1/2)dᵀCd, so it is exactly the heat dissipated. [SymPy, n=2..5; the algebra is the same for any symmetric C]

**P2.** charpoly(C) satisfies p_n = (x-1-2λ)p_(n-1) - λ²p_(n-2). This is a Chebyshev recurrence with eigenvalues 1+2λ(1-cos(kπ/(n+1))) > 0.

**P3 (energy = sum of delays).** Let D_i = 1+λ·sum_{j~i}|d_i-d_j| be the Miller factor of switching wire i. Then dᵀCd = sum_{i switching} D_i.
*Proof.* dᵀCd = sum_i d_i(Cd)_i. For d_i = ±1, d_i(d_i-d_j) = |d_i-d_j|, so d_i(Cd)_i = D_i. QED. Energy and crosstalk delay therefore come from the same matrix. [all 3279 vectors, n<=7]

**P4 (skew changes energy).** If wires switch one at a time, energy exceeds the simultaneous value by 2λ·sum d_i d_(i+1). It is skew-independent for every sign pattern iff no two adjacent wires switch together.

**T1 (trace theorem).** If transition masks are independent of a uniform bus state, then E = sum_i α_i C_ii, where α_i is the activity of wire i.
*Proof.* Signs of different switching wires are independent and fair, so E[d_i d_j] = 0. The uniform state is stationary because v -> v⊕m is a random walk on a group. QED.
Every such code costs α(1+2λ). Consequently 2-phase 1-of-N costs (1+2λ)/log2 N per bit and NRZ costs (1+2λ)/2. **1-of-4 ties NRZ exactly at every λ, dual-rail/LEDR costs twice NRZ, and only N > 4 wins.** [T2]

## 2. Obstruction: a free clock always beats DI

**O1 (swap theorem).** Let S be a DI alphabet with |S| >= 2. Replace its heaviest word by the empty transition. The result is a synchronous alphabet with the same wires and rate, strictly lower energy, and no larger worst-case Miller factor.
*Proof.* S is an antichain with at least 2 words, so ∅ is not in S and the heaviest word has positive energy. ∅ costs 0, and the maximum of D over the remaining words cannot grow. For 4-phase codes each word starts from the spacer, so the same argument holds. QED. [all 151 DI codes with |S|>=2 on 4 wires]
*Why DI cannot copy this:* silence is not a detectable event. The clock is what makes "nothing happened" a message.

- [O1a] 2 bits: synchronous {000,001,010,100} uses 3 wires and α=3/4. DI 1-of-4 uses 4 wires and α=1. Same Miller class.
- **Corollary C.** One strobe toggle and one ack toggle cost the same. If DI must pay an ack and sync needs no back-pressure, O1 applies unchanged.
- [O2] One wire carries no DI code. Manchester, 8B10B, 64B66B, pulse and run-length streams all rely on a time reference.
- **Occupancy limit.** A second token sent before the ack can be mis-decoded, for 240 of 256 S2x8 token pairs [N4]. A DI link therefore carries at most one token per round trip per pipeline stage. A wave-pipelined synchronous link has no such limit, so sync wins throughput on long unpipelined wires.

## 3. Delay-insensitivity and Sperner's limit

**D1.** These are equivalent: (i) no arrival order causes premature completion; (ii) S is an antichain; (iii) all unidirectional errors are detected.
*Proof.* The partial sets seen on the way to t are exactly the subsets of t, reached under some order. A premature completion is a word s ⊂ t. A unidirectional error turns t into a subset or superset. All three fail exactly when s ⊂ t in S. QED. [all 256 codes on 3 wires, with real arrival orders]

**D2-D3.** |S| <= C(n, floor(n/2)), certified by explicit symmetric chain covers for n<=8. Minimum wires: 1b:2, 2b:4, 3b:5, 4b:6, 8b:11, 16b:19, 32b:35. Eight bits miss 10 wires by four words (252 < 256). Berger codes are DI but not minimal (7 wires vs 6 for 4 bits). Borden's t=1 code is not DI [D5].

## 4. When timing is charged: where DI wins

**S1.** The optimum DI code (over all antichains, using the Clements/Daykin-Godfrey-Hilton profile criterion, checked by brute force at n=4) was compared with the optimum one-strobe code on equal wires, for b <= 5 and n <= 10. The 35 grid points split as **30 DI wins, 1 loss at (b,n)=(4,6) (47/16 vs 41/16), and 4 DI-infeasible points at n=b+1, b>=2.** We first conjectured no losses; the computation refuted that.
Example: LEDR/dual-rail (α=1) strictly dominates NRZ+strobe (α=3/2) on the same 2 wires.

**S3 (amortisation).** K digits of 1-of-4 cost α=K. The 3-wire LWC with one strobe costs 3K/4+1. DI wins iff K<4, ties at exactly 8 bits, and loses beyond. LWC uses fewer wires for K>=2.

**X3-X6 (crosstalk).** A state-independent alphabet has D <= 1+2λ iff no word contains two adjacent wires. The largest DI alphabet of this kind has max_m C(n-m+1,m) words (Dilworth matching, n<=14).
Since sum_m C(n-m+1,m) = F(n+2) has at most ceil(n/2)+1 terms, its rate tends to log2 φ. **That is the same exponent as the synchronous FTF code, so DI costs only O(log n) wires here.** Four bits need 8 wires (7 give 15 words, one short). Eight bits need 14.

**X8, X8b (S2x8, 4 bits, 8 wires, D<=1+2λ).** S2x8 has energy 2+4λ. The best state-independent strobed code has 5/2(1+2λ). For *any* state-dependent code on 6 wires with an isolated strobe, the lower bounds are:

| λ | 0 | 1 | 2 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| S2x8 | 2 | 6 | 10 | 18 | 22 | 26 |
| bound for strobed sync | 5/2 | 53/8 | 21/2 | 73/4 | 177/8 | 26 (no longer proves a win) |

Not covered: a strobe with no shield, whose neighbours deliberately co-switch with it. S2x8 is also not energy-optimal, because a mixed-weight DI code on the same 8 wires has α=31/16 [X8a].

**X9, F4 (sparse-14, 8 bits, 14 wires, D=1+2λ).** An explicit 256-word antichain has α = 941/256. At W=15 it strictly dominates, for every λ>=0, the strobed versions of sparse LWC-12 (505/128), FTF-12 and edge-safe FPF-12. The FTF/FPF comparisons use the first 256 codewords in numeric order; another selection could do better.
**X10.** The win over sparse LWC disappears when one strobe serves 2 or more such lanes, since 377/128 + 1/2 < 941/256.

**X11.** In 4-phase signalling every phase is monotone, so D <= 1+2λ for any code and layout with no shields. The price is two phases per word and about twice the energy.

## 5. Exact Pareto data, 8-bit word (accounting A)

E/bit is in units of (1/2)C_g V². For accounting B, add T(1+2λ)/8 to E/bit and 1-2 tracks to W for every "free" row. For C, add the same to DI rows. "cdr" codes recover their clock and are not DI. "Flip det." is the chance that one extra or missing transition gives a non-word, for a receiver that knows the previous bus state.

| code | timing | W | T | alpha | D | E/bit, λ=0 | λ=1 | λ=2 | λ=4 | λ=5 | flip det. |
|---|---|---|---|---|---|---|---|---|---|---|---|
| NRZ-8 | free | 9 | 1 | 4 | 1+4λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 0 |
| NRZ-8 shielded | free | 16 | 1 | 4 | 1+2λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 0 |
| Bus-Invert 8+1 | free | 10 | 1 | 837/256 | 1+4λ | 837/2048 | 2511/2048 | 4185/2048 | 7533/2048 | 9207/2048 | 35/128 |
| Bus-Invert 2x(4+1) | free | 11 | 1 | 25/8 | 1+4λ | 25/64 | 75/64 | 125/64 | 225/64 | 275/64 | 3/8 |
| LWC-10 (lightest 256) | free | 11 | 1 | 195/64 | 1+4λ | 195/512 | 585/512 | 975/512 | 1755/512 | 2145/512 | 25/64 |
| LWC 2x(0-or-1-of-15) shielded | free | 32 | 1 | 15/8 | 1+2λ | 15/64 | 45/64 | 75/64 | 135/64 | 165/64 | 7/8 |
| LWC 4x(2b/3w) | free | 13 | 1 | 3 | 1+3λ | 3/8 | 9/8 | 15/8 | 27/8 | 33/8 | 1/2 |
| sparse LWC-12 | free | 13 | 1 | 377/128 | 1+2λ | 377/1024 | 1131/1024 | 1885/1024 | 3393/1024 | 4147/1024 | 391/768 |
| CAC FPF-11 | free | 12 | 1 | 179149/32768 | 1+3λ | 179149/262144 | 409091/262144 | 639033/262144 | 1098917/262144 | 1328859/262144 | 811/1408 |
| CAC FPF-12 edge-safe | free | 13 | 1 | 23703/4096 | 1+2λ | 23703/32768 | 205669/131072 | 158263/65536 | 4205/1024 | 649097/131072 | 171/256 |
| CAC FTF-12 | free | 13 | 1 | 75831/16384 | 1+2λ | 75831/131072 | 174701/131072 | 273571/131072 | 471311/131072 | 570181/131072 | 181/384 |
| serial NRZ/NRZI | free | 2 | 8 | 4 | 1+2λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 0 |
| serial Manchester | cdr | 2 | 16 | 12 | 1+2λ | 3/2 | 9/2 | 15/2 | 27/2 | 33/2 | n/a |
| serial 4B5B+NRZI | cdr | 2 | 10 | 49/8 | 1+2λ | 49/64 | 147/64 | 245/64 | 441/64 | 539/64 | n/a |
| serial 8B10B | cdr | 2 | 10 | 25049/4096 | 1+2λ | 25049/32768 | 75147/32768 | 125245/32768 | 225441/32768 | 275539/32768 | 827/1280 |
| serial 64B66B | cdr | 2 | 33/4 | 67/16 | 1+2λ | 67/128 | 201/128 | 335/128 | 603/128 | 737/128 | n/a |
| phase-order 6 wires | order | 7 | 6 | 6 | 1+2λ | 3/4 | 9/4 | 15/4 | 27/4 | 33/4 | n/a |
| LEDR serial | DI | 3 | 8 | 8 | 1+2λ | 1 | 3 | 5 | 9 | 11 | 1 |
| LEDR x8 | DI | 17 | 1 | 8 | 1+3λ | 1 | 3 | 5 | 9 | 11 | 1 |
| 2ph 1-of-4 x4 | DI | 17 | 1 | 4 | 1+3λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 1 |
| 2ph 1-of-4 x4 shielded | DI | 20 | 1 | 4 | 1+2λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 1 |
| 2ph 1-of-16 x2 shielded | DI | 34 | 1 | 2 | 1+2λ | 1/4 | 3/4 | 5/4 | 9/4 | 11/4 | 1 |
| 2ph 2-of-7 x2 | DI | 15 | 1 | 4 | 1+4λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 1 |
| 2ph 4-of-11 | DI | 12 | 1 | 4 | 1+4λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 1 |
| 2ph S2x8 x2 shielded (RTL) | DI | 18 | 1 | 4 | 1+2λ | 1/2 | 3/2 | 5/2 | 9/2 | 11/2 | 1 |
| 2ph sparse-14 | DI | 15 | 1 | 941/256 | 1+2λ | 941/2048 | 2823/2048 | 4705/2048 | 8469/2048 | 10351/2048 | 1 |
| 4ph 1-of-4 x4 | DI | 17 | 2 | 8 | 1+2λ | 1 | 93/32 | 77/16 | 69/8 | 337/32 | 1 |

**Frontier on (E/bit, D, bits/track/slot), identical membership of DI codes at λ = 0, 1, 2, 4, 5:**
- A: no DI code [F1].
- B: `2ph 1-of-16 x2`, `sparse-14`, `4-of-11` [F2], alongside NRZ-8, Bus-Invert (coupling-aware for λ>=1) and, for λ>=1, FPF-11.
- C: no DI code [F3].

FPF-11 is 1+3λ here, not the textbook 1+2λ, because our edge wires face a grounded shield. FPF-12 edge-safe restores 1+2λ.

**Serial codes [L1-L4], transitions per bit:** NRZ/NRZI 1/2, 64B66B 67/128, 4B5B+NRZI 49/64, 8B10B 25049/32768, Manchester 3/2. LEDR is 1. The 8B10B value uses the full data table with stationary running disparity.

**Pulse, run-length and phase codes [B1-B5].** Pulse-count codes cost (M+1)/log2 M transitions per bit, always worse than NRZ. Run-length codes beat NRZ energy iff M>4 but always need more than one slot per bit. Phase-order carries more bits per wire than NRZ iff n>=4, but uses less energy per bit only iff n>=9. It is not DI, since skew turns every symbol into another valid one. RLL (1,3) and (2,7) Perron roots lie in (2931/2000, 916/625) and (14313/10000, 7157/5000).

## 6. Single-event transients

- **After completion**, a constant-weight code detects every single flip (rate 1). Plain NRZ detects none. 8B10B data words detect 827/1280.
- Double flips escape an m-of-n code at rate m(n-m)/C(n,2): 1/2 for 1-of-4, 10/21 for 2-of-7.
- **Before completion DI codes are vulnerable.** A latched false 0->1 at a uniformly random stage makes a full m-of-n code emit a *wrong but legal* token with probability m/(m+1): 1/2 for 1-of-4, 2/3 for 2-of-7, 3/4 for 3-of-6. S2x8: 25/72.
- **Fix [E4].** One upset completes a wrong word only if |s∩t| = m-1, i.e. at distance 2. A constant-weight code with distance >= 4 has exposure 0. The four-word 3-of-6 code does this at a cost of 6 wires for 2 bits.

So "asynchronous means SET-tolerant" is false in general. DI gives AUED protection only.

## 7. Clock-tree crossover

An H-tree for 4^k sinks on a D x D die has wire length (3D/2)(2^k-1) [K1]. Let l_c be the bus's share of clock capacitance and l_x the DI control overhead, both as equivalent wire length, u the utilisation, and α_d, α_s the activities per word. The clock swings twice per cycle. Then [K2]

  **L\* = (2 l_c/u - l_x) / ((1+2λ)(α_d - α_s))**, with async better for L < L\* when α_d > α_s.

For the RTL codec with its ack, α_d = 5. The table gives L\* as a multiple of (2 l_c/u - l_x):

| λ | 0 | 1 | 2 | 4 | 5 |
|---|---|---|---|---|---|
| vs NRZ-8 | 1 | 1/3 | 1/5 | 1/9 | 1/11 |
| vs Bus-Invert 8+1 | 256/443 | 256/1329 | 256/2215 | 256/3987 | 256/4873 |
| vs coupling-aware BI | 256/443 | 8192/44459 | 16384/151441 | 8192/138397 | 8192/169737 |

**Async wins on short or idle links; sync wins on long, busy ones.** Coupling shrinks the async region by 1/(1+2λ). Good clock gating means u -> 1. If then 2l_c <= l_x, async never wins. On wire energy alone, beating NRZ-8 needs data activity above 5/8 per bit [K4]. l_c and l_x are process-specific and were not measured here.

## 8. RTL (`async_codec_ref.sv`)

**Code.** d[3:2] picks one of wires 0-3 and d[1:0] picks one of wires 4-7. The only adjacent pair, {3,4} (d=C), is remapped to {0,2}. Put one shield between lanes. Two lanes take 18 tracks vs 20 for shielded 1-of-4 with equal α, D, DI and detection [F5].
**Why not sparse-14?** It is better on wires and energy [F6], but its 256 mixed-weight words need a large decoder. S2x8 needs one extra AND and two C-elements per lane. S2x8 x2 is therefore *not* on the wire-only frontier. It is the implementable choice, and it is wire-minimal for 4 bits at D<=1+2λ.

**Architecture.** Encoder: 4-phase request in, toggle flops out, stalls until the ack phase matches. Decoder: XOR against `prev`, OR per half, C-element per lane, C-element tree across lanes, then valid/ready. `prev` updates only after the consumer is ready, and the ack toggles only after completion has returned to zero.

**Verification.**
- slang: 0 diagnostics. Yosys `synth` succeeds for LANES = 1, 2, 4. Its only warnings are the intended C-element and latch loops.
- `async_codec_netlist.json` is the Yosys gate netlist (`techmap`, no ABC), bound to the RTL by SHA-256 [R1]. The Python event simulator runs those gates.
- Encoder: all 256 bytes [R2]. Decoder: all 256 patterns of a lane [R3].
- End to end: 3 gate-delay corners x all 6144 (byte, arrival order) pairs, 0 errors [R5]; near-zero ack delay also passes [R6].
- Negative controls: a missing wire stalls and never lies [N1]; NRZ-4+strobe under skew fails at rate 49/80 [N2]; OR-gate completion fires early 32/32 [N3].

**Synthesis guidance.**
1. Map `c_element` to a library or hard-macro cell and mark it don't-touch. A C-element inferred as a transparent latch **loses its state** [N5b].
2. Only the link wires are delay-insensitive. Inside each module we assume gates settle faster than a handshake: data-to-`valid_o` decode, mask-to-`fire` setup, and `prev` closing before the next token. Constrain these three paths.
3. Exclude the C-element and `prev` loops from static timing, and disable restructuring across them. The ABC-optimised netlist was not simulated, nor was any transistor-level or extracted-RC model.
4. `illegal_o` may pulse while wires settle. Sample it with `valid_o`.

## 9. Recursive "Why?" peel

1. *Why can't DI dominate?* A free-clock code can always add a zero-energy word (O1).
2. *Why can't DI use that word?* The receiver must tell "complete" from "not yet", and ∅ is a subset of every word (D1).
3. *Why does that cost rate?* Usable words form an antichain, so at most C(n, n/2) of 2^n, a loss of about (1/2)log2(πn/2) bits (Sperner).
4. *Why does DI ever win?* A synchronous receiver needs the same "now" information from a wire that toggles every word. For short words that toggle costs more than Sperner's loss (S1).
5. *Why does it stop winning?* One strobe is shared across lanes, but each DI lane pays its own antichain loss (S3, X10).
6. *Why does crosstalk not change the exponent?* D<=1+2λ and the antichain condition act on the same independent-set family. Its largest level is a 1/O(n) fraction of F(n+2) (X5).
7. *Why is energy tied to delay?* Both are d_i(Cd)_i, i.e. charge moved through the same capacitance matrix (P3).
8. **Bedrock.** Charge conservation gives P1-P4. Sperner's theorem gives the DI price. Shannon counting gives the rest: timing is information, and it must be paid for in clock, strobe or redundancy.
