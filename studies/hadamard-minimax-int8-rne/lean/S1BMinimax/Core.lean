/-
# Walsh-Hadamard algebra, dyadic rounding, midpoint decoding and the bent-tensor lemma

Pure `Init`, exact integer arithmetic throughout.

* Rounding: `roundRNA t` and `roundRNE t` round to `t` significant bits with an unbounded exponent.
  For `t = 11` and `|a| ≤ 65519` this is IEEE binary16 rounding of the integer `a`.
* `Vec m`: integer vectors of length `2^m` as perfect binary trees, matching the Sylvester blocks
  `[[H, H], [H, -H]]`, so every identity follows by structural induction.
* `AttainsMinimax m M R u`: the integer form of "`u / M ∈ [-1,1]^(2^m)` has
  `min_i |(H (u/M))_i| ≥ R / M`".
-/

namespace S1BMinimax

/-- A choice-free `LawfulBEq Nat`; instance search otherwise finds one that uses choice. -/
instance natLawfulBEq : LawfulBEq Nat where
  eq_of_beq h := of_decide_eq_true h
  rfl := decide_eq_true rfl

/-! ## Rounding: definitions -/

/-- Number of binary digits of `n` (`0` for `n = 0`). -/
def bitLength (n : Nat) : Nat := if n = 0 then 0 else n.log2 + 1

/-- Grid step at magnitude `n`: `2 ^ max 0 (bitLength n - t)` (natural subtraction truncates). -/
def stepN (t n : Nat) : Nat := 2 ^ (bitLength n - t)

/-- Round-to-nearest, ties away from zero, on magnitudes. -/
def rnaN (t n : Nat) : Nat := (n + stepN t n / 2) / stepN t n * stepN t n

/-- Round-to-nearest, ties to even significand, on magnitudes. -/
def rneN (t n : Nat) : Nat :=
  (if 2 * (n % stepN t n) < stepN t n then n / stepN t n
   else if stepN t n < 2 * (n % stepN t n) then n / stepN t n + 1
   else n / stepN t n + n / stepN t n % 2) * stepN t n

/-- Extend a magnitude function to `Int` as an odd function. -/
def oddExt (f : Nat → Nat) (a : Int) : Int :=
  if 0 ≤ a then (f a.natAbs : Int) else -(f a.natAbs : Int)

/-- Exact dyadic rounding to `t` bits, ties away from zero. -/
def roundRNA (t : Nat) (a : Int) : Int := oddExt (rnaN t) a

/-- Exact dyadic rounding to `t` bits, ties to even significand. -/
def roundRNE (t : Nat) (a : Int) : Int := oddExt (rneN t) a

/-- Lower endpoint of the RNA cell of a magnitude `z`; at a binade boundary the lower half-cell
is taken from the finer binade below. -/
def loRNAN (t z : Nat) : Nat :=
  z - (if z = 2 ^ (t - 1) * stepN t z then stepN t z / 4 else stepN t z / 2)

/-- Upper endpoint of the RNA cell of a magnitude `z` (the upper tie rounds away). -/
def hiRNAN (t z : Nat) : Nat := z + (stepN t z / 2 - 1)

def loRNA (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (loRNAN t z.natAbs : Int) else -(hiRNAN t z.natAbs : Int)
def hiRNA (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (hiRNAN t z.natAbs : Int) else -(loRNAN t z.natAbs : Int)

/-- RNA cell width. -/
def wRNA (t : Nat) (z : Int) : Int := hiRNA t z - loRNA t z

/-! ## Bit length and step -/

theorem bitLength_eq {n k : Nat} (h1 : 2 ^ k ≤ n) (h2 : n < 2 ^ (k + 1)) :
    bitLength n = k + 1 := by
  have hp : 0 < 2 ^ k := Nat.two_pow_pos k
  have hn : n ≠ 0 := by omega
  have a1 : k ≤ n.log2 := (Nat.le_log2 hn).2 h1
  have a2 : n.log2 < k + 1 := (Nat.log2_lt hn).2 h2
  unfold bitLength
  rw [ite_eq_right hn]; omega

theorem bitLength_le {n k : Nat} (h : n < 2 ^ k) : bitLength n ≤ k := by
  unfold bitLength
  by_cases hn : n = 0
  · rw [ite_eq_left hn]; omega
  · rw [ite_eq_right hn]; exact (Nat.log2_lt hn).2 h

theorem stepN_one {t n : Nat} (h : n < 2 ^ t) : stepN t n = 1 := by
  have := bitLength_le h
  unfold stepN
  rw [Nat.sub_eq_zero_of_le this]

theorem two_pow_pred {t : Nat} (ht : 1 ≤ t) : 2 ^ t = 2 * 2 ^ (t - 1) := by
  obtain ⟨u, rfl⟩ : ∃ u, t = u + 1 := ⟨t - 1, by omega⟩
  rw [Nat.add_sub_cancel, Nat.pow_succ, Nat.mul_comm]

theorem stepN_pow {t k n : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) * 2 ^ k ≤ n)
    (h2 : n < 2 ^ t * 2 ^ k) : stepN t n = 2 ^ k := by
  rw [← Nat.pow_add] at h1 h2
  have h3 : bitLength n = (t - 1 + k) + 1 :=
    bitLength_eq h1 (by rw [show t - 1 + k + 1 = t + k by omega]; exact h2)
  unfold stepN
  rw [h3, show t - 1 + k + 1 - t = k by omega]

theorem binade_cases {t : Nat} (ht : 1 ≤ t) (n : Nat) :
    n < 2 ^ t ∨ ∃ k, 2 ^ (t - 1) * 2 ^ (k + 1) ≤ n ∧ n < 2 ^ t * 2 ^ (k + 1) := by
  by_cases h : n < 2 ^ t
  · exact Or.inl h
  · refine Or.inr ⟨n.log2 - t, ?_⟩
    have hp : 0 < 2 ^ t := Nat.two_pow_pos t
    have hn : n ≠ 0 := by omega
    have h1 : t ≤ n.log2 := (Nat.le_log2 hn).2 (by omega)
    rw [← Nat.pow_add, ← Nat.pow_add, show t - 1 + (n.log2 - t + 1) = n.log2 by omega,
      show t + (n.log2 - t + 1) = n.log2 + 1 by omega]
    exact ⟨Nat.log2_self_le hn, Nat.lt_log2_self⟩

/-! ## Representable magnitudes and explicit cells -/

theorem step_of_rep {t k q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) ≤ q) (h2 : q < 2 ^ t) :
    stepN t (2 * (q * 2 ^ k)) = 2 * 2 ^ k := by
  have e : 2 * (q * 2 ^ k) = q * 2 ^ (k + 1) := by
    rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm]
  have hp : 0 < 2 ^ (k + 1) := Nat.two_pow_pos _
  rw [e, stepN_pow (k := k + 1) ht (Nat.mul_le_mul_right _ h1) (Nat.mul_lt_mul_of_pos_right h2 hp),
    Nat.pow_succ, Nat.mul_comm]

theorem boundary_iff {P q h : Nat} (hh : 0 < h) : 2 * (q * h) = P * (2 * h) ↔ q = P := by
  constructor
  · intro e
    have e2 : q * h = P * h := by
      rw [Nat.mul_left_comm P 2 h] at e; omega
    exact Nat.eq_of_mul_eq_mul_right hh e2
  · rintro rfl; rw [Nat.mul_left_comm]

/-- Explicit RNA cell of `q * 2^(k+1)`. -/
theorem cellRNA_explicit {t k q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) ≤ q) (h2 : q < 2 ^ t) :
    loRNAN t (2 * (q * 2 ^ k)) =
      2 * (q * 2 ^ k) - (if q = 2 ^ (t - 1) then 2 ^ k / 2 else 2 ^ k) ∧
    hiRNAN t (2 * (q * 2 ^ k)) = 2 * (q * 2 ^ k) + (2 ^ k - 1) := by
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  unfold loRNAN hiRNAN
  rw [step_of_rep ht h1 h2]
  refine ⟨?_, ?_⟩
  · by_cases hq : q = 2 ^ (t - 1)
    · rw [ite_eq_left ((boundary_iff hh).2 hq), ite_eq_left hq]; omega
    · rw [ite_eq_right (fun e => hq ((boundary_iff hh).1 e)), ite_eq_right hq]; omega
  · omega


theorem rnaN_small {t n : Nat} (h : n < 2 ^ t) : rnaN t n = n := by
  unfold rnaN; rw [stepN_one h]; omega

theorem rneN_small {t n : Nat} (h : n < 2 ^ t) : rneN t n = n := by
  unfold rneN; rw [stepN_one h, ite_eq_left (by omega)]; omega

/-- In the binade with step `2h`, RNA picks the unique `q` with `2qh - h ≤ n < 2qh + h`. -/
theorem rnaN_binade {t k n q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) * 2 ^ (k + 1) ≤ n)
    (h2 : n < 2 ^ t * 2 ^ (k + 1)) (h3 : 2 * (q * 2 ^ k) ≤ n + 2 ^ k)
    (h4 : n < 2 * (q * 2 ^ k) + 2 ^ k) : rnaN t n = 2 * (q * 2 ^ k) := by
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  have e : (2 : Nat) ^ (k + 1) = 2 * 2 ^ k := by rw [Nat.pow_succ, Nat.mul_comm]
  unfold rnaN
  rw [stepN_pow ht h1 h2, e, show 2 * 2 ^ k / 2 = 2 ^ k by omega]
  have hd : (n + 2 ^ k) / (2 * 2 ^ k) = q := by
    apply Nat.div_eq_of_lt_le
    · rw [Nat.mul_left_comm]; exact h3
    · show n + 2 ^ k < (q + 1) * (2 * 2 ^ k)
      rw [Nat.mul_left_comm, Nat.add_mul, Nat.one_mul]; omega
  rw [hd, Nat.mul_left_comm]

