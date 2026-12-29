"""Event-driven checks: energy cross-check, glitch energy, timing campaign, margins and mutations."""
from concurrent.futures import ThreadPoolExecutor
from random import Random
import json
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import energy
from tile_common import COMB, HERE, JOBS, MIS, family, load, loads, need, topo

def configure(width):
    global ASYNC, SYNC, K
    K = width
    ASYNC, SYNC = family(K)[:2], family(K)[2:]
    energy.configure(K)


configure(4)
TYPES = ["AND", "OR", "XOR", "NAND", "NOR", "XNOR", "NOT", "BUF", "MUX", "C2", "DLAT", "DFF", "DFFN", "ICG",
         "ZERO", "ONE", "PASSB", "MUXSWAP", "LAT_OPEN", "LAT_SHUT", "LAT_NEG", "INVQ_LAT", "FF_HOLD",
         "INVQ_FF", "INVQ_FFN"]
CODE = {t: i for i, t in enumerate(TYPES)}
DP, CTL, OPER, ACC, ZD, LEN, CLK = range(7)
TWO = ("AND", "OR", "XOR", "NAND", "NOR", "XNOR")


def where(nl, cell):
    t, name, ins, y = cell
    if "u_ctl" in name:
        return CTL
    if t in ("DFF", "DFFN") and y in nl["names"]["acc"]:
        return ACC
    if t in ("DFF", "DLAT"):
        return OPER if y not in nl["names"].get("en", []) else CLK
    if t == "ICG":
        return CLK
    if "u_en" in name:
        return LEN
    zd = nl["names"].get("nz_cone", ())
    return ZD if y in zd else DP


def signs(nl, cell, cls):
    """Per-pin corner for the setup adversary and the hold adversary: 1 slow, -1 fast."""
    t, name, ins, _ = cell
    inst = name.rsplit("u_ctl.", 1)[-1] if cls == CTL else ""
    if cls in (DP, OPER, LEN, ZD):
        hold = [-1] * 3
        if cls == LEN:
            hold[0] = 1
        if cls == OPER:
            hold = [-1, 1, 1]
        return [1] * 3, hold
    if cls == ACC:
        return [1, -1, -1], [-1, 1, 1]
    if inst == "u_x":
        return [1, -1, 0], [1, 1, 0]
    if inst in ("u_t0", "u_t1"):
        return [-1, 1, 0], [1, -1, 0]
    if inst in ("u_d0", "u_d1"):
        return [-1, -1, 0], [1, 1, 0]
    if inst == "u_tz":
        return [1, 0, 0], [-1, 0, 0]
    return [-1] * 3, [-1] * 3


