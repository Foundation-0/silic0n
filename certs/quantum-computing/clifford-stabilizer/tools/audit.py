"""Deterministic negative witnesses and single-site mutations of the actual verifiers."""
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import CORPUS, FAST, SAN, TMP, PEAK, digest, need, run

# Each edit applies once within the named record. For Toffoli the removal
# includes a corrected cost so a mismatch in the circuit itself must be caught.
EDITS = [
    ("drop-T", "RING_TOFFOLI", ("H2,T0,T1", "H2,T1"), ("|7|", "|6|")),
    ("inverse-T", "RING_TOFFOLI", ("H2,T0,T1", "H2,D0,T1")),
    ("wrong-cost", "RING_MAGIC", ("|1|", "|0|")),
    ("CCZ-parity", "RING_CCZ", ("C02,D2", "C12,D2")),
    ("wrong-S", "RING_S", ("S0|", "H0|")),
    ("bad-T-wire", "RING_T", ("T0", "T1")),
    ("loop", "RING_CNOT", ("C01", "C00")),
    ("extra-H", "RING_H2", ("H0,H0", "H0,H0,H0")),
    ("short-S4", "RING_S4", ("S0,S0", "S0")),
    ("global-phase", "RING_HS3", ("0,1,0,0,0", "1,0,0,0,0")),
    ("Born-sign", "RING_BORN", ("2,1,2;", "2,-1,2;")),
    ("Born-balanced", "RING_H", ("1,0,1;1,0,1;1,0,1;1,0,1", "1,0,0;1,0,1;0,0,0;1,0,1")),
    ("RS5-inverse", "RING_RS5", ("T0", "D0")),
    ("RS13-order", "RING_RS13", ("H0,T0", "T0,H0")),
    ("drift-201", "RING_DRIFT", ("T0,", "T0,H0,")),
    ("cost-leading-zero", "RING_H", ("H0|0|", "H0|00|")),
    ("empty-gate", "RING_H", ("H0|", "H0,|")),
    ("facet-score", "BELL_FACET", ("++--", "-+--")),
    ("facet-rank", "BELL_FACET", ("9,8,8", "9,7,8")),
    ("correlator-rank", "BELL_FACET", ("5,4,4", "5,3,4")),
    ("GHZ-product", "BELL_GHZ", ("+---", "+--+")),
    ("GHZ-multiplier", "BELL_GHZ", ("1111", "0111")),
    ("GHZ-axis", "BELL_GHZ", ("YYX", "YYZ")),
    ("readout", "BELL_PHI", ("sHtHS", "sHTHS")),
    ("CHSH-coefficient", "BELL_PHI", ("0+2r", "0+3r")),
    ("PR-signaling", "BELL_PR", ("1001", "1010")),
    ("PR-local", "BELL_PR", ("0110", "1001")),
    ("SOS-coefficient", "BELL_SOS", ("1-r", "r-1")),
    ("SOS-nonpositive", "BELL_SOS", ("r/2:", "-r/2:")),
    ("SOS-involution", "BELL_SOS", ("0,1,-r/2", "0,1,r/2")),
    ("SOS-denominator", "BELL_SOS", ("1:1-r", "r/2:1-r")),
    ("square-axis", "BELL_SQUARE", ("XZ", "YY")),
    ("square-sign", "BELL_SQUARE", ("+++++-", "++++++")),
    ("square-parity", "BELL_SQUARE", ("111111", "111110")),
    ("square-score", "BELL_SQUARE", ("5/6", "6/6")),
    ("commutator", "GROUP_PAULI2", ("000100", "000101")),
    ("not-symplectic", "GROUP_H", ("010,100", "010,010")),
    ("wrong-image", "GROUP_S", ("111", "113")),
    ("nonhermitian", "GROUP_CNOT", ("300", "301")),
    ("wrong-CZ", "GROUP_CZ", ("120", "100")),
    ("bad-column", "GROUP_SWAP", ("100", "400")),
    ("order", "GROUP_ORDER1", ("24/", "23/")),
    ("layer", "GROUP_ORDER2", ("2884", "2883")),
    ("anticommute", "TAB_GHZ3", ("+ZZI", "+ZII")),
    ("deficient", "TAB_GHZ3", ("+ZZI", "+XXX")),
    ("phase", "TAB_GHZ3", ("+ZZI", "-ZZI")),
    ("destabilizer", "TAB_GHZ3", ("+IXI", "-IXI")),
    ("impossible", "TAB_GHZ3", ("!:!:!:!", "!:!:!:0")),
    ("biased", "TAB_GHZ3", ("1/2:1/2", "1:0")),
    ("post-sign", "TAB_GHZ3", ("+:-XZX", "+:+XZX")),
    ("post-frame", "TAB_GHZ3", ("+XIX", "-XIX")),
    ("gates-too-long", "TAB_GHZ3", ("H0,", "H0,"*1023)),
    ("wire-padding", "TAB_GHZ3", ("H0", "H00")),
    ("wire-too-large", "TAB_GHZ64", ("C0.63", "C0.64")),
    ("giant-index", "TAB_GHZ64", ("H0", "H" + "9"*8000)),
    ("self-CZ", "TAB_CLUSTER16", ("Z1.0", "Z1.1")),
    ("edge", "TAB_CLUSTER64", ("Z1.0", "Z1.2")),
    ("logical-X", "TAB_FIVE", ("+XXXXX", "-XXXXX")),
    ("Steane-check", "TAB_STEANE", ("+IIIXXXX", "+IIXXXXX")),
    ("Shor-check", "TAB_SHOR", ("+ZZIIIIIII", "-ZZIIIIIII")),
    ("boundary", "TAB_SURFACE", ("+ZIIZIIIII", "+ZIIZIIIIZ")),
    ("bench64-sign", "TAB_BENCH64", ("64|+", "64|-")),
    ("bench256-sign", "TAB_BENCH256", ("256|-", "256|+")),
]

