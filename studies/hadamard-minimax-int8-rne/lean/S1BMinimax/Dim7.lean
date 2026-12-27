import S1BMinimax.Core

/-
# Dimension seven (`N = 128`)

* `rho_bool_m7_exact`: the best Boolean input has `min |H r| = 8`.
* `rho_cont_m7_ge_2704_327`: an explicit rational input reaches `2704 / 327 > 8`, and a dual
  certificate shows this is optimal for its own output sign pattern.
* `rho_cont_m7_lt_513_47`: no input in the cube reaches `513 / 47`.
-/

namespace S1BMinimax

open Vec

/-! ## Finite search and summation helpers -/

/-- Constructive dichotomy for a decidable coordinate property. -/
theorem exists_or_all {P : Int → Prop} [DecidablePred P] : ∀ {m : Nat} (x : Vec m),
    (∃ i, i < 2 ^ m ∧ P (get x i)) ∨ All (fun a => ¬ P a) x
  | _, .leaf a => by
    by_cases h : P a
    · exact Or.inl ⟨0, by rw [Nat.pow_zero]; omega, h⟩
    · exact Or.inr h
  | _, .node (m := m) u v => by
    rcases exists_or_all (P := P) u with ⟨i, hi, h⟩ | hu
    · refine Or.inl ⟨i, by rw [Nat.pow_succ]; omega, ?_⟩
      show P (if i < 2 ^ m then get u i else get v (i - 2 ^ m))
      rw [ite_eq_left hi]; exact h
    · rcases exists_or_all (P := P) v with ⟨i, hi, h⟩ | hv
      · refine Or.inl ⟨i + 2 ^ m, by rw [Nat.pow_succ]; omega, ?_⟩
        show P (if i + 2 ^ m < 2 ^ m then get u (i + 2 ^ m) else get v (i + 2 ^ m - 2 ^ m))
        rw [ite_eq_right (by omega), Nat.add_sub_cancel]; exact h
      · exact Or.inr ⟨hu, hv⟩

theorem get_le_sum : ∀ {m : Nat} (x : Vec m), All (fun a => 0 ≤ a) x → 0 ≤ sum x ∧
    ∀ i, i < 2 ^ m → get x i ≤ sum x
  | _, .leaf a, h => ⟨h, fun _ _ => Int.le_refl _⟩
  | _, .node (m := m) u v, h => by
    have h1 := get_le_sum u h.1
    have h2 := get_le_sum v h.2
    refine ⟨Int.add_nonneg h1.1 h2.1, fun i hi => ?_⟩
    rw [Nat.pow_succ] at hi
    show (if i < 2 ^ m then get u i else get v (i - 2 ^ m)) ≤ sum u + sum v
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]
      have := h1.2 i c
      omega
    · rw [ite_eq_right c]
      have := h2.2 (i - 2 ^ m) (by omega)
      omega

/-- Sum a pointwise inequality `k|a| + j a² + q(a) ≤ c`. -/
theorem sum_quad {k j c : Int} {q : Int → Int} : ∀ {m : Nat} (x : Vec m),
    All (fun a => k * (a.natAbs : Int) + j * (a * a) + q a ≤ c) x →
    k * l1 x + j * normSq x + sum (map q x) ≤ 2 ^ m * c
  | _, .leaf a, h => by rw [Int.pow_zero, Int.one_mul]; exact h
  | _, .node (m := m) u v, h => by
    have h1 := sum_quad u h.1
    have h2 := sum_quad v h.2
    show k * (l1 u + l1 v) + j * (normSq u + normSq v) + (sum (map q u) + sum (map q v)) ≤ _
    rw [Int.pow_succ, Int.mul_assoc, Int.mul_left_comm, Int.mul_add, Int.mul_add]
    omega

theorem sum_map_zero : ∀ {m : Nat} (x : Vec m), sum (map (fun _ => 0) x) = 0
  | _, .leaf _ => rfl
  | _, .node u v => by
    show sum (map (fun _ => 0) u) + sum (map (fun _ => 0) v) = 0
    rw [sum_map_zero u, sum_map_zero v]; rfl

/-- If `n` is not strictly between `p` and `q`, then `(p + q) n ≤ n² + p q`. -/
theorem quad_gap {p q n : Int} (hpq : p ≤ q) (h : n ≤ p ∨ q ≤ n) :
    (p + q) * n ≤ n * n + p * q := by
  have key : 0 ≤ (n - p) * (n - q) := by
    rcases h with h | h
    · have := Int.mul_nonneg (show 0 ≤ p - n by omega) (show 0 ≤ q - n by omega)
      rw [show (n - p) * (n - q) = (p - n) * (q - n) by
        rw [← Int.neg_mul_neg, Int.neg_sub, Int.neg_sub]]
      exact this
    · exact Int.mul_nonneg (by omega) (by omega)
  rw [Int.sub_mul, Int.mul_sub, Int.mul_sub, Int.mul_comm n q] at key
  rw [Int.add_mul]
  omega

theorem natAbs_sq_int (a : Int) : (a.natAbs : Int) * (a.natAbs : Int) = a * a := by
  rw [← Int.natCast_mul]; exact Int.natAbs_mul_self

/-! ## Residues of the spectrum of an odd vector -/

/-- `h ≡ c + 2 ℓ (mod 4)` with `ℓ` affine on the index bits. -/
def AffMod4 : {m : Nat} → Vec m → Prop
  | _, .leaf _ => True
  | _, .node u v => AffMod4 u ∧ ∃ e : Int, (e = 0 ∨ e = 2) ∧ All2 (fun a b => (b - a - e) % 4 = 0) u v

/-- `h ≡ c + 4 ℓ (mod 8)` with `ℓ` affine on the index bits. -/
def AffMod8 : {m : Nat} → Vec m → Prop
  | _, .leaf _ => True
  | _, .node u v => AffMod8 u ∧ ∃ e : Int, (e = 0 ∨ e = 4) ∧ All2 (fun a b => (b - a - e) % 8 = 0) u v

theorem get_fwht_add {m : Nat} (x y : Vec m) (i : Nat) :
    get (fwht m (add x y)) i = get (fwht m x) i + get (fwht m y) i := by
  rw [fwht_add, get_zip]

theorem get_fwht_sub {m : Nat} (x y : Vec m) (i : Nat) :
    get (fwht m (sub x y)) i = get (fwht m x) i - get (fwht m y) i := by
  rw [fwht_sub, get_zip]