/-- In the binade with step `2h`, RNE picks `q` with ties going to even `q`. -/
theorem rneN_binade {t k n q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) * 2 ^ (k + 1) ≤ n)
    (h2 : n < 2 ^ t * 2 ^ (k + 1))
    (h3 : 2 * (q * 2 ^ k) < n + 2 ^ k ∨ (2 * (q * 2 ^ k) = n + 2 ^ k ∧ q % 2 = 0))
    (h4 : n < 2 * (q * 2 ^ k) + 2 ^ k ∨ (n = 2 * (q * 2 ^ k) + 2 ^ k ∧ q % 2 = 0)) :
    rneN t n = 2 * (q * 2 ^ k) := by
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  have e : (2 : Nat) ^ (k + 1) = 2 * 2 ^ k := by rw [Nat.pow_succ, Nat.mul_comm]
  unfold rneN
  rw [stepN_pow ht h1 h2, e]
  have hdm := Nat.div_add_mod n (2 * 2 ^ k)
  have hml := Nat.mod_lt n (show 2 * 2 ^ k > 0 by omega)
  revert hdm hml
  generalize n / (2 * 2 ^ k) = d
  generalize n % (2 * 2 ^ k) = r
  generalize 2 ^ k = h at *
  intro hdm hml
  have hdm' : 2 * (d * h) + r = n := by
    rw [← hdm, Nat.mul_assoc, Nat.mul_comm d h]
  suffices hs : (if 2 * r < 2 * h then d else if 2 * h < 2 * r then d + 1 else d + d % 2) = q by
    rw [hs, Nat.mul_left_comm]
  have hqd : q = d ∨ q = d + 1 := by
    have a1 : ¬ q < d := by
      intro hlt
      have := Nat.mul_le_mul_right h (show q + 1 ≤ d from hlt)
      rw [Nat.add_mul, Nat.one_mul] at this
      omega
    have a2 : ¬ d + 1 < q := by
      intro hlt
      have := Nat.mul_le_mul_right h (show d + 1 + 1 ≤ q from hlt)
      rw [Nat.add_mul, Nat.add_mul, Nat.one_mul] at this
      omega
    omega
  rcases hqd with rfl | rfl
  · by_cases c1 : 2 * r < 2 * h
    · rw [ite_eq_left c1]
    · rw [ite_eq_right c1]
      by_cases c2 : 2 * h < 2 * r
      · exfalso; omega
      · rw [ite_eq_right c2]; omega
  · rw [Nat.add_mul, Nat.one_mul] at h3 h4
    by_cases c1 : 2 * r < 2 * h
    · exfalso; omega
    · rw [ite_eq_right c1]
      by_cases c2 : 2 * h < 2 * r
      · rw [ite_eq_left c2]
      · rw [ite_eq_right c2]; omega

/-! ## Cell membership and exact cell characterisation (magnitudes) -/

/-- Data of the RNA quotient in a proper binade. -/
theorem rnaN_form {t k n : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) * 2 ^ (k + 1) ≤ n)
    (h2 : n < 2 ^ t * 2 ^ (k + 1)) :
    ∃ q, 2 ^ (t - 1) ≤ q ∧ q ≤ 2 ^ t ∧ rnaN t n = 2 * (q * 2 ^ k) ∧
      2 * (q * 2 ^ k) ≤ n + 2 ^ k ∧ n < 2 * (q * 2 ^ k) + 2 ^ k := by
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  have e : (2 : Nat) ^ (k + 1) = 2 * 2 ^ k := by rw [Nat.pow_succ, Nat.mul_comm]
  have hdm := Nat.div_add_mod (n + 2 ^ k) (2 * 2 ^ k)
  have hml := Nat.mod_lt (n + 2 ^ k) (show 2 * 2 ^ k > 0 by omega)
  have h1' := h1
  have h2' := h2
  rw [e, Nat.mul_left_comm] at h1' h2'
  refine ⟨(n + 2 ^ k) / (2 * 2 ^ k), ?_⟩
  revert hdm hml
  generalize (n + 2 ^ k) / (2 * 2 ^ k) = q
  generalize (n + 2 ^ k) % (2 * 2 ^ k) = r
  intro hdm hml
  rw [Nat.mul_assoc, Nat.mul_comm (2 ^ k) q] at hdm
  have a1 : 2 * (q * 2 ^ k) ≤ n + 2 ^ k := by omega
  have a2 : n < 2 * (q * 2 ^ k) + 2 ^ k := by omega
  refine ⟨?_, ?_, rnaN_binade ht h1 h2 a1 a2, a1, a2⟩
  · apply Nat.le_of_not_lt; intro hlt
    have := Nat.mul_le_mul_right (2 ^ k) (show q + 1 ≤ 2 ^ (t - 1) from hlt)
    rw [Nat.add_mul, Nat.one_mul] at this
    omega
  · apply Nat.le_of_not_lt; intro hlt
    have := Nat.mul_le_mul_right (2 ^ k) (show 2 ^ t + 1 ≤ q from hlt)
    rw [Nat.add_mul, Nat.one_mul] at this
    omega

/-- Data of the RNE quotient in a proper binade. -/
theorem rneN_form {t k n : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) * 2 ^ (k + 1) ≤ n)
    (h2 : n < 2 ^ t * 2 ^ (k + 1)) :
    ∃ q, 2 ^ (t - 1) ≤ q ∧ q ≤ 2 ^ t ∧ rneN t n = 2 * (q * 2 ^ k) ∧
      (2 * (q * 2 ^ k) < n + 2 ^ k ∨ (2 * (q * 2 ^ k) = n + 2 ^ k ∧ q % 2 = 0)) ∧
      (n < 2 * (q * 2 ^ k) + 2 ^ k ∨ (n = 2 * (q * 2 ^ k) + 2 ^ k ∧ q % 2 = 0)) := by
  obtain ⟨q, b1, b2, -, b4, b5⟩ := rnaN_form ht h1 h2
  have h1' := h1
  have h2' := h2
  rw [show (2 : Nat) ^ (k + 1) = 2 * 2 ^ k by rw [Nat.pow_succ, Nat.mul_comm],
    Nat.mul_left_comm] at h1' h2'
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  by_cases c : 2 * (q * 2 ^ k) = n + 2 ^ k ∧ q % 2 = 1
  · obtain ⟨c1, c2⟩ := c
    obtain ⟨u, rfl⟩ : ∃ u, q = u + 1 := ⟨q - 1, by omega⟩
    rw [Nat.add_mul, Nat.one_mul] at c1
    have a1 : n = 2 * (u * 2 ^ k) + 2 ^ k := by omega
    have a0 : u % 2 = 0 := by omega
    refine ⟨u, ?_, by omega, rneN_binade ht h1 h2 (Or.inl (by omega)) (Or.inr ⟨a1, a0⟩),
      Or.inl (by omega), Or.inr ⟨a1, a0⟩⟩
    apply Nat.le_of_not_lt; intro hlt
    have := Nat.mul_le_mul_right (2 ^ k) (show u + 1 ≤ 2 ^ (t - 1) from hlt)
    rw [Nat.add_mul, Nat.one_mul] at this
    omega
  · have a1 : 2 * (q * 2 ^ k) < n + 2 ^ k ∨ (2 * (q * 2 ^ k) = n + 2 ^ k ∧ q % 2 = 0) := by
      by_cases c1 : 2 * (q * 2 ^ k) = n + 2 ^ k
      · refine Or.inr ⟨c1, ?_⟩
        by_cases c2 : q % 2 = 1
        · exact absurd ⟨c1, c2⟩ c
        · omega
      · exact Or.inl (by omega)
    exact ⟨q, b1, b2, rneN_binade ht h1 h2 a1 (Or.inl b5), a1, Or.inl b5⟩

theorem two_pow_eq_boundary {t : Nat} (ht : 1 ≤ t) (k : Nat) :
    2 * (2 ^ t * 2 ^ k) = 2 * (2 ^ (t - 1) * 2 ^ (k + 1)) := by
  rw [two_pow_pred ht, Nat.pow_succ, Nat.mul_assoc, Nat.mul_comm (2 ^ k) 2,
    Nat.mul_left_comm (2 ^ (t - 1)) 2]

theorem pred_lt_pow {t : Nat} (ht : 1 ≤ t) : 2 ^ (t - 1) < 2 ^ t := by
  have := two_pow_pred ht
  have := Nat.two_pow_pos (t - 1)
  omega

theorem cell_small {t z : Nat} (h : z < 2 ^ t) : loRNAN t z = z ∧ hiRNAN t z = z := by
  unfold loRNAN hiRNAN
  rw [stepN_one h]
  have a : (if z = 2 ^ (t - 1) * 1 then 1 / 4 else 1 / 2) = 0 := by
    by_cases c : z = 2 ^ (t - 1) * 1
    · rw [ite_eq_left c]
    · rw [ite_eq_right c]
  rw [a]
  exact ⟨rfl, rfl⟩

/-- Every magnitude lies in the RNA cell of its rounded value. -/
theorem rnaN_mem {t : Nat} (ht : 1 ≤ t) (n : Nat) :
    loRNAN t (rnaN t n) ≤ n ∧ n ≤ hiRNAN t (rnaN t n) := by
  rcases binade_cases ht n with h | ⟨k, h1, h2⟩
  · rw [rnaN_small h, (cell_small h).1, (cell_small h).2]
    exact ⟨Nat.le_refl _, Nat.le_refl _⟩
  · obtain ⟨q, b1, b2, b3, b4, b5⟩ := rnaN_form ht h1 h2
    have hh : 0 < 2 ^ k := Nat.two_pow_pos k
    rw [b3]
    by_cases c : q = 2 ^ t
    · rw [c] at b4 b5 ⊢
      obtain ⟨e1, e2⟩ := cellRNA_explicit (k := k + 1) ht (Nat.le_refl _) (pred_lt_pow ht)
      rw [← two_pow_eq_boundary ht] at e1 e2
      rw [ite_eq_left rfl, Nat.pow_succ] at e1
      rw [e1, e2]
      exact ⟨by omega, by omega⟩
    · obtain ⟨e1, e2⟩ := cellRNA_explicit (k := k) ht b1 (show q < 2 ^ t by omega)
      rw [e1, e2]
      refine ⟨?_, by omega⟩
      by_cases c2 : q = 2 ^ (t - 1)
      · rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm, ← c2] at h1
        omega
      · rw [ite_eq_right c2]; omega

theorem int_cases (a : Int) : (∃ n : Nat, a = (n : Int)) ∨ (∃ n : Nat, a = -(n : Int)) := by
  by_cases h : 0 ≤ a
  · exact Or.inl ⟨a.natAbs, by omega⟩
  · exact Or.inr ⟨a.natAbs, by omega⟩

theorem oddExt_nat (f : Nat → Nat) (n : Nat) : oddExt f (n : Int) = (f n : Int) := by
  unfold oddExt
  rw [ite_eq_left (by omega), Int.natAbs_natCast]

theorem oddExt_neg_nat {f : Nat → Nat} (h0 : f 0 = 0) (n : Nat) :
    oddExt f (-(n : Int)) = -(f n : Int) := by
  by_cases h : n = 0
  · subst h; show oddExt f ((0 : Nat) : Int) = _
    rw [oddExt_nat, h0]; rfl
  · unfold oddExt
    rw [ite_eq_right (by omega), Int.natAbs_neg, Int.natAbs_natCast]

theorem rnaN_zero (t : Nat) : rnaN t 0 = 0 := rnaN_small (Nat.two_pow_pos t)
theorem rneN_zero (t : Nat) : rneN t 0 = 0 := rneN_small (Nat.two_pow_pos t)

theorem roundRNA_nat (t n : Nat) : roundRNA t (n : Int) = (rnaN t n : Int) := oddExt_nat _ n
theorem roundRNE_nat (t n : Nat) : roundRNE t (n : Int) = (rneN t n : Int) := oddExt_nat _ n
theorem roundRNA_neg_nat (t n : Nat) : roundRNA t (-(n : Int)) = -(rnaN t n : Int) :=
  oddExt_neg_nat (rnaN_zero t) n
theorem roundRNE_neg_nat (t n : Nat) : roundRNE t (-(n : Int)) = -(rneN t n : Int) :=
  oddExt_neg_nat (rneN_zero t) n

