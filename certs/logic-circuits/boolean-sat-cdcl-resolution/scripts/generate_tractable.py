"""Construct implication paths, truth assignments and Horn derivation trails."""

import argparse
import json
import sys
from collections import deque
from itertools import combinations, product
from pathlib import Path


def validate(n, clauses):
    if type(n) is not int or n < 0 or type(clauses) is not list:
        raise ValueError("expected a variable count and a clause list")
    for clause in clauses:
        if type(clause) is not list or any(
            type(x) is not int or not 1 <= abs(x) <= n for x in clause
        ):
            raise ValueError("invalid signed literal list")


def components(graph, transpose):
    """Kosaraju with an explicit finish event for each first visit."""
    order = []
    seen = set()
    for root in graph:
        if root in seen:
            continue
        stack = [(root, False)]
        while stack:
            x, finish = stack.pop()
            if finish:
                order.append(x)
            elif x not in seen:
                seen.add(x)
                stack.append((x, True))
                stack.extend((y, False) for y in graph[x] if y not in seen)
    rank = {}
    for k, root in enumerate(reversed(order)):
        if root in rank:
            continue
        rank[root] = k
        vertices = [root]
        while vertices:
            for y in transpose[vertices.pop()]:
                if y not in rank:
                    rank[y] = k
                    vertices.append(y)
    return rank


def path(graph, source):
    queue = deque([source])
    parent = {source: None}
    while -source not in parent:
        x = queue.popleft()
        for y in graph[x]:
            if y not in parent:
                parent[y] = x
                queue.append(y)
    result = [-source]
    while result[-1] != source:
        result.append(parent[result[-1]])
    return result[::-1]


def solve_two(n, clauses):
    """Return a model or two directed paths between complementary literals."""
    validate(n, clauses)
    size = n + int([] in clauses)
    graph = {x: [] for i in range(1, size + 1) for x in (i, -i)}
    transpose = {x: [] for x in graph}
    for clause in clauses:
        if len(clause) > 2:
            raise ValueError("clause exceeds width two")
        if clause:
            a, b = clause[0], clause[-1]
            edges = ((-a, b), (-b, a))
        else:
            # The empty clause expands to contradictory units on a fresh atom.
            edges = ((size, -size), (-size, size))
        for x, y in edges:
            graph[x].append(y)
            transpose[y].append(x)
    rank = components(graph, transpose)
    for i in range(1, size + 1):
        if rank[i] == rank[-i]:
            return {"variable": i, "forward": path(graph, i), "backward": path(graph, -i)}
    return {"model": [int(rank[i] > rank[-i]) for i in range(1, n + 1)]}


def solve_horn(n, clauses):
    """Forward-chain once per positive head, retaining its reason clause."""
    validate(n, clauses)
    uses = [[] for _ in range(n + 1)]
    heads, missing = [], []
    ready = deque()
    for i, clause in enumerate(clauses):
        positives = {x for x in clause if x > 0}
        if len(positives) > 1:
            raise ValueError("non-Horn clause")
        heads.append(positives.pop() if positives else None)
        body = dict.fromkeys(-x for x in clause if x < 0)
        missing.append(len(body))
        if not body:
            ready.append(i)
        for x in body:
            uses[x].append(i)
    bits = [0] * n
    steps = []
    while ready:
        i = ready.popleft()
        x = heads[i]
        if x is None:
            return {"steps": steps, "conflict": i}
        if bits[x - 1]:
            continue
        bits[x - 1] = 1
        steps.append(i)
        for j in uses[x]:
            missing[j] -= 1
            if missing[j] == 0:
                ready.append(j)
    return {"steps": steps, "model": bits}


def solved(solver, n, clauses):
    return {"n": n, "clauses": clauses, "proof": solver(n, clauses)}


def subsets(basis):
    for mask in range(1 << len(basis)):
        yield [c for i, c in enumerate(basis) if (mask >> i) & 1]


def obstruction(n, clauses, twin):
    """One witness after each deletion and one for the comparison formula."""
    def witness(formula):
        for bits in product((0, 1), repeat=n):
            if all(any(bits[abs(x) - 1] == (x > 0) for x in c) for c in formula):
                return list(bits)
        raise ValueError("expected a satisfying assignment")

    drops = [witness(clauses[:i] + clauses[i + 1:]) for i in range(len(clauses))]
    return {"n": n, "clauses": clauses, "twin": twin, "proof": {
        "deletions": drops, "model": witness(twin)
    }}


