"""Export exact tables and exercise the native verifier through its file interface."""
import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"


def fields(row):
    return [row["n"], row["energy"], row["peak"], row["weighted"], int(row["bent"]),
            *row["truth"], *row["walsh"], *row["anf"]]


def line(values):
    return (" ".join(map(str, values)) + "\n").encode("ascii")


def mutations(row):
    values = fields(row)
    size = len(row["truth"])
    original = b"1\n" + line(values)
    yield b"", 1, "missing digit"
    yield original[:-1], 1, "noncanonical zero"
    cut = original.index(b" ", len(original) // 2) + 1
    yield original[:cut], 1, "missing digit"
    yield original + b"\0", 2, "trailing data or read error"
    yield b"2" + original[1:], 2, "missing digit"
    yield b"0\n", 1, "invalid field or delimiter"
    yield b"01\n", 1, "noncanonical zero"
    yield b"-0\n", 1, "noncanonical zero"
    yield b"1\r\n", 1, "invalid field or delimiter"
    yield b"9223372036854775808\n", 1, "integer overflow"

    for i, changed in ((0, 9), (1, -1), (5, 2), (5 + size, size + 1), (-1, -1)):
        bad = values.copy()
        bad[i] = changed
        yield b"1\n" + line(bad), 1, "invalid field or delimiter"

    for i in range(1, 5):
        bad = values.copy()
        bad[i] = bad[i] - 1 if i == 1 else bad[i] ^ 1
        yield b"1\n" + line(bad), 1, "fixture metrics"

    # Every bent coefficient is nonzero. Negation preserves all four metrics.
    for i in (5, 5 + size, len(values) - 1):
        bad = values.copy()
        bad[i] = -bad[i] if i == 5 + size else bad[i] ^ 1
        yield b"1\n" + line(bad), 1, "fixture disagrees with character or subset sum"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path, nargs="?", default=BUILD / "native")
    executable = parser.parse_args().executable.resolve()
    source = ROOT / "data" / "functions.jsonl"
    rows = [json.loads(s) for s in source.read_bytes().splitlines()]
    BUILD.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=BUILD) as temp:
        path = Path(temp) / "tables.txt"
        cmd = [executable, "--fixtures", path]
        path.write_bytes(line([len(rows)]) + b"".join(line(fields(row)) for row in rows))
        good = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        if good.returncode or good.stderr or f"native PASS tables={len(rows)} " not in good.stdout:
            raise RuntimeError(f"valid fixture run exited {good.returncode}\n{good.stdout}{good.stderr}")
        print(good.stdout, end="")
        path.replace(BUILD / "fixtures.txt")

        row = next(r for r in rows if r["n"] == 8 and r["bent"])
        faults = list(mutations(row))
        for index, (data, case, reason) in enumerate(faults, 1):
            path.write_bytes(data)
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
            expected = f"native failure at case {case}: {reason}\n"
            if result.returncode != 1 or result.stderr != expected or "PASS" in result.stdout:
                raise RuntimeError(f"mutation {index} exited {result.returncode}, expected {expected!r}"
                                   f"\n{result.stdout}{result.stderr}")
        print(f"native fixture mutations rejected={len(faults)}")


if __name__ == "__main__":
    main()