/-- RNA rounding is an odd function. -/
theorem roundRNA_odd_symm (t : Nat) (a : Int) : roundRNA t (-a) = -roundRNA t a := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNA_neg_nat, roundRNA_nat]
  · rw [Int.neg_neg, roundRNA_neg_nat, roundRNA_nat, Int.neg_neg]

/-- RNE rounding is an odd function. -/
theorem roundRNE_odd_symm (t : Nat) (a : Int) : roundRNE t (-a) = -roundRNE t a := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNE_neg_nat, roundRNE_nat]
  · rw [Int.neg_neg, roundRNE_neg_nat, roundRNE_nat, Int.neg_neg]

theorem natCast_two_pow (k : Nat) : ((2 ^ k : Nat) : Int) = (2 : Int) ^ k := by
  induction k with
  | zero => rfl
  | succ k ih => rw [Nat.pow_succ, Int.pow_succ, Int.natCast_mul, ih]; rfl

theorem endpoints_nat (t z : Nat) :
    loRNA t (z : Int) = (loRNAN t z : Int) ∧ hiRNA t (z : Int) = (hiRNAN t z : Int) := by
  unfold loRNA hiRNA
  have h : (0 : Int) ≤ (z : Int) := by omega
  simp only [ite_eq_left h, Int.natAbs_natCast]
  exact ⟨trivial, trivial⟩

theorem endpoints_neg (t z : Nat) :
    loRNA t (-(z : Int)) = -(hiRNAN t z : Int) ∧ hiRNA t (-(z : Int)) = -(loRNAN t z : Int) := by
  by_cases hz : z = 0
  · subst hz
    obtain ⟨a, b⟩ := cell_small (Nat.two_pow_pos t)
    obtain ⟨a', b'⟩ := endpoints_nat t 0
    rw [show (-((0 : Nat) : Int)) = ((0 : Nat) : Int) from rfl, a', b', a, b]
    exact ⟨rfl, rfl⟩
  · unfold loRNA hiRNA
    have h : ¬ (0 : Int) ≤ -(z : Int) := by omega
    simp only [ite_eq_right h, Int.natAbs_neg, Int.natAbs_natCast]
    exact ⟨trivial, trivial⟩

/-- Exact cell membership, RNA. -/
theorem roundRNA_mem_cell {t : Nat} (ht : 1 ≤ t) (a : Int) :
    loRNA t (roundRNA t a) ≤ a ∧ a ≤ hiRNA t (roundRNA t a) := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · have := rnaN_mem ht n
    rw [roundRNA_nat, (endpoints_nat _ _).1, (endpoints_nat _ _).2]
    exact ⟨by omega, by omega⟩
  · have := rnaN_mem ht n
    rw [roundRNA_neg_nat, (endpoints_neg _ _).1, (endpoints_neg _ _).2]
    exact ⟨by omega, by omega⟩

theorem sq_nonneg (n : Int) : 0 ≤ n * n := by
  rcases int_cases n with ⟨m, rfl⟩ | ⟨m, rfl⟩
  · exact Int.mul_nonneg (by omega) (by omega)
  · rw [Int.neg_mul_neg]; exact Int.mul_nonneg (by omega) (by omega)

theorem sq_mono {a b : Int} (h0 : 0 ≤ a) (h : a ≤ b) : a * a ≤ b * b :=
  Int.mul_le_mul h h h0 (by omega)

/-! ## RNE: relative error and collision gaps -/

/-- Relative error of RNE on magnitudes: `2^t |rne n - n| ≤ n` (both one-sided forms). -/
theorem rneN_err {t : Nat} (ht : 1 ≤ t) (n : Nat) :
    2 ^ t * rneN t n ≤ 2 ^ t * n + n ∧ 2 ^ t * n ≤ 2 ^ t * rneN t n + n := by
  rcases binade_cases ht n with h | ⟨k, h1, h2⟩
  · rw [rneN_small h]; exact ⟨by omega, by omega⟩
  · obtain ⟨q, -, -, e, a1, a2⟩ := rneN_form ht h1 h2
    have hb : 2 ^ t * 2 ^ k ≤ n := by
      have := two_pow_eq_boundary ht k
      omega
    have u1 : rneN t n ≤ n + 2 ^ k := by omega
    have u2 : n ≤ rneN t n + 2 ^ k := by omega
    have m1 := Nat.mul_le_mul_left (2 ^ t) u1
    have m2 := Nat.mul_le_mul_left (2 ^ t) u2
    rw [Nat.mul_add] at m1 m2
    exact ⟨by omega, by omega⟩

/-- Magnitudes from `2^t` on round to at least `2^t`. -/
theorem rneN_ge {t n : Nat} (ht : 1 ≤ t) (h : 2 ^ t ≤ n) : 2 ^ t ≤ rneN t n := by
  rcases binade_cases ht n with h' | ⟨k, h1, h2⟩
  · omega
  · obtain ⟨q, b1, -, e, -, -⟩ := rneN_form ht h1 h2
    have hh : 0 < 2 ^ k := Nat.two_pow_pos k
    have m1 := Nat.mul_le_mul b1 (show 1 ≤ 2 ^ k from hh)
    have := two_pow_pred ht
    omega

/-- Two distinct magnitudes in one RNE cell are both at least `2^t`. -/
theorem rneN_collision_ge {t a b : Nat} (ht : 1 ≤ t) (h : rneN t a = rneN t b) (hne : a ≠ b) :
    2 ^ t ≤ a := by
  apply Nat.le_of_not_lt; intro ha
  rw [rneN_small ha] at h
  by_cases hb : b < 2 ^ t
  · rw [rneN_small hb] at h; exact hne h
  · have := rneN_ge ht (Nat.le_of_not_lt hb); omega

/-- Signed relative error: `|roundRNE t a - a| · 2^t ≤ |a|` for every integer `a`. -/
theorem roundRNE_err {t : Nat} (ht : 1 ≤ t) (a : Int) :
    ((roundRNE t a - a).natAbs : Int) * ((2 ^ t : Nat) : Int) ≤ (a.natAbs : Int) := by
  have key : ∀ n : Nat, (((rneN t n : Int) - (n : Int)).natAbs : Int) * ((2 ^ t : Nat) : Int)
      ≤ (n : Int) := by
    intro n
    obtain ⟨h1, h2⟩ := rneN_err ht n
    rw [← Int.natCast_mul]
    apply Int.ofNat_le.2
    rw [Nat.mul_comm]
    generalize rneN t n = r at *
    by_cases c : n ≤ r
    · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le c
      rw [show (((n + d : Nat) : Int) - (n : Int)).natAbs = d by omega]
      rw [Nat.mul_add] at h1; omega
    · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le (Nat.le_of_not_le c)
      rw [show (((r : Nat) : Int) - ((r + d : Nat) : Int)).natAbs = d by omega]
      rw [Nat.mul_add] at h2; omega
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNE_nat, Int.natAbs_natCast]; exact key n
  · rw [roundRNE_neg_nat, Int.natAbs_neg, Int.natAbs_natCast,
      show (-(rneN t n : Int) - -(n : Int)).natAbs = ((rneN t n : Int) - (n : Int)).natAbs by omega]
    exact key n

/-- **Binary16 error bound**: `|roundRNE 11 a - a| · 2048 ≤ |a|` on the finite integer range
`|a| ≤ 65519`.  (`roundRNE_err` shows the range restriction is not needed.) -/
theorem rne_abs_err_le_2048 (a : Int) (_ha : (a.natAbs : Int) ≤ 65519) :
    ((roundRNE 11 a - a).natAbs : Int) * 2048 ≤ (a.natAbs : Int) :=
  roundRNE_err (t := 11) (by omega) a

/-- Two distinct integers with the same RNE value have magnitude at least `2^t`. -/
theorem roundRNE_collision_ge {t : Nat} (ht : 1 ≤ t) {a b : Int}
    (h : roundRNE t a = roundRNE t b) (hne : a ≠ b) : ((2 ^ t : Nat) : Int) ≤ (a.natAbs : Int) := by
  have hp := Nat.two_pow_pos t
  have pos : ∀ n : Nat, rneN t n = 0 → n = 0 := by
    intro n hn
    by_cases c : n < 2 ^ t
    · rw [rneN_small c] at hn; exact hn
    · have := rneN_ge ht (Nat.le_of_not_lt c); omega
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩ <;> rcases int_cases b with ⟨k, rfl⟩ | ⟨k, rfl⟩
  · rw [roundRNE_nat, roundRNE_nat] at h
    have := rneN_collision_ge ht (Int.ofNat.inj h) (fun e => hne (congrArg _ e))
    omega
  · rw [roundRNE_nat, roundRNE_neg_nat] at h
    have h1 := pos n (by omega)
    have h2 := pos k (by omega)
    omega
  · rw [roundRNE_nat, roundRNE_neg_nat] at h
    have h1 := pos n (by omega)
    have h2 := pos k (by omega)
    omega
  · rw [roundRNE_neg_nat, roundRNE_neg_nat] at h
    have := rneN_collision_ge ht (a := n) (b := k) (by omega) (by omega)
    omega

/-- The first binary16 RNE cell containing two integers at distance two has centre `2052`. -/
theorem roundRNE_gap_two {a : Int} (h : roundRNE 11 a = roundRNE 11 (a + 2)) :
    2052 ≤ ((a + 1).natAbs : Int) := by
  have h1 := roundRNE_collision_ge (t := 11) (by omega) h (by omega)
  have h2 := roundRNE_collision_ge (t := 11) (by omega) h.symm (by omega)
  have e : ((2 ^ 11 : Nat) : Int) = 2048 := rfl
  rw [e] at h1 h2
  have fin : ∀ i : Fin 3, rneN 11 (2048 + i.1) ≠ rneN 11 (2048 + i.1 + 2) := by decide +kernel
  apply Int.le_of_not_gt; intro hc
  by_cases s : 0 ≤ a
  · obtain ⟨i, hi, rfl⟩ : ∃ i : Nat, i < 3 ∧ a = ((2048 + i : Nat) : Int) :=
      ⟨(a - 2048).natAbs, by omega, by omega⟩
    rw [show ((2048 + i : Nat) : Int) + 2 = ((2048 + i + 2 : Nat) : Int) by omega, roundRNE_nat,
      roundRNE_nat] at h
    exact fin ⟨i, hi⟩ (Int.ofNat.inj h)
  · obtain ⟨i, hi, rfl⟩ : ∃ i : Nat, i < 3 ∧ a = -((2048 + i + 2 : Nat) : Int) :=
      ⟨(a + 2050).natAbs, by omega, by omega⟩
    rw [show -((2048 + i + 2 : Nat) : Int) + 2 = -((2048 + i : Nat) : Int) by omega,
      roundRNE_neg_nat, roundRNE_neg_nat] at h
    exact fin ⟨i, hi⟩ (Int.ofNat.inj (Int.neg_inj.1 h)).symm

/-! ## Vectors of length `2^m` -/

