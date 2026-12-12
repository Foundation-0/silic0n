/* Emit three binary32 spectra, each followed by its unnormalized int64 spectrum.
 * The reader in Python sums the squared dyadic values without further rounding.
 */
#include "engine.h"

#include <float.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

_Static_assert(CHAR_BIT == 8 && sizeof(float) == 4 && FLT_RADIX == 2 &&
               FLT_MANT_DIG == 24 && FLT_MIN_EXP == -125 && FLT_MAX_EXP == 128,
               "requires binary32 float");
enum { N = 1 << 16 };
static float rounded[N];
static int64_t signs[N], exact[N], work[N], weights[N];

static void normalized(void)
{
    const float scale = 0x1.6a09e6p-1f;
    for (size_t stride = 1; stride < N; stride *= 2) {
        for (size_t start = 0; start < N; start += 2 * stride) {
            for (size_t i = start; i < start + stride; ++i) {
                float x = rounded[i], y = rounded[i + stride];
                float sum = x + y, difference = x - y;
                rounded[i] = sum * scale;
                rounded[i + stride] = difference * scale;
            }
        }
    }
}

static void output(uint64_t word, unsigned bytes)
{
    for (unsigned j = 0; j < bytes; ++j) {
        if (putchar((int)(word & 255)) == EOF)
            exit(EXIT_FAILURE);
        word >>= 8;
    }
}

int main(void)
{
    const engine *backends[3];
    size_t count = engines(backends);
    for (size_t i = 1; i < N; ++i)
        weights[i] = weights[i / 2] + (int64_t)(i % 2);
    for (int family = 0; family < 3; ++family) {
        for (size_t i = 0; i < N; ++i) {
            int bit = 0;
            if (family == 0)
                bit = i == N - 1;
            else if (family == 1)
                bit = weights[i] >= 9;
            else
                for (size_t x = i; x; x /= 4)
                    bit ^= x % 4 == 3;
            signs[i] = 1 - 2 * bit;
            rounded[i] = (float)signs[i];
        }
        normalized();
        for (size_t k = 0; k < count; ++k) {
            const engine *e = backends[k];
            memcpy(work, signs, sizeof signs);
            e->fwht(work, N);
            if (k == 0)
                memcpy(exact, work, sizeof work);
            metrics m = e->measure(work, weights, N);
            if (m.energy != (int64_t)N * N || memcmp(work, exact, sizeof work))
                return EXIT_FAILURE;
            e->fwht(work, N);
            for (size_t i = 0; i < N; ++i)
                if (work[i] != N * signs[i])
                    return EXIT_FAILURE;
        }
        for (size_t i = 0; i < N; ++i) {
            uint32_t bits;
            memcpy(&bits, &rounded[i], sizeof bits);
            output(bits, 4);
        }
        for (size_t i = 0; i < N; ++i)
            output((uint64_t)exact[i], 8);
    }
    return fflush(stdout) == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
