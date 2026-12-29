"""Yosys synthesis flow and netlist format. The datapath recipe is the one used for the reference tile."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from graphlib import TopologicalSorter

HERE = os.path.dirname(os.path.abspath(__file__))
NETDIR = os.path.join(HERE, "netlists")
RTL = ["cells.sv", "tile_datapath.sv", "sync_tile_clockgated.sv", "prover_nrz.sv", "verifier_di.sv"]
LIB = "AND,OR,XOR,NAND,NOR,XNOR,MUX"
JOBS = max(1, int(os.environ.get("PROOFTILE_JOBS", min(10, os.cpu_count() or 1))))
GATE = threading.BoundedSemaphore(JOBS)      # simulator and Yosys processes alive at once, over all sections
# name -> (Yosys top, parameters)
TOPS = {"di_mac8_rx": ("di_mac8_rx", {}), "reference_nrz": ("asynctile_nrz", {"K": 8}), "di_mac8": ("di_mac8", {}),
        "proof_tile": ("proof_tile", {}), "prover_nrz": ("prover_nrz", {}), "verifier_di": ("verifier_di", {}),
        "sync_tile_clockgated": ("sync_tile_clockgated", {"K": 8}),
        "verifier_w3": ("verifier_di", {"W": 3}), "verifier_w5": ("verifier_di", {"W": 5})}
BOX = {"rx_nand": ("NAND","ab","y"), "rx_nor": ("NOR","ab","y"), "rx_inv": ("NOT","a","y"),
       "receipt_buf": ("BUF", "a", "y"), "c2": ("C2", "ab", "q"), "g_xor": ("XOR", "ab", "y"), "g_and": ("AND", "ab", "y"), "g_or": ("OR", "ab", "y"),
       "g_nor": ("NOR", "ab", "y"), "g_nor3": ("NOR3", "abc", "y"), "g_nor4": ("NOR4", "abcd", "y"), "g_inv": ("NOT", "a", "y"),
       "g_buf": ("BUF", "a", "y"), "icg": ("ICG", ("ck", "en"), ("gck",)), "saff": ("SAFF", ("d", "go"), ("t", "f"))}
SEQ = {"DLAT", "DFF", "DFFN", "ICG"}
COMB = {"AND", "OR", "XOR", "NAND", "NOR", "XNOR", "NOT", "BUF", "MUX", "NOR3", "NOR4"}
# Cells charged per instance in the reference convention: two-input gates, one per storage cell or Muller join.
CELLS = {"NOR3": 2, "NOR4": 3}
# Static CMOS transistors. Joins use the fully static twelve-transistor form plus an output inverter pair.
TRANS = {"NOT": 2, "BUF": 4, "NAND": 4, "NOR": 4, "AND": 6, "OR": 6, "XOR": 10, "XNOR": 10, "MUX": 12, "NOR3": 6, "NOR4": 8,
         "C2": 14, "DLAT": 18, "DFF": 28, "DFFN": 28, "ICG": 22, "SAFF": 26}


def need(cond, what):
    if not cond:
        raise AssertionError(what)


def find_yosys():
    for c in (os.environ.get("PROOFTILE_YOSYS"), shutil.which("yosys"), shutil.which("yowasp-yosys")):
        if c and os.access(c, os.X_OK):
            return c
    sys.exit("yosys not found: set PROOFTILE_YOSYS (the pip package yowasp-yosys 0.72 works)")


def inputs(name):
    if name == "reference_nrz":
        return ["tile_datapath.sv", "baselines/asynctile_nrz.sv"]
    if name == "di_mac8_rx":
        return ["baselines/di_cca.sv", "baselines/di_mac8_rx.sv"]
    if name == "di_mac8":
        return ["baselines/di_cca.sv", "baselines/di_mac8.sv"]
    return RTL


def sources(name):
    out = {}
    for n in inputs(name):
        with open(os.path.join(HERE, n)) as f:
            out[os.path.basename(n)] = f.read()
    return out


def yosys(script, files, timeout=300):
    """One Yosys process in a private directory. Returns the log and every file it wrote."""
    with tempfile.TemporaryDirectory(prefix="prooftile_") as d:
        for n, text in files.items():
            with open(os.path.join(d, n), "w") as f:
                f.write(text)
        with open(os.path.join(d, "run.ys"), "w") as f:
            f.write(script)
        with GATE:
            r = subprocess.run([find_yosys(), "-Q", "-T", "-s", "run.ys"], cwd=d, text=True,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
        if r.returncode:
            raise RuntimeError("yosys failed:\n" + r.stdout[-3000:])
        out = {}
        for n in os.listdir(d):
            if n not in files and n != "run.ys":
                with open(os.path.join(d, n)) as f:
                    out[os.path.basename(n)] = f.read()
        return r.stdout, out


def synth_script(name):
    top, par = TOPS[name]
    ch = "".join(f"chparam -set {k} {v} {top}\n" for k, v in par.items())
    # Preserve monotone rail logic and completion boundaries. ABC can introduce inversions.
    mapping = "" if name.startswith("di_mac8") else f"abc -g {LIB}"
    return f"""read_verilog -sv -DSYNTHESIS {' '.join(map(os.path.basename, inputs(name)))}
{ch}hierarchy -top {top}
proc
opt
techmap
opt
{mapping}
opt_clean
setattr -mod -unset keep_hierarchy *
flatten -noscopeinfo
opt_clean
check -assert
write_json n.json
write_verilog -noattr -simple-lhs n.v
"""


def natural(s):
    return [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", s)]


def synth(name):
    """Cells are [type, instance, input nets, output nets]."""
    _, out = yosys(synth_script(name), sources(name))
    m = json.loads(out["n.json"])["modules"][TOPS[name][0]]
    ports = {p: [v["direction"], v["bits"]] for p, v in sorted(m["ports"].items())}
    cells = []
    for inst, c in sorted(m["cells"].items(), key=lambda kv: natural(kv[0])):
        con, ty = c["connections"], c["type"]
        inst = re.sub(r"\$.*", "", inst.replace("$flatten", "").replace("\\", "")).rstrip(".")
        if ty in BOX:
            t, i, o = BOX[ty]
            cells.append([t, inst, [con[p][0] for p in i], [con[p][0] for p in o]])
        elif ty in ("$_DLATCH_PN0_", "$_DFF_PN0_", "$_DFF_NN0_"):
            t, ck = {"$_DLATCH_PN0_": ("DLAT", "E"), "$_DFF_PN0_": ("DFF", "C"), "$_DFF_NN0_": ("DFFN", "C")}[ty]
            cells.append([t, inst, [con["D"][0], con[ck][0], con["R"][0]], con["Q"]])
        else:
            t = ty.strip("$_")
            need(t in COMB, "unexpected cell " + ty)
            cells.append([t, inst, [con[p][0] for p in ("A", "B", "S") if p in con], con["Y"]])
    names = {k.lstrip(chr(92)): v["bits"] for k, v in sorted(m["netnames"].items()) if "$" not in k}
    return {"top": name, "ports": ports, "cells": cells, "names": names}, out["n.v"]


def cells(nl):
    return sum(CELLS.get(c[0], 1) for c in nl["cells"])


def transistors(nl):
    return sum(TRANS[c[0]] for c in nl["cells"])


def topo(nl, cut=()):
    """Combinational cells in evaluation order. Raises CycleError on a loop that avoids storage and cut nets."""
    comb = {c[3][0]: c for c in nl["cells"] if c[0] in COMB and c[3][0] not in cut}
    order = TopologicalSorter({y: [b for b in c[2] if b in comb] for y, c in comb.items()}).static_order()
    return [comb[y] for y in order]


def loads(nl):
    """Data pins and output ports per net. Clock and enable pins and resets are charged separately."""
    n = Counter()
    for t, _, ins, _ in nl["cells"]:
        if t in COMB or t in ("C2", "SAFF"):
            n.update(ins)
        elif t == "ICG":
            n[ins[1]] += 1
        else:
            n[ins[0]] += 1
    n.update(b for d, bits in nl["ports"].values() if d == "output" for b in bits)
    return n


def load(name):
    with open(os.path.join(NETDIR, name + ".json")) as f:
        return json.load(f)


def build(outdir=NETDIR):
    os.makedirs(outdir, exist_ok=True)
    with ThreadPoolExecutor(JOBS) as pool:
        got = dict(zip(TOPS, pool.map(synth, TOPS)))
    for name, (nl, v) in got.items():
        with open(os.path.join(outdir, name + ".json"), "w") as f:
            json.dump(nl, f, sort_keys=True, separators=(",", ":"))
            f.write("\n")
        with open(os.path.join(outdir, name + ".v"), "w") as f:
            f.write(re.sub(r"^/\*.*?\*/\n", "", v, flags=re.S))
    return {k: v[0] for k, v in got.items()}


if __name__ == "__main__":
    for k, nl in build().items():
        print(k, "cells", cells(nl), "transistors", transistors(nl), dict(sorted(Counter(c[0] for c in nl["cells"]).items())))
