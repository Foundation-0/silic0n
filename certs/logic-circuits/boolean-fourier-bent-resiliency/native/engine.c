#include "engine.h"

static void scalar_fwht(int64_t *a, size_t len)
{
    for (size_t k = 1; k < len; k *= 2) {
        for (size_t base = 0; base < len; base += 2 * k) {
            for (size_t i = base; i < base + k; ++i) {
                const int64_t x = a[i], y = a[i + k];
                a[i] = x + y;
                a[i + k] = x - y;
            }
        }
    }
}

static void scalar_anf(int64_t *a, size_t len)
{
    for (size_t k = 1; k < len; k *= 2)
        for (size_t base = 0; base < len; base += 2 * k)
            for (size_t i = base; i < base + k; ++i)
                a[i + k] ^= a[i];
}

static metrics scalar_measure(const int64_t *w, const int64_t *weights, size_t len)
{
    metrics m = {0, 0, 0, true};
    for (size_t i = 0; i < len; ++i) {
        const int64_t mag = w[i] < 0 ? -w[i] : w[i];
        const int64_t sq = mag * mag;
        m.energy += sq;
        m.weighted += weights[i] * sq;
        if (mag > m.peak)
            m.peak = mag;
        if (sq != (int64_t)len)
            m.bent = false;
    }
    return m;
}

static const engine scalar = {"scalar", scalar_fwht, scalar_anf, scalar_measure};

#if (defined(__x86_64__) || defined(__i386__)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>

#define AVX2 __attribute__((target("avx2")))
#define AVX512F __attribute__((target("avx512f")))

/* A vector holds 4 or 8 coefficients. Do the first 2 or 3 stages
 * inside each vector. In stage j the partner lane has bit j toggled.
 * For an upper lane the difference is partner minus current.
 */
static AVX2 void avx2_fwht(int64_t *a, size_t len)
{
    for (size_t i = 0; i < len; i += 4) {
        __m256i x = _mm256_loadu_si256((const __m256i_u *)(a + i));
        __m256i y = _mm256_permute4x64_epi64(x, 0xb1);
        x = _mm256_blend_epi32(_mm256_add_epi64(x, y), _mm256_sub_epi64(y, x), 0xcc);
        y = _mm256_permute4x64_epi64(x, 0x4e);
        x = _mm256_blend_epi32(_mm256_add_epi64(x, y), _mm256_sub_epi64(y, x), 0xf0);
        _mm256_storeu_si256((__m256i_u *)(a + i), x);
    }
    for (size_t k = 4; k < len; k *= 2) {
        for (size_t base = 0; base < len; base += 2 * k) {
            for (size_t i = base; i < base + k; i += 4) {
                __m256i x = _mm256_loadu_si256((const __m256i_u *)(a + i));
                __m256i y = _mm256_loadu_si256((const __m256i_u *)(a + i + k));
                _mm256_storeu_si256((__m256i_u *)(a + i), _mm256_add_epi64(x, y));
                _mm256_storeu_si256((__m256i_u *)(a + i + k), _mm256_sub_epi64(x, y));
            }
        }
    }
}

static AVX2 void avx2_anf(int64_t *a, size_t len)
{
    const __m256i zero = _mm256_setzero_si256();
    for (size_t i = 0; i < len; i += 4) {
        __m256i x = _mm256_loadu_si256((const __m256i_u *)(a + i));
        __m256i y = _mm256_permute4x64_epi64(x, 0xb1);
        x = _mm256_xor_si256(x, _mm256_blend_epi32(zero, y, 0xcc));
        y = _mm256_permute4x64_epi64(x, 0x4e);
        x = _mm256_xor_si256(x, _mm256_blend_epi32(zero, y, 0xf0));
        _mm256_storeu_si256((__m256i_u *)(a + i), x);
    }
    for (size_t k = 4; k < len; k *= 2) {
        for (size_t base = 0; base < len; base += 2 * k) {
            for (size_t i = base; i < base + k; i += 4) {
                __m256i x = _mm256_loadu_si256((const __m256i_u *)(a + i));
                __m256i y = _mm256_loadu_si256((const __m256i_u *)(a + i + k));
                _mm256_storeu_si256((__m256i_u *)(a + i + k), _mm256_xor_si256(x, y));
            }
        }
    }
}

/* Each signed 32x32 -> 64 multiply uses the low half of each 64-bit
 * lane. Multiply w by the weight first (|w * weight| <= 2^20).
 * The alternative intermediate w*w can reach 2^32 and cannot be
 * narrowed for a second multiply. Even 16 * len^3 fits in int64_t.
 */
static AVX2 metrics avx2_measure(const int64_t *w, const int64_t *weights, size_t len)
{
    const __m256i zero = _mm256_setzero_si256();
    const __m256i target = _mm256_set1_epi64x((int64_t)len);
    __m256i energy = zero, weighted = zero, peak = zero, diff = zero;
    for (size_t i = 0; i < len; i += 4) {
        __m256i x = _mm256_loadu_si256((const __m256i_u *)(w + i));
        __m256i d = _mm256_loadu_si256((const __m256i_u *)(weights + i));
        __m256i sq = _mm256_mul_epi32(x, x);
        energy = _mm256_add_epi64(energy, sq);
        weighted = _mm256_add_epi64(weighted, _mm256_mul_epi32(x, _mm256_mul_epi32(x, d)));
        diff = _mm256_or_si256(diff, _mm256_xor_si256(sq, target));
        __m256i sign = _mm256_cmpgt_epi64(zero, x);
        __m256i mag = _mm256_sub_epi64(_mm256_xor_si256(x, sign), sign);
        peak = _mm256_blendv_epi8(peak, mag, _mm256_cmpgt_epi64(mag, peak));
    }
    int64_t e[4], p[4], u[4];
    _mm256_storeu_si256((__m256i_u *)e, energy);
    _mm256_storeu_si256((__m256i_u *)p, peak);
    _mm256_storeu_si256((__m256i_u *)u, weighted);
    metrics m = {0, 0, 0, _mm256_testz_si256(diff, diff) != 0};
    for (size_t j = 0; j < 4; ++j) {
        m.energy += e[j];
        m.weighted += u[j];
        if (p[j] > m.peak)
            m.peak = p[j];
    }
    return m;
}

