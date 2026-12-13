"""Contextuality, CHSH and two formal Tsirelson identities."""

from dataclasses import dataclass
from fractions import Fraction
from itertools import combinations, product


_STANDARD = "r/2:1,0,-r/2,-r/2;r/2:0,1,-r/2,r/2"
_INTEGRAL = "1:1-r,1,1-r,1;r-1:1,1,-r,0;r-1:r,0,-1,-1"


def records():
    yield "BELL_FACET", "++--+-+--+-+--++|9,8,8|5,4,4|2"
    yield "BELL_GHZ", "XXX,XYY,YXY,YYX|+---|1111|2,4"
    yield "BELL_PHI", "Phi+|I,H,sHtHS,sHTHS|Z,X,(Z+X)/r,(Z-X)/r|+++-|0+2r"
    yield "BELL_PR", "1001,1001,1001,0110|4|16>8"
    yield "BELL_SOS", _STANDARD + "|" + _INTEGRAL
    yield "BELL_SQUARE", "XI,IX,XX,IZ,ZI,ZZ,XZ,ZX,YY|+++++-|111111|5/6,6/6"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def pauli(word, n):
    require(len(word) == n and set(word) <= set("IXYZ"), "Pauli string")
    x = sum(1 << i for i, p in enumerate(word) if p in "XY")
    z = sum(1 << i for i, p in enumerate(word) if p in "YZ")
    return x, z, (x & z).bit_count() % 4


def commuting_product(terms):
    for (x, z, _), (u, v, _) in combinations(terms, 2):
        require(((x & v) ^ (z & u)).bit_count() % 2 == 0, "commutator")
    a = b = phase = 0
    for x, z, r in terms:
        phase += r + 2 * (b & x).bit_count()
        a ^= x
        b ^= z
    return a, b, phase % 4


def parity_scores(rows, eigen, witness, n):
    """Prove y^T C = 0 and y^T b = 1, then enumerate the attainable scores."""
    require(witness == "1" * len(rows), "parity multiplier")
    lhs = rhs = 0
    for y, row, sign in zip(witness, rows, eigen, strict=True):
        if y == "1":
            lhs ^= row
            rhs ^= (sign == "-")
    require(lhs == 0 and rhs == 1, "parity obstruction")
    return {sum(1 if ((row & assignment).bit_count() % 2 == (s == "-")) else -1
                for row, s in zip(rows, eigen, strict=True))
            for assignment in range(1 << n)}


def square(payload):
    grid, signs, witness, optimum = payload.split("|")
    words = grid.split(",")
    require(len(words) == 9 and (words[0], words[1], words[3], words[4]) ==
            ("XI", "IX", "IZ", "ZI"), "square anchors")
    terms = [pauli(w, 2) for w in words]
    contexts = [range(i, i + 3) for i in (0, 3, 6)] + [range(j, 9, 3) for j in range(3)]
    require(signs == "+++++-", "square signs")
    for row, sign in zip(contexts, signs, strict=True):
        result = commuting_product([terms[i] for i in row])
        require(result == (0, 0, 2 if sign == "-" else 0), "context product")
    scores = parity_scores([sum(1 << i for i in row) for row in contexts], signs, witness, 9)
    require(max(scores) == 4 and optimum == "5/6,6/6", "square optimum")


def ghz(payload):
    words, signs, witness, bounds = payload.split("|")
    terms = [pauli(w, 3) for w in words.split(",")]
    require(words == "XXX,XYY,YXY,YYX" and signs == "+---", "GHZ observables")
    require(commuting_product(terms) == (0, 0, 2), "GHZ product")
    for (x, z, r), sign in zip(terms, signs, strict=True):
        for ket in (0, 7):
            phase = (r + 2 * (z & ket).bit_count()) % 4
            require(ket ^ x == 7 - ket and phase == (2 if sign == "-" else 0),
                    "GHZ eigenvector")
    masks = [sum(1 << (2*i + (p == "Y")) for i, p in enumerate(w)) for w in words.split(",")]
    scores = parity_scores(masks, signs, witness, 6)
    require(scores == {-2, 2} and bounds == "2,4", "Mermin bounds")


def rank(matrix):
    rows = [[Fraction(x) for x in row] for row in matrix]
    r = 0
    for j in range(len(rows[0])):
        pivot = next((i for i in range(r, len(rows)) if rows[i][j]), None)
        if pivot is None:
            continue
        rows[r], rows[pivot] = rows[pivot], rows[r]
        for i in range(r + 1, len(rows)):
            f = rows[i][j] / rows[r][j]
            rows[i] = [x - f*y for x, y in zip(rows[i], rows[r], strict=True)]
        r += 1
    return r


def facet(payload):
    signs, full, projected, bound = payload.split("|")
    vertices = []
    require(len(signs) == 16 and bound == "2", "strategies")
    for sign, (a, b, c, d) in zip(signs, product((1, -1), repeat=4), strict=True):
        s = a*c + a*d + b*c - b*d
        require(abs(s) == 2 and sign == ("+" if s > 0 else "-"), "local CHSH")
        vertices.append([1, a*c, a*d, b*c, b*d, a, b, c, d])
    for width, claim, expected in [(9, full, [9, 8, 8]), (5, projected, [5, 4, 4])]:
        ranks = [rank([v[:width] for v, s in zip(vertices, signs, strict=True) if s in subset])
                 for subset in ("+-", "+", "-")]
        require(ranks == expected and claim == ",".join(map(str, ranks)), "facet rank")


