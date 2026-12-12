#include "engine.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum { CAP = 1 << 16 };
static int64_t weight[CAP], truth[CAP], walsh[CAP], coeff[CAP];
static const engine *backend[3];
static size_t count, cases, rejected;

static void fail(const char *reason)
{
    fprintf(stderr, "native failure at case %zu: %s\n", cases + 1, reason);
    exit(EXIT_FAILURE);
}

/* No butterflies. Evaluate every character and every subset sum directly. */
static void direct(size_t len, bool check_file)
{
    for (size_t a = 0; a < len; ++a) {
        int64_t w = 0, c = 0;
        for (size_t x = 0; x < len; ++x) {
            w += (weight[a & x] & 1) == truth[x] ? 1 : -1;
            if ((a & x) == x)
                c ^= truth[x];
        }
        if (check_file && (w != walsh[a] || c != coeff[a]))
            fail("fixture disagrees with character or subset sum");
        walsh[a] = w;
        coeff[a] = c;
    }
}

/* Compute weighted energy independently from directed cube edges. */
static metrics reference(size_t len)
{
    metrics m = {.bent = true};
    int64_t flips = 0;
    for (size_t i = 0; i < len; ++i) {
        int64_t mag = llabs(walsh[i]);
        m.energy += mag * mag;
        if (mag > m.peak)
            m.peak = mag;
        if (mag * mag != (int64_t)len)
            m.bent = false;
        for (size_t bit = 1; bit < len; bit <<= 1)
            flips += truth[i] ^ truth[i ^ bit];
    }
    if (m.energy != (int64_t)len * (int64_t)len)
        fail("Parseval");
    m.weighted = flips * (int64_t)len;
    return m;
}

static bool same(metrics a, metrics b)
{
    return a.energy == b.energy && a.peak == b.peak &&
           a.weighted == b.weighted && a.bent == b.bent;
}

enum fault {
    CLEAN, INPUT, OUTPUT_SIGN, OUTPUT_BIT, ANF_BIT, ENERGY, PEAK,
    WEIGHTED, FLAT, INVERSE, ROUNDTRIP, END_FAULTS
};

static bool verify(const engine *e, size_t len, metrics expected, enum fault fault)
{
    /* Exercise unaligned vector loads and stores on each backend. */
    _Alignas(64) static int64_t a[CAP + 1], b[CAP + 1];
    int64_t *w = a + 1, *c = b + 1;
    for (size_t i = 0; i < len; ++i) {
        c[i] = truth[i] ^ (fault == INPUT && i == len - 1);
        w[i] = 1 - 2 * c[i];
    }
    e->fwht(w, len);
    e->anf(c, len);
    if (fault == OUTPUT_SIGN) {
        /* A sign flip preserves all squared magnitudes. */
        for (size_t i = 0; i < len; ++i)
            if (w[i]) {
                w[i] = -w[i];
                break;
            }
    }
    if (fault == OUTPUT_BIT)
        w[len - 1] ^= w[len - 1] == (int64_t)len ? (int64_t)len : 1;
    if (fault == ANF_BIT)
        c[len - 1] ^= 1;
    metrics got = e->measure(w, weight, len);
    if (fault == ENERGY)
        got.energy ^= INT64_C(1) << 32;
    if (fault == PEAK)
        got.peak ^= 1;
    if (fault == WEIGHTED)
        got.weighted ^= INT64_C(1) << 32;
    if (fault == FLAT)
        got.bent = !got.bent;
    if (!same(got, expected) || memcmp(w, walsh, len * sizeof *w) ||
        memcmp(c, coeff, len * sizeof *c))
        return false;

    e->fwht(w, len);
    e->anf(c, len);
    if (fault == INVERSE)
        w[0] ^= 1;
    if (fault == ROUNDTRIP)
        c[0] ^= 1;
    for (size_t i = 0; i < len; ++i)
        if (w[i] != (int64_t)len * (1 - 2 * truth[i]) || c[i] != truth[i])
            return false;
    return true;
}

