import S1Hadamard.Injectivity

/-
# Exact two-stage Q15.16 -> binary16 circuit

A model of a fixed-point multiply-accumulate unit with gauge `2^p`:

1. every product `w_j x_j 2^p` is rounded (nearest, ties away) to a multiple of `2^-16`;
2. the products are summed exactly and saturated to the signed Q15.16 range;
3. the sum is rounded (nearest, ties away) to binary16.

Numbers are represented by exact integers: a Q15.16 value `v` means `v · 2^-16`, a finite binary16
value `r` means `r · 2^-24` (`2^-24` is the subnormal step).  This is a mathematical model; its
agreement with physical hardware is an empirical matter outside this file.
-/

namespace S1Hadamard

open Vec

/-! ## The binary16 grid -/

/-- Exact binary16 results.  `fin r` is the value `r · 2^-24`. -/
inductive F16 where
  | fin : Int → F16
  | posInf : F16
  | negInf : F16
deriving DecidableEq

/-- Finite binary16 grid in units of `2^-24`: significand of at most `t = 11` bits and exponent
offset `e ≤ 29`, i.e. subnormal step `2^-24`, `e_min = -14`, `e_max = 15`. -/
def IsF16 (r : Int) : Prop := ∃ q e : Nat, q < 2 ^ 11 ∧ e ≤ 29 ∧ (r = (q * 2 ^ e : Nat) ∨ r = -(q * 2 ^ e : Nat))

/-- Round `n · 2^-24` to binary16, ties away from zero, overflowing at `2^16 = 2^40 · 2^-24`. -/
def f16RNA (n : Int) : F16 :=
  if 2 ^ 40 ≤ roundRNA 11 n then .posInf
  else if roundRNA 11 n ≤ -2 ^ 40 then .negInf
  else .fin (roundRNA 11 n)

/-- The largest finite binary16 value is `65504 = 2047 · 2^5`; `65519` still rounds to it and
`65520` overflows. -/
theorem f16RNA_overflow_threshold :
    f16RNA (65504 * 2 ^ 24) = .fin (65504 * 2 ^ 24) ∧ f16RNA (65519 * 2 ^ 24) = .fin (65504 * 2 ^ 24) ∧
    f16RNA (65520 * 2 ^ 24) = .posInf ∧ f16RNA (-65520 * 2 ^ 24) = .negInf :=
  ⟨by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel⟩

/-- `65504 · 2^24 = 2047 · 2^29` is the largest element of the grid. -/
theorem isF16_max : IsF16 (65504 * 2 ^ 24) :=
  ⟨2047, 29, by decide +kernel, by decide +kernel, Or.inl (by decide +kernel)⟩

theorem rep_isF16 {z : Nat} (hz : Rep 11 z) (hb : z < 2 ^ 40) : ∃ q e, q < 2 ^ 11 ∧ e ≤ 29 ∧ z = q * 2 ^ e := by
  rcases hz with h | ⟨k, q, rfl, h1, h2⟩
  · exact ⟨z, 0, h, by omega, by rw [Nat.pow_zero, Nat.mul_one]⟩
  · refine ⟨q, k + 1, h2, ?_, by rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm]⟩
    apply Nat.le_of_not_lt; intro hc
    have a1 : 2 ^ 29 ≤ 2 ^ k := Nat.pow_le_pow_right (by omega) (by omega)
    have a2 := Nat.mul_le_mul h1 a1
    have e : 2 * (2 ^ (11 - 1) * 2 ^ 29) = 2 ^ 40 := by decide +kernel
    omega

