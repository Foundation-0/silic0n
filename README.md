# Lattice arithmetic certificates

Check negacyclic products in $R_q=\mathbb{Z}_q[X]/(X^{256}+1)$, signed modular
reductions, uncompressed LWE decryption and short integer solutions. The Python
reference uses integers and exact fractions. Independent C11 kernels run on a
scalar CPU or use AVX2 and AVX-512F when available.

The [255 certificates](data/certificates.jsonl) include failures. For example,
at $q=3329$ a one bit with noise $+832$ and a zero bit with noise $-832$ give
the same residue. Both noises are strictly below $q/4$ in magnitude. The bit
margin below accounts for rounding the encoding.

## Run the checks

Use Python 3.10 or later with the standard library. Native checks need a C11
compiler, Make and a Unix-like system with shared libraries and `sha256sum`.
The default build uses `-O3 -std=c11 -Wall -Wextra -Werror`. Everything runs
locally on one thread.

```sh
python3 -I -B verify.py      # check the corpus without a compiler
make check                   # checksums, standalone C, Python and native tests
make parity                  # isolated, optimized and warnings-as-errors runs
make scalar                  # compile without SIMD and retest dispatch
make sanitize                # address and undefined-behavior checks
make bench                   # timings and peak resident memory
```

`make parity` runs the verifier, test discovery and benchmark correctness
checks under `python3 -I -B`, `python3 -I -O -B` and `python3 -I -B -W error`.
Standalone native tests and the benchmark build the default shared library
if missing. Run `make` after editing C sources. The optional sanitizer target
requires the corresponding compiler runtimes.

## What gets verified

| Records | Count | Result |
|---|---:|---|
| Roots and factors | 4 | Two primitive roots, two squares of insufficient order |
| Incorrect twiddles | 2 | Both changes alter the image of a ramp |
| Polynomial products | 66 | 16,896 of 16,896 coefficients match schoolbook |
| Montgomery and Barrett | 156 | 150 signed inputs in range, 6 overflow witnesses |
| Ring-LWE and Module-LWE | 10 | 6 messages recovered, 4 with specified bit flips |
| SIS and Module-SIS | 16 | 4 short solutions, 12 rejected candidates |
| Binary64 precision | 1 | Index 255 has an incorrect FFT residue |

The 37 tests include all 256 basis vectors in each ring. The mutation suite
changes one multiplier at a time in the running Python transform. Direct
evaluation and schoolbook multiplication detect **1,660 of 1,660** changes
across the forward and inverse stages, twists, scaling and quadratic factors.
The parser rejects **1,050 of 1,050** distinct forged claims without consulting
checksums. The dense C verifier also rejects 196 altered lattice claim fields.

Each line is a compact, sorted-key JSON object with a unique `id`, a `kind`
and a modulus `q`. Polynomial products carry both inputs, both transforms,
the base product and the inverse. Lattice records use ascending
`[exponent, coefficient]` pairs for nonzero terms and lists of set bit positions.
[The verifier](src/certificates.py) rejects duplicate keys, noninteger numbers,
wrong types, extra fields and incorrect arithmetic. It also checks the bundled
sequence for omissions, substitutions and order changes. A verified obstruction
means its reported failure is correct. Read `recovered` or `accepted` for the
outcome of a lattice instance.

## Transform and arithmetic

| Ring | $q$ | $\zeta$ | Exact order | Factors | Inverse scale | Product errors |
|---|---:|---:|---:|---|---:|---:|
| ML-KEM | 3329 | 17 | 256 | 128 quadratic | 3303 | 0 / 8,448 |
| ML-DSA | 8380417 | 1753 | 512 | 256 linear | 8347681 | 0 / 8,448 |

Write $d$ for the factor degree and $M=256/d$. The verifier tests primality
by trial division and checks $\zeta^M=-1$ and $\zeta^{2M}=1$. Since $2M$ is
a power of two, these identities give the exact order. The factors are

$$
X^d-c_i,\qquad c_i=\zeta^{2\operatorname{br}(i)+1},\qquad 0\le i<M.
$$

