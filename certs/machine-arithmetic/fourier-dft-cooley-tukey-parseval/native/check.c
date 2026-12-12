#include "engine.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef struct {
    uint32_t p, generator;
} modulus;

static const modulus moduli[] = {{998244353u, 3u}, {12289u, 11u}};
enum { MODULI = sizeof moduli / sizeof *moduli };

typedef struct {
    unsigned n;
    field f;
    uint32_t w[2][LIMIT], scale[LIMIT * LANES];
} plan;

typedef uint32_t batch[LIMIT * LANES];

static uint32_t multiply(uint32_t x, uint32_t y, uint32_t p)
{
    return (uint32_t)((uint64_t)x * y % p);
}

static uint32_t power(uint32_t x, uint32_t e, uint32_t p)
{
    uint32_t r = 1;
    for (; e; e >>= 1) {
        if (e & 1u)
            r = multiply(r, x, p);
        x = multiply(x, x, p);
    }
    return r;
}

static void prepare(plan *t, modulus m, unsigned n)
{
    uint32_t p = m.p;
    uint32_t r = (uint32_t)((UINT64_C(1) << 32) % p);
    uint32_t inverse = 1;
    /* Five Newton steps double the correct bits from one to 32. */
    for (unsigned i = 0; i < 5; ++i)
        inverse *= 2u - p * inverse;
    uint32_t root = power(m.generator, (p - 1) / n, p);
    if ((p - 1) % n || p * inverse != 1u || power(root, n / 2, p) != p - 1) {
        fputs("invalid modulus, inverse or root order\n", stderr);
        exit(EXIT_FAILURE);
    }
    t->n = n;
    t->f = (field){p, 0u - inverse, multiply(r, r, p)};
    for (unsigned dir = 0; dir < 2; ++dir) {
        uint32_t base = dir ? power(root, n - 1, p) : root;
        for (unsigned h = 1; h < n; h *= 2) {
            uint32_t step = power(base, n / (2 * h), p);
            uint32_t z = r;
            for (unsigned j = 0; j < h; ++j) {
                t->w[dir][h + j] = z;
                z = multiply(z, step, p);
            }
        }
    }
    uint32_t scale = power(n, p - 2, p);
    for (unsigned i = 0; i < n * LANES; ++i)
        t->scale[i] = scale;
}

static void permute(batch a, unsigned n)
{
    for (unsigned i = 1, j = 0; i < n; ++i) {
        unsigned bit = n >> 1;
        while (j & bit) {
            j ^= bit;
            bit >>= 1;
        }
        j ^= bit;
        if (j > i) {
            uint32_t temp[LANES];
            memcpy(temp, a + i * LANES, sizeof temp);
            memcpy(a + i * LANES, a + j * LANES, sizeof temp);
            memcpy(a + j * LANES, temp, sizeof temp);
        }
    }
}

/* Compute each stage directly from the original samples. After a width-s
   merge, block b contains the DFT of samples reverse_bits(b) + j * (n/s).
   Neither the permutation nor the Montgomery tables enter this reference. */
static int stage_matches(const batch output, const batch input, unsigned n,
                         unsigned s, modulus m, unsigned inverse)
{
    uint32_t phase[LIMIT];
    uint32_t root = power(m.generator, (m.p - 1) / s, m.p);
    if (inverse)
        root = power(root, m.p - 2, m.p);
    for (unsigned i = 0; i < s; ++i)
        phase[i] = power(root, i, m.p);
    unsigned stride = n / s;
    for (unsigned b = 0; b < stride; ++b) {
        unsigned start = 0;
        for (unsigned mask = 1; mask < stride; mask *= 2)
            start = 2 * start + ((mask & b) != 0);
        for (unsigned k = 0; k < s; ++k) {
            uint64_t sums[LANES] = {0};
            for (unsigned j = 0; j < s; ++j) {
                uint32_t z = phase[(j * k) % s];
                const uint32_t *x = input + (start + j * stride) * LANES;
                for (unsigned l = 0; l < LANES; ++l)
                    sums[l] += multiply(x[l], z, m.p);
            }
            for (unsigned l = 0; l < LANES; ++l)
                if (output[(b * s + k) * LANES + l] != sums[l] % m.p)
                    return 0;
        }
    }
    return 1;
}

