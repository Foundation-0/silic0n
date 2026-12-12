"""Exact polynomial and view checks for prime-field sharing certificates.

Coefficients are constant first. The caller validates the schema and primality.
"""

from itertools import combinations, product
from math import comb, prod


def _require(ok, reason):
    if not ok:
        raise ValueError(reason)


def _eval(coeffs, x, p):
    acc = 0
    for c in reversed(coeffs):
        acc = (acc * x + c) % p
    return acc


def _multiply(f, g, p):
    coeffs = [0] * (len(f) + len(g) - 1)
    for i, a in enumerate(f):
        for j, b in enumerate(g):
            coeffs[i + j] += a * b
    return [c % p for c in coeffs]


def _vanishing(nodes, p):
    coeffs = [1]
    for x in nodes:
        coeffs = _multiply(coeffs, [-x, 1], p)
    return coeffs


def _basis(nodes, p):
    """Build full cardinal polynomials and check two polynomial identities."""
    basis = []
    for i, x in enumerate(nodes):
        numerator = _vanishing(nodes[:i] + nodes[i + 1:], p)
        scale = pow(_eval(numerator, x, p), -1, p)
        poly = [c * scale % p for c in numerator]
        for j, y in enumerate(nodes):
            _require(_eval(poly, y, p) == int(i == j), "Kronecker delta")
        basis.append(poly)
    for j, col in enumerate(zip(*basis)):
        _require(sum(col) % p == int(j == 0), "partition of unity")
    return basis


def _interpolate(basis, values, p):
    return [sum(c * y for c, y in zip(col, values)) % p for col in zip(*basis)]


def _all_subsets(xs, width, columns, p):
    """Recover every coefficient, including the secret at index zero."""
    count = 0
    for indices in combinations(range(len(xs)), width):
        basis = _basis([xs[i] for i in indices], p)
        for shares, coeffs in columns:
            values = [shares[i] for i in indices]
            _require(_interpolate(basis, values, p) == coeffs, "interpolation")
        count += 1
    _require(count == comb(len(xs), width), "incomplete subset coverage")
    return count


def _determinant(nodes, first_power, p):
    """Eliminate the square matrix of consecutive powers at the given nodes."""
    n = len(nodes)
    rows = [[pow(x, j + first_power, p) for j in range(n)] for x in nodes]
    det = 1
    for i in range(n):
        pivot = next((j for j in range(i, n) if rows[j][i]), None)
        if pivot is None:
            return 0
        if pivot != i:
            rows[i], rows[pivot] = rows[pivot], rows[i]
            det = -det
        det = det * rows[i][i] % p
        inv = pow(rows[i][i], -1, p)
        for j in range(i + 1, n):
            factor = rows[j][i] * inv % p
            for k in range(i, n):
                rows[j][k] = (rows[j][k] - factor * rows[i][k]) % p
    return det


def _exhaustive_views(nodes, p, translate):
    """Enumerate the image of every mask, including those of lower degree."""
    masks = [tuple(_eval((0, *tail), x, p) for x in nodes)
             for tail in product(range(p), repeat=len(nodes))]
    size = p ** len(nodes)
    if translate:
        _require(len(masks) == len(set(masks)) == size, "incomplete mask image")
        return size
    for secret in range(p):
        views = {tuple((secret + y) % p for y in mask) for mask in masks}
        _require(len(masks) == len(views) == size, "nonuniform view distribution")
    return size


def _secrecy(xs, ys, t, p):
    subsets = candidates = views = translated = 0
    if (p, t) == (257, 3):
        # Every nonzero secret translates both coordinates of the zero-secret
        # image by the same permutation. Check each permutation once.
        for s in range(1, p):
            _require(len({(y + s) % p for y in range(p)}) == p, "translation")
    for indices in combinations(range(len(xs)), t - 1):
        nodes = [xs[i] for i in indices]
        # Fixing s gives A * tail = y - s for A_ij = x_i^(j+1).
        # A nonzero determinant gives a unique solution for every (s, y).
        expected = prod(nodes) * prod(b - a for a, b in combinations(nodes, 2)) % p
        _require(_determinant(nodes, 1, p) == expected != 0, "singular mask map")
        subsets += 1
        if p in (17, 257):
            values = [ys[i] for i in indices]
            basis = _basis([0, *nodes], p)
            base = _interpolate(basis, [0, *values], p)
            lower_degree = 0
            for s in range(p):
                poly = [(a + s * b) % p for a, b in zip(base, basis[0])]
                _require(poly[0] == s and [_eval(poly, x, p) for x in nodes] == values,
                         "inconsistent candidate")
                lower_degree += int(poly[-1] == 0)
                candidates += 1
            _require(lower_degree == 1, "missing lower-degree candidate")
        if (p == 17 and t <= 3) or (p == 257 and t == 2):
            views += _exhaustive_views(nodes, p, translate=False)
        elif (p, t) == (257, 3):
            translated += _exhaustive_views(nodes, p, translate=True)
    _require(subsets == comb(len(xs), t - 1), "incomplete secrecy coverage")
    return dict(secrecy_subsets=subsets, candidate_secrets=candidates,
                exhaustive_views=views, exhaustive_assignments=views * p,
                translated_views=translated)


