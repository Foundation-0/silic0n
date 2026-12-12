"""Universal transform identities on the character and monomial bases."""
from itertools import combinations


class Failure(ValueError):
    pass


def check(condition, message):
    if not condition:
        raise Failure(message)


def matrices(n):
    # Bit x of H[a] is one precisely for a negative entry. Bit x of M[s]
    # indicates that the point x is on the coordinate face indexed by s.
    domain = range(1 << n)
    h = [sum(((a & x).bit_count() % 2) << x for x in domain) for a in domain]
    m = [sum(1 << x for x in domain if (x | s) == s) for s in domain]
    return h, m


def certify(n, h, m):
    size = 1 << n
    domain = range(size)
    low = [a for a in domain if a.bit_count() <= 1]
    products = [a ^ b for a, b in combinations(low, 2)]
    check(0 not in products and len(set(products)) == len(products), "low-level pair collision")
    for a in domain:
        check(h[a] == sum(((h[x] >> a) & 1) << x for x in domain), "Walsh symmetry")
        for i in range(n):
            bit = 1 << i
            check(h[a] >> bit & 1 == a >> i & 1, "coordinate eigenvalue")
        d = a.bit_count()
        check(m[a].bit_count() == 1 << d, "coordinate face size")
        composed = 0
        for b in domain:
            # Symmetry makes this both the row and the column product law.
            product = h[a] ^ h[b]
            check(product == h[a ^ b], "character multiplication")
            check(size - 2 * product.bit_count() == size * (a == b), "orthogonality")
            if (m[a] >> b) & 1:
                composed ^= m[b]
            face_sum = (1 << d) - 2 * (h[b] & m[a]).bit_count()
            check(face_sum == ((1 << d) if not a & b else 0), "face restriction")
        check(composed == 1 << a, "Mobius square over F2")

        # For a bent input, the face sign sum is 2^(d-n/2) times a sum
        # of 2^(n-d) signs. Check every possible count of negative terms.
        if n % 2 == 0 and n >= 4 and 2 * d > n:
            terms = 1 << (n - d)
            for negatives in range(terms + 1):
                sign_sum = (terms - 2 * negatives) << (d - n // 2)
                check(((1 << d) - sign_sum) % 4 == 0, "Rothaus face parity")

    for t in range(n + 1):
        # A t-immune input has an integral number k of ones on each
        # codimension-t face. Larger faces contain 2^(t-r) such pieces.
        for r in range(t):
            for k in range((1 << (n - t)) + 1):
                check((k << (t - r)) % 2 == 0, "immune face parity")
        if t <= n - 2:
            check((1 << (n - t - 1)) % 2 == 0, "balanced face parity")
        if t == n - 1:
            check([a for a in domain if a.bit_count() > t] == [size - 1], "parity support")


def main():
    pairs = rejected = 0
    for n in range(2, 9):
        h, m = matrices(n)
        certify(n, h, m)
        pairs += len(h) ** 2
        for table in (h, m):
            table[1] ^= 1 << 2
            try:
                certify(n, h, m)
            except Failure:
                rejected += 1
            else:
                raise RuntimeError("undetected matrix entry change")
            table[1] ^= 1 << 2
    print(f"dimensions=7 basis_pairs={pairs} matrix_faults_rejected={rejected}")


if __name__ == "__main__":
    main()
