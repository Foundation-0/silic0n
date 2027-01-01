"""Exact stationary activity of the mapped circuits. No floating point in the accounting."""
from collections import Counter
from fractions import Fraction as F
from graphlib import TopologicalSorter
from itertools import product
from random import Random
import json
import os

RATES = (0,25,50,75,85,90,95,99)
N = 2000


def logic(t,x,full):
    a=x[0]
    b=x[-1]
    if t=="MUX":
        return (a & ~b) | (x[1]&b)
    return {"XOR":a^b,"XNOR":full^(a^b),"NOT":full^a,"OR":a|b,
            "AND":a&b,"NAND":full^(a&b),"NOR":full^(a|b),"BUF":a}[t]


def di_cost(net,ops,settle):
    """Dual return-to-zero transitions. Expand each C decision for settled activity only."""
    activity,_=settle(net,ops)
    full=(1<<len(ops))-1
    load=Counter(b for _,pins,_ in net["cells"] for b in pins)
    load.update(b for p,(d,bits) in net["ports"].items() if d=="output" for b in bits)
    total=sum(load[b]*bits.bit_count() for b,bits in activity.items())
    raw=sum(bits.bit_count() for bits in activity.values())
    inner=0
    # C input pins have two primitive loads each and q has an internal feedback sink.
    if net["c2_cells"] != [["NAND",[2,4],5],["OR",[2,4],6],["NAND",[3,6],7],["NAND",[5,7],4]]:
        raise ValueError("C characterization changed")
    for t,pins,q in net["cells"]:
        if t!="c2":
            continue
        a,b=map(activity.get,pins)
        # internal NAND(a,b), OR(a,b), NAND(q,a|b) each drive one pin
        qa=activity[q].bit_count()
        inner+=a.bit_count()+b.bit_count()+qa+2*qa+(a|b).bit_count()
    return (2*raw,2*total,2*inner)


class Sync:
    def __init__(self,nl):
        self.ports={p:bits for p,(_,bits) in nl["ports"].items()}
        self.reg=nl["regs"]
        self.ff={y:ins for t,ins,y in nl["cells"] if t=="DFF"}
        self.icg={y:ins for t,ins,y in nl["cells"] if t=="ICG"}
        self.comb={y:(t,ins) for t,ins,y in nl["cells"] if t not in ("DFF","ICG")}
        self.clock=self.ports["clk"][0]
        self.ckload=Counter(ck for d,ck in self.ff.values())
        self.icload=Counter(ck for ck,e in self.icg.values())
        self.load=Counter(b for t,ins in self.comb.values() for b in ins)
        self.load.update(d for d,ck in self.ff.values())
        self.load.update(e for ck,e in self.icg.values())
        self.load.update(self.ports["acc"])
        self.cap=sum(self.load.values())
        self.pins=len(self.ff)+len(self.icg)
        self.order=list(TopologicalSorter({y:[b for b in ins if b in self.comb]
                                          for y,(t,ins) in self.comb.items()}).static_order())
        depth={}
        for y in self.order:
            depth[y]=1+max(depth.get(b,0) for b in self.comb[y][1])
        self.depth=max(depth.values())
        self.gated="en" in self.reg
        self.flag="nz" in self.ports
        if set(self.ff)!={b for bits in self.reg.values() for b in bits} or self.reg["acc"]!=self.ports["acc"]:
            raise ValueError("state mismatch")

    def evaluate(self,rows):
        # rows = a,b,nz,ar,br,en,acc at the end of the low clock phase
        full=(1<<len(rows))-1
        v={"0":0,"1":full}
        for name,words in zip(("a","b","nz","ar","br","en","acc"),zip(*rows)):
            bits=self.reg.get(name,self.ports.get(name,[]))
            for j,b in enumerate(bits):
                v[b]=int("".join(str(w>>j&1) for w in reversed(words)),2)
        for y in self.order:
            t,ins=self.comb[y]
            v[y]=logic(t,[v[b] for b in ins],full)
        return v

    def count(self,before,after):
        v,w=self.evaluate(before),self.evaluate(after)
        enables={self.clock:(1<<len(before))-1}
        def pulses(b):
            if b not in enables:
                parent,en=self.icg[b]
                enables[b]=pulses(parent)&v[en]
            return enables[b]
        for y,(d,ck) in self.ff.items():
            if (v[y]^((v[d]^v[y])&pulses(ck)))!=w[y]:
                raise ValueError("bad register update")
        ck,icg=[2*sum(f*pulses(b).bit_count() for b,f in load.items())
                for load in (self.ckload,self.icload)]
        def weight(bits):
            return sum(self.load[b]*(v[b]^w[b]).bit_count() for b in bits)
        return (weight(self.comb),weight(self.ff),weight(set(self.load)-set(self.ff)-set(self.comb)),ck,icg)

    def cost(self,m,r,h):
        comb,ff,external,ck,icg=m
        return comb+ff+external+ck+icg+h*icg+r*self.cap*(ck+icg)/self.pins


def rows(net,k,pairs,sums,x,y,z):
    # k is the index of the next nonzero pair. x,y,z are previous, current, next valid flags.
    def state(i,prev,now):
        a,b=pairs[i if now else i-1] if now or net.flag else (0,0)
        ar,br=pairs[i-1] if prev or net.gated else (0,0)
        return a,b,now,ar,br,prev,(sums[i]-prev*ar*br)&65535
    return state(k,x,y),state((k+y)%len(pairs),y,z)


