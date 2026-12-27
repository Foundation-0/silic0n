# Verification and measurement methods

## Build and interface

Use Python 3.14, g++ 16 with C++17, and Yosys 0.72 (YoWASP fef57373c for the sealed run). The verifier checks ZEROSKIP_YOSYS, PATH, then a workspace tool link. To reproduce elsewhere install yowasp-yosys 0.72 in a virtual environment and put its bin directory on PATH. A different ABC or Yosys can change the mapping. Run from this directory.

```sh
export CUDA_VISIBLE_DEVICES=""
python3 -I -B yosys_verify_zeroskip.py > /tmp/mac-results.json
python3 -I -B stress.py > /tmp/mac-stress.json
cmp RESULTS.json /tmp/mac-results.json
cmp STRESS.json /tmp/mac-stress.json
sha256sum -c SHA256SUMS
```

The first command after the export regenerates all netlists. The main verifier caps the process affinity and concurrent jobs at four, with ZEROSKIP_JOBS available to reduce concurrency. Run sh verify.sh for all three modes. Any failed proof, absent witness, malformed result, simulator error, surviving injection or differing output stops verification.

For hardware elaboration read di_zeroskip_mac8.sv together with both netlists/*_rx.sv. The default synthesis view instantiates atomic c2 and di_rx cells. Bind them to appropriate characterized cells and preserve hierarchy and receipt routing. The behavioral view models the same activity. The private ZEROSKIP_MAP input uses black-box directives that the mapper must resolve. Its *_local.json projections are deliberately unsafe controls. Do not synthesize a free feedback loop from the behavioral C equation or collapse the tap buffers.

The core accepts one op rail. ZERO holds the accumulator and accepts no payload. NARROW enables two radix-4 digits per operand and the low four accumulator digits. A carry requests the next upper digit, recursively. WIDE enables all digits. The producer chooses ZERO first, then NARROW if both unsigned words fit four bits, else WIDE. Each transmitted digit is one of four and each carry is one of two, with all low for spacer. Decode an absent output digit as a hold. The store supplies the old word until completion and retains the resulting word across spacer.

Begin at a quiescent all-input spacer. Hold data through done rising and spacer through done falling. In narrow mode each upper response follows both edges of its own request. All requested responses and enabled gates eventually progress. Arbitrary power-up state, invalid senders, changing data during a phase, metastability and a permanently missing response are outside the proof. The encoder and core are separately checked endpoints. A composition must acknowledge both done signals and arrange the store protocol. A remote output load needs a receipt or a separately justified timing contract. The local done signal certifies the output nodes at the verified boundary only.

## Mapping and inventory

All tops use proc, flatten, opt, techmap, opt, ABC with AND, OR, XOR, NAND, NOR, XNOR and MUX enabled, then cleanup. Inverters and buffers are allowed. Validity boundaries remain intact through ABC. The protected pass adds buffers, ORs and C joins. Yosys reads the resulting structural RTL again. The checker compares the wrapper, port bits, cell kinds, connections and local echo pins, and also elaborates the synthesis view with check -assert.

| Top | AND | OR | NAND | NOR | NOT | XOR | XNOR | MUX | BUF | C | DFF | ICG | Total |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Core | 0 | 842 | 105 | 172 | 6 | 0 | 0 | 0 | 1776 | 1074 | 0 | 0 | 3975 |
| Encoder | 0 | 72 | 9 | 18 | 0 | 0 | 0 | 0 | 130 | 98 | 0 | 0 | 327 |
| Baseline | 86 | 18 | 164 | 0 | 0 | 112 | 25 | 1 | 0 | 0 | 32 | 0 | 438 |
| Clock-gated | 102 | 34 | 135 | 11 | 1 | 91 | 49 | 0 | 0 | 0 | 33 | 3 | 459 |
| Flagged | 97 | 34 | 133 | 3 | 1 | 91 | 49 | 0 | 0 | 0 | 33 | 3 | 444 |

Counts refer to normalized JSON nodes. The core packs 887 two-tap and two one-tap decisions into 889 receivers. The encoder has 65 two-tap receivers. Counting each C as its four Boolean cost primitives gives 7,197 core and 621 encoder nodes. The timing proof treats the decisions as atomic. DFF and ICG remain state macros. Counts measure complexity, with no physical area calibration.

## Fork and completion audit

The unprotected core has 1,681 cells. With A = 11, B = 5 and ACC = 21585, branch 66 sends net 704 into the OR driving 705. Both low multiplier digits select 1, so the two downstream consumers of the 3A signal need never fire. With delay 100 on this wire and one elsewhere, done changes at 51 and the last receiving pin at 105. The 131-cell encoder with A = 0 and B = 18 has the same defect on branch 118 with times 21 and 105. Branch IDs count input pins from zero in JSON cell order. The independent arrival calculation is in stress.py.

Each vulnerable C input receives a buffered local pin that also launches a return. Up to eight such pins share a chain. C joins wait for all chain ends, ORs merge mutually exclusive code rails and activity-specific C trees join receipts at the corresponding completion or request anchor. This removes the assumption that two separately routed branches arrive together. The shared pin inside a receiver is indivisible. Splitting that pin into two arbitrary-delay wires breaks the argument.

The mapper uses sampled activity to propose taps. Acceptance depends on the subsequent universal checks. The core has 2,051 internal fanout nodes and 6,168 cell pins, including 1,776 local pins and 4,392 independently delayed routes. The encoder has 165 fanout nodes and 524 pins, including 130 local pins and 394 routes. The audit rejects unexpected gate polarity, duplicate or undriven pins, missing receipts, nonlocal readers at endpoints, unmatched taps and cycles including the four request-to-response dependencies.

## SAT proof composition

The driver requires an UNSAT result for each violation and a SAT model for the corresponding non-vacuity query. Witnesses exercise the local hypothesis and a transition, live code or active signal as applicable. A witness for a grouped theorem need only activate one member. The independent branch campaign exercises every routed source. RESULTS.json records 995 proof and witness pairs.

1. For each non-C gate, tabulate its truth table in coordinates that indicate departure from spacer. Every transformed function is OR or identity. All C inputs start low. A C rises on both high, falls on both low and holds on disagreement.
2. The 90 set steps, 90 reset steps, 90 reset bases and two set bounds cover all gates in slices. Arbitrary subsets may fire or change inputs. Set transitions are supported by the present inputs and bounded by settled DATA. On reset no net can exceed that bound, and an active C cannot clear until both pins clear. A waiting excitation cannot disappear. Topological evaluation and eventual service give convergence.
3. Four additional SAT lemmas prove initialization, inductive preservation, persistence and acknowledgement with separate sender, receiving pin and reader state, arbitrary old-value deliveries and independently enabled decisions. A routed pin lies between source and reader progress in either phase. Each OR input must be the sole active input when it fires. An active C decision needs both pins. Unary gates use a zero second OR input. These universal lemmas apply at every audited route, including each receipt hop.
4. The 512 codeword proofs establish one-hot DATA under the indicated condition and spacer otherwise. The dependency graph must be acyclic. The low saved and ripple carries have a separately proved exclusion. The 184 acknowledgement blocks require each active routed branch to be essential to its reader in both phases. A local C pin can be ignored by the decision only because the same physical node has a checked outgoing receipt. Following these dependencies reaches done or a request. Each active request causes an accumulator response which itself must drain before done. There is no cyclic request dependency. Thus done cannot complete a phase with any active route outstanding. Subsets of legal one-hot settled codes exclude 11 throughout both phases.
5. The encoder miter checks all operand pairs. ZERO and NARROW compare the decoded store, every digit enable, final done and every request directly against ACC + A times B modulo 65536. The legal domain also allows a wider token than necessary. Two quench proofs pin 3,974 core gates to spacer on ZERO and at least 2,813 on NARROW. Only done moves inside the core on ZERO.
6. WIDE uses a compositional arithmetic miter over the actual mapped cut nets. It checks the low sum including carry, upper initialization, partial products, all digit codes, each carry-save column, final ripple, output concatenation, completion and absence of requests. Each column proves s + 4 co = x + y + ci, modulo four at the discarded top carry. Weight by 4^j and sum. The internal carries cancel and the low two digits pass through. With A = 16H + L and B digits b0 through b3, the product terms are L times the low nibble of B, 16H b0, 64H b1, 16A b2 and 64A b3. Sixteen disjoint SAT cases on the upper nibble of B prove their sum equals A times B. This covers all 2^32 unsigned input triples, including wrap, without a monolithic multiplier SAT query.
7. The core treats 0x80 and 0xff as 128 and 255. To interpret signed bytes, subtract 256 times (sign(A) times B + sign(B) times A) from the input accumulator modulo 65536. The term with both signs is a multiple of 65536. STRESS.json records 16 additional witnessed Yosys proofs of this product identity. The bias is external and its cost is excluded. There is no native signed mode.

## Event and fault experiments

events.cpp uses a time-ordered queue for source, wire, decision and requested-response events. A local pin changes with its receipt launch. Other wires independently take 1 to 100 integer ticks, gates 1 to 7, with fresh draws on both phases. Each nominal replay uses unit delays. The Python workload seed is 731 and the C++ timing seed is 50051. The simulator uses integer products and carry thresholds for its output oracle. It checks monotonicity, withdrawn excitations, code overlap, request legality, skipped activity, missing or early done, output codes and a fully drained reset. It drains the queue after observing done to expose late events.

Each protected top runs 12,000 randomized transactions, a unit replay, and 196 boundary transactions using operands from 0, 1, 15, 16, 127, 128, 255 and four accumulator values. Each routed pin then gets an activating transaction with its delay set to 100 and all other delays one. Another 1,200 core and 1,500 encoder trials sweep each integer delay from 1 to 100 on representative gate and token combinations. The campaign covers each individual route. It samples the joint delay space. The symbolic pin proof covers arbitrary interleavings. Local controls expose 596 of 3,356 core and 73 of 262 encoder branches on both edges.

| Core phase pair | Samples | Unit mean ticks | Random mean ticks | Random maximum |
|---|---|---|---|---|
| Zero | 2400 | 6.00 | 211.13 | 373 |
| Narrow | 3611 | 215.50 | 5820.75 | 10484 |
| Wide | 5989 | 343.34 | 8999.58 | 12145 |

These are complete DATA plus spacer intervals. Encoder unit means are 80.12, 125.84 and 144.11 ticks separately. Both synchronous tops accept one slot per clock after pipeline fill. Each has depth 33, or a nominal period of 67 ticks for 33 logic delays and 34 wires with zero setup and clock-to-Q. On that convention the tagged zero case is faster, while narrow and wide are slower. No physical frequency or combined encoder and store throughput is inferred.

The mutation suite chooses a sensitizing DATA vector for every normalized cell from 10,000 deterministic candidates. It injects stuck-at-spacer and one substitution per site, propagating changes in topological order to the published ports. Substitutions exchange BUF and NOT, change OR to AND, swap NAND and NOR, and replace a C decision by NOR. A changed output, missing done or wrong request kills the mutant. All 7,950 core and 654 encoder injections were killed. This is settled fault coverage for the stated operators. It excludes equivalent mutations, internal transistor faults and arbitrary timing defects.

## Switching and exact thresholds

ENERGY.md gives the tables. RESULTS.json records exact counts and fractions. Each data edge costs one per receiving pin plus one per published output load. Inputs, internal signals, register outputs, handshake outputs and both return-to-zero edges are charged. For C inputs a,b and output q the ABC cost decomposition is NAND(a,b), OR(a,b), NAND(q,a OR b) and the final NAND. Beyond the atomic count add one extra sink per input, the feedback load on q and the three internal transitions when they occur. Each di_cost triple records unweighted edges, fanout-weighted edges and this extra cost. Each clocked design records five totals for logic, register outputs, external inputs, DFF clock edges and ICG clock-input edges.

Clocked activity compares adjacent settled low-phase states. The mapped D and enable cones are evaluated for every row, and each next Q must match the pipeline reference. The root gate opens for current or previous nonzero, the operand leaf for current and the accumulator leaf for previous. Each enabled clock sees two edges per slot. For clock pins K including ICG input edges J, add K + h J + r L K / P to data cost. Here h is 0, 1 or 2 additional units per ICG clock edge. Tree ratio r is 0, 0.25 or 0.50. The full data loads L are 861, 897 and 867 for baseline, gated and flagged. Potential clock sinks P are 32, 36 and 36. This distributes tree load uniformly by clock sink, including the always-live root. At r = 0 the clock pins still cost energy.

The plain comparison charges the encoder input and the core's tagged input separately, including the encoder output load. The flagged variant gets a nonzero flag and holds both inputs on zero slots. The tagged core alone gets its width and zero information for free. On an all-zero stream the core costs 4 and the encoder costs 758 per slot. At r = 0.25 and h = 1 the baseline costs 494.5, the gated design costs 4 + 897/72 and the flagged design costs 4 + 867/72. Assumptions about root capacitance matter particularly near full sparsity.

The paired-zero model has an independent Bernoulli decision per slot. A zero sends (0,0). Otherwise the next pair comes from a cyclic sequence of 2,000 uniformly sampled nonzero byte pairs plus two accumulator-closing pairs. The initial index is uniform. The register state and the next state depend on that index and the previous, current and following valid flags. Enumerating all eight flag triples gives exact expectations without fitting a curve. For i zeros in a triple, multiply row i of energy.coeff by p^i (1-p)^(3-i), sum and divide by 2002. Each row contains the core and encoder triples followed by the three synchronous five-tuples. Each sweep array gives E, D, B, G, F, E/B, E/G, D/B and D/F as reduced rational numbers. The zero-probability endpoint p = 1 is checked separately. The exact thresholds apply only to this model.

The synthetic small stream uses 2,000 positive nibbles per operand. The quantized stream uses 500 such pairs and uniform gaps of zero to six inactive activations with changing positive nibble weights. The sensor stream uses 500 pairs from 1 to 63, with 72 empty slots after each group of eight. Each stream adds two closing pairs before gap insertion and uses seed 20261226 in sequence. The resulting active counts and slot totals are 2002/2002, 502/1981 and 502/4966. The independent-mask experiment instead permutes a 100 by 100 grid with exact marginal and joint zero counts per rate, samples nonzero bytes and adds two drain slots. STRESS.json reports E, D, B, G and F in that order.

Costs omit routed wire lengths, glitch energy, leakage, short-circuit current, internal flop power, binary to rail conversion, accumulator storage and the external handshake controller. The operating point, capacitance and delay of a custom receiver require physical characterization. The comparisons estimate switching under explicit boundaries and cannot establish silicon joules or a universal sparsity threshold.

## Reproducibility record

The three runs used -I -B, -I -O -B and -I -B -W error. Both JSON reports and the nine regenerated netlist files matched byte for byte in all three modes. SHA256SUMS records their digests along with the sources and documentation.
