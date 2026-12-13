/* Streaming verifier for the ASCII proof profiles in data/. No JSON dependency. */
#include "engine.h"

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    uint64_t *pos, *neg;
    size_t count, capacity;
} Database;

typedef struct { uint64_t pos, neg; } Clause;

static void append(Database *db, Clause c)
{
    if (db->count == db->capacity) {
        if (db->capacity > SIZE_MAX / (2 * sizeof(uint64_t))) {
            fputs("database too large\n", stderr);
            exit(EXIT_FAILURE);
        }
        db->capacity = db->capacity ? 2 * db->capacity : 128;
        db->pos = realloc(db->pos, db->capacity * sizeof(uint64_t));
        db->neg = realloc(db->neg, db->capacity * sizeof(uint64_t));
        if (!db->pos || !db->neg) {
            fputs("allocation failure\n", stderr);
            exit(EXIT_FAILURE);
        }
    }
    db->pos[db->count] = c.pos;
    db->neg[db->count++] = c.neg;
}

/* One space between tokens. Bound magnitude before multiplication and
   exclude INT_MIN so negation on a malformed literal is safe. */
static bool number(FILE *f, int *out, bool last)
{
    int ch = getc(f);
    bool minus = ch == '-';
    if (minus)
        ch = getc(f);
    if (ch < '0' || ch > '9' || (minus && ch == '0'))
        return false;
    int v = ch - '0';
    ch = getc(f);
    while (ch >= '0' && ch <= '9') {
        int d = ch - '0';
        if (!v || v > (INT_MAX - d) / 10)
            return false;
        v = 10 * v + d;
        ch = getc(f);
    }
    *out = minus ? -v : v;
    return ch == (last ? '\n' : ' ');
}

static bool finished(FILE *f)
{
    int ch = getc(f);
    if (ch == EOF)
        return true;
    ungetc(ch, f);
    return false;
}

static bool clause(FILE *f, int vars, Clause *c)
{
    *c = (Clause){0, 0};
    int prev = 0;
    for (;;) {
        int ch = getc(f);
        if (ch == '0')
            return getc(f) == '\n';
        if (ch == EOF)
            return false;
        ungetc(ch, f);
        int lit;
        if (!number(f, &lit, false) || abs(lit) <= prev || abs(lit) > vars)
            return false;
        prev = abs(lit);
        uint64_t bit = UINT64_C(1) << (prev - 1);
        *(lit > 0 ? &c->pos : &c->neg) |= bit;
    }
}

enum { BATCH = 64 };
typedef struct {
    uint64_t lp[BATCH], ln[BATCH], rp[BATCH], rn[BATCH], expected[BATCH];
} PivotBatch;

/* Pad the final batch to a whole vector even for very short proofs.
   Only compare lanes belonging to the current proof segment. */
static bool check_pivots(const PivotBatch *batch, size_t n)
{
    uint64_t got[BATCH];
    Clauses left = {batch->lp, batch->ln}, right = {batch->rp, batch->rn};
    for (Backend b = SCALAR; b < BACKENDS; ++b) {
        if (!available(b))
            continue;
        pivots(b, left, right, (n + 7) / 8 * 8, got);
        if (memcmp(got, batch->expected, n * sizeof *got))
            return false;
    }
    return true;
}

static bool resolution(FILE *f, int vars, Database *db)
{
    PivotBatch batch = {0};
    size_t n = 0;
    for (;;) {
        int i, j, p;
        Clause c;
        if (!number(f, &i, false) || !number(f, &j, false) ||
            !number(f, &p, false) || i < 0 || j < 0 ||
            (size_t)i >= db->count || (size_t)j >= db->count ||
            !p || abs(p) > vars || !clause(f, vars, &c))
            return false;
        uint64_t bit = UINT64_C(1) << (abs(p) - 1);
        uint64_t pn = db->pos[i] & db->neg[j];
        uint64_t np = db->neg[i] & db->pos[j];
        if ((pn | np) != bit || (p > 0 ? pn : np) != bit ||
            c.pos != ((db->pos[i] | db->pos[j]) & ~bit) ||
            c.neg != ((db->neg[i] | db->neg[j]) & ~bit))
            return false;
        batch.lp[n] = db->pos[i];
        batch.ln[n] = db->neg[i];
        batch.rp[n] = db->pos[j];
        batch.rn[n] = db->neg[j];
        batch.expected[n++] = bit;
        if (n == BATCH || !(c.pos | c.neg)) {
            if (!check_pivots(&batch, n))
                return false;
            n = 0;
        }
        append(db, c);
        if (!(c.pos | c.neg))
            return finished(f) && !ferror(f);
    }
}

static bool additions(FILE *f, int vars, Database *db)
{
    for (;;) {
        Clause c;
        if (!clause(f, vars, &c))
            return false;
        Clauses old = {db->pos, db->neg};
        for (Backend b = SCALAR; b < BACKENDS; ++b)
            if (available(b) && !rup(b, old, db->count, c.pos, c.neg))
                return false;
        append(db, c);
        if (!(c.pos | c.neg))
            return finished(f) && !ferror(f);
    }
}