enum fault {
    CLEAN, BAD_MONT, BAD_BARRETT, BAD_TWIDDLE, BAD_PERMUTE, BAD_MERGE, BAD_INVERSE_MERGE,
    BAD_SCALE, BAD_PRODUCT, BAD_REVERSE, BAD_PARSEVAL, BAD_CONVOLUTION
};

enum result {
    PASS, MULTIPLICATION, REDUCTION, FORWARD_STAGE, INVERSE_STAGE, ROUND_TRIP,
    POINTWISE, PARSEVAL, CONVOLUTION
};

static int transform(const kernel *k, const plan *t, batch a, unsigned inverse,
                     const uint32_t *input, modulus m, enum fault fault)
{
    permute(a, t->n);
    if (fault == BAD_PERMUTE)
        a[0] ^= 1;
    for (unsigned h = 1; h < t->n; h *= 2) {
        k->stage(a, t->n, h, t->w[inverse] + h, t->f);
        if ((!inverse && fault == BAD_MERGE) || (inverse && fault == BAD_INVERSE_MERGE))
            a[t->n * LANES - 1] ^= 1;
        if (input && !stage_matches(a, input, t->n, 2 * h, m, inverse))
            return 0;
    }
    if (inverse)
        k->products(a, a, t->scale, t->n * LANES, t->f);
    return 1;
}

static uint32_t random_word(uint32_t *state)
{
    *state ^= *state << 13;
    *state ^= *state >> 17;
    *state ^= *state << 5;
    return *state;
}

static void fill(batch a, batch b, unsigned n, uint32_t p)
{
    uint32_t state = 0x5e729a43u ^ n ^ p;
    for (unsigned j = 0; j < n; ++j) {
        uint32_t *x = a + j * LANES;
        uint32_t *y = b + j * LANES;
        x[0] = 0;                        y[0] = p - 1;
        x[1] = p - 1;                    y[1] = p - 1;
        x[2] = (j == n - 1);             y[2] = (j == 1);
        x[3] = (j & 1u) ? 1 : p - 1;    y[3] = p - x[3];
        x[4] = j;                        y[4] = p - 1 - j;
        x[5] = (j == 0) ? p - 1 : 0;    y[5] = 1;
        x[6] = (j % 4 == 0);             y[6] = (j % 2 == 0);
        x[7] = (p - 1) / 2;              y[7] = (p + 1) / 2;
        for (unsigned l = 8; l < LANES; ++l) {
            x[l] = random_word(&state) % p;
            y[l] = random_word(&state) % p;
        }
    }
}

enum output_index { X, Y, MULTIPLY, BARRETT, POINTS, REVERSED, INVERTED, CIRCULAR, OUTPUTS };
typedef batch snapshot[OUTPUTS];