/-- Every integer spectrum is affine modulo four in the sense of `AffMod4`. -/
theorem fwht_affMod4 : ∀ (m : Nat) (z : Vec m), AffMod4 (fwht m z)
  | 0, .leaf _ => trivial
  | m + 1, .node u v => by
    refine ⟨fwht_affMod4 m (add u v), if parity v = 0 then 0 else 2, ?_, ?_⟩
    · by_cases c : parity v = 0
      · rw [ite_eq_left c]; exact Or.inl rfl
      · rw [ite_eq_right c]; exact Or.inr rfl
    · rw [all2_iff_get]
      intro i hi
      have hp := (all_iff_get _ _).1 (fwht_common_parity m v) i hi
      rw [get_fwht_sub, get_fwht_add]
      have hp2 : parity v = 0 ∨ parity v = 1 := by unfold parity; omega
      rcases hp2 with c | c
      · rw [ite_eq_left c]; omega
      · rw [ite_eq_right (by omega)]; omega

theorem affMod8_double : ∀ {m : Nat} (h : Vec m), AffMod4 h → AffMod8 (smul 2 h)
  | _, .leaf _, _ => trivial
  | _, .node u v, h => by
    obtain ⟨h1, e, he, h2⟩ := h
    refine ⟨affMod8_double u h1, 2 * e, by omega, ?_⟩
    rw [all2_iff_get] at h2 ⊢
    intro i hi
    have := h2 i hi
    rw [get_map, get_map]; omega

theorem exists_half {m : Nat} (y : Vec m) (hy : All (fun a => a % 2 = 0) y) :
    ∃ z : Vec m, y = smul 2 z := by
  refine ⟨map (fun a => a / 2) y, ?_⟩
  apply ext_get; intro i hi
  have := (all_iff_get _ _).1 hy i hi
  rw [get_map, get_map]; omega

theorem add_even_of_odd {m : Nat} {x y : Vec m} (hx : All (fun a => a % 2 = 1) x)
    (hy : All (fun a => a % 2 = 1) y) : All (fun a => a % 2 = 0) (add x y) := by
  rw [all_iff_get] at *
  intro i hi
  have h1 := hx i hi
  have h2 := hy i hi
  rw [get_zip]; omega

theorem parity_odd : ∀ {m : Nat} (x : Vec (m + 1)), All (fun a => a % 2 = 1) x → parity x = 0
  | 0, .node (.leaf a) (.leaf b), h => by
    have h1 : a % 2 = 1 := h.1
    have h2 : b % 2 = 1 := h.2
    show (a + b) % 2 = 0
    omega
  | m + 1, .node u v, h => by
    have h1 := parity_odd u h.1
    have h2 := parity_odd v h.2
    unfold parity at *
    show (sum u + sum v) % 2 = 0
    omega

/-- For an odd vector of length at least four all outputs share one even residue modulo four. -/
theorem odd_mod4 {m : Nat} (x : Vec (m + 2)) (h : All (fun a => a % 2 = 1) x) :
    All (fun a => a % 4 = 0) (fwht (m + 2) x) ∨ All (fun a => a % 4 = 2) (fwht (m + 2) x) := by
  match x, h with
  | .node u v, h =>
    obtain ⟨z, hz⟩ := exists_half _ (add_even_of_odd h.1 h.2)
    have hv := fwht_common_parity (m + 1) v
    rw [parity_odd v h.2] at hv
    have hzp := fwht_common_parity (m + 1) z
    have main : ∀ c : Int, parity z = c → All (fun a => a % 4 = 2 * c) (fwht (m + 2) (.node u v)) := by
      intro c hc
      have h1 : All (fun a => a % 4 = 2 * c) (fwht (m + 1) (add u v)) := by
        rw [hz, fwht_smul, all_iff_get]
        intro i hi
        have := (all_iff_get _ _).1 hzp i hi
        have hc2 : c = 0 ∨ c = 1 := by rw [← hc]; unfold parity; omega
        rw [get_map]; omega
      refine ⟨h1, ?_⟩
      show All (fun a => a % 4 = 2 * c) (fwht (m + 1) (sub u v))
      rw [all_iff_get] at *
      intro i hi
      have a1 := h1 i hi
      have a2 := hv i hi
      rw [get_fwht_add] at a1
      rw [get_fwht_sub]; omega
    have hz2 : parity z = 0 ∨ parity z = 1 := by unfold parity; omega
    rcases hz2 with c | c
    · exact Or.inl (main 0 c)
    · exact Or.inr (main 1 c)

/-- For an odd vector of length at least eight the spectrum is affine modulo eight. -/
theorem odd_affMod8 {m : Nat} (x : Vec (m + 3)) (h : All (fun a => a % 2 = 1) x) :
    AffMod8 (fwht (m + 3) x) := by
  match x, h with
  | .node u v, h =>
    obtain ⟨z, hz⟩ := exists_half _ (add_even_of_odd h.1 h.2)
    have hd : ∀ e : Int, All (fun a => (2 * a + e) % 8 = 0) (fwht (m + 2) v) →
        All2 (fun a b => (b - a - e) % 8 = 0) (fwht (m + 2) (add u v)) (fwht (m + 2) (sub u v)) := by
      intro e he
      rw [all2_iff_get]
      intro i hi
      have := (all_iff_get _ _).1 he i hi
      rw [get_fwht_sub, get_fwht_add]; omega
    have h1 : AffMod8 (fwht (m + 2) (add u v)) := by
      rw [hz, fwht_smul]; exact affMod8_double _ (fwht_affMod4 _ z)
    rcases odd_mod4 v h.2 with c | c
    · exact ⟨h1, 0, Or.inl rfl, hd 0 (All.imp (fun a (ha : a % 4 = 0) => by omega) _ c)⟩
    · exact ⟨h1, 4, Or.inr rfl, hd 4 (All.imp (fun a (ha : a % 4 = 2) => by omega) _ c)⟩

theorem sign_odd {m : Nat} {s : Vec m} (hs : IsSign s) : All (fun a => a % 2 = 1) s :=
  All.imp (fun a (h : a = 1 ∨ a = -1) => by omega) s hs

theorem normSq_sign : ∀ {m : Nat} (s : Vec m), IsSign s → normSq s = 2 ^ m
  | _, .leaf a, h => by
    show a * a = 1
    rcases h with rfl | rfl <;> rfl
  | _, .node u v, h => by
    show normSq u + normSq v = _
    rw [normSq_sign u h.1, normSq_sign v h.2, Int.pow_succ]; omega

/-- Parseval for the plain transform. -/
theorem fwht_parseval (m : Nat) (x : Vec m) : normSq (fwht m x) = 2 ^ m * normSq x := by
  rw [normSq_eq_dot, fwht_symm, hadamard_involution_vec, dot_comm, dot_smul_left, normSq_eq_dot]

/-! ## The Boolean ceiling `rho_bool(H_128) = 8` -/

/-- Signed characters `±(-1)^⟨b, i⟩`, built one index bit at a time. -/
def IsChar : {m : Nat} → Vec m → Prop
  | _, .leaf a => a = 1 ∨ a = -1
  | _, .node u v => IsChar u ∧ (v = u ∨ v = smul (-1) u)

