/* Read exact expected words. Each kernel and its negative control run in a
 * separate translation unit, with the requested instruction set only. */
#include "kernels.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum { MONT, FULL, LIMB, OPS, NIMPL = 3, TIMED = 4, TRIALS = 7, REPEATS = 128 };
static const char *const names[] = {"mont", "barrett", "limb"};
static const char *const paths[] = {"scalar", "avx2", "avx512f"};

#define ROW(prefix) {prefix##_mont, prefix##_barrett, prefix##_limb}
static const kernel good[NIMPL][OPS] = {ROW(scalar), ROW(avx2), ROW(avx512)};
kernel_fn bad_scalar_mont, bad_scalar_barrett, bad_scalar_limb;
kernel_fn bad_avx2_mont, bad_avx2_barrett, bad_avx2_limb;
kernel_fn bad_avx512_mont, bad_avx512_barrett, bad_avx512_limb;
static const kernel faulty[NIMPL][OPS] = {ROW(bad_scalar), ROW(bad_avx2), ROW(bad_avx512)};

typedef struct {
    params p;
    size_t count;
    uint32_t *a, *b, *redc, *mod, *storage;
} batch;

static void require(int ok, const char *message)
{
    if (!ok) {
        fprintf(stderr, "%s\n", message);
        exit(EXIT_FAILURE);
    }
}

static uint32_t *words(size_t n)
{
    uint32_t *p = malloc(n * sizeof *p);
    require(p != NULL, "allocation failed");
    return p;
}

static uint32_t *column(FILE *f, size_t n)
{
    uint32_t *p = words(n);
    require(fread(p, sizeof *p, n, f) == n, "short oracle column");
    return p;
}

static batch read_batch(FILE *f)
{
    uint32_t h[4];
    uint64_t constants[2];
    require(fread(h, sizeof h, 1, f) == 1 &&
            fread(constants, sizeof constants, 1, f) == 1, "short header");
    require(h[0] >= 2 && h[2] < 32 && h[3] >= 35 && h[3] <= 1000000,
            "bad group parameters");
    batch g = {.p = {h[0], h[1], constants[0], constants[1], h[2]}, .count = h[3]};
    g.a = column(f, g.count);
    g.b = column(f, g.count);
    g.redc = column(f, g.count);
    g.mod = column(f, g.count);
    g.storage = words(g.count + 2);
    return g;
}

static const uint32_t *oracle(const batch *g, int op)
{
    if (op == MONT)
        return g->p.nprime ? g->redc : NULL;
    if (op == LIMB && !g->p.scaled_mu)
        return NULL;
    return g->mod;
}

/* A one-word displacement tests unaligned vector stores. Poison each
 * destination with the complement so a dropped zero also fails. */
static size_t compare(const batch *g, int impl, int op, size_t start, size_t n,
                      int mutant)
{
    const uint32_t *expected = oracle(g, op) + start;
    uint32_t *out = g->storage + 1;
    const uint32_t guard = UINT32_C(0xaf3715e2);
    g->storage[0] = out[n] = guard;
    for (size_t i = 0; i < n; ++i)
        out[i] = ~expected[i];
    kernel run = mutant ? faulty[impl][op] : good[impl][op];
    run(&g->p, g->a + start, g->b + start, out, n);
    require(g->storage[0] == guard && out[n] == guard, "output boundary overwritten");
    size_t differences = 0;
    for (size_t i = 0; i < n; ++i) {
        if ((out[i] ^ expected[i]) == 0)
            continue;
        if (!mutant) {
            fprintf(stderr, "%s %s n=%" PRIu32 " a=%" PRIu32 " b=%" PRIu32
                    " obtained=%" PRIu32 " expected=%" PRIu32 "\n", paths[impl],
                    names[op], g->p.n, g->a[start+i], g->b[start+i], out[i], expected[i]);
            exit(EXIT_FAILURE);
        }
        /* Only the precise signature of a missed correction counts as a kill. */
        require(out[i] == expected[i] + g->p.n, "unexpected mutant behaviour");
        ++differences;
    }
    return differences;
}

