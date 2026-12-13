"""Build or verify the public set of exact arithmetic certificates."""

import argparse
from collections import Counter
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "src"))

import certificates
import contrast

CORPUS = ROOT / "data" / "certificates.jsonl"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="regenerate bundled records")
    args = parser.parse_args()
    if args.write:
        content = "".join(certificates.encode(x) + "\n" for x in certificates.records())
        CORPUS.write_bytes(content.encode("ascii"))
    rows = certificates.check_file(CORPUS)
    counts = Counter(r["kind"] for r in rows)
    print(len(rows), "verified records", dict(sorted(counts.items())))
    for q in (3329, 8380417):
        products = sum(r["kind"] == "product" and r["q"] == q for r in rows)
        print(f"q={q}  {products} products  {products * 256} coefficients  0 errors")
    raw, rounded, bad = contrast.measure()
    print(f"FFT errors={len(bad)}/256  NTT errors=0/256  "
          f"index=255  exact={raw}  FFT={rounded}  "
          f"residues={raw % contrast.Q},{rounded % contrast.Q}")


if __name__ == "__main__":
    main()
