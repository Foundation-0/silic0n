/* Clifford conjugation on transposed columns. Each bit represents one row.
 * A row stores sign * tensor(I,X,Z,Y), with a separate minus bit. */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { MAX_Q = 256, WORDS = MAX_Q / 64 };
typedef struct { uint64_t v[2 * WORDS]; } Column;
typedef struct { Column x[MAX_Q], z[MAX_Q], minus; } Columns;
typedef struct { uint64_t x[WORDS], z[WORDS]; unsigned minus; } Row;
typedef struct { Row row[2 * MAX_Q]; } Frame;

static unsigned bit(const uint64_t *p, unsigned i) {
    return (unsigned)(p[i / 64] >> (i % 64)) & 1u;
}

static void set_bit(uint64_t *p, unsigned i) {
    p[i / 64] |= UINT64_C(1) << (i % 64);
}

static unsigned letter(const Row *p, unsigned j) {
    return bit(p->x, j) | (bit(p->z, j) << 1);
}

static void put_letter(Row *p, unsigned j, unsigned v) {
    if (v & 1) set_bit(p->x, j);
    if (v & 2) set_bit(p->z, j);
}

static bool same(const Row *p, const Row *q) {
    return p->minus == q->minus && !memcmp(p->x, q->x, sizeof p->x)
        && !memcmp(p->z, q->z, sizeof p->z);
}

static unsigned anticommute(const Row *p, const Row *q) {
    uint64_t parity = 0;
    for (unsigned j = 0; j < WORDS; ++j)
        parity ^= (p->x[j] & q->z[j]) ^ (p->z[j] & q->x[j]);
    return (unsigned)__builtin_parityll(parity);
}

/* Exponents of i from the single-site multiplication table in IXZY order.
 * With n <= 256 the unreduced phase is at most 4 + 3*256. */
static bool multiply(Row *p, const Row *q, unsigned n) {
    static const unsigned phase[4][4] = {
        {0,0,0,0}, {0,0,3,1}, {0,1,0,3}, {0,3,1,0}
    };
    unsigned r = 2 * (p->minus + q->minus);
    for (unsigned j = 0; j < n; ++j)
        r += phase[letter(p, j)][letter(q, j)];
    if (r & 1) return false;
    p->minus = (r >> 1) & 1u;
    for (unsigned j = 0; j < WORDS; ++j) {
        p->x[j] ^= q->x[j];
        p->z[j] ^= q->z[j];
    }
    return true;
}

/* Each kernel handles both gate replay and symplectic matrix products.
 * Fixed-size memcpy avoids alignment and aliasing assumptions on vector loads.
 * The final block is zero-padded up to the width of a vector. */
#define DEFINE_ENGINE(SUFFIX, ATTR, VEC)                                              \
static ATTR void gate_##SUFFIX(Columns *c, unsigned n, char op, unsigned a, unsigned b) { \
    for (unsigned k = 0; k * 64 < 2 * n; k += sizeof(VEC) / 8) {                     \
        VEC x, z, u, v, s;                                                           \
        memcpy(&x, c->x[a].v + k, sizeof x);                                          \
        memcpy(&z, c->z[a].v + k, sizeof z);                                          \
        memcpy(&u, c->x[b].v + k, sizeof u);                                          \
        memcpy(&v, c->z[b].v + k, sizeof v);                                          \
        memcpy(&s, c->minus.v + k, sizeof s);                                         \
        switch (op) {                                                                 \
        case 'H': s ^= x & z; x = v; z = u; break;                                    \
        case 'S': s ^= x & z; z ^= x; break;                                          \
        case 'C': s ^= x & v & ~(u ^ z); u ^= x; z ^= v; break;                       \
        case 'Z': s ^= x & u & (z ^ v); z ^= u; v ^= x; break;                        \
        case 'W': { VEC t = x; x = u; u = t; t = z; z = v; v = t; break; }           \
        }                                                                             \
        memcpy(c->x[a].v + k, &x, sizeof x);                                          \
        memcpy(c->z[a].v + k, &z, sizeof z);                                          \
        if (a != b) {                                                                 \
            memcpy(c->x[b].v + k, &u, sizeof u);                                      \
            memcpy(c->z[b].v + k, &v, sizeof v);                                      \
        }                                                                             \
        memcpy(c->minus.v + k, &s, sizeof s);                                         \
    }                                                                                 \
}                                                                                     \
static ATTR bool gram_##SUFFIX(const Columns *c, unsigned n) {                        \
    for (unsigned i = 0; i < 2 * n; ++i) {                                           \
        Column prod = {{0}}, expected = {{0}};                                       \
        set_bit(expected.v, i < n ? i + n : i - n);                                  \
        for (unsigned k = 0; k * 64 < 2 * n; k += sizeof(VEC) / 8) {                 \
            VEC acc = {0};                                                           \
            for (unsigned j = 0; j < n; ++j) {                                       \
                VEC x, z;                                                            \
                memcpy(&x, c->x[j].v + k, sizeof x);                                  \
                memcpy(&z, c->z[j].v + k, sizeof z);                                  \
                if (bit(c->x[j].v, i)) acc ^= z;                                     \
                if (bit(c->z[j].v, i)) acc ^= x;                                     \
            }                                                                         \
            memcpy(prod.v + k, &acc, sizeof acc);                                    \
        }                                                                             \
        if (memcmp(prod.v, expected.v, sizeof prod.v)) return false;                 \
    }                                                                                 \
    return true;                                                                      \
}

