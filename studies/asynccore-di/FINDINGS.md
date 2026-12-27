# AsyncCore-DI results

* A single unacknowledged branch on 0 + 0 followed by 1 + 1 left a dirty reset at delay 23 and produced two active rails at 25. Other delays were one. Receiver completion passed the full 1 to 100 replay.

* Retained validity boundaries, checked cut C feedback, added receiver receipts and proved acknowledgment per routed edge. Atomic C and shared receiving pins are required. The local ring remains a simulation result.

* Reset stale operand registers and proved enable, capture and hold. Fixed duplicate SAT modules, two ineffective controls, unknown-value handling and cyclic stage depth reporting. See [audit](AUDIT_R1_ASYNCCORE.md).

* Yosys 0.72 via YoWASP. Counts include receipt buffers. Flat logic expands C gates and excludes flip-flops. Depth counts one level per C and each buffer.

| Design | Cells | C | Other gates | FF | Flat logic | Depth |
|---|---:|---:|---:|---:|---:|---:|
| di_cca8 | 541 | 232 | 309 | 0 | 1,237 | 26 |
| di_cca16 | 1,125 | 484 | 641 | 0 | 2,577 | 47 |
| di_mac8 | 5,100 | 2,275 | 2,825 | 0 | 11,925 | 94 |
| sync_mac8 baseline | 438 | 0 | 406 | 32 | 406 | 33 |

* Both proof programs exited 0. SAT passed 1,675 design obligations and 4 wire lemmas. All 752 non-vacuity queries found witnesses. Five structural readbacks matched.

* Exact rails for 2^16 and 2^32 adder pairs and 2^32 MAC triples including wrap. Induction covers DATA and spacer. The MAC proof composes local reader lemmas.

* At 8, 16, 32 and 64 bits, exact uniform mean carry stages round to 1.703, 2.226, 2.715 and 3.209. Fixed ripple budgets divided by means give 2.35x, 3.59x, 5.89x and 9.97x. Mean is Theta(log N), worst Theta(N).

* Forward unit-gate depth divided by mean done time gives 1.53x, 2.27x, 3.63x and 6.08x. Only the first timing mean is exhaustive. Reset and handshake also take time.

* Independent PASS on 3,000 + 3,000 adder and 10,000 MAC transactions, each with reset and skew up to 100x. Zero premature completions and zero corruptions. All 62 injected terminal pulses detected by the oracle.

* SAT rejected 18/18 named core controls. The local adder sweep rejected 281/281 substitutions. Simulation killed 20/20 named controls including two ring edits and 12/12 extra receipt bypasses, zero false accepts or crashes.

Mean output transitions per MAC over 512 operations per workload. Logic sums gates and state outputs. Clock adds 64.125 synchronous pin edges per operation including flush. Protected MAC clock activity is zero.

| Workload | Protected logic | Sync logic | Logic ratio | With clock |
|---|---:|---:|---:|---:|
| Uniform | 3270.70 | 460.08 | 7.109x | 6.239x |
| Small | 2643.42 | 47.29 | 55.892x | 23.725x |
| Sparse | 710.01 | 9.14 | 77.709x | 9.691x |

The protected MAC switched more on every workload. These are unit-weight activity proxies. Physical area, energy and throughput require a characterized implementation.

All three Python modes exited 0 with byte-identical JSON. SHA-256 `9e3fd61a786beb837936638a1320db79670bb105b42084614ebcfccf63f1cfdc`.

The sorted manifest covers 52 files excluding itself.
