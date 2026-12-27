"""Exact switching energy. One unit is one edge on one input pin. All arithmetic is int and Fraction.

Cost rules are those of the reference tile: every logic pin, storage data pin, clock-gate enable and
output port costs one unit per edge, a flip-flop clock pin or latch enable costs one, a clock gate two
per clock edge, and each of those sinks also carries r L/P of distribution load, where L and P are the
data load and sink count of the gated clocked tile. The clockless tile pays the same load per sink.
A Muller join costs six more units per output edge. NOR3 and NOR4 pins are charged twice to cover
their internal nodes. The capture strobe is charged as a clock sink.

Slots are empty with probability p, independently. Every expected cost is then a polynomial in p.
"""
import json
import os
import sys
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from fractions import Fraction as F
from random import Random

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import FIELDS, Bench, compile_sim
from flow import HERE, JOBS, SEQ, load, loads, need, topo

MASK20, M31 = (1 << 20) - 1, (1 << 31) - 1
SEED = 20261226
TREES = (0, 15, 25, 35, 50)


def lanes(w):
    return [w >> 8 * k & 255 for k in range(8)]


def pack(xs):
    return sum(x << 8 * k for k, x in enumerate(xs))


def dot(a, b):
    return sum(x * y for x, y in zip(lanes(a), lanes(b)))


