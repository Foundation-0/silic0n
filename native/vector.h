/* Included once per ISA in field.c. Canonical 31-bit operands occupy the
   low half of each 64-bit lane. Both ISAs have the required 32x32 multiply. */
#if WIDTH == 256
#define ISA "avx2"
#define FN(f) f##_avx2
#define V __m256i
#define LOAD(p) _mm256_loadu_si256((const void *)(p))
#define STORE(p, v) _mm256_storeu_si256((void *)(p), (v))
#define BROADCAST(x) _mm256_set1_epi64x((long long)(x))
#define ADD _mm256_add_epi64
#define SUB _mm256_sub_epi64
#define MUL _mm256_mul_epu32
#define AND _mm256_and_si256
#define SHIFT(x) _mm256_srli_epi64((x), 31)
#elif WIDTH == 512
#define ISA "avx512f"
#define FN(f) f##_avx512f
#define V __m512i
#define LOAD _mm512_loadu_si512
#define STORE _mm512_storeu_si512
#define BROADCAST(x) _mm512_set1_epi64((long long)(x))
#define ADD _mm512_add_epi64
#define SUB _mm512_sub_epi64
#define MUL _mm512_mul_epu32
#define AND _mm512_and_si512
#define SHIFT(x) _mm512_srli_epi64((x), 31)
#else
#error Invalid SIMD width
#endif
#define LANES (WIDTH / 64)
#define TARGET __attribute__((target(ISA)))

/* Same bounds as the scalar fold. */
TARGET static inline V FN(norm)(V s)
{
    V p = BROADCAST(M31);
#if WIDTH == 256
    V mask = _mm256_cmpgt_epi64(s, BROADCAST(M31 - 1));
    return SUB(s, AND(mask, p));
#else
    return _mm512_mask_sub_epi64(s, _mm512_cmpge_epi64_mask(s, p), s, p);
#endif
}

TARGET static inline V FN(mul_add)(V a, V b, V c)
{
    V z = ADD(MUL(a, b), c);
    return FN(norm)(ADD(AND(z, BROADCAST(M31)), SHIFT(z)));
}

TARGET static void FN(horner)(size_t n, size_t d, const uint64_t *coeff,
                              const uint64_t *x, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= LANES; i += LANES) {
        V xi = LOAD(x + i), v = BROADCAST(coeff[d - 1]);
        for (size_t j = d - 1; j > 0; --j)
            v = FN(mul_add)(v, xi, BROADCAST(coeff[j - 1]));
        STORE(out + i, v);
    }
    horner(n - i, d, coeff, x + i, out + i);
}

TARGET static void FN(lagrange)(size_t n, size_t d, const uint64_t *weights,
                                const uint64_t *shares, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= LANES; i += LANES) {
        V v = BROADCAST(0);
        for (size_t j = 0; j < d; ++j)
            v = FN(mul_add)(BROADCAST(weights[j]), LOAD(shares + j * n + i), v);
        STORE(out + i, v);
    }
    for (; i < n; ++i)
        out[i] = dot(n, d, weights, shares + i);
}

TARGET static void FN(vandermonde)(size_t n, size_t d, const uint64_t *coeff,
                                   const uint64_t *x, const uint64_t *y, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= LANES; i += LANES) {
        V xi = LOAD(x + i), power = BROADCAST(1), v = BROADCAST(coeff[0]);
        for (size_t j = 1; j < d; ++j) {
            power = FN(mul_add)(power, xi, BROADCAST(0));
            v = FN(mul_add)(BROADCAST(coeff[j]), power, v);
        }
        STORE(out + i, FN(norm)(ADD(v, SUB(BROADCAST(M31), LOAD(y + i)))));
    }
    vandermonde(n - i, d, coeff, x + i, y + i, out + i);
}

TARGET static void FN(bgw)(size_t n, const uint64_t *a, const uint64_t *b,
                           const uint64_t *sum, const uint64_t *product,
                           uint64_t *sum_res, uint64_t *product_res)
{
    size_t i = 0;
    for (; n - i >= LANES; i += LANES) {
        V ai = LOAD(a + i), bi = LOAD(b + i), p = BROADCAST(M31);
        V total = FN(norm)(ADD(ai, bi));
        STORE(sum_res + i, FN(norm)(ADD(total, SUB(p, LOAD(sum + i)))));
        STORE(product_res + i, FN(mul_add)(ai, bi, SUB(p, LOAD(product + i))));
    }
    bgw(n - i, a + i, b + i, sum + i, product + i, sum_res + i, product_res + i);
}

static const struct engine FN(engine) = {
    ISA, FN(horner), FN(lagrange), FN(vandermonde), FN(bgw)
};

#undef TARGET
#undef LANES
#undef SHIFT
#undef AND
#undef MUL
#undef SUB
#undef ADD
#undef BROADCAST
#undef STORE
#undef LOAD
#undef V
#undef FN
#undef ISA
