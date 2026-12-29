# What the hardware checks

The prover computes eight unsigned byte products per token. A smaller serial circuit can independently compute their sum. Both circuits appear in the mapped tile. The external driver supplies the operands to each circuit and decides which result leaves the system.

## Data and control

The prover and the clocked and bundled baselines share `tile_datapath.sv`. A lane with either operand zero holds its old input registers and masks its old product. A full token adds at most 520200. The clocked tile has a common clock gate and separate gates for the lanes, mask and accumulator. It retires a live token on the next cycle.

The bundled baseline waits for both requests to toggle. A Muller C-element copies its inputs when they agree and holds its state otherwise. A chain of ten buffers after the input join allows zero detection. A live token opens the latches for 72 buffer delays. Its closing edge clocks the sum. Another 64 buffers delay the acknowledgement. An empty token takes a two-buffer bypass after selection.

The prover opens its latches for six buffer delays and clocks the previous sum on the opening edge. A further 50 buffers postpone acknowledgement. Flush uses delay segments of 14, 6 and 20 buffers to retire the last sum, acknowledge it and clear the row on return. The first live token after clearing starts with zero. Each falling edge of bit 19 increments an eleven-bit ripple counter.

These lengths describe circuits. They give no guaranteed slack. Correct speculation needs stable lane flags before selection, operand hold through latch closure, the old sum at the opening edge and the new sum before the next sample. Flush must allow the ripple counter to settle. Sources hold each payload until both acknowledgements arrive.

The clocked and bundled baselines accumulate modulo 2²⁰ across rows. The prover starts each row afresh. Its 31-bit output can hold 4128 full tokens without reaching the check modulus. The one-lane dual-rail reference returns the next sum modulo 2¹⁶. Its driver supplies the prior sum. Its gates exclude the encoder and storage for that sum.

## Trusted interface

On a rising `go`, each sense amplifier chooses one of two output rails. The driver waits for all 31 pairs, stores the proposed bits and lowers `go` and the flush request. It waits for the rails and acknowledgement to clear. It checks and releases the same saved word. Reading the live prover output again would defeat that guarantee.

There is no automatic link from the capture bank to the verifier. A trusted driver supplies intact copies of the operands, supplies check words, reads the serial digits and withholds release until acceptance. It must reject the all-ones proposal. A stall needs independent detection and isolation. Neither the driver nor its storage, timeout mechanism or power is included in the mapped tile.

The verifier represents a digit by raising one of three state wires. For an addition, the driver raises exactly one of two operand rails per slice. For doubling it raises a single shared signal. The driver waits for global acknowledgement and, for doubling, a top digit. It then lowers the inputs and waits for acknowledgement and all read rails to fall. Reset uses a separate load of digit one.

The exact schedule processes each row from the most significant multiplier bit to the least. It doubles between bit positions, adding the corresponding byte for each set bit. It adds the complement of the proposal and reads 31 digits by doubling. A rejection triggers a fresh calculation with digit normalisation. The driver reduces a recovered all-ones word to zero.

The batch schedule processes a matrix of rows against the same input vector. It combines the corresponding bytes of all rows with one random coefficient per row. The verifier multiplies the combined vector by the input and subtracts the weighted claims. It reads one residue for the whole batch. Preparing that vector can be expensive and requires trusted arithmetic.

## Delay model

`sim.cpp` advances to the next event. The only periodic clock drives the synchronous reference. One nominal arc is 1000 ticks. The clocked stress period is 80000 ticks. Nominal jitter draws independent arc delays from 900 to 1100 ticks. Transfer requests can arrive separately. There is no wait for global settling between tokens in the stress runs.

The queue transports even short pulses. Combinational cells evaluate once after arrivals with identical timestamps. Storage processes ties in issue order. Latches, flip-flops and capture cells flag data changes less than 1000 ticks from a monitored sampling edge. The simulator still makes a binary decision. It omits analogue gain, metastability duration, clock-gate aperture, reset recovery and pulse-width limits.

Power-on uses a settled binary state with reset asserted, then drains reset activity before accepting work. This selects a stable state for the feedback latches. The search separately considers all four initial master-pair combinations in a verifier slice. These tests do not establish startup from arbitrary physical charge.

| Test | Delay assignment |
|---|---|
| Single slow branch | One receiving arc at 100000 ticks, every other arc at 1000 |
| Multiple slow branches | Independent selection at 0.1%, 1%, 10% or 50%, with the same two delays |
| Logarithmic | Uniform index on 1001 log-spaced points from 1000 to 100000 ticks, rounded to a tick |
| Separate gates and branches | Each gate and each receiving branch independently takes 500 or 64000 ticks. A primary input has only the branch delay. |