static enum result verify(const kernel *k, modulus m, unsigned n, enum fault fault,
                          snapshot out)
{
    batch a, b, quotient;
    uint32_t *x = out[X], *y = out[Y], *xy = out[POINTS];
    uint32_t *work = out[MULTIPLY], *recovered = out[INVERTED];
    plan t;
    prepare(&t, m, n);
    uint32_t p = m.p;
    size_t count = n * LANES, bytes = count * sizeof(uint32_t);
    fill(a, b, n, p);
    if (fault == BAD_MONT)
        t.f.r_squared = 0;
    k->products(work, a, b, count, t.f);
    for (size_t i = 0; i < count; ++i)
        if (work[i] != multiply(a[i], b[i], p))
            return MULTIPLICATION;

    for (size_t i = 0; i < count; ++i)
        quotient[i] = (uint32_t)(((uint64_t)b[i] << 32) / p);
    if (fault == BAD_BARRETT)
        quotient[1] = 0;
    k->barrett(out[BARRETT], a, b, quotient, count, p);
    for (size_t i = 0; i < count; ++i)
        if (out[BARRETT][i] != multiply(a[i], b[i], p))
            return REDUCTION;

    memcpy(x, a, bytes);
    memcpy(y, b, bytes);
    if (fault == BAD_TWIDDLE)
        t.w[0][1] = 0;
    if (!transform(k, &t, x, 0, a, m, fault) || !transform(k, &t, y, 0, b, m, fault))
        return FORWARD_STAGE;

    memcpy(recovered, x, bytes);
    if (fault == BAD_SCALE)
        t.scale[1] = 0;
    if (!transform(k, &t, recovered, 1, x, m, fault))
        return INVERSE_STAGE;
    if (memcmp(recovered, a, bytes))
        return ROUND_TRIP;

    k->products(xy, x, y, count, t.f);
    if (fault == BAD_PRODUCT)
        xy[count / 2] ^= 1;
    for (size_t i = 0; i < count; ++i)
        if (xy[i] != multiply(x[i], y[i], p))
            return POINTWISE;

    work = out[REVERSED];
    for (unsigned j = 0; j < n; ++j) {
        unsigned r = fault == BAD_REVERSE ? j : (n - j) % n;
        k->products(work + j * LANES, x + j * LANES, y + r * LANES, LANES, t.f);
    }
    if (fault == BAD_PARSEVAL)
        work[7] ^= 1;
    for (unsigned l = 0; l < LANES; ++l) {
        uint64_t signal = 0, spectrum = 0;
        for (unsigned j = 0; j < n; ++j) {
            unsigned i = j * LANES + l;
            signal += multiply(a[i], b[i], p);
            spectrum += work[i];
            if (work[i] != multiply(x[i], y[((n - j) % n) * LANES + l], p))
                return PARSEVAL;
        }
        if (spectrum % p != n * signal % p)
            return PARSEVAL;
    }

    recovered = out[CIRCULAR];
    memcpy(recovered, xy, bytes);
    if (!transform(k, &t, recovered, 1, xy, m, fault))
        return INVERSE_STAGE;
    if (fault == BAD_CONVOLUTION)
        recovered[count - 1] ^= 1;
    for (unsigned j = 0; j < n; ++j) {
        uint64_t sums[LANES] = {0};
        for (unsigned i = 0; i < n; ++i) {
            unsigned r = (n + j - i) % n;
            for (unsigned l = 0; l < LANES; ++l)
                sums[l] += multiply(a[i * LANES + l], b[r * LANES + l], p);
        }
        for (unsigned l = 0; l < LANES; ++l)
            if (recovered[j * LANES + l] != sums[l] % p)
                return CONVOLUTION;
    }
    return PASS;
}

static int test(const kernel **list, size_t count)
{
    snapshot reference, candidate;
    static const enum result expected[] = {
        PASS, MULTIPLICATION, REDUCTION, FORWARD_STAGE, FORWARD_STAGE, FORWARD_STAGE,
        INVERSE_STAGE, ROUND_TRIP, POINTWISE, PARSEVAL, PARSEVAL, CONVOLUTION
    };
    unsigned pairs = 0, bins = 0, checks = 0, rejected = 0;
    for (unsigned i = 0; i < MODULI; ++i) {
        modulus m = moduli[i];
        unsigned levels = 1;
        for (unsigned n = 2; n <= LIMIT; n *= 2, ++levels) {
            for (size_t index = 0; index < count; ++index) {
                const kernel *k = list[index];
                enum result r = verify(k, m, n, CLEAN, index ? candidate : reference);
                if (r != PASS) {
                    fprintf(stderr, "%s p=%u N=%u failed check %d\n", k->name, m.p, n, r);
                    return 0;
                }
                if (index) {
                    for (unsigned j = 0; j < OUTPUTS; ++j) {
                        if (memcmp(reference[j], candidate[j], n * LANES * sizeof(uint32_t))) {
                            fprintf(stderr, "%s p=%u N=%u differs from scalar output %u\n",
                                    k->name, m.p, n, j);
                            return 0;
                        }
                    }
                }
            }
            pairs += LANES;
            bins += n * LANES;
            checks += 4 * levels * n * LANES;
        }
        for (unsigned f = BAD_MONT; f <= BAD_CONVOLUTION; ++f) {
            for (size_t index = 0; index < count; ++index) {
                const kernel *k = list[index];
                enum result r = verify(k, m, 16, (enum fault)f, candidate);
                if (r != expected[f]) {
                    fprintf(stderr, "%s p=%u mutation %u got %d expected %d\n",
                            k->name, m.p, f, r, expected[f]);
                    return 0;
                }
            }
            ++rejected;
        }
    }
    for (size_t index = 0; index < count; ++index) {
        printf("%s PASS pairs=%u stage_residues=%u convolution_bins=%u "
               "parseval=%u montgomery=%u barrett=%u mismatches=0 mutations_rejected=%u\n",
               list[index]->name, pairs, checks, bins, pairs, bins, bins, rejected);
    }
    printf("scalar/SIMD residues compared=%zu differing_bits=0\n",
           (count - 1) * bins * OUTPUTS);
    return 1;
}

