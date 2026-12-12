"""Compile single-fault variants in a disposable directory and check rejection."""

from pathlib import Path
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parent
NATIVE = ROOT / "native"
# File, required engine, original text, replacement, expected failing check.
MUTATIONS = (
    ("field.c", "scalar", "k = M31 - 2", "k = M31 - 1", "bad nodes"),
    ("field.c", "scalar", "((s + 1) >> 31)", "(s >> 31)", "Vandermonde"),
    ("field.c", "scalar", "shares[j * n]", "shares[j * (n - 1)]", "interpolation"),
    ("field.c", "scalar", "M31 - product[i]", "M31 - (product[i] / 2)", "BGW multiplication"),
    ("vector.h", "either", "v, xi, BROADCAST(coeff[j - 1])", "v, xi, BROADCAST(coeff[j])", "Horner"),
    ("vector.h", "either", "LOAD(shares + j * n + i)", "LOAD(shares + i)", "interpolation"),
    ("vector.h", "either", "ADD(v, SUB(BROADCAST(M31), LOAD(y + i)))",
     "ADD(v, SUB(BROADCAST(M31), LOAD(x + i)))", "Vandermonde"),
    ("vector.h", "either", "SUB(p, LOAD(product + i))", "SUB(p, LOAD(sum + i))", "BGW multiplication"),
    ("vector.h", "either", "for (; i < n; ++i)", "for (; i + 1 < n; ++i)", "interpolation"),
    ("vector.h", "avx2", "BROADCAST(M31 - 1)", "BROADCAST(M31)", "Vandermonde"),
    ("vector.h", "avx512f", "_mm512_cmpge_epi64_mask(s, p)", "_mm512_cmpgt_epi64_mask(s, p)",
     "Vandermonde"),
)


PYTHON_FAULTS = (
    ("sharing.py", "acc * x + c", "acc + x + c", "inconsistent shares"),
    ("sharing.py", "coeffs[i + j] +=", "coeffs[i + j] -=", "inconsistent shares"),
    ("sharing.py", "int(i == j)", "int(i != j)", "Kronecker delta"),
    ("sharing.py", "_determinant(nodes, 1, p)", "_determinant(nodes, 0, p)", "singular mask map"),
    ("sharing.py", "a + s * b", "a - s * b", "inconsistent candidate"),
    ("sharing.py", "(ys[0] + 1) % p", "ys[0]", "tamper witness"),
    ("schnorr.py", "pow(self.h, -e, self.p)", "pow(self.h, e, self.p)", "honest transcript image"),
    ("schnorr.py", "(z1 - z2) * pow", "(z2 - z1) * pow", "extracted witness mismatch"),
    ("schnorr.py", "first[2] + shift", "first[2] - shift", "shifted transcript"),
    ("schnorr.py", "a * pow(self.h, e, self.p)", "a * pow(self.h, e + 1, self.p)", "completeness"),
)


def python_faults(work):
    (work / "certs").mkdir()
    (work / "data").mkdir()
    for name in ("verify.py", "SHA256SUMS", "data/sharing.jsonl", "data/schnorr.jsonl",
                 "certs/__init__.py", "certs/primes.py", "certs/sharing.py", "certs/schnorr.py"):
        (work / name).write_bytes((ROOT / name).read_bytes())
    command = [sys.executable, "-I", "-B", "-W", "error", "verify.py"]
    subprocess.run(command, cwd=work, stdout=subprocess.PIPE, check=True, timeout=30)
    for name, before, after, reason in PYTHON_FAULTS:
        path = work / "certs" / name
        source = path.read_text()
        if source.count(before) != 1:
            raise SystemExit(f"mutation site changed in {name} for {before!r}")
        path.write_text(source.replace(before, after))
        result = subprocess.run(command, cwd=work, text=True, capture_output=True,
                                timeout=30, check=False)
        path.write_text(source)
        if result.returncode != 1 or not result.stderr.strip().endswith(f"line 1: {reason}"):
            raise SystemExit(f"unexpected outcome for {before!r} in {name}: {result}")
    print(f"Python source mutations rejected={len(PYTHON_FAULTS)}", flush=True)


def check(work, compiler):
    flags = ["-O1", "-std=c11", "-Wall", "-Wextra", "-Werror", "-Wpedantic"]
    subprocess.run([*compiler, *flags, "field.c", "main.c", "exhaustive.c", "replay.c",
                    "-o", "trial"], cwd=work, check=True)
    return subprocess.run(["./trial", "--check"], cwd=work, capture_output=True,
                          text=True, timeout=30, check=False)


def main():
    compiler = sys.argv[1:] or ["cc"]
    rejected = 0
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        python_faults(work)
        for name in ("field.h", "field.c", "vector.h", "main.c", "exhaustive.c", "replay.c", "check.h"):
            (work / name).write_bytes((NATIVE / name).read_bytes())
        baseline = check(work, compiler)
        baseline.check_returncode()
        engines = {name for name in ("scalar", "avx2", "avx512f")
                   if f"native {name}:" in baseline.stdout}
        if "scalar" not in engines:
            raise SystemExit("missing scalar reference")
        if len(engines) > 1:
            engines.add("either")
        for name, engine, before, after, reason in MUTATIONS:
            if engine not in engines:
                continue
            path = work / name
            source = path.read_text()
            if source.count(before) != 1:
                raise SystemExit(f"mutation site changed in {name} for {before!r}")
            path.write_text(source.replace(before, after))
            result = check(work, compiler)
            path.write_text(source)
            if result.returncode != 1 or result.stderr.strip() != f"native check failed: {reason}":
                raise SystemExit(f"unexpected outcome for {before!r} in {name}: {result}")
            rejected += 1
    print(f"native source mutations rejected={rejected} unsupported={len(MUTATIONS) - rejected}")


if __name__ == "__main__":
    main()