One arc delivers a signal to all its readers within a verifier slice. Separate slices, tree inputs, capture cells and external output pins have independent arcs. The two acknowledgement ports use separate receivers even when they share a driver. The dual-rail reference shares a physical receiving pin between a C input and its receipt buffer. All 1712 receipt buffers count towards area.

The event limit is five million per main stage, one million for the completion sabotage sweep and 500000 for the split-pin tests. An empty queue while waiting or an exhausted budget gives no completion. The driver isolates a stalled producer and restarts the verifier for recovery. The budget is a simulation limit. It does not prove deadlock or implement a hardware watchdog.

## Adversarial tests

The exact trials include 400 sampled datapath pins, 1989 individual trusted or external arcs, 512 random subsets, 48 logarithmic assignments and 160 separate gate and branch assignments. The single trusted arc sweep uses one row of one token. Logarithmic tests use two such rows. The other tests use four rows of two tokens. Each trial starts from reset.

The grouped trials required 648 recoveries. The longest recovery took 2228653500 ticks. Six of 200 stuck-gate trials stalled and recovered separately. Every shortened delay line failed in 40 trials. The simulator also rejected 80 corrupted batches. Removing the check exposed a wrong output. Eight changes to the verifier or its tree each triggered a monitor.

Splitting all local receivers and slowing one pin at a time in slice 7 broke 37 of 115 probes. With a forced claim of 128 for zero, the driver uses command `R 98 0 0` for exact checking. The scoreboard counts every wrong acceptance even when its own shadow digits disagree. The proposal is injected at the checker boundary. These trials test the checker against a faulty producer.

| Independent pins | Rejected | No verdict | Wrong accept | Seeds for wrong accepts |
|---|---:|---:|---:|---|
| Logarithmic, trusted and external | 13 | 94 | 8 | 27, 29, 31, 76, 81, 83, 85, 86 |
| 128× gates and wires | 102 | 11 | 2 | 44, 67 |

Both grouped controls rejected all 115 claims per distribution. Grouping changes the number of delay draws, so the controls share seeds and distributions, not identical physical routes. Independent delays can leave a late transition on a branch after a different branch has caused acknowledgement. The tested local rule imposes zero skew inside each group. No positive physical margin follows.

## Area, activity and comparison

`flow.py` maps shared arithmetic with ABC, preserves structural cells and flattens after mapping. The rail circuits preserve the completion boundaries. The protected baseline uses the structural receiver mapping of AsyncCore-DI. The raw baseline omits its receipts. The bundled reference uses the plain AsyncTile-NRZ circuit. Its 3912 cells include zero detection. The prior 3776-cell variant took producer flags.

Instance counts include buffers, clock gates, memory elements and joins. Charging a three-input NOR as two ordinary gates and a four-input NOR as three adds 217 units to the tile. The transistor column sums the fixed weights in `flow.TRANS`. Neither convention measures placed area or accounts for buffering long routes.

Each data input pin and output port costs one unit per transition. Wider NOR inputs count twice. Each join output costs six extra units. A clock or latch sink costs one, an integrated clock gate two. Each sink also pays the assigned fraction of 2461/56 units for distribution. The same charge applies to local clock and capture strobes.

The direct traces use one row of 100 token slots, exactly the indicated number of empty tokens and 800 attempted products. All gates use nominal delays. The driver sends the same operands to all circuits. The clocked run includes two drain slots. Counts include glitches observed before the end of the transaction. The table rounds weighted pin transitions per attempted product at 25% distribution load.

| Empty tokens | Clocked | Bundled | Dual rail | Exact tile | Tile with batch check |
|---:|---:|---:|---:|---:|---:|
| 0% | 1927.42 | 2116.30 | 13171.81 | 15271.62 | 16616.38 |
| 25% | 1513.68 | 1608.63 | 10459.45 | 11555.79 | 12607.82 |
| 50% | 1048.15 | 1077.11 | 7741.95 | 7733.77 | 8478.93 |
| 75% | 534.00 | 541.64 | 5028.22 | 3995.28 | 4437.22 |
| 90% | 224.02 | 220.82 | 3403.04 | 1743.38 | 2001.03 |
| 95% | 105.05 | 103.65 | 2856.68 | 959.51 | 1151.66 |
| 99% | 21.60 | 21.47 | 2418.34 | 335.47 | 473.45 |

The large-batch projection uses settled data changes on 2005 dense tokens and measured control and verifier costs. Empty slots occur independently. It extrapolates a row-end cost from two partitions of 96 tokens. It assumes no retries and omits preparation of the weighted vector. At 50% empty slots and 25% load, the estimated advantage for 4096 rows disappears near a retry rate of 0.359%.

The projection stores exact rational evaluations. The endpoints in `cheaper_between` are numerical midpoints of intervals of width 2⁻⁴⁰ at sign changes, with 0 and 1 as domain boundaries. The direct counts, timing and ratios for all five load settings are under `energy.raw_traces` in the results file.
