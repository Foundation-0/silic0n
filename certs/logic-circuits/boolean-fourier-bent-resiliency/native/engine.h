#ifndef BOOLEAN_FWHT_ENGINE_H
#define BOOLEAN_FWHT_ENGINE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct {
    int64_t energy, peak, weighted;
    bool bent;
} metrics;

/* len = 2^n, 2 <= n <= 16. No extra alignment is required.
 * fwht takes signs or their unscaled spectrum, anf takes bits.
 * measure takes a spectrum (|W| <= len) and weights[i] = popcount(i).
 */
typedef struct {
    const char *name;
    void (*fwht)(int64_t *a, size_t len);
    void (*anf)(int64_t *a, size_t len);
    metrics (*measure)(const int64_t *spectrum, const int64_t *weights, size_t len);
} engine;

/* Fill a caller-owned array of three pointers. Scalar first, best ISA last. */
size_t engines(const engine **out);

#endif
