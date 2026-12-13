"""Construct deterministic certificates. The default operation only compares bytes."""
import argparse
from fractions import Fraction
from hashlib import sha256
import json
from math import comb, isqrt
from pathlib import Path
import struct


ROOT = Path(__file__).resolve().parents[1]


def drift_families(n):
    size = 1 << n
    yield "and", [int(x == size - 1) for x in range(size)]
    yield "majority", [int(2 * x.bit_count() > n) for x in range(size)]
    even = sum(1 << i for i in range(0, n, 2))
    yield "quadratic", [(x & (x >> 1) & even).bit_count() & 1 for x in range(size)]


def catalog(n):
    size = 1 << n
    if n == 3:
        for h in range(1 << size):
            yield f"table-{h}", [(h >> x) & 1 for x in range(size)]
        return

    points = range(size)
    yield "zero", [0] * size
    yield "one", [1] * size
    yield "dictator", [x & 1 for x in points]
    yield "anti", [1 ^ (x & 1) for x in points]
    yield "parity", [x.bit_count() & 1 for x in points]
    yield from drift_families(n)
    if n >= 4:
        yield "immune", [((x ^ (x >> 1)) & ((x >> 2) ^ (x >> 3))) & 1 for x in points]
        for k in range(2, n - 1):
            low = (1 << k) - 1
            yield f"resilient-{k}", [
                ((x & low).bit_count() & 1) ^ int((x | low) == size - 1) for x in points
            ]
    if n % 2 == 0:
        half = 1 << (n // 2)
        yield "mm", [
            ((a & ((y + 1) % half)).bit_count() & 1) ^ int(y == half - 1)
            for y in range(half) for a in range(half)
        ]


def walsh(values):
    a = list(values)
    k = 1
    while k < len(a):
        for base in range(0, len(a), 2 * k):
            for i in range(base, base + k):
                x, y = a[i], a[i + k]
                a[i], a[i + k] = x + y, x - y
        k *= 2
    return a


def mobius(truth):
    a = truth.copy()
    k = 1
    while k < len(a):
        for i in range(len(a)):
            if i & k:
                a[i] ^= a[i ^ k]
        k *= 2
    return a


def ratio(q):
    return [q.numerator, q.denominator]


def certificate(n, name, truth):
    size = len(truth)
    norm = size * size
    w = walsh(1 - 2 * b for b in truth)
    squares = [c * c for c in w]
    inverse = walsh(squares)
    if any(v % size for v in inverse):
        raise ArithmeticError("nonintegral autocorrelation")
    ac = [v // size for v in inverse]
    anf = mobius(truth)
    degree = max((a.bit_count() for a, bit in enumerate(anf) if bit), default=0)
    peak = max(map(abs, w))
    bent = all(s == size for s in squares)
    ci = min((i.bit_count() - 1 for i, c in enumerate(w) if i and c), default=n)
    influences = [
        Fraction(sum(s for i, s in enumerate(squares) if (i >> j) & 1), norm)
        for j in range(n)
    ]
    total = sum(influences)
    variance = 1 - Fraction(squares[0], norm)
    stability = sum(Fraction(s, norm << i.bit_count()) for i, s in enumerate(squares))
    weighted = sum(i.bit_count() * s for i, s in enumerate(squares))
    return dict(n=n, name=name, truth=truth, walsh=w, energy=sum(squares), peak=peak,
                nonlinearity=(size - peak) // 2, autocorrelation=ac, anf=anf, degree=degree,
                bent=bent, dual=[int(c < 0) for c in w] if bent else None,
                balanced=w[0] == 0, ci=ci, resilience=ci if w[0] == 0 else -1,
                influences=list(map(ratio, influences)), total=ratio(total),
                variance=ratio(variance), gap=ratio(total - variance),
                weighted=weighted, surplus=weighted + squares[0] - norm,
                stability=ratio(stability))


def bounds(n, rows):
    size = 1 << n
    floor = isqrt(size)
    ceil = isqrt(size - 1) + 1
    peak = ceil + ceil % 2
    weights = [] if floor != ceil else [(size - floor) // 2, (size + floor) // 2]
    orders = []
    support = size
    for t in range(n):
        support -= comb(n, t)
        # Balanced functions have Walsh coefficients divisible by four.
        multiple = 1 + isqrt((size * size - 1) // (16 * support))
        orders.append(dict(t=t, support_cap=support, peak_lower=4 * multiple,
                           nl_upper=size // 2 - 2 * multiple,
                           degree_upper=max(1, n - 1 - t)))
    row = dict(n=n, root_floor=floor, root_ceil=ceil, even_peak_lower=peak,
               nl_upper=(size - peak) // 2, bent_weights=weights, resilient=orders)
    if n == 3:
        nonlinearities = [r["nonlinearity"] for r in rows]
        row["histogram"] = [nonlinearities.count(k) for k in range(max(nonlinearities) + 1)]
        row["maximizer"] = nonlinearities.index(max(nonlinearities))
    if weights:
        mm = next(r for r in rows if r["name"] == "mm")
        row["mm"] = dict(dc=mm["walsh"][0], degree=mm["degree"], nl=mm["nonlinearity"])
    return row


# The binary32 reference never performs a floating-point operation. After j
# stages the common implicit denominator is 2^(24j). Dropping low significand
# bits commutes with this power of two, as all nonzero results are normal.
def round24(z):
    bits = abs(z).bit_length() - 24
    if bits <= 0:
        return z
    high, low = divmod(z, 1 << bits)
    half = 1 << (bits - 1)
    return (high + int(low > half or (low == half and high & 1))) << bits


SCALE = 11863283  # numerator of RN32(1/sqrt(2)) with denominator 2^24


def scaled(z):
    return round24(round24(z) * SCALE)


def binary32(z, shift):
    if z == 0:
        return 0
    length = abs(z).bit_length()
    biased = length - 1 - shift + 127
    if not 1 <= biased <= 254:
        raise ValueError("binary32 exponent out of range")
    significand = (abs(z) << 24) >> length
    return (int(z < 0) << 31) | (biased << 23) | (significand - (1 << 23))


def drift(name, truth):
    n = 16
    if not (2 * SCALE - 1) ** 2 < 2 ** 49 < (2 * SCALE + 1) ** 2:
        raise ArithmeticError("incorrect binary32 scale")
    signs = [1 - 2 * b for b in truth]
    w = walsh(signs)
    a = signs.copy()
    for j in range(n):
        k = 1 << j
        for i in range(len(a)):
            if not (i & k):
                left, right = a[i], a[i + k]
                a[i], a[i + k] = scaled(left + right), scaled(left - right)
        # The scaled outputs have smaller magnitude than the unscaled sums.
        # Check the smallest nonzero output before moving to the next stage.
        if min(abs(v) for v in a if v).bit_length() - 1 - 24 * (j + 1) < -126:
            raise ArithmeticError("subnormal intermediate")
    shift = 24 * n
    drift_energy = Fraction(sum(v * v for v in a), 1 << (2 * shift)) - len(a)
    if not drift_energy:
        raise ValueError("expected nonzero binary32 drift")
    encoded = struct.pack("<65536I", *(binary32(v, shift) for v in a))
    return dict(n=n, name=name, scale_bits=binary32(SCALE, 24),
                binary32_sha256=sha256(encoded).hexdigest(),
                walsh_sha256=sha256(struct.pack("<65536q", *w)).hexdigest(),
                changed=sum(v != c << (shift - 8) for v, c in zip(a, w)),
                normalized_residual=ratio(drift_energy),
                integer_residual=sum(c * c for c in w) - len(a) ** 2)


def files():
    functions, limits = [], []
    for n in range(2, 9):
        rows = [certificate(n, name, bits) for name, bits in catalog(n)]
        functions.extend(rows)
        limits.append(bounds(n, rows))
    yield "functions", functions
    yield "bounds", limits
    yield "drift", [drift(name, bits) for name, bits in drift_families(16)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="replace data and SHA256SUMS")
    args = parser.parse_args()
    output = {}
    for name, rows in files():
        output[f"data/{name}.jsonl"] = b"".join(
            (json.dumps(row, sort_keys=True, separators=(",", ":")) + "\n").encode("ascii")
            for row in rows)
    output["SHA256SUMS"] = "".join(
        f"{sha256(data).hexdigest()}  {name}\n" for name, data in sorted(output.items())
    ).encode("ascii")
    for name, data in output.items():
        path = ROOT / name
        if args.write:
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(data)
        elif data != path.read_bytes():
            raise SystemExit(f"{name} differs from regeneration")
    if set((ROOT / "data").iterdir()) != {ROOT / p for p in output if p.startswith("data/")}:
        raise SystemExit("unexpected file in data directory")
    print("generation: wrote certificates" if args.write else "regeneration: byte-identical")


if __name__ == "__main__":
    main()