DEFINE_ENGINE(scalar, , uint64_t)
#if defined(__x86_64__) && (defined(__GNUC__) || defined(__clang__))
#define X86_VECTORS 1
typedef uint64_t Vec256 __attribute__((vector_size(32)));
typedef uint64_t Vec512 __attribute__((vector_size(64)));
DEFINE_ENGINE(avx2, __attribute__((target("avx2"))), Vec256)
DEFINE_ENGINE(avx512f, __attribute__((target("avx512f"))), Vec512)
#endif

typedef struct {
    const char *name;
    void (*gate)(Columns *, unsigned, char, unsigned, unsigned);
    bool (*gram)(const Columns *, unsigned);
} Engine;

static Engine select_engine(void) {
    const char *requested = getenv("TABLEAU_BACKEND");
    bool automatic = !requested || !strcmp(requested, "auto");
#ifdef X86_VECTORS
    if ((automatic || !strcmp(requested, "avx512f")) && __builtin_cpu_supports("avx512f"))
        return (Engine){"avx512f", gate_avx512f, gram_avx512f};
    if ((automatic || !strcmp(requested, "avx2")) && __builtin_cpu_supports("avx2"))
        return (Engine){"avx2", gate_avx2, gram_avx2};
#endif
    if (automatic || !strcmp(requested, "scalar"))
        return (Engine){"scalar", gate_scalar, gram_scalar};
    return (Engine){"unsupported", NULL, NULL};
}

const char *tableau_backend(void) {
    return select_engine().name;
}

static void initial(Columns *c, unsigned n) {
    memset(c, 0, sizeof *c);
    for (unsigned j = 0; j < n; ++j) {
        set_bit(c->z[j].v, j);
        set_bit(c->x[j].v, j + n);
    }
}

static void transpose(const Columns *c, unsigned n, Frame *f) {
    memset(f, 0, sizeof *f);
    for (unsigned i = 0; i < 2 * n; ++i) {
        f->row[i].minus = bit(c->minus.v, i);
        for (unsigned j = 0; j < n; ++j)
            put_letter(&f->row[i], j, bit(c->x[j].v, i) | (bit(c->z[j].v, i) << 1));
    }
}

/* Explicit Gaussian elimination on just the stabilizer half. */
static bool full_rank(const Frame *frame, unsigned n) {
    Row basis[MAX_Q];
    memcpy(basis, frame->row, n * sizeof *basis);
    unsigned count = 0;
    for (unsigned j = 0; j < 2 * n && count < n; ++j) {
        unsigned pivot = count;
        unsigned site = j % n, mask = j < n ? 1u : 2u;
        while (pivot < n && !(letter(&basis[pivot], site) & mask)) ++pivot;
        if (pivot == n) continue;
        Row temp = basis[pivot];
        basis[pivot] = basis[count];
        basis[count] = temp;
        for (unsigned i = count + 1; i < n; ++i) {
            if (letter(&basis[i], site) & mask) {
                for (unsigned t = 0; t < WORDS; ++t) {
                    basis[i].x[t] ^= basis[count].x[t];
                    basis[i].z[t] ^= basis[count].z[t];
                }
            }
        }
        ++count;
    }
    return count == n;
}