class Bench:
    """One compiled simulator process bound to one netlist."""

    def __init__(self, exe, nl, sets):
        cone = set()
        if "nz" not in nl["ports"] and "tnz" in nl["names"]:
            by = {c[3]: c for c in nl["cells"] if c[0] in COMB}
            todo = list(nl["names"]["nz"] + nl["names"]["tnz"])
            while todo:
                b = todo.pop()
                if b in by and b not in cone:
                    cone.add(b)
                    todo += by[b][2]
        nl = dict(nl, names=dict(nl["names"], nz_cone=cone))
        nets = {"0": 0, "1": 1}
        for _, bits in nl["ports"].values():
            for b in bits:
                nets.setdefault(b, len(nets))
        for _, _, ins, y in nl["cells"]:
            for b in ins + [y]:
                nets.setdefault(b, len(nets))
        self.nl, self.nets = nl, nets
        self.cls = [where(nl, c) for c in nl["cells"]]
        sync = "clk" in nl["ports"]
        port = {p: [nets[b] for b in bits] for p, (_, bits) in nl["ports"].items()}
        w = [len(nets), len(nl["cells"]), int(sync), int("nz" in port), 0, 1]
        for c, cls in zip(nl["cells"], self.cls):
            adv = signs(nl, c, cls)
            w += [CODE[c[0]], cls, nets[c[3]], len(c[2])]
            for k, b in enumerate(c[2]):
                w += [nets[b], adv[0][k], adv[1][k]]
        for p in ("a", "b", "nz", "acc"):
            v = port.get(p, [])
            w += [len(v)] + v
        enables = [nets[b] for b in nl["names"]["en"]] if not sync else []
        w += [len(enables)] + enables
        ctl = {c[1].rsplit("u_ctl.", 1)[-1]: nets[c[3]] for c in nl["cells"] if "u_ctl" in c[1]}
        w += [port[p][0] if p in port else -1 for p in ("tnz", "req_a", "req_b", "ack_a", "clk")]
        w += [ctl.get(k, -1) for k in ("u_x", "u_t0", "u_t1")]
        w += [len(sets)]
        for s in sets:
            w += [len(s)] + [x for t in s for x in t]
        self.head = " ".join(map(str, w)) + "\n"
        self.exe, self.sync = exe, sync

    def run(self, lines):
        r = subprocess.run([self.exe], input=self.head + "\n".join(lines) + "\n", text=True, stdout=subprocess.PIPE)
        need(r.returncode == 0, "simulator failed")
        rows = [x.split() for x in r.stdout.splitlines()]
        need(len(rows) == sum(2 if x == "N" else int(x[0] in "RCM") for x in lines), "missing simulation output")
        return rows

    def charge(self, counts):
        """Transition counts to the (data, flip-flop clock pin, other enable pin) vector."""
        by = {b: int(counts[i]) for b, i in self.nets.items()}
        out = [sum(n * by[b] for b, n in loads(self.nl).items()), 0, 0]
        for t, _, ins, _ in self.nl["cells"]:
            if t in ("DFF", "DFFN"):
                out[1] += by[ins[1]]
            elif t == "DLAT":
                out[2] += by[ins[1]]
            elif t == "ICG":
                out[2] += by[ins[0]]
        return out


def shorten(nl, line, n):
    """Remove buffers from the end of a delay line so that n remain."""
    chain = sorted((c for c in nl["cells"] if "." + line + "." in c[1]), key=lambda c: int(c[1].split("[")[-1].split("]")[0]))
    need(n <= len(chain), "chain length")
    if n == len(chain):
        return nl
    drop = {c[3] for c in chain[n:]}
    src, end = chain[n][2][0], chain[-1][3]
    cells = [[t, name, [src if b == end else b for b in ins], y] for t, name, ins, y in nl["cells"] if y not in drop]
    return dict(nl, cells=cells)


def result(row):
    k = ["error", "violations", "tokens", "events", "zero_activity", "zero", "zero_ticks", "zero_max",
         "live", "live_ticks", "live_max"]
    return dict(zip(k, [row[0]] + [int(x) for x in row[1:]]))


def mixed(rng, n):
    """Zero, partial-zero, small and dense tiles, including wrap-prone full-scale ones."""
    out = []
    while len(out) < n:
        k = rng.randrange(8)
        lim = rng.choice((1, 3, 15, 127, 255))
        a = [rng.randint(0, lim) for _ in range(K)]
        b = [rng.randint(0, lim) for _ in range(K)]
        if k in (0, 1):
            m = rng.randrange(1 << K)
            a = [x if m >> i & 1 else 0 for i, x in enumerate(a)]
            b = [0 if m >> i & 1 else x for i, x in enumerate(b)]
        elif k == 2:
            a, b = [0] * K, rng.choice(([0] * K, b))
        elif k == 3:
            z = rng.randrange(K)
            a[z] = 0
        elif k == 4:
            a, b = [255] * K, [rng.choice((255, 254, 128, 1)) for _ in range(K)]
        elif k == 5:
            a, b = [rng.randint(1, 255) for _ in range(K)], [rng.randint(1, 255) for _ in range(K)]
        out.append((energy.pack(a), energy.pack(b)))
    return out


# -------------------------------------------------------------------- studies

