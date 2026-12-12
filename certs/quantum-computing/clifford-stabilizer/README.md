# Clifford and stabilizer certificates

This repository contains an exact certificate corpus and two independent
verifiers. Python uses integers and rational arithmetic. C11 uses checked
signed 128-bit arithmetic, bounded integer calculations and packed 64-bit
tableaux. Each program reads the same file and prints its SHA-256 digest
only after every record passes. Neither verifier calls the other.

## Run the checks

Use Python 3.10 or later, GNU Make and a C compiler with `__int128`,
overflow builtins and sanitizer support. The test and timing drivers use
Linux process accounting. A baseline build needs no CPU-specific compiler
flags. The verifiers need no third-party packages or downloaded data.

```sh
make
python3 -I -B python/verify.py certs/corpus.txt
build/verify certs/corpus.txt
TABLEAU_BACKEND=scalar build/verify certs/corpus.txt
build/verify-san certs/corpus.txt
make test
make benchmark
make drift
sha256sum -c SHA256SUMS
```

For the checked-in [corpus](certs/corpus.txt), successful verification
prints this line.

```text
34596d7bf75e65d842cab92fe361e06d1851aa8f3f98822f1a979a5a507d2557
```

The digest identifies the input bytes. It is computed independently of
the mathematical checks. For example, an equivalent encoding circuit that
reproduces every signed row can pass with a different digest. The manifest
pins the distributed witnesses and source files. Use `make generate` to
rebuild the corpus from the Python constructors.

## What the records establish

There are **36 theorem certificates and two benchmark witnesses**.
Each theorem certificate groups the claims checked under one record ID.
The 38 records appear in the following order.

| Family | Records | Claims and format |
|---|---:|---|
| [Clifford+T](RING.md) | 14 | Exact matrices, phases, all Born columns, magic-state rank, CCZ and Toffoli, two rotation approximants and a 100-step product |
| [Contextuality and Bell](BELL.md) | 6 | Two parity obstructions, CHSH facets, Bell measurements, the PR box and two formal sums of squares |
| [Pauli and Clifford groups](GROUPS.md) | 8 | Pauli products, five symplectic actions and two finite group enumerations |
| [States and codes](TABLEAUX.md) | 8 | GHZ and grid states, four distance-three encoders, 32 outcome probes and 24 nonempty post-measurement frames |
| [Tableau benchmarks](TABLEAUX.md#benchmarks) | 2 | Complete signed frames for 640 and 2,560 gates on 64 and 256 qubits |

* The binary actions have orders 6 and 720. Including the Hermitian signs
  gives 24 and 11,520 projective Clifford actions. Exact matrix products
  retain the additional scalar in $(HS)^3=e^{i\pi/4}I$.
* The five-qubit, Steane, Shor and rotated surface encoders fix both logical
  Pauli images. Each has $n-1$ code checks. Adding logical Z gives $n$
  stabilizers of the encoded zero. The distance tests examine 1,017
  weight-one and weight-two errors across the four codes.
* CCZ and Toffoli match their exact targets with seven T or inverse T
  gates. The seven-gate lower bound applies to the three-wire phase
  polynomial. The Ross–Selinger style witnesses certify operator-norm
  error below $1/16$ for two specified rotations. The implemented matrices
  and their unitarity are exact.
* The magic square has classical optimum $5/6$ and quantum score $6/6$.
  The GHZ Mermin values reach 2 classically and 4 quantum mechanically.
  The Bell state $|\Phi^+\rangle$ attains the Tsirelson bound $2\sqrt2$ for CHSH. An integral
  three-square identity certifies $4\sqrt2 I-2S$ over $\mathbb Z[\sqrt2]$.
  The PR-box value 4 exceeds the resulting upper bound.

### Input contract

Each record is an ASCII ID, one space, a nonempty printable ASCII payload
without spaces, and a single LF. Each line including LF is at most 1 MiB.
Both readers require the complete ordered inventory and reject trailing
bytes. The linked format notes specify the payloads, bounds and conventions.
The program exits nonzero on rejection. The C parser checks sizes before
shifts or indexing and propagates overflow as failure. The protocol covers
these witness families and sizes.

## Reproducing the audit

`make parity` regenerates the corpus in memory, compares the entire file,
and runs the following four Python flag sets.

```text
-I -B
-I -O -B
-I -B -W error
-I -O -B -W error
```

The two C builds use `-std=c11 -O3 -Wall -Wextra -Werror`. The second adds
AddressSanitizer, UndefinedBehaviorSanitizer and frame pointers. Tests
compare every digest and the complete benchmark output for each available
backend, including forced scalar. The boundary tests exercise both signed
128-bit extrema, canonical integer parsing, SHA-256 padding and a valid
1,024-gate alternative circuit. Use `build/verify --backend` to inspect
runtime dispatch.

`make audit` runs the [mutation harness](tools/audit.py) in a temporary
directory under `build/`. It first requires a passing control. The 90
distinct framing and record mutations cover every record and must be
rejected by optimized Python with warnings as errors and both C builds.
Each source mutation changes a single site in a private copy. Twelve guard
weakenings must admit the specific bad witness that the original rejected.
The other 16 source substitutions must reject the genuine file. The test
fails on compilation errors, crashes, unexpected output or sanitizer
diagnostics.

| Mutants | Killed | Total |
|---|---:|---:|
| Record and framing | 90 | 90 |
| Python source | 14 | 14 |
| C source, each tested in both builds | 14 | 14 |
| Total | 118 | 118 |

The 100% kill rate describes this explicit suite. It does not establish
correctness on every possible input.

## Timing and numerical contrast

`make benchmark` compares the standalone optimized C executable with
isolated Python, including startup, file I/O and output. Each workload
runs once for warmup and three times for measurement. The driver checks
the bytes on every run, takes separate wall-clock medians in nanoseconds
and reports their ratio. It sets `OMP_NUM_THREADS=1` and
`CUDA_VISIBLE_DEVICES=""`. Linux `wait4` supplies the peak child RSS, which
must be below 250 MiB. The measurement includes process overhead.

One run on an Intel Core i9-11900H used Python 3.14.8, GCC 16.2.1 and
the AVX-512F backend. These timings include process startup, which can
be significant on the smaller circuit.

| Workload | Python median (ns) | C median (ns) | Speedup | Peak RSS (KiB) |
|---|---:|---:|---:|---:|
| Full corpus | 879,911,860 | 8,055,512 | 109.23× | 21,044 |
| 64 qubits | 142,756,960 | 2,146,208 | 66.52× | 19,192 |
| 256 qubits | 654,215,814 | 2,927,039 | 223.51× | 19,320 |

The largest verifier RSS recorded by the parity and mutation tests was
30,360 KiB. Timing and memory figures vary by host and load.

The separate [drift experiment](tools/drift.py) is the only code using
binary64 arithmetic. On the test host, 100 applications of HT gave a
maximum absolute Gram residual of about $3.14\times10^{-14}$ and a phase
difference of about $1.54\times10^{-15}$ radians against a rounded exact
reference. The exact unitarity residual is zero. Floating-point results
are illustrative and never influence acceptance.

## Scope and license

The Law-4 novelty tag is **N0 mathematics, N1 engineering candidate for independent cross-language exact certification**. `WEIGHTS=0`.

[MIT](LICENSE), © 2026 Foundation-0 Contributors.
