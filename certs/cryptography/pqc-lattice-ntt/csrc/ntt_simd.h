/* Private template, included once per lane count by ntt.c.
 * One lane holds one polynomial. A square transpose at each boundary
 * keeps the inner butterflies contiguous, even in the final stages. */

#if LANES == 8
#define V __m256i
#define FN(name) name##8
#define OP(name) _mm256_##name
#define TARGET __attribute__((target("avx2")))
#else
#define V __m512i
#define FN(name) name##16
#define OP(name) _mm512_##name
#define TARGET __attribute__((target("avx512f")))
#endif

#define SPLAT OP(set1_epi32)
#define ADD OP(add_epi32)
#define SUB OP(sub_epi32)
#define LOW OP(mullo_epi32)

/* Preserve all bits when passing an unsigned ratio to the signed splat. */
static inline TARGET V FN(broadcast)(uint32_t ratio)
{
    int32_t bits;
    memcpy(&bits, &ratio, sizeof bits);
    return SPLAT(bits);
}

/* Unsigned high 32 bits of every 32 x 32 product. The widening multiply
 * addresses even lanes, so the second pass shifts odd lanes into place. */
static inline TARGET V FN(high)(V a, V b)
{
    V even = OP(mul_epu32)(a, b);
    V odd = OP(mul_epu32)(OP(srli_epi64)(a, 32), OP(srli_epi64)(b, 32));
#if LANES == 8
    return _mm256_blend_epi32(OP(srli_epi64)(even, 32), odd, 0xaa);
#else
    return _mm512_mask_blend_epi32(0xaaaa, OP(srli_epi64)(even, 32), odd);
#endif
}

static inline TARGET V FN(trim)(V a, V limit)
{
    return OP(min_epu32)(a, SUB(a, limit));
}

/* For R=2^32 and 0 <= a < R, floor(a floor(R w/q)/R) misses
 * floor(a w/q) by at most one. Hence the difference is in [0,2q).
 * Low-word products and subtraction use defined modular instructions. */
static inline TARGET V FN(times)(V a, V w, V ratio, V q)
{
    return SUB(LOW(a, w), LOW(FN(high)(a, ratio), q));
}

/* For a,b < q, split floor(R^2/q) into hi*R+lo. The computed ratio
 * underestimates R b/q by less than 1+b/R. Since a(1+b/R) < R,
 * the approximate quotient still needs at most one correction. */
static inline TARGET V FN(product)(V a, V b, V hi, V lo, V q)
{
    V ratio = ADD(LOW(b, hi), FN(high)(b, lo));
    return FN(times)(a, b, ratio, q);
}

static inline TARGET void FN(transpose)(V v[LANES])
{
    V t[LANES], u[LANES];
    for (int j = 0; j < LANES; j += 2) {
        t[j] = OP(unpacklo_epi32)(v[j], v[j + 1]);
        t[j + 1] = OP(unpackhi_epi32)(v[j], v[j + 1]);
    }
    for (int j = 0; j < LANES; j += 4) {
        u[j] = OP(unpacklo_epi64)(t[j], t[j + 2]);
        u[j + 1] = OP(unpackhi_epi64)(t[j], t[j + 2]);
        u[j + 2] = OP(unpacklo_epi64)(t[j + 1], t[j + 3]);
        u[j + 3] = OP(unpackhi_epi64)(t[j + 1], t[j + 3]);
    }
    for (int j = 0; j < 4; ++j) {
#if LANES == 8
        v[j] = OP(permute2x128_si256)(u[j], u[j + 4], 0x20);
        v[j + 4] = OP(permute2x128_si256)(u[j], u[j + 4], 0x31);
#else
        V a = OP(shuffle_i32x4)(u[j], u[j + 4], 0x44);
        V b = OP(shuffle_i32x4)(u[j], u[j + 4], 0xee);
        V c = OP(shuffle_i32x4)(u[j + 8], u[j + 12], 0x44);
        V d = OP(shuffle_i32x4)(u[j + 8], u[j + 12], 0xee);
        v[j] = OP(shuffle_i32x4)(a, c, 0x88);
        v[j + 4] = OP(shuffle_i32x4)(a, c, 0xdd);
        v[j + 8] = OP(shuffle_i32x4)(b, d, 0x88);
        v[j + 12] = OP(shuffle_i32x4)(b, d, 0xdd);
#endif
    }
}

static TARGET void FN(read_tile)(const plan *p, V x[N],
                                 const int32_t *src, int rows)
{
    V q = SPLAT(p->q);
    V reciprocal = FN(broadcast)(p->roots[0].ratio);
    V offset = SPLAT(p->q + INT32_MIN % p->q);
    for (int i = 0; i < N; i += LANES) {
        for (int j = 0; j < LANES; ++j) {
            V v = SPLAT(0);
            if (j < rows)
                memcpy(&v, src + j * N + i, sizeof v);
            /* Bias signed inputs by 2^31 before unsigned reduction.
             * Adding (-2^31 mod q) then gives a value below 3q. */
            v = ADD(v, SPLAT(INT32_MIN));
            v = SUB(v, LOW(FN(high)(v, reciprocal), q));
            x[i + j] = FN(trim)(FN(trim)(ADD(v, offset), q), q);
        }
        FN(transpose)(x + i);
    }
}