/-- A signed character correlates with any `±1` spectrum by exactly `2^m`. -/
theorem char_dot : ∀ {m : Nat} (d r : Vec m), IsChar d → IsSign r →
    dot d (fwht m r) = 2 ^ m ∨ dot d (fwht m r) = -2 ^ m
  | _, .leaf a, .leaf b, hd, hr => by
    show a * b = 1 ∨ a * b = -1
    have hd' : a = 1 ∨ a = -1 := hd
    have hr' : b = 1 ∨ b = -1 := hr
    rcases hd' with rfl | rfl <;> rcases hr' with rfl | rfl
    · exact Or.inl rfl
    · exact Or.inr rfl
    · exact Or.inr rfl
    · exact Or.inl rfl
  | _, .node (m := m) u v, .node r r', hd, hr => by
    have h1 := char_dot u r hd.1 hr.1
    have h2 := char_dot u r' hd.1 hr.2
    show dot u (fwht m (add r r')) + dot v (fwht m (sub r r')) = _ ∨
      dot u (fwht m (add r r')) + dot v (fwht m (sub r r')) = _
    rw [fwht_add, fwht_sub, Int.pow_succ, dot_add_right]
    rcases hd.2 with e | e <;> rw [e]
    · rw [dot_sub_right]
      rcases h1 with h1 | h1
      · left; omega
      · right; omega
    · rw [dot_smul_left, dot_sub_right]
      rcases h2 with h2 | h2
      · left; omega
      · right; omega

/-- A spectrum `≡ 2 (mod 4)` that is affine modulo eight becomes `≡ 2 (mod 8)` after multiplication
by a signed character. -/
theorem normalize_mod8 : ∀ {m : Nat} (h : Vec m), AffMod8 h → All (fun a => a % 4 = 2) h →
    ∃ d : Vec m, IsChar d ∧ All2 (fun a b => (a = 1 ∨ a = -1) ∧ (a * b) % 8 = 2) d h
  | _, .leaf b, _, h4 => by
    have h4' : b % 4 = 2 := h4
    by_cases c : b % 8 = 2
    · exact ⟨.leaf 1, Or.inl rfl, Or.inl rfl, show 1 * b % 8 = 2 by omega⟩
    · refine ⟨Vec.leaf (-1 : Int), ?_, ?_⟩
      · show (-1 : Int) = 1 ∨ (-1 : Int) = -1
        exact Or.inr rfl
      · show ((-1 : Int) = 1 ∨ (-1 : Int) = -1) ∧ -1 * b % 8 = 2
        exact ⟨Or.inr rfl, by omega⟩
  | _, .node u v, h, h4 => by
    obtain ⟨h1, e, he, h2⟩ := h
    obtain ⟨d, hd, hdu⟩ := normalize_mod8 u h1 h4.1
    rw [all2_iff_get] at h2 hdu
    rcases he with rfl | rfl
    · refine ⟨.node d d, ?_, ?_⟩
      · exact And.intro hd (Or.inl rfl)
      refine And.intro ((all2_iff_get _ _ _).2 hdu) ?_
      rw [all2_iff_get]
      intro i hi
      have a1 := h2 i hi
      have a2 := hdu i hi
      refine ⟨a2.1, ?_⟩
      rcases a2 with ⟨a3 | a3, a4⟩ <;> rw [a3] at a4 ⊢ <;> omega
    · refine ⟨.node d (smul (-1) d), ?_, ?_⟩
      · exact And.intro hd (Or.inr rfl)
      refine And.intro ((all2_iff_get _ _ _).2 hdu) ?_
      rw [all2_iff_get]
      intro i hi
      have a1 := h2 i hi
      have a2 := hdu i hi
      have a5 := (all_iff_get _ _).1 h4.2 i hi
      rw [get_map]
      rcases a2 with ⟨a3 | a3, a4⟩ <;> rw [a3] at a4 ⊢
      · exact ⟨Or.inr rfl, by omega⟩
      · exact ⟨Or.inl rfl, by omega⟩

theorem sum_shifted {c : Int} : ∀ {m : Nat} (d h : Vec m),
    All2 (fun a b => c ≤ b * b + 4 * (a * b)) d h → 2 ^ m * c ≤ normSq h + 4 * dot d h
  | _, .leaf a, .leaf b, k => by rw [Int.pow_zero, Int.one_mul]; exact k
  | _, .node (m := m) d d', .node h h', k => by
    have h1 := sum_shifted d h k.1
    have h2 := sum_shifted d' h' k.2
    show 2 ^ (m + 1) * c ≤ normSq h + normSq h' + 4 * (dot d h + dot d' h')
    rw [Int.pow_succ, Int.mul_assoc, Int.mul_left_comm]; omega

/-- **Boolean ceiling**: every `±1` vector of length `128` has an output of magnitude at most `8`. -/
theorem rho_bool_m7_le_8 (r : Vec 7) (hr : IsSign r) :
    ∃ i, i < 128 ∧ ((get (fwht 7 r) i).natAbs : Int) ≤ 8 := by
  rcases exists_or_all (P := fun a => (a.natAbs : Int) ≤ 8) (fwht 7 r) with h | h
  · exact h
  · exfalso
    have hP : normSq (fwht 7 r) = 16384 := by
      rw [fwht_parseval, normSq_sign r hr]; rfl
    rcases odd_mod4 (m := 5) r (sign_odd hr) with c | c
    · -- residue `0`: every square is at least `144 > 128`
      have hs := sum_quad (k := 0) (j := -1) (q := fun _ => 0) (c := -144) (fwht 7 r) (by
        rw [all_iff_get] at *
        intro i hi
        have h1 := h i hi
        have h2 := c i hi
        generalize get (fwht 7 r) i = a at *
        have h3 : (12 : Int) ≤ (a.natAbs : Int) := by omega
        have h4 := Int.mul_le_mul h3 h3 (by omega) (by omega)
        rw [natAbs_sq_int] at h4
        omega)
      rw [sum_map_zero, hP] at hs
      have e : (2 : Int) ^ 7 = 128 := rfl
      rw [e] at hs
      omega
    · -- residue `2`: normalise to `2 (mod 8)` and use `(g + 14)(g - 10) ≥ 0`
      obtain ⟨d, hd, hdh⟩ := normalize_mod8 _ (odd_affMod8 (m := 4) r (sign_odd hr)) c
      have hs := sum_shifted (c := 140) d (fwht 7 r) (by
        rw [all2_iff_get] at *
        rw [all_iff_get] at *
        intro i hi
        have h1 := h i hi
        obtain ⟨h2, h3⟩ := hdh i hi
        generalize get (fwht 7 r) i = a at *
        generalize get d i = b at *
        have hsq : a * a = (b * a) * (b * a) := by
          rcases h2 with rfl | rfl
          · rw [Int.one_mul]
          · rw [Int.neg_mul, Int.one_mul, Int.neg_mul_neg]
        have hg : b * a ≤ -14 ∨ 10 ≤ b * a := by
          rcases h2 with rfl | rfl <;> omega
        have := quad_gap (p := -14) (q := 10) (by omega) hg
        rw [hsq]; omega)
      rw [hP] at hs
      have e : (2 : Int) ^ 7 = 128 := rfl
      have hc := char_dot d r hd hr
      rw [e] at hs hc
      rcases hc with hc | hc <;> rw [hc] at hs <;> omega

