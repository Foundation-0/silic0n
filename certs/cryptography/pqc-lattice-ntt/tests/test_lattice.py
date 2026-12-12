"""Independent checks of lattice witness arithmetic and input validation."""

import sys
import unittest
from copy import deepcopy
from fractions import Fraction
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
import lattice


def constant(x):
    return [[0, x]] if x else []


class LatticeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cases = {case["id"]: case for case in lattice.records()}

    def test_all_claims(self):
        self.assertEqual(len(self.cases), 26)
        for name, case in self.cases.items():
            with self.subTest(name=name):
                self.assertIsNone(lattice.verify(case))

    def test_negacyclic_cancellation(self):
        # X * X**255 = -1. Here t = -2, u = 2 X**255 and v = -1.
        q = 3329
        x, high = [[1, 1]], [[255, 1]]
        result = lattice.lwe_claims(q, [[high]], [x], [constant(-1)],
                                    [constant(1)], [high], constant(1), [])
        self.assertEqual(result["t"], [constant(q - 2)])
        self.assertEqual(result["u"], [[[255, 2]]])
        self.assertEqual(result["v"], constant(q - 1))
        self.assertEqual(result["delta"], constant(1))
        self.assertEqual(result["decoded"], [])

    def test_rectangular_transpose(self):
        q = 8380417
        A = [[constant(x) for x in row] for row in ((2, 3), (5, 7), (11, 13))]
        s = [constant(1), constant(-1)]
        e = [constant(1), constant(2), constant(3)]
        r = [constant(-1), constant(1), constant(2)]
        e1 = [constant(2), constant(-2)]
        result = lattice.lwe_claims(q, A, s, e, r, e1, constant(3), [0])
        self.assertEqual(result["t"], [[], [], constant(1)])
        self.assertEqual(result["u"], [constant(27), constant(28)])
        self.assertEqual(result["v"], constant((q + 1) // 2 + 5))
        self.assertEqual(result["delta"], constant(6))
        self.assertEqual(result["adjusted_twice_norm"], 13)
        self.assertEqual(result["decoded"], [0])

    def test_bit_intervals(self):
        for q in lattice.MODULI:
            h = (q + 1) // 2
            k = q // 4
            # Exhaust the smaller field and straddle every decision boundary
            # in the larger one, including the ends of the centered interval.
            probes = range(-2 * k, 2 * k + 1) if q == 3329 else (
                -2 * k, -k - 1, -k, 1 - k, 0, k - 1, k, k + 1, 2 * k)
            for bit in (0, 1):
                for delta in probes:
                    actual = lattice.decode(h * bit + delta, q) == bit
                    self.assertEqual(actual, -k <= delta <= k - bit)
                    self.assertEqual(actual, abs(delta + Fraction(bit, 2)) < Fraction(q, 4))

    def test_collision(self):
        for q in lattice.MODULI:
            zero = self.cases[f"lwe-{q}-collision-zero"]
            one = self.cases[f"lwe-{q}-collision-one"]
            for name in ("A", "s", "t", "u", "v", "decoded"):
                self.assertEqual(zero[name], one[name])
            self.assertEqual(set(zero["message"]) ^ set(one["message"]), {37})
            for case in (zero, one):
                self.assertTrue(case["below_quarter"])
                self.assertEqual(case["norm"], q // 4)
            self.assertTrue(zero["recovered"])
            self.assertFalse(one["recovered"])
            self.assertEqual(one["flips"], [37])

    def test_above_threshold(self):
        for q in lattice.MODULI:
            case = self.cases[f"lwe-{q}-outside"]
            self.assertEqual(case["norm"], q // 4 + 1)
            self.assertFalse(case["below_quarter"])
            self.assertEqual(case["flips"], [37, 113])
            self.assertEqual(set(case["message"]) - set(case["decoded"]), {37})
            self.assertEqual(set(case["decoded"]) - set(case["message"]), {113})

    def test_sis_conditions_separately(self):
        for q in lattice.MODULI:
            for n in (1, 256):
                prefix = f"sis-{q}-{n}-"
                short = self.cases[prefix + "short"]
                self.assertTrue(short["accepted"])
                self.assertEqual(short["norm"], short["beta"])
                lifted = self.cases[prefix + "lifted"]
                self.assertEqual(lifted["norm"], q + 1)
                self.assertEqual(lifted["syndrome"], [[], []])
                self.assertFalse(lifted["accepted"])
                forged = self.cases[prefix + "syndrome"]
                self.assertTrue(forged["within_bound"])
                self.assertTrue(any(forged["syndrome"]))
                self.assertFalse(forged["accepted"])
                zero = self.cases[prefix + "zero"]
                self.assertFalse(zero["nonzero"])
                self.assertFalse(zero["accepted"])

    def test_module_sis_sign(self):
        A = [[[[255, 1]], constant(1)]]
        z = [[[1, 1]], constant(1)]
        self.assertTrue(lattice.sis_claims(3329, 256, A, z, 1)["accepted"])
        z[1] = constant(-1)
        self.assertEqual(lattice.sis_claims(3329, 256, A, z, 1)["syndrome"],
                         [constant(3327)])

    def test_malformed_inputs(self):
        for w, q in ((0.0, 3329), (True, 3329), (0, 3329.0), (0, 0)):
            with self.assertRaises(ValueError):
                lattice.decode(w, q)
        case = self.cases["lwe-3329-module"]
        for key, value in (
            ("q", 3329.0), ("s", []), ("e", None), ("e2", [[0, 0]]),
            ("e2", [[256, 1]]), ("e2", [[-1, 1]]), ("e2", [[0, True]]),
            ("e2", [[1, 1], [1, -1]]), ("message", [False]), ("message", [1, 0]),
            ("recovered", 1), ("extra", 1), ("A", [[], []]),
        ):
            with self.subTest(key=key, value=value):
                with self.assertRaises(ValueError):
                    lattice.verify({**case, key: value})
        case = self.cases["sis-3329-1-short"]
        for key, value in (("n", True), ("beta", -1), ("A", [[[[0, 3329]]]]),
                           ("beta", 2.0), ("norm", 2.0), ("accepted", 1)):
            with self.subTest(key=key, value=value):
                with self.assertRaises(ValueError):
                    lattice.verify({**case, key: value})

    def test_forged_claims(self):
        for name, field in (("lwe-3329-outside", "recovered"),
                            ("sis-8380417-256-lifted", "accepted"),
                            ("sis-3329-1-syndrome", "kernel")):
            with self.assertRaises(ValueError):
                lattice.verify({**self.cases[name], field: True})
        for field in ("t", "u", "v", "delta"):
            forged = deepcopy(self.cases["lwe-3329-ring"])
            polynomial = forged[field][0] if field in ("t", "u") else forged[field]
            polynomial[0][1] += 1
            with self.assertRaises(ValueError):
                lattice.verify(forged)


if __name__ == "__main__":
    unittest.main()
