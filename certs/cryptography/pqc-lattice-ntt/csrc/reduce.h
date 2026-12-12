#ifndef PQC_REDUCE_H
#define PQC_REDUCE_H

#include <stdint.h>

/*
 * For q = 3329 use R = 2^16, for q = 8380417 use R = 2^32.
 * Success returns zero. Invalid inputs or output pointers return -1
 * and leave all outputs unchanged. Results are canonical in [0, q).
 */

/* -R^2/2 <= x < R^2/2. Output pointers must be distinct. */
int reduce_pair(int32_t q, int64_t x, int32_t *montgomery, int32_t *barrett);

/* Single-correction Montgomery reduction. Requires 0 <= x < qR. */
int bounded_redc(int32_t q, int64_t x, int32_t *result);

#endif
