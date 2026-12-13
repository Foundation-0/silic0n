"""Require graceful C rejection of corrupted JSONL input, including under sanitizers."""

import json
from pathlib import Path
import subprocess
import sys


def faults(data):
    yield b""
    yield data[:-1]
    yield data + b"\n"
    yield data.replace(b'"t":2', b'"t":02', 1)
    yield data.replace(b'"t":2', b'"t":18446744073709551616', 1)
    yield data.replace(b'"t":2', b'"t":-2', 1)
    yield data.replace(b'"xs":[', b'"xs":[' + b"1," * 12, 1)
    yield data.replace(b'"xs":[', b'"xs":[1,', 1)
    yield data.replace(b'"xs":[1,2', b'"xs":[1,1', 1)
    for line in data.splitlines():
        row = json.loads(line)
        if row["p"] != 2147483647:
            continue
        for key, value in row.items():
            if isinstance(value, list):
                value = value.copy()
                value[-1] = (value[-1] + 1) % row["p"]
            else:
                value += 1
            changed = json.dumps({**row, key: value}, sort_keys=True, separators=(",", ":"))
            yield data.replace(line, changed.encode("ascii"))
        break


def main():
    payload = (Path(__file__).resolve().parent / "data/sharing.jsonl").read_bytes()
    for count, fault in enumerate(faults(payload), 1):
        result = subprocess.run([sys.argv[1], "--replay"], input=fault,
                                capture_output=True, timeout=10, check=False)
        if result.returncode != 1 or not result.stderr.startswith(b"sharing replay failed: "):
            raise SystemExit(f"bad handling of corruption {count}: {result!r}")
    print(f"C input corruptions rejected={count}")


if __name__ == "__main__":
    main()
