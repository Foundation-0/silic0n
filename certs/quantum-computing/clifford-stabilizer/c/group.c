/* Two-qubit letters packed as rrzzxx. Clifford frames fit in 24 bits. */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static unsigned parity(unsigned pair) {
    return (pair ^ (pair >> 1)) & 1;
}

static unsigned product(unsigned p, unsigned q) {
    unsigned sign = parity((p >> 2) & q & 3);
    return ((p ^ q) & 15) | (((p & 48) + (q & 48) + sign * 32) & 48);
}

static unsigned symp(unsigned p, unsigned q) {
    return parity((((p >> 2) & q) ^ (p & (q >> 2))) & 3);
}

static bool pauli2(const char *s) {
    if (strlen(s) != 768) return false;
    for (unsigned a = 0; a < 16; a++) {
        for (unsigned b = 0; b < 16; b++) {
            unsigned ab = product(a,b), comm = symp(a,b);
            if (*s++ != "0123456789abcdef"[ab & 15] ||
                *s++ != (char)('0' + (ab >> 4)) ||
                *s++ != (char)('0' + comm) || (ab ^ product(b,a)) != 32 * comm)
                return false;
            for (unsigned c = 0; c < 16; c++)
                if (product(ab,c) != product(a,product(b,c))) return false;
        }
    }
    return true;
}

enum gate { H0, S0, H1, S1, CX, CZ, SWAP };
static unsigned conjugate(enum gate g, unsigned p) {
    unsigned x = p & 3, z = (p >> 2) & 3, r = p >> 4;
    unsigned mask = (g == H1 || g == S1) ? 2 : 1;
    switch (g) {
    case H0: case H1: {
        unsigned diff = (x ^ z) & mask;
        if (x & z & mask) r += 2;
        x ^= diff;
        z ^= diff;
        break;
    }
    case S0: case S1:
        r += (x & mask) != 0;
        z ^= x & mask;
        break;
    case CX:
        x ^= (x & 1) << 1;
        z ^= z >> 1;
        break;
    case CZ:
        if (x == 3) r += 2;
        z ^= ((x & 1) << 1) | (x >> 1);
        break;
    case SWAP:
        x = (x >> 1) | ((x & 1) << 1);
        z = (z >> 1) | ((z & 1) << 1);
        break;
    }
    return x | (z << 2) | ((r & 3) << 4);
}

static unsigned basis(unsigned n, unsigned k) {
    return k < n ? 1u << k : 4u << (k - n);
}

static bool generator(enum gate g, const char *s) {
    unsigned n = g < CX ? 1 : 2;
    if (strlen(s) != 8*n - 1) return false;
    unsigned cols[4];
    for (unsigned j = 0; j < 2*n; ++j) {
        if (j && *s++ != ',') return false;
        for (unsigned i = 0; i < 3; i++)
            if (s[i] < '0' || s[i] > '3') return false;
        unsigned p = (s[0]-'0') + 4*(s[1]-'0') + 16*(s[2]-'0');
        s += 3;
        if (product(p,p) != 0) return false;
        cols[j] = p;
        for (unsigned i = 0; i < j; ++i)
            if (symp(cols[i],p) != (j - i == n)) return false;
        if (p != conjugate(g,basis(n,j))) return false;
    }
    return true;
}

/* 4 images of 6 bits each. The queue limit is the mathematical upper
   bound. The frontier ends are recorded to certify shortest-word counts. */
static unsigned char visited[1u << 21];
static uint32_t queue[11520];

static bool orbit(unsigned n, unsigned limit, bool phases, const char **s) {
    unsigned sub[7][64];
    unsigned ng = n == 1 ? 2 : 7;
    for (unsigned g = 0; g < ng; g++)
        for (unsigned j = 0; j < 64; j++)
            sub[g][j] = conjugate((enum gate)g,j) & (phases ? 63 : 15);
    memset(visited, 0, sizeof visited);
    unsigned start = 0;
    for (unsigned k = 0; k < 2*n; ++k) start |= basis(n,k) << (6*k);
    queue[0] = start;
    visited[start >> 3] = (unsigned char)(1u << (start & 7));
    unsigned head = 0, tail = 1;
    char buf[32];
    int len = snprintf(buf, sizeof buf, "%u/", limit);
    if (len <= 0 || strncmp(*s,buf,(size_t)len)) return false;
    *s += len;
    while (head < tail) {
        unsigned stop = tail;
        len = snprintf(buf, sizeof buf, "%s%u", head ? "," : "", stop - head);
        if (len <= 0 || strncmp(*s,buf,(size_t)len)) return false;
        *s += len;
        while (head < stop) {
            uint32_t cur = queue[head++];
            for (unsigned g = 0; g < ng; g++) {
                unsigned next = 0;
                for (unsigned k = 0; k < 12*n; k += 6)
                    next |= sub[g][(cur >> k) & 63] << k;
                unsigned flag = 1u << (next & 7);
                if (visited[next >> 3] & flag) continue;
                if (tail >= limit) return false;
                visited[next >> 3] |= flag;
                queue[tail++] = next;
            }
        }
    }
    return tail == limit;
}

bool group_verify(const char *name, char *payload) {
    if (!strcmp(name,"GROUP_PAULI2")) return pauli2(payload);
    if (!strcmp(name,"GROUP_H")) return generator(H0,payload);
    if (!strcmp(name,"GROUP_S")) return generator(S0,payload);
    if (!strcmp(name,"GROUP_CNOT")) return generator(CX,payload);
    if (!strcmp(name,"GROUP_CZ")) return generator(CZ,payload);
    if (!strcmp(name,"GROUP_SWAP")) return generator(SWAP,payload);
    unsigned n;
    if (!strcmp(name,"GROUP_ORDER1")) n = 1;
    else if (!strcmp(name,"GROUP_ORDER2")) n = 2;
    else return false;
    unsigned upper = n == 1 ? 6 : 720;
    const char *s = payload;
    return orbit(n,upper,false,&s) && *s++ == '|' &&
           orbit(n,upper << (2*n),true,&s) && *s == 0;
}
