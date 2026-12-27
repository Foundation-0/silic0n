"""Exhaustive fault injection and mutation testing of the S2x8 codec gates (integers only, no floats).

Reads async_codec_netlist.json (Yosys gates, hash-bound to async_codec_ref.sv) and drives only its ports.
Two simulators: a bit-parallel one (every gate has delay 1, one bit position per test case) and the
event-driven one with random gate delays from verify_async_vlsi_interconnect.py.
"""
import importlib.util, multiprocessing, os
from collections import Counter
from itertools import combinations, permutations

HERE = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("vlsi", os.path.join(HERE, "verify_async_vlsi_interconnect.py"))
V = importlib.util.module_from_spec(_s); _s.loader.exec_module(V)
S2X8, spec16, pc = V.S2X8, V.spec16, V.pc
WORD = {spec16(d): d for d in range(256)}
COUNT = Counter()

def check(tag, name, ok, detail=""):
    if not ok: raise RuntimeError("FAILED [%s] %s %s" % (tag, name, detail))
    COUNT[tag] += 1
    print("[%s] %s%s" % (tag, name, (" :: " + str(detail)) if detail != "" else ""))

# ---------------------------------------------------------------- bit-parallel gate simulator
class Unsettled(Exception): pass
class Wrong(Exception): pass

TWO = {"$_AND_": 8, "$_OR_": 14, "$_XOR_": 6}        # truth table, bit (2A+B)

def f2(tt, a, b, M):
    if tt == 8: return a & b
    if tt == 14: return a | b
    if tt == 6: return a ^ b
    r = 0
    if tt & 1: r |= M & ~(a | b)
    if tt & 2: r |= b & ~a
    if tt & 4: r |= a & ~b
    if tt & 8: r |= a & b
    return r

class PSim:
    """W independent copies of one netlist; net value = W-bit integer. All cells update together each step."""
    def __init__(s, mod, W):
        s.M = (1 << W) - 1; s.v = {"0": 0, "1": s.M, "x": 0}; s.ports = mod["ports"]; s.fan = {}; s.cells = []
        for i, (t, p) in enumerate(mod["cells"]):
            t = TWO.get(t, t); s.cells.append((t, p)); s.v[p.get("Y", p.get("Q"))] = 0
            for k, n in p.items():
                if k not in ("Y", "Q"): s.fan.setdefault(n, []).append(i); s.v.setdefault(n, 0)
        for bits in s.ports.values():
            for b in bits: s.v.setdefault(b, 0)
        s.clk = {}; s.dirty = set(range(len(s.cells))); s.settle()
    def set(s, port, i, val):
        n = s.ports[port][i]
        if s.v[n] != val: s.v[n] = val; s.dirty.update(s.fan.get(n, ()))
    def bus(s, port, vals):
        for i, x in enumerate(vals): s.set(port, i, x)
    def all(s, port, bit): s.set(port, 0, s.M if bit else 0)
    def step(s):
        new = []; v = s.v; M = s.M
        for i in s.dirty:
            t, p = s.cells[i]
            if type(t) is int: o, r = p["Y"], f2(t, v[p["A"]], v[p["B"]], M)
            elif t == "$_NOT_": o, r = p["Y"], M ^ v[p["A"]]
            elif t == "BUF": o, r = p["Y"], v[p["A"]]
            elif t == "SA0" or t == "SA1": o, r = p.get("Y", p.get("Q")), M if t == "SA1" else 0
            else:
                kind, act, rst, dinv = STATE[t]; o = p["Q"]; q = v[o]; d = v[p["D"]]
                if dinv: d ^= M
                if kind == "ff":
                    c = v[p["C"]] if act else M ^ v[p["C"]]; e = c & ~s.clk.get(i, 0); s.clk[i] = c
                else: e = v[p["E"]] if act == 1 else M ^ v[p["E"]] if act == 0 else M
                r = (d & e) | (q & ~e)
                if rst: r &= v[p["R"]]
            if v[o] != r: new.append((o, r))
        s.dirty = set()
        for o, r in new: v[o] = r; s.dirty.update(s.fan.get(o, ()))
        return bool(new)
    def settle(s, limit=300):
        for _ in range(limit):
            if not s.step() and not s.dirty: return
        raise Unsettled
    def get(s, port, i=0): return s.v[s.ports[port][i]]
    def vec(s, port): return [s.v[n] for n in s.ports[port]]

