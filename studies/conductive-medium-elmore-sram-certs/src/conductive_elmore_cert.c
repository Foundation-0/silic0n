/* Strict canonical input. Every physical quantity uses checked signed arithmetic. */
#include <float.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

__extension__ typedef __int128 I;

static void fail(const char *why) {
    fprintf(stderr, "%s\n", why);
    exit(EXIT_FAILURE);
}

static I add(I a, I b) {
    I c;
    if (__builtin_add_overflow(a, b, &c)) fail("addition overflow");
    return c;
}

static I sub(I a, I b) {
    I c;
    if (__builtin_sub_overflow(a, b, &c)) fail("subtraction overflow");
    return c;
}

static I mul(I a, I b) {
    I c;
    if (__builtin_mul_overflow(a, b, &c)) fail("product overflow");
    return c;
}

static I sq(I x) { return mul(x, x); }

/* All divisors here are strictly positive, including during Euclid's loop. */
static bool fraction(const I *r, I x, I y) {
    if (y <= 0) return false;
    I a = x < 0 ? sub(0, x) : x, b = y;
    while (b) {
        I rem = a % b;
        a = b;
        b = rem;
    }
    return r[0] == x / a && r[1] == y / a;
}

typedef struct { int i, j; I g; } Edge;

static bool power(const I *r, const Edge *edges, int count,
                  const I v[4], const I h[4], unsigned interior, I net[4]) {
    I p = 0, q = 0, cross = 0, shifted = 0;
    for (int k = 0; k < count; ++k) {
        int i = edges[k].i, j = edges[k].j;
        I g = edges[k].g, x = sub(v[i], v[j]), y = sub(h[i], h[j]);
        if (g <= 0) return false;
        I f = mul(g, x);
        net[i] = add(net[i], f);
        net[j] = sub(net[j], f);
        p = add(p, mul(f, x));
        q = add(q, mul(g, sq(y)));
        cross = add(cross, mul(2, mul(f, y)));
        I z = sub(add(v[i], h[i]), add(v[j], h[j]));
        shifted = add(shifted, mul(g, sq(z)));
    }
    for (int k = 0; k < 4; ++k)
        if ((interior & (1u << k)) ? net[k] != 0 : h[k] != 0) return false;
    return p >= 0 && q > 0 && cross == 0 && shifted == add(p, q)
        && r[0] == p && r[1] == q && r[2] == cross && r[3] == shifted;
}

static bool series(const I *r, I i) {
    I a = r[0], b = r[1];
    if (a != i || b != add(i, 2) || r[2] != i) return false;
    I s = add(a, b), v[] = {s, a, 0, 0}, h[] = {0, r[2], 0, 0}, net[4] = {0};
    Edge e[] = {{0, 1, a}, {1, 2, b}};
    return r[3] == s && r[4] == a && fraction(r+5, mul(a, b), s)
        && power(r+7, e, 2, v, h, 2, net)
        && net[0] == mul(a, b) && r[7] == mul(s, net[0]);
}

static bool star(const I *r, I i) {
    I a = r[0], b = r[1], c = r[2];
    if (a != i || b != add(i, 1) || c != add(i, 3) || r[3] != sub(0, i)) return false;
    I s = add(add(a, b), c), v[] = {s, 0, sub(0, s), sub(a, c)};
    I h[] = {0, 0, 0, r[3]}, net[4] = {0};
    Edge e[] = {{0, 3, a}, {1, 3, b}, {2, 3, c}};
    if (r[4] != s || r[5] != v[3] || !power(r+12, e, 3, v, h, 8, net)) return false;
    I delta[3] = {0}, p = 0;
    for (int j = 0; j < 3; ++j) {
        int k = (j + 1) % 3;
        I g = mul(r[j], r[k]), x = sub(v[j], v[k]), f = mul(g, x);
        if (!fraction(r+6+2*j, g, s)) return false;
        delta[j] = add(delta[j], f);
        delta[k] = sub(delta[k], f);
        p = add(p, mul(f, x));
    }
    for (int j = 0; j < 3; ++j)
        if (delta[j] != mul(s, net[j])) return false;
    return p == mul(s, r[12]);
}

