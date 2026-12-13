/* Exercise the checked C internals without making them public library APIs. */
#include <stdio.h>
#include "../c/ring.c"
#include "../c/sha256.h"

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "boundary check failed at line %d\n", __LINE__); \
        return 1; \
    } \
} while (0)

int main(void) {
    const Int hi = ((Int)1 << 126) + (((Int)1 << 126) - 1);
    const Int lo = -hi - 1;
    const Elem high = number(hi), low = number(lo), minus = number(-1);
    CHECK(same(add(number(hi-1), one), high));
    CHECK(same(add(number(lo+1), minus), low));
    CHECK(add(high, one).k > MAX_EXP);
    CHECK(add(low, minus).k > MAX_EXP);
    CHECK(same(negative(high), number(-hi)));
    CHECK(negative(low).k > MAX_EXP);
    CHECK(conjugate((Elem){0, lo, 0, 0, 0}).k > MAX_EXP);
    CHECK(same(mul(low, one), low));
    CHECK(same(mul(high, minus), number(-hi)));
    CHECK(mul(low, minus).k > MAX_EXP);
    CHECK(mul(high, number(2)).k > MAX_EXP);
    CHECK(mul((Elem){hi, 1, 0, 0, 0}, (Elem){1, 0, 0, -1, 0}).k > MAX_EXP);
    CHECK(norm((Elem){INT64_MAX, INT64_MAX, INT64_MAX, INT64_MAX, 0}).k > MAX_EXP);
    CHECK(!positive((Elem){hi, -1, 0, 1, 0}));
    CHECK(!positive((Elem){-1, hi, 0, -hi, 0}));
    CHECK(!positive((Elem){0, lo, 0, 0, 0}));

    const Elem tiny = {1, 0, 0, 0, MAX_EXP};
    const Elem factor = {1, 0, 0, 0, 63};
    CHECK(same(mul(factor, factor), tiny));
    CHECK(mul(tiny, factor).k > MAX_EXP);
    CHECK(same(add(one, tiny), (Elem){((Int)1 << 126) + 1, 0, 0, 0, MAX_EXP}));
    CHECK(add(number(2), tiny).k > MAX_EXP);
    CHECK(add(invalid, zero).k > MAX_EXP);
    CHECK(mul(zero, invalid).k > MAX_EXP);
    CHECK(!same(invalid, invalid));

    Matrix m;
    CHECK(parse_matrix("9223372036854775807,-9223372036854775807,0,0,63", &m, 1, false));
    CHECK(same(m.v[0][0], (Elem){INT64_MAX, -INT64_MAX, 0, 0, 63}));
    CHECK(parse_matrix("1,-2,63", &m, 1, true));
    CHECK(same(m.v[0][0], (Elem){1, -2, 0, 2, 63}));
    const char *bad[] = {
        "9223372036854775808,0,0,0,0", "-9223372036854775808,0,0,0,0",
        "1,0,0,0,64", "1,0,0,0,-1", "0,0,0,0,1", "2,0,0,0,1", "1,0,0,0,00",
        "-0,0,0,0,0", "1,0,0,0,0;", "+1,0,0,0,0", "1,0,0,0,", "", "1,0,0,0", NULL
    };
    for (unsigned i = 0; bad[i]; ++i) CHECK(!parse_matrix(bad[i], &m, 1, false));
    /* Incremental SHA-256 on byte prefixes, covering both padding cases. */
    Sha256 state;
    sha_init(&state);
    for (unsigned n = 0; n <= 128; ++n) {
        char output[65];
        Sha256 prefix = state;
        sha_hex(&prefix, output);
        CHECK(puts(output) != EOF);
        unsigned char next = (unsigned char)n;
        sha_update(&state, &next, 1);
    }
    CHECK(fflush(stdout) == 0);
    return 0;
}
