"""Check truth assignments, implication paths, Horn trails and obstructions."""

import argparse
import json
import sys
from itertools import combinations
from pathlib import Path


class Invalid(ValueError):
    """The claim does not follow from the certificate."""


def require(test, reason):
    if not test:
        raise Invalid(reason)


def keys(obj, *names):
    return type(obj) is dict and obj.keys() == set(names)


def literal(x, n):
    return type(x) is int and x != 0 and -n <= x <= n


def formula(n, clauses):
    require(type(n) is int and n >= 0 and type(clauses) is list, "invalid formula")
    for c in clauses:
        require(type(c) is list and all(literal(x, n) for x in c), "bad clause")


def truth(n, clauses, model):
    require(type(model) is list and len(model) == n, "bad model length")
    require(all(type(v) is int and v in (0, 1) for v in model), "bad bit")
    for c in clauses:
        require(any(model[abs(x) - 1] == int(x > 0) for x in c), "false clause")


def check_two(n, clauses, proof):
    """Return the certified SAT bit. Raise Invalid for any unproved claim."""
    formula(n, clauses)
    require(all(len(c) <= 2 for c in clauses), "not a 2-CNF")
    if keys(proof, "model"):
        truth(n, clauses, proof["model"])
        return True

    require(keys(proof, "variable", "forward", "backward"), "bad path certificate")
    limit = n
    edges = set()
    for c in clauses:
        if not c:
            limit = n + 1
            edges.update({(-limit, limit), (limit, -limit)})
        else:
            for i, x in enumerate(c):
                edges.add((-x, c[len(c) - i - 1]))
    v = proof["variable"]
    require(literal(v, limit) and v > 0, "invalid witness variable")
    for start, path in [(v, proof["forward"]), (-v, proof["backward"])]:
        require(type(path) is list and 2 <= len(path) <= 2 * limit, "bad path length")
        require(all(literal(x, limit) for x in path), "bad path vertex")
        require(path[0] == start and path[-1] == -start, "wrong endpoints")
        require(len(set(path)) == len(path), "path repeats a vertex")
        for i in range(1, len(path)):
            require((path[i - 1], path[i]) in edges, "unsupported implication")
    return False


def check_horn(n, clauses, proof):
    """Inductively check that each marked variable is forced by its reason."""
    formula(n, clauses)
    for c in clauses:
        require(len({x for x in c if x > 0}) <= 1, "non-Horn clause")
    sat = keys(proof, "steps", "model")
    require(sat or keys(proof, "steps", "conflict"), "bad Horn certificate")
    steps = proof["steps"]
    require(type(steps) is list and len(steps) <= n, "bad trail length")
    marked = set()

    def remaining(i):
        require(type(i) is int and 0 <= i < len(clauses), "bad reason index")
        return {x for x in clauses[i] if -x not in marked}

    for reason in steps:
        unit = remaining(reason)
        require(len(unit) == 1, "reason is not unit")
        head = unit.pop()
        require(head > 0 and head not in marked, "reason does not force a new head")
        marked.add(head)
    if sat:
        truth(n, clauses, proof["model"])
        support = {i + 1 for i, v in enumerate(proof["model"]) if v}
        require(support == marked, "model contains unforced bits")
    else:
        require(not remaining(proof["conflict"]), "no conflict")
    return sat


def models(n, clauses):
    """Enumerate assignments independently, with bit zero for variable one."""
    masks = []
    for c in clauses:
        pos = neg = 0
        for x in c:
            if x > 0:
                pos |= 1 << (x - 1)
            else:
                neg |= 1 << (-x - 1)
        masks.append((pos, neg))
    for bits in range(1 << n):
        if all((bits & p) or (~bits & q) for p, q in masks):
            yield bits


def exhaustive(n, clauses, proof, sat):
    total = 0
    lower_bound = 0
    if sat and "steps" in proof:
        lower_bound = sum(v << i for i, v in enumerate(proof["model"]))
    for bits in models(n, clauses):
        require(bits & lower_bound == lower_bound, "least-model test failed")
        total += 1
    require(bool(total) == sat, "truth table disagrees with certificate")
    return total


def check_non_horn(n, clauses, proof):
    formula(n, clauses)
    require(n == 2 and clauses == [[1, 2]] and keys(proof, "minima"), "wrong example")
    assignments = list(models(n, clauses))
    minima = {a for a in assignments if not any(b != a and a & b == b for b in assignments)}
    claimed = proof["minima"]
    require(type(claimed) is list and len(claimed) == 2, "expected two minima")
    for entry in claimed:
        truth(n, clauses, entry)
    require({a + 2 * b for a, b in claimed} == minima == {1, 2}, "incorrect minima")


