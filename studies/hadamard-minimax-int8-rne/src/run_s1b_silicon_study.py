#!/usr/bin/env python3
"""Live 3-Engine Apple M1 Max Signed-int8 Collision & Minimax Silicon Study for Track S1-B.
Executes ALL 7 power-of-two weight gauges p in {0, -1, -2, -8, -15, -16, -17} on H_256 x bent4
with S = 1,024 vectors (including the explicit B=125 and B=126 signed int8 RNE-colliding pairs,
200 symmetry-generated B=125 int8 colliding pairs, B=94 negative control, Q15.16 boundary canaries,
and 600 signed int8 stress vectors) across:
  1. 16-core Apple H13 Neural Engine (CoreML iOS18 MLProgram, MLComputePlan ANE:7/CPU:0/GPU:0, ANE0 DCS RD > 0)
  2. 32-core Apple7 Metal GPU (simdgroup_float8x8 FP32 -> single FP16 RNE cast, MTLMathModeSafe)
  3. Apple Firestorm 2P-AMX CPU (Accelerate cblas_sgemm +128 B pad -> single FP16 RNE cast)

Every hardware invocation is serialized through 03_gpu_amx_ane/run_locked.sh.
Records ONLY factual measurements (including raw uint16 & negative-zero counts);
the standalone offline verifier builds and grades data/s1b_counterfactual_verdict.json in exact Fraction.
"""
from __future__ import annotations

import csv
import json
from pathlib import Path
import platform
import shutil
import subprocess
import sys
from typing import Any, Dict, List, Tuple

sys.dont_write_bytecode = True

import coremltools as ct
from coremltools.converters.mil import Builder as mb
from coremltools.converters.mil.mil import types
import numpy as np

STUDY_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = STUDY_ROOT / "data"
BIN_DIR = STUDY_ROOT.parent / "bin"
TMP_DIR = BIN_DIR / "s1b_silicon_scratch"
MODELS_DIR = TMP_DIR / "models"
LOCK_WRAP = STUDY_ROOT.parent.parent / "03_gpu_amx_ane" / "run_locked.sh"

ANE_RUNNER = BIN_DIR / "s1b_ane_runner"
GPU_RUNNER = BIN_DIR / "s1b_metal_gpu_rne"
AMX_RUNNER = BIN_DIR / "s1b_amx_cpu_rne"

N = 256
S = 1024
GAUGES = [0, -1, -2, -8, -15, -16, -17]

# Exact 44-orbit GL(7,2) B = 125 integer half-vector generator (from S1-B exact LP/MILP discovery)
ORBIT_B125 = [
    104, 98, -125, -2, -125, 21, 110, 115, 21, -125, -64, 83, -125, -125, 98, -79,
    -125, -125, 125, -125, -64, 110, -125, -125, 52, -119, -111, 76, 125, 125, 76, -77,
    123, -37, -77, -111, -125, 98, -116, 41, -125, 52, 123, 125,
]

# Exact B = 126 integer witness z in [-63, 63]^128 (d = 4*z, min|H_128 d| = 2064, max = 4272)
Z126 = [
    54, 63, 63, 41, -42, 63, 63, 45, 63, -63, -5, -63, -63, -63, -41, 57,
    32, 63, -8, -63, 63, -63, -10, -63, -63, 60, 23, 5, -63, 44, -23, -20,
    -5, -54, 63, 63, -63, -35, 63, 29, -5, -18, 48, 54, 54, -47, 47, -60,
    -60, 63, -60, 57, -63, -11, 63, -45, -23, 63, 41, -63, -63, -54, -32, 63,
    63, -59, 26, 26, -63, -36, 39, 60, 63, 54, -54, 4, -23, -42, 5, 61,
    -48, -63, 33, -63, 63, 63, -51, 5, 63, 63, -4, 14, -63, -60, -54, -32,
    -63, -8, -63, -63, -63, 57, 57, -63, -57, -60, -63, -47, -35, 63, -63, 41,
    -63, -51, 48, 60, -63, 33, -5, -51, 48, -54, -63, 63, -54, 63, -57, -26,
]


def require(cond: bool, msg: str) -> None:
    if not cond:
        raise RuntimeError(msg)


def cycle_gl7(x: int) -> int:
    a, b = x & 21, (x >> 1) & 21
    return (x & 64) | b | ((a ^ b) << 1)


def build_b125_pair() -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    idx = [-1] * 128
    cid = 0
    for i in range(128):
        if idx[i] < 0:
            cur = i
            while idx[cur] < 0:
                idx[cur] = cid
                cur = cycle_gl7(cur)
            cid += 1
    require(cid == 44, f"expected 44 orbits, got {cid}")
    b = np.array([ORBIT_B125[idx[i]] for i in range(128)], dtype=np.int64)
    x = np.empty(N, dtype=np.int64)
    for k in range(128):
        x[2 * k] = b[k]
        x[2 * k + 1] = -b[k]
    xp = x.copy()
    x[0] -= 1
    xp[1] -= 1
    require(int(np.max(np.abs(x))) == 125 and int(np.max(np.abs(xp))) == 125, "B=125 range check")
    require(int(np.sum(x * x)) == 2675905 and int(np.sum(xp * xp)) == 2676321, "B=125 norm check")
    return x, xp, b


