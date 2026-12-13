"""Check exact reduction identities, native bounds and invalid domains."""

import ctypes as ct
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
import native
import reduction


FIELDS = ((3329, 16), (8380417, 32))


class ReductionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        lib = native.load()
        output = ct.POINTER(ct.c_int32)
        cls.reduce_pair = lib.reduce_pair
        cls.reduce_pair.argtypes = [ct.c_int32, ct.c_int64, output, output]
        cls.reduce_pair.restype = ct.c_int
        cls.bounded = lib.bounded_redc
        cls.bounded.argtypes = [ct.c_int32, ct.c_int64, output]
        cls.bounded.restype = ct.c_int

    def test_boundary_certificates(self):
        records = reduction.records()
        self.assertEqual(len({r["id"] for r in records}), len(records))
        for record in records:
            reduction.verify(record)
            q, x = record["q"], record["x"]
            if record["status"] == "overflow":
                for fn in (reduction.montgomery, reduction.barrett):
                    with self.assertRaises(OverflowError):
                        fn(x, q)
            if record["redc"] is None:
                with self.assertRaises(OverflowError):
                    reduction.bounded_redc(x, q)
            # A conversion by ctypes would silently wrap a wider integer.
            if not -(1 << 63) <= x < 1 << 63:
                continue
            m, b, t = ct.c_int32(-1), ct.c_int32(-1), ct.c_int32(-1)
            status = self.reduce_pair(q, x, ct.byref(m), ct.byref(b))
            if record["status"] == "overflow":
                self.assertEqual((status, m.value, b.value), (-1, -1, -1))
            else:
                self.assertEqual((status, m.value, b.value),
                                 (0, record["montgomery"], record["barrett"]))
            status = self.bounded(q, x, ct.byref(t))
            if record["redc"] is None:
                self.assertEqual((status, t.value), (-1, -1))
            else:
                self.assertEqual((status, t.value), (0, record["redc"]))

    def check_inputs(self, q, bits, inputs):
        inverse = pow(1 << bits, -1, q)
        m, b = ct.c_int32(), ct.c_int32()
        pm, pb = ct.byref(m), ct.byref(b)
        for x in inputs:
            want = (x * inverse % q, x % q)
            self.assertEqual((reduction.montgomery(x, q), reduction.barrett(x, q)), want, x)
            self.assertEqual(self.reduce_pair(q, x, pm, pb), 0, x)
            self.assertEqual((m.value, b.value), want, x)

    def test_exhaustive_int16(self):
        for q, bits in FIELDS:
            self.check_inputs(q, bits, range(-32768, 32768))

    def test_signed_products_and_limb_transitions(self):
        for q, bits in FIELDS:
            half = 1 << (bits - 1)
            edges = (-half, 1 - half, -q, -1, 0, 1, q - 1, q, half - 2, half - 1)
            values = {a * b for a in edges for b in edges}
            limit = 1 << (2 * bits - 1)
            for i in range(2 * bits):
                power = 1 << i
                for pivot in (power, power // q * q, power * q):
                    for d in (-1, 0, 1):
                        for x in (pivot + d, -pivot + d):
                            if -limit <= x < limit:
                                values.add(x)
            self.check_inputs(q, bits, sorted(values))

    def test_montgomery_domain_product(self):
        for q, bits in FIELDS:
            r = 1 << bits
            for x in (-q - 1, -1, 0, 1, 2, q // 2, q - 1, q + 1):
                for y in (0, 1, 2, q // 2, q - 1):
                    pair = (x * r % q) * (y * r % q)
                    t = ct.c_int32()
                    self.assertEqual(self.bounded(q, pair, ct.byref(t)), 0)
                    self.assertEqual(t.value, reduction.bounded_redc(pair, q))
                    self.assertEqual(t.value, x * y * r % q)
                    self.assertEqual(self.bounded(q, t.value, ct.byref(t)), 0)
                    self.assertEqual(t.value, x * y % q)

    def test_invalid_python_inputs(self):
        for fn in (reduction.barrett, reduction.montgomery, reduction.bounded_redc):
            for x, q in ((True, 3329), (0, 3329.0), ("0", 3329), (0, 1), (1, None)):
                with self.assertRaises(ValueError):
                    fn(x, q)
            for q, bits in FIELDS:
                for x in (-(1 << (2 * bits - 1)) - 1, 1 << (2 * bits - 1)):
                    with self.assertRaises(OverflowError):
                        fn(x, q)

    def test_invalid_native_inputs_leave_outputs_untouched(self):
        m, b = ct.c_int32(-7), ct.c_int32(-9)
        pm, pb = ct.byref(m), ct.byref(b)
        for q in (0, -1, 3328, 8380418):
            self.assertEqual(self.reduce_pair(q, 0, pm, pb), -1)
            self.assertEqual(self.bounded(q, 0, pm), -1)
        for q, _ in FIELDS:
            self.assertEqual(self.bounded(q, 0, None), -1)
            for left, right in ((None, pb), (pm, None), (pm, pm)):
                self.assertEqual(self.reduce_pair(q, 0, left, right), -1)
        self.assertEqual((m.value, b.value), (-7, -9))

    def test_invalid_certificates(self):
        base = next(r for r in reduction.records() if r["x"] == 0)
        for key in ("redc", "montgomery", "barrett"):
            for value in (False, 0.0, None, -1, 1, base["q"]):
                with self.assertRaises(ValueError):
                    reduction.verify({**base, key: value})
        for bad in (None, [], {}, {**base, "bits": 32}, {**base, "x": False},
                    {**base, "status": "overflow"}, {**base, "extra": 0}):
            with self.assertRaises(ValueError):
                reduction.verify(bad)


if __name__ == "__main__":
    unittest.main()
