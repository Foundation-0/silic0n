"""Yosys SAT obligations on the mapped netlists. Every claim is paired with a satisfiable witness."""
from concurrent.futures import ThreadPoolExecutor
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tile_common import ASYNC, COMB, HOLD, JOBS, MIS, SETUP, SYNC, TOPS, arrival, load, need, topo, yosys
from timed import VEXPR, crit, query, times


def sat(files, goals):
    """goals: (name, module, assumptions, ok, hit). Prove ok for all inputs and show hit is reachable.
    ok may be None for a pure witness, hit None for a pure refutation target."""
    text = "read_verilog -sv m.sv\nhierarchy\nproc\nflatten -noscopeinfo\nopt_expr\nopt_clean\n"
    for _, mod, given, ok, hit in goals:
        if ok:
            text += f"sat -set {ok} 0 {given} {mod}\n"
        if hit:
            text += f"sat -set {hit} 1 {given} {mod}\n"
    log, _ = yosys(text, {"m.sv": files})
    verdict = [("no model found" not in x) for x in log.splitlines() if x.startswith("SAT solving finished")]
    need(len(verdict) == sum(bool(g[3]) + bool(g[4]) for g in goals), "missing SAT verdict")
    out, it = [], iter(verdict)
    for g in goals:
        proved = not next(it) if g[3] else None
        out.append((g[0], proved, next(it) if g[4] else None))
    return out


def passed(rows):
    for name, proved, seen in rows:
        need(proved is not False, "refuted: " + name)
        need(seen is not False, "vacuous: " + name)
    return {"proved": sum(p is True for _, p, _ in rows), "witnessed": sum(s is True for _, _, s in rows)}


# --------------------------------------------------------------- combinational lemmas

def cone(nl, outs, cut):
    """Verilog wires computing outs from the nets in cut: {net: expression}."""
    drv = {c[3]: c for c in nl["cells"]}
    done, lines = dict(cut, **{"0": "1'b0", "1": "1'b1"}), []
    todo, seen = list(outs), set()
    while todo:
        b = todo.pop()
        if b in done or b in seen:
            continue
        seen.add(b)
        need(b in drv and drv[b][0] in COMB, "cone leaves the cut")
        todo += drv[b][2]
    for c in topo(nl["cells"]):
        if c[3] in seen:
            args = [done[b] if b in done else f"n{b}" for b in c[2]]
            lines.append(f"  wire n{c[3]} = {VEXPR[c[0]].format(*args)};")
    return "\n".join(lines), [done[b] if b in done else f"n{b}" for b in outs]


def bus(name, bits):
    return {b: f"{name}[{i}]" for i, b in enumerate(bits)}


def cat(xs):
    return "{" + ", ".join(reversed(xs)) + "}"


LANES = {}


def canonical(body, outs):
    """Rename internal wires by first use so that identical circuits give identical text."""
    seen = {}

    def f(m):
        return seen.setdefault(m.group(0), f"k{len(seen)}")
    body = re.sub(r"\bn\d+\b", f, "\n".join(body.splitlines()))
    return body, [re.sub(r"\bn\d+\b", f, x) for x in outs]


def products(item):
    """One distinct mapped multiplier against a * b, for all 65,536 operand pairs in 16 slices."""
    (body, outs), users = item
    text = f"module mul(input [7:0] a, b, output ok, hit);\n{body}\n  wire [15:0] p = {cat(outs)};\n" \
           "  wire [15:0] w = a * b;\n  assign ok = p == w;\n  assign hit = ok & a == 8'd255 & b[3:0] == 4'd15;\nendmodule\n"
    return sat(text, [(f"product used by {len(users)} lanes, b[7:4]={v}", "mul", f"-set b[7:4] {v}", "ok", "hit")
                      for v in range(16)])