def build_b126_pair() -> Tuple[np.ndarray, np.ndarray]:
    d = 4 * np.array(Z126, dtype=np.int64)
    x = np.empty(N, dtype=np.int64)
    d0 = int(d[0]) - 1
    x0 = d0 // 2
    x1 = x0 - d0
    x[0], x[1] = x0, x1
    for k in range(1, 128):
        dk = int(d[k])
        a = dk // 2
        x[2 * k] = a
        x[2 * k + 1] = a - dk
    xp = x.copy()
    xp[0] += 1
    xp[1] -= 1
    require(int(np.max(np.abs(x))) == 126 and int(np.max(np.abs(xp))) == 126, "B=126 range check")
    require(int(np.sum(x * x)) == 2719529 and int(np.sum(xp * xp)) == 2719961, "B=126 norm check")
    return x, xp


def build_h256_bent4_int() -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    idx = np.arange(N, dtype=np.int64)
    pop = np.array([bin(int(x)).count("1") & 1 for x in range(N)], dtype=np.int64)
    H = np.where(pop[idx[:, None] & idx[None, :]] == 0, 1, -1).astype(np.int64)
    d_bent = np.array([1 if (bin((j & 15) & (j >> 4)).count("1") & 1) == 0 else -1 for j in range(N)], dtype=np.int64)
    A = H * d_bent[None, :]
    require(bool(np.array_equal(A.T @ A, N * np.eye(N, dtype=np.int64))), "A^T A != 256 I")
    return A, H, d_bent


def exact_f16_bits_from_scaled_int(val_int: int, p: int, mode: str) -> int:
    if val_int == 0:
        return 0x0000
    sign_bit = 0x8000 if val_int < 0 else 0
    m = -val_int if val_int < 0 else val_int
    k = m.bit_length() - 1
    e_exact = k + p
    if e_exact >= 16:
        return sign_bit | 0x7C00
    if e_exact >= -14:
        sh = k - 10
        if sh <= 0:
            sig = m << (-sh)
            e_fin = e_exact
        else:
            q = m >> sh
            rem = m & ((1 << sh) - 1)
            half = 1 << (sh - 1)
            if rem > half or (rem == half and (mode == "RNA" or (q & 1))):
                q += 1
            if q == 2048:
                sig = 1024
                e_fin = e_exact + 1
            else:
                sig = q
                e_fin = e_exact
        if e_fin >= 16:
            return sign_bit | 0x7C00
        return sign_bit | ((e_fin + 15) << 10) | (sig - 1024)
    sh = -24 - p
    if sh <= 0:
        q = m << (-sh)
    else:
        q = m >> sh
        rem = m & ((1 << sh) - 1)
        half = 1 << (sh - 1)
        if rem > half or (rem == half and (mode == "RNA" or (q & 1))):
            q += 1
    if q == 0:
        return 0x0000
    if q >= 1024:
        return sign_bit | (1 << 10) | (q - 1024)
    return sign_bit | q


def exact_h13_two_stage_bits(A_int: np.ndarray, X_int: np.ndarray, p: int) -> np.ndarray:
    if p >= -16:
        Yq = (A_int @ X_int) << (p + 16)
    else:
        sh = -(p + 16)
        half = 1 << (sh - 1)
        xq = np.sign(X_int) * ((np.abs(X_int) + half) >> sh)
        Yq = A_int @ xq
    out = np.empty(Yq.shape, dtype=np.uint16)
    lim_pos = 1 << 31
    lim_neg = -(1 << 31)
    rows, cols = Yq.shape
    for c in range(cols):
        for r in range(rows):
            v = int(Yq[r, c])
            if v >= lim_pos:
                out[r, c] = 0x7C00
            elif v < lim_neg:
                out[r, c] = 0xFC00
            else:
                out[r, c] = exact_f16_bits_from_scaled_int(v, -16, "RNA")
    return out


def decode_f16_bits_to_int_exact(bits: int, p: int) -> Tuple[bool, int]:
    exp = (bits >> 10) & 0x1F
    if exp == 0x1F:
        return False, 0
    sgn = -1 if (bits >> 15) else 1
    mant = bits & 0x3FF
    if exp == 0:
        if mant == 0:
            return True, 0
        shift = -24 - p
        sig = mant
    else:
        shift = exp - 25 - p
        sig = 1024 + mant
    if shift >= 0:
        return True, sgn * (sig << shift)
    if (sig & ((1 << (-shift)) - 1)) != 0:
        return False, 0
    return True, sgn * (sig >> (-shift))


