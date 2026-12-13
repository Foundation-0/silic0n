/* Independent finite checks for Bell and contextuality records.
 * See BELL.md for the integer bounds, basis conventions and proof details.
 */
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

static bool fields(char *s, char sep, char **out, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        out[i] = s;
        char *end = strchr(s, sep);
        if (!*s || s == end || (end == NULL) != (i + 1 == n)) return false;
        if (end) {
            *end = 0;
            s = end + 1;
        }
    }
    return true;
}

/* Single-site multiplication in I, X, Y, Z order. XOR drops the phase. */
static const unsigned phase[4][4] = {
    {0, 0, 0, 0}, {0, 0, 1, 3}, {0, 3, 0, 1}, {0, 1, 3, 0}
};

static bool paulis(char *s, unsigned count, unsigned width, unsigned p[9][3]) {
    const char *letters = "IXYZ";
    char *words[9];
    if (!fields(s, ',', words, count)) return false;
    for (unsigned i = 0; i < count; ++i) {
        if (strlen(words[i]) != width) return false;
        for (unsigned j = 0; j < width; ++j) {
            const char *where = strchr(letters, words[i][j]);
            if (!where) return false;
            p[i][j] = (unsigned)(where - letters);
        }
    }
    return true;
}

static bool context(unsigned p[9][3], const unsigned *indices, unsigned count,
                    unsigned width, char sign) {
    unsigned product[3] = {0}, exponent = 0;
    for (unsigned i = 0; i < count; ++i) {
        const unsigned *row = p[indices[i]];
        for (unsigned j = 0; j < i; ++j) {
            unsigned conflicts = 0;
            for (unsigned q = 0; q < width; ++q) {
                unsigned other = p[indices[j]][q];
                if (row[q] && other && row[q] != other) ++conflicts;
            }
            if (conflicts % 2) return false;
        }
        for (unsigned q = 0; q < width; ++q) {
            exponent += phase[product[q]][row[q]];
            product[q] ^= row[q];
        }
    }
    return !(product[0] | product[1] | product[2]) && exponent % 4 == (sign == '-' ? 2u : 0u);
}

static bool square(char *s) {
    char *part[4];
    unsigned p[9][3];
    static const unsigned triples[6][3] = {
        {0,1,2}, {3,4,5}, {6,7,8}, {0,3,6}, {1,4,7}, {2,5,8}
    };
    if (!fields(s, '|', part, 4) || strcmp(part[1], "+++++-") ||
        strcmp(part[2], "111111") || strcmp(part[3], "5/6,6/6")) return false;
    if (!paulis(part[0], 9, 2, p)) return false;
    if (p[0][0] != 1 || p[0][1] || p[1][0] || p[1][1] != 1 ||
        p[3][0] || p[3][1] != 3 || p[4][0] != 3 || p[4][1]) return false;

    unsigned incidences[9] = {0}, negatives = 0;
    for (unsigned i = 0; i < 6; ++i) {
        if (!context(p, triples[i], 3, 2, part[1][i])) return false;
        if (part[2][i] == '1') {
            for (unsigned j = 0; j < 3; ++j) ++incidences[triples[i][j]];
            negatives += part[1][i] == '-';
        }
    }
    for (unsigned i = 0; i < 9; ++i)
        if (incidences[i] % 2) return false;
    if (!(negatives % 2)) return false;

    unsigned best = 0;
    for (unsigned model = 0; model < 512; ++model) {
        unsigned wins = 0;
        for (unsigned i = 0; i < 6; ++i) {
            unsigned odd = 0;
            for (unsigned j = 0; j < 3; ++j) odd ^= (model >> triples[i][j]) & 1;
            if (odd == (unsigned)(part[1][i] == '-')) ++wins;
        }
        if (wins > best) best = wins;
    }
    return best == 5;
}

