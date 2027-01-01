# AsyncCore-ZeroSkip verification results

**Including the encoder, the design never beats clock-gated CMOS in the paired-zero model.**
At 25% clock-tree load it also loses to ungated CMOS at every sparsity. With 50% tree load it beats the ungated baseline above 98.0378224% zeros.

## Clock-tree sensitivity

Thresholds below use one extra unit per ICG input edge. Strict wins start above the tie.
Plain includes the encoder. Tagged receives the zero and width tokens for free. Flagged gives the gated competitor a free nonzero flag and stable idle inputs.

| Tree | Plain vs baseline | Plain vs gated | Tagged vs baseline | Tagged vs gated | Tagged vs flagged |
|---|---|---|---|---|---|
| 0% | none | none | 99.2265900% | none | none |
| 25% | none | none | 93.6863765% | 99.8295486% | 99.8366631% |
| 50% | 98.0378224% | none | 88.1618716% | 99.6355077% | 99.6517234% |

For the 25% tagged thresholds, p* = u/(1+u) where u is the positive root of a + bu + cu² + du³.
The baseline tuple is (14945921,28510085,12582183,-981981) and gated is (178350732,353386820,174688741,-299299). ENERGY.md gives all exact roots and the ICG sweep.
At 25% tree load and 99% zeros, plain costs 2128240625/1250984853 times baseline and 1702592500000/52721580329 times gated.
On dense data those ratios are 11.488 and 10.943. On synthetic quantized and sensor traces the gated ratios are 7.143 and 17.084.
These are weighted transitions per slot. The model excludes the external store, rail conversion, handshake controller, glitches and layout.

## Safety and throughput
The unprotected core acknowledged at tick 51 with a pin still pending until 105. Single slow branches exposed 596 early data and 596 early reset events.
The default mapping adds 1,776 core receiver taps. It requires atomic local pin echoes, Muller decisions and a compliant four-phase environment.
All 995 main Yosys SAT obligations passed with witnesses, including unsigned 8 by 8 plus 16-bit wrap over all 2^32 inputs.
Signed multiplication requires an external accumulator correction, checked by 16 more witnessed SAT cases.
The protected core had zero faults in 12,000 random transactions at up to 100x wire skew and all 4,392 single-route tests.
All 8,604 single-cell injections were detected. METHODS.md gives the fault model and separate encoder tests.
The core has 3,975 normalized nodes plus 327 for encoding, versus 438 baseline and 459 gated.
ZERO keeps 3,974 core nodes at spacer. NARROW keeps at least 2,813 at spacer.
Unit-delay mean core intervals were 6.00 zero, 215.50 narrow and 343.34 wide ticks versus a 67-tick nominal synchronous period.
These are model results. Physical energy, area and frequency remain unmeasured.

## Reproduce
Use Yosys 0.72, Python 3.14 and g++ with C++17. Run from this directory.
```sh
CUDA_VISIBLE_DEVICES="" sh verify.sh
sha256sum -c SHA256SUMS
```