/-- Every finite output of `f16RNA` is a genuine binary16 number. -/
theorem f16RNA_mem_grid {n r : Int} (h : f16RNA n = .fin r) : IsF16 r := by
  unfold f16RNA at h
  by_cases c1 : 2 ^ 40 ≤ roundRNA 11 n
  · rw [ite_eq_left c1] at h; exact F16.noConfusion h
  · rw [ite_eq_right c1] at h
    by_cases c2 : roundRNA 11 n ≤ -2 ^ 40
    · rw [ite_eq_left c2] at h; exact F16.noConfusion h
    · rw [ite_eq_right c2] at h
      have hr := F16.fin.inj h
      subst hr
      rw [← natCast_two_pow] at c1 c2
      rcases int_cases n with ⟨a, rfl⟩ | ⟨a, rfl⟩
      · rw [roundRNA_nat] at c1 ⊢
        obtain ⟨q, e, h1, h2, h3⟩ := rep_isF16 (rnaN_rep (t := 11) (by omega) a) (by omega)
        exact ⟨q, e, h1, h2, Or.inl (by rw [h3])⟩
      · rw [roundRNA_neg_nat] at c2 ⊢
        obtain ⟨q, e, h1, h2, h3⟩ := rep_isF16 (rnaN_rep (t := 11) (by omega) a) (by omega)
        exact ⟨q, e, h1, h2, Or.inr (by rw [h3])⟩

/-! ## The circuit -/

/-- `n / 2^k` rounded to nearest, ties away from zero, on magnitudes. -/
def divPowN (k n : Nat) : Nat := (2 * n + 2 ^ k) / (2 * 2 ^ k)

/-- `n / 2^k` rounded to nearest, ties away from zero. -/
def rnaDivPow (k : Nat) (n : Int) : Int := oddExt (divPowN k) n

/-- Product `w · x · 2^p` rounded (ties away) to Q15.16, in units of `2^-16`.
The exact value in these units is `w · x · 2^(p + 16)`. -/
def q1516_rna_prod (p w x : Int) : Int :=
  if 0 ≤ p + 16 then w * x * 2 ^ (p + 16).toNat else rnaDivPow (-(p + 16)).toNat (w * x)

/-- Saturating Q15.16 accumulator output. -/
inductive Q1516 where
  | fin : Int → Q1516
  | posInf : Q1516
  | negInf : Q1516
deriving DecidableEq

/-- `≥ +32768` overflows to `+∞`; `< -32768` overflows to `-∞`. -/
def sat_q1516 (s : Int) : Q1516 :=
  if 32768 * 2 ^ 16 ≤ s then .posInf else if s < -32768 * 2 ^ 16 then .negInf else .fin s

/-- Second stage: Q15.16 to binary16 (`2^-16 = 2^8 · 2^-24`). -/
def f16RNA_from_q1516 : Q1516 → F16
  | .fin s => f16RNA (s * 2 ^ 8)
  | .posInf => .posInf
  | .negInf => .negInf

/-- The two-stage circuit for one matrix row. -/
def h13Eval (p : Int) {m : Nat} (row x : Vec m) : F16 :=
  f16RNA_from_q1516 (sat_q1516 (sum (zip (q1516_rna_prod p) row x)))

/-- Ideal single rounding of `S · 2^p` to binary16, for `p ≥ -24`. -/
def f16Ideal (p S : Int) : F16 := f16RNA (S * 2 ^ (p + 24).toNat)

/-! ## (a) Lossless gauge window -/

theorem h13_two_pow_split {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) :
    (2 : Int) ^ (p + 16).toNat * 2 ^ (-p).toNat = 2 ^ 16 := by
  rw [← Int.pow_add]; congr 1; omega

/-- Every product is exact in the window: `prod · 2^(-p) = w · x · 2^16`, i.e. the stored value
`prod · 2^-16` equals `w · x · 2^p` with no rounding. -/
theorem h13_product_exact {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) (w x : Int) :
    q1516_rna_prod p w x * 2 ^ (-p).toNat = w * x * 2 ^ 16 := by
  unfold q1516_rna_prod
  rw [ite_eq_left (by omega), Int.mul_assoc, h13_two_pow_split h1 h2]

theorem h13_sum_exact {p : Int} (h1 : -16 ≤ p) {m : Nat} (row x : Vec m) :
    sum (zip (q1516_rna_prod p) row x) = dot row x * 2 ^ (p + 16).toNat := by
  have e : zip (q1516_rna_prod p) row x = zip (fun a b => 2 ^ (p + 16).toNat * (a * b)) row x := by
    refine zip_congr (fun a b => ?_) row x
    unfold q1516_rna_prod
    rw [ite_eq_left (by omega), Int.mul_comm]
  rw [e, sum_zip_smul, Int.mul_comm]; rfl

