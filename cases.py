"""Public parameters and inputs shared by the producer and checker."""

PRIMES = (3329, 8380417, 998244353, 2147483647, 2**61 - 1)
RADICES = (16, 32, 32, 32, 64)
THEOREMS = (
    "Montgomery divisibility",
    "Montgomery congruence and canonical reduction",
    "Sharp Montgomery range",
    "Montgomery domain multiplication",
    "Even modulus obstruction",
    "First failure beyond the Montgomery input range",
    "Sharp full Barrett range",
    "Sharp limb-truncated Barrett range",
)

# The last two inputs have the largest possible pre-correction result
# and the largest legal input, respectively.
def redc_inputs():
    for n, bits in zip(PRIMES, RADICES):
        R = 1 << bits
        for T in (0, 1, n, R - 1, R, (n - 1)**2, R*n + n - R, R*n - 1):
            yield n, R, T


def products():
    for n, bits in zip(PRIMES, RADICES):
        for a, b in ((0, n - 1), (1, 1), (n - 1, n - 1), (n - 2, n - 2),
                     (n // 2, n // 3), (n - 1, n - 7)):
            yield n, 1 << bits, a, b


def barrett_inputs():
    # Arbitrary limb widths, including equality at the lower limb bound.
    for n, w, k in ((2, 1, 2), (16, 4, 2), (18, 1, 5), (1000, 4, 3),
                    (3329, 4, 3), (8380417, 8, 3), (998244353, 1, 30),
                    (2147483647, 16, 2), (2**61 - 1, 16, 4)):
        for x in (0, n - 1, n, n + 1, n*n - 1, (1 << (2*w*k)) - 1):
            yield n, w, k, x
    # The operands of the binary64 counterexample.
    yield 998244353, 1, 30, 998244351**2


TRIGGERS = ((3329, 3328, 3323), (998244353, 998244352, 998244346),
            (998244358, 998244357, 998244357), (10**9, 999999999, 999999996))
EXPONENTS = (0, 1, 2, 4, 8, 16, 32, 64, 128)