def arithmetic(top):
    """Masked wrapping sum and zero detection for all operand values. Lane multipliers are collected in LANES."""
    nl = load(top)
    K = len(nl["names"]["ar"]) // 8
    base_top = top.removesuffix("_k8")
    nm = nl["names"]
    drv = {c[3]: c for c in nl["cells"]}
    text, goals = "", []
    for k in range(K):
        cut = bus("a", nm["ar"][8 * k:8 * k + 8]) | bus("b", nm["br"][8 * k:8 * k + 8])
        body, outs = cone(nl, nm["p"][16 * k:16 * k + 16], cut)
        body, outs = canonical(body, outs)
        LANES.setdefault((body, tuple(outs)), []).append(f"{top} lane {k}")
    cut = bus("p", nm["p"]) | bus("acc", nm["acc"]) | (bus("v", nm["v"]) if "v" in nm else {})
    body, outs = cone(nl, [drv[b][2][0] for b in nm["acc"]], cut)
    term = " + ".join(f"(v[{k}] ? p[{16*k} +: 16] : 16'd0)" for k in range(K))
    mask = "" if "v" in nm else f"  wire [{K-1}:0] v = '1;\n"
    port = f"input [{K-1}:0] v, " if "v" in nm else ""
    text += f"module sum({port}input [{16*K-1}:0] p, input [19:0] acc, output ok, wrap, zero, part);\n{mask}{body}\n" \
            f"  wire [19:0] s = {cat(outs)};\n  wire [20:0] w = {{1'b0, acc}} + {term};\n  assign ok = s == w[19:0];\n" \
            "  assign wrap = ok & w[20];\n  assign zero = ok & s == acc;\n  assign part = ok & v == 4'd5 & s != acc;\nendmodule\n"
    goals += [(top + " sum", "sum", "", "ok", "wrap"), (top + " sum, idle", "sum", "", None, "zero")]
    if "v" in nm:
        goals.append((top + " sum, partial", "sum", "", None, "part"))
    if base_top in (ASYNC[0], SYNC[1]):
        cut = bus("a", nl["ports"]["a"][1]) | bus("b", nl["ports"]["b"][1])
        body, outs = cone(nl, nm["nz"] + nm["tnz"], cut)
        lane = cat([f"(a[{8*k} +: 8] * b[{8*k} +: 8] != 16'd0)" for k in range(K)])
        text += f"module zd(input [{8*K-1}:0] a, b, output ok, some, none);\n{body}\n  wire [{K}:0] z = {cat(outs)};\n" \
                f"  wire [{K-1}:0] w = {lane};\n  assign ok = z == {{|w, w}};\n  assign some = ok & z[{K}] & w == 5;\n" \
                "  assign none = ok & z == 0 & a != 0 & b != 0;\nendmodule\n"
        goals += [(top + " zero detect", "zd", "", "ok", "some"), (top + " zero detect, orthogonal", "zd", "", None, "none")]
    return sat(text, goals)


def clocked_step(top):
    """One clock cycle of the mapped clocked tile, clock gates folded into load enables."""
    nl = load(top)
    K = len(nl["names"]["ar"]) // 8
    base_top = top.removesuffix("_k8")
    nm, seq = nl["names"], {c[3]: c for c in nl["cells"] if c[0] in ("DFF", "ICG")}
    clk = nl["ports"]["clk"][1][0]
    regs = [r for r in ("ar", "br", "v", "en", "acc") if r in nm and any(b in seq for b in nm[r])]
    cut, ports = {}, []
    for r in regs:
        cut |= bus(r, nm[r])
        ports.append(f"input [{len(nm[r])-1}:0] {r}")
    for r in ("a", "b", "nz", "tnz"):
        if r in nl["ports"]:
            cut |= bus(r, nl["ports"][r][1])
            ports.append(f"input [{len(nl['ports'][r][1])-1}:0] {r}")
    cut |= bus("s", [seq[b][2][0] for b in nm["acc"]])      # the sum is proved separately

    def gates(ck):
        out = []
        while ck != clk:
            out.append(seq[ck][2][1])
            ck = seq[ck][2][0]
        return out
    lines, outs = [], []
    want = [seq[b] for r in regs for b in nm[r]]
    nets = [c[2][0] for c in want] + [e for c in want for e in gates(c[2][1])]
    body, names = cone(nl, nets, cut)
    name = dict(zip(nets, names))
    for r in regs:
        nxt = []
        for i, b in enumerate(nm[r]):
            c = seq[b]
            en = " & ".join([name[e] for e in gates(c[2][1])] or ["1'b1"])
            nxt.append(f"(({en}) ? {name[c[2][0]]} : {r}[{i}])")
        lines.append(f"  wire [{len(nxt)-1}:0] {r}_n = {cat(nxt)};")
    z = "" if "nz" in nl["ports"] else "".join(
        f"  assign nz[{k}] = |a[{8*k} +: 8] & |b[{8*k} +: 8];\n" for k in range(K))
    decl = "" if "nz" in nl["ports"] else f"  wire [{K-1}:0] nz;\n  wire tnz = |nz;\n" + z
    if base_top == SYNC[0]:
        spec = "ar_n == a & br_n == b & acc_n == s"
    else:
        lane = " & ".join(f"{r}_n[{8*k} +: 8] == (nz[{k}] ? {x}[{8*k} +: 8] : {r}[{8*k} +: 8])"
                          for k in range(K) for r, x in (("ar", "a"), ("br", "b")))
        spec = f"(tnz != |nz | ({lane} & v_n == (tnz ? nz : v) & en_n == tnz & acc_n == (en ? s : acc)))"
    text = f"module step({', '.join(ports)}, input [19:0] s, output ok, load, hold);\n{decl}{body}\n" + "\n".join(lines) + \
           f"\n  assign ok = {spec};\n  assign load = ok & ar_n != ar & acc_n != acc{' & tnz == |nz' if base_top != SYNC[0] else ''};\n" \
           "  assign hold = ok & ar_n == ar & acc_n == acc & s != acc;\nendmodule\n"
    if base_top != SYNC[0]:
        text = text.replace("assign hold = ok", "assign hold = !en & !tnz & nz == 0 & ok")
    return sat(text, [(top + " step", "step", "", "ok", "load")] +
               ([(top + " step, held", "step", "", None, "hold")] if base_top != SYNC[0] else []))


