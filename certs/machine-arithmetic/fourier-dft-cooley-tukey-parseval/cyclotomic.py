"""Exact DFT over Q[t]/Phi_n. Coordinates run from t^0 to t^(phi(n)-1)."""

from copy import deepcopy
from fractions import Fraction
from functools import lru_cache
from itertools import combinations
import json


def _require(condition, reason):
    if not condition:
        raise ValueError(reason)


def _divide(poly, monic):
    """Monic long division with a fixed-width remainder."""
    d = len(monic) - 1
    work = list(poly) + [0] * max(0, d - len(poly))
    quotient = [0] * (len(work) - d)
    for j in range(len(quotient) - 1, -1, -1):
        c = work[j + d]
        if c:
            quotient[j] = c
            for i, a in enumerate(monic):
                if a:
                    work[j + i] -= c * a
    return tuple(quotient), tuple(work[:d])


@lru_cache(maxsize=None)
def _phi(n):
    # Factor t^n - 1 by removing the polynomials for proper divisors.
    poly = (-1,) + (0,) * (n - 1) + (1,)
    for d in range(1, n):
        if n % d == 0:
            poly, rem = _divide(poly, _phi(d))
            _require(not any(rem), "inexact cyclotomic division")
    return poly


def _rational(q):
    _require(type(q) in (int, Fraction), "expected an integer or Fraction")


class Cyclotomic:
    def __init__(self, n):
        _require(type(n) is int and n >= 2, "invalid order")
        self.n = n
        self.modulus = _phi(n)
        self.degree = len(self.modulus) - 1
        self.zero = (0,) * self.degree
        self.one = self.scalar(1)
        powers = [self.one]
        for _ in range(n):
            powers.append(_divide((0,) + powers[-1], self.modulus)[1])
        _require(powers.pop() == self.one and len(set(powers)) == n,
                 "t must have exact order n")
        self.powers = tuple(powers)
        self._sparse = [tuple((i, c) for i, c in enumerate(z) if c) for z in powers]

    def scalar(self, q):
        _rational(q)
        return (q,) + self.zero[1:]

    def _element(self, a):
        _require(len(a) == self.degree, "wrong number of field coordinates")
        for c in a:
            _rational(c)

    def add(self, a, b):
        self._element(a)
        self._element(b)
        return tuple(x + y for x, y in zip(a, b))

    def mul(self, a, b):
        self._element(a)
        self._element(b)
        poly = [0] * (2 * self.degree - 1)
        for i, x in enumerate(a):
            if x:
                for j, y in enumerate(b):
                    if y:
                        poly[i + j] += x * y
        return _divide(poly, self.modulus)[1]

    def sum_powers(self, terms):
        """Sum (rational coefficient, signed exponent of t) pairs."""
        out = list(self.zero)
        for q, exponent in terms:
            _rational(q)
            _require(type(exponent) is int, "noninteger exponent")
            if q:
                for i, c in self._sparse[exponent % self.n]:
                    out[i] += q * c
        return tuple(out)

    def conjugate(self, a):
        self._element(a)
        return self.sum_powers((c, -j) for j, c in enumerate(a) if c)

    def energy(self, vector):
        result = self.zero
        for a in vector:
            result = self.add(result, self.mul(a, self.conjugate(a)))
        return result

    def dft(self, vector, inverse=False):
        """Forward kernel t^(-ik). The inverse uses t^(ik)/n."""
        _require(len(vector) == self.n, "wrong transform length")
        terms = []
        for i, a in enumerate(vector):
            self._element(a)
            terms.extend((c, j, i) for j, c in enumerate(a) if c)
        out = []
        for k in range(self.n):
            step = k if inverse else -k
            z = self.sum_powers((c, j + step * i) for c, j, i in terms)
            out.append(tuple(Fraction(c, self.n) for c in z) if inverse else z)
        return out


_ORDERS = range(2, 17)
_ALIAS_ORDERS = (*range(3, 17), 64)


def _signal(n):
    return [Fraction((7 * j + 3) % 13 - 6, j + 2) if j % 3 != 1 else Fraction()
            for j in range(n)]


def _support(field, vector):
    return [i for i, a in enumerate(vector) if a != field.zero]


