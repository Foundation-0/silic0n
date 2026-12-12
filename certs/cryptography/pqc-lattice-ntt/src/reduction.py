"""Canonical Montgomery and Barrett residues with explicit input bounds."""

_WORD_BITS = {3329: 16, 8380417: 32}
_FIELDS = {"kind", "id", "q", "bits", "x", "status", "montgomery", "barrett", "redc"}


def _radix(q):
    if type(q) is not int or q not in _WORD_BITS:
        raise ValueError("unsupported field")
    return 1 << _WORD_BITS[q]


def _checked_radix(x, q, *, bounded=False):
    r = _radix(q)
    if type(x) is not int:
        raise ValueError("expected an integer input")
    limit = r * r // 2
    low, high = (0, r * q) if bounded else (-limit, limit)
    if not low <= x < high:
        raise OverflowError("input outside the reduction interval")
    return r


def _shift(x, q, r):
    # x + m*q is divisible by r. Python can form the numerator exactly.
    m = -x * pow(q, -1, r) % r
    return (x + m * q) // r


def montgomery(x, q):
    """Return x/R modulo q for any signed double-word input."""
    return _shift(x, q, _checked_radix(x, q)) % q


def bounded_redc(x, q):
    """Return x/R modulo q with one correction for 0 <= x < qR."""
    t = _shift(x, q, _checked_radix(x, q, bounded=True))
    return t - q if t >= q else t


def barrett(x, q):
    """Reduce a signed double word via an unsigned reciprocal estimate."""
    r = _checked_radix(x, q)
    scale = r * r
    reciprocal = scale // q
    estimate = (abs(x) * reciprocal) // scale
    # The quotient estimate is low by at most one, as abs(x) < scale.
    t = abs(x) - estimate * q
    if t >= q:
        t -= q
    return q - t if x < 0 and t else t


def _boundaries(q):
    """Neighbors of width limits, reduction cutoffs and extremal products."""
    r = _radix(q)
    half = r // 2
    pivots = {0, q, 2 * q, half, r, q * r, (q - 1) ** 2, r * r // 2}
    pivots.update({1 << 15, 1 << 31})
    # Near the largest signed input, force a maximal Montgomery multiplier
    # in both the additive and subtractive conventions.
    pivots.update({r * r // 2 - q, r * r // 2 - r + q})
    edges = (-half, -half + 1, half - 1)
    pivots.update(abs(a * b) for a in edges for b in edges)
    return sorted({sx + d for x in pivots for sx in (x, -x) for d in (-1, 0, 1)})


def records():
    """Build deterministic positive and out-of-domain witnesses."""
    result = []
    for q, bits in _WORD_BITS.items():
        r = 1 << bits
        for x in _boundaries(q):
            fits = -r * r // 2 <= x < r * r // 2
            result.append({
                "kind": "reduction",
                "id": f"reduction-{q}-{x}",
                "q": q,
                "bits": bits,
                "x": x,
                "status": "ok" if fits else "overflow",
                "montgomery": montgomery(x, q) if fits else None,
                "barrett": barrett(x, q) if fits else None,
                "redc": bounded_redc(x, q) if 0 <= x < q * r else None,
            })
    return result


def verify(record):
    """Check ranges and congruences directly, independently of the reducers."""
    if type(record) is not dict or record.keys() != _FIELDS or record["kind"] != "reduction":
        raise ValueError("invalid reduction record")
    q, x, bits = record["q"], record["x"], record["bits"]
    r = _radix(q)
    if type(x) is not int or type(bits) is not int or bits != _WORD_BITS[q]:
        raise ValueError("invalid input or word size")
    if record["id"] != f"reduction-{q}-{x}":
        raise ValueError("inconsistent reduction identifier")
    fits = -r * r // 2 <= x < r * r // 2
    if record["status"] != ("ok" if fits else "overflow"):
        raise ValueError("inconsistent signed range claim")
    for key, allowed, scale in (
        ("montgomery", fits, r),
        ("barrett", fits, 1),
        ("redc", 0 <= x < q * r, r),
    ):
        y = record[key]
        if allowed:
            if type(y) is not int or not 0 <= y < q or (scale * y - x) % q:
                raise ValueError(f"invalid {key} residue")
        elif y is not None:
            raise ValueError(f"out-of-range {key} result")
