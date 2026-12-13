/* Shared implementation for the vector types and operations in avx2.c
 * and avx512.c. Each mul widens the low words of 64-bit lanes. */
#include "kernels.h"
#include <string.h>

enum { words = sizeof(vec) / sizeof(uint32_t) };

static inline vec load_words(const uint32_t *p)
{
    vec x;
    memcpy(&x, p, sizeof x);
    return x;
}

static inline vec montgomery(vec x, vec n, vec nprime)
{
    const vec m = mul(x, nprime);
    const vec mn = mul(m, n);
    /* floor(x/R) + ceil(mn/R) retains the carry of the cancelled words. */
    vec t = add(upper(x), upper(add(mn, broadcast(UINT32_MAX))));
#ifndef MUTATE_MONT
    t = correct(t, n);
#endif
    return t;
}

void KERNEL(mont)(const params *p, const uint32_t *a, const uint32_t *b,
                  uint32_t *out, size_t count)
{
    const vec n = broadcast(p->n), nprime = broadcast(p->nprime);
    size_t i = 0;
    for (; count - i >= words; i += words) {
        const vec va = load_words(a + i), vb = load_words(b + i);
        const vec even = montgomery(mul(va, vb), n, nprime);
        const vec odd = montgomery(mul(upper(va), upper(vb)), n, nprime);
        const vec results = pack(even, odd);
        memcpy(out + i, &results, sizeof results);
    }
    if (i < count)
        scalar_mont(p, a + i, b + i, out + i, count - i);
}

/* High half of x * (yl + 2^32 yh), carrying twice across the middle word. */
static inline vec high_product(vec x, vec yl, vec yh)
{
    const vec xh = upper(x);
    const vec u = add(mul(xh, yl), upper(mul(x, yl)));
    const vec v = add(mul(x, yh), bit_and(u, broadcast(UINT32_MAX)));
    return add(mul(xh, yh), add(upper(u), upper(v)));
}

static inline vec barrett(vec x, vec n, vec yl, vec yh, __m128i shift, int limb)
{
    const vec q = high_product(limb ? shift_right(x, shift) : x, yl, yh);
    /* For noncanonical inputs the quotient can exceed a single word.
     * q*n <= x, so both parts of the product fit in the lane. */
    const vec qn = add(mul(q, n), lower_to_upper(mul(upper(q), n)));
    vec r = sub(x, qn);
    if (limb) {
        r = correct(r, n);
#ifndef MUTATE_LIMB
        r = correct(r, n);
#endif
    } else {
#ifndef MUTATE_BARRETT
        r = correct(r, n);
#endif
    }
    return r;
}

static inline void reduce_batch(const params *p, const uint32_t *a, const uint32_t *b,
                                uint32_t *out, size_t count, int limb)
{
    const vec n = broadcast(p->n);
    const uint64_t y = limb ? p->scaled_mu : p->mu;
    const vec yl = broadcast((uint32_t)y), yh = broadcast(y >> 32);
    const __m128i shift = _mm_cvtsi32_si128(limb ? (int)p->shift : 0);
    size_t i = 0;
    for (; count - i >= words; i += words) {
        const vec va = load_words(a + i), vb = load_words(b + i);
        const vec even = barrett(mul(va, vb), n, yl, yh, shift, limb);
        const vec odd = barrett(mul(upper(va), upper(vb)), n, yl, yh, shift, limb);
        const vec results = pack(even, odd);
        memcpy(out + i, &results, sizeof results);
    }
    if (i < count) {
        kernel tail = limb ? scalar_limb : scalar_barrett;
        tail(p, a + i, b + i, out + i, count - i);
    }
}

void KERNEL(barrett)(const params *p, const uint32_t *a, const uint32_t *b,
                     uint32_t *out, size_t count)
{
    reduce_batch(p, a, b, out, count, 0);
}

void KERNEL(limb)(const params *p, const uint32_t *a, const uint32_t *b,
                  uint32_t *out, size_t count)
{
    reduce_batch(p, a, b, out, count, 1);
}
