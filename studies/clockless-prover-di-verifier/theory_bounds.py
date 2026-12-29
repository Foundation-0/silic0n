"""Exact lower bounds, check soundness and the area frontier. int and Fraction only, no floats."""
import json
import os
import sys
from fractions import Fraction as F
from itertools import combinations, product
from math import comb, isqrt

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flow import cells, load, need, transistors

K = (1, 2, 3, 4, 8, 16, 31, 64)
# Earlier tiles in the same cell convention: dual-rail zero-skip MAC and dual-rail MAC, one lane, ungated baseline 438.
PRIOR = {"dual-rail zero-skip MAC, one lane": (3975, 438), "dual-rail MAC, one lane": (5100, 438), "tagged NRZ, eight lanes": (3776, 3762)}


def antichain(n):
    """Largest antichain of subsets of an n-set by brute force over symmetric chains: exact for small n."""
    # Greene-Kleitman bracketing puts every subset on one symmetric chain. Chains bound every antichain.
    def core(s):
        stack, matched = [], set()
        for i in range(n):
            if s >> i & 1:
                stack.append(i)
            elif stack:
                matched |= {stack.pop(), i}
        return tuple(sorted((i, s >> i & 1) for i in matched))
    chains = {}
    for s in range(1 << n):
        chains.setdefault(core(s), []).append(s)
    for c in chains.values():
        c.sort(key=int.bit_count)
        need(all(x & y == x and (y ^ x).bit_count() == 1 for x, y in zip(c, c[1:])), "not a chain")
    return len(chains)


