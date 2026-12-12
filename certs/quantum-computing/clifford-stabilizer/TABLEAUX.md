# Signed stabilizer frames

Qubit 0 is the leftmost letter and the low bit of each mask. In a frame
`S|D`, row $S_i$ is the image of $Z_i$ under the circuit, and $D_i$ is
the image of $X_i$. Every pair commutes except $S_i,D_i$. Python eliminates
all $2n$ binary rows over $\mathbb F_2$. C eliminates the first $n$ and
checks the symplectic Gram matrix of the complete frame. The $S_i$ have
rank $n$ and specify a unique state for the all-zero input.

Python stores $i^r X^x Z^z$. Multiplication adds $2z\cdot x'$ to the sum
of phases modulo four. C stores a minus bit for a product of Hermitian
letters, so its minus bit $s$ corresponds to
$r=2s+\operatorname{popcount}(x\wedge z)\pmod4$. C uses a single-site
multiplication table for commuting row products. The gate kernels work
on transposed columns of $2n$ row bits, updating many signs and supports
at once. For example, controlled X flips a sign when
$x_c z_t (1+x_t+z_c)=1$ over $\mathbb F_2$.

## States and codes

The GHZ records check $X^{\otimes n}$ and $Z_0 Z_j$ for $1\le j<n$
at widths 3 and 64. Open square grids of side 4 and 8 have a check
$X_j\prod_{k\sim j} Z_k$ at every vertex.

For each encoder, qubit 0 carries the input and the other qubits start
in $|0\rangle$. The circuit must map $Z_0$ to $\bar Z$, $X_0$ to
$\bar X$ and the other $Z_i$ to the specified checks, including all signs.
These conjugations fix the encoding of arbitrary superpositions up to one
global phase. The generator finds a circuit by reducing the desired signed
$Z$ images to single-site $Z$ operators, clearing the remaining logical
$X$ image, then reversing and inverting the operations. Both verifiers
replay the submitted gate list from the identity.

| Code | $\bar Z$ | $\bar X$ | Checks |
| --- | --- | --- | --- |
| Five-qubit | ZZZZZ | XXXXX | XZZXI, IXZZX, XIXZZ, ZXIXZ |
| Steane | ZZZZZZZ | XXXXXXX | X and Z each on 3456, 1256, 0246 |
| Shor | XXXIIIIII | ZIIZIIZII | Z on 01, 12, 34, 45, 67, 78 and X on 012345, 345678 |
| Rotated surface | ZZZIIIIII | XIIXIIXII | X on 0134, 4578, 12, 67 and Z on 1245, 3467, 03, 58 |

The rotated patch uses nine data qubits in row-major order, four interior
plaquettes and four boundary checks. Each code has $n-1$ independent
checks. A Pauli commuting with all checks is a nontrivial logical operator
exactly when it anticommutes with at least one logical generator. This
follows by expanding in the verified symplectic frame. Both verifiers test
all $3n+9\binom n2$ weight-one and weight-two errors and exhibit a logical
operator of weight three for each code. Stabilizer elements of weight two
are harmless under this criterion.

## Records and measurements

The eight state and code payloads use the following field order.

```
n|gates|S|D|probe1|probe2|probe3|probe4
observable:p_plus:p_minus:result:post_S:post_D:repeat_plus:repeat_minus
```

Gates are comma-separated in application order. `Hi` and `Si` are unary.
`Ci.j` controls X on j from i, `Zi.j` applies controlled Z, and `Wi.j`
swaps the wires. Each half-frame lists $n$ comma-separated signed Pauli
words. Each probe starts afresh from the submitted frame. The first two
probes measure $S_0$ with proposed outcomes $+1,-1$. The last two measure
$S_0 S_1 D_0 D_1$ with those same proposed outcomes. A zero-probability
branch has `!` in each of its four trailing fields.

When $M$ commutes with every $S_i$, the product of $S_i$ for which $D_i$
anticommutes with $M$ reconstructs $M$ up to sign. Its sign determines
the outcome. Otherwise the least-index anticommuting $S_p$ exchanges the
two eigenspaces while fixing the initial state, so both probabilities
are $1/2$. Multiply every other row anticommuting with $M$ by $S_p$,
excluding $D_p$. Replace $D_p$ by the old $S_p$ and $S_p$ by the observed
sign times $M$. Each nonempty branch includes the entire resulting frame
and the distribution of a repeated measurement.

## Benchmarks

`TAB_BENCH64` and `TAB_BENCH256` contain `n|S|D`. The fixed circuit has
$10n$ gates in two rounds. For each round $r=0,1$ and each $j=0,\ldots,n-1$,
set $a=13j+r$ and $b=a+1+2r$ modulo $n$. Apply H on $a$, S on $b$,
CNOT from $a$ to $b$, CZ between $b$ and $b+n/2$, then SWAP between $a$
and $a+n/2+1$, with all indices reduced modulo $n$. The comparison covers
all signs, X masks and Z masks of every row.

C dispatches the gate and Gram kernels using `TABLEAU_BACKEND`. The
default `auto` picks AVX-512F, AVX2 or scalar in that order on supported
x86-64 builds. Explicit `scalar`, `avx2` and `avx512f` select a single
implementation. Requesting an unavailable backend fails verification.
