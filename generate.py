"""Construct public fixtures. No imports from the verifier or native code."""

import argparse
from hashlib import sha256
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parent
M31, M61 = 2**31 - 1, 2**61 - 1


def residue(p, label):
    """A stable source of test integers, with no entropy claim."""
    return int.from_bytes(sha256(label.encode("ascii")).digest(), "big") % p


def evaluate(coefficients, x, p):
    return sum(c * pow(x, i, p) for i, c in enumerate(coefficients)) % p


def constant(xs, values, p):
    # Newton divided differences in place, followed by evaluation at zero.
    a = values.copy()
    for step in range(1, len(xs)):
        for i in range(len(xs) - 1, step - 1, -1):
            a[i] = (a[i] - a[i - 1]) * pow(xs[i] - xs[i - step], -1, p) % p
    result = a[-1]
    for j in range(len(xs) - 2, -1, -1):
        result = (a[j] - xs[j] * result) % p
    return result


def sharing(p, t, n):
    tag = f"{p}/{t}/{n}"
    xs = list(range(1, n + 1))
    if p == 17 and t == 2:
        f, g = [5, 3], [4, 2]
    else:
        f = [residue(p, f"{tag}/f/{i}") for i in range(t)]
        g = [residue(p, f"{tag}/g/{i}") for i in range(t)]
        if p > 257:
            xs = [1, p - 1] + [1 + residue(p - 1, f"{tag}/x/{i}") for i in range(2, n)]
        if t == 4:
            f[0], g[-1] = 0, -f[-1] % p
    ys = [evaluate(f, x, p) for x in xs]
    zs = [evaluate(g, x, p) for x in xs]
    sums = [(y + z) % p for y, z in zip(ys, zs)]
    products = [y * z % p for y, z in zip(ys, zs)]
    overflow = constant(xs[:t], products[:t], p)
    tampered = constant(xs[:t], [(ys[0] + 1) % p] + ys[1:t], p)
    return dict(p=p, t=t, xs=xs, f=f, g=g, ys=ys, zs=zs, sums=sums, products=products,
                overflow=overflow, duplicate=[xs[0], xs[0]] + xs[2:], tampered=tampered)


def schnorr(p, q, g, x, k, e1, e2, sim_e, sim_z, zero_z, shift):
    h, a = pow(g, x, p), pow(g, k, p)
    z1, z2 = (k + e1 * x) % q, (k + e2 * x) % q
    # With known test exponents the producer can directly compute commitments.
    sim_a = pow(g, (sim_z - sim_e * x) % q, p)
    zero_a = pow(g, zero_z, p)
    shift_a = pow(g, (k + shift) % q, p)
    shift_z = (z1 + shift) % q
    return dict(p=p, q=q, g=g, x=x, h=h, k=k, a=a, e1=e1, e2=e2, z1=z1, z2=z2,
                sim_e=sim_e, sim_z=sim_z, sim_a=sim_a, zero_z=zero_z, zero_a=zero_a,
                shift=shift, shift_a=shift_a, shift_z=shift_z, extracted=x)


def fixtures():
    rows = [sharing(p, t, 5) for p in (17, 257) for t in (2, 3)]
    for p, sizes in ((M31, (5, 8, 9, 11, 12)), (M61, (3, 7, 8, 9, 11))):
        rows.extend(sharing(p, t, n) for t, n in enumerate(sizes, 2))
    yield "sharing", rows
    q = 1113233532890644481
    yield "schnorr", [
        schnorr(23, 11, 2, 7, 3, 2, 9, 4, 6, 5, 1),
        schnorr(47, 23, 4, 22, 5, 5, 1, 3, 0, 0, 18),
        schnorr(1000000007, 500000003, 4, 317481, 1391, 49, 71, 31, 227, 19, 5),
        schnorr(2 * q + 1, q, 4, q - 101, q - 11, q - 1, 13, 29, q - 3, q - 4, 97),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="replace data and manifest")
    args = parser.parse_args()
    files = {}
    for name, rows in fixtures():
        files[f"data/{name}.jsonl"] = "".join(
            json.dumps(row, sort_keys=True, separators=(",", ":")) + "\n" for row in rows
        ).encode("ascii")
    files["SHA256SUMS"] = "".join(
        f"{sha256(files[name]).hexdigest()}  {name}\n" for name in sorted(files)
    ).encode("ascii")
    for name, payload in files.items():
        path = ROOT / name
        if args.write:
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(payload)
        elif path.read_bytes() != payload:
            raise SystemExit(f"regeneration differs in {name}")
    print("Wrote data and SHA256SUMS" if args.write else "Regeneration matched byte for byte")


if __name__ == "__main__":
    main()
