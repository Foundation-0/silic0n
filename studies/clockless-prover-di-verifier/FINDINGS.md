# Clockless tile results

Exact row checking caught 648 incorrect batches and released 2,461 correct batches directly. All 3,109 finished correctly with simultaneous local forks. Independent delays inside a slice produced false accepts. The tile misses the combined timing and switching target.

## Hardware and switching

Yosys 0.72 mapped the following circuits. The last column gives weighted pin transitions per multiply-accumulate at 50% empty tokens and 25% distribution load.

| Design | Lanes | Instances | Logic gates | Cell units | Transistor estimate | Units per MAC |
|---|---:|---:|---:|---:|---:|---:|
| Clock gated | 8 | 3762 | 3594 | 3762 | 27780 | 93913947/89600 |
| Bundled data | 8 | 3912 | 3753 | 3912 | 26872 | 96508899/89600 |
| Dual rail with receipts | 1 | 5100 | 2825 | 5100 | 44534 | 154839/20 |
| Prover and verifier, exact | 8 | 5637 | 5375 | 5854 | 38416 | 346472947/44800 |

Logic gates exclude storage, joins and capture cells. Cell units expand three and four input NOR gates. The tile costs 2927/1881 of clocked cell units and 9604/6945 of estimated transistors. These proxies exclude layout and the external controller. The serial dual-rail MAC wraps at 16 bits, the clocked and bundled tiles at 20 bits. The prover returns 31 bits.

For 800 products, exact checking used 692945894/93913947 times clocked switching at the table point. Across seven densities it used 7.38× to 15.53× at that load. A separate estimate for 4096 by 4096 batches gives 0.941521× at the table point with a probabilistic check, settled data and free input preparation.

## Timing and proof limits

At 100× on one sampled pin, clocked and bundled circuits failed silently in 216/400 and 218/400 trials. Dual rail failed in 170/400 without receipts and 0/400 with receipts. Exact checking corrected 238/400 prover errors. The other 162 passed directly.

The 3,109 trials include single and multiple slow branches, logarithmic spreads up to 100× and 128× gate and wire delays. The simulator flagged 1,246 setup or hold violations. It assumes binary capture and eventual resolution. It cannot establish a physical timing margin or voltage limit.

With independent local pins and a false claim of 128 for zero, the exact checker accepted 8/115 logarithmic trials and 2/115 at 128×. With local forks grouped it rejected all 230. The batch check can accept opposing unit errors. Its bound for fixed nonzero errors and independent uniform four-bit weights is 1/31465.

Yosys SAT proved 40 mapped logic obligations with 40 witnesses and refuted 10 mutations. The slice search covered 10,351 states. These proofs require legal phases and settled storage. The external driver retains inputs, checks range, sequences the verifier and controls release and recovery.

For 31 bits, Sperner's bound gives 34 wires and at least 32 worst-case return-to-zero edges there. The checker uses 62 input edges on 62 wires plus 60 edges from 30 binary joins. Lean checks the numerical thresholds and the canonical row lemma.

Run `python3 -I -B run_all.py` and `sha256sum -c SHA256SUMS`. The manifest covers 42 files excluding itself.
