/* Only a complete sequence of independently verified records has a digest. */
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include "sha256.h"

bool ring_verify(const char *, char *);
bool bell_verify(const char *, char *);
bool group_verify(const char *, char *);
bool tableau_verify(const char *, char *);
void tableau_bench(unsigned);
const char *tableau_backend(void);

static const char *const names[] = {
    "RING_H", "RING_S", "RING_T", "RING_CNOT", "RING_H2", "RING_S4", "RING_HS3",
    "RING_CCZ", "RING_TOFFOLI", "RING_MAGIC", "RING_BORN", "RING_RS5", "RING_RS13", "RING_DRIFT",
    "BELL_FACET", "BELL_GHZ", "BELL_PHI", "BELL_PR", "BELL_SOS", "BELL_SQUARE",
    "GROUP_PAULI2", "GROUP_H", "GROUP_S", "GROUP_CNOT", "GROUP_CZ", "GROUP_SWAP",
    "GROUP_ORDER1", "GROUP_ORDER2",
    "TAB_GHZ3", "TAB_GHZ64", "TAB_CLUSTER16", "TAB_CLUSTER64", "TAB_FIVE", "TAB_STEANE",
    "TAB_SHOR", "TAB_SURFACE", "TAB_BENCH64", "TAB_BENCH256"
};

static bool record(FILE *in, Sha256 *sha, const char *name) {
    static char line[1u << 20];
    size_t len = 0, prefix = strlen(name);
    for (;;) {
        int c = fgetc(in);
        if (len == sizeof line || c == EOF) return false;
        if (c != '\n' && (c < 32 || c > 126 || (c == ' ') != (len == prefix))) return false;
        line[len++] = (char)c;
        if (c == '\n') break;
    }
    if (len < prefix + 3 || memcmp(name,line,prefix)) return false;
    sha_update(sha, (const unsigned char *)line,len);
    line[len-1] = 0;
    char *payload = line + prefix + 1;
    if (!strncmp(name,"RING_",5)) return ring_verify(name,payload);
    if (!strncmp(name,"BELL_",5)) return bell_verify(name,payload);
    if (!strncmp(name,"GROUP_",6)) return group_verify(name,payload);
    return tableau_verify(name,payload);
}

static bool verify(FILE *in, char digest[65]) {
    Sha256 sha;
    sha_init(&sha);
    for (size_t i = 0; i < sizeof names / sizeof names[0]; i++) {
        if (!record(in, &sha, names[i])) {
            fprintf(stderr,"rejected: %s\n",names[i]);
            return false;
        }
    }
    if (fgetc(in) != EOF || ferror(in)) {
        fputs("rejected: trailing bytes or input error\n",stderr);
        return false;
    }
    sha_hex(&sha,digest);
    return true;
}

static int output_status(void) {
    return fflush(stdout) == EOF || ferror(stdout) ? 1 : 0;
}

int main(int argc, char **argv) {
    const char *backend = tableau_backend();
    if (argc == 2 && !strcmp(argv[1],"--backend")) {
        return puts(backend) == EOF ? 1 : output_status();
    }
    if (!strcmp(backend,"unsupported")) {
        fputs("rejected: unsupported tableau backend\n",stderr);
        return 1;
    }
    if (argc == 3 && !strcmp(argv[1],"--bench") &&
        (!strcmp(argv[2],"64") || !strcmp(argv[2],"256"))) {
        tableau_bench(!strcmp(argv[2],"64") ? 64 : 256);
        return output_status();
    }
    if (argc != 2) {
        fputs("expected a certificate path, --backend or --bench {64,256}\n", stderr);
        return 1;
    }
    FILE *in = fopen(argv[1],"rb");
    if (!in) {
        perror("rejected");
        return 1;
    }
    char digest[65];
    bool ok = verify(in,digest);
    if (fclose(in) || !ok) return 1;
    return puts(digest) == EOF ? 1 : output_status();
}
