/* Count preimages of every observation under every fixed secret. */
#include "check.h"

#include <string.h>

static uint32_t add(uint32_t a, uint32_t b, uint32_t p)
{
    uint32_t sum = a + b;
    return sum < p ? sum : sum - p;
}

/* A zero second node denotes a one-share view. Then b = 0 and v = 0. */
static uint64_t enumerate(uint32_t p, uint32_t x, uint32_t y)
{
    unsigned char seen[257 * 257];
    uint32_t width = y ? p : 1;
    uint32_t xx = x * x % p, yy = y * y % p;
    uint64_t assignments = 0;
    for (uint32_t s = 0; s < p; ++s) {
        memset(seen, 0, p * width);
        uint32_t base_x = s, base_y = y ? s : 0;
        for (uint32_t b = 0; b < width; ++b) {
            /* u = s + a*x + b*x^2, with the same coefficients at y. */
            uint32_t u = base_x, v = base_y;
            for (uint32_t a = 0; a < p; ++a) {
                if (seen[v * p + u]++)
                    return 0;
                ++assignments;
                u = add(u, x, p);
                v = add(v, y, p);
            }
            base_x = add(base_x, xx, p);
            base_y = add(base_y, yy, p);
        }
        if (memchr(seen, 0, p * width))
            return 0;
    }
    return assignments;
}

uint64_t exhaustive(uint64_t p, size_t t, size_t n, const uint64_t *xs)
{
    if ((p != 17 && p != 257) || (t != 2 && t != 3) || n < t || n >= p || !xs)
        return 0;
    for (size_t i = 0; i < n; ++i) {
        if (!xs[i] || xs[i] >= p)
            return 0;
        for (size_t j = 0; j < i; ++j)
            if (xs[i] == xs[j])
                return 0;
    }
    uint64_t count = 0;
    for (size_t i = 0; i < n; ++i) {
        /* Visit the singleton i or pair i with each earlier node. */
        size_t subsets = t == 2 ? 1 : i;
        for (size_t j = 0; j < subsets; ++j) {
            uint64_t checked = enumerate(p, xs[i], t == 2 ? 0 : xs[j]);
            if (!checked)
                return 0;
            count += checked;
        }
    }
    return count;
}