static void check(size_t len, const metrics *file)
{
    if (len <= 256)
        direct(len, file != NULL);
    metrics expected = reference(len);
    if (file && !same(expected, *file))
        fail("fixture metrics");
    for (size_t j = 0; j < count; ++j) {
        if (!verify(backend[j], len, expected, CLEAN))
            fail(backend[j]->name);
        if (!file) {
            for (enum fault f = INPUT; f < END_FAULTS; ++f) {
                if (verify(backend[j], len, expected, f))
                    fail("undetected mutation");
                ++rejected;
            }
        }
    }
    ++cases;
}

/* Strict decimal fields. Reject overflow before any signed arithmetic. */
static int64_t number(FILE *stream, int64_t low, int64_t high, int delimiter)
{
    int c = fgetc(stream);
    bool negative = c == '-';
    if (negative)
        c = fgetc(stream);
    if (c < '0' || c > '9')
        fail("missing digit");
    int64_t value = 0;
    do {
        int digit = c - '0';
        if (value > (INT64_MAX - digit) / 10)
            fail("integer overflow");
        value = 10 * value + digit;
        c = fgetc(stream);
        if (!value && (negative || c != delimiter))
            fail("noncanonical zero");
    } while (c >= '0' && c <= '9');
    if (negative)
        value = -value;
    if (value < low || value > high || c != delimiter)
        fail("invalid field or delimiter");
    return value;
}

static void fixtures(const char *path)
{
    FILE *stream = fopen(path, "rb");
    if (!stream)
        fail("cannot open fixtures");
    int64_t rows = number(stream, 1, 100000, '\n');
    for (int64_t r = 0; r < rows; ++r) {
        int64_t n = number(stream, 2, 8, ' ');
        int64_t size = INT64_C(1) << n;
        size_t len = (size_t)size;
        metrics m;
        m.energy = number(stream, 0, size * size, ' ');
        m.peak = number(stream, 0, size, ' ');
        m.weighted = number(stream, 0, n * size * size, ' ');
        m.bent = number(stream, 0, 1, ' ') != 0;
        for (size_t i = 0; i < len; ++i)
            truth[i] = number(stream, 0, 1, ' ');
        for (size_t i = 0; i < len; ++i)
            walsh[i] = number(stream, -size, size, ' ');
        for (size_t i = 0; i < len; ++i)
            coeff[i] = number(stream, 0, 1, i == len - 1 ? '\n' : ' ');
        check(len, &m);
    }
    bool complete = fgetc(stream) == EOF && !ferror(stream);
    if (fclose(stream) || !complete)
        fail("trailing data or read error");
}

/* Reproducible dense input. For large tables use scalar outputs as the
 * comparison vectors, with energy and influence still checked separately. */
static void dense(size_t len)
{
    uint32_t state = UINT32_C(0x5d1782c3);
    for (size_t i = 0; i < len; ++i) {
        state ^= state << 13;
        state ^= state >> 17;
        state ^= state << 5;
        coeff[i] = truth[i] = state >> 31;
        walsh[i] = 1 - 2 * truth[i];
    }
    backend[0]->fwht(walsh, len);
    backend[0]->anf(coeff, len);
}

static void selftest(void)
{
    for (size_t len = 4; len <= 8; len *= 2) {
        for (unsigned t = 0; t < (1u << len); ++t) {
            for (size_t i = 0; i < len; ++i)
                truth[i] = (t >> i) & 1;
            check(len, NULL);
        }
    }
    for (unsigned n = 4; n <= 16; ++n) {
        size_t len = (size_t)1 << n;
        /* Both signs of the DC and highest-weight characters. */
        for (size_t mask = 0; mask < len; mask += len - 1) {
            for (int neg = 0; neg <= 1; ++neg) {
                for (size_t i = 0; i < len; ++i) {
                    truth[i] = (weight[i & mask] & 1) ^ neg;
                    walsh[i] = i == mask ? (1 - 2 * neg) * (int64_t)len : 0;
                    coeff[i] = i == 0 ? neg : (weight[i] == 1 && (i & mask));
                }
                check(len, NULL);
            }
        }
        /* Inner product of two halves, ignoring the spare high bit for odd n. */
        size_t h = (size_t)1 << (n / 2);
        for (size_t i = 0; i < len; ++i) {
            truth[i] = weight[i & (i / h) & (h - 1)] & 1;
            walsh[i] = i < h * h ? (1 - 2 * truth[i]) * (int64_t)(len / h) : 0;
            coeff[i] = weight[i] == 2 && truth[i];
        }
        check(len, NULL);
        dense(len);
        check(len, NULL);
    }
}

