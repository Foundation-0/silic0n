"""Verify generation, four Python modes, both C builds and every usable backend."""
import ast
from pathlib import Path
import re
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import CORPUS, FAST, SAN, PEAK, PYTHON, TMP, digest, need, run


def static_checks():
    for path in [*Path("python").glob("*.py"), *Path("tools").glob("*.py")]:
        for node in ast.walk(ast.parse(path.read_bytes())):
            need(not isinstance(node, ast.Assert), f"bare assert in {path}")
            if path.name == "drift.py":
                continue
            if isinstance(node, ast.Constant):
                need(type(node.value) not in (float, complex), f"inexact constant in {path}")
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Name):
                need(node.func.id not in ("float", "complex"), f"inexact constructor in {path}")
    for path in Path("c").glob("*.[ch]"):
        text = re.sub(r"/\*.*?\*/|//[^\n]*", "", path.read_text(), flags=re.S)
        need(not re.search(r"\b(?:float|double|assert)\b", text), f"forbidden type or assert in {path}")


def long_word(raw):
    """Supply an equivalent 1024-gate GHZ circuit, exactly at the limit."""
    # A commutator of two CNOTs equals the third CNOT. Follow the
    # five-gate identity by a word and its inverse, with S inverse = S^3.
    prefix = ["C0.1", "C1.2", "C0.1", "C1.2", "C0.2"]
    word = []
    for j in range(127):
        a, b = j % 3, (j + 1) % 3
        word.extend([f"H{a}", f"S{b}", f"{'CZW'[(j // 3) % 3]}{a}.{b}"])
    inverse = [t for t in reversed(word) for _ in range(3 if t[0] == "S" else 1)]
    gates = prefix + word + inverse + ["H0", "C0.1", "C0.2"]
    need(len(gates) == 1024, "gate boundary")
    old = b"TAB_GHZ3 3|H0,C0.1,C0.2|"
    new = b"TAB_GHZ3 3|" + ",".join(gates).encode("ascii") + b"|"
    need(raw.count(old) == 1, "missing GHZ3 schedule")
    alternate = raw.replace(old, new)
    with tempfile.NamedTemporaryFile(dir=TMP) as stream:
        stream.write(alternate)
        stream.flush()
        for cmd in (PYTHON, [FAST], [SAN]):
            need(run(cmd + [stream.name])[0] == digest(alternate), "equivalent circuit rejected")
    print("1024-gate boundary and alternative digest OK")


def main():
    static_checks()
    hashes = b"".join(digest(bytes(range(n))) for n in range(129))
    for test in ("build/bounds", "build/bounds-san"):
        need(run([test])[0] == hashes, "SHA-256 boundary mismatch")
    print("signed 128-bit and SHA-256 boundaries OK")
    raw = Path(CORPUS).read_bytes()
    need(run([sys.executable, "-I", "-B", "-W", "error", "tools/generate.py"])[0] == raw,
         "checked-in corpus is stale")
    expected = digest(raw)
    print(f"{len(raw.splitlines())} records   SHA-256 {expected.decode().strip()}")
    frames = {key.removeprefix("TAB_BENCH"): val.encode() + b"\n"
              for key, val in (line.split(" ") for line in raw.decode("ascii").splitlines())
              if key.startswith("TAB_BENCH")}
    for flags in ("-I -B", "-I -O -B", "-I -B -W error", "-I -O -B -W error"):
        args = [sys.executable, *flags.split(), "python/verify.py"]
        need(run(args + [CORPUS])[0] == expected, "Python digest mismatch")
        for width, frame in frames.items():
            need(run(args + ["--bench", width])[0] == frame, "Python frame mismatch")
        print("Python", *args[1:-1], "OK")
    for binary in (FAST, SAN):
        for mode in ("auto", "scalar", "avx2", "avx512f"):
            actual = run([binary, "--backend"], mode)[0].decode("ascii").strip()
            if actual == "unsupported":
                need(mode in ("avx2", "avx512f"), "missing scalar or automatic backend")
                run([binary, CORPUS], mode, reject=True)
                print(binary, mode, "unavailable")
                continue
            need(actual == mode or (mode == "auto" and actual in ("scalar", "avx2", "avx512f")),
                 "forced backend mismatch")
            need(run([binary, CORPUS], mode)[0] == expected, "C digest mismatch")
            for width, frame in frames.items():
                need(run([binary, "--bench", width], mode)[0] == frame, "C frame mismatch")
            print(binary, mode, f"({actual}) OK")
        run([binary, CORPUS], "bogus", reject=True)
    for width, frame in frames.items():
        print("frame", width, "SHA-256", digest(frame).decode().strip())
    long_word(raw)
    print("peak KiB", max(PEAK.values()))


if __name__ == "__main__":
    main()
