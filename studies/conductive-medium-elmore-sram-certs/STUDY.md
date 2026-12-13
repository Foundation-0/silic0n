# Conductive networks, Elmore delay and stationary SRAM energy

Run `./check.sh` on Linux with Python 3, GCC or Clang with signed 128-bit
overflow builtins and sanitizers, Lean 4.36.0 and
`$HOME/.local/bin/leanchecker`. The script regenerates the certificate in
a temporary directory, compares three Python modes and two C builds, then
builds and replays the proofs. The benchmark counts complete valid rows
per CPU second, excluding parsing and mutation tests.

## Dissipation at fixed terminals

Number the vertices below $n$ and orient each edge once. For the drop
$d_e v=v_i-v_j$, set $P(v)=\sum_e g_e(d_e v)^2$. Clear rational
voltages by a common factor $s$. Currents scale by $s$ and powers by
$s^2$. The Lean proof sums the signed endpoint contributions to obtain

$$
\sum_e g_e d_e v\,d_e h=\sum_i h_i\,\mathrm{net}_i(v)=0.
$$

At each vertex either the boundary fixes $h_i=0$ or interior balance
sets the net current to zero. Expansion gives $P(v+h)=P(v)+P(h)$.
With positive conductances, any edge with unequal endpoint perturbations
makes the increase strict. An unpinned component can shift by a constant
without cost.

* Two series arms $a,b$ between two terminals have a floating junction
  at $a/(a+b)$ under unit drive and effective conductance $ab/(a+b)$.
* At three terminals, eliminating the star center gives delta conductances
  $ab/s,bc/s,ca/s$ with $s=a+b+c$. Both currents and power agree.
* For a four-node bridge let $a,b$ be the upper and lower left arms,
  $c,d$ the right arms and $t$ the shunt. At unit drive define
  $s=(a+b)(c+d)+t(a+b+c+d)$, $X=a(c+d)+t(a+c)$ and
  $Y=c(a+b)+t(a+c)$. The interior potentials are $X/s,Y/s$.
  The effective conductance is $(bX+dY)/s$. Shunt current is
  $t(ad-bc)/s$, so balance is equivalent to $ad=bc$ for $t>0$.

For the negative control choose $a=d=2^{27}, b=a-1, c=a+1, t=1$.
The products differ by one. Binary64 rounds both to $2^{54}$ under
round-to-nearest. Only the C control uses floating point, with volatile
product stores before subtraction. The exact current is $1/s$.
The integer one is its numerator.

## Delay and crossover

A ladder with one capacitance $c$ after each resistance $r$ has
Elmore moment $rc\sum_{j=1}^N j=rcN(N+1)/2$. The separate equal-segment
model uses the leading wire term $A=\alpha N^2$, positive stage delay
$B$ and $D_m=A/m+mB$. Here $m$ counts segments including the driven
first stage. There are $m-1$ inserted buffers.

$$
(mD_m)^2-4m^2AB=(A-m^2B)^2.
$$

Consequently $D_m\ge 2N\sqrt{\alpha B}$, with equality exactly when
$A=m^2B$. Taking $m=N\ge1$ gives $D_N=(\alpha+B)N$. The exact
integer optimum satisfies $(m-1)mB\le A\le m(m+1)B$. Lean proves
sufficiency against every competitor. The tables choose the smaller
minimizer on ties.

There exists $m\ge2$ with $D_m<A$ exactly when $A>4B$, since
$m^2-4(m-1)=(m-2)^2$. Thus the first integer length is
$\lfloor\sqrt{4B/\alpha}\rfloor+1$. Against $D_1=A+B$, a given
$m>1$ wins iff $A>mB$, giving the first length
$\lfloor\sqrt{2B/\alpha}\rfloor+1$. The illustrative inputs
$r=3,c=2,\alpha=3,B=12$ give thresholds 5 and 3 respectively.

## Energy and the equality case

Factor out the common switching factor and $V_{dd}^2$. With
$E_{vn}=M C_{bus}$ and $E_{cim}=M C_{loc}+C_{acc}$,

$$
E_{vn}-K E_{cim}
=M(C_{bus}-(K+1)C_{loc})+(M C_{loc}-K C_{acc}).
$$

For positive inputs with both parentheses nonnegative, the universal
bound is **at least** $K$. Strict savings require at least one positive
parenthesis. At $K=8,M=64,C_{loc}=0.25$ fF and $C_{acc}=2$ fF,
a 2.25 fF bus gives exactly $144/18=8$. A 3 fF bus gives
$192/18=32/3>8$. These are illustrative planar CMOS SRAM design inputs.
They make no claim of process extraction or measured chip savings.
The model omits leakage, peripheral circuitry and additional conversions.

## Certificate format

`certificate.json` is canonical compact JSON with one trailing newline.
The ordered tables below contain signed integer rows. Each fraction
occupies two columns in reduced numerator, positive denominator order.
The four power columns are base power, perturbation power, doubled mixed
term and shifted power in cleared units.

| Table | Columns in order |
|---|---|
| series | a, b, h, scale, junction, effective fraction, powers |
| star | a, b, c, h, scale, center, three delta fractions, powers |
| bridge | a, b, c, d, t, h, k, scale, X, Y, effective fraction, shunt fraction, powers |
| ladder | N, r, c, moment |
| repeater | N, alpha, B, A, m, delay fraction, square gap, bare and driven thresholds |
| energy | M, bus, local, accumulator, K, two energies, ratio fraction, strict flag |
| cancellation | a, b, c, d, t, product difference, shunt fraction |

The star uses terminal voltages $1,0,-1$. Energy columns use 0.01 fF
units after factoring out voltage. Both readers enforce the input schedule
and independently check all derived columns. Python uses rational node
elimination and a discrete delay search. C uses determinants and adjacent
cost comparisons. Each reader increments each field in turn and reruns
the row check. A mutation class is one table-column pair. The shell also
tests whole-file forgeries with recomputed SHA-256 digests.
