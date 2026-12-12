#ifndef MODULAR_KERNELS_H
#define MODULAR_KERNELS_H

#include <stddef.h>
#include <stdint.h>

/* Callers supply the constants needed by the chosen operation. Here
 * R = 2^32, 2 <= n < R and k is the bit length of n. */
typedef struct {
    uint32_t n;
    uint32_t nprime;     /* -1/n mod R, for odd n */
    uint64_t mu;         /* floor(R^2 / n) */
    uint64_t scaled_mu;  /* floor(2^(2k) / n) times 2^(63-k), see below */
    unsigned shift;      /* k - 1. For powers of two use k - 2 and halve scaled_mu. */
} params;

/* Arrays contain count words each. For x = a[i] * b[i] the contracts are
 * mont     x < R*n, n odd              out[i] = x/R mod n
 * barrett  any product                 out[i] = x mod n
 * limb     x < 2^(2k)                  out[i] = x mod n
 * All results are canonical. */
typedef void kernel_fn(const params *p, const uint32_t *a, const uint32_t *b,
                       uint32_t *out, size_t count);
typedef kernel_fn *kernel;

kernel_fn scalar_mont, scalar_barrett, scalar_limb;
kernel_fn avx2_mont, avx2_barrett, avx2_limb;
kernel_fn avx512_mont, avx512_barrett, avx512_limb;

#endif
