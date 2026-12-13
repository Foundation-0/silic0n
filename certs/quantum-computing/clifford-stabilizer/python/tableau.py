"""Signed Pauli frames. Row triples encode i**r X**x Z**z, low qubit first."""

from itertools import combinations, product
import re


_WIDTHS = {
    "TAB_GHZ3": 3,
    "TAB_GHZ64": 64,
    "TAB_CLUSTER16": 16,
    "TAB_CLUSTER64": 64,
    "TAB_FIVE": 5,
    "TAB_STEANE": 7,
    "TAB_SHOR": 9,
    "TAB_SURFACE": 9,
    "TAB_BENCH64": 64,
    "TAB_BENCH256": 256,
}


def _support(sites):
    return sum(1 << int(j) for j in sites)


def _parse(word):
    if not word or word[0] not in "+-" or any(ch not in "IXYZ" for ch in word[1:]):
        raise ValueError("bad signed Pauli")
    x = _support(i for i, ch in enumerate(word[1:]) if ch in "XY")
    z = _support(i for i, ch in enumerate(word[1:]) if ch in "ZY")
    return x, z, ((x & z).bit_count() + 2 * (word[0] == "-")) % 4


def _signed(row, n):
    x, z, r = row
    delta = (r - (x & z).bit_count()) % 4
    if delta & 1 or (x | z) >> n:
        raise ValueError("invalid Hermitian Pauli")
    return ("+" if not delta else "-") + "".join(
        "IXZY"[((x >> j) & 1) + 2 * ((z >> j) & 1)] for j in range(n)
    )


def _mul(a, b):
    x, z, r = a
    u, v, s = b
    return x ^ u, z ^ v, (r + s + 2 * (z & u).bit_count()) % 4


def _anti(a, b):
    return ((a[0] & b[1]) ^ (a[1] & b[0])).bit_count() & 1


def _validate(rows, n):
    if len(rows) != 2 * n:
        raise ValueError("incomplete frame")
    pivots = {}
    for i, row in enumerate(rows):
        _signed(row, n)
        v = row[0] | row[1] << n
        while v:
            p = v.bit_length()
            if p not in pivots:
                pivots[p] = v
                break
            v ^= pivots[p]
        if not v:
            raise ValueError("rank deficient frame")
        for j in range(i):
            if _anti(row, rows[j]) != (i == n + j):
                raise ValueError("invalid symplectic pairing")


def _step(rows, gate):
    op, i, j = gate
    a = 1 << i
    b = 1 << j
    if op == "H":
        out = []
        for x, z, r in rows:
            swap = (x ^ z) & a
            out.append((x ^ swap, z ^ swap, r ^ (2 if x & z & a else 0)))
        return out
    if op == "S":
        return [(x, z ^ (x & a), (r + bool(x & a)) % 4) for x, z, r in rows]
    if op == "C":
        return [(x ^ (b if x & a else 0), z ^ (a if z & b else 0), r)
                for x, z, r in rows]
    if op == "Z":
        return [(x, z ^ (b if x & a else 0) ^ (a if x & b else 0),
                 r ^ (2 if x & a and x & b else 0)) for x, z, r in rows]
    if op == "W":
        return [(x ^ (a | b if bool(x & a) != bool(x & b) else 0),
                 z ^ (a | b if bool(z & a) != bool(z & b) else 0), r)
                for x, z, r in rows]
    raise ValueError("unknown gate")


def _run(n, gates):
    rows = [(0, 1 << i, 0) for i in range(n)] + [(1 << i, 0, 0) for i in range(n)]
    for gate in gates:
        rows = _step(rows, gate)
    _validate(rows, n)
    return rows


def _gate(token, n):
    if not re.fullmatch(r"[HS](?:0|[1-9][0-9]?)|[CZW](?:0|[1-9][0-9]?)\.(?:0|[1-9][0-9]?)", token):
        raise ValueError("malformed gate")
    indices = list(map(int, token[1:].split(".")))
    if max(indices) >= n or len(set(indices)) != len(indices):
        raise ValueError("bad wire")
    return token[0], indices[0], indices[-1]


