# Reproducing the tile audit

The two tiles accept pairs of vectors with four or eight unsigned byte lanes. Each accepted pair adds the sum of the products to a 20-bit accumulator modulo 1,048,576. A zero tile has no lane with two nonzero operands.

## Running the checks

Use Python 3.14, g++ with C++17 and Yosys 0.72. The recorded mapping used yowasp-yosys 0.72.0.0.post1310, revision fef57373c. Supply the executable through ASYNCTILE_YOSYS if it is outside PATH. From this directory run the following commands.

```sh
python3 -I -B verify_asynctile.py
python3 -I -B verify_asynctile.py --unpinned
sh verify.sh
sha256sum -c SHA256SUMS
```

The shell script rebuilds in a temporary directory and compares the netlists, reports and script output across isolated Python, optimised Python and warnings as errors. All three runs disable bytecode. ASYNCTILE_JOBS sets the job limit up to four. The scripts disable CUDA.

The independent checker imports only the standard library. It rebuilds all ten mappings from RTL and checks the raw Yosys pins by output net, including reset polarity and the two acknowledgements. It exercises all 65,536 input pairs on each multiplier and replays the critical transitions.

It reconstructs the timing inequalities, checks proof coverage and trial diagnostics, regenerates the streams and counts switching independently. It validates the reported SAT and event summaries. The shell script reruns the actual solvers and simulator. Unpinned mode skips the file seal. Both modes check the circuit and numeric evidence.

## Mapping and state

The default K is four. The files ending in _k8 use the same top with K set to eight. Compile the four RTL files together. Yosys maps each multiplier, sum and detector before flattening. These shared blocks keep the arithmetic basis consistent across designs.

The gate basis contains AND, NAND, OR, NOR, XOR, XNOR, NOT, MUX and BUF. Each latch, flip-flop, integrated clock gate and two-input Muller join counts as one cell. These are cell counts, with no transistor area weighting. The join changes to the common request value when its inputs agree and otherwise holds.

Only the published tops at K = 4 and K = 8 are covered. Keep requests and inputs low through reset until all lines settle. Release reset at rest and allow recovery before sending. The sender holds each operand from its request through its own acknowledgement. There is at most one outstanding request per channel. Each channel toggles once per token.

A tag source must supply the exact joint lane mask and its OR by the later request, then hold both through the reply. Dead bytes may retain earlier values. Tags do not validate themselves. Raw detection includes the case where the two vectors have disjoint nonzero lanes.

In the idle state each select latch sees its own stored value through an XOR. Flag transitions can change select enables while the data inputs remain at that fixed point. Once the delayed join arrives, one latch toggles. The inactive select XOR may pulse behind a closed latch.

A live choice creates a pulse from the direct and delayed transition. Each active lane opens once. The falling edge captures the masked sum. The return line waits for accumulator feedback to drain. The zero choice returns through its own line without opening the datapath. Both acknowledgement outputs share a driver.

## Timing contract

Each receiving pin has a fixed transport delay including the gate and its incoming route. Every arc lies in [9s/10, 11s/10] with common scale s in [1/2, 3]. The storage model changes Q at the delayed decision and reserves up to 11s/10 each for setup and hold. Equal bounds pass. The model assumes ideal atomic gate decisions and full pulses.

The table counts actual buffer cells. NZ covers the detector, N creates the live pulse, H waits after its delayed transition, and HZ protects the bypass. Times run from the later request to the common acknowledgement in unit arcs.

| K | Inputs | NZ | N | H | HZ | Live | Zero |
|---|---|---|---|---|---|---|---|
| 4 | Raw | 8 | 62 | 55 | 2 | 129 | 14 |
| 4 | Tagged | 1 | 62 | 55 | 2 | 122 | 7 |
| 8 | Raw | 10 | 72 | 64 | 2 | 150 | 16 |
| 8 | Tagged | 1 | 72 | 64 | 2 | 141 | 7 |

