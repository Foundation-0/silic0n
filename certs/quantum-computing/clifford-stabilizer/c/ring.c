/* Independent C verifier. Use (a+i*c)+w*(b+i*d) with w^2=i.
   An unrepresentable result propagates as an invalid denominator exponent. */
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

typedef __int128 Int;
typedef struct { Int a, b, c, d; unsigned k; } Elem;
typedef struct { Int r, i; } Gaussian;
typedef struct { Elem v[8][8]; } Matrix;

enum { MAX_EXP = 126, MAX_GATES = 200 };
static const Elem invalid = {0, 0, 0, 0, MAX_EXP + 1};
static const Elem zero = {0, 0, 0, 0, 0};
static const Elem one = {1, 0, 0, 0, 0};
static const Elem imag = {0, 0, 1, 0, 0};
static const Elem root = {0, 1, 0, 0, 0};
static const Elem half_root_two = {0, 1, 0, -1, 1};

static Elem number(Int n) {
    return (Elem){n, 0, 0, 0, 0};
}

static bool same(Elem x, Elem y) {
    return x.k <= MAX_EXP && x.k == y.k && x.a == y.a && x.b == y.b
           && x.c == y.c && x.d == y.d;
}

static Elem reduced(Elem x) {
    while (x.k && x.a % 2 == 0 && x.b % 2 == 0 && x.c % 2 == 0 && x.d % 2 == 0) {
        --x.k;
        x.a /= 2;
        x.b /= 2;
        x.c /= 2;
        x.d /= 2;
    }
    return x;
}

static Elem negative(Elem x) {
    if (__builtin_sub_overflow(0, x.a, &x.a) || __builtin_sub_overflow(0, x.b, &x.b)
        || __builtin_sub_overflow(0, x.c, &x.c) || __builtin_sub_overflow(0, x.d, &x.d))
        return invalid;
    return x;
}

static Elem conjugate(Elem x) {
    Elem r = x;
    if (__builtin_sub_overflow(0, x.d, &r.b) || __builtin_sub_overflow(0, x.c, &r.c)
        || __builtin_sub_overflow(0, x.b, &r.d))
        return invalid;
    return r;
}

static bool align_add(Int a, Int multiplier, Int b, Int *out) {
    Int product;
    return !__builtin_mul_overflow(a, multiplier, &product)
           && !__builtin_add_overflow(product, b, out);
}

static Elem add(Elem x, Elem y) {
    if (x.k > MAX_EXP || y.k > MAX_EXP) return invalid;
    if (x.k > y.k) return add(y, x);
    Int multiplier = (Int)1 << (y.k - x.k);
    Elem z = {.k = y.k};
    if (!align_add(x.a, multiplier, y.a, &z.a) || !align_add(x.b, multiplier, y.b, &z.b)
        || !align_add(x.c, multiplier, y.c, &z.c) || !align_add(x.d, multiplier, y.d, &z.d))
        return invalid;
    return reduced(z);
}

static bool gaussian(Int a, Int b, Int c, Int d, Gaussian *out) {
    Int ac, bd, ad, bc;
    return !__builtin_mul_overflow(a, c, &ac) && !__builtin_mul_overflow(b, d, &bd)
           && !__builtin_mul_overflow(a, d, &ad) && !__builtin_mul_overflow(b, c, &bc)
           && !__builtin_sub_overflow(ac, bd, &out->r) && !__builtin_add_overflow(ad, bc, &out->i);
}

static Elem mul(Elem x, Elem y) {
    if (x.k > MAX_EXP || y.k > MAX_EXP - x.k) return invalid;
    Gaussian uu, vv, uv, vu;
    Elem z = {.k = x.k + y.k};
    /* (u+w*v)(p+w*q) = (u*p+i*v*q)+w*(u*q+v*p). */
    if (!gaussian(x.a, x.c, y.a, y.c, &uu) || !gaussian(x.b, x.d, y.b, y.d, &vv)
        || !gaussian(x.a, x.c, y.b, y.d, &uv) || !gaussian(x.b, x.d, y.a, y.c, &vu)
        || __builtin_sub_overflow(uu.r, vv.i, &z.a) || __builtin_add_overflow(uu.i, vv.r, &z.c)
        || __builtin_add_overflow(uv.r, vu.r, &z.b) || __builtin_add_overflow(uv.i, vu.i, &z.d))
        return invalid;
    return reduced(z);
}

