#!/usr/bin/env python3
"""Standalone Exact-Fraction Verifier, Counterfactual-Harness 4-Gate Grader & Canonical README
Generator for Track S1-B: Exact Walsh-Hadamard l_inf-Box Maximin Phase Transition (m = 5 -> 7)
and Signed int8 ([-128, 127]^256) IEEE-754 RNE Collision vs H13 ANE RNA Recovery.

Zero external dependencies (Python stdlib only; identical across -I -B, -I -O -B, -I -B -W error).
Zero binary floats anywhere in this script (enforced via AST check: zero float literals & zero float() calls).
Implements:
  - Independent exact-integer & exact-Fraction verification of all Track S1-B theorems & certificates:
      * m = 1, 3, 5 exactness (1, 2, 4) + m = 5 15-flat minimizer 0x1b3c00e8 (all 31 nonzero directions)
      * m = 7 Boolean ceiling 8 + exact 44-orbit primal/dual LP 2704/327 + analytic < 513/47 inequalities
      * m = 9 solver-free 8-orbit X^7 mod (X^9 + X^4 + 1) two-valued {+58 (292x), -70 (220x)} primal/dual 58/3
      * Signed int8 B = 125 & B = 126 exact RNE 256/256 collision + RNA 0-side-bit recovery on H_256 & H_256 x bent4
      * B = 94 negative-control RNE separation (110/256) & unrestricted single-endpoint min 2,103,301
  - Strict CSV / duplicate-key-rejecting JSON parsing + unique ordered frame-key enforcement (70 frames)
  - Full-row pinning across all 21 engine rows and all 49 witness rows (including p=0 and p=-17 boundaries)
  - Lean 4.36.0 pure-Init source & exact unique ordered Check.lean axiom receipt audit
  - Grader-authored exact-Fraction counterfactual_harness.verdict.v1 generation & Newton-root grading
  - Aletheia PR #171-#175 controls: 60 kind-pinned planted faults, transitive constant digest pinning,
    AST bare-assert + zero-float hygiene scan, bidirectional manifest completeness, and witness swaps
  - Exact raw-byte canonical README.md generation & verification (rejecting CRLF/U+2028/U+2029)
"""

from __future__ import annotations

import argparse
import ast
import csv
from fractions import Fraction
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile
from typing import Any, Callable, Dict, List, Sequence, Tuple

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
STUDY_ROOT = HERE.parent

# ============================================================================
# Transitive Constant Digest Pin (#172) — pins core math & threshold constants
# ============================================================================
PINNED_CONSTANTS: Dict[str, Any] = {
    "N": 256,
    "S": 1024,
    "t_fp16": 11,
    "gauges_all": [0, -1, -2, -8, -15, -16, -17],
    "gauges_lossless": [-16, -15, -8, -2, -1],
    "m1_exact": "1",
    "m3_exact": "2",
    "m5_exact": "4",
    "m5_min_affine_3flats": 15,
    "m7_bool_exact": "8",
    "m7_cont_lower": "2704/327",
    "m7_cont_upper_strict": "513/47",
    "m9_cont_lower": "58/3",
    "m9_pos58_count": 292,
    "m9_neg70_count": 220,
    "box_min_lower": 95,
    "box_min_upper": 125,
    "b125_norm_sq_c0": 2675905,
    "b125_norm_sq_c1": 2676321,
    "b126_norm_sq_c0": 2719529,
    "b126_norm_sq_c1": 2719961,
    "b94_norm_sq_c0": 1493281,
    "b94_norm_sq_c1": 1493593,
    "unrestricted_min_endpoint_sq": 2103301,
    "expected_7gauge_rows": 21,
    "expected_witness_rows": 49,
    "expected_total_frames": 70,
    "verdict_eps": "1/20",
    "max_decoy_ratio": "1/100",
    "equivariance_required": ["negation", "char_mod", "xor_shift", "even_shift", "gauge_shift"],
    "equivariance_max_drop": "0",
    "positive_control_min": "1",
}
PINNED_CONSTANTS_SHA256 = "d9d4c36ddeba01c4cf8023f0d2f8a4bbb03bdc70e16462bd9eccabd56357698f"
PINNED_LEAN_DECL_COUNT = 381
PINNED_LEAN_THEOREM_COUNT = 282
PINNED_LEAN_DEF_COUNT = 99
PINNED_LEAN_RECEIPT_SHA256 = "34e4ff4af7d7866f2965f9ab58090f6a3426b8ae242dbc8d6f17c71f90c4bd3f"

EXPECTED_MANIFEST_FILES = (
    ".gitignore",
    "Makefile",
    "README.md",
    "data/s1b_counterfactual_eval.json",
    "data/s1b_counterfactual_verdict.json",
    "data/s1b_lean_axioms_receipt.txt",
    "data/s1b_provenance_and_routing.json",
    "data/s1b_silicon_7gauge.csv",
    "data/s1b_witness_matrix.csv",
    "lean/Check.lean",
    "lean/S1BMinimax.lean",
    "lean/S1BMinimax/Core.lean",
    "lean/S1BMinimax/Dim7.lean",
    "lean/S1BMinimax/Dim9.lean",
    "lean/S1BMinimax/Int8Box.lean",
    "lean/S1BMinimax/SmallOdd.lean",
    "lean/lake-manifest.json",
    "lean/lakefile.toml",
    "lean/lean-toolchain",
    "r4.sh",
    "src/run_s1b_silicon_study.py",
    "src/s1b_amx_cpu_rne.mm",
    "src/s1b_ane_runner.mm",
    "src/s1b_metal_gpu_rne.mm",
    "src/verify_s1b_minimax_int8.py",
)

# Exact 44-orbit GL(7,2) primal/dual/box integer vectors for m = 7
ORBIT_U7 = (
    323, 245, -327, 11, -327, 65, 299, 305, 65, -327, -161, 237, -327, -327, 245, -169,
    -327, -327, 327, -327, -161, 299, -327, -327, 149, -311, -293, 215, 327, 327, 215, -189,
    327, -85, -189, -293, -327, 297, -325, 115, -327, 149, 327, 327,
)
ORBIT_P7 = (
    20, 0, 0, 6, 0, 24, 87, 0, 72, 45, 45, 36, 21, 0, 0, 0,
    0, 0, 108, 0, 69, 63, 16, 54, 9, 0, 0, 9, 39, 12, 33, 0,
    42, 30, 0, 0, 102, 0, 72, 72, 84, 33, 42, 63,
)
ORBIT_B125 = (
    104, 98, -125, -2, -125, 21, 110, 115, 21, -125, -64, 83, -125, -125, 98, -79,
    -125, -125, 125, -125, -64, 110, -125, -125, 52, -119, -111, 76, 125, 125, 76, -77,
    123, -37, -77, -111, -125, 98, -116, 41, -125, 52, 123, 125,
)
Z126 = (
    54, 63, 63, 41, -42, 63, 63, 45, 63, -63, -5, -63, -63, -63, -41, 57,
    32, 63, -8, -63, 63, -63, -10, -63, -63, 60, 23, 5, -63, 44, -23, -20,
    -5, -54, 63, 63, -63, -35, 63, 29, -5, -18, 48, 54, 54, -47, 47, -60,
    -60, 63, -60, 57, -63, -11, 63, -45, -23, 63, 41, -63, -63, -54, -32, 63,
    63, -59, 26, 26, -63, -36, 39, 60, 63, 54, -54, 4, -23, -42, 5, 61,
    -48, -63, 33, -63, 63, 63, -51, 5, 63, 63, -4, 14, -63, -60, -54, -32,
    -63, -8, -63, -63, -63, 57, 57, -63, -57, -60, -63, -47, -35, 63, -63, 41,
    -63, -51, 48, 60, -63, 33, -5, -51, 48, -54, -63, 63, -54, 63, -57, -26,
)

# Exact pinned metadata for all 7 witness pairs:
# witness -> (col0, col1, box_max_abs, norm_sq_c0, norm_sq_c1)
EXPECTED_WITNESS_META: Dict[str, Tuple[int, int, int, int, int]] = {
    "b125_int8_base": (0, 1, 125, 2675905, 2676321),
    "b125_int8_neg": (2, 3, 125, 2675905, 2676321),
    "b125_int8_char_mod": (4, 5, 125, 2675905, 2676321),
    "b125_int8_xor_shift": (6, 7, 125, 2675905, 2676321),
    "b125_even_shift_pair": (12, 13, 125, 2695905, 2696321),
    "b126_int8_base": (8, 9, 126, 2719529, 2719961),
    "b94_negative_control": (10, 11, 93, 1493281, 1493593),
}

# Exact pinned outcomes for p in {0, -1, -2, -8, -15, -16}:
# witness -> (gpu_diffs, amx_diffs, ane_diffs, dec_c0, dec_c1, w_c0, w_c1, odd_c0, odd_c1)
EXPECTED_WITNESS_OUTCOMES_GE_M16: Dict[str, Tuple[int, int, int, int, int, int, int, int, int]] = {
    "b125_int8_base": (0, 0, 128, 1, 1, 128, 128, 0, 0),
    "b125_int8_neg": (0, 0, 128, 1, 1, 128, 128, 0, 0),
    "b125_int8_char_mod": (0, 0, 128, 1, 1, 128, 128, 0, 0),
    "b125_int8_xor_shift": (0, 0, 128, 1, 1, 128, 128, 0, 0),
    "b125_even_shift_pair": (0, 0, 128, 1, 1, 128, 128, 0, 0),
    "b126_int8_base": (0, 0, 127, 1, 1, 130, 130, 0, 0),
    "b94_negative_control": (110, 110, 128, 1, 1, 18, 18, 0, 0),
}

# Exact pinned outcomes at lower boundary p = -17 (per-MAC RNA_Q15.16 regime):
EXPECTED_WITNESS_OUTCOMES_P_M17: Dict[str, Tuple[int, int, int, int, int, int, int, int, int]] = {
    "b125_int8_base": (0, 0, 256, 0, 0, 125, 125, 0, 0),
    "b125_int8_neg": (0, 0, 256, 0, 0, 125, 125, 0, 0),
    "b125_int8_char_mod": (0, 0, 256, 0, 0, 125, 125, 0, 0),
    "b125_int8_xor_shift": (0, 0, 256, 0, 0, 125, 125, 0, 0),
    "b125_even_shift_pair": (0, 0, 256, 0, 0, 125, 125, 0, 0),
    "b126_int8_base": (0, 0, 255, 0, 0, 130, 130, 0, 0),
    "b94_negative_control": (110, 110, 256, 0, 0, 18, 18, 0, 0),
}

# Exact pinned hex boundary canaries per gauge p: (q15_pos32768_hex, q15_neg32768_hex, unit_e0_ane_hex)
EXPECTED_GAUGE_HEX: Dict[int, Tuple[str, str, str]] = {
    0: ("0x7c00", "0xf800", "0x3c00"),
    -1: ("0x7400", "0xf400", "0x3800"),
    -2: ("0x7000", "0xf000", "0x3400"),
    -8: ("0x5800", "0xd800", "0x1c00"),
    -15: ("0x3c00", "0xbc00", "0x0200"),
    -16: ("0x3800", "0xb800", "0x0100"),
    -17: ("0x3400", "0xb400", "0x0100"),
}

HOST_LEAK_PATTERNS = (
    "/" + "Users" + "/",
    "/" + "home" + "/",
    "ket" + "huda",
)
FORBIDDEN_TERMS_RE = re.compile(
    r"\b(" + "na" + "l|" + "pu" + "li|" + "sili" + "qwen)" + r"\b",
    re.IGNORECASE,
)
DISALLOWED_UNTRUSTED_LEAN_TOKENS = (
    re.compile(r"\bsorry\b"),
    re.compile(r"\bsorryAx\b"),
    re.compile(r"\badmit\b"),
    re.compile(r"\bnative_decide\b"),
    re.compile(r"\bunsafe\b"),
    re.compile(r"\bimplemented_by\b"),
    re.compile(r"\bextern\b"),
    re.compile(r"\bpartial\b"),
    re.compile(r"^\s*axiom\s+", re.MULTILINE),
    re.compile(r"\bFloat\b"),
    re.compile(r"^\s*import\s+Mathlib\b", re.MULTILINE),
)


class VerifyError(RuntimeError):
    """Structured error carrying an explicit machine-checkable error code (#171)."""

    def __init__(self, code: str, message: str) -> None:
        self.code = code
        self.message = message
        super().__init__(f"[{code}] {message}")


def check(cond: bool, code: str, message: str) -> None:
    if not cond:
        raise VerifyError(code, message)