/* For len = 4, zero-pad the top half on load and discard it on store.
 * The third stage leaves the bottom half unchanged in both transforms.
 * In measure the inactive lanes also have a zero target.
 */
static AVX512F void avx512_fwht(int64_t *a, size_t len)
{
    const __mmask8 lanes = len == 4 ? 0x0f : 0xff;
    for (size_t i = 0; i < len; i += 8) {
        __m512i x = _mm512_maskz_loadu_epi64(lanes, a + i);
        __m512i y = _mm512_permutex_epi64(x, 0xb1);
        x = _mm512_mask_sub_epi64(_mm512_add_epi64(x, y), 0xaa, y, x);
        y = _mm512_permutex_epi64(x, 0x4e);
        x = _mm512_mask_sub_epi64(_mm512_add_epi64(x, y), 0xcc, y, x);
        y = _mm512_shuffle_i64x2(x, x, 0x4e);
        x = _mm512_mask_sub_epi64(_mm512_add_epi64(x, y), 0xf0, y, x);
        _mm512_mask_storeu_epi64(a + i, lanes, x);
    }
    for (size_t k = 8; k < len; k *= 2) {
        for (size_t base = 0; base < len; base += 2 * k) {
            for (size_t i = base; i < base + k; i += 8) {
                __m512i x = _mm512_loadu_si512(a + i);
                __m512i y = _mm512_loadu_si512(a + i + k);
                _mm512_storeu_si512(a + i, _mm512_add_epi64(x, y));
                _mm512_storeu_si512(a + i + k, _mm512_sub_epi64(x, y));
            }
        }
    }
}

static AVX512F void avx512_anf(int64_t *a, size_t len)
{
    const __mmask8 lanes = len == 4 ? 0x0f : 0xff;
    for (size_t i = 0; i < len; i += 8) {
        __m512i x = _mm512_maskz_loadu_epi64(lanes, a + i);
        x = _mm512_mask_xor_epi64(x, 0xaa, x, _mm512_permutex_epi64(x, 0xb1));
        x = _mm512_mask_xor_epi64(x, 0xcc, x, _mm512_permutex_epi64(x, 0x4e));
        x = _mm512_mask_xor_epi64(x, 0xf0, x, _mm512_shuffle_i64x2(x, x, 0x4e));
        _mm512_mask_storeu_epi64(a + i, lanes, x);
    }
    for (size_t k = 8; k < len; k *= 2) {
        for (size_t base = 0; base < len; base += 2 * k) {
            for (size_t i = base; i < base + k; i += 8) {
                __m512i x = _mm512_loadu_si512(a + i);
                __m512i y = _mm512_loadu_si512(a + i + k);
                _mm512_storeu_si512(a + i + k, _mm512_xor_si512(x, y));
            }
        }
    }
}

static AVX512F metrics avx512_measure(const int64_t *w, const int64_t *weights, size_t len)
{
    const __mmask8 lanes = len == 4 ? 0x0f : 0xff;
    const __m512i target = _mm512_maskz_set1_epi64(lanes, (int64_t)len);
    __m512i energy = _mm512_setzero_si512(), weighted = energy, peak = energy, diff = energy;
    for (size_t i = 0; i < len; i += 8) {
        __m512i x = _mm512_maskz_loadu_epi64(lanes, w + i);
        __m512i d = _mm512_maskz_loadu_epi64(lanes, weights + i);
        __m512i sq = _mm512_mul_epi32(x, x);
        energy = _mm512_add_epi64(energy, sq);
        weighted = _mm512_add_epi64(weighted, _mm512_mul_epi32(x, _mm512_mul_epi32(x, d)));
        diff = _mm512_or_si512(diff, _mm512_xor_si512(sq, target));
        peak = _mm512_max_epi64(peak, _mm512_abs_epi64(x));
    }
    metrics m = {_mm512_reduce_add_epi64(energy), _mm512_reduce_max_epi64(peak),
                 _mm512_reduce_add_epi64(weighted), _mm512_test_epi64_mask(diff, diff) == 0};
    return m;
}

static const engine avx2 = {"avx2", avx2_fwht, avx2_anf, avx2_measure};
static const engine avx512f = {"avx512f", avx512_fwht, avx512_anf, avx512_measure};
#endif

size_t engines(const engine **out)
{
    size_t count = 0;
    out[count++] = &scalar;
#ifdef AVX2
    /* The runtime checks CPUID and OS support for vector state. */
    if (__builtin_cpu_supports("avx2"))
        out[count++] = &avx2;
    if (__builtin_cpu_supports("avx512f"))
        out[count++] = &avx512f;
#endif
    return count;
}
