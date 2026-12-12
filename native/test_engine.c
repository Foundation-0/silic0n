#include "engine.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define TOP (UINT64_C(1) << 63)
enum { N = 768, SAMPLES = 7, OPS = 4 };
static uint64_t p[N], q[N], u[N], v[N], x[N], out[N + 1];
static const Clauses a = {p, q}, c = {u, v};

static uint64_t random_word(void)
{
    static uint64_t state = UINT64_C(0x4e1324f1b5a33ad7);
    state ^= state << 13;
    state ^= state >> 7;
    state ^= state << 17;
    return state;
}

static void check(bool ok, Backend b, const char *what, size_t n)
{
    if (!ok) {
        fprintf(stderr, "%s failed %s at n=%zu\n", backend_name(b), what, n);
        exit(EXIT_FAILURE);
    }
}

/* Independent per-variable oracle. Both signs of a free variable count
   separately, so a tautology can never force a unit. */
static Closure reference(Clauses db, size_t n, uint64_t yes, uint64_t no)
{
    Closure r = {yes, no, (yes & no) != 0};
    while (!r.conflict) {
        yes = r.yes;
        no = r.no;
        for (size_t i = 0; i < n; ++i) {
            unsigned left = 0;
            uint64_t last = 0;
            bool sat = false;
            for (uint64_t bit = 1; bit != 0; bit <<= 1) {
                bool pos = (db.pos[i] & bit) != 0, neg = (db.neg[i] & bit) != 0;
                if ((yes & bit) ? pos : (no & bit) ? neg : false) {
                    sat = true;
                    break;
                }
                if (((yes | no) & bit) == 0 && (pos || neg)) {
                    left += (unsigned)pos + (unsigned)neg;
                    last = bit;
                }
            }
            if (sat) continue;
            if (left == 0) r.conflict = true;
            if (left == 1) {
                if (db.pos[i] & last) r.yes |= last;
                else r.no |= last;
            }
        }
        if (r.yes & r.no) r.conflict = true;
        if (yes == r.yes && no == r.no) break;
    }
    return r;
}

static void test_batch(size_t n, uint64_t yes, uint64_t no)
{
    uint64_t eval[N], sub[N], piv[N];
    for (size_t i = 0; i < n; ++i) {
        eval[i] = piv[i] = 0;
        sub[i] = 1;
        for (uint64_t bit = 1; bit != 0; bit <<= 1) {
            if ((x[i] & bit ? p[i] : q[i]) & bit) eval[i] |= bit;
            if ((p[i] & bit) && !(u[i] & bit)) sub[i] = 0;
            if ((q[i] & bit) && !(v[i] & bit)) sub[i] = 0;
            if ((p[i] & bit) && (v[i] & bit)) piv[i] |= bit;
            if ((q[i] & bit) && (u[i] & bit)) piv[i] |= bit;
        }
    }
    Closure expected = reference(a, n, yes, no);
    for (Backend b = SCALAR; b < BACKENDS; ++b) {
        if (!available(b)) continue;
        size_t bytes = n * sizeof(uint64_t);
        out[n] = TOP | 1;
        memset(out, 0xaa, bytes);
        evaluate(b, a, n, x, out);
        check(!memcmp(out, eval, bytes) && out[n] == (TOP | 1), b, "evaluation", n);
        memset(out, 0xaa, bytes);
        subsumes(b, a, c, n, out);
        check(!memcmp(out, sub, bytes) && out[n] == (TOP | 1), b, "subsumption", n);
        memset(out, 0xaa, bytes);
        pivots(b, a, c, n, out);
        check(!memcmp(out, piv, bytes) && out[n] == (TOP | 1), b, "pivot mask", n);
        Closure got = propagate(b, a, n, yes, no);
        check(got.yes == expected.yes && got.no == expected.no &&
              got.conflict == expected.conflict, b, "closure", n);
        check(rup(b, a, n, no, yes) == expected.conflict, b, "RUP", n);
    }
}

static void fill(size_t n, bool sparse)
{
    for (size_t i = 0; i < n; ++i) {
        x[i] = random_word();
        p[i] = random_word();
        q[i] = random_word() & ~p[i];
        u[i] = random_word();
        v[i] = random_word() & ~u[i];
        if (sparse) {
            unsigned width = 1 + random_word() % 6;
            p[i] = q[i] = 0;
            for (unsigned j = 0; j < width; ++j) {
                uint64_t bit = UINT64_C(1) << (random_word() % 64);
                if (random_word() & 1) p[i] |= bit;
                else q[i] |= bit;
            }
        }
        if (i % 5 == 0) {
            u[i] = p[i];
            v[i] = q[i];
        } else if (i % 5 == 1) {
            u[i] = p[i] | (u[i] & ~q[i]);
            v[i] = q[i] | (v[i] & ~p[i]);
        }
    }
}

/* Mutate the last full vector lane. Positive controls verify the original
   data before each set of corruptions. */