static bool ghz(char *s) {
    char *part[4];
    unsigned p[9][3], indices[] = {0, 1, 2, 3};
    if (!fields(s, '|', part, 4) || strcmp(part[0], "XXX,XYY,YXY,YYX") ||
        strcmp(part[1], "+---") || strcmp(part[2], "1111") || strcmp(part[3], "2,4"))
        return false;
    if (!paulis(part[0], 4, 3, p) || !context(p, indices, 4, 3, '-')) return false;
    unsigned parity[3][2] = {{0}}, rhs = 0;
    int quantum = 0;
    for (unsigned i = 0; i < 4; ++i) {
        unsigned e[2] = {0}; /* phases on |000> and |111> in powers of i */
        for (unsigned q = 0; q < 3; ++q) {
            unsigned a = p[i][q];
            if (a != 1 && a != 2) return false; /* each site flips */
            if (a == 2) { e[0] += 1; e[1] += 3; }
            parity[q][a - 1] ^= part[2][i] == '1';
        }
        rhs ^= part[1][i] == '-';
        if (e[0] % 4 != e[1] % 4 || e[0] % 4 != (part[1][i] == '-' ? 2u : 0u))
            return false;
        quantum += (i ? -1 : 1) * (e[0] % 4 == 0 ? 1 : -1);
    }
    for (unsigned q = 0; q < 3; ++q)
        if (parity[q][0] || parity[q][1]) return false;
    if (rhs != 1 || quantum != 4) return false;
    int hi = -4, lo = 4;
    for (unsigned model = 0; model < 64; ++model) {
        int m = 0;
        for (unsigned i = 0; i < 4; ++i) {
            int v = i ? -1 : 1;
            for (unsigned q = 0; q < 3; ++q)
                if (model & (1u << (2*q + p[i][q] - 1))) v = -v;
            m += v;
        }
        if (m > hi) hi = m;
        if (m < lo) lo = m;
    }
    return hi == 2 && lo == -2;
}

/* A nonzero minor mod 3 is nonzero over Q. The claimed ranks are also
 * upper bounds from the number of columns and the CHSH equality. */
static unsigned rank3(int vertices[16][9], const int scores[16], unsigned width, int side) {
    unsigned a[16][9], n = 0, r = 0;
    for (unsigned i = 0; i < 16; ++i) {
        if (side && scores[i] != side) continue;
        for (unsigned j = 0; j < width; ++j)
            a[n][j] = vertices[i][j] == 1 ? 1 : 2;
        ++n;
    }
    for (unsigned j = 0; j < width; ++j) {
        unsigned p = r;
        while (p < n && !a[p][j]) ++p;
        if (p == n) continue;
        for (unsigned k = j; k < width; ++k) {
            unsigned v = a[p][k];
            a[p][k] = a[r][k];
            a[r][k] = v;
        }
        for (unsigned i = r + 1; i < n; ++i) {
            unsigned f = (a[i][j] * a[r][j]) % 3;
            for (unsigned k = j; k < width; ++k)
                a[i][k] = (a[i][k] + 6 - f*a[r][k]) % 3;
        }
        ++r;
    }
    return r;
}

static bool facet(char *s) {
    char *part[4];
    int v[16][9], scores[16];
    if (!fields(s, '|', part, 4) || strlen(part[0]) != 16 || strcmp(part[1], "9,8,8") ||
        strcmp(part[2], "5,4,4") || strcmp(part[3], "2")) return false;
    for (unsigned i = 0; i < 16; ++i) {
        v[i][0] = 1;
        for (unsigned j = 0; j < 4; ++j) v[i][5+j] = (i & (8u >> j)) ? -1 : 1;
        int score = 0;
        for (unsigned j = 0; j < 4; ++j) {
            v[i][1+j] = v[i][5+j/2]*v[i][7+j%2];
            score += (j == 3 ? -1 : 1)*v[i][1+j];
        }
        if ((score != 2 && score != -2) || part[0][i] != (score == 2 ? '+' : '-')) return false;
        scores[i] = score;
    }
    for (unsigned w = 5; w <= 9; w += 4)
        if (rank3(v, scores, w, 0) != w || rank3(v, scores, w, 2) != w-1 ||
            rank3(v, scores, w, -2) != w-1) return false;
    return true;
}

static bool pr(char *s) {
    char *part[3], *rows[4];
    if (!fields(s, '|', part, 3) || !fields(part[0], ',', rows, 4) ||
        strcmp(part[1], "4") || strcmp(part[2], "16>8")) return false;
    int score = 0;
    for (unsigned i = 0; i < 4; ++i) {
        if (strlen(rows[i]) != 4) return false;
        int marginals[2][2] = {{0}}, corr = 0;
        for (unsigned j = 0; j < 4; ++j) {
            if (rows[i][j] == '0') continue;
            if (rows[i][j] != '1') return false;
            ++marginals[0][j/2];
            ++marginals[1][j%2];
            corr += (j == 0 || j == 3) ? 1 : -1;
        }
        for (unsigned k = 0; k < 2; ++k)
            if (marginals[k][0] != 1 || marginals[k][1] != 1) return false;
        if (corr != (i == 3 ? -2 : 2)) return false;
        score += (i == 3 ? -1 : 1)*corr;
    }
    return score == 8 && score*score > 4*8;
}

