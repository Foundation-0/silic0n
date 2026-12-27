"""Exhaustive hazard check of the mapped verifier slice.

Every gate has an arbitrary finite delay, so any excited gate may fire next. Pins of one net inside
one slice switch together (the local fork rule). Wires between slices are separate environment moves
with arbitrary delay. The environment follows the slice contract that the neighbours and the global
join guarantee (THEOREM_AND_LEAN_BLUEPRINT.md, Theorem 4). The search visits every reachable state and checks

  persistence   no move ever disables an excited gate, hence no pulse can be lost or invented
  codes         each rail group carries at most one high wire
  function      after every cycle the digit equals s + c for the operand that was applied, or one after a load
  progress      every state has a successor and every cycle can finish
"""
from graphlib import TopologicalSorter
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flow import load, need

OPS = [("add", x, c) for x in (0, 1) for c in (0, 1)] + [("dbl", d) for d in (0, 1, 2)] + [("load",)]


def slice_cells(nl, j=1):
    """Cells of one slice with nets renamed after their role in that slice."""
    pre = f"s[{j}].u."
    cs = [c for c in nl["cells"] if c[1].startswith(pre)]
    need(len(cs) == 54, "slice size")
    name = {}
    for k, bits in nl["names"].items():
        if k.startswith(pre) and "." not in k[len(pre):]:
            name[bits[0]] = k[len(pre):]
    return [[t, inst[len(pre):], [name[b] for b in ins], name[outs[0]]] for t, inst, ins, outs in cs]


def explore(cs, sabotage=None, limit=4_000_000):
    """Returns statistics, or a violation string for a sabotaged slice."""
    cs = [[t, name, list(pins), out] for t, name, pins, out in cs]
    if sabotage:
        sabotage(cs)
    ext = ["rst", "x0", "x1", "xd", "cit", "cif", "zit", "zif"]
    nets = ext + [c[3] for c in cs]
    ix = {n: i for i, n in enumerate(nets)}
    ng = len(cs)
    typ = [c[0] for c in cs]
    ins = [[ix[n] for n in c[2]] for c in cs]
    out = [ix[c[3]] for c in cs]
    fan = [[] for _ in nets]
    for g in range(ng):
        for i in set(ins[g]):
            fan[i].append(g)
        if typ[g] == "C2":
            fan[out[g]].append(g)
    masks = [sum(1 << i for i in set(p)) for p in ins]
    obit = [1 << o for o in out]

    def excited(g, s):
        t, m = typ[g], masks[g]
        v = s & m
        if t == "AND":
            y = v == m
        elif t == "OR":
            y = v != 0
        elif t in ("NOR", "NOR3", "NOR4"):
            y = v == 0
        elif t == "BUF":
            y = v != 0
        elif t == "C2":
            y = True if v == m else False if v == 0 else bool(s & obit[g])
        else:
            raise ValueError("unknown slice cell "+t)
        return y != bool(s & obit[g])
    b = {n: 1 << i for n, i in ix.items()}

    def raised(op):
        if op[0] == "add":
            return ("x1" if op[1] else "x0", "cit" if op[2] else "cif")
        if op[0] == "load":
            return ("rst",)
        d = op[1]
        return ("xd", "cit" if d == 2 else "cif", "zit" if d else "zif")
    # state = (nets, phase, op index); phase 0 raises wires, 1 lowers them, 2 waits for rest
    rows = [tuple(b[n] for n in raised(op)) for op in OPS]
    full = [sum(r) for r in rows]
    inputs = sum(b[n] for n in ext)
    carry, fwd = b["ct"] | b["cf"], b["zt"] | b["y0"]
    outs = carry | fwd | b["dn"]
    q = [b["q0"], b["q1"], b["q2"]]
    groups = [("st", "sf"), ("ct", "cf"), ("zt", "y0"), ("t0", "t1", "t2")]
    groups = [[b[n] for n in g] for g in groups]
    # power-on: q1 set by reset, master pair in either state, everything else settled
    start = []
    for ms in (0, 1):
        for mc in (0, 1):
            s = b["q1"] | b["dnb"] | (b["mst"] if ms else b["msf"]) | (b["mct"] if mc else b["mcf"])
            need(not any(excited(g, s) for g in range(ng)), "reset state is not at rest")
            start.append((s, 2, 0, 1))
    seen = set(start)
    todo = list(start)
    edges = cycles = 0
    enc = {}

    def exc(s):
        e = enc.get(s)
        if e is None:
            e = enc[s] = frozenset(g for g in range(ng) if excited(g, s))
        return e
    graph = TopologicalSorter()
    while todo:
        st = todo.pop()
        s, ph, o, digit = st
        e = exc(s)
        nxt = []
        for g in e:
            t = s ^ obit[g]
            if obit[g] & outs and (ph == 2 or bool(s & obit[g]) != bool(ph)):
                return f"output changes in the wrong phase: {cs[g][1]}"
            if obit[g] == b["dn"] and ph == 0 and (s & inputs | b["xd"]) != (full[o] | b["xd"]):
                return "done before all input rails arrived"
            if obit[g] == b["dn"] and ph == 1 and s & inputs:
                return "done released before all input rails cleared"
            for h in fan[out[g]]:
                if h != g and h in e and not excited(h, t):
                    return f"hazard: {cs[g][1]} disables {cs[h][1]}"
            if g in exc(t):
                return f"oscillation: {cs[g][1]}"
            nxt.append((t, ph, o, digit))
        moves = []
        if ph == 0:
            moves = [(s | w, 0, o, digit) for w in rows[o] if not s & w]
            kind = OPS[o][0]
            if not moves and s & b["dn"] and (kind == "load" or s & carry) and (kind != "dbl" or s & fwd):
                moves = [(s, 1, o, digit)]
        elif ph == 1:
            moves = [(s & ~w, 1, o, digit) for w in rows[o] if s & w]
            if not moves and not s & outs:
                have = [i for i in range(3) if s & q[i]]
                new = {"add": lambda: (digit + OPS[o][1]) % 2 + OPS[o][2], "dbl": lambda: OPS[o][1], "load": lambda: 1}[OPS[o][0]]()
                if have != [new]:
                    return f"wrong digit after {OPS[o]} on {digit}: {have}"
                moves = [(s, 2, 0, new)]
                cycles += 1
        else:
            moves = [(s, 0, i, digit) for i in range(len(OPS))]
        for t in moves:
            for h in e:
                if not excited(h, t[0]):
                    return f"hazard: an input move disables {cs[h][1]}"
        if ph == 1 or ph == 0:
            for grp in groups:
                if sum(1 for m in grp if s & m) > 1:
                    return "illegal code"
        if ph == 0 and s & fwd and (OPS[o][0] != "dbl" or bool(s & b["zt"]) != bool(digit)):
            return "wrong forwarded digit"
        if ph == 0 and s & carry and OPS[o][0] != "load":
            total = digit + OPS[o][1] if OPS[o][0] == "add" else 2 * digit
            c = int(total >= 2) if OPS[o][0] == "add" else int(digit == 2)
            if bool(s & b["ct"]) != bool(c):
                return "wrong carry"
        nxt += moves
        if not nxt:
            return f"deadlock in phase {ph} after {OPS[o]} on digit {digit}"
        # Deleting the launch transitions must leave a DAG. With the deadlock
        # test above this rules out a phase cycling forever without a launch.
        graph.add(st, *(t for t in nxt if not (ph == 2 and t[1] == 0)))
        edges += len(nxt)
        for t in nxt:
            if t not in seen:
                seen.add(t)
                todo.append(t)
        if len(seen) > limit:
            raise RuntimeError("state limit")
    graph.prepare()
    return {"states": len(seen), "moves": edges, "closed_cycles": cycles}


