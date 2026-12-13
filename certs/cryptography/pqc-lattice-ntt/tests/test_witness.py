"""Check sparse lattice certificates in the dense C11 verifier."""

import ctypes as ct
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
import native
import lattice


I = ct.c_int32


class LweInstance(ct.Structure):
    _fields_ = [
        ("q", I), ("rank", I), ("A", 1024 * I),
        ("s", 512 * I), ("e", 512 * I), ("r", 512 * I),
        ("e1", 512 * I), ("e2", 256 * I), ("message", 256 * I),
    ]


class LweClaim(ct.Structure):
    _fields_ = [
        ("t", 512 * I), ("u", 512 * I), ("v", 256 * I), ("delta", 256 * I),
        ("decoded", 256 * I), ("flips", 256 * I),
        ("norm", I), ("adjusted_twice_norm", I), ("below_quarter", I), ("recovered", I),
    ]


class SisInstance(ct.Structure):
    _fields_ = [("q", I), ("n", I), ("beta", I), ("A", 1536 * I), ("z", 768 * I)]


class SisClaim(ct.Structure):
    _fields_ = [
        ("syndrome", 512 * I), ("norm", ct.c_int64), ("nonzero", I),
        ("within_bound", I), ("kernel", I), ("accepted", I),
    ]


def _pack(dst, vector, n=256):
    for j, poly in enumerate(vector):
        for i, value in poly:
            if I(value).value != value:
                raise ValueError("coefficient outside int32")
            dst[n * j + i] = value


def dense_lwe(case):
    p, c = LweInstance(case["q"], len(case["A"])), LweClaim()
    _pack(p.A, (poly for row in case["A"] for poly in row))
    for name in ("s", "e", "r", "e1"):
        _pack(getattr(p, name), case[name])
    _pack(p.e2, [case["e2"]])
    for name in ("t", "u"):
        _pack(getattr(c, name), case[name])
    for name in ("v", "delta"):
        _pack(getattr(c, name), [case[name]])
    for dst, name in ((p.message, "message"), (c.decoded, "decoded"), (c.flips, "flips")):
        for i in case[name]:
            dst[i] = 1
    for name in ("norm", "adjusted_twice_norm", "below_quarter", "recovered"):
        setattr(c, name, case[name])
    return p, c


def dense_sis(case):
    p, c = SisInstance(case["q"], case["n"], case["beta"]), SisClaim()
    _pack(p.A, (poly for row in case["A"] for poly in row), p.n)
    _pack(p.z, case["z"], p.n)
    _pack(c.syndrome, case["syndrome"], p.n)
    for name in ("norm", "nonzero", "within_bound", "kernel", "accepted"):
        setattr(c, name, case[name])
    return p, c


class NativeWitnessTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        lib = native.load()
        cls.lwe = lib.verify_lwe
        cls.lwe.argtypes = [ct.POINTER(LweInstance), ct.POINTER(LweClaim)]
        cls.lwe.restype = ct.c_int
        cls.sis = lib.verify_sis
        cls.sis.argtypes = [ct.POINTER(SisInstance), ct.POINTER(SisClaim)]
        cls.sis.restype = ct.c_int
        cls.cases = {case["id"]: case for case in lattice.records()}

    def test_all_witnesses(self):
        for case in self.cases.values():
            with self.subTest(name=case["id"]):
                if case["kind"] == "lwe":
                    self.assertEqual(self.lwe(*dense_lwe(case)), 0)
                else:
                    self.assertEqual(self.sis(*dense_sis(case)), 0)

    def test_all_claim_fields(self):
        for case in self.cases.values():
            fn, pack = (self.lwe, dense_lwe) if case["kind"] == "lwe" else (self.sis, dense_sis)
            p, c = pack(case)
            for field, _ in c._fields_:
                with self.subTest(name=case["id"], field=field):
                    fake = type(c).from_buffer_copy(c)
                    value = getattr(fake, field)
                    if isinstance(value, ct.Array):
                        value[0] ^= 1
                    else:
                        setattr(fake, field, value ^ 1)
                    self.assertEqual(fn(p, fake), -1)

    def test_input_checks(self):
        for fn, pack, name in ((self.lwe, dense_lwe, "lwe-3329-ring"),
                               (self.sis, dense_sis, "sis-3329-1-short")):
            p, c = pack(self.cases[name])
            self.assertEqual(fn(None, c), -1)
            self.assertEqual(fn(p, None), -1)
            for index, value in ((0, -1), (0, p.q), (-1, 1)):
                fake = type(p).from_buffer_copy(p)
                fake.A[index] = value
                self.assertEqual(fn(fake, c), -1)
            p.q = 0
            self.assertEqual(fn(p, c), -1)
        for name, value in (("n", 2), ("beta", -1)):
            p, c = dense_sis(self.cases["sis-3329-1-short"])
            setattr(p, name, value)
            self.assertEqual(self.sis(p, c), -1)
        p, c = dense_lwe(self.cases["lwe-3329-ring"])
        p.message[0] = 2
        self.assertEqual(self.lwe(p, c), -1)
        p.message[0] = 1
        p.rank = 3
        self.assertEqual(self.lwe(p, c), -1)

    def test_full_width_lwe(self):
        q = 8380417
        lo = [[i, -(1 << 31)] for i in range(256)]
        hi = [[i, (1 << 31) - 1] for i in range(256)]
        a = [[i, q - 1] for i in range(256)]
        p = dict(q=q, A=[[a, a], [a, a]], s=[lo, hi], e=[hi, lo],
                 r=[hi, hi], e1=[lo, lo], e2=hi, message=list(range(0, 256, 2)))
        self.assertEqual(self.lwe(*dense_lwe({**p, **lattice.lwe_claims(**p)})), 0)

    def test_full_width_sis(self):
        q = 8380417
        row = [[[0, q - 1]], [[0, q - 2]], [[0, 1]]]
        p = dict(q=q, n=1, A=[row, row], beta=(1 << 31) - 1,
                 z=[[[0, -(1 << 31)]], [[0, (1 << 31) - 1]], []])
        inputs, claim = dense_sis({**p, **lattice.sis_claims(**p)})
        self.assertEqual(claim.norm, 1 << 31)
        self.assertEqual(claim.within_bound, 0)
        self.assertEqual(self.sis(inputs, claim), 0)


if __name__ == "__main__":
    unittest.main()
