"""Exact order certificates, with small factors checked by trial division."""

from functools import lru_cache
from math import isqrt


# n -> (witness of order n-1, distinct prime divisors of n-1)
ORDERS = {
    500000003: (2, (2, 41, 148721)),
    1000000007: (5, (2, 500000003)),
    2147483647: (7, (2, 3, 7, 11, 31, 151, 331)),
    1113233532890644481: (3, (2, 5, 7, 113)),
    2226467065781288963: (2, (2, 1113233532890644481)),
    2305843009213693951: (37, (2, 3, 5, 7, 11, 13, 31, 41, 61, 151, 331, 1321)),
}


def check_order(n, a, factors):
    # A unit of order n-1 forces every nonzero residue to be a unit.
    if n < 3 or not 1 < a < n or pow(a, n - 1, n) != 1:
        raise ValueError("invalid order witness")
    remainder = n - 1
    for r in factors:
        if not 1 < r < n or remainder % r:
            raise ValueError("invalid factor")
        prove_prime(r)
        if pow(a, (n - 1) // r, n) == 1:
            raise ValueError("order too small")
        while remainder % r == 0:
            remainder //= r
    if remainder != 1:
        raise ValueError("incomplete factorisation")


@lru_cache(maxsize=None)
def prove_prime(n):
    if not 2 <= n <= 150000:
        if n not in ORDERS:
            raise ValueError("missing prime certificate")
        check_order(n, *ORDERS[n])
    elif any(n % d == 0 for d in range(2, isqrt(n) + 1)):
        raise ValueError("composite modulus")
