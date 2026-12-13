# Certificate identities

Write $N=2^n$, $s(x)=(-1)^{f(x)}$, $H_{a,x}=(-1)^{a\cdot x}$ and $W=Hs$. The dot product is over $\mathbb F_2$. Addition of masks is XOR and $|a|$ counts set bits. The uniform measure gives every point mass $1/N$.

## Transform, energy and autocorrelation

Rows $a,b$ of $H$ multiply pointwise to row $a+b$. Each nonconstant row sums to zero by pairing points that differ in a selected coordinate. Symmetry now gives $H^2=NI$. Thus $HW=Ns$ and $\sum_a W(a)^2=N\sum_x s(x)^2=N^2$.

Define $\Delta(u)=\sum_x s(x)s(x+u)$. Substitution of $y=x+u$ gives the unnormalized Wiener–Khinchin identity

$$
(H\Delta)(a)=\sum_{x,y}H_{a,x}H_{a,y}s(x)s(y)=W(a)^2.
$$

It follows by inversion that flat squared spectrum $W(a)^2=N$ is equivalent to $\Delta(0)=N$ and $\Delta(u)=0$ for every nonzero $u$. In that case exactly half the input points change output for each nonzero shift.

For ANF, the coefficient of monomial $S$ is $\bigoplus_{x\subseteq S} f(x)$. Applying this map twice counts each $x\subseteq S$ with multiplicity $2^{|S|-|x|}$, odd precisely for $x=S$. The degree is the largest size of a monomial with coefficient one, with empty maximum set to zero.

## Nonlinearity and the bent obstruction

The distances to the linear form $a\cdot x$ and its complement are $(N-W(a))/2$ and $(N+W(a))/2$. For $M=\max_a |W(a)|$, Parseval gives $NM^2\ge N^2$, with equality exactly for flat magnitude. Hence

$$
\operatorname{nl}(f)=(N-M)/2\le 2^{n-1}-2^{n/2-1}.
$$

Each coefficient is an even integer for $n\ge1$. A square has even exponent at the prime 2, so odd $n$ precludes $M^2=2^n$. The checks bracket 8, 32 and 128 strictly between the consecutive squares of 2 and 3, 5 and 6, and 11 and 12, respectively. Rounding the upper root to an even integer gives the peak bounds in the [README](README.md). At $n=3$, truth byte 3 has distance 2 to the nearest of the 16 affine functions. Exhaustion gives maximum 2, strictly below $4-\sqrt{2}$.

For even $n=2m$ put $q=2^m$. The Maiorana–McFarland example takes the low and high halves $x,y$ as integers, sets $\pi(y)=(y+1)\bmod q$ and $g(y)=[y=q-1]$, and uses

$$
f(x,y)=x\cdot\pi(y)\oplus g(y).
$$

The sum over $x$ at frequency $(u,v)$ vanishes unless $\pi(y)=u$. The sole surviving term gives $W(u,v)=q(-1)^{g(y)+v\cdot y}$ with $y=\pi^{-1}(u)$. In particular $W(0,0)=-q$. More generally any bent function has $W(0)=N-2\operatorname{wt}(f)=\pm q$, so its truth weight is $(N\pm q)/2$. Balance would require $W(0)=0$.

For any bent sign vector $s$, define the dual sign vector $\tilde s=W/q$. Then $H\tilde s=Ns/q=qs$. This proves flatness of the dual and exact double duality.

### Rothaus degree bound

On the coordinate face $x\subseteq S$ of dimension $d$, only characters with support disjoint from $S$ have nonzero sum. Each contributes $2^d$. Inverting the bent spectrum, the sign sum on that face is therefore

$$
2^{d-m}\sum_{a\cap S=\varnothing}\tilde s(a).
$$

