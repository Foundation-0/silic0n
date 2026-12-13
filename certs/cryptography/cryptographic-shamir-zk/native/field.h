#ifndef FIELD_H
#define FIELD_H

#include <stddef.h>
#include <stdint.h>

#define M31 UINT64_C(2147483647)

/* Return 1 on success. Require distinct nonzero canonical nodes.
   The caller supplies d slots in w, disjoint from nodes. */
int weights_at_zero(const uint64_t *nodes, size_t d, uint64_t *w);

/* These arithmetic kernels take canonical residues in [0, M31). Inputs
   must be validated by the caller. Each output has n entries and must
   be disjoint from every other array. d >= 1 counts terms, constant first. */
struct engine {
    const char *name;
    void (*horner)(size_t n, size_t d, const uint64_t *coeff, const uint64_t *x,
                   uint64_t *out);
    /* weights[j] multiplies shares[j*n+i] for reconstruction i. */
    void (*lagrange)(size_t n, size_t d, const uint64_t *weights,
                     const uint64_t *shares, uint64_t *out);
    /* Output is sum_j coeff[j]*x[i]^j - y[i]. */
    void (*vandermonde)(size_t n, size_t d, const uint64_t *coeff,
                        const uint64_t *x, const uint64_t *y, uint64_t *out);
    /* Outputs are a+b-sum and a*b-product, modulo M31. */
    void (*bgw)(size_t n, const uint64_t *a, const uint64_t *b,
                const uint64_t *sum, const uint64_t *product,
                uint64_t *sum_res, uint64_t *product_res);
};

/* 0 scalar, 1 AVX2, 2 AVX-512F. NULL if unavailable. */
const struct engine *engine_at(size_t index);
const struct engine *engine_best(void);

#endif
