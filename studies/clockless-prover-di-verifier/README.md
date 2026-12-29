# Checking a clockless multiply-accumulate tile

This hardware experiment for Foundation-0/silic0n tests whether a small checker can catch timing errors in eight parallel multipliers. It includes SystemVerilog, mapped gates and a simulator for engineers comparing clockless designs with a clocked tile.

The checker caught all 648 bad batches in 3,109 timing trials under a local wiring rule. Every branch of a signal inside one checker slice must arrive together. When the simulator delayed those branches independently, the checker sometimes accepted 128 for a true result of zero. Exact checking also cost more switching than clocked logic at every density tested.

## Reproduce the measurements

Use Python 3.10 or later, g++ with C++17 and Yosys 0.72. The sealed files used Python 3.12, GCC 16 and YoWASP Yosys 0.72.0.0.post1310. Put the matching executable on PATH or set `PROOFTILE_YOSYS` to its full path. Mapping and random permutations can vary across toolchains.

```sh
python3 -I -B run_all.py
sha256sum -c SHA256SUMS
```

The runner builds nine designs in temporary storage, compares both netlist formats byte for byte and repeats the logic, timing, energy and fault tests. It checks the results and the file list against the release. A pass requires the known failures to occur. The machine needs no GPU.

Use `python3 -I -B run_all.py --lean` to include Lean 4.37.1 and a fresh kernel replay. Set `PROOFTILE_JOBS` to limit concurrent synthesis and simulation processes. The maintainer option `--write` replaces the netlists and results. It leaves the checksum file untouched.

## What the tile does

A token holds eight pairs of unsigned bytes. The prover adds their products and offers a 31-bit row total. It signals new data by toggling a request and skips empty tokens. A separate arithmetic circuit checks the result. Each of its 31 slices stores a digit and exchanges signals with a neighbour.

The test driver saves the proposed result, supplies the checker with independent inputs and decides whether to release that same value. It can check every row or combine rows into one weighted sum. The faster batch test can miss cancelling errors. On a rejection the driver uses the checker to compute the rows again.

The mapped tile includes capture cells and both arithmetic circuits. The driver, input retention, control of release, timeout, recovery scheduling and preparation of the weighted inputs run outside the tile. An implementation would need to supply those functions and account for their cost.

## Read the evidence

* [Findings](FINDINGS.md) compares counts, switching and failures. [Design and proofs](DESIGN_AND_PROOFS.md) describes the interfaces, cost model and timing tests.
* [Theorems and Lean coverage](THEOREM_AND_LEAN_BLUEPRINT.md) states the assumptions of each proof. [Results](RESULTS.json) records exact fractions, seeds for false accepts and the counts for each delay distribution.

* `flow.py` maps the RTL. `formal.py` checks the mapped logic with the Yosys Boolean solver. `hazard.py` enumerates the possible gate orders in a slice. `theory_bounds.py` checks the discrete bounds.

* `bench.py` connects the mapped pins to `sim.cpp`. Run `python3 -I -B torture.py controls` to reproduce the false accepts alone. `energy.py` separates measured transitions from estimates for large batches.
