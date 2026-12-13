# Exact prime-field certificates for Shamir, BGW and Schnorr

Shares at $t$ distinct nonzero nodes determine a polynomial of degree at most $t-1$. One fewer share leaves every secret possible. Pointwise multiplication raises the degree bound to $2t-2$, which changes the reconstruction threshold. The certificates check these statements and the Schnorr verification equation with integer arithmetic.

All values are public test data. The code makes no constant-time guarantee. The groups are small enough for arithmetic experiments and unsuitable for deployment.

## Reproduce the checks

Run on Linux with Make, Python 3.10 or later (standard library) and a C11 compiler supporting the target attributes and sanitizer flags in the Makefile.

```sh
make check
```

The target sets `OMP_NUM_THREADS=1`, regenerates the fixture bytes in memory, checks `SHA256SUMS`, and runs `verify.py` under `-I -B`, `-I -O -B` and `-I -B -W error`. It builds the native verifier with strict warnings, repeats the native tests under ASan and UBSan, tests source mutations and runs the benchmark. Unsupported SIMD paths are reported and skipped.

| Target | Scope |
| --- | --- |
| `make python` | Independent certificate checks, record mutations and invalid inputs |
| `make native` | Exact reference comparisons, JSONL replay and exhaustive small fields |
| `make sanitize` | Native suite with address and undefined behaviour checks |
| `make mutate` | Inject faults into temporary copies of the Python and C sources |
| `make bench` | Check the kernels and time each supported implementation |
| `make generate` | Rewrite the two JSONL files and their checksums |

The generator uses power sums and Newton divided differences. The Python verifier builds cardinal polynomials from their roots. The C verifier reads the sharing records directly and computes its own weights. These implementations share data and no arithmetic code. Small primes are checked by trial division. For each larger modulus $m$, `certs/primes.py` verifies a complete factorisation of $m-1$ and exhibits a unit of order $m-1$, so all nonzero residues are units.

## Reconstruction and secrecy

`data/sharing.jsonl` stores 14 pairs of coefficient vectors, constant first, alongside the nodes, evaluations, sums, products and failure witnesses. The threshold ranges from 2 to 6 and the number of shares from 3 to 12. The fields have orders $17$, $257$, $2^{31}-1$ and $2^{61}-1$.

For every threshold subset $I$, form

$$
\ell_i(X)=\prod_{j\in I,\ j\ne i}\frac{X-x_j}{x_i-x_j},
\qquad f(0)=\sum_{i\in I}y_i\ell_i(0).
$$

The checks require $\ell_i(x_j)=\delta_{ij}$, $\sum_i\ell_i(X)=1$ coefficient by coefficient and exact recovery of the entire polynomial. The same checks apply to the product at width $2t-1$.

| Check | Count |
| --- | ---: |
| Threshold subsets for both inputs and their sum | 2,314 |
| Product subsets | 223 |
| Kronecker entries across those bases | 79,382 |
| Subsets of $t-1$ shares | 1,937 |
| Small-field candidate secrets for the recorded views | 4,110 |
| Small-field assignments across all views and subsets, enumerated in C | 170,126,750 |

For fixed observations $y$ and a proposed secret $s$, the tail coefficients $c$ solve $Ac=y-s\mathbf{1}$ with $A_{ij}=x_i^j$ for $1\le j\le t-1$. Gaussian elimination must agree with

$$
\det A=\prod_i x_i\prod_{i<j}(x_j-x_i)\ne 0.
$$

Thus every $s$ has exactly one compatible tail. With independent uniform coefficients, every view has probability $p^{-(t-1)}$ for every secret. The posterior equals the prior, hence each candidate has probability $1/p$ under a uniform prior. Exactly one candidate has zero leading coefficient. Conditioning the sharing algorithm on degree exactly $t-1$ would exclude it.

For both small primes, $n=5$ and $t\in\{2,3\}$. Python constructs each candidate polynomial. It also enumerates all masks and views directly for three cases. For $(p,t)=(257,3)$ it enumerates the entire zero-secret image and checks every translation. The independent C count visits every secret and mask tuple for all four cases and requires each observation to occur once per secret.

## BGW gates and failure witnesses