static bool valid_frame(const Frame *f, unsigned n) {
    if (!full_rank(f, n)) return false;
    for (unsigned i = 0; i < 2 * n; ++i)
        for (unsigned j = 0; j < i; ++j)
            if (anticommute(&f->row[i], &f->row[j]) != (i == j + n)) return false;
    return true;
}

static bool schedule(Engine engine, unsigned n, Frame *frame) {
    Columns c;
    initial(&c, n);
    for (unsigned round = 0; round < 2; ++round) {
        for (unsigned j = 0; j < n; ++j) {
            unsigned a = (13 * j + round) % n;
            unsigned b = (a + 1 + 2 * round) % n;
            engine.gate(&c, n, 'H', a, a);
            engine.gate(&c, n, 'S', b, b);
            engine.gate(&c, n, 'C', a, b);
            engine.gate(&c, n, 'Z', b, (b + n / 2) % n);
            engine.gate(&c, n, 'W', a, (a + n / 2 + 1) % n);
        }
    }
    if (!engine.gram(&c, n)) return false;
    transpose(&c, n, frame);
    return full_rank(frame, n);
}

void tableau_bench(unsigned n) {
    Engine engine = select_engine();
    Frame frame;
    if ((n != 64 && n != 256) || !engine.gate || !schedule(engine, n, &frame))
        exit(EXIT_FAILURE);
    printf("%u", n);
    for (unsigned i = 0; i < 2 * n; ++i) {
        putchar(i % n ? ',' : '|');
        const Row *r = &frame.row[i];
        putchar(r->minus ? '-' : '+');
        for (unsigned j = 0; j < n; ++j) putchar("IXZY"[letter(r, j)]);
    }
    putchar('\n');
}

static char *take(char **p, char separator) {
    char *start = *p;
    if (!start) return NULL;
    *p = strchr(start, separator);
    if (*p) *(*p)++ = '\0';
    return start;
}

static bool equal(const char *token, const char *literal) {
    return token && !strcmp(token, literal);
}

static bool parse_row(const char *token, unsigned n, Row *row) {
    if (!token || strlen(token) != n + 1 || (*token != '+' && *token != '-')) return false;
    *row = (Row){.minus = *token == '-'};
    for (unsigned i = 0; i < n; ++i) {
        const char *alphabet = "IXZY";
        const char *p = strchr(alphabet, token[i + 1]);
        if (!p) return false;
        put_letter(row, i, (unsigned)(p - alphabet));
    }
    return true;
}

static bool parse_frame(char **p, char delimiter, unsigned n, Frame *frame) {
    for (unsigned i = 0; i < 2; ++i) {
        char *entries = take(p, delimiter);
        for (unsigned j = 0; j < n; ++j)
            if (!parse_row(take(&entries, ','), n, &frame->row[i * n + j])) return false;
        if (entries) return false;
    }
    return true;
}

static bool same_frame(const Frame *a, const Frame *b, unsigned n) {
    for (unsigned i = 0; i < 2 * n; ++i)
        if (!same(&a->row[i], &b->row[i])) return false;
    return true;
}

static bool wire(char *s, unsigned n, unsigned *v) {
    if (!s || !*s || (s[0] == '0' && s[1])) return false;
    *v = 0;
    for (; *s; ++s) {
        if (*s < '0' || *s > '9') return false;
        *v = 10 * *v + (unsigned)(*s - '0');
        if (*v >= n) return false;
    }
    return true;
}

