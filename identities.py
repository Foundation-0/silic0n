"""Check the algebra behind the bounds in the polynomial ring over Z.

These checks establish identities. The signs of the individual terms follow
from the input intervals and the defining inequalities for Euclidean division.
"""

from itertools import chain


class _Poly:
    """Each monomial is a sorted tuple of variable names, with () for one."""

    def __init__(self, terms):
        coefficients = {}
        for monomial, coefficient in terms:
            coefficients[monomial] = coefficients.get(monomial, 0) + coefficient
        self.terms = {m: c for m, c in coefficients.items() if c}

    def __add__(self, other):
        return _Poly(chain(self.terms.items(), _poly(other).terms.items()))

    def __mul__(self, other):
        right = _poly(other).terms.items()
        return _Poly((tuple(sorted(a + b)), c * d)
                     for a, c in self.terms.items() for b, d in right)

    def __sub__(self, other):
        return self + (-1) * other

    def __rsub__(self, other):
        return _poly(other) - self

    __radd__ = __add__
    __rmul__ = __mul__


def _poly(value):
    return _Poly([((), value)]) if isinstance(value, int) else value


def _symbols(names):
    return (_Poly([((name,), 1)]) for name in names.split())


def verify() -> int:
    """Expand both sides and reject any non-zero difference coefficient."""
    count = 0

    def check(name, left, right):
        nonlocal count
        residual = (left - right).terms
        if residual:
            raise ValueError(f"{name} has residual {residual}")
        count += 1

    # The inverse and division equations occur as factors that vanish.
    N, R, T, np, c, d, inv, e, m, t = _symbols("N R T np c d inv e m t")
    check("divisibility", T + (T * np - d * R) * N,
          R * (T * c - d * N) + T * (N * np + 1 - c * R))
    check("congruence", t - T * inv,
          inv * (R * t - T - m * N) - t * (R * inv - 1 - e * N)
          + N * (m * inv - t * e))
    gap = 2 * N * R - (T + m * N)
    check("standard range", gap, (R * N - T) + (R - m) * N)
    check("extended range", gap, ((R + 1) * N - T) + (R - 1 - m) * N)
    check("largest raw output", R * N + N - R + (R - 1) * N, (2 * N - 1) * R)
    check("first failure", (R + 1) * N + (R - 1) * N, 2 * N * R)

    a, b, A, B = _symbols("a b A B")
    product = (a * R - A * N) * (b * R - B * N)
    check("domain product", R * (t - a * b * R),
          (R * t - product - m * N) + N * (m + A * B * N - (a * B + b * A) * R))

    # Set the discarded part to zero for the full reciprocal product.
    x, M, mu, q, low, u = _symbols("x M mu q low u")
    for kind, loss, limit in (("full", 0, 2), ("truncated", low, 3)):
        H = x - loss
        total = loss * M + H * d + u * N
        check(kind + " remainder", M * (x - q * N),
              total + H * (M - mu * N - d) + N * (H * mu - q * M - u))
        slack = (M - H) * d + M * (N - d) + (M - u) * N
        if kind == "truncated":
            slack += M * (N - loss)
        check(kind + " upper gap", limit * N * M - total, slack)

    # For z a power of two, D is the value of the leading binary limb.
    z, = _symbols("z")
    D = 4 * z * z
    N, M, mu, j = D + z, 4 * D * D, 4 * (D - z), 4 * z - 1
    check("family reciprocal", M, mu * N + D)
    check("full sharpness", M - 1 - (mu - 1) * N, 2 * N - z - 1)
    x = M - (j - 1) * D - 1
    check("discarded part", x, (4 * D - j) * D + D - 1)
    check("truncated quotient", (4 * D - j) * mu, (mu - j) * 4 * D + 4 * (D - z))
    check("truncated sharpness", x - (mu - j) * N, 3 * N - 4 * z - 1)
    check("second correction", N - 4 * z - 1, (z - 1) * (4 * z + 1))
    return count
