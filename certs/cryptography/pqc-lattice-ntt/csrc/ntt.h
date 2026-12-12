#ifndef LATTICE_NTT_H
#define LATTICE_NTT_H

#include <stddef.h>
#include <stdint.h>

enum ntt_isa { NTT_SCALAR, NTT_AVX2, NTT_AVX512F };
enum ntt_op { NTT_FORWARD, NTT_INVERSE, NTT_BASEMUL, NTT_PRODUCT };

/* Returns 1 if the binary and the running CPU support this path. */
int ntt_supported(int isa);

/*
 * Rows are contiguous arrays of 256 signed coefficients, in natural
 * order for polynomials and bit-reversed factor order for transforms.
 * q must be 3329 or 8380417. All outputs are in [0, q). Binary operations
 * require b. Exact in-place writes to either input are allowed. Other
 * overlapping buffers are unsupported. With count zero, pointers may be null.
 * Returns 0 on success, -1 for invalid arguments or unavailable paths.
 */
int ntt_batch(int q, int isa, int op, size_t count, const int32_t *a,
              const int32_t *b, int32_t *out);

#endif
