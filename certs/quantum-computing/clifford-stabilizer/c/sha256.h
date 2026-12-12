#ifndef CERT_SHA256_H
#define CERT_SHA256_H
#include <stdint.h>
#include <stddef.h>

typedef struct {
    uint32_t h[8];
    uint64_t bytes;
    unsigned char block[64];
} Sha256;

void sha_init(Sha256 *s);
void sha_update(Sha256 *s, const unsigned char *data, size_t size);
void sha_hex(Sha256 *s, char out[65]);
#endif
