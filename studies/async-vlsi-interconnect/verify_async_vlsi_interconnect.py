"""Exact verifier for ASYNC_VLSI_INTERCONNECT_THEOREMS.md (integers, Fractions, SymPy; no floats)."""
import hashlib, heapq, json, os
from fractions import Fraction as F
from itertools import combinations, permutations, product
from math import comb, factorial
import sympy as sp

HERE = os.path.dirname(os.path.abspath(__file__))
LAMS = (0, 1, 2, 4, 5)
COUNT = {}

def check(tag, name, ok, detail=""):
    if not ok:
        raise RuntimeError("FAILED [%s] %s %s" % (tag, name, detail))
    COUNT[tag] = COUNT.get(tag, 0) + 1
    print("[%s] %s%s" % (tag, name, (" :: " + str(detail)) if detail != "" else ""))

def head(s):
    print("\n== " + s)

pc = int.bit_count

# ---------------------------------------------------------------- wire physics
def ab(P, N, n):
    """dv^T C dv = a + b*lambda, C_g = 1, n wires between two grounded boundary shields."""
    w = pc(P) + pc(N)
    same = pc(P & (P >> 1)) + pc(N & (N >> 1))
    opp = pc(P & (N >> 1)) + pc(N & (P >> 1))
    return w, 2 * w - 2 * same + 2 * opp

def klass(P, N, n):
    """max over switching wires of k, where Miller delay factor = 1 + k*lambda."""
    m, best = P | N, 0
    for i in range(n):
        if m >> i & 1:
            me, k = P >> i & 1, 0
            for j in (i - 1, i + 1):
                if j < 0 or j >= n or not (m >> j & 1): k += 1
                elif (P >> j & 1) != me: k += 2
            best = max(best, k)
    return best

def mask_class(masks):
    """Transition-signalled code, all sign patterns reachable: each switching neighbour costs 2."""
    best = 0
    for m in masks:
        t = (m & (m >> 1)) | (m & (m << 1))
        both = (m >> 1) & (m << 1) & m
        best = max(best, 4 if both else 3 if t else 2 if m else 0)
    return best

def indep(n):
    return [m for m in range(1 << n) if not m & (m >> 1)]

def lightest(ms, k):
    return sorted(ms, key=lambda m: (pc(m), m))[:k]

def mean(xs):
    xs = list(xs)
    return F(sum(xs), len(xs))

def fib(n):
    a, b = 0, 1
    for _ in range(n): a, b = b, a + b
    return a

def antichain(S):
    return not any(s != t and s & t == s for s in S for t in S)

# ================================================================ 1. physics
def sec_physics():
    head("1. Wire physics: energy, delay and skew")
    lam = sp.Symbol("lambda", nonnegative=True)
    for n in (2, 3, 4, 5):
        C = sp.zeros(n)
        for i in range(n):
            C[i, i] = 1 + 2 * lam
            if i: C[i, i-1] = C[i-1, i] = -lam
        u = sp.Matrix(sp.symbols("u0:%d" % n)); v = sp.Matrix(sp.symbols("v0:%d" % n)); d = v - u
        diss = (v.T * C * d)[0] - (v.T * C * v)[0] / 2 + (u.T * C * u)[0] / 2 - (d.T * C * d)[0] / 2
        check("SYMPY", "P1 n=%d supply energy - stored change = (1/2) dv^T C dv" % n, sp.expand(diss) == 0)
        x = sp.Symbol("x")
        p = [sp.Integer(1), x - 1 - 2 * lam]
        for _ in range(2, n + 1): p.append(sp.expand((x - 1 - 2 * lam) * p[-1] - lam**2 * p[-2]))
        cp = (x * sp.eye(n) - C).det(method="berkowitz")
        check("SYMPY", "P2 n=%d charpoly(C) obeys p_n=(x-1-2L)p_(n-1)-L^2 p_(n-2)" % n, sp.expand(cp - p[n]) == 0)
    bad = tot = 0
    for n in range(1, 8):
        for d in product((-1, 0, 1), repeat=n):
            P = sum(1 << i for i in range(n) if d[i] == 1); N = sum(1 << i for i in range(n) if d[i] == -1)
            a, b = ab(P, N, n)
            e = (0,) + d + (0,)
            qf = sum(z*z for z in d), sum((e[i]-e[i+1])**2 for i in range(n+1))
            ks = [sum(abs(e[i]-e[j]) for j in (i-1, i+1)) for i in range(1, n+1) if e[i]]
            tot += 1
            if (a, b) != qf or (len(ks), sum(ks)) != (a, b) or (ks and max(ks) != klass(P, N, n)): bad += 1
    check("EXACT", "P3 dv^T C dv = SUM of Miller factors of the switching wires (all d in {-1,0,1}^n, n<=7)", bad == 0, "%d vectors" % tot)
    bad = 0
    for n in (2, 3, 4, 5):
        for d in product((-1, 0, 1), repeat=n):
            P = sum(1 << i for i in range(n) if d[i] == 1); N = sum(1 << i for i in range(n) if d[i] == -1)
            sep = pc(P | N)
            a, b = ab(P, N, n)
            if (2 * sep - b) != 2 * sum(d[i] * d[i+1] for i in range(n-1)): bad += 1
    check("EXACT", "P4 fully skewed energy - simultaneous energy = 2*lambda*sum d_i d_(i+1)", bad == 0)
    check("EXACT", "P4a skew-invariant for every sign pattern iff no two adjacent wires switch together",
          all((not m & (m >> 1)) == all(ab(s, m ^ s, 6)[1] == 2 * pc(m) for s in range(64) if s & m == s) for m in range(64)))

# ================================================================ 2. trace theorem
def brute_energy(masks, n):
    A = B = 0
    for v in range(1 << n):
        for m in masks:
            a, b = ab(m & ~v, m & v, n); A += a; B += b
    k = len(masks) << n
    return F(A, k), F(B, k)

S2X8 = {}
for _d in range(16):
    S2X8[_d] = 0b101 if _d == 12 else (1 << (_d >> 2)) | (16 << (_d & 3))

def sec_trace():
    head("2. Trace theorem: E = sum_i alpha_i C_ii for state-independent transition codes")
    tests = [("NRZ n=4", list(range(16)), 4), ("LEDR/dual-rail", [1, 2], 2), ("2-phase 1-of-4", [1, 2, 4, 8], 4),
             ("LWC 2b/3w", [0, 1, 2, 4], 3), ("Bus-Invert 4+1", [m for m in range(32) if pc(m) <= 2], 5),
             ("S2x8", list(S2X8.values()), 8)]
    for nm, ms, n in tests:
        A, B = brute_energy(ms, n); al = mean(pc(m) for m in ms)
        check("EXACT", "T1 %s: all states x symbols" % nm, (A, B) == (al, 2 * al), "alpha=%s, E=alpha(1+2L)" % al)
    for N in (2, 4, 8, 16, 32):
        b = N.bit_length() - 1
        r = F(1, b) / F(1, 2)
        print("      2-phase 1-of-%-2d energy/bit vs free-clock NRZ: ratio %s (%s)" % (N, r, "loses" if r > 1 else "TIES" if r == 1 else "wins"))
    check("EXACT", "T2 one-hot beats NRZ energy iff log2 N > 2; 1-of-4 is an exact tie", all((F(1, j) < F(1, 2)) == (j > 2) and (F(1, j) == F(1, 2)) == (j == 2) for j in range(1, 200)))

# ================================================================ 3. impossibility on free-clock axes
def sec_impossible():
    head("3. Obstruction: with a free clock no DI code is Pareto-optimal")
    n, cnt = 4, 0
    for fam in range(1, 1 << 16):
        S = [s for s in range(16) if fam >> s & 1]
        if len(S) < 2 or not antichain(S): continue
        cnt += 1
        h = max(S, key=lambda s: (pc(s), s)); T = [s for s in S if s != h] + [0]
        if not (len(set(T)) == len(S) and sum(map(pc, T)) < sum(map(pc, S)) and mask_class(T) <= mask_class(S)):
            raise RuntimeError("swap theorem failed")
    check("EXACT", "O1 swap theorem: replace heaviest word by 'no transition' => same wires/rate, E strictly lower, D no worse", True, "all %d DI codes with |S|>=2 on 4 wires" % cnt)
    di, sy = mean(map(pc, [1, 2, 4, 8])), mean(map(pc, [0, 1, 2, 4]))
    check("EXACT", "O1a 2 bits: sync LWC on 3 wires (alpha=%s) beats 2-phase 1-of-4 on 4 wires (alpha=%s), same Miller class" % (sy, di),
          sy < di and mask_class([0, 1, 2, 4]) == mask_class([1, 2, 4, 8]) == 2)
    check("EXACT", "O2 one wire carries no DI code: max antichain of 2^[1] is 1", max(len(S) for r in range(3) for S in combinations((0, 1), r) if antichain(S)) == 1)