static void mutations(Backend b)
{
    const size_t n = 16, i = n - 1;
    p[i] = u[i] = x[i] = TOP;
    q[i] = v[i] = 0;
    evaluate(b, a, n, x, out);
    check(out[i] == TOP, b, "true high bit", n);
    x[i] ^= TOP;
    evaluate(b, a, n, x, out);
    check(out[i] == 0, b, "flipped model", n);

    subsumes(b, a, c, n, out);
    check(out[i] == 1, b, "self subsumption", n);
    u[i] ^= TOP;
    subsumes(b, a, c, n, out);
    check(out[i] == 0, b, "deleted literal", n);

    v[i] = TOP;
    pivots(b, a, c, n, out);
    check(out[i] == TOP, b, "unique pivot", n);
    v[i] = 0;
    pivots(b, a, c, n, out);
    check(out[i] == 0, b, "missing pivot", n);
    v[i] = TOP;
    q[i] = u[i] = 1;
    pivots(b, a, c, n, out);
    check(out[i] == (TOP | 1), b, "second pivot", n);

    /* A chain whose last implication establishes variable 64. */
    for (size_t j = 0; j < n; ++j) {
        p[j] = TOP >> (i - j);
        q[j] = j ? p[j - 1] : 0;
    }
    check(rup(b, a, n, TOP, 0), b, "chain", n);
    check(!rup(b, a, n, 0, TOP), b, "reversed candidate", n);
    p[0] = q[0] = 1;
    check(!rup(b, a, n, TOP, 0), b, "seed replaced by tautology", n);
}

/* Eight seed units and seven layers of eight implications. The remaining
   positive clauses have three literals. Negating x64 propagates backwards
   until the two fronts conflict. */
static void chain_database(void)
{
    for (size_t i = 0; i < 64; ++i) {
        p[i] = UINT64_C(1) << i;
        q[i] = p[i] >> 8;
    }
    for (size_t i = 64; i < N; ++i) {
        p[i] = 0;
        q[i] = 0;
        uint64_t bits;
        do {
            p[i] |= UINT64_C(1) << (random_word() % 64);
            bits = p[i] & (p[i] - 1);
        } while ((bits & (bits - 1)) == 0);
    }
}

static void tests(void)
{
    Backend selected = SCALAR;
    for (Backend b = SCALAR; b < BACKENDS; ++b) {
        if (!available(b)) continue;
        selected = b;
        mutations(b);
        printf("%s 6 mutations detected\n", backend_name(b));
    }
    check(fastest() == selected, selected, "dispatch", 0);

    /* Test every vector remainder, both dense and sparse, with empty
       clauses, tautologies and inconsistent assumptions among the cases. */
    size_t batches = 0, rows = 0;
    for (size_t n = 0; n <= 129; ++n) {
        for (unsigned k = 0; k < 8; ++k) {
            fill(n, k != 0);
            if (n && k == 2) p[n - 1] = q[n - 1] = 0;
            if (n && k == 3) p[n - 1] = q[n - 1] = TOP;
            uint64_t yes = k > 3 ? random_word() & random_word() : 0;
            uint64_t no = k > 3 ? random_word() & ~yes : 0;
            if (k == 7) { yes |= TOP; no |= TOP; }
            test_batch(n, yes, no);
            ++batches;
            rows += n;
        }
    }
    chain_database();
    test_batch(N, 0, 0);
    test_batch(N, 0, TOP);
    printf("dispatch=%s batches=%zu rows=%zu differing_bits=0\n",
           backend_name(selected), batches + 2, rows + 2 * N);
}

static volatile uint64_t consumed;

static double measure(Backend b, unsigned op)
{
    const unsigned repeats = op == 3 ? 4096 : 16384;
    uint64_t total = 0;
    clock_t start = clock();
    for (unsigned r = 0; r < repeats; ++r) {
        switch (op) {
        case 0: evaluate(b, a, N, x, out); break;
        case 1: subsumes(b, a, c, N, out); break;
        case 2: pivots(b, a, c, N, out); break;
        case 3: total += rup(b, a, N, TOP, 0); continue;
        }
        total += out[r % N];
    }
    clock_t end = clock();
    check(start != (clock_t)-1 && end != (clock_t)-1 && end > start, b, "clock", N);
    if (op == 3) check(total == repeats, b, "benchmark conflict", N);
    consumed ^= total;
    return (double)(end - start) * 1e9 / CLOCKS_PER_SEC / repeats;
}

static int compare(const void *left, const void *right)
{
    double l = *(const double *)left, r = *(const double *)right;
    return (l > r) - (l < r);
}

static void benchmark(void)
{
    const char *names[] = {"eval", "subsumes", "pivots", "rup"};
    printf("median of %d CPU samples in ns per batch of %d\n", SAMPLES, N);
    fill(N, false);
    for (unsigned op = 0; op < OPS; ++op) {
        double ns[BACKENDS][SAMPLES];
        if (op == 3) chain_database();
        for (Backend b = SCALAR; b < BACKENDS; ++b)
            if (available(b)) (void)measure(b, op);
        for (unsigned k = 0; k < SAMPLES; ++k) {
            for (unsigned i = 0; i < BACKENDS; ++i) {
                Backend b = (Backend)((i + k) % BACKENDS);
                if (available(b)) ns[b][k] = measure(b, op);
            }
        }
        printf("%-8s", names[op]);
        for (Backend b = SCALAR; b < BACKENDS; ++b) {
            if (!available(b)) continue;
            qsort(ns[b], SAMPLES, sizeof(double), compare);
            double t = ns[b][SAMPLES / 2];
            printf(" %s %.2f ns (%.2fx)", backend_name(b), t, ns[SCALAR][SAMPLES / 2] / t);
        }
        puts("");
    }
}

int main(int argc, char **argv)
{
    if (argc == 1) tests();
    else if (argc == 2 && !strcmp(argv[1], "--bench")) benchmark();
    else {
        fputs("usage: test_engine [--bench]\n", stderr);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
