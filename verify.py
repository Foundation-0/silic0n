"""Check the published equations and inequalities independently of the producer."""

import json
from math import gcd
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import cases
import identities
import rounding


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique(pairs):
    result = dict(pairs)
    require(len(pairs) == len(result), "duplicate field")
    return result


def invalid_number(token):
    raise ValueError(f"non-integer literal {token}")


def load():
    return json.loads((ROOT / "data/certificates.json").read_bytes(),
                      object_pairs_hook=unique, parse_float=invalid_number,
                      parse_constant=invalid_number)


def fields(row, names):
    require(type(row) is dict and row.keys() == set(names.split()), f"expected {names}")


def integers(row, names):
    fields(row, names)
    require(all(type(v) is int for v in row.values()), "integer trace required")
    return (row[name] for name in names.split())


def redc(row, n, R, T, *, probe=False):
    N, radix, value, inverse, m, t, out = integers(row, "n R T n_prime m t after_one")
    require((N, radix, value) == (n, R, T), "REDC inputs")
    require(1 < n < R and n % 2 == 1 and R & (R-1) == 0, "REDC parameters")
    require(T >= 0 and (T < R*n or probe), "REDC domain")
    require(0 <= inverse < R and (inverse*n + 1) % R == 0, "negative inverse")
    require(0 <= m < R and (m - T*inverse) % R == 0, "cancellation word")
    require(t*R == T + m*n and t >= 0, "exact divisibility")
    require(t % n == T*pow(R, -1, n) % n, "REDC congruence")
    require(t - out == n * (t >= n), "one correction")
    if T < (R+1)*n:
        require(t < 2*n and out == t % n, "canonical REDC")
    if T == R*n + n - R:
        require(t == 2*n - 1, "attained maximum")
    return out


def product(row, n, R, a, b):
    fields(row, "a b A B encoded decoded")
    for key, value in (("a", a), ("b", b), ("A", a*R % n), ("B", b*R % n)):
        require(type(row[key]) is int and row[key] == value, "domain inputs")
    encoded = redc(row["encoded"], n, R, row["A"] * row["B"])
    require(encoded == a*b*R % n, "Montgomery homomorphism")
    require(redc(row["decoded"], n, R, encoded) == a*b % n, "decoded product")


