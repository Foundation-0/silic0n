"""Verify timed operations against Python. Add --measure for local timings."""

import argparse
from pathlib import Path
import resource
from statistics import median
import sys
from time import perf_counter_ns

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "src"))

import exact
import native
from vectors import pairs


def time_per_row(run, batch, samples):
    durations = []
    repeats = 1
    while len(durations) < samples:
        start = perf_counter_ns()
        for _ in range(repeats):
            run()
        elapsed = perf_counter_ns() - start
        if elapsed < 20_000_000:
            repeats *= 2
            continue
        durations.append(elapsed / (repeats * batch))
    return median(durations)


def measure(lib, q, op, rows, samples):
    left, right = zip(*rows)
    a, b = native.pack(left), native.pack(right)
    output = (native.Word * len(a))()
    count = len(rows)
    fn = (exact.ntt, exact.intt, exact.basemul, exact.multiply)[op]

    def python_run():
        if op < 2:
            return [fn(x, q) for x in left]
        return [fn(x, y, q) for x, y in rows]

    expected = bytes(native.pack(python_run()))
    values = {}
    if samples:
        values["Python"] = time_per_row(python_run, count, samples)
    for isa in native.paths(lib):
        def c_run(path=isa):
            if lib.ntt_batch(q, path, op, count, a, b, output) != 0:
                raise RuntimeError("kernel failed")

        c_run()
        if bytes(output) != expected:
            raise ArithmeticError(f"output mismatch in {native.ISA[isa]}")
        if samples:
            values[native.ISA[isa]] = time_per_row(c_run, count, samples)
            if bytes(output) != expected:
                raise ArithmeticError("output changed during timing")
    for name, ns in values.items():
        print(f"{q:7} {native.OPERATIONS[op]:8} {name:9} {ns:10.1f} "
              f"{1000 / ns:9.4f} {values['Python'] / ns:9.2f} "
              f"{values['scalar'] / ns:9.4f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--measure", action="store_true")
    parser.add_argument("--batch", type=int, default=256)
    parser.add_argument("--samples", type=int, default=7)
    args = parser.parse_args()
    if not 1 <= args.batch <= 4096 or not 1 <= args.samples <= 101:
        parser.error("batch must be in 1..4096 and samples in 1..101")
    lib = native.load()
    count = args.batch if args.measure else 17
    print("batch", count, "paths", ", ".join(native.ISA[i] for i in native.paths(lib)))
    if args.measure:
        print("median of", args.samples, "samples per operation")
        print("      q op       path         ns/poly   Mpoly/s   xPython   xScalar")
    for q in exact.RINGS:
        # Use only dense, canonical random rows for throughput comparisons.
        pool = [(a, b) for name, a, b in pairs(q)
                if name.startswith("sample-") and int(name.split("-")[1]) % 3 == 0]
        rows = [pool[i % len(pool)] for i in range(count)]
        for op in range(4):
            measure(lib, q, op, rows, args.samples if args.measure else 0)
    if args.measure:
        peak = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
        print("peak RSS", peak // 1024 if sys.platform == "darwin" else peak, "KiB")
    else:
        print("All benchmark operations match the Python reference.")


if __name__ == "__main__":
    main()
