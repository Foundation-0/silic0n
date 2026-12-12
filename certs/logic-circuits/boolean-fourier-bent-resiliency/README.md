# Boolean Fourier, bent and resiliency certificates

Exact integer Walsh–Hadamard spectra, algebraic normal forms and rational influence certificates for Boolean functions. The [proofs](PROOFS.md) give the general arguments. The checks cover every dimension from 2 through 8, all 256 truth tables at dimension 3, and three binary32 scaling experiments at dimension 16.

## Reproduce

Run `make check` on Linux with Python 3.10 or later, Make, `sha256sum` and a C11 compiler with AddressSanitizer and UndefinedBehaviorSanitizer. The Python programs use only the standard library. The drift experiments require IEEE binary32 with round-to-nearest, ties-to-even.

```sh
make check
```

The command fixes `OMP_NUM_THREADS=1`, checks [SHA256SUMS](SHA256SUMS), regenerates the data in memory, runs independent checks and fault injection, then benchmarks the available kernels. Each Python program runs with `-I -B`, `-I -O -B` and `-I -B -W error`. Use `make regenerate` to replace the data and manifest, `make benchmark` for timings alone and `make clean` to remove build products.

## Results

The Maiorana–McFarland examples attain the Parseval ceiling. Every nonzero shift has zero autocorrelation. The sign of the spectrum defines a bent dual whose dual is the original truth table.

| Variables | Absolute Walsh value | Walsh value at zero | Degree | Nonlinearity |
|---:|---:|---:|---:|---:|
| 2 | 2 | −2 | 2 | 1 |
| 4 | 4 | −4 | 2 | 6 |
| 6 | 8 | −8 | 3 | 28 |
| 8 | 16 | −16 | 4 | 120 |

At odd dimensions 3, 5 and 7, integrality and even parity force Walsh peaks of at least 4, 6 and 12. These imply nonlinearity upper bounds of 2, 13 and 58. Only the three-variable case is exhaustive here. Its distances to the affine code are 0 for 16 tables, 1 for 128 and 2 for 112.

The Poincaré gap vanishes on exactly 32 records, all constants or signed dictators. Fifteen nonlinear resilient examples attain $t+\deg f=n-1$. At $t=n-1$ parity and its complement have degree 1, so the sum is $n$. Bent functions are never balanced.

## Data and independent checks

Masks, coordinates and truth tables start at zero. Bit 0 is the low bit. A rational is a reduced pair `[numerator,denominator]` with positive denominator. Each record occupies one line of compact JSON with sorted keys.

| File | Rows | Contents |
|---|---:|---|
| [functions.jsonl](data/functions.jsonl) | 328 | Truth, Walsh, autocorrelation and ANF vectors, degree, affine distance, bent dual, immunity, influences, variance, gap and noise stability |
| [bounds.jsonl](data/bounds.jsonl) | 7 | Square-root brackets, peak and degree bounds by resilience order, bent weights, extremizers at even dimensions and the dimension-3 histogram |
| [drift.jsonl](data/drift.jsonl) | 3 | Exact energy residuals, changed coefficient counts and digests of little-endian binary32 and signed 64-bit spectra |

There are 326 distinct truth tables. At dimension 2, AND, strict majority and the adjacent-pair quadratic coincide. The 10 bent records represent eight distinct functions. `ci` is the largest correlation-immunity order. `resilience` equals `ci` for balanced functions and −1 otherwise. Constants have degree 0 by convention.

* [generate.py](python/generate.py) uses butterflies, inverse transformation of the squared spectrum and spectral weights. The checkers import no generator code.
* [operators.py](python/operators.py) checks character products, orthogonality, face sums and Möbius inversion over 87,376 ordered basis pairs. [truth.py](python/truth.py) rebuilds the catalog from bit tuples. It evaluates character sums, shifts, subset parities, affine distances, conditioned counts and cube edges directly.
* [verify.py](python/verify.py) enumerates the affine code as bytes, checks the obstruction records and compares all 196,608 large integer coefficients to closed forms. It sums the squared native binary32 outputs as exact dyadic rationals.
* [fixtures.py](python/fixtures.py) passes every table to the [C verifier](native/main.c). Mutations cover matrix entries, record fields, types, ordering, truncation, integer overflow, sign flips that preserve energy, kernel outputs, reductions and inverse transforms.

## Native kernels

The [C11 engine](native/engine.h) takes power-of-two lengths from 4 through 65,536. The input is a sign vector for the forward FWHT, its unscaled spectrum for inversion, or bits for ANF. The statistics kernel takes the spectrum and precomputed index popcounts. Every lane and accumulator holds a signed 64-bit integer. Even the loose bound $16N^3$ for weighted energy fits. Multiplying the coefficient by its weight first keeps both signed 32-by-32 multiply inputs in range when a coefficient reaches ±65,536.

[Runtime dispatch](native/engine.c) checks CPU and operating-system vector support on x86. Target attributes isolate AVX2 and AVX-512F instructions. Scalar execution is always available. The verifier compares every supported backend with direct sums through dimension 8. Larger cases use closed forms or scalar reference vectors, directed-edge counts and both transform round trips.

The benchmark reports median process CPU time per 65,536-entry table over nine interleaved trials of eight tables after warm-up. Setup and comparison are outside the timed section. Compiler loop vectorization is disabled for the scalar baseline. The `stats` timing includes energy, peak, flatness and weighted energy. Speedups depend on the host and load.

Licensed under [Apache-2.0](LICENSE).
