"""Adversarial timing campaign on the mapped netlists.

One trial is one batch. Default batches contain four rows of two eight-lane tokens.
The external driver sequences the verifier, including recovery after rejection or a stall.
A silent error is a wrong row value that was accepted. Skewed wires are 100 times slower than nominal.
"""
import json
import os
import sys
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from random import Random

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import ENV, FIELDS, P, V, Bench, compile_sim
from flow import HERE, JOBS, load, need

FULL, CHECK, CLAIMS, EXACT = 7, 10, 26, 71          # tile+check+recompute, check true rows, check corrupted rows
MIX = {"0.1% of wires": 1000, "1% of wires": 10000, "10% of wires": 100000, "50% of wires": 500000}


def batch(seed, n=4, T=2, w=4, empty=0, zero=0):
    return f"B {n} {T} {w} {seed} {empty} {zero} 1"


def skews(scope, count, start):
    """Delay commands: random subsets at 100x and log-uniform delays between 1x and 100x."""
    out = {k: [f"H {start + i} {ppm} {scope}" for i in range(count)] for k, ppm in MIX.items()}
    out["all wires log-uniform 1x to 100x"] = [f"L {start + i} {scope}" for i in range(count)]
    return out


def judge(r):
    """Outcome of one protected trial."""
    # The scoreboard is not a hardware veto. Count a wrong release first.
    if r["wrong"] and r["verdict"] == 1:
        return "silent_error"
    if r["broken"] or r["digit_errors"] or r["verdict"] not in (-1, r["algebra"]):
        return "verifier_fault"
    if r["recomputed"]:
        if r["recompute_wrong"]:
            return "wrong_recompute"
        return "hung_then_recomputed" if r["hang"] else "rejected_then_recomputed" if r["wrong"] else "false_alarm"
    if r["hang"]:
        return "hung"
    if r["verdict"] == 0:                # check-only runs stop at the verdict
        return "rejected" if r["wrong"] else "false_alarm"
    return "silent_error" if r["wrong"] else "accepted_correct"


class Pool:
    def __init__(self):
        self.pool = ThreadPoolExecutor(JOBS)

    def rows(self, bench, trials, size=8):
        """trials: lists of command lines with one result line each."""
        parts = [trials[i:i + size] for i in range(0, len(trials), size)]
        got = self.pool.map(lambda p: bench.rows([x for t in p for x in t]), parts)
        out = [r for g in got for r in g]
        need(len(out) == len(trials), "missing trial")
        return out


def protected(pool, bench, trials):
    rows = pool.rows(bench, trials)
    c = Counter(judge(r) for r in rows)
    c["trials"] = len(rows)
    c["wrong_without_check"] = sum(r["wrong"] > 0 or r["hang"] for r in rows)
    c["timing_violations"] = sum(r["violations"] for r in rows)
    return dict(sorted(c.items())), rows


def edit(nl, changes):
    """Copy of a netlist with cells changed: (instance, None or new type, {pin: net name})."""
    nl = dict(nl, cells=[[t, i, list(a), list(o)] for t, i, a, o in nl["cells"]])
    at = {c[1]: c for c in nl["cells"]}
    for inst, typ, pins in changes:
        if typ:
            at[inst][0] = typ
        for k, net in pins.items():
            at[inst][2][k] = nl["names"][net][0]
    return nl


S7 = "u_v.s[7].u."
SABOTAGE = {
    "join tree root ignores one half": [("u_v.u_tree.n[1].u", None, {1: "u_v.u_tree.h[2]"})],
    "completion ignores the carry": [(S7 + "u_wm", None, {1: S7 + "ks"})],
    "completion join is an OR": [(S7 + "u_wm", "OR", {})],
    "transfer ignores return to zero": [(S7 + "u_tr", None, {1: S7 + "dnb"})],
    "transfer ignores a slow dbl branch": [(S7 + "u_tr", None, {2: S7 + "dnb"})],
    "acknowledge ignores the transfer": [(S7 + "u_dn", None, {1: S7 + "done"})],
    "carry rails swapped": [(S7 + "u_mct", None, {0: S7 + "cit"}), (S7 + "u_mcf", None, {0: S7 + "cif"})],
    "sum minterm dropped": [(S7 + "u_st0", None, {1: S7 + "m01"})],
}


