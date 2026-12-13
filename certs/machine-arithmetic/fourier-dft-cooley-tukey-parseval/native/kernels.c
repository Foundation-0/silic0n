#include "engine.h"

/* R = 2^32. Both primes are < 2^30. For a,b < p, t < 2^60 and
   m*p < 2^62, so no carry is lost. (t + m*p)/R is integral and < 2p. */
static inline uint32_t mont(uint32_t a, uint32_t b, field f)
{
    uint64_t t = (uint64_t)a * b;
    uint32_t m = (uint32_t)t * f.neg_inverse;
    uint32_t x = (uint32_t)((t + (uint64_t)m * f.p) >> 32);
    return x >= f.p ? x - f.p : x;
}

static void scalar_stage(uint32_t *a, unsigned n, unsigned h,
                         const uint32_t *w, field f)
{
    for (unsigned start = 0; start < n; start += 2 * h) {
        for (unsigned j = 0; j < h; ++j) {
            uint32_t *lo = a + (start + j) * LANES;
            uint32_t *hi = lo + h * LANES;
            uint32_t tw = w[j];
            for (unsigned i = 0; i < LANES; ++i) {
                uint32_t x = lo[i], y = mont(hi[i], tw, f);
                lo[i] = x + y >= f.p ? x + y - f.p : x + y;
                uint32_t borrow = 0u - (x < y);
                hi[i] = (x - y) + (borrow & f.p);
            }
        }
    }
}

static void scalar_products(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                            size_t count, field f)
{
    for (size_t i = 0; i < count; ++i)
        dst[i] = mont(a[i], mont(b[i], f.r_squared, f), f);
}

/* Shoup's fixed-multiplier form of Barrett reduction. For R = 2^32,
   b' = floor(R*b/p), the estimate q = floor(a*b'/R) undershoots
   floor(a*b/p) by at most one since a/R < 1. Thus 0 <= a*b - q*p < 2p,
   and computing the difference modulo R preserves it exactly. */
static void scalar_barrett(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                           const uint32_t *quotient, size_t count, uint32_t p)
{
    for (size_t i = 0; i < count; ++i) {
        uint32_t q = (uint32_t)(((uint64_t)a[i] * quotient[i]) >> 32);
        uint32_t rem = a[i] * b[i] - q * p;
        dst[i] = rem >= p ? rem - p : rem;
    }
}

static const kernel scalar = {"scalar", scalar_stage, scalar_products, scalar_barrett};

#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
#include <immintrin.h>
#define V8  __attribute__((target("avx2")))
#define V16 __attribute__((target("avx512f")))

/* Widening multiplication uses the low 32 bits of each 64-bit pair.
   Split even and odd lanes and pack their reduced quotients back together. */
V8 static inline __m256i reduce8(__m256i x, __m256i p)
{
    return _mm256_min_epu32(x, _mm256_sub_epi32(x, p));
}

V8 static inline __m256i mont8(__m256i a, __m256i b, __m256i p, __m256i inv)
{
    __m256i even = _mm256_mul_epu32(a, b);
    __m256i odd = _mm256_mul_epu32(_mm256_srli_epi64(a, 32),
                                   _mm256_srli_epi64(b, 32));
    __m256i me = _mm256_mul_epu32(even, inv);
    __m256i mo = _mm256_mul_epu32(odd, inv);
    even = _mm256_add_epi64(even, _mm256_mul_epu32(me, p));
    odd = _mm256_add_epi64(odd, _mm256_mul_epu32(mo, p));
    /* The low halves of both sums are zero by construction. */
    return reduce8(_mm256_or_si256(_mm256_srli_epi64(even, 32), odd), p);
}

V8 static void stage8(uint32_t *a, unsigned n, unsigned h,
                      const uint32_t *w, field f)
{
    __m256i p = _mm256_set1_epi32((int)f.p);
    __m256i inv = _mm256_set1_epi32((int)f.neg_inverse);
    for (unsigned base = 0; base < n; base += 2 * h) {
        for (unsigned j = 0; j < h; ++j) {
            __m256i tw = _mm256_set1_epi32((int)w[j]);
            uint32_t *x = a + (base + j) * LANES;
            uint32_t *y = x + h * LANES;
            for (unsigned i = 0; i < LANES; i += 8) {
                __m256i u = _mm256_loadu_si256((const __m256i *)(x + i));
                __m256i v = _mm256_loadu_si256((const __m256i *)(y + i));
                v = mont8(v, tw, p, inv);
                __m256i sum = reduce8(_mm256_add_epi32(u, v), p);
                __m256i d = _mm256_sub_epi32(u, v);
                __m256i diff = _mm256_min_epu32(d, _mm256_add_epi32(d, p));
                _mm256_storeu_si256((__m256i *)(x + i), sum);
                _mm256_storeu_si256((__m256i *)(y + i), diff);
            }
        }
    }
}

V8 static void products8(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                         size_t count, field f)
{
    __m256i p = _mm256_set1_epi32((int)f.p);
    __m256i inv = _mm256_set1_epi32((int)f.neg_inverse);
    __m256i rr = _mm256_set1_epi32((int)f.r_squared);
    for (size_t i = 0; i < count; i += 8) {
        __m256i x = _mm256_loadu_si256((const __m256i *)(a + i));
        __m256i y = _mm256_loadu_si256((const __m256i *)(b + i));
        __m256i z = mont8(x, mont8(y, rr, p, inv), p, inv);
        _mm256_storeu_si256((__m256i *)(dst + i), z);
    }
}

