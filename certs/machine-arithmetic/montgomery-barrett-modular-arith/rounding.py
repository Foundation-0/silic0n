"""A binary64 reduction failure, modelled entirely with rational arithmetic."""

from fractions import Fraction


def _rounded_integer(value):
    """Round a positive normal value in this example to 53 significant bits."""
    exponent = (value.numerator // value.denominator).bit_length() - 1
    spacing = Fraction(2) ** (exponent - 52)
    # Fraction rounds halfway cases to the even integer.
    result = round(value / spacing) * spacing
    if result.denominator != 1:
        raise ValueError("expected an integral rounded value for this witness")
    return result.numerator


def witness():
    """Model separate operations, with no fused multiply and subtract."""
    n = 998244353
    a = b = n - 2
    product = a * b
    rounded_product = _rounded_integer(product)
    rounded_ratio = _rounded_integer(Fraction(rounded_product, n))
    quotient = rounded_ratio  # Taking the floor leaves this integer unchanged.
    multiple = quotient * n
    rounded_multiple = _rounded_integer(multiple)
    observed = rounded_product - rounded_multiple  # Exact cancellation.
    exact = product % n
    return {
        "n": n, "a": a, "b": b, "product": product,
        "rounded_product": rounded_product, "rounded_ratio": rounded_ratio,
        "quotient": quotient, "multiple": multiple,
        "rounded_multiple": rounded_multiple, "observed": observed,
        "exact": exact, "error": observed - exact,
    }


def _check_nearest(value, candidate, spacing):
    """Certify the two adjacent midpoints independently of the generator."""
    significand = Fraction(candidate) / spacing
    # Interior significands have the same spacing on either side.
    if significand.denominator != 1 or not 2**52 < significand < 2**53:
        raise ValueError("invalid binary64 grid point")
    if 2 * abs(value - candidate) >= spacing:
        raise ValueError("candidate is not uniquely nearest")


def verify(record):
    fields = ("n a b product rounded_product rounded_ratio quotient multiple "
              "rounded_multiple observed exact error").split()
    if (type(record) is not dict or set(record) != set(fields)
            or any(type(v) is not int for v in record.values())):
        raise ValueError("invalid binary64 certificate fields")
    (n, a, b, product, rounded_product, rounded_ratio, quotient, multiple,
     rounded_multiple, observed, exact, error) = (record[f] for f in fields)
    if n != 998244353 or a != n - 2 or b != a or product != a * b or product <= 2**53:
        raise ValueError("invalid binary64 inputs")
    _check_nearest(product, rounded_product, 128)
    _check_nearest(Fraction(rounded_product, n), rounded_ratio, Fraction(1, 2**23))
    if quotient != rounded_ratio or multiple != quotient * n:
        raise ValueError("incorrect integral quotient or multiple")
    _check_nearest(multiple, rounded_multiple, 128)
    if rounded_product != rounded_multiple or observed != 0:
        raise ValueError("expected exact cancellation")
    if exact != product % n or error != observed - exact or not 1 <= abs(error) <= 16:
        raise ValueError("incorrect residue or discrepancy")
