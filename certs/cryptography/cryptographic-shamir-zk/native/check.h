#ifndef CHECK_H
#define CHECK_H

#include <stddef.h>
#include <stdint.h>

int replay(void);
uint64_t exhaustive(uint64_t p, size_t t, size_t n, const uint64_t *xs);

#endif
