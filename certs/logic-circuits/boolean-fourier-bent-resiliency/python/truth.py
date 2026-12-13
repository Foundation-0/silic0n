"""Check every function record directly from the definitions, without butterflies."""

import json
from fractions import Fraction
from functools import cache
from itertools import product
from math import isqrt
from operator import mul
from pathlib import Path


def require(condition, identity):
    if not condition:
        raise ArithmeticError(identity)


def mm(point):
    """Increment the high half by rippling a carry from its low end."""
    m = len(point) // 2
    y = point[m:]
    successor = [bit ^ int(all(y[:i])) for i, bit in enumerate(y)]
    return (sum(map(mul, point[:m], successor)) + all(y)) % 2


def catalog():
    for n in range(2, 9):
        if n == 3:
            for h, bits in enumerate(product((0, 1), repeat=8)):
                yield n, f"table-{h}", list(reversed(bits))
            continue
        points = [p[::-1] for p in product((0, 1), repeat=n)]
        yield n, "zero", [0 for _ in points]
        yield n, "one", [1 for _ in points]
        yield n, "dictator", [p[0] for p in points]
        yield n, "anti", [1 - p[0] for p in points]
        yield n, "parity", [sum(p) % 2 for p in points]
        yield n, "and", [int(all(p)) for p in points]
        yield n, "majority", [int(sum(p) > n // 2) for p in points]
        yield n, "quadratic", [sum(map(mul, p[::2], p[1::2])) % 2 for p in points]
        if n >= 4:
            yield n, "immune", [(p[0] ^ p[1]) * (p[2] ^ p[3]) for p in points]
            for k in range(2, n - 1):
                yield n, f"resilient-{k}", [(sum(p[:k]) + all(p[k:])) % 2 for p in points]
        if n % 2 == 0:
            yield n, "mm", [mm(p) for p in points]


@cache
def characters(size):
    return [[(-1) ** (a & x).bit_count() for x in range(size)] for a in range(size)]


def walsh(values):
    return [sum(map(mul, row, values)) for row in characters(len(values))]


def subset_parities(bits):
    result = []
    for mask in range(len(bits)):
        value, sub = bits[0], mask
        while sub:
            value ^= bits[sub]
            sub = (sub - 1) & mask
        result.append(value)
    return result


def degree(anf):
    return max((u.bit_count() for u, c in enumerate(anf) if c), default=0)


def distance(signs):
    # Each character and its negative give complementary Hamming distances.
    size = len(signs)
    best = size
    for linear in characters(size):
        d = sum(x != y for x, y in zip(signs, linear))
        best = min(best, d, size - d)
    return best


def immunity(bits, n):
    """Condition on each assignment to each subset, in order of increasing size."""
    ones = sum(bits)
    for fixed in sorted(range(1, len(bits)), key=int.bit_count):
        counts = [0] * len(bits)
        for x, bit in enumerate(bits):
            counts[x & fixed] += bit
        t = fixed.bit_count()
        for y, count in enumerate(counts):
            if y & fixed == y and count * (1 << t) != ones:
                return t - 1
    return n


def pair(ratio):
    return [ratio.numerator, ratio.denominator]


def derive(n, name, truth):
    size = 1 << n
    domain = range(size)
    signs = [(-1) ** bit for bit in truth]
    w = walsh(signs)
    squares = [v * v for v in w]
    energy = sum(squares)
    require(energy == size * size, "Parseval")
    require(walsh(w) == [size * s for s in signs], "Walsh inversion")
    ac = [sum(signs[x] * signs[x ^ s] for x in domain) for s in domain]
    require(walsh(ac) == squares, "Wiener-Khinchin")
    anf = subset_parities(truth)
    deg = degree(anf)
    require(subset_parities(anf) == truth, "ANF inversion")

    peak = max(map(abs, w))
    nl = distance(signs)
    require(2 * nl == size - peak, "affine distance")
    require(peak ** 2 >= size and all(v % 2 == 0 for v in w), "Parseval ceiling")
    if n % 2:
        root = isqrt(size)
        require(root ** 2 < size < (root + 1) ** 2 and peak > root, "odd obstruction")

    balanced = sum(signs) == 0
    bent = all(v == size for v in squares)
    require(bent == (peak ** 2 == size) == (ac[1:] == [0] * (size - 1)), "flatness")
    dual = None
    if bent:
        amplitude = 1 << (n // 2)
        require(n % 2 == 0 and abs(w[0]) == amplitude and not balanced, "bent bias")
        dual = [int(v < 0) for v in w]
        dual_w = walsh([(-1) ** bit for bit in dual])
        require(dual_w == [amplitude * s for s in signs], "dual flatness and inversion")
        bound = max(2, n // 2)
        require(max(deg, degree(subset_parities(dual))) <= bound, "Rothaus degree")
    if name == "mm" or (name == "quadratic" and n % 2 == 0):
        require(bent, "bent construction")

    ci = immunity(truth, n)
    support = [a.bit_count() for a in range(1, size) if w[a]]
    require(ci == min(support, default=n + 1) - 1, "correlation immunity")
    require(ci + deg <= n, "Siegenthaler")
    if balanced:
        if ci == n - 1:
            require(deg == 1 and abs(w[-1]) == size, "parity or its complement")
        else:
            require(ci + deg <= n - 1, "balanced Siegenthaler")
    if name.startswith("resilient-"):
        k = int(name.split("-")[1])
        require(balanced and ci == k - 1 and deg == n - k, "resilient family")
    if name == "immune":
        require(not balanced and ci == 1 and deg == 2, "immune family")

    influences = []
    for i in range(n):
        flip = 1 << i
        changes = sum(truth[x] != truth[x ^ flip] for x in domain)
        influences.append(Fraction(changes, size))
        require(changes * size == sum(squares[a] for a in domain if a & flip),
                "coordinate influence")
    total = sum(influences)
    variance = Fraction(4 * sum(truth) * truth.count(0), energy)
    gap = total - variance
    weighted = sum(a.bit_count() * squares[a] for a in domain)
    surplus = sum((a.bit_count() - 1) * squares[a] for a in range(1, size))
    require(total * energy == weighted, "total influence")
    require(variance == 1 - Fraction(w[0], size) ** 2, "variance")
    require(gap * energy == surplus >= 0, "Poincare surplus")
    simple = all(bit == truth[0] for bit in truth) or any(
        all(truth[x] == (truth[0] ^ ((x >> i) & 1)) for x in domain) for i in range(n))
    require((gap == 0) == simple, "Poincare equality")

    # At correlation 1/2 a coordinate flips with probability 1/4.
    stability = Fraction(sum(3 ** (n - s.bit_count()) * ac[s] for s in domain),
                         size * 4 ** n)
    require(stability * energy == sum(Fraction(squares[a], 1 << a.bit_count())
                                      for a in domain), "noise stability")
    require(variance / 2 <= 1 - stability <= total / 2, "noise bounds")

    return dict(n=n, name=name, truth=truth, walsh=w, energy=energy, peak=peak,
                nonlinearity=nl, autocorrelation=ac, anf=anf, degree=deg, bent=bent,
                dual=dual, balanced=balanced, ci=ci, resilience=ci if balanced else -1,
                influences=list(map(pair, influences)), total=pair(total),
                variance=pair(variance), gap=pair(gap), weighted=weighted,
                surplus=surplus, stability=pair(stability))


class Corrupt(ValueError):
    """The submitted certificate differs from the independent calculation."""


def encode(row):
    return (json.dumps(row, sort_keys=True, separators=(",", ":")) + "\n").encode("ascii")


def verify(lines, cases):
    if len(lines) != len(cases):
        raise Corrupt("wrong number of function records")
    bent = tight = 0
    for i, (raw, case) in enumerate(zip(lines, cases), 1):
        expected = derive(*case)
        # Compare canonical bytes, so true, 1 and 1.0 cannot be interchanged.
        if raw != encode(expected):
            raise Corrupt(f"functions.jsonl line {i}, n={case[0]} {case[1]}")
        bent += expected["bent"]
        tight += expected["gap"][0] == 0
    return bent, tight


def change(value):
    if isinstance(value, list):
        return [change(value[0]), *value[1:]]
    if isinstance(value, bool):
        return not value
    if isinstance(value, str):
        return value + "!"
    return value ^ 1


def faults(lines):
    # Change every field of a bent certificate, including its dual.
    i = next(i for i, raw in enumerate(lines) if json.loads(raw)["name"] == "mm")
    row = json.loads(lines[i])
    for key, value in row.items():
        yield lines[:i] + [encode({**row, key: change(value)})] + lines[i + 1:]
    first = json.loads(lines[0])
    for patch in ({"n": 2.0}, {"bent": 0}, {"truth": [False] * 4}, {"total": [0, 2]},
                  {"dual": []}, {"extra": 0}, {"walsh": first["walsh"][:-1]}):
        yield [encode({**first, **patch}), *lines[1:]]
    yield [b'{"n":2,' + lines[0][1:], *lines[1:]]
    yield [lines[1], lines[0], *lines[2:]]
    yield [lines[1], *lines[1:]]
    yield lines[:-1]
    yield lines + [lines[0]]
    yield [*lines[:-1], lines[-1].rstrip()]


def main():
    path = Path(__file__).resolve().parents[1] / "data" / "functions.jsonl"
    lines = path.read_bytes().splitlines(keepends=True)
    cases = list(catalog())
    bent, tight = verify(lines, cases)
    rejected = 0
    for mutant in faults(lines):
        try:
            verify(mutant, cases)
        except Corrupt:
            rejected += 1
        else:
            raise RuntimeError(f"surviving fault {rejected + 1}")
    print(f"functions={len(cases)} bent={bent} Poincare_equalities={tight} "
          f"mutations_rejected={rejected}")


if __name__ == "__main__":
    main()
