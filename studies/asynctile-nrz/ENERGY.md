# Energy per accepted tile

A four or eight lane tile adds unsigned byte products to a 20-bit wrapping sum.
Each table compares equal traffic and the same accumulator width. A win means fewer weighted pin transitions per accepted tile.

## What each transition costs

Every logic input, storage data input, clock gate enable and output port costs one unit per transition.
Two acknowledgement ports count twice. Resets stay inactive. Each rising and falling edge at a flip-flop clock costs f, each at a latch enable costs one.
An integrated clock gate (ICG) costs 1 + h for each input clock edge, even while closed. Each enable change also drives its data load.

Default f and h are both one. The root clocks on every input slot. It passes a pulse if the current or previous tile is live.

The K operand leaves follow the current lane mask. One more leaf clocks the mask on live tiles and another retires the previous live result.
The root enable register, its OR gate and the accumulator enable delay buffer all switch in the model.

The clock tree adds rL/P per clock pin transition, where L counts data loads and P counts flip-flops and ICG cells.
The tree percentage is a load ratio to L at full clock activity. It does not specify the fraction of measured chip energy.

NRZ pays the matching gated design's rL/P times λ on every accumulator clock and latch enable edge, including both selects.
The main tables use λ = 1. The sensitivity sweep includes λ = 0 and 1/2, h = 0 and 2, and f = 2, changing one parameter at a time.

| K | Plain L/P | Tagged L/P | Baseline L/P | Gated L/P | Gated tagged L/P |
|---|---|---|---|---|---|
| 4 | 3850/90 | 3717/90 | 3442/84 | 3711/96 | 3585/96 |
| 8 | 7547/158 | 7284/158 | 6850/148 | 7383/168 | 7129/168 |

NRZ pays for both requests, the Muller join, four XORs, one inverter, two select latches and every delay buffer.
A join decision costs six extra transitions beyond its mapped pins. The four-gate cost circuit adds one sink to each request, one feedback load and three internal transitions.

The request line switches on every token. The live and hold lines switch only on live tokens. The short return line switches only on bypass.
Each active lane opens and closes 16 operand latches. The lane AND, K mask latches, 16K product mask gates and zero detector are included where present.

Settled accounting separates opening the operand bank from clocking the accumulator, so feedback transitions are charged.
A raw zero slot sends two zero words. Tagged sources supply correct joint flags for free and retain both bytes of inactive lanes. Tagged gated CMOS gets exactly the same interface.

## Exact independent-slot crossover table

A slot is empty with probability p, independently of adjacent slots. A live slot advances a uniformly phased cyclic stream.
The first 2,000 live tiles use Python Random(20261226) and positive uniform bytes. For 2:4, two weights in each group of four are then cleared.

A final 40 active products close the accumulator modulo 2^20 while preserving the mask class.
The dense periods are 2,010 and 2,005. The 2:4 periods are 2,020 and 2,010.

Enumerating the eight previous, current and next activity patterns gives four exact coefficients per energy component, indexed by zero count j.
Sum each row times p^j (1-p)^(3-j) and divide by the period. Multiplicities are already in the rows.

ENERGY.json stores the integer coefficients, primitive difference polynomials, signs, endpoints, ratios and bounds.
The two implementations isolate roots by Sturm sequences and by Descartes subdivision respectively.

Each integer n denotes the unique tie strictly between n/1099511627776 and (n+1)/1099511627776.
The polynomial and interval together specify the exact root. A root of a cubic need not be rational.
A range means NRZ wins strictly between those two roots. Above and below also exclude ties. All includes both endpoints.

B is the ungated baseline, G includes detection and T is gated CMOS with tags. Only the last column gives both sparse designs free tags.

| K | Live | Tree | Plain/B | Plain/G | Tagged/B | Tagged/T |
|---|---|---|---|---|---|---|
| 4 | dense | 0% | above 472568596192 | none | above 363639155253 | none |
| 4 | dense | 15% | above 207295447856 | none | above 156176836092 | none |
| 4 | dense | 25% | above 153094772460 | 537916023395 to 1074235265407 | above 107905624297 | above 516425649704 |
| 4 | dense | 50% | above 90897560006 | all | above 50116440168 | all |
| 4 | 2:4 | 0% | above 327361301047 | none | above 144626211158 | none |
| 4 | 2:4 | 15% | all | none | all | 888667335015 to 980672801931 |
| 4 | 2:4 | 25% | all | 448521951460 to 1074389968763 | all | above 429358591042 |
| 4 | 2:4 | 50% | all | all | all | all |
| 8 | dense | 0% | above 426115919788 | none | above 321517538216 | none |
| 8 | dense | 15% | above 190643127683 | 775705748235 to 1020056971862 | above 140224882060 | 730768225287 to 1080062941688 |
| 8 | dense | 25% | above 143081608325 | 450193720330 to 1090621099061 | above 98213558664 | above 445288090944 |
| 8 | dense | 50% | above 89149993576 | all | above 48411134622 | above 2728088657 |
| 8 | 2:4 | 0% | above 216059834642 | none | above 48824971102 | none |
| 8 | 2:4 | 15% | all | 702103532765 to 1023507555797 | all | 662486944092 to 1080221686140 |
| 8 | 2:4 | 25% | all | 351908828105 to 1090637040013 | all | above 348674090117 |
| 8 | 2:4 | 50% | all | all | all | all |

### Ties when the tree varies