For every path pair the earliest permitted event on the longer path must meet the latest required event on the shorter one. In FORMAL.json this is 9 times late_arcs at least 11 times early_arcs. SAT tests the endpoint scales and the first integer outside each inequality. The common positive factor cancels for all intermediate scales.

From the live toggle, mask and operand outputs launch at unit times 2 and 3. Maximum operand paths to the adder outputs add 47 or 55 gates. Setup also needs a data pin and one aperture. The shortest capture paths have N + 2 arcs. Thus 9 times 64 exceeds 11 times 52 and 9 times 74 exceeds 11 times 60.

Feedback takes at most 42 or 50 combinational gates. Add the falling XOR, clock pin and returning data pin. H + 1 covers all three plus that path before the sender can move. The first possible feedback change also clears skew between accumulator clock pins. The detector, both opposing selects, lane flags and pulse closure have separate guards.

A shorter line may still pass a particular simulation. The path inequalities are sufficient over independent bounded delays. With equal unit arcs, the exact sensitised limits come from a separate time expansion of each candidate sum bit. SAT proves all later candidates settled and supplies a reachable dense pair for bit 19. A prefix of legal tiles sets its accumulator from reset.

One arc equals 1,000 simulator ticks. At unit timing, N = 49 or 57 meets setup exactly on that pair. Taking away one tick fails setup. Taking away 1,001 ticks samples one tick before arrival and gives the wrong sum. These are unit-delay boundaries. Slowing an arbitrary route without tracking it can invalidate the protocol even with a long pulse.

The synchronous models launch inputs eight nominal arcs after the source clock. The 80-arc schedule covers input, clock gate, sum, feedback and hold paths. A buffer between the root register and the accumulator gate delays the next enable. Removing it fails with a 1,100-tick leaf clock pin and 1,000-tick data pins.

For equal throughput the source can issue one token every 200s time units with inputs ready at launch for NRZ and at 8s for CMOS. Even the longest live interval is at most 165s. One synchronous cycle per slot suffices. Clocked retirement trails by a cycle. The comparison excludes stalls, leakage and extra replicas needed to reach faster issue rates.

## Evidence and fault scope

Yosys SAT proves each distinct multiplier in 16 slices, each mapped reduction on arbitrary products and accumulator, detector logic, masked updates and the clocked pipeline step. The full unsigned result follows by composition. Partial, zero, wrap and load cases have witnesses. The tagged proof assumes correct metadata.

The control induction permits arbitrary subsets of excited gates to fire. Timing guards require settled selection, a quiescent sender boundary, full opening before the delay expires and closure before the return completes. SAT checks request ordering, one live pulse, mutual exclusion, zero suppression, persistent excitation and an enabled move while waiting.

Progress requires finite delays and cooperative senders. The induction includes every buffer. Finite witness searches collapse interior series buffers and insert no extra logic. They cover reset, a skipped then live pair and failures with each of the first three guards removed. The physical timing bounds discharge the ordering assumptions separately.

The event simulator groups simultaneous combinational arrivals. It watches both request phases, selections, lane edges, clock captures, latch data, outstanding feedback, accumulator value and setup and hold. It counts zero activity from send, including senders with no turnaround. A simulator limit or missing row fails the campaign.

Each async variant runs 72 streams of 100 tokens at six scales with random, endpoint, setup and hold assignments. STRESS.json also reports independent drift, 400 single slow pin experiments per size and delay setting, guard reductions, timed negative controls and glitch traces.

The single-cell suite tries both stuck values plus every other binary gate, unary inversion, mux alternatives, join substitutions and storage faults as applicable. It observes sum inputs on live tokens, decision flags or timed monitors. Correlated inputs can hide a local difference. The 1,552 remaining cases use all local pin tuples and do not establish output observability.

The verifier separately tests the mapped cell comparison against fresh Yosys output, including synchronous flops and clock gates. It also corrupts controller pins, splits the acknowledgements, removes delay protection and weakens timing rows. Structural and timed counts overlap. No total adds them together.

The design uses bounded bundled data. It has no delay-insensitive fork guards. Reset in flight, faulty tags, analog pulse rejection, metastability, routed timing corners and physical power require separate validation.
