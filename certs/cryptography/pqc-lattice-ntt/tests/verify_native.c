/* Standalone checks using ordinary powers and unreduced integer convolution. */
#include "ntt.h"
#include "reduce.h"

#include <limits.h>
#include <stdio.h>
#include <string.h>

enum { N = 256, ROWS = 35, SIZE = N * ROWS };

static int32_t mod(int64_t value, int q)
{
    int32_t r = (int32_t)(value % q);
    return r < 0 ? r + q : r;
}

static int32_t power(int32_t z, int e, int q)
{
    int32_t p = 1;
    while (e > 0) {
        if (e & 1)
            p = mod((int64_t)p * z, q);
        z = mod((int64_t)z * z, q);
        e /= 2;
    }
    return p;
}

static int check_reduction(int q)
{
    int64_t low = q == 3329 ? INT32_MIN : INT64_MIN;
    int64_t high = q == 3329 ? INT32_MAX : INT64_MAX;
    int64_t radix = q == 3329 ? 65536 : INT64_C(4294967296);
    int64_t bound = q * radix;
    int64_t values[] = {low, low + 1, -bound, -q, -1, 0, 1, q, bound - 1,
                        bound, bound + 1, high - 1, high};
    for (size_t i = 0; i < sizeof values / sizeof *values; ++i) {
        int32_t m, b, t;
        int64_t x = values[i];
        if (reduce_pair(q, x, &m, &b) || m < 0 || m >= q ||
            b != mod(x, q) || mod(m * radix, q) != b)
            return -1;
        int status = bounded_redc(q, x, &t);
        if (x < 0 || x >= bound) {
            if (status != -1)
                return -1;
        } else if (status || t != m) {
            return -1;
        }
    }
    return 0;
}

/* Compute the complete list of remainders by direct polynomial substitution. */
static void evaluate(int q, const int32_t *a, int32_t *image)
{
    int degree = q == 3329 ? 2 : 1;
    int z = q == 3329 ? 17 : 1753;
    int size = N / degree;
    for (int i = 0; i < size; ++i) {
        int rev = 0;
        for (int bit = 1; bit < size; bit *= 2)
            rev = 2 * rev + !!(i & bit);
        int32_t point = power(z, 2 * rev + 1, q);
        for (int k = 0; k < degree; ++k) {
            int32_t r = 0;
            for (int j = N - degree + k; j >= 0; j -= degree)
                r = mod((int64_t)point * r + a[j], q);
            image[i * degree + k] = r;
        }
    }
}

static void product(int q, const int32_t *a, const int32_t *b, int32_t *out)
{
    /* Each accumulator is bounded by 256*(q-1)^2, below 2^54. */
    for (int i = 0; i < N; ++i) {
        int64_t acc = 0;
        for (int j = 0; j < N; ++j) {
            int k = (N + i - j) % N;
            int64_t x = a[j] % q;
            acc += (j <= i ? x : -x) * (b[k] % q);
        }
        out[i] = mod(acc, q);
    }
}

static int check_ring(int q)
{
    int32_t a[SIZE], b[SIZE], left[SIZE], right[SIZE], want[SIZE], base[SIZE];
    int32_t out[SIZE], other[SIZE];
    uint32_t state = (uint32_t)q;
    for (int i = 0; i < SIZE; ++i) {
        state = state * UINT32_C(1664525) + UINT32_C(1013904223);
        a[i] = i < N ? INT32_MIN : (int32_t)((int64_t)state + INT32_MIN);
        state = state * UINT32_C(1664525) + UINT32_C(1013904223);
        b[i] = i < N ? INT32_MAX : (int32_t)((int64_t)state + INT32_MIN);
    }
    for (int i = 0; i < SIZE; i += N) {
        evaluate(q, a + i, left + i);
        evaluate(q, b + i, right + i);
        product(q, a + i, b + i, want + i);
        evaluate(q, want + i, base + i);
    }
    for (int path = NTT_SCALAR; path <= NTT_AVX512F; ++path) {
        if (!ntt_supported(path))
            continue;
        if (ntt_batch(q, path, NTT_FORWARD, ROWS, a, NULL, out) ||
            memcmp(out, left, sizeof left) ||
            ntt_batch(q, path, NTT_FORWARD, ROWS, b, NULL, other) ||
            memcmp(other, right, sizeof right) ||
            ntt_batch(q, path, NTT_BASEMUL, ROWS, out, other, out) ||
            memcmp(out, base, sizeof base) ||
            ntt_batch(q, path, NTT_INVERSE, ROWS, out, NULL, out) ||
            memcmp(out, want, sizeof want) ||
            ntt_batch(q, path, NTT_PRODUCT, ROWS, a, b, out) ||
            memcmp(out, want, sizeof want)) {
            fprintf(stderr, "mismatch q=%d path=%d\n", q, path);
            return -1;
        }
        printf("q=%d path=%d rows=%d coefficient errors=0\n", q, path, ROWS);
    }
    return 0;
}

int main(void)
{
    if (check_reduction(3329) || check_reduction(8380417) ||
        check_ring(3329) || check_ring(8380417))
        return 1;
    return 0;
}
