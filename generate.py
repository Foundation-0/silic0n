"""Construct deterministic evidence. Writing it requires an explicit --write."""

from hashlib import sha256
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import cases
import rounding
import vectors


def redc(n, R, T):
    """Retain the uncorrected quotient even for the two out-of-range probes."""
    n_prime = -pow(n, -1, R) % R
    m = ((T % R) * n_prime) % R
    t = (T + m*n) // R
    after_one = t - n if t >= n else t
    return dict(n=n, R=R, T=T, n_prime=n_prime, m=m, t=t, after_one=after_one)


def multiply(n, R, a, b):
    A, B = a*R % n, b*R % n
    encoded = redc(n, R, A*B)
    decoded = redc(n, R, encoded["after_one"])
    return dict(a=a, b=b, A=A, B=B, encoded=encoded, decoded=decoded)


def barrett(n, w, k, x):
    B = 1 << w
    M = B**(2*k)
    mu = M // n
    q = (x * mu) // M
    q_limb = ((x // B**(k-1)) * mu) // B**(k+1)
    raw = x - q*n
    limb = x - q_limb*n
    once = limb - n if limb >= n else limb
    return dict(n=n, B=B, k=k, x=x, mu=mu, q=q, q_limb=q_limb,
                raw=raw, limb=limb, full_result=raw - n if raw >= n else raw,
                limb_once=once, limb_result=once - n if once >= n else once)


def family(s):
    z = 1 << s
    D = 4*z*z
    n, k, M = D + z, 2*s + 3, 4*D*D
    return dict(full=barrett(n, 1, k, M - 1),
                truncated=barrett(n, 1, k, M - (4*z - 2)*D - 1))


def certificate():
    return {
        "theorems": cases.THEOREMS,
        "redc": [redc(*values) for values in cases.redc_inputs()],
        "products": [multiply(*values) for values in cases.products()],
        "barrett": [barrett(*values) for values in cases.barrett_inputs()],
        "two_corrections": [
            dict(a=a, b=b, trace=barrett(n, 1, n.bit_length(), a*b))
            for n, a, b in cases.TRIGGERS
        ],
        "sharpness": [family(s) for s in cases.EXPONENTS],
        "endpoint": redc(5, 8, 40),
        "counterexamples": {
            "uncorrected_redc": redc(5, 8, 37),
            "even_inverse": dict(n=6, R=16, T=1,
                                 remainders=[(1 + 6*m) % 16 for m in range(16)]),
            "unrestricted_redc": redc(5, 8, 45),
            "uncorrected_full": barrett(5, 1, 3, 63),
            "single_limb_correction": barrett(5, 1, 3, 55),
            "binary64": rounding.witness(),
        },
    }


def serialise(data):
    return (json.dumps(data, sort_keys=True, indent=2) + "\n").encode("ascii")


def check_files(write=False):
    files = {
        "data/certificates.json": serialise(certificate()),
        "data/vectors.json": serialise(vectors.corpus()[1]),
    }
    sources = [ROOT / name for name in (".gitignore", "LICENSE", "Makefile", "README.md", "PROOFS.md")]
    sources.extend(ROOT.glob("*.py"))
    sources.extend((ROOT / "native").glob("*.[ch]"))
    contents = {p.relative_to(ROOT).as_posix(): p.read_bytes() for p in sources}
    contents.update(files)
    files["SHA256SUMS"] = "".join(
        f"{sha256(data).hexdigest()}  {name}\n" for name, data in sorted(contents.items())
    ).encode("ascii")
    for name, data in files.items():
        if write:
            (ROOT / name).write_bytes(data)
        elif (ROOT / name).read_bytes() != data:
            raise ValueError(f"regeneration differs for {name}")
    print("Generated" if write else "Byte-exact regeneration of", ", ".join(files))


if __name__ == "__main__":
    if sys.argv[1:] not in ([], ["--write"]):
        raise SystemExit("usage: generate.py [--write]")
    check_files(bool(sys.argv[1:]))
