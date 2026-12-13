"""Illustrate binary64 drift. This script has no role in certificate acceptance."""

import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "python"))
import ring


def as_complex(z):
    """Round an exact basis expansion once for the phase comparison."""
    a, b, c, d = z.v
    root_two = math.sqrt(2.0)
    return complex(a + (b - d) / root_two, c + (b + d) / root_two) / (1 << z.k)


def contrast():
    q = 1.0 / math.sqrt(2.0)
    omega = complex(q, q)
    columns = [(1 + 0j, 0j), (0j, 1 + 0j)]
    print("HT steps   max |U†U-I| entry   phase error U[0,0] rad   exact max |U†U-I|")
    for steps in range(1, 101):
        columns = [((x + omega * y) * q, (x - omega * y) * q) for x, y in columns]
        if steps in (1, 10, 100):
            exact = ring.evaluate(1, ",".join(["T0", "H0"] * steps))
            if ring.matmul(ring.dagger(exact), exact) != ring.identity(2):
                raise ValueError("unexpected exact residual")
            error = max(abs(a.conjugate() * c + b.conjugate() * d - (j == k))
                        for j, (a, b) in enumerate(columns)
                        for k, (c, d) in enumerate(columns))
            phase = columns[0][0] * as_complex(exact[0][0]).conjugate()
            radians = math.atan2(phase.imag, phase.real)
            print(f"{steps:8d}   {error:17.10e}   {radians:22.10e}   0")


if __name__ == "__main__":
    contrast()
