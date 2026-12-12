"""Require independent rejection of arithmetic faults and altered evidence."""

from inspect import getsource
import json
from pathlib import Path
import sys
from types import FunctionType

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import generate
import identities
import rounding
import verify


# Replace one expression in an in-memory copy of a local function.
FAULTS = (
    (generate.redc, "-pow(n, -1, R)", "pow(n, -1, R)"),
    (generate.redc, "T % R", "T // R"),
    (generate.redc, "T + m*n", "T - m*n"),
    (generate.redc, "t >= n", "t > n"),
    (generate.multiply, "a*R % n", "a % n"),
    (generate.multiply, "A*B", "A*b"),
    (generate.multiply, 'encoded["after_one"]', 'encoded["after_one"] + 1'),
    (generate.barrett, "M // n", "(M + n - 1) // n"),
    (generate.barrett, "x * mu", "(x - x % B) * mu"),
    (generate.barrett, "B**(k-1)", "B**k"),
    (generate.barrett, "B**(k+1)", "B**k"),
    (generate.barrett, "x - q*n", "x - (q+1)*n"),
    (generate.barrett, "raw >= n", "raw > n"),
    (generate.barrett, "once - n if once >= n else once", "once"),
    (rounding.witness, "rounded_product = _rounded_integer(product)", "rounded_product = product"),
    (rounding.witness, "_rounded_integer(multiple)", "multiple"),
    (identities.verify, "A * B * N", "A * A * N"),
    (identities.verify, "R - 1 - m", "R - m"),
    (identities.verify, "M * (N - loss)", "M * (N + loss)"),
    (identities.verify, "3 * N - 4 * z - 1", "3 * N - 4 * z"),
)


def reject(check, *args):
    try:
        check(*args)
    except ValueError:
        return
    raise RuntimeError(f"mutation survived {check.__name__}")


def arithmetic():
    for func, old, new in FAULTS:
        source = getsource(func)
        if source.count(old) != 1:
            raise RuntimeError(f"expected one occurrence of {old!r}")
        namespace = func.__globals__.copy()
        exec(compile(source.replace(old, new), func.__name__, "exec"), namespace)
        mutant = namespace[func.__name__]
        if func is identities.verify:
            reject(mutant)
        elif func is rounding.witness:
            reject(rounding.verify, mutant())
        else:
            # Rebind the producer's functions in a private namespace. The
            # checker reads the resulting objects without consulting a hash.
            for name in ("certificate", "family", "multiply"):
                original = getattr(generate, name)
                if original is not func:
                    namespace[name] = FunctionType(original.__code__, namespace)
            data = json.loads(generate.serialise(namespace["certificate"]()))
            reject(verify.certificate, data)
    return len(FAULTS)


def alter(value, check, *args):
    """Flip each integer's low bit, one field at a time."""
    total = 0
    for key in value if isinstance(value, dict) else range(len(value)):
        child = value[key]
        if type(child) is int:
            value[key] ^= 1
            reject(check, *args)
            value[key] = child
            total += 1
        elif isinstance(child, (list, dict)):
            total += alter(child, check, *args)
        else:
            raise ValueError('unexpected field type')
    return total


def evidence():
    data = verify.load()
    verify.certificate(data)
    flips = 0
    for key, rows in data.items():
        if key == "theorems":
            continue
        flips += alter(rows, verify.certificate, data)
    for key in data:
        reject(verify.certificate, {k: v for k, v in data.items() if k != key})
    reject(verify.certificate, dict(data, extra=0))
    reject(verify.certificate, dict(data, products=data["products"][:-1]))
    data["redc"][0]["T"] = False
    reject(verify.certificate, data)
    return flips, len(data) + 3


if __name__ == "__main__":
    identities.verify()
    rounding.verify(rounding.witness())
    count = arithmetic()
    changes, structure = evidence()
    total = count + changes + structure
    print(f"Python mutations killed {total}/{total} "
          f"({count} arithmetic, {changes} integer fields, {structure} schema)")