/-- `(1, 1, 1, 1, 1, 1, 1, -1)`, with spectrum `(6, 2, ..., ±2)`. -/
def and3 : Vec 3 := ofFn 3 (fun i => if i = 7 then -1 else 1)

/-- A Boolean vector of length `128` with all outputs `±8` or `±24`: `and3 ⊗ bent2 ⊗ bent2`. -/
def r7 : Vec 7 := bentLift and3 2

theorem r7_isSign : IsSign r7 := by
  refine tensor_isSign (tensor_isSign ?_ bent2_isSign) bent2_isSign
  exact all_of_allB (p := fun a => decide (a = 1 ∨ a = -1)) (fun _ => of_decide_eq_true) _
    (by decide +kernel)

theorem r7_attains : AttainsMinimax 7 1 8 r7 :=
  bentLift_attains (m := 3) (R := 2) (attains_of_check (by decide +kernel)) 2

/-- **`rho_bool(H_128) = 8`**: the ceiling holds for every `±1` vector and `r7` attains it. -/
theorem rho_bool_m7_exact :
    (∀ r : Vec 7, IsSign r → ∃ i, i < 128 ∧ ((get (fwht 7 r) i).natAbs : Int) ≤ 8) ∧
    IsSign r7 ∧ (∀ i, i < 128 → 8 ≤ ((get (fwht 7 r7) i).natAbs : Int)) :=
  ⟨rho_bool_m7_le_8, r7_isSign, (attainsMinimax_iff.1 r7_attains).2⟩

/-! ## The explicit continuous witness `2704 / 327` -/

/-- Order-three linear map: `(a, b) ↦ (b, a + b)` on the bit pairs `(0,1)`, `(2,3)`, `(4,5)`; bit
`6` is fixed. -/
def cycle7 (x : Nat) : Nat :=
  (x &&& 64) ||| ((x >>> 1) &&& 21) ||| (((x &&& 21) ^^^ ((x >>> 1) &&& 21)) <<< 1)

/-- Least members of the 44 orbits of `cycle7`, in increasing order. -/
def reps7 : List Nat :=
  [0, 1, 4, 5, 6, 7, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 64, 65, 68, 69,
   70, 71, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95]

/-- Least member of the orbit of `x`. -/
def orbitMin7 (x : Nat) : Nat := min x (min (cycle7 x) (cycle7 (cycle7 x)))

/-- Vector that is constant on the orbits of `cycle7`, with one listed value per orbit. -/
def orbitVec7 (vals : List Int) : Vec 7 :=
  ofFn 7 (fun i => vals.getD (reps7.idxOf (orbitMin7 i)) 0)

/-- `cycle7` permutes `F_2^7` with order three, and `reps7` lists exactly its orbit minima. -/
theorem cycle7_orbits :
    (∀ x : Fin 128, cycle7 x.1 < 128 ∧ cycle7 (cycle7 (cycle7 x.1)) = x.1) ∧
    (List.range 128).filter (fun x => orbitMin7 x == x) = reps7 := by
  constructor
  · decide +kernel
  · decide +kernel

/-- Orbit values of the primal numerators (denominator `327`). -/
def a7Vals : List Int :=
  [323, 245, -327, 11, -327, 65, 299, 305, 65, -327, -161, 237, -327, -327, 245, -169, -327, -327,
   327, -327, -161, 299, -327, -327, 149, -311, -293, 215, 327, 327, 215, -189, 327, -85, -189,
   -293, -327, 297, -325, 115, -327, 149, 327, 327]

/-- The witness with `‖a7‖_∞ = 327` and `min |H a7| = 2704`. -/
def a7 : Vec 7 := orbitVec7 a7Vals

/-- Orbit values of the integer dual weights (total mass `3924 = 12 · 327`). -/
def p7Vals : List Int :=
  [60, 0, 0, 6, 0, 24, 87, 0, 72, 45, 45, 36, 21, 0, 0, 0, 0, 0, 108, 0, 69, 63, 48, 54, 9, 0, 0, 9,
   39, 12, 33, 0, 42, 30, 0, 0, 102, 0, 72, 72, 84, 33, 42, 63]

/-- Dual weights for the output sign pattern of `a7`. -/
def p7 : Vec 7 := orbitVec7 p7Vals

/-- Output sign pattern of `a7`. -/
def s7 : Vec 7 := signOf (fwht 7 a7)

/-- **`rho_cont(H_128) ≥ 2704 / 327 > 8`.** -/
theorem rho_cont_m7_ge_2704_327 : AttainsMinimax 7 327 2704 a7 :=
  attains_of_check (by decide +kernel)

theorem maxAbs_a7 : maxAbs a7 = 327 := by decide +kernel

/-- The matching dual certificate for the sign pattern `s7`. -/
theorem p7_certificate : All (fun a => 0 ≤ a) p7 ∧ sum p7 = 3924 ∧
    l1 (fwht 7 (mul s7 p7)) * 327 = 2704 * sum p7 :=
  ⟨all_of_allB (p := fun a => decide (0 ≤ a)) (fun _ => of_decide_eq_true) _ (by decide +kernel),
    by decide +kernel, by decide +kernel⟩

/-- `2704 / 327` is the exact optimum among inputs whose output signs are `s7`. -/
theorem s7_optimum {M R : Int} {u : Vec 7} (hu : ∀ j, j < 128 → ((get u j).natAbs : Int) ≤ M)
    (hR : ∀ i, i < 128 → R ≤ get s7 i * get (fwht 7 u) i) : 327 * R ≤ 2704 * M := by
  obtain ⟨h1, h2, h3⟩ := p7_certificate
  have h := dual_upper_bound (signOf_isSign _) ((all_iff_get _ _).1 h1) h2 (by omega) hu hR
  rw [h2] at h3
  have h4 : l1 (fwht 7 (mul s7 p7)) = 32448 := by omega
  change 3924 * R ≤ M * l1 (fwht 7 (mul s7 p7)) at h
  rw [h4] at h
  omega

/-- **Strict separation**: Boolean inputs cannot pass `8`, a rational input reaches
`2704 / 327 > 8`. -/
theorem bool_cont_separation_m7 :
    (∀ r : Vec 7, IsSign r → ∃ i, i < 128 ∧ ((get (fwht 7 r) i).natAbs : Int) ≤ 8) ∧
    8 * 327 < (2704 : Int) ∧ AttainsMinimax 7 327 2704 a7 :=
  ⟨rho_bool_m7_le_8, by omega, rho_cont_m7_ge_2704_327⟩

