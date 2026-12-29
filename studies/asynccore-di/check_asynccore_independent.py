#!/usr/bin/env python3
"""Independent, deterministic gate and point-to-point event checks on published JSON."""
from collections import Counter
from graphlib import TopologicalSorter
from heapq import heappop, heappush
import json
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parent / "netlists"


def read(name):
    with (ROOT / (name + ".json")).open() as src:
        obj = json.load(src)
    return obj, obj["modules"][obj["top"]]


def number(x):
    if type(x) is int:
        return x
    if x in ("0", "1"):
        return int(x)
    raise ValueError("nonbinary connection")


# Index by A + 2 B + 4 S, or by a + 2 b + 4 rst_n. A pair indexes old output.
TABLE = {"AND": "0001", "OR": "0111", "NAND": "1110", "NOR": "1000",
         "XOR": "0110", "XNOR": "1001", "NOT": "10", "BUF": "01", "MUX": "01010011"}
LUT = {k: (bytes(map(int,v)),)*2 for k,v in TABLE.items()}
for kind, prefix in (("c2",""), ("c2r","0000"), ("c2s","1111")):
    LUT[kind] = tuple(bytes(map(int,prefix+v)) for v in ("0001","0111"))


def unpack(cell):
    kind = cell["type"].strip("$_")
    p = {key:number(v[0]) for key,v in cell["connections"].items()}
    if kind.startswith("DFF"):
        return kind, p["Q"], p
    names = ("a","b","rst_n") if kind.startswith("c2") else ("A","B","S")
    return kind, p.get("Y",p.get("q")), [p[k] for k in names if k in p]