static void verify(const batch *groups, size_t count)
{
    size_t kills = 0;
    for (int impl = 0; impl < NIMPL; ++impl) {
        size_t checked = 0, tails = 0;
        for (int op = 0; op < OPS; ++op) {
            size_t errors = 0;
            for (size_t j = 0; j < count; ++j) {
                const batch *g = &groups[j];
                if (oracle(g, op) == NULL)
                    continue;
                compare(g, impl, op, 0, g->count, 0);
                checked += g->count;
                /* End each short input at its allocation boundary. */
                for (size_t n = 0; n <= 33; ++n) {
                    compare(g, impl, op, g->count - n, n, 0);
                    tails += n;
                }
                errors += compare(g, impl, op, 0, g->count, 1);
            }
            require(errors > 0, "surviving native mutation");
            ++kills;
            printf("%s %s omitted correction detected in %zu words\n",
                   paths[impl], names[op], errors);
        }
        printf("%s checked %zu words plus %zu tail words, 0 differing bits\n",
               paths[impl], checked, tails);
    }
    printf("Native mutations killed %zu/%d\n", kills, NIMPL * OPS);
}

static int order(const void *a, const void *b)
{
    const clock_t x = *(const clock_t *)a, y = *(const clock_t *)b;
    return (x > y) - (x < y);
}

static void benchmark(const batch *groups)
{
    size_t products = 0;
    for (int j = 0; j < TIMED; ++j) {
        products += groups[j].count;
        require(groups[j].p.nprime && groups[j].p.scaled_mu, "incomplete benchmark group");
    }
    printf("%d trials, %zu products per kernel per trial, process CPU medians\n",
           TRIALS, products * REPEATS);
    for (int op = 0; op < OPS; ++op) {
        clock_t elapsed[NIMPL][TRIALS];
        for (int trial = 0; trial < TRIALS; ++trial) {
            for (int slot = 0; slot < NIMPL; ++slot) {
                const int impl = (slot + trial) % NIMPL;
                kernel run = good[impl][op];
                const clock_t start = clock();
                for (int rep = 0; rep < REPEATS; ++rep) {
                    for (int j = 0; j < TIMED; ++j) {
                        const batch *g = &groups[j];
                        run(&g->p, g->a, g->b, g->storage + 1, g->count);
                    }
                }
                const clock_t end = clock();
                require(start != (clock_t)-1 && end > start, "process clock unavailable");
                elapsed[impl][trial] = end - start;
                for (int j = 0; j < TIMED; ++j) {
                    const batch *g = &groups[j];
                    require(!memcmp(g->storage + 1, oracle(g, op), g->count * sizeof(uint32_t)),
                            "incorrect timed output");
                }
            }
        }
        for (int impl = 0; impl < NIMPL; ++impl) {
            qsort(elapsed[impl], TRIALS, sizeof(clock_t), order);
            const uint64_t median = (uint64_t)elapsed[impl][TRIALS / 2];
            const uint64_t us = (median * 1000000 + CLOCKS_PER_SEC / 2) / CLOCKS_PER_SEC;
            const uint64_t speed = ((uint64_t)elapsed[0][TRIALS / 2] * 100 + median / 2) / median;
            printf("%-7s %-7s %6" PRIu64 " us   %" PRIu64 ".%02" PRIu64 "x\n",
                   names[op], paths[impl], us, speed / 100, speed % 100);
        }
    }
}

int main(int argc, char **argv)
{
    require(argc == 3 && (!strcmp(argv[1], "verify") || !strcmp(argv[1], "bench")),
            "usage: check verify|bench vectors.bin");
    require(__builtin_cpu_supports("avx2") && __builtin_cpu_supports("avx512f"),
            "both AVX2 and AVX-512F are required");
    FILE *f = fopen(argv[2], "rb");
    require(f != NULL, "cannot open oracle stream");
    char magic[8];
    uint32_t count;
    require(fread(magic, 1, 8, f) == 8 && !memcmp(magic, "MODCERT1", 8) &&
            fread(&count, sizeof count, 1, f) == 1 && count >= TIMED && count <= 64,
            "invalid oracle header");
    batch groups[64];
    for (uint32_t i = 0; i < count; ++i)
        groups[i] = read_batch(f);
    require(fgetc(f) == EOF && !ferror(f) && !fclose(f), "trailing data or file error");
    if (!strcmp(argv[1], "bench"))
        benchmark(groups);
    else
        verify(groups, count);
    for (uint32_t i = 0; i < count; ++i) {
        free(groups[i].a);
        free(groups[i].b);
        free(groups[i].redc);
        free(groups[i].mod);
        free(groups[i].storage);
    }
    return EXIT_SUCCESS;
}
