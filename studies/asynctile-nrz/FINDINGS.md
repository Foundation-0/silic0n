# AsyncTile-NRZ audit

At 25% clock tree load, four and eight lane NRZ tiles beat matched gated CMOS at 50%, 75%, 85% and 90% whole-tile zeros.
Each tile adds unsigned 8 by 8 products into 20 bits with wrap. The comparison charges equal distribution cost per sink and one delivered tile per slot.

## Where the advantage ends

Let p be the independent probability of a zero tile among otherwise dense tiles. A bound n below means the exact tie lies strictly between n/2^40 and (n+1)/2^40.
At 25% load plain NRZ wins between the two ties. With tags on both sides it wins above the third column of bounds.

| Lanes | Plain lower | Plain upper | Tagged lower |
|---|---|---|---|
| 4 | 537916023395 | 1074235265407 | 516425649704 |
| 8 | 450193720330 | 1090621099061 | 445288090944 |

At 90% zeros plain NRZ costs 2619732770/2683319817 and 17438961674/18080552637 of gated CMOS respectively.
At 100% zeros the plain bypass costs 27 and 29 units. It needs tree load above 368/1237 and 700/2461 to win.
At zero tree load gated CMOS wins throughout. At 15% only eight lanes win on a dense live stream, within a limited range. At 50% plain wins throughout.

AsyncCore-ZeroSkip with its encoder never won against gated CMOS. With free tags against raw gated CMOS it needed about 99.83% zeros at 25% load or 99.64% at 50%.
Its single lane and 16-bit sum limit that comparison. ENERGY.md gives exact roots and structured traces. Dense traffic and 2:4 weights alone both lose at 25%.

## Hardware and evidence

Mapped cells in plain, tagged, baseline, gated and gated tagged order total 2021, 1951, 1751, 1892, 1829 for four lanes and 3912, 3776, 3485, 3762, 3635 for eight.
A longer return delay lets feedback settle before acknowledgement. A buffer keeps the new enable outside the accumulator clock gate's hold window.

Yosys answered 398 SAT queries. The suite has 125 proofs and 259 witnesses plus 6 unsatisfiable and 8 satisfiable critical path searches.
Unit arcs give depths 50 and 58, last attainable arrivals 49 and 57. One tick below setup violates timing. One tick before data arrives gives a wrong sum.
Across 28,800 timed tokens and 886,268,442 events there were zero faults and no datapath activity on 11,592 skipped tokens.

All 78,836 async substitutions were detected, including 1,552 by local truth table only. All 42 timed negative controls failed as expected.
Both verifier modes rejected 191,688 cell substitutions across all ten mappings, including the async set, plus 64 protocol and 60 timing changes.

The proof assumes atomic cells, valid flags, stable inputs and bounded pin delays. One pin at 100 times nominal caused 365/400 and 362/400 failures on tagged tiles.
Plain live latency is 129 or 150 arcs versus one synchronous issue every 80 arcs in the checked schedule. The model estimates switching. Silicon power and metastability remain unmeasured.
