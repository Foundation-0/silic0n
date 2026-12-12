"""Generate deterministic certificates or verify the committed bytes in place."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
# Isolated mode omits the script directory. Resolve only the adjacent sources.
sys.path.insert(0, str(ROOT))
import cyclotomic
import primefield
import tone
import tracecheck
import uncertainty

SUITES = (cyclotomic, primefield, tone, uncertainty)
DATA = ROOT / "data"
MANIFEST = ROOT / "SHA256SUMS"


def encode(rows):
    return b"".join((json.dumps(row, sort_keys=True, separators=(",", ":"),
                                allow_nan=False) + "\n").encode("ascii")
                    for row in rows)


def files():
    return {suite.__name__ + ".jsonl": encode(suite.records()) for suite in SUITES}


def manifest(blobs):
    return "".join(f"{sha256(blob).hexdigest()}  data/{name}\n"
                   for name, blob in sorted(blobs.items())).encode("ascii")


def generate():
    blobs = files()
    DATA.mkdir(exist_ok=True)
    for name, blob in blobs.items():
        (DATA / name).write_bytes(blob)
    MANIFEST.write_bytes(manifest(blobs))
    print(MANIFEST.read_text(encoding="ascii"), end="")


def check_files(actual, sums, generated):
    if sums != manifest(actual):
        raise ValueError("SHA256SUMS mismatch")
    if actual != generated:
        raise ValueError("dataset differs from deterministic generation")


def check_samples(samples):
    expected = [(p, 1 << k) for p in (998244353, 12289) for k in range(1, 9)]
    if len(samples) != len(expected):
        raise ValueError("incomplete native samples")
    for row, (p, n) in zip(samples, expected):
        x = row["x"]
        if (row["p"], row["n"]) != (p, n) or len(x) != n:
            raise ValueError("unexpected native parameters")
        if any(type(v) is not int or not 0 <= v < p for v in x):
            raise ValueError("invalid native input")
        if any(type(v) is not int for v in row["fx"]) or row["fx"] != primefield.direct(x, p):
            raise ValueError("native spectrum differs from Python Vandermonde")


def reject(check, *args):
    try:
        check(*args)
    except ValueError:
        return 1
    raise RuntimeError("mutation survived " + check.__name__)


def verify(native):
    generated = files()
    actual = {path.name: path.read_bytes() for path in DATA.glob("*.jsonl")}
    sums = MANIFEST.read_bytes()
    check_files(actual, sums, generated)
    corrupt = {**actual, "tone.jsonl": actual["tone.jsonl"][:-1]}
    mutations = reject(check_files, corrupt, sums, generated)
    mutations += reject(check_files, corrupt, manifest(corrupt), generated)
    total = 0
    for suite in SUITES:
        rows = [json.loads(line) for line in actual[suite.__name__ + ".jsonl"].splitlines()]
        counts = suite.verify(rows)
        rejected = suite.mutations(rows)
        if suite is cyclotomic:
            for row in rows:
                if "frequencies" in row:
                    tracecheck.aliases(row)
                else:
                    tracecheck.spectrum(row)
            counts["trace_checks"] = len(rows)
            bad = {**rows[0], "spectrum": [["0"], ["0"]]}
            rejected += reject(tracecheck.spectrum, bad)
            rejected += reject(tracecheck.aliases, {**rows[-1], "frequencies": [5, 197, 58]})
        total += len(rows)
        mutations += rejected
        details = " ".join(f"{k}={v}" for k, v in counts.items())
        print(f"{suite.__name__} rows={len(rows)} {details} mutations_rejected={rejected}")
    if native:
        lines = subprocess.check_output([native.resolve(), "--sample"]).splitlines()
        samples = [json.loads(line) for line in lines]
        check_samples(samples)
        samples[-1]["fx"][-1] ^= 1
        mutations += reject(check_samples, samples)
        print(f"native_cross_checks={len(lines)} mismatches=0")
    print(f"PASS rows={total} regenerated=identical sha256=ok mutations_rejected={mutations}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--generate", action="store_true", help="replace data and SHA256SUMS")
    group.add_argument("--native", type=Path, help="cross-check the C verifier's sample mode")
    args = parser.parse_args()
    if args.generate:
        generate()
    else:
        verify(args.native)