def zero_product():
    """A lane masked by its zero flag contributes the exact product, so gating never changes the sum."""
    text = "module z(input [7:0] a, b, output ok, hit);\n  wire nz = |a & |b;\n  wire [15:0] p = a * b;\n" \
           "  assign ok = (nz ? p : 16'd0) == p & (nz == (p != 0));\n  assign hit = ok & !nz & a != 0;\nendmodule\n"
    return sat(text, [("zero lanes add nothing", "z", "", "ok", "hit")])


# --------------------------------------------------------------- control: unbounded gate delays

def control(top, compress=False):
    """One step of the mapped control where any set of excited gates may fire.

    Timing enters only through four ordering guards, each discharged by delay_contract():
      G1  the last request buffer fires after tnz, tz and the lane flags settle,
      G2  the sender acts after ack only once x, the lane enables and both select XORs are at rest,
      G3  the last matched-delay buffer fires after x and the lane enables have opened.
      G4  the last hold buffer fires only after the enable pulse has closed.
    """
    nl = load(top)
    K = len(nl["names"]["ar"]) // 8
    cells = [c for c in nl["cells"] if "u_ctl." in c[1] or "u_en" in c[1]]
    if compress:
        # Finite searches only. Keep the endpoints, collapse interior series buffers.
        # Inserting stutters lifts each trace to the full chain. Induction uses every cell.
        for path in ("u_dly", "u_hold"):
            line_cells = sorted([c for c in cells if "." + path + "." in c[1]],
                                key=lambda c: int(c[1].split("[")[-1].split("]")[0]))
            for a, b in zip(line_cells, line_cells[1:]):
                need(b[0] == "BUF" and b[2] == [a[3]], "delay chain")
            drop = {c[3] for c in line_cells[3:]}
            cells = [[ty, name, pins, line_cells[-1][3] if y == line_cells[2][3] else y]
                     for ty, name, pins, y in cells if y not in drop]
    inst = {c[1].rsplit("u_ctl.", 1)[-1] if "u_ctl." in c[1] else "en" + c[1].split("l[")[1][0]: c for c in cells}

    def line(name):
        n = sum(1 for k in inst if k.startswith(name + ".c["))
        return [inst[f"{name}.c[{i}].u"][3] for i in range(n)]
    ordered = list(inst.items())
    idx = {c[3]: i for i, (_, c) in enumerate(ordered)}
    n = len(idx)
    nm, ports = nl["names"], nl["ports"]
    env = {ports["req_a"][1][0]: "ra", ports["req_b"][1][0]: "rb", nm["tnz"][0]: "tnz"} | bus("nz", nm["nz"])
    envn = {k: v.replace("[", "_n[") if "[" in v else v + "_n" for k, v in env.items()}

    def ref(b, s="q", e=env):
        return e[b] if b in e else f"{s}[{idx[b]}]"

    def target(c, s, e):
        t, _, ins, y = c
        x = [ref(b, s, e) for b in ins]
        if t == "C2":
            return f"({x[0]} == {x[1]} ? {x[0]} : {ref(y, s, e)})"
        if t == "DLAT":
            return f"({x[1]} ? {x[0]} : {ref(y, s, e)})"
        return VEXPR[t].format(*x)
    want = cat([target(c, "q", env) for _, c in ordered])
    want_n = cat([target(c, "q_n", envn) for _, c in ordered])
    nz, n1, h, hz = (line(k) for k in ("u_nz", "u_dly", "u_hold", "u_zhold"))
    g = {k: ref(c[3]) for k, c in inst.items()}
    r, t1d = ref(nz[-1]), ref(n1[-1])
    ens = cat([g[f"en{k}"] for k in range(K)])

    def inv(s, e, tag):
        """Reachable-state description. tok: a request has reached the select."""
        G = {k: ref(c[3], s, e) for k, c in inst.items()}
        ra, rb, tnz = (e[ports["req_a"][1][0]], e[ports["req_b"][1][0]], e[nm["tnz"][0]])
        nzv = "nz" if tag == "" else "nz_n"
        R = ref(nz[-1], s, e)
        E = cat([G[f"en{k}"] for k in range(K)])

        def flat(chain, v):
            return " & ".join(f"{ref(b, s, e)} == {v}" for b in chain) or "1'b1"

        def ordered_line(src, chain, old):
            seq = [src] + [ref(b, s, e) for b in chain]
            return " & ".join(f"({p} != {old} | {q} == {old})" for p, q in zip(seq, seq[1:])) or "1'b1"
        a, t0, t1, x, d0, d1 = (G[k] for k in ("u_ack", "u_t0", "u_t1", "u_x", "u_d0", "u_d1"))
        T1D, seen = ref(n1[-1], s, e), "seen" + tag
        rest = f"({x} == 0 & {E} == 0 & {d0} == {t0} & {d1} == {t1})"
        lined = f"({flat(n1 + h, t1)} & {flat(hz, t0)})"
        inside = f"(({E} & ~{nzv}) == 0)"
        opened = f"(!{x} | {E} == {nzv})"
        fired = f"(({t0} ^ {t1}) == {R})"
        idle = [f"{fired} & {lined}",
                f"({ra} == {a} & {rb} == {a} | {rest})",
                # trailing edges of the last token while its flags are still held
                f"({rest} | {G['u_tz']} == ~{tnz} & ({tnz} ? {d1} == {t1} & {inside} & {opened}"
                f" : {x} == 0 & {E} == 0 & {d0} == {t0}))"]
        waiting = f"{lined} & {x} == 0 & {E} == 0 & !{seen} & ({t0} ^ {t1}) == {a}"
        zero = (f"{flat(n1 + h, t1)} & {x} == 0 & {E} == 0 & !{seen} & {d0} == {t0}"
                f" & {ordered_line(t0, hz, '(~' + t0 + ')')}")
        live = (f"{flat(hz, t0)} & {d1} == {t1} & {ordered_line(t1, n1 + h, '(~' + t1 + ')')} & {inside}"
                f" & ({ref(h[-1],s,e)} != {t1} | !{x} & {E} == 0) & ({T1D} == {t1} ? {seen} & {opened} : {x} == {seen} & ({x} | {E} == 0))")
        parts = [f"({G['u_join']} == {a} | {ra} == {G['u_join']} & {rb} == {G['u_join']})",
                 ordered_line(G["u_join"], nz, a),
                 f"({R} == {a} ? " + " & ".join(idle),
                 f": {G['u_tz']} == ~{tnz} & ({fired} ? ({tnz} ? {live} : {zero}) : {waiting}))"]
        return "(" + parts[0] + ")\n    & (" + parts[1] + ")\n    & " + parts[2] + "\n    " + parts[3]
    chain_last, join = idx[nz[-1]], idx[inst["u_join"][3]]
    xi, ai = idx[inst["u_x"][3]], idx[inst["u_ack"][3]]
    t0i, t1i, d0i, d1i = (idx[inst[k][3]] for k in ("u_t0", "u_t1", "u_d0", "u_d1"))
    tz = g["u_tz"]
    rest = f"({g['u_x']} == 0 & {ens} == 0 & {g['u_d0']} == {g['u_t0']} & {g['u_d1']} == {g['u_t1']})"
    eni = [idx[inst[f"en{k}"][3]] for k in range(K)]
    loose = sum(1 << i for i in (idx[inst["u_tz"][3]], d0i, d1i))
    text = f"""module ctl(input [{n-1}:0] q, go, input ra, rb, tnz, seen, input [{K-1}:0] nz,
           input ea, eb, input [{K}:0] flip, input g1, g2, g3,
           output ok, init, prop, zero_done, live_done, unsafe,
           output [{n-1}:0] q_n, output ra_n, rb_n, tnz_n, seen_n, output [{K-1}:0] nz_n, output done);
  wire [{n-1}:0] want = {want};
  wire [{n-1}:0] hot = want ^ q;
  wire tok = {r} != {g['u_ack']};
  wire rest = {rest};
  // ordering guards
  wire h1 = !g1 | ({tz} == ~tnz);
  wire h2 = !g2 | rest;
  wire h3 = !g3 | ({g['u_x']} & {ens} == nz);
  wire h4 = !{g['u_x']} & {ens} == 0;
  wire [{n-1}:0] mask = ~(({n}'d0 | !h4) << {idx[h[-1]]}) & ~(({n}'d0 | !h1) << {chain_last}) & ~(({n}'d0 | !h3) << {idx[n1[-1]]});
  wire [{n-1}:0] fire = hot & go & mask;
  assign q_n = q ^ fire;
  // sender: one request toggle per channel and token, flags free until the select sees the request
  wire act = !tok & h2;
  assign ra_n = ra ^ (ea & act & ra == {g['u_ack']} & !fire[{ai}]);
  assign rb_n = rb ^ (eb & act & rb == {g['u_ack']} & !fire[{ai}]);
  wire free = act & !fire[{chain_last}];
  assign tnz_n = tnz ^ (flip[{K}] & free);
  assign nz_n = nz ^ (flip[{K-1}:0] & {{{K}{{free}}}});
  wire rise = fire[{xi}] & !{g['u_x']};
  assign done = fire[{ai}];
  assign seen_n = (seen & !fire[{chain_last}]) | rise;
  wire [{n-1}:0] want_n = {want_n};
  wire inv = {inv('q', env, '')};
  wire inv_n = {inv('q_n', envn, '_n')};
  // properties of every step from an invariant state
  wire p_ack = !done | (h4 & tok & ra == {r} & rb == {r} & ra != {g['u_ack']});
  wire p_kind = !done | (seen == tnz);
  wire p_zero = !(tok & !tnz) | (q_n[{xi}] == 0 & {cat([f'q_n[{i}]' for i in eni])} == 0 & !fire[{t1i}]);
  wire p_once = !rise | (!seen & tok & tnz);
  wire p_sel = !(fire[{t0i}] | fire[{t1i}]) | (tok & fire[{t0i}] == !tnz & fire[{t1i}] == tnz);
  // an excited gate stays excited until it fires, so no net can glitch. The flag inverter and the
  // two select XORs are exempt because their latches are closed or at the fixed point.
  wire [{n-1}:0] lost = hot & ~fire & ~(want_n ^ q_n) & ~{n}'d{loose};
  wire p_hazard = lost == 0;
  // an outstanding token always leaves something able to fire
  wire p_live = !(ra == rb & ra != {g['u_ack']}) | (hot & mask) != 0;
  assign prop = p_ack & p_kind & p_zero & p_once & p_sel & p_hazard & p_live;
  assign ok = !inv | (inv_n & prop);
  assign init = inv & q == ({n}'d1 << {idx[inst['u_tz'][3]]}) & q == want & !ra & !rb & !seen & !tnz & nz == 0;
  assign zero_done = inv & inv_n & done & !tnz & nz == 0;
  assign live_done = inv & inv_n & done & tnz & (&nz);
  assign unsafe = inv & !prop;
endmodule
"""
    on = "-set g1 1 -set g2 1 -set g3 1"
    goals = [(top + " control induction", "ctl", on, "ok", "live_done"), (top + " reset state", "ctl", on, None, "init"),
             (top + " zero completion", "ctl", on, None, "zero_done")]
    base = text
    if not compress:
        return [(base, goals)] + control(top, True)
    jobs = []
    lag = {k: idx[inst[k][3]] for k in inst if ".c[" not in k}
    # Finite runs from reset: a zero token then a live one, and one reachable failure per dropped guard.
    # The sender always moves as soon as it may. Only the listed gates may lag and only the listed steps
    # may change flags, which keeps the search small. Everything else fires at once.
    gap = len(nz) + len(hz) + 5
    setups = [("run", len(nz) * 2 + len(n1) + len(h) + len(hz) + 18, "111", "pair", (), range(gap, gap + 5)),
              ("no_g1", gap + 6, "011", "bad", ("u_tz",), range(gap + 6)),
              ("no_g2", gap + 8, "101", "bad", ("u_d0", "u_d1"), range(gap + 8)),
              ("no_g3", len(nz) + len(n1) + 10, "110", "bad", ("u_x",), range(2))]
    for name, steps, guards, goal, slow, moves in setups:
        slow = [lag[k] for k in slow]
        body, wires, bits = [], "", 0
        for i in range(steps):
            go = []
            for j in range(n):
                go.append(f"m[{bits}]" if j in slow else "1'b1")
                bits += j in slow
            flip = f"{K+1}'d0"
            if i in moves:
                flip = f"m[{bits} +: {K+1}]"
                bits += K+1
            body.append(f"  ctl s{i}(.q(q{i}), .go({cat(go)}), .ra(e{i}[0]), .rb(e{i}[1]), .tnz(e{i}[2]), .seen(e{i}[3]), .nz(e{i}[{K+3}:4]),"
                        f" .ea(1'b1), .eb(1'b1), .flip({flip}), .g1(1'b{guards[0]}), .g2(1'b{guards[1]}), .g3(1'b{guards[2]}),"
                        f" .prop(pr{i}), .done(dn{i}), .q_n(q{i+1}), .ra_n(e{i+1}[0]), .rb_n(e{i+1}[1]), .tnz_n(e{i+1}[2]),"
                        f" .seen_n(e{i+1}[3]), .nz_n(e{i+1}[{K+3}:4]));")
            wires += f"  wire [{n-1}:0] q{i+1}; wire [{K+3}:0] e{i+1}; wire pr{i}, dn{i};\n"
        cut = moves[0] if name == "run" else 0
        early = " | ".join(f"(dn{i} & !e{i}[2])" for i in range(cut + 1))
        late = " | ".join(f"(dn{i} & e{i}[2] & (|e{i}[{K+3}:4]))" for i in range(cut, steps))
        fine = " & ".join(f"pr{i}" for i in range(steps))
        # Reset values: every net low except the inverted flag.
        more = f"module {name}(input [{bits-1}:0] m, output pair, bad);\n  wire [{n-1}:0] q0 = {n}'d1 << {lag['u_tz']};\n" \
               f"  wire [{K+3}:0] e0 = 8'd0;\n{wires}" + "\n".join(body) + \
               f"\n  assign pair = ({fine}) & ({early}) & ({late});\n  assign bad = !({fine});\nendmodule\n"
        jobs.append((base + more, [(f"{top} {name}", name, "", None, goal)]))
    return jobs