def barrett(row, n, w, k, x):
    N, B, size, value, mu, q, ql, r, rl, out, once, twice = integers(
        row, "n B k x mu q q_limb raw limb full_result limb_once limb_result")
    require((N, B, size, value) == (n, 1 << w, k, x), "Barrett inputs")
    D, M = B**(k-1), B**(2*k)
    require(w >= 1 and k >= 1 and 2 <= n and D <= n < D*B and 0 <= x < M,
            "Barrett domain")
    d = M - mu*n
    require(0 <= d < n, "reciprocal remainder")
    for loss, estimate, raw, limit in ((0, q, r, 2), (x % D, ql, rl, 3)):
        H = x - loss
        u = H*mu - estimate*M
        require(0 <= u < M, "quotient floor")
        require(M*raw == M*loss + H*d + u*n, "Barrett identity")
        require(0 <= raw < limit*n and 0 <= x//n - estimate < limit, "range")
    require(out == x % n and out == r - n*(r >= n), "full correction")
    require(once == rl - n*(rl >= n), "first limb correction")
    require(twice == x % n and twice == once - n*(once >= n), "second limb correction")


def trigger(row, n, a, b):
    fields(row, "a b trace")
    require(type(row["a"]) is int and type(row["b"]) is int and
            (row["a"], row["b"]) == (a, b) and 0 <= a < n and 0 <= b < n,
            "canonical trigger operands")
    trace = row["trace"]
    barrett(trace, n, 1, n.bit_length(), a*b)
    require(trace["limb"] >= 2*n and trace["limb_once"] >= n, "missing second correction")


def family(row, s):
    fields(row, "full truncated")
    z, k = 2**s, 2*s + 3
    D, M = 2**(k-1), 2**(2*k)
    n = D + z
    barrett(row["full"], n, 1, k, M-1)
    barrett(row["truncated"], n, 1, k, (4*D - (4*z-1))*D + D - 1)
    require(2*n - row["full"]["raw"] == z + 1, "full family gap")
    require(3*n - row["truncated"]["limb"] == 4*z + 1 <= n, "truncated family gap")


def counterexamples(rows):
    fields(rows, "uncorrected_redc even_inverse unrestricted_redc uncorrected_full "
                 "single_limb_correction binary64")
    require(redc(rows["uncorrected_redc"], 5, 8, 37) == 4, "missing REDC correction")
    even = rows["even_inverse"]
    fields(even, "n R T remainders")
    require(all(type(even[key]) is int for key in ("n", "R", "T")) and
            (even["n"], even["R"], even["T"]) == (6, 16, 1), "even inputs")
    rem = even["remainders"]
    require(type(rem) is list and len(rem) == 16 and gcd(6, 16) == 2 and
            all(type(r) is int and 0 < r < 16 and (r - 1 - 6*m) % 16 == 0
                for m, r in enumerate(rem)), "even obstruction")
    require(redc(rows["unrestricted_redc"], 5, 8, 45, probe=True) == 5,
            "first out-of-range failure")
    barrett(rows["uncorrected_full"], 5, 1, 3, 63)
    require(rows["uncorrected_full"]["raw"] == 8, "full witness")
    barrett(rows["single_limb_correction"], 5, 1, 3, 55)
    require(rows["single_limb_correction"]["limb_once"] == 5, "limb witness")
    rounding.verify(rows["binary64"])


def certificate(data):
    fields(data, "theorems redc products barrett two_corrections sharpness endpoint "
                 "counterexamples")
    require(data["theorems"] == list(cases.THEOREMS), "theorem list")
    for key, check, inputs in (
        ("redc", redc, cases.redc_inputs()),
        ("products", product, cases.products()),
        ("barrett", barrett, cases.barrett_inputs()),
        ("two_corrections", trigger, cases.TRIGGERS),
        ("sharpness", family, ((s,) for s in cases.EXPONENTS)),
    ):
        require(type(data[key]) is list, key)
        for row, args in zip(data[key], inputs, strict=True):
            check(row, *args)
    require(redc(data["endpoint"], 5, 8, 40, probe=True) == 0, "endpoint")
    counterexamples(data["counterexamples"])


def exhaustive():
    """Check small complete domains as a separate test of the general proofs."""
    mont = bar = triggers = 0
    for bits in range(2, 7):
        R = 1 << bits
        for n in range(3, R, 2):
            inverse = -pow(n, -1, R) % R
            for T in range((R+1)*n + 1):
                t, low = divmod(T + (T*inverse % R)*n, R)
                require(low == 0 and (t*R - T) % n == 0, "small REDC identity")
                require((t >= 2*n) == (T == (R+1)*n), "small REDC threshold")
                mont += 1
    for w in range(1, 7):
        for k in range(1, 6//w + 1):
            B = 1 << w
            M, D = B**(2*k), B**(k-1)
            for n in range(max(2, D), B**k):
                mu = M // n
                for x in range(M):
                    q, final = divmod(x, n)
                    full = q - x*mu // M
                    limb = q - (x//D)*mu // (M//D)
                    require(0 <= full <= 1 and full <= limb <= 2, "small quotient errors")
                    require(0 <= final + full*n < 2*n and final + limb*n < 3*n,
                            "small remainders")
                    triggers += limb == 2
                    bar += 1
    require(triggers > 0, "no small two-correction witnesses")
    print(f"Exhaustive checks: {mont} REDC inputs through first failure, "
          f"{bar} Barrett inputs, {triggers} requiring two limb corrections")


if __name__ == "__main__":
    evidence = load()
    certificate(evidence)
    print(f'Checked {len(evidence["theorems"])} theorems, '
          f'{len(evidence["counterexamples"])} counterexamples, '
          f'{identities.verify()} polynomial identities')
    exhaustive()
