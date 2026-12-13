# Exact Montgomery and Barrett arithmetic

The number of conditional subtractions depends on which quotient is computed. Take
$N=998244353$, $a=N-1$ and $b=N-7$. The exact residue of $ab$ is **7**.
With binary limbs and $k=30$, discarding the low 29 bits of the product before
multiplying by the reciprocal changes the quotient by one.

| Barrett estimate | Quotient | Raw remainder | After one correction | Canonical result |
| --- | ---: | ---: | ---: | ---: |
| Full product | 998244344 | 998244360 | 7 | 7 |
| Truncated input | 998244343 | 1996488713 | 998244360 | 7 |

The [proofs](PROOFS.md) cover eight results and six counterexamples. The
[certificates](data/certificates.json) give the intermediate integers for each
calculation, including examples where the raw remainder approaches its strict
upper bound arbitrarily closely.

## Bounds

* **Montgomery REDC** takes an odd modulus $1<N<R=2^k$. For $0\le T<RN$
  the quotient is integral, congruent to $TR^{-1}$ modulo $N$ and at most
  $2N-1$. At $T=RN$ the raw quotient is $N$ and one subtraction still works.
  The first failure occurs at $T=(R+1)N$, where it is $2N$. An even modulus
  has no inverse modulo $R$.
* **Barrett reduction** accepts either parity. Write $M=B^{2k}$,
  $\mu=\lfloor M/N\rfloor$ and $B^{k-1}\le N<B^k$. For $0\le x<M$ the
  full estimate $\lfloor x\mu/M\rfloor$ always leaves a remainder below $2N$.
  Replacing $x$ in the estimate by $x-(x\bmod B^{k-1})$ raises the sharp
  bound to $3N$. [Four canonical products](PROOFS.md#barrett-reduction)
  demonstrate why the second correction matters.
* **Binary64 arithmetic** gives zero for the square of $998244351$ reduced
  modulo $998244353$ using separate rounded products. Both exact methods
  give four. The [rounding certificate](rounding.py) locates each value
  between adjacent midpoints using integers and fractions.

Montgomery multiplication is checked in the encoded domain and after decoding
for $3329$, $8380417$, $998244353$, $2^{31}-1$ and $2^{61}-1$.
The [algebra checker](identities.py) expands 17 polynomial identities over the
integers. The [verifier](verify.py) checks the recorded divisions by their
remainders and also exhausts small domains up to six bits. It tests 76,188
Montgomery inputs through the first failure and 867,520 Barrett inputs.
Exactly 3,265 of the latter require two corrections with truncation.

## Native kernels

The [C11 interface](native/kernels.h) accepts two arrays of unsigned 32-bit
words and precomputed constants. All paths widen products to 64 bits.

| Operation | Input and output |
| --- | --- |
| `mont` | $x=ab<2^{32}N$ with odd $N$. Returns $x(2^{32})^{-1}\bmod N$. With encoded inputs the output is the encoded product. |
| `barrett` | Any product of two words. Uses $M=2^{64}$ and returns $x\bmod N$. |
| `limb` | $x<2^{2k}$ for the bit length $k$ of $N$. Uses binary limbs and returns $x\bmod N$ after up to two corrections. |

To retain the carry of a 65-bit Montgomery sum, the kernels add the upper word
of $x$ to $\lceil mN/2^{32}\rceil$. For Barrett they form the high half of
a 64-by-64-bit product from four widening multiplications. The truncated path
scales the reciprocal so that the same high-half operation performs the required
[division](PROOFS.md#word-arithmetic). The [vector loops](native/simd.h) interleave even and odd lanes,
process eight words with AVX2 or sixteen with AVX-512F and finish short tails
in scalar code.

## Reproducing the checks

Run the **`check` target** in the [Makefile](Makefile). The complete run needs
Python 3.10 or later with its standard library, a C11 compiler supporting the
specified x86 intrinsics and sanitiser flags, and an x86-64 processor with
AVX2 and AVX-512F enabled. All inputs are local. The build uses one thread.

1. Three isolated interpreter runs cover ordinary execution, optimisation and
   warnings as errors. Each regenerates both data files and the
   [checksum manifest](SHA256SUMS) byte for byte. The [mutation tests](mutate.py)
   change individual arithmetic expressions, integer fields and record structures.
2. The [integer oracle](vectors.py) uses modular inverses and direct remainders.
   Its [stream manifest](data/vectors.json) covers 180,257 pairs including
   $(N-1,N-1)$, 39 two-correction products and 8,274 sums requiring a 65th bit.
   Each path must match 442,449 result words and 15,147 additional tail words
   with zero differing bits. Both the optimised build and the build with address
   and undefined behaviour sanitisers must detect all nine omitted corrections.
3. The benchmark rotates the order of the three implementations and reports
   median process CPU time over seven trials. Each trial processes 8,390,144
   products per kernel across the four smaller primes. Ratios use the scalar
   median with automatic vectorisation disabled. Timings depend on the host.

The `regenerate` target writes fresh evidence after a deliberate change.
The `clean` target removes all build products. These are arithmetic verification
kernels. The checks make no claim about resistance to timing attacks.

[Apache License 2.0](LICENSE) · `WEIGHTS=0`