# cell -> (kind, active level (2 = always open), uses reset, D inverted)
STATE = {"$_DFF_PN0_": ("ff", 1, 1, 0), "$_DFF_NN0_": ("ff", 0, 1, 0), "$_DLATCH_PN0_": ("la", 1, 1, 0), "$_DLATCH_N_": ("la", 0, 0, 0)}
for _t in list(STATE):
    k, a, r, d = STATE[_t]
    STATE[_t + "edge"] = (k, 1 - a, r, d); STATE[_t + "dinv"] = (k, a, r, 1)
    if r: STATE[_t + "norst"] = (k, a, 0, d)
    if k == "la": STATE[_t + "open"] = (k, 2, r, d)

def cols(vals, n):
    """list of integers -> n bit-columns, column i holding bit i of every case"""
    b = [bytearray(len(vals)) for _ in range(n)]
    for j, x in enumerate(vals):
        for i in range(n): b[i][j] = 48 + (x >> i & 1)
    return [int(c[::-1], 2) for c in b]

def need(ok):
    if not ok: raise Wrong

def differ(xs, ys):
    r = 0
    for x, y in zip(xs, ys): r |= x ^ y
    return r

# ---------------------------------------------------------------- test benches (ports only)
def boot(nl, W):
    s = PSim(nl, W); s.all("rst_n", 1); s.settle(); return s

PAIRS = [(a, b) for a in range(256) for b in range(256)]
_c = {}
def stim(key, make):
    if key not in _c: _c[key] = make()
    return _c[key]

def t_static(nl):
    """All 65,536 wire patterns from reset: valid iff both lanes are codewords; else silent wait or illegal."""
    W = 65536; wires = stim("st", lambda: cols(range(W), 16))
    def expect():
        code = {m: d for d, m in S2X8.items()}; va, il = bytearray(b"0" * W), bytearray(b"0" * W); da = [0] * W
        for x in range(W):
            lo, hi = x & 255, x >> 8
            if lo in code and hi in code: va[x] = 49; da[x] = code[lo] | code[hi] << 4
            elif any(pc(l) >= 2 and l not in code for l in (lo, hi)): il[x] = 49
        return int(va[::-1], 2), int(il[::-1], 2), cols(da, 8)
    va, il, da = stim("ste", expect); s = boot(nl, W); s.bus("wire_i", wires); s.settle()
    need(s.get("valid_o") == va and s.get("illegal_o") == il and s.get("link_ack_o") == 0)
    need(differ(s.vec("data_o"), da) & va == 0)
    s.all("ready_i", 1); s.settle(); need(s.get("valid_o") == 0 and s.get("illegal_o") == il and s.get("link_ack_o") == 0)
    s.all("ready_i", 0); s.settle(); need(s.get("link_ack_o") == va and s.get("valid_o") == 0)   # only words are acked

def t_pairs(nl):
    """Every ordered pair of bytes as consecutive words, full handshake, both ack phases, then mid-word reset."""
    W = 65536; A = stim("pa", lambda: cols([a for a, _ in PAIRS], 8)); B = stim("pb", lambda: cols([b for _, b in PAIRS], 8))
    wa = stim("pwa", lambda: cols([spec16(a) for a, _ in PAIRS], 16))
    wab = stim("pwb", lambda: cols([spec16(a) ^ spec16(b) for a, b in PAIRS], 16)); wb = [x ^ y for x, y in zip(wa, wab)]
    s = boot(nl, W); ack = 0; M = s.M
    for wires, data in ((wa, A), (wab, B), (wb, A)):
        half = [w if i % 8 < 4 else o for i, (w, o) in enumerate(zip(wires, s.vec("wire_i")))]
        s.bus("wire_i", half); s.settle()                                 # half the wires late: never an early word
        c = M                                                             # only words C,C (wires 0 and 2) are complete by now
        for i, x in enumerate(data): c &= x if i % 4 >= 2 else M ^ x
        need(s.get("valid_o") == c and s.get("illegal_o") == 0)
        s.bus("wire_i", wires); s.settle()
        need(s.get("valid_o") == M and s.get("illegal_o") == 0 and s.vec("data_o") == data and s.get("link_ack_o") == ack)
        s.all("ready_i", 1); s.settle(); need(s.get("valid_o") == 0 and s.get("illegal_o") == 0 and s.get("link_ack_o") == ack)
        s.all("ready_i", 0); s.settle(); ack ^= M; need(s.get("link_ack_o") == ack and s.get("valid_o") == 0)
    s.bus("wire_i", [w ^ x for w, x in zip(wb, wa)]); s.settle(); s.all("ready_i", 1); s.all("rst_n", 0); s.settle()
    need(s.get("link_ack_o") == 0 and s.get("valid_o") == 0)              # reset with a word pending
    s.all("ready_i", 0); s.bus("wire_i", [0] * 16); s.settle(); s.all("rst_n", 1); s.settle()
    need(s.get("link_ack_o") == 0 and s.get("valid_o") == 0 and s.get("illegal_o") == 0)
    s.bus("wire_i", wa); s.settle(); need(s.get("valid_o") == M and s.vec("data_o") == A)

