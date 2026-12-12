#include "check.h"
#include "field.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum { N = 8192, D = 13, TERMS = 8, REPEATS = 128, TRIALS = 7 };

struct batch {
    uint64_t coeff[D], weights[D], nodes[D];
    uint64_t x[N], a[N], b[N], sum[N], product[N], secret[N], shares[D * N];
    uint64_t out[N + 1], second[N + 1];
};

static void require(int ok, const char *reason)
{
    if (!ok) {
        fprintf(stderr, "native check failed: %s\n", reason);
        exit(EXIT_FAILURE);
    }
}

/* Independent reference arithmetic uses integer division throughout. */
static uint64_t evaluate(const uint64_t *c, size_t d, uint64_t x)
{
    uint64_t v = 0;
    for (size_t j = d; j > 0; --j)
        v = (v * x + c[j - 1]) % M31;
    return v;
}

static uint64_t state;

static uint64_t sample(void)
{
    state ^= state << 13;
    state ^= state >> 7;
    state ^= state << 17;
    return state % M31;
}

static void prepare(struct batch *b, size_t n, size_t d)
{
    static const uint64_t edge[] = {0, 1, M31 - 1, M31 - 2, 2, 1u << 30, M31 >> 1};
    for (size_t j = 0; j < d; ++j) {
        b->coeff[j] = j % 2 == 0 ? M31 - 1 : sample();
        b->nodes[j] = j % 2 == 0 ? M31 - 1 - j : j;
    }
    require(weights_at_zero(b->nodes, d, b->weights), "bad nodes");
    for (size_t i = 0; i < n; ++i) {
        uint64_t c[D];
        for (size_t j = 0; j < d; ++j)
            c[j] = sample();
        b->x[i] = i < sizeof edge / sizeof edge[0] ? edge[i] : sample();
        b->a[i] = evaluate(b->coeff, d, b->x[i]);
        b->b[i] = i < sizeof edge / sizeof edge[0] ? edge[i] : sample();
        b->sum[i] = (b->a[i] + b->b[i]) % M31;
        b->product[i] = b->a[i] * b->b[i] % M31;
        b->secret[i] = c[0];
        for (size_t j = 0; j < d; ++j)
            b->shares[j * n + i] = evaluate(c, d, b->nodes[j]);
    }
}

/* Poisoned slots catch missed stores. The next slot catches a wide tail. */
static void poison(struct batch *b, size_t n)
{
    memset(b->out, 0xff, (n + 1) * sizeof *b->out);
    memset(b->second, 0xff, (n + 1) * sizeof *b->second);
}

static size_t comparisons;

static void compare(const uint64_t *out, size_t n, const uint64_t *expected,
                    const char *name)
{
    for (size_t i = 0; i < n; ++i)
        require(out[i] == (expected ? expected[i] : 0), name);
    require(out[n] == UINT64_MAX, "out-of-bounds store");
    comparisons += n;
}

static void check_batch(const struct engine *v, struct batch *b, size_t n, size_t d)
{
    poison(b, n);
    v->horner(n, d, b->coeff, b->x, b->out);
    compare(b->out, n, b->a, "Horner");
    poison(b, n);
    v->lagrange(n, d, b->weights, b->shares, b->out);
    compare(b->out, n, b->secret, "interpolation");
    poison(b, n);
    v->vandermonde(n, d, b->coeff, b->x, b->a, b->out);
    compare(b->out, n, NULL, "Vandermonde");
    poison(b, n);
    v->bgw(n, b->a, b->b, b->sum, b->product, b->out, b->second);
    compare(b->out, n, NULL, "BGW addition");
    compare(b->second, n, NULL, "BGW multiplication");
}

static size_t mutations;

/* Require the exact fault syndrome, including all untouched lanes. */
static void inject(const struct engine *v, struct batch *b)
{
    enum { n = 19, d = 7 };
    uint64_t expected[n] = {0};
    prepare(b, n, d);
    check_batch(v, b, n, d);
    for (size_t i = 0; i < n; ++i) {
        uint64_t original = b->a[i];
        const uint64_t delta = i ? 1 + sample() % (M31 - 1) : 1;
        b->a[i] = (original + delta) % M31;
        expected[i] = M31 - delta;
        poison(b, n);
        v->vandermonde(n, d, b->coeff, b->x, b->a, b->out);
        compare(b->out, n, expected, "tampered share");
        b->a[i] = original;
        ++mutations;
        for (size_t k = 0; k < 2; ++k) {
            uint64_t *claim = k ? b->product : b->sum;
            original = claim[i];
            claim[i] = (original + delta) % M31;
            poison(b, n);
            v->bgw(n, b->a, b->b, b->sum, b->product, b->out, b->second);
            compare(b->out, n, k ? NULL : expected, "bad sum");
            compare(b->second, n, k ? expected : NULL, "bad product");
            claim[i] = original;
            ++mutations;
        }
        expected[i] = 0;
        for (size_t j = 0; j < d; ++j) {
            size_t pos = j * n + i;
            original = b->shares[pos];
            b->shares[pos] = (original + delta) % M31;
            poison(b, n);
            v->lagrange(n, d, b->weights, b->shares, b->out);
            uint64_t changed[n];
            memcpy(changed, b->secret, sizeof changed);
            changed[i] = (changed[i] + delta * b->weights[j]) % M31;
            require(changed[i] != b->secret[i], "ineffective mutation");
            compare(b->out, n, changed, "changed reconstruction");
            b->shares[pos] = original;
            ++mutations;
        }
    }
    for (size_t j = 0; j < d; ++j) {
        uint64_t original = b->coeff[j];
        b->coeff[j] = (original + 1) % M31;
        poison(b, n);
        v->horner(n, d, b->coeff, b->x, b->out);
        for (size_t i = 0; i < n; ++i)
            expected[i] = evaluate(b->coeff, d, b->x[i]);
        require(expected[1] != b->a[1], "ineffective coefficient change");
        compare(b->out, n, expected, "changed coefficient");
        b->coeff[j] = original;
        ++mutations;

        original = b->weights[j];
        b->weights[j] = (original + 1) % M31;
        poison(b, n);
        v->lagrange(n, d, b->weights, b->shares, b->out);
        for (size_t i = 0; i < n; ++i)
            expected[i] = (b->secret[i] + b->shares[j * n + i]) % M31;
        require(memcmp(expected, b->secret, sizeof expected), "ineffective weight change");
        compare(b->out, n, expected, "changed weight");
        b->weights[j] = original;
        ++mutations;
    }
    const uint64_t invalid[] = {0, M31, b->nodes[1]};
    for (size_t i = 0; i < sizeof invalid / sizeof invalid[0]; ++i) {
        b->nodes[0] = invalid[i];
        require(!weights_at_zero(b->nodes, d, b->weights), "invalid node accepted");
        ++mutations;
    }
}