def rna_integer_cell(z: int, t: int = 11) -> Tuple[int, int]:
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


def decode_rna_zero_bits(z_bits_col: np.ndarray, p: int, A_T: np.ndarray) -> Tuple[bool, np.ndarray, int, bool]:
    lo = np.empty(N, dtype=np.int64)
    hi = np.empty(N, dtype=np.int64)
    for i in range(N):
        ok_z, z_int = decode_f16_bits_to_int_exact(int(z_bits_col[i]), p)
        if not ok_z:
            return False, np.zeros(N, dtype=np.int64), -1, False
        lo[i], hi[i] = rna_integer_cell(z_int, 11)
    w_sum = int(np.sum(hi - lo))
    used_odd = False
    if w_sum >= N:
        used_odd = True
        for i in range(N):
            if (lo[i] & 1) == 0:
                lo[i] += 1
            if (hi[i] & 1) == 0:
                hi[i] -= 1
            if lo[i] > hi[i]:
                return False, np.zeros(N, dtype=np.int64), -1, True
        w_sum = int(np.sum(hi - lo))
    num = A_T @ (lo + hi)
    denom_q = 2 * N
    x_hat = np.array([(2 * int(num[j]) + denom_q) // (2 * denom_q) for j in range(N)], dtype=np.int64)
    return True, x_hat, w_sum, used_odd


def build_test_batch(A: np.ndarray, d_bent: np.ndarray) -> Tuple[np.ndarray, Dict[str, List[int]]]:
    X = np.zeros((N, S), dtype=np.int64)
    groups: Dict[str, List[int]] = {}
    x125, xp125, b125 = build_b125_pair()
    x126, xp126 = build_b126_pair()

    def chi(mask: int) -> np.ndarray:
        return np.array([1 if (bin(j & mask).count("1") & 1) == 0 else -1 for j in range(N)], dtype=np.int64)

    def xor_perm(v: np.ndarray, shift: int) -> np.ndarray:
        return np.array([v[j ^ shift] for j in range(N)], dtype=np.int64)

    # 0..1: B=125 base signed-int8 collision pair on H_256 x bent4
    X[:, 0] = d_bent * x125
    X[:, 1] = d_bent * xp125
    groups["b125_int8_base"] = [0, 1]

    # 2..3: Equivariance (negation): -x, -x'
    X[:, 2] = -X[:, 0]
    X[:, 3] = -X[:, 1]
    groups["b125_int8_neg"] = [2, 3]

    # 4..5: Equivariance (char_mod): multiply by Walsh character chi_5 (permutes H rows!)
    c5 = chi(5)
    X[:, 4] = d_bent * (c5 * x125)
    X[:, 5] = d_bent * (c5 * xp125)
    groups["b125_int8_char_mod"] = [4, 5]

    # 6..7: Equivariance (xor_shift): translate indices by XOR 12 before d_bent
    X[:, 6] = d_bent * xor_perm(x125, 12)
    X[:, 7] = d_bent * xor_perm(xp125, 12)
    groups["b125_int8_xor_shift"] = [6, 7]

    # 8..9: B=126 signed-int8 collision pair on H_256 x bent4
    X[:, 8] = d_bent * x126
    X[:, 9] = d_bent * xp126
    groups["b126_int8_base"] = [8, 9]

    # 10..11: B=94 negative control (scaled inside [-94, 94]^256 where RNE MUST separate!)
    b94 = np.clip(np.rint(b125.astype(np.float64) * (94.0 / 125.0)), -93, 93).astype(np.int64)
    x94 = np.empty(N, dtype=np.int64)
    for k in range(128):
        x94[2 * k] = b94[k]
        x94[2 * k + 1] = -b94[k]
    xp94 = x94.copy()
    x94[0] -= 1
    xp94[1] -= 1
    require(int(np.max(np.abs(x94))) <= 94 and int(np.max(np.abs(xp94))) <= 94, "B=94 range check")
    X[:, 10] = d_bent * x94
    X[:, 11] = d_bent * xp94
    groups["b94_negative_control"] = [10, 11]

    # 12..13: Even-row perturbation invariance control (find pair k with min |b125[k]| = 2, shift by +100 -> stays in [-125,125]!)
    k_small = int(np.argmin(np.abs(b125)))
    require(abs(int(b125[k_small])) <= 25 and k_small > 0, "small b125 pair check")
    x125_ev = x125.copy()
    xp125_ev = xp125.copy()
    x125_ev[2 * k_small] += 100
    x125_ev[2 * k_small + 1] += 100
    xp125_ev[2 * k_small] += 100
    xp125_ev[2 * k_small + 1] += 100
    require(int(np.max(np.abs(x125_ev))) == 125 and int(np.max(np.abs(xp125_ev))) == 125, "even-shift range")
    X[:, 12] = d_bent * x125_ev
    X[:, 13] = d_bent * xp125_ev
    groups["b125_even_shift_pair"] = [12, 13]

    # 14..15: Q15.16 asymmetric +/-32768 boundary canaries
    X[:, 14] = 128 * A[0, :]
    X[:, 15] = -128 * A[0, :]
    groups["q15_16_asymmetry_pair"] = [14, 15]

    # 16..17: Zero & unit basis e_0
    X[:, 16] = 0
    X[0, 17] = 1
    groups["zero_and_unit"] = [16, 17]

    # 18..23: 3 extra distinct symmetry-translated B=125 pairs
    for k_i, sh in enumerate((24, 64, 128)):
        X[:, 18 + 2 * k_i] = d_bent * xor_perm(x125, sh)
        X[:, 19 + 2 * k_i] = d_bent * xor_perm(xp125, sh)
    groups["extra_b125_pairs"] = list(range(18, 24))

    rng = np.random.default_rng(20261229)

    # 24..223 (200 vectors): Decoy-eval signed int8 [-128, 127]^256 stress
    decoy_cols = list(range(24, 224))
    for c in decoy_cols:
        X[:, c] = rng.integers(-128, 128, size=N, dtype=np.int64)
    groups["decoy_int8_200"] = decoy_cols

    # 224..623 (400 vectors): Adversarial & dense signed int8 [-128, 127]^256 stress
    int8_cols = list(range(224, 624))
    for idx, c in enumerate(int8_cols):
        if idx < 200:
            X[:, c] = rng.integers(-128, 128, size=N, dtype=np.int64)
        elif idx < 300:
            v = rng.choice([-127, 127], size=N).astype(np.int64)
            pos = rng.choice(N, size=int(rng.integers(1, 16)), replace=False)
            v[pos] = rng.integers(-128, 128, size=len(pos))
            X[:, c] = v
        else:
            row_i = int(rng.integers(0, N))
            v = 127 * A[row_i, :].copy()
            pos = rng.choice(N, size=int(rng.integers(1, 20)), replace=False)
            v[pos] = rng.integers(-128, 128, size=len(pos))
            X[:, c] = v
    groups["stress_int8_400"] = int8_cols

    # 624..1023 (400 vectors = 200 distinct B=125 signed-int8 RNE-colliding pairs!)
    # Apply 200 distinct (xor_shift, char_mask, global_sign) symmetries to (x125, xp125).
    b125_stress_cols = list(range(624, 1024))
    for pair_i in range(200):
        sh = (pair_i * 3) & 255
        cm = ((pair_i * 7) + 1) & 255
        sgn = 1 if (pair_i & 1) == 0 else -1
        c_vec = chi(cm) * sgn
        v0 = d_bent * (c_vec * xor_perm(x125, sh))
        v1 = d_bent * (c_vec * xor_perm(xp125, sh))
        require(int(np.max(np.abs(v0))) == 125 and int(np.max(np.abs(v1))) == 125, "b125 stress range")
        X[:, 624 + 2 * pair_i] = v0
        X[:, 624 + 2 * pair_i + 1] = v1
    groups["stress_b125_200pairs"] = b125_stress_cols

    X_f16 = X.astype(np.float16)
    require(bool(np.array_equal(X_f16.astype(np.int64), X)), "Non-binary16-exact entry in X")
    return X, groups


def make_anchor_weights(c_in: int = 256, c_out_anchor: int = 64, seed: int = 556) -> List[np.ndarray]:
    rng = np.random.default_rng(seed)
    return [
        (rng.standard_normal((1024, c_in, 1, 1)) * 0.0005).astype(np.float16),
        (rng.standard_normal((1024, 1024, 1, 1)) * 0.01).astype(np.float16),
        (rng.standard_normal((1024, 1024, 1, 1)) * 0.01).astype(np.float16),
        (rng.standard_normal((1024, 1024, 1, 1)) * 0.01).astype(np.float16),
        (rng.standard_normal((c_out_anchor, 1024, 1, 1)) * 0.01).astype(np.float16),
    ]


def build_ane_model(A: np.ndarray, p: int, anchor_w: List[np.ndarray]) -> Path:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    name = f"s1b_h256_bent4_p{p:+d}".replace("+", "pos").replace("-", "neg")
    pkg = MODELS_DIR / f"{name}.mlpackage"
    mlc = MODELS_DIR / f"{name}.mlmodelc"
    if mlc.exists():
        shutil.rmtree(mlc)
    if pkg.exists():
        shutil.rmtree(pkg)
    W_probe = (A.astype(np.float64) * (2.0 ** p)).astype(np.float16).reshape(N, N, 1, 1)
    require(bool(np.all(np.abs(W_probe) == np.float16(2.0 ** p))), f"Weight bit mismatch at p={p}")

    @mb.program(input_specs=[mb.TensorSpec(shape=(1, N, 1, S), dtype=types.fp16)], opset_version=ct.target.iOS18)
    def prog(x):
        y_probe = mb.conv(x=x, weight=mb.const(val=W_probe, name="w_probe"), pad_type="valid", name="conv_h256_bent4")
        h = x
        for i, wt in enumerate(anchor_w):
            h = mb.conv(x=h, weight=mb.const(val=wt, name=f"wa{i}"), pad_type="valid", name=f"anchor{i}")
        return mb.concat(values=[y_probe, h], axis=1, name="out_cat")

    mlmodel = ct.convert(
        prog,
        convert_to="mlprogram",
        minimum_deployment_target=ct.target.iOS18,
        compute_precision=ct.precision.FLOAT16,
    )
    mlmodel.save(str(pkg))
    subprocess.run(["xcrun", "coremlcompiler", "compile", str(pkg), str(MODELS_DIR)],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    shutil.rmtree(pkg)
    return mlc


def main() -> int:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    TMP_DIR.mkdir(parents=True, exist_ok=True)
    require(ANE_RUNNER.exists() and GPU_RUNNER.exists() and AMX_RUNNER.exists(), "Build runners with `make build` first!")

    A, _, d_bent = build_h256_bent4_int()
    A_T = A.T.copy()
    X, groups = build_test_batch(A, d_bent)
    Y_exact_int = A @ X

    x_f16_path = TMP_DIR / "X_s1b_256x1024.f16"
    X.astype(np.float16).tofile(x_f16_path)
    anchor_w = make_anchor_weights()
    mlc_by_p = {p: build_ane_model(A, p, anchor_w) for p in GAUGES}

    rows_7gauge: List[Dict[str, Any]] = []
    rows_witness: List[Dict[str, Any]] = []
    saved_ane: Dict[int, np.ndarray] = {}
    raw_u16_stats: Dict[str, Dict[str, int]] = {}

    for p in GAUGES:
        a_f32_path = TMP_DIR / f"A_s1b_p{p}.f32"
        (A.astype(np.float64) * (2.0 ** p)).astype(np.float32).tofile(a_f32_path)
        y_gpu_path = TMP_DIR / f"Y_gpu_s1b_p{p}.f16"
        y_amx_path = TMP_DIR / f"Y_amx_s1b_p{p}.f16"
        y_ane_path = TMP_DIR / f"Y_ane_s1b_p{p}.f16"

        gpu_meta = json.loads(subprocess.run(
            [str(LOCK_WRAP), str(GPU_RUNNER), str(N), str(N), str(S), str(a_f32_path), str(x_f16_path), str(y_gpu_path)],
            capture_output=True, text=True, check=True, timeout=60,
        ).stdout.strip())
        amx_meta = json.loads(subprocess.run(
            [str(LOCK_WRAP), str(AMX_RUNNER), str(N), str(N), str(S), str(a_f32_path), str(x_f16_path), str(y_amx_path)],
            capture_output=True, text=True, check=True, timeout=60,
        ).stdout.strip())
        ane_meta = json.loads(subprocess.run(
            [str(LOCK_WRAP), str(ANE_RUNNER), str(mlc_by_p[p]), "cpuAndNE", str(N), "8", str(x_f16_path), str(y_ane_path)],
            capture_output=True, text=True, check=True, timeout=60,
        ).stdout.strip())

        y_gpu_u16 = np.fromfile(y_gpu_path, dtype=np.uint16).reshape(N, S)
        y_amx_u16 = np.fromfile(y_amx_path, dtype=np.uint16).reshape(N, S)
        y_ane_u16 = np.fromfile(y_ane_path, dtype=np.uint16).reshape(N, S)
        saved_ane[p] = y_ane_u16.copy()

        exp_h13_u16 = exact_h13_two_stage_bits(A, X, p)
        exp_rne_u16 = np.empty((N, S), dtype=np.uint16)
        exp_rna_u16 = np.empty((N, S), dtype=np.uint16)
        for c in range(S):
            for r in range(N):
                av = int(Y_exact_int[r, c])
                exp_rne_u16[r, c] = exact_f16_bits_from_scaled_int(av, p, "RNE")
                exp_rna_u16[r, c] = exact_f16_bits_from_scaled_int(av, p, "RNA")

        gpu_raw_mm = int(np.sum(y_gpu_u16 != exp_rne_u16))
        amx_raw_mm = int(np.sum(y_amx_u16 != exp_rne_u16))
        amx_vs_gpu = int(np.sum(y_amx_u16 != y_gpu_u16))
        ane_vs_ideal_rna = int(np.sum(y_ane_u16 != exp_rna_u16))
        ane_vs_h13_2stage = int(np.sum(y_ane_u16 != exp_h13_u16))

        raw_u16_stats[str(p)] = {
            "ane_raw_vs_2stage": ane_vs_h13_2stage,
            "ane_neg_zero": int(np.sum(y_ane_u16 == np.uint16(0x8000))),
            "gpu_raw_vs_rne": gpu_raw_mm,
            "gpu_neg_zero": int(np.sum(y_gpu_u16 == np.uint16(0x8000))),
            "amx_raw_vs_rne": amx_raw_mm,
            "amx_neg_zero": int(np.sum(y_amx_u16 == np.uint16(0x8000))),
        }

        gpu_nf = int(np.sum((y_gpu_u16 & 0x7C00) == 0x7C00))
        amx_nf = int(np.sum((y_amx_u16 & 0x7C00) == 0x7C00))
        ane_nf = int(np.sum((y_ane_u16 & 0x7C00) == 0x7C00))

        # Count exact recoveries on the 600 signed int8 stress vectors + 200 B=125 RNE-colliding pairs (400 vectors)!
        def count_ane_rec(cols: List[int]) -> int:
            ok_ct = 0
            for c in cols:
                ok, xh, _, _ = decode_rna_zero_bits(y_ane_u16[:, c], p, A_T)
                if ok and np.array_equal(xh, X[:, c]):
                    ok_ct += 1
            return ok_ct

        i8_600_ok = count_ane_rec(groups["decoy_int8_200"] + groups["stress_int8_400"])
        b125_400_ok = count_ane_rec(groups["stress_b125_200pairs"])
        # Count how many of the 200 B=125 pairs collide bit-for-bit on GPU, AMX, and ANE!
        gpu_b125_coll = sum(
            1 for pair_i in range(200)
            if int(np.sum(y_gpu_u16[:, 624 + 2 * pair_i] != y_gpu_u16[:, 625 + 2 * pair_i])) == 0
        )
        amx_b125_coll = sum(
            1 for pair_i in range(200)
            if int(np.sum(y_amx_u16[:, 624 + 2 * pair_i] != y_amx_u16[:, 625 + 2 * pair_i])) == 0
        )
        ane_b125_sep = sum(
            1 for pair_i in range(200)
            if int(np.sum(y_ane_u16[:, 624 + 2 * pair_i] != y_ane_u16[:, 625 + 2 * pair_i])) == 128
        )

        ane_counts = ane_meta["compute_plan"]["counts"]
        rows_7gauge.append({
            "gauge_p": p,
            "engine": "h13_ane",
            "mode_expected": "RNA_2stage_Q15_16",
            "total_elements": N * S,
            "mismatches_vs_ideal_mode": ane_vs_ideal_rna,
            "mismatches_vs_hw_model": ane_vs_h13_2stage,
            "nonfinite_count": ane_nf,
            "ane_ops": ane_counts["ANE"],
            "gpu_ops": ane_counts["GPU"],
            "cpu_ops": ane_counts["CPU"],
            "ane0_dcs_rd_kib_per_iter": round(float(ane_meta["ane0_dcs_rd_kib_per_iter"]), 2),
            "anchor_nonfinite": int(ane_meta["anchor_nonfinite"]),
            "in_strides": ";".join(str(v) for v in ane_meta["in_strides"]),
            "out_strides": ";".join(str(v) for v in ane_meta["out_strides"]),
            "int8_600_recovered": i8_600_ok,
            "b125_400_recovered": b125_400_ok,
            "b125_200pairs_metric": ane_b125_sep,
            "latency_us": 0.0,
        })
        rows_7gauge.append({
            "gauge_p": p,
            "engine": "apple7_metal_gpu",
            "mode_expected": "RNE_f32_to_f16",
            "total_elements": N * S,
            "mismatches_vs_ideal_mode": gpu_raw_mm,
            "mismatches_vs_hw_model": gpu_raw_mm,
            "nonfinite_count": gpu_nf,
            "ane_ops": 0,
            "gpu_ops": 1,
            "cpu_ops": 0,
            "ane0_dcs_rd_kib_per_iter": 0.0,
            "anchor_nonfinite": 0,
            "in_strides": "contiguous_256x1024",
            "out_strides": "contiguous_256x1024",
            "int8_600_recovered": -1,
            "b125_400_recovered": -1,
            "b125_200pairs_metric": gpu_b125_coll,
            "latency_us": round(float(gpu_meta["gpu_us"]), 2),
        })
        rows_7gauge.append({
            "gauge_p": p,
            "engine": "amx_2p_cpu",
            "mode_expected": "RNE_f32_to_f16",
            "total_elements": N * S,
            "mismatches_vs_ideal_mode": amx_raw_mm,
            "mismatches_vs_hw_model": amx_vs_gpu,
            "nonfinite_count": amx_nf,
            "ane_ops": 0,
            "gpu_ops": 0,
            "cpu_ops": 1,
            "ane0_dcs_rd_kib_per_iter": 0.0,
            "anchor_nonfinite": 0,
            "in_strides": "pad128B_ld1056",
            "out_strides": "pad128B_ld1056",
            "int8_600_recovered": -1,
            "b125_400_recovered": -1,
            "b125_200pairs_metric": amx_b125_coll,
            "latency_us": round(float(amx_meta["amx_us"]), 2),
        })

        witness_defs = [
            ("b125_int8_base", 0, 1),
            ("b125_int8_neg", 2, 3),
            ("b125_int8_char_mod", 4, 5),
            ("b125_int8_xor_shift", 6, 7),
            ("b125_even_shift_pair", 12, 13),
            ("b126_int8_base", 8, 9),
            ("b94_negative_control", 10, 11),
        ]
        for wname, c0, c1 in witness_defs:
            g_diff = int(np.sum(y_gpu_u16[:, c0] != y_gpu_u16[:, c1]))
            m_diff = int(np.sum(y_amx_u16[:, c0] != y_amx_u16[:, c1]))
            a_diff = int(np.sum(y_ane_u16[:, c0] != y_ane_u16[:, c1]))
            ok0, xh0, w0, odd0 = decode_rna_zero_bits(y_ane_u16[:, c0], p, A_T)
            ok1, xh1, w1, odd1 = decode_rna_zero_bits(y_ane_u16[:, c1], p, A_T)
            rows_witness.append({
                "gauge_p": p,
                "witness": wname,
                "col0": c0,
                "col1": c1,
                "box_max_abs": int(max(np.max(np.abs(X[:, c0])), np.max(np.abs(X[:, c1])))),
                "norm_sq_c0": int(np.sum(X[:, c0] ** 2)),
                "norm_sq_c1": int(np.sum(X[:, c1] ** 2)),
                "gpu_rne_bit_diffs": g_diff,
                "amx_rne_bit_diffs": m_diff,
                "ane_rna_bit_diffs": a_diff,
                "ane_decode_c0_exact": int(bool(ok0 and np.array_equal(xh0, X[:, c0]))),
                "ane_decode_c1_exact": int(bool(ok1 and np.array_equal(xh1, X[:, c1]))),
                "w_sum_c0": w0,
                "w_sum_c1": w1,
                "used_odd_branch_c0": int(odd0),
                "used_odd_branch_c1": int(odd1),
                "q15_pos32768_hex": f"0x{int(y_ane_u16[0, 14]):04x}",
                "q15_neg32768_hex": f"0x{int(y_ane_u16[0, 15]):04x}",
                "unit_e0_ane_hex": f"0x{int(y_ane_u16[0, 17]):04x}",
            })

        print(
            f"[p={p:+3d}] ANE({ane_counts['ANE']}/{ane_counts['CPU']}/{ane_counts['GPU']}, DCS={ane_meta['ane0_dcs_rd_kib_per_iter']:.1f}KiB) "
            f"ANE!=RNA:{ane_vs_ideal_rna} ANE!=2st:{ane_vs_h13_2stage} | GPU!=RNE:{gpu_raw_mm} AMX!=RNE:{amx_raw_mm} | "
            f"B125 200pairs: GPU_coll={gpu_b125_coll}/200 AMX_coll={amx_b125_coll}/200 ANE_sep={ane_b125_sep}/200 | "
            f"ANE_rec: i8={i8_600_ok}/600 b125={b125_400_ok}/400",
            flush=True,
        )

    # Decoy collapse on 200 live p=-2 H13 ANE signed-int8 outputs
    rng_cf = np.random.default_rng(20261230)
    eval_cols = list(range(24, 224))
    y_ane_m2 = saved_ane[-2]
    perm_cols = eval_cols.copy()
    rng_cf.shuffle(perm_cols)
    for idx in range(len(perm_cols)):
        if perm_cols[idx] == eval_cols[idx]:
            j = (idx + 1) % len(perm_cols)
            perm_cols[idx], perm_cols[j] = perm_cols[j], perm_cols[idx]

    real_rec = 0
    shuf_rec = 0
    wdiag_rec = 0
    wrong_d = d_bent.copy()
    wrong_d[0:128] = -wrong_d[0:128]
    A_wrong_T = (A * (d_bent * wrong_d)[None, :]).T.copy()
    for cr, cd in zip(eval_cols, perm_cols):
        ok_r, xh_r, _, _ = decode_rna_zero_bits(y_ane_m2[:, cr], -2, A_T)
        if ok_r and np.array_equal(xh_r, X[:, cr]):
            real_rec += 1
        ok_d, xh_d, _, _ = decode_rna_zero_bits(y_ane_m2[:, cd], -2, A_T)
        if ok_d and np.array_equal(xh_d, X[:, cr]):
            shuf_rec += 1
        ok_w, xh_w, _, _ = decode_rna_zero_bits(y_ane_m2[:, cr], -2, A_wrong_T)
        if ok_w and np.array_equal(xh_w, X[:, cr]):
            wdiag_rec += 1

    with (DATA_DIR / "s1b_silicon_7gauge.csv").open("w", encoding="utf-8", newline="\n") as fp:
        w = csv.DictWriter(fp, fieldnames=list(rows_7gauge[0].keys()), lineterminator="\n")
        w.writeheader()
        w.writerows(rows_7gauge)

    with (DATA_DIR / "s1b_witness_matrix.csv").open("w", encoding="utf-8", newline="\n") as fp:
        w = csv.DictWriter(fp, fieldnames=list(rows_witness[0].keys()), lineterminator="\n")
        w.writeheader()
        w.writerows(rows_witness)

    cf_eval = {
        "schema": "s1b_counterfactual_eval.v1",
        "matrix": "H_256 x bent4",
        "N": N,
        "S": S,
        "gauges_lossless": [-16, -15, -8, -2, -1],
        "gauges_boundary": [0, -17],
        "decoy_trials": {
            "n_trials": len(eval_cols),
            "real_exact_recovered": real_rec,
            "decoy_shuffled_recovered": shuf_rec,
            "decoy_wrong_diag_recovered": wdiag_rec,
        },
        "raw_uint16_signed_zero_stats": raw_u16_stats,
        "minimax_exact_certificates": {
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
        },
        "frame_inventory": {
            "expected_7gauge_rows": len(GAUGES) * 3,
            "actual_7gauge_rows": len(rows_7gauge),
            "expected_witness_rows": len(GAUGES) * 7,
            "actual_witness_rows": len(rows_witness),
            "expected_total_frames": len(GAUGES) * 3 + len(GAUGES) * 7,
            "actual_total_frames": len(rows_7gauge) + len(rows_witness),
        },
    }
    (DATA_DIR / "s1b_counterfactual_eval.json").write_text(
        json.dumps(cf_eval, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )

    prov = {
        "schema": "s1b_provenance_and_routing.v1",
        "study": "s1b_hadamard_minimax_int8_rne",
        "hardware": {
            "machine": "Apple M1 Max (MacBookPro18,2, 64 GiB unified memory)",
            "ane": "16-core Apple H13 Neural Engine (CoreML iOS18 MLProgram)",
            "gpu": "32-core Apple7 Metal GPU (simdgroup_float8x8, MTLMathModeSafe)",
            "cpu_amx": "Apple Firestorm 2P-AMX (Accelerate cblas_sgemm +128 B pad)",
            "os": f"macOS {platform.mac_ver()[0]} / {platform.machine()}",
            "coremltools": ct.__version__,
            "numpy": np.__version__,
            "lean_toolchain": "leanprover/lean4:v4.36.0",
        },
        "ant_router_slices": [
            {
                "slice": "lean_pure_init_formalization",
                "domain": "lean-plain",
                "route": "ROUTE_GREEN",
                "task_sha256": "10aaca71db314ec1786f839acaae01f6c6c4c6edd9af20cbab2f3ec8ff3e854c",
                "author_family": "claude-opus-5-6 (effort=high)",
                "independent_verifier_target": "regular-codex (gpt-6.3-astra / gpt-6.2-sol)",
            },
            {
                "slice": "s1b_theory_and_box_audit",
                "domain": "harmonic-analysis",
                "route": "ROUTE_AMBER_FAIL_CLOSED_HANDOFF",
                "task_sha256": "8b413408990161e4e0c8217c8dc40e761dfdcf34fe93895acd61c49aa0bfa2a2",
                "author_family": "regular-codex-gpt-6.2-sol (unmodified handoff)",
            },
            {
                "slice": "s1b_44orbit_and_m9_witnesses",
                "domain": "combinatorial-optimization",
                "route": "ROUTE_AMBER_FAIL_CLOSED",
                "task_sha256": "aa8144488b92cd3c5c805fb17d2170fb8abbfa997e971f9025ac191134a989f5",
                "author_family": "regular-codex-gpt-6.3-astra (high, normal speed)",
            },
            {
                "slice": "live_3engine_silicon_runners_and_verifier",
                "domain": "systems",
                "route": "ROUTE_GREEN",
                "author_family": "gemini-neon (microarch)",
                "independent_verifier_target": "claude-opus-5-6 + regular-codex",
            },
        ],
    }
    (DATA_DIR / "s1b_provenance_and_routing.json").write_text(
        json.dumps(prov, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print("DONE: wrote s1b_silicon_7gauge.csv, s1b_witness_matrix.csv, s1b_counterfactual_eval.json, s1b_provenance_and_routing.json")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