def crosscheck(exe):
    """Settled counts from the event simulator must equal the exact accounting."""
    rng = Random(11)
    tokens = [(0x01010101,0x01010101)] + mixed(rng, 400)
    out = {}
    for top in ASYNC + SYNC:
        nl = load(top)
        b = Bench(exe, nl, [tokens])
        rows = b.run(["C 0 200000" if b.sync else "R 0 1 1 0", "N"])
        need(rows[0][0] == "ok" and rows[0][1] == "0", top + " " + " ".join(rows[0]))
        got = b.charge(rows[2])
        full = b.charge(rows[1])
        if b.sync:
            got[1:] = full[1:]
        net = (energy.Sync if b.sync else energy.Nrz)(nl)
        want = net.count(*energy.trace(net, tokens), start=True)
        if not b.sync:
            # Two XOR outputs in the select pulse once per token between marks, and the enable returns to
            # zero. Actual counts replace settled ones on control nets, and the Muller interior adds 6.
            idx = {y for (_, name, _, y), c in zip(nl["cells"], b.cls) if c in (CTL, LEN) and "u_tz" not in name}
            act = list(rows[2])
            for y in idx:
                act[b.nets[y]] = rows[1][b.nets[y]]
            got = b.charge(act)
            got[0] += 6 * len(tokens)
            full[0] += 6 * len(tokens)
            r = result(rows[0])
            need(r["zero_activity"] == 0, "datapath moved on a zero tile")
        need(got == want, f"{top} settled {got} vs {want}")
        out[top] = {"settled": got, "expected": want, "with_glitches": full}
    return out


def ok(row):
    return row[0] == "ok" and row[1] == "0"


def glitches(exe, pool):
    """Transport-delay switching with every hazard counted, unit arcs. Coincident combinational arrivals are grouped."""
    chosen = {k: v[:300] for k, v in energy.workloads().items()
              if k in ("dense", "weights 2:4", "ReLU 75%", "2:4 and ReLU 90%", "block 1x4 at 75%, ReLU 50%")}
    names = list(chosen)

    def one(top):
        b = Bench(exe, load(top), [[(0, 0)] + chosen[k] for k in names])
        rows = b.run([x for i in range(len(names)) for x in
                      ([f"C {i} 200000"] if b.sync else [f"R {i} 1 1 0"]) + ["N"]])
        out = {}
        for i, k in enumerate(names):
            need(ok(rows[3 * i]), top + " " + " ".join(rows[3 * i]))
            v = b.charge(rows[3 * i + 1])
            out[k] = [v[0] + (0 if b.sync else 6 * (len(chosen[k]) + 1))] + v[1:]
        return out
    raw = dict(zip(ASYNC + SYNC, pool.map(one, ASYNC + SYNC)))
    tiles = [(energy.Nrz if t in ASYNC else energy.Sync)(load(t)) for t in ASYNC + SYNC]
    ratio = {}
    for k in names:
        for label, lam in (("no local tree", 0), ("equal leaf tree", 1)):
            for tree in energy.TREES:
                e = [energy.cost(n, raw[n.top][k], energy.F(tree, 100), 1, lam) for n in tiles]
                ratio[f"{k}/{label}/{tree}"] = {n: str(e[i] / e[j]) for n, i, j in energy.PAIRS}
    return {"raw": raw, "ratio": ratio}


