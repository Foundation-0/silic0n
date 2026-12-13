# Pauli laws and finite Clifford actions

With low qubit first, a Pauli is $i^r X^x Z^z$. The masks $x,z$ are binary
and $r$ is taken modulo four. Multiplication has the form

$$
(x,z,r)(u,v,s)=(x\oplus u,z\oplus v,r+s+2z\cdot u).
$$

The commutator bit is $x\cdot v + z\cdot u$ modulo two.
`GROUP_PAULI2` orders the 16 two-qubit representatives with $r=0$ by
$x+4z$. For every ordered pair the three characters are the hexadecimal
output mask, phase exponent and commutator bit. Each checker also tests
associativity on all 4,096 triples. General input phases contribute the
same central factor to both associations.

## Generator actions

`GROUP_H`, `GROUP_S`, `GROUP_CNOT`, `GROUP_CZ` and `GROUP_SWAP` give the
images of $X_0,\dots,X_{n-1},Z_0,\dots,Z_{n-1}$ as comma-separated
three-digit `xzr` triples. Unary gates use one qubit. For CNOT the
control is 0. In the binary action matrix $M$ each column is an image
with its phase omitted. Each verifier checks the prescribed signed
images, their squares, and every entry of

$$
M^T\Omega M=\Omega,\qquad \Omega=\begin{pmatrix}0&I\\ I&0\end{pmatrix}
\quad\text{over }\mathbb F_2.
$$

Extending by the identity preserves the form on the remaining wires.
Python substitutes the generator images in Pauli products. C updates
the packed mask and exponent directly. The ring records separately
check the global phase of Clifford identities, which conjugation cannot
determine.

## Orders and completeness

`GROUP_ORDER1` and `GROUP_ORDER2` give two breadth-first searches. Each
part has the form `order/layer0,layer1,...` and a vertical bar separates
the phase-free and signed actions. Layers count elements by shortest word
length from the identity. A step appends a positive H or S on any wire,
or for two qubits a CNOT from 0 to 1, CZ or SWAP. Python uses sets of
tuples. C marks visited frames in a bitset indexed by the concatenated
six-bit Pauli images. The two-qubit queue has a checked upper limit of
11,520 entries.

To count symplectic bases, the first vector in dimension $2j$ has
$2^{2j}-1$ choices. Exactly $2^{2j-1}$ vectors pair to one with it.
Their span is nondegenerate. Repeat on its symplectic complement, giving

$$
|\operatorname{Sp}(2n,2)|=\prod_{j=1}^n (2^{2j}-1)2^{2j-1}.
$$

Each column has only two possible Hermitian signs for a fixed binary
image. There are at most $2^{2n}$ lifts per binary action. Two unitaries
with the same signed action differ by a scalar because their quotient
commutes with all $Z_j$ and hence is diagonal, then commutation with all
$X_j$ makes its diagonal constant. The enumerated images attain both
upper bounds.

| Qubits | Symplectic order | Projective Clifford order |
|---|---:|---:|
| 1 | 6 | 24 |
| 2 | 720 | 11,520 |