/-- Integer vectors of length `2^m`. -/
inductive Vec : Nat → Type
  | leaf : Int → Vec 0
  | node {m : Nat} : Vec m → Vec m → Vec (m + 1)
deriving DecidableEq

namespace Vec

/-! ## Coordinates -/

/-- Coordinate `i` (junk-free for `i < 2^m`). -/
def get : {m : Nat} → Vec m → Nat → Int
  | _, .leaf a, _ => a
  | _, .node (m := m) u v, i => if i < 2 ^ m then get u i else get v (i - 2 ^ m)

/-- Vector with prescribed coordinates `f 0, ..., f (2^m - 1)`. -/
def ofFn : (m : Nat) → (Nat → Int) → Vec m
  | 0, f => .leaf (f 0)
  | m + 1, f => .node (ofFn m f) (ofFn m (fun i => f (i + 2 ^ m)))

theorem get_ofFn : ∀ (m : Nat) (f : Nat → Int) (i : Nat), i < 2 ^ m → get (ofFn m f) i = f i
  | 0, f, i, h => by
    have : i = 0 := by rw [Nat.pow_zero] at h; omega
    subst this; rfl
  | m + 1, f, i, h => by
    rw [Nat.pow_succ] at h
    unfold ofFn get
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]; exact get_ofFn m f i c
    · rw [ite_eq_right c, get_ofFn m _ _ (by omega)]
      show f (i - 2 ^ m + 2 ^ m) = f i
      rw [Nat.sub_add_cancel (by omega)]

/-- Vectors are determined by their coordinates `i < 2^m`. -/
theorem ext_get : ∀ {m : Nat} (x y : Vec m), (∀ i, i < 2 ^ m → get x i = get y i) → x = y
  | _, .leaf a, .leaf b, h => by
    have := h 0 (by rw [Nat.pow_zero]; omega)
    exact congrArg Vec.leaf this
  | _, .node (m := m) u v, .node u' v', h => by
    have h1 : u = u' := ext_get u u' fun i hi => by
      have := h i (by rw [Nat.pow_succ]; omega)
      unfold get at this
      rw [ite_eq_left hi, ite_eq_left hi] at this
      exact this
    have h2 : v = v' := ext_get v v' fun i hi => by
      have := h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega)
      unfold get at this
      rw [ite_eq_right (by omega), ite_eq_right (by omega), Nat.add_sub_cancel] at this
      exact this
    rw [h1, h2]

/-! ## Pointwise operations -/

def map (f : Int → Int) : {m : Nat} → Vec m → Vec m
  | _, .leaf a => .leaf (f a)
  | _, .node u v => .node (map f u) (map f v)

def zip (f : Int → Int → Int) : {m : Nat} → Vec m → Vec m → Vec m
  | _, .leaf a, .leaf b => .leaf (f a b)
  | _, .node u v, .node u' v' => .node (zip f u u') (zip f v v')

def sum : {m : Nat} → Vec m → Int
  | _, .leaf a => a
  | _, .node u v => sum u + sum v

/-- Constant vector. -/
def const : (m : Nat) → Int → Vec m
  | 0, a => .leaf a
  | m + 1, a => .node (const m a) (const m a)

/-- Every coordinate satisfies `P`. -/
def All (P : Int → Prop) : {m : Nat} → Vec m → Prop
  | _, .leaf a => P a
  | _, .node u v => All P u ∧ All P v

/-- Every pair of corresponding coordinates satisfies `P`. -/
def All2 (P : Int → Int → Prop) : {m : Nat} → Vec m → Vec m → Prop
  | _, .leaf a, .leaf b => P a b
  | _, .node u v, .node u' v' => All2 P u u' ∧ All2 P v v'

abbrev add {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a + b) x y
abbrev sub {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a - b) x y
abbrev mul {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a * b) x y
abbrev smul {m : Nat} (c : Int) (x : Vec m) : Vec m := map (fun a => c * a) x

/-- Inner product. -/
def dot {m : Nat} (x y : Vec m) : Int := sum (mul x y)
/-- Squared Euclidean norm. -/
def normSq {m : Nat} (x : Vec m) : Int := sum (map (fun a => a * a) x)
/-- Absolute-value sum. -/
def l1 {m : Nat} (x : Vec m) : Int := sum (map (fun a => (a.natAbs : Int)) x)
/-- Parity of the coordinate sum, `0` or `1`. -/
def parity {m : Nat} (x : Vec m) : Int := sum x % 2

theorem all_iff_get (P : Int → Prop) : ∀ {m : Nat} (x : Vec m),
    All P x ↔ ∀ i, i < 2 ^ m → P (get x i)
  | _, .leaf a => ⟨fun h _ _ => h, fun h => h 0 (by rw [Nat.pow_zero]; omega)⟩
  | _, .node (m := m) u v => by
    unfold All
    rw [all_iff_get P u, all_iff_get P v]
    constructor
    · rintro ⟨h1, h2⟩ i hi
      rw [Nat.pow_succ] at hi
      unfold get
      by_cases c : i < 2 ^ m
      · rw [ite_eq_left c]; exact h1 i c
      · rw [ite_eq_right c]; exact h2 _ (by omega)
    · intro h
      constructor
      · intro i hi
        have := h i (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_left hi] at this; exact this
      · intro i hi
        have := h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_right (by omega), Nat.add_sub_cancel] at this; exact this

theorem get_map (f : Int → Int) : ∀ {m : Nat} (x : Vec m) (i : Nat), get (map f x) i = f (get x i)
  | _, .leaf a, _ => rfl
  | _, .node (m := m) u v, i => by
    unfold map get
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c]; exact get_map f u i
    · rw [ite_eq_right c, ite_eq_right c]; exact get_map f v _

theorem get_zip (f : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m) (i : Nat),
    get (zip f x y) i = f (get x i) (get y i)
  | _, .leaf a, .leaf b, _ => rfl
  | _, .node (m := m) u v, .node u' v', i => by
    simp only [zip, get]
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c, ite_eq_left c]; exact get_zip f u u' i
    · rw [ite_eq_right c, ite_eq_right c, ite_eq_right c]; exact get_zip f v v' _

theorem All.imp {P Q : Int → Prop} (h : ∀ a, P a → Q a) : ∀ {m : Nat} (x : Vec m), All P x → All Q x
  | _, .leaf a, hx => h a hx
  | _, .node u v, hx => ⟨All.imp h u hx.1, All.imp h v hx.2⟩

theorem All.of_forall {P : Int → Prop} (h : ∀ a, P a) : ∀ {m : Nat} (x : Vec m), All P x
  | _, .leaf a => h a
  | _, .node u v => ⟨All.of_forall h u, All.of_forall h v⟩

theorem map_congr {f g : Int → Int} : ∀ {m : Nat} (x : Vec m), All (fun a => f a = g a) x →
    map f x = map g x
  | _, .leaf a, h => congrArg Vec.leaf h
  | _, .node u v, h => by unfold map; rw [map_congr u h.1, map_congr v h.2]

theorem map_id' {f : Int → Int} (h : ∀ a, f a = a) : ∀ {m : Nat} (x : Vec m), map f x = x
  | _, .leaf a => congrArg Vec.leaf (h a)
  | _, .node u v => by unfold map; rw [map_id' h u, map_id' h v]

theorem map_map (f g : Int → Int) : ∀ {m : Nat} (x : Vec m), map f (map g x) = map (fun a => f (g a)) x
  | _, .leaf _ => rfl
  | _, .node u v => by simp only [map, map_map f g u, map_map f g v]

theorem map_zip (f : Int → Int) (g : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    map f (zip g x y) = zip (fun a b => f (g a b)) x y
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by simp only [map, zip, map_zip f g u u', map_zip f g v v']

theorem zip_map_map (f g : Int → Int) (h : Int → Int → Int) : ∀ {m : Nat} (x : Vec m),
    zip h (map f x) (map g x) = map (fun a => h (f a) (g a)) x
  | _, .leaf _ => rfl
  | _, .node u v => by simp only [map, zip, zip_map_map f g h u, zip_map_map f g h v]

/-- Coordinatewise identities in two variables lift to vectors. -/
theorem zip_congr {f g : Int → Int → Int} (h : ∀ a b, f a b = g a b) : ∀ {m : Nat} (x y : Vec m),
    zip f x y = zip g x y
  | _, .leaf a, .leaf b => congrArg Vec.leaf (h a b)
  | _, .node u v, .node u' v' => by simp only [zip]; rw [zip_congr h u u', zip_congr h v v']

/-! ## Sums -/

theorem sum_const : ∀ (m : Nat) (a : Int), sum (const m a) = 2 ^ m * a
  | 0, a => by rw [Int.pow_zero, Int.one_mul]; rfl
  | m + 1, a => by
    unfold const sum
    rw [sum_const m a, Int.pow_succ, Int.mul_assoc, Int.mul_left_comm]; omega

theorem sum_zip_add (f g : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a b => f a b + g a b) x y) = sum (zip f x y) + sum (zip g x y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_add f g u u', sum_zip_add f g v v']; omega

theorem sum_zip_smul (c : Int) (f : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a b => c * f a b) x y) = c * sum (zip f x y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_smul c f u u', sum_zip_smul c f v v', Int.mul_add]

theorem sum_zip_left (f : Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a _ => f a) x y) = sum (map f x)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum, map]
    rw [sum_zip_left f u u', sum_zip_left f v v']

theorem sum_zip_right (f : Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun _ b => f b) x y) = sum (map f y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum, map]
    rw [sum_zip_right f u u', sum_zip_right f v v']

theorem sum_zip_const (c : Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun _ _ => c) x y) = 2 ^ m * c
  | _, .leaf _, .leaf _ => by rw [Int.pow_zero, Int.one_mul]; rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_const c u u', sum_zip_const c v v', Int.pow_succ, Int.mul_assoc,
      Int.mul_left_comm]; omega

theorem sum_map_smul (c : Int) (f : Int → Int) : ∀ {m : Nat} (x : Vec m),
    sum (map (fun a => c * f a) x) = c * sum (map f x)
  | _, .leaf _ => rfl
  | _, .node u v => by
    unfold map sum
    rw [sum_map_smul c f u, sum_map_smul c f v, Int.mul_add]

theorem sum_map_add_const (c : Int) (f : Int → Int) : ∀ {m : Nat} (x : Vec m),
    sum (map (fun a => f a + c) x) = sum (map f x) + 2 ^ m * c
  | _, .leaf _ => by rw [Int.pow_zero, Int.one_mul]; rfl
  | _, .node (m := m) u v => by
    unfold map sum
    rw [sum_map_add_const c f u, sum_map_add_const c f v, Int.pow_succ, Int.mul_assoc,
      Int.mul_left_comm]; omega

theorem sum_map_le {f g : Int → Int} : ∀ {m : Nat} (x : Vec m), All (fun a => f a ≤ g a) x →
    sum (map f x) ≤ sum (map g x)
  | _, .leaf _, h => h
  | _, .node u v, h => Int.add_le_add (sum_map_le u h.1) (sum_map_le v h.2)

