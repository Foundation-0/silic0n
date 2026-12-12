"""Check formula identities, resolution DAGs, RUP additions and ASCII exports."""

import hashlib
import json
from collections import defaultdict
from itertools import combinations, product
from pathlib import Path


DATA = Path(__file__).resolve().parents[1] / "data"
# Number of variables, axioms, resolution steps and RUP additions.
INVENTORY = {
    "php1": (2, 3, 2, 1), "php2": (6, 9, 10, 2),
    "php3": (12, 22, 42, 6), "php4": (20, 45, 164, 18),
    "c3": (3, 6, 5, 2), "c4": (4, 8, 7, 2),
    "c5": (5, 10, 9, 2), "c6": (6, 12, 11, 2),
    "k4": (6, 16, 27, 8), "k5": (10, 40, 231, 64),
    "xor3": (8, 24, 39, 8), "random3a": (8, 39, 19, 4),
    "random3b": (10, 56, 37, 6),
}


class Rejected(ValueError):
    pass


def require(ok, why):
    if not ok:
        raise Rejected(why)


def checked_clause(lits, n):
    require(type(lits) is list, "clause must be a list")
    prev = 0
    for lit in lits:
        require(type(lit) is int and prev < abs(lit) <= n, "invalid literal or order")
        prev = abs(lit)
    return frozenset(lits)


def check_resolution(n, cnf, proof):
    """Every lemma is the *exact* resolvent of two earlier nodes."""
    db = [checked_clause(c, n) for c in cnf]
    require(type(proof) is list and proof, "missing DAG")
    for i, step in enumerate(proof):
        require(type(step) is list and len(step) == 4, "malformed step")
        a, b, pivot, out = step
        require(all(type(x) is int and 0 <= x < len(db) for x in (a, b)),
                "parent outside prefix")
        require(type(pivot) is int and 1 <= abs(pivot) <= n, "invalid pivot")
        left, right = db[a], db[b]
        require({x for x in left if -x in right} == {pivot}, "pivot not unique or wrong sign")
        actual = checked_clause(out, n)
        require(actual == (left - {pivot}) | (right - {-pivot}), "wrong resolvent")
        require(bool(actual) == (i + 1 < len(proof)), "empty clause must be last")
        db.append(actual)
    ancestors = {len(db) - 1}
    for j in range(len(db) - 1, len(cnf) - 1, -1):
        require(j in ancestors, "unused lemma in pruned proof")
        ancestors.update(proof[j - len(cnf)][:2])


def conflict(db, candidate):
    """Track false literals. Each unit makes its complement false."""
    false = set(candidate)
    while True:
        before = len(false)
        for c in db:
            live = c - false
            if not live:
                return True
            if len(live) == 1:
                false.add(-next(iter(live)))
        if len(false) == before:
            return False


def check_rup(n, cnf, proof):
    db = [checked_clause(c, n) for c in cnf]
    require(type(proof) is list and proof, "missing additions")
    for i, row in enumerate(proof):
        c = checked_clause(row, n)
        require(conflict(db, c), f"no conflict for RUP addition {i}")
        require(bool(c) == (i + 1 < len(proof)), "missing or premature empty clause")
        db.append(c)


