#ifndef SAT_ENGINE_H
#define SAT_ENGINE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* Bit i denotes variable i+1. A clause is the disjunction of both masks. */
typedef struct { const uint64_t *pos, *neg; } Clauses;
typedef enum { SCALAR, AVX2, AVX512F, BACKENDS } Backend;

bool available(Backend b);
const char *backend_name(Backend b);
Backend fastest(void);

/* Select an available backend. All arrays have n entries, without padding.
   Output arrays must be disjoint from all inputs.
   evaluate returns the mask of variables satisfying each clause.
   subsumes returns 1 iff every signed literal of a occurs in c, else 0.
   pivots returns all variables occurring with opposite signs in a and c. */
void evaluate(Backend b, Clauses db, size_t n, const uint64_t *models, uint64_t *out);
void subsumes(Backend b, Clauses a, Clauses c, size_t n, uint64_t *out);
void pivots(Backend b, Clauses a, Clauses c, size_t n, uint64_t *out);

/* Synchronous unit propagation. Return the accumulated assignment at
   saturation or after the first conflicting round, including forced bits
   of both polarities if two clauses disagree. */
typedef struct {
    uint64_t yes, no;
    bool conflict;
} Closure;
Closure propagate(Backend b, Clauses db, size_t n, uint64_t yes, uint64_t no);
/* Return true iff assuming the negation of (pos, neg) leads to conflict. */
bool rup(Backend b, Clauses db, size_t n, uint64_t pos, uint64_t neg);

#endif