def encoded(n, size):
    return [int((n >> (2*(j//4)) & 3) == j%4) for j in range(size)]


def rail_word(port, n):
    return dict(zip(port, encoded(n,len(port))))


def binary(port, n):
    return {b:n >> i & 1 for i,b in enumerate(port)}


class Fault(ValueError):
    """A protocol, arithmetic or transition discrepancy, never an infrastructure error."""


class Circuit:
    def __init__(self, key):
        data, m = read(key)
        self.key = key
        self.port = {n:list(map(number,p["bits"])) for n,p in m["ports"].items()}
        self.nets = m["nets"]
        self.pi = [b for n,p in m["ports"].items() if p["direction"]=="input" for b in self.port[n]]
        self.ff = {}
        self.gate = {}
        self.ids = {}
        taps = set()
        for label, cell in sorted(m["cells"].items(),key=lambda p:int(p[0][1:])):
            k,y,ins = unpack(cell)
            if y in self.gate or y in self.pi or y in self.ff:
                raise ValueError("driver conflict")
            if k.startswith("DFF"):
                self.ff[y] = ins
            else:
                self.gate[y] = (k,ins)
                self.ids[y] = label
                if k=="BUF" and data.get("pin_receipts"):
                    taps.add(y)
        size = 1+max([*self.gate,*self.pi,*self.ff])
        self.size = size
        self.fan = [[] for _ in range(size)]
        self.fn = [None]*size
        self.category = [0]*size
        self.state = bytearray(size)
        self.state[1] = 1
        self.mask = bytearray(size)
        self.target = bytearray(size)
        self.tokens = [0]*size
        first = min((int(self.ids[y][1:]) for y in taps),default=0)
        edges = 0
        for y,(k,ins) in self.gate.items():
            self.fn[y] = LUT[k]
            self.category[y] = 2 if k.startswith("c2") else 1
            for j,b in enumerate(ins):
                if b>1 and b not in self.pi and b not in self.ff and b not in self.gate:
                    raise ValueError("floating pin")
                local = b in taps and k=="c2" and int(self.ids[y][1:])<first
                edges += 1
                self.fan[b].append((y,1<<j,0 if local else edges))
        for b in taps:
            if len(self.fan[b])!=2 or sum(e==0 for y,w,e in self.fan[b])!=1:
                raise ValueError("unpaired receipt")
        self.taps = taps
        self.done = self.port.get("done",[-1])[0]
        self.events = []
        self.t = self.serial = 0
        self.override = {}
        self.count = [0]*3
        self.ring = "in_ack" in self.port
        if self.ring:
            for y,(k,ins) in self.gate.items():
                self.state[y] = int(k=="c2s")
            for _ in range(size):
                before = self.state[:]
                for y,(k,ins) in self.gate.items():
                    self.eval_init(y,ins)
                if self.state == before:
                    break
            else:
                raise ValueError("reset failed to settle")
        else:
            graph = {y:ins for y,(k,ins) in self.gate.items()}
            depth = {}
            order = list(TopologicalSorter(graph).static_order())
            for y in order:
                depth[y] = max((1+depth[b] for b in graph.get(y,[])),default=0)
                if y in graph:
                    self.eval_init(y,graph[y])
            if (data.get("pin_receipts") or self.ff) and max(depth.values())!=data["depth"]:
                raise ValueError("depth mismatch")
            self.order = [y for y in order if y in graph]
        self.null = self.state[:]
        self.target[:] = self.state
        self.zero_mask = self.mask[:]
        self.profile(0,0)

    def eval_init(self,y,ins):
        a = sum(self.state[b]<<j for j,b in enumerate(ins))
        self.mask[y] = a
        self.state[y] = self.fn[y][self.state[y]][a]

    def profile(self, mode, seed):
        self.gd,self.wd = PROFILES[mode]
        self.offset = (seed*31847)&65535
        self.stride = (seed*14+1)&65535

    def push(self,t,y,v):
        self.serial += 1
        heappush(self.events,(t,self.serial,y,v,0,0))

    def drive(self,d,skew=False):
        for y,v in d.items():
            if v!=self.state[y]:
                lag = self.wd[(y*self.stride+self.offset)&65535] if skew else 0
                self.push(self.t+lag,y,v)

    def run(self,watch=None,phase=None,transactions=1):
        # Positive w is a bit in a receiver's pin vector. w=0 means a driver event.
        # Each branch has fixed transport delay during a phase. Gates are inertial.
        heap,mask,fn,s,fan = self.events,self.mask,self.fn,self.state,self.fan
        target,tokens,category = self.target,self.tokens,self.category
        gd,wd,off,mul = self.gd,self.wd,self.offset,self.stride
        seen = set()
        observed = None
        steps = 0
        while heap:
            t,_,y,v,w,token = heappop(heap)
            self.t=t
            steps += 1
            if steps>250000*transactions:
                raise ValueError("event limit exceeded")
            if w:
                mask[y] = mask[y] | w if v else mask[y] & ~w
                want = fn[y][s[y]][mask[y]]
                if want!=target[y]:
                    if phase is not None and target[y]!=s[y]:
                        raise Fault("withdrawn excitation")
                    tokens[y] += 1
                    target[y] = want
                    if want!=s[y]:
                        self.serial += 1
                        heappush(heap,(t+gd[(y*mul+off)&65535],self.serial,y,want,0,tokens[y]))
                continue
            if token and tokens[y]!=token:
                continue
            if s[y]==v:
                continue
            if phase is not None:
                if y in seen or (v ^ self.null[y])!=phase:
                    raise Fault("nonmonotone transition")
                seen.add(y)
            s[y]=v
            self.count[category[y]]+=1
            if y==self.done:
                observed=t
                if phase is not None and (v!=phase or heap):
                    raise Fault("early DATA" if v else "early spacer")
            for z,p,e in fan[y]:
                delay = wd[(e*mul+off+31111)&65535] if e else 0
                if self.override:
                    delay = self.override.get((y,z,p),delay)
                self.serial+=1
                heappush(heap,(t+delay,self.serial,z,v,p,0))
            if watch is not None:
                watch(y,v,t)
        if phase is not None and observed is None:
            raise Fault("no completion")
        return observed

    def compare(self,d):
        if any(self.state[b]!=v for b,v in d.items()):
            raise Fault("wrong rail or value")

    def vector(self,a,b,acc=0):
        p = self.port
        x = rail_word(p["a"],a) | rail_word(p["b"],b)
        if "acc_next" in p:
            x.update(rail_word(p["acc"],acc))
            expected = rail_word(p["acc_next"],(acc+a*b)&65535)
        else:
            co = (a+b) >> (len(p["a"])//2)
            expected = rail_word(p["s"],a+b) | dict(zip(p["cout"],[1-co,co]))
        return x,expected

    def cycle(self,a,b,acc,mode,seed):
        x,result = self.vector(a,b,acc)
        times=[]
        for phase in (1,0):
            self.profile(mode,seed*2+phase)
            start = self.t
            self.drive(x if phase else dict.fromkeys(x,0),True)
            self.run(phase=phase)
            times.append(self.t-start)
            if phase:
                self.compare(result)
            elif self.state!=self.null or self.mask!=self.zero_mask or any(self.state[y] for y in result):
                raise Fault("incomplete reset")
        return times


def profiles():
    r = Random(8549)
    def sample(lo,hi):
        return bytes(r.randrange(lo,hi+1) for _ in range(65536))
    unit = bytes([1])*65536
    spread = bytes(100 if r.getrandbits(1) else 1 for _ in range(65536))
    return [(unit,unit),(sample(1,5),sample(1,5)),(sample(1,100),sample(1,100)),
            (unit,spread),(spread,spread),(unit,bytes(65536))]


PROFILES = profiles()


def stress(key,n,start):
    net = Circuit(key)
    certify_basis(net)
    r = Random(711+len(net.pi)+start)
    w = len(net.port["a"])//2
    stats = {}
    for i in range(start,start+n):
        a,b,c = r.getrandbits(w),r.getrandbits(w),r.getrandbits(16)
        mode = (1,2,3,4)[i%4]
        try:
            durations = wave(net,a,b,c,mode,i)
            if i%1000<32 and tuple(net.cycle(a,b,c,mode,i))!=durations:
                raise ValueError("event engines disagree")
        except Fault as exc:
            raise ValueError((key,i,a,b,c,mode,str(exc))) from exc
        s = stats.setdefault(mode,[0,0,0,0,0])
        s[0]+=1
        for j,t in enumerate(durations):
            s[1+j]+=t
            s[3+j]=max(s[3+j],t)
    return stats


def old_witness():
    # Minimize one constant branch delay. Start the next phase immediately at done.
    net = Circuit("di_cca8_local")
    a,b = net.port["a"][0],net.port["b"][1]
    y, = [z for z,(k,d) in net.gate.items() if k=="c2" and d==[a,b]]
    first_late = None
    for delay in range(1,101):
        c = Circuit("di_cca8_local")
        c.override[a,y,1]=delay
        times=[]
        x,_ = c.vector(0,0)
        u,exp = c.vector(1,1)
        def observe(z,v,t):
            if z==c.done:
                times.append(t)
                if len(times)==1:
                    c.drive(dict.fromkeys(x,0))
                elif len(times)==2:
                    if c.mask[y]&1 or any(e[2]==y and e[4]==1 for e in c.events):
                        late.append(t)
                    c.drive(u)
                elif len(times)==3:
                    c.compare(exp)
        late=[]
        c.drive(x)
        try:
            c.run(observe)
            c.compare(exp)
            if len(times)!=3:
                raise Fault("deadlock")
        except Fault as exc:
            return dict(pin=net.ids[y]+".a",first_dirty_reset=first_late or delay,
                        first_bad_result=delay,done=times,failure=str(exc))
        if late and first_late is None:
            first_late=delay
    raise ValueError("failed to reproduce skew")


def stage(key,count,mode,seed,inputs=None):
    c = Circuit(key)
    r = Random(seed)
    c.profile(mode,seed)
    p = c.port
    valid,ack,back = (p[k][0] for k in ("acc_valid","in_ack","acc_ack"))
    c.drive({p["rst_n"][0]:1})
    c.run()
    c.count = [0]*3
    if inputs is None:
        inputs = [(r.randrange(256),r.randrange(256)) for i in range(count)]
    sent=got=consumed=acc=0
    def send():
        nonlocal sent
        a,b = inputs[sent]
        sent+=1
        c.drive(rail_word(p["a"],a)|rail_word(p["b"],b),True)
    def peer(y,v,t):
        nonlocal got,acc,consumed
        if y==ack:
            if v:
                c.drive(dict.fromkeys(p["a"]+p["b"],0),True)
            elif sent<count:
                send()
        if y==valid:
            if c.state[back]==v:
                raise Fault("consumer overrun")
            if v:
                if got>=sent:
                    raise Fault("extra output")
                a,b=inputs[got]
                got+=1
                acc=(acc+a*b)&65535
                c.compare(rail_word(p["acc"],acc))
            else:
                c.compare(dict.fromkeys(p["acc"],0))
                consumed+=1
            c.push(t+1+r.randrange(250),back,v)
        if y in p["acc"] and c.state[valid] and not c.state[back]:
            raise Fault("unstable under backpressure")
    send()
    c.run(peer,transactions=count)
    if (sent,got,consumed)!=(count,)*3 or any(c.state[y] for y in (ack,valid,back)):
        raise Fault("ring deadlock")
    return c.count


def mutants():
    result={}
    files=sorted((ROOT/"mutants").glob("*.json"))
    if len(files)!=20:
        raise ValueError("missing controls")
    for path in files:
        key="mutants/"+path.stem
        r=Random(542)
        try:
            if path.stem.startswith("stage"):
                for i in range(12):
                    stage(key,12,5,i)
            else:
                c=Circuit(key)
                cases=[(0,0,0),(8,3,4),(0,0,1),(255,255,65535),(3,5,4),
                       (8,0,0),(2,0,0),(12,0,0),(8,1,4),(255,1,0)]
                for i in range(256):
                    a,b,acc=cases[i%len(cases)] if i%16<len(cases) else (r.randrange(256),r.randrange(256),r.randrange(65536))
                    # Wire-free controls isolate the RTL fault from pre-repair wire skew.
                    c.profile(5,i)
                    if i:
                        c.gd=PROFILES[2][0]
                        c.offset=i*971&65535
                        c.stride=2*i+1
                    x,gold=c.vector(a,b,acc)
                    for v in (1,0):
                        if 1<=i<=64:
                            # Hold a single terminal rail or input late on an otherwise fast path.
                            y=list(gold)[(i-1)%len(gold)]
                            delays=bytearray(PROFILES[0][0])
                            delays[(y*c.stride+c.offset)&65535]=100
                            c.gd=delays
                        if i in (1,5,8):
                            delays=bytearray(PROFILES[0][0])
                            for y in c.nets.get("d3" if i==8 else "u.dig[1].add.r",[]):
                                if type(y) is int:
                                    delays[(y*c.stride+c.offset)&65535]=100
                            c.gd=delays
                        if i==5 and v:
                            for y,val in x.items():
                                if val: c.push(c.t+(100 if y in c.port["a"][12:] else 1),y,1)
                        elif i==1 and not v:
                            for y,val in x.items():
                                if val: c.push(c.t+(100 if y in c.port.get("acc",[])[4:8] else 1),y,0)
                        else:
                            c.drive(x if v else dict.fromkeys(x,0))
                        c.run(phase=v)
                        c.compare(gold if v else dict.fromkeys(gold,0))
                        if not v and c.state!=c.null:
                            raise Fault("dirty reset")
        except Fault as exc:
            result[path.stem]=[i,str(exc)]
        else:
            raise ValueError("survivor "+key)
    return result


def chain(a,b,d):
    longest = current = 1
    for j in range(1,d):
        current = current+1 if ((a^b)>>(2*j))&3==3 else 1
        longest=max(longest,current)
    return longest


def uniform(d):
    # Count all pairs by current and maximum carry dependence in radix four.
    dist={(1,1):16}
    for _ in range(1,d):
        nxt=Counter()
        for (length,high),n in dist.items():
            nxt[1,high]+=12*n
            nxt[length+1,max(length+1,high)]+=4*n
        dist=nxt
    hist=Counter()
    for (_,high),n in dist.items():
        hist[high]+=n
    return hist


def workload(label,n,w=8):
    r=Random(329+w)
    for _ in range(n):
        if label=="uniform":
            yield r.getrandbits(w),r.getrandbits(w)
        elif label=="small":
            yield tuple(min(255,abs(round(r.gauss(0,4)))) for _ in range(2))
        elif label=="sparse":
            yield tuple(0 if r.randrange(4) else r.randrange(1,16) for _ in range(2))
        else:
            raise ValueError(label)


def packed_time(c, pairs):
    # One bit per trial. Directly evaluate all active propagation wavefronts.
    size=len(pairs)
    allbits=(1<<size)-1
    def pack(pred):
        return int("".join(map(pred,pairs)),2)
    words=[0]*c.size
    for j,p in enumerate(("a","b")):
        for i,y in enumerate(c.port[p]):
            words[y]=pack(lambda pair: "1" if (pair[j]>>(2*(i//4))&3)==i%4 else "0")
    # Deviation from NULL. On these adders every ordinary reader is disjoint OR
    # in deviation coordinates, each C is AND on DATA arrival.
    certify_basis(c)
    hist={}
    for t in range(1,200):
        new=words[:]
        for y,(k,ins) in c.gate.items():
            if k=="c2":
                new[y]=words[ins[0]]&words[ins[1]]
            elif len(ins)==1:
                new[y]=words[ins[0]]
            else:
                new[y]=words[ins[0]]|words[ins[1]]
        arrivals=(new[c.done]^words[c.done]).bit_count()
        if arrivals:
            hist[t]=arrivals
        words=new
        if words[c.done]==allbits:
            break
    else:
        raise ValueError("packed completion timeout")
    for i,y in enumerate(c.port["s"]):
        if words[y]!=pack(lambda ab:"1" if (sum(ab)>>(2*(i//4))&3)==i%4 else "0"):
            raise ValueError("packed sum mismatch")
    for i,y in enumerate(c.port["cout"]):
        if words[y]!=pack(lambda ab:"1" if sum(ab)>>(len(c.port["s"])//2)==i else "0"):
            raise ValueError("packed carry mismatch")
    return hist


def latency(w):
    c=Circuit("di_cca"+str(w))
    exact=uniform(w//2)
    out={"exact_uniform_chain":exact}
    for label in ("uniform","small","sparse"):
        pairs=([(a,b) for a in range(256) for b in range(256)]
               if w==8 and label=="uniform" else list(workload(label,2048,w)))
        measured=Counter(chain(a,b,w//2) for a,b in pairs)
        if w==8 and label=="uniform" and exact!=measured:
            raise ValueError("exhaustive carry disagreement")
        out[label]={"chain":measured,"done":packed_time(c,pairs)}
    out["propagate"]=packed_time(c,[(2**w-1,1),(2**w-1,0)])
    return out


def sync_ops(label,ops):
    c=Circuit(label)
    p=c.port
    c.drive({p["rst_n"][0]:1})
    c.run()
    c.count=[0]*3
    acc=0
    for i,(a,b) in enumerate(ops+[(0,0)]):
        c.profile(1,914)
        c.drive(binary(p["a"],a)|binary(p["b"],b))
        c.run()
        # Read all D and E pins before issuing simultaneous Q changes.
        edge={q:c.state[d["D"]] for q,d in c.ff.items() if "E" not in d or c.state[d["E"]]}
        c.drive(edge)
        c.run()
        if i:
            aa,bb=ops[i-1]
            acc=(acc+aa*bb)&65535
        c.compare(binary(p["acc"],acc))
    # Includes the flush edge for every operation sequence.
    pi=sum((a^x).bit_count()+(b^y).bit_count()
           for (a,b),(x,y) in zip([(0,0)]+ops,ops+[(0,0)]))
    return {"comb":c.count[1],"q":c.count[0]-pi,"clock_pins":2*len(c.ff)*(len(ops)+1),
            "clock_source":2*(len(ops)+1)}


def cell_costs():
    # Evaluate the actual mapped C gates with feedback cut at the old/stable Q.
    obj,_=read("di_mac8")
    m=obj["modules"]["c2"]
    ids=[m["ports"][k]["bits"][0] for k in ("a","b","q")]
    def internal(a,b,q):
        bits=dict(zip(ids,[a,b,q]))
        cells=[unpack(cell) for cell in m["cells"].values()]
        values={}
        while cells:
            for k,y,ins in cells:
                if all(b in bits for b in ins):
                    val=LUT[k][0][sum(bits[u]<<j for j,u in enumerate(ins))]
                    values[y]=val
                    if y!=ids[-1]:
                        bits[y]=val
                    cells.remove((k,y,ins))
                    break
            else:
                raise ValueError("bad C feedback cut")
        if values[ids[-1]]!=int(a+b+q>=2):
            raise ValueError("incorrect mapped C")
        return values
    for i in range(8):
        internal(i&1,i>>1&1,i>>2)
    blank=internal(0,0,0)
    return [sum(blank[y]!=v for y,v in internal(i&1,i>>1,int(i==3)).items()) for i in range(4)]


def energy(label):
    ops=list(workload(label,512))
    sync=sync_ops("sync_mac8",ops)
    zskip=sync_ops("sync_mac8_zskip",ops)
    out={"operations":len(ops),"sync":sync,"sync_skip":zskip}
    costs=cell_costs()
    _,comb,holds=stage("di_mac8_stage",len(ops),5,914,ops)
    out["local_stage"]={"comb":comb,"c_outputs":holds,"clock_pins":0}
    for key in ("di_mac8","di_mac8_local"):
        c=Circuit(key)
        acc=0
        expanded=0
        joins=[y for y,(k,_) in c.gate.items() if k=="c2"]
        for i,(a,b) in enumerate(ops):
            x,gold=c.vector(a,b,acc)
            c.profile(1 if c.taps else 5,914)
            c.drive(x)
            c.run(phase=1)
            c.compare(gold)
            expanded+=2*sum(costs[c.mask[y]] for y in joins)
            c.drive(dict.fromkeys(x,0))
            c.run(phase=0)
            if c.state!=c.null or c.mask!=c.zero_mask:
                raise ValueError("energy trace reset")
            acc=(acc+a*b)&65535
        atomic=sum(c.count[1:])
        logic=sync["comb"]+sync["q"]
        out[key]={"comb":c.count[1],"c_outputs":c.count[2],"clock_pins":0,
                  "flat_phase_changes":expanded+c.count[1],
                  "ratio_logic":round(atomic/logic,6),
                  "ratio_with_clock":round(atomic/(logic+sync["clock_pins"]),6)}
    return out


def certify_basis(c):
    # License the event fast path only for C and positive OR in spacer coordinates.
    for y,(k,ins) in c.gate.items():
        if k=="c2":
            if any(c.null[b] for b in ins) or c.null[y]:
                raise ValueError("non-NULL join input")
        else:
            for pat in range(1<<len(ins)):
                idx=sum((c.null[b]^(pat>>i&1))<<i for i,b in enumerate(ins))
                if (c.fn[y][0][idx]^c.null[y])!=int(bool(pat)):
                    raise ValueError("unexpected deviation function")


def wave(c,a,b,acc,mode,seed):
    # Event worklist for a monotone DAG. Each active stem produces one event.
    # Only a join can receive two active events. Its timestamp is their maximum.
    # Both phases use the same active edges, with different delay assignments.
    x,gold = c.vector(a,b,acc)
    gd,wd = PROFILES[mode]
    up,down = seed*2+1,seed*2
    o,u = up*31847,down*31847
    s,h = up*14+1,down*14+1
    events = [(y,wd[(y*s+o)&65535],wd[(y*h+u)&65535]) for y,v in x.items() if v]
    seen = bytearray(c.size)
    arrivals = [None]*c.size
    last=back=0
    finish=None
    fan,cat=c.fan,c.category
    for y,t,r in events:
        if seen[y]:
            raise Fault("nondisjoint gate")
        seen[y]=1
        if t>last: last=t
        if r>back: back=r
        if y==c.done:
            finish=(t,r)
        for z,_,e in fan[y]:
            if e:
                a1=t+wd[(e*s+o+31111)&65535]
                a0=r+wd[(e*h+u+31111)&65535]
            else:
                a1,a0=t,r
            if a1>last: last=a1
            if a0>back: back=a0
            if cat[z]==2:
                prev=arrivals[z]
                if prev is None:
                    arrivals[z]=(a1,a0)
                    continue
                a1=max(a1,prev[0])
                a0=max(a0,prev[1])
            events.append((z,a1+gd[(z*s+o)&65535],a0+gd[(z*h+u)&65535]))
    if finish!=(last,back):
        raise Fault("orphan or premature completion")
    if any((seen[b]^c.null[b])!=v or c.null[b] for b,v in gold.items()):
        raise Fault("arithmetic or reset")
    return finish


def pulses():
    # Throw a high pulse onto one forbidden output at its receiving port during hold.
    # Sample during the asserted completion level. Multi-hot data must fail even when a binary decoder would ignore it.
    tested=0
    for key in ("di_cca8","di_cca16","di_mac8"):
        c=Circuit(key)
        x,gold=c.vector(7,3,65530)
        c.drive(x)
        c.run(phase=1)
        for b,expected in gold.items():
            if expected:
                continue
            # Force the terminal net for one time unit while the sender holds DATA.
            c.push(c.t+1,b,1)
            c.push(c.t+2,b,0)
            caught=[]
            def probe(y,v,t):
                if y==b and v:
                    try:
                        c.compare(gold)
                    except Fault:
                        caught.append(t)
            c.run(probe)
            c.compare(gold)
            if len(caught)!=1:
                raise ValueError("undetected injected transient")
            tested+=1
    return tested


def check_receipts():
    # Replay the entire one-edge sweep, then bypass four actual return routes
    # per protected core. Each faulty echo takes its value before the long wire.
    c=Circuit("di_cca8")
    src=c.port["a"][0]
    peer=c.port["b"][1]
    z, = [z for z,(k,ins) in c.gate.items() if k=="c2" and all(b in c.taps for b in ins)
          and [c.gate[b][1][0] for b in ins]==[src,peer]]
    tap=c.gate[z][1][0]
    for delay in range(1,101):
        c.override[src,tap,1]=delay
        c.cycle(0,0,0,0,0)
        c.cycle(1,1,0,0,0)
    witnesses={}
    for key in ("di_cca8","di_cca16","di_mac8"):
        c=Circuit(key)
        x,_=c.vector(0,0,0)
        c.cycle(0,0,0,0,0)
        c.drive(x)
        c.run(phase=1)
        sites=[]
        for b in sorted(c.taps):
            z, = [v for v,p,e in c.fan[b] if not e]
            if c.state[b] and not c.state[z]:
                sites.append(b)
        if len(sites)<4:
            raise ValueError("insufficient inactive readers")
        for tap in sites[:4]:
            m=Circuit(key)
            src=m.gate[tap][1][0]
            ack, = [edge for edge in m.fan[tap] if edge[2]]
            m.fan[tap].remove(ack)
            m.fan[src].append(ack)
            m.override[src,tap,1]=100
            try:
                m.cycle(0,0,0,0,0)
            except Fault as exc:
                if str(exc)!="early DATA":
                    raise
                witnesses[key+"/"+m.ids[tap]]=str(exc)
            else:
                raise ValueError("bypass escaped detection")
    return witnesses


def run():
    from concurrent.futures import ProcessPoolExecutor
    data={"pre_repair":old_witness(),"receipt_bypasses":check_receipts(),"replay_pairs":100,"mutations":mutants(),"injected_pulses":pulses()}
    with ProcessPoolExecutor(4) as pool:
        trials=[(key,pool.submit(stress,key,1000,start))
                for key,n in (("di_mac8",10000),("di_cca8",3000),("di_cca16",3000))
                for start in range(0,n,1000)]
        energies={w:pool.submit(energy,w) for w in ("uniform","small","sparse")}
        speeds={w:pool.submit(latency,w) for w in (8,16,32,64)}
        data["stage_tokens"]=sum(32 for i in range(8) if stage("di_mac8_stage",32,5,i))
        results={}
        for key,f in trials:
            dest=results.setdefault(key,{})
            for mode,row in f.result().items():
                cur=dest.setdefault(mode,[0]*5)
                dest[mode]=[a+b if j<3 else max(a,b) for j,(a,b) in enumerate(zip(cur,row))]
        data["skew"]=results
        data["switching"]={w:f.result() for w,f in energies.items()}
        data["latency"]={w:f.result() for w,f in speeds.items()}
    data.update(verdict="PASS",premature=0,corruptions=0,mutation_survivors=0)
    print(json.dumps(data,sort_keys=True,indent=2))


if __name__=="__main__":
    run()
