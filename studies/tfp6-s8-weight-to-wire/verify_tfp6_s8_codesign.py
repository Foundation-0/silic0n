#!/usr/bin/env python3
"""CPU checks of wire coding, shared memory and exact rational affine bounds.

Wire results depend on the transition order, code assignment and neighbours.
The bank simulation checks address offsets over a full period. The 52-step
certificate checks the supplied profile and assumptions without loading weights.
"""
from __future__ import annotations

from dataclasses import dataclass, replace
from enum import Enum
from fractions import Fraction
import hashlib
import math
import json
import sys
from typing import Any, Dict, List, Optional, Sequence, Tuple


def require(cond: bool, msg: str) -> None:
    """Fail-closed runtime gate (never stripped by python -O)."""
    if not cond:
        raise RuntimeError(f"CODESIGN_VERIFICATION_FAILED: {msg}")


def fmt_dec(q: Fraction, places: int = 4) -> str:
    """Exact integer decimal rounding of a Fraction (0 floats!)."""
    neg = q < 0
    aq = -q if neg else q
    scale = 10 ** places
    scaled_num = aq.numerator * scale
    whole_scaled, rem = divmod(scaled_num, aq.denominator)
    if 2 * rem >= aq.denominator:
        whole_scaled += 1
    int_part, frac_part = divmod(whole_scaled, scale)
    sign = "-" if (neg and (int_part > 0 or frac_part > 0)) else ""
    if places == 0:
        return f"{sign}{int_part}"
    return f"{sign}{int_part}.{frac_part:0{places}d}"


# =============================================================================
# REAL CACHED DORY-2.0-4B TFP6 IH-4 HISTOGRAMS & 52-LAYER EXACT-Q PROFILE
# =============================================================================

# 64 core odd-integer TFP6 IH-4 states {-63, -61, ..., -1, +1, ..., +61, +63}
# extracted deterministically (beam_w=4, H_64) from 16x512 = 8,192 real weights of
# locally cached NVIDIA-Nemotron-Labs-Dory2.0-4B-BF16 (rev d6a003a0790b):
# - L5.k_proj: 8,192 / 8,192 in [-63, +63] (min=-47, max=+57, spike_escapes=0)
# - L3.down_proj: 8,191 / 8,192 in [-63, +63] + 1 outlier (-69) routed via CTRL_0=SPIKE_ESCAPE!
DORY_L5_KPROJ_HIST64: Tuple[int, ...] = (
    0, 0, 0, 0, 0, 0, 0, 0, 1, 3, 9, 8, 26, 32, 44, 89,
    131, 142, 188, 257, 296, 321, 361, 339, 291, 222, 218, 213, 238, 221, 221, 254,
    224, 230, 232, 197, 203, 236, 234, 264, 366, 341, 353, 258, 226, 199, 152, 127,
    82, 62, 35, 21, 14, 4, 1, 1, 1, 2, 1, 0, 1, 0, 0, 0,
)
DORY_L5_KPROJ_ESCAPES: int = 0

DORY_L3_DOWN_HIST64: Tuple[int, ...] = (
    1, 2, 2, 2, 7, 7, 10, 12, 15, 27, 28, 35, 50, 54, 65, 88,
    81, 122, 119, 145, 166, 193, 205, 222, 266, 278, 296, 260, 336, 334, 370, 339,
    353, 325, 322, 332, 293, 281, 252, 244, 221, 197, 200, 161, 147, 129, 104, 99,
    82, 75, 61, 35, 29, 33, 21, 12, 16, 11, 4, 3, 7, 2, 2, 1,
)
DORY_L3_DOWN_ESCAPES: int = 1  # single -69 weight in 8,192 -> CTRL_0 SPIKE_ESCAPE

# Unpeeled S_l1 from the BF16 source certificate, rounded to cents.
# Each value already includes K/2^17 at K=12288 and amplitude 160.
DORY_RAW_CENTS = {
    1: 6436411,
    3: 7172436,
    6: 6977662,
    8: 6678455,
    10: 6518023,
    13: 6653878,
    15: 3605650,
    17: 3572149,
    20: 3558253,
    22: 3554421,
    24: 3554801,
    27: 3550706,
    29: 3674616,
    31: 3721686,
    34: 3813063,
    36: 5322997,
    38: 3678299,
    40: 3675655,
    43: 3662810,
    45: 3660552,
    47: 3662203,
    49: 3670354,
    51: 3665968,
}
DORY_FULL_ATTENTION = (5, 12, 19, 26, 33, 42)


def dory_pre_drift(layer: int, peeled: bool) -> Fraction:
    if layer in DORY_RAW_CENTS:
        # Upper end of the rounding bin, then undo the original drift.
        # Retain the full row norm even when two terms are removed.
        raw = Fraction(DORY_RAW_CENTS[layer], 100) + Fraction(1, 200)
        return (raw - Fraction(12288, 1 << 17)) * Fraction(24 if peeled else 160, 160)
    # Family envelopes from the peer audit, padded by one display unit.
    # Both include the smaller RMSNorm control (1240.402).
    return Fraction(538898 if layer in DORY_FULL_ATTENTION else 640144, 100)


# =============================================================================
# PART A1: TFP6 (64 STATES) -> S_8 (68 CODEWORDS) CO-DESIGN & CAPACITIVE GRAPH
# =============================================================================

def build_s8_codebook() -> List[int]:
    """Construct S_8 = {x in {0,1}^8 : spatial XOR y_i = x_i ^ x_{i+1} has no '11'}."""
    out: List[int] = []
    for x in range(256):
        ok = True
        for i in range(6):
            y0 = ((x >> i) ^ (x >> (i + 1))) & 1
            y1 = ((x >> (i + 1)) ^ (x >> (i + 2))) & 1
            if y0 == 1 and y1 == 1:
                ok = False
                break
        if ok:
            out.append(x)
    return out


def pair_capacitive_metrics(u: int, v: int, width: int) -> Tuple[int, int, int]:
    """Exact CMOS coupled-bus energy & Miller RC delay primitives for transition u -> v on `width` wires.

    Returns (E_self, E_couple, miller_max_c):
      - E_self   = sum_{i=0}^{W-1} (dx_i)^2 = d_H(u, v)       (ground capacitance energy units)
      - E_couple = sum_{i=0}^{W-2} (dx_i - dx_{i+1})^2        (inter-wire coupling energy units)
      - miller_c = max_{i: dx_i != 0} [(1 - dx_i*dx_{i-1}) + (1 - dx_i*dx_{i+1})] in {0..4}
    """
    if type(u) is not int or type(v) is not int or type(width) is not int:
        raise TypeError("pair_capacitive_metrics requires int inputs")
    if width < 1 or width > 64:
        raise ValueError(f"width {width} out of range [1, 64]")
    limit = 1 << width
    if not (0 <= u < limit) or not (0 <= v < limit):
        raise ValueError(f"code word out of range for width {width}: u={u}, v={v}")
    dx = [((v >> i) & 1) - ((u >> i) & 1) for i in range(width)]
    e_self = 0
    for d in dx:
        e_self += d * d
    e_couple = 0
    for i in range(width - 1):
        diff = dx[i] - dx[i + 1]
        e_couple += diff * diff
    max_c = 0
    for i in range(width):
        if dx[i] != 0:
            c_i = 0
            if i > 0:
                c_i += 1 - dx[i] * dx[i - 1]
            if i + 1 < width:
                c_i += 1 - dx[i] * dx[i + 1]
            if c_i > max_c:
                max_c = c_i
    return e_self, e_couple, max_c


def fp8_e4m3_for_odd64(val_odd: int) -> int:
    """Exact integer-only IEEE-style FP8 E4M3 wire encoding for odd integer val_odd in {-63..+63}."""
    if type(val_odd) is not int:
        raise TypeError("fp8_e4m3_for_odd64 requires an int input")
    if val_odd % 2 == 0 or not (-63 <= val_odd <= 63):
        raise ValueError(f"expected odd integer in [-63, 63], got {val_odd}")
    sgn = 1 if val_odd < 0 else 0
    a = -val_odd if val_odd < 0 else val_odd
    e = a.bit_length() - 1  # 0..5
    exp_b = e + 3           # scaled by 1/16, bias 7 -> biased exponent in 3..8
    rem = a - (1 << e)
    mant = ((rem * 8 + (1 << (e - 1))) >> e) if e > 0 else 0
    if mant == 8:
        mant = 0
        exp_b += 1
    return (sgn << 7) | (exp_b << 3) | mant


def optimize_embedding(
    words: Sequence[int], hist64: Sequence[int], width: int, lam_opt: int = 4, *, boundary: bool = False,
) -> Tuple[List[int], List[int], int]:
    """Same greedy start and bounded pair-swap search for either bus width."""
    if type(width) is not int:
        raise TypeError(f"width must be an int, got {type(width).__name__}")
    if width < 1 or width > 64:
        raise ValueError(f"width {width} out of range [1, 64]")
    if type(lam_opt) is not int:
        raise TypeError(f"lam_opt must be an int (bool/float/NaN/inf rejected), got {type(lam_opt).__name__}")
    if lam_opt < 0:
        raise ValueError(f"lam_opt must be >= 0, got {lam_opt}")
    if type(boundary) is not bool:
        raise TypeError(f"boundary must be a bool, got {type(boundary).__name__}")
    if isinstance(hist64, dict):
        raise TypeError("hist64 must be a sequence of 64 ints, not a dict")
    size = len(words)
    if size not in (64, 68):
        raise ValueError(f"codebook size must be 64 or 68, got {size}")
    if len(set(words)) != size:
        raise ValueError("duplicate code words")
    if len(hist64) != 64:
        raise ValueError(f"hist64 must have exactly 64 entries, got {len(hist64)}")
    word_limit = 1 << width
    for w in words:
        if type(w) is not int:
            raise TypeError(f"code word {w!r} is not an int")
        if not (0 <= w < word_limit):
            raise ValueError(f"code word {w} out of range for width {width}")
    if width == 8:
        valid_s8 = set(build_s8_codebook())
        for w in words:
            if w not in valid_s8:
                raise ValueError(f"illegal S8 codeword 0x{w:02x} at width 8")
    if size == 68 and width != 8:
        raise ValueError(f"S8 codebook (68 words) requires width 8, got {width}")
    for h in hist64:
        if type(h) is not int:
            raise TypeError(f"histogram count {h!r} is not an int (bool/float/NaN/inf rejected)")
        if h < 0:
            raise ValueError(f"negative histogram count {h}")
    if sum(hist64) == 0:
        raise ValueError("all-zero histogram")
    e_mat = [[0] * size for _ in range(size)]
    for a, u in enumerate(words):
        for b, v in enumerate(words):
            es, ec, _ = pair_capacitive_metrics(u, v, width)
            if boundary:
                ec += boundary_switches(u, v, width)
            e_mat[a][b] = es + lam_opt * ec

    order = sorted(range(64), key=lambda i: (-hist64[i], abs(2 * i - 63), i))
    used = [False] * size
    assign = [-1] * 64
    for pos, st_i in enumerate(order):
        best_v = -1
        best_cost: Optional[int] = None
        for v in range(size):
            if used[v]:
                continue
            cost = 0
            for prev in range(pos):
                st_j = order[prev]
                cost += 2 * hist64[st_i] * hist64[st_j] * e_mat[v][assign[st_j]]
            if best_cost is None or cost < best_cost:
                best_cost = cost
                best_v = v
        assign[st_i] = best_v
        used[best_v] = True

    inv_slot = [-1] * size
    for st_i, v in enumerate(assign):
        inv_slot[v] = st_i

    improved = True
    passes = 0
    while improved and passes < 32:
        improved = False
        passes += 1
        for u in range(size):
            for v in range(u + 1, size):
                su, sv = inv_slot[u], inv_slot[v]
                if su == -1 and sv == -1:
                    continue
                delta = 0
                if su != -1 and sv != -1:
                    hu, hv = hist64[su], hist64[sv]
                    if hu == hv:
                        continue
                    for k in range(64):
                        if k == su or k == sv:
                            continue
                        wk = assign[k]
                        delta += 2 * hist64[k] * ((hu - hv) * (e_mat[v][wk] - e_mat[u][wk]))
                elif su != -1:
                    hu = hist64[su]
                    for k in range(64):
                        if k == su:
                            continue
                        wk = assign[k]
                        delta += 2 * hu * hist64[k] * (e_mat[v][wk] - e_mat[u][wk])
                else:
                    hv = hist64[sv]
                    for k in range(64):
                        if k == sv:
                            continue
                        wk = assign[k]
                        delta += 2 * hv * hist64[k] * (e_mat[u][wk] - e_mat[v][wk])
                if delta < 0:
                    inv_slot[u], inv_slot[v] = sv, su
                    if su != -1:
                        assign[su] = v
                    if sv != -1:
                        assign[sv] = u
                    improved = True

    spares = [v for v in range(size) if inv_slot[v] == -1]
    require(len(spares) == size - 64 and len(set(assign)) == 64, "invalid assignment or spare count")
    return assign, spares, passes


