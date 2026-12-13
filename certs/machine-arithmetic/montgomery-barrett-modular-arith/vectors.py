"""Independent integer oracle for the little-endian native test stream."""

from hashlib import sha256
import json
from pathlib import Path
from struct import pack
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from cases import PRIMES, TRIGGERS

R = 1 << 32
COUNT = 16387
# Four timed groups, then extra tests of the high word, parity and short moduli.
MODULI = PRIMES[:4] + (4294967291, 4294967295, 998244358, 10**9, 16, 2)


def inputs(n):
    """Canonical products, domain products, boundaries and noncanonical words."""
    for modulus, a, b in TRIGGERS:
        if n == modulus:
            yield a, b
            yield b, a
    for a in (n - 1, 0, 1, n - 2, n // 2, n):
        for b in (n - 1, 0, 1, n - 2, n // 2, 1):
            yield a, b
    top = min(R - 1, (1 << n.bit_length()) - 1)
    yield top, n - 1
    yield n - 1, top
    state = n
    while True:
        # A fixed 64-bit recurrence makes the stream independent of library versions.
        state = (6364136223846793005 * state + 1442695040888963407) % (R*R)
        a, b = (state >> 32) % n, (state % R) % n
        yield a, b
        if n % 2:
            yield a * R % n, b * R % n


def group(n, wide=False):
    k = n.bit_length()
    M = 1 << (2*k)
    mu = R*R // n
    limb_mu = M // n
    shift, scaled = k - 1, limb_mu << (63 - k)
    if scaled == R*R:  # Exact power of two. Move one shift into the reciprocal.
        shift -= 1
        scaled //= 2
    use_mont = n % 2 and not wide
    nprime = (-pow(n, -1, R) % R) if use_mont else 0
    inverse = pow(R, -1, n) if use_mont else 0
    if wide:
        scaled = 0  # Only full Barrett has an unrestricted product domain.
        pairs = ((R - 1 - i, R - 1 - i % 11) for i in range(COUNT))
    else:
        pairs = inputs(n)
    columns = ([], [], [], [])
    triggers = carries = 0
    for _ in range(COUNT):
        a, b = next(pairs)
        x = a*b
        residue = x % n
        mont = x * inverse % n
        if use_mont:
            if x >= R*n or mont * R % n != residue:
                raise ValueError("Montgomery input or congruence")
            carries += x + (x*nprime % R)*n >= R*R
        if scaled:
            q = ((x >> (k-1)) * limb_mu) >> (k+1)
            if x >= M or q != (x >> shift) * scaled >> 64:
                raise ValueError("limb input or scaled reciprocal")
            triggers += x - q*n >= 2*n
        for column, value in zip(columns, (a, b, mont, residue)):
            column.append(value)
    if n in (3329, 998244353, 998244358, 10**9) and not wide and triggers < 2:
        raise ValueError("missing two-correction pairs")
    if n > R//2 and use_mont and not carries:
        raise ValueError("missing 65-bit addition")
    header = pack("<IIIIQQ", n, nprime, shift, COUNT, mu, scaled)
    block = header + b"".join(pack(f"<{COUNT}I", *col) for col in columns)
    stats = dict(n=n, products=COUNT, montgomery=bool(use_mont), limb=bool(scaled),
                 two_corrections=triggers, carries=carries, sha256=sha256(block).hexdigest())
    return block, stats


def corpus():
    groups = [group(n) for n in MODULI] + [group(3329, wide=True)]
    blob = b"MODCERT1" + pack("<I", len(groups)) + b"".join(g[0] for g in groups)
    return blob, dict(groups=[g[1] for g in groups], sha256=sha256(blob).hexdigest())


if __name__ == "__main__":
    stream, manifest = corpus()
    if manifest != json.loads((ROOT / "data/vectors.json").read_bytes()):
        raise ValueError("native test stream differs from the recorded manifest")
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build/vectors.bin").write_bytes(stream)
    print("Oracle:", sum(g["products"] for g in manifest["groups"]), "pairs,",
          sum(g["two_corrections"] for g in manifest["groups"]), "two-correction products,",
          sum(g["carries"] for g in manifest["groups"]), "65-bit sums")
