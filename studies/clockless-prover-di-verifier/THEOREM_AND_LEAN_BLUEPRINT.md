# Proofs and their scope

The verifier tests a row sum by adding the bitwise complement of the proposed answer. Arithmetic equality requires a range check. Correct operation also depends on how the circuit receives and acknowledges transitions.

## 1. Capacity and transitions

Fix a known spacer and let a word be the subset of wires that change once before acknowledgement. A receiver must recognise completion without timing information. If one legal subset properly contains another, delaying the extra wires makes the longer word look complete too early. The legal family must therefore be an antichain, a family with no such containment.

Each permutation of the n wires defines a chain of successive prefixes. A set of size j occurs on j!(n−j)! chains. Each chain contains at most one legal word. Counting incidences and dividing by n! gives the inequality

```
sum over legal A of 1 / C(n, |A|) ≤ 1.
```

The ratio of consecutive binomial coefficients is (n−j)/(j+1). The largest coefficient is at the middle. Thus 2ᵏ symbols require C(n,⌊n/2⌋) ≥ 2ᵏ. All subsets of a single size form an antichain, so the bound is attainable. The same counting argument restricted to sizes at most w gives capacity C(n,min(w,⌊n/2⌋)).

At fixed width n the least possible worst-case weight is the first w with C(n,w) ≥ 2ᵏ. Return to zero costs 2w data edges in the worst case. Toggling the subset against a known previous state costs w, assuming the receiver tracks phase and waits for a complete word. These are data-edge bounds. They place no bound on average energy without a workload and capacitances.

For 31 bits, C(33,16) = 1166803110 and C(34,17) = 2333606220. At width 34 the first sufficient weight is 16. At width 62 it is 8. The implemented dual-rail add uses 62 data edges, respectively 31/16 and 31/8 of the two return-to-zero floors. A level-encoded dual-rail channel with one toggle per bit would use 31 edges and require phase memory.

A separate extra symbol increases the family size to 2ᵏ+1. A dedicated singleton forces every other word to avoid its wire. The remaining wires must support all those other words. With 31 bits this costs 35 wires for a dedicated extra singleton, versus 34 for an unrestricted extra word. A singleton replacing one ordinary symbol leaves 2ᵏ−1 words on the remaining wires.

A binary tree combining d indispensable flags has d−1 internal nodes. Equivalently, each binary merge can reduce the number of independent components by at most one. A four-phase tree whose every join rises and falls uses at least 2(d−1) join output edges. The 31-slice tree meets that bound with 60, including its root. Data and tree alone cost 122 edges per add.

## 2. Mapped arithmetic

The solver receives Boolean gates from the same Yosys mapping as the simulator. Each `sat -prove ok 1` obligation has a separate satisfiable witness. Mutants must give counterexamples. Two-valued cuts make storage, protocol and settling assumptions explicit. No solver result establishes place-and-route timing.

| Obligations | What varies and what is checked |
|---:|---|
| 16 | All eight-bit operand pairs, partitioned by the 16 possible upper nibbles of one operand. All 32 lane cones match the same expression. |
| 2 | Arbitrary input bytes for zero flags and arbitrary products, mask and prior state for the low 20 sum bits. |
| 1 | Clocked register step for arbitrary state, inputs and adder result. Clock gates act as stable enables. |
| 3 | Request parity and settled acknowledgement on each two-phase mapping. Only the selected toggle changes. |
| 2 | Eleven high bits on the prover and combined tile, with an arbitrary 19-bit unsigned increment. |
| 6 | Add and double at widths 3, 5 and 31. State is one-hot, with legal operand or doubling rails. |
| 8 | Local dual-rail operand selection, four carry-save rows, carry completion, multiples and completion. |
| 2 | Protected result rails against the local MAC and a conjunction proving validity of 141 receipt groups. |

The detector makes a held product irrelevant whenever a lane is inactive. A live update uses the old accumulated sum and new operands. Increment bounds give a falling high bit of the low word exactly on wrap. The high ripple proof assumes each falling edge clocks once and settles before observation. The driver flushes the final pending sum before capture.

Structural tests cover the operand latches, enable gates, clock edges, reset pins, counter feedback, capture order, verifier wiring and completion tree. The embedded verifier has the same arithmetic expressions and slice gates as the standalone checker. All 31 slices connect to their predecessor. Each slice appears once in the acknowledgement tree.

For the rail MAC, begin with every C-element low. During monotone DATA a join settles to AND. A digit encodes two bits on four wires. Each row adds one base-four digit times the multiplicand at its positional weight, preserving saved carries. The final row absorbs those carries modulo 2¹⁶. When either operand is zero only the bypass contributes.

Both rail mappings undergo a gate-by-gate polarity test. Starting with the spacer, each logic output must be monotone in departures of its inputs from their spacer values. Every C input must start low. This allows inverted internal signals while preserving the DATA abstraction.

The protected comparison checks the original done logic modulo De Morgan's laws and OR reassociation. Each receipt tree for a rail must join copies of one source. All receipt buffers must occur. Starting from legal inputs, the solver proves unconditional groups and then active groups in increasing logic depth. Each proven group can be replaced by an independent selector of one legal rail.

