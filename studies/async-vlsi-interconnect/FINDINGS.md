# Findings: asynchronous vs synchronous wire codes (exact; E in units of C_g V^2/2, L = C_c/C_g)

**Answer: no general dominance.** Async (DI) codes can win only when sync must pay for its own strobe, and then it depends on wires, coupling and the sync code.

1. **Obstruction (theorem O1).** With a free clock, every DI code (2-phase state-independent, or 4-phase) is strictly beaten: swap its heaviest word for "no transition". Same wires and rate, less energy, D no worse. Also true if DI pays an ack and sync needs none.

2. **Energy = sum of Miller delays** of the switching wires (P3). State-independent codes cost alpha(1+2L) (T1): 2-phase 1-of-4 ties NRZ at every L, LEDR costs 2x, 1-of-N wins only for N>4.

3. **DI <=> antichain <=> detects all unidirectional errors** (D1). 8 bits need >= 11 wires (C(10,5)=252). No 1-wire DI code exists.

4. **Strobe charged, against sync codes with one word list for all bus states** (b<=5, n<=10): 30 DI wins, 1 loss at (b,n)=(4,6) (47/16 vs 41/16), 4 infeasible. This refuted our first guess of zero losses.

5. **A shared strobe beats copied DI lanes, not all DI codes:** 1-of-4 ties the 3-wire LWC at exactly 8 bits per strobe and loses beyond, and sparse-14 loses its lead over sparse LWC-12 when 2 byte lanes share a strobe. But at 16 bits with lambda > 0 and D <= 1+2*lambda, 1-of-16 x4 (4 vs 4.33) and 6-of-27 (6 vs 6.37) still win on equal tracks (S5), and wide DI words win at most wire counts from 8 to 64 bits (S6). At lambda = 0 the 6-of-27 win does not hold; 5-of-27 wins instead.

6. **Crosstalk-free DI (D<=1+2L):** max_m C(n-m+1,m) words, rate -> log2(phi), same exponent as sync Fibonacci CAC. 4 bits need 8 wires, 8 bits need 14.

7. **S2x8** (4b, 8 wires): energy 2+4L = 2,6,10,18,22 vs lower bounds 5/2, 53/8, 21/2, 73/4, 177/8 for any 6-wire code with an isolated strobe at L=0,1,2,4,5. The bound stops proving a win at L=6.

8. **Sparse-14** (8b): alpha 941/256 strictly beats strobed sparse LWC-12 (505/128) and the tested FTF-12 / FPF-12 codebooks at equal tracks, for all L>=0.

9. **Pareto frontier, 8b candidates, every L:** free clock: no DI code. Strobe charged: 1-of-16 x2, plus 4-of-11 at L=0 only. State-dependent strobed codes remove 4-of-11 at L=1,2,4,5, and sparse-14 loses at every L (F7). 1-of-16 x2 beats every one-strobe code on 34 tracks for L<=4; L=5 is open (F9). FPF-11 is gone too: sparse LWC-12 with an edge strobe strictly dominates it (F10). Ack also charged: no DI code.

10. **Serial transitions/bit:** NRZ/NRZI 1/2, 64B66B 67/128, 4B5B+NRZI 49/64, 8B10B 25049/32768, Manchester 3/2.

11. **SET:** single flips after completion are always detected. Before completion a full m-of-n code emits a false token w.p. m/(m+1); S2x8 25/72; constant-weight codes with distance 4 have 0. Distance 4 alone is not enough ({0111, 1000}: 1/5).

12. **Clock tree:** L* = (2 l_c/u - l_x)/((1+2L)(alpha_d - alpha_s)). Async wins on short or idle links, sync on long, busy ones. l_c and l_x were not measured.

13. **RTL:** the synthesized gates (77 + 177 cells) pass 3 delay corners x 6144 (byte, arrival order) pairs with 0 errors. After completion, all 16,776,960 (byte, flip set) cases give valid_o=0, illegal_o=1 and unchanged data. The first published decoder missed 32 of 128 single flips in one lane, 25 with wrong data.

14. **Tests that can fail:** all 254 one-gate swaps and 1094 other gate faults are caught, with none excused as equivalent. The first test set missed 19 of 223 swaps.

15. **Negative controls (11 + 2):** strobed NRZ-4 under skew fails 49/80; OR completion fires early 32/32 and reads 25/32 wrong; a second unacked token is mis-decodable in 240/256 pairs; a latch-inferred C-element loses state; Borden and phase-order codes are not DI.

**Limits.** The tables rank a candidate list, not all codes. 3-of-14 is a DI byte code missing from the list (F11). S2x8 is wire-minimal for 4b but not energy-optimal (31/16 exists), and S2x8 x2 is off the wire-only frontier; it was chosen for simple logic. Only link wires are DI; module internals need timing constraints. No ABC-mapped, SPICE or extracted-RC check. No literature search, so no novelty claim.

**Run:** `python3 -I -B verify_async_vlsi_interconnect.py` (requires SymPy). 89 EXACT, 13 SYMPY, 11 NEGCTL pass; about 10 s. `python3 -I -B verify_codec_faults.py`: 23 EXACT, 2 NEGCTL; about 30 s on 8 cores. `python3 -I -B yosys_check.py --yosys PATH` needs Yosys 0.72.

**R4 stdout SHA-256 (all 3 modes):** main verifier `49b4596d21181a4cd4d8c55da7a3b05b1f3adf9a314001a33ce93b97536b169a`, fault tests `7d89bc478e1249b0350d2eca1367b383e9dbfd572c57961850830b44c914ae73`

**Files:** `verify_async_vlsi_interconnect.py`, `async_codec_ref.sv`, `async_codec_netlist.json` (extra: Yosys gates, hash-bound to the RTL), `ASYNC_VLSI_INTERCONNECT_THEOREMS.md`, `FINDINGS.md`, `r4_{normal,optimized,warnings}.out`, `verify_codec_faults.py`, `codec_faults.out`, `yosys_check.py`, `yosys_check.out`, `README.md`, `SHA256SUMS`
