# Boolean SAT certificates

This repository contains 13 UNSAT instances with two proofs each, plus
certified 2-SAT and Horn-SAT cases. The Python generators and verifiers
share no project code. A separate C11 verifier replays the resolution
and RUP proofs from plain text.

## Run the checks

```sh
make check
```

Use Linux with Python 3.10 or later, Make, a C11 compiler supporting
function target attributes and sanitizers, and the standard shell tools
including `sha256sum`, `cmp` and `diff`. Python uses only the standard
library. The check runs offline with `OMP_NUM_THREADS=1`.

* `make verify` verifies all 42 entries in [SHA256SUMS](SHA256SUMS),
  regenerates the data in temporary directories and compares every byte.
  Both generation and verification run with `-I -B`, `-I -O -B` and
  `-I -B -W error`.
* `make native-check` builds with `-std=c11 -Wall -Wextra -Werror -Wpedantic`
  and runs the proof, differential and corruption tests.
* `make sanitize` repeats the native checks under ASan and UBSan.
* `make bench` reports median CPU time and speedup over scalar for each
  supported backend. Timing results depend on the host.
* `make generate` rewrites the committed data and manifest. Run this
  separately when changing the corpus.

## Refutations

[proofs.jsonl](data/proofs.jsonl) stores the CNF, family metadata,
resolution DAG and RUP additions for each instance. A deterministic CDCL
solver learns clauses at the first unique implication point. The checker
reconstructs the instance, verifies each inference and evaluates all
1,055,484 complete assignments across the 13 formulas.

| Instance | Variables | Input clauses | Resolution steps | RUP additions |
| --- | ---: | ---: | ---: | ---: |
| PHP 2 into 1 | 2 | 3 | 2 | 1 |
| PHP 3 into 2 | 6 | 9 | 10 | 2 |
| PHP 4 into 3 | 12 | 22 | 42 | 6 |
| PHP 5 into 4 | 20 | 45 | 164 | 18 |
| Cycle 3 | 3 | 6 | 5 | 2 |
| Cycle 4 | 4 | 8 | 7 | 2 |
| Cycle 5 | 5 | 10 | 9 | 2 |
| Cycle 6 | 6 | 12 | 11 | 2 |
| Complete graph 4 | 6 | 16 | 27 | 8 |
| Complete graph 5 | 10 | 40 | 231 | 64 |
| 3-XOR | 8 | 24 | 39 | 8 |
| Hash-ordered triples A | 8 | 39 | 19 | 4 |
| Hash-ordered triples B | 10 | 56 | 37 | 6 |
| **Total** | | **290** | **603** | **125** |

Counts include the final empty clause in each proof. The DRAT files use
only RUP additions. Each proof starts from the original CNF. For example,
after building the native verifier, replay the largest PHP case with

```sh
build/replay data/php4.cnf data/php4.res data/php4.drat
```

The [refutation notes](docs/refutations.md) give the file formats,
soundness arguments, PHP extension test and parity obstruction.

## 2-SAT and Horn-SAT

| Data | SAT | UNSAT | Witness |
| --- | ---: | ---: | --- |
| [2-CNF](data/twosat.jsonl) | 99 | 164 | Model or two paths between opposite literals |
| [Horn](data/horn.jsonl) | 68 | 77 | Forced positive units followed by a least model or conflict |

The check covers 8,678 implication edges in path certificates. It compares
each Horn least model with every satisfying assignment, checking 275,890
assignments in total. Both algorithms use zero backtracking.

Two additional minimal UNSAT 3-CNFs have satisfiable counterparts with
identical local pair projections. A non-Horn clause has two incomparable
minimal models. See the [proofs and single-case interface](docs/tractable.md).

## Native checks and measurements

Bit `i` in a pair of unsigned 64-bit masks encodes variable `i+1`.
Runtime CPU and OS feature checks select scalar, AVX2 or AVX-512F.
The test suite exercises every available backend. A literal-by-literal
oracle checks 1,042 batches covering 68,616 rows, including tails,
bit 63, opposing units and tautologies. Any differing result fails the run.

The benchmark times evaluation, subsumption and pivot masks on batches
of 768 rows. RUP uses a 768-clause database with eight unit seeds, seven
layers of implications and positive ternary clauses. Each operation
gets a warm-up and seven samples with rotating backend order. Explicit
SIMD intrinsics remain enabled while `-fno-tree-vectorize` keeps the scalar
baseline scalar. Speedups measure these kernels only.

The Python checks reject 777 refutation mutations and 27 corruptions of
the other certificates. Native checks reject 25 malformed proof bundles
and detect six injected faults per backend.

## License

[Apache-2.0](LICENSE)