def full_projections(n, clauses, grouped):
    """Check that every pair of bits occurs locally on each constraint."""
    blocks = {}
    for i, c in enumerate(clauses):
        scope = tuple(sorted(abs(x) for x in c))
        require(len(scope) == len(set(scope)) == 3, "expected three distinct atoms")
        blocks.setdefault(scope if grouped else i, []).append(c)
    for group in blocks.values():
        possible = list(models(n, group))
        for a, b in combinations(group[0], 2):
            projection = {((m >> (abs(a) - 1)) & 1, (m >> (abs(b) - 1)) & 1)
                          for m in possible}
            require(len(projection) == 4, "missing local support")
    return sorted(tuple(sorted(map(abs, c))) for c in clauses)


def check_three(n, clauses, twin, proof):
    formula(n, clauses)
    formula(n, twin)
    require((n, len(clauses)) in {(3, 8), (6, 16)}, "wrong obstruction size")
    require(keys(proof, "deletions", "model"), "bad obstruction certificate")
    scopes = full_projections(n, clauses, n == 6)
    require(full_projections(n, twin, n == 6) == scopes, "different scopes")
    if n == 6:
        stars = set(scopes)
        require(len(stars) == 4 and all(scopes.count(s) == 4 for s in stars)
                and all(len(set(a) & set(b)) == 1 for a, b in combinations(stars, 2)),
                "wrong tetrahedron incidence")
    truth(n, twin, proof["model"])
    require(next(models(n, clauses), None) is None, "satisfiable obstruction")
    drops = proof["deletions"]
    require(type(drops) is list and len(drops) == len(clauses), "missing deletion")
    for i, witness in enumerate(drops):
        truth(n, clauses[:i] + clauses[i + 1:], witness)


def object_once(items):
    result = dict(items)
    require(len(result) == len(items), "duplicate key")
    return result


def read_suite(name, basis_size, special):
    path = Path(__file__).resolve().parents[1] / "data" / (name + ".jsonl")
    rows = {}
    with path.open(encoding="ascii", newline="") as f:
        for line in f:
            row = json.loads(line, object_pairs_hook=object_once)
            require(type(row) is dict and type(row.get("name")) is str, "missing name")
            require(json.dumps(row, sort_keys=True, separators=(",", ":")) + "\n" == line,
                    "noncanonical encoding")
            label = row.pop("name")
            require(label not in rows, "duplicate instance")
            rows[label] = row

    prefix = "horn" if name == "horn" else "binary"
    tiny = {f"{prefix}-{i}" for i in range(1 << basis_size)}
    require(rows.keys() == tiny | special.keys(), "incorrect suite inventory")
    signatures = set()
    for label, row in rows.items():
        extra = ("twin",) if label in {"cube", "tetrahedron"} else ()
        require(keys(row, "n", "clauses", "proof", *extra), "bad record schema")
        n, clauses = row["n"], row["clauses"]
        formula(n, clauses)
        if label in tiny:
            require(n == 2 and all(c and len({abs(x) for x in c}) == len(c)
                                   for c in clauses), "outside the two-variable basis")
            signature = frozenset(frozenset(c) for c in clauses)
            require(len(signature) == len(clauses), "duplicate basis clause")
            signatures.add(signature)
        else:
            require((n, len(clauses)) == special[label], "wrong instance size")
    require(len(signatures) == len(tiny), "incomplete two-variable coverage")
    return rows


def verify_two_suite():
    rows = read_suite("twosat", 8, {
        "vacuous": (0, 0), "empty": (0, 1), "repeats": (4, 4),
        "cycle-5": (5, 10), "cycle-6": (6, 12),
        "chain": (4096, 4096), "broken-chain": (4096, 4097),
        "cube": (3, 8), "tetrahedron": (6, 16)
    })
    for name in ["cube", "tetrahedron"]:
        check_three(**rows.pop(name))
    sat_count = edges = 0
    for row in rows.values():
        sat = check_two(**row)
        sat_count += sat
        if not sat:
            edges += sum(len(row["proof"][d]) - 1 for d in ("forward", "backward"))
        if row["n"] <= 6:
            exhaustive(**row, sat=sat)
    print(f"2-SAT formulas={len(rows)} sat={sat_count} unsat={len(rows)-sat_count} "
          f"path_edges={edges} minimal_3cnfs=2")