/* Integer numerators in Z[w], w^4 = -1. Each H adds a denominator sqrt(2).
 * The circuit allowlist bounds matrix entries by 4 in coefficient l1 norm. */
typedef struct { int v[4]; } cyclo;
typedef struct { cyclo u[2][2]; unsigned h; } basis;

static cyclo plus(cyclo a, cyclo b, int sign) {
    for (unsigned i = 0; i < 4; ++i) a.v[i] += sign * b.v[i];
    return a;
}

static cyclo times(cyclo a, cyclo b) {
    cyclo c = {{0}};
    for (unsigned i = 0; i < 4; ++i)
        for (unsigned j = 0; j < 4; ++j)
            c.v[(i+j)%4] += (i+j < 4 ? 1 : -1)*a.v[i]*b.v[j];
    return c;
}

static cyclo conjugate(cyclo a) {
    return (cyclo){{a.v[0], -a.v[3], -a.v[2], -a.v[1]}};
}

static bool matches(cyclo a, int rational, int radical) {
    return a.v[0] == rational && a.v[1] == radical && !a.v[2] && a.v[3] == -radical;
}

static bool readout(const char *word, unsigned index, basis *b) {
    static const char *const allowed[] = {"I", "H", "sHtHS", "sHTHS"};
    if (strcmp(word, allowed[index])) return false;
    b->u[0][0].v[0] = b->u[1][1].v[0] = 1;
    for (const char *g = word; *g; ++g) {
        if (*g == 'H') {
            for (unsigned j = 0; j < 2; ++j) {
                cyclo a = b->u[0][j], c = b->u[1][j];
                b->u[0][j] = plus(a, c, 1);
                b->u[1][j] = plus(a, c, -1);
            }
            ++b->h;
        } else if (*g != 'I') {
            cyclo root = {{0}};
            switch (*g) {
            case 'S': root.v[2] = 1; break;
            case 's': root.v[2] = -1; break;
            case 'T': root.v[1] = 1; break;
            case 't': root.v[3] = -1; break;
            default: return false;
            }
            for (unsigned j = 0; j < 2; ++j) b->u[1][j] = times(root, b->u[1][j]);
        }
    }
    for (unsigned i = 0; i < 2; ++i)
        for (unsigned j = 0; j < 2; ++j) {
            cyclo p = times(conjugate(b->u[0][i]), b->u[0][j]);
            cyclo q = times(conjugate(b->u[1][i]), b->u[1][j]);
            int d = 1 << b->h;
            if (!matches(plus(p, q, 1), i == j ? d : 0, 0)) return false;
            int z = i == j ? (i ? -1 : 1) : 0;
            int x = i == j ? 0 : 1;
            int rational = index == 0 ? z*d : index == 1 ? x*d : 0;
            int radical = index < 2 ? 0 : (d/2)*(index == 2 ? z+x : z-x);
            if (!matches(plus(p, q, -1), rational, radical)) return false;
        }
    return true;
}

static bool phi(char *s) {
    char *part[5], *words[4];
    if (!fields(s, '|', part, 5) || strcmp(part[0], "Phi+") || !fields(part[1], ',', words, 4) ||
        strcmp(part[2], "Z,X,(Z+X)/r,(Z-X)/r") || strcmp(part[3], "+++-") ||
        strcmp(part[4], "0+2r")) return false;
    basis bases[4] = {0};
    for (unsigned i = 0; i < 4; ++i)
        if (!readout(words[i], i, &bases[i])) return false;

    cyclo total = {{0}};
    for (unsigned k = 0; k < 4; ++k) {
        basis *a = &bases[k/2], *b = &bases[2+k%2];
        int den = 1 << (1 + a->h + b->h);
        cyclo sum = {{0}}, corr = {{0}};
        for (unsigned i = 0; i < 2; ++i)
            for (unsigned j = 0; j < 2; ++j) {
                cyclo amp = plus(times(a->u[i][0], b->u[j][0]), times(a->u[i][1], b->u[j][1]), 1);
                cyclo prob = times(amp, conjugate(amp));
                sum = plus(sum, prob, 1);
                corr = plus(corr, prob, i == j ? 1 : -1);
            }
        int sign = part[3][k] == '+' ? 1 : -1;
        if (!matches(sum, den, 0) || !matches(corr, 0, sign*den/2)) return false;
        total = plus(total, corr, (k == 3 ? -1 : 1)*(16/den));
    }
    return matches(total, 0, 32);
}

