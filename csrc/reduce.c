#include "reduce.h"

#include <stddef.h>

struct field {
    uint32_t q;
    uint32_t inv;  /* positive inverse of q modulo 2^bits */
    unsigned bits;
};

static int parameters(int32_t q, struct field *p)
{
    switch (q) {
    case 3329:
        *p = (struct field){3329, 62209, 16};
        return 0;
    case 8380417:
        *p = (struct field){8380417, 58728449, 32};
        return 0;
    default:
        return -1;
    }
}

/*
 * Compute (x - m*q)/R + q without forming a signed double-word difference.
 * m*q has the same low word as x. Its high word is in [0,q), so the
 * unsigned subtraction below always has a positive result.
 */
static uint64_t mont_shift(uint64_t x, struct field p)
{
    uint64_t mask = (UINT64_C(1) << p.bits) - 1;
    uint64_t m = ((x & mask) * p.inv) & mask;
    return (x >> p.bits) + p.q - ((m * p.q) >> p.bits);
}

int bounded_redc(int32_t q, int64_t x, int32_t *result)
{
    struct field p;
    if (!result || parameters(q, &p) || x < 0 || x >= ((int64_t)q << p.bits))
        return -1;
    uint64_t t = mont_shift((uint64_t)x, p);  /* 0 < t < 2q */
    *result = (int32_t)(t >= p.q ? t - p.q : t);
    return 0;
}

/*
 * For a nonnegative x below 2^40, truncating the reciprocal loses less
 * than one unit of quotient. All callers also have x < q*2^16, hence
 * x * reciprocal < 2^56.
 */
static uint32_t barrett_step(uint64_t x, uint32_t q, uint64_t reciprocal)
{
    uint64_t estimate = (x * reciprocal) >> 40;
    uint64_t t = x - estimate * q;
    return (uint32_t)(t >= q ? t - q : t);
}

static int32_t restore_sign(int64_t x, uint32_t r, uint32_t q)
{
    return (int32_t)(x < 0 && r ? q - r : r);
}

int reduce_pair(int32_t q, int64_t x, int32_t *montgomery, int32_t *barrett)
{
    struct field p;
    if (!montgomery || !barrett || montgomery == barrett || parameters(q, &p))
        return -1;
    if (p.bits == 16 && (x < INT32_MIN || x > INT32_MAX))
        return -1;

    /* Avoid negating the most negative int64_t. */
    uint64_t a = x < 0 ? (uint64_t)(-(x + 1)) + 1 : (uint64_t)x;
    uint64_t reciprocal = (UINT64_C(1) << 40) / p.q;

    /* A full-width input can exceed qR. Reduce the shifted value once
       more by Barrett. Its maximum is R/2 + q < q*2^16. */
    uint32_t m = barrett_step(mont_shift(a, p), p.q, reciprocal);

    /* Accumulate the unsigned magnitude from most significant limb. */
    uint32_t b = 0;
    for (int shift = 2 * (int)p.bits - 16; shift >= 0; shift -= 16) {
        uint64_t limb = (a >> shift) & UINT64_C(0xffff);
        b = barrett_step(((uint64_t)b << 16) | limb, p.q, reciprocal);
    }
    *montgomery = restore_sign(x, m, p.q);
    *barrett = restore_sign(x, b, p.q);
    return 0;
}