def rewire(inst, pin, net):
    def f(cs):
        c = next(c for c in cs if c[1] == inst)
        c[2][pin] = net
    return f


def retype(inst, t):
    def f(cs):
        next(c for c in cs if c[1] == inst)[0] = t
    return f


SABOTAGE = {
    "completion ignores the carry": rewire("u_wm", 1, "ks"),
    "completion join replaced by OR": retype("u_wm", "OR"),
    "completion join replaced by AND": retype("u_wm", "AND"),
    "transfer does not wait for return to zero": rewire("u_tr", 1, "dnb"),
    "transfer ignores a slow dbl branch": rewire("u_tr", 2, "dnb"),
    "done released before the digit latch check": rewire("u_done", 0, "tr"),
    "acknowledge ignores the transfer check": rewire("u_dn", 1, "done"),
    "digit write check removed": rewire("u_k1", 1, "t1"),
    "carry rails swapped at the master": lambda cs: (rewire("u_mct", 0, "cit")(cs), rewire("u_mcf", 0, "cif")(cs)),
    "sum minterm dropped": rewire("u_st0", 1, "m01"),
}


def run(nl=None):
    cs = slice_cells(nl or load("verifier_di"))
    good = explore(cs)
    need(isinstance(good, dict), f"slice violates its contract: {good}")
    bad = {k: explore(cs, f) for k, f in SABOTAGE.items()}
    for k, v in bad.items():
        need(isinstance(v, str), "sabotage not detected: " + k)
    return {"slice": good, "sabotaged": bad}


if __name__ == "__main__":
    import json
    print(json.dumps(run(), indent=1))