TUPLES = {
    "denominator-k": "0,1,0,-1,2", "omega+1": "0,2,0,-1,1", "omega-1": "0,0,0,-1,1",
    "non-reduced": "0,2,0,-2,2", "negative-k": "0,1,0,-1,-1",
    "k63": "0,1,0,-1,63", "k64": "0,1,0,-1,64", "decimal": "0,1.0,0,-1,1",
    "negative-zero": "-0,1,0,-1,1", "explicit-plus": "0,+1,0,-1,1",
    "max+1": "9223372036854775808,1,0,-1,1", "min-1": "-9223372036854775808,1,0,-1,1",
    "overflow-gram": ",".join(["9223372036854775807"]*4 + ["0"]),
    "long-integer": "9"*5000 + ",1,0,-1,1", "incomplete": "0,1,0,-1", "empty": "",
}


def mutants(raw):
    lines = raw.splitlines(keepends=True)
    rows = dict(line[:-1].decode("ascii").split(" ") for line in lines)
    tagged = {key for _, key, *_ in EDITS}
    need(tagged == set(rows), "a record lacks a mutation")
    yield "trailing", raw + b"X"
    yield "truncated", raw[:-1]
    yield "omit", raw[len(lines[0]):]
    yield "duplicate", lines[0] + raw
    yield "reorder", lines[1] + lines[0] + b"".join(lines[2:])
    yield "unknown", raw.replace(b"RING_H ", b"RING_A ", 1)
    yield "separator", raw.replace(b" ", b"  ", 1)
    yield "NUL", raw.replace(b"H0", b"H0\x00", 1)
    yield "non-ASCII", raw.replace(b"H0", b"H\xff", 1)
    yield "CRLF", raw.replace(b"\n", b"\r\n", 1)
    yield "oversize", b"RING_H " + b"x"*(1 << 20) + b"\n" + raw[len(lines[0]):]
    extra = [(label, "RING_H", ("0,1,0,-1,1", target)) for label, target in TUPLES.items()]
    for label, name, *edits in EDITS + extra:
        val = rows[name]
        for before, after in edits:
            need(before in val, label)
            val = val.replace(before, after, 1)
        original = f"{name} {rows[name]}\n".encode("ascii")
        yield label, raw.replace(original, f"{name} {val}\n".encode("ascii"), 1)