static bool bridge(const I *r, I i) {
    I a = r[0], b = r[1], c = r[2], d = r[3], t = r[4];
    if (a != i || b != add(i, 1) || c != mul(2, i) || d != add(mul(2, b), i%2)
        || t != 3 || r[5] != i || r[6] != -1) return false;
    I l = add(a, b), u = add(c, d), s = add(mul(l, u), mul(t, add(l, u)));
    I common = mul(t, add(a, c)), x = add(mul(a, u), common), y = add(mul(c, l), common);
    I v[] = {s, x, y, 0}, h[] = {0, r[5], r[6], 0}, net[4] = {0};
    Edge e[] = {{0, 1, a}, {1, 3, b}, {0, 2, c}, {2, 3, d}, {1, 2, t}};
    if (r[7] != s || r[8] != x || r[9] != y || !power(r+14, e, 5, v, h, 6, net))
        return false;
    I drain = add(mul(b, x), mul(d, y)), shunt = mul(t, sub(x, y));
    return net[0] == drain && r[14] == mul(s, drain)
        && (shunt == 0) == (mul(a, d) == mul(b, c))
        && fraction(r+10, drain, s) && fraction(r+12, shunt, s);
}

static bool ladder(const I *r, I i) {
    I n = r[0], resistance = r[1], capacitance = r[2];
    if (n != i || resistance != 3 || capacitance != 2) return false;
    I load = 0, tau = 0;
    for (I j = 0; j < n; j = add(j, 1)) {
        load = add(load, capacitance);
        tau = add(tau, mul(load, resistance));
    }
    return r[3] == tau && mul(2, tau) == mul(mul(resistance, capacitance), mul(n, add(n, 1)));
}

static I threshold(I alpha, I bound) {
    I n = 1;
    while (mul(alpha, sq(n)) <= bound) n = add(n, 1);
    return n;
}

static bool repeater(const I *r, I i) {
    I n = r[0], alpha = r[1], b = r[2];
    if (n != i || alpha != 3 || b != 12) return false;
    I a = mul(alpha, sq(n)), m = 1;
    /* D(m+1) - D(m) has the sign of m(m+1)B - A. Break ties downward. */
    while (mul(mul(m, add(m, 1)), b) < a) m = add(m, 1);
    I cost = mul(sq(m), b), total = add(a, cost);
    I gap = sub(sq(total), mul(4, mul(a, cost)));
    I bare = threshold(alpha, mul(4, b)), driven = threshold(alpha, mul(2, b));
    I twice = add(a, mul(4, b));
    return r[3] == a && r[4] == m && fraction(r+5, total, m)
        && gap == sq(sub(a, cost)) && (gap == 0) == (a == cost) && r[7] == gap
        && r[8] == bare && r[9] == driven && (n >= bare) == (twice < mul(2, a))
        && (n >= driven) == (twice < mul(2, add(a, b)));
}

static bool energy(const I *r, I i) {
    I m = r[0], cb = r[1], cl = r[2], ca = r[3], k = r[4];
    if (m != add(64, mul(16, sub(i, 1)/2)) || cb != (i%2 ? 225 : 300)
        || cl != 25 || ca != 200 || k != 8) return false;
    I vn = mul(m, cb), cim = add(mul(m, cl), ca);
    I wire = sub(cb, mul(add(k, 1), cl)), amortized = sub(mul(m, cl), mul(k, ca));
    I gap = sub(vn, mul(k, cim));
    return wire >= 0 && amortized >= 0 && gap == add(mul(m, wire), amortized)
        && r[5] == vn && r[6] == cim && fraction(r+7, vn, cim) && r[9] == (gap > 0);
}

/* The only floating-point computation. Store each product before subtracting. */
static bool negative_control(I a, I b, I c, I d) {
    _Static_assert(FLT_RADIX == 2 && DBL_MANT_DIG == 53 && DBL_MAX_EXP == 1024
                   && sizeof(double) == 8, "binary64 required");
    volatile double ga = (double)a, gb = (double)b, gc = (double)c, gd = (double)d;
    volatile double ad = ga * gd, bc = gb * gc;
    volatile double gap = ad - bc;
    return gap == 0.0;
}

