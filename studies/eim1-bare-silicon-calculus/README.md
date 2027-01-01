# Bare-Silicon Wire Coding, Bank Swizzling, Pipeline Slack, and Coset ECC

Exact rational (`fractions.Fraction`, zero Python floats, zero external dependencies) verification of bare-silicon scheduling and coding mechanisms against standard electrical engineering and GPU baselines. Five candidate encodings that fail to beat standard baselines are recorded as killed negative controls.

## Verified mechanisms

- **Spatial-XOR 8-wire bus (`FPC-CAC`, crosstalk avoidance):** forbidding `010`/`101` via `11`-freeness on `y_i = x_i xor x_{i+1}` yields `|S_8| = 68 >= 64` words (rate `3/4`) with `max_Cc = 2` (`0` 3C/4C across `4,624` pairs). At `lambda_c = 4`, this gives `17/9 = 1.8889x` RC clock, `17/12 = 1.4167x` net bits/s/wire, and `rho(T_4C)^2 = 3 + 2*sqrt(2)`.

- **Sparse tensor activation bus:** on sparse activations (`p_nz = 1/10`, `C = 16`), a dot-header plus held Bus-Invert encoding cuts wire flips `9728/5337` (`~1.8227x`) and active bus cycles `80/13` (`~6.1538x`).

- **3-digit 32-bank SRAM swizzle.** `(x + 23*(x>>5) + 31*(x>>10)) & 31` maps each aligned row to 32 distinct banks. At base zero it is `1`-way at strides `2^0..2^10`. The worst case is `8`-way across strides `1..1024` and bases `0..1023`, which cover all conflict patterns.

  Two-digit XOR reaches `32`-way at stride `1024`. The Fibonacci skew `(21, 13)` reaches `15`-way at base zero and `16`-way at stride `527`, base `15`.

- **Rolling `C=8` pipeline jitter slack:** depth-8 rolling eliminates `224/224` stalls (`7744.50 -> 4400.25` cycles, `1.760x` over `wait_group 0`, `2.294x` over `C=2`). Under `+128`-cycle DRAM jitter, `C=6` slack (`[61.75, 70.75]` cyc) leaks to `4439.50` cycles whereas `C=8` slack (`[189.75, 198.75]` cyc) absorbs it with zero bubble, resolving why prior GPU timing measured `C=8` (`4490`) faster than `C=6` (`4506`).

- **Zero-wire coset-leader tag ECC:** flipping 1 of `M <= n` bits carries `floor(log2 M)` tag bits through unchanged XOR syndrome trees. On `[16,11,4]` (`M = 4`, `+2` tag bits), `D_1 = 1` and `D_2 = 4/5` (`80.0%`). On distance `d >= 6` (`M = 64`, `+6` tag bits), `D_1 = 1`, `D_2_total = 31/32` (`96.875%`), and `D_2_primary = 1` (`0%` silent primary corruption).

- **Embedded exact-rational certificates.** The checker verifies `4/4` pipeline and coding claims and rejects `8/8` invalid certificates without floating point or solver search.

## Five negative controls (baselines not beaten)

1. **Dot-wire NRZ (non-return-to-zero):** `2.0` b/trans loses to Bus-Invert `8+1` (`2048/837 = 2.4468` b/trans) and Gray (`510 -> 256` flips).

2. **Golden bank maps:** `(21x+13)&31` hits `32`-way (`S = 64, 128, 1024`), golden rotation is non-bijective (`31`-way at `S = 610`, `32`-way at `S = 987`), and `g_24 = 144` hits `18`-way (`S = 128`) and `32`-way (`S = 144`).

3. **Golden Sturmian clock (`987/1597`):** companion spectral check reports a `+27.75 dB` coherent electromagnetic interference spur vs LFSR `0.00 dB` (not recomputed inside the pure rational script).

4. **Literal `C=2` double-buffer at `lat = 252.25` cyc:** takes `10095.25` cycles (`2.294x` slower than `C=8`).

5. **Bulk tag vow (`12641/14336 < 1`):** misses `11.82%` of 1-bit flips vs `0%` for 1 parity bit; extended BCH `[64,45,8]` adds `+18` data bits over `[64,27,8]` at distance `d = 8`.

## Reproduce

```sh
cd studies/eim1-bare-silicon-calculus
./check.sh
```

`./check.sh` runs `verify_silicon_calculus.py` under `python3 -I -B`, `-I -O -B`, and `-I -B -W error`, checks byte-identical stdout (`559376d51b4f7226e53f16cd7ef20862cf6f240b5dec19bdc488e75834d9a22f`), and verifies `SHA256SUMS`.
