import S1BMinimax.Dim7

/-
# Dimension nine (`N = 512`): the eight-number finite-field witness

`times128` is multiplication by `X^7` in `F_2[X] / (X^9 + X^4 + 1)`.  Its transpose has one fixed
point and seven orbits of length `73` on the input indices.  Giving these eight orbits the values
`3, -1, 3, 3, 3, -3, -3, -3` produces a vector whose spectrum takes only the values `58` and `-70`.
Hence `rho_cont(H_512) ≥ 58 / 3 = (29 / 24) · 16`, and the bent lift extends the ratio to every odd
dimension from nine on.
-/

namespace S1BMinimax

open Vec

/-! ## The linear map and its orbits -/

/-- Multiplication by `X` modulo `X^9 + X^4 + 1` on 9-bit words. -/
def timesX (x : Nat) : Nat := ((x <<< 1) &&& 511) ^^^ (if x.testBit 8 then 17 else 0)

/-- Multiplication by `X^7` modulo `X^9 + X^4 + 1`. -/
def times128 (x : Nat) : Nat := timesX (timesX (timesX (timesX (timesX (timesX (timesX x))))))

/-- Parity of the binary digits of a 9-bit word. -/
def parity9 (x : Nat) : Nat := (List.range 9).foldl (fun acc k => acc ^^^ (x >>> k &&& 1)) 0

/-- Transpose of `times128` with respect to `⟨i, x⟩ = popcount(i & x) mod 2`. -/
def times128T (i : Nat) : Nat :=
  (List.range 9).foldl (fun acc k => acc ||| (parity9 (i &&& times128 (2 ^ k)) <<< k)) 0

/-- Bit mask of `{x, T x, ..., T^(n-1) x}`. -/
def orbitMask (T : Nat → Nat) : Nat → Nat → Nat
  | 0, _ => 0
  | n + 1, x => 2 ^ x ||| orbitMask T n (T x)

/-- Index of the first mask containing `i`. -/
def maskIndex (masks : List Nat) (i : Nat) : Nat := masks.findIdx (fun w => w.testBit i)

/-- Orbits of `times128T` as bit masks, ordered by least member `0, 1, 2, 3, 4, 6, 7, 8`. -/
def inputMasks : List Nat :=
  [0x1,
   0x1100088000104800010260450c00080308350082b040001204000000402040607014802000c2000800000230805106c00001100020002840200000e004802,
   0x280017010210404048000000a104204000400001000828081a22405022010068a00a00400523010040088e00100004802108041000000000a8002020840024,
   0x401620004200000009222e40e200100200040400d00081000280042008498480001840840000000a2800500100069048000020020108808100109400100a0008,
   0x28804c800088022a20010019090a20011000308000804054000089020010081090000401108000100201000000400880004046c8040424001900481800010410,
   0x1000036824004010100400000000004408c10808265420015404001483001048000000200810000451020040c00140010004810082300800024020c640108040,
   0x100000000052c8004900100100002102302002400001000a0000001200020210040a01280420080841c27200480000211181020080052346005010081003080,
   0x86408000107080010200c0800004098804080003000002820041108804804002010010002528d04000208010182022200282000060c101480000020100600300]

/-- Orbits of `times128` as bit masks, ordered by least member `0, 1, 2, 3, 4, 6, 7, 12`. -/
def outputMasks : List Nat :=
  [0x1,
   0x82600002102043000200040000410000044c1c22000048c100102408402004408000000801010000c080800450080201800180c84300104270020e0001800202,
   0x6800800800080040080102010000200a5000400840000030310200400004000160a00021480852e010050000a10230841700000400d408200801600020040024,
   0x200400b02100e402490348800089100118140000020000008402008008002000089040410040800020e2200010002682040000008069c020401000c014808,
   0x14006c800080840110c0004031045400010200910002000844010004058848100115220000802010000071100a40040000480a03340000000420001000020410,
   0x80000604100100018018a00b80240082020040a74860400008081820200841642040030008002000000400014495000840010080120000050008110488040,
   0x10331840428a08000400004028120a00002003501010000641a02001022200008104282460005051800000080000000122420002001008080002602102180,
   0x194100400100000250228004200000402800000808810028a8001103041110808004090002009002a60008904208028000011008002c00101089048c0201000]

theorem inputMasks_eq :
    inputMasks = [0, 1, 2, 3, 4, 6, 7, 8].map (orbitMask times128T 73) := by decide +kernel

theorem outputMasks_eq :
    outputMasks = [0, 1, 2, 3, 4, 6, 7, 12].map (orbitMask times128 73) := by decide +kernel

/-- The maps are transposes of each other. -/
theorem times128_transpose_basis : ∀ i k : Fin 9,
    parity9 (times128T (2 ^ i.1) &&& 2 ^ k.1) = parity9 (2 ^ i.1 &&& times128 (2 ^ k.1)) := by
  decide +kernel

/-- Each input class is stable under `times128T`, and the eight masks cover all 512 indices. -/
theorem inputMasks_invariant : ∀ i : Fin 512, maskIndex inputMasks i.1 < 8 ∧
    times128T i.1 < 512 ∧ maskIndex inputMasks (times128T i.1) = maskIndex inputMasks i.1 := by
  decide +kernel

