# TFP6 wire coding and 32-bank shared memory

Part A models how eight wires carry 64 TFP6 symbols and how 32 simultaneous reads map to memory banks. The code comparison changes with the wiring and transmission order. A layout with no bank conflicts at base zero can have conflicts at other addresses. These are CPU simulations.

## Wire comparison at coupling 4

The main table uses independent draws from the 8,191 in-band L3 down projection symbols. We fit both buses on L3 with the same greedy start and up to 32 passes of pair swaps (2-opt). This finds local improvements. The area proxy multiplies energy-delay product (EDP) by wire count divided by six. Each ratio is baseline divided by S8. Below one, **S8 loses**.

| Physical model | S8 coefficient c | Clock 1 + 4c | Six-wire baseline | EDP ratio | Area-EDP ratio |
|---|---:|---:|---|---:|---:|
| Isolated | 2 | 9 | Fixed offset | 3.3477 | 2.5108 |
| Isolated | 2 | 9 | Matched 2-opt | 1.9997 | 1.4998 |
| Shared shield | 3 | 13 | Both refit with boundary cost | 1.3860 | 1.0780 |
| Adjacent groups | 4 | 17 | Both refit with boundary cost | 1.0599 | **0.7949** |
| Adjacent groups | 4 | 17 | Fixed Sign-Gray vs original S8 fit | 1.2518 | **0.9389** |

The six-wire clock is 17 throughout. A fixed shield adds one wire per group on both buses. Adjacent independent groups share one coupling term per seam. In expectation the cross term vanishes, so both models add the two outer switching costs. Keeping the isolated fits gives 1.3772 and 1.0531 EDP ratios with the shield and adjacent groups respectively.

The earlier 3.3477 ratio compares an optimised assignment with a fixed one under isolation. It does not generalise. In that model S8 has EDP 128.418, area-EDP 171.223 and a 3.3006 ratio against Sign-Gray per wire. The 7-wire Bus-Invert control uses less raw energy below coupling 54285167/40131350. All values come from unrounded fractions.

### Order can reverse the result

These synthetic sequences preserve the supplied histograms. Sorted and reflected Gray order group equal symbols together. The shuffle uses seed 17. Totals sum transition energy times the isolated clock, without wraparound. The original transmission order is unknown.

| Histogram | Order | Offset | Matched six-wire | S8 |
|---|---|---:|---:|---:|
| L3 | Sorted | 14,688 | 25,228 | 9,837 |
| L3 | Gray | **7,395** | 27,353 | 10,152 |
| L3 | Shuffled | 3,535,575 | 2,098,548 | 1,049,913 |
| L5 | Sorted | 12,223 | 18,479 | 7,002 |
| L5 | Gray | **6,545** | 20,638 | 7,173 |
| L5 | Shuffled | 3,783,911 | 2,269,194 | 1,099,926 |

`WIRE_CONTROLS` also reports shielded totals and adjacent groups with a 127-transition phase shift. Each pair is ordered by c = 3, 4. The independent-draw table reports EDP then area-EDP. The keys `six` and `six_edge` use matched fits without and with boundary energy respectively. All L5 comparisons reuse L3 assignments.

### Escape path and input limits

There are 68 legal eight-bit words with no 010 or 101 substring. The isolated fit reserves 0x39 for escape and leaves 0x66, 0x79 and 0x99 unused. The paired encoder and decoder round-trip every odd signed byte. Values outside [-63,63] use an escape and one data word. The checks reject truncated or invalid sequences.

`histogram` counts already quantised symbols and reports indexed outliers. L5 has 8,192 in-band symbols. L3's extra -69 takes two words, giving 8,193 words for 8,192 symbols. Timing and energy comparisons exclude that escape, coding logic and storage. The fixtures cannot recover raw weights or validate the upstream quantiser.

## Bank addresses

For word address x the three-digit bank is `(x + 23*(x>>5) + 31*(x>>10)) & 31`. The replay checks all 32,768 base offsets b for each listed stride s in words. For s in {32, 64, 128, 256, 512, 1024}, all 32 lanes reach different banks exactly when `b % 1024 < s`. No claim covers arbitrary strides.

| Layout | Stride | One-way bases | Worst conflict |
|---|---:|---:|---:|
| Separate 256-byte records | 64 | 2,048 (6.25%) | 2-way |
| Separate 512-byte records | 128 | 4,096 (12.5%) | 2-way |
| Tile superblock | 1,024 | 32,768 (100%) | 1-way |

At s = 64, base 0 is one-way and base 64 is two-way. A 4 KiB aligned base or applying the mapping to object-relative offsets removes this carry for the listed strides. Packed 264-byte records (s = 66) stay two-way without remapping at every base. Three-digit skew gives 4 to 8 ways, two-digit XOR 4 to 16 and three-digit XOR 4 to 32.

## CPU replay

Run `./check.sh` here with Python 3.10+ (for `int.bit_count`). It compares stdout under `-I -B`, `-I -O -B` and `-I -B -W error`, then checks `SHA256SUMS`. Part B includes the companion rational profile checks with a single rounding allowance.
