"""Generate and check canonical integer rows. Run from the study directory."""
from fractions import Fraction as F
import hashlib
import json
import sys


def require(ok, message):
    if not ok:
        raise ValueError(message)


def ratio(value):
    return [value.numerator, value.denominator]


def cleared(value):
    require(value.denominator == 1, "uncleared voltage")
    return value.numerator


def network(edges, volts, shift, interior):
    """All voltages have already been multiplied by a common denominator."""
    require(all(g > 0 for _, _, g in edges), "conductance")
    require(all(not h or i in interior for i, h in enumerate(shift)), "boundary")

    def currents(v):
        net = [0] * len(v)
        for i, j, g in edges:
            current = g * (v[i] - v[j])
            net[i] += current
            net[j] -= current
        return net

    def power(v):
        return sum(g * (v[i] - v[j]) ** 2 for i, j, g in edges)

    net = currents(volts)
    require(all(net[i] == 0 for i in interior), "Kirchhoff")
    cross = 2 * sum(g * (volts[i] - volts[j]) * (shift[i] - shift[j])
                    for i, j, g in edges)
    p, q = power(volts), power(shift)
    shifted = power([v + h for v, h in zip(volts, shift)])
    require(p >= 0 and q > 0 and cross == 0 and shifted == p + q, "Thomson")
    return [p, q, cross, shifted], net


def series(i):
    a, b, h = i, i + 2, i
    scale = a + b
    center = F(a, scale)
    x = cleared(center * scale)
    powers, net = network([(0, 1, a), (1, 2, b)], [scale, x, 0], [0, h, 0], [1])
    conductance = 1 / (F(1, a) + F(1, b))
    require(net[0] == scale * conductance and powers[0] == scale**2 * conductance,
            "series effective conductance")
    return [a, b, h, scale, x, *ratio(conductance), *powers]


def star(i):
    arms = [i, i + 1, i + 3]
    scale = sum(arms)
    terminals = [scale, 0, -scale]
    center = cleared(F(sum(g * v for g, v in zip(arms, terminals)), scale))
    powers, net = network([(k, 3, g) for k, g in enumerate(arms)],
                          terminals + [center], [0, 0, 0, -i], [3])
    delta = [F(0)] * 3
    delta_power = F(0)
    row = [*arms, -i, scale, center]
    for j, k in [(0, 1), (1, 2), (2, 0)]:
        g = F(arms[j] * arms[k], scale)
        drop = terminals[j] - terminals[k]
        delta[j] += g * drop
        delta[k] -= g * drop
        delta_power += g * drop**2
        row.extend(ratio(g))
    require(delta == net[:3] and delta_power == powers[0], "star-delta")
    return [*row, *powers]


def bridge(i):
    a, b, c, d, t = i, i + 1, 2*i, 2*(i+1) + i % 2, 3
    p, q = a + b + t, c + d + t
    scale = p*q - t*t
    # Eliminate the right node, then back-substitute.
    left = (a + F(t*c, q)) / (p - F(t*t, q))
    right = (c + t*left) / q
    x, y = cleared(scale * left), cleared(scale * right)
    edges = [(0, 1, a), (1, 3, b), (0, 2, c), (2, 3, d), (1, 2, t)]
    powers, net = network(edges, [scale, x, y, 0], [0, i, -1, 0], [1, 2])
    g = a*(1-left) + c*(1-right)
    shunt = t*(left-right)
    require((shunt == 0) == (a*d == b*c) and x-y == a*d-b*c, "balance")
    require(scale*g == -net[3] and scale**2*g == powers[0], "bridge conductance")
    return [a, b, c, d, t, i, -1, scale, x, y, *ratio(g), *ratio(shunt), *powers]


def ladder(n):
    r, c = 3, 2
    delay = sum(r * (n-j) * c for j in range(n))
    require(2*delay == r*c*n*(n+1), "Elmore")
    return [n, r, c, delay]


