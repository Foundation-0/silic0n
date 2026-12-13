"""Exact arithmetic witnesses for uncompressed LWE and short integer solutions.

Represent a polynomial by strictly increasing [exponent, nonzero coefficient]
pairs. Matrices are row-major lists of lists of polynomials. A message is a
sorted list of positions containing a one. Public matrix entries are canonical
modulo q. Secrets, errors and SIS candidates are integer lifts.
"""

from copy import deepcopy
from fractions import Fraction


N = 256
MODULI = (3329, 8380417)


def _require(condition, field):
    if not condition:
        raise ValueError(f"invalid {field}")


def _poly(p, n, q=None):
    _require(type(p) is list and len(p) <= n, "polynomial")
    last = -1
    for term in p:
        _require(type(term) is list and len(term) == 2, "term")
        i, x = term
        _require(type(i) is int and last < i < n, "exponent")
        _require(type(x) is int and x != 0, "coefficient")
        if q is not None:
            _require(0 < x < q, "public residue")
        last = i


def _vector(v, length, n, q=None):
    _require(type(v) is list and len(v) == length, "vector")
    for p in v:
        _poly(p, n, q)


def _matrix(A, n, q):
    _require(type(q) is int and q in MODULI, "modulus")
    _require(type(n) is int and n in (1, N), "degree")
    _require(type(A) is list and A and type(A[0]) is list and A[0], "matrix")
    columns = len(A[0])
    for row in A:
        _vector(row, columns, n, q)
    return columns


def _dot(n, left, right, sign=1):
    """Expand an integer dot product with X**n = -1, before reducing mod q."""
    for a, b in zip(left, right, strict=True):
        for i, x in a:
            for j, y in b:
                k = i + j
                if k < n:
                    yield k, sign * x * y
                else:
                    yield k - n, -sign * x * y


def _sum(n, q, *terms, centered=False):
    coefficients = [0] * n
    for p in terms:
        for i, x in p:
            coefficients[i] += x
    shift = q // 2 if centered else 0
    return [[i, (x + shift) % q - shift]
            for i, x in enumerate(coefficients) if x % q]


def decode(w, q):
    """Nearest ideal bit center, with the residue represented in [0, q)."""
    _require(type(q) is int and q in MODULI, "modulus")
    _require(type(w) is int, "bit representative")
    return int(q < 4 * (w % q) < 3 * q)


def lwe_claims(q, A, s, e, r, e1, e2, message):
    """Evaluate both sides of the decryption identity and certify all bits."""
    columns = _matrix(A, N, q)
    _vector(s, columns, N)
    _vector(e, len(A), N)
    _vector(r, len(A), N)
    _vector(e1, columns, N)
    _poly(e2, N)
    _require(type(message) is list and len(message) <= N, "message")
    last = -1
    for i in message:
        _require(type(i) is int and last < i < N, "bit index")
        last = i

    h = (q + 1) // 2
    t = [_sum(N, q, _dot(N, row, s), err) for row, err in zip(A, e, strict=True)]
    u = [_sum(N, q, _dot(N, col, r), err)
         for col, err in zip(zip(*A, strict=True), e1, strict=True)]
    v = _sum(N, q, _dot(N, t, r), e2, ((i, h) for i in message))
    w = _sum(N, q, v, _dot(N, s, u, -1))
    delta = _sum(N, q, w, ((i, -h) for i in message), centered=True)
    noise = _sum(N, q, _dot(N, e, r), _dot(N, s, e1, -1), e2, centered=True)
    _require(delta == noise, "noise identity")

    bits = set(message)
    values = dict(delta)
    decoded = [i for i, x in w if decode(x, q)]
    flips = sorted(bits.symmetric_difference(decoded))
    # Rounding q/2 upward contributes m/2 relative to the ideal center.
    adjusted = [abs(2 * values.get(i, 0) + int(i in bits)) for i in range(N)]
    predicted = [i for i, x in enumerate(adjusted) if 2 * x >= q]
    _require(flips == predicted, "bit margin")
    norm = max((abs(x) for _, x in delta), default=0)
    return dict(t=t, u=u, v=v, delta=delta, norm=norm,
                adjusted_twice_norm=max(adjusted), decoded=decoded, flips=flips,
                below_quarter=norm < Fraction(q, 4), recovered=not flips)