def constants_digest() -> str:
    raw = json.dumps(PINNED_CONSTANTS, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(raw).hexdigest()


# ============================================================================
# Exact-Fraction Counterfactual-Harness 4-Gate Grader (FLOAT_FORBIDDEN!)
# ============================================================================
_DECIMAL_RE = re.compile(r"[+-]?[0-9]{1,400}(\.[0-9]{1,400})?([eE][+-]?[0-9]{1,3})?")
_RATIO_RE = re.compile(r"[+-]?[0-9]{1,400}/[0-9]{1,400}")


def to_exact_fraction(value: Any, name: str) -> Fraction:
    if isinstance(value, bool):
        raise VerifyError("FLOAT_FORBIDDEN", f"{name}: bool is not numeric")
    if isinstance(value, int):
        return Fraction(value, 1)
    if isinstance(value, Fraction):
        return value
    if isinstance(value, str):
        s = value.strip()
        if not s:
            raise VerifyError("FLOAT_FORBIDDEN", f"{name}: empty numeric string")
        if _RATIO_RE.fullmatch(s):
            num_s, den_s = s.split("/", 1)
            den = int(den_s)
            check(den != 0, "FLOAT_FORBIDDEN", f"{name}: zero denominator")
            return Fraction(int(num_s), den)
        if _DECIMAL_RE.fullmatch(s):
            return Fraction(s)
        raise VerifyError("FLOAT_FORBIDDEN", f"{name}: unparseable exact number {value!r}")
    raise VerifyError("FLOAT_FORBIDDEN", f"{name}: binary float or unsupported type {type(value).__name__}")


def frac_str(v: Fraction) -> str:
    return str(v.numerator) if v.denominator == 1 else f"{v.numerator}/{v.denominator}"


def integer_root(n: int, k: int) -> int:
    check(n >= 0 and k >= 1, "ROOT_DOMAIN", f"invalid root({n}, {k})")
    if n < 2 or k == 1:
        return n
    hi = 1 << ((n.bit_length() + k - 1) // k)
    while True:
        lo = ((k - 1) * hi + n // (hi ** (k - 1))) // k
        if lo >= hi:
            return hi
        hi = lo


def decimal_down(v: Fraction, places: int = 12) -> str:
    scale = 10 ** places
    neg = v < 0
    mag = -v if neg else v
    scaled = (mag.numerator * scale) // mag.denominator
    whole, frac = divmod(scaled, scale)
    sign = "-" if neg and scaled != 0 else ""
    return f"{sign}{whole}.{frac:0{places}d}"


def decimal_round_half_even(v: Fraction, places: int) -> str:
    scale = 10 ** places
    neg = v < 0
    mag = -v if neg else v
    num = mag.numerator * scale
    den = mag.denominator
    q, r = divmod(num, den)
    twice_r = 2 * r
    if twice_r > den or (twice_r == den and (q & 1) == 1):
        q += 1
    whole, frac = divmod(q, scale)
    sign = "-" if neg and q != 0 else ""
    return f"{sign}{whole}.{frac:0{places}d}"


def round_half_even_int(v: Fraction) -> int:
    neg = v < 0
    mag = -v if neg else v
    q, r = divmod(mag.numerator, mag.denominator)
    twice_r = 2 * r
    if twice_r > mag.denominator or (twice_r == mag.denominator and (q & 1) == 1):
        q += 1
    return -q if neg else q


def loads_json_strict(path: Path, *, exact_numbers: bool = False) -> Any:
    raw = path.read_bytes()
    check(len(raw) > 0, "CS33_NO_INPUT", f"empty JSON file {path.name}")
    check(b"\r" not in raw, "HYGIENE_CRLF", f"CRLF in {path.name}")
    text = raw.decode("utf-8")
    check(text.endswith("\n"), "HYGIENE_NO_EOF_NL", f"missing trailing LF in {path.name}")

    def no_dups(pairs: List[Tuple[str, Any]]) -> Dict[str, Any]:
        out: Dict[str, Any] = {}
        for k, v in pairs:
            check(k not in out, "DUPLICATE_JSON_KEY", f"{path.name}: duplicate key {k!r}")
            out[k] = v
        return out

    def reject_const(c: str) -> None:
        raise VerifyError("NON_FINITE_JSON", f"{path.name}: disallowed constant {c!r}")

    def reject_flt(s: str) -> Any:
        raise VerifyError("FLOAT_FORBIDDEN", f"{path.name}: JSON binary float literal {s!r} forbidden")

    try:
        return json.loads(
            text,
            object_pairs_hook=no_dups,
            parse_constant=reject_const,
            parse_float=reject_flt if exact_numbers else (lambda s: to_exact_fraction(s, f"{path.name}.float")),
        )
    except VerifyError:
        raise
    except Exception as exc:
        raise VerifyError("INVALID_JSON", f"{path.name}: {exc}") from None


def read_csv_strict(path: Path, expected_cols: Sequence[str]) -> List[Dict[str, str]]:
    raw = path.read_bytes()
    check(len(raw) > 0, "CS33_NO_INPUT", f"empty CSV {path.name}")
    check(b"\r" not in raw, "HYGIENE_CRLF", f"CRLF in {path.name}")
    text = raw.decode("utf-8")
    check(text.endswith("\n"), "HYGIENE_NO_EOF_NL", f"missing trailing LF in {path.name}")
    lines = text.splitlines()
    check(len(lines) >= 2, "CS33_NO_INPUT", f"no data rows in {path.name}")
    reader = csv.reader(lines)
    header = next(reader)
    check(tuple(header) == tuple(expected_cols), "CSV_SCHEMA_MISMATCH", f"{path.name} header mismatch")
    rows: List[Dict[str, str]] = []
    for idx, rec in enumerate(reader, start=2):
        check(len(rec) == len(header), "CSV_RAGGED_ROW", f"{path.name}:{idx} ragged row ({len(rec)} != {len(header)})")
        rows.append(dict(zip(header, rec)))
    check(len(rows) > 0, "CS33_NO_INPUT", f"zero rows in {path.name}")
    return rows


def grade_counterfactual_verdict(verdict: Dict[str, Any]) -> Dict[str, Any]:
    """Exact-Fraction 4-gate + integer Newton smoothed geometric mean grader (zero floats)."""
    req_top = {"schema", "slices", "gates"}
    opt_top = {"eps"}
    check(isinstance(verdict, dict), "INVALID_VERDICT", "verdict must be object")
    check(req_top.issubset(verdict.keys()) and set(verdict.keys()).issubset(req_top | opt_top),
          "INVALID_VERDICT", "verdict top-level keys invalid")
    check(verdict["schema"] == "counterfactual_harness.verdict.v1",
          "INVALID_VERDICT", "verdict schema mismatch")

    gates_obj = verdict["gates"]
    check(isinstance(gates_obj, dict) and set(gates_obj.keys()) == {
        "decoy_collapse", "equivariance", "positive_control", "frame_parity"
    }, "INVALID_VERDICT", "verdict gates keys invalid")

    dc = gates_obj["decoy_collapse"]
    check(isinstance(dc, dict) and {"real_score", "decoy_score", "max_decoy_ratio"}.issubset(dc.keys())
          and set(dc.keys()).issubset({"real_score", "decoy_score", "max_decoy_ratio", "chance"}),
          "INVALID_VERDICT", "decoy_collapse keys invalid")
    real_s = to_exact_fraction(dc["real_score"], "real_score")
    decoy_s = to_exact_fraction(dc["decoy_score"], "decoy_score")
    max_ratio = to_exact_fraction(dc["max_decoy_ratio"], "max_decoy_ratio")
    chance = to_exact_fraction(dc.get("chance", 0), "chance")
    check(Fraction(0) <= max_ratio < Fraction(1), "VACUOUS_THRESHOLD", "max_decoy_ratio out of [0,1)")
    check(Fraction(0) <= chance < Fraction(1), "INVALID_CHANCE", "chance out of [0,1)")
    excess = real_s - chance
    dc_pass = (excess > 0) and (abs(decoy_s - chance) <= max_ratio * excess)

    eq = gates_obj["equivariance"]
    check(isinstance(eq, dict) and {"base_score", "perturbed_scores", "max_drop"}.issubset(eq.keys())
          and set(eq.keys()).issubset({"base_score", "perturbed_scores", "max_drop", "required"}),
          "INVALID_VERDICT", "equivariance keys invalid")
    base_s = to_exact_fraction(eq["base_score"], "base_score")
    max_drop = to_exact_fraction(eq["max_drop"], "max_drop")
    check(max_drop >= 0, "INVALID_THRESHOLD", "negative max_drop")
    ps = eq["perturbed_scores"]
    check(isinstance(ps, dict) and len(ps) > 0, "NO_PERTURBATIONS", "empty perturbed_scores")
    req_p = eq.get("required", list(PINNED_CONSTANTS["equivariance_required"]))
    check(isinstance(req_p, list) and len(req_p) > 0 and all(isinstance(x, str) for x in req_p),
          "INVALID_VERDICT", "invalid required list")
    drops = {k: base_s - to_exact_fraction(v, f"perturbed.{k}") for k, v in ps.items()}
    missing_p = sorted(set(req_p) - set(drops.keys()))
    non_vacuous_eq = (max_drop < base_s) and (max_drop < (base_s - chance))
    eq_pass = (len(missing_p) == 0) and non_vacuous_eq and all(d <= max_drop for d in drops.values())

    pc = gates_obj["positive_control"]
    check(isinstance(pc, dict) and set(pc.keys()) == {"control_score", "min_control"},
          "INVALID_VERDICT", "positive_control keys invalid")
    ctrl_s = to_exact_fraction(pc["control_score"], "control_score")
    min_c = to_exact_fraction(pc["min_control"], "min_control")
    check(min_c > 0, "VACUOUS_THRESHOLD", "min_control must be > 0")
    pc_pass = ctrl_s >= min_c

    fp = gates_obj["frame_parity"]
    check(isinstance(fp, dict) and set(fp.keys()) == {"expected_count", "actual_count"},
          "INVALID_VERDICT", "frame_parity keys invalid")
    exp_ct, act_ct = fp["expected_count"], fp["actual_count"]
    for nm, v in (("expected_count", exp_ct), ("actual_count", act_ct)):
        check(isinstance(v, int) and not isinstance(v, bool) and v >= 0, "INVALID_COUNT", f"bad {nm}")
    check(exp_ct > 0, "VACUOUS_THRESHOLD", "expected_count must be > 0")
    fp_pass = (exp_ct == act_ct)

    eps = to_exact_fraction(verdict.get("eps", "1/20"), "eps")
    check(Fraction(0) < eps <= Fraction(1), "INVALID_EPS", "eps out of (0,1]")
    slices = verdict["slices"]
    check(isinstance(slices, list) and 1 <= len(slices) <= 1024, "INVALID_SLICE", "bad slices list")
    seen_ids = set()
    prod = Fraction(1)
    norm_map: Dict[str, str] = {}
    for i, sl in enumerate(slices):
        check(isinstance(sl, dict) and set(sl.keys()) == {"id", "raw", "nop_floor", "physical_ceiling"},
              "INVALID_SLICE", f"slice[{i}] keys invalid")
        sid = sl["id"]
        check(isinstance(sid, str) and sid and sid not in seen_ids, "INVALID_SLICE", f"duplicate/bad slice id {sid!r}")
        seen_ids.add(sid)
        raw_v = to_exact_fraction(sl["raw"], f"{sid}.raw")
        fl_v = to_exact_fraction(sl["nop_floor"], f"{sid}.nop_floor")
        ce_v = to_exact_fraction(sl["physical_ceiling"], f"{sid}.physical_ceiling")
        check(fl_v < ce_v, "INVALID_SLICE", f"{sid}: nop_floor >= physical_ceiling")
        scaled = min(Fraction(1), max(Fraction(0), (raw_v - fl_v) / (ce_v - fl_v)))
        norm_map[sid] = frac_str(scaled)
        prod *= (scaled + eps)

    places = 12
    unit = 10 ** places
    count = len(slices)
    scale = eps.denominator * unit
    root = integer_root(prod.numerator * (scale ** count) // prod.denominator, count)
    m = (root - eps.numerator * unit) // eps.denominator
    ungated = Fraction(m, unit)
    all_pass = dc_pass and eq_pass and pc_pass and fp_pass
    final = ungated if all_pass else Fraction(0)

    return {
        "schema": "counterfactual_harness.grade.v1",
        "all_gates_passed": all_pass,
        "gates": {
            "decoy_collapse": {"passed": dc_pass, "metric": frac_str(abs(decoy_s - chance) / excess if excess > 0 else Fraction(1))},
            "equivariance": {"passed": eq_pass, "metric": frac_str(max(drops.values()))},
            "positive_control": {"passed": pc_pass, "metric": frac_str(ctrl_s)},
            "frame_parity": {"passed": fp_pass, "metric": str(act_ct)},
        },
        "eps": frac_str(eps),
        "slice_count": count,
        "normalized_slices": norm_map,
        "smoothed_product": frac_str(prod),
        "ungated_score": decimal_down(ungated, places),
        "score_is_exact": ((ungated + eps) ** count == prod),
        "final_score": decimal_down(final, places),
    }


# ============================================================================
# Independent Pure-Python Exact-Integer / Exact-Fraction Verification of S1-B
# ============================================================================
def fwht(v: Sequence[Any]) -> List[Any]:
    out = list(v)
    n = len(out)
    h = 1
    while h < n:
        step = h << 1
        for i in range(0, n, step):
            for j in range(i, i + h):
                a = out[j]
                b = out[j + h]
                out[j] = a + b
                out[j + h] = a - b
        h = step
    return out


def round_int_exact(a: int, t: int, mode: str) -> int:
    if a == 0:
        return 0
    sgn = -1 if a < 0 else 1
    m = -a if a < 0 else a
    bl = m.bit_length()
    if bl <= t:
        return a
    sh = bl - t
    q = m >> sh
    rem = m & ((1 << sh) - 1)
    half = 1 << (sh - 1)
    if rem > half or (rem == half and (mode == "RNA" or (q & 1))):
        q += 1
    return sgn * (q << sh)


def rna_cell_exact(z: int, t: int = 11) -> Tuple[int, int]:
    if z == 0:
        return 0, 0
    sgn = -1 if z < 0 else 1
    m = -z if z < 0 else z
    if m < (1 << t):
        return z, z
    bl = m.bit_length()
    step_hi = 1 << (bl - t)
    step_lo = (step_hi >> 1) if (m & (m - 1)) == 0 else step_hi
    lo_m = m - (step_lo >> 1)
    hi_m = m + (step_hi >> 1) - 1
    return (lo_m, hi_m) if sgn > 0 else (-hi_m, -lo_m)


def decode_rna_zero_bits_exact(z_vec: Sequence[int], d_vec: Sequence[int], t: int = 11) -> Tuple[List[int], int]:
    n = len(z_vec)
    cells = [rna_cell_exact(z, t) for z in z_vec]
    width = sum(hi - lo for lo, hi in cells)
    if width >= n:
        odd_cells: List[Tuple[int, int]] = []
        for lo, hi in cells:
            if (lo & 1) == 0:
                lo += 1
            if (hi & 1) == 0:
                hi -= 1
            check(lo <= hi, "MATH_DECODE_FAIL", "empty odd cell")
            odd_cells.append((lo, hi))
        cells = odd_cells
        width = sum(hi - lo for lo, hi in cells)
    check(width < n, "MATH_DECODE_FAIL", f"width {width} >= {n}")
    mids = [lo + hi for lo, hi in cells]
    ht = fwht(mids)
    denom = 2 * n
    rec = [d_vec[j] * ((2 * ht[j] + denom) // (2 * denom)) for j in range(n)]
    return rec, width


def build_orbits(n: int, step_fn: Callable[[int], int]) -> List[int]:
    idx = [-1] * n
    cid = 0
    for i in range(n):
        if idx[i] < 0:
            cur = i
            while idx[cur] < 0:
                idx[cur] = cid
                cur = step_fn(cur)
            cid += 1
    return idx


def cycle_gl7(x: int) -> int:
    a = x & 21
    b = (x >> 1) & 21
    return (x & 64) | b | ((a ^ b) << 1)


def times128_gf512(x: int) -> int:
    for _ in range(7):
        x = ((x << 1) & 511) ^ (17 if (x & 256) else 0)
    return x


def transpose_gf512(i: int) -> int:
    return sum((1 << k) for k in range(9) if (bin(i & times128_gf512(1 << k)).count("1") & 1))


def verify_lp_dual_exact(
    u_frac: Sequence[Fraction],
    s_vec: Sequence[int],
    p_frac: Sequence[Fraction],
    target: Fraction,
    tag: str,
) -> Dict[str, int]:
    n = len(u_frac)
    check(len(s_vec) == n and len(p_frac) == n, "MATH_LP_FAIL", f"{tag}: length mismatch")
    check(all(v in (-1, 1) for v in s_vec), "MATH_LP_FAIL", f"{tag}: invalid sign vector")
    check(max(abs(x) for x in u_frac) == Fraction(1), "MATH_LP_FAIL", f"{tag}: sup norm != 1")
    hu = fwht(u_frac)
    signed_hu = [s_vec[i] * hu[i] for i in range(n)]
    check(min(signed_hu) == target, "MATH_LP_FAIL", f"{tag}: min(s*Hu) != {target}")
    check(min(p_frac) >= Fraction(0) and sum(p_frac) == Fraction(1), "MATH_LP_FAIL", f"{tag}: invalid dual p")
    g = fwht([s_vec[i] * p_frac[i] for i in range(n)])
    check(sum(abs(x) for x in g) == target, "MATH_LP_FAIL", f"{tag}: dual l1 != {target}")
    for i in range(n):
        check(p_frac[i] * (signed_hu[i] - target) == Fraction(0), "MATH_LP_FAIL", f"{tag}: comp slackness failed at {i}")
    for j in range(n):
        check(u_frac[j] * g[j] == abs(g[j]), "MATH_LP_FAIL", f"{tag}: primal saturation failed at {j}")
    return {
        "tight_rows": sum(1 for v in signed_hu if v == target),
        "saturated_inputs": sum(1 for v in u_frac if abs(v) == Fraction(1)),
    }


def verify_pure_math_s1b() -> Dict[str, Any]:
    """Zero-float independent verification of all Track S1-B theorems and exact certificates."""
    # 1. Exact m = 1, 3, 5 attainments (1, 2, 4)
    check(min(abs(v) for v in fwht([1, 0])) == 1, "MATH_SMALL_ODD_FAIL", "m=1 attainment failed")
    u3 = [1, 1, 1, -1, 0, 0, 0, 0]
    check(min(abs(v) for v in fwht(u3)) == 2, "MATH_SMALL_ODD_FAIL", "m=3 attainment failed")
    u5 = [1 if ((bin((j & 3) & (j >> 2)).count("1") & 1) == 0) else -1 for j in range(16)] + [0] * 16
    check(min(abs(v) for v in fwht(u5)) == 4, "MATH_SMALL_ODD_FAIL", "m=5 attainment failed")

    # Verify the exhaustive m = 5 minimizer 0x1b3c00e8 has exactly 15 affine 3-flats out of 620
    # AND at least one affine 3-flat in EVERY nonzero direction a in 1..31!
    f_min = 0x1B3C00E8
    f_bits = [(f_min >> x) & 1 for x in range(32)]
    all_3flats: List[List[int]] = []
    for a in range(1, 32):
        for b in range(1, a):
            if a < (a ^ b):
                for c in range(4):
                    pts = [
                        x for x in range(32)
                        if (2 * (bin(x & a).count("1") & 1) + (bin(x & b).count("1") & 1)) == c
                    ]
                    all_3flats.append(pts)
    check(len(all_3flats) == 620, "MATH_M5_FLATS_FAIL", f"expected 620 3-flats, got {len(all_3flats)}")
    affine_3flats: List[List[int]] = []
    for pts in all_3flats:
        is_aff = True
        for k in (1, 2, 4, 8, 16, 32):
            par = 0
            for x in pts:
                if (32 + x) & k:
                    par ^= f_bits[x]
            if par != 0:
                is_aff = False
                break
        if is_aff:
            affine_3flats.append(pts)
    check(len(affine_3flats) == 15, "MATH_M5_FLATS_FAIL", f"0x1b3c00e8 affine 3-flats != 15 ({len(affine_3flats)})")
    # Every nonzero direction a in 1..31 appears in at least one affine 3-flat of 0x1b3c00e8
    covered_dirs = set()
    for pts in affine_3flats:
        p0 = pts[0]
        for px in pts[1:]:
            covered_dirs.add(px ^ p0)
    check(len(covered_dirs) == 31, "MATH_M5_FLATS_FAIL", f"directional coverage != 31 ({len(covered_dirs)})")

    # 2. Exact m = 7 Boolean attainment = 8 (r3 = (1,-1,-1,-1,-1,-1,-1,-1) x bent4 -> |H_128 r| in {8, 24})
    r3 = [1, -1, -1, -1, -1, -1, -1, -1]
    bent4 = [1 if ((bin((j & 3) & (j >> 2)).count("1") & 1) == 0) else -1 for j in range(16)]
    r_bool7 = [a * b for a in r3 for b in bent4]
    check(all(v in (-1, 1) for v in r_bool7), "MATH_M7_BOOL_FAIL", "r_bool7 not Boolean")
    hr7 = fwht(r_bool7)
    check(min(abs(v) for v in hr7) == 8, "MATH_M7_BOOL_FAIL", f"m=7 Boolean witness min != 8 ({min(abs(v) for v in hr7)})")

    orb7 = build_orbits(128, cycle_gl7)
    check(max(orb7) == 43, "MATH_M7_LP_FAIL", "expected 44 orbits")
    orb7_counts = [orb7.count(cid) for cid in range(44)]
    a7 = [ORBIT_U7[orb7[i]] for i in range(128)]
    ha7 = fwht(a7)
    s7 = [1 if v > 0 else -1 for v in ha7]
    p7 = [Fraction(ORBIT_P7[orb7[i]], 1308 * orb7_counts[orb7[i]]) for i in range(128)]
    m7_lp = verify_lp_dual_exact(
        [Fraction(v, 327) for v in a7], s7, p7, Fraction(2704, 327), "m7_44orbit"
    )
    check(m7_lp["tight_rows"] == 80 and m7_lp["saturated_inputs"] == 52, "MATH_M7_LP_FAIL", f"m7 stats {m7_lp}")

    # Verify exact rational inequalities of the < 513/47 upper bound & B_min >= 95 reduction
    t_ub = Fraction(513, 47)
    check(144 * t_ub > Fraction(1432 + 128), "MATH_M7_UB_FAIL", "M>=16 bound failed")
    check(Fraction(1536) - 140 * t_ub < Fraction(8), "MATH_M7_UB_FAIL", "M=12 delta bound failed")
    check(Fraction(1556) - 142 * t_ub < Fraction(7), "MATH_M7_UB_FAIL", "M=14 delta bound failed")
    check(Fraction(1552) - 142 * t_ub < Fraction(3), "MATH_M7_UB_FAIL", "M=14 min=2 delta bound failed")
    check(t_ub + Fraction(2) < Fraction(13), "MATH_M7_UB_FAIL", "t+2<13 failed")
    check((128 * t_ub - Fraction(320)) * Fraction(4, 3) > Fraction(1436), "MATH_M7_UB_FAIL", "L>1436 failed")
    check(Fraction(1026, 94) == t_ub, "MATH_M7_UB_FAIL", "1026/94 != 513/47")

    # 3. Exact m = 9 solver-free 8-orbit finite-field primal + dual certificate 58/3
    q9 = build_orbits(512, transpose_gf512)
    o9 = build_orbits(512, times128_gf512)
    check(max(q9) == 7 and max(o9) == 7, "MATH_M9_LP_FAIL", "expected 8 orbits at m=9")
    q9_sizes = [q9.count(i) for i in range(8)]
    o9_sizes = [o9.count(i) for i in range(8)]
    check(q9_sizes == [1, 73, 73, 73, 73, 73, 73, 73] and o9_sizes == [1, 73, 73, 73, 73, 73, 73, 73],
          "MATH_M9_LP_FAIL", "m=9 orbit sizes mismatch")
    a9_vals = (3, -1, 3, 3, 3, -3, -3, -3)
    a9 = [a9_vals[q9[i]] for i in range(512)]
    ha9 = fwht(a9)
    cnt_58 = sum(1 for v in ha9 if v == 58)
    cnt_m70 = sum(1 for v in ha9 if v == -70)
    check(cnt_58 == 292 and cnt_m70 == 220 and cnt_58 + cnt_m70 == 512,
          "MATH_M9_LP_FAIL", f"m=9 two-valued counts mismatch ({cnt_58}, {cnt_m70})")
    s9 = [1 if v > 0 else -1 for v in ha9]
    p9_num = (0, 0, 0, 17, 21, 0, 17, 17)
    p9 = [Fraction(p9_num[o9[i]], 72 * o9_sizes[o9[i]]) for i in range(512)]
    m9_lp = verify_lp_dual_exact(
        [Fraction(v, 3) for v in a9], s9, p9, Fraction(58, 3), "m9_8orbit"
    )
    check(m9_lp["tight_rows"] == 292 and m9_lp["saturated_inputs"] == 439, "MATH_M9_LP_FAIL", f"m9 stats {m9_lp}")

    # 4. Exact signed-int8 B = 125, B = 126, B = 94 negative control, and 2,103,301 endpoint checks
    d_ident = [1] * 256
    d_bent4 = [1 if ((bin((j & 15) & (j >> 4)).count("1") & 1) == 0) else -1 for j in range(256)]

    # B = 125
    b125 = [ORBIT_B125[orb7[i]] for i in range(128)]
    hb125 = fwht(b125)
    check(min(abs(v) for v in hb125) == 1026 and max(abs(v) for v in hb125) == 1786,
          "MATH_B125_FAIL", "H_128 b125 extrema mismatch")
    x125 = [val for bv in b125 for val in (bv, -bv)]
    xp125 = list(x125)
    x125[0] -= 1
    xp125[1] -= 1
    check(max(abs(v) for v in x125 + xp125) == 125, "MATH_B125_FAIL", "B=125 maxAbs mismatch")
    check(sum(v * v for v in x125) == 2675905 and sum(v * v for v in xp125) == 2676321,
          "MATH_B125_FAIL", "B=125 normSq mismatch")
    check(sum((a - b) ** 2 for a, b in zip(x125, xp125)) == 2, "MATH_B125_FAIL", "diff normSq != 2")

    # B = 126
    d126 = [4 * v for v in Z126]
    x126 = [0] * 256
    d0_126 = d126[0] - 1
    x126[0] = d0_126 // 2
    x126[1] = x126[0] - d0_126
    for k in range(1, 128):
        a_k = d126[k] // 2
        x126[2 * k] = a_k
        x126[2 * k + 1] = a_k - d126[k]
    xp126 = list(x126)
    xp126[0] += 1
    xp126[1] -= 1
    check(max(abs(v) for v in x126 + xp126) == 126, "MATH_B126_FAIL", "B=126 maxAbs mismatch")
    check(sum(v * v for v in x126) == 2719529 and sum(v * v for v in xp126) == 2719961,
          "MATH_B126_FAIL", "B=126 normSq mismatch")

    for tag, vx, vxp, exp_sep, exp_w in (
        ("b125", x125, xp125, 128, 128),
        ("b126", x126, xp126, 127, 130),
    ):
        for d_vec in (d_ident, d_bent4):
            dx = [d_vec[j] * vx[j] for j in range(256)]
            dxp = [d_vec[j] * vxp[j] for j in range(256)]
            yx = fwht([d_vec[j] * dx[j] for j in range(256)])
            yxp = fwht([d_vec[j] * dxp[j] for j in range(256)])
            rne_x = [round_int_exact(v, 11, "RNE") for v in yx]
            rne_xp = [round_int_exact(v, 11, "RNE") for v in yxp]
            rna_x = [round_int_exact(v, 11, "RNA") for v in yx]
            rna_xp = [round_int_exact(v, 11, "RNA") for v in yxp]
            check(rne_x == rne_xp, "MATH_BOX_COLLISION_FAIL", f"{tag}: RNE did not collide")
            sep_ct = sum(1 for a, b in zip(rna_x, rna_xp) if a != b)
            check(sep_ct == exp_sep, "MATH_BOX_SEPARATION_FAIL", f"{tag}: RNA sep {sep_ct} != {exp_sep}")
            rec_x, wx = decode_rna_zero_bits_exact(rna_x, d_vec, 11)
            rec_xp, wxp = decode_rna_zero_bits_exact(rna_xp, d_vec, 11)
            check(rec_x == dx and rec_xp == dxp and wx == exp_w and wxp == exp_w,
                  "MATH_BOX_DECODE_FAIL", f"{tag}: zero-bit RNA decode failed")

    # B = 94 negative control (recomputed in exact Fraction!)
    b94 = [max(-93, min(93, round_half_even_int(Fraction(bv * 94, 125)))) for bv in b125]
    x94 = [val for bv in b94 for val in (bv, -bv)]
    xp94 = list(x94)
    x94[0] -= 1
    xp94[1] -= 1
    check(max(abs(v) for v in x94 + xp94) == 93 <= 94, "MATH_B94_FAIL", "B=94 range")
    check(sum(v * v for v in x94) == 1493281 and sum(v * v for v in xp94) == 1493593, "MATH_B94_FAIL", "B=94 norms")
    y94 = fwht(x94)
    yp94 = fwht(xp94)
    rne94_diff = sum(1 for a, b in zip(y94, yp94) if round_int_exact(a, 11, "RNE") != round_int_exact(b, 11, "RNE"))
    check(rne94_diff == 110, "MATH_B94_FAIL", f"B=94 RNE diff {rne94_diff} != 110")

    # Unrestricted single-endpoint minimum squared norm 2,103,301
    x_ep = [1026, -1025] + [0] * 254
    xp_ep = [1027, -1026] + [0] * 254
    check(sum(v * v for v in x_ep) == 2103301 and sum(v * v for v in xp_ep) == 2107405,
          "MATH_ENDPOINT_FAIL", "endpoint norm mismatch")
    check([round_int_exact(v, 11, "RNE") for v in fwht(x_ep)]
          == [round_int_exact(v, 11, "RNE") for v in fwht(xp_ep)],
          "MATH_ENDPOINT_FAIL", "unrestricted endpoint pair did not collide under RNE")

    return {
        "m5_min_affine_3flats": 15,
        "m5_nonzero_dirs_covered": 31,
        "m7_bool_exact": 8,
        "m7_cont_lower": "2704/327",
        "m7_tight_rows": m7_lp["tight_rows"],
        "m7_saturated_inputs": m7_lp["saturated_inputs"],
        "m9_cont_lower": "58/3",
        "m9_pos58_count": cnt_58,
        "m9_neg70_count": cnt_m70,
        "b125_norm_sq": [2675905, 2676321],
        "b126_norm_sq": [2719529, 2719961],
        "b94_rne_bit_diffs": rne94_diff,
        "unrestricted_min_endpoint_sq": 2103301,
    }


# ============================================================================
# Canonical Verdict Builder (Grader-Authored from Raw Data ONLY!)
# ============================================================================
def build_grader_verdict(
    rows_7g: List[Dict[str, str]],
    rows_wm: List[Dict[str, str]],
    cf_eval: Dict[str, Any],
    math_res: Dict[str, Any],
) -> Dict[str, Any]:
    """Derive exact-Fraction counterfactual_harness.verdict.v1 strictly from raw artifacts."""
    lossless_p = set(PINNED_CONSTANTS["gauges_lossless"])
    ane_lossless = [r for r in rows_7g if r["engine"] == "h13_ane" and int(r["gauge_p"]) in lossless_p]
    gpu_amx_all = [r for r in rows_7g if r["engine"] in ("apple7_metal_gpu", "amx_2p_cpu")]
    ane_all = [r for r in rows_7g if r["engine"] == "h13_ane"]

    tot_ane_lossless = sum(int(r["total_elements"]) for r in ane_lossless)
    exact_ane_lossless = sum(int(r["total_elements"]) - int(r["mismatches_vs_ideal_mode"]) for r in ane_lossless)

    tot_stress = 5 * (600 + 400)
    rec_stress = sum(
        int(r["int8_600_recovered"]) + int(r["b125_400_recovered"])
        for r in ane_lossless
    )

    tot_gpu_amx = sum(int(r["total_elements"]) for r in gpu_amx_all)
    exact_gpu_amx = sum(int(r["total_elements"]) - int(r["mismatches_vs_ideal_mode"]) for r in gpu_amx_all)

    tot_ane_2st = sum(int(r["total_elements"]) for r in ane_all)
    exact_ane_2st = sum(int(r["total_elements"]) - int(r["mismatches_vs_hw_model"]) for r in ane_all)

    dt = cf_eval["decoy_trials"]
    n_dec = int(dt["n_trials"])
    real_rec = int(dt["real_exact_recovered"])
    dec_worst = max(int(dt["decoy_shuffled_recovered"]), int(dt["decoy_wrong_diag_recovered"]))

    def eq_frac(wname: str) -> str:
        ws = [r for r in rows_wm if r["witness"] == wname and int(r["gauge_p"]) in lossless_p]
        ok = sum(
            1 for r in ws
            if int(r["ane_rna_bit_diffs"]) == 128
            and int(r["gpu_rne_bit_diffs"]) == 0
            and int(r["amx_rne_bit_diffs"]) == 0
            and int(r["ane_decode_c0_exact"]) == 1
            and int(r["ane_decode_c1_exact"]) == 1
        )
        return frac_str(Fraction(ok, max(len(ws), 1)))

    gauge_shift_ok = sum(
        1 for r in ane_lossless
        if int(r["int8_600_recovered"]) == 600
        and int(r["b125_400_recovered"]) == 400
        and int(r["b125_200pairs_metric"]) == 200
        and int(r["mismatches_vs_ideal_mode"]) == 0
    )

    ctrl_checks = [
        all(int(r["b125_200pairs_metric"]) == 200 for r in rows_7g if r["engine"] in ("apple7_metal_gpu", "amx_2p_cpu")),
        all(int(r["b125_200pairs_metric"]) == 200 for r in ane_lossless),
        all(int(r["gpu_rne_bit_diffs"]) == 0 and int(r["amx_rne_bit_diffs"]) == 0
            and int(r["ane_rna_bit_diffs"]) == 128
            and int(r["ane_decode_c0_exact"]) == 1 and int(r["ane_decode_c1_exact"]) == 1
            for r in rows_wm if r["witness"] == "b125_int8_base" and int(r["gauge_p"]) in lossless_p),
        all(int(r["gpu_rne_bit_diffs"]) == 0 and int(r["amx_rne_bit_diffs"]) == 0
            and int(r["ane_rna_bit_diffs"]) == 127
            and int(r["ane_decode_c0_exact"]) == 1 and int(r["ane_decode_c1_exact"]) == 1
            for r in rows_wm if r["witness"] == "b126_int8_base" and int(r["gauge_p"]) in lossless_p),
        all(int(r["gpu_rne_bit_diffs"]) == 110 and int(r["amx_rne_bit_diffs"]) == 110
            and int(r["ane_rna_bit_diffs"]) == 128
            and int(r["ane_decode_c0_exact"]) == 1 and int(r["ane_decode_c1_exact"]) == 1
            for r in rows_wm if r["witness"] == "b94_negative_control" and int(r["gauge_p"]) in lossless_p),
        any(r["q15_pos32768_hex"] == "0x7c00" and r["q15_neg32768_hex"] == "0xf800"
            for r in rows_wm if int(r["gauge_p"]) == 0),
        math_res["m5_min_affine_3flats"] == 15 and math_res["m5_nonzero_dirs_covered"] == 31,
        math_res["m7_bool_exact"] == 8 and math_res["m7_cont_lower"] == "2704/327",
        math_res["m9_cont_lower"] == "58/3" and math_res["m9_pos58_count"] == 292 and math_res["m9_neg70_count"] == 220,
        math_res["b94_rne_bit_diffs"] == 110 and math_res["unrestricted_min_endpoint_sq"] == 2103301,
    ]
    ctrl_score = Fraction(sum(1 for c in ctrl_checks if c), len(ctrl_checks))

    return {
        "schema": "counterfactual_harness.verdict.v1",
        "eps": PINNED_CONSTANTS["verdict_eps"],
        "slices": [
            {
                "id": "lossless_ane_bit_exact",
                "raw": frac_str(Fraction(exact_ane_lossless, max(tot_ane_lossless, 1))),
                "nop_floor": "0",
                "physical_ceiling": "1",
            },
            {
                "id": "lossless_int8_and_b125_recovery",
                "raw": frac_str(Fraction(rec_stress, tot_stress)),
                "nop_floor": "0",
                "physical_ceiling": "1",
            },
            {
                "id": "gpu_amx_rne_exact",
                "raw": frac_str(Fraction(exact_gpu_amx, max(tot_gpu_amx, 1))),
                "nop_floor": "0",
                "physical_ceiling": "1",
            },
            {
                "id": "h13_two_stage_circuit_exact",
                "raw": frac_str(Fraction(exact_ane_2st, max(tot_ane_2st, 1))),
                "nop_floor": "0",
                "physical_ceiling": "1",
            },
        ],
        "gates": {
            "decoy_collapse": {
                "real_score": frac_str(Fraction(real_rec, max(n_dec, 1))),
                "decoy_score": frac_str(Fraction(dec_worst, max(n_dec, 1))),
                "max_decoy_ratio": PINNED_CONSTANTS["max_decoy_ratio"],
                "chance": "0",
            },
            "equivariance": {
                "base_score": frac_str(Fraction(rec_stress, tot_stress)),
                "perturbed_scores": {
                    "negation": eq_frac("b125_int8_neg"),
                    "char_mod": eq_frac("b125_int8_char_mod"),
                    "xor_shift": eq_frac("b125_int8_xor_shift"),
                    "even_shift": eq_frac("b125_even_shift_pair"),
                    "gauge_shift": frac_str(Fraction(gauge_shift_ok, 5)),
                },
                "max_drop": PINNED_CONSTANTS["equivariance_max_drop"],
                "required": list(PINNED_CONSTANTS["equivariance_required"]),
            },
            "positive_control": {
                "control_score": frac_str(ctrl_score),
                "min_control": PINNED_CONSTANTS["positive_control_min"],
            },
            "frame_parity": {
                "expected_count": PINNED_CONSTANTS["expected_total_frames"],
                "actual_count": len(rows_7g) + len(rows_wm),
            },
        },
    }


# ============================================================================
# Canonical Byte-Exact README Generator (clean-writing compliant, ZERO floats!)
# ============================================================================
def render_canonical_readme(
    rows_7g: List[Dict[str, str]],
    rows_wm: List[Dict[str, str]],
    cf_eval: Dict[str, Any],
    grade: Dict[str, Any],
    lean_info: Dict[str, Any],
    n_faults: int,
) -> str:
    ane_by_p = {int(r["gauge_p"]): r for r in rows_7g if r["engine"] == "h13_ane"}
    gpu_by_p = {int(r["gauge_p"]): r for r in rows_7g if r["engine"] == "apple7_metal_gpu"}
    amx_by_p = {int(r["gauge_p"]): r for r in rows_7g if r["engine"] == "amx_2p_cpu"}
    wm_p2 = {r["witness"]: r for r in rows_wm if int(r["gauge_p"]) == -2}
    wm_p0 = {r["witness"]: r for r in rows_wm if int(r["gauge_p"]) == 0}
    wm_p16 = {r["witness"]: r for r in rows_wm if int(r["gauge_p"]) == -16}
    wm_p17 = {r["witness"]: r for r in rows_wm if int(r["gauge_p"]) == -17}

    dcs_vals = [to_exact_fraction(ane_by_p[p]["ane0_dcs_rd_kib_per_iter"], "dcs") for p in PINNED_CONSTANTS["gauges_all"]]
    dcs_min_s = decimal_round_half_even(min(dcs_vals), 1)
    dcs_max_s = decimal_round_half_even(max(dcs_vals), 1)
    gpu_lat_m2_s = decimal_round_half_even(to_exact_fraction(gpu_by_p[-2]["latency_us"], "gpu_lat"), 2)
    amx_lat_m2_s = decimal_round_half_even(to_exact_fraction(amx_by_p[-2]["latency_us"], "amx_lat"), 2)
    ane_p17_ideal_mm = int(ane_by_p[-17]["mismatches_vs_ideal_mode"])
    dec_real = int(cf_eval["decoy_trials"]["real_exact_recovered"])
    dec_n = int(cf_eval["decoy_trials"]["n_trials"])
    dec_shuf = int(cf_eval["decoy_trials"]["decoy_shuffled_recovered"])
    dec_wdiag = int(cf_eval["decoy_trials"]["decoy_wrong_diag_recovered"])

    lines: List[str] = [
        "# Walsh-Hadamard Maximin Phase Break and Signed int8 RNE Collisions",
        "",
        "This study proves the exact `m = 5 -> 7` phase break of the continuous Walsh-Hadamard box maximin problem and settles whether signed int8 vectors survive binary16 rounding. It builds explicit `[-125, 125]^256` pairs that collide on GPU and CPU ties-to-even (RNE) hardware while recovering on the Apple H13 Neural Engine (RNA). It is built for Lean 4.36.0 and Apple Silicon verification.",
        "",
        "## Continuous Walsh-Hadamard Maximin Phase Diagram",
        "",
        "Let `H_(2^m)` be the unnormalized Walsh-Hadamard matrix with entries `(-1)^popcount(i & j)`. Define the continuous box maximin `rho_cont(H_(2^m)) = max_{||u||_inf <= 1} min_i |(H_(2^m) u)_i|` and the Boolean vertex maximin `rho_bool(H_(2^m)) = max_{r in {-1, 1}^(2^m)} min_i |(H_(2^m) r)_i|`.",
        "",
        "For every even `m = 2k`, Parseval's identity and bent functions give `rho_bool(H_(2^m)) = rho_cont(H_(2^m)) = 2^k`. For odd `m = 2k + 1`, the continuous value stays pinned to `2^k` through `m = 5`, then breaks strictly upward at `m = 7` while `rho_bool(H_128)` stays pinned at `8` (`m = 1` already has `rho_bool(H_2) = 0 < 1` because `H_2(a, b) = (a + b, a - b)` hits `0` on `{-1, 1}^2`):",
        "",
        "| Dimension `m` (`N = 2^m`) | Boolean `rho_bool(H_N)` | Continuous `rho_cont(H_N)` | Ratio to `2^floor(m/2)` | Proof Method |",
        "| --- | ---: | ---: | ---: | --- |",
        "| Even `m = 2k` | `2^k` | `2^k = sqrt(N)` (exact) | `1.000000` | Parseval + bent functions |",
        "| `m = 1` (`N = 2`) | `0` (exact) | `1 = 2^0` (exact) | `1.000000` | Trivial 1-flat dual (`(1, 0)` witness) |",
        "| `m = 3` (`N = 8`) | `2` (exact) | `2 = 2^1` (exact) | `1.000000` | Every 3-bit function affine on a 2-flat |",
        "| `m = 5` (`N = 32`) | `4` (exact) | `4 = 2^2` (exact) | `1.000000` | Directional 8-point lifting + 3-flat dual |",
        "| `m = 7` (`N = 128`) | `8` (exact) | `2704/327 <= rho_cont < 513/47` | `>= 1.033639` | Mod-8 Parseval + 44-orbit LP + analytic cap |",
        "| `m = 9` (`N = 512`) | open | `>= 58/3 = 19.3333...` | `>= 1.208333` | Solver-free 8-orbit `X^7 mod (X^9+X^4+1)` |",
        "| Odd `m >= 7` | `8` (`m=7`), open (`m>=9`) | `>= (338/327)*2^k` | `>= 1.033639` | Kronecker tensoring with `bent2` from `m = 7` |",
        "| Odd `m >= 9` | open | `>= (29/24)*2^k` | `>= 1.208333` | Kronecker tensoring with `bent2` from `m = 9` |",
        "",
        "At `m = 5`, any 8 points in `F_2^5` contain 4 points with zero XOR sum (the Eight-Point Lemma). Lifting an affine 2-flat of the derivative `f(x) + f(x + a)` yields an affine 3-flat in every nonzero direction `a`, and uniform dual mass on that 3-flat proves `rho_cont(H_32) = 4`. Exhaustive enumeration over all `2^26` normalized cosets confirms the exact minimum is `15` affine 3-flats out of `620` (attained by `0x1b3c00e8` and `208,320` cosets).",
        "",
        "At `m = 7`, mod-8 Parseval proves `rho_bool(H_128) = 8`, whereas a 44-orbit `GL(7, 2)` rational vector `a7 / 327` attains `2704 / 327 = 8.269113...` (`80` tight rows, `52` saturated inputs, matching exact dual `p7`). That establishes the exact `m = 5 -> 7` upward break above `2^k` and the first Boolean-vs-continuous gap for odd `m >= 3` (`8 < 2704/327`).",
        "",
        "At `m = 9`, the finite-field map `X^7 mod (X^9 + X^4 + 1)` partitions `F_2^9` into one singleton and seven 73-element transpose orbits. Assigning `(3, -1, 3, 3, 3, -3, -3, -3) / 3` gives an exact two-valued normalized spectrum `{+58/3 (292 times), -70/3 (220 times)}` (integer numerator vector `a9` has spectrum `{+58 (292 times), -70 (220 times)}`) with matching dual `p9` (`rho_cont(H_512) >= 58/3`). Neither `2704/327` nor `58/3` is claimed as a global optimum.",
        "",
        "## Signed int8 Hardware Separation (`95 <= B_min <= 125`)",
        "",
        "Fix `N = 256` and binary16 (`t = 11`) rounding under any `+-1` diagonal `D` (including `H_256` and `H_256 x bent4`). Under the precision-`11` dyadic model (and finite IEEE-754 binary16 whenever coordinates stay below overflow), any binary16 RNE collision inside `[-B, B]^256` for `B <= 127` must satisfy `||x' - x||_2^2 = 2`. Reducing by signed permutation to `e_0 - e_1` forces a 128-point vector with `rho_cont(H_128) >= 1026 / B`.",
        "",
        "Combining that reduction with the proved analytic cap `rho_cont(H_128) < 513 / 47` proves that binary16 RNE is injective on `[-B, B]^256` for every `B <= 94` (`B_min >= 95`). Conversely, from an explicit 44-orbit integer pair `x125, xp125 in [-125, 125]^256` (`||x125||^2 = 2,675,905`, `||xp125||^2 = 2,676,321`), the diagonal-modulated pair `(D x125, D xp125)` lies in `[-125, 125]^256` and collides on all `256/256` coordinates under `H_256 D` with RNE for every `+-1` diagonal `D`.",
        "",
        "For the same `(D x125, D xp125)` pair, RNA separates `128/256` coordinates and recovers both vectors with zero error and zero side bits (total cell width `W = 128 < 256`). A second witness `(D x126, D xp126)` at `B = 126` (`2,719,529` and `2,719,961`) also collides `256/256` under `H_256 D` with RNE while RNA separates `127/256` (`W = 130 < 256`) and recovers both. The unrestricted single-endpoint minimum squared norm is `2,103,301` (`(1026, -1025, 0...)` vs `(1027, -1026, 0...)`), while `95 <= B_min <= 124` remains open.",
        "",
        "## Live Apple M1 Max 3-Engine Results (`H_256 x bent4`, `S = 1,024` Vectors)",
        "",
        "Each of the `7` power-of-two weight gauges `p in {0, -1, -2, -8, -15, -16, -17}` runs the same `1,024` binary16-exact integer vectors (`262,144` outputs per gauge) across three engines under `.bench_lock` serialization. The batch includes `200` symmetry-generated `B = 125` signed int8 pairs (`400` vectors), `600` signed int8 vectors, the `B = 126` pair, a `B = 94` negative control (`max |x| = 93`), and Q15.16 boundary canaries.",
        "",
        "The Core ML probe pairs `conv_h256_bent4` with five random-weight anchor convolutions and one concat so `MLComputePlan` preferred-device placement assigns all `7` ops to ANE (`ANE: 7, CPU: 0, GPU: 0`, `ANE0 DCS RD` `" + f"{dcs_min_s}..{dcs_max_s}" + " KiB/iter`, mostly anchor-weight reads). All `1,835,008 / 1,835,008` probe outputs match the inferred signed Q15.16 two-stage integer model (`0` raw `uint16` diffs, `0` negative zeros `0x8000`).",
        "",
        "Across all `5` measured lossless gauges `p in {-16, -15, -8, -2, -1}` (inside `[-16, -1]`, where `-32768 * 2^(-p) <= S < 32768 * 2^(-p)` holds on every inner product), H13 ANE matches ideal `R_RNA` bit for bit. The 32-core Apple7 Metal GPU (`simdgroup_float8x8`, `MTLMathModeSafe`, `" + gpu_lat_m2_s + " us` at `p = -2`) and 2P-AMX CPU (`cblas_sgemm` `+128 B` pad + FP16 cast, `" + amx_lat_m2_s + " us` at `p = -2`) match ideal `R_RNE` with `0` raw `uint16` diffs and `0` negative zeros.",
        "",
        "| Gauge `p` | ANE Ops (`A/C/G`) | `ANE0 DCS` (KiB/it) | ANE vs `R_RNA` / 2-Stage | GPU & AMX vs `R_RNE` | 200 `B=125` Pairs (GPU coll / AMX coll / ANE 128-row sep) | ANE Exact Recovery (`int8 / b125`) |",
        "| ---: | --- | ---: | --- | --- | --- | --- |",
    ]
    for p in PINNED_CONSTANTS["gauges_all"]:
        ra, rg, rm = ane_by_p[p], gpu_by_p[p], amx_by_p[p]
        dcs_s = decimal_round_half_even(to_exact_fraction(ra["ane0_dcs_rd_kib_per_iter"], "dcs"), 1)
        lines.append(
            f"| `{p:+d}` | `{ra['ane_ops']}/{ra['cpu_ops']}/{ra['gpu_ops']}` | `{dcs_s}` "
            f"| `{ra['mismatches_vs_ideal_mode']} / {ra['mismatches_vs_hw_model']}` "
            f"| `{rg['mismatches_vs_ideal_mode']} / {rm['mismatches_vs_ideal_mode']}` "
            f"| `{rg['b125_200pairs_metric']}/200` / `{rm['b125_200pairs_metric']}/200` / `{ra['b125_200pairs_metric']}/200` "
            f"| `{ra['int8_600_recovered']}/600`, `{ra['b125_400_recovered']}/400` |"
        )
    lines.extend([
        "",
        "Across all `5` lossless gauges `p in {-16, -15, -8, -2, -1}`, live Metal GPU and live 2P-AMX collide on `200/200` distinct `B = 125` signed int8 pairs (`0/256` diffs), while live H13 ANE separates `200/200` pairs on `128/256` rows and recovers `5,000 / 5,000` vectors (`600/600` int8 and `400/400` `B = 125` per gauge) with zero side bits.",
        "",
        f"At `p = 0`, `+32768` overflows Q15.16 to `+Inf` (`{wm_p0['b125_int8_base']['q15_pos32768_hex']}`) while `-32768` stays finite (`{wm_p0['b125_int8_base']['q15_neg32768_hex']}`). At `p = -17`, per-product Q15.16 rounding produces `{ane_p17_ideal_mm:,}` ideal `R_RNA` diffs and `0/1000` recoveries (`0/200` counts exact 128-row separation, as all `200/200` pairs differ on `256/256` rows), yet `0` raw `uint16` diffs against the two-stage H13 model. Unit `e_0` returns `{wm_p16['b125_int8_base']['unit_e0_ane_hex']}` at both `p = -16` and `p = -17`.",
        "",
        "### Witness Pairs at `p = -2` (Identical Across All 5 Lossless Gauges)",
        "",
        "| Witness Pair | Max `|x|` | `||x||^2` / `||x'||^2` | Metal GPU RNE Diffs | 2P-AMX RNE Diffs | H13 ANE RNA Diffs | ANE Exact Recovery (`c0 & c1`) |",
        "| --- | ---: | --- | ---: | ---: | ---: | --- |",
    ])
    for wname, label in (
        ("b125_int8_base", "`B=125` base signed int8 pair"),
        ("b125_int8_neg", "`B=125` negated pair"),
        ("b125_int8_char_mod", "`B=125` Walsh-character modulated pair"),
        ("b125_int8_xor_shift", "`B=125` XOR-shifted pair"),
        ("b125_even_shift_pair", "`B=125` even-row shifted pair"),
        ("b126_int8_base", "`B=126` signed int8 pair"),
        ("b94_negative_control", "`B<=94` negative control (`max |x| = 93`)"),
    ):
        rw = wm_p2[wname]
        rec_s = f"`{bool(int(rw['ane_decode_c0_exact']))}` & `{bool(int(rw['ane_decode_c1_exact']))}`"
        lines.append(
            f"| {label} | `{rw['box_max_abs']}` | `{int(rw['norm_sq_c0']):,}` / `{int(rw['norm_sq_c1']):,}` "
            f"| `{rw['gpu_rne_bit_diffs']}/256` | `{rw['amx_rne_bit_diffs']}/256` "
            f"| `{rw['ane_rna_bit_diffs']}/256` | {rec_s} |"
        )
    lines.extend([
        "",
        "## Pure-Init Lean 4.36.0 Formalization and Counterfactual Verification",
        "",
        f"The five-module library `S1BMinimax` (`Core`, `SmallOdd`, `Dim7`, `Dim9`, `Int8Box`, `4,311` module lines and `4,715` total Lean lines with `S1BMinimax.lean` and `Check.lean`) is machine-checked in Pure-Init Lean `4.36.0` (`lean/`) with zero Mathlib, zero `sorry`, zero `native_decide`, zero `Classical.choice`, and zero floats. Across all `{lean_info['theorem_count']}` audited declarations (`{PINNED_LEAN_THEOREM_COUNT}` theorems, `{PINNED_LEAN_DEF_COUNT}` defs/instances/inductives), only `{lean_info['axioms_summary']}` appear.",
        "",
        "Lean upper bounds (`m = 1, 3, 5` and `< 513/47`) are formalized over scaled integer vectors `u / M` (covering all rational points in `[-1, 1]^N`). Because each sign-pattern polytope `{u in [-1, 1]^128 : s_i (H u)_i >= 513/47}` has rational coefficients, any real point implies a rational point (contradicting Lean's rational bound), and compactness gives strict `< 513/47` over `R^128`.",
        "",
        "`roundRNE` and `roundRNA` model precision-`t` dyadic rounding, `decodeRNA_zeroBits` is proved sound whenever total width `W < 2^m` (`128 < 256` at `B = 125`), and `s7_optimum`, `s9_optimum`, and `box_bracket_95_125` are kernel-checked.",
        "",
        f"The standalone verifier checks all mathematical certificates and hardware tables in exact `Fraction` arithmetic (zero floats anywhere in the verifier) and builds `data/s1b_counterfactual_verdict.json`. `decoy_collapse` checks `{dec_real}/{dec_n}` real vs `{dec_shuf}/{dec_n}` shuffled and `{dec_wdiag}/{dec_n}` wrong-diagonal decoys, and `equivariance` checks `negation`, `char_mod`, `xor_shift`, `even_shift`, and `gauge_shift` with `max_drop = 0`.",
        "",
        f"`positive_control` checks all live witnesses and recomputed exact certificates (`m = 5`, `m = 7`, `m = 9`, `B = 125`, `B = 126`, `B = 94`, `2,103,301`), and `frame_parity` checks `70/70` unique ordered frames. Smoothed geometric mean (`eps = 1/20`): `final_score = {grade['final_score']}` (`all_gates_passed = {grade['all_gates_passed']}`).",
        "",
        "## Prior Art and Scope Boundaries",
        "",
        "Weak 3-normality of every 5-variable Boolean function (existence of at least one affine 3-flat) was established by S. Dubuc (Ph.D. thesis, Univ. de Caen, 2001) and P. Charpin (Journal of Complexity 20(2-3):245-265, 2004, DOI `10.1016/j.jco.2003.08.010`). Here, the Eight-Point Derivative-Lifting proof strengthens that to an affine 3-flat in every nonzero direction `a` (exact exhaustive minimum `15`), paired with flat-dual LP bounds proving `rho_cont(H_32) = 4`.",
        "",
        "Classical baselines for Boolean Walsh-Hadamard nonlinearity include J. Mykkeltveit (IEEE Trans. Information Theory, 1980, `RM(1, 7)` covering radius `56`), N. J. Patterson and D. H. Wiedemann (IEEE Trans. Information Theory, 1983, `m = 15`), S. Kavut, S. Maitra, and M. D. Yucel (2006/2007), and S. Kavut and M. D. Yucel (2010, `m = 9`).",
        "",
        "For the odd-dimensional asymptotic limit `k -> infinity`, K.-U. Schmidt (Journal of Combinatorial Theory, Series A, 2019, `arXiv:1711.08215`) established Boolean signs with spectral maximum approaching `sqrt(N)`. Fixed-point reversible Walsh-Hadamard integer transforms are classical (W. Philips, K. Denecker, P. De Neve, and S. Van Assche, IEEE Trans. Image Processing, 2000).",
        "",
        "The new contribution here is the exact `m = 5 -> 7` continuous box maximin transition and first Boolean-vs-continuous gap for odd `m >= 3` (`8 < 2704/327 < 513/47`), the solver-free 8-orbit two-valued `{+58/3, -70/3}` witness at `m = 9` (`>= 58/3`, bent-tensoring to all odd `m >= 9`), and the `||x' - x||_2^2 = 2` reduction proving `95 <= B_min <= 125` with explicit live signed int8 GPU/AMX RNE collisions versus zero-bit H13 ANE RNA recovery.",
        "",
        "## Reproducing All Checks",
        "",
        "```sh",
        "# Full offline verification: bidirectional SHA256SUMS, 3-mode Python -I parity, " + str(n_faults) + " kind-pinned faults, Lean 4.36.0 leanchecker --fresh",
        "./r4.sh",
        "",
        "# Build all 3 native Apple Silicon runners (SENSE_DIR=0 portable or default relative SENSE_DIR helper)",
        "make clean && make build SENSE_DIR=0 && make build",
        "```",
        "",
    ])
    return "\n".join(lines)


# ============================================================================
# Lean Source & Exact Unique Ordered Axiom Receipt Verification
# ============================================================================
def verify_lean_bundle(root: Path) -> Dict[str, Any]:
    lean_dir = root / "lean"
    req_lean = [
        "lean-toolchain",
        "lakefile.toml",
        "lake-manifest.json",
        "S1BMinimax.lean",
        "Check.lean",
        "S1BMinimax/Core.lean",
        "S1BMinimax/SmallOdd.lean",
        "S1BMinimax/Dim7.lean",
        "S1BMinimax/Dim9.lean",
        "S1BMinimax/Int8Box.lean",
    ]
    for rel in req_lean:
        p = lean_dir / rel
        check(p.is_file(), "LEAN_FILE_MISSING", f"missing lean/{rel}")
        raw = p.read_bytes()
        check(b"\r" not in raw, "HYGIENE_CRLF", f"CRLF in lean/{rel}")
        txt = raw.decode("utf-8")
        if rel.endswith(".lean"):
            for rx in DISALLOWED_UNTRUSTED_LEAN_TOKENS:
                check(rx.search(txt) is None, "LEAN_UNTRUSTED_TOKEN", f"forbidden token {rx.pattern} in lean/{rel}")

    tc = (lean_dir / "lean-toolchain").read_text(encoding="utf-8").strip()
    check(tc == "leanprover/lean4:v4.36.0", "LEAN_TOOLCHAIN_MISMATCH", f"unexpected toolchain {tc!r}")

    chk_txt = (lean_dir / "Check.lean").read_text(encoding="utf-8")
    expected_decls = [m.group(1) for m in re.finditer(r"^#print axioms (\S+)\s*$", chk_txt, re.MULTILINE)]
    check(len(expected_decls) == len(set(expected_decls)),
          "LEAN_DUPLICATE_AXIOM_AUDIT", "duplicate #print axioms target in lean/Check.lean")
    check(len(expected_decls) == PINNED_LEAN_DECL_COUNT,
          "LEAN_TOO_FEW_AXIOM_AUDITS",
          f"expected {PINNED_LEAN_DECL_COUNT} unique #print axioms in Check.lean, got {len(expected_decls)}")

    receipt_p = root / "data" / "s1b_lean_axioms_receipt.txt"
    check(receipt_p.is_file(), "LEAN_RECEIPT_MISSING", "missing data/s1b_lean_axioms_receipt.txt")
    rraw = receipt_p.read_bytes()
    check(b"\r" not in rraw, "HYGIENE_CRLF", "CRLF in s1b_lean_axioms_receipt.txt")
    rtxt = rraw.decode("utf-8")
    check("leanchecker_fresh_exit=0" in rtxt, "LEAN_CHECKER_MISSING", "leanchecker --fresh exit=0 missing from receipt")
    check("sorryAx" not in rtxt and "Lean.ofReduceBool" not in rtxt and "Lean.trustCompiler" not in rtxt,
          "LEAN_FORBIDDEN_AXIOM", "forbidden axiom in s1b_lean_axioms_receipt.txt")

    ax_lines = [ln.strip() for ln in rtxt.splitlines() if "depends on axioms:" in ln or "does not depend on any axioms" in ln]
    check(len(ax_lines) == len(set(ax_lines)) == PINNED_LEAN_DECL_COUNT,
          "LEAN_TOO_FEW_AXIOM_AUDITS", f"expected {PINNED_LEAN_DECL_COUNT} unique audited declarations, got {len(ax_lines)}")

    got_decls: List[str] = []
    allowed = {"propext", "Quot.sound"}
    seen_axioms = set()
    for ln in ax_lines:
        m_nm = re.match(r"^'(.+?)' (?:depends on axioms:|does not depend on any axioms)", ln)
        check(m_nm is not None, "LEAN_AXIOM_PARSE_ERR", f"cannot parse decl name in: {ln}")
        got_decls.append(m_nm.group(1))
        if "depends on axioms:" in ln:
            m = re.search(r"depends on axioms:\s*\[([^\]]*)\]", ln)
            check(m is not None, "LEAN_AXIOM_PARSE_ERR", f"cannot parse axiom line: {ln}")
            items = [x.strip() for x in m.group(1).split(",") if x.strip()]
            for ax in items:
                check(ax in allowed, "LEAN_FORBIDDEN_AXIOM", f"disallowed axiom {ax!r} in {ln}")
                seen_axioms.add(ax)

    check(got_decls == expected_decls, "LEAN_RECEIPT_DECLARATION_MISMATCH",
          "receipt declaration list does not match lean/Check.lean")
    rec_sha = hashlib.sha256(("\n".join(ax_lines) + "\n").encode("utf-8")).hexdigest()
    check(rec_sha == PINNED_LEAN_RECEIPT_SHA256, "LEAN_RECEIPT_DECLARATION_MISMATCH",
          f"receipt axiom lines SHA-256 mismatch ({rec_sha} != {PINNED_LEAN_RECEIPT_SHA256})")

    ax_summary = "[]" if not seen_axioms else "[" + ", ".join(sorted(seen_axioms)) + "]"
    return {"theorem_count": len(ax_lines), "axioms_summary": ax_summary, "receipt_sha256": rec_sha}


# ============================================================================
# AST & Bidirectional Repo Hygiene Scan (#173, ZERO self-exemption, ZERO floats!)
# ============================================================================
def verify_hygiene(root: Path, *, check_unmanifested: bool = True) -> None:
    expected_set = set(EXPECTED_MANIFEST_FILES)
    found_files = set()
    for p in root.rglob("*"):
        rel = p.relative_to(root).as_posix()
        if rel == "lean/.lake" or rel.startswith("lean/.lake/"):
            continue
        check(not p.is_symlink(), "HYGIENE_SYMLINK", f"forbidden symlink: {rel}")
        check(p.name != "__pycache__", "HYGIENE_PYCACHE", f"forbidden __pycache__: {rel}")
        check(not p.name.endswith((".pyc", ".mlmodelc", ".mlpackage", ".safetensors", ".bin", ".f16", ".f32")),
              "HYGIENE_FORBIDDEN_ARTIFACT", f"forbidden artifact {rel}")
        if p.is_file() and rel != "SHA256SUMS":
            found_files.add(rel)

    if check_unmanifested:
        extra = sorted(found_files - expected_set)
        check(len(extra) == 0, "HYGIENE_UNMANIFESTED_FILE", f"unmanifested files present: {extra}")

    for rel in EXPECTED_MANIFEST_FILES:
        p = root / rel
        check(p.is_file(), "MANIFEST_FILE_MISSING", f"missing {rel}")
        raw = p.read_bytes()
        check(b"\r" not in raw, "HYGIENE_CRLF", f"CRLF in {rel}")
        txt = raw.decode("utf-8")
        check("\u2028" not in txt and "\u2029" not in txt, "HYGIENE_UNICODE_NL", f"U+2028/2029 in {rel}")
        check(txt.endswith("\n"), "HYGIENE_NO_EOF_NL", f"missing trailing LF in {rel}")
        for pat in HOST_LEAK_PATTERNS:
            check(pat not in txt, "HYGIENE_HOST_PATH", f"host leak {pat!r} in {rel}")
        check(FORBIDDEN_TERMS_RE.search(txt) is None, "HYGIENE_FORBIDDEN_TERM", f"forbidden term in {rel}")

        if rel.endswith(".py"):
            tree = ast.parse(txt, filename=rel)
            for node in ast.walk(tree):
                check(not isinstance(node, ast.Assert), "HYGIENE_BARE_ASSERT", f"bare assert in {rel}:{getattr(node, 'lineno', 0)}")
                if rel == "src/verify_s1b_minimax_int8.py":
                    if isinstance(node, ast.Constant) and isinstance(node.value, float):
                        raise VerifyError("HYGIENE_FLOAT_IN_VERIFIER", f"float literal in verifier:{getattr(node, 'lineno', 0)}")
                    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "float":
                        raise VerifyError("HYGIENE_FLOAT_IN_VERIFIER", f"float() call in verifier:{getattr(node, 'lineno', 0)}")
                    if (isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div)
                            and isinstance(node.left, ast.Constant) and isinstance(node.right, ast.Constant)):
                        raise VerifyError("HYGIENE_FLOAT_IN_VERIFIER", f"constant float division in verifier:{getattr(node, 'lineno', 0)}")


# ============================================================================
# Full Study Audit
# ============================================================================
COLS_7G = (
    "gauge_p", "engine", "mode_expected", "total_elements", "mismatches_vs_ideal_mode",
    "mismatches_vs_hw_model", "nonfinite_count", "ane_ops", "gpu_ops", "cpu_ops",
    "ane0_dcs_rd_kib_per_iter", "anchor_nonfinite", "in_strides", "out_strides",
    "int8_600_recovered", "b125_400_recovered", "b125_200pairs_metric", "latency_us",
)
COLS_WM = (
    "gauge_p", "witness", "col0", "col1", "box_max_abs", "norm_sq_c0", "norm_sq_c1",
    "gpu_rne_bit_diffs", "amx_rne_bit_diffs", "ane_rna_bit_diffs",
    "ane_decode_c0_exact", "ane_decode_c1_exact", "w_sum_c0", "w_sum_c1",
    "used_odd_branch_c0", "used_odd_branch_c1", "q15_pos32768_hex",
    "q15_neg32768_hex", "unit_e0_ane_hex",
)


def verify_study(
    root: Path,
    *,
    write_verdict: bool = False,
    write_readme: bool = False,
    check_manifest: bool = True,
    check_readme: bool = True,
    n_faults: int = 60,
) -> Dict[str, Any]:
    got_const_sha = constants_digest()
    check(got_const_sha == PINNED_CONSTANTS_SHA256, "CONSTANTS_DIGEST_MISMATCH",
          f"constants digest mismatch ({got_const_sha} != {PINNED_CONSTANTS_SHA256})")
    ver_disk_txt = (root / "src" / "verify_s1b_minimax_int8.py").read_text(encoding="utf-8")
    check(f'PINNED_CONSTANTS_SHA256 = "{got_const_sha}"' in ver_disk_txt, "CONSTANTS_DIGEST_MISMATCH",
          "on-disk PINNED_CONSTANTS_SHA256 differs from computed constants digest")

    math_res = verify_pure_math_s1b()
    lean_info = verify_lean_bundle(root)

    rows_7g = read_csv_strict(root / "data" / "s1b_silicon_7gauge.csv", COLS_7G)
    rows_wm = read_csv_strict(root / "data" / "s1b_witness_matrix.csv", COLS_WM)
    cf_eval = loads_json_strict(root / "data" / "s1b_counterfactual_eval.json", exact_numbers=True)
    prov = loads_json_strict(root / "data" / "s1b_provenance_and_routing.json", exact_numbers=True)

    exp_7g_keys = [(p, eng) for p in PINNED_CONSTANTS["gauges_all"] for eng in ("h13_ane", "apple7_metal_gpu", "amx_2p_cpu")]
    got_7g_keys = [(int(r["gauge_p"]), r["engine"]) for r in rows_7g]
    check(len(got_7g_keys) == len(set(got_7g_keys)) == PINNED_CONSTANTS["expected_7gauge_rows"],
          "FRAME_DUPLICATE_OR_COUNT", "s1b_silicon_7gauge.csv duplicate or wrong frame count")
    check(got_7g_keys == exp_7g_keys, "FRAME_ORDER_MISMATCH", "s1b_silicon_7gauge.csv frame order mismatch")

    exp_witnesses = tuple(EXPECTED_WITNESS_META.keys())
    exp_wm_keys = [(p, w) for p in PINNED_CONSTANTS["gauges_all"] for w in exp_witnesses]
    got_wm_keys = [(int(r["gauge_p"]), r["witness"]) for r in rows_wm]
    check(len(got_wm_keys) == len(set(got_wm_keys)) == PINNED_CONSTANTS["expected_witness_rows"],
          "FRAME_DUPLICATE_OR_COUNT", "s1b_witness_matrix.csv duplicate or wrong frame count")
    check(got_wm_keys == exp_wm_keys, "FRAME_ORDER_MISMATCH", "s1b_witness_matrix.csv frame order mismatch")

    lossless_p = set(PINNED_CONSTANTS["gauges_lossless"])
    for r in rows_7g:
        p = int(r["gauge_p"])
        eng = r["engine"]
        tot = int(r["total_elements"])
        mm_id = int(r["mismatches_vs_ideal_mode"])
        mm_hw = int(r["mismatches_vs_hw_model"])
        nf = int(r["nonfinite_count"])
        ane_ops = int(r["ane_ops"])
        gpu_ops = int(r["gpu_ops"])
        cpu_ops = int(r["cpu_ops"])
        dcs = to_exact_fraction(r["ane0_dcs_rd_kib_per_iter"], f"dcs(p={p},{eng})")
        lat = to_exact_fraction(r["latency_us"], f"lat(p={p},{eng})")
        check(tot == 262144, "SHAPE_MISMATCH", f"total_elements != 262144 at p={p}/{eng}")
        check(mm_hw == 0, "HW_MODEL_MISMATCH", f"non-zero mismatches_vs_hw_model={mm_hw} at p={p}/{eng}")
        check(int(r["anchor_nonfinite"]) == 0, "ANCHOR_NONFINITE", f"anchor non-finite at p={p}/{eng}")
        if eng == "h13_ane":
            check(r["mode_expected"] == "RNA_2stage_Q15_16", "CLAIM_WITNESS_MISMATCH", "bad ANE mode label")
            check(ane_ops == 7 and cpu_ops == 0 and gpu_ops == 0,
                  "CLAIM_WITNESS_MISMATCH_CPU_FALLBACK", f"ANE placement failed at p={p}")
            check(Fraction(5000) <= dcs <= Fraction(20000),
                  "CLAIM_WITNESS_MISMATCH_CPU_FALLBACK", f"ANE0 DCS RD out of bounds at p={p}: {dcs}")
            check(lat == Fraction(0), "ENGINE_ROUTING_MISMATCH", f"unexpected ANE latency_us at p={p}")
            check(r["in_strides"] == "262144;1024;1024;1" and r["out_strides"] == "327680;1024;1024;1",
                  "STRIDE_MISMATCH", f"unexpected strides at p={p}")
            if p in lossless_p:
                check(mm_id == 0 and nf == 0, "LOSSLESS_ANE_ERROR", f"lossless ANE error at p={p}")
                check(int(r["int8_600_recovered"]) == 600 and int(r["b125_400_recovered"]) == 400
                      and int(r["b125_200pairs_metric"]) == 200,
                      "STRESS_RECOVERY_FAIL", f"stress recovery drop at p={p}")
            elif p == 0:
                check(mm_id == 1 and nf == 1, "BOUNDARY_P0_MISMATCH", f"expected 1 overflow at p=0, got mm={mm_id}, nf={nf}")
                check(int(r["int8_600_recovered"]) == 600 and int(r["b125_400_recovered"]) == 400
                      and int(r["b125_200pairs_metric"]) == 200,
                      "BOUNDARY_P0_MISMATCH", "p=0 stress counts mismatch")
            elif p == -17:
                check(mm_id == 253889 and nf == 0 and int(r["int8_600_recovered"]) == 0
                      and int(r["b125_400_recovered"]) == 0 and int(r["b125_200pairs_metric"]) == 0,
                      "BOUNDARY_P17_MISMATCH", f"p=-17 mismatch (mm={mm_id})")
        elif eng == "apple7_metal_gpu":
            check(r["mode_expected"] == "RNE_f32_to_f16", "CLAIM_WITNESS_MISMATCH", "bad GPU mode label")
            check(ane_ops == 0 and gpu_ops == 1 and cpu_ops == 0 and dcs == Fraction(0),
                  "ENGINE_ROUTING_MISMATCH", f"bad GPU routing cols at p={p}")
            check(r["in_strides"] == "contiguous_256x1024" and r["out_strides"] == "contiguous_256x1024",
                  "STRIDE_MISMATCH", f"bad GPU strides at p={p}")
            check(int(r["int8_600_recovered"]) == -1 and int(r["b125_400_recovered"]) == -1,
                  "ENGINE_ROUTING_MISMATCH", f"unexpected GPU recovery cols at p={p}")
            check(int(r["b125_200pairs_metric"]) == 200, "RNE_COLLISION_COUNT_FAIL", f"GPU B125 collisions != 200 at p={p}")
            check(mm_id == 0 and nf == 0, "RNE_ENGINE_ERROR", f"RNE mismatch on GPU at p={p}")
            check(Fraction(0) < lat < Fraction(500000), "LATENCY_OUT_OF_RANGE", f"bad GPU latency at p={p}")
        elif eng == "amx_2p_cpu":
            check(r["mode_expected"] == "RNE_f32_to_f16", "CLAIM_WITNESS_MISMATCH", "bad AMX mode label")
            check(ane_ops == 0 and gpu_ops == 0 and cpu_ops == 1 and dcs == Fraction(0),
                  "ENGINE_ROUTING_MISMATCH", f"bad AMX routing cols at p={p}")
            check(r["in_strides"] == "pad128B_ld1056" and r["out_strides"] == "pad128B_ld1056",
                  "STRIDE_MISMATCH", f"bad AMX strides at p={p}")
            check(int(r["int8_600_recovered"]) == -1 and int(r["b125_400_recovered"]) == -1,
                  "ENGINE_ROUTING_MISMATCH", f"unexpected AMX recovery cols at p={p}")
            check(int(r["b125_200pairs_metric"]) == 200, "RNE_COLLISION_COUNT_FAIL", f"AMX B125 collisions != 200 at p={p}")
            check(mm_id == 0 and nf == 0, "RNE_ENGINE_ERROR", f"RNE mismatch on AMX at p={p}")
            check(Fraction(0) < lat < Fraction(500000), "LATENCY_OUT_OF_RANGE", f"bad AMX latency at p={p}")

    # Pin EVERY SINGLE CELL of all 49 witness rows across all 7 gauges!
    for r in rows_wm:
        p = int(r["gauge_p"])
        w = r["witness"]
        exp_meta = EXPECTED_WITNESS_META[w]
        got_meta = (
            int(r["col0"]), int(r["col1"]), int(r["box_max_abs"]),
            int(r["norm_sq_c0"]), int(r["norm_sq_c1"]),
        )
        check(got_meta == exp_meta, "WITNESS_METADATA_MISMATCH", f"witness {w} metadata tampered at p={p}: {got_meta} != {exp_meta}")

        exp_hex = EXPECTED_GAUGE_HEX[p]
        got_hex = (r["q15_pos32768_hex"], r["q15_neg32768_hex"], r["unit_e0_ane_hex"])
        if p == 0 and got_hex[:2] != exp_hex[:2]:
            raise VerifyError("Q15_ASYMMETRY_FAIL", f"p=0 +/-32768 hex mismatch: {got_hex}")
        check(got_hex == exp_hex, "UNIT_Q15_LSB_FAIL", f"gauge p={p} hex canaries mismatch: {got_hex} != {exp_hex}")

        got_out = (
            int(r["gpu_rne_bit_diffs"]), int(r["amx_rne_bit_diffs"]), int(r["ane_rna_bit_diffs"]),
            int(r["ane_decode_c0_exact"]), int(r["ane_decode_c1_exact"]),
            int(r["w_sum_c0"]), int(r["w_sum_c1"]),
            int(r["used_odd_branch_c0"]), int(r["used_odd_branch_c1"]),
        )
        if p == -17:
            exp_out = EXPECTED_WITNESS_OUTCOMES_P_M17[w]
            check(got_out == exp_out, "WITNESS_P17_MISMATCH", f"p=-17 witness {w} mismatch: {got_out} != {exp_out}")
        elif p == 0:
            exp_out = EXPECTED_WITNESS_OUTCOMES_GE_M16[w]
            check(got_out == exp_out, "WITNESS_P0_MISMATCH", f"p=0 witness {w} mismatch: {got_out} != {exp_out}")
        else:
            exp_out = EXPECTED_WITNESS_OUTCOMES_GE_M16[w]
            if w == "b94_negative_control":
                check(got_out == exp_out, "NEGATIVE_CONTROL_B94_FAIL", f"b94 negative control mismatch at p={p}")
            else:
                check(got_out == exp_out, "WITNESS_SEPARATION_FAIL", f"witness {w} mismatch at p={p}: {got_out} != {exp_out}")

    # Pin ALL fields of s1b_counterfactual_eval.json strictly!
    check(cf_eval.get("schema") == "s1b_counterfactual_eval.v1", "EVAL_SCHEMA_ERR", "bad eval schema")
    check(cf_eval.get("matrix") == "H_256 x bent4" and cf_eval.get("N") == 256 and cf_eval.get("S") == 1024
          and cf_eval.get("gauges_lossless") == PINNED_CONSTANTS["gauges_lossless"]
          and cf_eval.get("gauges_boundary") == [0, -17],
          "EVAL_FIELD_MISMATCH", "eval top-level metadata tampered")
    dt_chk = cf_eval.get("decoy_trials")
    check(isinstance(dt_chk, dict)
          and set(dt_chk.keys()) == {"n_trials", "real_exact_recovered", "decoy_shuffled_recovered", "decoy_wrong_diag_recovered"}
          and dt_chk.get("n_trials") == 200
          and dt_chk.get("real_exact_recovered") == 200
          and dt_chk.get("decoy_shuffled_recovered") == 0
          and dt_chk.get("decoy_wrong_diag_recovered") == 0,
          "EVAL_DECOY_MISMATCH", f"decoy_trials tampered: {dt_chk!r}")

    mc = cf_eval.get("minimax_exact_certificates")
    expected_mc = {
        "m1_exact": "1",
        "m3_exact": "2",
        "m5_exact": "4",
        "m5_min_affine_3flats": 15,
        "m7_bool_exact": "8",
        "m7_cont_lower": "2704/327",
        "m7_cont_upper_strict": "513/47",
        "m9_cont_lower": "58/3",
        "m9_two_valued_counts": {"pos58": 292, "neg70": 220},
        "box_min_lower": 95,
        "box_min_upper": 125,
        "unrestricted_min_endpoint_sq": 2103301,
    }
    check(mc == expected_mc, "EVAL_CERT_MISMATCH", f"minimax_exact_certificates tampered: {mc!r}")

    rstats = cf_eval.get("raw_uint16_signed_zero_stats")
    check(isinstance(rstats, dict) and set(rstats.keys()) == {str(p) for p in PINNED_CONSTANTS["gauges_all"]},
          "EVAL_FIELD_MISMATCH", "raw_uint16_signed_zero_stats missing gauges")
    for ps_k, obj in rstats.items():
        check(isinstance(obj, dict) and set(obj.keys()) == {
            "ane_raw_vs_2stage", "ane_neg_zero", "gpu_raw_vs_rne", "gpu_neg_zero", "amx_raw_vs_rne", "amx_neg_zero"
        } and all(v == 0 for v in obj.values()),
              "RAW_U16_MISMATCH", f"non-zero raw uint16 or signed-zero diff at p={ps_k}: {obj}")

    fi = cf_eval["frame_inventory"]
    check(fi["actual_7gauge_rows"] == len(rows_7g) and fi["actual_witness_rows"] == len(rows_wm)
          and fi["expected_7gauge_rows"] == PINNED_CONSTANTS["expected_7gauge_rows"]
          and fi["expected_witness_rows"] == PINNED_CONSTANTS["expected_witness_rows"]
          and fi["expected_total_frames"] == PINNED_CONSTANTS["expected_total_frames"]
          and fi["actual_total_frames"] == len(rows_7g) + len(rows_wm) == PINNED_CONSTANTS["expected_total_frames"],
          "FRAME_INVENTORY_MISMATCH", "frame_inventory count mismatch")

    check(prov.get("schema") == "s1b_provenance_and_routing.v1", "PROV_SCHEMA_ERR", "bad provenance schema")
    slices_prov = prov.get("ant_router_slices", [])
    check(len(slices_prov) >= 4 and all(len(s.get("task_sha256", "")) == 64 for s in slices_prov if "task_sha256" in s),
          "PROV_ROUTING_ERR", "invalid ant_router provenance")

    canonical_verdict = build_grader_verdict(rows_7g, rows_wm, cf_eval, math_res)
    verdict_p = root / "data" / "s1b_counterfactual_verdict.json"
    verdict_bytes = (json.dumps(canonical_verdict, indent=2, sort_keys=True, ensure_ascii=True, allow_nan=False) + "\n").encode("utf-8")
    if write_verdict:
        verdict_p.write_bytes(verdict_bytes)
    else:
        check(verdict_p.is_file(), "VERDICT_MISSING", "missing data/s1b_counterfactual_verdict.json")
        loaded_verdict = loads_json_strict(verdict_p, exact_numbers=True)
        check(loaded_verdict == canonical_verdict, "VERDICT_DRIFT",
              "s1b_counterfactual_verdict.json does not match grader-derived canonical verdict")
    grade = grade_counterfactual_verdict(canonical_verdict)
    check(grade["all_gates_passed"] is True and grade["final_score"] == "1.000000000000",
          "COUNTERFACTUAL_GATE_FAIL", f"counterfactual grade failed: {grade}")

    canonical_readme = render_canonical_readme(rows_7g, rows_wm, cf_eval, grade, lean_info, n_faults)
    readme_p = root / "README.md"
    if write_readme:
        readme_p.write_bytes(canonical_readme.encode("utf-8"))
    elif check_readme:
        check(readme_p.is_file(), "README_MISSING", "missing README.md")
        got_bytes = readme_p.read_bytes()
        exp_bytes = canonical_readme.encode("utf-8")
        check(got_bytes == exp_bytes, "README_BYTE_MISMATCH", "README.md raw bytes differ from canonical output")
        r_txt = got_bytes.decode("utf-8")
        check("Neither `2704/327` nor `58/3` is claimed as a global optimum." in r_txt,
              "CLAIM_BOUNDARY_MISSING", "missing explicit non-optimality boundary")
        for cite in ("S. Dubuc", "P. Charpin", "J. Mykkeltveit", "N. J. Patterson", "S. Kavut", "K.-U. Schmidt", "W. Philips"):
            check(cite in r_txt, "PRIOR_ART_MISSING", f"missing required Gate 9 citation {cite!r}")

    verify_hygiene(root, check_unmanifested=True)

    if check_manifest:
        sums_p = root / "SHA256SUMS"
        check(sums_p.is_file(), "MANIFEST_MISSING", "missing SHA256SUMS")
        sraw = sums_p.read_bytes()
        check(b"\r" not in sraw, "HYGIENE_CRLF", "CRLF in SHA256SUMS")
        entries: Dict[str, str] = {}
        for ln in sraw.decode("utf-8").splitlines():
            m = re.fullmatch(r"([0-9a-f]{64})  (.+)", ln)
            check(m is not None, "MANIFEST_MALFORMED", f"bad SHA256SUMS line: {ln!r}")
            dig, rel = m.group(1), m.group(2)
            check(rel not in entries, "MANIFEST_DUPLICATE", f"duplicate entry {rel}")
            entries[rel] = dig
        check(tuple(sorted(entries.keys())) == tuple(sorted(EXPECTED_MANIFEST_FILES)),
              "MANIFEST_FILE_SET_MISMATCH", "SHA256SUMS file set differs from pinned manifest")
        for rel, exp_dig in entries.items():
            got_dig = hashlib.sha256((root / rel).read_bytes()).hexdigest()
            check(got_dig == exp_dig, "MANIFEST_HASH_MISMATCH", f"SHA-256 mismatch on {rel}")

    return {
        "status": "PASS",
        "constants_sha256": got_const_sha,
        "math": math_res,
        "lean": lean_info,
        "counterfactual_grade": grade,
        "frames_verified": len(rows_7g) + len(rows_wm),
    }


# ============================================================================
# Kind-Pinned Planted-Fault Self-Test (#171, #175): 60 faults!
# ============================================================================
def run_kind_pinned_fault_tests(root: Path) -> Tuple[int, int]:
    """Run 60 kind-pinned planted faults on temp copies; every fault MUST fail with expected code."""

    def edit_text(base: Path, rel: str, fn: Callable[[str], str]) -> None:
        p = base / rel
        p.write_bytes(fn(p.read_bytes().decode("utf-8")).encode("utf-8"))

    def edit_csv_cell(base: Path, rel: str, row_idx: int, col: str, new_val: str) -> None:
        p = base / rel
        lines = p.read_text(encoding="utf-8").splitlines()
        hdr = next(csv.reader([lines[0]]))
        ci = hdr.index(col)
        rec = next(csv.reader([lines[row_idx]]))
        rec[ci] = new_val
        lines[row_idx] = ",".join(rec)
        p.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))

    def edit_json(base: Path, rel: str, fn: Callable[[Dict[str, Any]], None]) -> None:
        p = base / rel
        obj = json.loads(p.read_text(encoding="utf-8"))
        fn(obj)
        p.write_bytes((json.dumps(obj, indent=2, sort_keys=True) + "\n").encode("utf-8"))

    def dup_first_print_axiom(s: str) -> str:
        lns = s.splitlines()
        idxs = [i for i, ln in enumerate(lns) if ln.startswith("#print axioms ")]
        lns[idxs[1]] = lns[idxs[0]]
        return "\n".join(lns) + "\n"

    def rename_first_receipt_decl(s: str) -> str:
        return re.sub(r"^'[^']+'", "'S1BMinimax.renamedDecl'", s, count=1, flags=re.MULTILINE)

    faults: List[Tuple[str, str, Callable[[Path], None], bool]] = [
        ("f01_manifest_tamper_byte", "MANIFEST_HASH_MISMATCH",
         lambda b: edit_text(b, "r4.sh", lambda s: s + "# tamper\n"), True),
        ("f02_manifest_missing_entry", "MANIFEST_FILE_SET_MISMATCH",
         lambda b: edit_text(b, "SHA256SUMS", lambda s: "\n".join(s.splitlines()[:-1]) + "\n"), True),
        ("f03_manifest_duplicate_entry", "MANIFEST_DUPLICATE",
         lambda b: edit_text(b, "SHA256SUMS", lambda s: s + s.splitlines()[0] + "\n"), True),
        ("f04_readme_u2028_newline", "README_BYTE_MISMATCH",
         lambda b: edit_text(b, "README.md", lambda s: s.replace("\n", "\u2028", 1)), False),
        ("f05_readme_drop_eof_nl", "README_BYTE_MISMATCH",
         lambda b: (b / "README.md").write_bytes((b / "README.md").read_bytes()[:-1]), False),
        ("f06_readme_crlf", "README_BYTE_MISMATCH",
         lambda b: (b / "README.md").write_bytes((b / "README.md").read_bytes().replace(b"\n", b"\r\n", 1)), False),
        ("f07_host_path_leak", "HYGIENE_HOST_PATH",
         lambda b: edit_text(b, "r4.sh", lambda s: s + "# /" + "Users" + "/leak\n"), False),
        ("f08_forbidden_term_hit", "HYGIENE_FORBIDDEN_TERM",
         lambda b: edit_text(b, "r4.sh", lambda s: s + "# " + "na" + "l\n"), False),
        ("f09_bare_assert_in_py", "HYGIENE_BARE_ASSERT",
         lambda b: edit_text(b, "src/run_s1b_silicon_study.py", lambda s: s + "assert True\n"), False),
        ("f10_pycache_stray", "HYGIENE_PYCACHE",
         lambda b: (b / "src" / "__pycache__").mkdir(), False),
        ("f11_binary_artifact_stray", "HYGIENE_FORBIDDEN_ARTIFACT",
         lambda b: (b / "data" / "leak.f16").write_bytes(b"\x00\x00"), False),
        ("f12_csv_empty_no_input", "CS33_NO_INPUT",
         lambda b: (b / "data" / "s1b_silicon_7gauge.csv").write_bytes(b""), False),
        ("f13_csv_ragged_row", "CSV_RAGGED_ROW",
         lambda b: edit_text(b, "data/s1b_silicon_7gauge.csv", lambda s: "\n".join([s.splitlines()[0], s.splitlines()[1] + ",extra"] + s.splitlines()[2:]) + "\n"), False),
        ("f14_json_duplicate_key", "DUPLICATE_JSON_KEY",
         lambda b: (b / "data" / "s1b_counterfactual_eval.json").write_bytes(b'{"a":1,"a":2}\n'), False),
        ("f15_json_nan_constant", "NON_FINITE_JSON",
         lambda b: (b / "data" / "s1b_counterfactual_eval.json").write_bytes(b'{"a":NaN}\n'), False),
        ("f16_verdict_binary_float_forbidden", "FLOAT_FORBIDDEN",
         lambda b: edit_text(b, "data/s1b_counterfactual_verdict.json", lambda s: s.replace('"0"', "0.0", 1)), False),
        ("f17_verdict_drift_tampered", "VERDICT_DRIFT",
         lambda b: edit_json(b, "data/s1b_counterfactual_verdict.json", lambda o: o["gates"]["positive_control"].__setitem__("min_control", "1/2")), False),
        ("f18_witness_swap_cpu_fallback_ops", "CLAIM_WITNESS_MISMATCH_CPU_FALLBACK",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 4, "cpu_ops", "7"), False),
        ("f19_witness_swap_zero_ane_dcs", "CLAIM_WITNESS_MISMATCH_CPU_FALLBACK",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 4, "ane0_dcs_rd_kib_per_iter", "0.0"), False),
        ("f20_witness_swap_half8x8_gpu", "CLAIM_WITNESS_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 5, "mode_expected", "simdgroup_half8x8"), False),
        ("f21_duplicate_frame_substitution", "FRAME_DUPLICATE_OR_COUNT",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 4, "gauge_p", "0"), False),
        ("f22_frame_order_swap", "FRAME_ORDER_MISMATCH",
         lambda b: edit_text(b, "data/s1b_silicon_7gauge.csv", lambda s: "\n".join([s.splitlines()[0], s.splitlines()[2], s.splitlines()[1]] + s.splitlines()[3:]) + "\n"), False),
        ("f23_lossless_ane_bit_mismatch", "LOSSLESS_ANE_ERROR",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 7, "mismatches_vs_ideal_mode", "1"), False),
        ("f24_hw_model_mismatch", "HW_MODEL_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 19, "mismatches_vs_hw_model", "1"), False),
        ("f25_stress_recovery_drop", "STRESS_RECOVERY_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 7, "b125_400_recovered", "399"), False),
        ("f26_gpu_b125_collision_drop", "RNE_COLLISION_COUNT_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 8, "b125_200pairs_metric", "199"), False),
        ("f27_amx_b125_collision_drop", "RNE_COLLISION_COUNT_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 9, "b125_200pairs_metric", "199"), False),
        ("f28_p0_overflow_missing", "BOUNDARY_P0_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 1, "mismatches_vs_ideal_mode", "0"), False),
        ("f29_p17_no_per_mac_collapse", "BOUNDARY_P17_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 19, "mismatches_vs_ideal_mode", "0"), False),
        ("f30_b125_witness_fails_gpu_collision", "WITNESS_SEPARATION_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 15, "gpu_rne_bit_diffs", "128"), False),
        ("f31_b125_witness_fails_ane_separation", "WITNESS_SEPARATION_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 15, "ane_rna_bit_diffs", "0"), False),
        ("f32_b126_witness_sep_tampered", "WITNESS_SEPARATION_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 20, "ane_rna_bit_diffs", "128"), False),
        ("f33_b94_negative_control_collides", "NEGATIVE_CONTROL_B94_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 21, "gpu_rne_bit_diffs", "0"), False),
        ("f34_q15_asymmetry_hex_tamper", "Q15_ASYMMETRY_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 1, "q15_pos32768_hex", "0x7800"), False),
        ("f35_unit_e0_hex_tamper", "UNIT_Q15_LSB_FAIL",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 43, "unit_e0_ane_hex", "0x0000"), False),
        ("f36_witness_metadata_box_tampered", "WITNESS_METADATA_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 15, "box_max_abs", "124"), False),
        ("f37_witness_metadata_norm_tampered", "WITNESS_METADATA_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 15, "norm_sq_c0", "2675904"), False),
        ("f38_witness_p0_ane_diffs_zeroed", "WITNESS_P0_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 1, "ane_rna_bit_diffs", "0"), False),
        ("f39_witness_p17_decode_forged", "WITNESS_P17_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_witness_matrix.csv", 43, "ane_decode_c0_exact", "1"), False),
        ("f40_gpu_claims_cpu_routing", "ENGINE_ROUTING_MISMATCH",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 5, "cpu_ops", "1"), False),
        ("f41_ane_dcs_inf_rejected", "FLOAT_FORBIDDEN",
         lambda b: edit_csv_cell(b, "data/s1b_silicon_7gauge.csv", 4, "ane0_dcs_rd_kib_per_iter", "inf"), False),
        ("f42_eval_decoy_tampered", "EVAL_DECOY_MISMATCH",
         lambda b: edit_json(b, "data/s1b_counterfactual_eval.json", lambda o: o["decoy_trials"].__setitem__("decoy_shuffled_recovered", 1)), False),
        ("f43_eval_cert_tampered", "EVAL_CERT_MISMATCH",
         lambda b: edit_json(b, "data/s1b_counterfactual_eval.json", lambda o: o["minimax_exact_certificates"].__setitem__("box_min_upper", 124)), False),
        ("f44_eval_raw_u16_tampered", "RAW_U16_MISMATCH",
         lambda b: edit_json(b, "data/s1b_counterfactual_eval.json", lambda o: o["raw_uint16_signed_zero_stats"]["-2"].__setitem__("ane_neg_zero", 1)), False),
        ("f45_eval_frame_inventory_tampered", "FRAME_INVENTORY_MISMATCH",
         lambda b: edit_json(b, "data/s1b_counterfactual_eval.json", lambda o: o["frame_inventory"].__setitem__("actual_total_frames", 69)), False),
        ("f46_lean_sorry_injected", "LEAN_UNTRUSTED_TOKEN",
         lambda b: edit_text(b, "lean/S1BMinimax/Int8Box.lean", lambda s: s + "\n-- sorry\n"), False),
        ("f47_lean_native_decide_injected", "LEAN_UNTRUSTED_TOKEN",
         lambda b: edit_text(b, "lean/S1BMinimax/Dim7.lean", lambda s: s + "\n-- native_decide\n"), False),
        ("f48_lean_receipt_sorryax", "LEAN_FORBIDDEN_AXIOM",
         lambda b: edit_text(b, "data/s1b_lean_axioms_receipt.txt", lambda s: s + "'foo' depends on axioms: [sorryAx]\n"), False),
        ("f49_lean_receipt_classical_choice", "LEAN_FORBIDDEN_AXIOM",
         lambda b: edit_text(b, "data/s1b_lean_axioms_receipt.txt", lambda s: s.replace("[propext]", "[Classical.choice]", 1) if "[propext]" in s else s.replace("does not depend on any axioms", "depends on axioms: [Classical.choice]", 1)), False),
        ("f50_lean_receipt_no_leanchecker", "LEAN_CHECKER_MISSING",
         lambda b: edit_text(b, "data/s1b_lean_axioms_receipt.txt", lambda s: s.replace("leanchecker_fresh_exit=0", "leanchecker_skipped")), False),
        ("f51_lean_check_dup_target", "LEAN_DUPLICATE_AXIOM_AUDIT",
         lambda b: edit_text(b, "lean/Check.lean", dup_first_print_axiom), False),
        ("f52_lean_receipt_decl_renamed", "LEAN_RECEIPT_DECLARATION_MISMATCH",
         lambda b: edit_text(b, "data/s1b_lean_axioms_receipt.txt", rename_first_receipt_decl), False),
        ("f53_unmanifested_file_added", "HYGIENE_UNMANIFESTED_FILE",
         lambda b: (b / "data" / "extra.csv").write_text("a,b\n1,2\n", encoding="utf-8"), False),
        ("f54_float_literal_in_verifier", "HYGIENE_FLOAT_IN_VERIFIER",
         lambda b: edit_text(b, "src/verify_s1b_minimax_int8.py", lambda s: s + "_LEAK = 0.05\n"), False),
        ("f55_constants_digest_drift", "CONSTANTS_DIGEST_MISMATCH",
         lambda b: edit_text(b, "src/verify_s1b_minimax_int8.py", lambda s: s.replace(PINNED_CONSTANTS_SHA256, "0" * 64, 1)), False),
        ("f56_symlink_forbidden", "HYGIENE_SYMLINK",
         lambda b: (b / "data" / "sym_link.csv").symlink_to(b / "data" / "s1b_silicon_7gauge.csv"), False),
    ]

    passed = 0
    total_count = len(faults) + 4
    for name, exp_code, mutator, chk_man in faults:
        with tempfile.TemporaryDirectory(prefix="s1b_fault_") as td:
            dst = Path(td) / "study"
            shutil.copytree(root, dst, ignore=shutil.ignore_patterns(".lake", "__pycache__"))
            mutator(dst)
            try:
                verify_study(
                    dst,
                    check_manifest=chk_man,
                    check_readme=(name.startswith("f04_") or name.startswith("f05_") or name.startswith("f06_")),
                    n_faults=total_count,
                )
                raise RuntimeError(f"FAULT_NOT_CAUGHT: {name} passed unexpectedly!")
            except VerifyError as ve:
                if ve.code != exp_code:
                    raise RuntimeError(f"FAULT_WRONG_CODE: {name} expected {exp_code}, got {ve.code} ({ve.message})")
                passed += 1

    # Additional 4 direct exact-Fraction counterfactual grader gate-zeroing tests (f57..f60 -> total = 60!)
    base_v = loads_json_strict(root / "data" / "s1b_counterfactual_verdict.json", exact_numbers=True)

    v57 = json.loads(json.dumps(base_v))
    v57["gates"]["decoy_collapse"]["decoy_score"] = "1/2"
    g57 = grade_counterfactual_verdict(v57)
    check(not g57["all_gates_passed"] and g57["final_score"] == "0.000000000000" and not g57["gates"]["decoy_collapse"]["passed"],
          "GRADER_DECOY_FAIL", "decoy survival did not zero score")
    passed += 1

    v58 = json.loads(json.dumps(base_v))
    v58["gates"]["equivariance"]["base_score"] = "3/5"
    v58["gates"]["equivariance"]["perturbed_scores"] = {k: "0" for k in PINNED_CONSTANTS["equivariance_required"]}
    v58["gates"]["equivariance"]["max_drop"] = "3/5"
    g58 = grade_counterfactual_verdict(v58)
    check(not g58["all_gates_passed"] and g58["final_score"] == "0.000000000000"
          and g58["gates"]["decoy_collapse"]["passed"] and not g58["gates"]["equivariance"]["passed"],
          "GRADER_VACUOUS_EQ_FAIL", "vacuous equivariance did not isolate and fail")
    passed += 1

    v59 = json.loads(json.dumps(base_v))
    del v59["gates"]["equivariance"]["perturbed_scores"]["even_shift"]
    g59 = grade_counterfactual_verdict(v59)
    check(not g59["all_gates_passed"] and g59["final_score"] == "0.000000000000" and not g59["gates"]["equivariance"]["passed"],
          "GRADER_MISSING_PERT_FAIL", "missing required perturbation did not fail")
    passed += 1

    v60 = json.loads(json.dumps(base_v))
    v60["gates"]["frame_parity"]["actual_count"] = 69
    g60 = grade_counterfactual_verdict(v60)
    check(not g60["all_gates_passed"] and g60["final_score"] == "0.000000000000" and not g60["gates"]["frame_parity"]["passed"],
          "GRADER_FRAME_PARITY_FAIL", "frame parity mismatch did not zero score")
    passed += 1

    return passed, total_count


def main() -> int:
    ap = argparse.ArgumentParser(description="Verify Track S1-B (Lean 4.36.0 + 3-Engine M1 Max + Counterfactual Harness)")
    ap.add_argument("--write-verdict", action="store_true", help="Write grader-authored data/s1b_counterfactual_verdict.json")
    ap.add_argument("--write-readme", action="store_true", help="Write canonical README.md")
    ap.add_argument("--skip-manifest", action="store_true", help="Skip SHA256SUMS check (only during pre-seal generation)")
    ap.add_argument("--fault-test", action="store_true", help="Run all 60 kind-pinned planted-fault tests")
    ap.add_argument("--out-json", type=str, default="", help="Write canonical verification summary JSON")
    args = ap.parse_args()

    res = verify_study(
        STUDY_ROOT,
        write_verdict=args.write_verdict,
        write_readme=args.write_readme,
        check_manifest=not args.skip_manifest,
        check_readme=not args.write_readme,
        n_faults=60,
    )
    if args.fault_test:
        p_cnt, t_cnt = run_kind_pinned_fault_tests(STUDY_ROOT)
        res["fault_test"] = {"passed": p_cnt, "total": t_cnt}

    out_txt = json.dumps(res, indent=2, sort_keys=True) + "\n"
    if args.out_json:
        Path(args.out_json).write_bytes(out_txt.encode("utf-8"))
    print(out_txt, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