def repeater(n):
    alpha, b = 3, 12
    a = alpha*n*n

    def delay(m):
        return F(a, m) + b*m

    # All m > n are on the increasing side since alpha <= b.
    m = min(range(1, n+1), key=delay)
    require((m-1)*m*b <= a <= m*(m+1)*b, "integer optimum")
    gap = (a + m*m*b)**2 - 4*m*m*a*b
    require(gap == (a-m*m*b)**2, "square gap")
    first = next(j for j in range(1, 4*b+2) if alpha*j*j > 4*b)
    driven = next(j for j in range(1, 2*b+2) if alpha*j*j > 2*b)
    require((n >= first) == (delay(2) < a), "bare threshold")
    require((n >= driven) == (delay(2) < delay(1)), "driven threshold")
    return [n, alpha, b, a, m, *ratio(delay(m)), gap, first, driven]


def energy(i):
    # One unit = 0.01 fF. Include equality, each one-sided slack, and both.
    k = 8
    cl, ca = 25, 200
    m = 64 + 16*((i-1) // 2)
    cb = (k+1)*cl + 75*((i-1) % 2)
    vn, cim = m*cb, m*cl+ca
    require(cb >= (k+1)*cl and m*cl >= k*ca, "budget")
    strict = cb > (k+1)*cl or m*cl > k*ca
    require(vn >= k*cim and (vn > k*cim) == strict, "energy gap")
    return [m, cb, cl, ca, k, vn, cim, *ratio(F(vn, cim)), int(strict)]


def cancellation(i):
    n = i << 27
    a, b, c, d, t = n, n-1, n+1, n, 1
    scale = (a+b)*(c+d) + t*(a+b+c+d)
    current = F(t*(a*d-b*c), scale)
    require(current.numerator == 1 and current > 0, "near balance")
    return [a, b, c, d, t, a*d-b*c, *ratio(current)]


TABLES = [(series, 12), (star, 12), (bridge, 12), (ladder, 64),
          (repeater, 64), (energy, 12), (cancellation, 1)]
FILE = "certificate.json"


def generate():
    return {f.__name__: [f(i) for i in range(1, count+1)] for f, count in TABLES}


def encode(doc):
    return (json.dumps(doc, separators=(",", ":")) + "\n").encode("ascii")


def valid_row(f, i, row):
    return (type(row) is list and all(type(x) is int for x in row)
            and row == f(i))


def verify(doc):
    require(type(doc) is dict and list(doc) == [f.__name__ for f, _ in TABLES], "keys")
    accepted = rejected = classes = strict = balanced = tight = 0
    for f, count in TABLES:
        rows = doc[f.__name__]
        require(type(rows) is list and len(rows) == count, "row count")
        for i, row in enumerate(rows, 1):
            require(valid_row(f, i, row), f.__name__ + " row " + str(i))
            if f is energy:
                strict += row[-1]
            if f is bridge:
                balanced += row[12] == 0
            if f is repeater:
                tight += row[7] == 0
            # Each (table, column) is a distinct field. Exercise the same
            # semantic predicate as above, independently of byte and hash checks.
            for j in range(len(row)):
                bad = row.copy()
                bad[j] += 1
                if valid_row(f, i, bad):
                    accepted += 1
                else:
                    rejected += 1
                classes += i == 1
    require(accepted == 0 and rejected >= 80 and classes >= 8, "tamper coverage")
    print(" ".join(name + "=" + str(len(rows)) for name, rows in doc.items()))
    print(f"balanced={balanced} tight={tight} strict={strict}")
    print(f"mutants={rejected} classes={classes} accepted={accepted}")


def main():
    require(sys.argv[1:] in ([], ["--write"]), "usage: verify_conductive_elmore.py [--write]")
    if sys.argv[1:]:
        raw = encode(generate())
        with open(FILE, "wb") as out:
            out.write(raw)
        with open(FILE + ".sha256", "w", encoding="ascii") as out:
            out.write(hashlib.sha256(raw).hexdigest() + "  " + FILE + "\n")
    with open(FILE, "rb") as source:
        raw = source.read()
    doc = json.loads(raw)
    require(raw == encode(doc), "noncanonical encoding")
    verify(doc)
    with open(FILE + ".sha256", "rb") as source:
        expected = hashlib.sha256(raw).hexdigest() + "  " + FILE + "\n"
        require(source.read() == expected.encode("ascii"), "digest")


if __name__ == "__main__":
    main()
