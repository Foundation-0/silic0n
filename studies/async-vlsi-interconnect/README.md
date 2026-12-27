# Asynchronous vs synchronous VLSI interconnect: exact energy and delay theorems

This study compares self-timed (delay-insensitive) wire codes against synchronous line codes for on-chip interconnect. Every claim is proved by exact integer, rational or symbolic computation. No floats appear in any theorem.

The short answer: asynchronous codes do not dominate synchronous ones in general. With a free clock, every delay-insensitive code is strictly beaten. They can win only when the synchronous side must pay for its own timing wire (a strobe), and then the winner depends on the wire count, the coupling and the kind of synchronous code.

## What is here

- `verify_async_vlsi_interconnect.py` checks the theorems and simulates the codec gates. It prints 89 exact results, 13 SymPy results and 11 negative controls. Run it with `python3 -I -B verify_async_vlsi_interconnect.py` (needs SymPy).

- `verify_codec_faults.py` attacks the codec gates: every set of wire flips after completion (16,776,960 cases), timed pulses on the running link, and 1348 changed-gate copies that the tests must reject. Plain Python, about 30 seconds on 8 cores. Its output is `codec_faults.out`.

- `yosys_check.py` rebuilds the netlist from the RTL, checks it byte for byte and proves eight decoder properties for all states and inputs. It needs Yosys (0.72 was used). Its output is `yosys_check.out`.

- `ASYNC_VLSI_INTERCONNECT_THEOREMS.md` states every theorem with proof tags that match the verifier output.

- `FINDINGS.md` summarises the fifteen key results and the limits of the study.

- `async_codec_ref.sv` is a synthesizable SystemVerilog codec for a 4-bit 8-wire delay-insensitive code called S2x8.

- `async_codec_netlist.json` is the Yosys gate-level netlist (encoder 77 cells, decoder 177 cells), bound to the RTL by SHA-256. The Python simulator runs those gates through all 6144 byte-and-arrival-order pairs at three delay corners with zero errors.

- `r4_normal.out`, `r4_optimized.out`, `r4_warnings.out` are the verifier stdout under three Python modes. All three hash to the same SHA-256.

- `SHA256SUMS` covers every file in this directory.

## Key results

1. A free clock always beats delay-insensitive codes. Swapping the heaviest codeword for silence gives the same wires and rate at strictly lower energy (theorem O1).

2. Energy equals the sum of Miller delay factors across switching wires (P3). State-independent codes cost alpha(1+2L) where L is the coupling ratio.

3. Delay-insensitive codes are exactly antichains, which is exactly the condition for detecting all unidirectional errors (D1). Eight bits need at least 11 wires.

4. When the synchronous side pays one strobe wire, sharing that strobe across byte lanes does not settle the matter by itself. An 8-bit delay-insensitive code copied once per lane does lose its lead when two lanes share a strobe (X10).

   A delay-insensitive word as wide as the strobe's own word can still win when lambda > 0 and D <= 1+2*lambda: at 16 bits, 1-of-16 x4 needs 4 toggles against 4.33, and 6-of-27 needs 6 against 6.37 (S5, S6). These wins are over strobed codes that use the same word list in every bus state. At lambda = 0 the 6-of-27 win does not hold; 5-of-27 wins instead.

5. The Pareto frontier for 8-bit words contains no delay-insensitive code when the clock is free or when the async side also pays its acknowledge wire.

   When only the strobe is charged, strobed codes that pick their words from the current bus state remove `4-of-11` for L = 1, 2, 4, 5 and `sparse-14` for the same L. At L = 0 a plain strobed 13-wire code also beats `sparse-14`. `1-of-16 x2` beats every possible one-strobe code on the same tracks for L = 0 to 4; L = 5 is open (F7 to F9).

6. Single-event transients before completion can make a full m-of-n code emit a wrong but legal token with probability m/(m+1). A constant-weight code with distance 4 has zero exposure. Distance 4 alone is not enough: {0111, 1000} has exposure 1/5 (E4a).

7. After completion, the S2x8 decoder refuses the word if any wire changes before the consumer takes it. It drops `valid_o`, raises `illegal_o` and holds `data_o`.

## Limits

The tables rank a finite candidate list, not all possible codes. No literature search was done, so no novelty is claimed.

Two flips that arrive together with a word can form another legal word, and no decoder can see that. A pulse that hits the accept latch at the same moment as `ready_i` can lose a word via metastability or a clean consumer-rejection race (width-40 pulse, seed 1013, byte 0xe2, wire 3, t0=979: 9/19,968 runs), but never delivered a wrong one in our runs.

Only the link wires are delay-insensitive; module internals still need timing constraints. No transistor-level or extracted-RC simulation was performed.