def campaign(exe, pool):
    """Random and adversarial delays with zero-latency and random senders."""
    rng = Random(99)
    sets = [mixed(rng, 100) for _ in range(8)]
    plan = [(sc, kind, k) for sc in (500, 750, 1000, 1500, 2000, 3000) for kind in range(4) for k in range(3)]

    def one(job):
        top, part = job
        b = Bench(exe, load(top), sets)
        lines = []
        for i, (sc, kind, k) in enumerate(plan):
            if i % 2 == part:
                lines += [f"D {1000 + i} {sc} {10 * MIS} {kind} 1000", f"R {i % 8} {i} {int(k == 2)} 1"]
        rows = b.run(lines)
        for j, row in enumerate(rows):
            if not ok(row): print(top, lines[j*2:j*2+2], row, file=sys.stderr)
        return rows
    jobs = [(t, p) for t in ASYNC for p in (0, 1)]
    out = {}
    for (top, _), rows in zip(jobs, pool.map(one, jobs)):
        o = out.setdefault(top, {"runs": 0, "tokens": 0, "zero": 0, "live": 0, "events": 0, "faults": 0, "zero_activity": 0})
        for row in rows:
            r = result(row)
            o["runs"] += 1
            o["faults"] += not ok(row)
            for k in ("tokens", "zero", "live", "events", "zero_activity"):
                o[k] += r[k]
    for top, o in out.items():
        need(o["faults"] == 0 and o["zero_activity"] == 0, f"{top} campaign {o}")
        need(o["runs"] == 72 and o["tokens"] == o["zero"] + o["live"] == 7200 and min(o["zero"],o["live"]) > 0, "campaign size")
    return out