def two_cases():
    basis = [[1], [-1], [2], [-2]] + [list(p) for p in product((1, -1), (2, -2))]
    for i, clauses in enumerate(subsets(basis)):
        yield f"binary-{i}", solved(solve_two, 2, clauses)
    yield "vacuous", solved(solve_two, 0, [])
    yield "empty", solved(solve_two, 0, [[]])
    yield "repeats", solved(solve_two, 4, [[1, 1], [2, -2], [-1, -3], [-1, -3]])
    for n in (5, 6):
        edges = [(i, i % n + 1) for i in range(1, n + 1)]
        clauses = [c for a, b in edges for c in ([a, b], [-a, -b])]
        yield f"cycle-{n}", solved(solve_two, n, clauses)
    n = 4096
    chain = [[1]] + [[-i, i + 1] for i in range(1, n)]
    yield "chain", solved(solve_two, n, chain)
    yield "broken-chain", solved(solve_two, n, chain + [[-n]])

    cube = [list(p) for p in product((1, -1), (2, -2), (3, -3))]
    yield "cube", obstruction(3, cube, cube[:-1] + [cube[0]])

    # Each variable is an edge of the tetrahedron.
    stars = [[1, 2, 3], [1, 4, 5], [2, 4, 6], [3, 5, 6]]

    def parity(charge):
        return [[s * x for s, x in zip(signs, star)]
                for i, star in enumerate(stars)
                for signs in product((1, -1), repeat=3)
                if signs.count(-1) % 2 != (charge if i == 0 else 0)]

    yield "tetrahedron", obstruction(6, parity(1), parity(0))


def horn_cases():
    basis = [[1], [-1], [2], [-2], [-1, -2], [-1, 2], [1, -2]]
    for i, clauses in enumerate(subsets(basis)):
        yield f"horn-{i}", solved(solve_horn, 2, clauses)
    yield "vacuous", solved(solve_horn, 0, [])
    yield "empty", solved(solve_horn, 0, [[]])
    yield "repeats", solved(solve_horn, 4, [[1, 1], [-1, -1, 2], [3, -3]])
    yield "cycle", solved(solve_horn, 6, [[-i, i % 6 + 1] for i in range(1, 7)])
    for n in (5, 8, 12, 16):
        rules = [[i, -a, -b] for i in range(3, n + 1)
                 for a, b in combinations(range(max(1, i - 3), i), 2)]
        facts = [[1], [2]]
        goal = [[-n, 1 - n]]
        yield f"optional-{n}", solved(solve_horn, n, rules + [[1]] + goal)
        yield f"forced-{n}", solved(solve_horn, n, rules + facts)
        yield f"conflict-{n}", solved(solve_horn, n, rules + facts + goal)
    yield "wide", solved(solve_horn, 16, [[-i for i in range(1, 17)]])
    yield "non-horn", {"n": 2, "clauses": [[1, 2]], "proof": {"minima": [[1, 0], [0, 1]]}}


def encode(row):
    return json.dumps(row, sort_keys=True, separators=(",", ":"))


def unique_object(items):
    obj = {}
    for key, value in items:
        if key in obj:
            raise ValueError("duplicate key")
        obj[key] = value
    return obj


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path,
                        default=Path(__file__).resolve().parents[1] / "data")
    parser.add_argument("--case", choices=("twosat", "horn"))
    args = parser.parse_args()
    if args.case:
        solver = solve_two if args.case == "twosat" else solve_horn
        obj = json.load(sys.stdin, object_pairs_hook=unique_object)
        if type(obj) is not dict or obj.keys() != {"n", "clauses"}:
            raise ValueError("expected exactly n and clauses")
        print(encode(solved(solver, **obj)))
        return
    for name, cases in [("twosat", two_cases()), ("horn", horn_cases())]:
        with (args.directory / (name + ".jsonl")).open("w", encoding="ascii", newline="\n") as f:
            for label, row in cases:
                print(encode({"name": label, **row}), file=f)


if __name__ == "__main__":
    try:
        main()
    except ValueError as error:
        raise SystemExit(str(error)) from error