theorem sum_zip_le {f g : Int → Int → Int} : ∀ {m : Nat} (x y : Vec m),
    All2 (fun a b => f a b ≤ g a b) x y → sum (zip f x y) ≤ sum (zip g x y)
  | _, .leaf _, .leaf _, h => h
  | _, .node u v, .node u' v', h => Int.add_le_add (sum_zip_le u u' h.1) (sum_zip_le v v' h.2)

/-- Combine coordinatewise facts about `x`, about `y`, and equality of images. -/
theorem all2_of {P : Int → Prop} {R : Int → Prop} {f : Int → Int} {S : Int → Int → Prop}
    (h : ∀ a b, P a → R b → f a = f b → S a b) : ∀ {m : Nat} (x y : Vec m),
    All P x → All R y → map f x = map f y → All2 S x y
  | _, .leaf a, .leaf b, hx, hy, e => h a b hx hy (Vec.leaf.inj e)
  | _, .node u v, .node u' v', hx, hy, e => by
    have e' := Vec.node.inj e
    exact ⟨all2_of h u u' hx.1 hy.1 e'.1, all2_of h v v' hx.2 hy.2 e'.2⟩

theorem normSq_nonneg {m : Nat} (x : Vec m) : 0 ≤ normSq x := by
  have := sum_map_le (f := fun _ => (0 : Int) * 0) (g := fun a => a * a) x
    (All.of_forall (fun a => sq_nonneg a) x)
  rw [sum_map_smul 0 (fun _ => 0) x, Int.zero_mul] at this
  exact this

theorem l1_add_le : ∀ {m : Nat} (x y : Vec m), l1 (add x y) ≤ l1 x + l1 y
  | _, .leaf a, .leaf b => by
    show ((a + b).natAbs : Int) ≤ (a.natAbs : Int) + (b.natAbs : Int); omega
  | _, .node u v, .node u' v' => by
    have h1 := l1_add_le u u'
    have h2 := l1_add_le v v'
    unfold l1 at *
    simp only [add, zip, map, sum] at *; omega

theorem l1_sub_le : ∀ {m : Nat} (x y : Vec m), l1 (sub x y) ≤ l1 x + l1 y
  | _, .leaf a, .leaf b => by
    show ((a - b).natAbs : Int) ≤ (a.natAbs : Int) + (b.natAbs : Int); omega
  | _, .node u v, .node u' v' => by
    have h1 := l1_sub_le u u'
    have h2 := l1_sub_le v v'
    unfold l1 at *
    simp only [sub, zip, map, sum] at *; omega

theorem parity_add (x y : Int) : (x - y) % 2 = (x + y) % 2 := by omega

theorem sum_add {m : Nat} (x y : Vec m) : sum (add x y) = sum x + sum y := by
  have h := sum_zip_add (fun a _ => a) (fun _ b => b) x y
  rw [sum_zip_left (fun a => a), sum_zip_right (fun a => a), map_id' (fun _ => rfl),
    map_id' (fun _ => rfl)] at h
  exact h

theorem sum_sub : ∀ {m : Nat} (x y : Vec m), sum (sub x y) = sum x - sum y
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    have h1 := sum_sub u u'
    have h2 := sum_sub v v'
    simp only [sub, zip, sum] at *; omega

end Vec

open Vec

/-! ## The transform -/

/-- Fast Walsh-Hadamard transform (Sylvester order, unnormalised). -/
def fwht : (m : Nat) → Vec m → Vec m
  | 0, x => x
  | m + 1, .node u v => .node (fwht m (add u v)) (fwht m (sub u v))

/-- All coordinates of `d` are `±1`. -/
def IsSign {m : Nat} (d : Vec m) : Prop := All (fun a => a = 1 ∨ a = -1) d

/-- `A x` for `A = H_N · diag(d)`. -/
def signedHad (m : Nat) (d x : Vec m) : Vec m := fwht m (mul d x)

/-- `Aᵀ y = diag(d) · H_N y`. -/
def adjoint {m : Nat} (d y : Vec m) : Vec m := mul d (fwht m y)

/-- Row `i` of the Sylvester matrix `[[H, H], [H, -H]]`. -/
def sylvesterRow : (m : Nat) → Nat → Vec m
  | 0, _ => .leaf 1
  | m + 1, i =>
    if i < 2 ^ m then .node (sylvesterRow m i) (sylvesterRow m i)
    else .node (sylvesterRow m (i - 2 ^ m)) (smul (-1) (sylvesterRow m (i - 2 ^ m)))

theorem sylvesterRow_sign : ∀ (m i : Nat), IsSign (sylvesterRow m i)
  | 0, _ => Or.inl rfl
  | m + 1, i => by
    unfold sylvesterRow
    have neg : ∀ {k : Nat} (x : Vec k), IsSign x → IsSign (smul (-1) x) := by
      intro k x
      induction x with
      | leaf a => 
        intro h
        rcases h with h | h
        · subst h; exact Or.inr rfl
        · subst h; exact Or.inl rfl
      | node u v ihu ihv => intro h; exact ⟨ihu h.1, ihv h.2⟩
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]; exact ⟨sylvesterRow_sign m i, sylvesterRow_sign m i⟩
    · rw [ite_eq_right c]; exact ⟨sylvesterRow_sign m _, neg _ (sylvesterRow_sign m _)⟩

theorem dot_add_right : ∀ {m : Nat} (r x y : Vec m), dot r (add x y) = dot r x + dot r y
  | _, .leaf _, .leaf _, .leaf _ => Int.mul_add _ _ _
  | _, .node r s, .node u v, .node u' v' => by
    have h1 := dot_add_right r u u'
    have h2 := dot_add_right s v v'
    unfold dot at *
    simp only [add, mul, zip, sum] at *; omega

theorem dot_sub_right : ∀ {m : Nat} (r x y : Vec m), dot r (sub x y) = dot r x - dot r y
  | _, .leaf _, .leaf _, .leaf _ => Int.mul_sub _ _ _
  | _, .node r s, .node u v, .node u' v' => by
    have h1 := dot_sub_right r u u'
    have h2 := dot_sub_right s v v'
    unfold dot at *
    simp only [sub, mul, zip, sum] at *; omega

theorem dot_smul_left : ∀ {m : Nat} (c : Int) (x y : Vec m), dot (smul c x) y = c * dot x y
  | _, _, .leaf _, .leaf _ => Int.mul_assoc _ _ _
  | _, c, .node u v, .node u' v' => by
    have h1 := dot_smul_left c u u'
    have h2 := dot_smul_left c v v'
    unfold dot at *
    simp only [smul, map, mul, zip, sum] at *
    rw [h1, h2, Int.mul_add]

theorem dot_comm : ∀ {m : Nat} (x y : Vec m), dot x y = dot y x
  | _, .leaf _, .leaf _ => Int.mul_comm _ _
  | _, .node u v, .node u' v' => by
    have h1 := dot_comm u u'
    have h2 := dot_comm v v'
    unfold dot at *
    simp only [mul, zip, sum] at *; omega

/-- The fast transform is the Sylvester matrix: `(H x)_i = Σ_j H_{ij} x_j`. -/
theorem fwht_eq_sylvester : ∀ (m : Nat) (x : Vec m) (i : Nat),
    get (fwht m x) i = dot (sylvesterRow m i) x
  | 0, .leaf a, _ => by
    show a = 1 * a; rw [Int.one_mul]
  | m + 1, .node u v, i => by
    simp only [fwht, sylvesterRow, Vec.get]
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c, fwht_eq_sylvester m, dot_add_right]; rfl
    · rw [ite_eq_right c, ite_eq_right c, fwht_eq_sylvester m, dot_sub_right]
      show _ = dot (sylvesterRow m (i - 2 ^ m)) u + dot (smul (-1) (sylvesterRow m (i - 2 ^ m))) v
      rw [dot_smul_left]; omega

/-! ## Linearity -/

theorem fwht_add : ∀ (m : Nat) (x y : Vec m), fwht m (add x y) = add (fwht m x) (fwht m y)
  | 0, _, _ => rfl
  | m + 1, .node u v, .node u' v' => by
    have e1 : add (add u u') (add v v') = add (add u v) (add u' v') := by
      apply ext_get; intro i _; simp only [get_zip]; omega
    have e2 : sub (add u u') (add v v') = add (sub u v) (sub u' v') := by
      apply ext_get; intro i _; simp only [get_zip]; omega
    show Vec.node (fwht m (add (add u u') (add v v'))) (fwht m (sub (add u u') (add v v'))) =
      Vec.node (add (fwht m (add u v)) (fwht m (add u' v')))
        (add (fwht m (sub u v)) (fwht m (sub u' v')))
    rw [e1, e2, fwht_add m (add u v), fwht_add m (sub u v)]

theorem fwht_smul (c : Int) : ∀ (m : Nat) (x : Vec m), fwht m (smul c x) = smul c (fwht m x)
  | 0, _ => rfl
  | m + 1, .node u v => by
    have e1 : add (smul c u) (smul c v) = smul c (add u v) := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_add]
    have e2 : sub (smul c u) (smul c v) = smul c (sub u v) := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_sub]
    show Vec.node (fwht m (add (smul c u) (smul c v))) (fwht m (sub (smul c u) (smul c v))) =
      Vec.node (smul c (fwht m (add u v))) (smul c (fwht m (sub u v)))
    rw [e1, e2, fwht_smul c m, fwht_smul c m]

theorem sub_eq_add_smul {m : Nat} (x y : Vec m) : sub x y = add x (smul (-1) y) := by
  apply ext_get; intro i _; simp only [get_zip, get_map]; omega

theorem fwht_sub (m : Nat) (x y : Vec m) : fwht m (sub x y) = sub (fwht m x) (fwht m y) := by
  rw [sub_eq_add_smul, fwht_add, fwht_smul, ← sub_eq_add_smul]

/-! ## Involution, adjoint, Parseval, common parity -/

