"""Run distinct forgeries through the semantic verifier without a manifest."""

from collections import Counter
from copy import deepcopy
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
import certificates as cert

CORPUS = ROOT / "data" / "certificates.jsonl"


def corrupt(row, serial):
    kind = row["kind"]
    if kind == "reduction":
        for field in ("montgomery", "barrett", "redc"):
            y = row[field]
            yield {**row, field: 0 if y is None else (y + 1) % row["q"]}
        yield {**row, "bits": 48 - row["bits"]}
        yield {**row, "status": "overflow" if row["status"] == "ok" else "ok"}
    elif kind == "product":
        forged = deepcopy(row)
        field = ("a", "b", "left", "right", "base", "product")[serial % 6]
        forged[field][(serial * 79) % 256] ^= 1
        yield forged
    elif kind == "root":
        for field in ("half_power", "full_power", "order"):
            yield {**row, field: row[field] + 1}
        yield {**row, "primitive": not row["primitive"]}
        yield {**row, "factors": row["factors"][::-1] or [1]}
    elif kind == "twiddle":
        yield {**row, "errors": []}
        yield {**row, "replacement": row["expected"]}
    elif kind == "lwe":
        for field in ("recovered", "below_quarter"):
            yield {**row, field: not row[field]}
        for field in ("t", "u", "v", "delta"):
            forged = deepcopy(row)
            poly = forged[field][0] if field in ("t", "u") else forged[field]
            poly[-1][1] += 1
            yield forged
        yield {**row, "flips": row["flips"] + [254]}
        yield {**row, "adjusted_twice_norm": row["adjusted_twice_norm"] - 1}
    elif kind == "sis":
        for field in ("nonzero", "within_bound", "kernel", "accepted"):
            yield {**row, field: not row[field]}
        yield {**row, "norm": row["norm"] + 1}
        yield {**row, "syndrome": [[], []] if any(row["syndrome"]) else [[[0, 1]], []]}
    elif kind == "binary64":
        for field in ("integer", "nearest", "residue", "index"):
            yield {**row, field: row[field] - 1}
    else:
        raise ValueError("missing corruption strategy")


class CorruptRecords(unittest.TestCase):
    def test_false_claims(self):
        seen = set()
        counts = Counter()
        for serial, row in enumerate(cert.records()):
            for forgery in corrupt(row, serial):
                line = cert.encode(forgery)
                self.assertNotIn(line, seen)
                seen.add(line)
                with self.assertRaises(ValueError, msg=row["id"]):
                    cert.parse(line)
                counts[row["kind"]] += 1
        self.assertEqual(counts, dict(reduction=780, product=66, root=20, twiddle=4,
                                      lwe=80, sis=96, binary64=4))
        print(f"corrupt records rejected {len(seen)}/1050")

    def test_type_and_framing_errors(self):
        record = next(cert.records())
        line = cert.encode(record)
        for broken in (
            line[:-1], " " + line, line + line, line + "\r", "", "null", "[]",
            '{"q":3329,' + line[1:], '{"\\u0071":3329,' + line[1:],
            cert.encode({**record, "extra": None}), cert.encode({**record, "kind": []}),
            cert.encode({**record, "primitive": 1}), "[" * 2048 + "]" * 2048,
            *(line.replace('"q":3329', '"q":' + token)
              for token in ("true", "3329.0", "3329e0", "NaN", "Infinity", '"3329"')),
        ):
            with self.assertRaises(ValueError):
                cert.parse(broken)

    def test_completeness(self):
        lines = CORPUS.read_bytes().splitlines(keepends=True)
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "certificates.jsonl"
            complete = b"".join(lines)
            tail = b"".join(lines[2:])
            for content in (b"", lines[0], complete[:-1], lines[0] + complete,
                            lines[1] + lines[0] + tail,
                            complete.replace(b"\n", b"\r\n", 1)):
                path.write_bytes(content)
                with self.assertRaises(ValueError):
                    cert.check_file(path)


if __name__ == "__main__":
    unittest.main()