The extra completion tree joins unconditional groups and either the skip signal or every active group. This proves settled completion on valid DATA. Boolean equivalence alone cannot show that a pulse is acknowledged during reset. The simulator exercises repeated DATA and spacer cycles and separately removes receipts.

## 3. Row soundness and recovery

Put M = 2ᵂ−1 and D = Σ dⱼ2ʲ with each digit in {0,1,2}. On add, write dⱼ+xⱼ = sⱼ+2cⱼ. The next digit is sⱼ+cⱼ₋₁ with cyclic indices. The new value plus M times the top carry equals D+X. On double, rotation gives the new value plus M times the old top digit equal to 2D. Thus both updates implement arithmetic modulo M.

Reset gives D=M. The all-zero next digit string would require every sum bit and every carry zero, hence every old digit zero. All twos would require all sum bits and carries one, hence all old digits two. Rotation preserves both exclusions. This leaves only M among reachable multiples of M. Its low digit must be one by parity. Removing it repeats the argument for the remaining digits.

Each doubling exposes the old top digit. A complete scan reads every digit and restores the state. Therefore observing 31 ones tests for residue zero. After acceptance the next check starts in the zero residue again. On rejection recovery first reloads the verifier.

For W=31 let G be the exact nonnegative row sum and Y its saved proposal. At most 4128 tokens ensure G<M. Require Y<M as well. The complement of Y is M−Y. The verifier accepts precisely when (G+M−Y) mod M is zero. Since |G−Y|<M, this implies G=Y. Without the range check Y=M passes for G=0.

To recover a row, compute it independently, then add zero 31 times. A digit two becomes zero plus the incoming carry. It can persist elsewhere only by passing its carry through ones. No new carry chain starts at a zero or one without an incoming carry. A circulating carry must encounter a zero left behind by a two, unless all digits were twos. Thus a full circuit suffices.

More explicitly, mark each initial two. After t zero additions, a two at j requires a two at j−t initially and a one at each intervening position, including j, initially. This follows by induction because a new two needs an old one and a two immediately below. The intervening positions cannot have been hit earlier by another two. At t=W the condition contradicts itself.

The recovered binary value is read most significant bit first. Reduce the all-ones representation to zero, subtract the recovered value and start the next row. The independent driver needs correct retained inputs and must keep wrong or incomplete claims from consumers throughout.

For the batch test let eᵢ = Gᵢ−Yᵢ modulo M. The tested residue is Σ rᵢeᵢ. Here M is prime, checked by integer trial division and the Lucas-Lehmer recurrence. Each coefficient selects w distinct powers of two among 31, with 0<w<31. These give C(31,w) distinct nonzero residues.

For errors fixed independently of uniformly sampled independent coefficients, condition on all coefficients except one whose error is nonzero. Its coefficient has at most one cancelling value. Thus the probability is at most 1/C(31,w), or 1/31465 at weight four. One erroneous row always fails. Equal coefficients let claims 11 and 9 pass for correct rows 10 and 10.

The simulator uses reproducible pseudorandom seeds. They provide no secrecy or proof of independence from faults. Adaptive errors or reuse of exposed coefficients can defeat the bound. The exact schedule needs neither primality nor random coefficients.

## 4. Slice progress and timing

The finite graph uses one event per excited gate. A gate is excited when its current inputs prescribe a different output. The model permits arbitrary finite event order, with all local readers of one wire seeing its transition together. It starts at a stable reset digit and allows both stable polarities of each master pair.

Inputs may arrive and return in any order within a legal phase. Acknowledgement of an addition requires the local operand and incoming carry. During doubling a slice may finish before its own doubling wire arrives. Its successor still needs the forwarded digit and carry. The global tree waits for every successor. Transfer waits for the local doubling input to fall.

The environment holds data until global completion and waits for the read rails on doubling. Each slice must see its incoming rails clear before releasing completion. The global return waits for every slice. Inter-slice wires must preserve order and deliver every transition. Joins must retain state on unequal inputs. Reset and computation never overlap.

The search tests whether an input or gate event can disable a pending gate, whether outputs move in the wrong direction, whether codes conflict and whether a completed cycle stores the expected digit. There are 10351 states and 25544 moves. Every state has a successor. Removing new launches leaves a directed acyclic graph. This excludes endless internal execution under the slice contract.

The search is local. It does not enumerate the state of the entire ring, establish a numeric skew tolerance, or prove resolution of the capture cells. The datapath can stall. The conditional release theorem depends on a trusted external supervisor, a functioning verifier and the local fork rule. The independent-pin counterexamples refute an unrestricted timing claim.

## 5. Machine-checked boundary

`ClocklessPareto.lean` uses only modules from Init. `chainBound` proves the counting implication given the incidence inequality and factorisation. `capacity31` and `rowLimit` check the concrete integer inequalities. `sliceAdd` proves the local arithmetic. `middleUnique` proves digit uniqueness at the middle value.

`exactRow` proves the canonical residue test for arbitrary natural moduli with both inputs in range. `batchCollision` verifies the cancelling example. Fresh replay checks these declarations and their imports. The counting of chains, probability argument, timing model, recovery argument and translation from gates to the arithmetic statements remain outside Lean.