def flips(maxk):
    return stim("fl%d" % maxk, lambda: [(d, sum(1 << i for i in c)) for d in range(256) for k in range(1, maxk + 1) for c in combinations(range(16), k)])

def t_flip(nl):
    """All single and double flips between completion and acceptance; then the flip heals and the word is taken."""
    F = flips(2); W = len(F); w0 = stim("f0", lambda: cols([spec16(d) for d, _ in F], 16)); w1 = stim("f1", lambda: cols([spec16(d) ^ f for d, f in F], 16))
    da = stim("fd", lambda: cols([d for d, _ in F], 8)); s = boot(nl, W)
    s.bus("wire_i", w0); s.settle(); need(s.get("valid_o") == s.M)
    s.bus("wire_i", w1); s.settle(); need(s.get("valid_o") == 0 and s.get("illegal_o") == s.M and s.vec("data_o") == da)
    s.all("ready_i", 1); s.settle(); need(s.get("valid_o") == 0 and s.get("link_ack_o") == 0)
    s.all("ready_i", 0); s.settle(); need(s.get("link_ack_o") == 0 and s.get("illegal_o") == s.M)
    s.bus("wire_i", w0); s.settle(); need(s.get("valid_o") == s.M and s.get("illegal_o") == 0 and s.vec("data_o") == da)
    s.all("ready_i", 1); s.settle(); s.all("ready_i", 0); s.settle(); need(s.get("link_ack_o") == s.M and s.get("valid_o") == 0)

def tie(nl, cells): return dict(nl, cells=nl["cells"] + cells)

def delayed(nl, nets, by=60):
    """the driver of each given net gets `by` extra gate delays"""
    m = dict(nl, cells=list(nl["cells"]))
    for q in nets:
        m["cells"] = [[t, {k: "z%s.0" % q if n == q and k in ("Y", "Q") else n for k, n in c.items()}] for t, c in m["cells"]]
        m["cells"] += [["BUF", {"A": "z%s.%d" % (q, i), "Y": "z%s.%d" % (q, i + 1) if i < by - 1 else q}] for i in range(by)]
    return m

def run_words(s, seq, w, ack):
    """one word on a decoder whose ready_i is driven by its own valid_o; checked at every step"""
    want = cols(seq, 8); seen = last = 0; s.bus("wire_i", cols(w, 16))
    for _ in range(400):
        go = s.step(); v = s.get("valid_o"); need(v & ~last & seen == 0 and v & differ(s.vec("data_o"), want) == 0); seen |= v; last = v
        if not go and not s.dirty: break
    need(seen == s.M and s.get("valid_o") == s.get("illegal_o") == 0 and s.get("link_ack_o") == ack)

def fast_ready(nl): return ["BUF", {"A": nl["ports"]["valid_o"][0], "Y": nl["ports"]["ready_i"][0]}]

def t_loop(nl):
    """Fastest legal consumer (ready_i tied to valid_o), then the same with the `prev` latches 60x slower, one at a time and all together: each word taken exactly once."""
    q = nl["nets"]["prev"]
    for slow in [[]] + [[x] for x in q] + [q]:
        s = boot(delayed(tie(nl, [fast_ready(nl)]), slow), 256); w = [0] * 256; ack = 0
        for r in (1, 7, 85):
            seq = [(d * r + 3 * r) % 256 for d in range(256)]; w = [x ^ spec16(d) for x, d in zip(w, seq)]; ack ^= s.M; run_words(s, seq, w, ack)

def t_early(nl):
    """ready_i already high and completion 60x slower than decoding: the word is still offered on valid_o before it is acked."""
    s = boot(delayed(nl, nl["nets"]["cpl"]), 256); seq = list(range(256)); s.all("ready_i", 1); s.settle(); run_words(s, seq, [spec16(d) for d in seq], 0)
    s.all("ready_i", 0); s.settle(); need(s.get("link_ack_o") == s.M and s.get("valid_o") == 0)