def optimize_s8_embedding(s8, hist64, lam_opt=4):
    """Original entry point for the isolated eight-wire fit."""
    if len(s8) != 68:
        raise ValueError(f"expected the S8 codebook (68 words), got {len(s8)}")
    return optimize_embedding(s8, hist64, 8, lam_opt)


def histogram(values):
    """Extract in-band counts and indexed escapes from signed IH-4 odd symbols."""
    counts = [0] * 64
    escapes = []
    for i, value in enumerate(values):
        if type(value) is not int or not (-127 <= value <= 127 and value % 2 == 1):
            raise ValueError("expected odd signed byte")
        if abs(value) <= 63:
            counts[(value + 63) // 2] += 1
        else:
            escapes.append((i, value))
    return tuple(counts), escapes


def encode_ih4(values, words, escape):
    """One data word, or an escape followed by one of 64 outer odd values."""
    values = tuple(values)
    histogram(values)
    encoded = []
    for value in values:
        if abs(value) <= 63:
            index = (value + 63) // 2
        else:
            encoded.append(escape)
            index = (value + 127) // 2 if value < 0 else (value - 1) // 2
        encoded.append(words[index])
    return encoded


def decode_ih4(encoded, words, escape):
    inverse = {word: i for i, word in enumerate(words)}
    decoded = []
    pending = False
    for word in encoded:
        if word == escape and not pending:
            pending = True
            continue
        if word not in inverse:
            raise ValueError("unexpected control or invalid wire word")
        i = inverse[word]
        if pending:
            decoded.append(2 * i - 127 if i < 32 else 2 * i + 1)
        else:
            decoded.append(2 * i - 63)
        pending = False
    if pending:
        raise ValueError("truncated escape")
    return decoded


def check_codec(words, controls):
    escape = controls[0]
    all_odd = list(range(-127, 128, 2))
    require(decode_ih4(encode_ih4(all_odd, words, escape), words, escape) == all_odd, "odd byte round trip")
    for invalid in ([escape], [escape, escape], [controls[1]], [256]):
        try:
            decode_ih4(invalid, words, escape)
        except ValueError:
            continue
        raise RuntimeError("invalid escape stream accepted")


def boundary_switches(u, v, width):
    return ((u ^ v) & (1 | (1 << (width - 1)))).bit_count()


def wire_controls(s8, words8, words6, gray, controls, evaluate):
    # Measure the maximum on the end wire too. A neighbour can stay fixed
    # (shield) or switch in either direction (independent next group).
    for words, width, expected in ((s8, 8, (2, 3, 4)), (words6, 6, (4, 4, 4))):
        maxima = tuple(max(pair_capacitive_metrics((u << 1) | x, (v << 1) | y, width + 1)[2]
                           for u in words for v in words for x, y in neighbours)
                       for neighbours in (((0, 0),), ((0, 0), (0, 1), (1, 0))))
        isolated = max(pair_capacitive_metrics(u, v, width)[2] for u in words for v in words)
        require((isolated,) + maxima == expected, "Miller boundary coefficients")

    check_codec(words8, controls)
    six_slots, _, six_passes = optimize_embedding(words6, DORY_L3_DOWN_HIST64, 6)
    six = [words6[i] for i in six_slots]
    # For independent IID neighbours E[delta_left * delta_right] = 0.
    # Each group pays both end squares. A shared static shield costs one
    # extra wire per group and has the same end energy, but a different clock.
    six_edge, _, _ = optimize_embedding(words6, DORY_L3_DOWN_HIST64, 6, boundary=True)
    eight_edge, _, _ = optimize_embedding(s8, DORY_L3_DOWN_HIST64, 8, boundary=True)
    arms = {
        "offset": (words6, 6), "sign_gray": (gray, 6),
        "six": (six, 6), "eight": (words8, 8),
        "six_edge": ([words6[i] for i in six_edge], 6),
        "eight_edge": ([s8[i] for i in eight_edge], 8),
    }
    cases = {}
    traces = {}
    boundary_traces = {}
    for label, hist, outliers in (("L3", DORY_L3_DOWN_HIST64, [-69]), ("L5", DORY_L5_KPROJ_HIST64, [])):
        for c in (2, 3, 4):
            metrics = {name: evaluate(w, d, c if d == 8 else 4, hist, 4,
                                      boundary=c > 2, shield=c == 3)
                       for name, (w, d) in arms.items()}
            row = {}
            for baseline, target in (("offset", "eight"), ("sign_gray", "eight"),
                                     ("six", "eight"), ("six_edge", "eight_edge")):
                ref, test = metrics[baseline], metrics[target]
                ratios = [ref[key] / test[key] for key in ("EDP", "AreaEDP")]
                row[baseline] = [fmt_dec(v, 4) for v in ratios]
                if label == "L3" and baseline == "six" and c == 2:
                    require(row[baseline] == ["1.9997", "1.4998"], "matched isolated control")
                if label == "L3" and baseline == "six_edge" and c in (3, 4):
                    expected = ["1.3860", "1.0780"] if c == 3 else ["1.0599", "0.7949"]
                    require(row[baseline] == expected, "matched boundary control")
                if label == "L3" and baseline == "sign_gray" and c == 4:
                    require(ratios[1] < 1 and row[baseline][1] == "0.9389", "unshielded loss")
            cases[f"{label}_c{c}"] = row

        # These are explicit permutations of a histogram, not recovered traces.
        sorted_ids = [i for i, count in enumerate(hist) for _ in range(count)]
        gray_order = (j ^ (j >> 1) for j in range(64))
        gray_ids = [i for i in gray_order for _ in range(hist[i])]
        shuffled = sorted_ids.copy()
        # Fixed integer Fisher-Yates shuffle, independent of Python's random module.
        seed = 17
        for i in range(len(shuffled) - 1, 0, -1):
            seed = (1664525 * seed + 1013904223) % (1 << 32)
            j = (seed * (i + 1)) >> 32
            shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
        for order, ids in (("sorted", sorted_ids), ("gray", gray_ids), ("shuffle17", shuffled)):
            values = [2 * i - 63 for i in ids] + outliers
            require(histogram(values) == (hist, list(enumerate(outliers, len(ids)))), "trace histogram")
            encoded = encode_ih4(values, words8, controls[0])
            require(len(encoded) == 8192 + len(outliers)
                    and decode_ih4(encoded, words8, controls[0]) == values, "escape round trip")

            key = f"{label}_{order}"
            traces[key] = {}
            boundary_traces[key] = {}
            for name in ("offset", "six", "eight"):
                w, width = arms[name]
                energy = 0
                ends = []
                for i, j in zip(ids, ids[1:]):
                    u, v = w[i], w[j]
                    es, ec, _ = pair_capacitive_metrics(u, v, width)
                    energy += es + 4 * ec
                    ends.append(((v & 1) - (u & 1), (v >> (width - 1)) - (u >> (width - 1))))
                # For c=4, tile the trace across groups with a fixed phase
                # shift in the transition sequence. Charge each seam once.
                shield = sum(left * left + right * right for left, right in ends)
                seam = sum((r - ends[(t + 127) % len(ends)][0]) ** 2 for t, (_, r) in enumerate(ends))
                traces[key][name] = energy * (17 if width == 6 else 9)
                boundary_traces[key][name] = [(energy + 4 * shield) * (17 if width == 6 else 13),
                                              (energy + 4 * seam) * 17]
    require(traces["L3_sorted"]["offset"] > traces["L3_sorted"]["eight"]
            and traces["L3_gray"]["offset"] < traces["L3_gray"]["eight"], "order reversal")
    return {"iid_edp_area_ratios": cases, "isolated_trace_totals": traces,
            "shield_and_adjacent_trace_totals": boundary_traces, "six_passes": six_passes}


def verify_part_a1_weight_to_wire() -> Dict[str, Any]:
    s8 = build_s8_codebook()
    require(len(s8) == 68, f"expected |S_8|=68=2*F_9, got {len(s8)}")
    require(len(DORY_L5_KPROJ_HIST64) == 64 and sum(DORY_L5_KPROJ_HIST64) == 8192, "Dory L5 count mismatch")
    require(len(DORY_L3_DOWN_HIST64) == 64 and sum(DORY_L3_DOWN_HIST64) + DORY_L3_DOWN_ESCAPES == 8192, "Dory L3 count mismatch")

    # Helper input validation regression tests (silic0n#12 R2).
    # 1. pair_capacitive_metrics rejects out-of-range code words and bad widths.
    for bad_u, bad_v, bad_w in ((256, 0, 8), (0, 256, 8), (-1, 0, 8), (0, -1, 8),
                                 (0, 0, 0), (0, 0, -1), (0, 0, 65), (1.5, 0, 8)):
        try:
            pair_capacitive_metrics(bad_u, bad_v, bad_w)
        except (ValueError, TypeError):
            pass
        else:
            raise RuntimeError(f"pair_capacitive_metrics accepted u={bad_u}, v={bad_v}, width={bad_w}")

    # 2. fp8_e4m3_for_odd64 rejects even, out-of-range, and non-int inputs.
    for bad_val in (0, 2, 4, 64, -64, 65, -65, 1.5, "1", None):
        try:
            fp8_e4m3_for_odd64(bad_val)
        except (ValueError, TypeError):
            pass
        else:
            raise RuntimeError(f"fp8_e4m3_for_odd64 accepted {bad_val!r}")

    # 3. optimize_embedding input validation: explicit TypeError/ValueError guards.
    #    All 13 malformed cases from the ARM64 peer review plus the 68-word
    #    negative control must raise cleanly (zero bare asserts).
    good_hist = list(DORY_L3_DOWN_HIST64)
    good_s8 = list(s8)

    def expect_raise(fn, exc_types, label):
        try:
            fn()
        except exc_types:
            return
        raise RuntimeError(f"optimize_embedding accepted {label}")

    # --- lam_opt validation (6 cases) ---
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, float("nan")),
                 (TypeError, ValueError), "lam_opt=NaN")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, float("inf")),
                 (TypeError, ValueError), "lam_opt=+inf")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, float("-inf")),
                 (TypeError, ValueError), "lam_opt=-inf")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, -1),
                 (TypeError, ValueError), "lam_opt=-1 (negative)")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, 4.0),
                 (TypeError, ValueError), "lam_opt=4.0 (float)")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, True),
                 (TypeError, ValueError), "lam_opt=True (bool)")

    # --- word count / width / S8 membership (3 cases) ---
    bad_64_with_0x05 = list(good_s8[:64])
    bad_64_with_0x05[0] = 0x05  # 0x05 is not a legal S8 word
    expect_raise(lambda: optimize_embedding(bad_64_with_0x05, good_hist, 8),
                 (TypeError, ValueError), "64 words at width 8 incl. 0x05 (non-S8)")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 9),
                 (TypeError, ValueError), "68 S8 words at width 9")
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 64),
                 (TypeError, ValueError), "68 S8 words at width 64")

    # --- histogram validation (3 cases) ---
    expect_raise(lambda: optimize_embedding(good_s8, {i: good_hist[i] for i in range(64)}, 8),
                 (TypeError, ValueError), "dict histogram")
    nan_hist = list(good_hist)
    nan_hist[0] = float("nan")
    expect_raise(lambda: optimize_embedding(good_s8, nan_hist, 8),
                 (TypeError, ValueError), "histogram with NaN")
    bool_hist = list(good_hist)
    bool_hist[0] = True
    expect_raise(lambda: optimize_embedding(good_s8, bool_hist, 8),
                 (TypeError, ValueError), "histogram with bool")

    # --- boundary validation (1 case) ---
    expect_raise(lambda: optimize_embedding(good_s8, good_hist, 8, boundary="no"),
                 (TypeError, ValueError), 'boundary="no"')

    # --- pre-existing negative controls (updated to TypeError/ValueError) ---
    bad_s8_with_0x05 = list(good_s8)
    bad_s8_with_0x05[0] = 0x05
    expect_raise(lambda: optimize_embedding(bad_s8_with_0x05, good_hist, 8),
                 (TypeError, ValueError), "illegal S8 codeword 0x05 in 68-word codebook")
    # Negative control: 68 words with one out-of-range (was 65 words, now 68).
    bad_68_oob = list(range(67)) + [256]
    expect_raise(lambda: optimize_embedding(bad_68_oob, good_hist, 8),
                 (TypeError, ValueError), "68 words with out-of-range 256 at width 8")
    neg_hist = list(good_hist)
    neg_hist[0] = -1
    expect_raise(lambda: optimize_embedding(good_s8, neg_hist, 8),
                 (TypeError, ValueError), "negative histogram count")
    zero_hist = [0] * 64
    expect_raise(lambda: optimize_embedding(good_s8, zero_hist, 8),
                 (TypeError, ValueError), "all-zero histogram")

    # Precompute 68x68 S_8 self & coupling matrices and verify max Miller coefficient == 2 everywhere!
    es68 = [[0] * 68 for _ in range(68)]
    ec68 = [[0] * 68 for _ in range(68)]
    max_mc_s8 = 0
    for a in range(68):
        for b in range(68):
            es, ec, mc = pair_capacitive_metrics(s8[a], s8[b], 8)
            es68[a][b] = es
            ec68[a][b] = ec
            if mc > max_mc_s8:
                max_mc_s8 = mc
    require(max_mc_s8 == 2, f"S_8 violated Miller 2C bound: max_mc={max_mc_s8}")

    # Verify 7-wire Bus-Invert (6+1) Complement-Symmetry Theorem & exact max_mc == 4 across all 128 reachable states:
    reach_bi = {0}
    queue_bi = [0]
    trans_bi: Dict[Tuple[int, int], int] = {}
    max_mc_bi = 0
    while queue_bi:
        u7 = queue_bi.pop()
        for d6 in range(64):
            c0 = d6
            c1 = (d6 ^ 63) | 64  # exact 7-bit bitwise complement c0 ^ 127!
            v7 = c1 if (u7 ^ c1).bit_count() < (u7 ^ c0).bit_count() else c0
            trans_bi[(u7, d6)] = v7
            _, _, mc = pair_capacitive_metrics(u7, v7, 7)
            if mc > max_mc_bi:
                max_mc_bi = mc
            if v7 not in reach_bi:
                reach_bi.add(v7)
                queue_bi.append(v7)
    require(len(reach_bi) == 128 and max_mc_bi == 4, "7w Bus-Invert reachability/Miller check failed")
    for x6 in range(64):
        for y6 in range(64):
            v0 = trans_bi[(x6, y6)]
            v1 = trans_bi[(x6 ^ 127, y6)]
            require((v1 ^ 127) == v0, "7w Bus-Invert complement equivariance failed")
            require(
                pair_capacitive_metrics(x6, v0, 7) == pair_capacitive_metrics(x6 ^ 127, v1, 7),
                "7w Bus-Invert transition energy invariance failed",
            )

    # Fit on L3 only and transfer the same codebook to L5.
    assign_l3, spares_l3, passes_l3 = optimize_s8_embedding(s8, DORY_L3_DOWN_HIST64)
    spare_hex = [f"0x{s8[v]:02x}" for v in spares_l3]
    control_table = {
        "SPIKE_ESCAPE_PEEL2": spare_hex[0],
        "SYNC_COMMA": spare_hex[1],
        "ZERO_BLOCK_SKIP": spare_hex[2],
        "FRAME_PARITY": spare_hex[3],
    }

    # Wire codebooks for all 6 competing schemes:
    w6_offset = list(range(64))
    w6_twos = [((2 * k - 63) >> 1) & 63 for k in range(64)]
    w6_sgray = [
        ((0 if k >= 32 else 1) << 5) | ((m := (k - 32 if k >= 32 else 31 - k)) ^ (m >> 1))
        for k in range(64)
    ]
    w8_fp8 = [fp8_e4m3_for_odd64(2 * k - 63) for k in range(64)]
    w8_s8_lex = s8[:64]
    w8_s8_opt = [s8[assign_l3[k]] for k in range(64)]

    def eval_stateless(words, width, c_max, hist, lam, *, boundary=False, shield=False):
        n_tot = sum(hist)
        e_num = 0
        for i in range(64):
            hi = hist[i]
            if hi == 0:
                continue
            ui = words[i]
            for j in range(64):
                hj = hist[j]
                if hj == 0:
                    continue
                es, ec, _ = pair_capacitive_metrics(ui, words[j], width)
                if boundary:
                    ec += boundary_switches(ui, words[j], width)
                e_num += hi * hj * (es + lam * ec)
        e_q = Fraction(e_num, n_tot * n_tot)
        t_clk = Fraction(1 + c_max * lam)
        edp = e_q * t_clk
        return {
            "E": e_q,
            "EDP": edp,
            "AreaEDP": edp * Fraction(width + int(shield), 6),
            "EDP_per_wire": edp / Fraction(width),
        }

    def eval_bi7(base6: Sequence[int], hist: Sequence[int], lam: int) -> Dict[str, Fraction]:
        n_tot = sum(hist)
        e_num = 0
        for i in range(64):
            hi = hist[i]
            if hi == 0:
                continue
            u7 = base6[i]
            for j in range(64):
                hj = hist[j]
                if hj == 0:
                    continue
                v7 = trans_bi[(u7, base6[j])]
                es, ec, _ = pair_capacitive_metrics(u7, v7, 7)
                e_num += hi * hj * (es + lam * ec)
        e_q = Fraction(e_num, n_tot * n_tot)
        t_clk = Fraction(1 + 4 * lam)
        edp = e_q * t_clk
        return {
            "E": e_q,
            "EDP": edp,
            "AreaEDP": edp * Fraction(7, 6),
            "EDP_per_wire": edp / Fraction(7),
        }

    # Evaluate across lam in {0, 1, 2, 4, 6} on real Dory L3.down_proj:
    lams = (0, 1, 2, 4, 6)
    table_l3: Dict[int, Dict[str, Dict[str, Fraction]]] = {}
    for lam in lams:
        table_l3[lam] = {
            "6w_offset": eval_stateless(w6_offset, 6, 4, DORY_L3_DOWN_HIST64, lam),
            "6w_twos": eval_stateless(w6_twos, 6, 4, DORY_L3_DOWN_HIST64, lam),
            "6w_sgray": eval_stateless(w6_sgray, 6, 4, DORY_L3_DOWN_HIST64, lam),
            "7w_bi_sgray": eval_bi7(w6_sgray, DORY_L3_DOWN_HIST64, lam),
            "8w_fp8_e4m3": eval_stateless(w8_fp8, 8, 4, DORY_L3_DOWN_HIST64, lam),
            "8w_s8_lex": eval_stateless(w8_s8_lex, 8, 2, DORY_L3_DOWN_HIST64, lam),
            "8w_s8_opt": eval_stateless(w8_s8_opt, 8, 2, DORY_L3_DOWN_HIST64, lam),
        }

    # Negative control #1: at lam <= 1 (uncoupled/weakly coupled wires), 7w Bus-Invert has LOWER raw E!
    require(
        table_l3[0]["7w_bi_sgray"]["E"] < table_l3[0]["8w_s8_opt"]["E"]
        and table_l3[1]["7w_bi_sgray"]["E"] < table_l3[1]["8w_s8_opt"]["E"],
        "expected 7w Bus-Invert to win raw switching energy E at lam <= 1 (negative-control boundary)",
    )
    # Compute exact rational crossover lam_raw_E_star where 8w_s8_opt beats 7w_bi_sgray EVEN ON RAW ENERGY E:
    # Since E(lam) = E_0 + lam * E_c is affine in lam:
    e0_s8 = table_l3[0]["8w_s8_opt"]["E"]
    ec_s8 = table_l3[1]["8w_s8_opt"]["E"] - e0_s8
    e0_bi = table_l3[0]["7w_bi_sgray"]["E"]
    ec_bi = table_l3[1]["7w_bi_sgray"]["E"] - e0_bi
    require(ec_s8 < ec_bi, "S_8 must have strictly smaller inter-wire coupling energy slope than 7w BI")
    lam_e_crossover = (e0_s8 - e0_bi) / (ec_bi - ec_s8)
    require(Fraction(1) < lam_e_crossover < Fraction(2), f"unexpected raw-E crossover {lam_e_crossover}")

    # Isolated, IID, fixed baseline mappings only.
    for lam in (1, 2, 4, 6):
        opt_m = table_l3[lam]["8w_s8_opt"]
        for bname in ("6w_offset", "6w_twos", "6w_sgray", "7w_bi_sgray", "8w_fp8_e4m3", "8w_s8_lex"):
            bm = table_l3[lam][bname]
            require(opt_m["EDP"] < bm["EDP"], f"S8_opt lost EDP to {bname} at lam={lam}")
            require(opt_m["AreaEDP"] < bm["AreaEDP"], f"S8_opt lost AreaEDP to {bname} at lam={lam}")
            require(opt_m["EDP_per_wire"] < bm["EDP_per_wire"], f"S8_opt lost EDP/wire to {bname} at lam={lam}")
            if lam >= 2:
                require(opt_m["E"] < bm["E"], f"S8_opt lost raw E to {bname} at lam={lam}")

    # Also verify transferable win (without re-solving!) on real Dory L5.k_proj AND a synthetic tent:
    hist_param = [33 - abs(2 * k - 63) // 2 for k in range(64)]  # heavy-near-zero tent weights 2..33
    l5_s8 = eval_stateless(w8_s8_opt, 8, 2, DORY_L5_KPROJ_HIST64, 4)
    l5_bi = eval_bi7(w6_sgray, DORY_L5_KPROJ_HIST64, 4)
    l5_g6 = eval_stateless(w6_sgray, 6, 4, DORY_L5_KPROJ_HIST64, 4)
    par_s8 = eval_stateless(w8_s8_opt, 8, 2, hist_param, 4)
    par_bi = eval_bi7(w6_sgray, hist_param, 4)
    require(l5_s8["EDP"] * 2 < l5_bi["EDP"] and l5_s8["EDP"] * 2 < l5_g6["EDP"], "L5.k_proj >2x EDP gain failed")
    require(par_s8["EDP"] * 2 < par_bi["EDP"], "parametric >2x EDP gain failed")

    # Compute exact Fréchet-Rearrangement QAP lower bound at lam=4 on Dory L3.down_proj:
    prob_pairs = sorted(
        (DORY_L3_DOWN_HIST64[i] * DORY_L3_DOWN_HIST64[j] for i in range(64) for j in range(64) if i != j),
        reverse=True,
    )
    edge_costs = sorted(
        es68[a][b] + 4 * ec68[a][b] for a in range(68) for b in range(68) if a != b
    )[: len(prob_pairs)]
    n_l3 = sum(DORY_L3_DOWN_HIST64)
    lb_rearr_lam4 = Fraction(sum(p * c for p, c in zip(prob_pairs, edge_costs)), n_l3 * n_l3)
    require(lb_rearr_lam4 > 0 and lb_rearr_lam4 <= table_l3[4]["8w_s8_opt"]["E"], "QAP lower bound invalid")

    # Include exact escape overhead on L3.down_proj (1 escape in 8,192 symbols -> 8193/8192 cycle factor):
    escape_cycle_factor_l3 = Fraction(8192 + DORY_L3_DOWN_ESCAPES, 8192)  # 8193/8192 = 1.000122x

    edp_opt_4 = table_l3[4]["8w_s8_opt"]["EDP"]
    require(fmt_dec(table_l3[4]["8w_s8_opt"]["AreaEDP"], 3) == "171.223", "area rounding")
    per_wire = table_l3[4]["6w_sgray"]["EDP_per_wire"] / table_l3[4]["8w_s8_opt"]["EDP_per_wire"]
    require(fmt_dec(per_wire, 4) == "3.3006", "per-wire rounding")
    return {
        "s8_size": len(s8),
        "controls": wire_controls(s8, w8_s8_opt, w6_offset, w6_sgray, [s8[i] for i in spares_l3], eval_stateless),
        "spare_controls": control_table,
        "qap_2opt_passes": passes_l3,
        "dory_l5_inband_frac": "8192/8192 (0 escapes)",
        "dory_l3_inband_frac": f"8191/8192 (1 SPIKE_ESCAPE -> cycle_factor={escape_cycle_factor_l3})",
        "honest_raw_E_crossover_lam_q": f"{lam_e_crossover} (~{fmt_dec(lam_e_crossover, 4)})",
        "lam4_dory_l3_E": {k: fmt_dec(table_l3[4][k]["E"], 4) for k in table_l3[4]},
        "lam4_dory_l3_EDP": {k: fmt_dec(table_l3[4][k]["EDP"], 3) for k in table_l3[4]},
        "lam4_dory_l3_AreaEDP": {k: fmt_dec(table_l3[4][k]["AreaEDP"], 3) for k in table_l3[4]},
        "lam4_EDP_multipliers_vs_s8_opt": {
            "vs_6w_offset": fmt_dec(table_l3[4]["6w_offset"]["EDP"] / edp_opt_4, 4),
            "vs_6w_sgray": fmt_dec(table_l3[4]["6w_sgray"]["EDP"] / edp_opt_4, 4),
            "vs_7w_bi_sgray": fmt_dec(table_l3[4]["7w_bi_sgray"]["EDP"] / edp_opt_4, 4),
            "vs_8w_s8_lex": fmt_dec(table_l3[4]["8w_s8_lex"]["EDP"] / edp_opt_4, 4),
            "vs_8w_fp8_e4m3": fmt_dec(table_l3[4]["8w_fp8_e4m3"]["EDP"] / edp_opt_4, 4),
        },
        "lam4_EDP_per_wire_multipliers_vs_s8_opt": {
            "vs_6w_offset": fmt_dec(table_l3[4]["6w_offset"]["EDP_per_wire"] / table_l3[4]["8w_s8_opt"]["EDP_per_wire"], 4),
            "vs_6w_sgray": fmt_dec(table_l3[4]["6w_sgray"]["EDP_per_wire"] / table_l3[4]["8w_s8_opt"]["EDP_per_wire"], 4),
            "vs_7w_bi_sgray": fmt_dec(table_l3[4]["7w_bi_sgray"]["EDP_per_wire"] / table_l3[4]["8w_s8_opt"]["EDP_per_wire"], 4),
            "vs_8w_fp8_e4m3": fmt_dec(table_l3[4]["8w_fp8_e4m3"]["EDP_per_wire"] / table_l3[4]["8w_s8_opt"]["EDP_per_wire"], 4),
        },
        "lam4_dory_l5_EDP_mult_vs_7w_bi": fmt_dec(l5_bi["EDP"] / l5_s8["EDP"], 4),
        "lam4_rearrangement_lb_E": fmt_dec(lb_rearr_lam4, 4),
    }


# =============================================================================
# PART A2: EXACT 32-BANK sm_86 SMEM SIMULATION (WD-CSD v6 264B & TFP6 IH-4 64x64)
# =============================================================================

def verify_part_a2_sm86_smem_swizzle() -> Dict[str, Any]:
    low_bits = lambda x: x & 31
    xor_2d = lambda x: (x ^ (x >> 5)) & 31
    xor_3d = lambda x: (x ^ (x >> 5) ^ (x >> 10)) & 31
    m2_skew = lambda x: (x + 23 * (x >> 5) + 31 * (x >> 10)) & 31

    def bank_ways(fn, word_addrs: Sequence[int]) -> int:
        counts = [0] * 32
        for a in word_addrs:
            counts[fn(a)] += 1
        return max(counts)

    patterns: Tuple[Tuple[str, List[int]], ...] = (
        # WD-CSD v6 SoA layout (actual wd_csd_v6_triton.py layout: 256B BMinMax = 64 words/cluster + 4B BScale + 4B RMid):
        ("WD_CSD_v6_SoA_BMinMax_256B_s64w", [64 * lane for lane in range(32)]),
        ("WD_CSD_v6_SoA_BScale_RMid_4B_s1w", [1 * lane for lane in range(32)]),
        ("WD_CSD_v6_SoA_8cluster_512B_s128w", [128 * lane for lane in range(32)]),
        # WD-CSD v6 packed AoS 264B struct layout (66 words/cluster, base zero):
        ("WD_CSD_v6_AoS_packed_264B_s66w", [66 * lane for lane in range(32)]),
        # TFP6 IH-4 64x64 tile patterns in sm_86 SMEM:
        ("TFP6_IH4_64x64_row_coalesced_s1w", [1 * lane for lane in range(32)]),
        ("TFP6_IH4_64x64_i8pack4_col_s16w", [16 * lane for lane in range(32)]),
        ("TFP6_IH4_64x64_fp16_col_s32w", [32 * lane for lane in range(32)]),
        ("TFP6_IH4_64x64_fp32_col_s64w", [64 * lane for lane in range(32)]),
        ("TFP6_IH4_16tile_superblock_s1024w", [1024 * lane for lane in range(32)]),
    )

    results: Dict[str, Any] = {}
    for name, addrs in patterns:
        results[name] = {
            "raw": bank_ways(low_bits, addrs),
            "xor2": bank_ways(xor_2d, addrs),
            "xor3": bank_ways(xor_3d, addrs),
            "m2_23_31": bank_ways(m2_skew, addrs),
        }

    # These fixtures use base zero only.
    soa_and_tfp6 = (
        "WD_CSD_v6_SoA_BMinMax_256B_s64w",
        "WD_CSD_v6_SoA_BScale_RMid_4B_s1w",
        "WD_CSD_v6_SoA_8cluster_512B_s128w",
        "TFP6_IH4_64x64_row_coalesced_s1w",
        "TFP6_IH4_64x64_i8pack4_col_s16w",
        "TFP6_IH4_64x64_fp16_col_s32w",
        "TFP6_IH4_64x64_fp32_col_s64w",
        "TFP6_IH4_16tile_superblock_s1024w",
    )
    for k in soa_and_tfp6:
        require(results[k]["m2_23_31"] == 1, f"M2 failed 1-way conflict freedom on {k}: {results[k]}")

    # 2. Verify M2 beats standard 2-digit XOR by 2x on 256B BMinMax & 64x64 4B tiles, 4x on 512B, and 32x on 1024w:
    require(results["WD_CSD_v6_SoA_BMinMax_256B_s64w"]["xor2"] == 2, "expected 2w for xor2 at s=64w")
    require(results["TFP6_IH4_64x64_fp32_col_s64w"]["xor2"] == 2, "expected 2w for xor2 at 64x64 fp32 col")
    require(results["WD_CSD_v6_SoA_8cluster_512B_s128w"]["xor2"] == 4, "expected 4w for xor2 at s=128w")
    require(results["TFP6_IH4_16tile_superblock_s1024w"]["xor2"] == 32, "expected 32w for xor2 at s=1024w")

    # 3. Negative control #2: Packed AoS 264B (66 words = 64 + 2) already has natural +2w padding (2-way raw),
    # whereas 2D-XOR resonates catastrophically ((66*lane >> 5) ^ (2*lane) == 0 on lanes 0..15 -> 16-way!),
    # At base zero, 3D-XOR hits 32-way and M2 hits 8-way.
    aos = results["WD_CSD_v6_AoS_packed_264B_s66w"]
    require(
        aos["raw"] == 2 and aos["m2_23_31"] == 8 and aos["xor2"] == 16 and aos["xor3"] == 32,
        f"unexpected AoS 264B stride-66w conflict profile: {aos}",
    )
    # For M2, adding 1024 words rotates all banks by the same amount.
    # Exercise a full 32768-word period, including carries on nonzero bases.
    sweep = {}
    for stride in (32, 64, 128, 256, 512, 1024):
        one = 0
        worst = 0
        for base in range(32768):
            ways = bank_ways(m2_skew, range(base, base + 32 * stride, stride))
            require((ways == 1) == (base % 1024 < stride), f"stride={stride} base={base}")
            one += int(ways == 1)
            worst = max(worst, ways)
        sweep[str(stride)] = {"one_way": one, "worst": worst}
    require(bank_ways(m2_skew, range(64, 64 * 33, 64)) == 2, "s=64 b=64 witness")
    require(bank_ways(m2_skew, range(0, 33 * 32, 33)) > 1, "arbitrary stride claim")
    for label, fn in (("raw", low_bits), ("xor2", xor_2d), ("xor3", xor_3d), ("m2", m2_skew)):
        ways = [bank_ways(fn, range(base, base + 66 * 32, 66)) for base in range(32768)]
        require((min(ways) == max(ways) == 2) if label == "raw" else min(ways) > 2, "AoS baseline")
        sweep["66_" + label] = {"best": min(ways), "worst": max(ways)}
    results["base_sweep"] = sweep
    return results


# =============================================================================
# PART B: EXACT-Q RANK-r AFFINE / DiffEdge ZONOTOPE VERIFIER
# =============================================================================

@dataclass(frozen=True)
class QInterval:
    """Closed exact rational interval [lo, hi] with lo <= hi (0 floats!)."""
    lo: Fraction
    hi: Fraction

    def __post_init__(self) -> None:
        if not isinstance(self.lo, Fraction) or not isinstance(self.hi, Fraction):
            raise TypeError("QInterval requires exact Fraction endpoints")
        if self.lo > self.hi:
            raise ValueError(f"Inverted QInterval: [{self.lo}, {self.hi}]")


def qi_pt(v: Fraction | int) -> QInterval:
    fv = v if isinstance(v, Fraction) else Fraction(v)
    return QInterval(fv, fv)


def qi_add(a: QInterval, b: QInterval) -> QInterval:
    return QInterval(a.lo + b.lo, a.hi + b.hi)


def qi_mul(a: QInterval, b: QInterval) -> QInterval:
    pts = (a.lo * b.lo, a.lo * b.hi, a.hi * b.lo, a.hi * b.hi)
    return QInterval(min(pts), max(pts))


def qi_width(a: QInterval) -> Fraction:
    return a.hi - a.lo


def qi_contains(outer: QInterval, inner: QInterval) -> bool:
    return outer.lo <= inner.lo and inner.hi <= outer.hi


@dataclass(frozen=True)
class DiffEdge:
    """Difference-bound relational constraint: x_src - x_dst <= bound_q."""
    src: int
    dst: int
    bound_q: Fraction


def bounded_relax_diff_edges(
    spans: Sequence[QInterval],
    edges: Sequence[DiffEdge],
    max_passes: int = 8,
) -> Tuple[str, List[QInterval]]:
    """Classify feasibility separately from the budget for tightening spans."""
    require(type(max_passes) is int and max_passes >= 1, "max_passes must be >= 1")
    cur = list(spans)
    edges = tuple(edges)  # repeated passes must see the same constraints
    n = len(cur)
    if any(not isinstance(iv, QInterval) for iv in cur):
        return ("CONFLICT", cur)
    if any(not isinstance(e, DiffEdge) or type(e.src) is not int or type(e.dst) is not int
           or not (0 <= e.src < n and 0 <= e.dst < n) or not isinstance(e.bound_q, Fraction)
           for e in edges):
        return ("CONFLICT", cur)

    # Bellman-Ford with a zero reference node for both interval endpoints.
    # A relaxation on pass |V| proves infeasibility, even for very wide spans.
    arcs = [(e.dst, e.src, e.bound_q) for e in edges]
    arcs.extend((n, i, iv.hi) for i, iv in enumerate(cur))
    arcs.extend((i, n, -iv.lo) for i, iv in enumerate(cur))
    distance = [Fraction(0)] * (n + 1)
    for _ in range(n + 1):
        changed = False
        for u, v, cost in arcs:
            candidate = distance[u] + cost
            if candidate < distance[v]:
                distance[v] = candidate
                changed = True
        if not changed:
            break
    else:
        return ("CONFLICT", cur)

    for _ in range(max_passes):
        changed = False
        for e in edges:
            # x_src <= x_dst + bound_q  and  x_dst >= x_src - bound_q
            new_hi_src = min(cur[e.src].hi, cur[e.dst].hi + e.bound_q)
            if cur[e.src].lo > new_hi_src:
                return ("CONFLICT", cur)
            if new_hi_src < cur[e.src].hi:
                cur[e.src] = QInterval(cur[e.src].lo, new_hi_src)
                changed = True

            new_lo_dst = max(cur[e.dst].lo, cur[e.src].lo - e.bound_q)
            if new_lo_dst > cur[e.dst].hi:
                return ("CONFLICT", cur)
            if new_lo_dst > cur[e.dst].lo:
                cur[e.dst] = QInterval(new_lo_dst, cur[e.dst].hi)
                changed = True
        if not changed:
            return ("FIXEDPOINT", cur)
    return ("BUDGET_EXHAUSTED_SOUND_OUTER", cur)


@dataclass(frozen=True)
class ExactQZonotope:
    """Rank-capped exact-Q affine form c0 + sum_{(sid, g)} g * eps_sid + rem * eps_rem (rem >= 0).

    `terms` is kept strictly sorted by symbol ID `sid` with non-zero exact Fraction coefficients `g`.
    """
    center: Fraction
    terms: Tuple[Tuple[int, Fraction], ...]
    rem: Fraction = Fraction(0)

    def __post_init__(self) -> None:
        if not isinstance(self.center, Fraction) or not isinstance(self.rem, Fraction):
            raise TypeError("ExactQZonotope requires Fraction center and rem")
        if self.rem < 0:
            raise ValueError("ExactQZonotope remainder must be >= 0")
        # Freeze both levels. Validation must not consume a one-shot iterator
        # or retain a caller's mutable terms after checking them.
        object.__setattr__(self, "terms", tuple((sid, g) for sid, g in self.terms))
        prev_id = -1
        for sid, coeff in self.terms:
            if type(sid) is not int or not isinstance(coeff, Fraction) or coeff == 0:
                raise ValueError("Invalid zonotope generator term")
            if sid <= prev_id:
                raise ValueError("Zonotope terms must be strictly sorted by sid")
            prev_id = sid


def zono_const(v: Fraction | int) -> ExactQZonotope:
    fv = v if isinstance(v, Fraction) else Fraction(v)
    return ExactQZonotope(fv, (), Fraction(0))


def zono_from_interval(iv: QInterval, sym_id: int) -> ExactQZonotope:
    c = (iv.lo + iv.hi) / Fraction(2)
    r = (iv.hi - iv.lo) / Fraction(2)
    if r == 0:
        return ExactQZonotope(c, (), Fraction(0))
    return ExactQZonotope(c, ((sym_id, r),), Fraction(0))


def zono_radius(z: ExactQZonotope) -> Fraction:
    return sum((-g if g < 0 else g) for _, g in z.terms) + z.rem


def zono_interval(z: ExactQZonotope) -> QInterval:
    rad = zono_radius(z)
    return QInterval(z.center - rad, z.center + rad)


def zono_condense(z: ExactQZonotope, max_rank: int) -> Tuple[ExactQZonotope, int]:
    """Sound O(m log m) -> O(r) rank condensation: folds smallest |g_k| generators into `rem`."""
    require(max_rank >= 0, "max_rank must be >= 0")
    m = len(z.terms)
    if m <= max_rank:
        return z, m
    if max_rank == 0:
        folded = sum((-g if g < 0 else g) for _, g in z.terms)
        return ExactQZonotope(z.center, (), z.rem + folded), m
    ranked = sorted(z.terms, key=lambda kv: (-(-kv[1] if kv[1] < 0 else kv[1]), kv[0]))
    keep = sorted(ranked[:max_rank], key=lambda kv: kv[0])
    drop_rad = sum((-g if g < 0 else g) for _, g in ranked[max_rank:])
    return ExactQZonotope(z.center, tuple(keep), z.rem + drop_rad), m


def zono_affine_comb(
    alpha: Fraction,
    x: ExactQZonotope,
    beta: Fraction,
    y: ExactQZonotope,
    bias: Fraction = Fraction(0),
    noise_sym: Optional[int] = None,
    noise_amp: Fraction = Fraction(0),
    max_rank: Optional[int] = None,
) -> Tuple[ExactQZonotope, int]:
    """Exact O(|x| + |y|) sorted-merge linear transformer alpha*x + beta*y + bias + noise_amp*eps_sym."""
    require(noise_amp >= 0, "noise_amp must be >= 0")
    tx, ty = x.terms, y.terms
    if noise_amp > 0 and noise_sym is not None:
        # Test before zero slopes or cancellation remove an input symbol.
        if type(noise_sym) is not int or noise_sym < 0 or any(sid == noise_sym for sid, _ in tx + ty):
            raise ValueError("noise symbol must be fresh")
    ix = iy = 0
    merged: List[Tuple[int, Fraction]] = []
    ops = 1
    while ix < len(tx) and iy < len(ty):
        ops += 1
        sx, gx = tx[ix]
        sy, gy = ty[iy]
        if sx == sy:
            g = alpha * gx + beta * gy
            if g != 0:
                merged.append((sx, g))
            ix += 1
            iy += 1
        elif sx < sy:
            g = alpha * gx
            if g != 0:
                merged.append((sx, g))
            ix += 1
        else:
            g = beta * gy
            if g != 0:
                merged.append((sy, g))
            iy += 1
    while ix < len(tx):
        ops += 1
        sx, gx = tx[ix]
        g = alpha * gx
        if g != 0:
            merged.append((sx, g))
        ix += 1
    while iy < len(ty):
        ops += 1
        sy, gy = ty[iy]
        g = beta * gy
        if g != 0:
            merged.append((sy, g))
        iy += 1

    if noise_amp > 0:
        if noise_sym is None:
            rem_extra = noise_amp
        else:
            rem_extra = Fraction(0)
            # Insert fresh noise_sym preserving sorted order
            ins = False
            out_m: List[Tuple[int, Fraction]] = []
            for sid, g in merged:
                if (not ins) and noise_sym < sid:
                    out_m.append((noise_sym, noise_amp))
                    ins = True
                require(sid != noise_sym, f"duplicate fresh noise symbol {noise_sym}")
                out_m.append((sid, g))
            if not ins:
                out_m.append((noise_sym, noise_amp))
            merged = out_m
    else:
        rem_extra = Fraction(0)

    abs_a = -alpha if alpha < 0 else alpha
    abs_b = -beta if beta < 0 else beta
    new_rem = abs_a * x.rem + abs_b * y.rem + rem_extra
    z = ExactQZonotope(alpha * x.center + beta * y.center + bias, tuple(merged), new_rem)
    if max_rank is not None:
        z, c_ops = zono_condense(z, max_rank)
        ops += c_ops
    return z, ops


def zono_check_diff_edge(x_src: ExactQZonotope, x_dst: ExactQZonotope, bound_q: Fraction) -> Tuple[bool, Fraction]:
    """Exact relational DiffEdge check sup(x_src - x_dst) <= bound_q cancelling shared trunk symbols!"""
    if not isinstance(bound_q, Fraction):
        raise TypeError("difference bound must be a Fraction")
    diff_z, _ = zono_affine_comb(Fraction(1), x_src, Fraction(-1), x_dst)
    sup_diff = zono_interval(diff_z).hi
    return (sup_diff <= bound_q, sup_diff)


def zono_chebyshev_square(x: ExactQZonotope, fresh_sym: int, max_rank: Optional[int] = None) -> ExactQZonotope:
    """Sound exact-Q Chebyshev affine relaxation of x^2 over [a, b] = zono_interval(x).

    On [a, b], x^2 lies inside the affine band:
      (a + b)*x - (a^2 + b^2 + 6*a*b)/8  +/-  ((b - a)^2 / 8) * eps_fresh!
    Verification at endpoints & midpoint m=(a+b)/2:
      - At x=a: (a+b)a - (a^2+b^2+6ab)/8 = (7a^2 + 2ab - b^2)/8 = a^2 - (b-a)^2/8  -> +err = a^2!
      - At x=b: (a+b)b - (a^2+b^2+6ab)/8 = (7b^2 + 2ab - a^2)/8 = b^2 - (b-a)^2/8  -> +err = b^2!
      - At x=(a+b)/2: (a+b)^2/4 + (b-a)^2/8 -> mid - err = ((a+b)/2)^2!
    Irreducible nonlinear error radius == (b - a)^2 / 8 (exact O-Z1 obstruction!).
    """
    if type(fresh_sym) is not int or fresh_sym < 0:
        raise ValueError("invalid fresh symbol")
    iv = zono_interval(x)
    a, b = iv.lo, iv.hi
    slope = a + b
    intercept = -(a * a + b * b + 6 * a * b) / Fraction(8)
    err_rad = ((b - a) * (b - a)) / Fraction(8)
    z_sq, _ = zono_affine_comb(
        slope,
        x,
        Fraction(0),
        zono_const(0),
        bias=intercept,
        noise_sym=fresh_sym,
        noise_amp=err_rad,
        max_rank=max_rank,
    )
    return z_sq


class ZonoCertErr(Enum):
    VALID = "Valid"
    INVALID_STACK = "InvalidStack"
    INVALID_SPEC = "InvalidSpec"
    DUPLICATE_NODE_DST = "DuplicateNodeDst"
    UNDEFINED_NODE_ARG = "UndefinedNodeArg"
    CARRIER_OVERFLOW_Q15_16 = "CarrierOverflowQ15_16"
    DEFERBAD_T3_TRIGGER_EXPOSED = "DeferBadT3TriggerExposed"
    PASS0_LEAKAGE_DETECTED = "Pass0LeakageDetected"
    DIFF_EDGE_VIOLATED = "DiffEdgeViolated"
    ZONOTOPE_ENCLOSURE_UNSOUND = "ZonotopeEnclosureUnsound"
    DEAD_BRANCH_FORGERY = "DeadBranchForgery"
    UNKNOWN_OP_FORGERY = "UnknownOpForgery"


@dataclass(frozen=True)
class DoryLayerCertSpec:
    """Per-layer cross-pillar verification record for Dory 2.0 4B (layers 0..51)."""
    layer_idx: int
    is_mlp_down: bool
    in_recurrent_loop: bool
    # Residual damping / skip mix: h_{l+1} = h_l + step_scale * h_l + quant_eps * eps_{100+l}
    step_scale_q: Fraction
    quant_eta_l2_q: Fraction
    # Exact-Q ANE Q15.16 worst-row dot product magnitude bound (before adding K*2^-17 RNA drift):
    ane_dot_bound_q: Fraction
    k_acc_dim: int
    peel2_enabled: bool
    # Recurrent loop pass-0 edit leakage coefficient (0 under Schur null-space projector!):
    pass0_leak_coeff_q: Fraction
    claimed_stream_iv: QInterval
    claimed_diff_bound_q: Fraction
    in_dead_branch: bool = False


def verify_dory_52_layer_stack(
    layers: Sequence[DoryLayerCertSpec],
    max_rank: int = 8,
    gamma_t3_q: Fraction = Fraction(21, 200),
    lam_h_t3_q: Fraction = Fraction(30),
) -> Tuple[bool, ZonoCertErr, Dict[str, Any]]:
    """Check an ordered 52-layer certificate against the supplied profile."""
    layers = tuple(layers)
    if len(layers) != 52:
        return False, ZonoCertErr.INVALID_STACK, {"count": len(layers)}
    if (type(max_rank) is not int or max_rank < 0
            or not isinstance(gamma_t3_q, Fraction) or not isinstance(lam_h_t3_q, Fraction)
            or gamma_t3_q <= 0 or lam_h_t3_q < 0):
        return False, ZonoCertErr.INVALID_SPEC, {}
    seen_layers = set()
    h_cur = zono_from_interval(QInterval(Fraction(-1), Fraction(1)), sym_id=1)
    # Probe the supplied pass-0 leakage coefficient on a nonzero affine input.
    z_pass0 = ExactQZonotope(Fraction(0), ((2, Fraction(1)), (3, Fraction(1, 2))), Fraction(0))
    total_ops = 0
    max_ane_acc = Fraction(0)
    max_t3_margin = Fraction(-1000)

    for pos, spec in enumerate(layers):
        if not isinstance(spec, DoryLayerCertSpec) or type(spec.layer_idx) is not int:
            return False, ZonoCertErr.INVALID_SPEC, {"position": pos}
        if spec.layer_idx in seen_layers:
            return (False, ZonoCertErr.DUPLICATE_NODE_DST, {"layer": spec.layer_idx})
        if spec.layer_idx != pos:
            return False, ZonoCertErr.INVALID_STACK, {"position": pos}
        seen_layers.add(pos)
        down = pos in DORY_RAW_CENTS
        scalars = (spec.step_scale_q, spec.quant_eta_l2_q, spec.ane_dot_bound_q,
                   spec.pass0_leak_coeff_q, spec.claimed_diff_bound_q)
        if (spec.is_mlp_down is not down or spec.in_recurrent_loop is not (14 <= pos <= 37)
                or type(spec.peel2_enabled) is not bool or type(spec.in_dead_branch) is not bool
                or type(spec.k_acc_dim) is not int or spec.k_acc_dim != (12288 if down else 3072)
                or not all(isinstance(q, Fraction) for q in scalars)
                or not isinstance(spec.claimed_stream_iv, QInterval)
                or spec.quant_eta_l2_q < 0
                or spec.ane_dot_bound_q < dory_pre_drift(pos, spec.peel2_enabled)):
            return False, ZonoCertErr.INVALID_SPEC, {"layer": pos}
        if spec.in_dead_branch:
            return (False, ZonoCertErr.DEAD_BRANCH_FORGERY, {"layer": spec.layer_idx})

        # 1. Reify h_cur's remainder as a step-scoped shared symbol sid = 10000 + layer_idx
        # (sound because both skip & residual branch read the SAME state realization h_cur at layer entry!),
        # check the exact step DiffEdge on uncondensed (h_raw - h_in), then condense back to max_rank:
        if h_cur.rem > 0:
            h_in = ExactQZonotope(h_cur.center, h_cur.terms + ((10000 + spec.layer_idx, h_cur.rem),), Fraction(0))
        else:
            h_in = h_cur
        branch_z, op1 = zono_affine_comb(spec.step_scale_q, h_in, Fraction(0), zono_const(0))
        h_raw, op2 = zono_affine_comb(
            Fraction(1),
            h_in,
            Fraction(1),
            branch_z,
            noise_sym=100 + spec.layer_idx,
            noise_amp=spec.quant_eta_l2_q / Fraction(64),
        )
        ok_diff, sup_diff = zono_check_diff_edge(h_raw, h_in, spec.claimed_diff_bound_q)
        h_next, op_c = zono_condense(h_raw, max_rank)
        total_ops += op1 + op2 + op_c + max_rank

        # Soundness check against claimed stream interval
        iv_next = zono_interval(h_next)
        if not qi_contains(spec.claimed_stream_iv, iv_next):
            return (False, ZonoCertErr.ZONOTOPE_ENCLOSURE_UNSOUND, {"layer": spec.layer_idx})
        if not ok_diff:
            return (False, ZonoCertErr.DIFF_EDGE_VIOLATED, {"layer": spec.layer_idx, "sup_diff": str(sup_diff)})

        # 2. Bidirectional M1 Max ANE Q15.16 accumulator check [-32768, +32767] + exact K*2^-17 RNA drift:
        eff_k = (spec.k_acc_dim - 2) if (spec.is_mlp_down and spec.peel2_enabled) else spec.k_acc_dim
        rna_drift = Fraction(eff_k, 1 << 17)
        acc_iv = QInterval(-(spec.ane_dot_bound_q + rna_drift), spec.ane_dot_bound_q + rna_drift)
        if acc_iv.lo < Fraction(-32768) or acc_iv.hi > Fraction(32767):
            return (
                False,
                ZonoCertErr.CARRIER_OVERFLOW_Q15_16,
                {"layer": spec.layer_idx, "acc_hi": fmt_dec(acc_iv.hi, 2)},
            )
        if acc_iv.hi > max_ane_acc:
            max_ane_acc = acc_iv.hi

        # 3. DeferBad Tier-T3 Isotropic Curvature Saddle security check: M_ub = -gamma + 0.5 * lam_H * eta^2 < 0
        t3_margin = -gamma_t3_q + (lam_h_t3_q * spec.quant_eta_l2_q * spec.quant_eta_l2_q) / Fraction(2)
        if t3_margin >= 0:
            return (
                False,
                ZonoCertErr.DEFERBAD_T3_TRIGGER_EXPOSED,
                {"layer": spec.layer_idx, "t3_margin": fmt_dec(t3_margin, 6)},
            )
        if t3_margin > max_t3_margin:
            max_t3_margin = t3_margin

        # 4. A pass-0 leak is invalid even outside the recurrent core.
        if spec.in_recurrent_loop or spec.pass0_leak_coeff_q != 0:
            # Under pass-selective edit: delta_y_pass0 = pass0_leak_coeff_q * z_pass0
            leak_z, op3 = zono_affine_comb(spec.pass0_leak_coeff_q, z_pass0, Fraction(0), zono_const(0))
            total_ops += op3
            leak_iv = zono_interval(leak_z)
            if leak_iv.lo != 0 or leak_iv.hi != 0:
                return (
                    False,
                    ZonoCertErr.PASS0_LEAKAGE_DETECTED,
                    {"layer": spec.layer_idx, "pass0_leak_rad": fmt_dec(leak_iv.hi, 4)},
                )

        h_cur = h_next

    return (
        True,
        ZonoCertErr.VALID,
        {
            "layers_certified": len(layers),
            "rank_budget": max_rank,
            "total_zonotope_ops": total_ops,
            "final_stream_width_q": str(qi_width(zono_interval(h_cur))),
            "max_ane_q15_16_acc": fmt_dec(max_ane_acc, 2),
            "max_ane_q15_16_acc_exact": str(max_ane_acc),
            "max_deferbad_t3_margin": fmt_dec(max_t3_margin, 6),
        },
    )


def verify_checker_regressions(specs, cert, scaling_ops):
    """Wave 7 negative controls. These checks must also run with python -O."""
    q = Fraction
    invalid = ZonoCertErr.INVALID_SPEC

    def reject(stack, expected):
        ok, err, detail = verify_dory_52_layer_stack(stack)
        require(not ok and err is expected, f"stack expected {expected}, got {err} {detail}")

    def altered(i, **fields):
        copy = list(specs)
        copy[i] = replace(copy[i], **fields)
        return copy

    for k, value in ((-131072, 32768), (-(1 << 32), 64364), (1, 32767), (0, 32767)):
        reject(altered(1, k_acc_dim=k, ane_dot_bound_q=q(value)), invalid)
    for stack in ([], specs[:-1], specs[1:], specs + [specs[0]], specs[::-1],
                  [specs[1], specs[0]] + specs[2:]):
        reject(stack, ZonoCertErr.INVALID_STACK)
    reject(altered(14, in_recurrent_loop=False), invalid)
    reject(altered(1, is_mlp_down=False), invalid)
    reject(altered(0, ane_dot_bound_q=q(124041, 100)), invalid)
    for i in (11, 14, 37, 51):
        reject(altered(i, pass0_leak_coeff_q=q(2121, 10000)), ZonoCertErr.PASS0_LEAKAGE_DETECTED)
    for bad in (math.inf, math.nan):
        reject(altered(0, claimed_diff_bound_q=bad), invalid)
        try:
            zono_check_diff_edge(zono_const(1), zono_const(0), bad)
        except TypeError:
            pass
        else:
            raise RuntimeError("non-rational bound accepted")

    terms = [[1, q(1)]]
    frozen = ExactQZonotope(q(0), terms)
    streamed = ExactQZonotope(q(0), iter(terms))
    terms[0][1] = q(0)
    terms.clear()
    for z in (frozen, streamed):
        require((zono_radius(z), zono_radius(z)) == (1, 1), "lost generator")
        try:
            zono_chebyshev_square(z, fresh_sym=1)
        except ValueError:
            pass
        else:
            raise RuntimeError("symmetric interval hid symbol reuse")

    spans = [QInterval(q(-10000), q(10000))] * 3
    cycle = [DiffEdge(0, 1, q(-1)), DiffEdge(1, 0, q(0))]
    for edges in (cycle, iter(cycle), [DiffEdge(1, 1, q(-1))],
                  [DiffEdge(0, 1, math.nan)], [DiffEdge(0, 1, math.inf)]):
        require(bounded_relax_diff_edges(spans, edges, 1)[0] == "CONFLICT", "edge escaped")
    chain = [DiffEdge(0, 1, q(0)), DiffEdge(1, 2, q(-1))]
    status, _ = bounded_relax_diff_edges(spans, chain, 1)
    require(status == "BUDGET_EXHAUSTED_SOUND_OUTER", "feasible budget misclassified")
    status, tighter = bounded_relax_diff_edges(spans, iter(chain))
    require(status == "FIXEDPOINT" and tighter[0].hi == 9999, "iterator lost second pass")
    require(scaling_ops == {8: 88, 52: 880, 128: 2248, 256: 4552}, "operation counts")
    require(all(dory_pre_drift(i, False) + q(12288, 1 << 17) > 32768
                and dory_pre_drift(i, True) + q(12286, 1 << 17) < 32767
                for i in DORY_RAW_CENTS), "down projection limits")
    require(cert["max_ane_q15_16_acc_exact"] == "88135552387/8192000", "L3 drift")
    require(fmt_dec(specs[36].ane_dot_bound_q + q(12286, 1 << 17), 2) == "7984.58", "L36 drift")
    require(specs[0].ane_dot_bound_q > q(640143, 100) and specs[5].ane_dot_bound_q > q(538897, 100),
            "missing attention output envelopes")


def verify_part_b_zonotope_and_dory52() -> Dict[str, Any]:
    # B1. Exact collapse of O-A (y = x - (1/2)x on [-1, 1]) at L=8 (3^8 = 6,561x) AND L=52 (3^52x):
    box_8 = QInterval(Fraction(-1), Fraction(1))
    zon_8 = zono_from_interval(box_8, sym_id=1)
    for _ in range(8):
        box_8 = qi_add(box_8, qi_mul(qi_pt(Fraction(-1, 2)), box_8))
        zon_8, _ = zono_affine_comb(Fraction(1), zon_8, Fraction(-1, 2), zon_8, max_rank=4)
    blowup_8 = qi_width(box_8) / qi_width(zono_interval(zon_8))
    require(blowup_8 == Fraction(3 ** 8) and blowup_8 == Fraction(6561), "O-A k=8 6561x check failed")

    box_52 = QInterval(Fraction(-1), Fraction(1))
    zon_52 = zono_from_interval(box_52, sym_id=1)
    for _ in range(52):
        box_52 = qi_add(box_52, qi_mul(qi_pt(Fraction(-1, 2)), box_52))
        zon_52, _ = zono_affine_comb(Fraction(1), zon_52, Fraction(-1, 2), zon_52, max_rank=4)
    blowup_52 = qi_width(box_52) / qi_width(zono_interval(zon_52))
    require(blowup_52 == Fraction(3 ** 52), "O-A k=52 3^52 check failed")

    # B2. Count merge and condensation visits at fixed rank r=8.
    scaling_ops: Dict[int, int] = {}
    for depth_l in (8, 52, 128, 256):
        z_cur = zono_from_interval(QInterval(Fraction(-1), Fraction(1)), sym_id=1)
        ops_acc = 0
        for step in range(depth_l):
            z_cur, op_s = zono_affine_comb(
                Fraction(1),
                z_cur,
                Fraction(-1, 16),
                z_cur,
                noise_sym=1000 + step,
                noise_amp=Fraction(1, 1024),
                max_rank=8,
            )
            ops_acc += op_s
            require(len(z_cur.terms) <= 8, "rank cap exceeded")
        scaling_ops[depth_l] = ops_acc
    # Sorting comparisons and rational bit complexity are not counted.
    require(scaling_ops[256] <= 256 * 28 and scaling_ops[256] < 3 * scaling_ops[128], "O(L*r) scaling violated")

    # B3. Verify crash-free DiffEdge bounded_relax on infeasible edge & negative cycle (weft-loom#55 regression!):
    st_inf, _ = bounded_relax_diff_edges(
        (QInterval(Fraction(10), Fraction(20)), QInterval(Fraction(0), Fraction(5))),
        (DiffEdge(0, 1, Fraction(2)),),
    )
    st_neg, _ = bounded_relax_diff_edges(
        (QInterval(Fraction(0), Fraction(10)), QInterval(Fraction(0), Fraction(10))),
        (DiffEdge(0, 1, Fraction(-1)), DiffEdge(1, 0, Fraction(-1))),
        max_passes=20,
    )
    st_ok, ref_ivs = bounded_relax_diff_edges(
        (QInterval(Fraction(0), Fraction(10)), QInterval(Fraction(0), Fraction(3))),
        (DiffEdge(0, 1, Fraction(2)),),
    )
    require(
        st_inf == "CONFLICT" and st_neg == "CONFLICT" and st_ok == "FIXEDPOINT" and ref_ivs[0].hi == Fraction(5),
        "bounded_relax DiffEdge regression failed",
    )

    # B4. The input profile consists of 23 down projections and 29 attention layers.
    require(len(DORY_RAW_CENTS) == 23, "expected 23 MLP down_proj layers")
    eta_tfp6 = Fraction(817, 10000)
    eta_s63 = Fraction(63, 625)
    eta_int4 = Fraction(917, 5000)

    def make_dory52_specs(
        *,
        use_peel2: bool = True,
        eta_q: Fraction = eta_tfp6,
    ) -> List[DoryLayerCertSpec]:
        specs: List[DoryLayerCertSpec] = []
        for l_idx in range(52):
            is_down = l_idx in DORY_RAW_CENTS
            in_loop = 14 <= l_idx <= 37
            dot_b = dory_pre_drift(l_idx, use_peel2)
            k_dim = 12288 if is_down else 3072
            specs.append(
                DoryLayerCertSpec(
                    layer_idx=l_idx,
                    is_mlp_down=is_down,
                    in_recurrent_loop=in_loop,
                    step_scale_q=Fraction(-1, 32),
                    quant_eta_l2_q=eta_q,
                    ane_dot_bound_q=dot_b,
                    k_acc_dim=k_dim,
                    peel2_enabled=use_peel2,
                    pass0_leak_coeff_q=Fraction(0),
                    claimed_stream_iv=QInterval(Fraction(-2), Fraction(2)),
                    claimed_diff_bound_q=Fraction(1, 8),
                )
            )
        return specs

    ok52, err52, cert52 = verify_dory_52_layer_stack(make_dory52_specs(), max_rank=8)
    require(ok52 and err52 is ZonoCertErr.VALID and cert52["layers_certified"] == 52, f"Dory 52L cert failed: {err52}")

    verify_checker_regressions(make_dory52_specs(), cert52, scaling_ops)

    # B5. 10/10 Adversarial, Forgery, & Cross-Pillar Kill-Gate Suite:
    kills = 0
    # KG1: Disable Peel2 on Dory 52L -> L1.down_proj (64,364.11 > 32,767) caught immediately!
    ok_k, err_k, _ = verify_dory_52_layer_stack(make_dory52_specs(use_peel2=False), max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.CARRIER_OVERFLOW_Q15_16, "KG1 unpeeled down_proj escaped")
    kills += 1

    # KG2: INT4 quantization (eta = 917/5000) -> caught by DeferBad T3 isotropic curvature cone!
    ok_k, err_k, _ = verify_dory_52_layer_stack(make_dory52_specs(eta_q=eta_int4), max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.DEFERBAD_T3_TRIGGER_EXPOSED, "KG2 INT4 DeferBad T3 escaped")
    kills += 1

    # KG3: H_64 + S63 quantization without trellis shaping (eta = 63/625) -> caught by DeferBad T3!
    ok_k, err_k, _ = verify_dory_52_layer_stack(make_dory52_specs(eta_q=eta_s63), max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.DEFERBAD_T3_TRIGGER_EXPOSED, "KG3 S63 DeferBad T3 escaped")
    kills += 1

    # KG4: Inject the reported leak at L11 alone, outside the loop.
    bad_s4 = make_dory52_specs()
    bad_s4[11] = replace(bad_s4[11], pass0_leak_coeff_q=Fraction(2121, 10000))
    ok_k, err_k, detail = verify_dory_52_layer_stack(bad_s4)
    require(not ok_k and err_k is ZonoCertErr.PASS0_LEAKAGE_DETECTED and detail["layer"] == 11,
            "KG4 ridge pass-0 leak escaped")
    kills += 1

    # KG5: Forged tight stream enclosure ([0, 0] instead of actual zonotope interval) -> caught!
    bad_s5 = make_dory52_specs()
    bad_s5[0] = DoryLayerCertSpec(**{**bad_s5[0].__dict__, "claimed_stream_iv": QInterval(Fraction(0), Fraction(0))})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s5, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.ZONOTOPE_ENCLOSURE_UNSOUND, "KG5 forged tight interval escaped")
    kills += 1

    # KG6: Violated skip-seam DiffEdge bound (0 instead of >= |(-1/32)*1 + quant_eps|) -> caught!
    bad_s6 = make_dory52_specs()
    bad_s6[0] = DoryLayerCertSpec(**{**bad_s6[0].__dict__, "claimed_diff_bound_q": Fraction(0)})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s6, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.DIFF_EDGE_VIOLATED, "KG6 DiffEdge breach escaped")
    kills += 1

    # KG7: Dead-branch claim forgery -> caught!
    bad_s7 = make_dory52_specs()
    bad_s7[10] = DoryLayerCertSpec(**{**bad_s7[10].__dict__, "in_dead_branch": True})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s7, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.DEAD_BRANCH_FORGERY, "KG7 dead-branch forgery escaped")
    kills += 1

    # KG8: Duplicate layer node destination -> caught without exception!
    bad_s8 = make_dory52_specs()
    bad_s8[5] = DoryLayerCertSpec(**{**bad_s8[5].__dict__, "layer_idx": 4})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s8, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.DUPLICATE_NODE_DST, "KG8 duplicate layer_idx escaped")
    kills += 1

    # KG9: Live ANE CE3b RNA half-ULP drift trap (dot = 32767 exactly on K=12288 -> +12286/131072 > 32767)!
    bad_s9 = make_dory52_specs()
    bad_s9[1] = DoryLayerCertSpec(**{**bad_s9[1].__dict__, "ane_dot_bound_q": Fraction(32767)})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s9, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.CARRIER_OVERFLOW_Q15_16, "KG9 RNA drift overflow escaped")
    kills += 1

    # KG10: Negative-side Q15.16 symmetric overflow check (dot = 32768 -> lo < -32768)!
    bad_s10 = make_dory52_specs()
    bad_s10[0] = DoryLayerCertSpec(**{**bad_s10[0].__dict__, "ane_dot_bound_q": Fraction(32768)})
    ok_k, err_k, _ = verify_dory_52_layer_stack(bad_s10, max_rank=8)
    require((not ok_k) and err_k is ZonoCertErr.CARRIER_OVERFLOW_Q15_16, "KG10 Q15.16 overflow escaped")
    kills += 1
    require(kills == 10, "expected 10/10 kill gates caught")

    # B6. Three Honest Mathematical Obstructions on Zonotopes (negative controls):
    # O-Z1: Quadratic squaring (relu^2 / QK^T) incurs irreducible Chebyshev error (b-a)^2 / 8 = 4 / 8 = 1/2 on [-1, 1],
    # causing unnormalized quadratic cascades x_{t+1} = (1/2)x_t + (1/2)x_t^2 from [-2, 2] to diverge despite rank=infty!
    z_unit = zono_from_interval(QInterval(Fraction(-1), Fraction(1)), sym_id=1)
    z_sq1 = zono_chebyshev_square(z_unit, fresh_sym=2)
    require(zono_interval(z_sq1) == QInterval(Fraction(0), Fraction(1)), "unit square")
    z_asym = zono_from_interval(QInterval(Fraction(-1), Fraction(2)), sym_id=1)
    z_asym_sq = zono_chebyshev_square(z_asym, fresh_sym=2)
    iv_asym_sq = zono_interval(z_asym_sq)
    require(
        iv_asym_sq == QInterval(Fraction(-5, 4), Fraction(4)),
        f"unexpected Chebyshev square enclosure {iv_asym_sq}",
    )

    # O-Z2: Rank-Starvation Cliff (r < d_corr):
    # Suppose x_0 = sum_{j=1}^{8} (1/8) * eps_j (8 independent correlated channels, total width 2).
    # One residual cancel step y = x_0 - (1/2)*x_0 has true exact width 1 (at r >= 8),
    # whereas condensing x_0 to rank r < 8 BEFORE the skip merge loses (8 - r)/8 of the cancellation,
    # and at r = 0 degenerates identically to O-A's 3x per-layer (3^8 = 6,561x over 8 layers) decoupled box blow-up!
    x_multi = ExactQZonotope(Fraction(0), tuple((j, Fraction(1, 8)) for j in range(1, 9)), Fraction(0))
    widths_by_rank: Dict[int, str] = {}
    for r_cap in (0, 4, 8):
        x_cap, _ = zono_condense(x_multi, max_rank=r_cap)
        y_cap, _ = zono_affine_comb(Fraction(1), x_cap, Fraction(-1, 2), x_cap)
        widths_by_rank[r_cap] = str(qi_width(zono_interval(y_cap)))
    require(
        widths_by_rank[8] == "1" and widths_by_rank[4] == "2" and widths_by_rank[0] == "3",
        f"rank-starvation cliff formula mismatch: {widths_by_rank}",
    )

    # O-Z3: Merged-Weight Quantization Breaks Exact Pass-0 Null-Space Orthogonality:
    # Unmerged factorized adapter u * (v_perp^T x_0) where v_perp = (1, -2) and x_0 = 1*eps_2 + 2*(1/2)*eps_3?
    # Let x_0 = (eps_2, eps_2) along direction (1, 1) and v_perp = (1, -1):
    # Unmerged exact-Q inner product v_perp^T x_0 = 1*eps_2 + (-1)*eps_2 == 0 identically ([0, 0] leak!).
    # Merging delta_W = alpha * u v_perp^T into 4-bit block-quantized W perturbs v_perp by independent quant error
    # dq = (eta_nvfp4, -eta_nvfp4), leaking 2 * eta_nvfp4 > 0 into pass 0!
    eps2 = ExactQZonotope(Fraction(0), ((2, Fraction(1)),), Fraction(0))
    unmerged_p0, _ = zono_affine_comb(Fraction(1), eps2, Fraction(-1), eps2)
    merged_nvfp4_p0, _ = zono_affine_comb(
        Fraction(1) + Fraction(1, 8),
        eps2,
        Fraction(-1) + Fraction(1, 8),
        eps2,
    )
    require(
        zono_interval(unmerged_p0) == QInterval(Fraction(0), Fraction(0))
        and zono_interval(merged_nvfp4_p0) == QInterval(Fraction(-1, 4), Fraction(1, 4)),
        "O-Z3 merged quantization null-space break check failed",
    )

    return {
        "O_A_collapse_k8": f"{blowup_8}x -> 1x",
        "O_A_collapse_k52": f"3^52 ({blowup_52})x -> 1x",
        "O_Lr_ops_r8": scaling_ops,
        "diff_edge_crash_free_regressions": {"infeasible_edge": st_inf, "negative_cycle": st_neg, "feasible": st_ok},
        "dory_52_layer_cert": cert52,
        "kill_gates_caught": f"{kills}/10",
        "honest_obstructions": {
            "O_Z1_chebyshev_sq_on_m1_2": f"[{iv_asym_sq.lo}, {iv_asym_sq.hi}] (exact [0, 4], overshoot -5/4)",
            "O_Z2_rank_cliff_widths_r0_r4_r8": widths_by_rank,
            "O_Z3_unmerged_vs_merged_nvfp4_pass0": "[0, 0] vs [-1/4, 1/4]",
        },
    }


