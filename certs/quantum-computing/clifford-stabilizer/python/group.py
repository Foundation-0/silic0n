"""Projective Clifford actions, using i**r X**x Z**z as normal form."""

from collections import Counter, deque


def multiply(left, right):
    x, z, r = left
    u, v, s = right
    return x ^ u, z ^ v, (r + s + 2 * (z & u).bit_count()) % 4


def bracket(left, right):
    x, z, _ = left
    u, v, _ = right
    return ((x & v).bit_count() + (z & u).bit_count()) % 2


def pauli_table():
    values = [(i & 3, i >> 2, 0) for i in range(16)]
    table = []
    for p in values:
        for q in values:
            x, z, r = multiply(p, q)
            b = bracket(p, q)
            if multiply(q, p) != (x, z, r ^ (b << 1)):
                raise ValueError("Pauli commutator")
            table.append(f"{x + 4*z:x}{r}{b}")
            for s in values:
                if multiply(multiply(p, q), s) != multiply(p, multiply(q, s)):
                    raise ValueError("Pauli associativity")
    return "".join(table)


def basis(n):
    return ([(1 << j, 0, 0) for j in range(n)]
            + [(0, 1 << j, 0) for j in range(n)])


def images(n, gate, a=0, b=1):
    """Images of all generators, in X then Z order."""
    cols = basis(n)
    if gate == "H":
        cols[a], cols[n + a] = cols[n + a], cols[a]
    elif gate == "S":
        cols[a] = (1 << a, 1 << a, 1)
    elif gate == "CNOT":
        cols[a] = multiply(cols[a], cols[b])
        cols[n + b] = multiply(cols[n + b], cols[n + a])
    elif gate == "CZ":
        cols[a] = multiply(cols[a], cols[n + b])
        cols[b] = multiply(cols[b], cols[n + a])
    elif gate == "SWAP":
        for i in (0, n):
            cols[i + a], cols[i + b] = cols[i + b], cols[i + a]
    else:
        raise ValueError("generator")
    return cols


def apply(cols, p):
    n = len(cols) // 2
    x, z, r = p
    bits = x | z << n
    out = (0, 0, r)
    for j, col in enumerate(cols):
        if bits & (1 << j):
            out = multiply(out, col)
    return out


def check_form(n, cols):
    if len(cols) != 2*n:
        raise ValueError("column count")
    for j, p in enumerate(cols):
        if multiply(p, p) != (0, 0, 0):
            raise ValueError("generator is not an involution")
        for k, q in enumerate(cols):
            if bracket(p, q) != int(abs(j - k) == n):
                raise ValueError("symplectic form")


def encode(cols):
    return ",".join(f"{x}{z}{r}" for x, z, r in cols)


def order(n):
    """Compare two orbits and their distance histograms with exact upper bounds."""
    gates = [images(n, g, a) for a in range(n) for g in ("H", "S")]
    if n == 2:
        gates.extend(images(n, g) for g in ("CNOT", "CZ", "SWAP"))
    # Cache letter substitutions, including every phase of each Pauli.
    substitutions = []
    for cols in gates:
        check_form(n, cols)
        substitutions.append({(x, z, r): apply(cols, (x, z, r))
                              for x in range(1 << n)
                              for z in range(1 << n) for r in range(4)})
    symp = 1
    for j in range(1, n + 1):
        symp *= ((1 << (2*j)) - 1) * (1 << (2*j - 1))
    answers = []
    for signed, limit in ((False, symp), (True, symp << (2*n))):
        identity = tuple(basis(n))
        seen = {identity}
        queue = deque([(identity, 0)])
        layers = Counter()
        while queue:
            frame, depth = queue.popleft()
            layers[depth] += 1
            for subst in substitutions:
                nxt = tuple(map(subst.__getitem__, frame))
                if not signed:
                    nxt = tuple((x, z, 0) for x, z, _ in nxt)
                if nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, depth + 1))
        if len(seen) != limit:
            raise ValueError("incomplete Clifford orbit")
        answers.append(f"{limit}/" + ",".join(map(str, layers.values())))
    return "|".join(answers)


_GENERATORS = {"H": 1, "S": 1, "CNOT": 2, "CZ": 2, "SWAP": 2}


def records():
    yield "GROUP_PAULI2", pauli_table()
    for gate, n in _GENERATORS.items():
        yield "GROUP_" + gate, encode(images(n, gate))
    for n in (1, 2):
        yield f"GROUP_ORDER{n}", order(n)


def verify(name, payload):
    if not name.startswith("GROUP_"):
        raise ValueError("group prefix")
    key = name.removeprefix("GROUP_")
    if key in _GENERATORS:
        n = _GENERATORS[key]
        if len(payload) != 8*n - 1:
            raise ValueError("generator payload length")
        cols = []
        for token in payload.split(","):
            if len(token) != 3 or any(c not in "0123" for c in token):
                raise ValueError("Pauli column")
            cols.append(tuple(map(int, token)))
        check_form(n, cols)
        if cols != images(n, key):
            raise ValueError("generator action")
    elif key == "PAULI2":
        if payload != pauli_table():
            raise ValueError("multiplication table")
    elif key in ("ORDER1", "ORDER2"):
        if payload != order(int(key[-1])):
            raise ValueError("orbit histogram")
    else:
        raise ValueError("unknown group certificate")
