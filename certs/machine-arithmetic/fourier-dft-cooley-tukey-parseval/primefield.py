"""Exact Vandermonde and radix-2 NTT certificates over prime fields."""

from copy import deepcopy
from functools import lru_cache
from hashlib import shake_256
from math import isqrt, prod
from operator import mul


# The fast algorithm restricts these maximal two-power roots to each stage.
# The direct algorithm independently searches for a generator of F_p^*.
_TWO_POWER = {998244353: (1 << 23, 15311432), 12289: (1 << 12, 1331),
              65537: (1 << 16, 3)}
_LENGTHS = tuple(1 << j for j in range(1, 9))


def _require(condition, message):
    if not condition:
        raise ValueError(message)


def _factors(n):
    for d in range(2, isqrt(n) + 1):
        if n % d == 0:
            yield d
            while n % d == 0:
                n //= d
    if n > 1:
        yield n


@lru_cache(maxsize=32, typed=True)
def _generator(p):
    _require(type(p) is int and p >= 2 and list(_factors(p)) == [p],
             "modulus must be prime")
    factors = tuple(_factors(p - 1))
    for g in range(1, p):
        if all(pow(g, (p - 1) // q, p) != 1 for q in factors):
            return g
    raise ValueError("no generator")


def root(n, p):
    """Construct an element of order n, or reject the field or length."""
    g = _generator(p)
    _require(type(n) is int and n > 0 and (p - 1) % n == 0,
             "length must divide p - 1")
    w = pow(g, (p - 1) // n, p)
    _require(pow(w, n, p) == 1 and all(pow(w, n // q, p) != 1 for q in _factors(n)),
             "wrong order")
    return w


@lru_cache(maxsize=32, typed=True)
def _matrix(n, p):
    w = root(n, p)
    powers = [pow(w, k, p) for k in range(n)]
    return tuple(tuple(powers[j * k % n] for j in range(n)) for k in range(n))


def direct(values, p, inverse=False):
    """Quadratic transform with positive forward exponents."""
    n = len(values)
    _require(all(type(v) is int for v in values), "integer field elements required")
    matrix = _matrix(n, p)
    x = [v % p for v in values]
    y = [sum(map(mul, row, x)) % p for row in matrix]
    if inverse:
        scale = pow(n, -1, p)
        return [y[-k] * scale % p for k in range(n)]
    return y


def radix2(values, p, inverse=False):
    """Iterative decimation in time. Return residues and actual butterflies."""
    n = len(values)
    _require(type(p) is int and p in _TWO_POWER, "unsupported field")
    order, base = _TWO_POWER[p]
    _require(0 < n <= order and n & (n - 1) == 0, "unsupported radix-2 length")
    _require(all(type(v) is int for v in values), "integer butterfly inputs required")
    x = [v % p for v in values]
    # Advance j as a binary counter with its most significant bit first.
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j |= bit
        if j > i:
            x[i], x[j] = x[j], x[i]

    count = 0
    span = 2
    while span <= n:
        step = pow(base, (-1 if inverse else 1) * (order // span), p)
        half = span // 2
        for start in range(0, n, span):
            w = 1
            for i in range(start, start + half):
                u, v = x[i], x[i + half] * w
                x[i], x[i + half] = (u + v) % p, (u - v) % p
                count += 1
                w = w * step % p
        span *= 2
    if inverse:
        scale = pow(n, p - 2, p)
        x = [v * scale % p for v in x]
    return x, count


def _multiply(a, b, fields):
    """Signed integer convolution, failing closed on an ambiguous lift."""
    n = len(a)
    _require(n == len(b) and n > 0, "unequal or empty inputs")
    _require(len(fields) in (1, 2) and all(type(p) is int for p in fields)
             and len(set(fields)) == len(fields),
             "use one prime or two distinct primes")
    bound = n * max(map(abs, a)) * max(map(abs, b))
    modulus = prod(fields)
    _require(2 * bound < modulus, "insufficient CRT range")
    residues = []
    for p in fields:
        x, _ = radix2(a + [0] * n, p)
        y, _ = radix2(b + [0] * n, p)
        z, _ = radix2([u * v % p for u, v in zip(x, y)], p, inverse=True)
        _require(z[-1] == 0, "nonzero padding residue")
        residues.append(z[:-1])
    lifted = residues[0]
    if len(fields) == 2:
        p, q = fields
        inv = pow(p, -1, q)
        lifted = [x + p * ((y - x) * inv % q) for x, y in zip(*residues)]
    signed = [z - modulus if 2 * z > modulus else z for z in lifted]
    _require(max(map(abs, signed)) <= bound, "coefficient exceeds bound")
    return {"bound": bound, "residues": residues, "product": signed}


def _stream(label, n, modulus):
    block = shake_256(label.encode("ascii")).digest(8 * n)
    return [int.from_bytes(block[i:i + 8], "little") % modulus
            for i in range(0, len(block), 8)]


def _vectors(n, p):
    yield "zero", [0] * n, [1] * n
    yield "wrap", [0] * (n - 1) + [1], [0, 1] + [0] * (n - 2)
    yield "dense-limit", [p - 1] * n, [p - 2] * n
    yield "alternating", [-1, 1] * (n // 2), [0, p - 1] * (n // 2)
    yield "comb", [int(j % (n // 2) == 0) for j in range(n)], list(range(n))
    w = root(n, p)
    yield "geometric", [pow(w, j, p) for j in range(n)], [pow(w, -j, p) for j in range(n)]
    for seed in range(3):
        label = f"dense-{seed}"
        block = _stream(f"{label}-{p}-{n}", 2 * n, p)
        yield label, block[:n], block[n:]


def _inputs():
    yield {"kind": "orders", "p": 13, "n": 8}
    for n in _LENGTHS:
        for p in _TWO_POWER:
            for name, x, y in _vectors(n, p):
                yield {"kind": "field", "n": n, "p": p, "case": name, "x": x, "y": y}
            block = [v - 3 for v in _stream(f"small-{p}-{n}", 2 * n, 7)]
            yield {"kind": "linear", "n": n, "fields": [p],
                   "a": block[:n], "b": block[n:]}
        for q in (12289, 65537):
            block = [v - 140000 for v in _stream(f"large-{q}-{n}", 2 * n, 280001)]
            a, b = block[:n], block[n:]
            a[0], b[0], a[-1], b[-1] = 90000, 80000, -120000, 110000
            yield {"kind": "linear", "n": n, "fields": [998244353, q], "a": a, "b": b}


def records():
    """Produce the proposed certificates using fast transforms."""
    for spec in _inputs():
        if spec["kind"] == "field":
            p = spec["p"]
            x, count = radix2(spec["x"], p)
            y, _ = radix2(spec["y"], p)
            z, _ = radix2([a * b % p for a, b in zip(x, y)], p, inverse=True)
            yield {**spec, "w": root(spec["n"], p), "X": x, "Y": y, "circular": z,
                   "butterflies": count}
        elif spec["kind"] == "linear":
            yield {**spec, **_multiply(spec["a"], spec["b"], spec["fields"])}
        else:
            p = spec["p"]
            orders = [next(k for k in range(1, p) if pow(a, k, p) == 1)
                      for a in range(1, p)]
            yield {**spec, "orders": orders}


def _reject(func, *args):
    try:
        func(*args)
    except ValueError:
        return
    raise RuntimeError(f"accepted corruption in {func.__name__}")


def _orders(row):
    p, n = row["p"], row["n"]
    orders = []
    for a in range(1, p):
        v = 1
        for d in range(1, p):
            v = v * a % p
            if v == 1:
                orders.append(d)
                break
    _require(row["orders"] == orders and len(orders) == p - 1, "order table")
    _require((p - 1) % n != 0 and n not in orders, "obstruction")
    for d in range(1, p + 1):
        if (p - 1) % d:
            _require(d not in orders, "Lagrange obstruction")
            _reject(root, d, p)
        else:
            _require(orders[root(d, p) - 1] == d, "positive order witness")


def _field(row, fast=radix2):
    n, p = row["n"], row["p"]
    x, y = row["x"], row["y"]
    X, Y = row["X"], row["Y"]
    count = n // 2 * (n.bit_length() - 1)
    _require(row["w"] == root(n, p), "primitive root")
    _require(row["butterflies"] == count, "butterfly count")
    z = [sum(x[j] * y[(k - j) % n] for j in range(n)) % p for k in range(n)]
    _require(row["circular"] == z, "circular convolution")

    def compare(values, spectrum):
        _require(direct(values, p) == spectrum, "Vandermonde spectrum")
        _require(fast(values, p) == (spectrum, count), "forward butterfly")
        original = [v % p for v in values]
        _require(direct(spectrum, p, inverse=True) == original, "Vandermonde inverse")
        _require(fast(spectrum, p, inverse=True) == (original, count), "inverse butterfly")

    compare(x, X)
    compare(y, Y)
    compare(z, [a * b % p for a, b in zip(X, Y)])
    lhs = sum(X[k] * Y[-k] for k in range(n))
    rhs = n * sum(map(mul, x, y))
    _require((lhs - rhs) % p == 0, "Parseval pairing")


def _linear(row):
    a, b, fields = row["a"], row["b"], row["fields"]
    exact = [0] * (len(a) + len(b) - 1)
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            exact[i + j] += x * y
    if len(fields) == 2:
        _require(max(exact) > max(fields) and min(exact) < -max(fields), "CRT stress")
    _require(row["product"] == exact, "integer schoolbook product")
    _require(row["residues"] == [[z % p for z in exact] for p in fields],
             "zero-padded field product")
    result = _multiply(a, b, fields)
    _require(all(row[k] == result[k] for k in result), "signed reconstruction")


_OUTPUTS = {"field": {"w", "X", "Y", "circular", "butterflies"},
            "linear": {"bound", "residues", "product"}, "orders": {"orders"}}


def _plain(value):
    return (type(value) in (str, int)
            or (type(value) is list and all(map(_plain, value))))


def _check(row, spec):
    kind = spec["kind"]
    _require(type(row) is dict and row.keys() == spec.keys() | _OUTPUTS[kind]
             and all(map(_plain, row.values())), "certificate schema")
    _require(all(row[k] == v for k, v in spec.items()), "input schedule")
    if kind == "field":
        _field(row)
    elif kind == "linear":
        _linear(row)
    else:
        _orders(row)


def verify(rows):
    """Replay every witness and check the fast map on every coordinate axis."""
    inputs = list(_inputs())
    _require(type(rows) is list and len(rows) == len(inputs), "record count")
    pairs = products = crt = basis = butterflies = 0
    for row, spec in zip(rows, inputs):
        _check(row, spec)
        if row["kind"] == "field":
            pairs += 1
            butterflies += 6 * row["butterflies"]
        elif row["kind"] == "linear":
            products += 1
            crt += int(len(row["fields"]) == 2)
    for p, (order, base) in _TWO_POWER.items():
        _require(root(order, p) == base, "two-power generator")
        for n in _LENGTHS:
            matrix = _matrix(n, p)
            count = n // 2 * (n.bit_length() - 1)
            for j in range(n):
                unit = [0] * n
                unit[j] = 1
                column = [r[j] for r in matrix]
                _require(radix2(unit, p) == (column, count), "basis column")
                basis += 1
                butterflies += count
    return {"pairs": pairs, "basis": basis, "transforms": 6 * pairs + basis,
            "butterflies": butterflies, "inversions": 3 * pairs, "parseval": pairs,
            "circular": pairs, "linear": products, "crt": crt, "orders": 12}


def mutations(rows):
    """Inject both certificate corruption and transform faults."""
    count = 0
    for row, spec in zip(rows, _inputs()):
        if spec["kind"] == "orders":
            keys = ("n", "orders")
        elif spec["kind"] == "field" and spec["case"] == "dense-0" and spec["n"] == 8:
            keys = ("x", "y", "w", "X", "Y", "circular", "butterflies")
        elif spec["kind"] == "linear" and spec["n"] == 8:
            keys = ("a", "b", "bound", "residues", "product")
        else:
            continue
        for key in keys:
            bad = deepcopy(row)
            if key == "residues":
                bad[key][-1][-1] ^= 1
            elif type(bad[key]) is list:
                bad[key][0] ^= 1
            else:
                bad[key] ^= 1
            _reject(_check, bad, spec)
            count += 1
    row = next(r for r in rows if r.get("case") == "dense-1" and r["n"] == 16)
    for fault in ("bit", "scale", "count"):
        def faulty(values, p, inverse=False):
            out, steps = radix2(values, p, inverse)
            if fault == "bit":
                out[-1] ^= 1
            if fault == "scale" and inverse:
                out = [x * len(out) % p for x in out]
            return out, steps + int(fault == "count")

        _reject(_field, row, faulty)
        count += 1
    for func, args in (
        (root, (8, 13)), (root, (2, 15)), (radix2, ([1, 2, 3], 12289)),
        (_multiply, ([200], [200], [12289])),
        (_multiply, ([1], [2], [12289, 12289])),
        (_multiply, ([10**9], [10**9], [998244353, 65537])),
    ):
        _reject(func, *args)
        count += 1
    return count
