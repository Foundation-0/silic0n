# Interface, proofs and measurement model

## Contract

An unsigned word uses groups of four wires, least significant group first. Digit v selects wire v. Carry value b selects wire b of a two-wire group. Spacer is all zero. Two simultaneous highs in one group are illegal. A zero digit is a valid token. The three-valued internal carry of 3a uses one of three wires. The sender supplies legal complete tokens separated by spacers.

Begin at the settled spacer fixed point. In DATA, one wire per group rises, in any order. Hold the entire word until done rises. During reset only the selected rails fall, again in any order. Wait for done to fall before the next word. The starting condition includes C memory and internal nodes. Inverted library wires may be high at spacer.

All internal logical rails and outputs must be clear at reset completion.

DI means invariance under arbitrary finite nonnegative gate and wire delays for the specified primitives and protocol. Safety is independent of a finite upper bound. Liveness assumes eventual delivery and firing, with causal ordering even at zero delay. QDI permits designated isochronic forks. The original local version needs such a constraint.

The protected design uses atomic C and receiving-pin primitives. Its guarantee covers every intercell route. At a receiver the decision input and echo driver are the same physical point. In a library that implements the point by two separate wires this is a local isochronic assumption and the physical claim is QDI.

No theorem covers arbitrary skew inside that cell or a decomposed feedback loop.

The observation boundary is the published output node from which validity is taken. A downstream port with an extra arbitrary wire delay needs its own acknowledgment. The core cannot certify arrival at an unobserved remote load. Independent token streams, invalid inputs, power-up transients and faults are outside the proof.

## Gate and pin induction

The data network is a DAG after treating each Muller cell as a stateful primitive. Its next state is ab OR q(a OR b). A simultaneous subset of enabled gates may fire. A persistent enabled event can therefore also represent a pending positive delay. The receiver buffer may itself take arbitrary time. Only its internal connection to its own C input is indivisible.

The return path and every other input wire may lag independently.

Represent a signal by its XOR with the settled spacer value. For an encoded word X, let f be the settled deviation vector, F the feed-forward functions with a C acting as AND, and s the present deviations. Truth-table enumeration verifies monotonicity. In the protected graphs the ordinary gates reduce to OR or identity in these coordinates.

The simulator checks this independently. C inputs start low. Each legal DATA result is a fixed point f = F(X,f).

* On entry to DATA, x and s are zero. Allow x to grow within X. Maintain s <= F(x,s) componentwise. Each enabled rise persists until taken and stays inside f. An acyclic induction or the global bound query gives s <= f.

* On reset start with s = f and x = X. Inputs shrink. Maintain s <= f. An ordinary gate with an active cause remains active. A C that was high in f remains high while either pin is high. A C inactive in f stays inactive. Pending falls persist. Thus each gate can move at most once in either phase.

* For a delayed wire let x be the source and p the receiving pin. DATA preserves p <= x <= f and reset preserves x <= p <= f, using the source's final bit for f.

  The separate pin miter in `verify_receivers.py` proves initialization, induction with independent source, delivery and firing subsets, persistence, and the implication from completion of an essential reader to completion of both pin and source. This composes by inserting a buffer on each route, including receipt leads.

* A reader acknowledges an active input if its settled output is active, clearing that cause alone loses the settled result, and that input alone holds the output through reset. For C the memory provides the last condition. For OR the selected cause must be unique. SAT checks this for each routed active edge.

  A tapped input's local C may ignore it, but the echo has a mandatory reader. Every active signal except done has a successor and the graph is acyclic. Following any such path must terminate at done. Reading the implications backward proves that done high in DATA requires all inputs, internal nodes, pins and outputs settled.

  Done low during reset requires all of them at spacer. Inactive causes never moved. Eventual settling follows by induction over the graph.

The generator slices the step obligations into groups of at most 48 gates. Only the slice and nearby drivers are constrained, weakening the hypothesis. Codeword lemmas use smaller cones and an acyclic dependency check. Each local hypothesis has a separate satisfiability witness. The adders also have direct global indication queries.

The MAC uses the reader proof to avoid a monolithic state-space query. No SAT time bound, delay discretization or random sample enters this proof.

## Arithmetic

The settled gate miter compares every output rail and done to a fresh encoding of binary addition including carry or of (acc + a times b) modulo 65536. The adder proofs cover all 2^16 and 2^32 pairs. The MAC fixes a separately to each integer from 0 to 255, leaving all eight bits of b and all sixteen of acc symbolic. The 256 disjoint partitions cover 2^32 triples.

Each baseline uses the same partition on registered ar and also checks all register updates. The skip design holds ar and br on a zero input, delays the enable by one register and holds acc when disabled. This proves the next-state functions. It does not prove an unbounded accumulator ring protocol.