static bool cancellation(const I *r, I i) {
    I n = mul(i, (I)1 << 27), a = r[0], b = r[1], c = r[2], d = r[3], t = r[4];
    if (a != n || b != sub(n, 1) || c != add(n, 1) || d != n || t != 1) return false;
    I gap = sub(mul(a, d), mul(b, c));
    I p = add(add(a, b), t), q = add(add(c, d), t);
    I det = sub(mul(p, q), sq(t));
    I x = add(mul(a, q), mul(c, t)), y = add(mul(c, p), mul(a, t));
    return gap == 1 && r[5] == gap && sub(x, y) == gap
        && fraction(r+6, mul(t, gap), det) && negative_control(a, b, c, d);
}

enum { WIDTH = 18, MAX_ROWS = 64 };
typedef struct {
    const char *name;
    int count, width;
    bool (*check)(const I *, I);
} Table;

static const Table tables[] = {
    {"series", 12, 11, series}, {"star", 12, 16, star}, {"bridge", 12, 18, bridge},
    {"ladder", 64, 4, ladder}, {"repeater", 64, 10, repeater},
    {"energy", 12, 10, energy}, {"cancellation", 1, 8, cancellation}
};
enum { NT = sizeof tables / sizeof tables[0] };
static I rows[NT][MAX_ROWS][WIDTH];

static void expect(const char *s) {
    for (; *s; ++s)
        if (getchar() != *s) fail("noncanonical JSON");
}

static I integer(void) {
    int ch = getchar();
    bool negative = ch == '-';
    if (negative) ch = getchar();
    if (ch == '0' && !negative) return 0;
    if (ch < '1' || ch > '9') fail("invalid integer");
    I x = 0;
    do {
        x = add(mul(10, x), ch - '0');
        ch = getchar();
    } while (ch >= '0' && ch <= '9');
    if (ungetc(ch, stdin) == EOF) fail("truncated integer");
    return negative ? sub(0, x) : x;
}

static void parse(void) {
    expect("{");
    for (int t = 0; t < NT; ++t) {
        const Table *tab = &tables[t];
        expect(t ? ",\"" : "\"");
        expect(tab->name);
        expect("\":[");
        for (int i = 0; i < tab->count; ++i) {
            expect(i ? ",[" : "[");
            for (int j = 0; j < tab->width; ++j) {
                if (j) expect(",");
                rows[t][i][j] = integer();
            }
            expect("]");
        }
        expect("]");
    }
    expect("}\n");
    if (getchar() != EOF || ferror(stdin)) fail("trailing data or read error");
}

int main(int argc, char **argv) {
    bool bench = argc == 2 && strcmp(argv[1], "--bench") == 0;
    if (!bench && argc != 1) fail("usage: conductive [--bench] < certificate.json");
    parse();
    int rejected = 0, accepted = 0, classes = 0, balanced = 0, tight = 0, strict = 0;
    int verified[NT] = {0}, total = 0;
    for (int t = 0; t < NT; ++t) {
        const Table *tab = &tables[t];
        for (int i = 0; i < tab->count; ++i) {
            I *r = rows[t][i];
            if (!tab->check(r, i+1)) fail(tab->name);
            ++verified[t];
            ++total;
            if (tab->check == bridge && r[12] == 0) ++balanced;
            if (tab->check == repeater && r[7] == 0) ++tight;
            if (tab->check == energy && r[9]) ++strict;
            for (int j = 0; j < tab->width; ++j) {
                I old = r[j];
                r[j] = add(old, 1);
                if (tab->check(r, i+1)) ++accepted;
                else ++rejected;
                r[j] = old;
                if (!i) ++classes;
            }
        }
    }
    if (accepted || rejected < 80 || classes < 8) fail("mutation test failed");
    for (int t = 0; t < NT; ++t)
        printf("%s%s=%d", t ? " " : "", tables[t].name, verified[t]);
    printf("\nbalanced=%d tight=%d strict=%d\n", balanced, tight, strict);
    printf("mutants=%d classes=%d accepted=%d\n", rejected, classes, accepted);
    if (bench) {
        const int rounds = 20000;
        clock_t start = clock();
        for (int k = 0; k < rounds; ++k)
            for (int t = 0; t < NT; ++t)
                for (int i = 0; i < tables[t].count; ++i)
                    if (!tables[t].check(rows[t][i], i+1)) fail("benchmark");
        clock_t elapsed = clock() - start;
        if (elapsed <= 0) fail("clock");
        fprintf(stderr, "%lld row checks/s\n",
                (long long)total * rounds * CLOCKS_PER_SEC / elapsed);
    }
    return EXIT_SUCCESS;
}
