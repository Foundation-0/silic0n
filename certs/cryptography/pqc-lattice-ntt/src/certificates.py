"""Generate and validate arithmetic certificates. All claims are recalculated."""

from dataclasses import replace
import json
import sys
from pathlib import Path

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))

import contrast
import exact
import lattice
import reduction
from vectors import pairs


def _root(q, root):
    z, d = exact.RINGS[q]
    order = 2 * exact.N // d
    ok = exact.primitive(root, order, q)
    return dict(id=f"root-{q}-{root}", kind="root", q=q, root=root,
                order=order, half_power=pow(root, order // 2, q),
                full_power=pow(root, order, q), primitive=ok,
                degree=d, factors=list(exact.certify(q)) if root == z else [])


def _product(q, name, a, b):
    left, right = exact.ntt(a, q), exact.ntt(b, q)
    base = exact.basemul(left, right, q)
    return dict(id=f"product-{q}-{name}", kind="product", q=q, a=a, b=b,
                left=left, right=right, base=base, product=exact.intt(base, q))


def _twiddle(q):
    p = exact.plan(q)
    stage, *tail = p.forward_stages
    wrong = (stage[1] + 1) % q
    row = stage[:1] + (wrong,) + stage[2:]
    broken = replace(p, forward_stages=(row, *tail))
    a = list(range(exact.N))
    correct, actual = exact.evaluate(a, q), exact._forward(a, broken)
    errors = [i for i, (x, y) in enumerate(zip(correct, actual)) if x != y]
    if not errors:
        raise ValueError("wrong twiddle went undetected")
    return dict(id=f"twiddle-{q}", kind="twiddle", q=q, a=a, stage=0,
                index=1, expected=stage[1], replacement=wrong, errors=errors)


def _binary64():
    q = contrast.Q
    a, b = contrast.inputs()
    raw, _, _ = contrast.measure()
    # Keep the precision gap reproducible even if the local math library changes.
    return dict(id=f"binary64-{q}", kind="binary64", q=q, a=a, b=b,
                index=exact.N - 1, integer=raw, nearest=int(float(raw)),
                residue=raw % q)


def records():
    for q, (z, _) in exact.RINGS.items():
        yield _root(q, z)
        yield _root(q, z * z % q)
        yield _twiddle(q)
        for name, a, b in pairs(q):
            yield _product(q, name, a, b)
    yield _binary64()
    yield from lattice.records()
    yield from reduction.records()


def encode(record):
    return json.dumps(record, separators=(",", ":"), sort_keys=True, allow_nan=False)


def _check_product(row, q):
    fields = {"id", "kind", "q", "a", "b", "left", "right", "base", "product"}
    prefix = f"product-{q}-"
    if row.keys() != fields or not row["id"].startswith(prefix) or row["id"] == prefix:
        raise ValueError("invalid product header")
    for field in ("a", "b", "left", "right", "base", "product"):
        a = row[field]
        if (type(a) is not list or len(a) != exact.N
                or any(type(x) is not int or not -(1 << 31) <= x < 1 << 31 for x in a)):
            raise ValueError(f"invalid coefficients in {field}")
    a, b = row["a"], row["b"]
    for poly, name in ((a, "left"), (b, "right")):
        direct = exact.evaluate(poly, q)
        if direct != row[name] or direct != exact.ntt(poly, q):
            raise ValueError(f"incorrect {name} transform")
        if exact.intt(direct, q) != [x % q for x in poly]:
            raise ValueError("inverse mismatch")
    base = exact.basemul(row["left"], row["right"], q)
    if row["base"] != base or exact.intt(base, q) != row["product"]:
        raise ValueError("incorrect transform product")
    if exact.schoolbook(a, b, q) != row["product"]:
        raise ValueError("incorrect negacyclic product")


def verify(row):
    """Accept a true statement, including an accurately reported obstruction."""
    if type(row) is not dict or type(row.get("id")) is not str or not row["id"]:
        raise ValueError("missing certificate identifier")
    kind, q = row.get("kind"), row.get("q")
    if type(q) is not int or q not in exact.RINGS:
        raise ValueError("invalid modulus")
    if kind == "product":
        return _check_product(row, q)
    if kind == "reduction":
        return reduction.verify(row)
    if kind in ("lwe", "sis"):
        return lattice.verify(row)
    if kind == "root":
        z, _ = exact.RINGS[q]
        root = row.get("root")
        if type(root) is not int or root not in (z, z * z % q):
            raise ValueError("unknown root witness")
        expected = _root(q, root)
        if expected["primitive"] != (root == z):
            raise ValueError("unexpected order test")
    elif kind == "twiddle":
        expected = _twiddle(q)
    elif kind == "binary64":
        expected = _binary64()
    else:
        raise ValueError("unknown certificate kind")
    if encode(row) != encode(expected):
        raise ValueError(f"incorrect {kind} certificate")


def _object(items):
    obj = dict(items)
    if len(obj) != len(items):
        raise ValueError("duplicate JSON key")
    return obj


def _non_integer(token):
    raise ValueError(f"forbidden numeric literal {token!r}")


def parse(line):
    """Parse one canonical JSON line without a trailing newline."""
    try:
        row = json.loads(line, object_pairs_hook=_object,
                         parse_float=_non_integer, parse_constant=_non_integer)
        if encode(row) != line:
            raise ValueError("noncanonical serialization")
        verify(row)
    except RecursionError as exc:
        raise ValueError("record nested too deeply") from exc
    return row


def check_file(path):
    """Check arithmetic, unique identities, fixture content, order and coverage."""
    expected = iter(records())
    checked = []
    seen = set()
    with path.open("r", encoding="ascii", newline="") as source:
        for number, line in enumerate(source, 1):
            try:
                if not line.endswith("\n"):
                    raise ValueError("unterminated line")
                row = parse(line[:-1])
                if row["id"] in seen:
                    raise ValueError("repeated identity")
                if encode(next(expected, None)) != line[:-1]:
                    raise ValueError("wrong fixture or order")
                seen.add(row["id"])
                checked.append(row)
            except ValueError as exc:
                raise ValueError(f"line {number} of {path.name} failed ({exc})") from exc
    if next(expected, None) is not None:
        raise ValueError("missing certificates")
    return checked
