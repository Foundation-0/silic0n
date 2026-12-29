#!/usr/bin/env python3
"""Read back each structural receiver and prove the generic delayed-pin induction."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT=Path(__file__).resolve().parent
BINARY=(os.getenv("ASYNCCORE_YOSYS") or shutil.which("yosys") or shutil.which("yowasp-yosys")
        or str(ROOT.parent/"work/venv/bin/yowasp-yosys"))


def run(script,src=None,name_rx=None):
    with tempfile.TemporaryDirectory() as name:
        d=Path(name)
        if src:
            (d/"pins.sv").write_text(src)
        else:
            shutil.copy(ROOT/"di_cca.sv",d)
            shutil.copy(ROOT/"netlists"/(name_rx+".sv"),d)
            script="read_verilog -sv di_cca.sv "+name_rx+".sv; "+script
        result=subprocess.run([BINARY,"-Q","-T","-p",script],capture_output=True,text=True,cwd=d)
        if result.returncode:
            raise ValueError(result.stdout[-1000:]+result.stderr[-1000:])
        if src:
            if result.stdout.count("no model found: SUCCESS!")!=4:
                raise ValueError("missing wire lemma")
            return
        return json.loads((d/"g.json").read_text())["modules"]


def compare(top):
    name=top+"_rx"
    mods=run("hierarchy -top "+name+"; proc -noopt; check -assert "+name+"; write_json g.json",name_rx=name)
    mapped=mods[name]
    source=json.loads((ROOT/"netlists"/(top+".json")).read_text())["modules"][top]
    def bit(x):
        return mapped["netnames"]["n"+str(x)]["bits"][0] if type(x) is int else x

    for p,v in source["ports"].items():
        if mapped["ports"][p]["bits"]!=list(map(bit,v["bits"])) or mapped["ports"][p]["direction"]!=v["direction"]:
            raise ValueError("port mismatch "+p)
    taps={}
    drivers={}
    seen=set()
    cells=source["cells"]
    for key,c in cells.items():
        if c["type"]=="$_BUF_":
            d=c["connections"]
            taps[d["Y"][0]]=d["A"][0]
    for key,c in mapped["cells"].items():
        if "Y" in c["connections"]:
            drivers[c["connections"]["Y"][0]]=key
    base=int(min((k for k,c in cells.items() if c["type"]=="$_BUF_"),key=lambda x:int(x[1:]))[1:])
    used=set()
    for key,c in cells.items():
        n=int(key[1:])
        t=c["type"].strip("$_")
        d={p:v[0] for p,v in c["connections"].items()}
        if t=="BUF":
            continue
        if t=="c2":
            watch=[p for p in ("a","b") if n<base and d[p] in taps]
            ref=("r" if watch else "c")+str(n)
            actual=mapped["cells"][ref]
            seen.add(ref)
            expect={p:[bit(v)] for p,v in d.items()}
            if watch:
                typ=actual["type"]
                if not typ.endswith("\\di_rx"):
                    raise ValueError("lost receiver")
                prim=mods[typ]
                for p in ("a","b"):
                    if p in watch:
                        used.add(d[p])
                        expect["r"+p]=[bit(d[p])]
                        expect[p]=[bit(taps[d[p]])]
                        if prim["ports"]["r"+p]["bits"]!=prim["ports"][p]["bits"]:
                            raise ValueError("echo does not sample its own pin")
                    else:
                        expect["r"+p]=[]
                decision=prim["cells"]["decision"]
                if decision["type"]!="c2" or any(decision["connections"][p]!=prim["ports"][p]["bits"] for p in "abq"):
                    raise ValueError("wrong receiver decision")
            elif actual["type"]!="c2":
                raise ValueError("missing join")
            if actual["connections"]!=expect:
                raise ValueError((ref,actual["connections"],expect))
        else:
            target=bit(d["Y"])
            if t=="NOR" and d["A"]==d["B"]=="0" and target=="1":
                continue  # Verilog frontend folds the constant NOR
            if t in ("NOR","NAND"):
                k=drivers[target]
                seen.add(k)
                inv=mapped["cells"][k]
                if inv["type"]!="$not":
                    raise ValueError("missing inversion")
                target=inv["connections"]["A"][0]
                t=t[1:]
            k=drivers[target]
            seen.add(k)
            check=mapped["cells"][k]
            if check["type"]!="$"+t.lower() or any(check["connections"][p]!=[bit(b)] for p,b in d.items() if p!="Y"):
                raise ValueError("gate mismatch "+key)
    if used!=set(taps) or seen!=set(mapped["cells"]):
        raise ValueError("unmatched cell")
    print(top,"readback PASS,",len(used),"receiving pins")


# A unary buffer is an OR with its second input tied low. The other primitive
# in deviation coordinates is a C. Free fire bits allow all simultaneous subsets.
PINS = """
module step(input [1:0] f, x, p, change, fire,
            input c, y, enable, reset, output induction, persist, ack, base);
  wire settled = c ? &f : |f;
  wire [1:0] xn = reset ? x & change : x | (change & f);
  wire [1:0] pn = (fire & x) | (~fire & p);
  wire want = c ? ((&p) | (y & (|p))) : |p;
  wire yn = enable ? want : y;
  wire want_n = c ? ((&pn) | (yn & (|pn))) : |pn;
  function automatic good(input [1:0] a,b, input z, phase, join_c, input [1:0] full);
    reg g;
    begin
      g = join_c ? &full : |full;
      if (phase)
        good = !(|(a & ~b)) && !(|(b & ~full)) && (!z || g) &&
               (z || !(|b) || (join_c && !g));
      else
        good = !(|(b & ~a)) && !(|(a & ~full)) && (!z || (join_c ? &b : |b));
    end
  endfunction
  wire hyp = good(x,p,y,reset,c,f);
  assign base = good(0,0,0,0,c,f) && good(f,f,settled,1,c,f);
  assign induction = !hyp || (good(xn,pn,yn,reset,c,f) && (reset ? (!yn || y) : (yn || !y)));
  assign persist = !hyp || enable || (want==y) || (want_n==want);
  // Pin 0 without loss of generality. A set OR with two causes is not essential.
  wire essential = f[0] && settled && (c || !f[1]);
  assign ack = !hyp || !essential || (reset ? y || !(x[0] || p[0]) : !y || (x[0] && p[0]));
endmodule
"""


if __name__=="__main__":
    for core in ("di_cca8","di_cca16","di_cca32","di_cca64","di_mac8"):
        compare(core)
    run("read_verilog -sv pins.sv; prep -top step; check -assert; "+
        "; ".join("sat -verify -prove "+prop+" 1 step" for prop in ("induction","persist","ack","base")),PINS)
    print("Delayed-pin SAT PASS, 4/4")
