"""Independent checker. Only the standard library, published inputs and a fresh Yosys mapping."""
import argparse
import ast
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from fractions import Fraction as Q
from hashlib import sha256
from itertools import product
import json
from math import gcd, lcm
import os
from pathlib import Path
from random import Random
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
os.environ.update(CUDA_VISIBLE_DEVICES="", RAYON_NUM_THREADS="1", OMP_NUM_THREADS="1")
if hasattr(os, "sched_setaffinity"):
    os.sched_setaffinity(0, sorted(os.sched_getaffinity(0))[:4])
BASE = ("asynctile_nrz", "asynctile_nrz_tag", "sync_tile_baseline", "sync_tile_clockgated", "sync_tile_clockgated_tag")
NAMES = BASE + tuple(t + "_k8" for t in BASE)
CLOCKS = (0,15,25,50)
SPARSE = (0,25,50,75,85,90,95,99)
PAIRS = {"plain/baseline":(0,2), "plain/gated":(0,3), "tagged/baseline":(1,2),
         "tagged/gated":(1,3), "tagged/gated tagged":(1,4)}
COSTS = {"equal leaf tree":(1,1,1), "no local tree":(1,0,1), "half leaf tree":(1,Q(1,2),1),
         "free clock-gate internals":(0,1,1), "costly clock-gate internals":(2,1,1),
         "two-latch flip-flops":(1,1,2)}
STATE = {"C2", "DFF", "DFFN", "DLAT", "ICG"}
MOD = 1 << 20
PLANES = [bytes(48+((x>>i)&1) for x in range(256)) for i in range(8)]


def check(ok, why):
    if not ok:
        raise ValueError(why)


def reject(x):
    raise ValueError("invalid numeric value " + x)


def unique(pairs):
    obj = dict(pairs)
    check(len(obj) == len(pairs), "duplicate key")
    return obj


def read(path):
    return json.loads((ROOT / path).read_bytes(), object_pairs_hook=unique, parse_float=reject, parse_constant=reject)


def equal(a, b, why):
    check(json.dumps(a,sort_keys=True) == json.dumps(b,sort_keys=True), why)


def seal(pinned):
    files = {}
    for p in ROOT.rglob("*"):
        check(not p.is_symlink() and p.name != "__pycache__", "unexpected link or cache")
        if p.is_dir() or p == ROOT / "SHA256SUMS":
            continue
        name = p.relative_to(ROOT).as_posix()
        data = p.read_bytes()
        check(b"/" + b"home/" not in data and b"\x00" not in data, name)
        if p.suffix == ".py":
            tree = ast.parse(data, name)
            check(not any(isinstance(x, ast.Assert) or isinstance(x,ast.Constant) and type(x.value).__name__ == "float"
                          for x in ast.walk(tree)), name)
        files[name] = sha256(data).hexdigest()
    expected = {"ENERGY.md","METHODS.md","FINDINGS.md","dualrail.json","ENERGY.json","FORMAL.json","STRESS.json",
                "verify.sh","asynctile_nrz.sv","tile_datapath.sv","sync_tile_baseline.sv","sync_tile_clockgated.sv",
                "energy.py","formal.py","events.cpp","stress.py","timed.py","tile_common.py","verify_asynctile.py"}
    if pinned:
        check(set(files)==expected | {"netlists/"+t+".json" for t in NAMES},"file inventory")
        listing = "".join(f"{files[p]}  {p}\n" for p in sorted(files))
        check(listing == (ROOT / "SHA256SUMS").read_text(), "manifest coverage or hash")


