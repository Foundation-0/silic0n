"""Independent finite checks of the W1 numbers.  Shares no code with the Lean library.

    python3 -I -B src/check_w1.py PART [SHARD SHARDS]     PART in {table, tiled, spill, fork}

Every check raises an exception on mismatch, so `python3 -O` checks as much as `python3`.
Scope: exact search on the small instances listed below; it samples the general theorems.
"""
import sys
from collections import deque
from heapq import heappush, heappop
from itertools import product


def need(ok, *what):
    if not ok:
        raise SystemExit("MISMATCH " + repr(what))


def ceil(a, b):
    return -(-a // b)


# ---- pillar 1: one sample, ordered MAC DAG, offline weight cache of K slots -----------------
def hopt(d, L, T, K, barrier=False):
    start = ((0,) * (T * d), frozenset())
    goal = (d,) * (T * d)
    dist, q = {start: 0}, deque([start])
    while q:
        st = q.popleft()
        pr, C = st
        c = dist[st]
        if pr == goal:
            return c
        for t in range(T):
            if barrier and any(x != d for x in pr[:t * d]):
                break
            for i in range(d):
                k = pr[t * d + i]
                if k == d or (t and pr[(t - 1) * d + k] != d):
                    continue
                np = pr[:t * d + i] + (k + 1,) + pr[t * d + i + 1:]
                w = (t % L, i, k)
                if w in C:
                    opts = [(C, 0)]
                elif len(C) < K:
                    opts = [(C | {w}, 1)]
                else:
                    opts = [((C - {x}) | {w}, 1) for x in C]
                for nc, z in opts:
                    s = (np, nc)
                    if dist.get(s, 10 ** 9) > c + z:
                        dist[s] = c + z
                        (q.append if z else q.appendleft)(s)


def m_barrier(L, R):
    n = L * (R - 1)
    if n == 0:
        return 0
    s = 1
    while s * (L - 1) + s // 2 <= n - 1:
        s += 1
    return s


def m_closed(L, R):
    n = L * (R - 1)
    if n == 0:
        return 0
    q, r = divmod(n - 1, 2 * L - 1)
    return 1 + 2 * q + (r >= L - 1)


TABLE = {1: (1, 1, 4, [0, 4]), 2: (2, 7, 22, [0, 4, 8, 11, 14, 17, 20, 23, 26]),
         3: (6, 5, 12, [0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26]),
         4: (5, 4, 7, [0, 4, 8, 9, 10, 12, 14, 16, 17]),
         5: (6, 6, 7, [0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18]),
         6: (5, 7, 5, [0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14]),
         7: (2, 3, 1, [0, 4, 8, 8, 8]), 8: (2, 1, 0, [0, 4, 8])}


def table(shard, shards):
    n = 0
    for K, (s, p, D, ms) in TABLE.items():
        need(len(ms) == s + p, "row length", K)
        if K % shards != shard:
            continue
        for T in range(11 if K <= 2 else 9):
            j, add = T, 0
            while j >= s + p:
                j, add = j - p, add + D
            need(hopt(2, 2, T, K) == ms[j] + add, "table", K, T)
            n += 1
    print("table entries ok", n)


def tiled(shard, shards):
    for L in range(2, 40):
        for R in range(1, 60):
            need(m_barrier(L, R) == m_closed(L, R), "closed form", L, R)
    vals = [(d, L, R, L * R * d * d - m_barrier(L, R), L * R * d * d - ceil(L * R - L, L - 1))
            for d, L, R in ((2, 2, 5), (3, 2, 3), (3, 2, 20), (2, 3, 10))]
    need([v[3:] for v in vals] == [(34, 32), (51, 50), (334, 322), (109, 106)], vals)
    n = 0
    for d, L, R in ((2, 2, 1), (2, 2, 2), (2, 2, 3), (2, 2, 4), (2, 2, 5), (2, 3, 1), (2, 3, 2),
                    (2, 3, 3), (2, 4, 2), (3, 2, 1), (3, 2, 2)):
        T = L * R
        need(hopt(d, L, T, 2, True) == T * d * d - m_barrier(L, R), "barrier", d, L, R)
        need(hopt(d, L, T, 1) == T * d * d, "K=1", d, L, R)
        if (d, L) != (2, 2) and (d, L, R) != (2, 4, 2):
            need(hopt(d, L, T, 2) == T * d * d - ceil(T - L, L - 1), "fused", d, L, R)
        n += 1
    print("tiled cases ok", n)


# ---- pillar 2: least spill pairs for each load budget ----------------------------------------
def spill_front(L, R, S, N, Hmax):
    T = L * R                                  # sample = (steps, place); 1 chip, 0 DRAM, 2 no slot
    lay, res = {(None, ((0, 2),) * S): 0}, []
    for _ in range(Hmax + 1):
        pq = sorted((b, i, s) for i, (s, b) in enumerate(lay.items()))
        d, c, seen = dict(lay), len(pq), set()
        while pq:
            b, _, s = heappop(pq)
            if s in seen:
                continue
            seen.add(s)
            w, xs = s
            on = sum(o == 1 for _, o in xs)
            for i, (t, o) in enumerate(xs):
                if t == T or (i and xs[i - 1] == xs[i]):
                    continue
                outs = [(b + 1, (t, 0))] if o == 1 else []
                if w is not None and w == t % L and (o == 1 or on < N):
                    outs.append((b, (t + 1, 1) if t + 1 < T else (T, 2)))
                for nb, x in outs:
                    s2 = (w, tuple(sorted(xs[:i] + (x,) + xs[i + 1:])))
                    if d.get(s2, 10 ** 9) > nb:
                        d[s2] = nb
                        c += 1
                        heappush(pq, (nb, c, s2))
        fin = [b for (w, xs), b in d.items() if all(x == (T, 2) for x in xs)]
        res.append(min(fin) if fin else None)
        lay = {}
        for (w, xs), b in d.items():
            for j in range(L):
                if lay.get((j, xs), 10 ** 9) > b:
                    lay[(j, xs)] = b
    return res


def pos(x):
    return max(0, x)


def b_star(L, R, S, N, H):
    r, t = divmod(H, L)
    e = N * pos(t - 1)
    return max(0, S * (L * R - 1) - N * (L * r - 1) - e, (L - 1) * (S * R - N * r) - e)


def b_one(L, S, N, H):
    r, t = divmod(H, L)
    z = pos(S - N * r)
    return pos((L - 1) * z - pos(t - 1) * min(z, N))


def b_two(L, h, H):
    return h * (2 * L - max(1, H - 2 * L)) if H < 3 * L else h if H < 4 * L else 0


def spill(shard, shards):
    nd = no = nt = 0
    cases = [(L, R, S, N) for L, R, S, N in product((2, 3, 4), (1, 2, 3), range(1, 6), range(1, 5))
             if L * R * S <= (26 if R > 1 else 20)]
    for L, R, S, N in cases[shard::shards]:
        T, div, two = L * R, S % N == 0, R == 2 and S > N and 2 * (S - N) <= N
        if not (div or R == 1 or two):
            continue
        Hm = min(T * max(1, ceil(S, N)) + 2, 4 * T)
        f = spill_front(L, R, S, N, Hm)
        for H in range(T, Hm + 1):
            if div:
                need(f[H] == b_star(L, R, S, N, H), "divisible", L, R, S, N, H)
                nd += 1
            if R == 1:
                need(f[H] == b_one(L, S, N, H), "single pass", L, S, N, H)
                no += 1
            if two:
                need(f[H] == b_two(L, S - N, H), "two pass", L, S, N, H)
                nt += 1
    if shard == 0:
        need(spill_front(3, 3, 3, 2, 18)[9:] == [8, 8, 7, 2, 2, 1, 1, 1, 1, 0], "ragged front")
    print("spill budgets ok: divisible", nd, "single", no, "two-pass", nt)


# ---- corollary E3: shared prefix, B branches --------------------------------------------------
def fork_search(P, L, R, B, N):
    T = L * R
    s0 = (None, -1, (-1,) * B)                 # z = -1: no prefix value; branch -1: not forked
    D, q = {s0: 0}, deque([s0])
    while q:
        s = q.popleft()
        c = D[s]
        w, z, b = s
        if all(x == T for x in b):
            return c
        on = (z >= 0) + sum(0 <= x < T for x in b)
        out = [(1, (("s", j), z, b)) for j in range(L)] + [(1, (("p", j), z, b)) for j in range(P)]
        if z < 0 and on < N:
            out.append((0, (w, 0, b)))
        if z >= 0:
            out.append((0, (w, -1, b)))
        if 0 <= z < P and w == ("p", z):
            out.append((0, (w, z + 1, b)))
        for i, x in enumerate(b):
            if x == -1 and z == P:
                nb = tuple(sorted(b[:i] + (0,) + b[i + 1:]))
                out.append((0, (w, -1, nb)))
                if on < N:
                    out.append((0, (w, z, nb)))
            if 0 <= x < T and w == ("s", x % L):
                out.append((0, (w, z, tuple(sorted(b[:i] + (x + 1,) + b[i + 1:])))))
        for k, s2 in out:
            if D.get(s2, 10 ** 9) > c + k:
                D[s2] = c + k
                (q.append if k else q.appendleft)(s2)


def fork(shard, shards):
    cases = [x for x in product((1, 2, 3), (2, 3), (1, 2), (1, 2, 3, 4), (1, 2, 3))
             if x[1] * x[2] <= 4 or x[3] <= 3][shard::shards]
    for P, L, R, B, N in cases:
        g = min(L * R * q + P * max(1, B - q * (N - 1)) for q in range(ceil(B, N), B + 1))
        need(fork_search(P, L, R, B, N) == g, "fork", P, L, R, B, N)
    print("fork cases ok", len(cases))


if __name__ == "__main__":
    part, shard, shards = (sys.argv[1:] + ["0", "1"])[:3] if len(sys.argv) < 4 else sys.argv[1:4]
    {"table": table, "tiled": tiled, "spill": spill, "fork": fork}[part](int(shard), int(shards))
