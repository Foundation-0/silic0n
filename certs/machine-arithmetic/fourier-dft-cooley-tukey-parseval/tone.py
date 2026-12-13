"""Separate exact symbolic sampling, input quantisation and FFT rounding."""

from fractions import Fraction
from math import cos, sin, tau
from struct import Struct

import cyclotomic
import primefield

N = 64
K = 5
CASES = ((2**24, 1), (2**25, 1), (2**24, 2))  # DC, denominator of amplitude
FIELDS = (998244353, 12289, 65537)
_FLOAT = Struct(">f")


def _f32(x):
    return _FLOAT.unpack(_FLOAT.pack(x))[0]


def _fft(x):
    """Radix-2, rounding after each real operation, no fused operations."""
    n = len(x)
    if n == 1:
        return [(x[0], 0.0)]
    even = _fft(x[::2])
    odd = _fft(x[1::2])
    lo, hi = [], []
    for k, ((a, b), (c, d)) in enumerate(zip(even, odd)):
        u, v = _f32(cos(tau * k / n)), _f32(-sin(tau * k / n))
        if 4 * k == n:
            u = 0.0
        re = _f32(_f32(u * c) - _f32(v * d))
        im = _f32(_f32(v * c) + _f32(u * d))
        lo.append((_f32(a + re), _f32(b + im)))
        hi.append((_f32(a - re), _f32(b - im)))
    return lo + hi


def _sample(dc, denominator):
    return [_f32(dc + _f32(cos(tau * K * n / N) / denominator)) for n in range(N)]


def records():
    for dc, denominator in CASES:
        # Below 2^24 the predecessor is one unit away. The open interval
        # (1/3, 2/3) of the phase cycle is exactly where cos < -1/2.
        down = [n for n in range(N) if dc == 2**24 and denominator == 1
                and N < 3 * ((K * n) % N) < 2 * N]
        yield {"dc": dc, "amplitude_denominator": denominator,
               "rounded_down_indices": down, "exact_bin_5": N // (2 * denominator),
               "loss_complete": not down}


def _exact(dc, denominator):
    field = cyclotomic.Cyclotomic(N)
    half = Fraction(1, 2 * denominator)
    signal = [field.sum_powers(((dc, 0), (half, K * j), (half, -K * j)))
              for j in range(N)]
    expected = [0] * N
    expected[0] = N * dc
    expected[K] = expected[-K] = N // (2 * denominator)
    if field.dft(signal) != list(map(field.scalar, expected)):
        raise ValueError("symbolic tone spectrum")
    # Map the unrounded Laurent polynomial t -> w in each finite field.
    # Only denominators dividing 4 occur and all three primes are odd.
    for p in FIELDS:
        w = primefield.root(N, p)
        x = [(dc + (pow(w, j * K, p) + pow(w, -j * K, p))
              * pow(2 * denominator, -1, p)) % p for j in range(N)]
        spectrum, _ = primefield.radix2(x, p)
        if spectrum != [v % p for v in expected] or spectrum != primefield.direct(x, p):
            raise ValueError("modular tone spectrum")
    return expected[K]


def _check_samples(row, samples, fft):
    dc = row["dc"]
    down = row["rounded_down_indices"]
    if samples != [dc - int(i in down) for i in range(N)]:
        raise ValueError("binary32 sampling")
    # Exact DFT of the *rounded* integers separates input loss from FFT error.
    field = cyclotomic.Cyclotomic(N)
    rounded = field.dft([field.scalar(int(x)) for x in samples])
    if row["loss_complete"]:
        if any(v != field.zero for v in rounded[1:]) or any(v != (0, 0) for v in fft[1:]):
            raise ValueError("residual AC component")
    else:
        if len(down) != 21 or rounded[K] == field.zero or rounded[2*K] == field.zero:
            raise ValueError("expected bin 5 and leakage into bin 10")
        if rounded[5*K] == field.zero or not -4 < fft[5*K][0] < -3:
            raise ValueError("expected FFT leakage into bin 25")
        if not 17 < fft[K][0] < 18 or abs(fft[K][1]) > 1e-5:
            raise ValueError("unexpected partial loss")
    if fft[0] != (float(N * dc), 0.0):
        raise ValueError("binary32 DC bin")


def verify(rows):
    if rows != list(records()):
        raise ValueError("tone certificate mismatch")
    for row in rows:
        dc, den = row["dc"], row["amplitude_denominator"]
        if _exact(dc, den) != row["exact_bin_5"]:
            raise ValueError("wrong exact coefficient")
        samples = _sample(dc, den)
        fft = _fft(samples)
        _check_samples(row, samples, fft)
        print(f"binary32 dc={dc} amplitude=1/{den} bin5={fft[K]} "
              f"bin25={fft[5*K]} exact_bin5={row['exact_bin_5']}")
    return {"cases": len(rows), "complete_losses": sum(r["loss_complete"] for r in rows),
            "ntt_spectra": len(rows) * len(FIELDS)}


def mutations(rows):
    tests = 0
    for row in rows:
        samples = _sample(row["dc"], row["amplitude_denominator"])
        spectrum = _fft(samples)
        for target in ("input", "bin", "leakage"):
            x, y = samples.copy(), spectrum.copy()
            if target == "input":
                x[K] -= 1
            elif target == "leakage":
                y[5*K] = (1.0, 0.0)
            else:
                y[K] = (float(row["exact_bin_5"]), 0.0)
            try:
                _check_samples(row, x, y)
            except ValueError:
                tests += 1
                continue
            raise RuntimeError("accepted corrupted binary32 " + target)
    return tests