def mapping(top):
    """Decode the fresh Yosys design by output net. The supplied cell ordering is immaterial."""
    k = 8 if top.endswith("_k8") else 4
    name = top.removesuffix("_k8")
    rtl = "tile_datapath.sv asynctile_nrz.sv sync_tile_baseline.sv sync_tile_clockgated.sv"
    engine = os.getenv("ASYNCTILE_YOSYS") or shutil.which("yosys") or shutil.which("yowasp-yosys")
    check(engine, "set ASYNCTILE_YOSYS to Yosys 0.72")
    with TemporaryDirectory() as temp:
        for f in rtl.split():
            shutil.copyfile(ROOT/f, Path(temp)/f)
        commands = [f"read_verilog -sv -DSYNTHESIS {rtl}"]
        if k == 8:
            commands.append(f"chparam -set K 8 {name}")
        commands += [f"hierarchy -top {name}", "proc", "opt", "techmap", "opt",
                     "abc -g AND,OR,XOR,NAND,NOR,XNOR,MUX", "opt_clean", "setattr -mod -unset keep_hierarchy *",
                     "flatten -noscopeinfo", "opt_clean", "check -assert", "write_json raw.json"]
        subprocess.run([engine,"-q","-p","; ".join(commands)], cwd=temp, check=True, timeout=180, stderr=subprocess.PIPE)
        raw = json.loads((Path(temp)/"raw.json").read_bytes())
    check("Yosys 0.72" in raw["creator"], "wrong synthesis version")
    design = raw["modules"][name]
    pinmap = {"icg":("ICG","gck ck en"), "c2":("C2","q a b"),
              "g_xor":("XOR","y a b"), "g_and":("AND","y a b"),
              "g_buf":("BUF","y a"), "g_inv":("NOT","y a"),
              "$_DLATCH_PN0_":("DLAT","Q D E"), "$_DFF_PN0_":("DFF","Q D C"), "$_DFF_NN0_":("DFFN","Q D C")}
    ports = {n:[v["direction"],v["bits"]] for n,v in design["ports"].items()}
    reset = ports.pop("rst_n")[1]
    source = {}
    for label,cell in design["cells"].items():
        ty, p = cell["type"],cell["connections"]
        if ty in pinmap:
            kind, order = pinmap[ty]
            if kind in {"DFF","DLAT","DFFN"}:
                check(p.pop("R") == reset, "reset connection")
        else:
            kind = ty[2:-1]
            order = {"MUX":"Y A B S", "NOT":"Y A", "BUF":"Y A"}.get(kind,"Y A B")
        check(set(order.split()) == set(p) and all(len(b)==1 for b in p.values()), "mapping pins")
        y, *pins = [p[n][0] for n in order.split()]
        inst = label.replace("$flatten","").replace(chr(92),"").partition("$")[0].rstrip(".")
        check(y not in source, "multiple drivers")
        source[y] = [kind,inst,pins,y]
    nets = design["netnames"]
    save = {}
    for field in ("ar","br","acc","v","en","nz","tnz"):
        keys = [f for f in (field,"u."+field) if f in nets]
        if keys:
            save[field] = nets[keys[0]]["bits"]
    save["p"] = next(v["bits"] for n,v in nets.items() if n.endswith("u_dp.p"))
    record = read("netlists/"+top+".json")
    check(set(record)=={"top","cells","names","ports"} and record["top"]==top, top)
    equal(record["names"],save,top+" names")
    equal(record["ports"],ports,top+" ports")
    check(len(record["cells"])==len(source) and {c[3] for c in record["cells"]}==source.keys(),top+" drivers")
    for c in record["cells"]:
        equal(c,source[c[3]],top+" cell "+str(c[3]))
    return Circuit(top,k,ports,save,source)


def logic(t, values, mask):
    a = values[0]
    b = values[-1]
    if t=="MUX":
        return (a & ~b) | (values[1] & b)
    if t=="BUF":
        return a
    if t=="NOT":
        return mask ^ a
    if t in ("XNOR","XOR"):
        x = a ^ b
    elif t in ("OR","NOR"):
        x = a | b
    else:
        check(t in ("NAND","AND"), "cell "+t)
        x = a & b
    return mask ^ x if t in ("XNOR","NAND","NOR") else x


