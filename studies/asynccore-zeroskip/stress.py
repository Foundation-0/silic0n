"""Supplementary independent input masks, signed arithmetic identity and receipt tests."""
from fractions import Fraction
import json
import os
from random import Random
import sys

sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import energy
import yosys_verify_zeroskip as y


SIGNED = """
module signed_check(input [7:0] A,B, output ok,vac);
wire [15:0] p = A*B;
wire signed [7:0] a_s = A, b_s = B;
wire signed [15:0] product_s = a_s*b_s;
wire [7:0] correction = (A[7] ? B : 8'd0) + (B[7] ? A : 8'd0);
assign ok = p - {correction,8'b0} == product_s;
assign vac = !(ok && A==128 && B[3:0]==15);
endmodule
"""


def signed():
    goals=[("bias","signed_check","ok","vac","-set B[7:4] %d"%v) for v in range(16)]
    results=y.sat_run(SIGNED,goals)
    if not all(proved and witness for _,proved,witness in results):
        raise ValueError("signed bias identity")
    return len(results)


def load(top):
    with open(os.path.join(y.NETDIR,top+".json")) as f:
        return json.load(f)


def independent():
    """Independent zero masks with exact marginal and joint counts, plus two pipeline drain slots."""
    rng=Random(873)
    nets=[energy.Sync(load(t)) for t in y.SYNC]
    core,enc=map(load,y.DI)
    result={}
    for rate in energy.RATES:
        slots=[(rng.randint(1,255) if i>=rate else 0,rng.randint(1,255) if j>=rate else 0)
               for i in range(100) for j in range(100)]
        rng.shuffle(slots)
        slots+=[(0,0)]*2
        acc=0
        ops=[]
        for a,b in slots:
            ops.append((a,b,acc,y.tag_of(a,b)))
            acc=(acc+a*b)&65535
        raw=energy.di_cost(core,ops,y.settle)+energy.di_cost(enc,ops,y.settle)
        d=raw[1]+raw[2]
        costs=[d+raw[4]+raw[5],d]
        for s in nets:
            ar=br=en=acc=0
            trace=[]
            for a,b in slots:
                nz=int(a!=0 and b!=0)
                if s.flag and not nz:
                    a,b=ar,br
                trace.append((a,b,nz,ar,br,en,acc))
                if not s.gated or en:
                    acc=(acc+ar*br)&65535
                if not s.gated or nz:
                    ar,br=a,b
                en=nz
            # Hold input zero after the final capture.
            trace.append((ar if s.flag else 0,br if s.flag else 0,0,ar,br,en,acc))
            m=s.count(trace[:-1],trace[1:])
            costs.append(s.cost(m,Fraction(1,4),1))
            if acc!=(ops[-1][2]):
                raise ValueError("pipeline drain")
        result[rate]=[str(Fraction(x,len(slots))) for x in costs]
    return result


def orphan_example():
    """Independent latest-arrival calculation, in deviation coordinates."""
    report={}
    for top,slow,op in [(y.DI[0],66,(11,5,21585,1)),(y.DI[1],118,(0,18,613,0))]:
        n=load(top+"_local")
        core=y.Core(n)
        active,_=y.settle(n,[op])
        at={b:1 for b,(k,_) in core.src.items() if k=="x" and active[b]}
        join={}
        i=0
        for t,pins,out in n["cells"]:
            join[out]=[]
            for b in pins:
                if active[b]:
                    join[out].append((b,100 if i==slow else 1))
                i+=1
        if not all(active.get(b,0)==0 for b in n["ports"].get("acc_req",("",[]))[1]):
            raise ValueError("example requires an accumulator response")
        latest=0
        for out in y.topo(n):
            arrivals=[at[b]+delay for b,delay in join[out]]
            latest=max([latest]+arrivals)
            if active[out]:
                at[out]=max(arrivals)+1
        if latest<=at[core.done]:
            raise ValueError("control failed to detect orphan")
        report[top]=[at[core.done],latest]
    return report


if __name__=="__main__":
    print(json.dumps(dict(independent=independent(),local_ack_last_pin=orphan_example(),
                          signed_bias_proved_and_witnessed=signed()),sort_keys=True,indent=2))