V8 static void barrett8(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                        const uint32_t *quotient, size_t count, uint32_t modulus)
{
    __m256i p = _mm256_set1_epi32((int)modulus);
    for (size_t i = 0; i < count; i += 8) {
        __m256i x = _mm256_loadu_si256((const __m256i *)(a + i));
        __m256i y = _mm256_loadu_si256((const __m256i *)(b + i));
        __m256i z = _mm256_loadu_si256((const __m256i *)(quotient + i));
        __m256i even = _mm256_mul_epu32(x, z);
        __m256i odd = _mm256_mul_epu32(_mm256_srli_epi64(x, 32),
                                       _mm256_srli_epi64(z, 32));
        __m256i q = _mm256_blend_epi32(_mm256_srli_epi64(even, 32), odd, 0xaa);
        __m256i r = _mm256_sub_epi32(_mm256_mullo_epi32(x, y),
                                     _mm256_mullo_epi32(q, p));
        _mm256_storeu_si256((__m256i *)(dst + i), reduce8(r, p));
    }
}

V16 static inline __m512i reduce16(__m512i x, __m512i p)
{
    __mmask16 ge = _mm512_cmpge_epu32_mask(x, p);
    return _mm512_mask_sub_epi32(x, ge, x, p);
}

V16 static inline __m512i mont16(__m512i a, __m512i b, __m512i p, __m512i inv)
{
    __m512i even = _mm512_mul_epu32(a, b);
    __m512i odd = _mm512_mul_epu32(_mm512_srli_epi64(a, 32),
                                   _mm512_srli_epi64(b, 32));
    __m512i me = _mm512_mul_epu32(even, inv);
    __m512i mo = _mm512_mul_epu32(odd, inv);
    even = _mm512_add_epi64(even, _mm512_mul_epu32(me, p));
    odd = _mm512_add_epi64(odd, _mm512_mul_epu32(mo, p));
    return reduce16(_mm512_or_si512(_mm512_srli_epi64(even, 32), odd), p);
}

V16 static void stage16(uint32_t *a, unsigned n, unsigned h,
                        const uint32_t *w, field f)
{
    __m512i p = _mm512_set1_epi32((int)f.p);
    __m512i inv = _mm512_set1_epi32((int)f.neg_inverse);
    for (unsigned base = 0; base < n; base += 2 * h) {
        for (unsigned j = 0; j < h; ++j) {
            __m512i tw = _mm512_set1_epi32((int)w[j]);
            uint32_t *x = a + (base + j) * LANES;
            uint32_t *y = x + h * LANES;
            for (unsigned i = 0; i < LANES; i += 16) {
                __m512i u = _mm512_loadu_si512(x + i);
                __m512i v = mont16(_mm512_loadu_si512(y + i), tw, p, inv);
                __m512i sum = reduce16(_mm512_add_epi32(u, v), p);
                __mmask16 borrow = _mm512_cmplt_epu32_mask(u, v);
                __m512i d = _mm512_sub_epi32(u, v);
                __m512i diff = _mm512_mask_add_epi32(d, borrow, d, p);
                _mm512_storeu_si512(x + i, sum);
                _mm512_storeu_si512(y + i, diff);
            }
        }
    }
}

V16 static void products16(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                           size_t count, field f)
{
    __m512i p = _mm512_set1_epi32((int)f.p);
    __m512i inv = _mm512_set1_epi32((int)f.neg_inverse);
    __m512i rr = _mm512_set1_epi32((int)f.r_squared);
    for (size_t i = 0; i < count; i += 16) {
        __m512i x = _mm512_loadu_si512(a + i);
        __m512i y = _mm512_loadu_si512(b + i);
        _mm512_storeu_si512(dst + i, mont16(x, mont16(y, rr, p, inv), p, inv));
    }
}

V16 static void barrett16(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                          const uint32_t *quotient, size_t count, uint32_t modulus)
{
    __m512i p = _mm512_set1_epi32((int)modulus);
    for (size_t i = 0; i < count; i += 16) {
        __m512i x = _mm512_loadu_si512(a + i);
        __m512i y = _mm512_loadu_si512(b + i);
        __m512i z = _mm512_loadu_si512(quotient + i);
        __m512i even = _mm512_mul_epu32(x, z);
        __m512i odd = _mm512_mul_epu32(_mm512_srli_epi64(x, 32),
                                       _mm512_srli_epi64(z, 32));
        __m512i q = _mm512_mask_blend_epi32(0xaaaa, _mm512_srli_epi64(even, 32), odd);
        __m512i r = _mm512_sub_epi32(_mm512_mullo_epi32(x, y),
                                     _mm512_mullo_epi32(q, p));
        _mm512_storeu_si512(dst + i, reduce16(r, p));
    }
}

static const kernel avx2 = {"AVX2", stage8, products8, barrett8};
static const kernel avx512 = {"AVX-512F", stage16, products16, barrett16};
#endif

size_t available(const kernel **list)
{
    size_t count = 0;
    list[count++] = &scalar;
#if (defined(__x86_64__) || defined(__i386__)) && defined(__GNUC__)
    __builtin_cpu_init();
    if (__builtin_cpu_supports("avx2"))
        list[count++] = &avx2;
    if (__builtin_cpu_supports("avx512f"))
        list[count++] = &avx512;
#endif
    return count;
}
