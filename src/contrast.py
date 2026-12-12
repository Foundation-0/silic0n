"""Deliberately inexact binary64 convolution for comparison only."""

import math
import sys
from pathlib import Path

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))

from exact import N, integer_product, multiply

Q = 8380417


def inputs():
    a = [Q - 1] * N
    b = [Q - 1] * N
    # Make the largest coefficient odd without leaving the canonical range.
    a[0] -= 1
    b[-1] -= 1
    return a, b


def _fft(values, sign):
    size = len(values)
    if size == 1:
        return values
    evens = _fft(values[::2], sign)
    odds = _fft(values[1::2], sign)
    out = [0j] * size
    for j, (u, v) in enumerate(zip(evens, odds)):
        theta = sign * math.tau * j / size
        t = complex(math.cos(theta), math.sin(theta)) * v
        out[j] = u + t
        out[j + size // 2] = u - t
    return out


def fft_product(a, b):
    """Zero-pad to 512, convolve, fold, then round to nearest integer."""
    if len(a) != N or len(b) != N:
        raise ValueError("expected two degree-255 or lower coefficient vectors of length 256")
    if sys.float_info.radix != 2 or sys.float_info.mant_dig != 53:
        raise ArithmeticError("binary64 arithmetic required")
    left = _fft([complex(x) for x in a] + [0j] * N, -1)
    right = _fft([complex(x) for x in b] + [0j] * N, -1)
    values = _fft([x * y for x, y in zip(left, right)], 1)
    return [round((values[i].real - values[N + i].real) / (2 * N)) for i in range(N)]


def measure():
    a, b = inputs()
    raw = integer_product(a, b)
    residues = [v % Q for v in raw]
    fft = fft_product(a, b)
    ntt = multiply(a, b, Q)
    if raw[-1] <= 2**53 or raw[-1] % 2 == 0 or int(float(raw[-1])) == raw[-1]:
        raise ArithmeticError("the witness must exceed exact binary64 precision")
    bad = [i for i in range(N) if fft[i] % Q != residues[i]]
    if N - 1 not in bad or ntt != residues:
        raise ArithmeticError("expected a corrupted FFT endpoint and exact NTT")
    return raw[-1], fft[-1], bad
