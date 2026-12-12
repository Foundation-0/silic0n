#include "witness.h"

#include <stddef.h>

enum { N = 256 };

static int valid_q(int32_t q) {
    return q == 3329 || q == 8380417;
}

static int32_t canonical(int64_t x, int32_t q) {
    int32_t r = (int32_t)(x % q);
    return r < 0 ? r + q : r;
}

static int valid_matrix(const int32_t *a, int used, int32_t q) {
    for (int i = 0; i < used; ++i)
        if (a[i] < 0 || a[i] >= q)
            return 0;
    return 1;
}

static int padded(const int32_t *a, int used, int size) {
    for (int i = used; i < size; ++i)
        if (a[i] != 0)
            return 0;
    return 1;
}

/*
 * Add sign * a * b in Z[X]/(X^n+1) after reducing each operand. Even for
 * full-width signed inputs, the largest accumulator is bounded by
 * 4 * 256 * (8380417 - 1)^2 + 2^31 + 8380417 < 2^57.
 */
static void add_product(int64_t *out, const int32_t *a, const int32_t *b,
                        int n, int32_t q, int sign) {
    int32_t reduced[N];
    for (int j = 0; j < n; ++j)
        reduced[j] = b[j] % q;
    for (int i = 0; i < n; ++i) {
        int64_t x = sign * (a[i] % q);
        if (x == 0)
            continue;
        for (int j = 0; j < n - i; ++j)
            out[i + j] += x * reduced[j];
        for (int j = n - i; j < n; ++j)
            out[i + j - n] -= x * reduced[j];
    }
}

static int check_vectors(const lwe_instance *p, const lwe_claim *c) {
    int d = p->rank;
    if (!valid_matrix(p->A, d * d * N, p->q) || !padded(p->A, d * d * N, 4 * N))
        return -1;
    const int32_t *vectors[] = {p->s, p->e, p->r, p->e1, c->t, c->u};
    for (size_t j = 0; j < sizeof vectors / sizeof vectors[0]; ++j)
        if (!padded(vectors[j], d * N, 2 * N))
            return -1;
    for (int i = 0; i < d; ++i) {
        int64_t t[N] = {0}, u[N] = {0};
        for (int j = 0; j < d; ++j) {
            add_product(t, p->A + (i * d + j) * N, p->s + j * N, N, p->q, 1);
            add_product(u, p->A + (j * d + i) * N, p->r + j * N, N, p->q, 1);
        }
        for (int j = 0; j < N; ++j) {
            int k = i * N + j;
            if (canonical(t[j] + p->e[k], p->q) != c->t[k] ||
                canonical(u[j] + p->e1[k], p->q) != c->u[k])
                return -1;
        }
    }
    return 0;
}

int verify_lwe(const lwe_instance *p, const lwe_claim *c) {
    if (!p || !c || !valid_q(p->q) || (p->rank != 1 && p->rank != 2))
        return -1;
    if (check_vectors(p, c) != 0)
        return -1;

    int32_t q = p->q;
    int64_t tr[N] = {0}, su[N] = {0}, noise[N] = {0};
    for (int j = 0; j < p->rank * N; j += N) {
        add_product(tr, c->t + j, p->r + j, N, q, 1);
        add_product(su, p->s + j, c->u + j, N, q, 1);
        add_product(noise, p->e + j, p->r + j, N, q, 1);
        add_product(noise, p->s + j, p->e1 + j, N, q, -1);
    }

    int32_t norm = 0, adjusted = 0;
    for (int j = 0; j < N; ++j) {
        int32_t bit = p->message[j];
        if (bit != 0 && bit != 1)
            return -1;
        int32_t encoded = bit * ((q + 1) / 2);
        int32_t v = canonical(tr[j] + p->e2[j] + encoded, q);
        int32_t w = canonical(v - su[j], q);
        int32_t delta = canonical(noise[j] + p->e2[j] + q / 2, q) - q / 2;
        if (v != c->v[j] || delta != c->delta[j] || canonical(delta + encoded, q) != w)
            return -1;

        int32_t decoded = ((2 * w + q / 2) / q) % 2;
        int32_t flip = decoded ^ bit;
        int32_t x = delta < 0 ? -delta : delta;
        int32_t y = 2 * delta + bit;
        if (y < 0)
            y = -y;
        if (x > norm)
            norm = x;
        if (y > adjusted)
            adjusted = y;
        if (decoded != c->decoded[j] || flip != c->flips[j] || flip != (2 * y >= q))
            return -1;
    }
    if (c->norm != norm || c->adjusted_twice_norm != adjusted ||
        c->below_quarter != (4 * norm < q) || c->recovered != (2 * adjusted < q))
        return -1;
    return 0;
}

int verify_sis(const sis_instance *p, const sis_claim *c) {
    if (!p || !c || !valid_q(p->q) || (p->n != 1 && p->n != N) || p->beta < 0)
        return -1;
    int n = p->n;
    if (!valid_matrix(p->A, 6 * n, p->q) || !padded(p->A, 6 * n, 6 * N) ||
        !padded(p->z, 3 * n, 3 * N) || !padded(c->syndrome, 2 * n, 2 * N))
        return -1;
    int64_t norm = 0;
    for (int j = 0; j < 3 * n; ++j) {
        int64_t z = p->z[j];
        int64_t x = z < 0 ? -z : z;
        if (x > norm)
            norm = x;
    }
    int kernel = 1;
    for (int i = 0; i < 2; ++i) {
        int64_t acc[N] = {0};
        for (int j = 0; j < 3; ++j)
            add_product(acc, p->A + (3 * i + j) * n, p->z + j * n, n, p->q, 1);
        for (int j = 0; j < n; ++j) {
            int32_t value = canonical(acc[j], p->q);
            if (value != c->syndrome[i * n + j])
                return -1;
            if (value != 0)
                kernel = 0;
        }
    }
    if (c->norm != norm || c->nonzero != (norm != 0) ||
        c->within_bound != (norm <= p->beta) || c->kernel != kernel ||
        c->accepted != (kernel && norm > 0 && norm <= p->beta))
        return -1;
    return 0;
}
