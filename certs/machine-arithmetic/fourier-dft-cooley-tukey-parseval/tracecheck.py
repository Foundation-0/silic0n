"""Independent DFT certificate checker using only rational quadratic forms."""

from fractions import Fraction
from functools import lru_cache
from math import gcd


@lru_cache(maxsize=None)
def _ramanujan(n, j):
    # All nth roots split into disjoint sets of primitive dth roots, d | n.
    total = n if j % n == 0 else 0
    return total - sum(_ramanujan(d, j) for d in range(1, n) if n % d == 0)


def _zero(n, terms, label):
    # Sum |f(z)|^2 over all primitive nth roots z. This detects vanishing
    # without polynomial division, precomputed powers or a choice of embedding.
    f = {}
    for exponent, coefficient in terms:
        r = exponent % n
        f[r] = f.get(r, 0) + coefficient
    active = [(i, x) for i, x in f.items() if x]
    norm = sum(a * b * _ramanujan(n, i - j)
               for i, a in active for j, b in active)
    if norm != 0:
        raise ValueError(f"nonzero trace norm for {label} at N={n}")


def spectrum(row):
    n = row["n"]
    degree = sum(gcd(i, n) == 1 for i in range(n))
    poly = row["phi"]
    if len(poly) != degree + 1 or poly[-1] != 1:
        raise ValueError("invalid monic polynomial")
    _zero(n, enumerate(poly), "cyclotomic polynomial")
    x = list(map(Fraction, row["signal"]))
    y = [list(map(Fraction, bin_)) for bin_ in row["spectrum"]]
    if len(x) != n or len(y) != n or any(len(bin_) != degree for bin_ in y):
        raise ValueError("wrong spectrum dimensions")
    energy = sum(v * v for v in x)
    if energy != Fraction(row["input_energy"]):
        raise ValueError("incorrect rational energy")
    residual = [(0, -n * energy)]
    for k, coords in enumerate(y):
        terms = [(-i * k, v) for i, v in enumerate(x)]
        terms.extend((j, -c) for j, c in enumerate(coords))
        _zero(n, terms, "forward DFT")
        residual.extend((i - j, a * b) for i, a in enumerate(coords) if a
                        for j, b in enumerate(coords) if b)
    _zero(n, residual, "Parseval")
    for i, v in enumerate(x):
        inverse = [(i * k + j, c) for k, coords in enumerate(y)
                   for j, c in enumerate(coords) if c]
        _zero(n, [*inverse, (0, -n * v)], "inverse DFT")


def aliases(row):
    n = row["n"]
    k, high, fold = row["frequencies"]
    if len({k, high, fold}) != 3:
        raise ValueError("repeated frequency")
    for i in range(n):
        _zero(n, [(k * i, 1), (high * i, -1)], "complex alias")
        _zero(n, [(k * i, 1), (-k * i, 1), (fold * i, -1), (-fold * i, -1)],
              "cosine fold")
