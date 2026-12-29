"""Shared Yosys driver, synthesis flow, netlist format and timing arithmetic."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from graphlib import TopologicalSorter

HERE = os.path.dirname(os.path.abspath(__file__))
NETDIR = os.path.join(HERE, "netlists")
RTL = ["tile_datapath.sv", "asynctile_nrz.sv", "sync_tile_baseline.sv", "sync_tile_clockgated.sv"]
ASYNC = ["asynctile_nrz", "asynctile_nrz_tag"]
SYNC = ["sync_tile_baseline", "sync_tile_clockgated", "sync_tile_clockgated_tag"]


def family(k):
    return [name + ("_k8" if k == 8 else "") for name in ASYNC + SYNC]


TOPS = family(4) + family(8)
LIB = "AND,OR,XOR,NAND,NOR,XNOR,MUX"
JOBS = min(4, max(1, int(os.environ.get("ASYNCTILE_JOBS", "4"))))
os.environ.update(CUDA_VISIBLE_DEVICES="", OMP_NUM_THREADS="1", RAYON_NUM_THREADS="1")
if hasattr(os, "sched_setaffinity"):
    os.sched_setaffinity(0, sorted(os.sched_getaffinity(0))[:4])

# Delay contract. Every gate arc lies in s*[1-MIS, 1+MIS] units, MIS in percent, s common to the tile.
MIS = 10
SETUP = HOLD = 1
BLACK = {"c2": ("C2", ("a", "b"), "q"), "g_xor": ("XOR", ("a", "b"), "y"),
         "g_and": ("AND", ("a", "b"), "y"), "g_inv": ("NOT", ("a",), "y"),
         "g_buf": ("BUF", ("a",), "y"), "icg": ("ICG", ("ck", "en"), "gck")}
SEQ = {"DLAT", "DFF", "DFFN", "ICG", "C2"}
COMB = {"AND", "OR", "XOR", "NAND", "NOR", "XNOR", "NOT", "BUF", "MUX"}


def need(cond, what):
    if not cond:
        raise AssertionError(what)


def find_yosys():
    for c in (os.environ.get("ASYNCTILE_YOSYS"), shutil.which("yosys"), shutil.which("yowasp-yosys")):
        if c and os.access(c, os.X_OK):
            return c
    sys.exit("yosys not found: set ASYNCTILE_YOSYS (pip package yowasp-yosys 0.72 works)")


def yosys(script, files, timeout=3600):
    """Run one Yosys process in a private directory; return (log, JSON outputs)."""
    with tempfile.TemporaryDirectory(prefix="asynctile_") as d:
        for name, text in files.items():
            with open(os.path.join(d, name), "w") as f:
                f.write(text)
        with open(os.path.join(d, "run.ys"), "w") as f:
            f.write(script)
        r = subprocess.run(["nice", "-n", "10", find_yosys(), "-Q", "-T", "-s", "run.ys"], cwd=d, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
        if r.returncode != 0:
            raise RuntimeError("yosys failed:\n" + r.stdout[-3000:])
        out = {}
        for name in sorted(os.listdir(d)):
            if name.endswith(".json"):
                with open(os.path.join(d, name)) as f:
                    out[name] = json.load(f)
        return r.stdout, out


def read_rtl():
    src = {}
    for name in RTL:
        with open(os.path.join(HERE, name)) as f:
            src[name] = f.read()
    return src


def natural(s):
    return [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", s)]


SYNTH = """read_verilog -sv -DSYNTHESIS %s
hierarchy -top %s
proc
opt
techmap
opt
abc -g %s
opt_clean
setattr -mod -unset keep_hierarchy *
flatten -noscopeinfo
opt_clean
check -assert
write_json n.json
"""


def synth(top, src):
    """One flow for every tile. Cells are [type, instance, input bits, output bit]."""
    base = top.removesuffix("_k8")
    k = 4 if base == top else 8
    script = SYNTH % (" ".join(RTL), base, LIB)
    if k == 8:
        script = script.replace("hierarchy", f"chparam -set K 8 {base}\nhierarchy", 1)
    _, out = yosys(script, src)
    m = out["n.json"]["modules"][base]
    ports = {p: [v["direction"], v["bits"]] for p, v in sorted(m["ports"].items())}
    rst = ports.pop("rst_n")[1]
    cells = []
    for name, c in sorted(m["cells"].items(), key=lambda kv: natural(kv[0])):
        con, ty = c["connections"], c["type"]
        name = re.sub(r"\$.*", "", name.replace("$flatten", "").replace("\\", "")).rstrip(".")
        if ty in BLACK:
            t, pins, q = BLACK[ty]
            cells.append([t, name, [con[p][0] for p in pins], con[q][0]])
        elif ty in ("$_DLATCH_PN0_", "$_DFF_PN0_", "$_DFF_NN0_"):
            need(con["R"] == rst, "unexpected reset")
            t, ck = {"$_DLATCH_PN0_": ("DLAT", "E"), "$_DFF_PN0_": ("DFF", "C"), "$_DFF_NN0_": ("DFFN", "C")}[ty]
            cells.append([t, name, [con["D"][0], con[ck][0]], con["Q"][0]])
        else:
            t = ty.strip("$_")
            need(t in COMB, "unexpected cell " + ty)
            cells.append([t, name, [con[p][0] for p in ("A", "B", "S") if p in con], con["Y"][0]])
    regs = {}
    for want in ("ar", "br", "v", "acc", "en", "nz", "tnz"):
        for k in (want, "u." + want):
            if k in m["netnames"]:
                regs[want] = m["netnames"][k]["bits"]
                break
    regs["p"] = next(v["bits"] for k, v in sorted(m["netnames"].items()) if k.endswith("u_dp.p"))
    return {"top": top, "ports": ports, "cells": cells, "names": regs}


def topo(cells):
    comb = {c[3]: c for c in cells if c[0] in COMB}
    order = TopologicalSorter({y: [b for b in c[2] if b in comb] for y, c in comb.items()}).static_order()
    return [comb[y] for y in order]


def loads(nl):
    """Data pins and output ports driven by each net. Storage enables and clock-gate clocks are separate."""
    n = Counter(b for t, _, ins, _ in nl["cells"] if t in COMB or t == "C2" for b in ins)
    n.update(ins[0] for t, _, ins, _ in nl["cells"] if t in ("DLAT", "DFF", "DFFN"))
    n.update(ins[1] for t, _, ins, _ in nl["cells"] if t == "ICG")
    n.update(b for d, bits in nl["ports"].values() if d == "output" for b in bits)
    return n


def arrival(nl, start):
    """Latest and earliest gate count from the start nets to every reachable net."""
    hi, lo = dict(start), dict(start)
    for t, _, ins, y in topo(nl["cells"]):
        k = [b for b in ins if b in hi]
        if k and y not in hi:
            hi[y] = 1 + max(hi[b] for b in k)
            lo[y] = 1 + min(lo[b] for b in k)
    return hi, lo


def save(nl):
    os.makedirs(NETDIR, exist_ok=True)
    with open(os.path.join(NETDIR, nl["top"] + ".json"), "w") as f:
        json.dump(nl, f, sort_keys=True, separators=(",", ":"))
        f.write("\n")


def load(top):
    with open(os.path.join(NETDIR, top + ".json")) as f:
        return json.load(f)


if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    src = read_rtl()
    with ThreadPoolExecutor(JOBS) as pool:
        for nl in pool.map(lambda t: synth(t, src), TOPS):
            save(nl)
            print(nl["top"], len(nl["cells"]), dict(sorted(Counter(c[0] for c in nl["cells"]).items())))