typedef struct { size_t inputs, resolutions, additions; } Stats;

static bool replay(FILE *cnf, FILE *res, FILE *drat, Stats *stats)
{
    int vars, count;
    for (const char *s = "p cnf "; *s; ++s)
        if (getc(cnf) != *s)
            return false;
    if (!number(cnf, &vars, false) || vars < 1 || vars > 64 ||
        !number(cnf, &count, true) || count < 1)
        return false;
    Database db = {0};
    bool pass = false;
    for (int i = 0; i < count; ++i) {
        Clause c;
        if (!clause(cnf, vars, &c))
            goto done;
        append(&db, c);
    }
    if (!finished(cnf) || ferror(cnf) || !resolution(res, vars, &db))
        goto done;
    size_t steps = db.count - (size_t)count;
    db.count = (size_t)count; /* Never let a resolution lemma enter the RUP database. */
    if (!additions(drat, vars, &db))
        goto done;
    stats->inputs += (size_t)count;
    stats->resolutions += steps;
    stats->additions += db.count - (size_t)count;
    pass = true;
done:
    free(db.pos);
    free(db.neg);
    return pass;
}

static FILE *fixture(const char *s)
{
    FILE *f = tmpfile();
    if (!f || fputs(s, f) == EOF || fseek(f, 0, SEEK_SET)) {
        perror("test fixture");
        exit(EXIT_FAILURE);
    }
    return f;
}

static bool trial(const char *f, const char *r, const char *d)
{
    FILE *cnf = fixture(f), *res = fixture(r), *drat = fixture(d);
    Stats stats = {0};
    bool ok = replay(cnf, res, drat, &stats);
    fclose(cnf);
    fclose(res);
    fclose(drat);
    return ok;
}

static int mutations(void)
{
    const char *f = "p cnf 64 4\n1 64 0\n-1 64 0\n1 -64 0\n-1 -64 0\n";
    const char *r = "0 1 1 64 0\n2 3 1 -64 0\n4 5 64 0\n";
    const char *d = "64 0\n0\n";
    if (!trial(f, r, d))
        return EXIT_FAILURE;
    const char *bad_res[] = {
        "0 0 1 64 0\n2 3 1 -64 0\n4 5 64 0\n",
        "0 0 1 0\n", "0 3 1 0\n", "0 1 -1 64 0\n2 3 1 -64 0\n4 5 64 0\n",
        "0 1 1 0\n", "0 4 1 0\n", "-1 1 1 0\n", "0 1 1 64 0\n",
        "0 1 1 64 0\n2 3 1 -64 0\n4 5 64 0\n0 1 1 64 0\n",
        "0 1 -2147483648 0\n", "0 1 0 0\n", "0 1 65 0\n"
    };
    const char *bad_drat[] = {
        "0\n", "2 0\n64 0\n0\n", "64 0\n", "", "64 0\n0\n0\n",
        "65 0\n0\n", "64 -64 0\n0\n", "d 64 0\n0\n", "64 0\n0"
    };
    const char *bad_cnf[] = {
        "p cnf 65 1\n1 0\n", "p cnf 64 1\n65 0\n",
        "p cnf 64 4\n1 64 0\n-1 64 0\n1 -64 0\n-1 -64 0\n0\n",
        "p cnf 64 4\n64 1 0\n-1 64 0\n1 -64 0\n-1 -64 0\n"
    };
    size_t n = 0;
    for (size_t i = 0; i < sizeof bad_res / sizeof *bad_res; ++i, ++n)
        if (trial(f, bad_res[i], d))
            return EXIT_FAILURE;
    for (size_t i = 0; i < sizeof bad_drat / sizeof *bad_drat; ++i, ++n)
        if (trial(f, r, bad_drat[i]))
            return EXIT_FAILURE;
    for (size_t i = 0; i < sizeof bad_cnf / sizeof *bad_cnf; ++i, ++n)
        if (trial(bad_cnf[i], r, d))
            return EXIT_FAILURE;
    printf("native proof mutations rejected=%zu\n", n);
    return EXIT_SUCCESS;
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--self-test"))
        return mutations();
    if (argc < 4 || (argc - 1) % 3) {
        fputs("usage: replay formula.cnf proof.res proof.drat [...]\n", stderr);
        return EXIT_FAILURE;
    }
    Stats stats = {0};
    for (int i = 1; i < argc; i += 3) {
        FILE *cnf = fopen(argv[i], "rb"), *res = fopen(argv[i + 1], "rb");
        FILE *drat = fopen(argv[i + 2], "rb");
        bool ok = cnf && res && drat && replay(cnf, res, drat, &stats);
        if (cnf)
            fclose(cnf);
        if (res)
            fclose(res);
        if (drat)
            fclose(drat);
        if (!ok) {
            fprintf(stderr, "rejected proof bundle for %s\n", argv[i]);
            return EXIT_FAILURE;
        }
    }
    printf("native replay formulas=%d clauses=%zu resolutions=%zu rup=%zu\n",
           (argc - 1) / 3, stats.inputs, stats.resolutions, stats.additions);
    return EXIT_SUCCESS;
}
