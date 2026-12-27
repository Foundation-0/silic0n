"""Yosys SAT obligations on the mapped netlists. Each proof is paired with a satisfiable witness,
and each family has a sabotaged copy that the same query must refute.

  products   every lane multiplier of every eight-lane netlist equals a * b
  sums       the masked wrapping sum of nine terms, per netlist
  detectors  lane and tile zero flags
  step       one clock cycle of the clock-gated tile, gates folded into load enables
  capture    enables, operand latch and accumulator wiring of the two-phase tiles (structural)
  verifier   mapped W = 3, 5 and 31 digit logic: D + X = D' + (2^W - 1) c and 2D = D' + (2^W - 1) c
  dual rail  DATA phase of the pure dual-rail MAC, one-of-four rails decode to acc + a * b mod 2^16
"""
import json
import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flow import COMB, HERE, JOBS, load, need, yosys

V = {"AND": "{0} & {1}", "OR": "{0} | {1}", "XOR": "{0} ^ {1}", "NAND": "~({0} & {1})", "NOR": "~({0} | {1})",
     "XNOR": "~({0} ^ {1})", "NOT": "~{0}", "BUF": "{0}", "MUX": "{2} ? {1} : {0}", "NOR3": "~({0} | {1} | {2})",
     "NOR4": "~({0} | {1} | {2} | {3})"}
TILES = ("sync_tile_clockgated", "reference_nrz", "prover_nrz", "proof_tile")


def sat(text, goals):
    """goals: (name, module, assumptions, ok, hit). Returns (name, proved, witnessed)."""
    s = "read_verilog -sv m.sv\nhierarchy\nproc\nflatten -noscopeinfo\nopt_expr\nopt_clean\n"
    if goals[0][1] == "receipt":
        s += "opt -full\ntechmap\nopt -full\nabc -g AND\nopt -full\n"
    for _, mod, given, ok, hit in goals:
        s += f"sat -prove {ok} 1 {given} {mod}\n" + (f"sat -set {hit} 1 {given} {mod}\n" if hit else "")
    log, _ = yosys(s, {"m.sv": text})
    v = []
    for x in log.splitlines():
        if x.startswith("SAT proof finished"):
            need(("SUCCESS!" in x) != ("FAIL!" in x), "unknown Yosys proof result")
            v.append("FAIL!" in x)
        elif x.startswith("SAT solving finished"):
            need("model found" in x, "unknown Yosys witness result")
            v.append("no model found" not in x)
    need(len(v) == sum(1 + bool(g[4]) for g in goals), "missing SAT verdict")
    it = iter(v)
    return [(g[0], not next(it), next(it) if g[4] else None) for g in goals]


def tail(nl, *names):
    for n in names:
        for k, v in nl["names"].items():
            if k == n or k.endswith("." + n):
                return v
    raise KeyError(names)


def bus(name, bits):
    return {b: f"{name}[{i}]" for i, b in enumerate(bits)}


def cat(xs):
    return "{" + ", ".join(reversed(xs)) + "}"


def cone(nl, outs, cut):
    """Mapped gates between the cut and outs as Verilog, internal wires renamed by first use."""
    drv = {c[3][0]: c for c in nl["cells"] if c[0] in COMB}
    name, lines, state = dict(cut, **{"0": "1'b0", "1": "1'b1"}), [], {}
    todo = list(reversed(outs))
    while todo:
        b = todo[-1]
        if b in name:
            todo.pop()
            continue
        need(b in drv, f"cone leaves the cut at net {b}")
        miss = [x for x in drv[b][2] if x not in name]
        if miss:
            need(state.get(b, 0) < 2, "combinational loop")
            state[b] = state.get(b, 0) + 1
            todo += miss
            continue
        name[b] = f"k{len(lines)}"
        lines.append(f"  wire {name[b]} = {V[drv[b][0]].format(*[name[x] for x in drv[b][2]])};")
        todo.pop()
    return "\n".join(lines), [name[b] for b in outs]


def mul_mod(body, outs):
    return f"module mul(input [7:0] a, b, output ok, hit);\n{body}\n  wire [15:0] p = {cat(outs)};\n" \
           "  assign ok = p == a * b;\n  assign hit = ok & a == 8'd255 & b[3:0] == 4'd15;\nendmodule\n"