def _spectrum_row(field, spectrum):
    n = field.n
    x = _signal(n)
    return {
        "n": n, "phi": list(field.modulus), "signal": list(map(str, x)),
        "spectrum": [list(map(str, z)) for z in spectrum],
        "input_energy": str(sum(q * q for q in x)),
        "supports": [sum(map(bool, x)), len(_support(field, spectrum))],
        "combs": [[d, n // d] for d in range(1, n + 1) if n % d == 0],
    }


def _alias_row(n):
    k = 5 if n == 64 else (n - 1) // 2
    return {"n": n, "frequencies": [k, k + 3 * n, n - k],
            "complex_matches": n, "cosine_matches": n}


def records():
    for n in _ORDERS:
        field = Cyclotomic(n)
        yield _spectrum_row(field, field.dft([field.scalar(q) for q in _signal(n)]))
    for n in _ALIAS_ORDERS:
        yield _alias_row(n)


def _matvec(field, matrix, x):
    out = []
    for row in matrix:
        total = field.zero
        for a, b in zip(row, x):
            if a != field.zero and b != field.zero:
                total = field.add(total, field.mul(a, b))
        out.append(total)
    return out


def _matmul(field, left, right):
    columns = [_matvec(field, left, col) for col in zip(*right)]
    return [list(row) for row in zip(*columns)]


def _check_matrices(field, matrix):
    indices = range(field.n)
    adjoint = [[field.conjugate(z) for z in row] for row in zip(*matrix)]
    square = _matmul(field, matrix, matrix)
    gram = _matmul(field, adjoint, matrix)
    fourth = _matmul(field, square, square)
    for i in indices:
        for j in indices:
            _require(gram[i][j] == field.scalar(field.n if i == j else 0), "Gram matrix")
            flip = (i + j) % field.n == 0
            _require(square[i][j] == field.scalar(field.n if flip else 0), "reversal")
            _require(fourth[i][j] == field.scalar(field.n ** 2 if i == j else 0), "fourth power")


def _check_signal(field, x, energy, expected=None):
    spectrum = field.dft(x)
    if expected is not None:
        _require(spectrum == expected, "DFT disagrees with matrix product")
    _require(field.dft(spectrum, inverse=True) == x, "inverse DFT")
    _require(field.energy(x) == energy, "input energy")
    _require(field.energy(spectrum) == field.mul(field.scalar(field.n), energy), "Parseval")
    time = _support(field, x)
    freq = _support(field, spectrum)
    gap = len(time) * len(freq) - field.n
    _require(time and gap >= 0, "support product")

    # For s nonzero terms v_i = x_i t^(-ik), the pairwise squared
    # differences sum to s sum |v_i|^2 - |sum v_i|^2. Summing over
    # nonzero frequencies gives (s |supp X| - n) ||x||^2 by Parseval.
    total = field.zero
    for k in freq:
        terms = [field.mul(x[i], field.powers[-i * k % field.n]) for i in time]
        differences = (tuple(u - v for u, v in zip(a, b)) for a, b in combinations(terms, 2))
        total = field.add(total, field.energy(differences))
    _require(total == field.mul(field.scalar(gap), energy), "support gap sum of squares")
    return len(time), len(freq)


def certify_support(signal):
    """Return (time support size, frequency support size) after exact checks.

    Accept a nonzero iterable of at least two int or Fraction samples.
    Raise ValueError on invalid samples or failed identities. Explicit sums of
    squared differences over all active pairs favour small transform orders.
    """
    values = tuple(signal)
    for q in values:
        _rational(q)
    _require(len(values) >= 2 and any(values), "expected a nonzero signal of length >= 2")
    field = Cyclotomic(len(values))
    energy = field.scalar(sum(q * q for q in values))
    return _check_signal(field, [field.scalar(q) for q in values], energy)


def _check_combs(field, combs):
    for d, spacing in combs:
        x = [field.one if i % spacing == 0 else field.zero for i in range(field.n)]
        expected = [field.scalar(d if k % d == 0 else 0) for k in range(field.n)]
        _require(field.dft(x) == expected, "comb spectrum")
        _require(len(_support(field, x)) == d and len(_support(field, expected)) == spacing,
                 "comb support sizes")


def _check_indicators(field):
    # Gray-code order toggles one column of the Vandermonde matrix at a time.
    n = field.n
    spectrum = [list(field.zero) for _ in range(n)]
    weight = 0
    for step in range(1, 1 << n):
        i = (step & -step).bit_length() - 1
        sign = 1 if (step ^ (step >> 1)) & (1 << i) else -1
        weight += sign
        for k, z in enumerate(spectrum):
            for j, c in field._sparse[-i * k % n]:
                z[j] += sign * c
        _require(weight * sum(map(any, spectrum)) >= n, "indicator support product")
    return (1 << n) - 1


def _check_alias(field, row):
    def samples(k):
        # Reduce t^k directly. No index reduction modulo n in this construction.
        root = _divide((0,) * k + (1,), field.modulus)[1]
        seq = [field.one]
        for _ in range(1, field.n):
            seq.append(field.mul(seq[-1], root))
        return seq

    def twice_real(z):
        return field.add(z, field.conjugate(z))

    k, high, fold = row["frequencies"]
    _require(0 < 2 * k < field.n and high == k + 3 * field.n and fold == field.n - k,
             "alias frequencies")
    low, high, fold = map(samples, (k, high, fold))
    _require(low == high and low != fold, "complex alias")
    _require(list(map(twice_real, low)) == list(map(twice_real, fold)), "cosine alias")


def _match(row, expected):
    _require(json.dumps(row, sort_keys=True) == json.dumps(expected, sort_keys=True),
             "cyclotomic record mismatch")


def _check_order(n, row):
    field = Cyclotomic(n)
    matrix = [[field.powers[-i * k % n] for i in range(n)] for k in range(n)]
    x = [field.scalar(q) for q in _signal(n)]
    spectrum = _matvec(field, matrix, x)
    _match(row, _spectrum_row(field, spectrum))
    _check_matrices(field, matrix)
    for i, z in enumerate(field.powers):
        _require(field.conjugate(z) == field.powers[-i], "conjugate root")
    energy = field.scalar(Fraction(row["input_energy"]))
    _check_signal(field, x, energy, spectrum)
    phased = [field.mul(a, field.powers[i]) for i, a in enumerate(x)]
    # Modulating by t^i shifts the spectrum by exactly one bin.
    _check_signal(field, phased, energy, spectrum[-1:] + spectrum[:-1])
    _check_combs(field, row["combs"])
    return _check_indicators(field) if n <= 12 else 0


def verify(rows):
    _require(isinstance(rows, list) and len(rows) == len(_ORDERS) + len(_ALIAS_ORDERS),
             "cyclotomic row count")
    indicators = combs = 0
    for n, row in zip(_ORDERS, rows):
        indicators += _check_order(n, row)
        combs += len(row["combs"])
    for n, row in zip(_ALIAS_ORDERS, rows[len(_ORDERS):]):
        _match(row, _alias_row(n))
        _check_alias(Cyclotomic(n), row)
    # Opposite pulses separated by three samples cancel when n divides 3k.
    pulse = (Fraction(2, 3), 0, 0, Fraction(-2, 3))
    for n in (6, 18):
        _require(certify_support(pulse + (0,) * (n - 4)) == (2, n - 3), "pulse pair")
    return {"orders": len(_ORDERS), "matrix_entries": 3 * sum(n * n for n in _ORDERS),
            "support_examples": 2,
            "signals": 2 * len(_ORDERS), "combs": combs, "indicators": indicators,
            "alias_pairs": 2 * len(_ALIAS_ORDERS), "alias_samples": 2 * sum(_ALIAS_ORDERS)}


def mutations(rows):
    """Reject corrupted claims, a damaged matrix entry and an invalid frequency."""
    row = rows[_ORDERS.index(8)]
    tests = [
        lambda: verify(rows[:-1]),
        lambda: certify_support([0, 0]),
        lambda: certify_support([1]),
        lambda: certify_support([1, 0.5]),
    ]
    altered = deepcopy(row)
    altered["n"] += 1
    altered["phi"][0] *= -1
    altered["signal"][0] = "0"
    altered["spectrum"][1][2] = str(Fraction(row["spectrum"][1][2]) + 1)
    altered["input_energy"] = str(Fraction(row["input_energy"]) + 1)
    altered["supports"][0] += 1
    altered["combs"].pop()
    for key, value in altered.items():
        bad = dict(row)
        bad[key] = value
        tests.append(lambda bad=bad: _check_order(8, bad))

    field = Cyclotomic(8)
    matrix = [[field.powers[-i * k % 8] for i in range(8)] for k in range(8)]
    rotated = matrix[1:] + matrix[:1]  # Unchanged Gram matrix, broken reversal.
    matrix = deepcopy(matrix)
    matrix[1][3] = field.one
    tests.append(lambda: _check_matrices(field, matrix))
    tests.append(lambda: _check_matrices(field, rotated))
    tests.append(lambda: _check_combs(field, [[3, 2]]))
    for index in range(3):
        alias = deepcopy(rows[-1])
        alias["frequencies"][index] += 1
        tests.append(lambda alias=alias: _check_alias(Cyclotomic(64), alias))
    for test in tests:
        try:
            test()
        except ValueError:
            continue
        raise ValueError("undetected cyclotomic mutation")
    return len(tests)
