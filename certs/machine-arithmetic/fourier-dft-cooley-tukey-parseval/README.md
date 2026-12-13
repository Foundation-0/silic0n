# Exact Fourier and number-theoretic transforms

The radix-2 number-theoretic transform (NTT) agrees with every column of the Fourier matrix over three prime fields at every power of two from 2 to 256. The discrete Fourier transform (DFT) over a cyclotomic field gives exact complex coefficients, so support counts need no numerical threshold. Both checks use unnormalised forward transforms.

## Reproduce the checks

```sh
make check
```

Use Python 3.10 or later with its standard library, Make and a C11 compiler supporting the flags in [Makefile](Makefile), AddressSanitizer and UndefinedBehaviorSanitizer. The build sets `OMP_NUM_THREADS=1`. On x86, runtime CPU checks enable AVX2 and AVX-512F independently. The scalar path always runs.

`make check` recomputes the four [datasets](data) in memory, verifies [SHA256SUMS](SHA256SUMS) and compares all 316 records byte for byte. It runs the mathematical checks and fault injections under `-I -B`, `-I -O -B` and `-I -B -W error`, then runs the optimised and sanitised native verifiers and a benchmark. `make generate` rewrites the data and manifest. `make bench` repeats just the timing experiment.

| Check | Coverage per run |
| --- | ---: |
| Cyclotomic Gram, reversal and fourth-power matrix entries | 4,485 |
| Divisor combs / nonempty binary signals | 49 / 8,177 |
| Nonempty square minors at four prime orders | 709,132 |
| NTT comparisons, including 1,530 basis columns | 2,826 |
| Counted butterflies in those comparisons | 1,295,352 |
| Field Parseval pairings / circular convolutions | 216 / 216 |
| Integer products, including 16 two-prime lifts | 40 |
| Sample equalities across 30 alias pairs | 394 |
| Native stage residues per implementation | 918,016 |

## Exact complex DFT and Parseval–Plancherel

[cyclotomic.py](cyclotomic.py) constructs $\Phi_N$ by dividing $t^N-1$ by the cyclotomic polynomials of proper divisors. Elements are rational coordinates in ascending powers of $t$ modulo $\Phi_N$. Conjugation sends $t$ to $t^{-1}$. For $F_{kn}=t^{-kn}$, summing a geometric progression gives

$$
F^*F=NI,\qquad F^{-1}=F^*/N,\qquad F^2=NR,\qquad F^4=N^2I,
\qquad (Rx)_j=x_{-j\bmod N}.
$$

Thus $F/\sqrt{N}$ is unitary and $\sum_k |(Fx)_k|^2=N\sum_j |x_j|^2$. The verifier multiplies the matrices at every order from 2 through 16 and tests inversion and energy on rational and phase-modulated signals. Every residual must vanish in all coordinates.

[tracecheck.py](tracecheck.py) checks the records independently using only rational arithmetic. For a residual $f(t)=\sum_j a_jt^j$, the sum of $|f(z)|^2$ over primitive roots $z$ is $\sum_{i,j}a_i a_j c_N(i-j)$. The Ramanujan sums $c_d$ follow from $\sum_{d\mid N}c_d(k)=N\,\mathbf{1}_{N\mid k}$ by grouping roots by order. A zero sum forces every term $|f(z)|^2$ to vanish. This check uses no polynomial division.

## Support bounds

Write $S=\mathrm{supp}(x)$ and $T=\mathrm{supp}(Fx)$. For each $k\in T$, expand the squared pairwise differences of $x_jt^{-jk}$ on $S$, then sum and apply Parseval.

$$
(\lvert S\rvert\lvert T\rvert-N)\lVert x\rVert_2^2
=\sum_{k\in T}\sum_{\substack{i,j\in S\\i<j}}
\lvert x_it^{-ik}-x_jt^{-jk}\rvert^2\ge 0.
$$

This proves Donoho–Stark for every nonzero complex vector and every $N\ge2$. For $d\mid N$, put ones at multiples of $N/d$. The sum of the $d$ phases is $d$ at multiples of $d$ and zero elsewhere, attaining equality. The finite checks cover every divisor through order 16 and every nonempty indicator through order 12. For another rational vector, `cyclotomic.certify_support([1, 0, 0, -1, 0, 0])` returns `(2, 3)` after checking the identity.

