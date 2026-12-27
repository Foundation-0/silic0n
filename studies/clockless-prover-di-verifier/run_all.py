"""Rebuild and recheck everything, then compare with the sealed RESULTS.json.

  python3 -I -B run_all.py           rebuild, recheck, compare, verify SHA256SUMS
  python3 -I -B run_all.py --write   regenerate netlists and RESULTS.json (then reseal)

Needs g++ with C++17 and Yosys 0.72 (pip package yowasp-yosys works). Set PROOFTILE_YOSYS when it is not on PATH.
Temporary files live in the system temporary directory and are removed.
"""
import hashlib
import json
import os
import sys
import subprocess
import shutil
import argparse
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import energy
import flow
import formal
import hazard
import theory_bounds
import torture
from bench import compile_sim


def files():
    out = []
    for d, _, names in os.walk(HERE):
        out += [os.path.relpath(os.path.join(d, n), HERE) for n in names]
    return sorted(x for x in out if x != "SHA256SUMS")


def digest(rel):
    with open(os.path.join(HERE, rel), "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def compare_netlist(name, built, shipped):
    flow.need(built == shipped, f"netlist {name} differs from the shipped one")


def lean_check(tmp):
    name = "ClocklessPareto"
    shutil.copy(os.path.join(HERE,name+".lean"),tmp)
    env = dict(os.environ, LEAN_PATH=tmp)
    for cmd in (["lean","-o",name+".olean",name+".lean"],["leanchecker","--fresh",name]):
        subprocess.run(cmd,cwd=tmp,env=env,check=True)


def rebuild(tmp, write):
    nls = flow.build(flow.NETDIR if write else tmp)
    if not write:
        for n in nls:
            for ext in (".json", ".v"):
                with open(os.path.join(tmp, n + ext), "rb") as f, open(os.path.join(flow.NETDIR, n + ext), "rb") as g:
                    compare_netlist(n+ext,f.read(),g.read())
    with open(os.path.join(flow.NETDIR,"proof_tile.json"),"rb") as f:
        healthy = f.read()
    changed = healthy.replace(b'"SAFF"', b'"BUF"', 1)
    try:
        compare_netlist("proof_tile.json",healthy,changed)
    except AssertionError:
        pass
    else:
        raise AssertionError("netlist tamper missed")
    for n, nl in nls.items():
        # Loops may close only through storage, joins, or the cross-coupled pairs named here.
        pairs = {b for k, bits in nl["names"].items() for b in bits if k.split(".")[-1] in ("msf", "mcf", "done", "q0", "q1", "q2", "idle", "live")}
        if n.startswith("di_mac8"):
            pairs.clear()
        flow.topo({"cells":[["AND" if t=="C2" else t,i,x,y] for t,i,x,y in nl["cells"]]},cut=pairs)
    return {n: {"instances": len(nl["cells"]), "logic_gates": sum(c[0] in flow.COMB for c in nl["cells"]),
                "cells": flow.cells(nl), "transistors": flow.transistors(nl)} for n, nl in sorted(nls.items())}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--lean", action="store_true", help="also compile and replay the Init lemmas")
    args = parser.parse_args()
    t0, write = time.monotonic(), args.write
    with tempfile.TemporaryDirectory(prefix="prooftile_") as tmp:
        with ThreadPoolExecutor(2) as pool:
            compilation = pool.submit(compile_sim,tmp)
            area = rebuild(tmp, write)
            exe = compilation.result()
        print(f"synthesis {time.monotonic() - t0:.1f}s", flush=True)
        work = {"hazard": hazard.run, "theory": lambda: theory_bounds.plain(theory_bounds.run()), "formal": formal.run,
                "energy": lambda: energy.show(energy.run(exe))} | {k: (lambda f=f: f(exe)) for k, f in torture.SECTIONS.items()}

        if args.lean:
            work["lean"] = lambda: lean_check(tmp)

        def timed(item):
            r = item[1]()
            print(f"{item[0]} done at {time.monotonic() - t0:.1f}s", flush=True)
            return r
        with ThreadPoolExecutor(len(work)) as pool:
            got = dict(zip(work, pool.map(timed, work.items())))
    got.pop("lean",None)
    stress = {"netlist tamper rejected": True}
    for k in torture.SECTIONS:
        stress |= got.pop(k)
    res = json.loads(json.dumps({"area": area, "stress": torture.finish(stress)} | got))
    path = os.path.join(HERE, "RESULTS.json")
    if write:
        with open(path, "w") as f:
            json.dump(res, f, indent=1)
            f.write("\n")
    else:
        with open(path) as f:
            old = json.load(f)
        flow.need(old == res, f"results differ from RESULTS.json in {[k for k in res if res[k] != old.get(k)]}")
        with open(os.path.join(HERE, "SHA256SUMS")) as f:
            want = f.read()
        actual = "".join(f"{digest(x)}  {x}\n" for x in files())
        flow.need(actual == want, "SHA256SUMS does not match the directory")
        print(f"{len(files())} checksums verified")
    print("formal", json.dumps({k:res["formal"][k] for k in ("proved","witnessed","mutants_refuted")}))
    print("split forks (expected failures)", json.dumps(res["stress"]["independent pins, false claim 128"]))
    print("exact skew", json.dumps(res["stress"]["exact skew"]))
    print(f"PASS in {time.monotonic() - t0:.1f}s")


if __name__ == "__main__":
    main()
