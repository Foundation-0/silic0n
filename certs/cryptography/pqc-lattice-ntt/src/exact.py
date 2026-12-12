"""Exact CRT evaluation and multiplication in two degree-256 quotient rings."""

from dataclasses import dataclass
from functools import lru_cache
from math import isqrt

N = 256
# (root of unity, degree of each irreducible factor)
RINGS = {3329: (17, 2), 8380417: (1753, 1)}


def _parameters(q):
    if type(q) is not int or q not in RINGS:
        raise ValueError("unsupported modulus")
    return RINGS[q]


def _poly(a):
    if (type(a) not in (list, tuple) or len(a) != N
            or any(type(v) is not int for v in a)):
        raise ValueError("expected 256 integer coefficients")


def _reverse(i, size):
    return int(format(i, f"0{size.bit_length() - 1}b")[::-1], 2)


def primitive(root, order, q):
    """Exact order test for a power of two over a prime field."""
    _parameters(q)
    if (type(root) is not int or not 0 < root < q or type(order) is not int
            or order < 2 or order & (order - 1) or (q - 1) % order):
        return False
    return pow(root, order // 2, q) == q - 1 and pow(root, order, q) == 1


@dataclass(frozen=True)
class Plan:
    q: int
    degree: int
    factors: tuple
    twist: tuple
    untwist: tuple
    forward_stages: tuple
    inverse_stages: tuple


@lru_cache(maxsize=2, typed=True)
def plan(q):
    """Precompute a twist and a cyclic transform on each residue class."""
    z, d = _parameters(q)
    m = N // d
    factors = tuple(pow(z, 2 * _reverse(i, m) + 1, q) for i in range(m))
    twist = tuple(pow(z, j, q) for j in range(m))
    untwist = tuple(pow(m * t, -1, q) for t in twist)
    stages = []
    half = m // 2
    while half:
        stages.append(tuple(pow(z, j * (m // half), q) for j in range(half)))
        half //= 2
    reverse = tuple(tuple(pow(w, -1, q) for w in row) for row in reversed(stages))
    return Plan(q, d, factors, twist, untwist, tuple(stages), reverse)


def certify(q):
    """Check primality, root order, distinct irreducibles and their product."""
    z, d = _parameters(q)
    if any(q % i == 0 for i in range(2, isqrt(q) + 1)):
        raise ValueError("composite field modulus")
    m = N // d
    if not primitive(z, 2 * m, q):
        raise ValueError("wrong root order")
    factors = plan(q).factors
    if len(set(factors)) != m:
        raise ValueError("repeated factor")
    # Form the product in Y = X^d, with no reduction by the target polynomial.
    product = [1]
    for c in factors:
        if pow(c, m, q) != q - 1 or (d == 2 and pow(c, (q - 1) // 2, q) != q - 1):
            raise ValueError("invalid or reducible factor")
        product = [(x - c * y) % q for x, y in zip([0] + product, product + [0])]
    if product != [1] + [0] * (m - 1) + [1]:
        raise ValueError("factor product differs from X^256 + 1")
    return factors


def evaluate(a, q):
    """Slow specification by Horner evaluation modulo every X^d - c."""
    _poly(a)
    z, d = _parameters(q)
    m = N // d
    result = []
    for i in range(m):
        c = pow(z, 2 * _reverse(i, m) + 1, q)
        for k in range(d):
            value = 0
            for j in range(N - d + k, -1, -d):
                value = (value * c + a[j]) % q
            result.append(value)
    return result


def _forward(a, p):
    # Twisting by z^j converts evaluations at odd powers of z to a DFT at z^2.
    q, d = p.q, p.degree
    out = [0] * N
    for k in range(d):
        row = [(a[d * j + k] * w) % q for j, w in enumerate(p.twist)]
        for stage in p.forward_stages:
            half = len(stage)
            for start in range(0, len(row), 2 * half):
                for j, w in enumerate(stage, start):
                    u, v = row[j], row[j + half]
                    row[j] = (u + v) % q
                    row[j + half] = ((u - v) * w) % q
        out[k::d] = row
    return out


def _inverse(a, p):
    q, d = p.q, p.degree
    out = [0] * N
    for k in range(d):
        row = list(a[k::d])
        for stage in p.inverse_stages:
            half = len(stage)
            for start in range(0, len(row), 2 * half):
                for j, w in enumerate(stage, start):
                    u, v = row[j], row[j + half] * w
                    row[j] = (u + v) % q
                    row[j + half] = (u - v) % q
        out[k::d] = [v * w % q for v, w in zip(row, p.untwist)]
    return out


def _base(a, b, p):
    q = p.q
    if p.degree == 1:
        return [x * y % q for x, y in zip(a, b)]
    out = []
    for j, c in enumerate(p.factors):
        i = 2 * j
        out.append((a[i] * b[i] + c * a[i + 1] * b[i + 1]) % q)
        out.append((a[i] * b[i + 1] + a[i + 1] * b[i]) % q)
    return out


def ntt(a, q):
    _poly(a)
    return _forward(a, plan(q))


def intt(a, q):
    _poly(a)
    return _inverse(a, plan(q))


def basemul(a, b, q):
    _poly(a)
    _poly(b)
    return _base(a, b, plan(q))


def multiply(a, b, q):
    return intt(basemul(ntt(a, q), ntt(b, q), q), q)


def integer_product(a, b):
    """Schoolbook convolution folded with X^256 = -1 before reduction."""
    _poly(a)
    _poly(b)
    out = [0] * (2 * N)
    for i, x in enumerate(a):
        if x:
            for j, y in enumerate(b, i):
                out[j] += x * y
    return [out[i] - out[N + i] for i in range(N)]


def schoolbook(a, b, q):
    _parameters(q)
    return [x % q for x in integer_product(a, b)]