/-- Each output class is stable under `times128`, and the eight masks cover all 512 indices. -/
theorem outputMasks_invariant : ∀ i : Fin 512, maskIndex outputMasks i.1 < 8 ∧
    times128 i.1 < 512 ∧ maskIndex outputMasks (times128 i.1) = maskIndex outputMasks i.1 := by
  decide +kernel

/-! ## The witness and its spectrum -/

/-- The eight orbit values. -/
def a9Vals : List Int := [3, -1, 3, 3, 3, -3, -3, -3]

/-- The witness: constant on the orbits of `times128T`, `‖a9‖_∞ = 3`. -/
def a9 : Vec 9 := ofFn 9 (fun i => a9Vals.getD (maskIndex inputMasks i) 0)

theorem maxAbs_a9 : maxAbs a9 = 3 := by decide +kernel

/-- Number of coordinates equal to `c`. -/
def countEq (c : Int) {m : Nat} (x : Vec m) : Int := sum (map (fun a => if a = c then 1 else 0) x)

/-- **Two-valued spectrum**: every entry of `H a9` is `58` or `-70`, with multiplicities `292` and
`220`. -/
theorem fwht_a9_two_valued :
    (∀ i, i < 512 → get (fwht 9 a9) i = 58 ∨ get (fwht 9 a9) i = -70) ∧
    countEq 58 (fwht 9 a9) = 292 ∧ countEq (-70) (fwht 9 a9) = 220 := by
  refine ⟨(all_iff_get (fun a => a = 58 ∨ a = -70) (fwht 9 a9)).1 ?_, ?_, ?_⟩
  · exact all_of_allB (p := fun a => decide (a = 58 ∨ a = -70)) (fun _ => of_decide_eq_true) _
      (by decide +kernel)
  · decide +kernel
  · decide +kernel

/-- **`rho_cont(H_512) ≥ 58 / 3`.** -/
theorem rho_cont_m9_ge_58_3 : AttainsMinimax 9 3 58 a9 := attains_of_check (by decide +kernel)

/-- Dual weights, constant on the orbits of `times128`, total mass `5256 = 72 · 73`. -/
def p9 : Vec 9 := ofFn 9 (fun i => [0, 0, 0, 17, 21, 0, 17, 17].getD (maskIndex outputMasks i) 0)

/-- Output sign pattern of `a9`. -/
def s9 : Vec 9 := signOf (fwht 9 a9)

/-- The matching dual certificate for the sign pattern `s9`. -/
theorem p9_certificate : All (fun a => 0 ≤ a) p9 ∧ sum p9 = 5256 ∧
    sum p9 * 58 = 3 * l1 (fwht 9 (mul s9 p9)) :=
  ⟨all_of_allB (p := fun a => decide (0 ≤ a)) (fun _ => of_decide_eq_true) _ (by decide +kernel),
    by decide +kernel, by decide +kernel⟩

/-- `58 / 3` is the exact optimum among inputs whose output signs are `s9`. -/
theorem s9_optimum {M R : Int} {u : Vec 9} (hu : ∀ j, j < 512 → ((get u j).natAbs : Int) ≤ M)
    (hR : ∀ i, i < 512 → R ≤ get s9 i * get (fwht 9 u) i) : 3 * R ≤ 58 * M := by
  obtain ⟨h1, h2, h3⟩ := p9_certificate
  have h := dual_upper_bound (signOf_isSign _) ((all_iff_get _ _).1 h1) h2 (by omega) hu hR
  rw [h2] at h3
  have h4 : l1 (fwht 9 (mul s9 p9)) = 101616 := by omega
  change 5256 * R ≤ M * l1 (fwht 9 (mul s9 p9)) at h
  rw [h4] at h
  omega

/-! ## All odd dimensions -/

/-- **Every odd `m ≥ 9`**: margin `2^r · 58 / 3` in dimension `9 + 2 r`. -/
theorem rho_cont_all_odd_ge_9 (r : Nat) :
    ∃ v : Vec (9 + 2 * r), AttainsMinimax (9 + 2 * r) 3 (2 ^ r * 58) v :=
  bent_tensor_minimax rho_cont_m9_ge_58_3 r

/-- **Every odd `m ≥ 7`**: margin `2^r · 2704 / 327` in dimension `7 + 2 r`. -/
theorem rho_cont_all_odd_ge_7 (r : Nat) :
    ∃ v : Vec (7 + 2 * r), AttainsMinimax (7 + 2 * r) 327 (2 ^ r * 2704) v :=
  bent_tensor_minimax rho_cont_m7_ge_2704_327 r

/-- `2^r · 58 / 3 = (29 / 24) · 2^(4 + r)`, cleared of denominators. -/
theorem ratio_m9 (r : Nat) : 24 * ((2 : Int) ^ r * 58) = 29 * 2 ^ (4 + r) * 3 := by
  rw [Int.pow_add, show (2 : Int) ^ 4 = 16 from rfl]; omega

/-- `2^r · 2704 / 327 = (338 / 327) · 2^(3 + r)`, cleared of denominators. -/
theorem ratio_m7 (r : Nat) : (2 : Int) ^ r * 2704 = 338 * 2 ^ (3 + r) := by
  rw [Int.pow_add, show (2 : Int) ^ 3 = 8 from rfl]; omega

end S1BMinimax