/-! ## The analytic upper bound `rho_cont(H_128) < 513 / 47`

Write `h = H u`, `s = sign h`, `v = H s`, `L = ‖v‖₁`, `S = ‖h‖₁ = ⟨v, u⟩`.

1. `513 M |v_j| ≤ 6016 M + (47 S - 65664 M)` for every `j`, and `S ≤ M L`.
2. Parseval and the residues of `v` modulo four and eight give `L ≤ 1433`, hence `|v_j| < 16`.
3. In every residue case `a = sign v` satisfies `T = ‖M a - u‖₁ < 2 M`.
4. So `w = s · H a` has all entries `10` or `≥ 14`, with `Σ w = L`; summing the resulting lower
   bound on `|h|` forces `L > 1436`. -/

theorem dot_signOf : ∀ {m : Nat} (h : Vec m), dot (signOf h) h = l1 h
  | _, .leaf a => sign_mul_eq_natAbs a
  | _, .node u v => by
    show dot (signOf u) u + dot (signOf v) v = l1 u + l1 v
    rw [dot_signOf u, dot_signOf v]

/-- Residual of `c h` against the constant-magnitude vector `K · sign h`. -/
theorem l1_residual {c K : Int} : ∀ {m : Nat} (h : Vec m),
    All (fun a => K ≤ c * (a.natAbs : Int)) h →
    l1 (sub (smul c h) (smul K (signOf h))) = c * l1 h - 2 ^ m * K
  | _, .leaf a, hK => by
    have hK' : K ≤ c * (a.natAbs : Int) := hK
    show ((c * a - K * (if 0 ≤ a then 1 else -1)).natAbs : Int) = c * (a.natAbs : Int) - 1 * K
    by_cases p : 0 ≤ a
    · rw [ite_eq_left p]
      rw [show (a.natAbs : Int) = a by omega] at *
      omega
    · rw [ite_eq_right p]
      rw [show (a.natAbs : Int) = -a by omega] at hK' ⊢
      simp only [Int.mul_neg, Int.mul_one] at hK' ⊢
      omega
  | _, .node (m := m) u v, hK => by
    have h1 := l1_residual u hK.1
    have h2 := l1_residual v hK.2
    show l1 (sub (smul c u) (smul K (signOf u))) + l1 (sub (smul c v) (smul K (signOf v))) =
      c * (l1 u + l1 v) - 2 ^ (m + 1) * K
    rw [h1, h2, Int.pow_succ, Int.mul_assoc, Int.mul_left_comm, Int.mul_add]
    omega