def witness_tokens(w):
    """Tokens from reset that drive the tile into the SAT witness transition."""
    goal = (w["acc"] - energy.dot(w["ar0"], w["br0"])) & energy.MASK
    out = []
    while goal:
        a, b = [], []
        for _ in range(K):
            y = min(255, goal)
            x = min(255, goal // y) if y else 0
            a.append(x)
            b.append(y)
            goal -= x * y
        out.append((energy.pack(a), energy.pack(b)))
    return out + [(w["ar0"], w["br0"]), (w["ar1"], w["br1"])]


def bounds(exe, pool, witness):
    """Where the timing contract starts to fail in simulation."""
    rng = Random(5)
    dense = [[(energy.pack(rng.randint(1, 255) for _ in range(K)), energy.pack(rng.randint(1, 255) for _ in range(K)))
              for _ in range(3)] for _ in range(100)]
    hold = mixed(rng, 60)
    crit = witness_tokens(witness)
    nl = load(ASYNC[1])
    out = {"unit": {}, "corner": {}}

    def length(n):
        b = Bench(exe, shorten(nl, "u_dly", n), [crit])
        return b.run(["D 1 1000 0 0 1000", "R 0 1 1 0", f"D 1 1000 {10*MIS} 2 1000", "R 0 1 1 0"])
    size = [n for n in range(46 + 2*(K-4), 63 + 10*(K//8))]
    for n, rows in zip(size, pool.map(length, size)):
        for k, row in zip(("unit", "corner"), rows):
            out[k][n] = "clean" if ok(row) else row[0] if row[0] != "ok" else "setup_violation"

    def drift(k):
        b = Bench(exe, nl, [crit] + dense)
        rows = b.run([f"D 1 1000 0 0 {k}"] + [f"R {i} 1 1 0" for i in range(101)])
        return ["clean" if ok(rows[0]) else "fails", sum(not ok(r) for r in rows[1:]), sum(r[0] != "ok" for r in rows[1:])]
    ratios = [1000, 1100, 1200, 1276, 1277, 1300, 1500, 2000, 3000, 10000, 100000]
    out["drift"] = dict(zip(ratios, pool.map(drift, ratios)))

    def slow(job):
        extra, part = job
        b = Bench(exe, nl, [crit + dense[0]])
        arcs = [(i, k) for i, c in enumerate(nl["cells"]) if b.cls[i] == DP for k in range(len(c[2]))]
        arcs = Random(17).sample(arcs, 400)[part::2]
        rows = b.run([x for i, k in arcs for x in ("D 1 1000 0 0 1000", f"A {i} {k} {extra}", "R 0 1 1 0")])
        return [sum(not ok(r) for r in rows), len(rows)]
    jobs = [(e, p) for e in (12000, 99000) for p in (0, 1)]
    got = list(pool.map(slow, jobs))
    out["one_slow_arc"] = {e: [sum(g[i] for g, j in zip(got, jobs) if j[0] == e) for i in (0, 1)] for e in (12000, 99000)}

    def trimmed(job):
        top, line, less, kind = job
        net = load(top)
        n = sum(1 for c in net["cells"] if "." + line + "." in c[1])
        b = Bench(exe, shorten(net, line, n - less), [hold])
        rows = b.run([x for s in range(6) for x in (f"D {s} 1000 {10*MIS} {kind} 1000", f"R 0 {s} 0 1")])
        return "clean" if all(ok(r) for r in rows) else next(r[0] if r[0] != "ok" else "timing_violation" for r in rows if not ok(r))
    jobs = [(ASYNC[0], "u_nz", 1, 2), (ASYNC[1], "u_nz", 1, 2), (ASYNC[0], "u_hold", 1, 3), (ASYNC[1], "u_hold", 1, 3),
            (ASYNC[1], "u_zhold", 1, 3), (ASYNC[1], "u_zhold", 2, 3)]
    out["shorter_guards"] = {f"{t} {l} -{n}": v for (t, l, n, _), v in zip(jobs, pool.map(trimmed, jobs))}
    arrival = 49 + 2*(K-4)
    need(out["unit"][arrival] == "clean" and out["unit"][arrival-1] != "clean" and
         out["unit"][arrival-2] == "accumulator_value" and out["corner"][size[-1]] == "clean", "critical replay")
    need(out["one_slow_arc"][99000][0] > 0, "no skew failures")
    return out


def latency(exe):
    """Unit-arc request-to-acknowledge times beside the clocked critical period."""
    rng = Random(3)
    toks = mixed(rng, 200)
    out = {}
    for top in ASYNC:
        r = result(Bench(exe, load(top), [toks]).run(["R 0 1 1 0"])[0])
        need(r["error"] == "ok" and r["violations"] == 0, "latency replay")
        out[top] = {"zero": r["zero_max"] // 1000, "live": r["live_max"] // 1000}
    return out


def faults(exe, witness):
    """Deliberately break one ordering rule or connection. Replay both traffic classes from reset."""
    tests = [(0,0)] + witness_tokens(witness) + mixed(Random(323), 30)
    out = {}
    for top in ASYNC:
        nl = load(top)
        ctl = {c[1].split("u_ctl.")[-1]:c for c in nl["cells"] if "u_ctl." in c[1]}

        def inject(name, net, cmd="D 7 1000 0 0 1000", arc=None):
            b = Bench(exe, net, [tests])
            lines = [cmd] + ([arc] if arc else []) + ["R 0 7 0 1"]
            row = b.run(lines)[0]
            need(not ok(row) and row[0] != "runaway", top + " survivor " + name)
            out[top+" "+name] = row[0] if row[0] != "ok" else "timing_violation"

        def rewire(key, pin, src):
            import copy
            bad = copy.deepcopy(nl)
            next(c for c in bad["cells"] if c[3] == ctl[key][3])[2][pin] = src
            return bad
        for key, pin, src in (("u_ack",1,"u_t1"), ("u_x",1,"u_t1"), ("u_t1",1,"u_tz"),
                              ("u_d0",1,"u_t0"), ("u_d1",1,"u_t1")):
            inject(key + " from " + src, rewire(key, pin, ctl[src][3]))
        inject("early return", shorten(nl, "u_hold", 3))
        inject("select race", shorten(nl, "u_nz", 0), "D 7 1000 100 2 1000")
        if "nz" in nl["ports"]:
            inject("zero return", shorten(nl, "u_zhold", 0), "D 7 1000 100 3 1000")
        for offset, label in ((0, "setup minus one tick"), (1, "arrival minus one tick")):
            short = shorten(nl, "u_dly", (49 if K == 4 else 57)-offset)
            j = next(i for i,c in enumerate(short["cells"]) if "u_dly.c[0]" in c[1])
            inject(label, short, arc=f"A {j} 0 -1")
    # At the leaf ICG, make the closing clock slow and the newly launched enable fast.
    for top in SYNC[1:]:
        nl = load(top)
        buf = next(c for c in nl["cells"] if "u_hold_en" in c[1])
        bypass = [[t, name, [buf[2][0] if b == buf[3] else b for b in pins], y]
                  for t,name,pins,y in nl["cells"] if y != buf[3]]
        for golden, net in ((True,nl), (False,dict(nl,cells=bypass))):
            j = next(i for i,c in enumerate(net["cells"]) if c[1].endswith("u_acc"))
            b = Bench(exe, net, [tests])
            row = b.run(["D 1 1000 0 0 1000", f"A {j} 0 100", "C 0 200000"])[0]
            need(ok(row) == golden, "ICG hold sensitivity")
            if not golden:
                out[top+" ICG hold"] = "timing_violation" if row[0]=="ok" else row[0]
    return out


def variants(cell):
    t = cell[0]
    if t in TWO:
        return [x for x in TWO if x != t] + ["ZERO", "ONE"]
    return {"NOT": ["BUF", "ZERO", "ONE"], "BUF": ["NOT", "ZERO", "ONE"],
            "MUX": ["MUXSWAP", "BUF", "PASSB", "ZERO", "ONE"],
            "C2": ["AND", "OR", "XOR", "XNOR", "BUF", "PASSB", "ZERO", "ONE"],
            "DLAT": ["LAT_OPEN", "LAT_SHUT", "LAT_NEG", "INVQ_LAT", "ZERO", "ONE"],
            "DFFN": ["DFF", "FF_HOLD", "INVQ_FFN", "ZERO", "ONE"]}[t]


def propagate(nl, cls, todo):
    """Inject faults into the mapped logic, then propagate to accumulator D or the lane/tile decisions."""
    from heapq import heappush, heappop
    from collections import defaultdict
    rng = Random(921)
    tests = mixed(rng, 512)
    for j in range(8*K):
        tests.extend([(1 << j, 1 << j), (1 << j, 0), (0, 1 << j)])
    for _ in range(4096):
        tests.append((rng.getrandbits(K*8), rng.getrandbits(K*8)))
    gold = {}
    net = energy.Nrz(nl)
    before, after = energy.trace(net, tests)
    fields = ["a", "b", "ar", "br", "v", "acc"]
    v = net.columns(fields, [(a, b, *r[4:7], l[-1]) for (a,b),l,r in zip(tests,before,after)])
    full = (1 << len(tests)) - 1
    v.update({"0":0,"1":full})
    observed = {net.seq[b][2][0] for b in net.names["acc"]}
    if not net.tag:
        observed.update(net.names["nz"] + net.names["tnz"])
    else:
        v.update(net.columns(["tnz","nz"], [r[2:4] for r in after]))
    order = topo([c for c, cl in zip(nl["cells"], cls) if cl in (DP, ZD)])
    fan = defaultdict(list)
    for j, (ty, _, pins, y) in enumerate(order):
        for b in pins:
            fan[b].append(j)
        v[y] = energy.gate(ty, [v[b] for b in pins], full)
    expected = net.columns(["acc"], [(r[-1],) for r in after])
    active = v[net.names["tnz"][0]]
    for b in expected:
        need(not (expected[b] ^ v[net.seq[b][2][0]]) & active, "golden sum")
    for i, sub in todo:
        _, _, pins, y = nl["cells"][i]
        x = [v[b] for b in pins]
        if sub in ("ZERO", "ONE", "MUXSWAP", "PASSB"):
            val = {"ZERO":0, "ONE":full, "PASSB":x[-1], "MUXSWAP":(x[0] & x[-1]) | (x[1] & ~x[-1])}[sub] if len(x)>1 else int(sub=="ONE")*full
        else:
            val = energy.gate(sub, x, full)
        if val == v[y]:
            continue
        delta = {y:val}
        queue = []
        for j in fan[y]:
            heappush(queue, j)
        killed = y in observed and (cls[i] == ZD or (val ^ v[y]) & active)
        prev = -1
        while queue and not killed:
            j = heappop(queue)
            if prev == j:
                continue
            prev = j
            t, _, inputs, b = order[j]
            z = energy.gate(t, [delta.get(p,v[p]) for p in inputs], full)
            if z == v[b]:
                continue
            delta[b] = z
            if b in observed and (cls[i] == ZD or (z ^ v[b]) & active):
                killed = True
                break
            for nxt in fan[b]:
                heappush(queue, nxt)
        if killed:
            gold[i,sub] = "flag" if cls[i] == ZD else "sum"
    return gold


def mutations(exe, pool):
    """Every single-cell substitution in both mapped clockless tiles."""
    rng = Random(77)
    quick, more = mixed(rng, 30), mixed(rng, 700)
    out = {}
    for top in ASYNC:
        nl = load(top)
        every = [(i, v) for i, c in enumerate(nl["cells"]) for v in variants(c)]

        cls = Bench(exe, nl, [quick]).cls
        gold = propagate(nl, cls, [m for m in every if cls[m[0]] in (DP, ZD)])
        # Some substitutions agree on correlated inputs (e.g. mutually exclusive carry signals).
        # Exercise every pin tuple locally as a separate detection class, never as a port kill.
        for i, sub in every:
            if cls[i] not in (DP,ZD) or (i,sub) in gold:
                continue
            ty, _, pins, _ = nl["cells"][i]
            args = [0b10101010, 0b11001100, 0b11110000][:len(pins)]
            expected = energy.gate(ty, args, 255)
            other = {"ZERO":0, "ONE":255, "MUXSWAP":0b10101100, "PASSB":args[-1]}
            actual = other[sub] if sub in other else energy.gate(sub, args, 255)
            need(actual != expected, "identical local truth tables")
            gold[i,sub] = "local_truth_table"
        rest = [m for m in every if m not in gold]

        def one(part, tokens=quick, todo=rest):
            b = Bench(exe, nl, [tokens])
            mine = todo[part::JOBS]
            rows = b.run(["D 7 1000 0 0 1000"] + [f"M {i} {CODE[v]} 0" for i, v in mine])
            return [(m, r[0]) for m, r in zip(mine, rows)]
        first = list(gold.items()) + [x for r in pool.map(one, range(JOBS)) for x in r]
        need(len(first) == len(every), "mutation count")
        left = sorted(m for m, r in first if r == "ok")
        second = [x for r in pool.map(lambda p: one(p, more, left), range(JOBS)) for x in r] if left else []
        verdict = {}
        for m, r in first + second:
            if r != "ok":
                verdict[r] = verdict.get(r, 0) + 1
        alive = sorted(m for m, r in second if r == "ok")
        need(not alive and len(every) == sum(verdict.values()) and "runaway" not in verdict, f"survivors {alive[:8]} {verdict}")
        out[top] = {"injected": len(every), "killed": sum(verdict.values()), "by": verdict,
                    "second_stage": len(left), "alive": [[i, v, nl["cells"][i][:2]] for i, v in alive]}
    return out


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="asynctile_sim_") as d, ThreadPoolExecutor(JOBS) as pool:
        exe = os.path.join(d, "sim")
        subprocess.run(["g++", "-O2", "-std=c++17", "-o", exe, os.path.join(HERE, "events.cpp")], check=True)
        out = {}
        for width in (4, 8):
            configure(width)
            with open(os.path.join(HERE, "FORMAL.json")) as f:
                w = json.load(f)["critical"][ASYNC[1]]["witness"]
            parts = {"faults": lambda: faults(exe, w), "crosscheck": lambda: crosscheck(exe), "glitch_energy": lambda: glitches(exe, pool),
                     "campaign": lambda: campaign(exe, pool), "bounds": lambda: bounds(exe, pool, w),
                     "latency": lambda: latency(exe), "mutations": lambda: mutations(exe, pool)}
            want = sys.argv[1:] or list(parts)
            out[width] = {k: parts[k]() for k in want}
        print(json.dumps(out, sort_keys=True, indent=1))
