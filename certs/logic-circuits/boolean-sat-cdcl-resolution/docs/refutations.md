# Refutation formats and checks

## Two proofs of the same CNF

A JSONL record has fields `id`, `vars`, `cnf`, `meta`, `resolution` and
`rup`. A literal is a nonzero signed variable index, starting at 1.
A clause lists its literals in strictly increasing order of absolute
index. Thus duplicates and complementary literals in a clause are invalid.
The empty list denotes false.

The ASCII export for each instance uses decimal integers, one space
between tokens and one LF per line. Zero terminates a clause. The C
verifier accepts 1 to 64 variables and reads three files in order.

1. The `.cnf` file has a DIMACS header `p cnf V M` and exactly M clause
   lines, without comments.
2. The `.res` file has one line `left right pivot literals... 0` per
   resolution step. Input clause indices are 0 through M−1. Step j, starting
   at zero, has index M+j. Its two parent indices must be smaller.
3. The `.drat` file lists clause additions, ending in a line containing
   just `0`. This profile supports the RUP subset of DRAT. The checkers
   reject deletions and require a unit conflict for every addition.
   General RAT inferences are outside this profile.

The Python verifier checks the ASCII exports byte for byte against the
validated records. The native verifier parses the three streams directly.

## Resolution

For parents A, B and signed pivot $p$, the checker requires

$$
\{x\in A : -x\in B\}=\{p\},\qquad
C=(A\setminus\{p\})\cup(B\setminus\{-p\}).
$$

An assignment falsifying C would need p true to satisfy A and false to
satisfy B. Thus every common model of A and B satisfies C. Induction
over the indices proves each clause follows from the inputs. The final
empty clause excludes every model.

The unique-pivot rule excludes tautological resolvents. For example,
resolving $(x\lor y)$ and $(\neg x\lor\neg y)$ on x leaves
$y\lor\neg y$. Removing both complementary pairs would produce a false
refutation of a satisfiable formula.

The generator resolves a conflict with recorded unit reasons in reverse
trail order. At a positive decision level it stops when one literal from
that level remains and backjumps to the highest remaining lower level.
At level zero it resolves to the empty clause. It prunes derived nodes
outside the ancestry of that clause. The Python checker verifies this
pruning. Step counts count nodes, including repeated clause values.

## Reverse unit propagation

For each proposed clause C, assume the negation of every literal in C.
Use only input clauses and earlier RUP additions. A unit in a residual
clause is forced in every model extending the current assumptions. An
empty residual clause proves inconsistency, so the previous database
entails C. Append C only after this check. The last step assumes nothing
and must reach a conflict. Neither checker uses resolution lemmas as
extra premises for RUP.

The Python verifier accumulates false literals until a conflict or a fixed
point. A separate oracle checks every combination of a database and a
candidate over the nine canonical two-variable clauses, including the
empty clause. Once a unit is assigned, at most one variable remains, so
model enumeration decides whether propagation must reach a conflict.
Without an initial unit or an empty clause there is no propagation step.
This accounts for all $2^9\cdot9=4608$ tests.

The native verifier tracks true and false masks. In each round all lanes
use the same assignment. A live clause with zero free variables conflicts.
With one free variable it contributes a forced bit to the corresponding
polarity. The checker combines these bits across lanes, detects opposite
requirements and repeats until conflict or saturation. A consistent
nonterminal round sets at least one new bit.

## Formula identities

### Pigeonhole principle

For $n+1$ pigeons and $n$ holes, variable $pn+h$ assigns zero-based pigeon
$p$ to one-based hole $h$. Each pigeon has one positive clause requiring
at least one hole. Each hole has a negative binary clause for each pair
of pigeons. The input count is $(n+1)+n\binom{n+1}{2}$. A satisfying
assignment would allow choosing a distinct hole for every pigeon,
which is impossible.

Delete any one pigeon. The remaining n pigeons must use all n holes,
one each. The verifier disables the deleted pigeon's positive clause and
sets all its variables false. It enumerates the full Boolean model set
and checks equality with the listed placements, where 0 denotes omission.

| Holes | Models per deletion | All deletion witnesses | Partial injections |
| ---: | ---: | ---: | ---: |
| 1 | 1 | 2 | 3 |
| 2 | 2 | 6 | 13 |
| 3 | 6 | 24 | 73 |
| 4 | 24 | 120 | 501 |

Every partial injection of up to n pigeons extends to a placement of n
pigeons. There are enough unused holes for the additional pigeons. The
checker projects every listed witness onto every subset of pigeons and
compares the resulting set against all vectors in $\{0,\ldots,n\}^{n+1}$
with distinct nonzero entries. The count includes the empty placement.
A placement with a collision already violates a negative clause.

### Tseitin and 3-XOR

An edge variable occurs at each endpoint. Each vertex equation says that
the XOR of its incident bits is its charge. Vertex 0 has charge one and
all others have charge zero. The checker reconstructs the cycle or
complete graph, groups clauses by incident variables and evaluates every
local valuation. Exactly one clause excludes each wrong-parity valuation
and every right-parity valuation satisfies all clauses in the group.

Adding the equations over $\mathbb F_2$ cancels every edge twice and gives
$0=1$. The six-row 3-XOR system in [proofs.jsonl](../data/proofs.jsonl)
has eight variables. One occurs four times and all others occur twice.
The checker verifies both the vanishing column parities and the odd charge
sum directly, in addition to the two clausal proofs.

### Hash-ordered 3-CNFs

Enumerate the eight signs of each three-variable subset in increasing
variable order. Rank clauses by the SHA-256 digest of the ASCII string
`id:a,b,c` with signed decimal literals. The IDs `random3a` and `random3b`
give UNSAT prefixes of 39 and 56 clauses on 8 and 10 variables respectively.
The verifier checks the ordering and finds a model for each prefix
shortened by one clause. These thresholds refer to those fixed orders.
