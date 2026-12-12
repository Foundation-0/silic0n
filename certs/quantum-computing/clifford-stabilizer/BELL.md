# Contextuality and Bell certificates

Each record uses `|` between fields. The order of settings is 00, 01, 10,
11. The symbol `r` denotes the positive square root of 2. Python and C
both recompute the mathematical claims from finite witnesses.

## Two parity obstructions

The first four fields of `BELL_SQUARE` and `BELL_GHZ` give the Pauli words,
signs of the equations, a binary multiplier and the claimed optima. Write
a deterministic value as $(-1)^x$. An incidence matrix $C$ and sign bits
$b$ would require $Cx=b$ over the binary field. Both records supply a vector
$y$ of ones. The checkers verify $y^T C=0$ and $y^T b=1$ and enumerate the
attainable scores.

* The square, in row order, is

  | | | |
  |---|---|---|
  | XI | IX | XX |
  | IZ | ZI | ZZ |
  | XZ | ZX | YY |

  Each of the six commuting triples multiplies to the identity with the
  indicated sign. Only the last column is negative. Every observable occurs
  twice. All 512 assignments are checked and the maximum is five equations.
  The operator products give all six for every state.
* The GHZ record uses six variables, one per site and local axis X or Y.
  The four global observables commute, have product $-I$ and swap the
  components of $(|000\rangle+|111\rangle)/\sqrt2$ with signs $+,-,-,-$.
  Equivalently the signed observables stabilize the state. All 64 local
  assignments yield a Mermin value of $2$ or $-2$. The quantum value is $4$.

Python tracks binary X and Z masks and powers of $i$. C multiplies
individual Pauli letters, tests local conflicts and counts incidences.

## CHSH geometry and measurements

`BELL_FACET` lists the signs of $S/2$ on all deterministic strategies
$(a_0,a_1,b_0,b_1)$ in lexicographic order with $+1$ first. Every strategy
gives $|S|=2$. Convexity extends the bound to their hull. Each rank triple
counts all vertices, the positive equality set and the negative equality set,
in that order. Appending a constant coordinate makes rank equal to affine
dimension plus one.

| Coordinates besides the constant | Ranks | Facet dimension |
|---|---|---|
| Four correlators and four local means | 9, 8, 8 | 7 |
| Four correlators | 5, 4, 4 | 3 |

Python eliminates over the rationals. C computes lower bounds modulo 3.
A nonzero minor there remains nonzero over the rationals. The column count
gives the ambient upper bound and the nontrivial CHSH equality removes
one dimension for each face.

`BELL_PHI` uses the Bell state $|\Phi^+\rangle=(|00\rangle+|11\rangle)/\sqrt2$.
The singlet would be $|\Psi^-\rangle$. The readout circuits run left to
right followed by Z measurement. Lowercase denotes the adjoint gate.

| Setting | Circuit | $U^\dagger Z U$ |
|---|---|---|
| Alice 0 | `I` | $Z$ |
| Alice 1 | `H` | $X$ |
| Bob 0 | `sHtHS` | $(Z+X)/\sqrt2$ |
| Bob 1 | `sHTHS` | $(Z-X)/\sqrt2$ |

Both implementations verify unitarity and these axes. Python contracts
the observables with the Bell vector using complex pairs over
$\mathbb Q(\sqrt2)$. C evaluates all four joint amplitudes in each setting
over the cyclotomic ring and checks normalization. The correlator signs
are `+++-`, each magnitude is $\sqrt2/2$, and their CHSH combination is
$0+2\sqrt2$.

`BELL_PR` lists twice the probabilities in outcome order ++, +−, −+, −−.
The uniform marginals obey no-signalling. Perfect correlations in three
settings and perfect anticorrelation in the fourth reach the algebraic
maximum $4$. The comparison $16>8$ of squared scores rules out quantum
realization by the bound below.

## Two exact sums of squares

`BELL_SOS` encodes each square by a positive weight followed by four
coefficients in order $A_0,A_1,B_0,B_1$. The two lists certify the
following identities. Put $r=\sqrt2$ and $S=A_0(B_0+B_1)+A_1(B_0-B_1)$.

$$
2rI-S=\frac r2\left(A_0-\frac{B_0+B_1}{r}\right)^2
      +\frac r2\left(A_1-\frac{B_0-B_1}{r}\right)^2.
$$

Doubling this identity still leaves $1/r$ inside each square. For a
certificate entirely over $\mathbb Z[\sqrt2]$, take
$V=A_0+A_1-rB_0$ and $W=rA_0-B_0-B_1$. The second list verifies

$$
4rI-2S=(V-W)^\dagger(V-W)+(r-1)(V^\dagger V+W^\dagger W).
$$

Here $r-1>0$ since $r>0$ and $r^2=2>1$. The verifiers expand both sums
formally with self-adjoint generators. They cancel identical adjacent
generators and commute different parties. Products $B_0B_1$ and $B_1B_0$
retain their separate coefficients, as do the two orders of Alice's
settings. Python reduces words with stacks. C uses a constant slot and
16 ordered slots. The identities bound every representation by positivity.
Negating Alice's two observables also gives the lower bound.

## C arithmetic bounds

The finite witnesses constrain every operand before arithmetic. No
unbounded decimal conversion occurs here. The largest classical
enumeration has 512 assignments. The modular elimination uses residues
0 through 2. Each readout contains at most two Hadamards, so after
extracting their denominators the coefficient norm (sum of absolute
values) is at most 2 for Alice and 4 for Bob. A joint amplitude numerator
has norm at most 16, a probability numerator at most 256 and a correlation
numerator at most 1024. The common-denominator rescaling multiplies by at
most 2, so the CHSH accumulator is bounded by 8192. In the SOS expansion
a doubled literal has both coefficients at most 2 in magnitude. A triple
product has both at most 72 and at most 48 products enter a slot. These
bounds include all intermediate sums and fit a signed 16-bit integer.
