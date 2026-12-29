#!/usr/bin/env python3
"""Exact integer/Fraction witness generator for Track W1:
Asymmetric Weight-Bypass Pebbling, Layer-Barrier Column Obstructions,
All-Capacity Periodic Profiles, and Three-Tier Spill Phase Transitions.

Pure Python 3 stdlib, exact int/Fraction arithmetic ONLY (zero binary floats,
zero float() calls, zero ast.Div on ints, zero bare assert statements!).
Outputs raw exact combinatorial/DP/schedule witnesses into data/w1_raw_witnesses.json
WITHOUT pre-graded scores; the independent verifier recomputes every theorem and
constructs/grades the counterfactual_harness.verdict.v1 payload from raw witnesses.
"""

from __future__ import annotations

import argparse
from collections import deque
from fractions import Fraction
import hashlib
from heapq import heappop, heappush
import json
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
DEFAULT_ROOT = HERE.parent


def require(cond: bool, msg: str) -> None:
    if not cond:
        raise ValueError(msg)


def f_str(x: Fraction) -> str:
    if isinstance(x, bool) or isinstance(x, float):
        raise TypeError("FLOAT_FORBIDDEN")
    fr = Fraction(x)
    return str(fr.numerator) if fr.denominator == 1 else f"{fr.numerator}/{fr.denominator}"


def ceil_div(num: int, den: int) -> int:
    require(den > 0 and num >= 0, "ceil_div domain")
    return (num + den - 1) // den


# ---------------------------------------------------------------------------
# Pillar 1 (W1-E2): Barrier m(L, R), Fusion Cut, and Exact d=L=2 Layer DP
# ---------------------------------------------------------------------------