For $m\ge2$ and $d>m$ this is divisible by four. At $d=m+1$ the sum contains an even number $2^{m-1}$ of signs. For $d\ge m+2$ the prefactor suffices. The face weight, half the difference between $2^d$ and the sign sum, is even. Thus each ANF coefficient above degree $m$ vanishes. At $n=2$ the monomial $x_0x_1$ is bent of degree 2. See also the [degree theorem for bent functions](https://eprint.iacr.org/2018/1160.pdf#page=3).

## Influence and noise

Let $\mathrm{Inf}_i$ be the probability that flipping bit $i$ changes the value of $f$. The half-difference $(s(x)-s(x+e_i))/2$ has mean square $\mathrm{Inf}_i$. Its transform keeps exactly the coefficients with $a_i=1$. Parseval and summation give, for $I=\sum_i\mathrm{Inf}_i$,

$$
N^2 I=\sum_a |a|W(a)^2,\qquad
N^2(I-\operatorname{Var}(s))=\sum_{|a|\ge2} (|a|-1)W(a)^2,
$$

where $\operatorname{Var}(s)=1-(W(0)/N)^2$. This is the Poincaré inequality with an explicit gap. If the gap vanishes, $s$ is a real linear combination of the constant and single-coordinate characters. The product of any two distinct characters in this list has a unique unordered factor pair within the list. Since $s^2=1$, every such cross coefficient is zero. Exactly one coefficient remains, equal to $1$ or $-1$. These constants and signed dictators all attain equality.

For noise with independent flip probability $(1-\rho)/2$ per coordinate, the expected multiplier of character $a$ is $\rho^{|a|}$. The expected sign product is therefore $\mathrm{Stab}_\rho=N^{-2}\sum_a \rho^{|a|}W(a)^2$. For $0\le\rho\le1$ and $k\ge1$, the geometric sum gives $1-\rho\le1-\rho^k\le k(1-\rho)$. Thus

$$
(1-\rho)\operatorname{Var}(s)\le1-\mathrm{Stab}_\rho\le(1-\rho)I.
$$

The records use $\rho=1/2$. The direct shift calculation is $\sum_u 3^{n-|u|}\Delta(u)/(N4^n)$.

## Correlation immunity and Siegenthaler’s bound

Order $t$ means that fixing any set of at most $t$ coordinates to any assignment leaves the output distribution unchanged. Averaging the character expansion over the free coordinates retains exactly the terms supported on the fixed coordinates. By uniqueness of that expansion, immunity is equivalent to $W(a)=0$ for $1\le |a|\le t$. Resiliency also requires balance.

On each codimension-$t$ face, immunity gives the same integral number of ones. For codimension $r<t$, a face is a union of $2^{t-r}$ such faces, so its weight is even. Taking the fixed coordinates to be zero proves $\deg f\le n-t$ by the ANF formula. With balance, each codimension-$t$ face has weight $2^{n-t-1}$. For $0\le t\le n-2$ this too is even, giving $\deg f\le n-t-1$.

At $t=n-1$ the only possible supported frequency is the all-ones mask. Hence the balanced functions at this order are parity and its complement, both of degree 1. This endpoint is essential in [Siegenthaler’s bound](https://www.math.univ-paris13.fr/~carlet/book-fcts-Bool-vect-crypt-codes.pdf#page=313).

The family `resilient-k` takes parity on the low $k$ bits XOR the product of the remaining $n-k$ bits, with $2\le k\le n-2$. Fixing fewer than $k$ bits leaves a free parity bit. Fixing the entire low block exposes the biased product, proving exact order $k-1$. The degree is $n-k$. The unbalanced example `immune` multiplies the parities of two disjoint pairs. Fixing one coordinate preserves its truth density of $1/4$. Fixing a full pair can force zero.

A balanced order-$t$ function has at most $R=\sum_{j>t}\binom nj$ nonzero coefficients, so $RM^2\ge N^2$. For $n\ge2$ its distance to every nonconstant linear form is even because both truth weights are $N/2$. Thus all coefficients are divisible by four. The bound records use the smallest multiple of four satisfying this squared inequality.

## Binary32 scaling

The integer FWHT preserves the exact identity $\sum W^2=N^2$. The orthonormal version scales each butterfly by $1/\sqrt2$, so the target energy is $N$. Each binary32 stage rounds the sum and difference, then rounds each multiplication by `0x1.6a09e6p-1`. Its exact value is $11863283/2^{24}$. Squaring the adjacent rounding midpoints brackets $1/2$ strictly.

The generator uses an integer numerator over $2^{24j}$ after stage $j$ and rounds to 24 significant bits with ties to even. The C experiment uses binary32 arithmetic. The checker decodes the resulting bits in units of $2^{-149}$ before squaring. This isolates butterfly drift from reduction error. For the 16-variable adjacent-pair quadratic, the measured energy minus 65,536 is exactly $-16777215/1073741824$. Every integer energy residual is zero.