def pr(payload):
    table, score, comparison = payload.split("|")
    rows = table.split(",")
    require(len(rows) == 4, "PR settings")
    chsh = 0
    for index, row in enumerate(rows):
        require(len(row) == 4 and set(row) <= set("01"), "PR numerators")
        a, b, c, d = map(int, row)
        require(a + b == c + d == a + c == b + d == 1, "PR marginals")
        chsh += (1 if index < 3 else -1) * (a + d - b - c)
    require(chsh == 8 and score == "4", "PR algebraic optimum")
    require((chsh // 2)**2 > 8 and comparison == "16>8", "PR versus SOS")


@dataclass(frozen=True)
class K:
    """a + b sqrt(2) + i (c + d sqrt(2))."""
    a: int | Fraction = 0
    b: int | Fraction = 0
    c: int | Fraction = 0
    d: int | Fraction = 0

    def conj(self):
        return K(self.a, self.b, -self.c, -self.d)

    def __add__(self, v):
        return K(self.a + v.a, self.b + v.b, self.c + v.c, self.d + v.d)

    def __neg__(self):
        return K(-self.a, -self.b, -self.c, -self.d)

    def __sub__(self, v):
        return self + (-v)

    def __mul__(self, v):
        a, b, c, d = self.a, self.b, self.c, self.d
        p, q, r, s = v.a, v.b, v.c, v.d
        return K(a*p+2*b*q-c*r-2*d*s, a*q+b*p-c*s-d*r,
                 a*r+2*b*s+c*p+2*d*q, a*s+b*r+c*q+d*p)


ZERO, ONE, ROOT = K(), K(1), K(0, 1)
HALF = Fraction(1, 2)
R = K(0, HALF)
ID = ((ONE, ZERO), (ZERO, ONE))
X = ((ZERO, ONE), (ONE, ZERO))
Z = ((ONE, ZERO), (ZERO, -ONE))


def dagger(m):
    return tuple(tuple(entry.conj() for entry in col) for col in zip(*m, strict=True))


def matmul(a, b):
    return tuple(tuple(sum((x*y for x, y in zip(row, col, strict=True)), ZERO)
                       for col in zip(*b, strict=True)) for row in a)


def axis(circuit):
    gates = {"I": ID, "H": ((R, R), (R, -R)), "S": ((ONE, ZERO), (ZERO, K(0, 0, 1))),
             "T": ((ONE, ZERO), (ZERO, K(0, HALF, 0, HALF)))}
    u = ID
    for step in circuit:
        gate = gates[step.upper()]
        u = matmul(dagger(gate) if step.islower() else gate, u)
    require(matmul(dagger(u), u) == ID, "basis unitary")
    return matmul(matmul(dagger(u), Z), u)


def phi(payload):
    state, circuits, targets, signs, claim = payload.split("|")
    require(state == "Phi+" and circuits == "I,H,sHtHS,sHTHS", "Bell experiment")
    axes = [axis(c) for c in circuits.split(",")]
    require(targets == "Z,X,(Z+X)/r,(Z-X)/r" and
            axes == [Z, X, ((R, R), (R, -R)), ((R, -R), (-R, -R))], "Bell axes")
    require(signs == "+++-", "correlator signs")
    expectation = ZERO
    for sign, (a, b) in zip(signs, product(axes[:2], axes[2:]), strict=True):
        # Both ket and bra have support only on |00> and |11>.
        value = sum((R * a[i][j] * b[i][j] * R for i, j in product(range(2), repeat=2)), ZERO)
        require(value == (R if sign == "+" else -R), "correlator")
        expectation += value if sign == "+" else -value
    require(expectation == K(0, 2) and claim == "0+2r", "quantum CHSH")


def reduce_word(word):
    """Commute the parties past each other and cancel adjacent repetitions."""
    result = ""
    for party in ("ab", "cd"):
        stack = []
        for letter in word:
            if letter in party:
                if stack and letter == stack[-1]:
                    stack.pop()
                else:
                    stack.append(letter)
        result += "".join(stack)
    return result


def check_squares(witness, scale):
    scalars = {"0": ZERO, "1": ONE, "-1": -ONE, "r": ROOT, "-r": -ROOT,
               "r/2": R, "-r/2": -R, "1-r": ONE-ROOT, "r-1": ROOT-ONE}
    factors = witness.split(";")
    require(len(factors) == scale + 1, "number of squares")
    polynomial = {}
    for factor in factors:
        weight, coefficients = factor.split(":")
        entries = coefficients.split(",")
        # r > 1 follows from r positive and r^2 > 1.
        require(weight in ("1", "r/2", "r-1") and (ROOT*ROOT).a > 1, "SOS positivity")
        require(len(entries) == 4 and all(k in scalars for k in entries), "SOS entries")
        if scale == 2:
            require(all("/" not in k for k in [weight] + entries), "integral SOS")
        residual = dict(zip("abcd", (scalars[k] for k in entries), strict=True))
        for a, b in product(residual, repeat=2):
            monomial = reduce_word(a[::-1] + b)
            term = scalars[weight] * residual[a].conj() * residual[b]
            polynomial[monomial] = polynomial.get(monomial, ZERO) + term
    nonzero = {m: c for m, c in polynomial.items() if c != ZERO}
    target = {"": K(0, 2*scale), "ac": K(-scale), "ad": K(-scale),
              "bc": K(-scale), "bd": K(scale)}
    require(nonzero == target, "SOS identity")


def sos(payload):
    standard, integral = payload.split("|")
    check_squares(standard, 1)
    check_squares(integral, 2)
    require((standard, integral) == (_STANDARD, _INTEGRAL), "canonical SOS order")


def verify(name, payload):
    checks = {"BELL_FACET": facet, "BELL_GHZ": ghz, "BELL_PHI": phi,
              "BELL_PR": pr, "BELL_SOS": sos, "BELL_SQUARE": square}
    require(name in checks, "Bell record")
    checks[name](payload)