theorem rnaN_le_two_mul {t : Nat} (ht : 2 ≤ t) {n : Nat} (hn : n ≠ 0) : rnaN t n < 2 * n := by
  have ht1 : 1 ≤ t := by omega
  rcases binade_cases ht1 n with h | ⟨k, h1, h2⟩
  · rw [rnaN_small h]; omega
  · obtain ⟨q, -, -, h3, h4, -⟩ := rnaN_form ht1 h1 h2
    have hh := Nat.two_pow_pos k
    have a1 : 1 ≤ 2 ^ (t - 1) := Nat.two_pow_pos _
    have a2 := Nat.mul_le_mul_right (2 ^ (k + 1)) a1
    rw [Nat.one_mul, Nat.pow_succ 2 k] at a2
    rw [Nat.pow_succ 2 k] at h1
    rw [h3]; omega

/-- Magnitudes up to `2^39` round to finite binary16 values. -/
theorem f16RNA_finite {n : Int} (h1 : -2 ^ 39 ≤ n) (h2 : n ≤ 2 ^ 39) :
    f16RNA n = .fin (roundRNA 11 n) := by
  have e39 : (2 : Int) ^ 39 = 549755813888 := by decide +kernel
  have e40 : (2 : Int) ^ 40 = 1099511627776 := by decide +kernel
  have hb : roundRNA 11 n < 2 ^ 40 ∧ -2 ^ 40 < roundRNA 11 n := by
    rw [e40]
    rw [e39] at h1 h2
    rcases int_cases n with ⟨a, rfl⟩ | ⟨a, rfl⟩
    · rw [roundRNA_nat]
      by_cases ha : a = 0
      · subst ha; rw [rnaN_zero]; exact ⟨by omega, by omega⟩
      · have := rnaN_le_two_mul (show 2 ≤ 11 by omega) ha
        exact ⟨by omega, by omega⟩
    · rw [roundRNA_neg_nat]
      by_cases ha : a = 0
      · subst ha; rw [rnaN_zero]; exact ⟨by omega, by omega⟩
      · have := rnaN_le_two_mul (show 2 ≤ 11 by omega) ha
        exact ⟨by omega, by omega⟩
  unfold f16RNA
  rw [ite_eq_right (by omega), ite_eq_right (by omega)]

theorem h13_scale_split {p : Int} (h1 : -16 ≤ p) (S : Int) :
    S * 2 ^ (p + 16).toNat * 2 ^ 8 = S * 2 ^ (p + 24).toNat := by
  rw [Int.mul_assoc, ← Int.pow_add]; congr 2; omega

/-- **(a) Lossless gauge window.**  For every `-16 ≤ p ≤ -1`, every row and every integer input
whose exact inner product `S` satisfies `-32768 · 2^(-p) ≤ S < 32768 · 2^(-p)`, the circuit returns
exactly the scaled ideal value `roundRNA 11 S · 2^p` (that is, `roundRNA 11 S · 2^(p+24)` units of
`2^-24`). -/
theorem h13_lossless_gauge_window {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) {m : Nat}
    (row x : Vec m) (hlo : -32768 * 2 ^ (-p).toNat ≤ dot row x)
    (hhi : dot row x < 32768 * 2 ^ (-p).toNat) :
    h13Eval p row x = .fin (roundRNA 11 (dot row x) * 2 ^ (p + 24).toNat) := by
  have hsplit := h13_two_pow_split h1 h2
  have hpos := two_pow_pos_int (p + 16).toNat
  have b1 := Int.mul_le_mul_of_nonneg_right hlo (show 0 ≤ (2 : Int) ^ (p + 16).toNat by omega)
  have b2 := Int.mul_lt_mul_of_pos_right hhi hpos
  rw [Int.mul_assoc, Int.mul_comm (2 ^ (-p).toNat), hsplit] at b1 b2
  unfold h13Eval
  rw [h13_sum_exact h1]
  unfold sat_q1516
  rw [ite_eq_right (by omega), ite_eq_right (by omega)]
  show f16RNA (dot row x * 2 ^ (p + 16).toNat * 2 ^ 8) = _
  have e16 : (2 : Int) ^ 16 = 65536 := by decide +kernel
  have e8 : (2 : Int) ^ 8 = 256 := by decide +kernel
  have e39 : (2 : Int) ^ 39 = 549755813888 := by decide +kernel
  have hf := f16RNA_finite (n := dot row x * 2 ^ (p + 16).toNat * 2 ^ 8)
    (by rw [e39, e8]; omega) (by rw [e39, e8]; omega)
  rw [hf, h13_scale_split h1, roundRNA_scale_pow2]

