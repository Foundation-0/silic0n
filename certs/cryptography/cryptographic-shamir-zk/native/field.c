#include "field.h"

static uint64_t inverse(uint64_t x)
{
    uint64_t v = 1;
    for (uint64_t k = M31 - 2; k; k >>= 1) {
        if (k & 1)
            v = v * x % M31;
        x = x * x % M31;
    }
    return v;
}

int weights_at_zero(const uint64_t *nodes, size_t d, uint64_t *w)
{
    if (d == 0)
        return 0;
    for (size_t i = 0; i < d; ++i) {
        if (!nodes[i] || nodes[i] >= M31)
            return 0;
        for (size_t j = 0; j < i; ++j)
            if (nodes[i] == nodes[j])
                return 0;
    }
    uint64_t unity = 0;
    for (size_t i = 0; i < d; ++i) {
        uint64_t num = 1, den = 1;
        for (size_t j = 0; j < d; ++j) {
            if (j == i)
                continue;
            num = num * nodes[j] % M31;
            den = den * (nodes[j] + M31 - nodes[i]) % M31;
        }
        w[i] = num * inverse(den) % M31;
        if (w[i] * den % M31 != num)
            return 0;
        unity = (unity + w[i]) % M31;
    }
    return unity == 1;
}

/* 0 <= s < 2p, p=2^31-1. Adding 1 precisely when s>=p before
   masking subtracts p from the upper half of this interval. */
static inline uint64_t norm(uint64_t s)
{
    return (s + ((s + 1) >> 31)) & M31;
}

/* a*b+c <= p*(p-1)+1 < 2^62, so one Mersenne fold gives < 2p. */
static inline uint64_t mul_add(uint64_t a, uint64_t b, uint64_t c)
{
    uint64_t z = a * b + c;
    return norm((z & M31) + (z >> 31));
}

static void horner(size_t n, size_t d, const uint64_t *coeff, const uint64_t *x,
                   uint64_t *out)
{
    for (size_t i = 0; i < n; ++i) {
        uint64_t v = coeff[d - 1];
        for (size_t j = d - 1; j > 0; --j)
            v = mul_add(v, x[i], coeff[j - 1]);
        out[i] = v;
    }
}

static uint64_t dot(size_t n, size_t d, const uint64_t *weights, const uint64_t *shares)
{
    uint64_t v = 0;
    for (size_t j = 0; j < d; ++j)
        v = mul_add(weights[j], shares[j * n], v);
    return v;
}

static void lagrange(size_t n, size_t d, const uint64_t *weights,
                     const uint64_t *shares, uint64_t *out)
{
    for (size_t i = 0; i < n; ++i)
        out[i] = dot(n, d, weights, shares + i);
}

static void vandermonde(size_t n, size_t d, const uint64_t *coeff,
                        const uint64_t *x, const uint64_t *y, uint64_t *out)
{
    for (size_t i = 0; i < n; ++i) {
        uint64_t v = coeff[0], power = 1;
        for (size_t j = 1; j < d; ++j) {
            power = mul_add(power, x[i], 0);
            v = mul_add(coeff[j], power, v);
        }
        out[i] = norm(v + M31 - y[i]);
    }
}

static void bgw(size_t n, const uint64_t *a, const uint64_t *b,
                const uint64_t *sum, const uint64_t *product,
                uint64_t *sum_res, uint64_t *product_res)
{
    for (size_t i = 0; i < n; ++i) {
        sum_res[i] = norm(norm(a[i] + b[i]) + M31 - sum[i]);
        product_res[i] = mul_add(a[i], b[i], M31 - product[i]);
    }
}

static const struct engine scalar = {"scalar", horner, lagrange, vandermonde, bgw};

#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
#include <immintrin.h>
#define WIDTH 256
#include "vector.h"
#undef WIDTH
#define WIDTH 512
#include "vector.h"
#undef WIDTH
#endif

const struct engine *engine_at(size_t index)
{
#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
    /* The feature predicates account for OS support for extended state. */
    if (index == 2 && __builtin_cpu_supports("avx512f"))
        return &engine_avx512f;
    if (index == 1 && __builtin_cpu_supports("avx2"))
        return &engine_avx2;
#endif
    return index == 0 ? &scalar : NULL;
}

const struct engine *engine_best(void)
{
    for (size_t i = 2; i > 0; --i) {
        const struct engine *v = engine_at(i);
        if (v)
            return v;
    }
    return &scalar;
}
