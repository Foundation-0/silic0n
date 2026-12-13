"""Exact Schnorr equations over a validated pair of primes p, q."""

from collections import Counter, defaultdict
from itertools import combinations


def _require(condition, reason):
    if not condition:
        raise ValueError(reason)


def _scalar(value, q):
    return type(value) is int and 0 <= value < q


class _Relation:
    """The public statement contains no witness or prover randomness."""

    def __init__(self, p, q, g, h):
        _require(1 < q < p and (p - 1) % q == 0, "invalid subgroup order")
        self.p, self.q, self.g, self.h = p, q, g, h
        # Since q is prime, every nonidentity member has order exactly q.
        _require(self.member(g) and g != 1, "invalid generator")
        _require(self.member(h), "invalid statement")

    def member(self, value):
        return (type(value) is int and 0 < value < self.p
                and pow(value, self.q, self.p) == 1)

    def accepts(self, transcript):
        a, e, z = transcript
        return (_scalar(e, self.q) and _scalar(z, self.q) and self.member(a)
                and pow(self.g, z, self.p) == a * pow(self.h, e, self.p) % self.p)

    def simulate(self, e, z):
        a = pow(self.g, z, self.p) * pow(self.h, -e, self.p) % self.p
        return a, e, z

    def extract(self, first, second):
        _require(self.accepts(first) and self.accepts(second), "rejecting fork")
        a1, e1, z1 = first
        a2, e2, z2 = second
        _require(a1 == a2 and e1 != e2, "need one commitment and distinct challenges")
        # Dividing the verification equations cancels a. The inverse exists in F_q.
        x = (z1 - z2) * pow(e1 - e2, -1, self.q) % self.q
        _require(pow(self.g, x, self.p) == self.h, "extracted witness mismatch")
        return x


def _enumerate(p, q, g):
    """Compare transcript multiplicities for every statement, including h = 1."""
    transcripts = forks = 0
    for x in range(q):
        relation = _Relation(p, q, g, pow(g, x, p))
        real = Counter((pow(g, k, p), e, (k + e * x) % q)
                       for k in range(q) for e in range(q))
        simulated = Counter(relation.simulate(e, z)
                            for e in range(q) for z in range(q))
        _require(len(real) == q * q and real == simulated, "transcript distributions")
        # For fixed e,z the equation determines exactly one a. Grouping the
        # simulator's complete image therefore covers every accepting fork.
        by_commitment = defaultdict(list)
        for triple in simulated:
            _require(relation.accepts(triple), "invalid simulated transcript")
            by_commitment[triple[0]].append(triple)
        transcripts += len(simulated)
        _require(len(by_commitment) == q, "incomplete commitment space")
        for group in by_commitment.values():
            _require(len(group) == q, "incomplete challenge space")
            for first, second in combinations(group, 2):
                _require(relation.extract(first, second) == x, "fork mismatch")
                forks += 1
    _require(forks == q**3 * (q - 1) // 2, "fork count")
    return transcripts, forks


def verify(row):
    """Check a certificate after schema validation and primality checks."""
    p, q, g, h = row["p"], row["q"], row["g"], row["h"]
    relation = _Relation(p, q, g, h)
    for name in ("x", "k", "e1", "e2", "sim_e", "shift"):
        _require(_scalar(row[name], q) and row[name] != 0, f"degenerate {name}")
    x, k, a = row["x"], row["k"], row["a"]
    _require(pow(g, x, p) == h and pow(g, k, p) == a, "statement or commitment")
    first = a, row["e1"], row["z1"]
    second = a, row["e2"], row["z2"]
    for triple in (first, second):
        _, e, z = triple
        _require(z == (k + e * x) % q and relation.accepts(triple), "completeness")
        _require(relation.simulate(e, z) == triple, "honest transcript image")

    # The fork extractor receives only public transcripts, even on nonce reuse.
    recovered = relation.extract(first, second)
    _require(recovered == row["extracted"] == x, "nonce reuse witness")
    _require(relation.extract(second, first) == x, "reversed fork")

    # At fixed e the map k -> z is translation by e*x, a permutation of F_q.
    # Its inverse sends the simulator's uniform response to a uniform nonce.
    e, z = row["sim_e"], row["sim_z"]
    simulated = row["sim_a"], e, z
    _require(relation.accepts(simulated) and relation.simulate(e, z) == simulated,
             "chosen challenge")
    _require(pow(g, (z - e * x) % q, p) == simulated[0], "inverse translation")

    # A fixed zero challenge removes h. A fixed challenge also permits
    # shifting the response and commitment together after the fact.
    zero = row["zero_a"], 0, row["zero_z"]
    _require(relation.accepts(zero) and _Relation(p, q, g, 1).accepts(zero),
             "zero challenge")
    shift = row["shift"]
    shifted = row["shift_a"], row["e1"], row["shift_z"]
    _require(shifted[0] == a * pow(g, shift, p) % p
             and shifted[2] == (first[2] + shift) % q and relation.accepts(shifted),
             "shifted transcript")

    transcripts, forks = _enumerate(p, q, g) if q <= 41 else (0, 0)
    return {"schnorr_rows": 1, "honest_transcripts": 2, "simulator_examples": 1,
            "nonce_reuse": 1, "zero_challenge": 1, "shifted_transcripts": 1,
            "exhaustive_transcripts": transcripts, "exhaustive_forks": forks}


def tests():
    """Reject malformed statements, noncanonical encodings and invalid forks."""
    relation = _Relation(23, 11, 2, 8)
    first, second, other = (16, 2, 10), (16, 5, 8), (9, 5, 9)
    _require(relation.extract(first, second) == 3 and relation.accepts(other),
             "fork test setup")
    invalid = [(0, 2, 10), (22, 2, 10), (39, 2, 10), (16, -9, 10),
               (16, 13, 10), (16, 2, -1), (16, 2, 21), (16, 2, 9),
               (16, 3, 10), (9, 2, 10), (1, False, 0), (2, 0, True)]
    for triple in invalid:
        _require(not relation.accepts(triple), "accepted mutated transcript")
    bad_groups = [(23, 7, 2, 8), (23, 11, 1, 8), (23, 11, 22, 8),
                  (23, 11, 2, 22), (23, 11, 2, 0), (23, 11, 2, 31)]
    for params in bad_groups:
        try:
            _Relation(*params)
        except ValueError:
            continue
        raise ValueError("accepted mutated subgroup or statement")
    bad_forks = [(first, first), (first, other), ((16, 2, 9), second),
                 (first, (16, 5, 9)), (first, (16, 13, 10))]
    for pair in bad_forks:
        try:
            relation.extract(*pair)
        except ValueError:
            continue
        raise ValueError("accepted invalid fork")
    return len(invalid) + len(bad_groups) + len(bad_forks)
