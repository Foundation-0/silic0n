#!/usr/bin/env python3
"""Synthesize AsyncCore-DI with Yosys and prove it with Yosys SAT.

Every proof runs on the post-synthesis gate netlist, never on the RTL.  For each
clockless core a checker module is generated from that netlist with one free state bit
per gate and per input rail, so a single SAT query covers every reachable (and some
unreachable) intermediate state under arbitrary gate delays.  See THEOREMS.md.

Usage: python3 -I -B yosys_verify_asynccore.py            (stdout is deterministic)
Yosys lookup: $ASYNCCORE_YOSYS, PATH, $HOME/.local/bin.   Exit code 0 iff all checks pass.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
RTL = ["di_cca.sv", "di_mac8.sv", "sync_mac8_baseline.sv"]
NETDIR = os.path.join(HERE, "netlists")
LIB = "AND,OR,XOR,NAND,NOR,XNOR,MUX"
JOBS = max(1, min(12, (os.cpu_count() or 2) - 2))
TOPS = ["di_cca8", "di_cca16", "di_cca32", "di_cca64", "di_mac8", "di_mac8_stage",
        "sync_mac8", "sync_mac8_zskip"]
FAILURES = []


def find_yosys():
    cands = [os.environ.get("ASYNCCORE_YOSYS"), shutil.which("yosys"),
             os.path.expanduser("~/.local/bin/yosys"), shutil.which("yowasp-yosys"),
             os.path.abspath(os.path.join(HERE, "../work/venv/bin/yowasp-yosys"))]
    for c in cands:
        if c and os.access(c, os.X_OK):
            return c
    sys.exit("yosys not found: set ASYNCCORE_YOSYS (pip package yowasp-yosys 0.72 works)")


YOSYS = find_yosys()


def yosys(script, files):
    """Run one Yosys process in a private directory; return (log, output files)."""
    with tempfile.TemporaryDirectory(prefix="asynccore_") as d:
        for name, text in files.items():
            with open(os.path.join(d, name), "w") as f:
                f.write(text)
        with open(os.path.join(d, "run.ys"), "w") as f:
            f.write(script)
        r = subprocess.run([YOSYS, "-Q", "-T", "-s", "run.ys"], cwd=d, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if r.returncode != 0:
            raise RuntimeError("yosys failed:\n" + r.stdout[-3000:])
        out = {}
        for name in os.listdir(d):
            if name.endswith(".json"):
                with open(os.path.join(d, name)) as f:
                    out[name] = json.load(f)
        return r.stdout, out


def check(label, ok, detail=""):
    print("  [%s] %s%s" % ("PASS" if ok else "FAIL", label, (": " + detail) if detail else ""))
    if not ok:
        FAILURES.append(label)
    return ok


# ---------------------------------------------------------------- synthesis

def read_rtl():
    src = {}
    for name in RTL:
        with open(os.path.join(HERE, name)) as f:
            src[name] = f.read()
    return src


# Named digit and carry buses: (pattern, rails per group, condition under which the group
# carries DATA; None = always, else the control net that must be high).
CODE_GROUPS = [(r"s|acc_next", 4, None), (r"cout|nza|nzb|uz[ab]\.(lo|hi)", 2, None),
               (r"ga|gb|gacc|d2|d3|row\[\d\]\.pp|x\[\d\]", 4, "go"), (r"um\.k", 3, "go"),
               (r"c\[\d\]|rc", 2, "go"), (r"u\.c", 2, None), (r"bypass", 4, "skip"),
               (r"go|skip", 1, None)]


def code_group(net):
    return next(((w, cond) for pat, w, cond in CODE_GROUPS if re.fullmatch(pat, net)), None)


def synth(top, src):
    """The one gate flow used for every design, clockless and synchronous alike."""
    ys = "read_verilog -sv %s\nhierarchy -top %s\nproc\nflatten -noscopeinfo\nopt\ntechmap\nopt\n" \
         "abc -g %s\nopt_clean\nsetattr -mod -unset keep_hierarchy A:di_boundary\n" \
         "flatten -noscopeinfo\nopt_clean\nltp -noff %s\nwrite_json n.json\n" % (" ".join(RTL), top, LIB, top)
    log, out = yosys(ys, src)
    depth = int(re.findall(r"Longest topological path in %s \(length=(\d+)\)" % top, log)[-1])
    mods = {}
    for mname, m in sorted(out["n.json"]["modules"].items()):
        cells = {}
        for k, (_, c) in enumerate(sorted(m["cells"].items())):
            cells["g%d" % k] = {"type": c["type"],
                                "connections": {p: b for p, b in sorted(c["connections"].items())}}
        mods[mname] = {
            "ports": {p: {"direction": v["direction"], "bits": v["bits"]}
                      for p, v in m["ports"].items()},
            "cells": cells,
            "nets": {n: v["bits"] for n, v in sorted(m["netnames"].items())
                     if n in ("ar", "br", "acc", "en") or (mname == top and (code_group(n) or
                         re.fullmatch(r".*\.add(\.u)?\.r|fin\[\d\]\.u\.r|uz[ab]\.u[01]\.[pq]|um\.(hi|lo)[01]", n)))}}
    return {"top": top, "depth": depth, "modules": mods}


def receipt_groups(m):
    """Additional named codes needed for the receiver completion network."""
    mac = "acc" in m["ports"]
    for name, bits in m["nets"].items():
        if re.fullmatch(r".*\.add(\.u)?\.r|fin\[\d\]\.u\.r", name):
            yield bits, "go" if mac else None
        if re.fullmatch(r"uz[ab]\.u[01]\.[pq]", name):
            yield bits, None
    if mac:
        for half in ("um.hi", "um.lo"):
            for b in zip(m["nets"][half+"0"], m["nets"][half+"1"]):
                yield list(b), "go"


def protect(nl):
    """Complete every fork into a potentially inactive C input at the receiving pin.

    The two readers of a di_pin are the local C input (no separate wire)
    and its return channel. All other routes can have independent delays.
    """
    from collections import defaultdict
    from graphlib import TopologicalSorter
    from copy import deepcopy
    nl = deepcopy(nl)
    m = nl["modules"][nl["top"]]
    cells, ports = m["cells"], m["ports"]
    consumers = defaultdict(list)
    for name, c in cells.items():
        for p, (b,) in c["connections"].items():
            if p not in ("q", "Y") and isinstance(b, int):
                consumers[b].append((name, p))
    fresh = max(b for x in list(m["nets"].values()) + [v["bits"] for v in ports.values()]
                for b in x if isinstance(b, int))
    fresh = max(fresh, max(consumers))
    def emit(ty, *args):
        nonlocal fresh
        fresh += 1
        pins = ("a", "b", "q") if ty == "c2" else ("A", "Y") if ty == "$_BUF_" else ("A", "B", "Y")
        cells["g%d" % len(cells)] = dict(type=ty, connections=dict(zip(pins, [[b] for b in (*args, fresh)])))
        return fresh
    def tree(terms, ty="c2"):
        while len(terms) > 1:
            terms = [emit(ty, a, b) for a,b in zip(terms[::2],terms[1::2])] + (terms[-1:] if len(terms)%2 else [])
        return terms[0]

    taps = {}
    for b, readers in sorted(consumers.items()):
        if len(readers) > 1:
            for key, p in readers:
                if cells[key]["type"] == "c2":
                    pin = emit("$_BUF_", b)
                    cells[key]["connections"][p] = [pin]
                    taps.setdefault(b, []).append(pin)
    groups = [(v["bits"][j:j+4], None) for p,v in ports.items() if v["direction"]=="input"
              for j in range(0,len(v["bits"]),4)]
    if "go" in m["nets"]:
        groups.append(([m["nets"][k][0] for k in ("go","skip")],None))
    for name, bits in m["nets"].items():
        hit = code_group(name)
        if hit and hit[0] > 1:
            groups += [(bits[j:j+hit[0]],hit[1]) for j in range(0,len(bits),hit[0])]
    groups.extend(receipt_groups(m))
    required, active = [], []
    for bits, cond in groups:
        if not any(b in taps for b in bits):
            continue
        if cond not in (None, "go"):
            raise ValueError("unexpected conditional receipt")
        responses = [tree(taps.pop(b,[b])) for b in bits if b != "0"]
        (active if cond else required).append(tree(responses, "$_OR_"))
    if taps:
        raise ValueError("uncovered fork pins " + str(list(taps)))
    if active:
        required.append(emit("$_OR_", tree(active), m["nets"]["skip"][0]))
    ports["done"]["bits"] = [emit("c2", ports["done"]["bits"][0], tree(required))]
    deps = {}
    for c in cells.values():
        d = c["connections"]
        y = d.get("Y", d.get("q"))[0]
        deps[y] = [v[0] for p,v in d.items() if p not in ("Y","q")]
    depth = {}
    for y in TopologicalSorter(deps).static_order():
        depth[y] = max((depth[b]+1 for b in deps.get(y,[])),default=0)
    nl["depth"] = max(depth.values())
    nl["pin_receipts"] = True
    return nl


def write_structural(nl):
    """Emit the protected RTL with each local pin and consuming C in one primitive."""
    top = nl["top"]
    m = nl["modules"][top]
    cells = list(m["cells"].values())
    pin = {c["connections"]["Y"][0]: c["connections"]["A"][0] for c in cells if c["type"]=="$_BUF_"}
    def net(b):
        return "n%d" % b if isinstance(b,int) else "1'b"+b
    decl, body = [], []
    for p,v in m["ports"].items():
        bits = v["bits"]
        decl.append("%s wire [%d:0] %s" % (v["direction"],len(bits)-1,p))
        bus = "{"+",".join(map(net,reversed(bits)))+"}"
        body.append("assign %s = %s;" % ((bus,p) if v["direction"]=="input" else (p,bus)))
    wires = set()
    for i,c in enumerate(cells):
        k = c["type"]
        d = {p:b[0] for p,b in c["connections"].items()}
        wires.update(b for b in d.values() if isinstance(b,int))
        if k=="$_BUF_":
            continue
        if k=="c2":
            a,b,q = (d[p] for p in ("a","b","q"))
            if (a in pin or b in pin) and i < next(idx for idx,cell in enumerate(cells) if cell["type"]=="$_BUF_"):
                body.append("di_rx #(%d, %d) r%d (%s, %s, %s, %s, %s);" % (
                    int(a in pin),int(b in pin),i,net(pin.get(a,a)),net(pin.get(b,b)),net(q),
                    net(a) if a in pin else "",net(b) if b in pin else ""))
            else:
                body.append("c2 c%d (%s, %s, %s);" % (i,net(a),net(b),net(q)))
        else:
            args = [net(d[p]) for p in ("A","B") if p in d]
            body.append("assign %s = %s;" % (net(d["Y"]),VEXPR[k] % tuple(args)))
    text = "module %s_rx(\n  %s);\n" % (top,",\n  ".join(decl))
    text += "".join("wire %s;\n" % net(b) for b in sorted(wires))
    text += "\n".join(body)+"\nendmodule\n"
    log,_ = yosys("read_verilog -sv di_cca.sv rx.sv\nhierarchy -check -top %s_rx\nproc\ncheck -assert %s_rx\n" %
                  (top,top), {"di_cca.sv":read_rtl()["di_cca.sv"],"rx.sv":text})
    with open(os.path.join(NETDIR,top+"_rx.sv"),"w") as f:
        f.write(text)


def save_netlist(path, nl):
    with open(path, "w") as f:
        json.dump(nl, f, separators=(",", ":"), sort_keys=True)
        f.write("\n")


def census(nl):
    """Cell counts with C-elements kept, and flat library-gate counts with them expanded."""
    top = nl["modules"][nl["top"]]
    cells, flat = {}, {}
    for c in top["cells"].values():
        cells[c["type"]] = cells.get(c["type"], 0) + 1
        sub = nl["modules"].get(c["type"])
        for t in ([x["type"] for x in sub["cells"].values()] if sub else [c["type"]]):
            flat[t] = flat.get(t, 0) + 1
    return cells, flat


# ---------------------------------------------------------------- netlist model

GATE = {"$_AND_": lambda a, b: a & b, "$_OR_": lambda a, b: a | b, "$_XOR_": lambda a, b: a ^ b,
        "$_NAND_": lambda a, b: 1 - (a & b), "$_NOR_": lambda a, b: 1 - (a | b),
        "$_XNOR_": lambda a, b: 1 - (a ^ b), "$_NOT_": lambda a: 1 - a, "$_BUF_": lambda a: a,
        "$_MUX_": lambda a, b, s: b if s else a}
VEXPR = {"$_AND_": "%s & %s", "$_OR_": "%s | %s", "$_XOR_": "%s ^ %s", "$_NAND_": "~(%s & %s)",
         "$_NOR_": "~(%s | %s)", "$_XNOR_": "~(%s ^ %s)", "$_NOT_": "~%s", "$_BUF_": "%s"}


class Core:
    """Flat view of a clockless core: input rails 0..nx-1, gates 0..n-1."""

    def __init__(self, nl, inputs):
        m = nl["modules"][nl["top"]]
        self.inputs = inputs
        self.extra = list(receipt_groups(m)) if nl.get("pin_receipts") else []
        self.protected = nl.get("pin_receipts",False)
        self.src = {}
        self.nx = 0
        for p in inputs:
            for b in m["ports"][p]["bits"]:
                self.src[b] = ("x", self.nx)
                self.nx += 1
        self.gates = []
        for name in sorted(m["cells"], key=lambda s: int(s[1:])):
            c = m["cells"][name]
            con = c["connections"]
            pins = [con[p][0] for p in ("A", "B", "S", "a", "b") if p in con]
            out = con["q"][0] if "q" in con else con["Y"][0]
            if out in self.src or any(isinstance(b,str) and b not in ("0","1") for b in pins):
                raise ValueError("multiple driver or unknown value")
            self.src[out] = ("s", len(self.gates))
            self.gates.append([c["type"], pins])
        self.first_pin = next((i for i,g in enumerate(self.gates) if g[0]=="$_BUF_"),len(self.gates))
        self.ports = {p: v["bits"] for p, v in m["ports"].items()}
        self.nets = m["nets"]

    def ref(self, bit, x="x", s="s"):
        if isinstance(bit, str):
            if bit not in ("0","1"):
                raise ValueError("unknown constant")
            return "1'b" + bit
        kind, i = self.src[bit]
        return "%s[%d]" % (x if kind == "x" else s, i)

    def null_values(self):
        """Settled value of every gate when all inputs are NULL and C-elements hold 0."""
        val = {}

        def get(bit):
            if isinstance(bit, str):
                return 1 if bit == "1" else 0
            kind, i = self.src[bit]
            if kind == "x" or self.gates[i][0] == "c2":
                return 0
            if i not in val:
                val[i] = GATE[self.gates[i][0]](*[get(p) for p in self.gates[i][1]])
            return val[i]

        sys.setrecursionlimit(100000)
        return [0 if g[0] == "c2" else get_gate(i, g, val, get) for i, g in enumerate(self.gates)], get


def get_gate(i, g, val, get):
    if i not in val:
        val[i] = GATE[g[0]](*[get(p) for p in g[1]])
    return val[i]


def settled(core, x, s):
    """DATA fixpoint reached from NULL: each C-element has seen both inputs rise (AND)."""
    out = []
    for i, (t, pins) in enumerate(core.gates):
        r = [core.ref(p, x, s) for p in pins]
        if t == "c2":
            e = "%s & %s" % tuple(r)
        elif t == "$_MUX_":
            e = "%s ? %s : %s" % (r[2], r[1], r[0])
        else:
            e = VEXPR[t] % tuple(r)
        out.append("assign %s[%d] = %s;" % (s, i, e))
    return out


def deviation(core, x, s, maj=None):
    """Next value of every gate in deviation-from-NULL coordinates.

    Returns (expressions, problems).  A gate that is not monotone in these coordinates can
    glitch under some delay assignment, and is reported as a problem.
    With maj=None C-elements are expressed as AND, else as majority with state vector maj.
    """
    nulls, get = core.null_values()
    out, problems = [], []
    for i, (t, pins) in enumerate(core.gates):
        r = [core.ref(p, x, s) for p in pins]
        r = ["1'b0" if isinstance(p, str) else e for p, e in zip(pins, r)]
        nv = [get(p) for p in pins]
        if t == "c2":
            if any(nv):
                problems.append("C-element input high at NULL")
            e = "%s & %s" % tuple(r)
            if maj:
                e = "(%s) | (%s[%d] & (%s | %s))" % (e, maj, i, r[0], r[1])
            out.append(e)
            continue
        k = len(pins)
        table = []
        for v in range(1 << k):
            args = [((v >> j) & 1) ^ nv[j] for j in range(k)]
            table.append(GATE[t](*args) ^ nulls[i])
        if any(table[v] > table[v | (1 << j)] for v in range(1 << k) for j in range(k)):
            problems.append("non-monotone gate " + t)
        terms = [" & ".join(r[j] for j in range(k) if v >> j & 1) for v in range(1 << k)
                 if table[v] and not any(table[v & ~(1 << j)] for j in range(k) if v >> j & 1)]
        out.append(" | ".join("(%s)" % q if q else "1'b1" for q in terms) or "1'b0")
    return out, problems


# ---------------------------------------------------------------- checker generation

ENC = """module enc #(parameter D=4)(input [2*D-1:0] v, output [4*D-1:0] r);
genvar i; generate for (i=0;i<4*D;i=i+1) begin : g assign r[i] = v[2*(i/4)+:2] == (i%4); end
endgenerate endmodule
"""


def operand_decl(core):
    """Binary operands -> 1-of-4 rails X (concatenated in core.inputs order)."""
    ds = [len(core.ports[p]) // 4 for p in core.inputs]
    ports = ", ".join("input [%d:0] %s" % (2 * d - 1, p.upper()) for d, p in zip(ds, core.inputs))
    body, off = [], 0
    for d, p in zip(ds, core.inputs):
        body.append("enc #(.D(%d)) e_%s(.v(%s), .r(X[%d:%d]));" % (d, p, p.upper(), off + 4 * d - 1, off))
        off += 4 * d
    return ports, ["wire [%d:0] X;" % (core.nx - 1)] + body


def out_rails(core, x, s, names):
    bits = [b for n in names for b in core.ports[n]]
    return "{" + ", ".join(core.ref(b, x, s) for b in reversed(bits)) + "}", len(bits)


def func_checker(core, name, kind):
    """Settled outputs equal the 1-of-4 / dual-rail encoding of the word-level reference."""
    ports, body = operand_decl(core)
    n = len(core.gates)
    body += ["wire [%d:0] s;" % (n - 1)] + settled(core, "X", "s")
    done = core.ref(core.ports["done"][0], "X", "s")
    if kind == "add":
        w = len(core.ports["a"]) // 2
        got, _ = out_rails(core, "X", "s", ["s", "cout"])
        body += ["wire [%d:0] ref_sum = A + B;" % w, "wire [%d:0] er;" % (2 * w - 1),
                 "enc #(.D(%d)) eo(.v(ref_sum[%d:0]), .r(er));" % (w // 2, w - 1),
                 "assign ok = (%s == {ref_sum[%d], ~ref_sum[%d], er}) & %s;" % (got, w, w, done)]
    else:
        got, _ = out_rails(core, "X", "s", ["acc_next"])
        body += ["wire [15:0] ref_acc = ACC + A * B;", "wire [31:0] er;",
                 "enc #(.D(8)) eo(.v(ref_acc), .r(er));", "assign ok = (%s == er) & %s;" % (got, done)]
    return "module %s(%s, output ok);\n%s\nendmodule\n" % (name, ports, "\n".join(body))


SLICE = 48


def bus(bits, prefix):
    return "~|{1'b0, %s}" % ", ".join("%s%d" % (prefix, k) for k in bits)


def phase_checkers(core):
    """Proof obligations of the 4-phase cycle; returns (verilog, goals, structural problems).

    Step goals are local: the hypothesis of a slice mentions only the slice's gates and the
    gates driving them, and rails X and settled values f are free apart from f = F(f) there.
    Both weaken the hypothesis, so the proved step is at least as strong as the global one.
    """
    ports, enc = operand_decl(core)
    n, nx = len(core.gates), core.nx
    nulls, get = core.null_values()
    done_bit = core.ports["done"][0]
    F, problems = deviation(core, "x", "s")
    Fp, _ = deviation(core, "xp", "sp")
    N, _ = deviation(core, "x", "s", "s")
    Np, _ = deviation(core, "xp", "sp", "sp")
    Ff, _ = deviation(core, "X", "f")
    if get(done_bit):
        problems.append("done high at NULL")

    def high(k, x, s):
        return " | ".join("(%s)" % core.ref(p, x, s) for p in core.gates[k][1])

    def reset_inv(k, F_k, x, s):
        """RESET invariant of gate k: C-elements fall last, other gates track their inputs."""
        e = "(%s[%d] & ~f[%d])" % (s, k, k)
        if core.gates[k][0] == "c2":
            return e + " | (f[%d] & ~%s[%d] & (%s))" % (k, s, k, high(k, x, s))
        return e + " | (~%s[%d] & (%s))" % (s, k, F_k)

    text, goals = [], []
    for phase in ("set", "reset"):
        for q, lo in enumerate(range(0, n, SLICE)):
            own = list(range(lo, min(n, lo + SLICE)))
            hyp = set(own)
            for _ in range(1 if phase == "set" else 2):      # reset needs drivers of drivers
                hyp |= {core.src[p][1] for k in hyp for p in core.gates[k][1]
                        if not isinstance(p, str) and core.src[p][0] == "s"}
            hyp = sorted(hyp)
            nm = "%s_step_%d" % (phase, q)
            L = ["module %s(input [%d:0] X, m, m2, input [%d:0] s, f, fire, output step, base, vac);"
                 % (nm, nx - 1, n - 1), "wire [%d:0] x = X & m;" % (nx - 1),
                 "wire [%d:0] xp = X & %s;" % (nx - 1, "(m | m2)" if phase == "set" else "m & m2"),
                 "wire [%d:0] sp;" % (n - 1)]
            for k in hyp:
                L.append("wire N%d = %s; assign sp[%d] = fire[%d] ? N%d : s[%d];" % (k, N[k], k, k, k, k))
                if phase == "set":
                    L.append("wire h%d = s[%d] & ~(%s);" % (k, k, F[k]))
                else:
                    L.append("wire h%d = %s | (f[%d] ^ (%s));" % (k, reset_inv(k, F[k], "x", "s"), k, Ff[k]))
            for k in own:
                withdrawn = "((s[%d] ^ N%d) & ~fire[%d] & ~(sp[%d] ^ (%s)))" % (k, k, k, k, Np[k])
                if phase == "set":
                    wrong, nxt = "(s[%d] & ~N%d)" % (k, k), "(sp[%d] & ~(%s))" % (k, Fp[k])
                    b0 = "1'b0"                              # all-zero state: s <= F(s) trivially
                else:
                    wrong, nxt = "(N%d & ~s[%d])" % (k, k), reset_inv(k, Fp[k], "xp", "sp")
                    b0 = "(f[%d] ~^ (%s)) & (%s)" % (k, Ff[k], reset_inv(k, Ff[k], "X", "f"))
                L.append("wire g%d = %s | %s | %s; wire b%d = %s;" % (k, withdrawn, wrong, nxt, k, b0))
            L += ["wire hyp = %s;" % bus(hyp, "h"), "assign step = ~hyp | (%s);" % bus(own, "g"), "assign vac = ~hyp;",
                  "assign base = %s;" % bus(own, "b"), "endmodule"]
            text.append("\n".join(L))
            goals += [("%s.step %d" % (phase, q), nm, "step", ""), ("vacuous %s %d" % (phase, q), nm, "vac", "")]
            if phase == "reset":
                goals.append(("reset.base %d" % q, nm, "base", ""))
    head = "module %%s(%s, input [%d:0] m, input [%d:0] s, output bound, indic);" % (ports, nx - 1, n - 1)
    common = enc + ["wire [%d:0] x = X & m;" % (nx - 1), "wire [%d:0] f;" % (n - 1)] + \
        ["assign f[%d] = %s;" % (k, e) for k, e in enumerate(Ff)]
    done = core.ref(done_bit)
    text.append("\n".join([head % "set_phase"] + common +
                          ["wire h%d = s[%d] & ~(%s);" % (k, k, F[k]) for k in range(n)] +
                          ["wire inv = %s;" % bus(range(n), "h"), "assign bound = ~inv | ~|(s & ~f);",
                           "assign indic = ~(inv & (%s)) | ((s == f) & (x == X));" % done, "endmodule"]))
    text.append("\n".join([head % "reset_phase"] + common +
                          ["wire h%d = %s;" % (k, reset_inv(k, F[k], "x", "s")) for k in range(n)] +
                          ["wire inv = %s;" % bus(range(n), "h"), "assign bound = ~inv | ~|(s & ~f);",
                           "assign indic = ~(inv & ~(%s)) | (~|s & ~|x);" % done, "endmodule"]))
    goals.append(("set.bound", "set_phase", "bound", ""))
    if "acc" not in core.ports:                 # direct global query, tractable for the adders
        goals += [("set.indication", "set_phase", "indic", ""), ("reset.indication", "reset_phase", "indic", "")]
    t2, g2, p2 = acknowledgement(core)
    text, goals, problems = text + t2, goals + g2, problems + p2
    return text, goals, sorted(set(problems))


def acknowledgement(core):
    """Local lemmas that imply indication; returns (module texts, goals, problems).

    codeword: every named digit/carry group is a valid 1-of-n codeword in every DATA state.
    acknowledge: every signal high in a DATA state is essential to some high reader, and that
    reader also cannot reset before the signal does.  All settled values are free variables
    tied together only by the gate equations and code groups in scope (weaker hypotheses).
    """
    nulls, _ = core.null_values()
    F, _ = deviation(core, "X", "f")
    n, problems = len(core.gates), []
    sig = lambda b: core.src.get(b) if not isinstance(b, str) else None
    groups, seen = [], set()

    def add(bits, cond):
        g = tuple(q for q in (sig(b) for b in bits) if q)
        if g and g not in seen and all(q[0] == "x" or not nulls[q[1]] for q in g):
            seen.add(g)
            groups.append((g, cond))
    for d in range(core.nx // 4):
        groups.append((tuple(("x", 4 * d + v) for v in range(4)), None))
        seen.add(groups[-1][0])
    ctl = {k: sig(core.nets[k][0]) for k in ("go", "skip") if k in core.nets}
    if ctl:
        add([core.nets["go"][0], core.nets["skip"][0]], None)
    for name, bits in core.nets.items():
        hit = code_group(name)
        if hit and name not in ctl:
            for i in range(0, len(bits), hit[0]):
                add(bits[i:i + hit[0]], hit[1])
    for bits, cond in core.extra:
        add(bits,cond)
    owner = {}
    for gi, (g, _) in enumerate(groups):
        for q in g:
            owner.setdefault(q, gi)
    name = lambda q: "%s[%d]" % ("X" if q[0] == "x" else "f", q[1])
    pins = lambda k: [q for q in (sig(b) for b in core.gates[k][1]) if q]
    readers = {}
    for k in range(n):
        for q in pins(k):
            readers.setdefault(q, set()).add(k)

    def scope(roots, expand):
        """Gates to unfold and groups to assume, walking back from roots to group boundaries.

        A group touched only in part is unfolded further, because its other rails are not in
        view and the assumption alone would lose the relation to them.
        """
        force = set(expand)
        while True:
            gates, touched, todo = set(), set(), list(roots)
            while todo:
                q = todo.pop()
                if q in owner:
                    touched.add(q)
                    if q not in force:
                        continue
                if q[0] == "s" and q[1] not in gates:
                    gates.add(q[1])
                    todo += pins(q[1])
            used = {owner[q] for q in touched if q not in force}
            more = {q for q in touched - force if q[0] == "s" and q not in ctl.values()
                    and not set(groups[owner[q]][0]) <= touched}
            if not more:
                break
            force |= more
        for gi in list(used):
            if groups[gi][1]:
                used.add(owner[ctl[groups[gi][1]]])
        return gates, used

    def valid(gi):
        g, cond = groups[gi]
        v = [name(q) for q in g]
        one = "(%s)" % " | ".join("(%s)" % " & ".join(w if a == b else "~" + w for b, w in enumerate(v))
                                  for a in range(len(v)))
        return one if not cond else "(%s ? %s : ~(%s))" % (name(ctl[cond]), one, " | ".join(v))

    texts, goals, uses = [], [], {}

    def module(nm, gates, used, body, goal):
        hyp = ["(%s ~^ (%s))" % ("f[%d]" % k, F[k]) for k in sorted(gates)] + \
              [valid(g) for g in sorted(used)]
        texts.append("module %s(input [%d:0] X, input [%d:0] f, output ok, vac);\n%s\nwire hyp = &{%s};\n"
                     "assign vac = ~hyp;\nassign ok = ~hyp | (%s);\nendmodule\n"
                     % (nm, core.nx - 1, n - 1, "\n".join(body), ",\n ".join(hyp) or "1'b1", goal))
    for gi, (g, cond) in enumerate(groups):
        if all(q[0] == "x" for q in g):
            continue                                   # operand digits: the encoder's codeword
        gates, used = scope(g, set(g))
        uses[gi] = used
        if gi in used:
            problems.append("cyclic codeword lemma")
        nm = "code_%d" % gi
        module(nm, gates, used, [], valid(gi))
        goals += [("indication.codeword %d" % gi, nm, "ok", ""), ("vacuous code %d" % gi, nm, "vac", "")]
    order, state = [], {}

    def visit(gi):
        if state.get(gi) == 1:
            problems.append("cyclic codeword lemma")
        elif gi not in state:
            state[gi] = 1
            for h in uses.get(gi, ()):
                visit(h)
            state[gi] = 2
    for gi in uses:
        visit(gi)
    done = sig(core.ports["done"][0])
    signals = [q for q in [("x", i) for i in range(core.nx)] + [("s", k) for k in range(n)] if q != done]
    for part in range(0, len(signals), 24):
        gates, used, body, goal = set(), set(), [], []
        for q in signals[part:part + 24]:
            terms, roots = [], [q]
            for r in sorted(readers.get(q, ())):
                t, ps = core.gates[r][0], [sig(b) for b in core.gates[r][1]]
                alone = F[r].replace(name(q), "1'b1")
                roots += [("s", r)] + pins(r)
                if t == "c2":
                    keep = "1'b1"
                else:                                  # value with only q high: must stay high
                    keep = re.sub(r"\b[Xf]\[\d+\]", "1'b0", alone)
                terms.append("(f[%d] & ~(%s) & (%s))" % (r, F[r].replace(name(q), "1'b0"), keep))
            if core.protected:
                direct = [term for term,r in zip(terms, sorted(readers.get(q, ())))
                          if not (q[0]=="s" and core.gates[q[1]][0]=="$_BUF_" and core.gates[r][0]=="c2"
                                  and r < core.first_pin)]
                if not direct:
                    raise ValueError("missing receipt")
                goal.append("(~%s | (%s))" % (name(q), " & ".join(direct)))
            g2, u2 = scope(roots, {("s", r) for r in readers.get(q, ())})
            gates |= g2
            used |= u2 | ({owner[q]} if q in owner else set())
            goal.append("(~%s | %s)" % (name(q), " | ".join(terms) or "1'b0"))
        for gi in list(used):
            if groups[gi][1]:
                used.add(owner[ctl[groups[gi][1]]])
        nm = "ack_%d" % part
        module(nm, gates, used, body, "&{%s}" % ",\n ".join(goal))
        goals += [("indication.acknowledge %d" % part, nm, "ok", ""), ("vacuous ack %d" % part, nm, "vac", "")]
    return texts, goals, problems


def sync_checker(nl, name):
    """Next-state function of the synchronous netlist, cut at its flip-flops."""
    m = nl["modules"][nl["top"]]
    reg = {b: "%s[%d]" % (r.upper(), i) for r in ("ar", "br", "acc") for i, b in enumerate(m["nets"][r])}
    if "en" in m["nets"]:
        reg[m["nets"]["en"][0]]="EN"
    body, dval = ["wire [15:0] nxt;"], {}
    nets = {}

    def net(b):
        if isinstance(b, str):
            return "1'b" + (b if b in "01" else "0")
        if b in reg:
            return reg[b]
        nets.setdefault(b, "w%d" % b)
        return nets[b]

    for p in ("a","b"):
        for i,b in enumerate(m["ports"][p]["bits"]):
            nets[b] = "%s[%d]" % (p.upper(),i)
    for c in m["cells"].values():
        con = {k: v[0] for k, v in c["connections"].items()}
        if c["type"].startswith("$_DFF"):
            if con["C"] != m["ports"]["clk"]["bits"][0] or con["R"] != m["ports"]["rst_n"]["bits"][0] or c["type"] not in ("$_DFF_PN0_", "$_DFFE_PN0P_"):
                raise ValueError("unexpected clock or reset")
            q = con["Q"]
            dval[q] = ("(%s ? %s : %s)" % (net(con["E"]),net(con["D"]),reg[q])
                       if "E" in con else net(con["D"]))
            continue
        r = [net(con[p]) for p in ("A", "B", "S") if p in con]
        e = "%s ? %s : %s" % (r[2], r[1], r[0]) if c["type"] == "$_MUX_" else VEXPR[c["type"]] % tuple(r)
        body.append("assign %s = %s;" % (net(con["Y"]), e))
    decl = ["wire %s;" % w for w in sorted(set(nets.values())) if w.startswith("w")]
    body += ["assign nxt[%d] = %s;" % (i, dval[b]) for i, b in enumerate(m["nets"]["acc"])]
    enabled = "en" in m["nets"]
    checks = ["nxt == (EN ? ref_acc : ACC)" if enabled else "nxt == ref_acc"]
    for key in ("ar","br"):
        for i,b in enumerate(m["nets"][key]):
            pin = "%s[%d]" % (key[0].upper(),i)
            exp = "(nz ? %s : %s)" % (pin,reg[b]) if enabled else pin
            checks.append("%s == %s" % (dval[b],exp))
    if enabled:
        checks.append("%s == nz" % dval[m["nets"]["en"][0]])
    body += ["wire nz = (|A) & (|B);","wire [15:0] ref_acc = ACC + AR * BR;",
             "assign ok = (" + ") & (".join(checks) + ");"]
    return "module %s(input [7:0] A,B,AR,BR, input EN, input [15:0] ACC, output ok);\n%s\nendmodule\n" % (name,"\n".join(decl+body))


# ---------------------------------------------------------------- SAT driver

def sat_run(vlog, goals):
    """goals: list of (key, module, output, 'sat' extra args).  Returns {key: proved?}."""
    ys = ["read_verilog -sv chk.v", "hierarchy -check", "proc", "flatten -noscopeinfo", "opt_clean",
          "check -assert"]   # an undriven or looping checker net would weaken a proof
    for k, (_, mod, out, extra) in enumerate(goals):
        ys += ["log @@%d" % k, "sat %s -prove %s 1 %s" % (extra, out, mod)]
    log, _ = yosys("\n".join(ys) + "\n", {"chk.v": ENC + vlog})
    res = {}
    parts = re.split(r"^@@(\d+)\s*$", log, flags=re.M)
    for i in range(1, len(parts), 2):
        text = parts[i + 1]
        ok = "SAT proof finished - no model found: SUCCESS!" in text
        bad = "SAT proof finished - model found: FAIL!" in text
        if ok == bad:
            raise RuntimeError("inconclusive SAT run:\n" + text[-1500:])
        res[goals[int(parts[i])][0]] = ok
    if len(res) != len(goals):
        raise RuntimeError("missing SAT results")
    return res


def core_jobs(core, cases=None, steps=True):
    """All proof obligations of one clockless core as (verilog, goals) jobs.

    cases: multiplicand values for the MAC function proof (default all 256; every case keeps
    b and acc symbolic).  Mutants are only ever refuted, so for them a few cases suffice.
    """
    text, goals, problems = phase_checkers(core)
    mods = {re.match(r"module (\w+)", t).group(1): t for t in text}
    vf = func_checker(core, "fn", "mac" if "acc" in core.ports else "add")
    if "acc" in core.ports:
        vals = list(cases or range(256))
        size = 8 if cases is None else len(vals)
        fjobs = [(vf, [("function a=%d" % k, "fn", "ok", "-set A %d" % k) for k in vals[i::len(vals) // size]])
                 for i in range(len(vals) // size)]
    else:
        fjobs = [(vf, [("function", "fn", "ok", "")])]
    if not steps:                                # cheap refutation subset for mutants
        goals = [g for g in goals if ".step" not in g[0] and ".base" not in g[0] and "vacuous" not in g[0]]
    jobs = fjobs
    local = [g for g in goals if " " in g[0]]
    for i in range(0, len(local), 32):
        part = local[i:i + 32]
        jobs.append(("\n".join(mods[k] for k in sorted({g[1] for g in part})), part))
    jobs += [(mods[g[1]], [g]) for g in goals if " " not in g[0]]
    return jobs, problems


def core_of(nl):
    is_mac = "acc" in nl["modules"][nl["top"]]["ports"]
    return Core(nl, ["a", "b", "acc"] if is_mac else ["a", "b"])


def summarize(res, problems):
    """Names of refuted obligations (function cases are merged)."""
    bad = sorted({k.split(" ")[0] for k, ok in res.items() if not ok and not k.startswith("vacuous")})
    return (["structure"] if problems else []) + bad


# ---------------------------------------------------------------- mutants

CCA, MAC = "di_cca.sv", "di_mac8.sv"
ADDER_U0 = "        c2 u0 (.a(r[v]), .b(ci[0]), .q(h0[v]));"
MUTANTS = [
    # name, top, description, [(file, old, new)...]
    ("cca_missing_c_element", "di_cca8", "one sum rail of digit 1 uses AND instead of a C-element",
     [(CCA, "parameter YMAX = 3)", "parameter YMAX = 3, parameter MUT = 0)"),
      (CCA, ADDER_U0, "        if (MUT && v == 2) begin assign h0[v] = r[v] & ci[0]; end else begin "
                      "c2 u0 (.a(r[v]), .b(ci[0]), .q(h0[v])); end"),
      (CCA, "#(.CIN(i != 0)) add", "#(.CIN(i != 0), .MUT(i == 1)) add")]),
    ("cca_done_omits_msb", "di_cca8", "completion tree does not watch the most significant digit",
     [(CCA, "val (.d(s[4*i +: 4])", "val (.d(s[4*(i == D-1 ? i-1 : i) +: 4])")]),
    ("cca_done_restructured", "di_cca8", "validity boundary removed, so logic optimization bypasses the output rails",
     [(CCA, "(* keep_hierarchy, di_boundary *)", "")]),
    ("cca_null_gate_removed", "di_cca8", "completion joins with AND, so done falls at the first NULL digit",
     [(CCA, "      c2 u (.a(t[2*k]), .b(t[2*k+1]), .q(t[k]));", "      assign t[k] = t[2*k] & t[2*k+1];")]),
    ("cca_done_first_wins", "di_cca8", "completion root is OR, so done rises before all digits are valid",
     [(CCA, "      c2 u (.a(t[2*k]), .b(t[2*k+1]), .q(t[k]));",
       "      if (k == 1) begin assign t[k] = t[2*k] | t[2*k+1]; end else begin "
       "c2 u (.a(t[2*k]), .b(t[2*k+1]), .q(t[k])); end")]),
    ("cca_speculative_carry", "di_cca8", "propagating digit asserts carry-one without waiting for carry-in",
     [(CCA, "{gen | h1[3], kill | h0[3]}", "{gen | r[3], kill | h0[3]}")]),
    ("cca_wrong_generate", "di_cca8", "x+y==6 kills the carry instead of generating it (valid code, wrong sum)",
     [(CCA, "t[0] | t[1] | t[2];", "t[0] | t[1] | t[2] | t[6];"), (CCA, "t[4] | t[5] | t[6];", "t[4] | t[5];")]),
    ("cca_lost_kill", "di_cca8", "x+y==2 never resolves the carry (deadlock)",
     [(CCA, "t[0] | t[1] | t[2];", "t[0] | t[1];")]),
    ("mac_done_omits_msb", "di_mac8", "output completion skips the most significant digit",
     [(MAC, "di_cd4 #(.D(8))  ucd_out  (.d(acc_next)", "di_cd4 #(.D(7))  ucd_out  (.d(acc_next[27:0])")]),
    ("mac_multiples_unacknowledged", "di_mac8", "2a and 3a digits are not covered by completion",
     [(MAC, ".b(mult_done | skip), .q(done)", ".b(out_done), .q(done)")]),
    ("mac_missing_c_element", "di_mac8", "one accumulator gating rail uses AND instead of a C-element",
     [(MAC, "di_gate #(parameter W = 16)", "di_gate #(parameter W = 16, parameter MUT = 0)"),
      (MAC, "      c2 u (.a(d[i]), .b(g), .q(q[i]));",
       "      if (MUT && i == 5) begin assign q[i] = d[i] & g; end else begin c2 u (.a(d[i]), .b(g), .q(q[i])); end"),
      (MAC, "di_gate #(.W(32)) ugc", "di_gate #(.W(32), .MUT(1)) ugc")]),
    ("mac_early_nonzero", "di_mac8", "nonzero flag rises on the first nonzero digit without indication",
     [(MAC, "assign r = {m[1] | m[2] | m[3], m[0]};", "assign r = {p[1] | q[1], m[0]};")]),
    ("mac_triple_carry_wrong", "di_mac8", "3a chain sends carry 2 instead of 1 for digit 2 with carry-in 0",
     [(MAC, "x[4] | x[5] | x[6] | x[7];", "x[4] | x[5] | x[7];"), (MAC, "x[8] | a[4*i+3];", "x[8] | x[6] | a[4*i+3];")]),
    ("mac_saved_carry_dropped", "di_mac8", "row 3 ignores the saved carry entering digit 5",
     [(MAC, ".CIN(j != 0), .COUT(i != 7), .YMAX(i == j", ".CIN(j != 0 && !(j == 3 && i == 5)), .COUT(i != 7), .YMAX(i == j")]),
    ("mac_zero_detect_hole", "di_mac8", "operand digit value 2 is not recognized as nonzero (deadlock)",
     [(MAC, ".q({|d[7:5],   d[4]})", ".q({d[7] | d[5], d[4]})")]),
    ("cca_stuck_valid", "di_cca8", "carry-one stuck high",
     [(CCA, "assign cout = c[2*D +: 2];", "assign cout = {1'b1, c[2*D]};")]),
    ("cca_swap_rails", "di_cca8", "output carry polarity reversed",
     [(CCA, "assign cout = c[2*D +: 2];", "assign cout = {c[2*D], c[2*D+1]};")]),
    ("mac_wrong_product", "di_mac8", "partial product uses the wrong low bit",
     [(MAC, "wire [19:0] d1 = {4'b0000, a};", "wire [19:0] d1 = {4'b0000, a[15:2],a[0],a[1]};")]),
    ("stage_ring_no_bubble", "di_mac8_stage", "ring register 2 ignores occupancy of register 3 (simulation only)",
     [(MAC, "c2s utook (.a(v3), .b(acc_ack)", "c2s utook (.a(acc_ack), .b(acc_ack)")]),
    ("stage_consumer_ignored", "di_mac8_stage", "ring register 2 ignores the consumer handshake (simulation only)",
     [(MAC, "c2s utook (.a(v3), .b(acc_ack)", "c2s utook (.a(v3), .b(v3)")]),
]


def mutate_rtl(src, edits):
    out = dict(src)
    for fname, old, new in edits:
        if out[fname].count(old) != 1:
            raise RuntimeError("mutation anchor not unique: " + old)
        out[fname] = out[fname].replace(old, new)
    return out


def sweep_variants(nl):
    """Every single-cell fault of the adder netlist: each C-element to AND, OR; each OR/NOR/... flipped."""
    flip = {"$_AND_": "$_OR_", "$_OR_": "$_AND_", "$_NAND_": "$_NOR_", "$_NOR_": "$_NAND_", "$_NOT_": "$_BUF_"}
    base = Core(nl, ["a", "b"])
    out = []
    for i, (t, _) in enumerate(base.gates):
        for new in (["$_AND_", "$_OR_"] if t == "c2" else [flip[t]]):
            out.append((i, t, new))
    return out


# ---------------------------------------------------------------- main

def main():
    pool = ThreadPoolExecutor(JOBS)
    try:
        return run(pool)
    finally:
        pool.shutdown(cancel_futures=True)


def run(pool):
    src = read_rtl()
    os.makedirs(os.path.join(NETDIR, "mutants"), exist_ok=True)
    ver = subprocess.run([YOSYS, "-V"], text=True, stdout=subprocess.PIPE).stdout.split("(")[0].strip()
    print("AsyncCore-DI formal verification (%s)" % ver)
    print("gate library: abc -g %s (plus inverter); C-elements are cells mapped to the same library" % LIB)

    fut = {t: pool.submit(synth, t, src) for t in TOPS}
    mfut = {m[0]: pool.submit(synth, m[1], mutate_rtl(src, m[3])) for m in MUTANTS}
    base = {t: f.result() for t, f in fut.items()}
    nets = {t: protect(n) if t.startswith("di_cca") or t=="di_mac8" else n for t,n in base.items()}
    for t,n in nets.items():
        if n.get("pin_receipts"):
            save_netlist(os.path.join(NETDIR, t + "_local.json"),base[t])
            write_structural(n)
        if t=="di_mac8_stage":
            n["depth"] = None  # cyclic, no topological depth
    mnets = {t: f.result() for t, f in mfut.items()}
    for t, nl in nets.items():
        save_netlist(os.path.join(NETDIR, t + ".json"), nl)
    for t, nl in mnets.items():
        save_netlist(os.path.join(NETDIR, "mutants", t + ".json"), nl)

    print("\n[1] synthesis census (cells with C-elements kept | gates with C-elements expanded)")
    for t, nl in nets.items():
        print("  %s: cells=%d depth=%s" % (t,len(nl["modules"][t]["cells"]),nl["depth"]))
        cells, flat = census(nl)
        nc = sum(v for k, v in cells.items() if k.startswith("c2"))
        ff = sum(v for k, v in cells.items() if "DFF" in k)
        print("  %-16s C-elements %4d  simple gates %4d  flip-flops %2d | flat gates %5d  %s" % (
            t, nc, sum(cells.values()) - nc - ff, ff, sum(flat.values()) - ff,
            " ".join("%s=%d" % (k.strip("$_"), v) for k, v in sorted(flat.items()))))
        if t.startswith("di_"):
            check("%s has no flip-flop, latch or clock port" % t, ff == 0 and not any(
                "LATCH" in k for k in flat) and "clk" not in nl["modules"][t]["ports"])

    print("\n[2] C-element cells: synthesized gates equal the majority next-state function")
    v = []
    for cname, ref in (("c2", "(a & b) | (q & (a | b))"), ("c2r", "r & ((a & b) | (q & (a | b)))"),
                       ("c2s", "~r | ((a & b) | (q & (a | b)))")):
        m = nets["di_mac8_stage"]["modules"][cname]
        name = {m["ports"][p]["bits"][0]: n for p, n in (("a", "a"), ("b", "b"), ("q", "q"), ("rst_n", "r"))
                if p in m["ports"]}
        lines, qn = [], m["ports"]["q"]["bits"][0]
        for c in m["cells"].values():
            con = c["connections"]
            y = con["Y"][0]
            rr = [name.get(con[p][0], "w%s" % con[p][0]) for p in ("A", "B", "S") if p in con]
            lhs = "nq" if y == qn else "w%d" % y
            ex = "%s ? %s : %s" % (rr[2], rr[1], rr[0]) if c["type"] == "$_MUX_" else VEXPR[c["type"]] % tuple(rr)
            lines.append("wire %s = %s;" % (lhs, ex))
        lines.sort(key=lambda s: s.startswith("wire nq"))
        decl = "".join("wire %s; " % ln.split()[1] for ln in lines)
        body = "\n".join(ln.replace("wire ", "assign ", 1) for ln in lines)
        v.append("module k_%s(input a,b,q,r, output ok);\n%s\n%s\nassign ok = nq == (%s);\nendmodule\n"
                 % (cname, decl, body, ref))
    res = sat_run("".join(v), [(c, "k_" + c, "ok", "") for c in ("c2", "c2r", "c2s")])
    for t,n in nets.items():
        for typ in ("c2","c2r","c2s"):
            if typ in n["modules"] and n["modules"][typ] != nets["di_mac8_stage"]["modules"][typ]:
                raise ValueError("different C realization in " + t)
    for c in ("c2", "c2r", "c2s"):
        check("cell %s" % c, res[c], "SAT, next state for all inputs and states")

    print("\n[3] clockless cores: SAT proofs on the gate netlist, all operands, all gate interleavings")
    proved = 0
    witnesses = 0
    designs = ["di_cca8", "di_cca16", "di_mac8"]
    pend = {}
    for t in designs:
        core = core_of(nets[t])
        jobs, problems = core_jobs(core)
        pend[t] = (core, problems, [pool.submit(sat_run, vlog, goals) for vlog, goals in jobs])
    spend = {}
    for t in ("sync_mac8", "sync_mac8_zskip"):
        vs = sync_checker(nets[t], "sy")
        spend[t] = [pool.submit(sat_run, vs, [("function a=%d" % k, "sy", "ok", "-set AR %d" % k)
                                              for k in range(lo, lo + 16)]) for lo in range(0, 256, 16)]
    for t in designs:
        core, problems, fs = pend[t]
        res = {}
        for f in fs:
            res.update(f.result())
        vac = {k: ok for k, ok in res.items() if k.startswith("vacuous")}
        res = {k: ok for k, ok in res.items() if k not in vac}
        proved += sum(res.values())
        print("  %s: %d gates, %d input rails" % (t, len(core.gates), core.nx))
        check("structure", not problems, "; ".join(problems) or "every gate monotone from NULL, lemma order acyclic")
        fn = [k for k in res if k.startswith("function")]
        dom = {"di_cca8": "2^16 operand pairs", "di_cca16": "2^32 operand pairs",
               "di_mac8": "2^16 operand pairs x 2^16 accumulators, wrap-around included"}[t]
        check("function", len(fn)==(256 if t=="di_mac8" else 1) and all(res[k] for k in fn), "settled outputs == word-level reference on %s (%d SAT proof%s)"
              % (dom, len(fn), "s" * (len(fn) > 1)))
        for g, info in (("set.step", "SET invariant inductive, no hazard: excited gates persist, only rise"),
                        ("set.bound", "no gate ever leaves the settled codeword"),
                        ("reset.base", "settled DATA state satisfies the RESET invariant"),
                        ("reset.step", "RESET invariant inductive, no hazard: excited gates persist, only fall"),
                        ("indication.codeword", "every internal digit and carry is a valid 1-of-n codeword"),
                        ("indication.acknowledge", "each routed transition acknowledged up to done"),
                        ("set.indication", "direct: done=1 implies all inputs arrived, every gate settled"),
                        ("reset.indication", "direct: done=0 implies all inputs and every gate NULL")):
            part = [ok for k, ok in res.items() if k.split(" ")[0] == g]
            if part or "acc" not in core.ports:
                check(g, bool(part) and all(part), "%s (%d SAT proof%s)" % (info, len(part), "s" * (len(part) > 1)))
        witnesses += len(vac)
        check("non-vacuity", not any(vac.values()), "all %d local hypotheses are satisfiable" % len(vac))
    print("\n[4] synchronous baselines: next accumulator state == acc + a*b")
    for t, fs in spend.items():
        res = {}
        for f in fs:
            res.update(f.result())
        proved += sum(res.values())
        check(t, all(res.values()) and len(res) == 256, "256 SAT proofs covering 2^16 pairs x 2^16 accumulators")

    print("\n[5] broken hardware mutants (RTL edits, same synthesis flow): refuted obligations")
    pend = []
    for name, top, desc, _ in MUTANTS:
        if top == "di_mac8_stage":
            continue
        jobs, problems = core_jobs(core_of(mnets[name]), cases=(1, 2, 3, 8, 27, 182, 255),
                                   steps="acc" not in core_of(mnets[name]).ports)
        pend.append((name, desc, problems, [pool.submit(sat_run, vv, g) for vv, g in jobs]))
    killed = 0
    for name, desc, problems, fs in pend:
        res = {}
        for f in fs:
            res.update(f.result())
        bad = summarize(res, [])
        killed += bool(bad)
        check("refuted %s" % name, bool(bad), "%s -> %s" % (desc, ", ".join(bad)))
    print("  named mutants refuted by SAT: %d / %d" % (killed, len(pend)))
    named = (killed, len(pend))

    print("\n[6] systematic sweep: specified substitutions in the local di_cca8 netlist")
    variants = sweep_variants(base["di_cca8"])

    def run_variant(var):
        i, old, new = var
        core = Core(base["di_cca8"], ["a", "b"])
        core.gates[i][0] = new
        res = {}
        jobs, problems = core_jobs(core, steps=False)
        jobs = [j for j in jobs if "indication." not in j[1][0][0]]      # global queries only
        res.update(sat_run("\n".join(dict.fromkeys(j[0] for j in jobs)), [g for j in jobs for g in j[1]]))
        if all(res.values()) and not problems:                            # then the full obligation set
            for j in core_jobs(core)[0]:
                res.update(sat_run(*j))
        return i, old, new, summarize(res, problems)
    rows = sorted(pool.map(run_variant, variants))
    kinds = {}
    for i, old, new, bad in rows:
        k = kinds.setdefault((old.strip("$_"), new.strip("$_")), [0, 0])
        k[0] += bool(bad)
        k[1] += 1
    for (old, new), (k, n) in sorted(kinds.items()):
        print("  %-5s -> %-5s refuted %3d / %3d" % (old, new, k, n))
    total = sum(bool(r[3]) for r in rows)
    check("every single-cell fault refuted", total == len(rows), "%d / %d" % (total, len(rows)))
    for i, old, new, bad in rows:
        if not bad:
            print("    survivor: gate %d %s -> %s" % (i, old, new))

    print("satisfiable hypothesis witnesses: %d" % witnesses)
    print("\nsummary: %d design proofs, named mutants %d/%d, sweep %d/%d, failures %d"
          % (proved + 3, named[0], named[1], total, len(rows), len(FAILURES)))
    print("VERDICT: %s" % ("ALL CHECKS PASS" if not FAILURES else "FAILED: " + "; ".join(FAILURES)))
    return 1 if FAILURES else 0


if __name__ == "__main__":
    sys.exit(main())