def main() -> int:
    a1 = verify_part_a1_weight_to_wire()
    a2 = verify_part_a2_sm86_smem_swizzle()
    pb = verify_part_b_zonotope_and_dory52()

    payload = {
        "part_a1_tfp6_to_s8_codesign": a1,
        "part_a2_sm86_32bank_swizzle": a2,
        "part_b_exact_q_zonotope_dory52": pb,
    }
    canon = json.dumps(payload, sort_keys=True)
    digest = hashlib.sha256(canon.encode("utf-8")).hexdigest()

    print("TFP6_S8_CODESIGN_AND_ZONOTOPE=PASS")
    print(
        f"PART_A1_ISOLATED_IID_FIXED_BASELINES s8={a1['s8_size']} spares={list(a1['spare_controls'].values())} "
        f"lam_E_star={a1['honest_raw_E_crossover_lam_q']} "
        f"lam4_EDP_s8opt={a1['lam4_dory_l3_EDP']['8w_s8_opt']} "
        f"vs_sgray={a1['lam4_EDP_multipliers_vs_s8_opt']['vs_6w_sgray']}x "
        f"vs_7wBI={a1['lam4_EDP_multipliers_vs_s8_opt']['vs_7w_bi_sgray']}x "
        f"vs_s8lex={a1['lam4_EDP_multipliers_vs_s8_opt']['vs_8w_s8_lex']}x "
        f"vs_fp8={a1['lam4_EDP_multipliers_vs_s8_opt']['vs_8w_fp8_e4m3']}x"
    )
    print(
        f"PART_A2_SMEM_BASE_ZERO v6_soa_256B_m2={a2['WD_CSD_v6_SoA_BMinMax_256B_s64w']['m2_23_31']}w "
        f"(xor2={a2['WD_CSD_v6_SoA_BMinMax_256B_s64w']['xor2']}w) "
        f"tfp6_64x64_m2={a2['TFP6_IH4_64x64_fp32_col_s64w']['m2_23_31']}w "
        f"super1024_m2={a2['TFP6_IH4_16tile_superblock_s1024w']['m2_23_31']}w "
        f"(xor2={a2['TFP6_IH4_16tile_superblock_s1024w']['xor2']}w) "
        f"aos264B_raw={a2['WD_CSD_v6_AoS_packed_264B_s66w']['raw']}w_vs_xor2={a2['WD_CSD_v6_AoS_packed_264B_s66w']['xor2']}w"
    )
    print(
        f"PART_B_ZONOTOPE oa_k8={pb['O_A_collapse_k8']} dory_layers={pb['dory_52_layer_cert']['layers_certified']}/52 "
        f"ops={pb['dory_52_layer_cert']['total_zonotope_ops']} max_q15_16={pb['dory_52_layer_cert']['max_ane_q15_16_acc']} "
        f"t3_margin={pb['dory_52_layer_cert']['max_deferbad_t3_margin']} kill_gates={pb['kill_gates_caught']}"
    )
    print("CHECKER_REGRESSIONS=PASS ops_r8=" + json.dumps(pb["O_Lr_ops_r8"], sort_keys=True))
    print("WIRE_CONTROLS=" + json.dumps(a1["controls"], sort_keys=True))
    print("BANK_BASES=" + json.dumps(a2["base_sweep"], sort_keys=True))
    print(f"PAYLOAD_SHA256={digest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