static Elem norm(Elem x) {
    return mul(x, conjugate(x));
}

static bool positive(Elem x) {
    Int neg_b, aa, bb, twice;
    if (x.k > MAX_EXP || x.c != 0 || __builtin_sub_overflow(0, x.b, &neg_b) || x.d != neg_b)
        return false;
    if (x.a >= 0 && x.b >= 0) return x.a != 0 || x.b != 0;
    if (x.a <= 0 && x.b <= 0) return false;
    if (__builtin_mul_overflow(x.a, x.a, &aa) || __builtin_mul_overflow(x.b, x.b, &bb)
        || __builtin_mul_overflow(2, bb, &twice))
        return false;
    return x.a > 0 ? aa > twice : twice > aa;
}

typedef enum {
    H, S, T, CNOT, H2, S4, HS3, CCZ, TOFFOLI, MAGIC, BORN, RS5, RS13, DRIFT, LIMIT
} Id;
typedef struct { const char *id; unsigned n; const char *word; } Spec;
typedef struct { char op; unsigned a, b; } Gate;

#define PHASE_WORD "T0,T1,T2,C01,D1,C01,C02,D2,C02,C12,D2,C12,C02,C12,T2,C12,C02"
static const Spec specs[LIMIT] = {
    [H] = {"RING_H", 1, "H"}, [S] = {"RING_S", 1, "S"}, [T] = {"RING_T", 1, "T"},
    [CNOT] = {"RING_CNOT", 2, "C01"}, [H2] = {"RING_H2", 1, "HH"},
    [S4] = {"RING_S4", 1, "SSSS"}, [HS3] = {"RING_HS3", 1, "SHSHSH"},
    [CCZ] = {"RING_CCZ", 3, PHASE_WORD},
    [TOFFOLI] = {"RING_TOFFOLI", 3, "H2," PHASE_WORD ",H2"},
    [MAGIC] = {"RING_MAGIC", 1, "HT"}, [BORN] = {"RING_BORN", 1, "HTH"},
    [RS5] = {"RING_RS5", 1, "HTHTHTHSTHSTHTHSTHSTHSTHTHSTHSTHSTHTHTHT"},
    [RS13] = {"RING_RS13", 1, "HTHTHTHSTHSTHSTHSTHSTHSTHSTHSTHSTHTHTHTHTSSS"},
    [DRIFT] = {"RING_DRIFT", 1, NULL},
};

static bool wire(const char **p, unsigned n, unsigned *out) {
    if (**p < '0' || **p >= (int)n + '0') return false;
    *out = (unsigned)(*(*p)++ - '0');
    return true;
}

static bool parse_word(const char *p, unsigned n, Gate *g, unsigned *len, unsigned *cost) {
    *len = *cost = 0;
    while (*len < MAX_GATES) {
        Gate *item = &g[(*len)++];
        item->op = *p++;
        if (!item->op || !strchr("CHSTD", item->op) || !wire(&p, n, &item->a)) return false;
        if (item->op == 'C' && (!wire(&p, n, &item->b) || item->a == item->b)) return false;
        if (item->op == 'T' || item->op == 'D') ++*cost;
        if (!*p) return true;
        if (*p++ != ',') return false;
    }
    return false;
}

/* Signed coefficients use the symmetric range [-INT64_MAX,INT64_MAX]. */
static bool parse_int(const char **p, Int *out) {
    bool minus = **p == '-';
    if (minus) ++*p;
    if (**p < '0' || **p > '9') return false;
    if (**p == '0' && (minus || ((*p)[1] >= '0' && (*p)[1] <= '9'))) return false;
    Int x = 0;
    do {
        int digit = *(*p)++ - '0';
        if (x > (INT64_MAX - digit) / 10) return false;
        x = 10 * x + digit;
    } while (**p >= '0' && **p <= '9');
    *out = minus ? -x : x;
    return true;
}