def sis_claims(q, n, A, z, beta):
    """Check SIS (n = 1) or Module-SIS (n = 256) on the original integer lift."""
    columns = _matrix(A, n, q)
    _vector(z, columns, n)
    _require(type(beta) is int and beta >= 0, "norm bound")
    syndrome = [_sum(n, q, _dot(n, row, z)) for row in A]
    norm = max((abs(x) for p in z for _, x in p), default=0)
    kernel = not any(syndrome)
    return dict(syndrome=syndrome, norm=norm, nonzero=norm > 0,
                within_bound=norm <= beta, kernel=kernel,
                accepted=kernel and 0 < norm <= beta)


def _same(a, b):
    if type(a) is not type(b):
        return False
    if type(a) is list:
        return len(a) == len(b) and all(_same(x, y) for x, y in zip(a, b))
    return a == b


def verify(record):
    """Validate a claim, including an honest report of failure or rejection."""
    _require(type(record) is dict and all(type(k) is str for k in record), "record")
    _require(type(record.get("id")) is str and record["id"], "id")
    kind = record.get("kind")
    if kind == "lwe":
        fields = ("q", "A", "s", "e", "r", "e1", "e2", "message")
        evaluate = lwe_claims
    elif kind == "sis":
        fields = ("q", "n", "A", "z", "beta")
        evaluate = sis_claims
    else:
        raise ValueError("unknown lattice record")
    _require(all(field in record for field in fields), "inputs")
    claims = evaluate(*(record[field] for field in fields))
    _require(set(record) == {"id", "kind", *fields, *claims}, "fields")
    for field, expected in claims.items():
        _require(_same(record[field], expected), field)


def _lwe_examples(q):
    # Cross terms wrap at X**256 and leave positions 37 and 113 untouched.
    A = [[[[0, 123], [17, 912], [255, q - 1]], [[0, 201], [125, 1874]]],
         [[[9, 75], [193, 864]], [[0, q - 2], [255, 292]]]]
    s = [[[1, 1], [255, -1]], [[2, 1], [241, 2]]]
    e = [[[0, 1], [3, -1]], [[0, 2], [255, 1]]]
    r = [[[0, 2], [254, 1]], [[3, 1], [253, -1]]]
    e1 = [[[0, -2], [5, 1]], [[0, 1], [7, 1]]]
    k = q // 4
    # At position 37, h + k and -k give identical ciphertexts modulo q.
    for name, rank, bit, x, y in (
        ("ring", 1, 1, 1, -1),
        ("module", 2, 1, k - 1, 1 - k),
        ("collision-zero", 2, 0, -k, k),
        ("collision-one", 2, 1, k, k),
        ("outside", 2, 1, -k - 1, k + 1),
    ):
        message = [0, 2, 5] + ([37] if bit else []) + [128, 193, 224, 255]
        inputs = dict(q=q, A=[row[:rank] for row in A[:rank]],
                      s=s[:rank], e=e[:rank], r=r[:rank], e1=e1[:rank],
                      e2=[[0, 1], [9, -1], [37, x], [113, y]], message=message)
        yield dict(id=f"lwe-{q}-{name}", kind="lwe", **inputs, **lwe_claims(**inputs))


def _sis_examples(q, n):
    if n == 1:
        A = [[[[0, 13]], [[0, 7]], [[0, 27]]],
             [[[0, q - 5]], [[0, 3]], [[0, 1]]]]
        z = [[[0, 1]], [[0, 2]], [[0, -1]]]
    else:
        A = [[[[0, 13], [255, 16]], [[1, 7], [252, 97]]],
             [[[0, q - 5], [2, 6]], [[0, 3], [253, 11]]]]
        z = [[[0, 1], [255, -1]], [[1, 2], [4, 1]], [[0, -1]]]
        # Choose the last column so this short vector lies in the kernel.
        for row in A:
            row.append(_sum(n, q, _dot(n, row, z[:2])))
    for name in ("short", "lifted", "syndrome", "zero"):
        candidate = deepcopy(z)
        if name == "lifted":
            candidate[0][0][1] += q
        elif name == "syndrome":
            candidate[2][0][1] -= 1
        elif name == "zero":
            candidate = [[], [], []]
        inputs = dict(q=q, n=n, A=A, z=candidate, beta=2)
        yield dict(id=f"sis-{q}-{n}-{name}", kind="sis", **inputs, **sis_claims(**inputs))


def records():
    """Return independent fixtures so edits to one cannot affect another."""
    result = []
    for q in MODULI:
        result.extend(deepcopy(item) for item in _lwe_examples(q))
        for n in (1, N):
            result.extend(deepcopy(item) for item in _sis_examples(q, n))
    return result
