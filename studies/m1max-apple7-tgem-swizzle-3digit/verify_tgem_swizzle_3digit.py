#!/usr/bin/env python3
"""
Offline pure-stdlib verifier for Apple7 Metal TGEM 3-Digit SRAM Swizzle Study (v2).
Zero bare asserts, zero external dependencies, 3-mode Python -I parity safe.
Performs:
  1. Exhaustive 32,768-address integer equivalence check (int32 vs ushort shift-sub & mad).
  2. Full 1,048,576-pair (1024 x 1024) conflict sweep across ALL 5 swizzles.
  3. Exact 256-pair 16x512 rect_xor_2r vs swizzle_3d enumeration + base alignment witnesses.
  4. Full validation of ALL 6 data files (700 CSV rows + JSON certs): strict finiteness on every
     numeric field, P6 lock & duty bounds, exact formula recomputation (bandwidth, bytes/core-cyc,
     slowdown, metric_val, per_wave_cyc, speedup, energy), IOReport windows >= 50 ms, physical GPU
     watts, strict Tick-2 SMC PHPC/PMVR sums, 0 functional mismatches, and exact conflict-way
     recomputation (including 8-hop latency variation and offset-averaged rotated ways).
  5. Structural README-to-CSV table parity check (all cells) + prose headline parity check.
  6. SHA256SUMS manifest verification and repo hygiene checks (no host paths, CRLF, or asserts).
"""
import csv
import hashlib
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA = ROOT / "data"


def fail(msg: str) -> None:
    sys.stderr.write(f"FAIL: {msg}\n")
    raise SystemExit(1)


def check(cond: bool, msg: str) -> None:
    if not cond:
        fail(msg)


def finite_pos(raw: str, ctx: str, allow_zero: bool = False) -> float:
    try:
        v = float(raw)
    except (TypeError, ValueError):
        fail(f"Non-numeric field in {ctx}: {raw!r}")
    check(math.isfinite(v), f"Non-finite field in {ctx}: {raw!r}")
    if allow_zero:
        check(v >= 0.0, f"Negative field in {ctx}: {v}")
    else:
        check(v > 0.0, f"Non-positive field in {ctx}: {v}")
    return v