def tile_items(nl):
    """Distinct product, sum and detector obligations of one eight-lane netlist."""
    out = {}
    ar, br, v, acc = (tail(nl, k) for k in ("ar", "br", "v", "acc"))
    p = tail(nl, "u_dp.p", "p")
    drv = {c[3][0]: c for c in nl["cells"]}
    for k in range(8):
        r = slice(8 * k, 8 * k + 8)
        body, outs = cone(nl, p[16 * k:16 * k + 16], bus("a", ar[r]) | bus("b", br[r]))
        out.setdefault(("mul", mul_mod(body, outs)), []).append(k)
    s = [drv[b][2][0] for b in acc]
    body, outs = cone(nl, s, bus("p", p) | bus("acc", acc) | bus("v", v))
    term = " + ".join(f"(v[{k}] ? p[{16*k} +: 16] : 16'd0)" for k in range(8))
    out["sum", f"module sum(input [7:0] v, input [127:0] p, input [19:0] acc, output ok, hit);\n{body}\n"
        f"  wire [19:0] s = {cat(outs)};\n  wire [20:0] w = {{1'b0, acc}} + {term};\n  assign ok = s == w[19:0];\n"
        "  assign hit = ok & w[20] & v == 8'h5a;\nendmodule\n"] = [0]
    body, outs = cone(nl, tail(nl, "nz") + tail(nl, "tnz"), bus("a", nl["ports"]["a"][1]) | bus("b", nl["ports"]["b"][1]))
    lane = cat([f"(a[{8*k} +: 8] * b[{8*k} +: 8] != 16'd0)" for k in range(8)])
    out["zdet", f"module zdet(input [63:0] a, b, output ok, hit);\n{body}\n  wire [8:0] z = {cat(outs)};\n"
        f"  wire [7:0] w = {lane};\n  assign ok = z == {{|w, w}};\n  assign hit = ok & w == 8'd5;\nendmodule\n"] = [0]
    return out


def goals_of(kind, name):
    if kind == "mul":
        return [(f"{name}, b[7:4]={v}", "mul", f"-set b[7:4] {v}", "ok", "hit") for v in range(16)]
    return [(name, kind, "", "ok", "hit")]


def sync_step(nl):
    """Next state of every register of the clocked tile, for all states and operands."""
    seq = {c[3][0]: c for c in nl["cells"] if c[0] in ("DFF", "ICG")}
    clk = nl["ports"]["clk"][1][0]
    regs = {r: tail(nl, r) for r in ("ar", "br", "v", "acc")} | {"en": tail(nl, "en")[:1]}
    regs["en"] = [b for b in tail(nl, "u.en", "en") if b in seq]
    need(len(regs["en"]) == 1 and sum(map(len,regs.values())) == 157, "state coverage")
    need(all(seq[b][0]=="DFF" and seq[b][2][2]==nl["ports"]["rst_n"][1][0] for bits in regs.values() for b in bits), "clock polarity/reset")
    cut = {}
    for r, bits in regs.items():
        cut |= bus(r, bits)
    cut |= bus("a", nl["ports"]["a"][1]) | bus("b", nl["ports"]["b"][1])
    cut |= bus("s", [seq[b][2][0] for b in regs["acc"]])

    def gates(ck):
        g = []
        while ck != clk:
            g.append(seq[ck][2][1])
            ck = seq[ck][2][0]
        return g
    flat = [(r, i, seq[b]) for r, bits in regs.items() for i, b in enumerate(bits)]
    nets = list(dict.fromkeys(x for _, _, c in flat for x in [c[2][0]] + gates(c[2][1])))
    body, names = cone(nl, nets, cut)
    nm = dict(zip(nets, names))
    lines = []
    for r, bits in regs.items():
        nxt = [f"(({' & '.join(nm[e] for e in gates(c[2][1]))}) ? {nm[c[2][0]]} : {r}[{i}])" for q, i, c in flat if q == r]
        lines.append(f"  wire [{len(bits)-1}:0] {r}_n = {cat(nxt)};")
    lane = " & ".join(f"{r}_n[{8*k} +: 8] == (nz[{k}] ? {x}[{8*k} +: 8] : {r}[{8*k} +: 8])" for k in range(8) for r, x in (("ar", "a"), ("br", "b")))
    flags = cat([f"((|a[{8*k} +: 8]) & (|b[{8*k} +: 8]))" for k in range(8)])
    ports = ", ".join(f"input [{len(b)-1}:0] {r}" for r, b in regs.items())
    return f"module step({ports}, input [63:0] a, b, input [19:0] s, output ok, hit);\n{body}\n" + "\n".join(lines) + \
           f"\n  wire [7:0] nz = {flags};\n  wire live = |nz;\n  assign ok = {lane} & v_n == (live ? nz : v) & en_n == live & acc_n == (en ? s : acc);\n" \
           "  assign hit = ok & !live & en & acc_n != acc & a != 0 & b != 0;\nendmodule\n"


