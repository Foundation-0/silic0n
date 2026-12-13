"""Produce exact resolution traces and addition-only DRAT via first-UIP CDCL."""

import argparse
import hashlib
import json
from itertools import combinations, permutations, product
from pathlib import Path


def pigeonholes(n):
    # A pigeon needs at least one hole. Distinct pigeons cannot share a hole.
    pigeons = range(n + 1)
    holes = range(1, n + 1)
    cnf = [[p * n + h for h in holes] for p in pigeons]
    cnf.extend([-(p * n + h), -(q * n + h)]
               for h in holes for p, q in combinations(pigeons, 2))
    # Zero marks the deleted pigeon. Include every injection of the others.
    meta = {"holes": n, "placements": list(permutations(pigeons))}
    return f"php{n}", n * (n + 1), cnf, meta


def parity_cnf(rows, charges):
    clauses = []
    for row, charge in zip(rows, charges):
        for bits in product((0, 1), repeat=len(row)):
            if sum(bits) % 2 != charge:
                # Forbid exactly this local valuation.
                clauses.append([-x if b else x for x, b in zip(row, bits)])
    return clauses


def tseitin(kind, n):
    vertices = range(n)
    edges = [(u, v) for u, v in combinations(vertices, 2)
             if kind == "k" or v - u in (1, n - 1)]
    rows = [[i for i, e in enumerate(edges, 1) if u in e] for u in vertices]
    charges = [1] + [0] * (n - 1)
    meta = {"edges": edges, "charges": charges}
    return kind + str(n), len(edges), parity_cnf(rows, charges), meta


def xor3():
    # Each column occurs an even number of times, including four for x1.
    rows = [[1, 2, 3], [1, 2, 4], [1, 5, 6], [1, 5, 7], [3, 6, 8], [4, 7, 8]]
    charges = [1, 0, 0, 0, 0, 0]
    return "xor3", 8, parity_cnf(rows, charges), {"rows": rows, "charges": charges}


def random_like(seed, n, size):
    """Take a fixed UNSAT prefix of hash-ordered signed triples."""
    def rank(clause):
        name = seed + ":" + ",".join(map(str, clause))
        return hashlib.sha256(name.encode("ascii")).digest()

    clauses = [[s * x for s, x in zip(signs, triple)]
               for triple in combinations(range(1, n + 1), 3)
               for signs in product((-1, 1), repeat=3)]
    return seed, n, sorted(clauses, key=rank)[:size], {"seed": seed}


def instances():
    for n in range(1, 5):
        yield pigeonholes(n)
    for n in range(3, 7):
        yield tseitin("c", n)
    for n in (4, 5):
        yield tseitin("k", n)
    yield xor3()
    yield random_like("random3a", 8, 39)
    yield random_like("random3b", 10, 56)


def refute(n, cnf):
    """Construct one resolution chain per conflict and learn its final cut."""
    clauses = list(map(frozenset, cnf))
    active = list(range(len(cnf)))
    steps = {}
    learned = []
    trail = []
    levels = {}  # True signed literal -> decision level.
    reasons = {}  # True signed literal -> clause index or None for a decision.
    level = 0

    def assign(lit, reason):
        levels[lit] = level
        reasons[lit] = reason
        trail.append(lit)

    while True:
        # Process the first unit or conflict in database order. Intermediate
        # resolvents stay in the proof but never participate in this scan.
        conflict = None
        for i in active:
            if not clauses[i].isdisjoint(levels):
                continue
            free = [lit for lit in clauses[i] if -lit not in levels]
            if not free:
                conflict = i
                break
            if len(free) == 1:
                assign(free[0], i)
                break
        else:
            var = next((x for x in range(1, n + 1)
                        if x not in levels and -x not in levels), None)
            if var is None:
                raise ValueError("satisfying assignment in refutation input")
            level += 1
            assign(var, None)
            continue
        if conflict is None:
            continue

        # Resolve away current-level implications in reverse trail order.
        # One current-level literal remains at the first unique implication
        # point (UIP). At level zero eliminate all literals instead.
        for lit in reversed(trail):
            cut = clauses[conflict]
            if level and sum(levels[-x] == level for x in cut) == 1:
                break
            if -lit not in cut:
                continue
            parent = reasons[lit]
            if parent is None:
                raise RuntimeError("conflict analysis reached a decision")
            # Every nonpivot literal in either parent is false on the trail,
            # so there cannot be a second complementary pair.
            steps[len(clauses)] = conflict, parent, -lit
            conflict = len(clauses)
            clauses.append((cut | clauses[parent]) - {lit, -lit})

        learned.append(conflict)
        cut = clauses[conflict]
        if not cut:
            break
        if not level or sum(levels[-x] == level for x in cut) != 1:
            raise RuntimeError("learned clause is not asserting")
        active.append(conflict)
        # Backjump to the highest level of the other literals. All of those
        # stay false, so the new clause forces its remaining literal there.
        level = max((levels[-x] for x in cut if levels[-x] < level), default=0)
        while trail and levels[trail[-1]] > level:
            lit = trail.pop()
            del levels[lit], reasons[lit]

    # Keep only the empty clause's ancestors. Each retained cut is RUP
    # because falsifying it replays its resolution chain's unit reasons.
    needed = {learned[-1]}
    for child in reversed(steps):
        if child in needed:
            needed.update(steps[child][:2])
    ids = {i: i for i in range(len(cnf))}
    dag = []
    for child, (a, b, pivot) in steps.items():
        if child in needed:
            ids[child] = len(ids)
            dag.append([ids[a], ids[b], pivot, sorted(clauses[child], key=abs)])
    rup = [sorted(clauses[i], key=abs) for i in learned if i in needed]
    return dag, rup


def line(values):
    return " ".join(map(str, [*values, 0])) + "\n"


def generate(directory):
    with (directory / "proofs.jsonl").open("w", encoding="ascii", newline="\n") as out:
        for name, n, cnf, meta in instances():
            dag, rup = refute(n, cnf)
            record = {"id": name, "vars": n, "cnf": cnf, "meta": meta,
                      "resolution": dag, "rup": rup}
            print(json.dumps(record, sort_keys=True, separators=(",", ":")), file=out)
            files = {
                "cnf": f"p cnf {n} {len(cnf)}\n" + "".join(map(line, cnf)),
                "res": "".join(line([a, b, p, *c]) for a, b, p, c in dag),
                "drat": "".join(map(line, rup)),
            }
            for suffix, content in files.items():
                with (directory / f"{name}.{suffix}").open(
                        "w", encoding="ascii", newline="\n") as file:
                    file.write(content)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, nargs="?",
                        default=Path(__file__).resolve().parents[1] / "data")
    generate(parser.parse_args().directory)