def stream(pairs):
    # Append at most three pairs to close the accumulator exactly.
    pairs=pairs[:]
    correction=(-sum(a*b for a,b in pairs))%65536
    while correction:
        a=min(255,correction)
        b=min(255,correction//a)
        pairs.append((a,b))
        correction-=a*b
    sums=[0]
    for a,b in pairs:
        sums.append((sums[-1]+a*b)&65535)
    if sums.pop()!=0:
        raise ValueError("nonperiodic")
    return pairs,sums


def add(a,b):
    return tuple(x+y for x,y in zip(a,b))


def crossover(coeff):
    """coeff[i] multiplies p^i (1-p)^(3-i). Descartes after u=p/(1-p)."""
    import math
    den=math.lcm(*(x.denominator for x in coeff))
    c=[int(x*den) for x in coeff]
    g=math.gcd(*c)
    if not g:
        return {"tie":True}
    c=[x//g for x in c]
    signs=[x>0 for x in c if x]
    result={"polynomial":c,"at_one":(c[-1]>0)-(c[-1]<0)}
    changes=sum(x!=y for x,y in zip(signs,signs[1:]))
    if changes==0:
        result["interior"]="loss" if signs[0] else "win"
    elif changes==1 and signs[0]:
        lo,hi=0,10**12
        while hi-lo>1:
            m=(lo+hi)//2
            if sum(x*m**i*(10**12-m)**(3-i) for i,x in enumerate(c))>0:
                lo=m
            else:
                hi=m
        result["root_trillionths"]=[lo,hi]
    else:
        raise ValueError(("unresolved root count",c))
    return result


def measure(y):
    def read(top):
        with open(os.path.join(y.NETDIR,top+".json")) as f:
            return json.load(f)
    di,enc=map(read,y.DI)
    sync=list(map(Sync,map(read,y.SYNC)))
    rng=Random(20261226)
    def active(n,limit):
        return stream([(rng.randint(1,limit),rng.randint(1,limit)) for _ in range(n)])
    def di_parts(ops):
        return di_cost(di,ops,y.settle)+di_cost(enc,ops,y.settle)
    def costs(m,r,h):
        d=m[1]+m[2]
        e=d+m[4]+m[5]
        return (e,d)+tuple(s.cost(m[6+5*j:11+5*j],r,h) for j,s in enumerate(sync))
    def compare(costs):
        e,d,b,g,f=costs
        return [e-b,e-g,d-b,d-f]
    def table(raw):
        result={}
        for ri in (0,25,50):
            for h in (0,1,2):
                e,d,b,g,f=costs(raw,F(ri,100),h)
                result[f"{ri}/{h}"]=[str(x) for x in (e,d,b,g,f,e/b,e/g,d/b,d/f)]
        return result
    report={"sync_cap_pins_depth":[[s.cap,s.pins,s.depth] for s in sync]}
    pairs,sums=active(N,255)
    size=len(pairs)
    report["period"]=size
    ops=[(a,b,c,y.tag_of(a,b)) for (a,b),c in zip(pairs,sums)]
    ds=[di_parts([(0,0,0,0)])*1,di_parts(ops)]
    ds[0]=tuple(size*x for x in ds[0])
    coeff=[(0,)*21 for _ in range(4)]
    for x,v,z in product((0,1),repeat=3):
        data=ds[v]
        for s in sync:
            before,after=zip(*(rows(s,k,pairs,sums,x,v,z) for k in range(size)))
            data+=s.count(before,after)
        i=3-x-v-z
        coeff[i]=add(coeff[i],data)
    report["coeff"]=coeff
    report["thresholds"]={}
    for ri in (0,25,50):
        for h in (0,1,2):
            diff=[compare(costs(m,F(ri,100),h)) for m in coeff]
            report["thresholds"][f"{ri}/{h}"]=[crossover(col) for col in zip(*diff)]
    report["sweep"]={}
    for rate in RATES:
        p=F(rate,100)
        m=[sum(x*p**i*(1-p)**(3-i) for i,x in enumerate(col))/size for col in zip(*coeff)]
        report["sweep"][str(rate)]=table(m)
    for name,limit,mode in [("small",15,0),("quantized",15,1),("sensor",63,2)]:
        pairs,sums=active(500 if mode else N,limit)
        # Zero-product slots can still change the weight input.
        trace=[]
        for i,(a,b) in enumerate(pairs):
            trace.append((i,a,b))
            gap=0 if not mode else (rng.randrange(7) if mode==1 else 72 if i%8==7 else 0)
            for _ in range(gap):
                trace.append(((i+1)%len(pairs),0,rng.randint(1,15) if mode==1 else 0))
        data=di_parts([(a,b,sums[k],y.tag_of(a,b)) for k,a,b in trace])
        for s in sync:
            states=[]
            for i,(k,a,b) in enumerate(trace):
                x=int(bool(trace[i-1][1]))
                v=int(bool(a))
                state=rows(s,k,pairs,sums,x,v,0)[0]
                if not s.gated:
                    state=state[:3]+trace[i-1][1:]+state[5:]
                states.append(state if s.flag else (a,b)+state[2:])
            data+=s.count(states,states[1:]+states[:1])
        report[name]={"slots":len(trace),"active":len(pairs),"total":data,
                      "table":table([F(x,len(trace)) for x in data])}
    return report
