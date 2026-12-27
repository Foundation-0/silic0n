# Audit of the original design

## One slow branch breaks the protocol

The original logic waited for each active **source** to affect at least one active reader. That suffices for an atomic fork. A receiver on a different branch can still be waiting for the old phase. The input crosspoint that is inactive for one operand pair can become active for the next pair.

The independent checker reproduces this on `di_cca8_local.json`. Start in spacer. Apply 0 + 0 at time 0, return to spacer on the rising edge of done, then issue 1 + 1 on its falling edge. Use unit inertial gates, unit transport wires and zero sender response time.

Only the branch from a[0] to g98.a (net 2 to the C driving net 170, paired with b[1]) has delay d in both directions. Events at equal times follow insertion order.

| d | First done | Reset done | Next done | Observation |
|---|---:|---:|---:|---|
| 22 | 22 | 44 | 66 | Clean |
| 23 | 22 | 44 | 66 | Pin still high at 44, falls at 45 |
| 24 | 22 | 44 | 66 | Falls at 46, the pending excitation cancels |
| 25 | 22 | 44 | 66 | New b[1] arrives at 45. The stale pair fires at 46 before a[0] clears at 47 |

At d = 25, both s[1] and s[2] are high at 66. A validity OR sees a completed digit. Exact rail comparison catches the error. The sweep minimizes the number of skewed branches and then d for this fixed path, sequence and tie rule. It makes no claim about the smallest delay over all possible vectors and routes.

The protected mapping inserts input receivers at forked C pins. The same local pin feeds the decision and a return lead. C trees join the returns for each rail, OR trees collect mutually exclusive rails, and a final join waits for the old completion and all applicable receipts. The inactive multiplier bank uses skip as its alternative. Receipts run in parallel with computation.

Each external branch, including the return lead, may have its own delay. The shared pin must be a primitive boundary. Splitting that pin again invalidates the proof.

The checker replays d from 1 through 100 on the protected path. It also moves twelve individual return connections to the sending side of a slow wire. Each bypass causes early DATA. The original local netlists remain available for regression and cost comparison.

## Other defects and hazards

| Area | Finding and disposition |
|---|---|
| C feedback | ABC can implement the majority equation as a gate loop. A feedback path that has yet to capture a transition can lose hold when an input changes. A Boolean next-state check alone says nothing about that race. Retain atomic C cells, check all three cut feedback functions and compare the actual cell maps across designs. Use the expanded counts only for cost estimates. |
| Completion routing | Flattening the validity OR before ABC can let a term bypass the output it claims to acknowledge. Preserve the boundary through mapping. The deliberately restructured control fails SAT and timed simulation. |
| Codes and unused internal rails | Spacer clears the whole group. DATA zero selects rail zero. Unused slices in saved-carry arrays and optimized net names are not drivers. Check driven groups, reject unknown core pin values and duplicate drivers, and verify every routed reader. The zero-skip alternative and the unselected multiples require explicit completion. |
| Synchronous initialization | The original operand registers had no reset. A first accumulate after asynchronous reset could use stale operands. Both baselines now clear operands as well as accumulator and any enable. |
| Synchronous proof | The old miter tied primary inputs low and assumed enables asserted. The replacement checks clock and reset connections, capture, hold, registered nonzero enable and the enabled or held next accumulator over symbolic inputs. |
| SAT controls | The initial run refuted 13 of 15 core edits. Its selected A values never exercised the faulty triple carry. A = 8 does. Replacing a gate on a with AND had another acknowledgment via zero detection. This was an inconclusive control, so the new fault targets gacc[5]. The accumulator digit can be held late independently of go. The original survivor is excluded from the revised score. |
| Sweep execution | Two targets emitted duplicate set_phase definitions. Yosys stopped at the first substitution. Deduplicate module text, retain both queries, and distinguish the local substitution sweep from named controls. Count named refutations only on failed SAT properties. |
| Stage | The feedback ring has no finite topological depth. The old loop traversal number is meaningless. Report depth as null. Exercise the local ring under downstream backpressure, including the no-bubble and ignored-consumer controls. Only the feed-forward cores have arbitrary interconnect proofs. |
| Coverage | Original snapshots, exploratory stage paths, old generated miters and the empty run log were insufficient evidence. The scratch scripts include a stale checker API, a signal-level orphan test and uncompleted whole-MAC queries. Rebuild from source. Separate local non-vacuity witnesses from proofs, read back the protected RTL and run an independent simulator. |

No arithmetic edit to the radix-four adder, carry-save alignment, 2a or 3a generation was needed. The last row drops the overflow deliberately. Initial spacer settling and the sender's four-phase discipline remain required. An arbitrary remote output branch must provide its own receiving acknowledgment.
