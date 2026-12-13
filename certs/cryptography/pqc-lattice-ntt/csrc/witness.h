#ifndef PQC_WITNESS_H
#define PQC_WITNESS_H

#include <stdint.h>

/*
 * Dense arrays of signed coefficients in ascending degree order. Matrices are
 * row-major. Pack active polynomials contiguously and zero every unused slot.
 * Both verifiers support q = 3329 and q = 8380417. A, t, u, v and syndrome
 * use residues in [0, q). Bit vectors and flags take values 0 or 1.
 *
 * A return value of 0 certifies every reported field, including an accurate
 * report of a decoding failure or an invalid solution. Inspect recovered or
 * accepted for the outcome. Malformed inputs and false claims return -1.
 */

typedef struct {
    int32_t q, rank;             /* Square rank 1 or 2, degree 256. */
    int32_t A[1024], s[512], e[512], r[512], e1[512], e2[256];
    int32_t message[256];
} lwe_instance;

typedef struct {
    int32_t t[512], u[512], v[256], delta[256];  /* Centered delta. */
    int32_t decoded[256], flips[256];
    int32_t norm, adjusted_twice_norm, below_quarter, recovered;
} lwe_claim;

typedef struct {
    int32_t q, n, beta;          /* Two rows, three columns, n = 1 or 256. */
    int32_t A[1536], z[768];     /* Nonnegative beta, signed integer lift z. */
} sis_instance;

typedef struct {
    int32_t syndrome[512];
    int64_t norm;               /* Includes the magnitude of INT32_MIN. */
    int32_t nonzero, within_bound, kernel, accepted;
} sis_claim;

int verify_lwe(const lwe_instance *input, const lwe_claim *claim);
int verify_sis(const sis_instance *input, const sis_claim *claim);

#endif
