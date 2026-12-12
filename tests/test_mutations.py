"""Fault-inject each multiplier slot of the live Python transform separately."""

from collections import Counter
from dataclasses import replace
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
import exact


def changed(row, i, q):
    return row[:i] + ((row[i] + 1) % q,) + row[i + 1:]


def mutants(p):
    for field in ("forward_stages", "inverse_stages"):
        stages = getattr(p, field)
        for level, row in enumerate(stages):
            for i in range(len(row)):
                bad = stages[:level] + (changed(row, i, p.q),) + stages[level + 1:]
                yield field, level, i, replace(p, **{field: bad})
    for field in ("twist", "untwist", "factors"):
        if field == "factors" and p.degree == 1:
            continue  # pointwise multiplication reads no constant
        row = getattr(p, field)
        for i in range(len(row)):
            yield field, None, i, replace(p, **{field: changed(row, i, p.q)})


class Mutations(unittest.TestCase):
    def test_multiplier_faults(self):
        counts = Counter()
        for q in exact.RINGS:
            p = exact.plan(q)
            # Nonzero geometric data exercises every butterfly multiplier.
            a = [pow(2, j, q) for j in range(exact.N)]
            image = exact.evaluate(a, q)
            square = exact.evaluate(exact.schoolbook(a, a, q), q)
            self.assertEqual(exact._forward(a, p), image)
            self.assertEqual(exact._inverse(image, p), a)
            self.assertEqual(exact._base(image, image, p), square)
            for field, level, slot, broken in mutants(p):
                if field in ("forward_stages", "twist"):
                    actual, expected = exact._forward(a, broken), image
                elif field in ("inverse_stages", "untwist"):
                    actual, expected = exact._inverse(image, broken), a
                else:
                    actual, expected = exact._base(image, image, broken), square
                self.assertNotEqual(actual, expected, (q, field, level, slot))
                counts[field] += 1
        self.assertEqual(counts, dict(forward_stages=382, inverse_stages=382,
                                      twist=384, untwist=384, factors=128))
        print(f"mutations killed {sum(counts.values())}/1660")


if __name__ == "__main__":
    unittest.main()