class Circuit:
    def __init__(self, name, k, ports, nets, source):
        self.name, self.k, self.n, self.g = name,k,nets,source
        self.io = {n:v for n,(_,v) in ports.items()}
        self.a = "clk" not in ports
        self.b = "v" not in nets
        self.tag = "nz" in ports
        check(len(self.io["a"])==len(self.io["b"])==8*k and self.io["acc"]==nets["acc"]
              and len(nets["acc"])==20 and len(nets["p"])==16*k, "port widths")
        self.fan = Counter(i for d,bits in ports.values() if d=="output" for i in bits)
        self.regs = 0
        self.ctl = {}
        for t,s,p,y in source.values():
            if t in STATE - {"C2"}:
                self.regs += 1
                self.fan[p[int(t=="ICG")]] += 1
            else:
                self.fan.update(p)
            if "u_ctl." in s:
                self.ctl[s.partition("u_ctl.")[2]] = y
        self.cap = sum(self.fan.values())
        self.d = [source[q][2][0] for q in nets["acc"]]
        self.order = []
        seen = set()
        def visit(y):
            if y not in source or source[y][0] in STATE or y in seen:
                return
            t,s,p,_ = source[y]
            if "u_ctl." in s and not s.endswith("u_tz") or s.endswith("u_en"):
                return
            seen.add(y)
            for b in p:
                visit(b)
            self.order.append((t,p,y))
        for y in source:
            visit(y)
        self.wiring()

    def cell(self,y,t,*p):
        c = self.g[y]
        check(c[0]==t and c[2]==list(p),self.name+" wiring "+str(y))

    def wiring(self):
        n, i, k = self.n, self.io, self.k
        if self.a:
            u = self.ctl
            check(i["ack_a"]==i["ack_b"]==[u["u_ack"]], "ack ports")
            self.cell(u["u_join"],"C2",*i["req_a"],*i["req_b"])
            self.lengths = {}
            def chain(kind,prev):
                size = sum(s.startswith(kind+".c[") for s in u)
                self.lengths[kind] = size
                for j in range(size):
                    y = u[f"{kind}.c[{j}].u"]
                    self.cell(y,"BUF",prev)
                    prev = y
                return prev
            t0,t1,x = (u[z] for z in ("u_t0","u_t1","u_x"))
            r = chain("u_nz",u["u_join"])
            self.cell(u["u_d0"],"XOR",r,t1)
            self.cell(u["u_d1"],"XOR",r,t0)
            self.cell(u["u_tz"],"NOT",*n["tnz"])
            self.cell(t0,"DLAT",u["u_d0"],u["u_tz"])
            self.cell(t1,"DLAT",u["u_d1"],*n["tnz"])
            end = chain("u_dly",t1)
            self.cell(x,"XOR",t1,end)
            self.cell(u["u_ack"],"XOR",chain("u_zhold",t0),chain("u_hold",end))
            for j in range(k):
                self.cell(n["en"][j],"AND",x,n["nz"][j])
            leaf, vclk, aclk = n["en"],x,x
        else:
            leaf = i["clk"]*k
            aclk = i["clk"][0]
            if not self.b:
                gates = {s:y for t,s,p,y in self.g.values() if t=="ICG"}
                check(len(gates)==k+3,"ICG count")
                root, vclk, aclk = (gates["u.u_"+s] for s in ("root","v","acc"))
                self.cell(n["en"][0],"DFF",*n["tnz"],root)
                orpin = self.g[root][2][1]
                check(self.g[orpin][0]=="OR" and set(self.g[orpin][2])==set(n["en"]+n["tnz"]), "root OR")
                self.cell(root,"ICG",*i["clk"],orpin)
                self.cell(vclk,"ICG",root,*n["tnz"])
                delay = self.g[aclk][2][1]
                self.cell(delay,"BUF",*n["en"])
                self.cell(aclk,"ICG",root,delay)
                leaf = [gates[f"u.l[{j}].u_l"] for j in range(k)]
                for j in range(k):
                    self.cell(leaf[j],"ICG",root,n["nz"][j])
        for q,d in zip(n["acc"],self.d):
            self.cell(q,"DFFN" if self.a else "DFF",d,aclk)
        for field in ("a","b","v"):
            if field=="v" and self.b:
                continue
            raw = n["nz"] if field=="v" else i[field]
            for j,q in enumerate(n["v" if field=="v" else field+"r"]):
                self.cell(q,"DLAT" if self.a else "DFF",raw[j],vclk if field=="v" else leaf[j//8])

    def paths(self, start):
        start = dict(start)
        for _,p,y in self.order:
            via = [start[b] for b in p if b in start]
            if via:
                start[y] = (min(x for x,_ in via)+1,max(x for _,x in via)+1)
        return start

    def evaluate(self, rows):
        """Bit planes for combinational logic only. Charge the controller analytically."""
        mask = (1 << len(rows))-1
        state = {"0":0, "1":mask}
        for field, words in zip(("a","b","ar","br","v","acc","en","nz","tnz"), zip(*rows)):
            if field=="en" and self.a or field in ("nz","tnz") and not self.tag:
                continue
            bus = self.io.get(field,self.n.get(field,[]))
            if bus:
                width = (len(bus)+7)//8
                data = b"".join(w.to_bytes(width,"little") for w in words)
                for bit,b in enumerate(bus):
                    state[b] = int(data[bit//8::width].translate(PLANES[bit%8]),2)
        for t,p,y in self.order:
            state[y] = logic(t,[state[b] for b in p],mask)
        return state

    def activity(self, pairs, reset=False):
        old, new = zip(*pairs)
        first, last = self.evaluate(old), self.evaluate(new)
        def charge(a,b):
            return sum(self.fan[y]*(a[y]^b[y]).bit_count() for y in a)
        live = sum(r[8] for r in (new if self.a else old))
        active = sum(r[7].bit_count() for r in (new if self.a else old))
        count = len(old)
        if not self.a:
            total = charge(first,last)
            if reset:
                total += charge(self.evaluate([(0,)*9]),self.evaluate(old[:1]))
            if self.b:
                return [total, 2*count*self.regs,0]
            prev = sum(r[6] for r in old)
            root = sum(r[6] or r[8] for r in old)
            return [total, 2*(root + 16*active + self.k*live + 20*prev),2*(count+(self.k+2)*root)]
        mid = self.evaluate([r[:5] + (s[5],) + r[6:] for s,r in pairs])
        total = charge(first,mid) + charge(mid,last)
        # Each request drives two C input loads. Three internal signals and feedback also move.
        total += 8*count
        for label,y in self.ctl.items():
            if label=="u_tz":
                continue
            if label=="u_x":
                moves = 2*live
            elif label=="u_d0":
                moves = count+live
            elif label=="u_d1":
                moves = 2*count-live
            elif label=="u_t0" or label.startswith("u_zhold."):
                moves = count-live
            elif label=="u_t1" or label.startswith(("u_hold.","u_dly.")):
                moves = live
            else:
                moves = count
            total += self.fan[y]*moves
        flags = sum(r[8]!=s[8] for s,r in pairs)
        return [total, 40*live, 2*(flags+self.k*live+16*active)]


def word(values):
    return int.from_bytes(values,"little")


def metadata(a,b,k):
    return sum(1<<j for j in range(k) if (a>>(8*j))%256 and (b>>(8*j))%256)


def mac(a,b,k):
    return sum(x*y for x,y in zip(a.to_bytes(k,"little"),b.to_bytes(k,"little")))


def stream(k, sparse):
    gen = Random(20261226)
    result = []
    for _ in range(2000):
        a = [gen.randrange(1,256) for j in range(k)]
        b = [gen.randrange(1,256) for j in range(k)]
        if sparse:
            for i in range(k//4):
                for j in gen.sample(range(4),2):
                    b[4*i+j] = 0
        result.append((word(a),word(b)))
    total = sum(mac(*ab,k) for ab in result)
    multiple, tail = divmod(MOD+(-total)%MOD-1,255)
    vals = sorted([multiple//39 + (j < multiple%39) for j in range(39)])
    pad = [(1,tail+1)]+[(255,v) for v in vals]
    while pad:
        a,b = zip(*(pad.pop() if not sparse or j%4<2 else (1,0) for j in range(k)))
        result.append((word(a),word(b)))
    check(sum(mac(*ab,k) for ab in result)%MOD==0, "nonperiodic reference")
    return result


def workloads(k):
    gen = Random(20261226)
    def draw(what,lim):
        if what=="pairs":
            flags = []
            for _ in range(k//4):
                m = gen.choice((3,5,6,9,10,12))
                flags.extend(m>>j&1 for j in range(4))
        elif what=="block":
            flags = []
            for _ in range(k//4):
                flags.extend([gen.randrange(4)==0]*4)
        elif what:
            flags = [gen.randrange(100)>=what for _ in range(k)]
        else:
            flags = [True]*k
        return word(gen.randrange(1,lim+1) if on else 0 for on in flags)
    cases = [("dense",0,0), ("weights 2:4",0,"pairs")]
    cases.extend((f"ReLU {p}%",p,0) for p in (50,75,90))
    cases.extend((f"2:4 and ReLU {p}%",p,"pairs") for p in (50,75,90))
    cases += [("block 1x4 at 75%, ReLU 50%",50,"block"), ("4-bit, ReLU 75%",75,0)]
    for name,act,weight in cases:
        limit = 15 if name.startswith("4-bit") else 255
        yield name, [(draw(act,limit),draw(weight,limit)) for _ in range(4000)]


def advance(st, token, k):
    a,b = token
    ar,br,v,acc = st
    nz = metadata(a,b,k)
    for j in range(k):
        if nz & 1<<j:
            bits = 255<<(8*j)
            ar ^= (ar^a)&bits
            br ^= (br^b)&bits
    return ar,br,nz or v,(acc+mac(a,b,k))%MOD


def row(c, token, reg, after, previous, pending):
    nz = metadata(*token,c.k)
    inputs = after[:2] if c.tag else token
    if c.b:
        return inputs + previous + (0,pending,0,nz,int(bool(nz)))
    return inputs + reg[:3] + (reg[3] if c.a else pending, int(any(previous)), nz, int(bool(nz)))


def series(c, sequence, periodic=False):
    k = c.k
    zero = (0,0)
    idle = (0,0,0,0)
    if periodic:
        states = []
        for tok in sequence*2:
            idle = advance(idle,tok,k)
            states.append(idle)
        size = len(sequence)
        cache = {}
        for x,y,z in product((0,1),repeat=3):
            key = (x,y) if c.a else (x,y,z)
            if key in cache:
                yield 3-x-y-z,cache[key]
                continue
            pairs = []
            for j in range(size):
                idx = size+j-1
                prev = sequence[j-1] if x else zero
                now = sequence[j] if y else zero
                nxt = sequence[(j+y)%size] if z else zero
                pre = states[idx]
                post = states[idx+y]
                if c.a:
                    left = row(c,prev,pre,pre,zero,0)
                    right = row(c,now,post,post,zero,0)
                else:
                    left = row(c,now,pre,post,prev,states[idx-x][3])
                    right = row(c,nxt,post,states[size+(idx+y+z)%size],now,pre[3])
                pairs.append((left,right))
            cache[key] = c.activity(pairs)
            yield 3-x-y-z,cache[key]
    else:
        states = [(0,)*9] if c.a else []
        pending = 0
        prev = zero
        for tok in sequence+([] if c.a else [zero,zero]):
            after = advance(idle,tok,k)
            states.append(row(c,tok,after if c.a else idle,after,prev,pending))
            prev = tok if metadata(*tok,k) else (tok if c.b else zero)
            pending = idle[3]
            idle = after
        yield 0,c.activity(list(zip(states,states[1:])),True)


def charges(chips, raw, cost, tree):
    h,local,ff = COSTS[cost]
    result = []
    for chip,(data,edges,pulses) in zip(chips,raw):
        ref = chips[3+chip.tag] if chip.a else chip
        unit = Q(ref.cap,ref.regs)*tree*(local if chip.a else 1)
        result.append(data + edges*(ff+unit) + pulses*(1+unit+(0 if chip.a else h)))
    return result


def ratios(vals):
    return {pair:str(Q(vals[i], vals[j])) for pair,(i,j) in PAIRS.items()}


def sign(x):
    return int(x>0)-int(x<0)


def polynomial(diff):
    den = lcm(*(v.denominator for v in diff))
    v = [int(x*den) for x in diff]
    common = gcd(*v)
    check(common>0, "identically equal costs")
    return [x//common for x in v]


def bracket(poly):
    """Descartes subdivision on p=(lo+hi*u)/(1+u). All arithmetic is integral."""
    intervals = []
    def value(n,d):
        return sum(a*n**j*(d-n)**(3-j) for j,a in enumerate(poly))
    def descend(n,d):
        # Expand after substitution, clearing (d*(1+u))**3.
        co = [0,0,0,0]
        for j,c in enumerate(poly):
            p = [c]
            for i in range(3):
                a,b = (n,n+1) if i<j else (d-n,d-n-1)
                p = [a*x+b*y for x,y in zip(p+[0],[0]+p)]
            co = [x+y for x,y in zip(co,p)]
        flips = [sign(x) for x in co if x]
        variation = sum(a!=b for a,b in zip(flips,flips[1:]))
        if not variation:
            return
        if d == 1<<40:
            check(variation==1 and co[0]*co[3]<0, "ambiguous root")
            intervals.append([str(Q(n,d)),str(Q(n+1,d))])
            return
        check(value(2*n+1,2*d)!=0, "dyadic root requires explicit split")
        descend(2*n,2*d)
        descend(2*n+1,2*d)
    descend(0,1)
    first = next(sign(v) for v in poly if v)
    a,b = poly[0],poly[-1]
    return dict(polynomial=poly,roots=intervals,at_zero=sign(a),at_one=sign(b),
                sign=[first*(-1)**j for j in range(1+len(intervals))],
                clustered_tie=str(Q(a,a-b)) if a*b<0 else None)


def prior():
    ref = read("dualrail.json")
    check(len(ref)==4 and all(len(r)==21 for r in ref),"dual-rail source rows")
    out = {}
    for tree in CLOCKS:
        results = {"plain":[], "tag":[], "both_tag":[]}
        for row in ref:
            for key in results:
                pair = key=="both_tag"
                i = 16 if pair else 11
                cap = 867 if pair else 897
                refcost = sum(row[i:i+5])+row[i+4]+Q(cap*tree,3600)*sum(row[i+3:i+5])
                results[key].append(sum(row[1:3]) + (sum(row[4:6]) if key=="plain" else 0) - refcost)
        out[str(tree)] = {p:bracket(polynomial(d)) for p,d in results.items()}
    check(out["25"]["tag"]["polynomial"]==[178350732,353386820,174688741,-299299] and
          out["50"]["tag"]["polynomial"]==[83787984,165320048,81208741,-299299], "reference crossings")
    return out


def check_energy(chips,rep):
    k = chips[0].k
    equal(sorted(rep),sorted(["cells","load_and_sinks","models","workloads"]),"energy schema")
    equal(rep["cells"],{c.name:Counter(row[0] for row in c.g.values()) for c in chips},"area")
    equal(rep["load_and_sinks"],{c.name:[c.cap,c.regs] for c in chips},"loads")
    check(set(rep["models"])=={"dense","2:4"},"model names")
    for mode,record in rep["models"].items():
        seq = stream(k,mode=="2:4")
        periods = len(seq)
        coeff = {}
        for c in chips:
            sums = [[0,0,0] for _ in range(4)]
            for j,counts in series(c,seq,True):
                for u,w in enumerate(counts):
                    sums[j][u] += w
            coeff[c.name] = sums
        equal(coeff,record["coeff"],"weighted toggle coefficients "+mode)
        cross, sweep, ties = {},{},{}
        for option in COSTS:
            def matrix(tree):
                return list(zip(*(charges(chips,r,option,tree) for r in zip(*coeff.values()))))
            def per_slot(rows,q):
                return [sum(Q(a*q**i*(100-q)**(3-i),periods*100**3) for i,a in enumerate(row)) for row in rows]
            for tree in CLOCKS:
                costs = matrix(Q(tree,100))
                label = f"{option}/{tree}"
                cross[label] = {}
                for pair,(a,b) in PAIRS.items():
                    co = polynomial([x-y for x,y in zip(costs[a],costs[b])])
                    cross[label][pair] = bracket(co)
                if option in ("no local tree","equal leaf tree"):
                    for q in SPARSE:
                        vals = per_slot(costs,q)
                        sweep[f"{label}/{q}"] = {"per_tile":list(map(str,vals)),"ratio":ratios(vals)}
            if option in ("no local tree","equal leaf tree","half leaf tree"):
                lo,hi = matrix(0),matrix(1)
                for q in SPARSE+(100,):
                    v,w = per_slot(lo,q),per_slot(hi,q)
                    for pair,(a,b) in PAIRS.items():
                        gain = w[a]-v[a]-w[b]+v[b]
                        ties[f"{pair}/{option}/{q}"] = [str((v[b]-v[a])/gain) if gain else None,sign(gain)]
        equal(record,dict(coeff=coeff,period=periods,crossover=cross,sweep=sweep,tree_ties=ties),"sweep "+mode)
    want = {}
    for name,seq in workloads(k):
        raw = {c.name:next(series(c,seq))[1] for c in chips}
        ratio = {f"{s}/{t}":ratios(charges(chips,raw.values(),s,Q(t,100)))
                 for t in CLOCKS for s in ("no local tree","equal leaf tree")}
        want[name] = dict(raw=raw,ratio=ratio,tiles=len(seq),zero_tiles=sum(not mac(*token,k) for token in seq))
        equal(want[name],rep["workloads"][name],name+" samples")
    equal(want,rep["workloads"],"workload coverage")


def arithmetic(c):
    """Exercise every multiplier input pair in every mapped lane, rotating the pairs by lane."""
    vectors = tuple(range(65536))
    def planes(vals, width):
        buf = b"".join(x.to_bytes(width,"little") for x in vals)
        return [int(buf[j//8::width].translate(PLANES[j%8]),2) for j in range(8*width)]
    bits = planes(vectors,2)
    products = planes(((x&255)*(x>>8) for x in vectors),2)
    full = (1<<65536)-1
    state = {"0":0, "1":full}
    want = []
    for j in range(c.k):
        shift = j*719
        def rotate(x):
            return ((x<<shift)&full) | (x>>(65536-shift))
        pins = [rotate(v) for v in bits]
        state.update(zip(c.n["ar"][8*j:8*j+8],pins[:8]))
        state.update(zip(c.n["br"][8*j:8*j+8],pins[8:]))
        want.extend(rotate(v) for v in products)
    for t,p,y in c.order:
        if all(x in state for x in p):
            state[y] = logic(t,[state[x] for x in p],full)
    check([state[x] for x in c.n["p"]]==want,"exhaustive multiplier check")


def margins(c):
    n = c.n
    def endpoints(paths):
        return min(paths[d][0] for d in c.d), max(paths[d][1] for d in c.d)
    rows = []
    def limit(label, path, a, b):
        check(9*a >= 11*b, c.name+" "+label)
        rows.append(dict(constraint=label,line=path,early_arcs=b,late_arcs=a,least_late_arcs=(11*b+8)//9))
    if c.a:
        ctrl = c.lengths
        req, delay, guard, bypass = [ctrl[key] for key in ("u_nz","u_dly","u_hold","u_zhold")]
        path = c.paths({b:(0,0) for b in c.io["a"]+c.io["b"]+([] if not c.tag else n["nz"]+n["tnz"])})
        tile = path[n["tnz"][0]][1]
        lane = max(path[y][1] for y in n["nz"])
        lo,hi = endpoints(c.paths(dict.fromkeys(n["acc"],(0,0))))
        _,depth = endpoints(c.paths(dict.fromkeys(n["ar"]+n["br"],(3,3))|dict.fromkeys(n["v"],(2,2))))
        limit("request after flags (G1)","NZ",1+req,1+tile)
        limit("pulse fully open (G3)","N",delay,3)
        limit("ack after pulse closes (G4)","H",guard,3)
        limit("select setup (G1)","NZ",3+req,3+tile)
        limit("lane flags before enable (G1)","NZ",5+req,1+lane)
        limit("hold after live ack (G2)","H",guard+2,4)
        limit("select return after zero ack (G2)","HZ",bypass+2,3)
        limit("feedback quiet before ack","H",guard+1,hi+3)
        limit("capture setup (G3)","N",delay+2,depth+2)
        limit("accumulator hold",None,2+lo,2)
        limit("accumulator loop setup",None,guard+req+delay+6,hi+4)
    else:
        lo,hi = endpoints(c.paths(dict.fromkeys(n["acc"]+n["ar"]+n["br"]+n.get("v",[]),(0,0))))
        clk = 1 if c.b else 3
        limit("clocked sum setup",None,80+clk,clk+hi+2)
        limit("clocked sum hold",None,clk+lo+1,clk+1)
        limit("external input hold",None,9,clk+1)
        limit("external input setup",None,81,18)
        if not c.b:
            limit("leaf ICG hold",None,3,2)
            limit("root ICG hold",None,4,2)
            limit("ICG enable setup",None,81,5)
    return rows


def replay(c, proof):
    """Unit delay replay uses one entire vector of simultaneous outputs per time step."""
    w = proof["witness"]
    check(w["v0"]==w["v1"]==metadata(w["ar0"],w["br0"],c.k)==metadata(w["ar1"],w["br1"],c.k)
          ==(1<<c.k)-1 and 0<=w["acc"]<MOD, "dense transition")
    target = (mac(w["ar1"],w["br1"],c.k)+w["acc"])%MOD
    st = {"0":0,"1":1}
    def load(field,x):
        check(0<=x<1<<len(c.n[field]), "witness range")
        for j,b in enumerate(c.n[field]):
            st[b] = (x>>j)&1
    load("acc",w["acc"])
    for f in ("ar","br","v"):
        load(f,w[f+"0"])
    gates = []
    for t,p,y in c.order:
        if all(b in st for b in p):
            st[y] = logic(t,[st[b] for b in p],1)
            gates.append((t,p,y))
    wrong = []
    top = margins(c)[8]["early_arcs"]-2
    for tick in range(1,top+2):
        st.update({y:logic(t,[st[b] for b in p],1) for t,p,y in gates})
        if tick==3:
            load("ar",w["ar1"])
            load("br",w["br1"])
        word_in = sum(st[d]<<j for j,d in enumerate(c.d))
        if word_in!=target:
            wrong.append((tick,word_in^target))
    last,delta = wrong[-1]
    check(last+1==proof["exact_arrival"]==top-1 and proof["topological"]==top and
          last==proof["last_unsettled"] and delta>>proof["bit"]&1,"SAT witness replay")
    check(proof["sat"]==2 and proof["unsat"]==(2 if c.k==4 else 1),"critical query count")


def verify_formal(chips, report):
    labels = {"zero lanes add nothing"} | {f"product used by 60 lanes, b[7:4]={i}" for i in range(16)}
    nproof = 17
    for c in chips:
        rows = margins(c)
        equal(rows,report["contract"][c.name],c.name+" arc proof")
        tag = ["sum","sum, idle"]
        if not c.b:
            tag.append("sum, partial")
        if not c.tag and not c.b:
            tag += ["zero detect","zero detect, orthogonal"]
            nproof += 1
        step = "token step" if c.a else "step"
        tag.append(step)
        if not c.b:
            tag.append(step+", held")
        if c.a:
            tag += ["control induction","reset state","zero completion","run","no_g1","no_g2","no_g3"]
            replay(c,report["critical"][c.name])
        for r in rows:
            tag.extend([r["constraint"],r["constraint"]+", one arc short"])
        nproof += 2+int(c.a)+len(rows)
        labels.update(c.name+" "+s for s in tag)
    equal(sorted(labels),sorted(report["names"]),"missing or duplicate SAT task")
    equal(report["obligations"],dict(proved=nproof,witnessed=len(labels)),"proof accounting")
    check(set(report["critical"])=={c.name for c in chips if c.a} and set(report["contract"])==set(NAMES)
          and report["distinct_multipliers"]==1 and report["total_sat_queries"]==nproof+len(labels)+14,"formal coverage")


def verify_trials(chips, st):
    check(set(st)=={"campaign","glitch_energy","bounds","mutations","faults","latency","crosscheck"},"trial schema")
    a,b = chips[:2]
    for c in chips:
        row = st["crosscheck"][c.name]
        check(row["settled"]==row["expected"] and row["with_glitches"][0]>=row["settled"][0]>0,"event crosscheck")
    for c in (a,b):
        r = st["campaign"][c.name]
        z = 2808 if c.k==4 else 2988
        check(r["runs"]==72 and r["tokens"]==7200 and r["zero"]==z and r["live"]==7200-z and
              r["events"]>7200*1000 and r["faults"]==r["zero_activity"]==0,"campaign")
        lines = c.lengths
        equal(st["latency"][c.name],dict(live=lines["u_nz"]+lines["u_dly"]+lines["u_hold"]+4,
              zero=lines["u_nz"]+lines["u_zhold"]+4),"handshake latency")
        r = st["mutations"][c.name]
        subs = {"BUF":3,"NOT":3,"C2":8,"MUX":5,"DLAT":6,"DFFN":5}
        n = sum(subs.get(t,7) for t,_,_,_ in c.g.values())
        check(n==r["injected"]==r["killed"]==sum(r["by"].values()) and not r["alive"] and
              min(r["by"].values())>0 and r["by"]["sum"]>n*4//5 and "ok" not in r["by"],"mutation coverage")
    f = st["faults"]
    check(len(f)==21 and all(x and x not in ("ok","runaway") for x in f.values()),"negative controls")
    for c in (a,b):
        for label,cause in (("setup minus one tick","timing_violation"),("arrival minus one tick","accumulator_value"),
                            ("early return","unsettled_at_ack"),("u_ack from u_t1","premature_ack")):
            check(f[c.name+" "+label]==cause,"timing injection")
    for c in chips[3:]:
        check(f[c.name+" ICG hold"]=="timing_violation","ICG mutation")
    bound = st["bounds"]
    index = 49 if a.k==4 else 57
    check(bound["unit"][str(index)]=="clean" and bound["unit"][str(index-1)]=="setup_violation" and
          bound["unit"][str(index-2)]=="accumulator_value" and bound["corner"][str(b.lengths["u_dly"])]=="clean" and
          bound["one_slow_arc"]["99000"]==([365,400] if a.k==4 else [362,400]), "delay evidence")
    g = st["glitch_energy"]
    expected = {}
    for label in ("dense","weights 2:4","ReLU 75%","2:4 and ReLU 90%","block 1x4 at 75%, ReLU 50%"):
        raw = [g["raw"][c.name][label] for c in chips]
        for cost in ("no local tree","equal leaf tree"):
            for t in CLOCKS:
                expected[f"{label}/{cost}/{t}"] = ratios(charges(chips,raw,cost,Q(t,100)))
    equal(g["ratio"],expected,"glitch energies")


def fail_if_accepted(test,label):
    try:
        test()
    except ValueError:
        return
    raise ValueError("accepted mutation "+label)


def negatives(c, formal):
    """Independent structural substitutions against decoded Yosys cells, then edit actual pins and bounds."""
    choices = {
        "NOT":["BUF"], "BUF":["NOT"], "MUX":["MUXSWAP","BUF","PASSB"],
        "C2":["AND","OR","XOR","XNOR","BUF","PASSB"],
        "DLAT":["LAT_OPEN","LAT_SHUT","LAT_NEG","INVQ_LAT"],
        "DFFN":["DFF","FF_HOLD","INVQ_FFN"], "DFF":["DFFN","FF_HOLD","INVQ_FF"],
        "ICG":["BUF","PASSB","AND"]}
    binary = ["AND","OR","XOR","NAND","NOR","XNOR"]
    count = 0
    for y,actual in c.g.items():
        t = actual[0]
        subs = choices[t] if t in choices else [v for v in binary if v!=t]
        for sub in subs+["ZERO","ONE"]:
            candidate = [sub,*actual[1:]]
            fail_if_accepted(lambda: equal(candidate,c.g[y],"cell"),t)
            count += 1
    if not c.a:
        return count,0,0
    check(count>0, "no cell changes")
    bad = 0
    for key in ("u_join","u_ack","u_t1","u_t0","u_x","u_d0","u_d1","u_tz"):
        pins = c.g[c.ctl[key]][2]
        for i,old in enumerate(pins):
            pins[i] = "0"
            fail_if_accepted(c.wiring,key)
            pins[i] = old
            bad += 1
    port = c.io["ack_b"]
    org = port[0]
    port[0] = c.ctl["u_t1"]
    fail_if_accepted(c.wiring,"split acknowledgements")
    port[0] = org
    c.wiring()
    bad += 1
    ctrl = dict(c.lengths)
    for path in ctrl:
        c.lengths[path] = 0
        fail_if_accepted(lambda: margins(c),path)
        c.lengths[path] = ctrl[path]
    timing = len(ctrl)
    rows = margins(c)
    for j in range(len(rows)):
        corrupted = [dict(r) for r in formal["contract"][c.name]]
        corrupted[j]["late_arcs"] = rows[j]["least_late_arcs"]-1
        fail_if_accepted(lambda: equal(rows,corrupted,"bounds"),"one arc")
        timing += 1
    return count,bad,timing


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--unpinned","--no-pins",action="store_true",help="skip only the manifest")
    group.add_argument("--pinned",action="store_true",help="require the manifest (default)")
    opt = parser.parse_args()
    seal(not opt.unpinned)
    with ThreadPoolExecutor(min(4,max(1,int(os.getenv("ASYNCTILE_JOBS","4"))))) as pool:
        chips = list(pool.map(mapping,NAMES))
    check({p.name for p in (ROOT/"netlists").iterdir()}=={t+".json" for t in NAMES},"netlist set")
    formal,st,energy = [read(f+".json") for f in ("FORMAL","STRESS","ENERGY")]
    for c in chips:
        arithmetic(c)
    verify_formal(chips,formal)
    check(set(energy)=={"4","8","dual_rail"} and set(st)=={"4","8"},"report coverage")
    equal(prior(),energy["dual_rail"],"dual-rail comparison")
    neg = [negatives(c,formal) for c in chips]
    n,proto,timing = [sum(x) for x in zip(*neg)]
    print("Structural mutations rejected", n, "including async",sum(r[0] for r,c in zip(neg,chips) if c.a),
          "plus protocol",proto,"and timing",timing,flush=True)
    for sub in (chips[:5],chips[5:]):
        k = str(sub[0].k)
        verify_trials(sub,st[k])
        check_energy(sub,energy[k])
        print("K =",k,"checked",*(len(c.g) for c in sub),flush=True)
    print("PASS", "unpinned" if opt.unpinned else "pinned", "SAT queries",formal["total_sat_queries"])


if __name__=="__main__":
    main()
