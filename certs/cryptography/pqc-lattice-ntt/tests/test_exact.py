"""CRT structure, basis, ring relations and an inexact FFT witness."""

from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import contrast
import exact


class ExactTests(unittest.TestCase):
    def test_factor_order(self):
        for q, z, m in ((3329, 17, 128), (8380417, 1753, 256)):
            factors = exact.certify(q)
            self.assertEqual(len(factors), m)
            self.assertEqual(factors[:2], (z, q - z))
            self.assertEqual(set(factors), {pow(z, 2 * i + 1, q) for i in range(m)})
            self.assertTrue(exact.primitive(z, 2 * m, q))
            self.assertFalse(exact.primitive(z * z % q, 2 * m, q))
            self.assertFalse(exact.primitive(1, 2 * m, q))
            self.assertFalse(exact.primitive(z, 3, q))
            self.assertEqual(pow(z, m, q), q - 1)
        self.assertNotEqual(3328 % 512, 0)
        self.assertFalse(exact.primitive(17, 512, 3329))

    def test_basis_images_and_inverses(self):
        for q, (z, d) in exact.RINGS.items():
            m = 256 // d
            factors = [z]
            while len(factors) < m:
                step = pow(z, m // len(factors), q)
                factors += [c * step % q for c in factors]
            for i in range(256):
                unit = [0] * 256
                unit[i] = 1
                target = [0] * 256
                target[i % d::d] = [pow(c, i // d, q) for c in factors]
                self.assertEqual(exact.ntt(unit, q), target)
                self.assertEqual(exact.intt(target, q), unit)

    def test_wrap_and_quadratic_cross_term(self):
        x, last = [0, 1] + [0] * 254, [0] * 255 + [1]
        for q in exact.RINGS:
            self.assertEqual(exact.multiply(x, last, q), [q - 1] + [0] * 255)
            image = exact.ntt(x, q)
            square = exact.basemul(image, image, q)
            self.assertEqual(square, exact.evaluate([0, 0, 1] + [0] * 253, q))
        self.assertEqual(exact.ntt(x, 3329), [0, 1] * 128)
        self.assertEqual(exact.basemul([0, 1] * 128, [0, 1] * 128, 3329)[:4],
                         [17, 0, 3312, 0])

    def test_unbounded_polynomial_inputs(self):
        a = [(-2)**(j * 3) for j in range(256)]
        for q in exact.RINGS:
            self.assertEqual(exact.multiply(a, a, q), exact.schoolbook(a, a, q))

    def test_malformed(self):
        for a in ([1], [True] * 256, [0.] * 256, [None] * 256, "0" * 256):
            with self.assertRaises(ValueError):
                exact.ntt(a, 3329)
        for q in (3329.0, False, 0, -3329, 8191):
            with self.assertRaises(ValueError):
                exact.intt([0] * 256, q)

    def test_binary64(self):
        raw, rounded, errors = contrast.measure()
        q = contrast.Q
        self.assertEqual(raw, 256 * (q - 1)**2 - 2 * (q - 1) + 1)
        self.assertEqual(raw % q, 259)
        self.assertIn(255, errors)
        self.assertNotEqual(raw % q, rounded % q)
        with self.assertRaises(ValueError):
            contrast.fft_product([0] * 257, [1] * 256)


if __name__ == "__main__":
    unittest.main()