def sha256_file(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def map_swizzle(x: int, mode: str) -> int:
    if mode == "linear":
        return x & 8191
    if mode == "pad_p1":
        r = (x >> 5) & 127
        return (r << 5) + r + (x & 31)
    if mode == "pad_p2":
        r = (x >> 5) & 127
        return (r << 5) + (r << 1) + (x & 31)
    if mode == "pad_p4":
        r = (x >> 5) & 127
        return (r << 5) + (r << 2) + (x & 31)
    xm = x & 8191
    if mode in ("xor_2d", "xor_2d_precomp"):
        return (xm & ~31) | ((xm ^ (xm >> 5)) & 31)
    if mode == "xor_3d":
        return (xm & ~31) | ((xm ^ (xm >> 5) ^ (xm >> 10)) & 31)
    if mode in ("swizzle_3d_int32", "swizzle_3d_u16mad"):
        return (xm & ~31) | ((xm + 23 * (xm >> 5) + 31 * (xm >> 10)) & 31)
    d1 = (xm >> 5) & 31
    d2 = (xm >> 10) & 31
    bank = (xm - ((d1 << 3) + d1) - d2) & 31
    return (xm & ~31) | bank


def bank_ways_pure(fn, stride: int, base: int, lanes: int) -> int:
    counts = [0] * 32
    for lane in range(lanes):
        counts[fn(base + lane * stride)] += 1
    return max(counts)


def sweep_1024x1024_exact(tbl: list[int], check_16: bool = False) -> tuple[int, int, int, int, int, int, int, int]:
    """Exhaustively checks all 1,048,576 (s, b) pairs for s in 1..1024, b in 0..1023."""
    max32 = s32 = b32 = 0
    max16 = s16 = b16 = 0
    max32_b0 = max32_b0_s1023 = 0
    for s in range(1, 1025):
        lim_r = s if s < 1024 else 1024
        step32 = 32 * s
        step16 = 16 * s
        for r in range(lim_r):
            cnt32 = [0] * 32
            if check_16:
                cnt16 = [0] * 32
                for lane in range(16):
                    bk = tbl[(r + lane * s) & 32767]
                    cnt16[bk] += 1
                    cnt32[bk] += 1
                for lane in range(16, 32):
                    cnt32[tbl[(r + lane * s) & 32767]] += 1
                m16 = max(cnt16)
                if m16 > max16 or (m16 == max16 and (s < s16 or (s == s16 and r < b16))):
                    max16, s16, b16 = m16, s, r
            else:
                for lane in range(32):
                    cnt32[tbl[(r + lane * s) & 32767]] += 1
            m32 = max(cnt32)
            if r == 0:
                if m32 > max32_b0:
                    max32_b0 = m32
                if s < 1024 and m32 > max32_b0_s1023:
                    max32_b0_s1023 = m32
            if m32 > max32 or (m32 == max32 and (s < s32 or (s == s32 and r < b32))):
                max32, s32, b32 = m32, s, r
            b = r + s
            while b < 1024:
                prev = b - s
                out_bk = tbl[prev & 32767]
                in_bk = tbl[(prev + step32) & 32767]
                cnt32[out_bk] -= 1
                c_in = cnt32[in_bk] + 1
                cnt32[in_bk] = c_in
                if c_in > max32 or (c_in == max32 and (s < s32 or (s == s32 and b < b32))):
                    max32, s32, b32 = c_in, s, b
                if check_16:
                    in16 = tbl[(prev + step16) & 32767]
                    cnt16[out_bk] -= 1
                    c16 = cnt16[in16] + 1
                    cnt16[in16] = c16
                    if c16 > max16 or (c16 == max16 and (s < s16 or (s == s16 and b < b16))):
                        max16, s16, b16 = c16, s, b
                b += s
    return max32, s32, b32, max16, s16, b16, max32_b0, max32_b0_s1023


def analyze_swizzle_row(mode: str, stride: int, base: int, is_rot: bool) -> tuple[int, int, int, int, int, float, int]:
    def eval_one(b_off: int) -> tuple[int, int, int, int, int]:
        addrs32 = [map_swizzle(b_off + lane * stride, mode) for lane in range(32)]
        c32_raw = [0] * 32
        for a in addrs32:
            c32_raw[a & 31] += 1
        u32 = list(dict.fromkeys(addrs32))
        c32_nb = [0] * 32
        for a in u32:
            c32_nb[a & 31] += 1
        u16 = list(dict.fromkeys(addrs32[:16]))
        c16_nb = [0] * 32
        for a in u16:
            c16_nb[a & 31] += 1
        return len(u32), len(u16), max(c32_raw), max(c32_nb), max(c16_nb)

    u32, u16, w32r, w32n, w16n = eval_one(base)
    if not is_rot:
        return u32, u16, w32r, w32n, w16n, float(w32n), w32n
    is_pre = mode in ("xor_2d_precomp", "swizzle_3d_precomp")
    n_eval = 4 if is_pre else 32
    rot_ways = []
    for idx in range(n_eval):
        s_off = (idx * 32) if is_pre else ((idx // 4) * 128 + (idx % 4) * 32)
        rot_ways.append(eval_one(base + s_off)[3])
    return u32, u16, w32r, w32n, w16n, sum(rot_ways) / float(n_eval), max(rot_ways)


def expected_bank_law_uniq(case_name: str, param0: int) -> int:
    if case_name == "broadcast_all32_same":
        return 1
    if case_name == "pair_8b_diff_4b":
        return 2
    if case_name.startswith("W") and "_bcast" in case_name:
        return param0
    return 32


def fmt_dec(val: float, decimals: int) -> str:
    return f"{val:.{decimals}f}"


def check_cell_fmt(actual: float, cell: str, ctx: str) -> None:
    s = cell.strip().strip("`")
    s = re.sub(r"\s*\([^)]*\)$", "", s)
    s = s.rstrip("x")
    m = re.fullmatch(r"-?\d+(?:\.(\d+))?", s)
    check(m is not None, f"README P_CTW non-numeric cell '{cell}' in {ctx}")
    decs = len(m.group(1)) if m.group(1) else 0
    expected = fmt_dec(actual, decs)
    check(s == expected, f"README P_CTW mismatch in {ctx}: table='{s}' vs csv_rounded='{expected}' (raw={actual})")


def parse_markdown_tables(text: str) -> list[tuple[list[str], list[list[str]]]]:
    lines = text.splitlines()
    tables = []
    i = 0
    while i < len(lines):
        if lines[i].startswith("|") and i + 1 < len(lines) and lines[i + 1].startswith("|") and "---" in lines[i + 1]:
            headers = [c.strip() for c in lines[i].strip().strip("|").split("|")]
            i += 2
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if len(cells) == len(headers):
                    rows.append(cells)
                i += 1
            tables.append((headers, rows))
        else:
            i += 1
    return tables


def main() -> int:
    # 1. Exact pure-integer verification of 3-digit swizzle equivalence over 32,768 addresses
    equiv_mm = 0
    for x in range(32768):
        b_i32 = (x + 23 * (x >> 5) + 31 * (x >> 10)) & 31
        d1 = (x >> 5) & 31
        d2 = (x >> 10) & 31
        b_sub = (x - ((d1 << 3) + d1) - d2) & 31
        b_mad = (x + 23 * d1 + 31 * d2) & 31
        if b_i32 != b_sub or b_i32 != b_mad:
            equiv_mm += 1
    check(equiv_mm == 0, f"Pure integer 3-digit equivalence mismatch: {equiv_mm}")

    fn_3d = lambda x: (x + 23 * (x >> 5) + 31 * (x >> 10)) & 31
    fn_x2 = lambda x: (x ^ (x >> 5)) & 31
    fn_x3 = lambda x: (x ^ (x >> 5) ^ (x >> 10)) & 31
    fn_fib = lambda x: (x + 21 * (x >> 5) + 13 * (x >> 10)) & 31
    fn_p1 = lambda x: (((x >> 5) * 33) + (x & 31)) & 31

    # Row bijectivity & power-of-two base=0 + non-zero base witnesses
    for r in range(32):
        check(len({fn_3d(r * 32 + c) for c in range(32)}) == 32, f"Row {r} not bijective")
    for k in range(11):
        check(bank_ways_pure(fn_3d, 1 << k, 0, 32) == 1, f"3-digit failed power-of-2 stride 2^{k} at base=0")
    check(bank_ways_pure(fn_3d, 1, 1, 32) == 2, "Expected 2-way at (s=1, b=1)")
    check(bank_ways_pure(fn_3d, 64, 64, 32) == 2, "Expected 2-way at (s=64, b=64)")
    s64_1way = sum(1 for b in range(1024) if bank_ways_pure(fn_3d, 64, b, 32) == 1)
    check(s64_1way == 64, f"Expected 64/1024 1-way bases at s=64, got {s64_1way}")

    # 2. Independent EXHAUSTIVE 1024 x 1024 sweep across ALL 5 swizzles (5,242,880 pairs!)
    t3d = [fn_3d(x) for x in range(32768)]
    tx2 = [fn_x2(x) for x in range(32768)]
    tx3 = [fn_x3(x) for x in range(32768)]
    tfib = [fn_fib(x) for x in range(32768)]
    tp1 = [fn_p1(x) for x in range(32768)]

    r3d = sweep_1024x1024_exact(t3d, check_16=True)
    rx2 = sweep_1024x1024_exact(tx2)
    rx3 = sweep_1024x1024_exact(tx3)
    rfib = sweep_1024x1024_exact(tfib)
    rp1 = sweep_1024x1024_exact(tp1)

    check(r3d[:6] == (8, 33, 0, 8, 66, 0), f"3d exhaustive sweep mismatch: {r3d}")
    check(rx2[:3] == (32, 31, 31), f"xor_2d exhaustive sweep mismatch: {rx2}")
    check(rx3[:3] == (32, 31, 31), f"xor_3d exhaustive sweep mismatch: {rx3}")
    check(rfib[:3] == (16, 527, 15) and rfib[6] == 15, f"fib exhaustive sweep mismatch: {rfib}")
    check(rp1[:3] == (32, 31, 31) and rp1[6] == 32 and rp1[7] == 32, f"pad_p1 exhaustive sweep mismatch: {rp1}")

    # Exact 256-pair 16x512 rect_xor_2r vs swizzle_3d enumeration
    rect_min_b, rect_max_w = 32, 0
    d3_min_b, d3_max_w = 32, 0
    for k in range(256):
        cr = [0] * 32
        c3 = [0] * 32
        for lane in range(32):
            row = lane & 15
            col = k * 2 + (lane >> 4)
            cr[(col ^ (row << 1)) & 31] += 1
            c3[fn_3d(row * 512 + col)] += 1
        rect_min_b = min(rect_min_b, sum(1 for v in cr if v))
        rect_max_w = max(rect_max_w, max(cr))
        d3_min_b = min(d3_min_b, sum(1 for v in c3 if v))
        d3_max_w = max(d3_max_w, max(c3))
    check(rect_min_b == 32 and rect_max_w == 1, f"rect_xor_2r 16x512 failed: {rect_min_b}/{rect_max_w}")
    check(d3_min_b == 18 and d3_max_w == 2, f"swizzle_3d 16x512 failed: {d3_min_b}/{d3_max_w}")

    # 3. Verify exact certs JSON
    cert_path = DATA / "tgem_swizzle_exact_certs.json"
    check(cert_path.exists(), f"Missing {cert_path}")
    certs = json.loads(cert_path.read_text(encoding="utf-8"))
    check(certs["schema"] == "apple7_tgem_3digit_swizzle_exact_certs_v2", "Unexpected cert schema")
    check(certs["max_threadgroup_memory_bytes"] == 32768, "Unexpected TGEM ceiling")
    check(certs["pad_p1_16x512_required_bytes"] == 32832 and certs["pad_p1_16x512_exceeds_tgem"] is True,
          "16x512 pad+1 overflow flag mismatch")
    check(certs["equiv_domain_size"] == 32768 and certs["equiv_cpu_mismatches"] == 0 and certs["equiv_gpu_mismatches"] == 0,
          "Equivalence certificate mismatch")
    check(certs["row_bijective_32x32"] is True and certs["pow2_strides_1_to_1024_base0_all_1way"] is True,
          "Bijectivity / base=0 pow2 cert failed")
    check(certs["pow2_unaligned_s1_b1_ways"] == 2 and certs["pow2_s64_b64_ways"] == 2
          and certs["pow2_s64_1way_bases_of_1024"] == 64, "Non-zero base witness mismatch")
    ex = certs["exhaustive_1024x1024"]
    check(ex["swizzle_3d_max_ways_32lane"] == r3d[0] and ex["swizzle_3d_witness_32lane"] == {"stride": r3d[1], "base": r3d[2]},
          "JSON swizzle_3d 32L mismatch")
    check(ex["swizzle_3d_max_ways_16lane"] == r3d[3] and ex["swizzle_3d_witness_16lane"] == {"stride": r3d[4], "base": r3d[5]},
          "JSON swizzle_3d 16L mismatch")
    check(ex["xor_2d_max_ways_32lane"] == rx2[0] and ex["xor_2d_witness_32lane"] == {"stride": rx2[1], "base": rx2[2]},
          "JSON xor_2d mismatch")
    check(ex["xor_3d_max_ways_32lane"] == rx3[0] and ex["xor_3d_witness_32lane"] == {"stride": rx3[1], "base": rx3[2]},
          "JSON xor_3d mismatch")
    check(ex["fib_21_13_max_ways_32lane"] == rfib[0] and ex["fib_21_13_witness_32lane"] == {"stride": rfib[1], "base": rfib[2]}
          and ex["fib_21_13_max_ways_base0"] == rfib[6], "JSON fib mismatch")
    check(ex["pad_p1_max_ways_32lane"] == rp1[0] and ex["pad_p1_witness_32lane"] == {"stride": rp1[1], "base": rp1[2]}
          and ex["pad_p1_max_ways_base0_s1_1023"] == rp1[7] and ex["pad_p1_max_ways_base0_s1_1024"] == rp1[6],
          "JSON pad_p1 mismatch")
    t16 = certs["tile_16x512_col_pair_256_enum"]
    check(t16["rect_xor_2r_min_distinct_banks"] == 32 and t16["rect_xor_2r_max_ways"] == 1
          and t16["swizzle_3d_min_distinct_banks"] == 18 and t16["swizzle_3d_max_ways"] == 2,
          "JSON 16x512 col-pair enum mismatch")
    check(certs["functional_tile_transpose_checks"] == 70
          and certs["functional_tile_transpose_passed"] == 70
          and certs["functional_tile_transpose_mismatches"] == 0,
          "Functional tile check count/mismatches failed")

    # 4. Verify Experiment 1: Confound-Free Apple7 TGEM Bank-Law CSV (ALL 51 rows, full formula recompute!)
    with (DATA / "tgem_bank_law_apple7.csv").open("r", newline="", encoding="utf-8") as fp:
        law_rows = list(csv.DictReader(fp))
    check(len(law_rows) == 51, f"Expected 51 bank-law rows, got {len(law_rows)}")
    law = {}
    ref_base_ns: dict[int, float] = {}
    for r in law_rows:
        cn = r["case_name"]
        check(cn not in law, f"Duplicate bank-law case_name: {cn}")
        law[cn] = r
        eb = int(r["elem_bytes"])
        p0 = int(r["param0"])
        uniq = int(r["uniq_addrs_32"])
        thr = int(r["threads_per_tg"])
        check(eb in (2, 4, 8, 16), f"Unexpected elem_bytes on {cn}: {eb}")
        check(uniq == expected_bank_law_uniq(cn, p0), f"Unique address count mismatch on {cn}: got {uniq}")
        check(thr == (128 if r["category"] == "store_stride_4B" else 256), f"Unexpected threads_per_tg on {cn}")
        med_ns = finite_pos(r["med_gpu_ns"], f"bank_law {cn} med_gpu_ns")
        min_ns = finite_pos(r["min_gpu_ns"], f"bank_law {cn} min_gpu_ns")
        check(med_ns >= min_ns, f"med_gpu_ns < min_gpu_ns on {cn}")
        eff_tbps = finite_pos(r["eff_tbps"], f"bank_law {cn} eff_tbps")
        bcc = finite_pos(r["bytes_per_core_cyc_1296mhz"], f"bank_law {cn} bcc")
        slow = finite_pos(r["slowdown_vs_base"], f"bank_law {cn} slowdown")
        mhz = finite_pos(r["ior_gpuph_mhz"], f"bank_law {cn} mhz")
        duty = finite_pos(r["ior_gpuph_duty"], f"bank_law {cn} duty")
        check(int(r["ior_gpuph_p6_locked"]) == 1 and mhz >= 1285.0 and 0.85 <= duty <= 1.0001,
              f"Bank-law P6/duty invalid on {cn}: mhz={mhz}, duty={duty}")
        exp_tbps = (32768.0 * 512.0 * 4.0 * float(eb) / med_ns) / 1e3
        check(abs(eff_tbps - exp_tbps) <= 6e-4, f"Bank-law eff_tbps mismatch on {cn}: {eff_tbps} vs {exp_tbps:.4f}")
        exp_bcc = (exp_tbps * 1e3) / (32.0 * 1.296)
        check(abs(bcc - exp_bcc) <= 0.02, f"Bank-law bcc mismatch on {cn}: {bcc} vs {exp_bcc:.2f}")
        if cn == "K1_nobcast_32uniq":
            ref_base_ns[4] = med_ns
        elif cn == "u16_s1":
            ref_base_ns[2] = med_ns
        elif cn == "u64_s1":
            ref_base_ns[8] = med_ns
        elif cn == "u128_s1":
            ref_base_ns[16] = med_ns
        exp_slow = med_ns / ref_base_ns[eb]
        check(abs(slow - exp_slow) <= 2e-3, f"Bank-law slowdown mismatch on {cn}: {slow} vs {exp_slow:.3f}")

    k1_ns = float(law["K1_nobcast_32uniq"]["med_gpu_ns"])
    k2_ns = float(law["K2_nobcast_32uniq"]["med_gpu_ns"])
    k4_ns = float(law["K4_nobcast_32uniq"]["med_gpu_ns"])
    k8_ns = float(law["K8_nobcast_32uniq"]["med_gpu_ns"])
    k16_ns = float(law["K16_nobcast_32uniq"]["med_gpu_ns"])
    k32_ns = float(law["K32_nobcast_32uniq"]["med_gpu_ns"])
    u32_s4_ns = float(law["u32_s4"]["med_gpu_ns"])
    u32_s8_ns = float(law["u32_s8"]["med_gpu_ns"])
    u32_s16_ns = float(law["u32_s16"]["med_gpu_ns"])
    check(k2_ns <= k1_ns * 1.10, f"Expected K2 adjacent <= 1.10x K1: {k2_ns} vs {k1_ns}")
    check(k4_ns >= k1_ns * 1.60 and u32_s4_ns < k4_ns * 0.90, "Expected spaced u32_s4 faster than adjacent K4")
    check(u32_s8_ns < k8_ns * 0.90 and u32_s16_ns < k16_ns * 0.95, "Expected spaced u32_s8/s16 faster than K8/K16")
    check(k32_ns >= k16_ns * 1.50, f"Expected K32 >= 1.50x K16: {k32_ns} vs {k16_ns}")
    ilp_same = float(law["ilp4_same_bank0_scalar"]["med_gpu_ns"])
    ilp_disj = float(law["ilp4_disjoint_4_scalar"]["med_gpu_ns"])
    ilp_vec4 = float(law["ilp4_contig_vec4_merged"]["med_gpu_ns"])
    check(ilp_same >= ilp_disj * 2.80, f"Matched-scalar ILP-4 disjoint overlap < 2.8x: {ilp_same} vs {ilp_disj}")
    check(abs(ilp_disj - ilp_vec4) / ilp_vec4 <= 0.05,
          f"Non-contiguous scalar ILP-4 diverged from vec4 control: {ilp_disj} vs {ilp_vec4}")
    st_1 = float(law["store_u32_s1_racefree"]["med_gpu_ns"])
    st_32 = float(law["store_u32_s32_racefree"]["med_gpu_ns"])
    check(st_32 >= st_1 * 5.0, f"Race-free store conflict check failed: {st_32} vs {st_1}")

    # 5. Verify Experiment 2: 11-Swizzle Grid CSV (ALL 473 rows, full finiteness + formula recompute!)
    with (DATA / "tgem_swizzle_grid.csv").open("r", newline="", encoding="utf-8") as fp:
        grid_rows = list(csv.DictReader(fp))
    check(len(grid_rows) == 473, f"Expected 473 swizzle grid rows, got {len(grid_rows)}")
    gmap = {}
    graw = {}
    unm_bytes = 128.0 * 256.0 * 1024.0 * 4.0 * 4.0
    for r in grid_rows:
        reg, sw, stride = r["regime"], r["swizzle"], int(r["stride"])
        key = (reg, sw, stride)
        check(key not in gmap, f"Duplicate grid row {key}")
        med_ns = finite_pos(r["med_gpu_ns"], f"grid {key} med_gpu_ns")
        min_ns = finite_pos(r["min_gpu_ns"], f"grid {key} min_gpu_ns")
        check(med_ns >= min_ns, f"grid med_gpu_ns < min_gpu_ns on {key}")
        mval = finite_pos(r["metric_val"], f"grid {key} metric_val")
        pwc = finite_pos(r["per_wave_cyc_1296mhz"], f"grid {key} per_wave_cyc", allow_zero=True)
        mhz = finite_pos(r["ior_gpuph_mhz"], f"grid {key} mhz")
        duty = finite_pos(r["ior_gpuph_duty"], f"grid {key} duty")
        check(int(r["ior_gpuph_p6_locked"]) == 1 and mhz >= 1285.0 and 0.85 <= duty <= 1.0001,
              f"Swizzle grid P6/duty invalid on {key}")
        if reg in ("tput_repeat_ilp4", "tput_ilp4_rot"):
            exp_m = (unm_bytes / med_ns) / 1e3
            check(abs(mval - exp_m) <= 6e-4, f"Grid TB/s formula mismatch on {key}: {mval} vs {exp_m:.4f}")
            check(pwc == 0.0, f"Unexpected per_wave_cyc on throughput row {key}")
        elif reg == "lat_dep_adv8":
            exp_m = med_ns / 8192.0
            check(abs(mval - exp_m) <= 6e-4, f"Grid lat ns formula mismatch on {key}: {mval} vs {exp_m:.4f}")
            exp_pwc = (exp_m / 4.0) * 1.296
            check(abs(pwc - exp_pwc) <= 0.02, f"Grid per_wave_cyc mismatch on {key}: {pwc} vs {exp_pwc:.2f}")
        else:
            fail(f"Unknown grid regime {reg}")
        u32, u16, w32r, w32n, w16n, avg_rot, max_rot = analyze_swizzle_row(
            sw, stride, int(r["base_off"]), reg == "tput_ilp4_rot"
        )
        check((u32, u16, w32r, w32n, w16n) == (
            int(r["uniq_addrs_32"]), int(r["uniq_addrs_16"]),
            int(r["ways_32_raw"]), int(r["ways_32_nobcast"]), int(r["ways_16_nobcast"]),
        ), f"Conflict analytics mismatch on {key}")
        avg_rot_csv = finite_pos(r["avg_ways_32_rot"], f"grid {key} avg_ways_32_rot")
        check(abs(avg_rot_csv - avg_rot) <= 0.0051 and int(r["max_ways_32_rot"]) == max_rot,
              f"Rotated conflict analytics mismatch on {key}")
        gmap[key] = mval
        graw[key] = r

    # Verify exact count (6/187) of lat_dep_adv8 rows whose conflict ways vary across 8 hops
    vary_count = 0
    for r in grid_rows:
        if r["regime"] == "lat_dep_adv8":
            sw, s = r["swizzle"], int(r["stride"])
            hops = []
            for st in range(8):
                if sw in ("xor_2d_precomp", "swizzle_3d_precomp"):
                    addrs = list(dict.fromkeys((map_swizzle(l * s, sw) + (st << 10)) & 8191 for l in range(32)))
                else:
                    addrs = list(dict.fromkeys(map_swizzle(l * s + (st << 10), sw) for l in range(32)))
                c = [0] * 32
                for a in addrs:
                    c[a & 31] += 1
                hops.append(max(c))
            if len(set(hops)) > 1:
                vary_count += 1
    check(vary_count == 6, f"Expected 6 varying lat_dep_adv8 rows, got {vary_count}")

    check(gmap[("tput_repeat_ilp4", "swizzle_3d_u16sub", 1)] > gmap[("tput_repeat_ilp4", "swizzle_3d_int32", 1)],
          "Expected u16sub > int32 at s=1")
    check(gmap[("tput_repeat_ilp4", "swizzle_3d_u16sub", 1)] > gmap[("tput_repeat_ilp4", "swizzle_3d_u16mad", 1)],
          "Expected u16sub > u16mad at s=1")
    check(gmap[("lat_dep_adv8", "swizzle_3d_precomp", 1)] < gmap[("lat_dep_adv8", "swizzle_3d_u16sub", 1)]
          < gmap[("lat_dep_adv8", "swizzle_3d_int32", 1)], "Expected latency ordering precomp < u16sub < int32")
    for s in (31, 33, 66, 256, 512, 1024):
        check(gmap[("tput_repeat_ilp4", "swizzle_3d_precomp", s)] > gmap[("tput_repeat_ilp4", "xor_2d_precomp", s)],
              f"Expected symmetric swizzle_3d_precomp > xor_2d_precomp at s={s}")

    # 6. Verify silic0n#12 AoS vs SoA CSV (ALL 64 rows, exact recompute + cross-check with grid!)
    with (DATA / "tgem_silic0n12_aos_soa.csv").open("r", newline="", encoding="utf-8") as fp:
        s12_rows = list(csv.DictReader(fp))
    check(len(s12_rows) == 64, f"Expected 64 silic0n#12 rows, got {len(s12_rows)}")
    s12 = {}
    for r in s12_rows:
        reg, lay, sw = r["regime"], r["layout_name"], r["swizzle"]
        key = (reg, lay, sw)
        check(key not in s12, f"Duplicate silic0n#12 row {key}")
        ws = int(r["word_stride"])
        check(int(r["byte_stride"]) == ws * 4, f"byte_stride mismatch on {key}")
        med_ns = finite_pos(r["med_gpu_ns"], f"s12 {key} med_gpu_ns")
        mval = finite_pos(r["metric_val"], f"s12 {key} metric_val")
        ratio = finite_pos(r["ratio_vs_linear"], f"s12 {key} ratio_vs_linear")
        mhz = finite_pos(r["ior_gpuph_mhz"], f"s12 {key} mhz")
        check(int(r["ior_gpuph_p6_locked"]) == 1 and mhz >= 1285.0, f"silic0n#12 P6 unlocked on {key}")
        gr = graw[(reg, sw, ws)]
        check(abs(med_ns - float(gr["med_gpu_ns"])) <= 0.11 and abs(mval - float(gr["metric_val"])) <= 1e-4,
              f"silic0n#12 row diverged from grid CSV on {key}")
        s12[key] = r
    for r in s12_rows:
        reg, lay, sw = r["regime"], r["layout_name"], r["swizzle"]
        lin_ns = float(s12[(reg, lay, "linear")]["med_gpu_ns"])
        cur_ns = float(r["med_gpu_ns"])
        exp_rat = lin_ns / cur_ns
        check(abs(float(r["ratio_vs_linear"]) - exp_rat) <= 6e-4,
              f"silic0n#12 ratio mismatch on {(reg, lay, sw)}: {r['ratio_vs_linear']} vs {exp_rat:.4f}")
    for lay in ("aos_264B_s66", "ctrl_132B_s33"):
        lin_bw = float(s12[("tput_repeat_ilp4", lay, "linear")]["metric_val"])
        for sw in ("xor_2d", "xor_3d", "swizzle_3d_int32", "swizzle_3d_u16sub", "swizzle_3d_u16mad",
                   "xor_2d_precomp", "swizzle_3d_precomp"):
            check(float(s12[("tput_repeat_ilp4", lay, sw)]["metric_val"]) < lin_bw * 0.50,
                  f"Expected raw linear to beat {sw} by >2x on {lay}")

    # 7. Verify Experiment 3A: Functional Multi-Round Tile Kernels CSV (ALL 47 rows, full recompute!)
    with (DATA / "tgem_tile_kernels.csv").open("r", newline="", encoding="utf-8") as fp:
        tile_rows = list(csv.DictReader(fp))
    check(len(tile_rows) == 47, f"Expected 47 tile kernel rows, got {len(tile_rows)}")
    tmap = {}
    smc_valid_cnt = 0
    min_ior_win = 1e9
    max_ior_win = 0.0
    for r in tile_rows:
        key = (r["tile_kernel"], r["swizzle"])
        check(key not in tmap, f"Duplicate tile kernel row {key}")
        check(int(r["func_mismatches"]) == 0, f"Functional mismatch on {key}")
        check(int(r["func_tiles_checked"]) == int(r["n_tiles"]), f"Incomplete tile check on {key}")
        check(int(r["metal_alloc_tgem_bytes"]) >= int(r["logical_tgem_bytes"])
              and int(r["metal_alloc_tgem_bytes"]) % 16 == 0, f"Bad dynamic TGEM alloc on {key}")
        med_us = finite_pos(r["med_gpu_us"], f"tile {key} med_gpu_us")
        min_us = finite_pos(r["min_gpu_us"], f"tile {key} min_gpu_us")
        check(med_us >= min_us, f"tile med_gpu_us < min_gpu_us on {key}")
        eff_tbps = finite_pos(r["eff_tgem_tbps"], f"tile {key} eff_tgem_tbps")
        spdup = finite_pos(r["speedup_vs_linear"], f"tile {key} speedup_vs_linear")
        win_ms = finite_pos(r["ior_window_ms"], f"tile {key} ior_window_ms")
        gpu_w = finite_pos(r["ior_gpu_avg_w"], f"tile {key} ior_gpu_avg_w")
        gpu_mj = finite_pos(r["ior_gpu_mj_per_dispatch"], f"tile {key} ior_gpu_mj_per_dispatch")
        mhz = finite_pos(r["ior_gpuph_mhz"], f"tile {key} mhz")
        duty = finite_pos(r["ior_gpuph_duty"], f"tile {key} duty")
        check(int(r["ior_gpuph_p6_locked"]) == 1 and mhz >= 1285.0 and 0.85 <= duty <= 1.0001,
              f"Tile P6/duty invalid on {key}")
        min_ior_win = min(min_ior_win, win_ms)
        max_ior_win = max(max_ior_win, win_ms)
        check(win_ms >= 50.0, f"IOReport window < 50 ms on {key}: {win_ms} ms")
        check(5.0 <= gpu_w <= 65.0, f"Unphysical IOReport GPU watts on {key}: {gpu_w} W")
        exp_tbps = (2.0 * float(r["rounds"]) * float(r["n_tiles"]) * float(r["rows"]) * float(r["cols"]) * 4.0) / (med_us * 1e-6) / 1e12
        check(abs(eff_tbps - exp_tbps) <= 1e-3, f"Tile eff_tgem_tbps mismatch on {key}: {eff_tbps} vs {exp_tbps:.4f}")
        exp_mj = gpu_w * win_ms / 50.0
        check(abs(gpu_mj - exp_mj) <= max(0.05, 0.005 * exp_mj),
              f"Tile IOReport mJ mismatch on {key}: {gpu_mj} vs {exp_mj:.4f}")
        phpc = finite_pos(r["smc_phpc_w"], f"tile {key} phpc", allow_zero=True)
        pmvr = finite_pos(r["smc_pmvr_w"], f"tile {key} pmvr", allow_zero=True)
        soc = finite_pos(r["smc_soc_w"], f"tile {key} soc", allow_zero=True)
        soc_mj = finite_pos(r["smc_soc_mj_per_dispatch"], f"tile {key} soc_mj", allow_zero=True)
        if int(r["smc_valid"]) == 1:
            smc_valid_cnt += 1
            check(phpc > 0.0 and pmvr > 0.0, f"Non-positive SMC rail on {key}: phpc={phpc}, pmvr={pmvr}")
            check(abs((phpc + pmvr) - soc) <= 0.01, f"SMC sum mismatch on {key}")
            check(abs(soc * med_us * 1e-3 - soc_mj) <= 0.02, f"SMC mJ mismatch on {key}")
        else:
            check(phpc == 0.0 and pmvr == 0.0 and soc == 0.0 and soc_mj == 0.0, f"Non-zero SMC fields when smc_valid=0 on {key}")
        tmap[key] = r
    check(smc_valid_cnt == 12, f"Expected 12 strict Tick-2 SMC rows, got {smc_valid_cnt}")
    for r in tile_rows:
        tk, sw = r["tile_kernel"], r["swizzle"]
        exp_sp = float(tmap[(tk, "linear")]["med_gpu_us"]) / float(r["med_gpu_us"])
        check(abs(float(r["speedup_vs_linear"]) - exp_sp) <= 1e-3,
              f"Tile speedup mismatch on {(tk, sw)}: {r['speedup_vs_linear']} vs {exp_sp:.4f}")

    t512 = [r for r in tile_rows if r["tile_kernel"] == "tile_16x512_32kb"]
    check(len(t512) == 11 and all(int(r["metal_alloc_tgem_bytes"]) == 32768 for r in t512),
          "tile_16x512_32kb must have 11 zero-byte arms at exact 32768 B")
    check(float(tmap[("tile_16x512_32kb", "swizzle_3d_precomp")]["med_gpu_us"])
          < float(tmap[("tile_16x512_32kb", "rect_xor_2r")]["med_gpu_us"])
          < float(tmap[("tile_16x512_32kb", "xor_2d")]["med_gpu_us"]),
          "Unexpected steady-state ordering on 16x512")

    # 8. Verify Experiment 3B: Reuse-Distance Sweep CSV (ALL 65 rows, full finiteness + recompute!)
    with (DATA / "tgem_reuse_sweep.csv").open("r", newline="", encoding="utf-8") as fp:
        reuse_rows = list(csv.DictReader(fp))
    check(len(reuse_rows) == 65, f"Expected 65 reuse sweep rows, got {len(reuse_rows)}")
    rmap = {}
    for r in reuse_rows:
        key = (r["tile_kernel"], int(r["rounds"]), r["swizzle"])
        check(key not in rmap, f"Duplicate reuse row {key}")
        check(int(r["func_mismatches"]) == 0, f"Reuse sweep mismatch on {key}")
        med_us = finite_pos(r["med_gpu_us"], f"reuse {key} med_gpu_us")
        min_us = finite_pos(r["min_gpu_us"], f"reuse {key} min_gpu_us")
        check(med_us >= min_us, f"reuse med_gpu_us < min_gpu_us on {key}")
        finite_pos(r["speedup_vs_linear"], f"reuse {key} speedup_vs_linear")
        mhz = finite_pos(r["ior_gpuph_mhz"], f"reuse {key} mhz")
        check(int(r["ior_gpuph_p6_locked"]) == 1 and mhz >= 1285.0, f"Reuse sweep P6 unlocked on {key}")
        rmap[key] = r
    for r in reuse_rows:
        tk, rds, sw = r["tile_kernel"], int(r["rounds"]), r["swizzle"]
        exp_sp = float(rmap[(tk, rds, "linear")]["med_gpu_us"]) / float(r["med_gpu_us"])
        check(abs(float(r["speedup_vs_linear"]) - exp_sp) <= 1e-3,
              f"Reuse speedup mismatch on {(tk, rds, sw)}: {r['speedup_vs_linear']} vs {exp_sp:.4f}")
    for rds in (2, 4):
        check(float(rmap[("tile_16x512_32kb", rds, "rect_xor_2r")]["med_gpu_us"])
              < float(rmap[("tile_16x512_32kb", rds, "swizzle_3d_precomp")]["med_gpu_us"]),
              f"Expected rect_xor_2r faster than swizzle_3d_precomp at rounds={rds}")
    for rds in (8, 32):
        check(float(rmap[("tile_16x512_32kb", rds, "swizzle_3d_precomp")]["med_gpu_us"])
              < float(rmap[("tile_16x512_32kb", rds, "rect_xor_2r")]["med_gpu_us"]),
              f"Expected swizzle_3d_precomp faster than rect_xor_2r at rounds={rds}")

    # 9. Structural P_CTW README-to-CSV table + prose headline parity check!
    readme = ROOT / "README.md"
    check(readme.exists(), "Missing README.md")
    rtxt = readme.read_text(encoding="utf-8")
    tables = parse_markdown_tables(rtxt)
    check(len(tables) == 4, f"Expected 4 markdown tables in README.md, found {len(tables)}")
    checked_cells = 0

    for row in tables[0][1]:
        cat, cn = row[0].strip("`"), row[1].strip("`")
        check(cn in law and law[cn]["category"] == cat, f"README Table 0 unknown row {cat}/{cn}")
        r = law[cn]
        check(int(row[2]) == int(r["uniq_addrs_32"]), f"README T0 uniq mismatch on {cn}")
        check_cell_fmt(float(r["med_gpu_ns"]) / 1e3, row[3], f"T0 {cn} med_us")
        check_cell_fmt(float(r["slowdown_vs_base"]), row[4], f"T0 {cn} slowdown")
        check_cell_fmt(float(r["eff_tbps"]), row[5], f"T0 {cn} eff_tbps")
        check_cell_fmt(float(r["bytes_per_core_cyc_1296mhz"]), row[6], f"T0 {cn} b_per_cc")
        checked_cells += 5

    for row in tables[1][1]:
        lay, sw = row[0].strip("`"), row[2].strip("`")
        rt = s12[("tput_repeat_ilp4", lay, sw)]
        rl = s12[("lat_dep_adv8", lay, sw)]
        check(int(row[3]) == int(rt["ways_32_nobcast"]), f"README T1 ways mismatch on {lay}/{sw}")
        check_cell_fmt(float(rt["metric_val"]), row[4], f"T1 {lay}/{sw} tput")
        check_cell_fmt(float(rt["ratio_vs_linear"]), row[5], f"T1 {lay}/{sw} tput_ratio")
        check_cell_fmt(float(rl["metric_val"]), row[6], f"T1 {lay}/{sw} lat")
        check_cell_fmt(float(rl["ratio_vs_linear"]), row[7], f"T1 {lay}/{sw} lat_ratio")
        checked_cells += 5

    for row in tables[2][1]:
        tk, sw = row[0].strip("`"), row[1].strip("`")
        r = tmap[(tk, sw)]
        check(int(row[2]) == int(r["metal_alloc_tgem_bytes"]), f"README T2 alloc mismatch on {tk}/{sw}")
        check(int(row[3]) == int(r["pso_max_threads_per_tg"]), f"README T2 maxT mismatch on {tk}/{sw}")
        check_cell_fmt(float(r["med_gpu_us"]), row[4], f"T2 {tk}/{sw} med_us")
        check_cell_fmt(float(r["speedup_vs_linear"]), row[5], f"T2 {tk}/{sw} speedup")
        check_cell_fmt(float(r["eff_tgem_tbps"]), row[6], f"T2 {tk}/{sw} eff_tbps")
        check_cell_fmt(float(r["ior_window_ms"]), row[7], f"T2 {tk}/{sw} ior_win")
        check_cell_fmt(float(r["ior_gpu_mj_per_dispatch"]), row[8], f"T2 {tk}/{sw} ior_mj")
        if row[9].strip() != "-":
            check(int(r["smc_valid"]) == 1, f"README T2 cites SMC where smc_valid=0 on {tk}/{sw}")
            check_cell_fmt(float(r["smc_soc_mj_per_dispatch"]), row[9], f"T2 {tk}/{sw} smc_mj")
        checked_cells += 8

    for row in tables[3][1]:
        tk, rds = row[0].strip("`"), int(row[1])
        sw_cols = ["linear", "xor_2d", "xor_2d_precomp", "swizzle_3d_u16sub", "swizzle_3d_precomp"]
        for idx, sw in enumerate(sw_cols):
            check_cell_fmt(float(rmap[(tk, rds, sw)]["med_gpu_us"]), row[2 + idx], f"T3 {tk} r={rds} {sw}")
        last_sw = "pad_p1" if tk == "tile_32x128_attn" else "rect_xor_2r"
        check_cell_fmt(float(rmap[(tk, rds, last_sw)]["med_gpu_us"]), row[7], f"T3 {tk} r={rds} {last_sw}")
        checked_cells += 6

    # Prose headline P_CTW verification (ensures narrative ratios match exact CSVs!)
    prose_checks = [
        f"run `{ilp_same / ilp_disj:.2f}x` faster",
        f"(`{ilp_disj / 1e3:.1f} us` vs `{ilp_same / 1e3:.1f} us`)",
        f"control (`{ilp_vec4 / 1e3:.1f} us`)",
        f"2-way costs `{k2_ns / k1_ns:.2f}x` (`{k2_ns / 1e3:.1f} us` vs `{k1_ns / 1e3:.1f} us`",
        f"`{k4_ns / k1_ns:.2f}x` (`{k4_ns / 1e3:.1f} us`, 4-way)",
        f"`{k8_ns / k1_ns:.2f}x` (`{k8_ns / 1e3:.1f} us`, 8-way)",
        f"`{k16_ns / k1_ns:.2f}x` (`{k16_ns / 1e3:.1f} us`, 16-way)",
        f"`{k32_ns / k1_ns:.2f}x` (`{k32_ns / 1e3:.1f} us`, 32-way)",
        f"4-way (`{u32_s4_ns / 1e3:.1f} us`, `{u32_s4_ns / k1_ns:.2f}x`)",
        f"8-way (`{u32_s8_ns / 1e3:.1f} us`, `{u32_s8_ns / k1_ns:.2f}x`)",
        f"16-way (`{u32_s16_ns / 1e3:.1f} us`, `{u32_s16_ns / k1_ns:.2f}x`)",
        f"take `{(1.0 - u32_s16_ns / k16_ns) * 100.0:.1f}%–{(1.0 - u32_s4_ns / k4_ns) * 100.0:.1f}%` lower time",
        f"step ratios are `{k8_ns / k4_ns:.2f}x`, `{k16_ns / k8_ns:.2f}x`, and `{k32_ns / k16_ns:.2f}x`",
        f"bursts of `{min_ior_win:.2f}–{max_ior_win:.2f} ms`",
        f"degrades throughput by `{float(s12[('tput_repeat_ilp4', 'aos_264B_s66', 'linear')]['metric_val']) / float(s12[('tput_repeat_ilp4', 'aos_264B_s66', 'swizzle_3d_u16sub')]['metric_val']):.2f}x` to `{float(s12[('tput_repeat_ilp4', 'aos_264B_s66', 'linear')]['metric_val']) / float(s12[('tput_repeat_ilp4', 'aos_264B_s66', 'xor_3d')]['metric_val']):.2f}x`",
        f"unhoisted at `{float(tmap[('tile_16x512_32kb', 'rect_xor_2r')]['med_gpu_us']):.1f} us` (`{float(tmap[('tile_16x512_32kb', 'rect_xor_2r')]['speedup_vs_linear']):.2f}x` vs linear, `{float(tmap[('tile_16x512_32kb', 'xor_2d')]['med_gpu_us']) / float(tmap[('tile_16x512_32kb', 'rect_xor_2r')]['med_gpu_us']):.2f}x`",
        f"`rounds = 2` (`{float(rmap[('tile_16x512_32kb', 2, 'rect_xor_2r')]['speedup_vs_linear']):.2f}x`) and `rounds = 4` (`{float(rmap[('tile_16x512_32kb', 4, 'rect_xor_2r')]['speedup_vs_linear']):.2f}x`)",
        f"`rounds = 8` (`{float(rmap[('tile_16x512_32kb', 8, 'swizzle_3d_precomp')]['speedup_vs_linear']):.2f}x` vs `{float(rmap[('tile_16x512_32kb', 8, 'rect_xor_2r')]['speedup_vs_linear']):.2f}x`)",
        f"reaches `{float(tmap[('tile_16x512_32kb', 'swizzle_3d_precomp')]['speedup_vs_linear']):.2f}x` at `rounds = 513`",
    ]
    for phrase in prose_checks:
        check(phrase in rtxt, f"README prose P_CTW missing or drifted: {phrase!r}")

    # 10. Verify SHA256SUMS (all 11 study files, zero unmanifested files)
    sums_path = ROOT / "SHA256SUMS"
    if sums_path.exists():
        lines = [ln.strip() for ln in sums_path.read_text(encoding="utf-8").splitlines() if ln.strip()]
        check(len(lines) == 11, f"Expected 11 SHA256SUMS entries, got {len(lines)}")
        manifest_rels = set()
        for ln in lines:
            parts = ln.split()
            check(len(parts) == 2, f"Malformed SHA256SUMS line: {ln}")
            digest, rel = parts
            target = ROOT / rel
            check(target.exists(), f"Missing file in SHA256SUMS: {rel}")
            check(sha256_file(target) == digest, f"SHA256 mismatch for {rel}")
            manifest_rels.add(rel)
        actual_rels = {
            str(p.relative_to(ROOT)).replace("\\", "/")
            for p in ROOT.rglob("*")
            if p.is_file() and p.name != "SHA256SUMS" and "__pycache__" not in p.parts
        }
        check(actual_rels == manifest_rels, f"Unmanifested/extra files in study dir: {actual_rels ^ manifest_rels}")

    # 11. Repo hygiene: zero binaries (Mach-O/ELF), zero host-home path leaks, zero CRLF, zero bare asserts
    bad_mac = "/" + "Users" + "/"
    bad_lin = "/" + "home" + "/"
    bin_magics = (b"\x7fELF", b"\xcf\xfa\xed\xfe", b"\xfe\xed\xfa\xcf", b"\xce\xfa\xed\xfe", b"\xfe\xed\xfa\xce", b"\xca\xfe\xba\xbe")
    for p in ROOT.rglob("*"):
        if p.is_file() and "__pycache__" not in p.parts:
            raw = p.read_bytes()
            check(not raw.startswith(bin_magics), f"Binary executable detected in {p.relative_to(ROOT)}")
            check(b"\r\n" not in raw, f"CRLF detected in {p.relative_to(ROOT)}")
            txt = raw.decode("utf-8", errors="ignore")
            check(bad_mac not in txt and bad_lin not in txt, f"Host path leak in {p.relative_to(ROOT)}")
    self_txt = Path(__file__).read_text(encoding="utf-8")
    check(re.search(r"^\s*assert\b", self_txt, flags=re.M) is None, "Bare assert found in verifier")

    summary = {
        "status": "PASS",
        "equiv_32768_mismatches": 0,
        "exhaustive_1024x1024_verified": {
            "swizzle_3d": {"lanes_32": r3d[0], "witness_32": [r3d[1], r3d[2]], "lanes_16": r3d[3], "witness_16": [r3d[4], r3d[5]]},
            "fib_21_13": {"lanes_32": rfib[0], "witness_32": [rfib[1], rfib[2]], "base0": rfib[6]},
            "pad_p1": {"lanes_32": rp1[0], "witness_32": [rp1[1], rp1[2]], "base0": rp1[6]},
            "xor_2d": {"lanes_32": rx2[0], "witness_32": [rx2[1], rx2[2]]},
            "xor_3d": {"lanes_32": rx3[0], "witness_32": [rx3[1], rx3[2]]},
        },
        "lat_dep_adv8_varying_rows": vary_count,
        "total_csv_rows_p6_locked": f"{len(law_rows)+len(grid_rows)+len(s12_rows)+len(tile_rows)+len(reuse_rows)}/700",
        "min_tile_ior_window_ms": round(min_ior_win, 2),
        "tick2_smc_rows": smc_valid_cnt,
        "readme_table_cells_verified": checked_cells,
        "readme_prose_checks_verified": len(prose_checks),
        "ilp4_scalar_disjoint_speedup": round(ilp_same / ilp_disj, 3),
    }
    print(json.dumps(summary, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
