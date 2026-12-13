# Exact Clifford+T witnesses

The 14 `RING_` records each contain four fields joined by `|`. The fields give a chronological circuit, a decimal count of T and inverse T gates, the row-major unitary, and the row-major table of Born probabilities for **every** computational basis input. Semicolons separate matrix entries. Qubit 0 is the least significant bit of a basis index. `C01` denotes CNOT from 0 to 1 and `D1` applies the inverse of T to qubit 1. The verifier also checks the canonical gate sequence associated with the record ID.

## Arithmetic and checks

Write $w=e^{i\pi/4}$. The tuple `a,b,c,d,k` denotes
$(a+bw+cw^2+dw^3)/2^k$. The modulus is $w^4+1$, and conjugation sends
$(a,b,c,d)$ to $(a,-d,-c,-b)$. The real subring has $c=0$, $d=-b$ because
$w-w^3=\sqrt{2}$. We encode its entries as `a,b,k` for $(a+b\sqrt{2})/2^k$.
A positive denominator exponent requires at least one odd coefficient.

Both parsers require canonical decimal integers, coefficient magnitudes below $2^{63}$ and $0\le k\le63$. Each ring payload is at most 16,384 bytes with up to 200 gates. Python multiplies polynomials and reduces their high powers. C computes with pairs of Gaussian integers using $w^2=i$, checks signed 128-bit operations, and rejects any arithmetic overflow or intermediate exponent above 126. The C boundary tests in `tools/bounds.c` include both signed extrema and malformed decimal and dyadic representations.

Python builds embedded gates and multiplies matrices. C updates pairs of matrix rows or phases individual rows. Both check the claimed matrix against the word, verify $U^\dagger U=I$, recompute each probability from the corresponding amplitude, and check that each probability column sums to one.

* `H`, `S`, `T` and `CNOT` test the elementary matrices. H uses $(w-w^3)/2$ and T has diagonal $(1,w)$.
* `H2`, `S4` and `HS3` give $H^2=S^4=I$ and $(HS)^3=wI$. The chronological word for the last identity begins with S.
* `BORN` applies H, T, H to $|0\rangle$ and checks the two probabilities $(2\pm\sqrt{2})/4$.
* `MAGIC` prepares $T|+\rangle=|0\rangle/\sqrt{2}+(1+i)|1\rangle/2$. These two stabilizer vectors give rank at most two. Checking both possible signs for each of X, Y and Z excludes rank one. A single-qubit Clifford maps the Z stabilizer of $|0\rangle$ to a signed Pauli, so preparation from $|0\rangle$ requires at least one T or inverse T gate. The word uses one.

## CCZ and Toffoli

`CCZ` computes linear parities using CNOT gates and applies T or its inverse to them. For bits $a,b,c$ the exponent modulo 8 is

$$
a+b+c-(a\oplus b)-(a\oplus c)-(b\oplus c)+(a\oplus b\oplus c)=4abc.
$$

The linear action returns every bit to its input value. The check includes the exact diagonal with final entry $-1$. `TOFFOLI` surrounds this word with H on wire 2. Its matrix must agree entry by entry with the permutation exchanging indices 3 and 7, including the global phase.

There is a seven-gate lower bound **within the three-wire CNOT and phase-polynomial model**. Write $p_s(x)=s\cdot x\bmod 2$ and $\chi_r(x)=(-1)^{p_r(x)}$. For every nonzero mask $r$, the verifiers check

$$
\sum_x\chi_r(x)p_s(x)=-4\delta_{rs},
\qquad
\sum_x\chi_r(x)4x_0x_1x_2\equiv4\pmod 8.
$$

Consequently every coefficient of a nonzero parity in any such realization is odd. Each of the seven parities needs at least one T or inverse T. This proves optimality for the phase part in the specified model. It leaves unrestricted Clifford+T minimization outside the claim.

## Two Ross–Selinger style approximation witnesses

`RS5` and `RS13` each supply a 16-T circuit and a dyadic solution of the norm equation $u^*u+t^*t=1$. Both verifiers check the entire completion and an exact error inequality for a diagonal rotation,

$$
U=\begin{pmatrix}u&-t^*\\t&u^*\end{pmatrix},
\qquad
V=\operatorname{diag}(p-iq,p+iq)/r,
\qquad p^2+q^2=r^2.
$$

For $D=r(U-V)$, direct multiplication gives $D^\dagger D=L I$ where $L=|ru-(p-iq)|^2+|rt|^2$. Python checks the Gram matrix and C uses the first column after checking the completion. The positive margin $r^2-256L$ certifies $\|U-V\|_2<1/16$ in operator norm. Opposite-sign terms in $a+b\sqrt{2}$ are compared using $a^2$ and $2b^2$.

| Record | $(p,q,r)$ | $L$ | $r^2-256L$ |
| --- | --- | --- | --- |
| `RS5` | $(3,4,5)$ | $(595-420\sqrt{2})/16$ | $-9495+6720\sqrt{2}$ |
| `RS13` | $(5,12,13)$ | $(5057-3575\sqrt{2})/16$ | $-80743+57200\sqrt{2}$ |

These are fixed synthesis witnesses. The checks establish the words, costs and errors without claiming a general synthesis algorithm or optimal T counts for the rotations.

## Binary64 contrast

`DRIFT` checks $(HT)^{100}$, with each step applying T then H. Run
`python3 -I -B tools/drift.py` to compare naive binary64 updates with the exact ring computation after 1, 10 and 100 steps. It prints the maximum absolute entry of the Gram residual and the phase deviation of the upper-left amplitude from a rounded exact reference. Rounding the reference also contributes to the displayed phase difference. The exact Gram residual is identically zero. The contrast runs separately from verification.
