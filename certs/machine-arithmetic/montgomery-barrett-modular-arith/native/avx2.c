#include <immintrin.h>

typedef __m256i vec;
#define KERNEL(name) avx2_##name
#define broadcast    _mm256_set1_epi64x
#define add          _mm256_add_epi64
#define sub          _mm256_sub_epi64
#define mul          _mm256_mul_epu32
#define bit_and      _mm256_and_si256
#define upper(x)     _mm256_srli_epi64((x), 32)
#define lower_to_upper(x) _mm256_slli_epi64((x), 32)
#define shift_right  _mm256_srl_epi64

static inline vec pack(vec even, vec odd)
{
    return _mm256_blend_epi32(even, lower_to_upper(odd), 0xaa);
}

static inline vec correct(vec r, vec n)
{
    /* Signed comparison is exact because 0 <= r < 3n < 2^34. */
    const vec mask = _mm256_cmpgt_epi64(r, sub(n, broadcast(1)));
    return sub(r, bit_and(mask, n));
}

#include "simd.h"