def min_wires(size, w=None):
    """Fewest wires whose best antichain (or whose weight-w layer) has the given size."""
    n = w or 1
    while comb(n, n // 2 if w is None else w) < size:
        n += 1
    return n


def codes():
    """Edges per symbol for every delay-insensitive code style. An RTZ symbol pays each high wire twice."""
    for n in range(1, 13):
        need(antichain(n) == comb(n, n // 2), "Sperner")
    # LYM: a code of 2^k words on n wires has sum 1/C(n,|word|) <= 1. Checked on all antichains for n <= 4.
    for n in range(1, 5):
        top = 0
        for fam in range(1, 1 << (1 << n)):
            ws = [s for s in range(1 << n) if fam >> s & 1]
            if any(x != y and x & y == x for x in ws for y in ws):
                continue
            need(sum(F(1, comb(n, s.bit_count())) for s in ws) <= 1, "LYM")
            top = max(top, len(ws))
        need(top == comb(n, n // 2), "Sperner on all families")
    rows = {}
    for k in K:
        n, nz = min_wires(1 << k), min_wires((1 << k) + 1)
        w = next(w for w in range(n + 1) if comb(n, w) >= 1 << k)
        need(comb(n-1, (n-1)//2) < 1 << k <= comb(n,n//2), "wire capacity")
        need(comb(n,w-1) < 1 << k <= comb(n,w), "worst weight at minimum width")
        # A dedicated singleton word cannot share its wire with any other word.
        separate = 1 + min_wires(1 << k)
        rows[k] = {"dedicated_extra_zero": separate,
                   "singleton_zero_replaces_one_word": 1 + min_wires((1 << k)-1),
                   "capacity_below_minimum": comb(n-1,(n-1)//2), "capacity_at_minimum": comb(n,n//2),
                   "below_weight": comb(n,w-1), "at_weight": comb(n,w),"min_wires": n, "with_zero_token": nz, "weight_at_min_wires": w, "rtz_edges": 2 * w, "nrz_edges": w,
                   "dual_rail": [2 * k, 2 * k, k], "ledr_wires_edges": [2 * k, k], "one_of_four": [2 * k, k, F(k, 2)] if k % 2 == 0 else None,
                   "min_wires_for_weight": {w: min_wires(1 << k, w) for w in (1, 2, 3, 4) if k <= 16}}
    return rows


def prime(m):
    return m > 1 and all(m % d for d in range(2, isqrt(m) + 1) if d < m)


def soundness():
    """The hash check. Exhaustive for W = 3 and 5, then the exact bound for W = 31."""
    out = {}
    for W in (3, 5):
        M = 2 ** W - 1
        need(prime(M), "Mersenne prime")
        for w in range(1, W):
            S = [sum(1 << p for p in c) for c in combinations(range(W), w)]
            need(len(set(x % M for x in S)) == len(S) == comb(W, w) and all(0 < x < M for x in S), "distinct nonzero multipliers")
            need(all(e * r % M for e in range(1, M) for r in S), "one wrong row always rejected")
            worst = max(sum((r1 * e1 + r2 * e2) % M == 0 for r1 in S for r2 in S) for e1, e2 in product(range(M), repeat=2) if e1 or e2)
            need(F(worst, len(S) ** 2) <= F(1, len(S)), "two-row bound")
            out[f"W={W} w={w}"] = [F(worst, len(S) ** 2), F(1, len(S))]
        # reachable digit vectors: all ones is the only one that encodes zero
        start = (1,) * W
        seen, todo = {start}, [start]
        while todo:
            d = todo.pop()
            nxt = [d[-1:] + d[:-1]]
            for x in range(M + 1):
                v = [d[j] + (x >> j & 1) for j in range(W)]
                nxt.append(tuple(v[j] % 2 + v[j - 1] // 2 for j in range(W)))
            for e in nxt:
                if e not in seen:
                    seen.add(e)
                    todo.append(e)
        zero = [d for d in seen if sum(x << j for j, x in enumerate(d)) % M == 0]
        need(zero == [start], "zero has one reachable encoding")
        need((0,) * W not in seen and (2,) * W not in seen, "excluded encodings")
        out[f"W={W} reachable"] = len(seen)
    M = 2 ** 31 - 1
    # Lucas-Lehmer, so primality of 2^31 - 1 is recomputed here
    s = 4
    for _ in range(29):
        s = (s * s - 2) % M
    need(s == 0, "2^31 - 1 is prime")
    need(prime(M), "independent trial division")
    T = (M - 1) // (8 * 255 * 255)
    need(8 * 255 * 255 * T < M <= 8 * 255 * 255 * (T + 1), "row length")
    need(all(((g + (m-y)) % m == 0) == (y == g)
             for m in (7,31) for g in range(m) for y in range(m)), "canonical check")
    return out, {"exact_row": F(0), "w=4": F(1, comb(31, 4)), "w=8": F(1, comb(31, 8)), "w=15": F(1, comb(31, 15)), "max_tokens_per_row": T}


def frontier():
    """Cell and transistor ratios against the clock-gated tile, and the area with one verifier for m datapaths."""
    base, tile, pro, ver = (load(n) for n in ("sync_tile_clockgated", "proof_tile", "prover_nrz", "verifier_di"))
    c = {"clock-gated tile": cells(base), "proof tile": cells(tile), "datapath": cells(pro), "verifier": cells(ver)}
    need(c["proof tile"] == c["datapath"] + 31 + c["verifier"], "area adds up")
    share = lambda m: F(m * (c["datapath"] + 31) + c["verifier"], m * c["clock-gated tile"])
    area = {"cells": c, "cell_ratio": F(c["proof tile"], c["clock-gated tile"]), "transistor_ratio": F(transistors(tile), transistors(base)),
            "shared_verifier_projection": {m: share(m) for m in (1, 2, 4, 8)}, "prior": {k: F(*v) for k, v in PRIOR.items()}}
    # Trusted input wires against the Sperner floor for one 31-bit symbol.
    n = min_wires(1 << 31)
    area["operand_symbol"] = {"rails": 62, "rtz_edges": 62, "sperner_wires": n, "sperner_edges": 2 * next(w for w in range(n) if comb(n, w) >= 1 << 31)}
    for name in ("di_mac8", "di_mac8_rx", "reference_nrz"):
        other = load(name)
        area[name] = {"cells": cells(other), "tile_over_design": F(cells(tile),cells(other)),
                      "tile_over_design_transistors": F(transistors(tile),transistors(other))}
    tree = [c for c in ver["cells"] if c[0] == "C2" and "u_tree." in c[1]]
    need(len(tree) == 30, "binary completion tree")
    # Minimum worst-case transition weight at the actual bus width.
    w = next(w for w in range(32) if comb(62,w) >= 1 << 31)
    area["operand_symbol"].update({"rtz_floor_at_62": 2*w, "over_floor_at_62": F(31,w),
        "over_min_width_edges": F(62,area["operand_symbol"]["sperner_edges"]),
        "binary_joins": len(tree), "join_output_edges": 2*len(tree),
        "data_and_tree_edges": 62+2*len(tree)})
    return area


def vdd():
    """Supply scaling is a what-if, not a measurement: energy ratio (V1/V2)^2 when a guardband forces V1 over V2."""
    return {f"{a} mV vs {b} mV": F(a * a, b * b) for a, b in ((500, 450), (550, 450), (600, 450))}


def run():
    small, big = soundness()
    return {"codes": codes(), "small_checks": small, "false_accept": big, "area": frontier(), "vdd_what_if": vdd()}


def plain(x):
    if isinstance(x, F):
        return str(x)
    if isinstance(x, dict):
        return {str(k): plain(v) for k, v in x.items()}
    return [plain(v) for v in x] if isinstance(x, (list, tuple)) else x


if __name__ == "__main__":
    print(json.dumps(plain(run()), indent=1))
