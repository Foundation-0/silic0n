"""Python side of the event simulator: netlist export, arc grouping, job runner."""
import os
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flow import GATE, HERE, need

TYPE = {t: i for i, t in enumerate(["AND", "OR", "XOR", "NAND", "NOR", "XNOR", "NOT", "BUF", "MUX", "NOR3", "NOR4", "C2",
                                    "DLAT", "DFF", "DFFN", "ICG", "SAFF", "STUCK0", "STUCK1"])}
P, V, ENV = 0, 1, 2       # arc scopes: untrusted datapath, trusted part, wires into the environment
FIELDS = ["hang", "wrong", "verdict", "algebra", "broken", "recomputed", "recompute_wrong", "violations",
          "t_datapath", "t_verify", "t_recompute", "adds", "doubles", "events", "digit_errors"]


def compile_sim(outdir):
    exe = os.path.join(outdir, "sim")
    subprocess.run(["g++", "-std=c++17", "-O3", "-march=native", "-o", exe, os.path.join(HERE, "sim.cpp")], check=True)
    return exe


def leaf(inst):
    """Receiving leaf of a cell, or None when every pin is its own leaf."""
    if inst.startswith("u_v.s["):
        return inst[:inst.index("]") + 1]
    if inst.startswith("u_v.u_tree") or inst.startswith("u_c."):
        return inst
    return None


class Bench:
    def __init__(self, exe, nl, kind=0, split=False):
        self.exe, self.nl, self.kind = exe, nl, kind
        ids = {"0": 0, "1": 1}
        nid = lambda b: ids.setdefault(b, len(ids))
        cs = []
        for t, inst, ins, outs in nl["cells"]:
            cs.append([TYPE[t], [nid(b) for b in ins], [nid(b) for b in outs]])
        ports = {p: [nid(b) for b in bits] for p, (_, bits) in nl["ports"].items()}
        arcs, self.arcinfo = {}, []
        for i, (t, inst, ins, outs) in enumerate(nl["cells"]):
            lf = leaf(inst)
            for k, b in enumerate(ins):
                if nl["top"] == "di_mac8_rx" and inst.startswith("r") and "." in inst:
                    lf = inst.split(".")[0]  # C input and receipt buffer share a physical pin
                key = (ids[b], lf if lf and not split else (i, k))
                arcs.setdefault(key, [P if lf is None or kind == 3 else V, []])[1].append((i, k))
        self.cellcount = len(cs)
        outputs = {}
        for p, (dr, bits) in sorted(nl["ports"].items()):
            if dr == "output":
                outputs[p] = []
                for j, b in enumerate(bits):
                    # Even aliases (ack_a and ack_b) have separate receiving pins.
                    dest = nid(f"env.{p}.{j}")
                    outputs[p].append(dest)
                    cs.append([TYPE["BUF"], [ids[b]], [dest]])
                    arcs[ids[b], ("env", p, j)] = [ENV, [(len(cs) - 1, 0)]]
        ports.update(outputs)
        self.ids = ids
        self.arcs = [(net, lf, sc, pins) for (net, lf), (sc, pins) in arcs.items()]
        w = [kind, len(ids), 0, 1, len(cs)]
        for t, i, o in cs:
            w += [t, len(i)] + i + [len(o)] + o
        w.append(len(self.arcs))
        for net, _, sc, pins in self.arcs:
            w += [net, sc, len(pins)] + [x for pr in pins for x in pr]
        yname = "y" if "y" in nl["names"] and kind == 0 else "acc"
        ybits = [ids[b] for b in nl["names"][yname]] if yname in nl["names"] else []
        if kind in (1, 2):
            ybits = ports["acc"]
        if kind == 3:
            ybits = ports["acc_next"]
            ports["ack_f"] = ports["done"]
        for v in (ports["a"], ports["b"], ybits, ports.get("yt", []), ports.get("yf", []), ports.get("x0", []), ports.get("x1", []), ports.get("acc", []) if kind == 3 else []):
            w += [len(v)] + v
        for p in ("rst_n", "req_a", "req_b", "ack_a", "ack_b", "req_f", "ack_f", "go", "vrst", "dbl", "vack", "r0", "r1", "r2", "clk"):
            w.append(ports[p][0] if p in ports else -1)
        self.head = " ".join(map(str, w)) + "\n"

    def run(self, lines):
        with GATE:
            r = subprocess.run([self.exe], input=self.head + "\n".join(lines) + "\n", text=True, stdout=subprocess.PIPE)
        need(r.returncode == 0, f"simulator exit {r.returncode}")
        return r.stdout.splitlines()

    def rows(self, lines):
        return [dict(zip(FIELDS, map(int, x.split()), strict=True)) for x in self.run(lines)]