/-- In the window the two-stage circuit equals the ideal single rounding of `S · 2^p`. -/
theorem h13_eq_ideal {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) {m : Nat}
    (row x : Vec m) (hlo : -32768 * 2 ^ (-p).toNat ≤ dot row x)
    (hhi : dot row x < 32768 * 2 ^ (-p).toNat) :
    h13Eval p row x = f16Ideal p (dot row x) := by
  have hsplit := h13_two_pow_split h1 h2
  have hpos := two_pow_pos_int (p + 16).toNat
  have b1 := Int.mul_le_mul_of_nonneg_right hlo (show 0 ≤ (2 : Int) ^ (p + 16).toNat by omega)
  have b2 := Int.mul_lt_mul_of_pos_right hhi hpos
  rw [Int.mul_assoc, Int.mul_comm (2 ^ (-p).toNat), hsplit] at b1 b2
  have e16 : (2 : Int) ^ 16 = 65536 := by decide +kernel
  have e8 : (2 : Int) ^ 8 = 256 := by decide +kernel
  have e39 : (2 : Int) ^ 39 = 549755813888 := by decide +kernel
  rw [h13_lossless_gauge_window h1 h2 row x hlo hhi]
  unfold f16Ideal
  have hf := f16RNA_finite (n := dot row x * 2 ^ (p + 16).toNat * 2 ^ 8)
    (by rw [e39, e8]; omega) (by rw [e39, e8]; omega)
  rw [h13_scale_split h1, roundRNA_scale_pow2] at hf
  exact hf.symm

/-- `|⟨row, x⟩| ≤ 128 N` for a `±1` row and int8 data. -/
theorem dot_sign_int8 : ∀ {m : Nat} (row x : Vec m), IsSign row →
    All (fun a => -128 ≤ a ∧ a ≤ 127) x → -(2 ^ m * 128) ≤ dot row x ∧ dot row x ≤ 2 ^ m * 128
  | _, .leaf r, .leaf a, hr, hx => by
    show -(2 ^ 0 * 128) ≤ r * a ∧ r * a ≤ 2 ^ 0 * 128
    rw [Int.pow_zero]
    have hx' : -128 ≤ a ∧ a ≤ 127 := hx
    rcases hr with h | h <;> subst h <;> exact ⟨by omega, by omega⟩
  | _, .node (m := m) r s, .node u v, hr, hx => by
    have h1 := dot_sign_int8 r u hr.1 hx.1
    have h2 := dot_sign_int8 s v hr.2 hx.2
    have e : dot (Vec.node r s) (Vec.node u v) = dot r u + dot s v := rfl
    rw [e, Int.pow_succ, Int.mul_assoc]
    rw [show (2 : Int) * 128 = 128 * 2 by omega, ← Int.mul_assoc]
    exact ⟨by omega, by omega⟩

/-- **(a′)** At `N = 256` every int8 vector is inside the window for every `-16 ≤ p ≤ -1`. -/
theorem h13_int8_256_lossless {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) {row x : Vec 8}
    (hr : IsSign row) (hx : All (fun a => -128 ≤ a ∧ a ≤ 127) x) :
    h13Eval p row x = .fin (roundRNA 11 (dot row x) * 2 ^ (p + 24).toNat) := by
  obtain ⟨b1, b2⟩ := dot_sign_int8 row x hr hx
  have e : (2 : Int) ^ 8 = 256 := by decide +kernel
  rw [e] at b1 b2
  have h : (2 : Int) ≤ 2 ^ (-p).toNat := by
    have := Nat.pow_le_pow_right (show 0 < 2 by omega) (show 1 ≤ (-p).toNat by omega)
    rw [← natCast_two_pow]; omega
  exact h13_lossless_gauge_window h1 h2 row x (by omega) (by omega)

/-- Row `i` of `A = H diag(d)`. -/
def signedRow (m : Nat) (d : Vec m) (i : Nat) : Vec m := mul (sylvesterRow m i) d