def two_phase_wiring(nl):
    """Operand latches, masks and accumulator pins of a two-phase tile, read from the netlist."""
    drv = {o: c for c in nl["cells"] for o in c[3]}
    nz, v, acc = tail(nl, "nz"), tail(nl, "v"), tail(nl, "acc")
    opens = {drv[b][2][1] for b in v}
    need(len(opens) == 1, "one opening net")
    x = opens.pop()
    need([drv[b][2][0] for b in v] == nz, "lane masks")
    for r, port in (("ar", "a"), ("br", "b")):
        for i, b in enumerate(tail(nl, r)):
            c = drv[b]
            need(c[0] == "DLAT" and c[2][0] == nl["ports"][port][1][i], "operand latch")
            e = drv[c[2][1]]
            need(e[0] == "AND" and set(e[2]) == {x, nz[i // 8]}, "lane enable")
    need(len({drv[b][2][1] for b in acc}) == 1, "one accumulator clock")
    return 128 + 8 + 20


def verifier_mod(nl, W, pre=""):
    """Digit update of the mapped verifier with all slices together. The new digit is the sum rail of a slice
    plus the carry rail that arrives from its lower neighbour. That is what the slice stores (hazard.py)."""
    n = nl["names"]
    q = [[n[f"{pre}s[{j}].u.q{d}"][0] for j in range(W)] for d in range(3)]
    port = lambda p: nl["ports"][p][1]
    cut = bus("q0", q[0]) | bus("q1", q[1]) | bus("q2", q[2]) | bus("x0", port("x0")) | bus("x1", port("x1")) | bus("dbl", port("dbl"))
    pin = lambda r: [n[f"{pre}s[{j}].u.{r}"][0] for j in range(W)]
    body, outs = cone(nl, pin("st") + pin("sf") + pin("cit") + pin("cif") + pin("ct"), cut)
    st, sf, ci, cf, ct = (cat(outs[i * W:i * W + W]) for i in range(5))
    r = f"[{W-1}:0]"
    val = lambda one, two: f"({{2'b0, {one}}} + {{1'b0, {two}, 1'b0}})"
    head = f"  wire {r} st = {st}, sf = {sf}, ci = {ci}, cf = {cf}, ct = {ct};\n" \
           f"  wire hot = (q0 ^ q1 ^ q2) == ~{W}'d0 & (q0 & q1) == 0 & (q0 & q2) == 0 & (q1 & q2) == 0;\n" \
           f"  wire rails = (st ^ sf) == ~{W}'d0 & (ci ^ cf) == ~{W}'d0;\n" \
           f"  wire [{W+1}:0] D = {val('q1', 'q2')}, N = {{2'b0, st}} + {{2'b0, ci}} + (ct[{W-1}] ? {W+2}'d{(1 << W) - 1} : {W+2}'d0);\n"
    inp = f"input {r} q0, q1, q2, x0, x1, input [0:0] dbl, output ok, hit"
    add = f"module vadd({inp});\n{body}\n{head}  wire legal = hot & !dbl & x0 == ~x1;\n" \
          f"  assign ok = !legal | (rails & N == D + {{2'b0, x1}});\n  assign hit = legal & ok & ct[{W-1}] & x1 != 0;\nendmodule\n"
    dbl = f"module vdbl({inp});\n{body}\n{head}  wire legal = hot & dbl & x0 == 0 & x1 == 0;\n" \
          f"  wire [{W+2}:0] E = {{D, 1'b0}}, F = {{1'b0, st}} + {{1'b0, ci}} + (q2[{W-1}] ? {W+3}'d{2 * ((1 << W) - 1)} : q1[{W-1}] ? {W+3}'d{(1 << W) - 1} : {W+3}'d0);\n" \
          f"  assign ok = !legal | (rails & F == E);\n  assign hit = legal & ok & q2[{W-1}];\nendmodule\n"
    return add + dbl, [(f"verifier W={W} add", "vadd", "", "ok", "hit"), (f"verifier W={W} double", "vdbl", "", "ok", "hit")]


def slices_identical(nl, W, pre="u_v."):
    """Every slice is the slice that hazard.py explores, wired into one ring, with a join tree over all slices."""
    drv = {c[3][0]: c for c in nl["cells"]}
    n, forms = nl["names"], set()
    for j in range(W):
        p = f"{pre}s[{j}].u."
        role = {bits[0]: k[len(p):] for k, bits in n.items() if k.startswith(p) and "." not in k[len(p):]}
        cs = [(c[0], c[1][len(p):], tuple(role[b] for b in c[2]), role[c[3][0]]) for c in nl["cells"] if c[1].startswith(p)]
        need(len(cs) == 54, "slice size")
        for k,port,idx in (("x0","x0",j),("x1","x1",j),("xd","dbl",0),("rst","vrst" if pre else "rst",0)):
            need(n[p+k] == [nl["ports"][port][1][idx]],"verifier input")
        if j==W-1:
            for i in range(3):
                need(n[p+f"y{i}"]==nl["ports"][f"r{i}"][1], "digit readout")
        forms.add(tuple(sorted(cs)))
        lo = f"{pre}s[{(j + W - 1) % W}].u."
        for a, b in (("cit", "ct"), ("cif", "cf"), ("zit", "zt"), ("zif", "y0")):
            need(n[p + a] == n[lo + b], "ring")
    need(len(forms) == 1, "slices differ")
    from hazard import slice_cells
    golden = slice_cells(load("verifier_di"))
    need(tuple(sorted((t,i,tuple(x),y) for t,i,x,y in golden)) in forms, "hazard model mismatch")
    leaves, todo, joins = [], [nl["ports"]["vack" if pre else "ack"][1][0]], 0
    while todo:
        c = drv[todo.pop()]
        if c[0] == "C2" and "u_tree" in c[1]:
            joins += 1
            todo += c[2]
        else:
            leaves.append(c[1])
    need(sorted(leaves) == sorted(f"{pre}s[{j}].u.u_dn" for j in range(W)) and joins == W - 1, "join tree")
    return W


def rail_polarity(nl):
    """Every gate must be monotone in departures from its spacer value.
    Thus starting at the spacer a C can only rise, and settles to AND.
    """
    from itertools import product
    from graphlib import TopologicalSorter
    drv = {y[0]:(t,x) for t,_,x,y in nl["cells"]}
    levels = {b:0 for d,bits in nl["ports"].values() if d=="input" for b in bits}
    levels.update({"0":0, "1":1})
    order = TopologicalSorter({b:[p for p in x if p in drv] for b,(_,x) in drv.items()})
    for b in order.static_order():
        t,x = drv[b]
        if t=="C2":
            need(all(levels[p]==0 for p in x), "C input high at spacer")
        def value(mask):
            v = [levels[p] ^ m for p,m in zip(x,mask)]
            if t in ("C2","AND","NAND"):
                return int(all(v)) ^ (t=="NAND")
            need(t in ("OR","NOR","NOT","BUF"), "unsupported rail gate")
            return int(any(v)) ^ (t in ("NOR","NOT"))
        idle = levels[b] = value([0]*len(x))
        for mask in product(*[(0,) if isinstance(p,str) else (0,1) for p in x]):
            if value(mask) != idle:
                for k,p in enumerate(x):
                    if not isinstance(p,str):
                        need(value(mask[:k]+(1,)+mask[k+1:])!=idle, "nonmonotone rail gate")
    need(all(levels[b]==0 for d,v in nl["ports"].values() if d=="output" for b in v), "output spacer")


def dual_rail():
    """Mapped dual-rail MAC. From an all-low spacer inputs only rise and all gates are monotone, so a Muller
    join settles in the DATA phase to the AND of its pins. Returns its size and the SAT jobs: operand gating,
    four carry-save rows, carry completion and done. Their composition is acc + a * b mod 2^16."""
    mapped = load("di_mac8")
    rail_polarity(mapped)
    joins = sum(c[0] == "C2" for c in mapped["cells"])
    need(all(c[0] in ("C2", "AND", "OR") for c in mapped["cells"]), "non-monotone rail")
    cs = [["AND" if t == "C2" else t, inst, ins, outs] for t, inst, ins, outs in mapped["cells"]]
    nl = {"cells": cs}
    n = mapped["names"]
    need(n["x[0]"] == n["gacc"], "initial sum")
    enc = lambda x, w: cat([f"({x}[{2 * (i // 4) + 1}:{2 * (i // 4)}] == 2'd{i % 4})" for i in range(2 * w)])
    real = lambda d: {b: x for b, x in d.items() if b not in ("0", "1", "x")}
    jobs = []

    def lemma(name, ports, wires, cut, outs, spec, hit):
        body, got = cone(nl, outs, real(cut))
        jobs.append((f"module m({ports}, output ok, hit);\n{wires}{body}\n  wire [{len(outs)-1}:0] o = {cat(got)};\n"
                     f"  assign ok = {spec};\n  assign hit = ok & {hit};\nendmodule\n", [("dual-rail MAC, " + name, "m", "", "ok", "hit")]))
    abc = "input [7:0] a, b, input [15:0] c"
    rails = f"  wire [15:0] ar = {enc('a', 8)}, br = {enc('b', 8)};\n  wire [31:0] cr = {enc('c', 16)};\n  wire go = a != 0 & b != 0;\n"
    lemma("operand gating", abc, rails, bus("ar", n["a"]) | bus("br", n["b"]) | bus("cr", n["acc"]),
          n["ga"] + n["gb"] + n["gacc"] + n["bypass"] + [n["go"][0], n["skip"][0]],
          "o == {!go, go, {32{!go}} & cr, {32{go}} & cr, {16{go}} & br, {16{go}} & ar}", "!go & c == 16'd77")
    for j in range(4):
        # carry into digit i of row j is dual rail for i in j..j+4 and absent in row 0
        live = [i for i in range(j, min(j + 5, 8))] if j else []
        nxt = [i for i in range(j + 1, min(j + 6, 8))]
        kr = {}
        for i in live:
            kr[n[f"c[{j}]"][2 * i]], kr[n[f"c[{j}]"][2 * i + 1]] = f"~k[{i}]", f"k[{i}]"
        cut = bus("ar", n["ga"]) | {b: f"br[{i}]" for i, b in enumerate(n["gb"][4 * j:4 * j + 4])} | bus("cr", n[f"x[{j}]"]) | kr
        w = f"  wire [15:0] ar = {enc('a', 8)};\n  wire [3:0] br = {enc('b', 2)};\n  wire [31:0] cr = {enc('c', 16)};\n"
        outs = n[f"x[{j+1}]"] + [n[f"c[{j+1}]"][2 * i + r] for i in nxt for r in (0, 1)]
        dig = cat([f"(o[{4*i+3}] | o[{4*i + (1 if h == 0 else 2)}])" for i in range(8) for h in (0, 1)])
        old = " + ".join(["16'd0"] + [f"{{15'd0, k[{i}]}} * 16'd{4**i}" for i in live])
        new = " + ".join([f"{{15'd0, o[{32 + 2*q + 1}]}} * 16'd{4**i}" for q, i in enumerate(nxt)])
        w += f"  wire [15:0] s = {dig};\n  wire [15:0] ab = a * b;\n"
        legal = " & ".join([f"o[31:0] == {enc('s', 16)}"] + [f"(o[{32+2*q}] ^ o[{33+2*q}])" for q in range(len(nxt))])
        lemma(f"row {j}", "input [7:0] a, input [1:0] b, input [15:0] c, input [7:0] k", w, cut, outs,
              f"{legal} & (s + {new}) == (c + {old} + (ab << {2*j}))".replace("(s + )", "s"), "b == 3 & a == 8'd255 & c == 16'hffff")
    kr = {}
    for i in range(4, 8):
        kr[n["c[4]"][2 * i]], kr[n["c[4]"][2 * i + 1]] = f"~k[{i}]", f"k[{i}]"
    lemma("carry completion", "input [15:0] c, input [7:0] k", f"  wire [31:0] cr = {enc('c', 16)};\n  wire [15:0] s = c + "
          + " + ".join(f"{{15'd0, k[{i}]}} * 16'd{4**i}" for i in range(4, 8)) + ";\n", bus("cr", n["x[4]"]) | kr, n["sum"],
          f"o == {enc('s', 16)}", "k[7:4] == 4'hf & c == 16'hffff")
    lemma("multiples", "input [7:0] a", f"  wire [15:0] ar = {enc('a', 8)};\n  wire [9:0] t = a * 2, u = a * 3;\n", bus("ar", n["ga"]),
          n["d2"] + n["d3"], f"o == {{{enc('u', 10)}, {enc('t', 10)}}}", "a == 8'd255")
    lemma("done", "input [15:0] c, input [7:0] a, input skip", f"  wire [9:0] t = a * 2, u = a * 3;\n  wire [31:0] cr = {enc('c', 16)};\n  wire [19:0] tr = {enc('t', 10)} & {{20{{!skip}}}}, ur = {enc('u', 10)} & {{20{{!skip}}}};\n",
          bus("cr", n["acc_next"]) | bus("tr", n["d2"]) | bus("ur", n["d3"]) | {n["skip"][0]: "skip"}, n["done"], "o == 1'b1", "skip")
    drv = {c[3][0]: c for c in cs}
    for i, b in enumerate(n["acc_next"]):
        need(drv[b][0] == "OR" and set(drv[b][2]) == {n["sum"][i], n["bypass"][i]}, "result merge")
    # With go low every product and row rail stays low, so only the bypass drives the result.
    low = {b: "1'b0" for k in ("ga", "gb", "gacc") for b in n[k]}
    body, outs = cone(nl, n["sum"] + n["d2"] + n["d3"], real(low))
    val = {"1'b0": 0}
    for name, x, op, y in re.findall(r"wire (k\d+) = (\S+) ([&|]) (\S+);", body):
        val[name] = val[x] & val[y] if op == "&" else val[x] | val[y]
    need(all(val[x] == 0 for x in outs), "bypass leaves the multiplier at the spacer")
    return {"muller_joins": joins, "sat_lemmas": len(jobs)}, jobs


def local_completion(mapped):
    """Check the old done subgraph by structural equality modulo De Morgan and OR reassociation.
    Preserve C boundaries. Intern identical expressions by equality, never by hash alone.
    """
    table = {}

    def canonical(nl, output):
        drv = {o:c for c in nl["cells"] for o in c[3]}
        known = {b:(p,i) for p,(dr,bits) in nl["ports"].items() if dr=="input" for i,b in enumerate(bits)}
        known.update({"0":"0","1":"1"})

        def neg(x):
            if isinstance(x, str):
                return str(1-int(x))
            return x[1] if x[0]=="!" else ("!",x)

        def visit(b):
            if b in known:
                return known[b]
            t,_,pins,_ = drv[b]
            args = [visit(x) for x in pins]
            if t=="C2":
                v = ("C",table.setdefault(frozenset(args),len(table)))
            elif t=="BUF":
                v = args[0]
            elif t=="NOT":
                v = neg(args[0])
            else:
                need(t in ("AND","NAND","OR","NOR"), "unexpected receipt gate")
                if "AND" in t:
                    args = [neg(x) for x in args]
                terms = frozenset(y for x in args for y in (x[1] if x[0]=="|" else [x]) if y!="0")
                v = "0" if not terms else next(iter(terms)) if len(terms)==1 else ("|",terms)
                if t in ("AND","NOR"):
                    v = neg(v)
            known[b] = v
            return v
        return visit(output)
    local = load("di_mac8")
    need(canonical(local, local["ports"]["done"][1][0]) == canonical(mapped,mapped["names"]["n98"][0]),
         "receiver ignores local completion")


def phase_step(nl):
    """Prove request parity, pulse and settled ack for a completed two-phase selection.
    The delay lines are identities at rest. Their timing is a separate obligation.
    """
    ref = nl["top"]=="reference_nrz"
    prefix = {"reference_nrz":"u.", "proof_tile":"u_p.", "prover_nrz":""}[nl["top"]]
    sub = lambda name: nl["names"][prefix+name]
    ctl = lambda name: sub("u_ctl."+name)[0]
    port = lambda name: nl["ports"][name][1][0]
    drv = {o:c for c in nl["cells"] for o in c[3]}
    pins = lambda y,t,x: need(drv[y][0]==t and drv[y][2]==x, f"{nl['top']} {t} at {y}")
    rst = port("rst_n")
    pins(ctl("r0"),"C2",[port("req_a"),port("req_b")])
    need(port("ack_a")==port("ack_b")==ctl("ack") and ctl("tnz")==sub("tnz")[0],"request wiring")
    for j,en in enumerate(("tz","tnz")):
        pins(ctl(f"t{j}"),"DLAT",[ctl(f"d{j}"),ctl(en),rst])
    cut = {ctl(k):k for k in ("t0","t1","tnz","r0")}
    body, names = cone(nl, [ctl(k) for k in ("d0","d1","tz")], cut)
    a,b,z = names
    pulse = ctl("t1d" if ref else "t1p")
    pulse_gate = drv[ctl("x")]
    need(pulse_gate[0]=="XOR" and pulse_gate[2]==[ctl("t1"),pulse], "pulse formation")
    def line(first,last,n):
        x = ctl(last)
        for _ in range(n):
            need(drv[x][0]=="BUF","delay cell")
            x = drv[x][2][0]
        need(x==ctl(first), f"delay line {first} to {last}")
    line("r0","r",10)
    line("t0","t0h",2)
    if ref:
        line("t1","t1d",72)
        line("t1d","t1h",64)
    else:
        line("t1","t1p",6)
        line("t1p","t1d",50)
        line("req_f","f0",14)
        line("f0","f1",6)
        line("f1","ack_f",20)
        need(port("req_f")==ctl("req_f") and port("ack_f")==ctl("ack_f"),"flush ports")
        for y,t,ins in (("nf1","NOT",["f1"]),("pf","AND",["f0","nf1"]),("pc","NOR",["f0","nf1"]),
                        ("live","NOR",["pc","idle"]),("idle","NOR",["w","live"]),("w","XOR",["t1p","t1d"]),
                        ("ck_acc","OR",["x","pf"]),("clr_n","AND",["rst_n","live"])):
            pins(ctl(y),t,list(map(ctl,ins)))
    for x,y in zip(sub("v"),sub("nz")):
        pins(x,"DLAT",[y,ctl("x"),rst])
    for q in sub("ar")+sub("br"):
        need(drv[q][2][2]==rst,"latch reset")
    for x,y in zip(sub("acc"),sub("s")):
        pins(x,"DFFN" if ref else "DFF",[y,ctl("x") if ref else ctl("ck_acc"),rst if ref else ctl("clr_n")])
    ack, outs = cone(nl,[ctl("ack")],{ctl("t0"):"u",ctl("t1"):"v"})
    ack = re.sub(r"\bk(\d+)\b",r"ack\1",ack)
    value = re.sub(r"\bk(\d+)\b",r"ack\1",outs[0])
    s = f"""module phase(input t0,t1,tnz,r0, output ok,hit);
{body}
wire u = {z} ? {a} : t0, v = tnz ? {b} : t1;
{ack}
wire change = r0 ^ t0 ^ t1;
assign ok = ({value} == r0) & ((u ^ t0) == (change & ~tnz)) & ((v ^ t1) == (change & tnz));
assign hit = ok & change & tnz;
endmodule
"""
    return s, [(nl["top"]+" selection","phase","","ok","hit")]


def upper_step(nl):
    """One accumulated increment under the settled ripple-counter contract."""
    prefix = "u_p." if nl["top"]=="proof_tile" else ""
    lookup = lambda k: nl["names"][prefix+k]
    low, high = lookup("acc"), lookup("q")
    need(lookup("y")==low+high,"row output order")
    drv = {o:c for c in nl["cells"] for o in c[3]}
    steps = []
    for i,q in enumerate(high):
        c = drv[q]
        need(c[0]=="DFFN" and c[2][1:]==[high[i-1] if i else low[19], lookup("clr_n")[0]], "ripple clock/reset")
        inv = drv[c[2][0]]
        need(inv[0]=="NOT" and inv[2]==[q],"ripple toggle")
        cond = f"(q[{i-1}] & ~qn[{i-1}])" if i else "(acc[19] & ~s[19])"
        steps.append(f"assign qn[{i}] = {cond} ? ~q[{i}] : q[{i}];")
    if prefix:
        port = lambda name: nl["ports"][name][1]
        for j,b in enumerate(port("yt")):
            c = drv[b]
            need(c[0]=="SAFF" and c[2]==[lookup("y")[j],port("go")[0]] and c[3]==[b,port("yf")[j]],"capture rails")
    s = """module upper(input [19:0] acc, input [10:0] q, input [18:0] increment, output ok,hit);
wire [19:0] s = acc + increment;
wire [10:0] qn;
""" + "\n".join(steps) + """
assign ok = {qn,s} == ({q,acc} + increment);
assign hit = ok & (&q) & (s<acc);
endmodule
"""
    return s, [(nl["top"]+" carry","upper","","ok","hit")]


def receipt_proof():
    """Prove every receipt group on the mapped receiver network, by depth induction."""
    nl = load("di_mac8_rx")
    local_completion(nl)
    rail_polarity(nl)
    drv = {o:c for c in nl["cells"] for o in c[3]}
    signed = {"cells": [["AND" if t=="C2" else t, inst, pins, outs] for t,inst,pins,outs in nl["cells"]]}
    root = drv[nl["ports"]["done"][1][0]]
    need(root[0]=="C2" and root[2][0]==nl["names"]["n98"][0], "local completion input")

    def leaves(b, gate):
        c = drv.get(b)
        if c and c[0] == gate and (gate=="OR" or re.fullmatch("c[0-9]+",c[1]) and int(c[1][1:])>=3372):
            return [x for pin in c[2] for x in leaves(pin,gate)]
        return [b]

    taps = set()
    def group(out):
        rails = []
        for b in leaves(out,"OR"):
            aliases = set()
            for pin in leaves(b,"C2"):
                if pin in drv and drv[pin][0]=="BUF":
                    taps.add(pin)
                    aliases.add(drv[pin][2][0])
                else:
                    aliases.add(pin)
            need(len(aliases)==1, "receipt combines different rails")
            rails.append(aliases.pop())
        return rails

    required = leaves(root[2][1],"C2")
    last = drv[required.pop()]
    need(last[0]=="OR", "conditional receipts")
    active, skip = last[2]
    always = [group(y) for y in required]
    enabled = [group(y) for y in leaves(active,"C2")]
    need(taps == {b for b,c in drv.items() if c[0]=="BUF"}, "unaccounted receipt")
    go, = [b for g in always if skip in g for b in g if b!=skip]
    depth = {}
    def level(b):
        if b not in depth:
            depth[b] = 1+max(map(level,drv[b][2])) if b in drv else 0
        return depth[b]

    # Each group is driven by an independent selector. Cutting a proven code
    # this way enlarges the set of possible inputs, even across correlated groups.
    primary = [v[i:i+4] for d,v in nl["ports"].values() if d=="input" for i in range(0,len(v),4)]
    def proof(cuts, targets, active):
        cut = {go:"1'b1",skip:"1'b0"} if active else {}
        sel = 0
        # A partial cut may destroy a relation to a sibling used elsewhere.
        # Expand partial groups, preserving shared minterms.
        groups = list(reversed(cuts[len(primary):]))
        while True:
            boundary = set(sum(groups,[])) | set(cut)
            seen, todo = set(), sum(targets,[])
            while todo:
                b = todo.pop()
                if b in seen:
                    continue
                seen.add(b)
                if b in drv and b not in boundary:
                    todo.extend(drv[b][2])
            keep = [g for g in groups if set(g) <= seen or set(g).isdisjoint(seen)]
            if keep == groups:
                break
            groups = keep
        for g in groups + primary:
            if set(cut).isdisjoint(g):
                for i,b in enumerate(g):
                    op = ">=" if i==len(g)-1 else "=="
                    cut[b] = f"(choice[{sel} +: 2] {op} 2'd{i})"
                sel += 2
        text, vals = cone(signed, sum(targets,[]), cut)
        goals = []
        for g in targets:
            need(1<len(g)<=4,"receipt width")
            v = cat(vals[:len(g)])
            vals = vals[len(g):]
            goals.append("(" + " | ".join(f"({v} == {len(g)}'d{1<<j})" for j in range(len(g))) + ")")
        return text, goals, sel

    bodies, checks, width = [], [], 0
    earlier = list(primary)
    ordered = sorted(enabled, key=lambda g:max(map(level,g)))
    for j,targets in enumerate([always]+[[g] for g in ordered]):
        body, goals, w = proof(earlier, targets, j>0)
        rename = lambda s: re.sub(r"\bk(\d+)\b", f"p{j}k"+r"\1", s)
        bodies.append(rename(body))
        checks.extend(map(rename,goals))
        width=max(width,w)
        if j:
            earlier.extend(targets)
    text = f"module receipts(input [{width-1}:0] choice, output ok,hit);\n" + "\n".join(bodies)
    text += "\nassign ok = " + " &\n".join(checks) + ";\nassign hit = ok & (&choice);\nendmodule\n"
    return text, [(f"{len(checks)} receiver groups", "receipts","","ok","hit")]


def receiver_miter():
    """Compare all 32 result rails on legal DATA. receipt_proof checks completion."""
    s = "module receipt(input [7:0] a,b, input [15:0] acc, output ok,hit);\n"
    for x, w in (("a",8), ("b",8), ("acc",16)):
        enc = cat([f"({x}[{2*(i//4)} +: 2] == 2'd{i%4})" for i in range(2*w)])
        s += f"wire [{2*w-1}:0] {x}r = {enc};\n"
    for label,name in (("local_","di_mac8"),("rx_","di_mac8_rx")):
        nl = load(name)
        port = lambda p: nl["ports"][p][1]
        cs = [["AND" if t=="C2" else t,inst,pins,outs] for t,inst,pins,outs in nl["cells"]]
        inputs = bus("ar",port("a")) | bus("br",port("b")) | bus("accr",port("acc"))
        body, outputs = cone({"cells":cs},port("acc_next"),inputs)
        text = body + f"\nwire [31:0] {label}result = {cat(outputs)};\n"
        s += re.sub(r"\bk(\d+)\b", label+r"k\1", text)
    s += """assign ok = local_result == rx_result;
assign hit = ok && a==255 && b==255 && acc==65535;
endmodule
"""
    return s, [("receiver MAC versus local MAC", "receipt","","ok","hit")]


def mutate(text):
    """One gate of the proven cone changed: the first AND becomes OR."""
    lines = text.split("\n")
    i = max(i for i, x in enumerate(lines) if re.fullmatch(r"  wire k\d+ = \S+ & \S+;", x))
    lines[i] = lines[i].replace(" & ", " | ")
    return "\n".join(lines)


def run():
    nls = {n: load(n) for n in TILES + ("verifier_w3", "verifier_w5", "verifier_di")}
    items, users = {}, {}
    for n in TILES:
        for (kind, text), lanes in tile_items(nls[n]).items():
            items[kind, text] = None
            users.setdefault((kind, text), []).append((n, len(lanes)))
    jobs, bad = [phase_step(nls[n]) for n in TILES[1:]] + [upper_step(nls[n]) for n in TILES[2:]], []
    for kind, text in items:
        who = users[kind, text]
        gs = goals_of(kind, kind + " of " + ", ".join(f"{n} x{c}" if kind == "mul" else n for n, c in who))
        jobs += [(text, gs[i::4]) for i in range(4)] if kind == "mul" else [(text, gs)]
        bad.append((mutate(text), gs[-1:]))
    jobs.append((sync_step(nls["sync_tile_clockgated"]), [("clock-gated tile step", "step", "", "ok", "hit")]))
    for n, W in (("verifier_w3", 3), ("verifier_w5", 5), ("verifier_di", 31)):
        slices_identical(nls[n], W, "")
        text, gs = verifier_mod(nls[n], W)
        jobs += [(text, [g]) for g in gs]
        bad.append((mutate(text), gs[1:]))
    embedded, gs = verifier_mod(nls["proof_tile"],31,"u_v.")
    need(embedded == verifier_mod(nls["verifier_di"],31)[0], "embedded verifier differs")
    size, dr = dual_rail()
    jobs += dr + [receiver_miter(), receipt_proof()]
    bad += [(mutate(t), g) for t, g in dr if " row " in g[0][0]]
    with ThreadPoolExecutor(JOBS) as pool:
        rows = [r for part in pool.map(lambda j: sat(*j), jobs) for r in part]
        neg = [r for part in pool.map(lambda j: sat(*j), bad) for r in part]
    for name, proved, seen in rows:
        need(proved, "refuted: " + name)
        need(seen is not False, "vacuous: " + name)
    for name, proved, _ in neg:
        need(not proved, "mutant not refuted: " + name)
    return {"obligations": [g[0] for g in rows], "proved": len(rows), "witnessed": sum(r[2] is True for r in rows), "mutants_refuted": len(neg),
            "distinct_cones": {k: sum(1 for q in items if q[0] == k) for k in ("mul", "sum", "zdet")},
            "storage_pins_checked": {n: two_phase_wiring(nls[n]) for n in TILES[1:]},
            "identical_slices": slices_identical(nls["proof_tile"], 31), "dual_rail_mac": size}


if __name__ == "__main__":
    print(json.dumps(run(), indent=1))
