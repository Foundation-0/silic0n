#include "engine.h"

#if defined(__x86_64__) || defined(__i386__)
#include <immintrin.h>
#define X86_SIMD 1
#define TARGET2 __attribute__((target("avx2")))
#define TARGET5 __attribute__((target("avx512f")))
#endif

bool available(Backend b)
{
#ifdef X86_SIMD
    /* These runtime feature tests include OS support for vector state. */
    if (b == AVX512F) return __builtin_cpu_supports("avx512f") != 0;
    if (b == AVX2) return __builtin_cpu_supports("avx2") != 0;
#endif
    return b == SCALAR;
}

Backend fastest(void)
{
    if (available(AVX512F)) return AVX512F;
    if (available(AVX2)) return AVX2;
    return SCALAR;
}

const char *backend_name(Backend b)
{
    switch (b) {
    case SCALAR: return "scalar";
    case AVX2: return "avx2";
    case AVX512F: return "avx512f";
    default: return "unknown";
    }
}

#ifdef X86_SIMD
static TARGET2 __m256i load4(const uint64_t *p)
{
    return _mm256_loadu_si256((const __m256i_u *)p);
}

static TARGET2 void store4(uint64_t *p, __m256i v)
{
    _mm256_storeu_si256((__m256i_u *)p, v);
}

static TARGET2 size_t eval4(Clauses db, size_t n, const uint64_t *models, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 4; i += 4) {
        __m256i x = load4(models + i);
        __m256i p = _mm256_and_si256(x, load4(db.pos + i));
        __m256i q = _mm256_andnot_si256(x, load4(db.neg + i));
        store4(out + i, _mm256_or_si256(p, q));
    }
    return i;
}

static TARGET5 size_t eval8(Clauses db, size_t n, const uint64_t *models, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 8; i += 8) {
        __m512i x = _mm512_loadu_si512(models + i);
        __m512i p = _mm512_and_si512(x, _mm512_loadu_si512(db.pos + i));
        __m512i q = _mm512_andnot_si512(x, _mm512_loadu_si512(db.neg + i));
        _mm512_storeu_si512(out + i, _mm512_or_si512(p, q));
    }
    return i;
}

static TARGET2 size_t subsumes4(Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 4; i += 4) {
        __m256i p = _mm256_andnot_si256(load4(c.pos + i), load4(a.pos + i));
        __m256i q = _mm256_andnot_si256(load4(c.neg + i), load4(a.neg + i));
        __m256i same = _mm256_cmpeq_epi64(_mm256_or_si256(p, q), _mm256_setzero_si256());
        store4(out + i, _mm256_srli_epi64(same, 63));
    }
    return i;
}

static TARGET5 size_t subsumes8(Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 8; i += 8) {
        __m512i p = _mm512_andnot_si512(_mm512_loadu_si512(c.pos + i),
                                       _mm512_loadu_si512(a.pos + i));
        __m512i q = _mm512_andnot_si512(_mm512_loadu_si512(c.neg + i),
                                       _mm512_loadu_si512(a.neg + i));
        __mmask8 same = _mm512_cmpeq_epi64_mask(_mm512_or_si512(p, q), _mm512_setzero_si512());
        _mm512_storeu_si512(out + i, _mm512_maskz_set1_epi64(same, 1));
    }
    return i;
}

static TARGET2 size_t pivots4(Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 4; i += 4) {
        __m256i p = _mm256_and_si256(load4(a.pos + i), load4(c.neg + i));
        __m256i q = _mm256_and_si256(load4(a.neg + i), load4(c.pos + i));
        store4(out + i, _mm256_or_si256(p, q));
    }
    return i;
}

static TARGET5 size_t pivots8(Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
    for (; n - i >= 8; i += 8) {
        __m512i p = _mm512_and_si512(_mm512_loadu_si512(a.pos + i),
                                    _mm512_loadu_si512(c.neg + i));
        __m512i q = _mm512_and_si512(_mm512_loadu_si512(a.neg + i),
                                    _mm512_loadu_si512(c.pos + i));
        _mm512_storeu_si512(out + i, _mm512_or_si512(p, q));
    }
    return i;
}

/* A clause needs attention if it is neither satisfied nor tautological.
   Among those, remaining == 0 gives a conflict and a single remaining
   bit forces that variable. All lanes use the same pre-round assignment. */
static TARGET2 uint64_t union4(__m256i v)
{
    __m128i h = _mm_or_si128(_mm256_castsi256_si128(v), _mm256_extracti128_si256(v, 1));
    uint64_t bits[2];
    _mm_storeu_si128((__m128i_u *)bits, h);
    return bits[0] | bits[1];
}

