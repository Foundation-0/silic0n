"""Deterministic challenge pairs. No cryptographic sampling is performed."""

import random
import sys
from pathlib import Path

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))

from exact import N


def pairs(q):
    high, low = 2**31 - 1, -(2**31)
    generator = random.Random(0x2560000 + q)
    ramp = list(range(N))
    yield "zero", [0] * N, ramp
    yield "unit", [1] + [0] * (N - 1), [-x for x in ramp]
    yield "wrap", [0] * (N - 1) + [1], [0, 1] + [0] * (N - 2)
    yield "maximum", [q - 1] * N, [q - 1] * N
    yield "negative", [-q + 1] * N, [q - 1, 1] * (N // 2)
    yield "int16", [-32768, 32767] * (N // 2), [32767, -32768] * (N // 2)
    yield "int32", [low, high] * (N // 2), [high] * N
    yield "minimum", [low] * N, [low] * N
    yield "ramp", ramp, [i * i - q for i in ramp]
    for i in range(24):
        start, stop = [(0, q), (-2, 3), (low, high + 1)][i % 3]
        a = [generator.randrange(start, stop) for _ in ramp]
        b = [generator.randrange(start, stop) for _ in ramp]
        yield f"sample-{i:02d}", a, b