Addition evaluates $f+g$ with the sum of the masks. Multiplication evaluates $fg$. Both input polynomials in each fixture have full degree, so the product has degree exactly $2t-2$. Any $2t-1$ shares determine it. Returning to the original degree bound requires degree reduction. The checks cover [local BGW gate arithmetic](https://65610.csail.mit.edu/2026/lec/l13-mpc.pdf), without an interactive resharing protocol.

For any $t\ge 2$, take $H(X)=(1+X^{t-1})(1+X)$. The degree-$t$ product is monic. Its interpolant of degree below $t$ through any $t$ nodes is $H(X)-\prod_i(X-x_i)$. Their constants differ because every node is nonzero. The verifier checks this identity as well as the failures in each row.

The first row uses $p=17$, $t=2$, $f=5+3X$ and $g=4+2X$.

* **Degree overflow.** The products at 1 and 2 are 14 and 3. Linear reconstruction gives $2(14)-3=8\bmod 17$. The true constant is $5\cdot4=3\bmod 17$. Too few points can give a wrong answer even when every share is honest.
* **Duplicate node.** Replacing the second node with the first makes the Vandermonde determinant zero. A polynomial vanishing at all distinct remaining nodes has a nonzero constant. Adding it leaves those observations unchanged.
* **Changed share.** Incrementing the first value of $f$ changes the recovered constant from 5 to 7. The interpolant disagrees with the next honest point. Exactly $t$ values alone cannot authenticate the shares.

## Schnorr transcripts

`data/schnorr.jsonl` contains four prime-order examples. The verifier checks $q\mid p-1$, $g^q=1$, $g\ne1$, membership of every public element and canonical scalars. For $h=g^x$, $a=g^k$ and $z=k+ex\bmod q$, it requires $g^z=ah^e\bmod p$.

**Honest-verifier zero knowledge.** For each fixed $e$, translation by $ex$ permutes the uniform nonce space. Drawing $z$ uniformly and setting $a=g^zh^{-e}$ therefore gives exactly the honest distribution. For $q=11,23$ the verifier compares all 13,498 real and simulated transcript multiplicities across all statements, including the identity.

**Two-special soundness.** Dividing the equations for two accepting transcripts with the same commitment and distinct challenges cancels $a$. Since $q$ is prime,

$$
x=(z_1-z_2)(e_1-e_2)^{-1}\bmod q,\qquad g^x=h\bmod p.
$$

The extractor uses only the public statement and the two transcripts. It checks all 140,492 unordered forks in the two small groups. The first record has $(p,q,g,h,a)=(23,11,2,13,8)$ and $(e,z)=(2,6),(9,0)$. Reusing the nonce reveals $x=7$. [RFC 8235, section 6](https://www.rfc-editor.org/rfc/rfc8235.html#section-6) discusses this randomness requirement with a different response sign convention.

**Challenge binding.** At $e=0$, any $(g^z,0,z)$ passes for every statement. If the challenge is known before commitment, the simulator constructs an accepting transcript directly. Keeping $e$ fixed also allows $(a,z)\mapsto(ag^d,z+d)$ for any $d$. These constructions show why checking the equation alone cannot establish knowledge. The interactive protocol commits before a fresh challenge. The examples do not establish a forgery against a signature scheme that binds the commitment and message.

## Native arithmetic and timing

The C11 kernels use unsigned 64-bit lanes modulo $P=2^{31}-1$. A product plus the residual offset is bounded by $P(P-1)+1<2^{62}$. Folding the high bits at bit 31 gives a value below $2P$, so a single conditional subtraction suffices. Runtime CPU and operating system checks select scalar, AVX2 or AVX-512F code. Each supported path must agree bit for bit with the integer remainder reference, including vector tails and injected faults.

The four workloads are Horner evaluation, weighted reconstruction, a Vandermonde power-sum residual and paired BGW sum/product residuals. Each benchmark reports median process CPU time per item over seven trials of 128 batches of 8,192 items. Polynomial workloads use eight terms. Automatic vectorisation is disabled for the scalar comparison. Speedups are local measurements and have no pass threshold.

[Apache-2.0](LICENSE)