static TARGET2 size_t force4(Clauses db, size_t n, Closure *r)
{
    __m256i yes = _mm256_set1_epi64x((long long)r->yes);
    __m256i no = _mm256_set1_epi64x((long long)r->no);
    __m256i known = _mm256_or_si256(yes, no);
    __m256i zero = _mm256_setzero_si256(), one = _mm256_set1_epi64x(1);
    __m256i add = zero, remove = zero, failed = zero;
    size_t i = 0;
    for (; n - i >= 4; i += 4) {
        __m256i p = load4(db.pos + i), q = load4(db.neg + i);
        __m256i sat = _mm256_or_si256(_mm256_and_si256(yes, p), _mm256_and_si256(no, q));
        __m256i skip = _mm256_or_si256(sat, _mm256_and_si256(p, q));
        __m256i rem = _mm256_andnot_si256(known, _mm256_or_si256(p, q));
        __m256i multi = _mm256_and_si256(rem, _mm256_sub_epi64(rem, one));
        __m256i take = _mm256_cmpeq_epi64(_mm256_or_si256(skip, multi), zero);
        __m256i unit = _mm256_and_si256(rem, take);
        add = _mm256_or_si256(add, _mm256_and_si256(unit, p));
        remove = _mm256_or_si256(remove, _mm256_and_si256(unit, q));
        failed = _mm256_or_si256(failed, _mm256_and_si256(take, _mm256_cmpeq_epi64(rem, zero)));
    }
    r->yes |= union4(add);
    r->no |= union4(remove);
    r->conflict = _mm256_movemask_epi8(failed) != 0;
    return i;
}

static TARGET5 size_t force8(Clauses db, size_t n, Closure *r)
{
    __m512i yes = _mm512_set1_epi64((long long)r->yes);
    __m512i no = _mm512_set1_epi64((long long)r->no);
    __m512i known = _mm512_or_si512(yes, no);
    __m512i zero = _mm512_setzero_si512(), one = _mm512_set1_epi64(1);
    __m512i add = zero, remove = zero;
    __mmask8 failed = 0;
    size_t i = 0;
    for (; n - i >= 8; i += 8) {
        __m512i p = _mm512_loadu_si512(db.pos + i), q = _mm512_loadu_si512(db.neg + i);
        __m512i sat = _mm512_or_si512(_mm512_and_si512(yes, p), _mm512_and_si512(no, q));
        __m512i skip = _mm512_or_si512(sat, _mm512_and_si512(p, q));
        __m512i rem = _mm512_andnot_si512(known, _mm512_or_si512(p, q));
        __m512i multi = _mm512_and_si512(rem, _mm512_sub_epi64(rem, one));
        __mmask8 take = _mm512_cmpeq_epi64_mask(_mm512_or_si512(skip, multi), zero);
        __m512i unit = _mm512_maskz_mov_epi64(take, rem);
        add = _mm512_or_si512(add, _mm512_and_si512(unit, p));
        remove = _mm512_or_si512(remove, _mm512_and_si512(unit, q));
        failed |= take & _mm512_cmpeq_epi64_mask(rem, zero);
    }
    r->yes |= (uint64_t)_mm512_reduce_or_epi64(add);
    r->no |= (uint64_t)_mm512_reduce_or_epi64(remove);
    r->conflict = failed != 0;
    return i;
}
#endif

void evaluate(Backend b, Clauses db, size_t n, const uint64_t *models, uint64_t *out)
{
    size_t i = 0;
#ifdef X86_SIMD
    if (b == AVX2) i = eval4(db, n, models, out);
    if (b == AVX512F) i = eval8(db, n, models, out);
#else
    (void)b;
#endif
    for (; i < n; ++i)
        out[i] = (db.pos[i] & models[i]) | (db.neg[i] & ~models[i]);
}

void subsumes(Backend b, Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
#ifdef X86_SIMD
    if (b == AVX2) i = subsumes4(a, c, n, out);
    if (b == AVX512F) i = subsumes8(a, c, n, out);
#else
    (void)b;
#endif
    for (; i < n; ++i)
        out[i] = ((a.pos[i] & ~c.pos[i]) | (a.neg[i] & ~c.neg[i])) == 0;
}

void pivots(Backend b, Clauses a, Clauses c, size_t n, uint64_t *out)
{
    size_t i = 0;
#ifdef X86_SIMD
    if (b == AVX2) i = pivots4(a, c, n, out);
    if (b == AVX512F) i = pivots8(a, c, n, out);
#else
    (void)b;
#endif
    for (; i < n; ++i)
        out[i] = (a.pos[i] & c.neg[i]) | (a.neg[i] & c.pos[i]);
}

Closure propagate(Backend b, Clauses db, size_t n, uint64_t yes, uint64_t no)
{
    Closure r = {yes, no, (yes & no) != 0};
    while (!r.conflict) {
        yes = r.yes;
        no = r.no;
        size_t i = 0;
#ifdef X86_SIMD
        if (b == AVX2) i = force4(db, n, &r);
        if (b == AVX512F) i = force8(db, n, &r);
#else
        (void)b;
#endif
        for (; i < n; ++i) {
            uint64_t p = db.pos[i], q = db.neg[i];
            if ((p & yes) | (q & no) | (p & q)) continue;
            uint64_t rem = (p | q) & ~(yes | no);
            if (rem == 0) {
                r.conflict = true;
            } else if ((rem & (rem - 1)) == 0) {
                r.yes |= p & rem;
                r.no |= q & rem;
            }
        }
        if (r.yes & r.no) r.conflict = true;
        if (yes == r.yes && no == r.no) break;
    }
    return r;
}

bool rup(Backend b, Clauses db, size_t n, uint64_t pos, uint64_t neg)
{
    /* Negating the candidate sets its negative variables true and positives false. */
    return propagate(b, db, n, neg, pos).conflict;
}
