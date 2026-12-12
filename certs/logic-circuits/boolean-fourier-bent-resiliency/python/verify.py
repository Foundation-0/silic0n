"""Independently verify the bound records and the native binary32 experiments."""
import argparse
from collections import Counter
from fractions import Fraction
from hashlib import sha256
import json
from math import comb
from pathlib import Path
import struct
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def exhaustive():
    # Truth tables packed into a single byte. Distance uses only XOR and popcount.
    affine = {0x00, 0xff}
    for coordinate in (0xaa, 0xcc, 0xf0):
        affine |= {v ^ coordinate for v in affine}
    require(len(affine) == 16, "affine code dimension")
    distances = [min((v ^ a).bit_count() for a in affine) for v in range(256)]
    histogram = Counter(distances)
    require(histogram == {0: 16, 1: 128, 2: 112}, "three-variable covering radius")
    return distances


def check_mm(row, q):
    # At frequency (u,v), only y = pi^{-1}(u) survives the inner sum.
    for index, coefficient in enumerate(row["walsh"]):
        v, u = divmod(index, q)
        y = (u - 1) % q
        sign = (-1) ** ((v & y).bit_count() + int(y == q - 1))
        require(coefficient == sign * q, "Maiorana-McFarland coefficient")


def obstruction(n, rows):
    size = 2 ** n
    ceil = next(m for m in range(size + 1) if m * m >= size)
    floor = max(m for m in range(ceil + 1) if m * m <= size)
    require((floor < ceil) == bool(n % 2), "square obstruction")
    peak = next(m for m in range(0, size + 1, 2) if m * m >= size)
    nl = (size - peak) // 2
    weights = [k for k in range(size + 1) if (size - 2 * k) ** 2 == size]
    require(size // 2 not in weights, "balanced bent")
    orders = []
    for t in range(n):
        cap = sum(a.bit_count() > t for a in range(size))
        lower = next(m for m in range(4, size + 1, 4) if cap * m * m >= size ** 2)
        orders.append(dict(t=t, support_cap=cap, peak_lower=lower,
                           nl_upper=(size - lower) // 2,
                           degree_upper=1 if t == n - 1 else n - t - 1))
    for row in rows:
        require(row["peak"] >= peak and row["nonlinearity"] <= nl, "nonlinearity ceiling")
        if row["bent"]:
            require(sum(row["truth"]) in weights and row["nonlinearity"] == nl, "bent weight")
        if row["balanced"]:
            require(all(v % 4 == 0 for v in row["walsh"]), "balanced divisibility")
            for bound in orders[:row["ci"] + 1]:
                require(sum(v != 0 for v in row["walsh"]) <= bound["support_cap"]
                        and row["peak"] >= bound["peak_lower"]
                        and row["nonlinearity"] <= bound["nl_upper"]
                        and row["degree"] <= bound["degree_upper"], "resilient bound")
    result = dict(n=n, root_floor=floor, root_ceil=ceil, even_peak_lower=peak,
                  nl_upper=nl, bent_weights=weights, resilient=orders)
    if n == 3:
        distances = exhaustive()
        require([r["nonlinearity"] for r in rows] == distances, "exhaustive distances")
        result.update(histogram=[16, 128, 112], maximizer=distances.index(2))
    if n % 2 == 0:
        mm, = (r for r in rows if r["name"] == "mm")
        check_mm(mm, floor)
        result["mm"] = dict(dc=-floor, degree=max(2, n // 2), nl=nl)
        require(mm["degree"] == result["mm"]["degree"], "degree of explicit bent function")
    return result


def units(bits):
    """Return exact signed value in units of 2^-149, including subnormals."""
    exponent = (bits >> 23) & 255
    require(exponent < 255, "non-finite spectrum")
    mantissa = bits & 0x7fffff
    if exponent:
        mantissa = (mantissa + (1 << 23)) << (exponent - 1)
    return -mantissa if bits >> 31 else mantissa


def analytic_spectrum(name):
    # Symmetric functions depend only on the weight of the frequency.
    # For strict majority, j counts ones in the intersection with its support.
    if name == "majority":
        values = [(65536 if w == 0 else 0) - 2 * sum(
            (-1) ** j * comb(w, j) * comb(16 - w, k - j)
            for k in range(9, 17) for j in range(min(k, w) + 1))
            for w in range(17)]
    for a in range(65536):
        if name == "majority":
            yield values[a.bit_count()]
        elif name == "and":
            yield 65536 * (a == 0) - 2 * (-1) ** a.bit_count()
        else:
            # Each disjoint product of two bits contributes (2, 2, 2, -2).
            yield 256 * (-1) ** sum((a >> i) & 3 == 3 for i in range(0, 16, 2))


def experiment(raw, name):
    size = 65536
    floats, integers = raw[:4 * size], raw[4 * size:]
    energy = energy_i = changed = 0
    for (bits,), (coefficient,), predicted in zip(
            struct.iter_unpack("<I", floats), struct.iter_unpack("<q", integers),
            analytic_spectrum(name), strict=True):
        require(coefficient == predicted, "closed-form Walsh coefficient")
        value = units(bits)
        energy += value * value
        energy_i += coefficient * coefficient
        changed += value != coefficient << (149 - 8)
    residual = Fraction(energy, 1 << 298) - size
    require(residual != 0 and changed > 0, "missing scaling drift")
    require(energy_i == size ** 2, "integer Parseval at n=16")
    return dict(n=16, name=name, scale_bits=0x3f3504f3,
                binary32_sha256=sha256(floats).hexdigest(),
                walsh_sha256=sha256(integers).hexdigest(),
                changed=changed, normalized_residual=[residual.numerator, residual.denominator],
                integer_residual=energy_i - size ** 2)


def encode(rows):
    return b"".join(json.dumps(r, separators=(",", ":"), sort_keys=True).encode("ascii") + b"\n"
                    for r in rows)


def perturb(obj):
    if isinstance(obj, list):
        for i, item in enumerate(obj):
            for change in perturb(item):
                yield [*obj[:i], change, *obj[i + 1:]]
    elif isinstance(obj, dict):
        for key, value in obj.items():
            for change in perturb(value):
                yield {**obj, key: change}
    elif isinstance(obj, str):
        yield obj + "0"
    else:
        yield obj + 1


def check_file(name, expected):
    raw = (ROOT / "data" / f"{name}.jsonl").read_bytes()
    reference = encode(expected)

    def matches(candidate):
        return candidate == reference

    require(matches(raw), f"{name} disagrees with independent computation")
    rejected = 0
    for bad in perturb(expected):
        require(not matches(encode(bad)), f"accepted a corrupted {name} value")
        rejected += 1
    for bad in (raw[:-1], raw + raw, encode(expected[::-1])):
        require(not matches(bad), f"accepted malformed {name} file")
        rejected += 1
    return rejected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", nargs="?", type=Path, default=ROOT / "build/drift")
    args = parser.parse_args()
    rows = [json.loads(line) for line in (ROOT / "data/functions.jsonl").read_bytes().splitlines()]
    bounds = [obstruction(n, [r for r in rows if r["n"] == n]) for n in range(2, 9)]
    rejected = check_file("bounds", bounds)
    buf = subprocess.run([args.executable], check=True, stdout=subprocess.PIPE).stdout
    width = 12 * 65536
    require(len(buf) == 3 * width, "truncated or extended native output")
    drifts = [experiment(buf[i * width:(i + 1) * width], family)
              for i, family in enumerate(("and", "majority", "quadratic"))]
    rejected += check_file("drift", drifts)
    print(f"bounds={len(bounds)} exhaustive_n3=256 max_nl=2 "
          f"drift_witnesses={len(drifts)} mutations_rejected={rejected}")


if __name__ == "__main__":
    main()
