# Asynchronous vs synchronous VLSI interconnect: exact energy and delay theorems

This study compares self-timed (delay-insensitive) wire codes against synchronous line codes for on-chip interconnect. Every claim is proved by exact integer, rational or symbolic computation. No floats appear in any theorem.

The short answer: asynchronous codes do not dominate synchronous ones in general. They win only when the synchronous side must pay for its own timing wire and words are short. With a free clock, every delay-insensitive code is strictly beaten.

## What is here

- `verify_async_vlsi_interconnect.py` runs all checks. It prints 73 exact results, 13 SymPy results and 9 negative controls. Run it with `python3 -I -B verify_async_vlsi_interconnect.py` (needs SymPy).
- `ASYNC_VLSI_INTERCONNECT_THEOREMS.md` states every theorem with proof tags that match the verifier output.
- `FINDINGS.md` summarises the fourteen key results and the limits of the study.
- `async_codec_ref.sv` is a synthesizable SystemVerilog codec for a 4-bit 8-wire delay-insensitive code called S2x8.
- `async_codec_netlist.json` is the Yosys gate-level netlist bound to the RTL by SHA-256. The Python simulator runs those gates through all 6144 byte-and-arrival-order pairs at three delay corners with zero errors.
- `r4_normal.out`, `r4_optimized.out`, `r4_warnings.out` are the verifier stdout under three Python modes. All three hash to the same SHA-256.
- `SHA256SUMS` covers every file in this directory.

## Key results

1. A free clock always beats delay-insensitive codes. Swapping the heaviest codeword for silence gives the same wires and rate at strictly lower energy (theorem O1).
2. Energy equals the sum of Miller delay factors across switching wires (P3). State-independent codes cost alpha(1+2L) where L is the coupling ratio.
3. Delay-insensitive codes are exactly antichains, which is exactly the condition for detecting all unidirectional errors (D1). Eight bits need at least 11 wires.
4. When the synchronous side pays one strobe wire, delay-insensitive codes win for short words and lose once a strobe is shared across two or more byte lanes.
5. The Pareto frontier for 8-bit words contains no delay-insensitive code when the clock is free or when the async side also pays its acknowledge wire.
6. Single-event transients before completion can make a full m-of-n code emit a wrong but legal token with probability m/(m+1). Distance-4 codes have zero exposure.

## Limits

The tables rank a finite candidate list, not all possible codes. No literature search was done, so no novelty is claimed. Only the link wires are delay-insensitive; module internals still need timing constraints. No transistor-level or extracted-RC simulation was performed.