Bit reversal uses seven bits for [ML-KEM, §4.3](https://nvlpubs.nist.gov/nistpubs/fips/NIST.FIPS.203.pdf#page=33)
and eight for [ML-DSA, §7.5](https://nvlpubs.nist.gov/nistpubs/fips/NIST.FIPS.204.pdf#page=52).
The checks multiply the distinct factors back to $X^{256}+1$ and test each
quadratic constant for nonsquareness. The Chinese remainder theorem then
gives a ring isomorphism. Since 512 does not divide 3328, ML-KEM stops at
pairs. Its pair product is $(au+c_i bv,av+bu)$ for inputs $(a,b)$ and $(u,v)$.
ML-DSA uses ordinary pointwise products.

[Python](src/exact.py) evaluates the remainders directly by Horner's rule and
separately computes twisted cyclic transforms. [C](csrc/ntt.c) constructs its
own twiddles per batch for Cooley–Tukey forward and Gentleman–Sande inverse
butterflies. A [standalone C check](tests/verify_native.c) evaluates the
factors and computes 35 additional schoolbook products per field. Scalar,
AVX2 and AVX-512F matched byte for byte on the test host.

- [`ntt_batch`](csrc/ntt.h) reads rows of 256 signed 32-bit coefficients.
  Output residues are canonical. Exact in-place writes to either input work.
  The scalar core widens 16-bit residues to 32 bits for ML-KEM and 32-bit
  residues to 64 bits for ML-DSA.
- [SIMD](csrc/ntt_simd.h) transposes tiles of 8 or 16 rows into 32-bit lanes
  and pads the final tile internally. Widening products and modular low words
  implement quotient estimation. Forward values stay below $4q$ and inverse
  values below $2q$. Tests cover all tail lengths and signed extrema.
- [`reduce_pair`](csrc/reduce.h) returns $xR^{-1}\bmod q$ and $x\bmod q$
  for $-R^2/2\le x<R^2/2$, with $R=2^{16}$ or $2^{32}$ respectively.
  The separate one-correction `bounded_redc` requires $0\le x<qR$.
  The C implementation splits Montgomery subtraction into words and applies
  a 40-bit Barrett reciprocal to 16-bit limbs. Its largest reciprocal product
  is below $2^{56}$. Python uses full integers and verifies congruences.
  Tests exhaust signed 16-bit inputs for both fields and probe signed 32-
  and 64-bit bounds, neighboring powers of two, multiples of $q$ and products
  of extreme coefficients.

## Exact bit margin and short solutions

Let $q=4k+1$, $h=(q+1)/2$, $t=As+e$, $u=A^Tr+e_1$ and
$v=t^Tr+e_2+hm$. For a binary message polynomial, the verifier computes
both sides of

$$
\Delta=v-s^Tu-hm=e^Tr-s^Te_1+e_2\pmod q
$$

and centers each coefficient in $[-2k,2k]$. Decode a residue $w$ of
$v-s^Tu$ in $[0,q)$ as one exactly when $q<4w<3q$. Rounding the encoding
upward displaces a one bit by $1/2$ from its ideal center. Thus bit $i$
is recovered exactly when

$$
|\Delta_i+m_i/2|<q/4
\quad\Longleftrightarrow\quad
-k\le\Delta_i\le k-m_i.
$$

The largest uniform integer radius is **831** for 3329 and **2,095,103**
for 8380417. At radius $k$, $h+k\equiv-k\pmod q$. The collision records
have identical ciphertexts and differ at bit 37. At radius $k+1$ the
outside witnesses flip bits 37 and 113 in opposite directions.

SIS requires $Az=0\pmod q$ and $0<\lVert z\rVert_\infty\le\beta$ on
the original integer lift. Adding $q$ to a coordinate leaves the syndrome
unchanged but breaks the bound. Separate cases test a short vector with
nonzero syndrome and the zero vector. The [dense C API](csrc/witness.h)
covers square LWE ranks 1 and 2 and two-by-three SIS matrices with scalar
or degree-256 entries. The [sparse Python checker](src/lattice.py) also
accepts rectangular LWE instances.

## Binary64 counterexample

Set every coefficient of both inputs to $q-1$ for $q=8380417$, then set
$a_0=b_{255}=q-2$. Coefficient 255 is the odd integer
$256(q-1)^2-2(q-1)+1=17{,}979{,}231{,}300{,}501{,}505$, beyond $2^{53}$.
The [512-point complex FFT](src/contrast.py) zero-pads, convolves, folds
and rounds. One run returned 17,979,231,300,501,512 at that position,
giving residue **266** instead of **259**. The FFT missed **215/256**
residues in that run. The NTT recovered **256/256**. Exact inputs and the
precision gap are fixed. Floating-point error counts can vary by platform.

## Single-thread measurements

One x86-64 Linux run used Python 3.14.8, 256 rows and the median of seven
samples per operation. C timings include batch setup, transposes, reductions
and the call from Python. Buffers were packed before timing. Python uses
the fast transform with a cached plan. A product includes two forward
transforms, base multiplication and one inverse.

| Ring | Operation | Scalar ns/poly | AVX2 ns/poly | AVX-512F ns/poly | AVX-512F Mpoly/s | vs scalar | vs Python |
|---|---|---:|---:|---:|---:|---:|---:|
| ML-KEM | Forward | 1646.4 | 351.7 | 229.8 | 4.3523 | 7.17× | 760.62× |
| ML-KEM | Product | 8714.2 | 1003.8 | 717.9 | 1.3929 | 12.14× | 856.67× |
| ML-DSA | Forward | 2032.3 | 339.3 | 249.8 | 4.0028 | 8.14× | 846.14× |
| ML-DSA | Product | 7664.8 | 1198.0 | 802.3 | 1.2464 | 9.55× | 1047.13× |

Peak RSS was 23,204 KiB for the benchmark and 28,628 KiB for a separate
test run. Timing depends on hardware, compiler and load. Try
`python3 -I -B benchmark.py --measure --batch 33 --samples 7` to include a
partial tile. Without `--measure`, the script only checks results.

## Limits and maintenance

This suite checks arithmetic. It omits compression, sampling, key handling,
protocols and failure probabilities. Its fixtures are public, including
the LWE secrets. It offers no constant-time guarantee or formal proof of
machine code. Keep private keys out of these routines.

`make regenerate` rewrites the deterministic corpus. After staging intended
changes, use `make manifest` to refresh [SHA256SUMS](SHA256SUMS). It covers
every tracked file except itself. The project is distributed under the
[MIT license](LICENSE).