At prime order $p$, every nonzero step generates the whole group. Hence subgroup combs have only the two extreme sizes. [Tao's additive bound](https://arxiv.org/abs/math/0308286) follows from Chebotarev's theorem that every square Fourier minor is nonzero. If $s$ nonzero input entries gave $s$ zero bins, the corresponding $s\times s$ submatrix would annihilate a nonzero vector. Thus $\lvert S\rvert+\lvert T\rvert\ge p+1$. The bound is sharp since imposing any $s-1$ zeros on $s$ columns leaves a nonzero solution.

[uncertainty.py](uncertainty.py) checks every pair of row and column supports of equal nonzero size for $p=3,5,7,11$. It uses the ring map

$$
\mathbb Z[t]/(\Phi_p)\longrightarrow\mathbb Z/(\Phi_p(2^{32})),\qquad t\longmapsto 2^{32}.
$$

A nonzero determinant image certifies a nonzero complex determinant. The modulus need not be prime. Cofactor expansion checks all $\binom{2p}{p}-1$ minors per order without division. A second computation uses fraction-free integer elimination on 5,916 representatives before reduction. Translating either support changes a minor only by a sign and a root of unity. The stored digests cover the representatives in lexicographic order.

## Prime fields and convolution

A root of unity of exact order $N$ in $\mathbb F_p^\times$ requires $N\mid p-1$ by Lagrange's theorem. Conversely the group is cyclic, so a generator $g$ gives $\omega=g^{(p-1)/N}$ of order $N$. Over $\mathbb F_{13}$ the 12 nonzero elements have orders `1,12,3,6,4,12,12,4,3,6,12,2`. None has order 8.

[primefield.py](primefield.py) uses $p=998244353,12289,65537$. The quadratic Vandermonde transform searches for a generator. The iterative Cooley–Tukey transform starts from fixed maximal two-power roots and bit-reversed inputs. Both use positive forward exponents. Splitting even and odd indices gives the two outputs $E_k\pm\omega^k O_k$, since $\omega^{N/2}=-1$. Each stage visits $N/2$ pairs, giving exactly $(N/2)\log_2 N$ butterflies. The inverse uses negative exponents and multiplies by $N^{-1}$.

The two maps are linear, so agreement on every standard basis vector proves equality on each tested space. Nine pairs per field and length also exercise zero, wraparound, dense boundary values, alternating signs, combs, geometric sequences and three deterministic pseudorandom cases. Summing the powers of $\omega$ gives the bilinear Parseval identity and the convolution rule

$$
\sum_k X_kY_{-k}=N\sum_j x_jy_j,\qquad
\widehat{x\star_{\mathrm{circ}} y}_k=X_kY_k\quad\text{in }\mathbb F_p.
$$

Direct cyclic sums check every coefficient. For integer polynomials of length $N$, padding to $2N$ prevents wraparound. The last output must be zero. The Chinese remainder theorem gives a unique signed lift within the coefficient bound when the product of the chosen moduli exceeds $2N\max|a_i|\max|b_i|$. The verifier rejects insufficient range and checks every coefficient against integer schoolbook multiplication. Each two-prime case contains coefficients of both signs whose magnitudes exceed either prime.

## Nyquist aliasing and binary32 input loss

Sampling $k$ and $k+mN$ gives identical phases at every integer index. Taking real parts also identifies $k$ with $N-k$. For example, at length 64, complex tones 5 and 197 coincide, as do cosines 5 and 59. No inverse can separate either pair from these samples alone. Restricting real tones to $0\le k<N/2$ removes this ambiguity.

[tone.py](tone.py) tests $x_n=D+A\cos(2\pi\,5n/64)$ with round-to-nearest, ties-to-even. The real and imaginary butterfly operations round separately to binary32.

| $D$ | $A$ | Samples below $D$ | Real part of FFT bin 5 | Exact bin 5 |
| ---: | ---: | ---: | ---: | ---: |
| $2^{24}$ | 1 | 21 | 17.480522 | 32 |
| $2^{25}$ | 1 | 0 | 0 | 32 |
| $2^{24}$ | 1/2 | 0 | 0 | 16 |

At $2^{24}$ the predecessor is one unit away and the successor is two units away. With unit amplitude, cosines below $-1/2$ round the sum down. The surviving signal leaks into bin 25, whose real part is about $-3.720424$. In the other two cases every sample rounds to $D$, erasing the entire tone before the FFT.

The exact DFT uses the original expression $D+(A/2)(t^{5n}+t^{-5n})$. Substituting a primitive 64th root in each prime field recovers the same two coefficients $32A$ at bins 5 and 59. The rounded integers are checked separately. Once they are all equal, no transform can recover the lost tone from them.

## Native checks and timing

The [C11 verifier](native/check.c) batches 32 independent transforms for each length and each of the first two primes. It recomputes all forward and inverse stages as direct sums over the original decimated inputs. Each [kernel](native/kernels.c) also checks Montgomery and fixed-multiplier Barrett products against 64-bit remainders, 512 Parseval pairings and 32,640 circular convolution coefficients. Eight output arrays are compared bit for bit with scalar results. Python independently checks 16 native spectra.

The fault tests alter certificates, recompute a checksum after corruption, damage twiddles and intermediate residues, omit inverse scaling and break frequency reversal. Each implementation must reject its injected faults. With both vector paths active, the suite checks 92 Python mutations per mode and 66 native mutations per build.

The benchmark reports median process CPU time over seven trials in rotating order. A trial includes bit reversal and all stages of 384 successive length-256 transforms in each of 32 lanes. Plan construction and verification are outside the timer. Every result must equal $256^{192}x\bmod p$ by the fourth-power identity. Speedups compare with the same run's scalar time, with compiler auto-vectorisation disabled.

[Apache-2.0](LICENSE)
