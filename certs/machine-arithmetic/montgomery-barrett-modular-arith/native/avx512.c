#include <immintrin.h>

typedef __m512i vec;
#define KERNEL(name) avx512_##name
#define broadcast    _mm512_set1_epi64
#define add          _mm512_add_epi64
#define sub          _mm512_sub_epi64
#define mul          _mm512_mul_epu32
#define bit_and      _mm512_and_si512
#define upper(x)     _mm512_srli_epi64((x), 32)
#define lower_to_upper(x) _mm512_slli_epi64((x), 32)
#define shift_right  _mm512_srl_epi64

static inline vec pack(vec even, vec odd)
{
    return _mm512_mask_blend_epi32(0xaaaa, even, lower_to_upper(odd));
}

static inline vec correct(vec r, vec n)
{
    return _mm512_mask_sub_epi64(r, _mm512_cmpge_epu64_mask(r, n), r, n);
}

#include "simd.h"
