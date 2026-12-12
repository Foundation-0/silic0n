"""Bitwise agreement with both independent polynomial oracles."""

import ctypes as ct
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import contrast
import exact
import native
from vectors import pairs


class NativeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lib = native.load()
        cls.paths = native.paths(cls.lib)

    def test_dispatch(self):
        self.assertIn(0, self.paths)
        self.assertEqual(self.lib.ntt_supported(-1), 0)
        self.assertEqual(self.lib.ntt_supported(3), 0)
        for isa in range(3):
            status = self.lib.ntt_batch(3329, isa, 0, 0, None, None, None)
            self.assertEqual(status, 0 if isa in self.paths else -1)

    def test_bad_arguments(self):
        x = (native.Word * exact.N)(-1)
        for args in ((3328, 0, 0, 1, x, x, x), (3329, 3, 0, 1, x, x, x),
                     (3329, 0, -1, 1, x, x, x), (3329, 0, 4, 1, x, x, x),
                     (3329, 0, 1, 1, None, x, x), (3329, 0, 0, 1, x, x, None),
                     (3329, 0, 2, 1, x, None, x), (3329, 0, 3, 1, x, None, x),
                     (3329, 0, 0, ct.c_size_t(-1), x, None, x)):
            self.assertEqual(self.lib.ntt_batch(*args), -1)
            self.assertEqual(x[0], -1)
        for row in ([0] * 255, [False] * 256, [2**31] * 256, [-2**31 - 1] * 256):
            with self.assertRaises(ValueError):
                native.pack([row])

    def compare(self, q, op, left, right, expected, *, aliases=False):
        want = bytes(native.pack(expected))
        for isa in self.paths:
            for alias in (range(2 + int(right is not None)) if aliases else (0,)):
                with self.subTest(q=q, op=native.OPERATIONS[op], isa=native.ISA[isa],
                                  count=len(left), alias=alias):
                    a = native.pack(left)
                    b = None if right is None else native.pack(right)
                    out = ((native.Word * len(a))(), a, b)[alias]
                    status = self.lib.ntt_batch(q, isa, op, len(left), a, b, out)
                    self.assertEqual(status, 0)
                    if bytes(out) != want:
                        for actual, target in zip(native.unpack(out), expected, strict=True):
                            self.assertEqual(actual, target)
                        self.fail("nonidentical output bytes")

    def test_products_and_intermediates(self):
        for q in exact.RINGS:
            corpus = list(pairs(q))
            a = [l for _, l, _ in corpus]
            b = [r for _, _, r in corpus]
            pa = [exact.evaluate(x, q) for x in a]
            pb = [exact.evaluate(x, q) for x in b]
            self.assertEqual(pa, [exact.ntt(x, q) for x in a])
            self.assertEqual(pb, [exact.ntt(x, q) for x in b])
            base = [exact.basemul(x, y, q) for x, y in zip(pa, pb)]
            product = [exact.schoolbook(x, y, q) for x, y in zip(a, b)]
            self.assertEqual(product, [exact.intt(x, q) for x in base])
            self.compare(q, 0, a, None, pa, aliases=True)
            self.compare(q, 0, b, None, pb, aliases=True)
            self.compare(q, 2, pa, pb, base, aliases=True)
            self.compare(q, 1, base, None, product, aliases=True)
            self.compare(q, 3, a, b, product, aliases=True)

    def test_all_tail_lengths_and_signed_transforms(self):
        for q in exact.RINGS:
            corpus = list(pairs(q))[::-1]
            a = [x for _, x, _ in corpus]
            b = [y for _, _, y in corpus]
            expected = ([exact.ntt(x, q) for x in a],
                        [exact.intt(x, q) for x in a],
                        [exact.basemul(x, y, q) for x, y in zip(a, b)],
                        [exact.schoolbook(x, y, q) for x, y in zip(a, b)])
            for n in (*range(1, 18), 23, 24, 25, 31, 32, 33):
                for op, want in enumerate(expected):
                    self.compare(q, op, a[:n], b[:n] if op >= 2 else None, want[:n])

    def test_precision_witness(self):
        a, b = contrast.inputs()
        self.compare(contrast.Q, 3, [a], [b], [exact.schoolbook(a, b, contrast.Q)])


if __name__ == "__main__":
    unittest.main()