/-- **(a) Involution**, vector form: `H (H x) = 2^m x`. -/
theorem hadamard_involution_vec : ∀ (m : Nat) (x : Vec m), fwht m (fwht m x) = smul (2 ^ m) x
  | 0, x => by
    rw [Int.pow_zero]; exact (map_id' (fun a => Int.one_mul a) x).symm
  | m + 1, .node u v => by
    have e1 : add (add u v) (sub u v) = smul 2 u := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; omega
    have e2 : sub (add u v) (sub u v) = smul 2 v := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; omega
    show Vec.node (fwht m (add (fwht m (add u v)) (fwht m (sub u v))))
      (fwht m (sub (fwht m (add u v)) (fwht m (sub u v)))) =
      Vec.node (smul (2 ^ (m + 1)) u) (smul (2 ^ (m + 1)) v)
    have e3 : ∀ w : Vec m, smul (2 ^ m) (smul 2 w) = smul (2 ^ (m + 1)) w := by
      intro w; apply ext_get; intro i _; simp only [get_map]; rw [Int.pow_succ, Int.mul_assoc]
    rw [← fwht_add, ← fwht_sub, e1, e2, hadamard_involution_vec m, hadamard_involution_vec m,
      e3, e3]

/-- **(a) Involution**, coordinate form: `(H (H x))_j = 2^m x_j`. -/
theorem hadamard_involution (m : Nat) (x : Vec m) (j : Nat) :
    get (fwht m (fwht m x)) j = 2 ^ m * get x j := by
  rw [hadamard_involution_vec, get_map]

theorem sign_mul_self {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) : mul d (mul d x) = x := by
  apply ext_get; intro i hi
  simp only [get_zip]
  rcases (all_iff_get _ d).1 hd i hi with h | h <;> rw [h] <;> omega

theorem signedHad_adjoint_vec {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    adjoint d (signedHad m d x) = smul (2 ^ m) x := by
  unfold adjoint signedHad
  rw [hadamard_involution_vec]
  have e : mul d (smul (2 ^ m) (mul d x)) = smul (2 ^ m) (mul d (mul d x)) := by
    apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_left_comm]
  rw [e, sign_mul_self hd]

/-- **(a) Adjoint inversion**: `(Aᵀ A x)_j = 2^m x_j` for every sign diagonal. -/
theorem signedHad_adjoint {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (j : Nat) :
    get (adjoint d (signedHad m d x)) j = 2 ^ m * get x j := by
  rw [signedHad_adjoint_vec hd, get_map]

theorem dot_add_left {m : Nat} (r x y : Vec m) : dot (add x y) r = dot x r + dot y r := by
  rw [dot_comm, dot_add_right, dot_comm r x, dot_comm r y]

theorem dot_sub_left {m : Nat} (r x y : Vec m) : dot (sub x y) r = dot x r - dot y r := by
  rw [dot_comm, dot_sub_right, dot_comm r x, dot_comm r y]

/-- The transform is symmetric. -/
theorem fwht_symm : ∀ (m : Nat) (x y : Vec m), dot (fwht m x) y = dot x (fwht m y)
  | 0, _, _ => rfl
  | m + 1, .node u v, .node u' v' => by
    show dot (fwht m (add u v)) u' + dot (fwht m (sub u v)) v' =
      dot u (fwht m (add u' v')) + dot v (fwht m (sub u' v'))
    rw [fwht_symm m, fwht_symm m, dot_add_left, dot_sub_left, fwht_add, fwht_sub, dot_add_right,
      dot_sub_right]
    omega

/-- `adjoint d` really is the transpose of `signedHad m d`. -/
theorem signedHad_dot_adjoint {m : Nat} (d x y : Vec m) :
    dot (signedHad m d x) y = dot x (adjoint d y) := by
  unfold signedHad adjoint
  rw [fwht_symm]
  unfold dot
  congr 1
  apply ext_get; intro i _; simp only [get_zip]
  rw [Int.mul_comm (get d i), Int.mul_assoc]

theorem normSq_eq_dot : ∀ {m : Nat} (x : Vec m), normSq x = dot x x
  | _, .leaf _ => rfl
  | _, .node u v => by
    have h1 := normSq_eq_dot u
    have h2 := normSq_eq_dot v
    unfold normSq dot at *
    simp only [map, mul, zip, sum] at *; omega

/-- **(b) Parseval**: `Σ_i (A x)_i² = 2^m Σ_j x_j²`. -/
theorem hadamard_parseval {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    normSq (signedHad m d x) = 2 ^ m * normSq x := by
  rw [normSq_eq_dot, signedHad_dot_adjoint, signedHad_adjoint_vec hd, dot_comm, dot_smul_left,
    normSq_eq_dot]

theorem fwht_common_parity : ∀ (m : Nat) (x : Vec m), All (fun a => a % 2 = parity x) (fwht m x)
  | 0, .leaf _ => rfl
  | m + 1, .node u v => by
    have h1 := fwht_common_parity m (add u v)
    have h2 := fwht_common_parity m (sub u v)
    unfold parity at *
    rw [sum_add] at h1
    rw [sum_sub, parity_add] at h2
    exact ⟨h1, h2⟩

theorem parity_sign : ∀ {m : Nat} (d x : Vec m), IsSign d → parity (mul d x) = parity x
  | _, .leaf a, .leaf b, h => by
    show a * b % 2 = b % 2
    rcases h with h | h <;> subst h <;> omega
  | _, .node d d', .node u v, h => by
    have h1 := parity_sign d u h.1
    have h2 := parity_sign d' v h.2
    unfold parity at *
    simp only [mul, zip, sum] at *; omega

/-- **(c) Common parity**, all-coordinates form. -/
theorem hadamard_common_parity_all {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    All (fun a => a % 2 = parity x) (signedHad m d x) := by
  have := fwht_common_parity m (mul d x)
  rw [parity_sign d x hd] at this
  exact this

/-- **(c) Common parity**: `(A x)_i ≡ Σ_j x_j (mod 2)` for every row `i`. -/
theorem hadamard_common_parity {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (i : Nat)
    (hi : i < 2 ^ m) : get (signedHad m d x) i % 2 = sum x % 2 :=
  (all_iff_get _ _).1 (hadamard_common_parity_all hd x) i hi

/-- Every coordinate of `H x` is at most `Σ |x_j|` in magnitude. -/
theorem fwht_abs_le_l1 : ∀ (m : Nat) (x : Vec m), All (fun a => (a.natAbs : Int) ≤ l1 x) (fwht m x)
  | 0, .leaf _ => Int.le_refl _
  | m + 1, .node u v => by
    have h1 := fwht_abs_le_l1 m (add u v)
    have h2 := fwht_abs_le_l1 m (sub u v)
    have k1 := l1_add_le u v
    have k2 := l1_sub_le u v
    have e : l1 (Vec.node u v) = l1 u + l1 v := rfl
    rw [e]
    exact ⟨All.imp (fun a h => Int.le_trans h k1) _ h1, All.imp (fun a h => Int.le_trans h k2) _ h2⟩

theorem adjoint_abs_le_l1 {m : Nat} {d : Vec m} (hd : IsSign d) (y : Vec m) :
    All (fun a => (a.natAbs : Int) ≤ l1 y) (adjoint d y) := by
  rw [all_iff_get]
  intro i hi
  have h := (all_iff_get _ _).1 (fwht_abs_le_l1 m y) i hi
  unfold adjoint
  rw [get_zip]
  rcases (all_iff_get _ d).1 hd i hi with e | e <;> rw [e] <;> omega

theorem adjoint_sub {m : Nat} (d x y : Vec m) :
    adjoint d (sub x y) = sub (adjoint d x) (adjoint d y) := by
  unfold adjoint
  rw [fwht_sub]
  apply ext_get; intro i _; simp only [get_zip]; rw [Int.mul_sub]

theorem adjoint_smul {m : Nat} (c : Int) (d x : Vec m) :
    adjoint d (smul c x) = smul c (adjoint d x) := by
  unfold adjoint
  rw [fwht_smul]
  apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_left_comm]

theorem signedHad_sub {m : Nat} (d x y : Vec m) :
    signedHad m d (sub x y) = sub (signedHad m d x) (signedHad m d y) := by
  unfold signedHad
  rw [← fwht_sub]
  congr 1
  apply ext_get; intro i _; simp only [get_zip]; rw [Int.mul_sub]

/-! ## The bent diagonal used on hardware -/

/-- Parity of the inner product of the low and high 4-bit nibbles of an 8-bit index. -/
def bent4Bit (j : Nat) : Nat :=
  ((j % 2) * (j / 16 % 2) + (j / 2 % 2) * (j / 32 % 2) +
    (j / 4 % 2) * (j / 64 % 2) + (j / 8 % 2) * (j / 128 % 2)) % 2

/-- Maiorana-McFarland bent function on all 8 index bits,
`d_j = (-1)^popcount((j & 15) & ((j >> 4) & 15))`, matching the hardware runner on 256 coordinates. -/
def d_bent4 : Vec 8 := ofFn 8 (fun j => if bent4Bit j = 0 then 1 else -1)

/-- The arithmetic definition agrees with the bitwise 4-bit nibble inner product on all 256 indices. -/
theorem bent4Bit_eq_bitwise : ∀ j : Fin 256,
    bent4Bit j.1 =
      (let p := (j.1 &&& 15) &&& ((j.1 >>> 4) &&& 15)
       (p % 2 + (p / 2) % 2 + (p / 4) % 2 + (p / 8) % 2) % 2) := by decide +kernel

theorem ofFn_all {P : Int → Prop} : ∀ (m : Nat) (f : Nat → Int), (∀ j, P (f j)) → All P (ofFn m f)
  | 0, _, h => h 0
  | m + 1, _, h => ⟨ofFn_all m _ h, ofFn_all m _ (fun _ => h _)⟩

/-- `d_bent4` is a `±1` diagonal. -/
theorem d_bent4_isSign : IsSign d_bent4 := by
  refine ofFn_all 8 _ (fun j => ?_)
  show (if bent4Bit j = 0 then (1 : Int) else -1) = 1 ∨ (if bent4Bit j = 0 then (1 : Int) else -1) = -1
  by_cases c : bent4Bit j = 0
  · rw [ite_eq_left c]; exact Or.inl rfl
  · rw [ite_eq_right c]; exact Or.inr rfl

/-- Coordinate form: every entry of `d_bent4` is `1` or `-1`. -/
theorem d_bent4_sign (j : Nat) (hj : j < 256) : get d_bent4 j = 1 ∨ get d_bent4 j = -1 :=
  (all_iff_get _ _).1 d_bent4_isSign j hj

/-- Bentness of the 256-point hardware diagonal `d_bent4`: its Walsh spectrum is flat, `|·| = 16`. -/
theorem bent4_flat_spectrum :
    map (fun a => a * a) (fwht 8 d_bent4) = const 8 256 := by decide +kernel

/-- Coordinatewise RNA rounding. -/
def roundRNA_vec (t : Nat) {m : Nat} (y : Vec m) : Vec m := map (roundRNA t) y
/-- Coordinatewise RNE rounding. -/
def roundRNE_vec (t : Nat) {m : Nat} (y : Vec m) : Vec m := map (roundRNE t) y

/-! ## Arithmetic helpers -/

/-- Nearest integer to `n / q` (`q > 0`), in exact integer arithmetic. -/
def nearestInt (n q : Int) : Int := (2 * n + q) / (2 * q)

theorem nearestInt_correct {n q x : Int} (hq : 0 < q) (h : 2 * ((q * x - n).natAbs : Int) < q) :
    nearestInt n q = x := by
  unfold nearestInt
  have e := Int.emod_add_mul_ediv (2 * n + q) (2 * q)
  have h1 := Int.emod_nonneg (2 * n + q) (show 2 * q ≠ 0 by omega)
  have h2 := Int.emod_lt_of_pos (2 * n + q) (show 0 < 2 * q by omega)
  generalize (2 * n + q) / (2 * q) = d at *
  generalize (2 * n + q) % (2 * q) = r at *
  rw [Int.mul_assoc] at e
  by_cases c1 : d < x
  · have := Int.mul_le_mul_of_nonneg_left (show d + 1 ≤ x by omega) (show 0 ≤ q by omega)
    rw [Int.mul_add, Int.mul_one] at this
    omega
  · by_cases c2 : x < d
    · have := Int.mul_le_mul_of_nonneg_left (show x + 1 ≤ d by omega) (show 0 ≤ q by omega)
      rw [Int.mul_add, Int.mul_one] at this
      omega
    · omega

theorem two_pow_pos_int (m : Nat) : (0 : Int) < 2 ^ m := by
  rw [← natCast_two_pow]
  have := Nat.two_pow_pos m
  omega

/-- Core of every decoder: if the representatives `r` satisfy `2 Σ |c y_i - r(y_i)| < c N`, then
rounding `Aᵀ r(y) / (c N)` to nearest recovers `x` from `y = A x`. -/
theorem decode_core {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (r : Int → Int) {c : Int}
    (hc : 0 < c)
    (h : 2 * sum (map (fun a => ((c * a - r a).natAbs : Int)) (signedHad m d x)) < c * 2 ^ m) :
    map (fun s => nearestInt s (c * 2 ^ m)) (adjoint d (map r (signedHad m d x))) = x := by
  have hN := two_pow_pos_int m
  have hE : map (fun a => c * a - r a) (signedHad m d x) =
      sub (smul c (signedHad m d x)) (map r (signedHad m d x)) := (zip_map_map _ _ _ _).symm
  have hA := adjoint_abs_le_l1 hd (map (fun a => c * a - r a) (signedHad m d x))
  have hl : l1 (map (fun a => c * a - r a) (signedHad m d x)) =
      sum (map (fun a => ((c * a - r a).natAbs : Int)) (signedHad m d x)) := by
    unfold l1; rw [map_map]
  rw [hl, hE, adjoint_sub, adjoint_smul, signedHad_adjoint_vec hd] at hA
  apply ext_get; intro i hi
  have hi' := (all_iff_get _ _).1 hA i hi
  rw [get_zip, get_map, get_map] at hi'
  rw [get_map]
  refine nearestInt_correct (Int.mul_pos hc hN) ?_
  rw [Int.mul_assoc]
  omega

/-! ## Zero-side-bit midpoint decoder -/

/-- Midpoint candidate from the RNA cells: nearest integers to `Aᵀ(lo + hi) / (2N)`. -/
def midCandidate (t m : Nat) (d z : Vec m) : Vec m :=
  map (fun s => nearestInt s (2 * 2 ^ m)) (adjoint d (map (fun z => loRNA t z + hiRNA t z) z))

/-- Decoder using only the rounded outputs `z`.  It returns the midpoint candidate when the total
RNA cell width is below `N = 2^m` and the candidate re-encodes to `z`, and `none` otherwise. -/
def decodeRNA_zeroBits (t m : Nat) (d z : Vec m) : Option (Vec m) :=
  if sum (map (wRNA t) z) < 2 ^ m ∧ roundRNA_vec t (signedHad m d (midCandidate t m d z)) = z then
    some (midCandidate t m d z)
  else none

/-- **Decoder soundness** for every precision `t ≥ 1`, size `2^m` and sign diagonal: if the RNA
cells of the outputs have total width below `2^m`, the input is recovered exactly. -/
theorem decodeRNA_zeroBits_sound {t m : Nat} (ht : 1 ≤ t) {d : Vec m} (hd : IsSign d) (x : Vec m)
    (hW : sum (map (wRNA t) (roundRNA_vec t (signedHad m d x))) < 2 ^ m) :
    decodeRNA_zeroBits t m d (roundRNA_vec t (signedHad m d x)) = some x := by
  have hc : midCandidate t m d (roundRNA_vec t (signedHad m d x)) = x := by
    unfold midCandidate roundRNA_vec
    rw [map_map]
    refine decode_core hd x (fun a => loRNA t (roundRNA t a) + hiRNA t (roundRNA t a))
      (by omega) ?_
    unfold roundRNA_vec at hW
    rw [map_map] at hW
    have hle := sum_map_le
      (f := fun a => ((2 * a - (loRNA t (roundRNA t a) + hiRNA t (roundRNA t a))).natAbs : Int))
      (g := fun a => wRNA t (roundRNA t a)) (signedHad m d x)
      (All.of_forall (fun a => by
        have := roundRNA_mem_cell ht a
        unfold wRNA; omega) _)
    omega
  unfold decodeRNA_zeroBits
  rw [hc, ite_eq_left ⟨hW, rfl⟩]

/-! ## The integer-scaled maximin predicate -/

namespace Vec

/-- Largest coordinate magnitude. -/
def maxAbs : {m : Nat} → Vec m → Nat
  | _, .leaf a => a.natAbs
  | _, .node u v => max (maxAbs u) (maxAbs v)

theorem maxAbs_le_iff {B : Nat} : ∀ {m : Nat} (x : Vec m),
    maxAbs x ≤ B ↔ All (fun a => (a.natAbs : Int) ≤ (B : Int)) x
  | _, .leaf a => ⟨fun h => Int.ofNat_le.2 h, fun h => Int.ofNat_le.1 h⟩
  | _, .node u v => by
    unfold maxAbs All
    rw [← maxAbs_le_iff u, ← maxAbs_le_iff v]
    exact Nat.max_le

/-- Boolean check of a pointwise property. -/
def allB (p : Int → Bool) : {m : Nat} → Vec m → Bool
  | _, .leaf a => p a
  | _, .node u v => allB p u && allB p v

theorem all_of_allB {P : Int → Prop} {p : Int → Bool} (h : ∀ a, p a = true → P a) :
    ∀ {m : Nat} (x : Vec m), allB p x = true → All P x
  | _, .leaf a, hx => h a hx
  | _, .node u v, hx => by
    unfold allB at hx
    rw [Bool.and_eq_true] at hx
    exact ⟨all_of_allB h u hx.1, all_of_allB h v hx.2⟩

theorem All2.imp {P Q : Int → Int → Prop} (h : ∀ a b, P a b → Q a b) :
    ∀ {m : Nat} (x y : Vec m), All2 P x y → All2 Q x y
  | _, .leaf a, .leaf b, k => h a b k
  | _, .node u v, .node u' v', k => ⟨All2.imp h u u' k.1, All2.imp h v v' k.2⟩

theorem all2_iff_get (P : Int → Int → Prop) : ∀ {m : Nat} (x y : Vec m),
    All2 P x y ↔ ∀ i, i < 2 ^ m → P (get x i) (get y i)
  | _, .leaf a, .leaf b => ⟨fun h _ _ => h, fun h => h 0 (by rw [Nat.pow_zero]; omega)⟩
  | _, .node (m := m) u v, .node u' v' => by
    show (All2 P u u' ∧ All2 P v v') ↔ _
    rw [all2_iff_get P u u', all2_iff_get P v v']
    constructor
    · rintro ⟨h1, h2⟩ i hi
      rw [Nat.pow_succ] at hi
      unfold get
      by_cases c : i < 2 ^ m
      · rw [ite_eq_left c, ite_eq_left c]; exact h1 i c
      · rw [ite_eq_right c, ite_eq_right c]; exact h2 _ (by omega)
    · intro h
      constructor
      · intro i hi
        have := h i (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_left hi, ite_eq_left hi] at this; exact this
      · intro i hi
        have := h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_right (by omega), ite_eq_right (by omega), Nat.add_sub_cancel] at this
        exact this

end Vec

/-- `u / M` lies in `[-1,1]^(2^m)` and `min_i |(H (u/M))_i| ≥ R / M`, cleared of denominators. -/
def AttainsMinimax (m : Nat) (M R : Int) (u : Vec m) : Prop :=
  All (fun a => (a.natAbs : Int) ≤ M) u ∧ All (fun a => R ≤ (a.natAbs : Int)) (fwht m u)

/-- Coordinate form of `AttainsMinimax`. -/
theorem attainsMinimax_iff {m : Nat} {M R : Int} {u : Vec m} :
    AttainsMinimax m M R u ↔ (∀ j, j < 2 ^ m → ((get u j).natAbs : Int) ≤ M) ∧
      (∀ i, i < 2 ^ m → R ≤ ((get (fwht m u) i).natAbs : Int)) := by
  unfold AttainsMinimax
  rw [all_iff_get, all_iff_get]

/-- Boolean certificate check for `AttainsMinimax`. -/
def attainsB (m : Nat) (M R : Int) (u : Vec m) : Bool :=
  allB (fun a => decide ((a.natAbs : Int) ≤ M)) u &&
    allB (fun a => decide (R ≤ (a.natAbs : Int))) (fwht m u)

theorem attains_of_check {m : Nat} {M R : Int} {u : Vec m} (h : attainsB m M R u = true) :
    AttainsMinimax m M R u := by
  unfold attainsB at h
  rw [Bool.and_eq_true] at h
  exact ⟨all_of_allB (fun _ => of_decide_eq_true) u h.1,
    all_of_allB (fun _ => of_decide_eq_true) _ h.2⟩

/-- Hölder: `⟨g, u⟩ ≤ M ‖g‖₁` when `‖u‖_∞ ≤ M`. -/
theorem dot_le_l1 {M : Int} : ∀ {m : Nat} (g u : Vec m), All (fun a => (a.natAbs : Int) ≤ M) u →
    dot g u ≤ M * l1 g
  | _, .leaf a, .leaf b, h => by
    show a * b ≤ M * (a.natAbs : Int)
    have h' : (b.natAbs : Int) ≤ M := h
    have h1 : a * b ≤ ((a * b).natAbs : Int) := by omega
    rw [Int.natAbs_mul, Int.natCast_mul, Int.mul_comm (a.natAbs : Int)] at h1
    exact Int.le_trans h1 (Int.mul_le_mul_of_nonneg_right h' (by omega))
  | _, .node g g', .node u u', h => by
    have h1 := dot_le_l1 g u h.1
    have h2 := dot_le_l1 g' u' h.2
    show dot g u + dot g' u' ≤ M * (l1 g + l1 g')
    rw [Int.mul_add]; omega

theorem weighted_sum_le {R : Int} : ∀ {m : Nat} (s p h : Vec m), All (fun a => 0 ≤ a) p →
    All2 (fun a b => R ≤ a * b) s h → sum p * R ≤ dot (mul s p) h
  | _, .leaf a, .leaf b, .leaf c, hp, hs => by
    show b * R ≤ a * b * c
    have := Int.mul_le_mul_of_nonneg_left (show R ≤ a * c from hs) (show 0 ≤ b from hp)
    rw [Int.mul_comm a b, Int.mul_assoc]; exact this
  | _, .node s s', .node p p', .node h h', hp, hs => by
    have h1 := weighted_sum_le s p h hp.1 hs.1
    have h2 := weighted_sum_le s' p' h' hp.2 hs.2
    show (sum p + sum p') * R ≤ dot (mul s p) h + dot (mul s' p') h'
    rw [Int.add_mul]; omega

/-- **LP duality upper bound**: for a sign vector `s` and nonnegative weights `p` of total mass
`D`, every `u` with `|u_j| ≤ M` and `s_i (H u)_i ≥ R` satisfies `D R ≤ M ‖H (s p)‖₁`. -/
theorem dual_upper_bound {m : Nat} {M R D : Int} {s p u : Vec m} (_hs : IsSign s)
    (hp : ∀ i, i < 2 ^ m → 0 ≤ get p i) (hD : sum p = D) (_hD0 : 0 < D)
    (hu : ∀ j, j < 2 ^ m → ((get u j).natAbs : Int) ≤ M)
    (hR : ∀ i, i < 2 ^ m → R ≤ get s i * get (fwht m u) i) :
    D * R ≤ M * l1 (fwht m (mul s p)) := by
  have h1 := weighted_sum_le s p (fwht m u) ((all_iff_get _ _).2 hp) ((all2_iff_get _ _ _).2 hR)
  rw [← fwht_symm, hD] at h1
  exact Int.le_trans h1 (dot_le_l1 _ _ ((all_iff_get _ _).2 hu))

/-- Coordinatewise signs, with `0 ↦ 1`. -/
def signOf {m : Nat} (y : Vec m) : Vec m := map (fun a => if 0 ≤ a then 1 else -1) y

theorem signOf_isSign : ∀ {m : Nat} (y : Vec m), IsSign (signOf y)
  | _, .leaf a => by
    show (if 0 ≤ a then (1 : Int) else -1) = 1 ∨ (if 0 ≤ a then (1 : Int) else -1) = -1
    by_cases c : 0 ≤ a
    · rw [ite_eq_left c]; exact Or.inl rfl
    · rw [ite_eq_right c]; exact Or.inr rfl
  | _, .node u v => ⟨signOf_isSign u, signOf_isSign v⟩

theorem sign_mul_eq_natAbs (a : Int) :
    (if 0 ≤ a then (1 : Int) else -1) * a = (a.natAbs : Int) := by
  by_cases c : 0 ≤ a
  · rw [ite_eq_left c]; omega
  · rw [ite_eq_right c]; omega

/-- Dual bound applied to the sign pattern of `H u` itself. -/
theorem dual_upper_bound_self {m : Nat} {M R D : Int} {p u : Vec m}
    (h : AttainsMinimax m M R u) (hp : ∀ i, i < 2 ^ m → 0 ≤ get p i) (hD : sum p = D)
    (hD0 : 0 < D) : D * R ≤ M * l1 (fwht m (mul (signOf (fwht m u)) p)) := by
  obtain ⟨h1, h2⟩ := attainsMinimax_iff.1 h
  refine dual_upper_bound (signOf_isSign _) hp hD hD0 h1 (fun i hi => ?_)
  unfold signOf
  rw [get_map, sign_mul_eq_natAbs]
  exact h2 i hi

/-! ## Tensor products and the bent lift -/

/-- Kronecker product, with the second factor on the high index bits:
`(u ⊗ w)_{i + 2^m j} = u_i w_j`. -/
def tensor {m : Nat} (u : Vec m) : {r : Nat} → Vec r → Vec (m + r)
  | _, .leaf b => map (fun a => a * b) u
  | _, .node w w' => .node (tensor u w) (tensor u w')

/-- The two-variable bent sign vector `(1, 1, 1, -1)`. -/
def bent2 : Vec 2 := .node (.node (.leaf 1) (.leaf 1)) (.node (.leaf 1) (.leaf (-1)))

theorem bent2_isSign : IsSign bent2 := ⟨⟨Or.inl rfl, Or.inl rfl⟩, ⟨Or.inl rfl, Or.inr rfl⟩⟩

/-- Coordinates of the tensor product. -/
theorem get_tensor {m : Nat} (u : Vec m) : ∀ {r : Nat} (w : Vec r) (i j : Nat), i < 2 ^ m →
    j < 2 ^ r → get (tensor u w) (i + 2 ^ m * j) = get u i * get w j
  | _, .leaf b, i, j, _, hj => by
    have hj0 : j = 0 := by rw [Nat.pow_zero] at hj; omega
    subst hj0
    show get (map (fun a => a * b) u) (i + 2 ^ m * 0) = get u i * b
    rw [get_map, Nat.mul_zero, Nat.add_zero]
  | _, .node (m := r) w w', i, j, hi, hj => by
    show (if i + 2 ^ m * j < 2 ^ (m + r) then get (tensor u w) (i + 2 ^ m * j)
      else get (tensor u w') (i + 2 ^ m * j - 2 ^ (m + r))) =
      get u i * (if j < 2 ^ r then get w j else get w' (j - 2 ^ r))
    rw [Nat.pow_add]
    rw [Nat.pow_succ] at hj
    by_cases c : j < 2 ^ r
    · have h1 := Nat.mul_le_mul_left (2 ^ m) (show j + 1 ≤ 2 ^ r from c)
      rw [Nat.mul_add, Nat.mul_one] at h1
      rw [ite_eq_left c, ite_eq_left (by omega)]
      exact get_tensor u w i j hi c
    · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le (Nat.le_of_not_lt c)
      rw [ite_eq_right c, Nat.mul_add, ite_eq_right (by omega),
        show i + (2 ^ m * 2 ^ r + 2 ^ m * k) - 2 ^ m * 2 ^ r = i + 2 ^ m * k by omega,
        Nat.add_sub_cancel_left]
      exact get_tensor u w' i k hi (by omega)

theorem tensor_add_right {m : Nat} (u : Vec m) : ∀ {r : Nat} (w w' : Vec r),
    tensor u (add w w') = add (tensor u w) (tensor u w')
  | _, .leaf b, .leaf b' => by
    show map (fun a => a * (b + b')) u = add (map (fun a => a * b) u) (map (fun a => a * b') u)
    apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_add]
  | _, .node w v, .node w' v' => by
    show Vec.node (tensor u (add w w')) (tensor u (add v v')) =
      Vec.node (add (tensor u w) (tensor u w')) (add (tensor u v) (tensor u v'))
    rw [tensor_add_right u w w', tensor_add_right u v v']

theorem tensor_sub_right {m : Nat} (u : Vec m) : ∀ {r : Nat} (w w' : Vec r),
    tensor u (sub w w') = sub (tensor u w) (tensor u w')
  | _, .leaf b, .leaf b' => by
    show map (fun a => a * (b - b')) u = sub (map (fun a => a * b) u) (map (fun a => a * b') u)
    apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_sub]
  | _, .node w v, .node w' v' => by
    show Vec.node (tensor u (sub w w')) (tensor u (sub v v')) =
      Vec.node (sub (tensor u w) (tensor u w')) (sub (tensor u v) (tensor u v'))
    rw [tensor_sub_right u w w', tensor_sub_right u v v']

/-- **Multiplicativity**: `H (u ⊗ w) = H u ⊗ H w`. -/
theorem fwht_tensor {m : Nat} (u : Vec m) : ∀ {r : Nat} (w : Vec r),
    fwht (m + r) (tensor u w) = tensor (fwht m u) (fwht r w)
  | _, .leaf b => by
    show fwht m (map (fun a => a * b) u) = map (fun a => a * b) (fwht m u)
    have e : ∀ x : Vec m, map (fun a => a * b) x = smul b x := fun x =>
      map_congr x (All.of_forall (fun a => Int.mul_comm a b) x)
    rw [e, e, fwht_smul]
  | _, .node (m := r) w w' => by
    show Vec.node (fwht (m + r) (add (tensor u w) (tensor u w')))
      (fwht (m + r) (sub (tensor u w) (tensor u w'))) =
      Vec.node (tensor (fwht m u) (fwht r (add w w'))) (tensor (fwht m u) (fwht r (sub w w')))
    rw [← tensor_add_right, ← tensor_sub_right, fwht_tensor u (add w w'), fwht_tensor u (sub w w')]

/-- Pointwise bounds pass to tensor products with a fixed second factor. -/
theorem all_tensor {P S Q : Int → Prop} (h : ∀ a b, P a → S b → Q (a * b)) {m : Nat} (u : Vec m)
    (hu : All P u) : ∀ {r : Nat} (w : Vec r), All S w → All Q (tensor u w)
  | _, .leaf b, hb => by
    show All Q (map (fun a => a * b) u)
    rw [all_iff_get]; intro i hi; rw [get_map]
    exact h _ _ ((all_iff_get _ _).1 hu i hi) hb
  | _, .node w w', hw => ⟨all_tensor h u hu w hw.1, all_tensor h u hu w' hw.2⟩

theorem tensor_isSign {m r : Nat} {u : Vec m} {w : Vec r} (hu : IsSign u) (hw : IsSign w) :
    IsSign (tensor u w) := by
  refine all_tensor (fun a b ha hb => ?_) u hu w hw
  rcases ha with rfl | rfl <;> rcases hb with rfl | rfl
  · exact Or.inl rfl
  · exact Or.inr rfl
  · exact Or.inr rfl
  · exact Or.inl rfl

/-- One tensor step with `bent2` keeps the box and doubles the margin. -/
theorem bent_tensor_step {m : Nat} {M R : Int} {u : Vec m} (h : AttainsMinimax m M R u) :
    AttainsMinimax (m + 2) M (2 * R) (tensor u bent2) := by
  refine ⟨all_tensor (S := fun b => b = 1 ∨ b = -1) (fun a b ha hb => ?_) u h.1 bent2
    bent2_isSign, ?_⟩
  · rcases hb with rfl | rfl <;> omega
  · rw [fwht_tensor u bent2]
    refine all_tensor (S := fun b => b = 2 ∨ b = -2) (fun a b ha hb => ?_) _ h.2 _
      ⟨⟨Or.inl rfl, Or.inl rfl⟩, ⟨Or.inl rfl, Or.inr rfl⟩⟩
    rcases hb with rfl | rfl <;> omega

/-- `u ⊗ bent2 ⊗ ... ⊗ bent2` with `k` bent factors. -/
def bentLift {m : Nat} (u : Vec m) : (k : Nat) → Vec (m + 2 * k)
  | 0 => u
  | k + 1 => tensor (bentLift u k) bent2

theorem bentLift_attains {m : Nat} {M R : Int} {u : Vec m} (h : AttainsMinimax m M R u) :
    ∀ k : Nat, AttainsMinimax (m + 2 * k) M (2 ^ k * R) (bentLift u k)
  | 0 => by rw [Int.pow_zero, Int.one_mul]; exact h
  | k + 1 => by
    rw [Int.pow_succ, Int.mul_comm (2 ^ k) 2, Int.mul_assoc]
    exact bent_tensor_step (bentLift_attains h k)

/-- **Bent-tensor lemma**: a margin `R / M` in dimension `m` gives `2^k R / M` in `m + 2k`. -/
theorem bent_tensor_minimax {m : Nat} {M R : Int} {u : Vec m} (h : AttainsMinimax m M R u)
    (k : Nat) : ∃ v : Vec (m + 2 * k), AttainsMinimax (m + 2 * k) M (2 ^ k * R) v :=
  ⟨bentLift u k, bentLift_attains h k⟩

end S1BMinimax
