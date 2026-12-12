"""Check canonical encodings, algebra and mutation detection independently of generation."""

from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from certs import primes, schnorr, sharing


SHARING = {"p", "t", "xs", "duplicate", "f", "g", "ys", "zs", "sums", "products",
           "overflow", "tampered"}
VECTORS = {"xs", "duplicate", "f", "g", "ys", "zs", "sums", "products"}
SCHNORR = {"p", "q", "g", "x", "k", "h", "a", "e1", "e2", "z1", "z2", "sim_e", "sim_z",
           "sim_a", "zero_z", "zero_a", "shift", "shift_a", "shift_z", "extracted"}
COVERAGE = {
    "sharing": [
        (17, 2, 5), (17, 3, 5), (257, 2, 5), (257, 3, 5),
        *((2147483647, t, n) for t, n in enumerate([5, 8, 9, 11, 12], 2)),
        *((2305843009213693951, t, n) for t, n in enumerate([3, 7, 8, 9, 11], 2)),
    ],
    "schnorr": [(23, 11), (47, 23), (1000000007, 500000003),
                (2226467065781288963, 1113233532890644481)],
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def decode(line):
    row = json.loads(line)
    encoded = json.dumps(row, sort_keys=True, separators=(",", ":")).encode("ascii")
    require(type(row) is dict and encoded + b"\n" == line, "noncanonical JSON line")
    return row


def read_data():
    paths = sorted((ROOT / "data").glob("*.jsonl"))
    require([f.stem for f in paths] == sorted(COVERAGE), "unexpected data file set")
    manifest = ""
    datasets = {}
    for path in paths:
        data = path.read_bytes()
        manifest += f"{sha256(data).hexdigest()}  data/{path.name}\n"
        lines = data.splitlines(keepends=True)
        require(len(lines) == len(COVERAGE[path.stem]), "wrong record count")
        datasets[path.stem] = [decode(line) for line in lines]
    require((ROOT / "SHA256SUMS").read_bytes() == manifest.encode("ascii"), "manifest mismatch")
    return datasets


def check(kind, row):
    is_sharing = kind == "sharing"
    fields = SHARING if is_sharing else SCHNORR
    lists = VECTORS if is_sharing else set()
    require(row.keys() == fields, "unexpected fields")
    require(all(type(row[key]) is int for key in fields - lists), "noninteger scalar")
    p = row["p"]
    primes.prove_prime(p)
    if not is_sharing:
        primes.prove_prime(row["q"])
        require((p, row["q"]) in COVERAGE[kind], "unknown group")
        return schnorr.verify(row)
    for name in lists:
        values = row[name]
        require(type(values) is list and all(type(x) is int and 0 <= x < p for x in values),
                "invalid residue vector")
    t, n = row["t"], len(row["xs"])
    require(2 <= t <= 6 and 2 * t - 1 <= n <= 12, "invalid sharing dimensions")
    require(all(len(row[k]) == (t if k in ("f", "g") else n) for k in lists), "ragged row")
    return sharing.verify(row)


def must_reject(fn, *args):
    try:
        fn(*args)
    except ValueError:
        return 1
    raise ValueError(f"undetected mutation in {fn.__name__} {args!r}")


def mutations(kind, row):
    # Bypass checksums and regeneration. Every stored integer has to matter.
    count = 0
    for key, value in row.items():
        if type(value) is list:
            for i, x in enumerate(value):
                changed = value.copy()
                changed[i] = (x + 1) % row["p"]
                count += must_reject(check, kind, {**row, key: changed})
        else:
            count += must_reject(check, kind, {**row, key: value + 1})
        count += must_reject(check, kind, {k: v for k, v in row.items() if k != key})
    count += must_reject(check, kind, {**row, "extra": 0})
    return count


def negative_tests(row):
    count = schnorr.tests()
    for n in (-1, 0, 1, 4, 49, 561, 1105, 65535, 149769):
        count += must_reject(primes.prove_prime, n)
    for args in ((17, 2, (2,)), (17, 3, (4,)), (31, 3, (2, 3)), (15, 2, (2, 7))):
        count += must_reject(primes.check_order, *args)
    for bad in (b'{"p":1,"p":2}\n', b'{}', b'null\n', b'{}\r\n', b'{'):
        count += must_reject(decode, bad)
    for key, value in (("p", 17.0), ("t", True), ("f", [5, 0]), ("g", [4, 2, 0]),
                       ("xs", [0, 2, 3, 4, 5]), ("xs", row["duplicate"]),
                       ("xs", [1, 18, 3, 4, 5]), ("ys", row["ys"][:-1]),
                       ("ys", [8, 11, 14, False, 3]), ("zs", [6, 8, -7, 12, 14])):
        count += must_reject(check, "sharing", {**row, key: value})
    return count


def main():
    datasets = read_data()
    counts = Counter()
    for kind, rows in datasets.items():
        actual = [(r["p"], r["t"], len(r["xs"])) if kind == "sharing" else (r["p"], r["q"])
                  for r in rows]
        require(actual == COVERAGE[kind], f"{kind} case coverage")
        for index, row in enumerate(rows, 1):
            try:
                counts.update(check(kind, row))
                counts["row_mutations"] += mutations(kind, row)
            except ValueError as exc:
                raise ValueError(f"{kind} line {index}: {exc}") from exc
    counts["negative_tests"] = negative_tests(datasets["sharing"][0])
    print("Exact checks passed", json.dumps(dict(counts), sort_keys=True))


if __name__ == "__main__":
    main()
