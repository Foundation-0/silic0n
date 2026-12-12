/* Replay the M31 rows of the canonical sharing JSONL without a Python bridge. */
#include "check.h"
#include "field.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { MAX_N = 12, BATCH = 16 };
_Static_assert(BATCH >= 5 + MAX_N - 1, "moment lanes");

struct row {
    uint64_t p, t, overflow, tampered;
    uint64_t duplicate[MAX_N], f[MAX_N], g[MAX_N], products[MAX_N], sums[MAX_N];
    uint64_t xs[MAX_N], ys[MAX_N], zs[MAX_N];
    size_t n;
};

static void require(int condition, const char *message)
{
    if (!condition) {
        fprintf(stderr, "sharing replay failed: %s\n", message);
        exit(EXIT_FAILURE);
    }
}

/* The stream has a fixed key order, unsigned decimal integers and no padding.
   Reject missing separators, extra elements, leading zeros and overflow. */
static void literal(const char *text)
{
    for (; *text; ++text)
        require(getchar() == *text, "syntax");
}

static uint64_t integer(void)
{
    int c = getchar();
    uint64_t value = 0;
    require(c >= '0' && c <= '9', "expected integer");
    do {
        unsigned digit = (unsigned)(c - '0');
        require(value <= (UINT64_MAX - digit) / 10, "integer overflow");
        value = 10 * value + digit;
        c = getchar();
    } while (value && c >= '0' && c <= '9');
    require(ungetc(c, stdin) != EOF, "truncated integer");
    return value;
}

static size_t vector(uint64_t *values)
{
    literal("[");
    size_t count = 0;
    for (;;) {
        require(count < MAX_N, "oversized vector");
        values[count++] = integer();
        int c = getchar();
        if (c == ']')
            return count;
        require(c == ',', "separator");
    }
}

static void read_row(struct row *r)
{
    literal("{\"duplicate\":");
    r->n = vector(r->duplicate);
    literal(",\"f\":");
    size_t t = vector(r->f);
    literal(",\"g\":");
    require(vector(r->g) == t, "g length");
    literal(",\"overflow\":");
    r->overflow = integer();
    literal(",\"p\":");
    r->p = integer();
    literal(",\"products\":");
    require(vector(r->products) == r->n, "products length");
    literal(",\"sums\":");
    require(vector(r->sums) == r->n, "sums length");
    literal(",\"t\":");
    r->t = integer();
    require(r->t == t && t >= 2 && 2 * t - 1 <= r->n, "dimensions");
    literal(",\"tampered\":");
    r->tampered = integer();
    literal(",\"xs\":");
    require(vector(r->xs) == r->n, "xs length");
    literal(",\"ys\":");
    require(vector(r->ys) == r->n, "ys length");
    literal(",\"zs\":");
    require(vector(r->zs) == r->n, "zs length");
    literal("}\n");
}

static void validate(const struct row *r)
{
    for (size_t i = 0; i < r->n; ++i) {
        require(r->xs[i] && r->xs[i] < r->p, "node range");
        for (size_t j = 0; j < i; ++j)
            require(r->xs[i] != r->xs[j], "repeated node");
        require(r->duplicate[i] == r->xs[i == 1 ? 0 : i], "duplicate witness");
        require(r->ys[i] < r->p && r->zs[i] < r->p && r->sums[i] < r->p &&
                r->products[i] < r->p, "share range");
    }
    for (size_t i = 0; i < r->t; ++i)
        require(r->f[i] < r->p && r->g[i] < r->p, "coefficient range");
    require(r->f[r->t - 1] && r->g[r->t - 1], "degree");
    require(r->overflow < r->p && r->tampered < r->p, "witness range");
    if (r->p != M31)
        return;
    uint64_t w[MAX_N];
    require(!weights_at_zero(r->duplicate, r->t, w), "accepted duplicate");
}

static void check_values(const struct engine *v, const struct row *r)
{
    uint64_t a[MAX_N], b[MAX_N];
    v->horner(r->n, r->t, r->f, r->xs, a);
    v->horner(r->n, r->t, r->g, r->xs, b);
    for (size_t i = 0; i < r->n; ++i)
        require(a[i] == r->ys[i] && b[i] == r->zs[i], "evaluation");
    v->vandermonde(r->n, r->t, r->f, r->xs, r->ys, a);
    v->vandermonde(r->n, r->t, r->g, r->xs, r->zs, b);
    for (size_t i = 0; i < r->n; ++i)
        require(!a[i] && !b[i], "evaluation residual");
    v->bgw(r->n, r->ys, r->zs, r->sums, r->products, a, b);
    for (size_t i = 0; i < r->n; ++i)
        require(!a[i] && !b[i], "gate residual");
}

