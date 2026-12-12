"""Exact Clifford+T records over the dyadic eighth cyclotomic ring."""

from dataclasses import dataclass


@dataclass(frozen=True, slots=True)
class Z:
    """(a + b*w + c*w^2 + d*w^3)/2^k in the power basis, w^4 = -1."""

    v: tuple[int, int, int, int]
    k: int = 0

    def __post_init__(self):
        if len(self.v) != 4 or self.k < 0:
            raise ValueError("invalid power basis")
        v, k = self.v, self.k
        while k and all(x % 2 == 0 for x in v):
            v, k = tuple(x // 2 for x in v), k - 1
        object.__setattr__(self, "v", v)
        object.__setattr__(self, "k", k)

    def __add__(self, other):
        k = max(self.k, other.k)
        return Z(tuple((x << (k - self.k)) + (y << (k - other.k))
                       for x, y in zip(self.v, other.v)), k)

    def __neg__(self):
        return Z(tuple(-a for a in self.v), self.k)

    def __sub__(self, other):
        return self + (-other)

    def __mul__(self, other):
        p = [0] * 7
        for j, x in enumerate(self.v):
            for h, y in enumerate(other.v):
                p[j + h] += x * y
        return Z((p[0] - p[4], p[1] - p[5], p[2] - p[6], p[3]), self.k + other.k)

    def conj(self):
        a, b, c, d = self.v
        return Z((a, -d, -c, -b), self.k)

    def norm(self):
        return self.conj() * self

    def real_pair(self):
        a, b, c, d = self.v
        if c or d != -b:
            raise ValueError("expected a real cyclotomic scalar")
        return a, b

    def positive(self):
        a, b = self.real_pair()
        if b < 0:
            return a > 0 and a * a > 2 * b * b
        return a > 0 or 2 * b * b > a * a


def integer(m):
    return Z((m, 0, 0, 0))


ZERO, ONE = integer(0), integer(1)
W = Z((0, 1, 0, 0))
I = Z((0, 0, 1, 0))
H_SCALE = Z((0, 1, 0, -1), 1)
H = ((H_SCALE, H_SCALE), (H_SCALE, -H_SCALE))
X = ((ZERO, ONE), (ONE, ZERO))
Y = ((ZERO, -I), (I, ZERO))
PAULI_Z = ((ONE, ZERO), (ZERO, -ONE))


def diagonal(*entries):
    return tuple(tuple(v if j == h else ZERO for h in range(len(entries)))
                 for j, v in enumerate(entries))


def identity(d):
    return diagonal(*([ONE] * d))


def dagger(m):
    return tuple(tuple(v.conj() for v in col) for col in zip(*m))


def matmul(left, right):
    cols = tuple(zip(*right))
    return tuple(tuple(sum((a * b for a, b in zip(row, col) if a != ZERO and b != ZERO), ZERO)
                       for col in cols) for row in left)


def permutation(d, index):
    return tuple(tuple(ONE if j == index(h) else ZERO for h in range(d))
                 for j in range(d))


def gate(n, token):
    """Little-endian basis indices and chronological gate words."""
    wires = "012"[:n]
    if len(token) == 3 and token[0] == "C" and all(c in wires for c in token[1:]):
        u, v = map(int, token[1:])
        if u != v:
            return permutation(1 << n, lambda x: x ^ (((x >> u) & 1) << v))
    if len(token) != 2 or token[0] not in "HSTD" or token[1] not in wires:
        raise ValueError("invalid gate")
    mask = 1 << int(token[1])
    if token[0] == "H":
        return tuple(tuple(H[int(bool(j & mask))][int(bool(h & mask))]
                           if (j ^ h) in (0, mask) else ZERO for h in range(1 << n))
                     for j in range(1 << n))
    phase = {"S": I, "T": W, "D": W.conj()}[token[0]]
    return diagonal(*(phase if j & mask else ONE for j in range(1 << n)))


def evaluate(n, word):
    current = identity(1 << n)
    for token in word.split(","):
        current = matmul(gate(n, token), current)
    return current


def _single(word):
    return ",".join(c + "0" for c in word)


_CCZ = "T0,T1,T2,C01,D1,C01,C02,D2,C02,C12,D2,C12,C02,C12,T2,C12,C02"
SPECS = {
    "RING_H": (1, "H0"),
    "RING_S": (1, "S0"),
    "RING_T": (1, "T0"),
    "RING_CNOT": (2, "C01"),
    "RING_H2": (1, "H0,H0"),
    "RING_S4": (1, _single("SSSS")),
    "RING_HS3": (1, _single("SH" * 3)),
    "RING_CCZ": (3, _CCZ),
    "RING_TOFFOLI": (3, "H2," + _CCZ + ",H2"),
    "RING_MAGIC": (1, "H0,T0"),
    "RING_BORN": (1, "H0,T0,H0"),
    "RING_RS5": (1, _single("HTHTHTHSTHSTHTHSTHSTHSTHTHSTHSTHSTHTHTHT")),
    "RING_RS13": (1, _single("HTHTHTHSTHSTHSTHSTHSTHSTHSTHSTHSTHTHTHTHTSSS")),
    "RING_DRIFT": (1, _single("TH" * 100)),
}


def _phase_polynomial(tokens):
    """Extract parities, then prove the seven odd coefficients are necessary."""
    wires, counts = [1, 2, 4], [0] * 8
    for g in tokens:
        j = int(g[1])
        if g[0] == "C":
            wires[int(g[2])] ^= wires[j]
        elif g[0] in "TD":
            counts[wires[j]] += 1 if g[0] == "T" else -1
        else:
            raise ValueError("nonlinear phase circuit")
    if wires != [1, 2, 4] or counts != [0, 1, 1, -1, 1, -1, -1, 1]:
        raise ValueError("wrong phase coefficients or linear part")

    parity = [[(s & x).bit_count() % 2 for x in range(8)] for s in range(8)]
    target = [0] * 7 + [4]
    for x in range(8):
        if (sum(counts[s] * parity[s][x] for s in range(8)) - target[x]) % 8:
            raise ValueError("wrong CCZ phase")
    for r in range(1, 8):
        character = [1 - 2 * t for t in parity[r]]

        def moment(f):
            return sum(a * b for a, b in zip(character, f))

        if moment(target) % 8 != 4 or any(moment(parity[s]) != (-4 if s == r else 0)
                                          for s in range(1, 8)):
            raise ValueError("invalid phase lower bound")


def _magic(m, count):
    state = tuple((row[0],) for row in m)
    if count != 1 or state != ((H_SCALE,), (Z((1, 0, 1, 0), 1),)):
        raise ValueError("wrong two-term stabilizer decomposition")
    for p in (X, Y, PAULI_Z):
        image = matmul(p, state)
        if image == state or image == tuple((-v,) for (v,) in state):
            raise ValueError("a nonidentity Pauli stabilizes the ray")


def _rotation(m, p, q, r):
    """Check the norm equation and operator-norm error below 1/16."""
    u, t = m[0][0], m[1][0]
    if m != ((u, -t.conj()), (t, u.conj())) or u.norm() + t.norm() != ONE:
        raise ValueError("bad SU(2) completion")
    if p * p + q * q != r * r:
        raise ValueError("target is not unitary")
    z = Z((p, 0, -q, 0))
    target = diagonal(z, z.conj())
    residual = tuple(tuple(integer(r) * x - y for x, y in zip(row, goal))
                     for row, goal in zip(m, target))
    gram = matmul(dagger(residual), residual)
    loss = gram[0][0]
    if gram != diagonal(loss, loss) or not (integer(r * r) - integer(256) * loss).positive():
        raise ValueError("rotation exceeds tolerance")


def _target(name, m, tokens, count):
    targets = {
        "RING_H": H, "RING_S": diagonal(ONE, I), "RING_T": diagonal(ONE, W),
        "RING_CNOT": permutation(4, lambda x: (0, 3, 2, 1)[x]),
        "RING_H2": identity(2), "RING_S4": identity(2), "RING_HS3": diagonal(W, W),
        "RING_CCZ": diagonal(*([ONE] * 7), -ONE),
        "RING_TOFFOLI": permutation(8, lambda x: x ^ 4 if x & 3 == 3 else x),
    }
    if name in targets and m != targets[name]:
        raise ValueError("exact matrix target mismatch")
    if name in ("RING_CCZ", "RING_TOFFOLI"):
        if count != 7:
            raise ValueError("expected seven T or inverse T gates")
        _phase_polynomial(tokens if name == "RING_CCZ" else tokens[1:-1])
    elif name == "RING_MAGIC":
        _magic(m, count)
    elif name == "RING_BORN":
        if (m[0][0].norm(), m[1][0].norm()) != (Z((2, 1, 0, -1), 2), Z((2, -1, 0, 1), 2)):
            raise ValueError("wrong HTH probabilities")
    elif name in ("RING_RS5", "RING_RS13"):
        if count != 16:
            raise ValueError("wrong synthesis cost")
        _rotation(m, *((3, 4, 5) if name == "RING_RS5" else (5, 12, 13)))
    elif name == "RING_DRIFT" and (count != 100 or tokens != ["T0", "H0"] * 100):
        raise ValueError("wrong drift sequence")


def _parse_z(raw, real):
    parts = raw.split(",")
    if len(parts) != (3 if real else 5):
        raise ValueError("wrong basis width")
    if any(len(x) > 20 or not x.isascii() or not x.removeprefix("-").isdecimal() for x in parts):
        raise ValueError("invalid integer")
    vals = list(map(int, parts))
    if list(map(str, vals)) != parts or any(abs(x) >= (1 << 63) for x in vals):
        raise ValueError("noncanonical integer or coefficient out of range")
    k = vals.pop()
    if not 0 <= k <= 63 or (k and all(x % 2 == 0 for x in vals)):
        raise ValueError("noncanonical denominator")
    return Z((vals[0], vals[1], 0, -vals[1]) if real else tuple(vals), k)


def _parse_matrix(raw, d, real=False):
    entries = raw.split(";")
    if len(entries) != d * d:
        raise ValueError("wrong matrix size")
    return tuple(tuple(_parse_z(e, real) for e in entries[j:j+d]) for j in range(0, d*d, d))


def verify(name, payload):
    if name not in SPECS or len(payload) > 16384:
        raise ValueError("unknown or oversized ring record")
    n, canonical = SPECS[name]
    word, cost, entries, born = payload.split("|")
    tokens = word.split(",")
    if len(tokens) > 200 or any(not t for t in tokens):
        raise ValueError("invalid word length")
    count = sum(t[0] in "TD" for t in tokens)
    if str(count) != cost:
        raise ValueError("T count mismatch")
    m = evaluate(n, word)
    _target(name, m, tokens, count)
    d = 1 << n
    claimed, prob = _parse_matrix(entries, d), _parse_matrix(born, d, True)
    if matmul(dagger(claimed), claimed) != identity(d):
        raise ValueError("nonunitary matrix")
    if claimed != m:
        raise ValueError("matrix disagrees with circuit")
    for j in range(d):
        if any(prob[h][j] != m[h][j].norm() for h in range(d)):
            raise ValueError("Born weights disagree")
        if sum((row[j] for row in prob), ZERO) != ONE:
            raise ValueError("probabilities do not sum to one")
    if word != canonical:
        raise ValueError("noncanonical circuit")


def records():
    for name, (n, word) in SPECS.items():
        m = evaluate(n, word)
        cost = sum(g[0] in "TD" for g in word.split(","))
        values = [z for row in m for z in row]
        probs = [z.norm() for z in values]
        entries = ";".join(",".join(map(str, (*z.v, z.k))) for z in values)
        born = ";".join(",".join(map(str, (*p.real_pair(), p.k))) for p in probs)
        yield name, f"{word}|{cost}|{entries}|{born}"