For fixed p the cost difference is affine in r. Each fraction below is the exact tie. NRZ wins above it.
The 100% columns compare 27 or 29 raw bypass units and 20 tagged units with the always running root, whose cost is 4 + 2rL/P.
At 25% this makes the raw comparison reverse again near p = 1. The root costs more than the tagged bypass there.

| K | Live | Plain/G at 50% | Plain/G at 90% | Plain/G at 100% | Tagged/T at 50% | Tagged/T at 90% | Tagged/T at 100% |
|---|---|---|---|---|---|---|---|
| 4 | dense | 7045328/28593255 | 50924432/267284775 | 368/1237 | 6595088/27622425 | 39668432/258209625 | 256/1195 |
| 4 | 2:4 | 3207952/14367755 | 25256656/134307275 | 368/1237 | 2981712/13879925 | 19600656/129747125 | 256/1195 |
| 8 | dense | 5263548/24671525 | 198572948/1435882755 | 700/2461 | 14924484/71468225 | 148046948/1386483565 | 1344/7129 |
| 8 | 2:4 | 2308036/12366525 | 97221964/719731755 | 700/2461 | 2163316/11941075 | 71895964/694970565 | 1344/7129 |

For long homogeneous runs with negligible boundaries the exact tie is a/(a-d), where a and d are the endpoint differences.
With 25% tree, plain loses at both endpoints for both sizes. The dense tagged ties against T are 9440072/9611927 and 172930692/176445457.
At equal density, grouping zero tiles can remove a win. The sequence of root clock pulses changes with the grouping.

## Finite traces at 25% tree

Each stream starts at reset and has 4,000 tokens. Synchronous totals include initial input switching and one drain clock.
These are exact NRZ to gated ratios at λ = 1. The denominator uses the same metadata as the numerator.
ReLU percentages refer to independent zero activations. A block is four weights cleared together. The empty column counts whole skipped tiles.

| K | Workload | Empty | Plain/G | Tagged/T |
|---|---|---|---|---|
| 4 | 2:4 and ReLU 50% | 990 | 377515804/371300941 | 352113572/346478835 |
| 4 | 2:4 and ReLU 75% | 2260 | 212546416/218402425 | 192522000/199275271 |
| 4 | 2:4 and ReLU 90% | 3254 | 97328808/102120695 | 82182488/88250313 |
| 4 | 4-bit, ReLU 75% | 1268 | 274684907/279231401 | 259727125/264906711 |
| 4 | ReLU 50% | 235 | 594602233/571398889 | 567578951/544839831 |
| 4 | ReLU 75% | 1262 | 355070395/352343323 | 333360069/331265189 |
| 4 | ReLU 90% | 2672 | 33074692/34289375 | 149035884/156154021 |
| 4 | block 1x4 at 75%, ReLU 50% | 3023 | 170820469/176047911 | 151645771/158048857 |
| 4 | dense | 0 | 931333077/893183656 | 903030827/865321368 |
| 4 | weights 2:4 | 0 | 202428487/193200056 | 579991019/552747864 |
| 8 | 2:4 and ReLU 50% | 235 | 1311711977/1270882851 | 1224667511/1183839517 |
| 8 | 2:4 and ReLU 75% | 1289 | 199175840/202556317 | 546110576/556624469 |
| 8 | 2:4 and ReLU 90% | 2663 | 14129666/15317445 | 109840478/121117827 |
| 8 | 4-bit, ReLU 75% | 400 | 957885019/969469441 | 2722133855/2757044189 |
| 8 | ReLU 50% | 15 | 2001698495/1922638568 | 5729208787/5491885416 |
| 8 | ReLU 75% | 386 | 1277708607/1244907229 | 3608483123/3510221289 |
| 8 | ReLU 90% | 1659 | 675961594/698693097 | 1856248786/1926762533 |
| 8 | block 1x4 at 75%, ReLU 50% | 2376 | 639495263/671951375 | 1720280547/1821863795 |
| 8 | dense | 0 | 3200942829/3086398972 | 25930751/24973092 |
| 8 | weights 2:4 | 0 | 1996854029/1917871964 | 5715132729/5478029948 |

The separate transport simulation takes 300 tokens per workload after an initial zero.
Including glitches, dense plain/G costs 135349045/130664893 and 568172349/518225417 at four and eight lanes.
With 2:4 weights and 90% ReLU those ratios are 1385065/1430109 and 43253602/45607363.
Transport delays preserve arbitrarily short pulses. These examples do not determine a physical glitch crossover.

## Earlier four-phase dual-rail MAC

The file dualrail.json contains the four rows of energy.coeff from the original AsyncCore-ZeroSkip RESULTS.json.
The first two triples count core and encoder edges, weighted edges and extra Muller costs.
Each of the next three groups counts logic, register, input, flip-flop clock and gate clock transitions for baseline, gated and flagged CMOS.

The same h = 1 model uses 897/36 and 867/36 data loads per clock sink for gated and flagged.
The earlier design has a single lane and 16-bit accumulation. Compare crossover locations, since its operation count and width differ from this tile.

| Tree | Encoder vs gated | Free tags vs gated | Free tags on both |
|---|---|---|---|
| 0% | none | none | none |
| 15% | none | above 1098415530105 | above 1098460176644 |
| 25% | none | above 1097637494326 | above 1097715719680 |
| 50% | none | above 1095503992623 | above 1095682285779 |

The earlier design used 3,975 core cells and 327 encoder cells against 459 gated cells.
The turnaround at realistic whole-tile sparsity depends on distribution cost, traffic and the delay line.
None of these tables measures routed capacitance, leakage, short-circuit current, external metadata generation, source storage or physical frequency.
