"""Median elapsed nanoseconds. End-to-end command times include process launch."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import CORPUS, FAST, PYTHON, PEAK, digest, need, run


def ratio(a, b):
    units = (100*a + b//2)//b
    return f"{units//100}.{units%100:02d}"


def main():
    raw = Path(CORPUS).read_bytes()
    jobs = [("corpus", [CORPUS], digest(raw))]
    for n in ("64", "256"):
        prefix = b"TAB_BENCH" + n.encode() + b" "
        (frame,) = [line[len(prefix):] for line in raw.splitlines(keepends=True) if line.startswith(prefix)]
        jobs.append((n, ["--bench", n], frame))
    print("C backend", run([FAST, "--backend"])[0].decode().strip())
    print("workload   Python ns      C ns     speedup     max KiB")
    for label, args, expected in jobs:
        samples = [[], []]
        peak = 0
        for repeat in range(4):
            for j, cmd in enumerate((PYTHON, [FAST])):
                data, elapsed, rss = run(cmd + args)
                need(data == expected, f"{label} parity")
                peak = max(peak, rss)
                if repeat:
                    samples[j].append(elapsed)
        py, c = (sorted(group)[1] for group in samples)
        print(f"{label:<10} {py:9d} {c:9d} {ratio(py,c):>9}x {peak:10d}")
        print("  samples", *samples)
    print("Python peak KiB", PEAK[PYTHON[0]], "C peak KiB", PEAK[FAST])


if __name__ == "__main__":
    main()