enum { BATCH = 8, TRIALS = 9 };
enum operation { FWHT, ANF, STATS };

static double sample(const engine *e, enum operation op, metrics expected)
{
    _Alignas(64) static int64_t batch[BATCH][CAP];
    metrics summaries[BATCH];
    const int64_t *src = op == STATS ? walsh : truth;
    for (size_t j = 0; j < BATCH; ++j)
        for (size_t i = 0; i < CAP; ++i)
            batch[j][i] = op == FWHT ? 1 - 2 * src[i] : src[i];

    clock_t start = clock();
    for (size_t j = 0; j < BATCH; ++j) {
        if (op == FWHT)
            e->fwht(batch[j], CAP);
        else if (op == ANF)
            e->anf(batch[j], CAP);
        else
            summaries[j] = e->measure(batch[j], weight, CAP);
    }
    clock_t stop = clock();
    if (start == (clock_t)-1 || stop <= start)
        fail("insufficient timer resolution");
    for (size_t j = 0; j < BATCH; ++j) {
        if (op == STATS ? !same(summaries[j], expected) :
            memcmp(batch[j], op == FWHT ? walsh : coeff, sizeof walsh) != 0)
            fail("benchmark output mismatch");
    }
    return 1e6 * (double)(stop - start) / CLOCKS_PER_SEC / BATCH;
}

static int compare(const void *a, const void *b)
{
    double left = *(const double *)a, right = *(const double *)b;
    return (left > right) - (left < right);
}

static void bench(void)
{
    dense(CAP);
    metrics expected = reference(CAP);
    printf("n=16 median CPU us/table, %d trials of %d tables\n", TRIALS, BATCH);
    const char *names[] = {"fwht", "anf", "stats"};
    for (enum operation op = FWHT; op <= STATS; ++op) {
        double times[3][TRIALS];
        for (size_t t = 0; t <= TRIALS; ++t) {
            for (size_t k = 0; k < count; ++k) {
                size_t j = (t + k) % count;
                double us = sample(backend[j], op, expected);
                if (t)
                    times[j][t - 1] = us;
            }
        }
        printf("%s", names[op]);
        for (size_t j = 0; j < count; ++j) {
            qsort(times[j], TRIALS, sizeof(double), compare);
            double median = times[j][TRIALS / 2];
            printf(" %s=%.2f (%.2fx)", backend[j]->name, median, times[0][TRIALS / 2] / median);
        }
        putchar('\n');
    }
}

int main(int argc, char **argv)
{
    count = engines(backend);
    if (!count || count > 3)
        fail("dispatch");
    printf("native backends");
    for (size_t j = 0; j < count; ++j)
        printf(" %s", backend[j]->name);
    printf(" (selected %s)\n", backend[count - 1]->name);
    for (size_t i = 1; i < CAP; ++i)
        weight[i] = weight[i >> 1] + (int64_t)(i & 1);
    if (argc == 1)
        selftest();
    else if (argc == 3 && !strcmp(argv[1], "--fixtures"))
        fixtures(argv[2]);
    else if (argc == 2 && !strcmp(argv[1], "--bench")) {
        bench();
        return EXIT_SUCCESS;
    } else {
        fprintf(stderr, "usage: %s [--fixtures FILE | --bench]\n", argv[0]);
        return EXIT_FAILURE;
    }
    printf("native PASS tables=%zu backends=%zu differing_bits=0 mutations_rejected=%zu\n",
           cases, count, rejected);
    return EXIT_SUCCESS;
}
