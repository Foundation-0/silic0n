"""Exhaustive Fourier minors for the additive uncertainty bound at prime orders."""

from hashlib import sha256
from itertools import combinations
from math import comb

PRIMES = (3, 5, 7, 11)
BASE = 1 << 32


def _modulus(p):
    # Evaluating t at BASE gives a ring map from Z[t]/Phi_p to Z/M.
    # A nonzero image proves nonvanishing. No field division modulo M is used.
    return (BASE**p - 1) // (BASE - 1)


def _representatives(p, supports):
    """Choose one sorted support per orbit of cyclic translations."""
    seen = set()
    for support in supports:
        if support not in seen:
            yield support
            for offset in range(p):
                seen.add(tuple(sorted((i + offset) % p for i in support)))


def _bareiss(matrix):
    """Fraction-free integer elimination, used only by the generator."""
    sign, divisor = 1, 1
    for i in range(len(matrix) - 1):
        if not matrix[i][i]:
            pivot = next((j for j in range(i + 1, len(matrix)) if matrix[j][i]), None)
            if pivot is None:
                return 0
            matrix[i], matrix[pivot] = matrix[pivot], matrix[i]
            sign = -sign
        row = matrix[i]
        for lower in matrix[i + 1:]:
            for j in range(i + 1, len(matrix)):
                lower[j], rem = divmod(lower[j] * row[i] - lower[i] * row[j], divisor)
                if rem:
                    raise ValueError("inexact elimination")
        divisor = row[i]
    return sign * matrix[-1][-1]


def _row(p, size, values):
    # Digest in lexicographic (row support, column support) order.
    digest = sha256()
    count = 0
    for value in values:
        if not 0 < value < _modulus(p):
            raise ValueError(f"invalid minor image at {p=}, {size=}")
        digest.update(value.to_bytes(4 * p, "big"))
        count += 1
    if count * (1 if size == p else p * p) != comb(p, size)**2:
        raise ValueError("incomplete translation orbits")
    return {"p": p, "size": size, "min_fourier_support": p + 1 - size,
            "minors": comb(p, size)**2, "representatives": count,
            "sha256": digest.hexdigest()}


def records():
    for p in PRIMES:
        for size in range(1, p + 1):
            reps = list(_representatives(p, combinations(range(p), size)))
            yield _row(p, size, (
                _bareiss([[BASE**((-r * c) % p) for c in cols] for r in rows]) % _modulus(p)
                for rows in reps for cols in reps
            ))


def _levels(p):
    """Expand every minor along its last row, including non-representatives."""
    modulus = _modulus(p)
    # Compute negative powers independently of the generator's exponent indexing.
    root = pow(BASE, -1, modulus)
    if root == 1 or pow(root, p, modulus) != 1:
        raise ValueError("wrong root order")
    matrix = [[pow(root, r * c, modulus) for c in range(p)] for r in range(p)]
    previous = {(): [1]}
    positions = {(): 0}
    for size in range(1, p + 1):
        supports = list(combinations(range(p), size))
        representatives = set(_representatives(p, supports))
        terms = [
            [(c, positions[cols[:j] + cols[j+1:]], (-1)**(size-1+j))
             for j, c in enumerate(cols)]
            for cols in supports
        ]
        sample = []
        checked = 0
        current = {}
        for rows in supports:
            entries = matrix[rows[-1]]
            cofactors = previous[rows[:-1]]
            determinants = [
                sum(sign * entries[c] * cofactors[index] for c, index, sign in column)
                % modulus for column in terms
            ]
            if 0 in determinants:
                raise ValueError(f"zero minor image at {p=}, {rows=}")
            checked += len(determinants)
            if rows in representatives:
                sample.extend(d for cols, d in zip(supports, determinants)
                              if cols in representatives)
            if rows[-1] < p - 1:
                current[rows] = determinants
        if checked != comb(p, size)**2:
            raise ValueError("missing support pair")
        yield _row(p, size, sample)
        previous = current
        positions = {s: i for i, s in enumerate(supports)}


def verify(rows):
    if len(rows) != sum(PRIMES):
        raise ValueError("missing minor sizes")
    index = 0
    for p in PRIMES:
        if any({(k * step) % p for k in range(p)} != set(range(p))
               for step in range(1, p)):
            raise ValueError("nontrivial subgroup")
        total = 0
        for expected in _levels(p):
            if expected != rows[index]:
                raise ValueError("minor certificate mismatch")
            total += expected["minors"]
            index += 1
        if total != comb(2 * p, p) - 1:
            raise ValueError("incomplete minor coverage")
    return {"primes": len(PRIMES), "nonzero_minors": sum(r["minors"] for r in rows),
            "bareiss_checks": sum(r["representatives"] for r in rows)}


def mutations(rows):
    for key, value in (("minors", 0), ("sha256", "0" * 64), ("min_fourier_support", 1)):
        try:
            verify([{**rows[0], key: value}, *rows[1:]])
        except ValueError:
            continue
        raise RuntimeError(f"accepted altered {key}")
    # A repeated row is a genuine singular minor, independent of its modulus.
    try:
        _row(3, 2, [_bareiss([[1, BASE], [1, BASE]])])
    except ValueError as exc:
        if "invalid minor image" in str(exc):
            return 4
        raise
    raise RuntimeError("singular minor accepted")