static void print_lane(const batch x, unsigned n)
{
    putchar('[');
    for (unsigned j = 0; j < n; ++j)
        printf("%s%u", j ? "," : "", x[j * LANES + 8]);
    putchar(']');
}

static int samples(const kernel *k)
{
    for (unsigned i = 0; i < MODULI; ++i) {
        modulus m = moduli[i];
        for (unsigned n = 2; n <= LIMIT; n *= 2) {
            plan t;
            batch a, b;
            prepare(&t, m, n);
            fill(a, b, n, m.p);
            memcpy(b, a, n * LANES * sizeof *a);
            if (!transform(k, &t, b, 0, a, m, CLEAN))
                return 0;
            printf("{\"p\":%u,\"n\":%u,\"x\":", m.p, n);
            print_lane(a, n);
            printf(",\"fx\":");
            print_lane(b, n);
            puts("}");
        }
    }
    return !ferror(stdout);
}

/* Include permutation and all stages. The recurrence F^4 = n^2 I gives
   a closed-form check of every sample after an entire timed loop. */
static int benchmark(const kernel **list, size_t count, modulus m)
{
    enum { REPS = 384, RUNS = 7 };
    plan t;
    batch original, a;
    prepare(&t, m, LIMIT);
    fill(original, a, LIMIT, m.p);
    uint32_t factor = power(LIMIT, REPS / 2, m.p);
    double timings[ENGINES][RUNS];
    uint64_t checksum[ENGINES];
    for (unsigned trial = 0; trial < RUNS; ++trial) {
        for (size_t slot = 0; slot < count; ++slot) {
            /* Rotate the execution order to distribute thermal drift. */
            size_t i = (slot + trial) % count;
            const kernel *k = list[i];
            double *seconds = timings[i];
            memcpy(a, original, sizeof a);
            clock_t start = clock();
            for (unsigned r = 0; r < REPS; ++r)
                transform(k, &t, a, 0, NULL, m, CLEAN);
            clock_t end = clock();
            if (start == (clock_t)-1 || end == (clock_t)-1 || end <= start) {
                fputs("CPU timer unavailable or insufficient resolution\n", stderr);
                return 0;
            }
            double elapsed = (double)(end - start) / CLOCKS_PER_SEC;
            unsigned pos = trial;
            while (pos && seconds[pos - 1] > elapsed) {
                seconds[pos] = seconds[pos - 1];
                --pos;
            }
            seconds[pos] = elapsed;
            checksum[i] = 0;
            for (unsigned j = 0; j < LIMIT * LANES; ++j) {
                if (a[j] != multiply(original[j], factor, m.p)) {
                    fputs("repeated transform mismatch\n", stderr);
                    return 0;
                }
                checksum[i] = checksum[i] * 65599u + a[j];
            }
        }
    }
    for (size_t i = 0; i < count; ++i) {
        double median = timings[i][RUNS / 2];
        double ns = median * 1e9 / (REPS * LANES);
        double speedup = timings[0][RUNS / 2] / median;
        printf("bench p=%u N=%u %s ns/transform=%.2f speedup=%.2fx "
               "checksum=%016" PRIx64 "\n", m.p, LIMIT, list[i]->name, ns, speedup, checksum[i]);
    }
    return 1;
}

int main(int argc, char **argv)
{
    const kernel *list[ENGINES];
    size_t count = available(list);
    if (argc == 2 && strcmp(argv[1], "--sample") == 0)
        return samples(list[0]) ? EXIT_SUCCESS : EXIT_FAILURE;
    if (argc == 2 && strcmp(argv[1], "--bench") == 0) {
        for (unsigned i = 0; i < MODULI; ++i)
            if (!benchmark(list, count, moduli[i]))
                return EXIT_FAILURE;
    } else if (argc == 1) {
        if (!test(list, count))
            return EXIT_FAILURE;
    } else {
        fputs("usage: verify [--sample|--bench]\n", stderr);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