static bool parse_matrix(const char *p, Matrix *m, unsigned d, bool real) {
    for (unsigned r = 0; r < d; ++r) {
        for (unsigned j = 0; j < d; ++j) {
            Int values[5] = {0};
            unsigned width = real ? 3 : 5;
            if ((r || j) && *p++ != ';') return false;
            for (unsigned h = 0; h < width; ++h) {
                if (h && *p++ != ',') return false;
                if (!parse_int(&p, &values[h])) return false;
            }
            Int k = values[width - 1];
            if (k < 0 || k > 63) return false;
            Elem z = {values[0], values[1], real ? 0 : values[2],
                      real ? -values[1] : values[3], (unsigned)k};
            if (!same(z, reduced(z))) return false;
            m->v[r][j] = z;
        }
    }
    return !*p;
}

/* Apply elementary row operations to the whole unitary. */
static void act(Matrix *m, unsigned d, Gate gate) {
    unsigned mask = 1u << gate.a;
    for (unsigned r = 0; r < d; ++r) {
        if (!(r & mask)) continue;
        if (gate.op == 'C' && (r & (1u << gate.b))) continue;
        for (unsigned j = 0; j < d; ++j) {
            Elem *v = &m->v[r][j];
            if (gate.op == 'H') {
                Elem *u = &m->v[r ^ mask][j], old = *u;
                *u = mul(half_root_two, add(old, *v));
                *v = mul(half_root_two, add(old, negative(*v)));
            } else if (gate.op == 'C') {
                Elem *u = &m->v[r ^ (1u << gate.b)][j], tmp = *v;
                *v = *u;
                *u = tmp;
            } else {
                Elem phase = gate.op == 'S' ? imag : gate.op == 'T' ? root : conjugate(root);
                *v = mul(*v, phase);
            }
        }
    }
}

static bool gram_and_born(const Matrix *m, const Matrix *born, unsigned d) {
    for (unsigned j = 0; j < d; ++j) {
        for (unsigned k = 0; k < d; ++k) {
            Elem dot = zero;
            for (unsigned r = 0; r < d; ++r)
                dot = add(dot, mul(conjugate(m->v[r][j]), m->v[r][k]));
            if (!same(dot, j == k ? one : zero)) return false;
        }
        Elem sum = zero;
        for (unsigned r = 0; r < d; ++r) {
            if (!same(norm(m->v[r][j]), born->v[r][j])) return false;
            sum = add(sum, born->v[r][j]);
        }
        if (!same(sum, one)) return false;
    }
    return true;
}

/* Integer Hadamard transform of eight phases. Entries below are at most
   MAX_GATES in magnitude at input, so all intermediates fit int. */
static void transform(int f[8]) {
    for (unsigned step = 1; step < 8; step *= 2) {
        for (unsigned j = 0; j < 8; ++j) {
            if (j & step) continue;
            int a = f[j], b = f[j + step];
            f[j] = a + b;
            f[j + step] = a - b;
        }
    }
}

static bool phase_witness(const Gate *g, unsigned len) {
    int f[8] = {0};
    for (unsigned input = 0; input < 8; ++input) {
        unsigned y = input;
        for (unsigned j = 0; j < len; ++j) {
            unsigned bit = (y >> g[j].a) & 1u;
            if (g[j].op == 'C') y ^= bit << g[j].b;
            else if (g[j].op == 'T') f[input] += (int)bit;
            else if (g[j].op == 'D') f[input] -= (int)bit;
            else return false;
        }
        if (y != input || (f[input] - (input == 7 ? 4 : 0)) % 8 != 0) return false;
    }
    transform(f);
    for (unsigned s = 1; s < 8; ++s) {
        int parity[8];
        for (unsigned x = 0; x < 8; ++x) {
            unsigned m = s & x;
            parity[x] = (int)((m ^ (m >> 1) ^ (m >> 2)) & 1u);
        }
        transform(parity);
        for (unsigned r = 1; r < 8; ++r)
            if (parity[r] != (r == s ? -4 : 0)) return false;
        if (f[s] % 4 || (f[s] / 4) % 2 == 0) return false;
    }
    return true;
}

static bool magic_state(Elem a, Elem b) {
    if (!same(a, half_root_two) || !same(b, (Elem){1, 0, 1, 0, 1})) return false;
    Elem images[][2] = {{b, a}, {negative(mul(imag, b)), mul(imag, a)}, {a, negative(b)}};
    for (unsigned i = 0; i < 3; ++i) {
        Elem x = images[i][0], y = images[i][1];
        if (x.k > MAX_EXP || y.k > MAX_EXP) return false;
        if ((same(x, a) && same(y, b)) || (same(x, negative(a)) && same(y, negative(b))))
            return false;
    }
    return true;
}