def _target(name, n):
    """Specify the stabilizers and, for an encoder, the logical X and a d=3 witness."""
    if name.startswith("TAB_GHZ"):
        return ([(2**n - 1, 0, 0)] + [(0, 1 | 1 << i, 0) for i in range(1, n)],
                None, None)
    if name.startswith("TAB_CLUSTER"):
        side = 4 if n == 16 else 8
        neighbors = lambda i, j: (abs(i // side - j // side) + abs(i % side - j % side)) == 1
        return ([(1 << i, _support(j for j in range(n) if neighbors(i, j)), 0)
                 for i in range(n)], None, None)

    def x(sites):
        return (_support(sites), 0, 0)

    def z(sites):
        return (0, _support(sites), 0)

    if name == "TAB_FIVE":
        checks = [_parse("+" + word) for word in ("XZZXI", "IXZZX", "XIXZZ", "ZXIXZ")]
        logical = x(range(5))
        return [z(range(5))] + checks, logical, _mul(logical, checks[0])
    if name == "TAB_STEANE":
        supports = ("3456", "1256", "0246")
        checks = [op(t) for op in (x, z) for t in supports]
        return [z(range(7))] + checks, x(range(7)), x("012")
    if name == "TAB_SHOR":
        checks = [z(t) for t in ("01", "12", "34", "45", "67", "78")]
        return [x("012")] + checks + [x("012345"), x("345678")], z("036"), x("012")
    if name == "TAB_SURFACE":
        checks = [x(t) for t in ("0134", "4578", "12", "67")]
        checks += [z(t) for t in ("1245", "3467", "03", "58")]
        return [z("012")] + checks, x("036"), z("012")
    raise ValueError("unknown tableau")


def _check_target(name, n, rows):
    target, logical, witness = _target(name, n)
    if rows[:n] != target:
        raise ValueError("wrong stabilizers")
    if logical is None:
        return
    if rows[n] != logical:
        raise ValueError("wrong logical X")

    def undetectable(error):
        return (not any(_anti(error, check) for check in rows[1:n])
                and (_anti(error, rows[0]) or _anti(error, rows[n])))

    if (witness[0] | witness[1]).bit_count() != 3 or not undetectable(witness):
        raise ValueError("bad distance witness")
    for weight in (1, 2):
        for sites in combinations(range(n), weight):
            for letters in product("XYZ", repeat=weight):
                err = (0, 0, 0)
                for j, ch in zip(sites, letters):
                    err = _mul(err, ((ch != "Z") << j, (ch != "X") << j, int(ch == "Y")))
                if undetectable(err):
                    raise ValueError("logical error below distance three")


def _circuit(name, n):
    """Generate a witness by clearing signed Z images, then the logical X."""
    target, logical, _ = _target(name, n)
    if name.startswith("TAB_GHZ"):
        return ["H0"] + [f"C0.{i}" for i in range(1, n)]
    if name.startswith("TAB_CLUSTER"):
        return [f"H{i}" for i in range(n)] + [
            f"Z{i}.{j}" for i in range(n) for j in range(i) if target[i][1] >> j & 1
        ]

    rows = target + [logical]
    inverse = []

    def reduce_by(token):
        nonlocal rows
        rows = _step(rows, _gate(token, n))
        inverse.extend([token] * (3 if token[0] == "S" else 1))

    for j in range(n):
        for k in range(j, n):
            if rows[j][0] & (1 << k):
                if rows[j][1] & (1 << k):
                    reduce_by(f"S{k}")
                reduce_by(f"H{k}")
        pivot = next(k for k in range(j, n) if rows[j][1] & (1 << k))
        if pivot != j:
            reduce_by(f"W{j}.{pivot}")
        for k in range(n):
            if k != j and rows[j][1] & (1 << k):
                reduce_by(f"C{k}.{j}")
        if rows[j][2]:
            for op in "HSSH":
                reduce_by(f"{op}{j}")
    for k in range(1, n):
        if rows[-1][1] & (1 << k):
            reduce_by(f"Z0.{k}")
    if rows[-1][1] & 1:
        reduce_by("S0")
    if rows[-1][2]:
        reduce_by("S0")
        reduce_by("S0")
    return inverse[::-1]


def _probabilities(rows, n, observable):
    pivot = next((i for i in range(n) if _anti(rows[i], observable)), None)
    if pivot is not None:
        return "1/2", "1/2", pivot
    combined = (0, 0, 0)
    for i in range(n):
        if _anti(rows[i + n], observable):
            combined = _mul(combined, rows[i])
    if combined[:2] != observable[:2] or ((combined[2] ^ observable[2]) & 1):
        raise ValueError("failed stabilizer reconstruction")
    return ("1", "0", None) if combined == observable else ("0", "1", None)


def _measurement(rows, n, observable, result):
    plus, minus, pivot = _probabilities(rows, n, observable)
    prefix = [_signed(observable, n), plus, minus, result]
    if (plus if result == "+" else minus) == "0":
        return ":".join(prefix + ["!"] * 4)
    post = rows.copy()
    if pivot is not None:
        for j, row in enumerate(rows):
            if j not in (pivot, pivot + n) and _anti(row, observable):
                post[j] = _mul(row, rows[pivot])
        post[pivot + n] = rows[pivot]
        x, z, r = observable
        post[pivot] = (x, z, r ^ (2 if result == "-" else 0))
    _validate(post, n)
    again = _probabilities(post, n, observable)
    if again[:2] != (("1", "0") if result == "+" else ("0", "1")):
        raise ValueError("post-measurement state has wrong sign")
    return ":".join(prefix + _frame_fields(post, n) + list(again[:2]))


def _frame_fields(rows, n):
    return [",".join(_signed(row, n) for row in part) for part in (rows[:n], rows[n:])]


def _probes(rows, n):
    random = _mul(_mul(rows[0], rows[1]), _mul(rows[n], rows[n + 1]))
    return [_measurement(rows, n, obs, sign) for obs in (rows[0], random) for sign in "+-"]


def _schedule(n):
    # Two layers. The multipliers are odd so each permutes the power-of-two width.
    for layer in range(2):
        for j in range(n):
            i = (13 * j + layer) % n
            k = (i + 1 + 2 * layer) % n
            t = (i + n // 2 + 1) % n
            yield "H", i, i
            yield "S", k, k
            yield "C", i, k
            yield "Z", k, (k + n // 2) % n
            yield "W", i, t


def bench(n):
    if n not in (64, 256):
        raise ValueError("unsupported benchmark width")
    return "|".join([str(n)] + _frame_fields(_run(n, _schedule(n)), n))


def records():
    for name, n in _WIDTHS.items():
        if name.startswith("TAB_BENCH"):
            yield name, bench(n)
        else:
            tokens = _circuit(name, n)
            rows = _run(n, (_gate(t, n) for t in tokens))
            _check_target(name, n, rows)
            fields = [str(n), ",".join(tokens)] + _frame_fields(rows, n) + _probes(rows, n)
            yield name, "|".join(fields)


def verify(name, payload):
    n = _WIDTHS.get(name)
    if n is None:
        raise ValueError("unknown tableau name")
    if name.startswith("TAB_BENCH"):
        if payload != bench(n):
            raise ValueError("wrong benchmark frame")
        return
    fields = payload.split("|")
    if len(fields) != 8 or fields[0] != str(n):
        raise ValueError("bad tableau header")
    tokens = fields[1].split(",")
    if len(tokens) > 1024:
        raise ValueError("too many gates")
    rows = []
    for part in fields[2:4]:
        entries = part.split(",")
        if len(entries) != n or any(len(word) != n + 1 for word in entries):
            raise ValueError("bad frame dimensions")
        rows.extend(map(_parse, entries))
    _validate(rows, n)
    _check_target(name, n, rows)
    if rows != _run(n, (_gate(t, n) for t in tokens)):
        raise ValueError("gate replay mismatch")
    if fields[4:] != _probes(rows, n):
        raise ValueError("wrong measurement witness")