def token_step(top):
    """Operand and mask latches of the clockless tile as a function of the enable pulse."""
    nl = load(top)
    K = len(nl["names"]["ar"]) // 8
    nm, seq = nl["names"], {c[3]: c for c in nl["cells"] if c[0] in ("DLAT", "DFFN")}
    x = next(c[3] for c in nl["cells"] if c[1].endswith("u_ctl.u_x"))
    drv = {c[3]: c for c in nl["cells"]}
    pa, pb = nl["ports"]["a"][1], nl["ports"]["b"][1]
    for b in nm["acc"]:
        need(seq[b][0] == "DFFN" and seq[b][2][1] == x, "accumulator clock")
    lines = []
    for r, din in (("ar", pa), ("br", pb), ("v", nm["nz"])):
        nxt = []
        for i, b in enumerate(nm[r]):
            t, _, (d, en), _ = seq[b]
            need(t == "DLAT" and d == din[i], "latch data pin")
            if r == "v":
                need(en == x, "mask latch enable")
                e = "x"
            else:
                c = drv[en]
                need(c[0] == "AND" and c[2] == [x, nm["nz"][i // 8]], "lane enable")
                e = f"(x & nz[{i // 8}])"
            nxt.append(f"({e} ? {({'ar': 'a', 'br': 'b', 'v': 'nz'})[r]}[{i}] : {r}[{i}])")
        lines.append(f"  wire [{len(nxt)-1}:0] {r}_n = {cat(nxt)};")
    lane = " & ".join(f"{r}_n[{8*k} +: 8] == (x & nz[{k}] ? {y}[{8*k} +: 8] : {r}[{8*k} +: 8])"
                      for k in range(K) for r, y in (("ar", "a"), ("br", "b")))
    text = f"module tok(input x, input [{K-1}:0] nz, v, input [{8*K-1}:0] a, b, ar, br, output ok, load, hold);\n" + "\n".join(lines) + \
           f"\n  assign ok = {lane} & v_n == (x ? nz : v) & (x | {{ar_n, br_n, v_n}} == {{ar, br, v}});\n" \
           "  assign load = ok & x & nz == 4'd5 & ar_n != ar;\n  assign hold = ok & !x & nz != 0 & a != ar;\nendmodule\n"
    return sat(text, [(top + " token step", "tok", "", "ok", "load"), (top + " token step, held", "tok", "", None, "hold")])


# --------------------------------------------------------------- delay contract

def sync_contract(nl):
    """80 nominal arcs per cycle. Launch external inputs 8 nominal arcs after the clock."""
    nm = nl["names"]
    gated = "v" in nm
    d = [pins[0] for t, _, pins, b in nl["cells"] if b in nm["acc"]]
    hi, lo = arrival(nl, {b:0 for r in ("ar", "br", "v", "acc") for b in nm.get(r, [])})
    clk = 3 if gated else 1
    rows = [("clocked sum setup", None, 80 + clk, clk + max(hi[b] for b in d) + 2),
            ("clocked sum hold", None, clk + min(lo[b] for b in d) + 1, clk + HOLD),
            ("external input hold", None, 8 + 1, clk + HOLD),
            ("external input setup", None, 80 + 1, 8 + 7 + 3)]
    if gated:
        e = nm["en"][0]
        b = next(c for c in nl["cells"] if c[1].endswith("u_hold_en"))
        g = next(c for c in nl["cells"] if c[1].endswith("u_acc"))
        need(b[0] == "BUF" and b[2] == [e] and g[0] == "ICG" and g[2][1] == b[3], "ICG hold path")
        rows += [("leaf ICG hold", None, 3, 1 + HOLD), ("root ICG hold", None, 4, 1 + HOLD),
                 ("ICG enable setup", None, 80 + 1, 5)]
    return rows


def contract(nl):
    """Ordering constraints in gate arcs: (name, delay line, arcs on the late side now, arcs on the early side).
    The late side must exceed the early side after independent mismatch. Setup and hold count one arc each."""
    if "clk" in nl["ports"]:
        return sync_contract(nl)
    nm = nl["names"]
    size = {k: sum(1 for c in nl["cells"] if "u_ctl." + k + ".c[" in c[1]) for k in ("u_nz", "u_dly", "u_hold", "u_zhold")}
    NZ, N, H, HZ = size.values()
    zhi = zlo = lhi = 0
    if "nz" not in nl["ports"]:
        hi, lo = arrival(nl, {b: 0 for p in ("a", "b") for b in nl["ports"][p][1]})
        zhi, zlo, lhi = hi[nm["tnz"][0]], lo[nm["tnz"][0]], max(hi[b] for b in nm["nz"])
    top, _ = crit(nl)
    hi, lo = arrival(nl, {b: 0 for b in nm["acc"]})
    din = [c[2][0] for c in nl["cells"] if c[0] == "DFFN"]
    ahi, alo = max(hi[b] for b in din), min(lo[b] for b in din if b in lo)
    return [
        ("request after flags (G1)", "NZ", NZ + 1, zhi + 1),
        ("pulse fully open (G3)", "N", N, 3),
        ("ack after pulse closes (G4)", "H", H, 3),
        ("select setup (G1)", "NZ", 3 + NZ, zhi + 2 + SETUP),
        ("lane flags before enable (G1)", "NZ", 5 + NZ, lhi + 1),
        ("hold after live ack (G2)", "H", 2 + H, 3 + HOLD),
        ("select return after zero ack (G2)", "HZ", 2 + HZ, 2 + SETUP),
        ("feedback quiet before ack", "H", H + 1, 3 + ahi),
        ("capture setup (G3)", "N", 2 + N, top + 1 + SETUP),
        ("accumulator hold", None, 2 + alo, 1 + HOLD),
        ("accumulator loop setup", None, H + 4 + NZ + N + 2, 2 + ahi + 1 + SETUP),
    ]


def margins(top):
    """Prove each constraint for both endpoints of common linear scaling from 0.5 to 3.0 and any +-MIS% path mismatch.
    Also test the first integer outside each sufficient inequality."""
    lo, hi = 100 - MIS, 100 + MIS
    text, goals, rows = "", [], []
    for i, (name, line, late, early) in enumerate(contract(load(top))):
        least = -(-early * hi // lo)
        rows.append({"constraint": name, "line": line, "late_arcs": late, "early_arcs": early, "least_late_arcs": least})
        for tag, c in (("", late), ("_short", least - 1)):
            conj = " & ".join(f"(tc * 24'd{s} >= td * 24'd{s})" for s in (5, 30))
            text += f"module m{i}{tag}(input [23:0] tc, td, output ok, tight, broken);\n" \
                    f"  wire range = tc >= {c*lo} & tc <= {c*hi} & td >= {early*lo} & td <= {early*hi};\n" \
                    f"  wire safe = {conj};\n  assign ok = !range | safe;\n  assign tight = range & safe & td == {early*hi} & tc == {c*lo};\n" \
                    "  assign broken = range & !safe;\nendmodule\n"
        goals.append((f"{top} {name}", f"m{i}", "", "ok", "tight"))
        goals.append((f"{top} {name}, one arc short", f"m{i}_short", "", None, "broken"))
    return sat(text, goals), rows


def critical(top):
    """Exact last instant at which a sum bit can still differ from its settled value, unit arcs."""
    nl = load(top)
    K = len(nl["names"]["ar"]) // 8
    base_top = top.removesuffix("_k8")
    hi, _, din = times(nl)
    t = max(hi[d] for d in din) - 1
    unsat = hits = 0
    while t >= 0:
        found = {}
        for bit, d in enumerate(din):
            if hi[d] > t:
                w = query(nl, bit, t)
                unsat += w is None
                hits += w is not None
                if w is not None:
                    found[bit] = w
        if found:
            bit = max(found)
            dense = query(nl, bit, t, True)
            need(dense is not None, "no witness between dense tiles")
            found[bit] = dense
            return {"topological": max(hi[d] for d in din), "last_unsettled": t, "exact_arrival": t + 1,
                    "bit": bit, "unsat": unsat, "sat": hits + 1, "witness": found[bit]}
        t -= 1
    raise AssertionError("no sensitizable path")


def everything():
    """All obligations, at most JOBS Yosys processes at a time."""
    LANES.clear()
    aa = [t for t in TOPS if t.startswith("async")]
    jobs = [(arithmetic, t) for t in TOPS] + [(clocked_step, t) for t in TOPS if t not in aa] + [(token_step, t) for t in aa]
    jobs += [(lambda _: zero_product(), None)] + [(lambda g: sat(*g), g) for t in aa for g in control(t)]
    with ThreadPoolExecutor(JOBS) as ex:
        plain = [ex.submit(f, a) for f, a in jobs]
        bound = [ex.submit(margins, t) for t in TOPS]
        path = [ex.submit(critical, t) for t in aa]
        plain = [f.result() for f in plain]
        need(sum(map(len, LANES.values())) == 60, "multiplier lanes")
        plain += list(ex.map(products, sorted(LANES.items())))
        rows = [r for f in plain for r in f] + [r for f in bound for r in f.result()[0]]
        out = {"obligations": passed(rows), "contract": {t: f.result()[1] for t, f in zip(TOPS, bound)},
               "critical": {t: f.result() for t, f in zip(aa, path)}}
    out["distinct_multipliers"] = len(LANES)
    out["names"] = [r[0] for r in rows]
    out["total_sat_queries"] = sum(out["obligations"].values()) + sum(w["sat"] + w["unsat"] for w in out["critical"].values())
    return out


if __name__ == "__main__":
    import json
    print(json.dumps(everything(), sort_keys=True, indent=1))
