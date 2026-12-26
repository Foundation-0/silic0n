# Weight-to-Wire Coding (`TFP6` into `S_8`) and 32-Bank SRAM Swizzle

Pure Python standard-library verifier using exact rational arithmetic (`fractions.Fraction`, zero floats, zero GPU) to map 64-state `TFP6` weights onto the 68 crosstalk-free 8-wire codewords `S_8`, and to simulate 32-bank shared memory conflicts on `sm_86`. The same script also runs the companion exact-rational zonotope checks in Part B.

## Verified results (Part A)

- **Codebook and four control symbols:** core 64 odd integers `{-63..+63}` cover `8192/8192` (`100%`) of `Dory 2.0 4B` `L5.k_proj` weights and `8191/8192` (`99.9878%`) of `L3.down_proj`. Exact 2-opt assignment leaves four spare symbols (`0x39, 0x66, 0x79, 0x99`) for spike escape (`8193/8192 = 1.000122x` cycle cost), sync, zero-block skip, and parity.

- **Energy-delay product (`lambda_c = 4`, `Dory L3.down_proj`):** with coupled wire energy and Miller clock `9` vs `17`, optimized `S_8` reaches `EDP = 128.418` (`EDP/wire = 16.052`, `Area-EDP = 171.224`). That beats `6w` offset by `3.3477x` (`4.4636x`/wire), `6w` Sign-Gray by `2.4754x` (`3.3005x`/wire), `7w` Bus-Invert by `2.3081x` (`2.6379x`/wire), lex `S_8` by `1.6064x`, and `FP8 E4M3` by `3.7461x`.

- **32-bank `sm_86` shared memory simulation:** the 3-digit swizzle `(x + 23*(x>>5) + 31*(x>>10)) & 31` reaches `1`-way (zero conflicts) across structure-of-arrays `WD-CSD v6` metadata (`256 B` stride `64w` vs `2D-XOR` `2w`; `512 B` vs `4w`) and `TFP6 64x64` tiles (`s=1..1024w` vs `2D-XOR` `32w`).

## Negative controls

1. **Low coupling raw energy (`lambda_c < 1.3527`):** `7w` Bus-Invert achieves lower raw switching energy than `S_8` below the exact crossover `54285167/40131350` (`~1.3527`), although `S_8` still wins EDP, Area-EDP, and EDP/wire across `lambda_c in {1, 2, 4, 6}`.

2. **Array-of-structures `264 B` (`s = 66w`):** natural `+2w` padding gives `2`-way raw conflicts, while `2D-XOR` hits `16`-way and the 3-digit swizzle hits `8`-way. Keep `WD-CSD v6` metadata in structure-of-arrays layout (`256 B + 4 B + 4 B`).

## Reproduce

```sh
cd studies/tfp6-s8-weight-to-wire
./check.sh
```

`./check.sh` runs `verify_tfp6_s8_codesign.py` under `-I -B`, `-I -O -B`, and `-I -B -W error`, checks byte-identical stdout (`3f0826c1d4636d2fa2ddbec03259ffd2fee1a379de191557568f6bef87dfd1bd`, `PAYLOAD_SHA256=c1750b4358f541a9e4d51e1538db1fca6f20a88e26cb92d23058648c16a32e1c`), and verifies `SHA256SUMS`.
