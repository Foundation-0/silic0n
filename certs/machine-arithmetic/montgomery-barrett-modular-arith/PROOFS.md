# Bounds and counterexamples

A correction subtracts $N$ once if the current value is at least $N$.
It preserves the residue class. The unique representative in $[0,N)$ is
the canonical residue. All divisions with a floor below are Euclidean
quotients of non-negative integers.

## Montgomery reduction

Let $R=2^k$ and let $1<N<R$ be odd. Then $\gcd(N,R)=1$, so both
$N'=-N^{-1}\bmod R$ and $R^{-1}\bmod N$ exist. Start with $0\le T<RN$
and set $m=((T\bmod R)N')\bmod R$.

**Divisibility.** Choose integers $c,d$ with $NN'+1=cR$ and
$m=TN'-dR$. Substitution gives

$$
T+mN=T(1+NN')-dRN=R(Tc-dN).
$$

Hence $t=(T+mN)/R$ is an integer. The choice of $m$ is unique in
$[0,R)$ because multiplication by $N$ permutes the residues modulo $R$.

**Congruence and canonical reduction.** Reducing $Rt=T+mN$ modulo $N$
and multiplying by $R^{-1}$ gives $t\equiv TR^{-1}\pmod N$.
The following bound puts $t$ in the range where one correction yields
the canonical residue. We write $\operatorname{REDC}(T)$ for that result.

**Sharp range.** Both summands in the numerator are non-negative and

$$
R(2N-t)=(RN-T)+(R-m)N>0.
$$

The largest possible $t$ is exactly $2N-1$. Take $T=RN+N-R$,
which lies in $[0,RN)$ since $1<N<R$. Then $T\equiv N\pmod R$,
so $m=R-1$ and $T+mN=R(2N-1)$. For example, $N=5$, $R=8$ and
$T=37$ give $t=9$. Omitting the correction would leave $9$ in place of $4$.

**Multiplication in the Montgomery domain.** Write
$\widetilde a=aR\bmod N$ and $\widetilde b=bR\bmod N$. Their product
is less than $N^2<RN$. The congruence and uniqueness of canonical residues give

$$
\operatorname{REDC}(\widetilde a\,\widetilde b)
=abR\bmod N=\widetilde{ab}.
$$

Applying REDC again gives $ab\bmod N$. Addition modulo $N$ also preserves
the encoding by distributivity, so a number-theoretic transform can keep
both data and multipliers encoded. The certificates use $R=2^{16}$ for
$3329$, $R=2^{32}$ for $8380417$, $998244353$ and $2^{31}-1$, and
$R=2^{64}$ for $2^{61}-1$. The argument needs no primality assumption.

**Even moduli.** If $N$ is even, every multiple of $N$ is even modulo $R$.
Neither $1$ nor $-1$ is attainable. In particular, for $N=6$, $R=16$
and $T=1$, all sixteen choices of $m$ give an odd $T+mN$.

**First failure above the input range.** At $T=RN$ we have $m=0$ and
$t=N$, so a single correction gives zero. In fact

$$
R(2N-t)=((R+1)N-T)+(R-1-m)N.
$$

The right side stays positive for every $0\le T<(R+1)N$.
At $T=(R+1)N$ we have $m=R-1$ and $t=2N$, leaving $N$ after one
correction. With $N=5$ and $R=8$ the endpoint $40$ succeeds and
the first failure occurs at $45$.

## Barrett reduction

Take $B=2^w$ with $w,k\ge1$, $N\ge2$ and $D=B^{k-1}\le N<B^k$.
Put $M=B^{2k}$ and $0\le x<M$. Write $M=\mu N+d$ with $0\le d<N$.
These hypotheses allow either parity of $N$.

The quotient estimates differ in how much of the input they retain.
Write $x=H+\ell$, where $\ell$ is the discarded part. Divide
$H\mu=qM+u$ with $0\le u<M$ and set $r=x-qN$. Expanding gives

$$
Mr=M\ell+Hd+uN.
$$

Since $0\le H<M$, each of $Hd$ and $uN$ lies in $[0,MN)$.

**Full product.** With $\ell=0$ the estimate is $q=\lfloor x\mu/M\rfloor$
and $0\le r<2N$. The estimate falls short of $\lfloor x/N\rfloor$
by at most one, so a two-correction example is impossible for this formula.
One correction can be necessary. With $B=2$, $k=3$, $N=5$ and $x=63$,
we get $M=64$, $\mu=12$, $q=11$ and $r=8$, which reduces to $3$.

**Limb truncation.** Set $\ell=x\bmod D$, so $H=D\lfloor x/D\rfloor$ and

$$
q=\left\lfloor\frac{\lfloor x/D\rfloor\mu}{B^{k+1}}\right\rfloor.
$$

Here $0\le\ell<D\le N$, so the extra term $M\ell$ gives $0\le r<3N$.
Two corrections suffice. For the same $B,k,N$ with $x=55$, the estimate
is $\lfloor13\cdot12/16\rfloor=9$ and $r=10$. One correction leaves
$5$ and the second gives zero.

Products of canonical operands also attain this case. Each row uses $B=2$,
$x=ab$ and the truncated estimate. The first correction leaves a value
at least $N$ in every row.

| $N$ | $k$ | $a$ | $b$ | $q$ | $r$ | After one | After two |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 3329 | 12 | 3328 | 3323 | 3320 | 6664 | 3335 | 6 |
| 998244353 | 30 | 998244352 | 998244346 | 998244343 | 1996488713 | 998244360 | 7 |
| 998244358 | 30 | 998244357 | 998244357 | 998244354 | 1996488717 | 998244359 | 1 |
| 1000000000 | 30 | 999999999 | 999999996 | 999999993 | 2000000004 | 1000000004 | 4 |

### Why the constants 2 and 3 are sharp

For any integer $s\ge0$ take $z=2^s$, $B=2$ and $k=2s+3$. Then
$D=4z^2$ and $M=4D^2$. Choose $N=D+z$, so $D<N<2D$.
The identity $M=4(D-z)N+D$ gives $\mu=4(D-z)$.

For the full product take $x=M-1$. Since $0<\mu<M$, the quotient
is $\mu-1$ and $r=2N-z-1$.

For truncation put $j=4z-1$ and take
$x=M-(j-1)D-1=(4D-j)D+D-1$. This is in $[0,M)$ since $0<j<4D$.
The discarded part is $D-1$. As $B^{k+1}=4D$, the division

$$
(4D-j)\mu=(\mu-j)4D+4(D-z)
$$

has remainder strictly between zero and $4D$. Thus $q=\mu-j$ and
$r=3N-4z-1$. In particular $r-2N=(z-1)(4z+1)\ge0$.
Since $N=4z^2+z$, the ratios $(z+1)/N$ and $(4z+1)/N$ both tend to zero
as $s$ increases. The respective ratios $r/N$ approach $2$ and $3$ from below.

## A binary64 product with the wrong residue

Consider separate multiplication, division, floor, multiplication and
subtraction with binary64 rounding to nearest, ties to even. Let
$N=998244353$ and $a=b=N-2=998244351$. The exact product is

$$
p=996491784303411201=(N-4)N+4>2^{53}.
$$

The inputs are exactly representable. Around $p$ the spacing of
53-bit significands is $2^{59-52}=128$. The nearest multiple of $128$
is $P=p-1=996491784303411200$. The exact ratio $P/N=N-4+3/N$
lies less than half a spacing from the integer $N-4$, since
$3/N<2^{-24}$ and the spacing here is $2^{29-52}=2^{-23}$.
Rounding followed by the floor therefore gives $998244349$.

Multiplying this quotient by $N$ gives $996491784303411197=P-3$,
which also rounds to $P$. The subtraction is exactly zero. The correct
residue is $4$, giving a signed error of $-4$. Each rounding lies
strictly inside its two adjacent midpoints, so rational comparisons
alone certify the outcome.

## Word arithmetic

Let $R=2^{32}$ and $x=ab$ for two unsigned words. The native routines keep
intermediate values in unsigned 64-bit lanes. The limits below justify the
widths independently of any particular test stream.

**Montgomery carry.** The low words of $x$ and $mN$ sum to either zero or
$R$ by divisibility. There is a carry exactly when $mN\bmod R$ is non-zero.
Consequently

$$
t=\lfloor x/R\rfloor+\lfloor(mN+R-1)/R\rfloor.
$$

The second numerator is at most $(R-1)^2+R-1<R^2$. The sum of the two
quotients is less than $2N$ and the corrected word fits below $R$.

**High half of a product.** Write $x=x_1R+x_0$ and $y=y_1R+y_0$.
The kernels compute

$$
u=x_1y_0+\lfloor x_0y_0/R\rfloor,\qquad
v=x_0y_1+(u\bmod R).
$$

Expanding $xy$ in base $R$ gives

$$
\lfloor xy/R^2\rfloor=x_1y_1+\lfloor u/R\rfloor+\lfloor v/R\rfloor.
$$

Each of $u$ and $v$ is at most $(R-1)^2+R-1$. The final sum fits since
$xy<R^4$. For full Barrett take $y=\lfloor R^2/N\rfloor$. Even when
$q$ occupies two words, its product with $N$ fits because $qN\le x<R^2$.

**Scaled reciprocal.** For binary truncation with $k$ the bit length of
$N$, take $y=\mu 2^{63-k}$ and replace $x$ in the high-half multiplication
by $\lfloor x/2^{k-1}\rfloor$. Dividing by $2^{64}$ then gives precisely the
truncated quotient above. Since $N\ge2^{k-1}$, $y\le2^{64}$.
Equality occurs for a power of two. In that case use $y=2^{63}$ and
shift the input by $k-2$ instead. The result is
$\lfloor\lfloor x/2^{k-2}\rfloor/2\rfloor=\lfloor x/N\rfloor$.
In both Barrett paths $r<3N<2^{34}$, so even a signed 64-bit comparison
gives the correct correction mask.