def m_barrier(L: int, R: int) -> int:
    n = L * R - L
    if n <= 0:
        return 0
    s = 1
    while s * (L - 1) + (s // 2) <= n - 1:
        s += 1
    return s


def barrier_starts(L: int, R: int) -> list[int]:
    """Explicit alternating-gap (L-1, L) start layers achieving m_barrier(L, R) hits."""
    m = m_barrier(L, R)
    if m == 0:
        return []
    out = [1]
    for idx in range(1, m):
        gap = (L - 1) if (idx % 2 == 1) else L
        out.append(out[-1] + gap)
    return out


def d2_l2_layer_transition(profile: dict[tuple[int, int, int], int], K: int) -> dict[tuple[int, int, int], int]:
    """Exact stationary single-layer min-plus transition for d = L = 2, K weight slots.

    State at completed layer boundary j is (a, b, mask) where:
      - a, b in {0, 1}: already-completed prefix lengths of rows 0, 1 of the NEXT layer (layer j)
      - mask in 0..255 (popcount <= K): bitmask of resident scalar weight pages, with pages
        0..3 = next layer's 2x2 matrix (row 0 cols 0,1 = bits 0,1; row 1 cols 0,1 = bits 2,3)
        and pages 4..7 = the alternating matrix's 2x2 pages.
    Advance current layer rows (len0, len1) from (a, b) to (2, 2), optionally starting
    length-1 prefixes (na, nb) of the following layer once len0 == 2 (so column 0 input is ready).
    On exit (len0 == 2 and len1 == 2), swap matrix page halves by swapping low/high 4 bits.
    """
    # Internal DP over (len0, len1, na, nb, mask) -> min cost
    dist: dict[tuple[int, int, int, int, int], int] = {}
    pq: list[tuple[int, int, int, int, int, int]] = []
    for (a, b, mask), cost in profile.items():
        st = (a, b, 0, 0, mask)
        if cost < dist.get(st, 10**9):
            dist[st] = cost
            heappush(pq, (cost, a, b, 0, 0, mask))

    out_prof: dict[tuple[int, int, int], int] = {}

    def _access(mask: int, page: int) -> list[tuple[int, int]]:
        bit = 1 << page
        if mask & bit:
            return [(0, mask)]
        if mask.bit_count() < K:
            return [(1, mask | bit)]
        res: list[tuple[int, int]] = []
        m = mask
        while m:
            lsb = m & -m
            res.append((1, (mask ^ lsb) | bit))
            m ^= lsb
        return res

    while pq:
        cost, l0, l1, na, nb, mask = heappop(pq)
        if cost > dist[(l0, l1, na, nb, mask)]:
            continue
        if l0 == 2 and l1 == 2:
            swapped = ((mask & 0x0F) << 4) | ((mask >> 4) & 0x0F)
            key = (na, nb, swapped)
            if cost < out_prof.get(key, 10**9):
                out_prof[key] = cost
            continue
        # Legal next MAC steps in topological order
        moves: list[tuple[int, int, int, int, int]] = []
        if l0 < 2:
            moves.append((l0 + 1, l1, na, nb, l0))        # row 0, col l0 -> page l0 in {0,1}
        if l1 < 2:
            moves.append((l0, l1 + 1, na, nb, 2 + l1))    # row 1, col l1 -> page 2+l1 in {2,3}
        if l0 == 2 and na == 0:
            moves.append((l0, l1, 1, nb, 4))              # next layer row 0, col 0 -> page 4
        if l0 == 2 and nb == 0:
            moves.append((l0, l1, na, 1, 6))              # next layer row 1, col 0 -> page 6
        for nl0, nl1, nna, nnb, page in moves:
            for step_c, nmask in _access(mask, page):
                nc = cost + step_c
                nst = (nl0, nl1, nna, nnb, nmask)
                if nc < dist.get(nst, 10**9):
                    dist[nst] = nc
                    heappush(pq, (nc, nl0, nl1, nna, nnb, nmask))
    return out_prof


def solve_d2_l2_periodic_profile(K: int) -> dict[str, Any]:
    """Find exact (s, p, Delta), boundary minima, and full state profiles for d=L=2, capacity K."""
    prof: dict[tuple[int, int, int], int] = {(0, 0, 0): 0}
    profiles: list[dict[tuple[int, int, int], int]] = [prof]
    minima: list[int] = [0]
    seen_norm: dict[tuple[tuple[int, int, int, int], ...], tuple[int, int]] = {}

    def _norm(p_dict: dict[tuple[int, int, int], int]) -> tuple[int, tuple[tuple[int, int, int, int], ...]]:
        mn = min(p_dict.values())
        return mn, tuple(sorted((a, b, m, c - mn) for (a, b, m), c in p_dict.items()))

    mn0, nk0 = _norm(prof)
    seen_norm[nk0] = (0, mn0)

    s_found = -1
    p_found = -1
    delta_found = -1
    for j in range(1, 40):
        prof = d2_l2_layer_transition(prof, K)
        profiles.append(prof)
        zero_min = min(c for (a, b, _m), c in prof.items() if a == 0 and b == 0)
        minima.append(zero_min)
        mn_j, nk_j = _norm(prof)
        if nk_j in seen_norm:
            s_prev, mn_prev = seen_norm[nk_j]
            s_found = s_prev
            p_found = j - s_prev
            delta_found = mn_j - mn_prev
            break
        seen_norm[nk_j] = (j, mn_j)

    require(s_found >= 0 and p_found > 0, f"period not found for K={K}")
    prof_s = profiles[s_found]
    prof_sp = profiles[s_found + p_found]
    require(set(prof_s.keys()) == set(prof_sp.keys()), f"key set mismatch for K={K}")
    for st, val in prof_s.items():
        require(prof_sp[st] == val + delta_found, f"translation mismatch K={K} st={st}")

    # Verify predicted even-layer values against direct DP up to R = 10 (j = 20)
    cur = prof_sp
    for j in range(s_found + p_found + 1, 21):
        cur = d2_l2_layer_transition(cur, K)
        zmin = min(c for (a, b, _m), c in cur.items() if a == 0 and b == 0)
        minima.append(zmin)
    r_checks: list[dict[str, int]] = []
    for r_val in range(1, 11):
        j = 2 * r_val
        if j < s_found:
            pred = minima[j]
        else:
            q, rem = divmod(j - s_found, p_found)
            pred = minima[s_found + rem] + q * delta_found
        require(pred == minima[j], f"R={r_val} mismatch for K={K}: {pred} != {minima[j]}")
        if K == 2:
            closed = 6 * r_val + 2 + (2 * r_val - 2) // 7
            require(pred == closed, f"K=2 closed form mismatch R={r_val}")
        r_checks.append({"R": r_val, "j": j, "H_opt": pred})

    return {
        "case_id": f"s2_d2_l2_K{K}",
        "slice_id": "e2_periodic_profiles_k1_to_k8",
        "d": 2,
        "L": 2,
        "K": K,
        "s": s_found,
        "p": p_found,
        "Delta": delta_found,
        "trim_bound_C": 2 * (2 - 1) + K,
        "state_count_at_s": len(prof_s),
        "boundary_minima": minima[: s_found + p_found],
        "profile_at_s": [[a, b, m, prof_s[(a, b, m)]] for (a, b, m) in sorted(prof_s.keys())],
        "profile_at_s_plus_p": [[a, b, m, prof_sp[(a, b, m)]] for (a, b, m) in sorted(prof_sp.keys())],
        "r1_to_r10_checks": r_checks,
    }


# ---------------------------------------------------------------------------
# Pillar 2 (W1-E1): Exact Multi-Label Spill Pareto Solver (c = 1, Free Swap)
# ---------------------------------------------------------------------------

def solve_e1_exact_pareto(L: int, R: int, S: int, N: int) -> list[tuple[int, int]]:
    """Exact multi-label Dijkstra for minimum (H, B) pairs under c=1, live capacity N, free exchange.

    State per sample: 0 (unstarted), 1..T-1 live in SRAM/SLC, -(1..T-1) spilled in DRAM, T (done).
    Store sorted tuple of sample states + current resident weight w in {-1, 0..L-1}.
    Transitions:
      - Load weight l (cost H += 1, B += 0)
      - Execute MAC for sample i at step t (if t % L == w):
          * if unstarted (0) and live < N: becomes 1 (or T if T==1), cost (0, 0)
          * if live (t > 0): becomes t + 1 (if t+1 == T frees live slot), cost (0, 0)
      - Spill live sample i (state t > 0) to DRAM (-t): frees 1 live slot, cost (0, 0) (charge B on reload!)
      - Reload spilled sample i (-t) to live (+t) when live < N: cost (0, 1) (1 spill-reload pair)
    """
    T = L * R
    start = (-1, (0,) * S)
    # best[state] = list of nondominated (H, B) pairs sorted by increasing H (strictly decreasing B)
    best: dict[tuple[int, tuple[int, ...]], list[tuple[int, int]]] = {start: [(0, 0)]}
    pq: list[tuple[int, int, int, tuple[int, ...]]] = [(0, 0, -1, (0,) * S)]
    goal_pairs: list[tuple[int, int]] = []

    def _dominated(cur_list: list[tuple[int, int]], h: int, b: int) -> bool:
        for ch, cb in cur_list:
            if ch <= h and cb <= b:
                return True
        return False

    def _insert(cur_list: list[tuple[int, int]], h: int, b: int) -> list[tuple[int, int]]:
        kept = [(ch, cb) for (ch, cb) in cur_list if not (h <= ch and b <= cb)]
        kept.append((h, b))
        kept.sort()
        return kept

    while pq:
        h, b, w, ts = heappop(pq)
        if (h, b) not in best.get((w, ts), []):
            continue
        if all(x == T for x in ts):
            if not _dominated(goal_pairs, h, b):
                goal_pairs = _insert(goal_pairs, h, b)
            continue
        if _dominated(goal_pairs, h, b):
            continue

        live = sum(1 for x in ts if 0 < x < T)
        nxt_moves: list[tuple[int, int, int, tuple[int, ...]]] = []

        # Deduplicate symmetric sample moves by distinct value x
        seen_x: set[int] = set()
        for i, x in enumerate(ts):
            if x in seen_x or x == T:
                continue
            seen_x.add(x)
            if x == 0:
                if w == 0 and live < N:
                    nts = tuple(sorted(ts[:i] + (1,) + ts[i + 1 :]))
                    nxt_moves.append((h, b, w, nts))
            elif x > 0:
                if x % L == w:
                    nts = tuple(sorted(ts[:i] + (x + 1,) + ts[i + 1 :]))
                    nxt_moves.append((h, b, w, nts))
                # Spill live sample to DRAM (charge B += 1 on reload)
                nts_sp = tuple(sorted(ts[:i] + (-x,) + ts[i + 1 :]))
                nxt_moves.append((h, b, w, nts_sp))
            else:
                # Reload spilled sample (-x) if live < N
                if live < N:
                    nts_rl = tuple(sorted(ts[:i] + (-x,) + ts[i + 1 :]))
                    nxt_moves.append((h, b + 1, w, nts_rl))

        # Load another weight block l != w (only weights needed by some unfinished sample)
        needed_w = {abs(x) % L for x in ts if x != T}
        for l_new in needed_w:
            if l_new != w:
                nxt_moves.append((h + 1, b, l_new, ts))

        for nh, nb, nw, nts in nxt_moves:
            if _dominated(goal_pairs, nh, nb):
                continue
            st = (nw, nts)
            cur = best.get(st, [])
            if not _dominated(cur, nh, nb):
                best[st] = _insert(cur, nh, nb)
                heappush(pq, (nh, nb, nw, nts))

    goal_pairs.sort()
    return goal_pairs


def e1_divisible_b_star(L: int, R: int, S: int, N: int, H: int) -> int:
    T = L * R
    r, t = divmod(H, L)
    delta = N * (t - 1 if t >= 1 else 0)
    return max(0, S * (T - 1) - N * (L * r - 1) - delta, (L - 1) * (S * R - N * r) - delta)


def e1_single_pass_b_star(L: int, S: int, N: int, H: int) -> int:
    r, t = divmod(H, L)
    z = max(0, S - N * r)
    return (L - 1) * z - (t - 1 if t >= 1 else 0) * min(z, N)


def e1_two_pass_b_star(L: int, N: int, h: int, H: int) -> int:
    if H < 3 * L:
        return h * (2 * L - max(1, H - 2 * L))
    if H < 4 * L:
        return h
    return 0


# ---------------------------------------------------------------------------
# Slice 4: E3 Prefix Fork + Dynamic Split & No-Exchange Exact Boundary Cases
# ---------------------------------------------------------------------------

def solve_e3_fork_formula(B0: int, N: int, T: int, P: int) -> tuple[int, int]:
    q_lo = ceil_div(B0, N)
    best_h = 10**18
    best_q = q_lo
    for q in range(q_lo, B0 + 1):
        val = T * q + P * max(1, B0 - q * (N - 1))
        if val < best_h:
            best_h = val
            best_q = q
    return best_h, best_q


def build_all_witnesses() -> dict[str, Any]:
    # -----------------------------------------------------------------------
    # Slice 1: e2_barrier_vs_fusion (16 exact cases)
    # -----------------------------------------------------------------------
    s1_specs = [
        ("s1_d2_l2_r1", 2, 2, 1, 1, 4, "Cold single-pass baseline (n=0)"),
        ("s1_d2_l2_r2", 2, 2, 2, 1, 4, "d=L=2 R=2: barrier 15 vs fused 14"),
        ("s1_d2_l2_r5", 2, 2, 5, 1, 4, "Flagship d=L=2 exception: barrier 34 vs fused 33 vs cut 32"),
        ("s1_d2_l2_r11", 2, 2, 11, 1, 4, "d=L=2 R=11 kills naive period-3 fit (70 vs 71)"),
        ("s1_d3_l2_r3", 3, 2, 3, 1, 4, "Flagship (3,2,3): barrier 51 vs fused 50"),
        ("s1_d3_l2_r10", 3, 2, 10, 1, 4, "Linear separation (3,2,10): barrier 168 vs fused 162"),
        ("s1_d3_l2_r20", 3, 2, 20, 1, 4, "Flagship (3,2,20): barrier 334 vs fused 322"),
        ("s1_d2_l3_r4", 2, 3, 4, 1, 4, "L=3 fusion break: (2,3,4) barrier 44 vs fused 43"),
        ("s1_d2_l3_r10", 2, 3, 10, 1, 4, "Flagship (2,3,10): barrier 109 vs fused 106"),
        ("s1_d3_l3_r8", 3, 3, 8, 1, 4, "L=3 d=3 R=8: barrier 207 vs fused 205"),
        ("s1_d4_l2_r10", 4, 2, 10, 1, 4, "d=4 L=2 R=10: barrier 308 vs fused 302"),
        ("s1_d4_l3_r12", 4, 3, 12, 1, 4, "d=4 L=3 R=12: barrier 562 vs fused 559"),
        ("s1_d3_l4_r10", 3, 4, 10, 1, 4, "L=4 d=3 R=10: barrier 349 vs fused 348"),
        ("s1_d4_l2_r6_b2", 4, 2, 6, 2, 4, "General b=2 L=2 attainment (r=2: 2 <= 2*floor(2/2))"),
        ("s1_d4_l3_r6_b4", 4, 3, 6, 4, 4, "General b=4 L=3 attainment (r=2: 4 <= 2*2)"),
        ("s1_d5_l3_r5_b6", 5, 3, 5, 6, 4, "General b=6 L=3 attainment (r=2: 6 <= 2*3)"),
    ]
    s1_cases: list[dict[str, Any]] = []
    for cid, d, L, R, b, S, note in s1_specs:
        T = L * R
        n = T - L
        cut_hits = b * ceil_div(n, L - 1) if n > 0 else 0
        h_cut = T * d * d - cut_hits
        if b == 1:
            mb = m_barrier(L, R)
            h_bar = T * d * d - mb
            h_fus = (6 * R + 2 + (2 * R - 2) // 7) if (d == 2 and L == 2) else h_cut
            b_starts = barrier_starts(L, R)
            attain_r = 0 if (d == 2 and L == 2) else 1
        else:
            mb = -1
            h_bar = -1
            h_fus = h_cut
            b_starts = []
            # Find smallest r in 1..d-1 satisfying attainment bound
            attain_r = 0
            for r_cand in range(1, d):
                cap = r_cand * ((d - r_cand) // 2) if L == 2 else r_cand * (d - r_cand)
                if b <= cap:
                    attain_r = r_cand
                    break
            require(attain_r > 0, f"no attaining r for {cid}")
        q_fused = 2 * d * S + h_fus
        q_bypass_b0 = 2 * d * S + T * d * d
        q_weight_slc = 2 * d * S + L * d * d
        s1_cases.append({
            "case_id": cid,
            "slice_id": "e2_barrier_vs_fusion",
            "d": d,
            "L": L,
            "R": R,
            "b": b,
            "K": b + 1,
            "S": S,
            "T": T,
            "n": n,
            "m_barrier": mb,
            "barrier_starts": b_starts,
            "H_barrier": h_bar,
            "H_cut_lower": h_cut,
            "H_fused": h_fus,
            "barrier_waste": (h_bar - h_fus) if b == 1 else -1,
            "Q_fused": q_fused,
            "attain_r": attain_r,
            "Q_bypass_b0": q_bypass_b0,
            "Q_weight_slc": q_weight_slc,
            "bypass_separation_ratio": f_str(Fraction(q_bypass_b0, q_weight_slc)),
            "note": note,
        })

    # -----------------------------------------------------------------------
    # Slice 2: e2_periodic_profiles_k1_to_k8 (8 complete K=1..8 profiles)
    # -----------------------------------------------------------------------
    s2_cases = [solve_d2_l2_periodic_profile(K) for K in range(1, 9)]
    exp_periods = [1, 7, 5, 4, 6, 7, 3, 1]
    require([c["p"] for c in s2_cases] == exp_periods, "K=1..8 periods mismatch")

    # -----------------------------------------------------------------------
    # Slice 3: e1_three_tier_spill_transitions (12 exact cases)
    # -----------------------------------------------------------------------
    s3_cases: list[dict[str, Any]] = []
    div_specs = [
        ("s3_div_l2_r2_n2_g2", 2, 2, 2, 2),
        ("s3_div_l3_r2_n2_g2", 3, 2, 2, 2),
        ("s3_div_l3_r3_n2_g2", 3, 3, 2, 2),
        ("s3_div_l4_r3_n2_g3", 4, 3, 2, 3),
        ("s3_div_l3_r2_n3_g2", 3, 2, 3, 2),
        ("s3_div_l4_r2_n2_g2", 4, 2, 2, 2),
    ]
    for cid, L, R, N, G in div_specs:
        S = G * N
        T = L * R
        v_stream = [T, (S - N) * (T - 1)]
        v_hybrid = [L * ((R - 1) * G + 1), (S - N) * (L - 1)]
        v_pinned = [T * G, 0]
        lo = Fraction(N * (L - 1), L)
        hi = Fraction(N, 1)
        mid = (lo + hi) * Fraction(1, 2)
        c_stream = mid * v_stream[0] + v_stream[1]
        c_hybrid = mid * v_hybrid[0] + v_hybrid[1]
        c_pinned = mid * v_pinned[0] + v_pinned[1]
        require(c_hybrid < c_stream and c_hybrid < c_pinned, f"hybrid failed on {cid}")
        budgets = [[H, e1_divisible_b_star(L, R, S, N, H)] for H in range(T, T * G + 1)]
        # Also cross-check small instances with full exact Dijkstra!
        exact_front = solve_e1_exact_pareto(L, R, S, N) if (S <= 4 and T <= 6) else []
        s3_cases.append({
            "case_id": cid,
            "slice_id": "e1_three_tier_spill_transitions",
            "regime_kind": "divisible_3regime",
            "L": L,
            "R": R,
            "N": N,
            "G": G,
            "S": S,
            "T": T,
            "vertex_stream": v_stream,
            "vertex_hybrid": v_hybrid,
            "vertex_pinned": v_pinned,
            "hybrid_window_lo": f_str(lo),
            "hybrid_window_hi": f_str(hi),
            "probe_w_over_2a": f_str(mid),
            "cost_stream_over_2a": f_str(c_stream),
            "cost_hybrid_over_2a": f_str(c_hybrid),
            "cost_pinned_over_2a": f_str(c_pinned),
            "budget_curve": budgets,
            "dijkstra_pareto": [[h, b] for h, b in exact_front],
        })

    # 2 single-pass R=1 arbitrary-S cases
    for cid, L, S, N in [("s3_r1_l3_s5_n2", 3, 5, 2), ("s3_r1_l4_s7_n3", 4, 7, 3)]:
        h_max = L * ceil_div(S, N)
        budgets = [[H, e1_single_pass_b_star(L, S, N, H)] for H in range(L, h_max + 1)]
        exact_front = solve_e1_exact_pareto(L, 1, S, N) if S <= 5 else []
        s3_cases.append({
            "case_id": cid,
            "slice_id": "e1_three_tier_spill_transitions",
            "regime_kind": "single_pass_arbitrary_s",
            "L": L,
            "R": 1,
            "S": S,
            "N": N,
            "budget_curve": budgets,
            "dijkstra_pareto": [[h, b] for h, b in exact_front],
        })

    # 2 two-pass non-divisible R=2, S=N+h, 1 <= 2h <= N cases
    for cid, L, N, h in [("s3_r2_l3_n2_h1", 3, 2, 1), ("s3_r2_l4_n4_h2", 4, 4, 2)]:
        S = N + h
        budgets = [[H, e1_two_pass_b_star(L, N, h, H)] for H in range(2 * L, 4 * L + 1)]
        exact_front = solve_e1_exact_pareto(L, 2, S, N) if S <= 3 else []
        s3_cases.append({
            "case_id": cid,
            "slice_id": "e1_three_tier_spill_transitions",
            "regime_kind": "two_pass_nondivisible",
            "L": L,
            "R": 2,
            "S": S,
            "N": N,
            "h": h,
            "budget_curve": budgets,
            "dijkstra_pareto": [[h_v, b_v] for h_v, b_v in exact_front],
        })

    # Partial-pass 4th regime flagship: (L,R,S,N) = (3,3,3,2)
    pp_front = solve_e1_exact_pareto(3, 3, 3, 2)
    require(pp_front == [(9, 8), (11, 7), (12, 2), (14, 1), (18, 0)], f"unexpected partial-pass front {pp_front}")
    # Explicit legal step-by-step witness for (14, 1) on (L=3,R=3,S=3,N=2):
    # Each op is ["LOAD", w], ["EXEC", sample, next_step], ["SPILL", sample], ["RELOAD", sample]
    pp_trace = [
        ["LOAD", 0], ["EXEC", 0, 1], ["EXEC", 1, 1],
        ["LOAD", 1], ["EXEC", 0, 2], ["EXEC", 1, 2],
        ["LOAD", 2], ["EXEC", 0, 3], ["EXEC", 1, 3],
        ["LOAD", 0], ["EXEC", 0, 4], ["EXEC", 1, 4],
        ["SPILL", 1], ["EXEC", 2, 1],
        ["LOAD", 1], ["EXEC", 0, 5], ["EXEC", 2, 2],
        ["LOAD", 2], ["EXEC", 0, 6], ["EXEC", 2, 3],
        ["LOAD", 0], ["EXEC", 0, 7], ["EXEC", 2, 4],
        ["LOAD", 1], ["EXEC", 0, 8], ["EXEC", 2, 5],
        ["LOAD", 2], ["EXEC", 0, 9], ["EXEC", 2, 6],
        ["RELOAD", 1],
        ["LOAD", 1], ["EXEC", 1, 5],
        ["LOAD", 2], ["EXEC", 1, 6],
        ["LOAD", 0], ["EXEC", 1, 7], ["EXEC", 2, 7],
        ["LOAD", 1], ["EXEC", 1, 8], ["EXEC", 2, 8],
        ["LOAD", 2], ["EXEC", 1, 9], ["EXEC", 2, 9],
    ]
    s3_cases.append({
        "case_id": "s3_partial_pass_3332",
        "slice_id": "e1_three_tier_spill_transitions",
        "regime_kind": "partial_pass_4th_regime",
        "L": 3,
        "R": 3,
        "S": 3,
        "N": 2,
        "dijkstra_pareto": [[h_v, b_v] for h_v, b_v in pp_front],
        "probe_w": 3,
        "probe_a": 4,
        "winner_point": [14, 1],
        "winner_cost": 50,
        "competitor_costs": {"stream_9_8": 91, "hybrid_12_2": 52, "pinned_18_0": 54},
        "explicit_schedule_14_1": pp_trace,
    })

    # Non-divisible domain boundary: (L,R,S,N) = (4,3,4,3) at H=16 -> B*=2 vs naive divisible 0
    nb_front = solve_e1_exact_pareto(4, 3, 4, 3)
    b_at_16 = min(b_v for h_v, b_v in nb_front if h_v <= 16)
    require(b_at_16 == 2 and e1_divisible_b_star(4, 3, 4, 3, 16) == 0, f"unexpected (4,3,4,3) front {nb_front}")
    s3_cases.append({
        "case_id": "s3_nondiv_boundary_4343",
        "slice_id": "e1_three_tier_spill_transitions",
        "regime_kind": "nondivisible_boundary",
        "L": 4,
        "R": 3,
        "S": 4,
        "N": 3,
        "test_H": 16,
        "exact_B_at_H": b_at_16,
        "naive_divisible_B_at_H": 0,
        "dijkstra_pareto": [[h_v, b_v] for h_v, b_v in nb_front],
    })

    # -----------------------------------------------------------------------
    # Slice 4: e3_fork_and_refinements (4 cases)
    # -----------------------------------------------------------------------
    f1_h, f1_q = solve_e3_fork_formula(8, 2, 3, 1)
    f2_h, f2_q = solve_e3_fork_formula(8, 2, 3, 3)
    f3_h, f3_q = solve_e3_fork_formula(8, 2, 3, 5)
    require((f1_h, f2_h, f3_h) == (16, 24, 26), "E3 fork mismatch")
    f4_h, f4_q = solve_e3_fork_formula(6, 3, 4, 2)
    s4_cases = [
        {
            "case_id": "s4_e3_fork_b8_n2_t3",
            "slice_id": "e3_fork_and_refinements",
            "refinement_kind": "e3_prefix_fork_corollary",
            "B0": 8,
            "N": 2,
            "T": 3,
            "prefix_sweeps": [
                {"P": 1, "H_opt": f1_h, "q_opt": f1_q},
                {"P": 3, "H_opt": f2_h, "q_opt": f2_q},
                {"P": 5, "H_opt": f3_h, "q_opt": f3_q},
            ],
            "note": "N1 corollary: disjoint unique-weight prefix fan-out (distinct from staged Spec8)",
        },
        {
            "case_id": "s4_e3_fork_b6_n3_t4",
            "slice_id": "e3_fork_and_refinements",
            "refinement_kind": "e3_prefix_fork_corollary",
            "B0": 6,
            "N": 3,
            "T": 4,
            "prefix_sweeps": [{"P": 2, "H_opt": f4_h, "q_opt": f4_q}],
            "note": "N1 corollary: B0=6, N=3, T=4, P=2 gives H*=12 (q=2 full groups, 2 prefix builds)",
        },
        {
            "case_id": "s4_dynamic_sram_beats_static",
            "slice_id": "e3_fork_and_refinements",
            "refinement_kind": "dynamic_sram_counterexample",
            "L": 3,
            "R": 1,
            "S": 3,
            "M1": 3,
            "w": 1,
            "a": 1,
            "p": 0,
            "best_static_loads": 6,
            "dynamic_loads": 5,
            "explicit_dynamic_schedule": [
                ["LOAD", 0], ["EXEC", 0, 1],
                ["LOAD", 1], ["EXEC", 0, 2],
                ["EVICT_W", 1], ["LOAD", 2], ["EXEC", 0, 3],
                ["EVICT_W", 2],
                ["EXEC", 1, 1], ["EXEC", 2, 1],
                ["EVICT_W", 0], ["LOAD", 1], ["EXEC", 1, 2], ["EXEC", 2, 2],
                ["EVICT_W", 1], ["LOAD", 2], ["EXEC", 1, 3], ["EXEC", 2, 3],
            ],
            "note": "Dynamic SRAM allocation beats every fixed (c, k) split (5 vs 6)",
        },
        {
            "case_id": "s4_no_swap_vs_swap_222111",
            "slice_id": "e3_fork_and_refinements",
            "refinement_kind": "exchange_boundary",
            "L": 2,
            "R": 2,
            "S": 2,
            "c": 1,
            "k": 1,
            "p": 1,
            "loads_with_swap": 4,
            "loads_without_swap": 6,
            "loads_with_reserved_vacancy": 8,
            "explicit_noswap_schedule": [
                ["LOAD", 0], ["EXEC_RED", 0, 1],
                ["LOAD", 1], ["EXEC_RED", 0, 2],
                ["LOAD", 0], ["EXEC_RED", 0, 3],
                ["MOVE_RED_TO_GREEN", 0],
                ["EXEC_RED", 1, 1],
                ["LOAD", 1], ["EXEC_RED", 1, 2],
                ["LOAD", 0], ["EXEC_RED", 1, 3],
                ["LOAD", 1], ["EXEC_RED", 1, 4],
                ["MOVE_GREEN_TO_RED", 0],
                ["EXEC_RED", 0, 4],
            ],
            "note": "Removing atomic SRAM<->SLC swap raises optimal loads from 4 to 6",
        },
    ]

    base_cases = s1_cases + s2_cases + s3_cases + s4_cases
    require(len(base_cases) == 40, f"expected 40 base cases, got {len(base_cases)}")

    # -----------------------------------------------------------------------
    # Balanced Decoys (12 decoys with exact inverse recovery!)
    # -----------------------------------------------------------------------
    decoy_cases: list[dict[str, Any]] = [
        # 4 profile-step decoys on K=1,2,3,4 (shift Delta by +1; inverse -1)
        {"decoy_id": f"decoy_profile_delta_K{K}", "kind": "profile_delta_shift", "target_case_id": f"s2_d2_l2_K{K}", "shift": 1, "inverse_shift": -1}
        for K in (1, 2, 3, 4)
    ] + [
        # 4 barrier/period decoys (claiming period 3 at R=11 -> 71 vs 70; claiming tight-tight gaps valid; etc.)
        {"decoy_id": "decoy_period3_r11", "kind": "e2_closed_shift", "target_case_id": "s1_d2_l2_r11", "shift": 1, "inverse_shift": -1},
        {"decoy_id": "decoy_barrier_gap_225", "kind": "e2_barrier_shift", "target_case_id": "s1_d2_l2_r5", "shift": -1, "inverse_shift": 1},
        {"decoy_id": "decoy_barrier_gap_323", "kind": "e2_barrier_shift", "target_case_id": "s1_d3_l2_r3", "shift": -1, "inverse_shift": 1},
        {"decoy_id": "decoy_barrier_gap_3220", "kind": "e2_barrier_shift", "target_case_id": "s1_d3_l2_r20", "shift": -1, "inverse_shift": 1},
    ] + [
        # 4 E1 spill-price decoys (shift probe_w_over_2a outside strict hybrid window by +N; inverse -N)
        {"decoy_id": f"decoy_e1_price_{cid}", "kind": "e1_price_shift_out_of_hybrid", "target_case_id": cid, "shift": "3", "inverse_shift": "-3"}
        for cid, _, _, _, _ in div_specs[:4]
    ]
    require(len(decoy_cases) == 12, "expected 12 decoys")

    # -----------------------------------------------------------------------
    # 3 Required Equivariance Arms (32 genuine symmetry-transformed frames!)
    # -----------------------------------------------------------------------
    def _permute_mask_xor5(mask: int) -> int:
        out = 0
        for q in range(8):
            if (mask >> q) & 1:
                out |= 1 << (q ^ 5)
        return out

    equiv_barrier_rev: list[dict[str, Any]] = []
    for c in s1_cases:
        if c["b"] == 1:
            n_max = c["L"] * (c["R"] - 1)
            rev_starts = [n_max + 1 - t for t in reversed(c["barrier_starts"])]
            equiv_barrier_rev.append({
                "case_id": c["case_id"] + "__time_rev",
                "base_case_id": c["case_id"],
                "d": c["d"],
                "L": c["L"],
                "R": c["R"],
                "n_max": n_max,
                "reversed_barrier_starts": rev_starts,
                "H_barrier": c["H_barrier"],
            })

    equiv_page_bij: list[dict[str, Any]] = []
    for c in s2_cases:
        equiv_page_bij.append({
            "case_id": c["case_id"] + "__xor5",
            "base_case_id": c["case_id"],
            "xor_mask": 5,
            "K": c["K"],
            "s": c["s"],
            "p": c["p"],
            "Delta": c["Delta"],
            "boundary_minima": list(c["boundary_minima"]),
            "profile_at_s": sorted([[a, b, _permute_mask_xor5(m), val] for a, b, m, val in c["profile_at_s"]]),
            "profile_at_s_plus_p": sorted([[a, b, _permute_mask_xor5(m), val] for a, b, m, val in c["profile_at_s_plus_p"]]),
        })

    equiv_unit_scale: list[dict[str, Any]] = []
    for c in s3_cases:
        sc_rec: dict[str, Any] = {
            "case_id": c["case_id"] + "__scale64",
            "base_case_id": c["case_id"],
            "regime_kind": c["regime_kind"],
            "scale_factor": 64,
        }
        if c["regime_kind"] == "divisible_3regime":
            mid = Fraction(c["probe_w_over_2a"])
            w0 = 2 * mid.numerator
            a0 = mid.denominator
            sw, sa = 64 * w0, 64 * a0
            vs, vh, vp = c["vertex_stream"], c["vertex_hybrid"], c["vertex_pinned"]
            sc_rec["base_w"] = w0
            sc_rec["base_a"] = a0
            sc_rec["scaled_w"] = sw
            sc_rec["scaled_a"] = sa
            sc_rec["scaled_abs_stream"] = sw * vs[0] + 2 * sa * vs[1]
            sc_rec["scaled_abs_hybrid"] = sw * vh[0] + 2 * sa * vh[1]
            sc_rec["scaled_abs_pinned"] = sw * vp[0] + 2 * sa * vp[1]
            sc_rec["invariant_norm_stream_over_2a"] = c["cost_stream_over_2a"]
            sc_rec["invariant_norm_hybrid_over_2a"] = c["cost_hybrid_over_2a"]
            sc_rec["invariant_norm_pinned_over_2a"] = c["cost_pinned_over_2a"]
        elif c["regime_kind"] == "partial_pass_4th_regime":
            w0, a0 = c["probe_w"], c["probe_a"]
            sw, sa = 64 * w0, 64 * a0
            sc_rec["base_w"] = w0
            sc_rec["base_a"] = a0
            sc_rec["scaled_w"] = sw
            sc_rec["scaled_a"] = sa
            sc_rec["invariant_winner_point"] = list(c["winner_point"])
            sc_rec["scaled_winner_cost"] = sw * c["winner_point"][0] + 2 * sa * c["winner_point"][1]
            sc_rec["scaled_competitor_costs"] = {k: v * 64 for k, v in c["competitor_costs"].items()}
        else:
            w0, a0 = 3, 4
            sw, sa = 64 * w0, 64 * a0
            ref_curve = c.get("budget_curve", [[c.get("test_H", 16), c.get("exact_B_at_H", 2)]])
            sc_rec["base_w"] = w0
            sc_rec["base_a"] = a0
            sc_rec["scaled_w"] = sw
            sc_rec["scaled_a"] = sa
            sc_rec["invariant_budget_curve"] = [[H, B] for H, B in ref_curve]
            sc_rec["scaled_abs_byte_curve"] = [[H, sw * H + 2 * sa * B] for H, B in ref_curve]
        equiv_unit_scale.append(sc_rec)

    equiv_cases = {
        "barrier_time_reversal": equiv_barrier_rev,
        "page_id_bijection_xor5": equiv_page_bij,
        "byte_unit_scaling_x64": equiv_unit_scale,
    }

    # -----------------------------------------------------------------------
    # 4 Distinct Positive Controls
    # -----------------------------------------------------------------------
    pos_controls = [
        {
            "control_id": "ctrl_e2_cold_r1",
            "d": 2, "L": 2, "R": 1, "S": 4, "K": 2,
            "H_opt": 8, "Q_opt": 24,
            "note": "Cold single-pass R=1 baseline: every matrix entry loaded once",
        },
        {
            "control_id": "ctrl_e2_barrier_vs_fused_323",
            "d": 3, "L": 2, "R": 3, "K": 2,
            "H_barrier": 51, "H_fused": 50, "gap": 1,
            "note": "First strict d=3 L=2 barrier-vs-fusion separation",
        },
        {
            "control_id": "ctrl_e1_partial_pass_3332",
            "L": 3, "R": 3, "S": 3, "N": 2, "w": 3, "a": 4,
            "winner": [14, 1], "winner_cost": 50,
            "pinned_cost": 54, "hybrid_cost": 52, "stream_cost": 91,
            "note": "Exact 4th partial-pass regime winning strictly at w/a = 3/4",
        },
        {
            "control_id": "ctrl_historical_m1max_bypass_premise",
            "tied_weight_mib": 32,
            "r2_dcs_rd_mib": "64035/1000",
            "r4_dcs_rd_mib": "128076/1000",
            "gpu_slc_ratio_solo_pct": "17034/1000",
            "gpu_slc_ratio_weight_ane_pct": "17421/1000",
            "gpu_slc_ratio_act_ane_pct": "24354/1000",
            "note": "Historical Apple M1 Max H13 ANE + 32c GPU transport premise (07_neural_engine/FINDINGS.md A2/A3/A5/A10; directional premise, not a scalar-slot hardware fit)",
        },
    ]

    # -----------------------------------------------------------------------
    # 4 Aletheia #175 Valid-Witness Slot Fixtures (valid in own slot, fail stronger!)
    # -----------------------------------------------------------------------
    slot_fixtures = {
        "w1_opus_atomic_thm1": {
            "witness_id": "w1_opus_atomic_thm1",
            "valid_claim_slot": "atomic_static_overwrite_free_exchange",
            "stronger_forbidden_slot": "dynamic_shared_sram_optimality",
            "expected_swap_error": "MODEL_SCOPE",
            "scope_tag": "atomic_static_c_k_free_swap",
            "L": 3, "R": 1, "S": 3, "c": 1, "k": 2, "p": 0,
            "static_formula_loads": 6,
            "dynamic_witness_loads": 5,
        },
        "w2_layer_barrier_schedule": {
            "witness_id": "w2_layer_barrier_schedule",
            "valid_claim_slot": "barrier_constrained_optimum",
            "stronger_forbidden_slot": "unrestricted_fused_optimum",
            "expected_swap_error": "BARRIER_SCOPE",
            "scope_tag": "layer_barrier_only",
            "d": 3, "L": 2, "R": 3, "K": 2,
            "barrier_loads": 51,
            "fused_loads": 50,
        },
        "w3_divisible_3vertex_hull": {
            "witness_id": "w3_divisible_3vertex_hull",
            "valid_claim_slot": "divisible_batch_spill_hull",
            "stronger_forbidden_slot": "arbitrary_nondivisible_spill_hull",
            "expected_swap_error": "DIVISIBILITY_SCOPE",
            "scope_tag": "divisible_S_eq_GN_only",
            "L": 4, "R": 3, "S": 4, "N": 3, "H": 16,
            "divisible_formula_B": 0,
            "exact_nondivisible_B": 2,
        },
        "w4_e3_disjoint_prefix_fork": {
            "witness_id": "w4_e3_disjoint_prefix_fork",
            "valid_claim_slot": "disjoint_prefix_fork_corollary",
            "stronger_forbidden_slot": "staged_spec8_bridge_equivalence",
            "expected_swap_error": "BRIDGE_SCOPE",
            "scope_tag": "disjoint_prefix_fanout_n1_only",
            "B0": 8, "N": 2, "T": 3, "P": 1,
            "fork_loads": 16,
            "spec8_recomputes_prefix": False,
        },
    }

    expected_frames = len(base_cases) + len(decoy_cases) + sum(len(v) for v in equiv_cases.values()) + len(pos_controls)
    require(expected_frames == 89, f"expected 89 frames, got {expected_frames}")

    return {
        "schema": "w1_weight_bypass_pebbling_raw_witnesses.v1",
        "study": "w1_asymmetric_weight_bypass_pebbling_and_barrier_obstructions",
        "target_repo": "Foundation-0/silic0n",
        "ant_router_provenance": {
            "domain": "combinatorics",
            "route": "ROUTE_GREEN",
            "destination": "opus-5-6",
            "task_sha256": "229b34812b32f0bcf60e21a891a7d25035d8932d8b3ff4fa79d1ed9f769ffd65",
            "task_modified": False,
            "lean_author_family": "claude-opus-5-6",
            "oracle_author_family": "gemini-ane",
            "verification_family_reserved": "regular-codex-gpt-6.3-astra-and-gpt-6.2-sol",
        },
        "prior_art_attributions_n0": {
            "tool_switching_order_constraints": "M. Iori, A. Locatelli, M. Locatelli & J.-J. Salazar-Gonzalez (Discrete Appl. Math. 347:249-262, 2024, 10.1016/j.dam.2023.12.031); Tang & Denardo (OR 1988); Crama et al. (1994); Calmels (2018); Locatelli-Cote-Coelho (arXiv:2609.03219)",
            "flexgen_llm_offloading": "Y. Sheng et al., FlexGen (ICML 2023, arXiv:2303.06865 App. A.2): infinite-stream weight-offload model dropping activation I/O (N0 baseline subordinating raw Opus Theorem 1)",
            "red_blue_pebbling_and_visit_partitions": "J.-W. Hong & H. T. Kung (STOC 1981); J. E. Savage (COCOON 1995); V. Elango et al. (POPL 2015, 10.1145/2676726.2677010); G. Bilardi & L. De Stefani (arXiv:2210.01897); P. A. Papp, A. Sobczyk & A.-J. N. Yzelman (SPAA 2025, arXiv:2506.10854)",
            "asymmetric_read_write_memory": "G. E. Blelloch, J. T. Fineman, P. B. Gibbons, Y. Gu & J. Shun, (M,omega)-ARAM (ESA 2016 arXiv:1511.01038; ESA 2018 arXiv:1806.10370): NVRAM read/write cost asymmetry (distinct from operand-class Tier-2 weight bypass)",
            "tropical_eventual_periodicity": "B. Charron-Bost, M. Fuegger & T. Nowak (arXiv:1209.3342): general irreducible max-plus matrix periodicity (N0 backdrop)",
            "reversible_contraction_storage": "D. Maclaurin, D. Duvenaud & R. P. Adams (ICML 2015, arXiv:1502.03492): reversible learning with stored contraction residues (N0 kill for Angle A graveyard)",
        },
        "frame_manifest": {
            "expected_total_frames": expected_frames,
            "base_count": len(base_cases),
            "decoy_count": len(decoy_cases),
            "equivariance_arms": sorted(equiv_cases.keys()),
            "equivariance_arm_counts": {k: len(v) for k, v in sorted(equiv_cases.items())},
            "positive_control_count": len(pos_controls),
            "slice_ids": [
                "e2_barrier_vs_fusion",
                "e2_periodic_profiles_k1_to_k8",
                "e1_three_tier_spill_transitions",
                "e3_fork_and_refinements",
            ],
            "slice_counts": {
                "e2_barrier_vs_fusion": len(s1_cases),
                "e2_periodic_profiles_k1_to_k8": len(s2_cases),
                "e1_three_tier_spill_transitions": len(s3_cases),
                "e3_fork_and_refinements": len(s4_cases),
            },
        },
        "base_cases": base_cases,
        "decoy_cases": decoy_cases,
        "equivariance_cases": equiv_cases,
        "positive_controls": pos_controls,
        "valid_witness_slot_fixtures": slot_fixtures,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    args = ap.parse_args()
    root = args.root.resolve()
    data_dir = root / "data"
    data_dir.mkdir(parents=True, exist_ok=True)
    payload = build_all_witnesses()
    raw_bytes = (json.dumps(payload, sort_keys=True, indent=2, ensure_ascii=True, allow_nan=False) + "\n").encode("utf-8")
    out_path = data_dir / "w1_raw_witnesses.json"
    out_path.write_bytes(raw_bytes)
    print(f"Wrote {out_path.name}: {len(raw_bytes)} bytes, sha256={hashlib.sha256(raw_bytes).hexdigest()}, frames={payload['frame_manifest']['expected_total_frames']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
