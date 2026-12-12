#include "ntt.h"

#include <string.h>

#if !defined(NTT_SCALAR_ONLY) && (defined(__x86_64__) || defined(__i386__)) && \
    (defined(__GNUC__) || defined(__clang__))
#define NTT_X86
#include <immintrin.h>
#endif

enum { N = 256, KEM = 3329, DSA = 8380417 };

/* A fixed multiplier w and its Shoup quotient floor(2^32 w/q). */
typedef struct {
    int32_t w;
    uint32_t ratio;
} multiplier;

typedef struct {
    int32_t q;
    int factors;
    multiplier roots[N];
    multiplier scale;
} plan;

static multiplier fixed(int32_t w, int32_t q)
{
    return (multiplier){w, (uint32_t)(((uint64_t)w << 32) / (uint32_t)q)};
}

static inline int32_t mul(int32_t a, int32_t b, int32_t q)
{
    if (q == KEM)
        return (int32_t)(int16_t)a * (int16_t)b % KEM;
    return (int32_t)((int64_t)a * b % DSA);
}

/* Fill newly reached indices a bit at a time, most significant first.
 * roots[i].w = zeta^reverse(i), with log2(factors) reversed bits.
 * Build once per batch. No shared mutable tables or external constants. */
static inline void prepare(plan *p, int32_t q)
{
    int32_t zeta = q == KEM ? 17 : 1753;
    p->q = q;
    p->factors = q == KEM ? 128 : 256;
    p->roots[0] = fixed(1, q);
    for (int bit = p->factors / 2; bit; bit /= 2) {
        for (int i = 0; i < p->factors; i += 2 * bit)
            p->roots[i + bit] = fixed(mul(p->roots[i].w, zeta, q), q);
        zeta = mul(zeta, zeta, q);
    }
    p->scale = fixed(q - (q - 1) / p->factors, q);
}

static inline int32_t add(int32_t a, int32_t b, int32_t q)
{
    int32_t s = a + b;
    return s >= q ? s - q : s;
}

static inline int32_t sub(int32_t a, int32_t b, int32_t q)
{
    int32_t d = a - b;
    return d < 0 ? d + q : d;
}

static void read_row(int32_t dst[N], const int32_t src[N], int32_t q)
{
    for (int j = 0; j < N; ++j) {
        int32_t r = q == KEM ? src[j] % KEM : src[j] % DSA;
        dst[j] = r < 0 ? r + q : r;
    }
}

static void forward(const plan *p, int32_t a[N])
{
    int k = 1;
    int32_t q = p->q;
    for (int len = N / 2; len >= N / p->factors; len /= 2) {
        for (int i = 0; i < N; i += 2 * len) {
            int32_t w = p->roots[k++].w;
            for (int j = i; j < i + len; ++j) {
                int32_t x = a[j], y = mul(a[j + len], w, q);
                a[j] = add(x, y, q);
                a[j + len] = sub(x, y, q);
            }
        }
    }
}

static void inverse(const plan *p, int32_t a[N])
{
    int k = p->factors;
    int32_t q = p->q;
    for (int len = N / p->factors; len < N; len *= 2) {
        for (int i = 0; i < N; i += 2 * len) {
            /* Reversing each level gives the negatives of the inverses. */
            int32_t w = p->roots[--k].w;
            for (int j = i; j < i + len; ++j) {
                int32_t x = a[j], y = a[j + len];
                a[j] = add(x, y, q);
                a[j + len] = mul(sub(y, x, q), w, q);
            }
        }
    }
    for (int j = 0; j < N; ++j)
        a[j] = mul(a[j], p->scale.w, q);
}

static void basemul(const plan *p, int32_t a[N], const int32_t b[N])
{
    if (p->q == DSA) {
        for (int i = 0; i < N; ++i)
            a[i] = mul(a[i], b[i], DSA);
        return;
    }
    /* Each consecutive pair of quadratic factors uses opposite roots. */
    for (int i = 0; i < N; i += 2) {
        int32_t w = p->roots[64 + i / 4].w;
        if (i & 2)
            w = KEM - w;
        int32_t ac = mul(a[i], b[i], KEM);
        int32_t bd = mul(a[i + 1], b[i + 1], KEM);
        int32_t ad = mul(a[i], b[i + 1], KEM);
        int32_t bc = mul(a[i + 1], b[i], KEM);
        a[i] = add(ac, mul(bd, w, KEM), KEM);
        a[i + 1] = add(ad, bc, KEM);
    }
}

static void scalar(const plan *p, int op, size_t count, const int32_t *a,
                   const int32_t *b, int32_t *out)
{
    int32_t x[N], y[N];
    for (size_t row = 0; row < count; ++row) {
        read_row(x, a + row * N, p->q);
        if (op == NTT_FORWARD || op == NTT_PRODUCT)
            forward(p, x);
        if (op == NTT_BASEMUL || op == NTT_PRODUCT) {
            read_row(y, b + row * N, p->q);
            if (op == NTT_PRODUCT)
                forward(p, y);
            basemul(p, x, y);
        }
        if (op == NTT_INVERSE || op == NTT_PRODUCT)
            inverse(p, x);
        memcpy(out + row * N, x, sizeof x);
    }
}

#ifdef NTT_X86
#define LANES 8
#include "ntt_simd.h"
#undef LANES
#define LANES 16
#include "ntt_simd.h"
#undef LANES
#endif

int ntt_supported(int isa)
{
#ifdef NTT_X86
    if (isa == NTT_AVX2)
        return !!__builtin_cpu_supports("avx2");
    if (isa == NTT_AVX512F)
        return !!__builtin_cpu_supports("avx512f");
#endif
    return isa == NTT_SCALAR;
}

int ntt_batch(int q, int isa, int op, size_t count, const int32_t *a,
              const int32_t *b, int32_t *out)
{
    if ((q != KEM && q != DSA) || op < NTT_FORWARD || op > NTT_PRODUCT ||
        !ntt_supported(isa) || count > SIZE_MAX / sizeof(int32_t) / N)
        return -1;
    if (!count)
        return 0;
    if (!a || !out || (op >= NTT_BASEMUL && !b))
        return -1;

    plan p;
    if (q == KEM)
        prepare(&p, KEM);
    else
        prepare(&p, DSA);
#ifdef NTT_X86
    if (isa == NTT_AVX2)
        batch8(&p, op, count, a, b, out);
    else if (isa == NTT_AVX512F)
        batch16(&p, op, count, a, b, out);
    else
#endif
        scalar(&p, op, count, a, b, out);
    return 0;
}