def dense_stream():
    """The reference stream: 2000 dense random tiles and five tiles that close the sum modulo 2^20."""
    rng = Random(SEED)
    out = []
    for _ in range(2000):
        a, b = ([rng.randint(1, 255) for _ in range(8)] for _ in range(2))
        out.append((pack(a), pack(b)))
    target = ((-sum(dot(a, b) for a, b in out)) & MASK20) + MASK20 + 1
    units, rest = divmod(target - 1, 255)
    pairs = [(1, rest + 1)]
    for i in range(39, 0, -1):
        pairs.append((255, units // i))
        units -= units // i
    while pairs:
        row = [pairs.pop() for _ in range(8)]
        out.append(tuple(pack(v) for v in zip(*row)))
    return out


def gate(t, x, full):
    a, b = x[0], x[-1]
    if t == "MUX":
        return (a & ~x[2]) | (x[1] & x[2])
    return {"XOR": a ^ b, "XNOR": full ^ a ^ b, "NOT": full ^ a, "OR": a | b, "AND": a & b,
            "NAND": full ^ (a & b), "NOR": full ^ (a | b), "BUF": a}[t]


def columns(values, width):
    """One packed integer per bit position, one column per value."""
    return [sum(1 << i for i, v in enumerate(values) if v >> j & 1) for j in range(width)]


class Tile:
    """Settled values of every datapath and detector net for a cyclic list of live tiles."""

    def __init__(self, name):
        self.nl = nl = load(name)
        self.load = loads(nl)
        self.clocked = "clk" in nl["ports"]
        self.names = nl["names"]
        self.sinks = sum(c[0] in SEQ for c in nl["cells"])
        self.leaf = F(sum(self.load.values()), self.sinks)

    def find(self, tail):
        return next(bits for k, bits in self.names.items() if k == tail or k.endswith("." + tail))

    def evaluate(self, known, full):
        v = {"0": 0, "1": full} | known
        logic = {"cells": [c for c in self.nl["cells"] if "u_ctl." not in c[1]]}
        for t, _, ins, outs in topo(logic, cut=set(known)):
            if all(b in v for b in ins):
                v[outs[0]] = gate(t, [v[b] for b in ins], full)
        return v

    def toggles(self, v, n, skip=()):
        """Loaded edges between cyclically consecutive columns."""
        rot = lambda x: (x >> 1) | ((x & 1) << (n - 1))
        return sum(self.load[b] * (x ^ rot(x)).bit_count() for b, x in v.items() if b not in ("0", "1") and b not in skip)


def coefficients(name, stream):
    """Integer totals over the stream. Slot energy is
    live*(1-p) + pair*(1-p)^2 + edge*2p(1-p) + zero*p + root*(1-p^2), each split into data units and sinks."""
    t = Tile(name)
    n, full = len(stream), (1 << len(stream)) - 1
    sums, s = [], 0
    for a, b in stream:
        sums.append(s)
        s = (s + dot(a, b)) & MASK20
    need(s == 0, "stream does not close")
    a, b = columns([x for x, _ in stream], 64), columns([y for _, y in stream], 64)
    # Datapath: operands of tile k with the sum of tiles before k.
    held = dict(zip(t.find("ar"), a)) | dict(zip(t.find("br"), b)) | dict.fromkeys(t.find("v"), full)
    held |= dict(zip(t.find("acc"), columns(sums, 20)))
    dp_vals = t.evaluate(held, full)
    joint = t.toggles(dp_vals, n)
    # Same step taken in two parts: the sum is retired first, the operands change later.
    late = t.evaluate(held | dict(zip(t.find("acc"), columns(sums[1:] + sums[:1], 20))), full)
    rot = lambda x: (x >> 1) | ((x & 1) << (n - 1))
    split = sum(t.load[k] * ((x ^ late[k]).bit_count() + (late[k] ^ rot(x)).bit_count())
                for k, x in dp_vals.items() if k not in ("0", "1"))
    # Operand bus and zero detector, dense neighbours and against an empty (all zero) slot.
    pa, pb = t.nl["ports"]["a"][1], t.nl["ports"]["b"][1]
    bus = lambda x, y, m: t.evaluate(dict(zip(pa, x)) | dict(zip(pb, y)), m)
    live, idle = bus(a, b, full), bus([0] * 64, [0] * 64, 1)
    only = [k for k in live if k not in ("0", "1") and k in idle]
    live = {k: live[k] for k in only}
    pair = t.toggles(live, n)
    edge = sum(t.load[k] * (n - live[k].bit_count() if idle[k] else live[k].bit_count()) for k in only)
    return t, n, joint, split, pair, edge


def clocked_poly(stream, name="sync_tile_clockgated"):
    """Slot energy of the gated clocked tile as {(power basis): (data, sink edges weighted, tree edges)}."""
    t, n, joint, split, pair, edge = coefficients(name, stream)
    en = {b: t.load[b] for b in t.find("en")}
    # en changes once per live/empty boundary and also drives the OR gate and the delay buffer.
    cone = Counter()
    for ty, inst, ins, outs in t.nl["cells"]:
        if ty == "BUF" and ins[0] in en:
            cone["buf"] += t.load[outs[0]]
    root_or = [c for c in t.nl["cells"] if c[0] == "OR" and set(c[2]) & set(en)]
    need(len(root_or) == 1 and cone["buf"] == 1, "gate enable structure")
    on_or = t.load[root_or[0][3][0]]
    ff_live = 128 + 8 + 20
    icg = 11
    # basis entries: per slot expectation as (coefficient, polynomial in p) with exact integers over n
    P = Poly
    live, zero = P([1, -1]), P([0, 1])
    data = live * live * F(joint, n) + live * zero * F(split, n) + live * live * F(pair, n) + live * zero * F(2 * edge, n)
    data += live * zero * 2 * (sum(en.values()) + cone["buf"])          # en register output and buffer
    data += zero * zero * live * 2 * on_or                              # OR of current and previous live
    active = P([1]) - zero * zero
    ff = live * (2 * ff_live) + active * 2                              # storage clock edges
    gates = P([2]) + active * (2 * (icg - 1))                           # root edges, then leaf gates
    return t, data, ff, gates


class Poly:
    """Polynomial in p with Fraction coefficients."""

    def __init__(self, c):
        self.c = [F(x) for x in c]

    def __add__(self, o):
        o = o if isinstance(o, Poly) else Poly([o])
        n = max(len(self.c), len(o.c))
        g = lambda v, i: v[i] if i < len(v) else F(0)
        return Poly([g(self.c, i) + g(o.c, i) for i in range(n)])

    __radd__ = __add__

    def __mul__(self, o):
        if not isinstance(o, Poly):
            return Poly([x * o for x in self.c])
        r = [F(0)] * (len(self.c) + len(o.c) - 1)
        for i, x in enumerate(self.c):
            for j, y in enumerate(o.c):
                r[i + j] += x * y
        return Poly(r)

    __rmul__ = __mul__

    def __sub__(self, o):
        return self + (o if isinstance(o, Poly) else Poly([o])) * -1

    def __call__(self, p):
        r = F(0)
        for x in reversed(self.c):
            r = r * p + x
        return r



# ---------------------------------------------------------------- measured parts

class Meter:
    """Turns simulator edge counts into units. Data nets use settled counts, everything else every edge."""

    def __init__(self, bench):
        self.b, nl = bench, bench.nl
        self.load = loads(nl)
        self.sink = Counter()
        self.join = set()
        for t, _, ins, outs in nl["cells"]:
            if t in ("DLAT", "DFF", "DFFN", "SAFF"):
                self.sink[ins[1]] += 1
            if t == "ICG":
                self.sink[ins[0]] += 1
                self.load[ins[0]] += 1  # total clock charge two before distribution
            if t in ("DLAT","DFF","DFFN"):
                self.load[ins[2]] += 1  # local clear transitions after reset
            if t == "SAFF":
                self.load[ins[1]] -= 1
            if t in ("NOR3", "NOR4"):
                self.load.update(ins)
            if t == "C2":
                self.join.add(outs[0])
        drv = {o: c for c in nl["cells"] for o in c[3]}
        bus = set(nl["ports"]["a"][1] + nl["ports"]["b"][1])
        self.settled = {b for b in bench.ids if isinstance(b, int) and (b in bus or b in drv and (
            "u_dp" in drv[b][1] or "u_z." in drv[b][1] or drv[b][1].endswith("u_z")
            or drv[b][0] in SEQ and "u_ctl." not in drv[b][1]))}
        self.trusted = {o for o, c in drv.items() if c[1].startswith(("u_v.", "u_c."))}
        for p in ("x0", "x1", "dbl", "go", "vrst"):
            if p in nl["ports"]:
                self.trusted.update(nl["ports"][p][1])

    def read(self, raw, settled, glitches=False):
        """[data units, sink edges] for the datapath and for the trusted part."""
        out = {False: [0, 0], True: [0, 0]}
        for b, k in self.b.ids.items():
            if not isinstance(b, int):
                continue
            c = raw[k] if glitches or b not in self.settled else settled[k]
            e = out[b in self.trusted]
            e[0] += c * (self.load[b] + (6 if b in self.join else 0))
            e[1] += raw[k] * self.sink[b]
        return out[False], out[True]


def batch_line(rows, b, w, seed):
    rng = Random(seed)
    pos = [rng.sample(range(31), w) for _ in rows]
    return " ".join(["S", str(len(rows)), str(len(b)), str(w)] + [str(x) for x in b] + [str(x) for r in rows for x in r]
                    + [str(x) for r in pos for x in r])


def simulate(bench, rows, b, what, w=1, seed=1, slow=1, delays="U"):
    if bench.kind == 2:
        o = bench.run([batch_line(rows, b, w, seed), delays, "C 200000", "N"])
    else:
        o = bench.run([batch_line(rows, b, w, seed), delays, f"R {what} 1 {slow}", "N"])
    d = dict(zip(FIELDS, map(int, o[0].split())))
    return d, list(map(int, o[1].split())), list(map(int, o[2].split()))


def random_words(rng, n, lo=1):
    return [pack([rng.randint(lo, 255) for _ in range(8)]) for _ in range(n)]


def measure(exe):
    """Per-token control cost, row-end cost and per-operation verifier cost of the mapped tile."""
    bench = Bench(exe, load("proof_tile"))
    meter = Meter(bench)
    rng = Random(7)
    a, b = random_words(rng, 96), random_words(rng, 96)
    jobs = {}
    pool = ThreadPoolExecutor(JOBS)

    def sub(key, *args, **kw):
        jobs[key] = pool.submit(simulate, bench, *args, **kw)
    # Same 96 tokens as one row and as twelve rows: the difference is eleven row ends.
    x8 = random_words(rng, 8)
    long_a = random_words(rng, 96)
    sub("one row", [long_a], x8 * 12, 1)
    sub("twelve rows", [long_a[8 * i:8 * i + 8] for i in range(12)], x8, 1)
    # Control only: token patterns that share the row end.
    z = lambda pat: [w if c == "1" else 0 for w, c in zip(b, pat)]
    for key, pat in {"11": "1" * 32, "11+": "1" * 48, "00": "0" * 32, "00+": "0" * 48, "10": "10" * 16, "10+": "10" * 24}.items():
        sub("ctl " + key, [a[:len(pat)]], z(pat), 1)
    # Verifier operations: with and without the operand additions, on the same claimed rows.
    vr = [random_words(rng, 8, 0) for _ in range(8)]
    vb = random_words(rng, 8)
    sub("v4", vr, vb, 10, w=4, seed=5)
    sub("v8", vr, vb, 10, w=8, seed=5)
    sub("v4 empty", vr, [0] * 8, 10, w=4, seed=5)
    res = {}
    for k, f in jobs.items():
        d, raw, st = f.result()
        need(not d["hang"] and not d["broken"] and d["wrong"] == 0 and d["verdict"] in (-1, 1), f"measurement run {k}: {d}")
        res[k] = (d,) + meter.read(raw, st) + (raw,)
    pool.shutdown()
    row = [F(x + u - y - v, 11) for (x, y, u, v) in zip(res["twelve rows"][1], res["one row"][1], res["twelve rows"][2], res["one row"][2])]
    # Control nets are the untrusted nets that are not settled data.
    ctl = {}
    for k in ("11", "00", "10"):
        diff = [0, 0]
        for bit, i in bench.ids.items():
            if not isinstance(bit, int) or bit in meter.trusted:
                continue
            c = res["ctl " + k + "+"][3][i] - res["ctl " + k][3][i]
            if bit not in meter.settled:
                diff[0] += c * (meter.load[bit] + (6 if bit in meter.join else 0))
            diff[1] += c * meter.sink[bit] if bit not in meter.settled else 0
        ctl[k] = [F(x, 16) for x in diff]
    v4, v8, ve = res["v4"], res["v8"], res["v4 empty"]
    need(v8[0]["adds"] - v4[0]["adds"] == 32 and v4[0]["doubles"] == 61, "operation counts")
    add_y = F(v8[2][0] - v4[2][0], 32)
    add_u = F(v4[2][0] - ve[2][0], v4[0]["adds"] - ve[0]["adds"])
    dbl = F(ve[2][0], 1) - add_y * ve[0]["adds"]
    return {"row_end": row, "control": ctl, "add_y": add_y, "add_u": add_u, "scan": dbl,
            "op_delay": F(v4[0]["t_verify"], 1000 * (v4[0]["adds"] + 61))}


LIVE, ZERO, ONE = Poly([1, -1]), Poly([0, 1]), Poly([1])


def prover_poly(stream, m):
    t, n, joint, _, pair, edge = coefficients("prover_nrz", stream)
    c = m["control"]
    data = LIVE * F(joint, n) + LIVE * LIVE * F(pair, n) + LIVE * ZERO * F(2 * edge, n)
    out = []
    for i in (0, 1):
        # "10" patterns average one live-to-empty and one empty-to-live step.
        out.append(LIVE * LIVE * c["11"][i] + ZERO * ZERO * c["00"][i] + LIVE * ZERO * (2 * c["10"][i]))
    return data + out[0], out[1]


def overhead(m, n, cols, w, bits=F(1024, 255)):
    """Trusted work and row ends per token for an n by cols batch, w additions per claimed row."""
    tokens = F(n * cols, 8)
    data = (ONE * (m["scan"] + n * (w * m["add_y"] + m["row_end"][0])) + LIVE * (cols * bits * m["add_u"])) * (1 / tokens)
    return data, ONE * (n * m["row_end"][1] / tokens)


def roots(f, lo=F(0), hi=F(1), bits=40):
    """Sign changes of a polynomial on [0,1], each as an integer k with the root in (k, k+1]/2^bits."""
    c = f.c
    d = Poly([i * x for i, x in enumerate(c)][1:] or [0])
    cuts = [lo] + ([] if len(d.c) < 2 else [F(k + 1, 1 << bits) for k in roots(d, lo, hi, bits)]) + [hi]
    out = []
    for a, b in zip(cuts, cuts[1:]):
        if f(a) == 0 or (f(a) > 0) == (f(b) > 0):
            continue
        x, y = int(a * (1 << bits)), int(b * (1 << bits))
        while y - x > 1:
            z = (x + y) // 2
            if (f(F(z, 1 << bits)) > 0) == (f(a) > 0):
                x = z
            else:
                y = z
        out.append(x)
    return out


def region(diff):
    """Where the clockless tile is cheaper: list of intervals of the zero density."""
    pts = [F(0)] + [F(2 * k + 1, 1 << 41) for k in roots(diff)] + [F(1)]
    return [(a, b) for a, b in zip(pts, pts[1:]) if diff((a + b) / 2) < 0]


# ---------------------------------------------------------------- report

DENS = (0, 25, 50, 75, 90, 95, 99)
SIZES = (512, 1024, 2048, 4096, 8192)


def traces(exe, leaf):
    """One shared 100-token row. Count raw transitions, including transport glitches.
    The serial rail MAC sees the same 800 operand pairs with a 16-bit accumulator.
    """
    rng = Random(SEED)
    a, b = (random_words(rng, 100) for _ in range(2))
    rank = rng.sample(range(100), 100)
    configs = {"clocked": ("sync_tile_clockgated", 2, "C 80000"),
               "bundled": ("reference_nrz", 1, "R 1 1 0"),
               "dual rail": ("di_mac8_rx", 3, "D"),
               "unchecked": ("proof_tile", 0, "R 1 1 0"),
               "batch": ("proof_tile", 0, "R 3 1 0"),
               "exact": ("proof_tile", 0, "R 67 1 0")}
    benches = {k: Bench(exe, load(n), kind) for k, (n, kind, _) in configs.items()}
    meters = {k: Meter(b) for k,b in benches.items()}

    def point(job):
        name, density = job
        bench, cmd = benches[name], configs[name][2]
        masked = lambda v: [x if rank[i] >= density else 0 for i,x in enumerate(v)]
        lines = ["Q 12000000", batch_line([masked(a)], masked(b), 4, SEED), "U", cmd, "N"]
        out = bench.run(lines)
        d = dict(zip(FIELDS, map(int, out[0].split()), strict=True))
        need(not any(d[k] for k in ("hang","wrong","broken","digit_errors","violations")), f"trace {job}: {d}")
        need(d["verdict"] == (1 if name in ("batch","exact") else -1), f"verdict {job}")
        sides = meters[name].read(list(map(int,out[1].split())), [], glitches=True)
        data, sinks = [sum(x) for x in zip(*sides)]
        return data, sinks, d["t_datapath"] + d["t_verify"]

    jobs = [(name, q) for name in configs for q in DENS]
    with ThreadPoolExecutor(JOBS) as pool:
        points = dict(zip(jobs, pool.map(point, jobs)))
    rows = {}
    for r in TREES:
        cost = {}
        for name in configs:
            cost[name] = [(data + sinks * (1 + F(r,100)*leaf)) / 800
                          for data,sinks,_ in (points[name,q] for q in DENS)]
        rows[r] = {"units_per_mac": cost,
                   "ratio_to_clocked": {k:[x/y for x,y in zip(v,cost["clocked"])] for k,v in cost.items()}}
    return {"slots": 100, "MACs": 800, "loads": rows,
            "raw_data_sink_ticks": {n:[points[n,q] for q in DENS] for n in configs}}


def run(exe):
    """Exact energy ratios to the clock-gated tile, regions of advantage and the tolerable recompute rate."""
    stream, m = dense_stream(), measure(exe)
    t, cd, cf, cg = clocked_poly(stream)
    pd, ps = prover_poly(stream, m)
    at = lambda q: F(q, 100)
    dbl = m["scan"] / 61
    out = {"model": {"load_per_sink_at_100_percent": t.leaf, "row_end": m["row_end"], "control_per_step": m["control"], "verifier_add_claim": m["add_y"],
                     "verifier_add_hash": m["add_u"], "verifier_scan": m["scan"], "verifier_arcs_per_operation": m["op_delay"]}, "loads": {}}
    for r in TREES:
        k = F(r, 100) * t.leaf
        base, tile = cd + cf + cg * 2 + (cf + cg) * k, pd + ps * (1 + k)
        e = {"unchecked datapath": [tile(at(q)) / base(at(q)) for q in DENS]}
        for n in SIZES:
            od, os_ = overhead(m, n, n, 4)
            full = tile + od + os_ * (1 + k)
            # Recompute on the verifier: per token 8 * bits additions, per row 38 doublings, 31 empty and one claim addition.
            redo = LIVE * (8 * F(1024, 255) * m["add_u"]) + ONE * ((38 * dbl + 32 * m["add_y"]) * F(8, n))
            e[f"{n} by {n} batch"] = {
                "ratio": [full(at(q)) / base(at(q)) for q in DENS],
                "cheaper_between": region(full - base),
                "recompute_share_at_tie": [(base(at(q)) - full(at(q))) / redo(at(q)) if full(at(q)) < base(at(q)) else None for q in DENS]}
        out["loads"][str(r)] = e
    out["raw_traces"] = traces(exe, t.leaf)
    out["densities_percent_zero"] = list(DENS)
    return out


def show(x):
    """Fractions as exact text, with a rounded reading next to it computed by integer division."""
    if isinstance(x, F):
        s = "-" if x < 0 else ""
        q = (abs(x.numerator) * 10 ** 6 * 2 + x.denominator) // (2 * x.denominator)
        return {"exact": f"{x.numerator}/{x.denominator}", "rounded": f"{s}{q // 10 ** 6}.{q % 10 ** 6:06d}"}
    if isinstance(x, dict):
        return {k: show(v) for k, v in x.items()}
    return [show(v) for v in x] if isinstance(x, (list, tuple)) else x


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="prooftile_") as d:
        print(json.dumps(show(run(compile_sim(d))), indent=1))