static size_t subsets(const struct engine *v, const struct row *r)
{
    size_t count = 0;
    uint64_t product = r->f[0] * r->g[0] % M31;
    for (unsigned mask = 1; mask < (1u << r->n); ++mask) {
        size_t d = 0, pos[MAX_N];
        for (size_t i = 0; i < r->n; ++i)
            if (mask & (1u << i))
                pos[d++] = i;
        if (d != r->t && d != 2 * r->t - 1)
            continue;

        /* For every subset also interpolate 1,X,...,X^(d-1) at zero. */
        uint64_t x[MAX_N], w[MAX_N], batch[MAX_N * BATCH] = {0}, out[BATCH];
        for (size_t j = 0; j < d; ++j) {
            size_t i = pos[j];
            uint64_t *lane = batch + j * BATCH;
            x[j] = r->xs[i];
            lane[0] = r->ys[i];
            lane[1] = r->zs[i];
            lane[2] = r->sums[i];
            lane[3] = r->products[i];
            lane[4] = (r->ys[i] + (j == 0)) % M31;
            lane[5] = 1;
            for (size_t k = 1; k < d; ++k)
                lane[5 + k] = lane[4 + k] * x[j] % M31;
        }
        require(weights_at_zero(x, d, w), "singular basis");
        v->lagrange(BATCH, d, w, batch, out);
        require(out[0] == r->f[0] && out[1] == r->g[0], "input reconstruction");
        require(out[2] == (out[0] + out[1]) % M31, "sum reconstruction");
        require(out[4] == (out[0] + w[0]) % M31 && out[4] != out[0], "tamper residual");
        require(out[5] == 1, "unity");
        for (size_t k = 6; k < BATCH; ++k)
            require(out[k] == 0, "moment or padding");
        if (d == 2 * r->t - 1)
            require(out[3] == product, "product reconstruction");
        if (mask == (1u << r->t) - 1) {
            require(out[3] == r->overflow && out[3] != product, "overflow witness");
            require(out[4] == r->tampered, "tamper witness");
        }
        ++count;
    }
    return count;
}

int replay(void)
{
    static const uint64_t m61 = UINT64_C(2305843009213693951);
    static const size_t sizes[] = {5, 5, 5, 5, 5, 8, 9, 11, 12, 3, 7, 8, 9, 11};
    struct row small[4];
    size_t totals[3] = {0};
    for (size_t line = 0; line < sizeof sizes / sizeof *sizes; ++line) {
        struct row r = {0};
        read_row(&r);
        uint64_t p = line < 2 ? 17 : line < 4 ? 257 : line < 9 ? M31 : m61;
        size_t t = 2 + (line < 4 ? line % 2 : (line - 4) % 5);
        require(r.p == p && r.t == t && r.n == sizes[line], "unexpected case");
        validate(&r);
        if (line < 4)
            small[line] = r;
        if (p != M31)
            continue;
        for (size_t i = 0; i < 3; ++i) {
            const struct engine *v = engine_at(i);
            if (v) {
                check_values(v, &r);
                totals[i] += subsets(v, &r);
            }
        }
    }
    require(getchar() == EOF && !ferror(stdin), "extra data or read error");
    for (size_t i = 0; i < 3; ++i) {
        const struct engine *v = engine_at(i);
        if (v) {
            require(totals[i] == 1747, "incomplete subset coverage");
            printf("M31 replay %s rows=5 subsets=%zu residual=0\n", v->name, totals[i]);
        }
    }
    uint64_t assignments = 0;
    for (size_t i = 0; i < 4; ++i) {
        const struct row *r = &small[i];
        uint64_t checked = exhaustive(r->p, r->t, r->n, r->xs);
        require(checked != 0, "small-field secrecy");
        assignments += checked;
    }
    require(assignments == UINT64_C(170126750), "incomplete assignment coverage");
    printf("Small-field assignments=%llu\n", (unsigned long long)assignments);
    return EXIT_SUCCESS;
}