static TARGET void FN(forward)(const plan *p, V a[N])
{
    int k = 1;
    V q = SPLAT(p->q), twice = ADD(q, q);
    for (int len = N / 2; len >= N / p->factors; len /= 2) {
        for (int i = 0; i < N; i += 2 * len) {
            multiplier m = p->roots[k++];
            V w = SPLAT(m.w), ratio = FN(broadcast)(m.ratio);
            for (int j = i; j < i + len; ++j) {
                /* Both operands below 2q. Store results below 4q. */
                V x = FN(trim)(a[j], twice);
                V y = FN(times)(a[j + len], w, ratio, q);
                a[j] = ADD(x, y);
                a[j + len] = SUB(ADD(x, twice), y);
            }
        }
    }
    for (int j = 0; j < N; ++j)
        a[j] = FN(trim)(FN(trim)(a[j], twice), q);
}

static TARGET void FN(inverse)(const plan *p, V a[N])
{
    int k = p->factors;
    V q = SPLAT(p->q), twice = ADD(q, q);
    for (int len = N / p->factors; len < N; len *= 2) {
        for (int i = 0; i < N; i += 2 * len) {
            multiplier m = p->roots[--k];
            V w = SPLAT(m.w), ratio = FN(broadcast)(m.ratio);
            for (int j = i; j < i + len; ++j) {
                /* The inverse preserves [0,2q) throughout. */
                V x = a[j], y = a[j + len];
                a[j] = FN(trim)(ADD(x, y), twice);
                a[j + len] = FN(times)(SUB(ADD(y, twice), x), w, ratio, q);
            }
        }
    }
    V w = SPLAT(p->scale.w), ratio = FN(broadcast)(p->scale.ratio);
    for (int j = 0; j < N; ++j)
        a[j] = FN(trim)(FN(times)(a[j], w, ratio, q), q);
}

static TARGET void FN(basemul)(const plan *p, V a[N], const V b[N])
{
    V q = SPLAT(p->q), twice = ADD(q, q);
    V hi = FN(broadcast)(p->roots[0].ratio);
    /* q is odd and > 1, so floor((R^2 - 1)/q) = floor(R^2/q). */
    V lo = FN(broadcast)((uint32_t)(UINT64_MAX / (uint32_t)p->q));
    if (p->q == DSA) {
        for (int j = 0; j < N; ++j)
            a[j] = FN(trim)(FN(product)(a[j], b[j], hi, lo, q), q);
        return;
    }
    for (int j = 0; j < N; j += 2) {
        multiplier m = p->roots[64 + j / 4];
        V ac = FN(product)(a[j], b[j], hi, lo, q);
        V bd = FN(product)(a[j + 1], b[j + 1], hi, lo, q);
        V ad = FN(product)(a[j], b[j + 1], hi, lo, q);
        V bc = FN(product)(a[j + 1], b[j], hi, lo, q);
        V t = FN(times)(bd, SPLAT(m.w), FN(broadcast)(m.ratio), q);
        V real = (j & 2) ? SUB(ADD(ac, twice), t) : ADD(ac, t);
        a[j] = FN(trim)(FN(trim)(real, twice), q);
        a[j + 1] = FN(trim)(FN(trim)(ADD(ad, bc), twice), q);
    }
}

static TARGET void FN(batch)(const plan *p, int op, size_t count,
                             const int32_t *a, const int32_t *b, int32_t *out)
{
    V x[N], y[N];
    for (size_t row = 0; row < count; row += LANES) {
        int rows = count - row < LANES ? (int)(count - row) : LANES;
        FN(read_tile)(p, x, a + row * N, rows);
        if (op == NTT_FORWARD || op == NTT_PRODUCT)
            FN(forward)(p, x);
        if (op == NTT_BASEMUL || op == NTT_PRODUCT) {
            FN(read_tile)(p, y, b + row * N, rows);
            if (op == NTT_PRODUCT)
                FN(forward)(p, y);
            FN(basemul)(p, x, y);
        }
        if (op == NTT_INVERSE || op == NTT_PRODUCT)
            FN(inverse)(p, x);
        for (int i = 0; i < N; i += LANES) {
            FN(transpose)(x + i);
            for (int j = 0; j < rows; ++j)
                memcpy(out + row * N + j * N + i, &x[i + j], sizeof(V));
        }
    }
}

#undef LOW
#undef SUB
#undef ADD
#undef SPLAT
#undef TARGET
#undef OP
#undef FN
#undef V