static bool replay(Engine engine, unsigned n, char *program, const Frame *expected) {
    Columns c;
    initial(&c, n);
    unsigned count = 0;
    if (!program) return false;
    while (program) {
        char *g = take(&program, ',');
        if (++count > 1024 || !*g || !strchr("HSCZW", *g)) return false;
        char op = *g++;
        unsigned a, b;
        if (!wire(take(&g, '.'), n, &a)) return false;
        if (op == 'H' || op == 'S') {
            if (g) return false;
            b = a;
        } else if (!wire(g, n, &b) || a == b) {
            return false;
        }
        engine.gate(&c, n, op, a, b);
    }
    if (!engine.gram(&c, n)) return false;
    Frame frame;
    transpose(&c, n, &frame);
    return same_frame(&frame, expected, n);
}

/* In canonical order these are logical Z, n-1 checks, logical X, and one
 * undetectable weight-three Pauli (whose sign has no effect on distance). */
static const char *const five[] = {
    "+ZZZZZ", "+XZZXI", "+IXZZX", "+XIXZZ", "+ZXIXZ", "+XXXXX", "+IYYIX"
};
static const char *const steane[] = {
    "+ZZZZZZZ", "+IIIXXXX", "+IXXIIXX", "+XIXIXIX", "+IIIZZZZ",
    "+IZZIIZZ", "+ZIZIZIZ", "+XXXXXXX", "+XXXIIII"
};
static const char *const shor[] = {
    "+XXXIIIIII", "+ZZIIIIIII", "+IZZIIIIII", "+IIIZZIIII", "+IIIIZZIII",
    "+IIIIIIZZI", "+IIIIIIIZZ", "+XXXXXXIII", "+IIIXXXXXX", "+ZIIZIIZII", "+XXXIIIIII"
};
static const char *const surface[] = {
    "+ZZZIIIIII", "+XXIXXIIII", "+IIIIXXIXX", "+IXXIIIIII", "+IIIIIIXXI",
    "+IZZIZZIII", "+IIIZZIZZI", "+ZIIZIIIII", "+IIIIIZIIZ", "+XIIXIIXII", "+ZZZIIIIII"
};

enum Family { GHZ, CLUSTER, CODE, BENCH };
typedef struct {
    const char *name;
    unsigned n;
    enum Family family;
    const char *const *code;
} Case;

static const Case cases[] = {
    {"TAB_GHZ3", 3, GHZ, NULL}, {"TAB_GHZ64", 64, GHZ, NULL},
    {"TAB_CLUSTER16", 16, CLUSTER, NULL}, {"TAB_CLUSTER64", 64, CLUSTER, NULL},
    {"TAB_FIVE", 5, CODE, five}, {"TAB_STEANE", 7, CODE, steane},
    {"TAB_SHOR", 9, CODE, shor}, {"TAB_SURFACE", 9, CODE, surface},
    {"TAB_BENCH64", 64, BENCH, NULL}, {"TAB_BENCH256", 256, BENCH, NULL}
};

static bool logical_error(const Frame *f, unsigned n, const Row *e) {
    if (!anticommute(e, f->row) && !anticommute(e, f->row + n)) return false;
    for (unsigned i = 1; i < n; ++i)
        if (anticommute(e, f->row + i)) return false;
    return true;
}

static bool check_code(const Case *test, const Frame *f) {
    unsigned n = test->n;
    Row r;
    for (unsigned i = 0; i <= n; ++i)
        if (!parse_row(test->code[i], n, &r) || !same(&r, &f->row[i])) return false;
    if (!parse_row(test->code[n + 1], n, &r)) return false;
    unsigned weight = 0;
    for (unsigned i = 0; i < n; ++i) weight += letter(&r, i) != 0;
    if (weight != 3 || !logical_error(f, n, &r)) return false;
    for (unsigned i = 0; i < n; ++i) {
        for (unsigned a = 1; a <= 3; ++a) {
            Row single = {0};
            put_letter(&single, i, a);
            if (logical_error(f, n, &single)) return false;
            for (unsigned j = i + 1; j < n; ++j) {
                for (unsigned b = 1; b <= 3; ++b) {
                    Row pair = single;
                    put_letter(&pair, j, b);
                    if (logical_error(f, n, &pair)) return false;
                }
            }
        }
    }
    return true;
}