/-- Slackness in Hölder controls the distance from `u` to the corner `M · sign v`. -/
theorem corner_distance {M μ : Int} : ∀ {m : Nat} (v u : Vec m),
    All (fun a => μ ≤ (a.natAbs : Int)) v → All (fun a => (a.natAbs : Int) ≤ M) u →
    μ * l1 (sub (smul M (signOf v)) u) ≤ M * l1 v - dot v u
  | _, .leaf a, .leaf b, hv, hu => by
    have hv' : μ ≤ (a.natAbs : Int) := hv
    have hu' : (b.natAbs : Int) ≤ M := hu
    show μ * ((M * (if 0 ≤ a then 1 else -1) - b).natAbs : Int) ≤ M * (a.natAbs : Int) - a * b
    by_cases p : 0 ≤ a
    · rw [ite_eq_left p, Int.mul_one, show ((M - b).natAbs : Int) = M - b by omega]
      have := Int.mul_le_mul_of_nonneg_right hv' (show 0 ≤ M - b by omega)
      rw [show (a.natAbs : Int) = a by omega] at *
      rw [Int.mul_sub a, Int.mul_comm a M] at this
      exact this
    · rw [ite_eq_right p, show ((M * -1 - b).natAbs : Int) = M + b by omega]
      have := Int.mul_le_mul_of_nonneg_right hv' (show 0 ≤ M + b by omega)
      rw [show (a.natAbs : Int) = -a by omega] at *
      rw [Int.neg_mul a, Int.mul_add a, Int.mul_comm a M] at this
      rw [Int.mul_neg]
      omega
  | _, .node v v', .node u u', hv, hu => by
    have h1 := corner_distance v u hv.1 hu.1
    have h2 := corner_distance v' u' hv.2 hu.2
    show μ * (l1 (sub (smul M (signOf v)) u) + l1 (sub (smul M (signOf v')) u')) ≤
      M * (l1 v + l1 v') - (dot v u + dot v' u')
    rw [Int.mul_add, Int.mul_add]
    omega

/-- Sum `k · sign(a) b + C ≤ j |a|` over coordinates. -/
theorem sum_signed {k C j : Int} : ∀ {m : Nat} (h g : Vec m),
    All2 (fun a b => k * ((if 0 ≤ a then 1 else -1) * b) + C ≤ j * (a.natAbs : Int)) h g →
    k * dot (signOf h) g + 2 ^ m * C ≤ j * l1 h
  | _, .leaf a, .leaf b, H => by rw [Int.pow_zero, Int.one_mul]; exact H
  | _, .node (m := m) h h', .node g g', H => by
    have h1 := sum_signed h g H.1
    have h2 := sum_signed h' g' H.2
    show k * (dot (signOf h) g + dot (signOf h') g') + 2 ^ (m + 1) * C ≤ j * (l1 h + l1 h')
    rw [Int.pow_succ, Int.mul_assoc, Int.mul_left_comm, Int.mul_add, Int.mul_add]
    omega

/-- `1` when `8 ∣ a`, else `0`. -/
def isZero8 (a : Int) : Int := if a % 8 = 0 then 1 else 0

theorem isZero8_pair {a b : Int} (ha : a % 4 = 0) (h : (b - a - 4) % 8 = 0) :
    isZero8 a + isZero8 b = 1 := by
  unfold isZero8
  by_cases c : a % 8 = 0
  · rw [ite_eq_left c, ite_eq_right (by omega)]; rfl
  · rw [ite_eq_right c, ite_eq_left (by omega)]; rfl

/-- For a spectrum divisible by four that is affine modulo eight, either no entry is divisible by
eight or at least half of them are. -/
theorem half_zero8 : ∀ {m : Nat} (h : Vec m), AffMod8 h → All (fun a => a % 4 = 0) h →
    All (fun a => a % 8 = 4) h ∨ 2 ^ m ≤ 2 * sum (map isZero8 h)
  | _, .leaf a, _, h4 => by
    have h4' : a % 4 = 0 := h4
    by_cases c : a % 8 = 0
    · right
      show (2 : Int) ^ 0 ≤ 2 * isZero8 a
      unfold isZero8
      rw [ite_eq_left c, Int.pow_zero]; omega
    · left
      show a % 8 = 4
      omega
  | _, .node (m := m) u v, h, h4 => by
    obtain ⟨h1, e, he, h2⟩ := h
    rcases he with rfl | rfl
    · have hsum : ∀ {k : Nat} (x y : Vec k), All2 (fun a b => (b - a - 0) % 8 = 0) x y →
          sum (map isZero8 y) = sum (map isZero8 x) := by
        intro k x
        induction x with
        | leaf a =>
          intro y H
          match y, H with
          | .leaf b, H =>
            have H' : (b - a - 0) % 8 = 0 := H
            show isZero8 b = isZero8 a
            unfold isZero8
            by_cases c : a % 8 = 0
            · rw [ite_eq_left c, ite_eq_left (by omega)]
            · rw [ite_eq_right c, ite_eq_right (by omega)]
        | node a b iha ihb =>
          intro y H
          match y, H with
          | .node c d, H =>
            show sum (map isZero8 c) + sum (map isZero8 d) = sum (map isZero8 a) + sum (map isZero8 b)
            rw [iha c H.1, ihb d H.2]
      rcases half_zero8 u h1 h4.1 with c | c
      · left
        refine ⟨c, ?_⟩
        rw [all_iff_get] at *
        rw [all2_iff_get] at h2
        intro i hi
        have a1 := c i hi
        have a2 := h2 i hi
        omega
      · right
        show (2 : Int) ^ (m + 1) ≤ 2 * (sum (map isZero8 u) + sum (map isZero8 v))
        rw [hsum u v h2, Int.pow_succ]; omega
    · right
      have hpair : ∀ {k : Nat} (x y : Vec k), All (fun a => a % 4 = 0) x →
          All2 (fun a b => (b - a - 4) % 8 = 0) x y →
          sum (map isZero8 x) + sum (map isZero8 y) = 2 ^ k := by
        intro k x
        induction x with
        | leaf a =>
          intro y hx H
          match y, H with
          | .leaf b, H => exact isZero8_pair hx H
        | node a b iha ihb =>
          intro y hx H
          match y, H with
          | .node c d, H =>
            have e1 := iha c hx.1 H.1
            have e2 := ihb d hx.2 H.2
            show sum (map isZero8 a) + sum (map isZero8 b) +
              (sum (map isZero8 c) + sum (map isZero8 d)) = _
            rw [Int.pow_succ]; omega
      show (2 : Int) ^ (m + 1) ≤ 2 * (sum (map isZero8 u) + sum (map isZero8 v))
      rw [hpair u v h4.1 h2, Int.pow_succ]; omega

/-- Steps 2 and 3: with `K = M L - S`, `row` the row bound of step 1 and `corner` the corner
estimate, the distance `T` from `u` to the sign corner of `v` is below `2 M`. -/
theorem corner_close {M S T : Int} {s : Vec 7} (hM : 0 < M) (hs : IsSign s)
    (row : ∀ j, j < 128 → 513 * (M * ((get (fwht 7 s) j).natAbs : Int)) ≤ 47 * S - 59648 * M)
    (hS : S ≤ M * l1 (fwht 7 s))
    (corner : ∀ μ : Int, All (fun a => μ ≤ (a.natAbs : Int)) (fwht 7 s) →
      μ * T ≤ M * l1 (fwht 7 s) - S) :
    T < 2 * M ∧ l1 (fwht 7 s) ≤ 1433 ∧ All (fun a => 1 ≤ (a.natAbs : Int)) (fwht 7 s) := by
  have hP : normSq (fwht 7 s) = 16384 := by
    rw [fwht_parseval, normSq_sign s hs]; rfl
  have h8 : AffMod8 (fwht 7 s) := odd_affMod8 (m := 4) s (sign_odd hs)
  have h4 : All (fun a => a % 4 = 0) (fwht 7 s) ∨ All (fun a => a % 4 = 2) (fwht 7 s) :=
    odd_mod4 (m := 5) s (sign_odd hs)
  have e7 : (2 : Int) ^ 7 = 128 := rfl
  -- `L ≤ 1433` excludes magnitudes from `16` on
  have small : l1 (fwht 7 s) ≤ 1433 →
      ∀ j, j < 128 → ((get (fwht 7 s) j).natAbs : Int) ≤ 15 := by
    intro hL j hj
    apply Int.le_of_not_gt; intro hc
    have h1 := row j hj
    have h2 := Int.mul_le_mul_of_nonneg_left (show 16 ≤ ((get (fwht 7 s) j).natAbs : Int) by omega)
      (show 0 ≤ M by omega)
    have h3 := Int.mul_le_mul_of_nonneg_left hL (show 0 ≤ M by omega)
    omega
  -- a coordinate of given magnitude, or a contradiction with Parseval
  have big : ∀ c : Int, 0 ≤ c → 128 * (c * c) < 16384 →
      ∃ j, j < 128 ∧ c < ((get (fwht 7 s) j).natAbs : Int) := by
    intro c hc0 hc
    rcases exists_or_all (P := fun a => c < (a.natAbs : Int)) (fwht 7 s) with h | h
    · exact h
    · exfalso
      have := sum_quad (k := 0) (j := 1) (q := fun _ => 0) (c := c * c) (fwht 7 s)
        (All.imp (fun a (ha : ¬ c < (a.natAbs : Int)) => by
          have := Int.mul_le_mul (show (a.natAbs : Int) ≤ c by omega)
            (show (a.natAbs : Int) ≤ c by omega) (by omega) hc0
          rw [natAbs_sq_int] at this
          omega) _ h)
      rw [sum_map_zero, hP, e7] at this
      omega
  rcases h4 with c | c
  · -- all entries divisible by four
    have hL : l1 (fwht 7 s) ≤ 1433 := by
      have := sum_quad (k := 20) (j := -1) (q := fun _ => 0) (c := 96) (fwht 7 s)
        (All.imp (fun a (ha : a % 4 = 0) => by
          have := quad_gap (p := 8) (q := 12) (n := (a.natAbs : Int)) (by omega) (by omega)
          rw [natAbs_sq_int] at this
          omega) _ c)
      rw [sum_map_zero, hP, e7] at this
      omega
    have hsm := small hL
    rcases half_zero8 _ h8 c with d | d
    · -- all entries are `±4` or `±12`, so `L = 1408`
      have hL2 : l1 (fwht 7 s) ≤ 1408 := by
        have := sum_quad (k := 16) (j := -1) (q := fun _ => 0) (c := 48) (fwht 7 s)
          (All.imp (fun a (ha : a % 8 = 4) => by
            have := quad_gap (p := 4) (q := 12) (n := (a.natAbs : Int)) (by omega) (by omega)
            rw [natAbs_sq_int] at this
            omega) _ d)
        rw [sum_map_zero, hP, e7] at this
        omega
      have h4min : All (fun a => 4 ≤ (a.natAbs : Int)) (fwht 7 s) :=
        All.imp (fun a (ha : a % 8 = 4) => by omega) _ d
      obtain ⟨j, hj, hj1⟩ := big 4 (by omega) (by omega)
      have hj2 := (all_iff_get _ _).1 d j hj
      have hj3 : 12 ≤ ((get (fwht 7 s) j).natAbs : Int) := by omega
      have h1 := row j hj
      have h2 := Int.mul_le_mul_of_nonneg_left hj3 (show 0 ≤ M by omega)
      have h3 := Int.mul_le_mul_of_nonneg_left hL2 (show 0 ≤ M by omega)
      have h5 := corner 4 h4min
      exact ⟨by omega, hL, All.imp (fun a (ha : 4 ≤ (a.natAbs : Int)) => by omega) _ h4min⟩
    · -- half of the entries are at most `8`: contradiction with Parseval
      exfalso
      have := sum_quad (k := 0) (j := 1) (q := fun a => 80 * isZero8 a) (c := 144) (fwht 7 s) (by
        rw [all_iff_get] at *
        intro i hi
        have a1 := c i hi
        have a2 := hsm i hi
        generalize get (fwht 7 s) i = a at *
        unfold isZero8
        by_cases z : a % 8 = 0
        · rw [ite_eq_left z]
          have hb : (a.natAbs : Int) ≤ 8 := by omega
          have := Int.mul_le_mul hb hb (by omega) (by omega)
          rw [natAbs_sq_int] at this
          omega
        · rw [ite_eq_right z]
          have hb : (a.natAbs : Int) ≤ 12 := by omega
          have := Int.mul_le_mul hb hb (by omega) (by omega)
          rw [natAbs_sq_int] at this
          omega)
      rw [sum_map_smul, hP, e7] at this
      rw [e7] at d
      omega
  · -- all entries congruent to two modulo four
    have q24 : ∀ a : Int, a % 4 = 2 → 24 * (a.natAbs : Int) ≤ a * a + 140 := by
      intro a ha
      have := quad_gap (p := 10) (q := 14) (n := (a.natAbs : Int)) (by omega) (by omega)
      rw [natAbs_sq_int] at this
      omega
    have hL : l1 (fwht 7 s) ≤ 1429 := by
      have := sum_quad (k := 24) (j := -1) (q := fun _ => 0) (c := 140) (fwht 7 s)
        (All.imp (fun a (ha : a % 4 = 2) => by have := q24 a ha; omega) _ c)
      rw [sum_map_zero, hP, e7] at this
      omega
    have h2min : All (fun a => 2 ≤ (a.natAbs : Int)) (fwht 7 s) :=
      All.imp (fun a (ha : a % 4 = 2) => by omega) _ c
    have h1min : All (fun a => 1 ≤ (a.natAbs : Int)) (fwht 7 s) :=
      All.imp (fun a (ha : a % 4 = 2) => by omega) _ c
    obtain ⟨j, hj, hj1⟩ := big 10 (by omega) (by omega)
    have hj2 := (all_iff_get _ _).1 c j hj
    have hj3 : 14 ≤ ((get (fwht 7 s) j).natAbs : Int) := by omega
    have h1 := row j hj
    have h2 := Int.mul_le_mul_of_nonneg_left hj3 (show 0 ≤ M by omega)
    rcases exists_or_all (P := fun a => (a.natAbs : Int) ≤ 5) (fwht 7 s) with ⟨i, hi, hi1⟩ | d
    · -- some entry is `±2`: the quadratic bound improves by `96`
      have hL2 : l1 (fwht 7 s) ≤ 1425 := by
        have := sum_quad (k := 24) (j := -1)
          (q := fun a => 96 * (if (a.natAbs : Int) ≤ 5 then 1 else 0)) (c := 140) (fwht 7 s)
          (All.imp (fun a (ha : a % 4 = 2) => by
            by_cases z : (a.natAbs : Int) ≤ 5
            · rw [ite_eq_left z]
              have hz : a = 2 ∨ a = -2 := by omega
              rcases hz with rfl | rfl <;> decide
            · rw [ite_eq_right z]
              have := q24 a ha
              omega) _ c)
        rw [sum_map_smul, hP, e7] at this
        have hge := (get_le_sum (map (fun a => if (a.natAbs : Int) ≤ 5 then 1 else 0) (fwht 7 s))
          (by
            rw [all_iff_get]
            intro k _
            rw [get_map]
            by_cases z : ((get (fwht 7 s) k).natAbs : Int) ≤ 5
            · rw [ite_eq_left z]; omega
            · rw [ite_eq_right z]; omega)).2 i hi
        rw [get_map, ite_eq_left hi1] at hge
        omega
      have h3 := Int.mul_le_mul_of_nonneg_left hL2 (show 0 ≤ M by omega)
      have h5 := corner 2 h2min
      exact ⟨by omega, by omega, h1min⟩
    · have h6min : All (fun a => 6 ≤ (a.natAbs : Int)) (fwht 7 s) := by
        rw [all_iff_get] at *
        intro k hk
        have a1 := c k hk
        have a2 := d k hk
        omega
      have h3 := Int.mul_le_mul_of_nonneg_left hL (show 0 ≤ M by omega)
      have h5 := corner 6 h6min
      exact ⟨by omega, by omega, h1min⟩

/-- **Analytic upper bound**: no `u` with `‖u‖_∞ ≤ M`, `M > 0`, satisfies
`47 |(H u)_i| ≥ 513 M` for every `i`.  Hence `rho_cont(H_128) < 513 / 47`. -/
theorem rho_cont_m7_lt_513_47 {M : Int} {u : Vec 7} (hM : 0 < M)
    (hu : ∀ j, j < 128 → ((get u j).natAbs : Int) ≤ M) :
    ¬ ∀ i, i < 128 → 513 * M ≤ 47 * ((get (fwht 7 u) i).natAbs : Int) := by
  intro hR
  have hu' := (all_iff_get (fun a => (a.natAbs : Int) ≤ M) u).2 hu
  have hR' := (all_iff_get (fun a => 513 * M ≤ 47 * (a.natAbs : Int)) (fwht 7 u)).2 hR
  have e7 : (2 : Int) ^ 7 = 128 := rfl
  have hs := signOf_isSign (fwht 7 u)
  -- `⟨v, u⟩ = S`
  have hvu : dot (fwht 7 (signOf (fwht 7 u))) u = l1 (fwht 7 u) := by
    rw [fwht_symm, dot_signOf]
  have hS : l1 (fwht 7 u) ≤ M * l1 (fwht 7 (signOf (fwht 7 u))) := by
    rw [← hvu]; exact dot_le_l1 _ _ hu'
  -- step 1
  have hE := l1_residual (c := 47) (K := 513 * M) (fwht 7 u) hR'
  rw [e7] at hE
  have hrow : ∀ j, j < 128 →
      513 * (M * ((get (fwht 7 (signOf (fwht 7 u))) j).natAbs : Int)) ≤
        47 * l1 (fwht 7 u) - 59648 * M := by
    intro j hj
    have h1 := (all_iff_get _ _).1 (fwht_abs_le_l1 7
      (sub (smul 47 (fwht 7 u)) (smul (513 * M) (signOf (fwht 7 u))))) j hj
    rw [hE, fwht_sub, fwht_smul, fwht_smul, hadamard_involution_vec, get_zip, get_map, get_map,
      get_map, e7] at h1
    have h2 := hu j hj
    generalize get (fwht 7 (signOf (fwht 7 u))) j = y at *
    have h3 : M * (y.natAbs : Int) = ((M * y).natAbs : Int) := by
      rw [Int.natAbs_mul, Int.natCast_mul, show (M.natAbs : Int) = M by omega]
    rw [h3]
    rw [Int.mul_assoc] at h1
    omega
  -- steps 2 and 3
  obtain ⟨hT, hL, hnz⟩ := corner_close (T := l1 (sub (smul M
    (signOf (fwht 7 (signOf (fwht 7 u))))) u)) hM hs hrow hS (fun μ hμ => by
      have := corner_distance (M := M) (fwht 7 (signOf (fwht 7 u))) u hμ hu'
      rw [hvu] at this; exact this)
  -- step 4
  have ha := signOf_isSign (fwht 7 (signOf (fwht 7 u)))
  have hdist := fwht_abs_le_l1 7 (sub (smul M (signOf (fwht 7 (signOf (fwht 7 u))))) u)
  have hw : dot (signOf (fwht 7 u)) (fwht 7 (signOf (fwht 7 (signOf (fwht 7 u))))) =
      l1 (fwht 7 (signOf (fwht 7 u))) := by
    rw [← fwht_symm, dot_comm, dot_signOf]
  have hres : All (fun a => a % 4 = 0) (fwht 7 (signOf (fwht 7 (signOf (fwht 7 u))))) ∨
      All (fun a => a % 4 = 2) (fwht 7 (signOf (fwht 7 (signOf (fwht 7 u))))) :=
    odd_mod4 (m := 5) _ (sign_odd ha)
  generalize l1 (sub (smul M (signOf (fwht 7 (signOf (fwht 7 u))))) u) = T at *
  rw [fwht_sub, fwht_smul] at hdist
  generalize signOf (fwht 7 (signOf (fwht 7 u))) = a at *
  generalize l1 (fwht 7 (signOf (fwht 7 u))) = L at *
  -- pointwise data on `|h|` and `w`
  have hpt : ∀ i, i < 128 →
      ((get (fwht 7 u) i).natAbs : Int) ≥
        M * ((if 0 ≤ get (fwht 7 u) i then 1 else -1) * get (fwht 7 a) i) - T ∧
      9 ≤ (if 0 ≤ get (fwht 7 u) i then 1 else -1) * get (fwht 7 a) i := by
    intro i hi
    have h1 := (all_iff_get _ _).1 hdist i hi
    have h2 := hR i hi
    rw [get_zip, get_map] at h1
    generalize get (fwht 7 u) i = x at *
    generalize get (fwht 7 a) i = y at *
    have conclude : ∀ w : Int, M * w - T ≤ (x.natAbs : Int) → (x.natAbs : Int) - T ≤ M * w →
        (x.natAbs : Int) ≥ M * w - T ∧ 9 ≤ w := by
      intro w a1 a2
      refine ⟨a1, ?_⟩
      apply Int.le_of_not_gt; intro hc
      have := Int.mul_le_mul_of_nonneg_left (show w ≤ 8 by omega) (show 0 ≤ M by omega)
      omega
    by_cases p : 0 ≤ x
    · rw [ite_eq_left p, Int.one_mul]
      exact conclude y (by omega) (by omega)
    · rw [ite_eq_right p, Int.neg_mul, Int.one_mul]
      exact conclude (-y) (by rw [Int.mul_neg]; omega) (by rw [Int.mul_neg]; omega)
  rcases hres with c | c
  · -- `w ≡ 0 (mod 4)`: then `w ≥ 12` and `L ≥ 1536`
    have := sum_signed (k := -1) (C := 12) (j := 0) (fwht 7 u) (fwht 7 a) (by
      rw [all2_iff_get]
      intro i hi
      have h1 := (hpt i hi).2
      have h2 := (all_iff_get _ _).1 c i hi
      generalize get (fwht 7 a) i = y at *
      by_cases p : 0 ≤ get (fwht 7 u) i
      · rw [ite_eq_left p] at *; omega
      · rw [ite_eq_right p] at *; omega)
    rw [hw, e7] at this
    omega
  · -- `w ≡ 2 (mod 4)`: `w = 10` or `w ≥ 14`
    have := sum_signed (k := 47 * M) (C := 1582 * M) (j := 188) (fwht 7 u) (fwht 7 a) (by
      rw [all2_iff_get]
      intro i hi
      obtain ⟨h0, h1⟩ := hpt i hi
      have h2 := (all_iff_get _ _).1 c i hi
      have h3 := hR i hi
      generalize get (fwht 7 a) i = y at *
      have hcase : (if 0 ≤ get (fwht 7 u) i then 1 else -1) * y = 10 ∨
          14 ≤ (if 0 ≤ get (fwht 7 u) i then 1 else -1) * y := by
        by_cases p : 0 ≤ get (fwht 7 u) i
        · rw [ite_eq_left p] at *; omega
        · rw [ite_eq_right p] at *; omega
      rw [Int.mul_assoc]
      generalize (if 0 ≤ get (fwht 7 u) i then 1 else -1) * y = w at *
      rcases hcase with rfl | h4
      · omega
      · have := Int.mul_le_mul_of_nonneg_left h4 (show 0 ≤ M by omega)
        omega)
    rw [hw, e7, Int.mul_assoc] at this
    have h5 := Int.mul_le_mul_of_nonneg_left hL (show 0 ≤ M by omega)
    omega

/-- The same bound in terms of `AttainsMinimax`: any margin satisfies `47 R < 513 M`. -/
theorem rho_cont_m7_upper {M R : Int} {u : Vec 7} (hM : 0 < M) (h : AttainsMinimax 7 M R u) :
    47 * R < 513 * M := by
  obtain ⟨h1, h2⟩ := attainsMinimax_iff.1 h
  apply Int.lt_of_not_ge; intro hc
  refine rho_cont_m7_lt_513_47 hM h1 (fun i hi => ?_)
  have := h2 i hi
  omega

end S1BMinimax