def tree_names(nl):
    """Give the join-tree wires names that sabotage can refer to."""
    names = dict(nl["names"])
    h = next(v for k, v in names.items() if k.endswith("u_tree.h"))
    for i, b in enumerate(h):
        names[f"u_v.u_tree.h[{i + 1}]"] = [b]
    return dict(nl, names=names)


def setup(exe):
    nl = tree_names(load("proof_tile"))
    tile = Bench(exe, nl)
    return nl, tile, lambda s: [i for i, a in enumerate(tile.arcs) if a[2] in s]


def skew(exe):
    """Nominal operation, single slow wires and random multi-wire skew on the protected tile."""
    pool, side, out = Pool(), ThreadPoolExecutor(64), {}
    nl, tile, scope = setup(exe)
    # Nominal operation: +-10% independent delay on every wire, setup and hold monitored.
    rows = pool.rows(tile, [[batch(s, 2, 1, empty=300, zero=300), f"J {s} 1000 100", f"R {EXACT} {s} 0"] for s in range(32)])
    need(all(judge(r) == "accepted_correct" and r["violations"] == 0 for r in rows), "nominal run failed")
    out["nominal"] = {"trials": len(rows), "false_alarms": 0, "timing_violations": 0,
                      "ticks_per_operation": sum(r["t_verify"] for r in rows) // sum(r["adds"] + r["doubles"] for r in rows)}
    todo = [("one slow datapath wire", [[batch(i), "U", f"A {a} 100000", f"R {EXACT} {i} 0"]
              for i, a in enumerate(Random(2024).sample(scope({P}), 400))]),
            ("each trusted wire alone", [[batch(i % 16, 1, 1), "U", f"A {a} 100000", f"R {EXACT} {i} 0"]
              for i, a in enumerate(scope({V, ENV}))])]
    for label, sc, count in (("datapath", 1, 32), ("trusted part", 6, 32), ("everything", 7, 64)):
        for k, cmds in skews(sc, count, 5000 * sc).items():
            # Continuous random delay produces many more transport glitches.
            continuous = cmds[0].startswith("L")
            if continuous:
                cmds = cmds[:16]
            todo.append((f"{label}, {k}", [[batch(i, 2, 1) if continuous else batch(i), c, f"R {EXACT} {i} 0"]
                                          for i, c in enumerate(cmds)]))
    todo.append(("128x gates and branches", [[batch(i), f"G {i}", f"R {EXACT} {i} 0"] for i in range(160)]))
    todo.append(("batch hash, 128x", [[batch(i), f"G {i}", f"R {FULL} {i} 0"] for i in range(80)]))
    slow, exact = [], Counter()
    for k, f in [(k, side.submit(protected, pool, tile, t)) for k, t in todo]:
        out[k], rows = f.result()
        if not k.startswith("batch hash"):
            exact.update(out[k])
            slow += [r for r in rows if r["recomputed"]]
    need(exact["trials"]==exact["accepted_correct"]+exact["rejected_then_recomputed"]+exact["hung_then_recomputed"],
         f"unresolved exact batch: {exact}")
    out["exact skew"] = {"counts": dict(sorted(exact.items())), "silent_errors":exact["silent_error"]}
    out["recompute"] = {"batches": len(slow), "adds_including_check": sum(r["adds"] for r in slow), "wrong_rows": sum(r["recompute_wrong"] for r in slow)}
    out["recompute"]["max_ticks"] = max(r["t_recompute"] for r in slow)
    return out


def faults(exe):
    """Broken datapath gates, a cut matched delay and corrupted claims on the protected tile."""
    pool, out = Pool(), {}
    nl, tile, _ = setup(exe)
    dp = [i for i, c in enumerate(nl["cells"]) if c[1].startswith("u_p.")]
    trials = [[batch(i), "U", f"K {c} {17 + i % 2}", f"R {EXACT} {i} 0"] for i, c in enumerate(Random(2025).sample(dp, 200))]
    rows = list(pool.pool.map(lambda t: dict(zip(FIELDS, map(int, tile.run(t)[-1].split()))), trials))
    out["stuck datapath gate"] = dict(sorted((Counter(judge(r) for r in rows) + Counter(trials=len(rows), wrong_without_check=sum(r["wrong"] > 0 or r["hang"] for r in rows))).items()))
    out["stuck datapath gate"]["timing_violations"] = sum(r["violations"] for r in rows)
    line = [i for i, a in enumerate(tile.arcs) if a[2] == P and nl["cells"][a[3][0][0]][1].startswith("u_p.u_ctl.u_dly")]
    need(len(line) == 50, "matched delay line")
    out["matched delay cut"], _ = protected(pool, tile, [[batch(i), "U"] + [f"A {a} 20" for a in line] + [f"R {EXACT} {i} 0"] for i in range(40)])
    out["corrupted claims"], rows = protected(pool, tile, [[batch(i), f"L {i} 6", f"R {CLAIMS} {i} 0"] for i in range(80)])
    need(all(r["verdict"] == r["algebra"] for r in rows), "verdict differs from the algebra")
    need(out["matched delay cut"].get("rejected_then_recomputed",0)>0, "delay fault not detected")
    need(out["corrupted claims"].get("rejected",0)>0, "claim fault not detected")
    return out


def sabotage(exe):
    """Sabotaged verifiers must be exposed by the monitors. The control repeats the sweep that the healthy verifier
    passes in skew(), one trusted wire at a time, on the wires that end in slices 7, 8 and 20 or at the root of the
    join tree. Slice 20 lies in the half that the sabotaged root ignores. The event budget is one million for the
    healthy verifier and the sabotaged ones alike. Random log-uniform skew is scored next to it because it is the weaker detector."""
    pool, side = Pool(), ThreadPoolExecutor(16)
    nl, _, _ = setup(exe)
    ends = {"u_v.s[7]", "u_v.s[8]", "u_v.s[20]", "u_v.u_tree.n[1].u", "u_v.u_tree.n[2].u", "u_v.u_tree.n[3].u"}

    def one(k):
        b = Bench(exe, edit(nl, SABOTAGE[k]) if k else nl)
        x = pool.rows(b, [["Q 1000000", batch(i, 2, 1), "U", f"A {a} 100000", f"R {CHECK} {i} 0"] for i, a in enumerate(i for i, a in enumerate(b.arcs) if a[1] in ends)])
        y = pool.rows(b, [["Q 1000000", batch(i), f"L {i} 6", f"R {CHECK} {i} 0"] for i in range(16)], size=4)
        return {n: [sum(judge(r) != "accepted_correct" for r in z), len(z)] for n, z in (("one slow wire", x), ("log-uniform", y))}
    got = dict(zip([None, *SABOTAGE], side.map(one, [None, *SABOTAGE])))
    healthy = got.pop(None)
    need(healthy["one slow wire"][0] == healthy["log-uniform"][0] == 0, "control sweep fails on the healthy verifier")
    return {"sabotaged verifier, detected of trials": got,
            "sabotages missed": [k for k, v in got.items() if v["one slow wire"][0] + v["log-uniform"][0] == 0]}


def unprotected(exe):
    """The same skews on tiles without a check. Wrong values here are silent."""
    pool, out = Pool(), {}
    for name, net, kind, run in (("reference NRZ tile", "reference_nrz", 1, "R 1 {} 0"), ("clocked tile", "sync_tile_clockgated", 2, "C 80000"),
                                   ("without receipts", "di_mac8", 3, "D"), ("dual rail", "di_mac8_rx", 3, "D")):
        b = Bench(exe, load(net), kind)
        base = b.rows([batch(1), "U", run.format(1)])[0]
        need(base["wrong"] == 0 and base["hang"] == 0, name + " fails without skew")
        inner = [i for i, a in enumerate(b.arcs) if a[2] == P]
        sets = {"one slow wire": ["A %d 100000" % a for a in Random(2026).sample(inner, 400)]} | skews(1, 32, 5000) | {"128x gates and branches": [f"G {i}" for i in range(80)]}
        o = out[name] = {}
        for k, cmds in sets.items():
            continuous = cmds[0].startswith("L")
            if continuous:
                cmds = cmds[:16]
            rows = pool.rows(b, [[batch(i, 2, 1) if continuous else batch(i), "U", c, run.format(i)] for i, c in enumerate(cmds)])
            o[k] = {"trials": len(rows), "silent_errors": sum(r["wrong"] > 0 and not r["hang"] for r in rows), "hung": sum(r["hang"] for r in rows)}
    return out


def controls(exe):
    nl, tile, _ = setup(exe)
    # Same nonzero multiplier on both rows. Opposite unit errors cancel.
    probe = ["S 2 1 4 1 10 10 0 1 2 3 0 1 2 3", "Y 11 9", "U", "R 34 1 0", "R 98 1 0",
             "S 1 1 4 0 0 0 1 2 3", "Y 2147483647", "R 34 1 0", "R 98 1 0"]
    examples = tile.rows(probe)
    need(all(not r["broken"] and not r["digit_errors"] for r in examples), "collision monitor")
    need([judge(r) for r in examples] == ["silent_error", "rejected", "rejected", "rejected"], "collision or range control")
    # Bypass the decision with a corrupted claim. The independent monitor must report a silent error.
    bypass = tile.rows(["S 1 1 4 1 10 0 1 2 3", "Y 11", "R 32 1 0"])[0]
    need(judge(bypass) == "silent_error", "unchecked claim not detected")
    split = Bench(exe, nl, split=True)
    # Violate only the local fork contract, one physical branch at a time.
    local = [i for i, (_, _, sc, pins) in enumerate(split.arcs)
             if sc == V and nl["cells"][pins[0][0]][1].startswith(S7)]
    trials = [["Q 500000", batch(i, 2, 1), "U", f"A {a} 100000", "R 10 0 0"] for i,a in enumerate(local)]
    rows = Pool().rows(split, trials)
    bad = [i for i,r in enumerate(rows) if judge(r)!="accepted_correct"]
    need(bad, "independent local fork control")
    j=bad[0]
    ci, pin=split.arcs[local[j]][3][0]
    # A hostile producer claims 128 for a zero dot product. No stuck cells.
    # Score raw releases even if a software monitor noticed a digit error.
    attacks = {}
    for label,cmd in (("128x","G {}"),("log 100x","L {} 6")):
        tests = [["Q 500000","S 1 1 4 0 0 0 1 2 3", "Y 128", "U", cmd.format(i), "R 98 0 0"]
                 for i in range(115)]
        check = Pool().rows(tile, tests)
        need(all(judge(r)=="rejected" for r in check), "grouped bad-claim control")
        broken = Pool().rows(split, tests)
        seeds = [i for i,r in enumerate(broken) if r["verdict"]==1]
        need(seeds and all(broken[i]["wrong"]==1 for i in seeds), "missed split counterexample")
        attacks[label] = {"trials":len(tests), "grouped_rejections":len(check),
            "false_accept_seeds":seeds, "no_verdict":sum(r["verdict"]<0 for r in broken),
            "rejections":sum(r["verdict"]==0 for r in broken)}
    return {"independent pins, false claim 128": attacks, "negative controls": {"collision accepted by batch hash": 1, "exact collision rejected": 1,
            "noncanonical claims rejected": 2, "unchecked wrong output detected": 1,
            "split slice pins": len(local), "split failures": len(bad),
            "first split failure": [nl["cells"][ci][1], pin, j, judge(rows[j])]}}


SECTIONS = {"controls":controls, "skew": skew, "faults": faults, "sabotage": sabotage, "unprotected": unprotected}


def totals(out):
    t = Counter()
    for k, v in out.items():
        if isinstance(v, dict) and "wrong_without_check" in v:
            t.update(v)
    return dict(sorted(t.items()))


def finish(out):
    """Totals over every protected trial, and the claims that must hold."""
    tot = out["protected totals"] = totals(out)
    bad = sum(tot.get(k, 0) for k in ("silent_error", "verifier_fault", "wrong_recompute", "false_alarm", "hung"))
    need(bad == 0, f"protected tile failed: {tot}")
    need(all(r["hung"] == r["silent_errors"] == 0 for r in out["dual rail"].values()), "receiver MAC failure")
    need(out["without receipts"]["one slow wire"]["silent_errors"]>0, "missing receipt control")
    need(out["sabotages missed"] == [], f"sabotage not detected: {out['sabotages missed']}")
    return out


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="prooftile_") as d:
        exe = compile_sim(d)
        with ThreadPoolExecutor(len(SECTIONS)) as pool:
            parts = pool.map(lambda name: SECTIONS[name](exe), sys.argv[1:] or SECTIONS)
            out = {k:v for part in parts for k,v in part.items()}
        print(json.dumps(out if sys.argv[1:] else finish(out), indent=1))