static bool target(const Case *test, const Frame *f) {
    unsigned n = test->n;
    if (test->family == CODE) return check_code(test, f);
    for (unsigned j = 0; j < n; ++j) {
        Row row = {0};
        if (test->family == GHZ) {
            if (j) {
                set_bit(row.z, 0);
                set_bit(row.z, j);
            } else {
                for (unsigned i = 0; i < n; ++i) set_bit(row.x, i);
            }
        } else {
            unsigned side = n == 16 ? 4 : 8;
            set_bit(row.x, j);
            if (j >= side) set_bit(row.z, j - side);
            if (j + side < n) set_bit(row.z, j + side);
            if (j % side) set_bit(row.z, j - 1);
            if ((j + 1) % side) set_bit(row.z, j + 1);
        }
        if (!same(&row, &f->row[j])) return false;
    }
    return true;
}

/* Return probabilities in units of 1/2, including deterministic outcomes. */
static bool distribution(const Frame *f, unsigned n, const Row *m,
                         unsigned *plus, unsigned *pivot) {
    for (*pivot = 0; *pivot < n; ++*pivot) {
        if (anticommute(m, &f->row[*pivot])) {
            *plus = 1;
            return true;
        }
    }
    Row product = {0};
    for (unsigned i = 0; i < n; ++i) {
        if (anticommute(m, &f->row[i + n]) && !multiply(&product, &f->row[i], n))
            return false;
    }
    *plus = product.minus == m->minus ? 2 : 0;
    product.minus = m->minus;
    return same(&product, m);
}

static bool parse_dist(char **data, unsigned plus) {
    static const char *const prob[] = {"0", "1/2", "1"};
    return equal(take(data, ':'), prob[plus]) && equal(take(data, ':'), prob[2 - plus]);
}

static bool probe(const Frame *f, unsigned n, const Row *m, bool negative, char *data) {
    unsigned plus, pivot;
    Row supplied;
    if (!parse_row(take(&data, ':'), n, &supplied) || !same(&supplied, m)
        || !distribution(f, n, m, &plus, &pivot) || !parse_dist(&data, plus)
        || !equal(take(&data, ':'), negative ? "-" : "+")) return false;
    if (plus == (negative ? 2u : 0u)) return equal(data, "!:!:!:!");

    Frame post, expected;
    memcpy(post.row, f->row, 2 * n * sizeof(Row));
    if (pivot != n) {
        for (unsigned j = 0; j < 2 * n; ++j) {
            if (j == pivot || j == n + pivot) continue;
            if (anticommute(m, &post.row[j]) && !multiply(&post.row[j], &f->row[pivot], n))
                return false;
        }
        post.row[n + pivot] = f->row[pivot];
        post.row[pivot] = *m;
        post.row[pivot].minus ^= negative;
    }
    return parse_frame(&data, ':', n, &expected) && same_frame(&post, &expected, n)
        && valid_frame(&post, n) && distribution(&post, n, m, &plus, &pivot)
        && plus == (negative ? 0u : 2u) && parse_dist(&data, plus) && !data;
}

bool tableau_verify(const char *name, char *payload) {
    Engine engine = select_engine();
    const Case *test = NULL;
    for (size_t i = 0; i < sizeof cases / sizeof *cases; ++i)
        if (equal(name, cases[i].name)) test = &cases[i];
    if (!test || !engine.gate) return false;
    unsigned n = test->n;
    char width[12];
    snprintf(width, sizeof width, "%u", n);
    if (!equal(take(&payload, '|'), width)) return false;
    Frame f;
    if (test->family == BENCH) {
        Frame benchmark;
        return parse_frame(&payload, '|', n, &f) && !payload && schedule(engine, n, &benchmark)
            && same_frame(&f, &benchmark, n);
    }
    char *program = take(&payload, '|');
    if (!parse_frame(&payload, '|', n, &f) || !valid_frame(&f, n)
        || !target(test, &f) || !replay(engine, n, program, &f)) return false;
    Row m = f.row[0], d = f.row[n];
    if (!multiply(&m, f.row + 1, n) || !multiply(&d, f.row + n + 1, n)
        || !multiply(&m, &d, n)) return false;
    for (unsigned i = 0; i < 4; ++i)
        if (!probe(&f, n, i < 2 ? f.row : &m, i & 1, take(&payload, '|'))) return false;
    return !payload;
}