theorem signedRow_sign {m : Nat} {d : Vec m} (hd : IsSign d) (i : Nat) : IsSign (signedRow m d i) := by
  unfold IsSign signedRow
  rw [all_iff_get]
  intro j hj
  rw [get_zip]
  rcases (all_iff_get _ _).1 (sylvesterRow_sign m i) j hj with h | h <;>
    rcases (all_iff_get _ _).1 hd j hj with h' | h' <;> rw [h, h'] <;> decide

theorem signedHad_eq_dot_row {m : Nat} (d x : Vec m) (i : Nat) :
    Vec.get (signedHad m d x) i = dot (signedRow m d i) x := by
  unfold signedHad signedRow
  rw [fwht_eq_sylvester]
  unfold dot
  congr 1
  apply ext_get; intro j _; simp only [get_zip]; rw [Int.mul_assoc]

/-- **End to end.**  For int8 data at `N = 256` and any gauge in the window, output `i` of the
circuit is the scaled `i`-th coordinate of `roundRNA_vec 11 (A x)`, from which
`int8_256_binary16_decodable` recovers `x` exactly. -/
theorem h13_outputs_eq_rounded_transform {p : Int} (h1 : -16 ≤ p) (h2 : p ≤ -1) {d x : Vec 8}
    (hd : IsSign d) (hx : All (fun a => -128 ≤ a ∧ a ≤ 127) x) (i : Nat) :
    h13Eval p (signedRow 8 d i) x =
      .fin (Vec.get (roundRNA_vec 11 (signedHad 8 d x)) i * 2 ^ (p + 24).toNat) := by
  unfold roundRNA_vec
  rw [get_map, signedHad_eq_dot_row]
  exact h13_int8_256_lossless h1 h2 (signedRow_sign hd i) hx

/-! ## (b) Upper boundary `p = 0` -/

/-- **(b)** At `p = 0` the saturation is asymmetric: an exact sum `+32768` becomes `+∞`, while
`-32768` is returned exactly (`-32768 · 2^24` units of `2^-24`). -/
theorem h13_p0_asymmetry {m : Nat} (row x : Vec m) :
    (dot row x = 32768 → h13Eval 0 row x = .posInf) ∧
    (dot row x = -32768 → h13Eval 0 row x = .fin (-32768 * 2 ^ 24)) := by
  refine ⟨fun h => ?_, fun h => ?_⟩
  · unfold h13Eval
    rw [h13_sum_exact (by omega), h]; decide +kernel
  · unfold h13Eval
    rw [h13_sum_exact (by omega), h]; decide +kernel

/-- **(b′)** Both cases occur for int8 data at `N = 256`, and the ideal rounding is finite in both,
so `p = -1` is the last lossless gauge. -/
theorem h13_p0_int8_witness :
    h13Eval 0 (const 8 (-1)) (const 8 (-128)) = .posInf ∧
    f16Ideal 0 (dot (const 8 (-1)) (const 8 (-128))) = .fin (32768 * 2 ^ 24) ∧
    h13Eval 0 (const 8 1) (const 8 (-128)) = .fin (-32768 * 2 ^ 24) ∧
    f16Ideal 0 (dot (const 8 1) (const 8 (-128))) = .fin (-32768 * 2 ^ 24) :=
  ⟨by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel⟩

/-! ## (c) Lower boundary `p = -17` -/

theorem sum_zip_const_zero (f : Int → Int → Int) (h : ∀ a, f a 0 = 0) : ∀ {m : Nat} (r : Vec m),
    sum (zip f r (const m 0)) = 0
  | _, .leaf a => h a
  | _, .node (m := m) u v => by
    show sum (zip f u (const m 0)) + sum (zip f v (const m 0)) = 0
    rw [sum_zip_const_zero f h u, sum_zip_const_zero f h v]; rfl

theorem sum_zip_tile_first (f : Int → Int → Int) (h : ∀ a, f a 0 = 0) (r s u v a b c e : Int) :
    ∀ k : Nat, sum (zip f (tile4 (k + 2) r s u v) (first4 (k + 2) a b c e)) =
      f r a + f s b + (f u c + f v e)
  | 0 => rfl
  | k + 1 => by
    show sum (zip f (tile4 (k + 2) r s u v) (first4 (k + 2) a b c e)) +
      sum (zip f (tile4 (k + 2) r s u v) (const (k + 2) 0)) = _
    rw [sum_zip_tile_first f h r s u v a b c e k, sum_zip_const_zero f h]; omega

/-- The alternating row `(+1, -1, +1, -1, ...)` is row `1` of the Sylvester matrix. -/
theorem alternating_row_eq : ∀ k : Nat, sylvesterRow (k + 2) 1 = tile4 (k + 2) 1 (-1) 1 (-1)
  | 0 => by decide +kernel
  | k + 1 => by
    have h : 1 < 2 ^ (k + 2) := by
      have := Nat.pow_le_pow_right (show 0 < 2 by omega) (show 1 ≤ k + 2 by omega)
      omega
    show (if 1 < 2 ^ (k + 2) then Vec.node (sylvesterRow (k + 2) 1) (sylvesterRow (k + 2) 1) else _) = _
    rw [ite_eq_left h, alternating_row_eq k]; rfl

/-- **(c)** At `p = -17`, on the row `(+1, -1, +1, -1, ...)` and `x = (0, 1, 1026, -1026, 0, ...)`,
for every `N = 2^m ≥ 4`: the exact sum is `2051` (value `2051 · 2^-17 = 1025.5 · 2^-16`), whose ideal
rounding is `1026 · 2^-16`; the circuit accumulates `-1 + 513 + 513 = 1025` and returns
`1025 · 2^-16`. -/
theorem h13_pneg17_divergence {m : Nat} (hm : 2 ≤ m) :
    dot (sylvesterRow m 1) (first4 m 0 1 1026 (-1026)) = 2051 ∧
    f16Ideal (-17) (dot (sylvesterRow m 1) (first4 m 0 1 1026 (-1026))) = .fin (1026 * 2 ^ 8) ∧
    sum (zip (q1516_rna_prod (-17)) (sylvesterRow m 1) (first4 m 0 1 1026 (-1026))) = 1025 ∧
    h13Eval (-17) (sylvesterRow m 1) (first4 m 0 1 1026 (-1026)) = .fin (1025 * 2 ^ 8) ∧
    h13Eval (-17) (sylvesterRow m 1) (first4 m 0 1 1026 (-1026)) ≠
      f16Ideal (-17) (dot (sylvesterRow m 1) (first4 m 0 1 1026 (-1026))) := by
  obtain ⟨k, rfl⟩ : ∃ k, m = k + 2 := ⟨m - 2, by omega⟩
  have e1 : dot (sylvesterRow (k + 2) 1) (first4 (k + 2) 0 1 1026 (-1026)) = 2051 := by
    unfold dot
    rw [alternating_row_eq, sum_zip_tile_first _ (fun a => Int.mul_zero a)]; rfl
  have z : ∀ a, q1516_rna_prod (-17) a 0 = 0 := by
    intro a; unfold q1516_rna_prod; rw [Int.mul_zero]; decide +kernel
  have e2 : sum (zip (q1516_rna_prod (-17)) (sylvesterRow (k + 2) 1)
      (first4 (k + 2) 0 1 1026 (-1026))) = 1025 := by
    rw [alternating_row_eq, sum_zip_tile_first _ z]; decide +kernel
  have e3 : h13Eval (-17) (sylvesterRow (k + 2) 1) (first4 (k + 2) 0 1 1026 (-1026)) =
      .fin (1025 * 2 ^ 8) := by
    unfold h13Eval; rw [e2]; decide +kernel
  have e4 : f16Ideal (-17) 2051 = .fin (1026 * 2 ^ 8) := by decide +kernel
  rw [e1, e3, e4]
  exact ⟨rfl, rfl, e2, rfl, by decide +kernel⟩

/-- The individual products at `p = -17`: `-1 · 2^-17` is a tie and rounds away to `-1 · 2^-16`,
the other two are exact. -/
theorem h13_pneg17_products :
    q1516_rna_prod (-17) (-1) 1 = -1 ∧ q1516_rna_prod (-17) 1 1026 = 513 ∧
    q1516_rna_prod (-17) (-1) (-1026) = 513 :=
  ⟨by decide +kernel, by decide +kernel, by decide +kernel⟩

end S1Hadamard