# ================================================================ 4. DI = antichain = AUED
def sec_di():
    head("4. DI <=> antichain <=> detects all unidirectional errors; Sperner limits")
    n, fams = 3, 0
    for fam in range(1 << 8):
        S = {s for s in range(8) if fam >> s & 1}
        prem = False
        for t in S:
            for o in permutations([i for i in range(n) if t >> i & 1]):
                got = 0
                if got in S and got != t: prem = True
                for i in o:
                    got |= 1 << i
                    if got in S and got != t: prem = True
        aued = not any(s != t and (s & t == s or s & t == t) for s in S for t in S)
        if (not prem) != antichain(S) or aued != antichain(S): raise RuntimeError("DI/AUED equivalence")
        fams += 1
    check("EXACT", "D1 premature completion under some arrival order <=> not antichain <=> some unidirectional error undetected", True, "all %d codes on 3 wires" % fams)
    for n in range(1, 9):
        chains = [[0]]
        for i in range(n):
            new = []
            for c in chains:
                new.append(c + [c[-1] | 1 << i])
                if len(c) > 1: new.append([x | 1 << i for x in c[:-1]])
            chains = new
        ok = sorted(x for c in chains for x in c) == list(range(1 << n)) and all(a & b == a for c in chains for a, b in zip(c, c[1:]))
        if not (ok and len(chains) == comb(n, n // 2)): raise RuntimeError("chain decomposition")
    check("EXACT", "D2 Sperner bound certified by explicit symmetric chain covers, n=1..8", True)
    mn = {b: next(n for n in range(1, 40) if comb(n, n // 2) >= 1 << b) for b in (1, 2, 3, 4, 8, 16, 32)}
    check("EXACT", "D3 minimum DI wires for b bits", mn[8] == 11 and comb(10, 5) == 252, "%s; 8 bits: C(10,5)=252 < 256" % mn)
    k = 4; berger = [d | ((k - pc(d)) << k) for d in range(16)]
    borden = [m for m in range(32) if pc(m) % 2 == 0]
    check("EXACT", "D4 Berger code (4+3 wires) is an antichain hence DI", antichain(berger), "7 wires vs Sperner minimum %d" % mn[4])
    check("NEGCTL", "D5 Borden t=1 code (weights = 0 mod 2, n=5) is NOT DI", not antichain(borden), "|S|=%d" % len(borden))

# ================================================================ 5. strobe-charged optimum
def shadow(m, k):
    s = 0
    while m > 0 and k > 0:
        a = k
        while comb(a + 1, k) <= m: a += 1
        m -= comb(a, k); s += comb(a, k - 1); k -= 1
    return s

def di_opt(n, M):
    """min total weight of an M-element antichain in 2^[n] (Clements / Daykin-Godfrey-Hilton profile criterion)."""
    st = {(0, 0): 0}
    for k in range(n, -1, -1):
        nx = {}
        for (g, c), w in st.items():
            sh = shadow(g, k + 1)
            for f in range(0, min(comb(n, k) - sh, M - c) + 1):
                key = (g and sh) + f, c + f
                if w + f * k < nx.get(key, 1 << 60): nx[key] = w + f * k
        st = nx
    r = [w for (g, c), w in st.items() if c == M]
    return min(r) if r else None

def sec_strobe():
    head("5. Timing reference charged: DI vs the BEST strobed synchronous code (exact optima, alpha per word)")
    best = {}
    for fam in range(1, 1 << 16):
        S = [s for s in range(16) if fam >> s & 1]
        if antichain(S):
            w = sum(map(pc, S)); best[len(S)] = min(w, best.get(len(S), w))
    check("EXACT", "S0 profile DP = brute force over all antichains of 2^[4]", all(di_opt(4, M) == best.get(M) for M in range(1, 8)), best)
    win = tie = 0; tab = {}; lose, inf = [], []
    for b in range(1, 6):
        row = []
        for n in range(b + 1, 11):
            sy = 1 + mean(map(pc, lightest(range(1 << (n - 1)), 1 << b)))
            w = di_opt(n, 1 << b); di = None if w is None else F(w, 1 << b); tab[b, n] = (di, sy)
            r = "inf" if di is None else "WIN" if di < sy else "TIE" if di == sy else "LOSE"
            win += r == "WIN"; tie += r == "TIE"; lose += [(b, n)] * (r == "LOSE"); inf += [(b, n)] * (r == "inf")
            row.append("n=%d:%s/%s %s" % (n, di if di is not None else "-", sy, r))
        print("      b=%d  DI/strobed  " % b + "  ".join(row))
    check("EXACT", "S1 b<=5, b<n<=10 (b,n)-grid: DI has strictly lower energy at equal wires except where listed",
          tie == 0 and win == 30 and lose == [(4, 6)] and inf == [(2, 3), (3, 4), (4, 5), (5, 6)], "WIN=%d TIE=%d LOSE=%s DI-infeasible=%s" % (win, tie, lose, inf))
    check("EXACT", "S2 b=1: LEDR/dual-rail (alpha 1) strictly dominates NRZ+strobe (alpha 3/2) on the same 2 wires", tab[1, 2] == (1, F(3, 2)))
    for K in (1, 2, 3, 4, 5, 8):
        s = F(3, 4) * K + 1
        print("      K=%d digits (%2d bits): 2-phase 1-of-4 alpha=%s, %d wires | 3-wire LWC+strobe alpha=%s, %d wires" % (K, 2*K, K, 4*K, s, 3*K+1))
    check("EXACT", "S3 strobe amortisation of ONE code pair: replicated 1-of-4 beats 3-wire LWC + one strobe iff K<4, ties at 8 bits, loses beyond",
          all((K < F(3, 4) * K + 1) == (K < 4) and (K == F(3, 4) * K + 1) == (K == 4) for K in range(1, 200)))

def sparse_words(n, m): return comb(n - m + 1, m)              # m-subsets of n wires, no two adjacent

def lightest_mean(n, M):
    """mean weight of the M lightest independent masks on n wires, from counts"""
    left = M; w = 0
    for m in range((n + 1) // 2 + 1):
        k = min(left, sparse_words(n, m)); left -= k; w += k * m
        if not left: return F(w, M)
    return None

def sec_shared():
    head("5b. One strobe shared by a 16-bit word: DI vs the best strobed mask code on the same tracks, D<=1+2L")
    check("EXACT", "S4 count formula = enumeration", all(lightest_mean(n, M) == mean(map(pc, lightest(indep(n), M))) for n, M in ((6, 16), (12, 256), (13, 200))))
    M = 1 << 16
    # tracks: n DI wires + boundary shield = (n-2) data wires + shield + strobe + boundary shield
    for nm, al, cap, n in (("2ph 1-of-16 x4 shielded", 4, 16**4, 4 * 16 + 3), ("2ph 6-of-27 sparse", 6, sparse_words(27, 6), 27)):
        sy = 1 + lightest_mean(n - 2, M)
        check("EXACT", "S5 16 bits, W=%d: %s beats every state-independent strobed code even though the strobe is shared by two byte lanes" % (n + 1, nm), cap >= M and al < sy, "alpha %d < %s (about %d/100)" % (al, sy, round(100 * sy)))
    rows = {}
    for b in (8, 16, 24, 32, 64):
        M = 1 << b; win = []; lose = []
        for n in range(b, 8 * b + 1):
            m = next((m for m in range(1, (n + 1) // 2 + 1) if sparse_words(n, m) >= M), None)
            if m is None: continue
            sy = lightest_mean(n - 2, M); (win if sy is None or m < sy + 1 else lose).append(n)
        rows[b] = (len(win), lose)
        print("      b=%d: constant-weight sparse DI wins at %d of %d wire counts up to n=%d; loses at n=%s" % (b, len(win), len(win) + len(lose), 8 * b, lose))
    check("EXACT", "S6 so sharing a strobe does not by itself decide the winner: DI words as wide as the strobe domain still win at most wire counts", all(w > 10 * len(l) for w, l in rows.values()))

# ================================================================ 6. crosstalk
def width_poset(els):
    idx = {m: i for i, m in enumerate(els)}; adj = []
    for m in els:
        s, a = (m - 1) & m if m else -1, []
        while s >= 0:
            a.append(idx[s])
            if s == 0: break
            s = (s - 1) & m
        adj.append(a)
    mt = [-1] * len(els)
    def aug(u, seen):
        for w in adj[u]:
            if w not in seen:
                seen.add(w)
                if mt[w] < 0 or aug(mt[w], seen): mt[w] = u; return True
        return False
    return len(els) - sum(aug(u, set()) for u in range(len(els)))

def ftf(n):
    out = []
    for w in range(1 << n):
        if all((w >> i & 3) != (1 if i % 2 else 2) for i in range(n - 1)): out.append(w)
    return out

def fpf(n):
    return [w for w in range(1 << n) if all((w >> i & 7) not in (2, 5) for i in range(n - 2))]

def star(n, m, M):
    """antichain {m-sets meeting X} + {(m+1)-sets avoiding X} in the independent sets of a path; lightest over |X|<=3."""
    I = indep(n); lo = [s for s in I if pc(s) == m]; hi = [s for s in I if pc(s) == m + 1]; best = None
    for r in range(0, 4):
        for X in combinations(range(n), r):
            x = sum(1 << i for i in X)
            L = [s for s in lo if s & x]; H = [s for s in hi if not s & x]
            if len(L) + len(H) >= M:
                L = L[:M]; S = L + H[:M - len(L)]; w = sum(map(pc, S))
                if best is None or w < best[0]: best = (w, X, S)
    return best

SPARSE8 = {}
def sec_xtalk():
    head("6. Crosstalk-avoiding alphabets (Miller factor <= 1+2L)")
    x = sp.Symbol("x"); A = sp.Matrix([[1, 1], [1, 0]])
    check("SYMPY", "X1 transfer matrix charpoly = x^2-x-1, spectral radius (1+sqrt5)/2", sp.expand(A.charpoly(x).as_expr() - (x**2 - x - 1)) == 0
          and set(A.eigenvals()) == {(1 + sp.sqrt(5)) / 2, (1 - sp.sqrt(5)) / 2})
    check("EXACT", "X2 counts: FTF = F(n+2), FPF = 2F(n+1), independent masks = F(n+2), n=2..12",
          all(len(ftf(n)) == fib(n+2) == len(indep(n)) and len(fpf(n)) == 2 * fib(n+1) for n in range(2, 13)))
    check("EXACT", "X3 state-independent mask code has D<=1+2L iff masks have no two adjacent wires", all((mask_class([m]) <= 2) == (not m & (m >> 1)) for m in range(1 << 10)))
    wd = {n: width_poset(indep(n)) for n in range(1, 15)}
    check("EXACT", "X4 max DI code with D<=1+2L (Dilworth matching, n=1..14) = max_m C(n-m+1,m)", all(wd[n] == max(comb(n-m+1, m) for m in range((n+1)//2 + 1)) for n in wd), wd)
    check("EXACT", "X5 F(n+2)=sum_m C(n-m+1,m), so DI+crosstalk-free rate -> log2(phi), same exponent as sync FTF",
          all(fib(n+2) == sum(comb(n-m+1, m) for m in range((n+1)//2 + 1)) and max(comb(n-m+1, m) for m in range((n+1)//2+1)) * ((n+1)//2 + 1) >= fib(n+2) for n in range(1, 200)))
    check("EXACT", "X6 4 bits need 8 wires (7 wires reach only 15 of 16); 8 bits need 14", wd[7] == 15 and wd[8] >= 16 and wd[13] < 256 <= wd[14])
    S = list(S2X8.values())
    check("EXACT", "X7 S2x8: 16 words, antichain, independent => DI, D=1+2L, alpha=2, no internal shield", len(set(S)) == 16 and antichain(S) and mask_class(S) == 2 and all(pc(s) == 2 for s in S))
    check("NEGCTL", "X7a without the 4'hC remap the word {3,4} raises the class to 1+3L", mask_class([(1 << (d >> 2)) | (16 << (d & 3)) for d in range(16)]) == 3)
    s4 = 1 + mean(map(pc, lightest(indep(6), 16)))
    check("EXACT", "X8 4 bits, 8 wires, D<=1+2L: S2x8 alpha=2 < best strobed mask code alpha=%s" % s4, s4 == F(5, 2) and len(indep(5)) < 16)
    mw = star(8, 1, 16)
    check("EXACT", "X8a disclosure: S2x8 is wire-minimal but NOT energy-minimal; a mixed-weight DI code on the same 8 wires has alpha=31/16", F(mw[0], 16) == F(31, 16) and antichain(mw[2]) and mask_class(mw[2]) == 2 and len(set(mw[2])) == 16)
    for l in LAMS + (6, 7):
        lb = min(sum(sorted(e[0] + e[1] * l for m in range(64) for e in [ab(m & ~v, m & v, 6)] if klass(m & ~v, m & v, 6) <= 2)[:16]) for v in range(64))
        lb = F(lb, 16) + 1 + 2 * l
        if l in LAMS: check("EXACT", "X8b L=%d: S2x8 energy %d < lower bound %s for ANY state-dependent code on 6 wires + isolated strobe, D<=1+2L" % (l, 2 + 4 * l, lb), 2 + 4 * l < lb)
        else: print("      L=%d: S2x8 %d vs bound %s -> %s" % (l, 2 + 4 * l, lb, "bound still proves the win" if 2 + 4 * l < lb else "bound no longer proves a win"))
    w, X, S8 = star(14, 3, 256); SPARSE8["S"] = S8; al = F(w, 256)
    s8 = 1 + mean(map(pc, lightest(indep(12), 256)))
    check("EXACT", "X9 8 bits, 14 wires, D<=1+2L: explicit DI antichain alpha=%s < best strobed mask code alpha=%s" % (al, s8),
          len(set(S8)) == 256 and antichain(S8) and mask_class(S8) == 2 and al < s8 and len(indep(11)) < 256, "X=%s" % (X,))
    base = s8 - 1
    L = next(L for L in range(1, 50) if base + F(1, L) < al)
    check("EXACT", "X10 the X9 win of an 8-bit code REPLICATED per lane dies when one strobe serves >= %d such lanes (a wider DI word can win it back, S5)" % L, L == 2, "%s + 1/L < %s" % (base, al))
    bad = 0
    for n in range(2, 9):
        for m in range(1, 1 << n):
            if klass(m, 0, n) > 2 or klass(0, m, n) > 2: bad += 1
    check("EXACT", "X11 4-phase RZ: each phase is monotone => D<=1+2L for ANY code and layout, no shields", bad == 0)

# ================================================================ 7. serial line codes
D6 = "100111 011101 101101 110001 110101 101001 011001 111000 111001 100101 010101 110100 001101 101100 011100 010111 011011 100011 010011 110010 001011 101010 011010 111010 110011 100110 010110 110110 001110 101110 011110 101011".split()
D4 = "1011 1001 0101 1100 1101 1010 0110 1110".split()
def inv(s): return s.translate(str.maketrans("01", "10"))
def enc8b10b(byte, rd):
    xx, y = byte & 31, byte >> 5
    s = D6[xx]; un = s.count("1") != 3
    if rd > 0 and (un or xx == 7): s = inv(s)
    r = -rd if un else rd
    if y == 7 and ((r < 0 and xx in (17, 18, 20)) or (r > 0 and xx in (11, 13, 14))): t = "0111" if r < 0 else "1000"
    else:
        t = D4[y]
        if r > 0 and (t.count("1") != 2 or y == 3): t = inv(t)
    return s + t, (-r if t.count("1") != 2 else r)

SER = {}
def sec_serial():
    head("7. Serial line codes on one wire: exact transitions per data bit")
    T = {rd: [enc8b10b(b, rd) for b in range(256)] for rd in (-1, 1)}
    ok = all(len({w for w, _ in T[rd]}) == 256 and all(w.count("1") - 5 == (nr - rd) // 2 for w, nr in T[rd]) for rd in T)
    runs = 0
    for rd in T:
        for w, nr in T[rd]:
            for w2, _ in T[nr]:
                s = w + w2; runs = max(runs, max(len(r) for r in s.replace("01", "0 1").replace("10", "1 0").split()))
    check("EXACT", "L1 8B10B table: 256 distinct words per disparity, running disparity +-1, max run 5", ok and runs == 5)
    p = {rd: F(sum(nr != rd for _, nr in T[rd]), 256) for rd in T}
    pi = {-1: p[1] / (p[-1] + p[1]), 1: p[-1] / (p[-1] + p[1])}
    inner = sum(pi[rd] * mean(sum(a != b for a, b in zip(w, w[1:])) for w, _ in T[rd]) for rd in T)
    seam = sum(pi[rd] * F(sum(w[-1] != w2[0] for w, nr in T[rd] for w2, _ in T[nr]), 65536) for rd in T)
    t8 = (inner + seam) / 8
    five = "11110 01001 10100 10101 01010 01011 01110 01111 10010 10011 10110 10111 11010 11011 11100 11101".split()
    SER.update({"NRZ": F(1, 2), "NRZI": F(1, 2), "Manchester": F(3, 2), "4B5B+NRZI": F(sum(w.count("1") for w in five), 64), "8B10B": t8, "64B66B": (1 + F(65, 2)) / 64})
    man = F(sum(1 + (a == b) for a in (0, 1) for b in (0, 1)), 4)
    check("EXACT", "L2 transitions/bit", man == F(3, 2) and SER["NRZ"] < SER["64B66B"] < SER["8B10B"] < 1 < man, {k: str(v) for k, v in SER.items()})
    valid = {rd: {w for w, _ in T[rd]} for rd in T}
    und = sum(w[:i] + inv(w[i]) + w[i+1:] in valid[rd] for rd in T for w, _ in T[rd] for i in range(10))
    SER["8B10B_det"] = 1 - F(und, 5120)
    check("EXACT", "L3 8B10B data-word single-flip in-word detection rate (known disparity)", 0 < und < 5120, SER["8B10B_det"])
    check("EXACT", "L4 all of these beat LEDR (1 transition/bit) on energy except Manchester; none is DI (1 wire, O2)", SER["8B10B"] < 1)

# ================================================================ 8. pulse / burst / phase
def sec_pulse():
    head("8. Pulse-count, run-length and phase-order codes")
    check("EXACT", "B1 pulse-count (symbol k = k pulses, M=2^j) costs (M+1)/j > 1/2 transitions/bit: always worse than NRZ", all(F(2**j + 1, j) > F(1, 2) for j in range(1, 200)))
    print("      run-length (1 transition per symbol, M=2^j durations): " + "  ".join("M=%d alpha/bit=%s time/bit=%s" % (2**j, F(1, j), F(2**j + 1, 2*j)) for j in range(1, 6)))
    check("EXACT", "B2 run-length: beats NRZ energy iff M>4, and always needs > 1 time slot/bit", all((F(1, j) < F(1, 2)) == (j > 2) and F(2**j + 1, 2*j) > 1 for j in range(1, 200)))
    x = sp.Symbol("x")
    for d, k in ((1, 3), (2, 7)):
        n = k + 1; A = sp.zeros(n)
        for i in range(k): A[i, i+1] = 1
        for i in range(d, k + 1): A[i, 0] = 1
        cp = A.charpoly(x).as_expr(); want = x**(k+1) - sum(x**(k - i) for i in range(d, k + 1))
        lo, hi = 10000, 20000                                  # p(1) < 0 < p(2): integer bisection, grid 1e-4
        while hi - lo > 1:
            mid = (lo + hi) // 2
            if mid**(k+1) - sum(mid**(k-i) * 10000**(i+1) for i in range(d, k+1)) < 0: lo = mid
            else: hi = mid
        lo, hi = F(lo, 10000), F(hi, 10000)
        cnt = sp.Poly(cp, x).count_roots(sp.Rational(lo.numerator, lo.denominator), sp.Rational(hi.numerator, hi.denominator))
        up = sp.Poly(cp, x).count_roots(sp.Rational(hi.numerator, hi.denominator), None)
        check("SYMPY", "B3 (d,k)=(%d,%d) RLL charpoly and Perron root in (%s,%s), largest real root" % (d, k, lo, hi), sp.expand(cp - want) == 0 and cnt == 1 and up == 0)
    check("EXACT", "B4 phase-order: n! > 2^n iff n>=4 (more bits than NRZ/wire), but n! > 4^n (less energy/bit) iff n>=9",
          all((factorial(n) > 2**n) == (n >= 4) and (factorial(n) > 4**n) == (n >= 9) for n in range(1, 60)))
    n = 4
    def arrive(o, late, by):                                     # wire o[r] is launched in slot r; wire `late` is delayed by `by` slots
        return tuple(w for _, w in sorted((r + (by if w == late else 0), w) for r, w in enumerate(o)))
    def misread(by): return sum(arrive(o, w, by) != o for o in permutations(range(n)) for w in range(n))
    r = {str(by): misread(by) for by in (F(0), F(1, 2), F(3, 2))}
    check("NEGCTL", "B5 phase-order is not DI: delaying one wire is harmless below one slot, and at 3/2 slots misreads all but the last-launched wire", r == {"0": 0, "1/2": 0, "3/2": 72}, "misread of 96: %s" % r)

# ================================================================ 9. Pareto tables
def pairs_energy(cb, n):
    A = B = K = 0
    for u in cb:
        for v in cb:
            P, N = v & ~u, u & ~v
            a, b = ab(P, N, n); A += a; B += b
            K = max(K, klass(P, N, n)) if K < 4 else K
    return F(A, len(cb)**2), F(B, len(cb)**2), K

def prod_masks(digit, n, k, gap):
    out = [0]
    for i in range(k): out = [m | d << (i * (n + gap)) for m in out for d in digit]
    return out, k * n + (k - 1) * gap

def caware_bi(lam):
    A = B = K = 0
    for v in range(512):
        for m in range(256):
            m2 = m ^ 511
            p, q = ab(m & ~v, m & v, 9), ab(m2 & ~v, m2 & v, 9)
            if q[0] + q[1] * lam < p[0] + p[1] * lam: p, m = q, m2
            A += p[0]; B += p[1]
            if K < 4: K = max(K, klass(m & ~v, m & v, 9))
    return F(A, 131072), F(B, 131072), K

def det(S, wires):
    S = set(S)
    return 1 - F(sum((s ^ (1 << i)) in S for s in S for i in wires), len(S) * len(wires))

def edge_class(cb, n, k):
    """class of a state-dependent codebook once a strobe toggles next to its lowest or highest wire (worst strobe direction)"""
    def end(pick):
        best = k
        for u in {pick(w) for w in cb}:
            for v in {pick(w) for w in cb}:
                d0, d1 = (v & 1) - (u & 1), (v >> 1) - (u >> 1)
                if d0: best = max(best, 3, 2 + (1 if not d1 else 0 if d1 == d0 else 2))
        return best
    return min(end(lambda w: w & 3), end(lambda w: w >> (n - 1) & 1 | w >> (n - 3) & 2))

def strobed_state_dep(n, pos, maxw, kmax, kap):
    """Upper bound on the mean word energy of this one-strobe code: from every bus state u take the 256 next states
    with the least cost(u,v) + h(v) - h(u), where h = kap*L*(number of neighbouring wires at different levels)/16.
    The potential telescopes, so the mean energy is at most the worst per-state average. n wires including a strobe
    at `pos`, which toggles every word; pos=None means the strobe is behind its own shield."""
    full = (1 << n) - 1; sb = 0 if pos is None else 1 << pos; worst = dict.fromkeys(LAMS, 0)
    walls = [pc((x ^ x >> 1) & full >> 1) for x in range(1 << n)]
    masks = [m for m in range(1 << n) if m & sb == sb and pc(m & ~sb) <= maxw]
    for u in range(1 << n):
        if u & sb or pos is None and u >> n - 1: continue          # the other half follows by complementing every wire
        h = {}
        for m in masks:
            P, N = m & ~u, m & u; same = P & P >> 1 | N & N >> 1; opp = P & N >> 1 | N & P >> 1
            if kmax == 2 and (opp & ~(same << 1) | opp << 1 & ~same) & full: continue      # Miller factor above 1+2L
            w = pc(m); key = w, 2 * w - 2 * pc(same) + 2 * pc(opp), walls[u ^ m] - walls[u]; h[key] = h.get(key, 0) + 1
        for l in LAMS:
            left = 256; t = 0
            for c, k in sorted((16 * (a + l * b) + kap * l * d, k) for (a, b, d), k in h.items()):
                k = min(k, left); t += k * c; left -= k
            if left: raise RuntimeError("fewer than 256 next states")
            worst[l] = max(worst[l], t)
    return {l: F(worst[l], 4096) + (1 + 2 * l if pos is None else 0) for l in LAMS}

def strobed_floor(n, l):
    """Lower bound for EVERY one-strobe code with 256 next words per bus state on n wires (idle wires and shields included):
    a transition of weight w in r runs costs at least w + 2*L*r, and one of the wires is the strobe."""
    best = None
    for pos in range(n):
        st = {(0, 0): 1}
        for i in range(n):
            nx = {}
            for (c, on), k in st.items():
                for b in ((1,) if i == pos else (0, 1)):
                    key = c + (1 + (0 if on else 2 * l) if b else 0), b; nx[key] = nx.get(key, 0) + k
            st = nx
        left = 256; t = 0
        for (c, _), k in sorted(st.items()):
            k = min(k, left); t += k * c; left -= k
        best = min(best or F(t, 256), F(t, 256))
    return best

CODES = []
def build():
    def mc(nm, ms, n, kind, T=1, sig=None):
        al = mean(map(pc, ms)); wires = [i for i in range(n) if any(m >> i & 1 for m in ms)]
        ka = min(mask_class([m << 1 | 1 for m in ms]), mask_class([m | 1 << n for m in ms]))       # strobe on either edge wire
        CODES.append(dict(nm=nm, a=al, b=2 * al, k=mask_class(ms), ka=ka, W=n + 1, T=T, kind=kind, det=det(ms, wires)))
    oh4 = [1, 2, 4, 8]
    mc("NRZ-8", list(range(256)), 8, "free")
    mc("NRZ-8 shielded", prod_masks([0, 1], 1, 8, 1)[0], 15, "free")
    mc("Bus-Invert 8+1", [m for m in range(512) if pc(m) <= 4], 9, "free")
    mc("Bus-Invert 2x(4+1)", *prod_masks([m for m in range(32) if pc(m) <= 2], 5, 2, 0), "free")
    mc("LWC-10 (lightest 256)", lightest(range(1024), 256), 10, "free")
    mc("LWC-13 (lightest 256)", lightest(range(8192), 256), 13, "free")
    mc("LWC 2x(0-or-1-of-15) shielded", *prod_masks([0] + [1 << i for i in range(15)], 15, 2, 1), "free")
    mc("LWC 4x(2b/3w)", *prod_masks([0, 1, 2, 4], 3, 4, 0), "free")
    mc("sparse LWC-12", lightest(indep(12), 256), 12, "free")
    edge = [w for w in fpf(12) if (w & 3) != 1 and (w >> 10) != 2]
    if len(edge) < 256: raise RuntimeError("edge-constrained FPF too small: %d" % len(edge))
    for nm, cb, n in (("CAC FPF-11", fpf(11)[:256], 11), ("CAC FPF-12 edge-safe", edge[:256], 12), ("CAC FTF-12", ftf(12)[:256], 12)):
        a, b, k = pairs_energy(cb, n)
        CODES.append(dict(nm=nm, a=a, b=b, k=k, ka=edge_class(cb, n, k), W=n + 1, T=1, kind="free", det=det(cb, range(n))))
    for nm, T, al, dt in (("serial NRZ/NRZI", 8, 4, F(0)),):
        CODES.append(dict(nm=nm, a=F(al), b=F(2 * al), k=2, ka=3, W=2, T=T, kind="free", det=dt))
    for nm, T, key, dt in (("serial Manchester", F(16), "Manchester", None), ("serial 4B5B+NRZI", F(10), "4B5B+NRZI", None), ("serial 8B10B", F(10), "8B10B", SER["8B10B_det"]), ("serial 64B66B", F(33, 4), "64B66B", None)):
        CODES.append(dict(nm=nm, a=8 * SER[key], b=16 * SER[key], k=2, W=2, T=T, kind="cdr", det=dt))
    CODES.append(dict(nm="phase-order 6 wires", a=F(6), b=F(12), k=2, W=7, T=6, kind="order", det=None))
    CODES.append(dict(nm="LEDR serial", a=F(8), b=F(16), k=2, W=3, T=8, kind="DI", det=F(1)))
    mc("LEDR x8", *prod_masks([1, 2], 2, 8, 0), "DI")
    mc("2ph 1-of-4 x4", *prod_masks(oh4, 4, 4, 0), "DI")
    mc("2ph 1-of-4 x4 shielded", *prod_masks(oh4, 4, 4, 1), "DI")
    mc("2ph 1-of-16 x2 shielded", *prod_masks([1 << i for i in range(16)], 16, 2, 1), "DI")
    tw = lightest([m for m in range(128) if pc(m) == 2], 16)
    mc("2ph 2-of-7 x2", *prod_masks(tw, 7, 2, 0), "DI")
    mc("2ph 4-of-11", [m for m in range(2048) if pc(m) == 4][:256], 11, "DI")
    mc("2ph S2x8 x2 shielded (RTL)", *prod_masks(list(S2X8.values()), 8, 2, 1), "DI")
    mc("2ph sparse-14", SPARSE8["S"], 14, "DI")
    ms, n = prod_masks(oh4, 4, 4, 0)
    CODES.append(dict(nm="4ph 1-of-4 x4", a=F(8), b=F(2 * sum(ab(m, 0, n)[1] for m in ms), 256), k=2, W=n + 1, T=2, kind="DI", det=F(1)))

def dom(p, q):
    return all(x <= y for x, y in zip(p, q)) and p != q

def sec_pareto():
    head("9. Exact Pareto tables, 8-bit word. E/bit in units (1/2)C_g V^2; tracks W include internal shields + 1 boundary shield")
    build()
    for c in CODES:
        print("      %-28s W=%-3d T=%-5s alpha=%-9s E_word=%s + %s*L  D=1+%dL  flip-detect=%s  [%s]" % (c["nm"], c["W"], c["T"], c["a"], c["a"], c["b"], c["k"], c["det"] if c["det"] is not None else "n/a", c["kind"]))
    ca = {l: caware_bi(l) for l in LAMS}
    print("      coupling-aware BI 8+1 (a,b,k) per L: " + "  ".join("L=%d:(%s,%s,%d)" % (l, *map(str, ca[l][:2]), ca[l][2]) for l in LAMS))
    sd = (("strobed state-dep 10+1 wires", strobed_state_dep(11, 5, 10, 4, 8), 12, 4), ("strobed state-dep 12 wires", strobed_state_dep(12, None, 4, 2, 4), 15, 2))
    for nm, e, W, k in sd: print("      %-28s W=%d (strobe included), D<=1+%dL, E_word at most: %s" % (nm, W, k, "  ".join("L=%d:%s" % (l, e[l]) for l in LAMS)))
    fronts = {}
    for acc in ("A free clock", "B strobe charged", "C strobe for sync, ack for DI"):
        for l in LAMS:
            pts = []
            for c in CODES + [dict(nm="coupling-aware BI 8+1", a=ca[l][0], b=ca[l][1], k=ca[l][2], ka=4, W=10, T=1, kind="free", det=F(0))]:
                a, b, W, k = c["a"], c["b"], c["W"], c["k"]
                opts = [(a, b, W, k)]
                if acc[0] != "A" and c["kind"] == "free":
                    t = c["T"]
                    opts = [(a + t, b + 2 * t, W + 2, k)]          # strobe isolated by a shield
                    opts.append((a + t, b + 2 * t, W + 1, c["ka"]))   # strobe right next to an edge wire, exact class, no code left out
                if acc[0] == "C" and c["kind"] == "DI":
                    t = c["T"]; opts = [(a + t, b + 2 * t, W + 2, k)]
                for (a, b, W, k) in opts:
                    if c["kind"] == "order" and acc[0] == "C": continue
                    pts.append((c["nm"], c["kind"], ((a + b * l) / 8, 1 + k * l, -F(8) / (W * c["T"]))))
            if acc[0] != "A": pts += [(nm, "free", (e[l] / 8, 1 + k * l, -F(8, W))) for nm, e, W, k in sd]
            fr = [p for p in pts if not any(dom(q[2], p[2]) for q in pts)]
            fronts[acc[0], l] = fr
            print("   -- %s, L=%d: (E/bit, D, bits/track/slot)" % (acc, l))
            for nm, kd, (e, d, r) in sorted(fr, key=lambda p: (p[2], p[0])): print("        %-28s %-5s E=%-12s D=%-3d R=%s" % (nm, kd, e, d, -r))
    A_di = {l: [p[0] for p in fronts["A", l] if p[1] == "DI"] for l in LAMS}
    B_di = {l: sorted({p[0] for p in fronts["B", l] if p[1] == "DI"}) for l in LAMS}
    C_di = {l: sorted({p[0] for p in fronts["C", l] if p[1] == "DI"}) for l in LAMS}
    print("      DI codes on candidate frontier A:", A_di); print("      DI codes on candidate frontier B:", B_di); print("      DI codes on candidate frontier C:", C_di)
    check("EXACT", "F1 frontier A (free clock) contains no DI code at any L", not any(A_di.values()))
    one, four = "2ph 1-of-16 x2 shielded", "2ph 4-of-11"
    check("EXACT", "F2 frontier B (strobe charged): the only DI codes left are 1-of-16 x2 at every L and 4-of-11 at L=0", B_di == {l: [one] + [four] * (l == 0) for l in LAMS})
    check("EXACT", "F3 frontier C (DI also pays its ack) contains no DI code at any L", not any(C_di.values()))
    by = {c["nm"]: c for c in CODES}; sp14 = by["2ph sparse-14"]
    for nm in ("CAC FTF-12", "CAC FPF-12 edge-safe", "sparse LWC-12"):
        c = by[nm]
        check("EXACT", "F4 accounting B: sparse-14 strictly dominates strobed %s for every L>=0 (coefficientwise)" % nm,
              sp14["a"] < c["a"] + 1 and sp14["b"] < c["b"] + 2 and sp14["k"] <= c["k"] and sp14["W"] <= c["W"] + 2, "%s+%sL < %s+%sL, W %d<=%d" % (sp14["a"], sp14["b"], c["a"] + 1, c["b"] + 2, sp14["W"], c["W"] + 2))
    for nm, e, W, k in sd:
        di = by[four if W == 12 else "2ph sparse-14"]
        check("EXACT", "F7 %s beats %s at L=1,2,4,5 on the same tracks with no worse D" % (nm, di["nm"]), di["W"] == W and k <= di["k"] and all(e[l] < di["a"] + di["b"] * l for l in LAMS if l),
              "; ".join("L=%d: %s < %s" % (l, e[l], di["a"] + di["b"] * l) for l in LAMS if l))
    l13 = by["LWC-13 (lightest 256)"]
    check("EXACT", "F7a at L=0 (no coupling, every D is 1) sparse-14 also loses, to strobed LWC-13 on the same 15 tracks", l13["W"] + 1 == 15 and l13["a"] + 1 < sp14["a"], "%s < %s" % (l13["a"] + 1, sp14["a"]))
    fl = strobed_floor(11, 0); check("EXACT", "F8 at L=0 no one-strobe code on 12 tracks reaches the energy of 4-of-11", fl > 4, "%s > 4" % fl)
    fl = {l: strobed_floor(33, l) for l in (0, 1, 2, 3, 4, 5)}
    check("EXACT", "F9 1-of-16 x2 (energy 2+4L, 34 tracks) beats EVERY one-strobe code on 34 tracks, state-dependent or not, for L=0,1,2,3,4; at L=5 the bound no longer decides",
          all((fl[l] > 2 + 4 * l) == (l < 5) for l in fl), "; ".join("L=%d: floor %s vs %d" % (l, fl[l], 2 + 4 * l) for l in fl))
    c, f = by["sparse LWC-12"], by["CAC FPF-11"]
    check("EXACT", "F10 sparse LWC-12 with the strobe on its edge strictly dominates FPF-11 with a shielded strobe, for every L>=0", (c["ka"], f["k"]) == (3, 3) and c["W"] + 1 == f["W"] + 2 and c["a"] < f["a"] and c["b"] < f["b"],
          "W=%d, D=1+3L, %s+%sL < %s+%sL" % (c["W"] + 1, c["a"] + 1, c["b"] + 2, f["a"] + 1, f["b"] + 2))
    check("EXACT", "F10a so FPF-11 is on frontier B at no L, with the strobe shielded or on its edge (class 1+%dL)" % f["ka"], not any(p[0] == "CAC FPF-11" for l in LAMS for p in fronts["B", l]))
    t14 = [m for m in range(1 << 14) if pc(m) == 3 and not m & m >> 1 & m >> 2]
    check("EXACT", "F11 LIMIT of the list: 3-of-14 without three in a row is a DI byte code (alpha 3, 15 tracks, D<=1+3L) not in the table; at L=0 no one-strobe code on 15 tracks reaches it",
          len(t14) >= 256 and mask_class(t14) == 3 and strobed_floor(14, 0) > 3, "%d words, floor %s" % (len(t14), strobed_floor(14, 0)))
    r2 = by["2ph S2x8 x2 shielded (RTL)"]; q4 = by["2ph 1-of-4 x4 shielded"]
    check("EXACT", "F5 S2x8 dominates shielded 1-of-4: same alpha, D, DI and detection, fewer tracks", (r2["a"], r2["k"], r2["det"]) == (q4["a"], q4["k"], q4["det"]) and r2["W"] < q4["W"], "%d < %d" % (r2["W"], q4["W"]))
    check("EXACT", "F6 but sparse-14 dominates S2x8 x2 on wires and energy; S2x8 is chosen for its 2-C-element completion logic", sp14["a"] < r2["a"] and sp14["W"] < r2["W"])
    return fronts, ca

# ================================================================ 10. SET
def set_exposure(S, n):
    bad = tot = 0; S = set(S)
    for s in S:
        w = [i for i in range(n) if s >> i & 1]
        for o in permutations(w):
            for t in range(len(w) + 1):
                got = sum(1 << i for i in o[:t])
                for j in range(n):
                    if s >> j & 1: continue
                    tot += 1; g = got | 1 << j; hit = t < len(w) and g in S
                    for i in o[t:-1]:
                        g |= 1 << i; hit = hit or g in S
                    bad += hit
    return F(bad, tot)

def sec_set():
    head("10. Single-event transients")
    def mofn(m, n): return [s for s in range(1 << n) if pc(s) == m]
    for m, n in ((1, 2), (1, 4), (2, 4), (2, 7), (3, 6)):
        S = mofn(m, n)
        check("EXACT", "E1 %d-of-%d: flips after completion detected 100%%; latched 0->1 upset before completion gives a FALSE token w.p. m/(m+1)" % (m, n), det(S, range(n)) == 1 and set_exposure(S, n) == F(m, m + 1), F(m, m + 1))
        u2 = F(sum((s ^ (1 << i) ^ (1 << j)) in set(S) for s in S for i, j in combinations(range(n), 2)), len(S) * comb(n, 2))
        check("EXACT", "E2 %d-of-%d: undetected double-flip rate = m(n-m)/C(n,2)" % (m, n), u2 == F(m * (n - m), comb(n, 2)), u2)
    e = set_exposure(list(S2X8.values()), 8); print("      S2x8 false-token exposure = %s, single-flip detection after completion = %s" % (e, det(S2X8.values(), range(8))))
    check("EXACT", "E3 S2x8 exposure is below the full 2-of-n value 2/3", 0 < e < F(2, 3) and det(S2X8.values(), range(8)) == 1, e)
    T = [0b001011, 0b010101, 0b100110, 0b111000]
    def constant_weight(S): return len(set(map(pc, S))) == 1
    def distance(S): return min(pc(a ^ b) for a, b in combinations(S, 2))
    check("EXACT", "E4 constant-weight distance-4 code (3-of-6, 4 words, 2 bits) has ZERO false-token exposure", constant_weight(T) and distance(T) == 4 and set_exposure(T, 6) == 0)
    mixed = [0b0111, 0b1000]
    check("NEGCTL", "E4a distance 4 alone is NOT enough: the antichain {0111, 1000} has mixed weight", antichain(mixed) and distance(mixed) == 4 and not constant_weight(mixed) and set_exposure(mixed, 4) == F(1, 5), "exposure %s" % set_exposure(mixed, 4))
    n = bad = 0
    for s, t in combinations(range(1, 64), 2):
        if s & t in (s, t): continue
        n += 1; bad += (set_exposure([s, t], 6) == 0) != (min(pc(s & ~t), pc(t & ~s)) >= 2)
    check("EXACT", "E4b exact condition: exposure is 0 iff every ordered pair of words has |t minus s| >= 2 (all antichain pairs on 6 wires; exposure is decided pair by pair)", bad == 0, "%d pairs" % n)
    n = bad = 0
    for s, t in combinations(range(1 << 10), 2):
        if pc(s) == pc(t): n += 1; bad += (pc(s ^ t) >= 4) != (min(pc(s & ~t), pc(t & ~s)) >= 2)
    check("EXACT", "E4c with constant weight that condition IS distance >= 4 (all equal-weight pairs on 10 wires)", bad == 0, "%d pairs" % n)
    two = [spec16(d) for d in range(256)]
    check("EXACT", "E4d S2x8 x2 is constant-weight: all 256 words toggle exactly 2 wires in each lane, so all 65536 word-to-word transitions do", all(pc(w & 255) == pc(w >> 8) == 2 for w in two) and len(set(two)) == 256)
    check("EXACT", "E4e S2x8 has distance 2, so it is outside E4; sparse-14 mixes weights, so distance says nothing by itself", distance(list(S2X8.values())) == 2 and sorted(set(map(pc, SPARSE8["S"]))) == [3, 4],
          "exposures: S2x8 %s, sparse-14 %s" % (e, set_exposure(SPARSE8["S"], 14)))
    def idle(S, n): return F(sum((1 << j) in set(S) for j in range(n)), n)
    check("NEGCTL", "E5 NRZ detects no flip; an upset on an IDLE link is a legal token for every one-hot word and for no S2x8 word", det(range(16), range(4)) == 0 and (idle([1, 2, 4, 8], 4), idle(S2X8.values(), 8)) == (1, 0))

# ================================================================ 11. clock tree
def sec_clock(ca):
    head("11. Clock-tree crossover length L* (sync wins beyond L*)")
    D = sp.Symbol("D", positive=True); k = sp.Symbol("k", integer=True, positive=True)
    for kk in range(1, 8):
        if sum(sp.Integer(4)**j * 3 * D / 2**(j+1) for j in range(kk)) - sp.Rational(3, 2) * D * (2**kk - 1) != 0: raise RuntimeError("H-tree")
    check("SYMPY", "K1 H-tree wire for 4^k sinks on a D x D die = (3D/2)(2^k - 1)", True)
    L, lc, lx, u, ad, asy, lam = sp.symbols("L l_c l_x u a_d a_s lambda", positive=True)
    sol = sp.solve(sp.Eq(ad * (1 + 2*lam) * L + lx, asy * (1 + 2*lam) * L + 2 * lc / u), L)[0]
    check("SYMPY", "K2 L* = (2 l_c/u - l_x)/((1+2L)(a_d - a_s))", sp.simplify(sol - (2*lc/u - lx) / ((1 + 2*lam) * (ad - asy))) == 0)
    for l in LAMS:
        c = 1 + 2 * l; e = ca[l][0] + ca[l][1] * l
        print("      L=%d: L*/(2 l_c/u - l_x) for RTL codec+ack (alpha 5): vs NRZ-8 %s | vs BI-8 %s | vs coupling-aware BI %s" % (l, F(1, c), 1 / (c * (5 - F(837, 256))), 1 / (5 * c - e)))
    check("EXACT", "K3 random NRZ data: DI (alpha 4 + ack 1) loses per unit length to free-clock NRZ-8 (alpha 4) and BI-8",
          {c["nm"]: c["a"] for c in CODES}["2ph S2x8 x2 shielded (RTL)"] + 1 > {c["nm"]: c["a"] for c in CODES}["NRZ-8"] > {c["nm"]: c["a"] for c in CODES}["Bus-Invert 8+1"])
    tot = [[0, 0] for _ in range(9)]                             # NRZ-8 energy summed over all states, by mask weight
    for m in range(256):
        for v in range(256):
            a, b = ab(m & ~v, m & v, 8); tot[pc(m)][0] += a; tot[pc(m)][1] += b
    def nrz(p): return tuple(sum(p**w * (1 - p)**(8 - w) * tot[w][i] for w in range(9)) / 256 for i in (0, 1))
    w = {pc(spec16(d)) + 1 for d in range(256)}                   # S2x8 x2 + ack: the same for every byte, because the weight is constant
    al = w.pop(); th = F(al, 8); di = (al, 2 * al)
    check("EXACT", "K4 wire-only: S2x8 x2 + ack ties NRZ-8 at data activity 5/8 per bit, wins above and loses below (NRZ-8 energy summed over all masks and states)",
          not w and th == F(5, 8) and nrz(th) == di and all((nrz(F(p, 64))[i] > di[i]) == (p > 40) for p in range(65) for i in (0, 1)))

# ================================================================ 12. simulator
class Sim:
    def __init__(s): s.v = {"0": 0, "1": 1, "x": 0}; s.fan = {}; s.q = []; s.t = 0; s.n = 0; s.hook = {}; s.ev = 0
    def cell(s, typ, pins, dly):
        c = [typ, pins, dly, None]
        for p, nt in pins.items():
            s.v.setdefault(nt, 0)
            if p not in ("Y", "Q"): s.fan.setdefault(nt, []).append((p, c))
        return c
    def put(s, net, val, dt=0): s.n += 1; heapq.heappush(s.q, (s.t + dt, s.n, net, val))
    def evalc(s, c, pin, old):
        t, p, d, _ = c; v = s.v
        if t == "$_AND_": s.put(p["Y"], v[p["A"]] & v[p["B"]], d)
        elif t == "$_OR_": s.put(p["Y"], v[p["A"]] | v[p["B"]], d)
        elif t == "$_XOR_": s.put(p["Y"], v[p["A"]] ^ v[p["B"]], d)
        elif t == "$_NOT_": s.put(p["Y"], 1 - v[p["A"]], d)
        elif t == "WIRE": s.put(p["Y"], v[p["A"]], c[2])
        elif t in ("$_DFF_PN0_", "$_DFF_NN0_"):
            if not v[p["R"]]: s.put(p["Q"], 0, d)
            elif pin == "C" and v[p["C"]] == (t == "$_DFF_PN0_"): s.put(p["Q"], v[p["D"]], d)
        elif t == "$_DLATCH_PN0_":
            if not v[p["R"]]: s.put(p["Q"], 0, d)
            elif v[p["E"]]: s.put(p["Q"], v[p["D"]], d)
        elif t == "$_DLATCH_N_":
            if not v[p["E"]]: s.put(p["Q"], v[p["D"]], d)
        elif t == "$_DLATCH_P_":
            if v[p["E"]]: s.put(p["Q"], v[p["D"]], d)
        else: raise RuntimeError("unknown cell " + t)
    def run(s, limit=10**9):
        while s.q:
            s.t, _, net, val = heapq.heappop(s.q); s.ev += 1
            if s.ev > limit: raise RuntimeError("runaway simulation")
            old = s.v[net]
            if old == val: continue
            s.v[net] = val
            for p, c in s.fan.get(net, ()): s.evalc(c, p, old)
            if net in s.hook: s.hook[net](val)

def lcg(seed):
    while True:
        seed = (seed * 1103515245 + 12345) & 0x7fffffff; yield seed >> 8

def load():
    with open(os.path.join(HERE, "async_codec_netlist.json")) as f: nl = json.load(f)
    with open(os.path.join(HERE, "async_codec_ref.sv"), "rb") as f: h = hashlib.sha256(f.read()).hexdigest()
    return nl, h

def inst(sim, mod, pre, rng):
    nm = lambda b: b if b in ("0", "1", "x") else pre + str(b)
    for t, p in mod["cells"]: 
        c = sim.cell(t, {k: nm(b) for k, b in p.items()}, 1 + next(rng) % 5)
        sim.init.append(c)
    return {k: [nm(b) for b in bits] for k, bits in mod["ports"].items()}

def link(nl, tokens, orders, seed, ack_delay=700):
    """encoder -> skewed wires -> decoder -> skewed ack. Returns received tokens and stats."""
    sim = Sim(); sim.init = []; rng = lcg(seed)
    E, D = inst(sim, nl["encoder"], "e", rng), inst(sim, nl["decoder"], "d", rng)
    wires = [sim.cell("WIRE", {"A": a, "Y": b}, 1) for a, b in zip(E["wire_o"], D["wire_i"])]
    ack = sim.cell("WIRE", {"A": D["link_ack_o"][0], "Y": E["link_ack_i"][0]}, ack_delay)
    for c in sim.init + wires + [ack]: sim.evalc(c, None, 0)
    sim.run()
    for m in (E, D): sim.put(m["rst_n"][0], 1)
    sim.run()
    got, st = [], {"i": 0, "bad": 0}
    def send():
        i = st["i"]
        if i >= len(tokens): return
        w = spec16(tokens[i]); on = [j for j in range(16) if w >> j & 1]
        for j in range(16): wires[j][2] = 3
        for r, x in enumerate(orders[i]): wires[on[x]][2] = 5 + 400 * r
        for b in range(8): sim.put(E["data_i"][b], tokens[i] >> b & 1, 40)
        sim.put(E["req_i"][0], 1, 120); st["i"] += 1
    sim.hook[E["src_ack_o"][0]] = lambda v: sim.put(E["req_i"][0], 0, 60) if v else send()
    def sample(v):
        got.append(sum(sim.v[n] << b for b, n in enumerate(D["data_o"]))); st["bad"] += sim.v[D["illegal_o"][0]]
        sim.put(D["ready_i"][0], 1, 5)
    sim.v["smp"] = 0; sim.hook["smp"] = lambda v: sample(v) if v else None
    sim.hook[D["valid_o"][0]] = lambda v: sim.put("smp", 1, 60) if v else (sim.put("smp", 0, 1), sim.put(D["ready_i"][0], 0, 60))
    send(); sim.run(60_000_000)
    return got, st["bad"], sim.ev

def spec16(byte): return S2X8[byte & 15] | S2X8[byte >> 4] << 8

def sec_sim():
    head("12. Event-driven gate-level simulation of the synthesized RTL netlist (async_codec_ref.sv -> Yosys gates)")
    nl, h = load()
    check("EXACT", "R1 netlist is bound to the shipped RTL by SHA-256", nl["sv_sha256"] == h, "encoder %d cells, decoder %d cells" % (len(nl["encoder"]["cells"]), len(nl["decoder"]["cells"])))
    # static truth tables
    bad = 0
    for d in range(256):
        sim = Sim(); sim.init = []; E = inst(sim, nl["encoder"], "e", lcg(1))
        for c in sim.init: sim.evalc(c, None, 0)
        sim.run(); sim.put(E["rst_n"][0], 1); sim.run()
        for b in range(8): sim.put(E["data_i"][b], d >> b & 1)
        sim.run(); sim.put(E["req_i"][0], 1); sim.run()
        bad += sum(sim.v[n] << j for j, n in enumerate(E["wire_o"])) != spec16(d)
    check("EXACT", "R2 encoder netlist = specification on all 256 bytes", bad == 0)
    code = {m: d for d, m in S2X8.items()}; bad = 0
    for pat in range(256):
        sim = Sim(); sim.init = []; D = inst(sim, nl["decoder"], "d", lcg(2))
        for c in sim.init: sim.evalc(c, None, 0)
        sim.run(); sim.put(D["rst_n"][0], 1); sim.run()
        full = pat | S2X8[9] << 8
        for j in range(16): sim.put(D["wire_i"][j], full >> j & 1)
        sim.run()
        val, ill = sim.v[D["valid_o"][0]], sim.v[D["illegal_o"][0]]; dat = sum(sim.v[n] << b for b, n in enumerate(D["data_o"]))
        if pat in code: bad += (val, ill, dat) != (1, 0, code[pat] | 9 << 4)
        elif pc(pat) < 2: bad += (val, ill) != (0, 0)
        else: bad += (val, ill) != (0, 1)
    check("EXACT", "R3 decoder netlist on all 256 received lane patterns: 16 words decode, 9 partials wait, 231 illegal are flagged AND refused (valid_o=0)", bad == 0)
    ords = list(permutations(range(4))); toks, od = [], []
    for i in range(256 * 24): toks.append((i * 167 + i // 256) % 256); od.append(ords[(i // 256 + toks[-1]) % 24])
    check("EXACT", "R4 stimulus covers every (byte, arrival order) pair", len(set(zip(toks, od))) == 6144)
    ev = 0
    for seed in (11, 12, 13):
        got, ill, e = link(nl, toks, od, seed); ev += e
        if got != toks or ill: raise RuntimeError("skew test failed seed %d: %d tokens" % (seed, len(got)))
    check("EXACT", "R5 end-to-end: 3 gate-delay corners x 6144 tokens x all 24 arrival orders, 0 errors, 0 lost, 0 duplicated", True, "%d events" % ev)
    got, ill, _ = link(nl, toks[:512], od[:512], 14, ack_delay=5)
    check("EXACT", "R6 same with a near-zero ack wire", got == toks[:512] and ill == 0)
    # stuck wire: stalls, never lies
    sim = Sim(); sim.init = []; D = inst(sim, nl["decoder"], "d", lcg(3))
    for c in sim.init: sim.evalc(c, None, 0)
    sim.run(); sim.put(D["rst_n"][0], 1); sim.run()
    stall = 0
    for d in range(16):
        for j in range(8):
            if S2X8[d] >> j & 1:
                w = (S2X8[d] ^ 1 << j) | S2X8[5] << 8
                for i in range(16): sim.put(D["wire_i"][i], w >> i & 1)
                sim.run(); stall += sim.v[D["valid_o"][0]] == 0
                for i in range(16): sim.put(D["wire_i"][i], 0)
                sim.run()
    check("NEGCTL", "N1 a wire that never arrives stalls the link and never yields a wrong word", stall == 32, "%d/32" % stall)
    # bundled NRZ with skewed strobe
    bad = tot = 0
    for old in range(16):
        for new in range(16):
            for o in permutations(range(5)):
                tot += 1; before = o[:o.index(4)]
                bad += (sum((new if i in before else old) & 1 << i for i in range(4))) != new
    check("NEGCTL", "N2 NRZ-4 + strobe under arbitrary skew samples wrong data", bad > 0, "exact failure rate %s" % F(bad, tot))
    # OR-based (eager) completion, first in the decode equations, then in the gates
    def raw(m):                                                  # data equations of s2x8_lane_rx on any received set
        b = [m >> i & 1 for i in range(8)]
        return (b[2] | b[3]) << 3 | (b[1] | b[3] | b[0] & b[2]) << 2 | (b[6] | b[7]) << 1 | (b[5] | b[7])
    def first(d, o, fires):
        got = 0
        for j in o:
            got |= 1 << j
            if fires(got): return got
    both = lambda m: bool(m & 15 and m >> 4 or m & 5 == 5); any1 = lambda m: m != 0
    n = {}
    for nm, rule in (("C", both), ("OR", any1)):
        g = [(d, first(d, o, rule)) for d in range(16) for o in permutations([j for j in range(8) if S2X8[d] >> j & 1])]
        n[nm] = (sum(m != S2X8[d] for d, m in g), sum(raw(m) != d for d, m in g))
    check("NEGCTL", "N3 (early, wrong nibble) of 32 arrival orders: C-element completion vs OR completion with unchecked data", n == {"C": (0, 0), "OR": (32, 25)}, n)
    eager = json.loads(json.dumps(nl)); nets = eager["decoder"]["nets"]
    for k in (0, 1):
        for y, a, b in (("c_ab", nets["g_lane[%d].u_rx.any_a" % k][0], nets["g_lane[%d].u_rx.any_b" % k][0]), ("c_x", "0", "0")):
            y = nets["g_lane[%d].u_rx.%s" % (k, y)][0]
            for c in eager["decoder"]["cells"]:
                if c[1].get("Y") == y: c[0], c[1] = "$_OR_", {"A": a, "B": b, "Y": y}
    got, ill, _ = link(eager, toks[:64], od[:64], 11)
    check("NEGCTL", "N3a the same swap in the decoder gates: the legality check refuses the partial word, so the link stops at word 0 instead of lying", got == [] and link(nl, toks[:64], od[:64], 11)[0] == toks[:64])
    # two unacknowledged tokens on overlapping codewords
    clash = sum(1 for a in range(16) for b in range(16) if S2X8[a] & S2X8[b]); inter = 0
    for a in range(16):
        for b in range(16):
            A, Bm = [j for j in range(8) if S2X8[a] >> j & 1], [j for j in range(8) if S2X8[b] >> j & 1]
            inter += any((1 << i | 1 << j) in code and code[1 << i | 1 << j] != a for i in A for j in Bm if i != j)
    check("NEGCTL", "N4 sending a 2nd token before the ack can decode wrongly (one-token-per-round-trip limit)", inter > 0, "%d/256 token pairs mis-decodable, %d share a wire" % (inter, clash))
    # latch-inferred C-element glitch
    def cel(latch):
        s = Sim(); cs = []
        if latch:
            for t, p, d in (("$_XOR_", {"A": "a", "B": "b", "Y": "x"}, 3), ("$_NOT_", {"A": "x", "Y": "en"}, 3), ("$_DLATCH_P_", {"E": "en", "D": "a", "Q": "y"}, 1)): cs.append(s.cell(t, p, d))
        else:
            for t, p, d in (("$_AND_", {"A": "a", "B": "b", "Y": "ab"}, 3), ("$_OR_", {"A": "a", "B": "b", "Y": "o"}, 3), ("$_AND_", {"A": "y", "B": "o", "Y": "k"}, 3), ("$_OR_", {"A": "ab", "B": "k", "Y": "y"}, 1)): cs.append(s.cell(t, p, d))
        for c in cs: s.evalc(c, None, 0)
        s.run(); s.put("a", 1); s.put("b", 1, 50); s.run(); up = s.v["y"]; s.t += 100; s.put("a", 0); s.run()
        return up, s.v["y"]
    check("EXACT", "N5a majority-keeper C-element holds 1 when one input falls", cel(False) == (1, 1), cel(False))
    check("NEGCTL", "N5b latch-inferred C-element (en = a~^b, d = a) drops its state", cel(True) == (1, 0), cel(True))

def main():
    print("ASYNC VLSI INTERCONNECT -- EXACT VERIFIER")
    sec_physics(); sec_trace(); sec_impossible(); sec_di(); sec_strobe(); sec_shared(); sec_xtalk(); sec_serial(); sec_pulse()
    fronts, ca = sec_pareto(); sec_set(); sec_clock(ca); sec_sim()
    print("\nALL CHECKS PASSED: " + ", ".join("%s=%d" % (k, COUNT[k]) for k in sorted(COUNT)))

if __name__ == "__main__":
    main()