/* A literal encodes twice the corresponding scalar in the ordered embedding.
 * All triple products therefore have denominator 8. */
typedef struct { int a, b; } surd;

static bool literal(const char *s, surd *out) {
    static const struct { const char *token; surd value; } literals[] = {
        {"0", {0,0}}, {"1", {2,0}}, {"-1", {-2,0}}, {"r", {0,2}},
        {"-r", {0,-2}}, {"r/2", {0,1}}, {"-r/2", {0,-1}},
        {"1-r", {2,-2}}, {"r-1", {-2,2}}
    };
    for (size_t i = 0; i < sizeof literals / sizeof *literals; ++i)
        if (!strcmp(s, literals[i].token)) {
            *out = literals[i].value;
            return true;
        }
    return false;
}

static surd multiply(surd x, surd y) {
    return (surd){x.a*y.a + 2*x.b*y.b, x.a*y.b + x.b*y.a};
}

static bool positive(surd x) {
    if (x.a >= 0 && x.b >= 0) return x.a || x.b;
    if (x.a < 0) return x.b > 0 && 2*x.b*x.b > x.a*x.a;
    return x.a*x.a > 2*x.b*x.b;
}

static bool expand(char *s, int scale) {
    char *terms[3];
    if (!fields(s, ';', terms, scale + 1)) return false;
    surd polynomial[17] = {{0}};
    for (int k = 0; k <= scale; ++k) {
        char *term[2], *entries[4];
        surd weight, x[4];
        if (scale == 2 && strchr(terms[k], '/')) return false;
        if (!fields(terms[k], ':', term, 2) || !literal(term[0], &weight) ||
            !positive(weight) || !fields(term[1], ',', entries, 4)) return false;
        for (unsigned i = 0; i < 4; ++i)
            if (!literal(entries[i], &x[i])) return false;
        for (unsigned i = 0; i < 4; ++i)
            for (unsigned j = 0; j < 4; ++j) {
                /* Slots 1..16 preserve order within a party. Equal letters
                 * square to I, slot 0. Only a BA pair may be sorted. */
                unsigned slot = 1 + 4*i + j;
                if (i >= 2 && j < 2) slot = 1 + 4*j + i;
                if (i == j) slot = 0;
                surd z = multiply(weight, multiply(x[i], x[j]));
                polynomial[slot].a += z.a;
                polynomial[slot].b += z.b;
            }
    }
    for (unsigned k = 0; k <= 16; ++k) {
        int a = 0, b = k == 0 ? 16*scale : 0;
        if (k == 3 || k == 4 || k == 7) a = -8*scale;
        if (k == 8) a = 8*scale;
        if (polynomial[k].a != a || polynomial[k].b != b) return false;
    }
    return true;
}

static bool sos(char *s) {
    static const char canonical[] =
        "r/2:1,0,-r/2,-r/2;r/2:0,1,-r/2,r/2|1:1-r,1,1-r,1;r-1:1,1,-r,0;r-1:r,0,-1,-1";
    bool ordered = strcmp(s, canonical) == 0;
    char *part[2];
    return fields(s, '|', part, 2) && expand(part[0], 1) && expand(part[1], 2) && ordered;
}

bool bell_verify(const char *name, char *payload) {
    if (!strcmp(name, "BELL_FACET")) return facet(payload);
    if (!strcmp(name, "BELL_GHZ")) return ghz(payload);
    if (!strcmp(name, "BELL_PHI")) return phi(payload);
    if (!strcmp(name, "BELL_PR")) return pr(payload);
    if (!strcmp(name, "BELL_SOS")) return sos(payload);
    if (!strcmp(name, "BELL_SQUARE")) return square(payload);
    return false;
}
