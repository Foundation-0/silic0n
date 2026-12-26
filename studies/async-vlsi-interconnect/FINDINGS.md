# Findings: asynchronous vs synchronous wire codes (exact; E in units of C_g V^2/2, L = C_c/C_g)
**Answer: no general dominance.** Async (DI) codes win only when sync must pay for its own strobe and words are short.
1. **Obstruction (theorem O1).** With a free clock, every DI code (2-phase state-independent, or 4-phase) is strictly beaten: swap its heaviest word for "no transition". Same wires and rate, less energy, D no worse. Also true if DI pays an ack and sync needs none.
2. **Energy = sum of Miller delays** of the switching wires (P3). State-independent codes cost alpha(1+2L) (T1): 2-phase 1-of-4 ties NRZ at every L, LEDR costs 2x, 1-of-N wins only for N>4.
3. **DI <=> antichain <=> detects all unidirectional errors** (D1). 8 bits need >= 11 wires (C(10,5)=252). No 1-wire DI code exists.
4. **Strobe charged, best vs best** (b<=5, n<=10): 30 DI wins, 1 loss at (b,n)=(4,6) (47/16 vs 41/16), 4 infeasible. This refuted our first guess of zero losses.
5. **Amortisation kills the win:** 1-of-4 ties the 3-wire LWC at exactly 8 bits per strobe and loses beyond. Sparse-14 loses once a strobe serves 2 byte lanes.
6. **Crosstalk-free DI (D<=1+2L):** max_m C(n-m+1,m) words, rate -> log2(phi), same exponent as sync Fibonacci CAC. 4 bits need 8 wires, 8 bits need 14.
7. **S2x8** (4b, 8 wires): energy 2+4L = 2,6,10,18,22 vs lower bounds 5/2, 53/8, 21/2, 73/4, 177/8 for any 6-wire code with an isolated strobe at L=0,1,2,4,5. The bound stops proving a win at L=6.
8. **Sparse-14** (8b): alpha 941/256 strictly beats strobed sparse LWC-12 (505/128) and the tested FTF-12 / FPF-12 codebooks at equal tracks, for all L>=0.
9. **Pareto frontier, 8b candidates, every L:** free clock: no DI code. Strobe charged: 1-of-16 x2, sparse-14, 4-of-11. Ack also charged: no DI code.
10. **Serial transitions/bit:** NRZ/NRZI 1/2, 64B66B 67/128, 4B5B+NRZI 49/64, 8B10B 25049/32768, Manchester 3/2.
11. **SET:** single flips after completion are always detected. Before completion a full m-of-n code emits a false token w.p. m/(m+1); S2x8 25/72; distance-4 codes 0.
12. **Clock tree:** L* = (2 l_c/u - l_x)/((1+2L)(alpha_d - alpha_s)). Async wins on short or idle links, sync on long, busy ones. l_c and l_x were not measured.
13. **RTL:** the synthesized gates pass 3 delay corners x 6144 (byte, arrival order) pairs with 0 errors.
14. **Negative controls (9):** strobed NRZ-4 under skew fails 49/80; OR completion fires early 32/32; a second unacked token is mis-decodable in 240/256 pairs; a latch-inferred C-element loses state; Borden and phase-order codes are not DI.

**Limits.** The tables rank a candidate list, not all codes. S2x8 is wire-minimal for 4b but not energy-optimal (31/16 exists), and S2x8 x2 is off the wire-only frontier; it was chosen for simple logic. Only link wires are DI; module internals need timing constraints. No ABC-mapped, SPICE or extracted-RC check. No literature search, so no novelty claim.
**Run:** `python3 -I -B verify_async_vlsi_interconnect.py` (requires SymPy). 73 EXACT, 13 SYMPY, 9 NEGCTL pass; about 10 s.
**R4 stdout SHA-256 (all 3 modes):** `4cf1d00818bc95e64e7cecdf3dcf635c341b446c98c8c1a7c2c24d4fae320d7a`
**Files:** `verify_async_vlsi_interconnect.py`, `async_codec_ref.sv`, `async_codec_netlist.json` (extra: Yosys gates, hash-bound to the RTL), `ASYNC_VLSI_INTERCONNECT_THEOREMS.md`, `FINDINGS.md`, `r4_{normal,optimized,warnings}.out`, `SHA256SUMS`