def truth_table(n, cnf):
    """Bit a survives exactly when assignment a satisfies every clause."""
    count = 1 << n
    models = (1 << count) - 1
    columns = []
    for i in range(n):
        if i < 3:
            pattern = bytes([(0xaa, 0xcc, 0xf0)[i]])
        else:
            span = 1 << (i - 3)
            pattern = bytes(span) + b"\xff" * span
        columns.append(int.from_bytes(pattern * max(1, count // (8 * len(pattern))), "little"))
    for row in cnf:
        passing = 0
        for lit in row:
            col = columns[abs(lit) - 1]
            passing |= col if lit > 0 else ~col
        models &= passing
    return models


def check_php(n, cnf, meta):
    require(set(meta) == {"holes", "placements"} and meta["holes"] == n, "PHP metadata")
    blocks = [tuple(range(i, i + n)) for i in range(1, n * (n + 1) + 1, n)]
    ax = set(blocks)
    for col in zip(*blocks):
        ax.update((-x, -y) for x, y in combinations(col, 2))
    require(len(cnf) == len(ax) and set(map(tuple, cnf)) == ax, "PHP encoding")

    # Restrict all variables of the omitted pigeon to zero. This embeds
    # the smaller instance into the original assignment index space.
    placements = meta["placements"]
    witnesses = [0] * (n + 1)
    partial = set()
    for seq in placements:
        require(sorted(seq) == list(range(n + 1)), "invalid injection")
        omitted = seq.index(0)
        model = sum(1 << (p * n + h - 1) for p, h in enumerate(seq) if h)
        require(not (witnesses[omitted] >> model) & 1, "duplicate placement")
        witnesses[omitted] |= 1 << model
        for mask in range(1 << (n + 1)):
            partial.add(tuple(h if (mask >> p) & 1 else 0 for p, h in enumerate(seq)))
    for p, block in enumerate(blocks):
        sub = [c for c in cnf if tuple(c) != block] + [[-v] for v in block]
        models = truth_table(n * (n + 1), sub)
        require(models and models == witnesses[p], "omitted-pigeon model set")
    for seq in product(range(n + 1), repeat=n + 1):
        used = [h for h in seq if h]
        require((seq in partial) == (len(set(used)) == len(used)), "partial extension")
    return len(placements), len(partial)


def check_parity(name, n, cnf, meta):
    if name == "xor3":
        rows = [[1, 2, 3], [1, 2, 4], [1, 5, 6], [1, 5, 7], [3, 6, 8], [4, 7, 8]]
        require(set(meta) == {"rows", "charges"} and meta["rows"] == rows, "XOR matrix")
    else:
        size = int(name[1:])
        edges = (sorted((i, (i + 1) % size)) for i in range(size))
        if name.startswith("k"):
            edges = ([i, j] for i in range(size) for j in range(i + 1, size))
        require(set(meta) == {"edges", "charges"} and meta["edges"] == sorted(edges),
                "incorrect graph")
        rows = [[] for _ in range(size)]
        for v, (a, b) in enumerate(meta["edges"], 1):
            rows[a].append(v)
            rows[b].append(v)
    charges = meta["charges"]
    require(charges == [1] + [0] * (len(rows) - 1), "wrong charge vector")
    parity = 0
    groups = defaultdict(list)
    for c in cnf:
        groups[tuple(map(abs, c))].append(c)
    require(set(groups) == set(map(tuple, rows)), "wrong parity scopes")
    for row, charge in zip(rows, charges):
        parity ^= sum(1 << (v - 1) for v in row)
        local = groups[tuple(row)]
        for bits in range(1 << len(row)):
            rejected = sum(all((lit < 0) == bool(bits & (1 << j))
                               for j, lit in enumerate(c)) for c in local)
            require(rejected == (bits.bit_count() % 2 != charge), "local parity truth table")
    require(max(map(max, rows)) == n and parity == 0 and sum(charges) % 2 == 1,
            "no parity obstruction")


def check_random(name, n, cnf, meta):
    require(meta == {"seed": name}, "wrong random-like family")
    signed = [s * i for i in range(1, n + 1) for s in (1, -1)]
    ranked = []
    for t in combinations(signed, 3):
        if len(set(map(abs, t))) == 3:
            key = "%s:%d,%d,%d" % (name, *t)
            ranked.append((hashlib.sha256(key.encode()).hexdigest(), list(t)))
    require([c for _, c in sorted(ranked)[:len(cnf)]] == cnf, "triple prefix")
    require(truth_table(n, cnf[:-1]), "shorter prefix already UNSAT")


def check_ascii(record):
    name = record["id"]
    for suffix in ("cnf", "res", "drat"):
        path = DATA / f"{name}.{suffix}"
        header = ""
        if suffix == "cnf":
            header = f"p cnf {record['vars']} {len(record['cnf'])}\n"
            expected = record["cnf"]
        elif suffix == "res":
            expected = [[a, b, p] + c for a, b, p, c in record["resolution"]]
        else:
            expected = record["rup"]
        content = "".join("".join(f"{x} " for x in row) + "0\n" for row in expected)
        require(path.read_bytes() == (header + content).encode("ascii"), f"{path.name} vs JSON")


def validate_types(obj):
    if type(obj) is dict:
        for value in obj.values():
            validate_types(value)
    elif type(obj) is list:
        for value in obj:
            validate_types(value)
    else:
        require(type(obj) in (str, int), "unexpected JSON primitive")


def verify(record):
    require(type(record) is dict and set(record) ==
            {"id", "vars", "cnf", "resolution", "rup", "meta"}, "proof schema")
    validate_types(record)
    name, n, cnf = record["id"], record["vars"], record["cnf"]
    res, rup, meta = record["resolution"], record["rup"], record["meta"]
    require(type(n) is int and name in INVENTORY and
            (n, len(cnf), len(res), len(rup)) == INVENTORY[name], "inventory mismatch")
    check_resolution(n, cnf, res)
    check_rup(n, cnf, rup)
    require(not truth_table(n, cnf), "countermodel found")
    if name.startswith("php"):
        return check_php(int(name[-1]), cnf, meta)
    if name.startswith("random"):
        check_random(name, n, cnf, meta)
    else:
        check_parity(name, n, cnf, meta)
    return 0, 0


def small_oracle():
    """Compare UP with exhaustive model filtering on all two-variable inputs.

    An initial unit assignment leaves at most one free variable, so propagation
    is complete there. With no units and no empty clause there is no first move,
    even on an unsatisfiable database.
    """
    universe = [frozenset((x, y)) - {0} for x in (-1, 0, 1) for y in (-2, 0, 2)]
    valuations = [c for c in universe if len(c) == 2]
    trials = 0
    for mask in range(1 << len(universe)):
        db = [c for i, c in enumerate(universe) if mask & (1 << i)]
        models = [m for m in valuations if all(m & c for c in db)]
        for c in universe:
            start = bool(c) or any(len(d) <= 1 for d in db)
            expected = start and all(m & c for m in models)
            require(conflict(db, c) == expected, "two-variable UP oracle")
            trials += 1
    return trials


def mutations(records):
    f = [[1, 2], [-1, 2], [1, -2], [-1, -2]]
    dag = [[0, 1, 1, [2]], [2, 3, 1, [-2]], [4, 5, 2, []]]
    check_resolution(2, f, dag)
    check_rup(3, f, [[2], []])
    total = 0

    def reject(fn, *args):
        nonlocal total
        try:
            fn(*args)
        except Rejected:
            total += 1
        else:
            raise RuntimeError(f"{fn.__name__} accepted mutation {total}")

    # Both missing and dual pivots would be unsound if all conflicts were erased.
    for first in ([0, 0, 1, []], [0, 3, 1, []], [0, 1, -1, [2]],
                  [0, 1, 1, []], [0, 4, 1, [2]], [-1, 1, 1, [2]],
                  [False, 1, 1, [2]], [0, 1, True, [2]], [0, 1, 1, [1, 2]]):
        reject(check_resolution, 2, f, [first] + dag[1:])
    reject(check_resolution, 2, [[1], [2], [-2]],
           [[0, 1, 1, [2]], [3, 2, 2, []]])
    reject(check_resolution, 2, f, dag[:-1])
    reject(check_resolution, 2, f, [[0, 3, 1, []]])
    for forged in ([], [[]], [[3], [2], []], [[2]], [[2], [], []],
                   [[2, -2], []], [[0], []], [[2, 2], []], [[4], []], [[1.0], []]):
        reject(check_rup, 3, f, forged)
    reject(check_rup, 2, [[1, 2]], [[1], []])
    for r in records:
        # Exercise every signed pivot and every pre-terminal RUP prefix.
        dag = r["resolution"]
        for i, (a, b, pivot, c) in enumerate(dag):
            bad = dag[:i] + [[a, b, -pivot, c]] + dag[i + 1:]
            reject(check_resolution, r["vars"], r["cnf"], bad)
        for i in range(len(r["rup"]) - 1):
            # An assumption on an unused variable cannot start a conflict.
            # The last prefix is excluded because it already propagates to bot.
            fresh = r["vars"] + 1
            bad = r["rup"][:i] + [[fresh]] + r["rup"][i:]
            reject(check_rup, fresh, r["cnf"], bad)
        reject(check_resolution, r["vars"], r["cnf"], r["resolution"][:-1])
        reject(check_rup, r["vars"], r["cnf"], r["rup"][:-1])
        m = r["meta"].copy()
        if "placements" in m:
            m["placements"] = m["placements"][1:]
        elif "charges" in m:
            m["charges"] = [0] * len(m["charges"])
        else:
            m["seed"] += "x"
        reject(verify, dict(r, meta=m))
    return total


def main():
    records = []
    with (DATA / "proofs.jsonl").open("rb") as stream:
        for line in stream:
            r = json.loads(line)
            canonical = json.dumps(r, separators=(",", ":"), sort_keys=True)
            require(line == (canonical + "\n").encode(), "noncanonical JSON")
            records.append(r)
    require([r["id"] for r in records] == list(INVENTORY), "missing or duplicate formula")
    placements = partial = 0
    for r in records:
        complete, extendible = verify(r)
        placements += complete
        partial += extendible
        check_ascii(r)
    totals = [sum(col) for col in zip(*INVENTORY.values())]
    print(f"proofs={len(records)} clauses={totals[1]} resolutions={totals[2]} "
          f"rup={totals[3]} truth_assignments={sum(1 << r['vars'] for r in records)}")
    print(f"PHP placements={placements} extendible_partial_injections={partial} "
          f"rup_oracle={small_oracle()} proof_mutations_rejected={mutations(records)}")


if __name__ == "__main__":
    main()