static bool rotation(const Matrix *m, int p, int q, int r) {
    Elem u = m->v[0][0], t = m->v[1][0];
    if (p*p + q*q != r*r || !same(conjugate(u), m->v[1][1])
        || !same(negative(conjugate(t)), m->v[0][1]) || !same(add(norm(u), norm(t)), one))
        return false;
    /* Difference of two SU(2)-shaped matrices still has orthogonal columns
       with equal norm, so the first column suffices for the spectral error. */
    Elem delta = add(mul(number(r), u), (Elem){-p, 0, q, 0, 0});
    Elem loss = add(norm(delta), norm(mul(number(r), t)));
    return positive(add(number(r*r), mul(number(-256), loss)));
}

static bool target(Id id, const Matrix *m, unsigned d, const Gate *g, unsigned len, unsigned cost) {
    switch (id) {
    case DRIFT:
        if (len != MAX_GATES || cost != 100) return false;
        for (unsigned j = 0; j < len; ++j)
            if (g[j].op != (j % 2 ? 'H' : 'T')) return false;
        return true;
    case MAGIC:
        return cost == 1 && magic_state(m->v[0][0], m->v[1][0]);
    case BORN:
        return same(norm(m->v[0][0]), (Elem){2, 1, 0, -1, 2})
               && same(norm(m->v[1][0]), (Elem){2, -1, 0, 1, 2});
    case RS5:
        return cost == 16 && rotation(m, 3, 4, 5);
    case RS13:
        return cost == 16 && rotation(m, 5, 12, 13);
    default:
        break;
    }
    for (unsigned j = 0; j < d; ++j) {
        unsigned dest = j;
        if (id == CNOT && (j & 1)) dest ^= 2;
        if (id == TOFFOLI && (j & 3) == 3) dest ^= 4;
        for (unsigned r = 0; r < d; ++r) {
            Elem e = r == dest ? one : zero;
            if (id == H) e = r && j ? negative(half_root_two) : half_root_two;
            if (id == S && r && j) e = imag;
            if (id == T && r && j) e = root;
            if (id == HS3 && r == j) e = root;
            if (id == CCZ && j == 7 && r == 7) e = negative(one);
            if (!same(e, m->v[r][j])) return false;
        }
    }
    if (id == CCZ) return cost == 7 && phase_witness(g, len);
    if (id == TOFFOLI) return cost == 7 && len > 2 && phase_witness(g + 1, len - 2);
    return true;
}

bool ring_verify(const char *name, char *payload) {
    Id id = H;
    while (id < LIMIT && strcmp(specs[id].id, name)) ++id;
    if (id == LIMIT || strlen(payload) > 16384) return false;
    char *parts[4] = {payload};
    for (unsigned j = 1; j < 4; ++j) {
        char *sep = strchr(parts[j - 1], '|');
        if (!sep) return false;
        *sep = 0;
        parts[j] = sep + 1;
    }
    unsigned n = specs[id].n, d = 1u << n, len, cost;
    Gate g[MAX_GATES] = {0};
    const char *cost_field = parts[1];
    Int claimed_cost;
    if (!parse_word(parts[0], n, g, &len, &cost) || !parse_int(&cost_field, &claimed_cost)
        || *cost_field || claimed_cost != cost)
        return false;

    Matrix result = {0}, claimed, born;
    for (unsigned j = 0; j < d; ++j) result.v[j][j] = one;
    for (unsigned j = 0; j < len; ++j) act(&result, d, g[j]);
    if (!target(id, &result, d, g, len, cost)) return false;
    if (!parse_matrix(parts[2], &claimed, d, false) || !parse_matrix(parts[3], &born, d, true)
        || !gram_and_born(&claimed, &born, d))
        return false;
    for (unsigned r = 0; r < d; ++r)
        for (unsigned j = 0; j < d; ++j)
            if (!same(result.v[r][j], claimed.v[r][j])) return false;

    if (id == DRIFT) return true;
    const char *canonical = specs[id].word;
    if (n > 1) return !strcmp(parts[0], canonical);
    if (strlen(canonical) != len) return false;
    for (unsigned j = 0; j < len; ++j)
        if (g[j].op != canonical[j]) return false;
    return true;
}