def verify_horn_suite():
    special = {
        "vacuous": (0, 0), "empty": (0, 1), "repeats": (4, 3),
        "cycle": (6, 6), "wide": (16, 1), "non-horn": (2, 1)
    }
    for n, size in [(5, 9), (8, 18), (12, 30), (16, 42)]:
        for family in ("forced", "optional", "conflict"):
            special[f"{family}-{n}"] = n, size + int(family == "conflict")
    rows = read_suite("horn", 7, special)
    check_non_horn(**rows.pop("non-horn"))
    sat_count = assignments = satisfying = steps = 0
    for row in rows.values():
        sat = check_horn(**row)
        sat_count += sat
        assignments += 1 << row["n"]
        steps += len(row["proof"]["steps"])
        satisfying += exhaustive(**row, sat=sat)
    print(f"Horn formulas={len(rows)} sat={sat_count} unsat={len(rows)-sat_count} "
          f"firings={steps} assignments={assignments} satisfying={satisfying} "
          "non_horn_minima=2")


def corruptions():
    two = [[1], [-1, 2], [-2]]
    paths = {"variable": 1, "forward": [1, 2, -2, -1], "backward": [-1, 1]}
    rules = [[1], [-1, 2], [-2]]
    trail = {"steps": [0, 1], "conflict": 2}
    require(not check_two(2, two, paths) and not check_horn(2, rules, trail), "bad controls")
    cube = [[-i if value & (1 << (i - 1)) else i for i in (1, 2, 3)] for value in range(8)]
    twin = cube[1:] + [cube[-1]]
    drops = [[(value >> i) & 1 for i in range(3)] for value in range(8)]
    proof = {"deletions": drops, "model": [0, 0, 0]}
    check_three(3, cube, twin, proof)
    cases = [
        (check_two, 2, two, paths | {"forward": [1, -1]}),
        (check_two, 2, two, paths | {"forward": [1, 2, -2]}),
        (check_two, 2, two, paths | {"backward": [1, -1]}),
        (check_two, 2, two, paths | {"variable": True}),
        (check_two, 2, two, paths | {"variable": 2}),
        (check_two, 2, two, paths | {"backward": [-1, True]}),
        (check_two, 2, two, paths | {"model": [0, 1]}),
        (check_two, 2, two[1:], paths),
        (check_two, 2, two, {"model": [1, 1]}),
        (check_two, 2, [[0]], {"model": [0, 0]}),
        (check_two, 2, [[1, 2, -1]], {"model": [1, 0]}),
        (check_two, 2, [[1]], {"model": [1.0, 0]}),
        (check_horn, 2, rules, trail | {"steps": [1, 0]}),
        (check_horn, 2, rules, trail | {"steps": [0]}),
        (check_horn, 2, rules, trail | {"steps": [0, 0]}),
        (check_horn, 2, rules, trail | {"steps": [False, 1]}),
        (check_horn, 2, rules, trail | {"conflict": -1}),
        (check_horn, 2, rules, trail | {"conflict": 1}),
        (check_horn, 2, [[1]], {"steps": [], "model": [0, 0]}),
        (check_horn, 2, [[1]], {"steps": [0], "model": [1, 1]}),
        (check_horn, 2, [[1, 2]], {"steps": [], "model": [0, 1]}),
        (check_horn, 2, [[-1]], {"steps": [0], "model": [0, 0]}),
        (check_non_horn, 2, [[1, 2]], {"minima": [[1, 0], [1, 1]]}),
        (full_projections, 3, [[1, 2, 3], [1, 2, -3]], True),
        (check_three, 3, twin, twin, proof),
        (check_three, 3, cube, cube, proof),
        (check_three, 3, cube, twin, proof | {"deletions": drops[::-1]}),
    ]
    for function, *args in cases:
        try:
            function(*args)
        except Invalid:
            continue
        raise Invalid(f"accepted forgery in {function.__name__}")
    print(f"tractable mutations_rejected={len(cases)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", choices=("twosat", "horn"))
    args = parser.parse_args()
    if args.case:
        row = json.load(sys.stdin, object_pairs_hook=object_once)
        require(keys(row, "n", "clauses", "proof"), "invalid case schema")
        checker = check_two if args.case == "twosat" else check_horn
        print("SAT" if checker(**row) else "UNSAT")
        return
    verify_two_suite()
    verify_horn_suite()
    corruptions()


if __name__ == "__main__":
    try:
        main()
    except ValueError as error:
        raise SystemExit(str(error)) from error
