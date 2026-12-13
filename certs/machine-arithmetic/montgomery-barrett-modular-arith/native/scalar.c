#include "kernels.h"

/* High half of a 64 by 64 bit product in base R = 2^32.
 * Each carry step adds at most (R-1)^2 and R-1, which fits in 64 bits. */
static uint64_t high_product(uint64_t x, uint64_t y)
{
    const uint64_t xl = (uint32_t)x, xh = x >> 32;
    const uint64_t yl = (uint32_t)y, yh = y >> 32;
    const uint64_t u = xh * yl + ((xl * yl) >> 32);
    const uint64_t v = xl * yh + (uint32_t)u;
    return xh * yh + (u >> 32) + (v >> 32);
}

static uint64_t correct(uint64_t r, uint32_t n)
{
    return r >= n ? r - n : r;
}

void scalar_mont(const params *p, const uint32_t *a, const uint32_t *b,
                 uint32_t *out, size_t count)
{
    for (size_t i = 0; i < count; ++i) {
        const uint64_t x = (uint64_t)a[i] * b[i];
        const uint32_t m = (uint32_t)x * p->nprime;
        const uint64_t mn = (uint64_t)m * p->n;
        /* R divides x + mn. Count its low-word carry by rounding mn up
         * in the division by R. This avoids forming the 65-bit sum. */
        uint64_t t = (x >> 32) + ((mn + UINT32_MAX) >> 32);
#ifndef MUTATE_MONT
        t = correct(t, p->n);
#endif
        out[i] = (uint32_t)t;
    }
}

void scalar_barrett(const params *p, const uint32_t *a, const uint32_t *b,
                    uint32_t *out, size_t count)
{
    for (size_t i = 0; i < count; ++i) {
        const uint64_t x = (uint64_t)a[i] * b[i];
        uint64_t r = x - high_product(x, p->mu) * p->n;
#ifndef MUTATE_BARRETT
        r = correct(r, p->n);
#endif
        out[i] = (uint32_t)r;
    }
}

void scalar_limb(const params *p, const uint32_t *a, const uint32_t *b,
                 uint32_t *out, size_t count)
{
    for (size_t i = 0; i < count; ++i) {
        const uint64_t x = (uint64_t)a[i] * b[i];
        const uint64_t q = high_product(x >> p->shift, p->scaled_mu);
        uint64_t r = correct(x - q * p->n, p->n);
#ifndef MUTATE_LIMB
        r = correct(r, p->n);
#endif
        out[i] = (uint32_t)r;
    }
}
