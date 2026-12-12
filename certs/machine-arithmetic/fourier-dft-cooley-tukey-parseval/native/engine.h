#ifndef NTT_ENGINE_H
#define NTT_ENGINE_H

#include <stddef.h>
#include <stdint.h>

/* Contiguous lanes hold independent transforms at the same sample index. */
enum { LANES = 32, LIMIT = 256, ENGINES = 3 };
typedef struct {
    uint32_t p, neg_inverse, r_squared;
} field;

/* The stage applies a length 2h DFT merge to each block in place.
   Products take ordinary residues. The count must be a multiple of LANES. */
typedef struct {
    const char *name;
    void (*stage)(uint32_t *a, unsigned n, unsigned h,
                  const uint32_t *twiddles, field f);
    void (*products)(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                     size_t count, field f);
    void (*barrett)(uint32_t *dst, const uint32_t *a, const uint32_t *b,
                    const uint32_t *quotient, size_t count, uint32_t p);
} kernel;

size_t available(const kernel **list);

#endif
