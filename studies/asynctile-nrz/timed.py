"""Time-unrolled Yosys SAT model of the mapped datapath under unit gate arcs."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tile_common import load, topo, yosys

VEXPR = {"AND": "{0} & {1}", "OR": "{0} | {1}", "XOR": "{0} ^ {1}", "NAND": "~({0} & {1})", "NOR": "~({0} | {1})",
         "XNOR": "~({0} ^ {1})", "NOT": "~{0}", "BUF": "{0}", "MUX": "({2} ? {1} : {0})"}
EN_T, OP_T = 2, 3      # instants at which the lane masks and the operand latches switch, enable pulse started by t1 at 0


def times(nl):
    """Topological latest and earliest switching instant of every datapath net after t1 toggles at 0."""
    nm = nl["names"]
    start = {b: OP_T for k in ("ar", "br") for b in nm[k]}
    start.update({b: EN_T for b in nm["v"]})
    hi, lo = dict(start), dict(start)
    for _, _, ins, y in topo(nl["cells"]):
        k = [b for b in ins if b in hi]
        if k and all(b in hi or b in nm["acc"] for b in ins):
            hi[y] = 1 + max(hi[b] for b in k)
            lo[y] = 1 + min(lo[b] for b in k)
    drv = {c[3]: c for c in nl["cells"]}
    return hi, lo, [drv[b][2][0] for b in nm["acc"]]


def model(nl, bit, t, dense=False):
    """Module whose output ok is low iff accumulator input 'bit' at instant t differs from its settled value."""
    hi, lo, din = times(nl)
    nm = nl["names"]
    drv = {c[3]: c for c in nl["cells"] if c[3] in hi}
    leaf = {}
    K = len(nm["v"])
    for r in ("ar", "br", "v", "acc"):
        for i, b in enumerate(nm[r]):
            leaf[b] = (r, i)
    decl, done = [], {}

    def val(b, u):
        """u: 'o' old settled value, 'n' new settled value, or an instant."""
        if b in ("0", "1"):
            return "1'b" + b
        if b in leaf:
            r, i = leaf[b]
            if r == "acc":
                return f"acc[{i}]"
            at = OP_T if r != "v" else EN_T
            new = u == "n" or (u != "o" and u >= at)
            return f"{r}{int(new)}[{i}]"
        if u not in ("o", "n"):
            u = "n" if u >= hi[b] else "o" if u < lo[b] else u
        if (b, u) not in done:
            c = drv[b]
            args = [val(x, u if u in ("o", "n") else u - 1) for x in c[2]]
            done[b, u] = f"w{b}_{u}"
            decl.append(f"  wire w{b}_{u} = {VEXPR[c[0]].format(*args)};")
        return done[b, u]
    d = din[bit]
    early, final = val(d, t), val(d, "n")
    head = f"module timed(input [{8*K-1}:0] ar0, br0, ar1, br1, input [{K-1}:0] v0, v1, input [19:0] acc, output ok);\n"
    # Reachable states: live lanes carry nonzero pairs, a dead lane keeps its latches, and the
    # accumulator is zero until the first live tile.
    lane = "".join(f" & (v1[{k}] ? |ar1[{8*k} +: 8] & |br1[{8*k} +: 8] : ar1[{8*k} +: 8] == ar0[{8*k} +: 8] & br1[{8*k} +: 8] == br0[{8*k} +: 8])"
                   f" & |ar0[{8*k} +: 8] == |br0[{8*k} +: 8] & (!v0[{k}] | |ar0[{8*k} +: 8])" for k in range(K))
    lane += " & v1 != 0 & (v0 != 0 | {ar0, br0, acc} == 0)" + (" & (&v0) & (&v1)" if dense else "")
    return head + "\n".join(decl) + f"\n  wire legal = 1'b1{lane};\n  assign ok = ~legal | ({early} == {final});\nendmodule\n"


def query(nl, bit, t, dense=False, limit=1500):
    """None if the bit is always settled at instant t, else a witness assignment."""
    import re
    show = " ".join("-show " + p for p in ("ar0", "br0", "v0", "ar1", "br1", "v1", "acc"))
    log, _ = yosys(f"read_verilog -sv m.sv\nhierarchy -top timed\nproc\nopt_expr\nopt_clean\n"
                   f"sat -timeout {limit} -set ok 0 {show} timed\n", {"m.sv": model(nl, bit, t, dense)}, limit + 600)
    if "SAT solving finished - no model found" in log:
        return None
    if "SAT solving finished - model found" not in log:
        raise RuntimeError(log[-800:])
    out = {}
    for name, bits in re.findall(r"\\(\w+) .* ([01]+)\s*$", log, re.M):
        out[name] = int(bits, 2)
    return out


def crit(nl):
    hi, _, din = times(nl)
    return max((hi[d], i) for i, d in enumerate(din))


if __name__ == "__main__":
    n = load(sys.argv[1] if len(sys.argv) > 1 else "asynctile_nrz")
    print(crit(n))
    for a in sys.argv[2:]:
        b, t = map(int, a.split(":"))
        print(b, t, query(n, b, t), flush=True)