static void check(struct batch *b)
{
    const struct engine *best = NULL;
    for (size_t id = 0; id < 3; ++id) {
        const struct engine *v = engine_at(id);
        if (!v) {
            printf("native engine=%zu unavailable\n", id);
            continue;
        }
        best = v;
        /* Replay identical input bits for each supported implementation. */
        state = UINT64_C(0x1042aa93b57e);
        comparisons = mutations = 0;
        for (size_t d = 1; d <= D; ++d) {
            for (size_t n = 0; n <= 24; ++n) {
                prepare(b, n, d);
                check_batch(v, b, n, d);
            }
            prepare(b, 257, d);
            check_batch(v, b, 257, d);
        }
        inject(v, b);
        prepare(b, N, TERMS);
        check_batch(v, b, N, TERMS);
        printf("native %s: residues=%zu mutations=%zu differing_bits=0\n",
               v->name, comparisons, mutations);
    }
    require(best && engine_best() == best, "runtime dispatch");
    printf("native selected=%s\n", best->name);
}

/* Single-threaded process CPU time per result. Alternate engine order
   between samples, warming the same batch for each measurement. */
enum operation { HORNER, LAGRANGE, VANDERMONDE, BGW, OPERATIONS };
static const char *const labels[] = {"horner", "lagrange", "vandermonde", "bgw"};

static void run(const struct engine *v, struct batch *b, enum operation op)
{
    switch (op) {
    case HORNER:
        v->horner(N, TERMS, b->coeff, b->x, b->out);
        break;
    case LAGRANGE:
        v->lagrange(N, TERMS, b->weights, b->shares, b->out);
        break;
    case VANDERMONDE:
        v->vandermonde(N, TERMS, b->coeff, b->x, b->a, b->out);
        break;
    case BGW:
        v->bgw(N, b->a, b->b, b->sum, b->product, b->out, b->second);
        break;
    default:
        require(0, "invalid workload");
    }
}

static double median(double *samples)
{
    for (size_t i = 1; i < TRIALS; ++i) {
        double x = samples[i];
        size_t j = i;
        while (j && samples[j - 1] > x) {
            samples[j] = samples[j - 1];
            --j;
        }
        samples[j] = x;
    }
    return samples[TRIALS / 2];
}

static void bench(struct batch *b)
{
    prepare(b, N, TERMS);
    for (size_t id = 0; id < 3; ++id)
        if (engine_at(id))
            check_batch(engine_at(id), b, N, TERMS);
    printf("median CPU ns/item, n=%d terms=%d repeats=%d trials=%d\n",
           N, TERMS, REPEATS, TRIALS);
    for (enum operation op = HORNER; op < OPERATIONS; ++op) {
        double timings[3][TRIALS] = {{0}};
        for (size_t t = 0; t < TRIALS; ++t) {
            for (size_t k = 0; k < 3; ++k) {
                size_t id = (k + t) % 3;
                const struct engine *v = engine_at(id);
                if (!v)
                    continue;
                poison(b, N);
                run(v, b, op);
                clock_t start = clock();
                for (size_t j = 0; j < REPEATS; ++j)
                    run(v, b, op);
                clock_t end = clock();
                require(start != (clock_t)-1 && end != (clock_t)-1 && end > start,
                        "insufficient timer resolution");
                timings[id][t] = (double)(end - start) * 1e9 / CLOCKS_PER_SEC / N / REPEATS;
                compare(b->out, N, op == HORNER ? b->a : op == LAGRANGE ? b->secret : NULL,
                        labels[op]);
                if (op == BGW)
                    compare(b->second, N, NULL, "BGW multiplication");
            }
        }
        const double scalar = median(timings[0]);
        printf("%-12s scalar=%.3f", labels[op], scalar);
        for (size_t id = 1; id < 3; ++id) {
            const struct engine *v = engine_at(id);
            if (v) {
                const double elapsed = median(timings[id]);
                printf(" %s=%.3f (%.2fx)", v->name, elapsed, scalar / elapsed);
            }
        }
        putchar('\n');
    }
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--replay"))
        return replay();
    if (argc != 2 || (strcmp(argv[1], "--check") && strcmp(argv[1], "--bench"))) {
        fputs("usage: native-verifier --check | --replay | --bench\n", stderr);
        return EXIT_FAILURE;
    }
    struct batch *b = malloc(sizeof *b);
    require(b != NULL, "allocation");
    check(b);
    if (!strcmp(argv[1], "--bench"))
        bench(b);
    free(b);
    return EXIT_SUCCESS;
}