def _obstructions(row):
    p, t, xs = row["p"], row["t"], row["xs"]
    ys, products = row["ys"], row["products"]
    duplicate = row["duplicate"]
    _require(duplicate == [xs[0], xs[0], *xs[2:]], "duplicate witness")
    _require(_determinant(duplicate[:t], 0, p) == 0, "duplicate determinant")
    # The zero polynomial and this monic polynomial agree at all t nodes.
    kernel = _vanishing(xs[:1] + xs[2:t], p)
    _require(kernel[0] != 0 and all(_eval(kernel, x, p) == 0 for x in duplicate[:t]),
             "duplicate ambiguity")

    basis = _basis(xs[:t], p)
    # A monic degree-t product aliases by exactly the vanishing polynomial.
    # This construction works for every t >= 2 and every set of t nodes.
    h = _multiply([1] + [0] * (t - 2) + [1], [1, 1], p)
    vanishing = _vanishing(xs[:t], p)
    low = _interpolate(basis, [_eval(h, x, p) for x in xs[:t]], p)
    _require(low + [0] == [(a - b) % p for a, b in zip(h, vanishing)]
             and low[0] != h[0], "monic degree overflow")
    alias = _interpolate(basis, products[:t], p)
    _require(alias[0] == row["overflow"] != row["f"][0] * row["g"][0] % p,
             "degree overflow")
    _require(any(_eval(alias, x, p) != y for x, y in zip(xs[t:], products[t:])),
             "missing degree overflow discrepancy")

    # Exactly t values still interpolate. The extra point reveals the change.
    altered = [(ys[0] + 1) % p, *ys[1:t]]
    forged = _interpolate(basis, altered, p)
    _require(forged[0] == row["tampered"] != row["f"][0], "tamper witness")
    _require(_eval(forged, xs[t], p) != ys[t], "undetected share corruption")


def verify(row):
    """Verify one sharing certificate and return counts of checked instances."""
    p, t, xs = row["p"], row["t"], row["xs"]
    f, g, ys, zs = row["f"], row["g"], row["ys"], row["zs"]
    sums, products = row["sums"], row["products"]
    _require(2 <= t == len(f) == len(g) and 2 * t - 1 <= len(xs), "dimensions")
    _require(len(set(xs)) == len(xs) and all(0 < x < p for x in xs), "nodes")
    _require(all(0 <= c < p for c in f + g) and f[-1] != 0 and g[-1] != 0, "coefficients")
    added = [(a + b) % p for a, b in zip(f, g)]
    multiplied = _multiply(f, g, p)
    _require(len(multiplied) == 2 * t - 1 and multiplied[-1] != 0, "degree doubling")
    columns = [(ys, f), (zs, g), (sums, added)]
    for values, poly in [*columns, (products, multiplied)]:
        _require([_eval(poly, x, p) for x in xs] == values, "inconsistent shares")
    _require(sums == [(y + z) % p for y, z in zip(ys, zs)], "share sum")
    _require(products == [(y * z) % p for y, z in zip(ys, zs)], "share product")
    _obstructions(row)
    small = _all_subsets(xs, t, columns, p)
    large = _all_subsets(xs, 2 * t - 1, [(products, multiplied)], p)
    counts = _secrecy(xs, ys, t, p)
    counts.update(sharing_rows=1, t_subsets=small, product_subsets=large,
                  delta_entries=small * t**2 + large * (2 * t - 1)**2,
                  overflow_obstructions=1, duplicate_obstructions=1, tamper_obstructions=1)
    return counts