# A named negative must become accepted after weakening the guard. For the
# remaining source edits the unmodified corpus must cease to verify.
PY_EDITS = [
    ("verify", "if stream.read(1):", "if False:", "trailing"),
    ("group", "if cols != images(n, key):", "if False:", "wrong-image"),
    ("ring", "if str(count) != cost:", "if False:", "wrong-cost"),
    ("ring", "if any(prob[h][j] != m[h][j].norm() for h in range(d)):", "if False:", "Born-balanced"),
    ("bell", 'optimum == "5/6,6/6"', 'optimum != ""', "square-score"),
    ("tableau", "if fields[4:] != _probes(rows, n):", "if False:", "post-sign"),
    ("group", "if bracket(p, q) !=", "if bracket(p, q) ==", None),
    ("ring", "moment(target) % 8 != 4", "moment(target) % 8 != 0", None),
    ("ring", "d != -b", "d != b", None),
    ("bell", "if letter in party:", "if letter not in party:", None),
    ("bell", "lhs == 0 and rhs == 1", "lhs == 0 and rhs == 0", None),
    ("tableau", "r + bool(x & a)", "r + 3 * bool(x & a)", None),
    ("tableau", "if _anti(row, rows[j]) !=", "if _anti(row, rows[j]) ==", None),
    ("tableau", '2 if result == "-" else 0', '2 if result == "+" else 0', None),
]
C_EDITS = [
    ("main", "if (fgetc(in) != EOF || ferror(in))", "if (ferror(in))", "trailing"),
    ("group", "if (p != conjugate(g,basis(n,j)))", "if (g != S0 && p != conjugate(g,basis(n,j)))", "wrong-image"),
    ("ring", "claimed_cost != cost", "claimed_cost < 0", "wrong-cost"),
    ("ring", "if (!same(norm(m->v[r][j]), born->v[r][j]))", "if (false)", "Born-balanced"),
    ("bell", 'strcmp(part[3], "5/6,6/6")', '!*part[3]', "square-score"),
    ("tableau", 'return equal(data, "!:!:!:!");', 'return data != NULL;', "impossible"),
    ("group", "if (x == 3) r += 2;", "if (x == 1) r += 2;", None),
    ("ring", "(f[s] / 4) % 2 == 0", "(f[s] / 4) % 2 != 0", None),
    ("ring", "if (id == HS3 && r == j)", "if (id == HS3 && r != j)", None),
    ("bell", "if (i >= 2 && j < 2)", "if (i >= 2 && j > 2)", None),
    ("bell", "return best == 5;", "return best == 6;", None),
    ("tableau", "s ^= x & v & ~(u ^ z);", "s ^= x & v & (u ^ z);", None),
    ("tableau", "return count == n;", "return count != n;", None),
    ("tableau", "post.row[pivot].minus ^= negative;", "post.row[pivot].minus ^= !negative;", None),
]


def replace_once(path, old, new):
    src = path.read_text()
    need(src.count(old) == 1 and old != new, f"ambiguous mutation in {path}: {old}")
    return src.replace(old, new)


def compile_variant(src, dest, sanitize):
    flags = ["-std=c11", "-O3", "-Wall", "-Wextra", "-Werror", "-Ic"]
    if sanitize:
        flags += ["-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                  "-fno-omit-frame-pointer", "-no-pie"]
    prefix = "san-" if sanitize else ""
    objects = [f"build/{prefix}{p.stem}.o" for p in sorted(Path("c").glob("*.c"))
               if p.stem != src.stem]
    cmd = shlex.split(os.environ.get("CC", "cc")) + flags + [str(src), *objects, "-o", str(dest)]
    subprocess.run(cmd, check=True)


def source_test(cmd, case, files):
    if case is None:
        run(cmd + [CORPUS], reject=True)
    else:
        path = files[case]
        data = run(cmd + [str(path)])[0]
        # The trailing-byte mutant accepts unconsumed bytes after the hash input.
        consumed = Path(CORPUS) if case == "trailing" else path
        need(data == digest(consumed.read_bytes()), "guard removal produced an unrelated output")


def audit(work):
    raw = Path(CORPUS).read_bytes()
    py = [sys.executable, "-I", "-O", "-B", "-W", "error"]
    commands = [py + ["python/verify.py"], [FAST], [SAN]]
    for cmd in commands:
        need(run(cmd + [CORPUS])[0] == digest(raw), "baseline failure")
    files = {}
    seen = {digest(raw)}
    for name, data in mutants(raw):
        need(name not in files and digest(data) not in seen, f"duplicate mutant {name}")
        seen.add(digest(data))
        path = work / (name + ".txt")
        path.write_bytes(data)
        for cmd in commands:
            run(cmd + [str(path)], reject=True)
        files[name] = path
    print(f"records and framing {len(files)}/{len(files)} killed on all three commands", flush=True)
    copy = work / "python"
    shutil.copytree("python", copy)
    for module, old, new, case in PY_EDITS:
        source = Path("python") / (module + ".py")
        dst = copy / source.name
        dst.write_text(replace_once(source, old, new))
        source_test(py + [str(copy / "verify.py")], case, files)
        shutil.copyfile(source, dst)
    print(f"Python source {len(PY_EDITS)}/{len(PY_EDITS)} killed", flush=True)
    for module, old, new, case in C_EDITS:
        source = Path("c") / (module + ".c")
        dst = work / source.name
        dst.write_text(replace_once(source, old, new))
        for sanitize in (False, True):
            binary = work / "variant"
            compile_variant(dst, binary, sanitize)
            source_test([str(binary)], case, files)
    print(f"C source {len(C_EDITS)}/{len(C_EDITS)} killed in both builds")
    total = len(files) + len(PY_EDITS) + len(C_EDITS)
    print(f"{total}/{total} distinct mutants killed, no sanitizer diagnostics, peak {max(PEAK.values())} KiB")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=TMP) as root:
        audit(Path(root))