## Carry latency

Write D = N/2 radix-four digits. Digit zero creates a carry locally. For j > 0 set L[j] = 1 + L[j-1] when the two digits sum to three and 1 otherwise. L[0] = 1. Sums still wait for their incoming carry. The maximum L measures carry generation and propagation, excluding the final local sum and completion tree.

For independent uniform digits, four of sixteen pairs propagate. The exact histogram starts at (current, maximum) = (1,1) with count 16. At each step add 12 copies to (1, maximum) and four to (current+1, max(maximum, current+1)). This counts 16^D pairs. A union bound gives Pr(max L >= k+1) <= min(1, (D-1) 4^-k). Summing the tail gives O(log D).

Conversely divide the D-1 positions into independent blocks of k = floor(0.5 log4 D) positions. The probability that none propagates is at most exp(-floor((D-1)/k) 4^-k) for block length k >= 1, tending to zero. Thus the mean is Theta(log D). The worst case is D. Adder fanout is bounded, and the balanced receipt and validity trees add O(log D) under unit costs.

| Bits | Exact mean L, rounded | D / mean | Mean forward gates | Longest forward path | Path / mean |
|---:|---:|---:|---:|---:|---:|
| 8 | 1.703125 | 2.349 | 16.975 | 26 | 1.532 |
| 16 | 2.225952 | 3.594 | 20.737 | 47 | 2.267 |
| 32 | 2.714967 | 5.893 | 24.272 | 88 | 3.626 |
| 64 | 3.209003 | 9.972 | 27.814 | 169 | 6.076 |

Forward times use one unit per gate including receiver buffers, zero wire delay and simultaneous input launch. Bit-parallel wavefront evaluation checks every 8-bit pair. Other forward means use 2,048 seeded pairs each. Propagation vectors attain each structural depth. The small and sparse means and all exact histograms are in `summary.json`.

The fixed comparator for the carry ratio is a radix-four ripple chain provisioned for D stages. These ratios describe dependence or forward latency. A four-phase transaction also pays reset and handshake time. No throughput advantage over an optimized synchronous multiplier follows. Arbitrary finite delays have no common time bound.

## Event and switching model

The independent checker reads normalized gate JSON directly. Its chronological engine uses an inertial event queue, explicit per-pin transport and cancellation on withdrawn excitation. Clean phases reject withdrawals, reversals, pending events at done, incorrect rails, incomplete reset and missing completion.

Its faster DAG worklist propagates DATA and reset timestamps together along each active branch. It requires OR disjointness on the trace and waits for both arrivals at each active C. Every pin timestamp, even at an inactive reader, must be no later than the corresponding done. The queue cross-checks 32 trials per 1,000.

At the ring boundary the test peer waits for handshakes and varies its acknowledgment delay.

In the skew table each row holds count, summed forward and reverse times, then maximum forward and reverse times. Modes 1 through 4 respectively use uniform integer gate and branch delays from 1 to 5, uniform from 1 to 100, unit gates with simultaneous 1 or 100 branches, and both gates and branches at 1 or 100.

The deterministic delay tables are permuted separately for each phase. Directed bypass controls and terminal pulses are separate from legal traffic. Pulse detection is by an external oracle during the valid interval. It confers no hardware fault tolerance.

Each workload has 512 MACs from zero. Uniform draws independent bytes. Small uses the clipped absolute value of a rounded zero-mean Gaussian with standard deviation four. Each sparse operand is zero with probability 3/4 and otherwise uniform from 1 through 15. These are synthetic unsigned workloads. Both sides see identical sequences and the oracle checks every accumulation.

Count both output edges of every modeled gate, including spacer return, with equal weight. Logic includes plain gates plus C outputs or register Q changes. Primary driver changes are excluded. The synchronous model settles primary inputs, samples actual D and enable pins, changes Q simultaneously, then settles the combinational network with fixed seeded 1 to 5 delays.

Glitches accepted by the inertial model count. One final zero launch flushes the pipeline. Clock fanout charges two edges per flip-flop pin per cycle for 513 cycles. The source edge count is reported separately and is not added again. Actual buffers, wire capacitance and clock gating require physical implementation.

The protected core count includes all receipt hardware but excludes an external accumulator register and input encoders. The local core and the complete local ring are additional comparisons. Local measurements assume unit gates and zero branch delay. Protected core counts are invariant within the proved protocol.

The optional flat count sums changes between stable phase endpoints inside the cut C realization. It cannot predict internal glitches. No gate count here gives square micrometers. No ratio gives joules, SPICE results, post-layout timing or measured silicon power.