def t_stream(nl):
    """Sender that answers each ack at once, one lane 20 steps later than the other, one `prev` latch 60x slower: 3 words in order and no steady false alarm."""
    seqs = [[(d * r + 3 * r) % 256 for d in range(256)] for r in (1, 7, 85)]; acc = [0] * 256; ws = []
    for q in seqs: acc = [x ^ spec16(d) for x, d in zip(acc, q)]; ws.append(cols(acc, 16))
    data = [cols(q, 8) for q in seqs]
    for slow in range(16):
        s = boot(delayed(tie(nl, [fast_ready(nl)]), [nl["nets"]["prev"][slow]]), 256); M = s.M
        acked = [M, 0, 0, 0]; offered = [0, 0, 0]; log = [(0, 0)] * 21; alarm = [M] * 12; last = quiet = 0
        for _ in range(1500):
            for i in range(16):
                c1, c2 = log[-21 if i // 8 == slow // 8 else -1]; s.set("wire_i", i, ws[0][i] & ~c1 | ws[1][i] & c1 & ~c2 | ws[2][i] & c2)
            go = s.step(); v, k = s.get("valid_o"), s.get("link_ack_o"); up = v & ~last; last = v
            for j in (2, 1, 0): offered[j] |= up & (offered[j - 1] if j else M)
            need(up & (offered[2] & ~acked[2] | offered[1] & ~acked[1]) == 0)          # never offered again before its ack
            for j in range(3): need(v & acked[j] & ~acked[j + 1] & differ(s.vec("data_o"), data[j]) == 0)
            for j in (3, 2, 1): acked[j] |= acked[j - 1] & (k if j % 2 else M ^ k)
            alarm = alarm[1:] + [s.get("illegal_o")]; steady = M
            for x in alarm: steady &= x
            need(steady == 0); log = log[1:] + [(acked[1], acked[2])]
            quiet = 0 if go or s.dirty or log[0] != log[-1] else quiet + 1
            if quiet > 1: break                                                # the late lane has been applied and settled
        need(acked[3] == M and offered[2] == M and s.get("valid_o") == 0)

def t_retract(nl):
    """One lane completes, any subset of its 8 wires then flips, and only then the other lane completes: valid iff both lanes are codewords."""
    code = {m: d for d, m in S2X8.items()}; C = [(d, f) for d in range(16) for f in range(256)]; W = len(C)
    for lane in (0, 1):
        sh, ot = 8 * lane, 8 - 8 * lane; o = S2X8[6] << ot; s = boot(nl, W)
        s.bus("wire_i", cols([S2X8[d] << sh for d, _ in C], 16)); s.settle(); need(s.get("valid_o") == s.get("illegal_o") == 0)
        s.bus("wire_i", cols([(S2X8[d] ^ f) << sh for d, f in C], 16)); s.settle()
        s.bus("wire_i", cols([(S2X8[d] ^ f) << sh | o for d, f in C], 16)); s.settle(); va = il = 0; da = []
        for i, (d, f) in enumerate(C):
            x = S2X8[d] ^ f; both = lambda y: y & 15 and y >> 4; two = lambda y: y & 5 == 5
            held = (both(x) or (both(S2X8[d]) and x)) or (two(x) or (two(S2X8[d]) and x & 5))
            va |= (x in code) << i; il |= bool(x not in code and (pc(x) >= 2 or held)) << i; da.append(code.get(x, 0) << sh // 2 | 6 << ot // 2)
        need(s.get("valid_o") == va and s.get("illegal_o") == il and differ(s.vec("data_o"), cols(da, 8)) & va == 0)

def t_glitch(nl):
    """Short flips on each wire after acceptance: at 24 instants of the return-to-zero, and on the idle link while ready_i is still high."""
    C = [(d, j) for d in range(0, 256, 5) for j in range(16)] + [(204, j) for j in range(16)]; W = len(C); nxt = [(d * 7 + 27) % 256 for d, _ in C]
    w0 = cols([spec16(d) for d, _ in C], 16); hit = cols([1 << j for _, j in C], 16); w1 = [a ^ b for a, b in zip(w0, cols([spec16(d) for d in nxt], 16))]
    for k in range(24):
        s = boot(nl, W); s.bus("wire_i", w0); s.settle(); s.all("ready_i", 1)
        while s.get("valid_o"): s.step()
        for _ in range(k): s.step()
        s.bus("wire_i", [a ^ b for a, b in zip(w0, hit)]); s.step(); s.step(); need(s.get("valid_o") == 0)
        if k == 23: s.settle(); s.all("ready_i", 0); s.settle()             # idle flip outlives ready_i, then heals
        s.bus("wire_i", w0); s.settle(); s.all("ready_i", 0); s.settle(); need(s.get("link_ack_o") == s.M and s.get("valid_o") == s.get("illegal_o") == 0)
        s.bus("wire_i", w1); s.settle(); need(s.get("valid_o") == s.M and s.vec("data_o") == cols(nxt, 8))

def t_enc(nl):
    """Every ordered pair of bytes: wires move by exactly the two codewords, one word per ack, stall without ack, reset mid-word."""
    W = 65536; A = stim("pa", lambda: cols([a for a, _ in PAIRS], 8)); B = stim("pb", lambda: cols([b for _, b in PAIRS], 8))
    wa = stim("pwa", lambda: cols([spec16(a) for a, _ in PAIRS], 16)); wab = stim("pwb", lambda: cols([spec16(a) ^ spec16(b) for a, b in PAIRS], 16))
    s = boot(nl, W); M = s.M; ack = 0; prev = [0] * 16
    need(s.vec("wire_o") == prev and s.get("src_ack_o") == 0)
    for data, wires in ((A, wa), (B, wab)):
        s.bus("data_i", data); s.settle(); need(s.vec("wire_o") == prev and s.get("src_ack_o") == 0)
        s.all("req_i", 1); s.settle(); need(s.vec("wire_o") == wires and s.get("src_ack_o") == M)
        s.bus("data_i", [M ^ x for x in data]); s.settle(); need(s.vec("wire_o") == wires)
        s.all("req_i", 0); s.settle(); need(s.vec("wire_o") == wires and s.get("src_ack_o") == 0)
        s.all("req_i", 1); s.settle(); need(s.vec("wire_o") == wires and s.get("src_ack_o") == 0)   # no ack yet: stall
        s.all("req_i", 0); s.settle(); ack ^= M; s.set("link_ack_i", 0, ack); s.settle(); need(s.vec("wire_o") == wires and s.get("src_ack_o") == 0); prev = wires
    s.bus("data_i", A); s.settle(); s.all("req_i", 1); s.settle(); need(s.get("src_ack_o") == M and s.vec("wire_o") == [x ^ y for x, y in zip(wab, wa)])
    s.all("rst_n", 0); s.settle(); need(s.vec("wire_o") == [0] * 16 and s.get("src_ack_o") == 0)     # reset after an odd word, wires high
    s.all("req_i", 0); s.settle(); s.all("rst_n", 1); s.settle(); need(s.vec("wire_o") == [0] * 16)
    s.bus("data_i", A); s.settle(); s.all("req_i", 1); s.settle(); need(s.vec("wire_o") == wa and s.get("src_ack_o") == M)

def t_enc_fast(nl):
    """Fastest legal sender (req_i = not src_ack_o): exactly one word leaves per ack."""
    p = nl["ports"]; s = PSim(tie(nl, [["$_NOT_", {"A": p["src_ack_o"][0], "Y": p["req_i"][0]}]]), 256); w = [0] * 256; ack = 0
    for i, r in enumerate((1, 7, 85)):
        seq = [(d * r + 3 * r) % 256 for d in range(256)]; s.bus("data_i", cols(seq, 8)); s.settle(); w = [x ^ spec16(d) for x, d in zip(w, seq)]
        if i: ack ^= s.M; s.set("link_ack_i", 0, ack)
        else: s.all("rst_n", 1)
        s.settle(); need(s.vec("wire_o") == cols(w, 16))

TESTS = {"decoder": (("static", t_static), ("pairs", t_pairs), ("flips", t_flip), ("retract", t_retract), ("glitch", t_glitch), ("fast-ready", t_loop), ("early-ready", t_early), ("stream", t_stream)),
         "encoder": (("words", t_enc), ("fast-sender", t_enc_fast))}

def verdict(side, nl):
    """name of the first test that rejects this netlist, or None"""
    for name, t in TESTS[side]:
        try: t(nl)
        except Wrong: return name
        except Unsettled: return name + " (oscillates)"
    return None

# ---------------------------------------------------------------- D5: flips after completion
def former(nl):
    """The first published decoder: raw completion drives valid_o, nothing is captured, no live check."""
    out = []
    for t, p in nl["cells"]:
        if p.get("Y") == nl["nets"]["ok"][0]: t, p = "$_OR_", {"A": "1", "B": "1", "Y": p["Y"]}
        elif t == "$_DLATCH_N_": p = dict(p, E="0")                 # `cap` always transparent
        out.append([t, p])
    return dict(nl, cells=out)

def flip_run(nl, F):
    s = boot(nl, len(F)); s.bus("wire_i", cols([spec16(d) for d, _ in F], 16)); s.settle()
    s.bus("wire_i", cols([spec16(d) ^ f for d, f in F], 16)); s.settle()
    quiet = s.get("valid_o") & ~s.get("illegal_o")
    return quiet, quiet & differ(s.vec("data_o"), cols([d for d, _ in F], 8))

def chunk(args):
    """16 bytes x all 65,536 flip sets. Returns (valid_o high, illegal_o low, data_o wrong), flip set 0 excluded."""
    nl, d0 = args; n = 16; W = n << 16; low = []
    for i in range(16):
        x, w = ((1 << (1 << i)) - 1) << (1 << i), 2 << i
        while w < W: x |= x << w; w *= 2
        low.append(x)
    hi = lambda f, k: [int.from_bytes(b"".join((b"\xff" if f(d) >> i & 1 else b"\0") * 8192 for d in range(d0, d0 + n)), "little") for i in range(k)]
    w0, da = hi(spec16, 16), hi(lambda d: d, 8); skip = sum(1 << (d << 16) for d in range(n))
    s = boot(nl, W); s.bus("wire_i", w0); s.settle(); need(s.get("valid_o") == s.M and s.vec("data_o") == da)
    s.bus("wire_i", [a ^ b for a, b in zip(w0, low)]); s.settle(); live = s.M ^ skip
    return pc(s.get("valid_o") & live), pc(live & ~s.get("illegal_o")), pc(differ(s.vec("data_o"), da) & live)

def sec_flips(nl, pool):
    print("\n== 1. Wire flips after completion, before the consumer accepts")
    L = [(d | 0x90, 1 << j) for d in range(16) for j in range(8)]; old = former(nl)
    q, bad = flip_run(old, L); i = L.index((0x91, 1 << 5))
    check("NEGCTL", "F1 former decoder (raw completion as valid_o), one lane: undetected single flips and wrong bytes", (pc(q), pc(bad)) == (32, 25) and bad >> i & 1,
          "%d/128 undetected, %d/128 wrong data, witness 0x91 with wire 5 dropped" % (pc(q), pc(bad)))
    q, bad = flip_run(nl, L); check("EXACT", "F2 this decoder, same 128 flips", q == bad == 0, "0/128 undetected, 0/128 wrong data")
    for k, n in ((1, 4096), (2, 30720)):
        F = [f for f in flips(2) if pc(f[1]) == k]; q0, b0 = flip_run(old, F); q, bad = flip_run(nl, F)
        check("EXACT", "F3 both lanes, all 256 bytes, every %s flip" % ("single" if k == 1 else "double"), len(F) == n and q == bad == 0, "%d cases: undetected %d -> 0, wrong data %d -> 0" % (n, pc(q0), pc(b0)))
    r = [sum(x) for x in zip(*pool.map(chunk, [(nl, d) for d in range(0, 256, 16)], chunksize=1))]
    check("EXACT", "F4 every non-empty flip set of the 16 wires, all 256 bytes: valid_o low, illegal_o high, data_o unchanged", r == [0, 0, 0], "%d cases" % (256 * 65535))
    t_flip(nl); check("EXACT", "F5 single and double flips never cause an ack; when the wires recover, the same byte is offered and acked once", True)
    al = Counter(); W = [(d, spec16(d) ^ 1 << i ^ 1 << j) for d in range(256) for i, j in combinations(range(16), 2)]
    wrong = sum(w in WORD for _, w in W); one = sum(spec16(d) ^ 1 << i in WORD for d in range(256) for i in range(16))
    check("EXACT", "F6 LIMIT, flips that arrive WITH the word: no single flip is a codeword, but some double flips are and no decoder can see them", one == 0 and wrong > 0, "single 0/4096, double %d/%d" % (wrong, len(W)))

# ---------------------------------------------------------------- timed pulses
def pulse_run(nl, toks, order, seed, wire, t0, width):
    """Whole link; consumer reads valid_o and data_o together, waits for a steady valid_o,
    and keeps the word only if illegal_o is low after valid_o falls."""
    sim = V.Sim(); sim.init = []; rng = V.lcg(seed)
    E, D = V.inst(sim, nl["encoder"], "e", rng), V.inst(sim, nl["decoder"], "d", rng)
    ws = [sim.cell("WIRE", {"A": a, "Y": "w%d" % j}, 1) for j, a in enumerate(E["wire_o"])]
    xs = [sim.cell("$_XOR_", {"A": "w%d" % j, "B": "hit%d" % j, "Y": b}, 1) for j, b in enumerate(D["wire_i"])]
    ack = sim.cell("WIRE", {"A": D["link_ack_o"][0], "Y": E["link_ack_i"][0]}, 200)
    for c in sim.init + ws + xs + [ack]: sim.evalc(c, None, 0)
    sim.run()
    for m in (E, D): sim.put(m["rst_n"][0], 1)
    sim.run(); base = sim.t; got, st, mark = [], {"i": 0, "n": 0}, []
    def send():
        i = st["i"]
        if i >= len(toks): return
        on = [j for j in range(16) if spec16(toks[i]) >> j & 1]
        for r, x in enumerate(order): ws[on[x]][2] = 5 + 60 * r
        for b in range(8): sim.put(E["data_i"][b], toks[i] >> b & 1, 40)
        sim.put(E["req_i"][0], 1, 120); st["i"] += 1
    def launched(v):
        if v: st["n"] += 1; sim.put(E["req_i"][0], 0, 60)            # word n is on the wires from now on
        else: send()
    sim.hook[E["src_ack_o"][0]] = launched
    val, ill, rdy = D["valid_o"][0], D["illegal_o"][0], D["ready_i"][0]
    c = {"id": 0, "held": None}                                    # id changes on every valid_o edge and cancels stale timers
    def edge(v):
        c["id"] += 1
        if v and c["held"] is None: sim.put("smp", c["id"], 60)    # valid_o must have been high for 60 units
        if not v and c["held"] is not None: sim.put("end", c["id"], 40)
    def smp(i):
        if i == c["id"] and c["held"] is None: c["held"] = st["n"], sum(sim.v[n] << b for b, n in enumerate(D["data_o"])); sim.put(rdy, 1, 5)
    def end(i):
        if i != c["id"] or c["held"] is None: return
        if not sim.v[ill]: got.append(c["held"])                   # commit rule: valid_o fell and illegal_o is low
        c["held"] = None; sim.put(rdy, 0, 5)
    sim.v["smp"] = sim.v["end"] = 0; sim.hook["smp"], sim.hook["end"], sim.hook[val] = smp, end, edge
    for k in ("cpl", "tok"): sim.hook["d%d" % nl["decoder"]["nets"][k][0]] = lambda v, k=k: mark.append((k, v, sim.t - base))
    if wire is not None:
        sim.put("hit%d" % wire, 1, t0)
        if width: sim.put("hit%d" % wire, 0, t0 + width)
    send()
    try: sim.run(30000)
    except RuntimeError: mark.append(("runt", 1, sim.t - base))
    return got, mark

PULSES = (1, 3, 10, 30, 100, 0)                       # 0 = the flip never goes away
def pulse_job(a):
    nl, toks, order, seed = a; got, mark = pulse_run(nl, toks, order, seed, None, 0, 0)
    if got != list(enumerate(toks, 1)): raise RuntimeError("clean link failed")
    up = [t for k, v, t in mark if k == "cpl" and v]; acc = [t for k, v, t in mark if k == "tok" and v]
    n = Counter()
    for wire in range(16):
        for t0 in range(up[1] + 6, acc[1] + 1, 3):    # word 2 of 3, from `cap` closed (5 units after completion at most) to accepted
            for width in PULSES:
                g, mk = pulse_run(nl, toks, order, seed, wire, t0, width); word = rises = 0; runt = mk[-1][0] == "runt"
                for k, v, _ in mk:
                    if v and k == "cpl": rises = 0
                    if v and k == "tok": rises += 1; runt = runt or rises > 1
                hit = [x for i, x in g if i == 2]; nxt = [x for i, x in g if i > 2]   # bytes kept from the attacked word, and after it
                if [x for i, x in g if i < 2] != toks[:1]: raise RuntimeError("word 1 was damaged")
                k = "WRONG" if hit not in ([], toks[1:2]) else "next-word" if nxt not in ([], toks[2:]) else "stopped" if not nxt else "delivered" if hit else "lost"
                n["runs"] += 1; n[k] += 1; n["runt"] += runt; n[k + " without runt"] += not runt
    return n

def sec_pulses(nl, pool):
    print("\n== 2. Timed pulses on the running link, random gate delays 1..5")
    old = dict(nl, decoder=former(nl["decoder"])); cs = ((0x91, (0, 1, 2, 3), 21), (0xCC, (3, 1, 0, 2), 22), (0x00, (2, 3, 1, 0), 23), (0xC6, (1, 0, 3, 2), 24),
                                                              (0x91, (3, 2, 1, 0), 25), (0x5C, (0, 2, 1, 3), 26), (0xFF, (1, 3, 0, 2), 27), (0x27, (2, 0, 3, 1), 28))
    r = pool.map(pulse_job, [(x, [0x3C, b, 0xA5], o, sd) for x in (nl, old) for b, o, sd in cs], chunksize=1)
    n, m = sum(r[:len(cs)], Counter()), sum(r[len(cs):], Counter()); show = lambda c: ", ".join("%s=%d" % (k, c[k]) for k in ("runs", "delivered", "stopped", "lost", "next-word", "WRONG"))
    check("NEGCTL", "U1 former decoder: the attacked word is delivered wrong or twice", m["WRONG"] > 0, show(m))
    check("EXACT", "U2 this decoder, pulses of width 1, 3, 10, 30, 100 and for ever on each wire: the attacked word is never delivered wrong or twice", n["WRONG"] == 0, show(n))
    check("EXACT", "U3 LIMIT, in these runs a word is lost only when the pulse meets ready_i at the accept latch and leaves a runt on `tok` (metastability); a clean consumer-rejection race can also lose a word (width-40 pulse, seed 1013, byte 0xe2, wire 3, t0=979: 9/19,968 fresh runs, zero wrong words)", n["lost without runt"] == 0, "lost=%d of %d runs with a runt" % (n["lost"], n["runt"]))
    print("      LIMIT: next-word=%d (%d without a runt) counts pulses that outlast acceptance and corrupt the arrival of the FOLLOWING word, the exposure in E3" % (n["next-word"], n["next-word without runt"]))

# ---------------------------------------------------------------- D6: mutation testing
SWAP = {"$_AND_": "$_OR_", "$_OR_": "$_AND_", "$_XOR_": 9, "$_NOT_": "BUF"}
def mutants(t):
    """(family, replacement cell) for one gate"""
    if t in STATE: return [("swap", t + "edge"), ("stuck", "SA0"), ("stuck", "SA1"), ("state", t + "dinv")] + [("state", t + x) for x in ("norst", "open") if t + x in STATE]
    out = [("swap", SWAP[t]), ("stuck", "SA0"), ("stuck", "SA1")]
    if t in TWO: out += [("pin", tt) for tt in {8: (10, 12), 14: (10, 12), 6: (3, 5, 10, 12)}[TWO[t]]]      # one input stuck at 0 or 1
    return out

def mutate(mod, i, new):
    cells = list(mod["cells"]); cells[i] = [new, cells[i][1]]; return dict(mod, cells=cells)

_NL = {}
def mutant_job(a):
    side, i, fam, new = a; return side, i, fam, new, verdict(side, mutate(_NL[side], i, new))

def sec_mutants(nl, pool):
    print("\n== 3. Mutation testing: change one gate, run the port-level tests above, count who notices")
    for side in ("encoder", "decoder"): check("EXACT", "M0 unmodified %s passes every test" % side, verdict(side, nl[side]) is None)
    jobs = [(side, i, f, m) for side in ("encoder", "decoder") for i, (t, _) in enumerate(nl[side]["cells"]) for f, m in mutants(t)]
    res = pool.map(mutant_job, jobs, chunksize=8); by = {}
    for side, i, f, m, v in res: by.setdefault((side, f), Counter())["killed" if v else "survived"] += 1
    for k, c in sorted(by.items()): print("      %-8s %-6s killed %d of %d" % (k + (c["killed"], sum(c.values()))))
    print("      first killer: " + ", ".join("%s=%d" % x for x in sorted(Counter(v for *_, v in res if v).items())))
    live = [r for r in res if not r[4]]
    name = lambda side, i: next((k for k, b in nl[side]["nets"].items() if nl[side]["cells"][i][1].get("Y", nl[side]["cells"][i][1].get("Q")) in b), "internal")
    for side, i, f, m, _ in live: print("      SURVIVES %s cell %d %s (%s) -> %s [%s]" % (side, i, nl[side]["cells"][i][0], name(side, i), m, f))
    n = sum(f == "swap" for _, _, f, _, _ in res)
    check("EXACT", "M1 one gate swap per cell (AND/OR, XOR/XNOR, NOT/buffer, opposite clock or enable)", n == sum(len(nl[s]["cells"]) for s in ("encoder", "decoder")) and not [r for r in live if r[2] == "swap"], "%d/%d killed" % (n, n))
    check("EXACT", "M2 every stuck-at, input-stuck, reset-less, inverted-data and always-open mutant", not live, "%d/%d killed including M1" % (len(res), len(res)))

def main():
    nl, h = V.load()
    print("S2x8 CODEC -- FAULT INJECTION AND MUTATION TESTS")
    check("EXACT", "B1 netlist is bound to the shipped RTL by SHA-256", nl["sv_sha256"] == h)
    for side in TESTS:
        for name, t in TESTS[side]: t(nl[side]); check("EXACT", "B2 %s %s: %s" % (side, name, t.__doc__.strip()), True)
    _NL.update(nl)
    with multiprocessing.get_context("fork").Pool(min(8, os.cpu_count() or 1)) as pool:      # map keeps order: output does not depend on the pool
        sec_flips(nl["decoder"], pool); sec_pulses(nl, pool); sec_mutants(nl, pool)
    print("\nALL CHECKS PASSED: " + ", ".join("%s=%d" % (k, COUNT[k]) for k in sorted(COUNT)))

if __name__ == "__main__":
    main()
