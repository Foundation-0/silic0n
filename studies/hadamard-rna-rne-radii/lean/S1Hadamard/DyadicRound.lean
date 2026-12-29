/-
# Exact integer dyadic rounding and universal binade inequalities

Everything here is integer arithmetic: no Mathlib, no floating point, no reals.

* `roundRNA t a` : round `a` to `t` significant bits, ties away from zero.
* `roundRNE t a` : round `a` to `t` significant bits, ties to even significand.
* `loRNA/hiRNA`, `loRNE/hiRNE` : smallest / largest integer that rounds to `z`.
* `wRNA` : cell width `hi - lo`; `loPar/hiPar/wPar` : the same after restriction to a parity class.
-/

namespace S1Hadamard

/-- Normalise integer polynomials to sorted monomials, then finish with `omega`. -/
macro "nl_omega" : tactic => `(tactic| (
  (try simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub, Int.mul_one, Int.one_mul,
    Int.neg_mul, Int.mul_neg, Int.mul_assoc, Int.mul_comm, Int.mul_left_comm] at *)
  (try simp only [← Int.mul_assoc] at *)
  omega))

/-! ## Definitions -/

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

/-- Lower endpoint of the RNE cell of a magnitude `z`; ties belong to even significands. -/
def loRNEN (t z : Nat) : Nat :=
  z - (if z = 2 ^ (t - 1) * stepN t z then stepN t z / 4
       else if z / stepN t z % 2 = 0 then stepN t z / 2 else stepN t z / 2 - 1)

/-- Upper endpoint of the RNE cell of a magnitude `z`. -/
def hiRNEN (t z : Nat) : Nat :=
  z + (if z / stepN t z % 2 = 0 then stepN t z / 2 else stepN t z / 2 - 1)

def loRNA (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (loRNAN t z.natAbs : Int) else -(hiRNAN t z.natAbs : Int)
def hiRNA (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (hiRNAN t z.natAbs : Int) else -(loRNAN t z.natAbs : Int)
def loRNE (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (loRNEN t z.natAbs : Int) else -(hiRNEN t z.natAbs : Int)
def hiRNE (t : Nat) (z : Int) : Int :=
  if 0 ≤ z then (hiRNEN t z.natAbs : Int) else -(loRNEN t z.natAbs : Int)

/-- RNA cell width. -/
def wRNA (t : Nat) (z : Int) : Int := hiRNA t z - loRNA t z

/-- Smallest integer `≥ lo` of parity `p` (`p = 0` or `p = 1`). -/
def loPar (p lo : Int) : Int := if lo % 2 = p then lo else lo + 1
/-- Largest integer `≤ hi` of parity `p`. -/
def hiPar (p hi : Int) : Int := if hi % 2 = p then hi else hi - 1

/-- Width of the RNA cell restricted to parity `p`.  (It is `-2` exactly when a singleton cell
contains no integer of parity `p`; such cells never occur for data of parity `p`.) -/
def wRNAPar (t : Nat) (p z : Int) : Int := hiPar p (hiRNA t z) - loPar p (loRNA t z)
/-- Odd-parity RNA sub-cell width. -/
def wRNAOdd (t : Nat) (z : Int) : Int := wRNAPar t 1 z
/-- Even-parity RNA sub-cell width. -/
def wRNAEven (t : Nat) (z : Int) : Int := wRNAPar t 0 z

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

/-- `z` is a representable magnitude: an integer below `2^t`, or `q * 2^(k+1)` with a full
`t`-bit significand `q`. -/
def Rep (t z : Nat) : Prop :=
  z < 2 ^ t ∨ ∃ k q, z = 2 * (q * 2 ^ k) ∧ 2 ^ (t - 1) ≤ q ∧ q < 2 ^ t

theorem pow_half (k : Nat) : 2 ^ k = 1 ∨ ∃ g, 1 ≤ g ∧ (g = 1 ∨ g % 2 = 0) ∧ 2 ^ k = 2 * g := by
  match k with
  | 0 => exact Or.inl rfl
  | 1 => exact Or.inr ⟨1, by omega, Or.inl rfl, rfl⟩
  | k + 2 =>
    refine Or.inr ⟨2 ^ (k + 1), Nat.two_pow_pos _, Or.inr ?_, ?_⟩
    · rw [Nat.pow_succ]; omega
    · rw [Nat.pow_succ 2 (k + 1)]; omega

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

/-- Explicit RNE cell of `q * 2^(k+1)`. -/
theorem cellRNE_explicit {t k q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) ≤ q) (h2 : q < 2 ^ t) :
    loRNEN t (2 * (q * 2 ^ k)) =
      2 * (q * 2 ^ k) - (if q = 2 ^ (t - 1) then 2 ^ k / 2
        else if q % 2 = 0 then 2 ^ k else 2 ^ k - 1) ∧
    hiRNEN t (2 * (q * 2 ^ k)) =
      2 * (q * 2 ^ k) + (if q % 2 = 0 then 2 ^ k else 2 ^ k - 1) := by
  have hh : 0 < 2 ^ k := Nat.two_pow_pos k
  have hd : 2 * (q * 2 ^ k) / (2 * 2 ^ k) = q := by
    rw [Nat.mul_left_comm]; exact Nat.mul_div_cancel _ (by omega)
  have h3 : 2 * 2 ^ k / 2 = 2 ^ k := by omega
  have h4 : 2 * 2 ^ k / 4 = 2 ^ k / 2 := by omega
  unfold loRNEN hiRNEN
  rw [step_of_rep ht h1 h2, hd, h3, h4]
  refine ⟨?_, rfl⟩
  by_cases hq : q = 2 ^ (t - 1)
  · rw [ite_eq_left ((boundary_iff hh).2 hq), ite_eq_left hq]
  · rw [ite_eq_right (fun e => hq ((boundary_iff hh).1 e)), ite_eq_right hq]

/-! ## Evaluation of the rounding functions -/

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

theorem rep_of_quot {t k q : Nat} (ht : 1 ≤ t) (h1 : 2 ^ (t - 1) ≤ q) (h2 : q ≤ 2 ^ t) :
    Rep t (2 * (q * 2 ^ k)) := by
  by_cases c : q = 2 ^ t
  · refine Or.inr ⟨k + 1, 2 ^ (t - 1), ?_, Nat.le_refl _, pred_lt_pow ht⟩
    rw [c, two_pow_eq_boundary ht]
  · exact Or.inr ⟨k, q, rfl, h1, by omega⟩

theorem rnaN_rep {t : Nat} (ht : 1 ≤ t) (n : Nat) : Rep t (rnaN t n) := by
  rcases binade_cases ht n with h | ⟨k, h1, h2⟩
  · rw [rnaN_small h]; exact Or.inl h
  · obtain ⟨q, b1, b2, b3, -, -⟩ := rnaN_form ht h1 h2
    rw [b3]; exact rep_of_quot ht b1 b2

theorem rneN_rep {t : Nat} (ht : 1 ≤ t) (n : Nat) : Rep t (rneN t n) := by
  rcases binade_cases ht n with h | ⟨k, h1, h2⟩
  · rw [rneN_small h]; exact Or.inl h
  · obtain ⟨q, b1, b2, b3, -, -⟩ := rneN_form ht h1 h2
    rw [b3]; exact rep_of_quot ht b1 b2

theorem cell_small {t z : Nat} (h : z < 2 ^ t) :
    loRNAN t z = z ∧ hiRNAN t z = z ∧ loRNEN t z = z ∧ hiRNEN t z = z := by
  unfold loRNAN hiRNAN loRNEN hiRNEN
  rw [stepN_one h]
  have a : (if z = 2 ^ (t - 1) * 1 then 1 / 4 else 1 / 2) = 0 := by split <;> rfl
  have b : (if z / 1 % 2 = 0 then 1 / 2 else 1 / 2 - 1) = 0 := by split <;> rfl
  have c : (if z = 2 ^ (t - 1) * 1 then 1 / 4
       else if z / 1 % 2 = 0 then 1 / 2 else 1 / 2 - 1) = 0 := by
    rw [b]; split <;> rfl
  rw [a, c, b]
  exact ⟨rfl, rfl, rfl, rfl⟩

/-- Every magnitude lies in the RNA cell of its rounded value. -/
theorem rnaN_mem {t : Nat} (ht : 1 ≤ t) (n : Nat) :
    loRNAN t (rnaN t n) ≤ n ∧ n ≤ hiRNAN t (rnaN t n) := by
  rcases binade_cases ht n with h | ⟨k, h1, h2⟩
  · rw [rnaN_small h, (cell_small h).1, (cell_small h).2.1]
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

/-- Every magnitude lies in the RNE cell of its rounded value. -/
theorem rneN_mem {t : Nat} (ht : 2 ≤ t) (n : Nat) :
    loRNEN t (rneN t n) ≤ n ∧ n ≤ hiRNEN t (rneN t n) := by
  have ht1 : 1 ≤ t := by omega
  rcases binade_cases ht1 n with h | ⟨k, h1, h2⟩
  · rw [rneN_small h, (cell_small h).2.2.1, (cell_small h).2.2.2]
    exact ⟨Nat.le_refl _, Nat.le_refl _⟩
  · obtain ⟨q, b1, b2, b3, b4, b5⟩ := rneN_form ht1 h1 h2
    have hh : 0 < 2 ^ k := Nat.two_pow_pos k
    rw [b3]
    by_cases c : q = 2 ^ t
    · rw [c] at b4 b5 ⊢
      obtain ⟨e1, e2⟩ := cellRNE_explicit (k := k + 1) ht1 (Nat.le_refl _) (pred_lt_pow ht1)
      rw [← two_pow_eq_boundary ht1] at e1 e2
      rw [ite_eq_left rfl, Nat.pow_succ] at e1
      rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm] at h2
      rw [e1, e2]
      exact ⟨by omega, by omega⟩
    · obtain ⟨e1, e2⟩ := cellRNE_explicit (k := k) ht1 b1 (show q < 2 ^ t by omega)
      rw [e1, e2]
      refine ⟨?_, ?_⟩
      · by_cases c2 : q = 2 ^ (t - 1)
        · rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm, ← c2] at h1
          omega
        · rw [ite_eq_right c2]
          by_cases c3 : q % 2 = 0
          · rw [ite_eq_left c3]; omega
          · rw [ite_eq_right c3]; omega
      · by_cases c3 : q % 2 = 0
        · rw [ite_eq_left c3]; omega
        · rw [ite_eq_right c3]; omega

/-- Converse: everything inside the cell of a representable `z` rounds to `z` (RNA). -/
theorem rnaN_of_mem {t z n : Nat} (ht : 1 ≤ t) (hz : Rep t z) (h1 : loRNAN t z ≤ n)
    (h2 : n ≤ hiRNAN t z) : rnaN t n = z := by
  rcases hz with h | ⟨k, q, rfl, b1, b2⟩
  · rw [(cell_small h).1] at h1
    rw [(cell_small h).2.1] at h2
    have : n = z := by omega
    rw [this]; exact rnaN_small h
  · have hh : 0 < 2 ^ k := Nat.two_pow_pos k
    obtain ⟨e1, e2⟩ := cellRNA_explicit (k := k) ht b1 b2
    rw [e1] at h1
    rw [e2] at h2
    have u1 := Nat.mul_le_mul_right (2 ^ k) (show q + 1 ≤ 2 ^ t from b2)
    rw [Nat.add_mul, Nat.one_mul] at u1
    have e : ∀ x : Nat, x * 2 ^ (k + 1) = 2 * (x * 2 ^ k) := fun x => by
      rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm]
    by_cases c : 2 * (2 ^ (t - 1) * 2 ^ k) ≤ n
    · refine rnaN_binade ht (by rw [e]; exact c) (by rw [e]; omega) ?_ (by omega)
      by_cases c2 : q = 2 ^ (t - 1)
      · rw [c2]; omega
      · rw [ite_eq_right c2] at h1; omega
    · have c2 : q = 2 ^ (t - 1) := by
        by_cases c3 : q = 2 ^ (t - 1)
        · exact c3
        · exfalso
          have u2 := Nat.mul_le_mul_right (2 ^ k) (show 2 ^ (t - 1) + 1 ≤ q by omega)
          rw [Nat.add_mul, Nat.one_mul] at u2
          rw [ite_eq_right c3] at h1
          omega
      subst c2
      rw [ite_eq_left rfl] at h1
      match k with
      | 0 => simp only [Nat.pow_zero] at h1 c; omega
      | j + 1 =>
        have hj : 0 < 2 ^ j := Nat.two_pow_pos j
        rw [← two_pow_eq_boundary ht] at h1 h2 c ⊢
        have q1 : 2 ^ (j + 1) / 2 = 2 ^ j := by rw [Nat.pow_succ]; omega
        rw [q1] at h1
        have m1 := Nat.mul_le_mul_right (2 ^ j) (Nat.two_pow_pos (t - 1))
        rw [show Nat.succ 0 = 1 from rfl, Nat.one_mul] at m1
        have m2 : 2 ^ t * 2 ^ j = 2 * (2 ^ (t - 1) * 2 ^ j) := by
          rw [two_pow_pred ht, Nat.mul_assoc]
        have e' : ∀ x : Nat, x * 2 ^ (j + 1) = 2 * (x * 2 ^ j) := fun x => by
          rw [Nat.pow_succ, Nat.mul_comm (2 ^ j) 2, Nat.mul_left_comm]
        exact rnaN_binade ht (by rw [e']; omega) (by rw [e']; omega) (by omega) (by omega)

/-- Converse: everything inside the cell of a representable `z` rounds to `z` (RNE). -/
theorem rneN_of_mem {t z n : Nat} (ht : 2 ≤ t) (hz : Rep t z) (h1 : loRNEN t z ≤ n)
    (h2 : n ≤ hiRNEN t z) : rneN t n = z := by
  have ht1 : 1 ≤ t := by omega
  have hP : 2 ^ (t - 1) % 2 = 0 := by
    rw [two_pow_pred (show 1 ≤ t - 1 by omega)]; omega
  have hQ : 2 ^ t % 2 = 0 := by rw [two_pow_pred ht1]; omega
  rcases hz with h | ⟨k, q, rfl, b1, b2⟩
  · rw [(cell_small h).2.2.1] at h1
    rw [(cell_small h).2.2.2] at h2
    have : n = z := by omega
    rw [this]; exact rneN_small h
  · have hh : 0 < 2 ^ k := Nat.two_pow_pos k
    obtain ⟨e1, e2⟩ := cellRNE_explicit (k := k) ht1 b1 b2
    rw [e1] at h1
    rw [e2] at h2
    have u1 := Nat.mul_le_mul_right (2 ^ k) (show q + 1 ≤ 2 ^ t from b2)
    rw [Nat.add_mul, Nat.one_mul] at u1
    have e : ∀ x : Nat, x * 2 ^ (k + 1) = 2 * (x * 2 ^ k) := fun x => by
      rw [Nat.pow_succ, Nat.mul_comm (2 ^ k) 2, Nat.mul_left_comm]
    have h2' : n < 2 * (q * 2 ^ k) + 2 ^ k ∨ (n = 2 * (q * 2 ^ k) + 2 ^ k ∧ q % 2 = 0) := by
      by_cases c3 : q % 2 = 0
      · rw [ite_eq_left c3] at h2
        by_cases c4 : n = 2 * (q * 2 ^ k) + 2 ^ k
        · exact Or.inr ⟨c4, c3⟩
        · exact Or.inl (by omega)
      · rw [ite_eq_right c3] at h2
        exact Or.inl (by omega)
    by_cases c : 2 * (2 ^ (t - 1) * 2 ^ k) ≤ n
    · refine rneN_binade ht1 (by rw [e]; exact c) (by rw [e]; omega) ?_ h2'
      by_cases c2 : q = 2 ^ (t - 1)
      · rw [c2]; exact Or.inl (by omega)
      · rw [ite_eq_right c2] at h1
        by_cases c3 : q % 2 = 0
        · rw [ite_eq_left c3] at h1
          by_cases c4 : 2 * (q * 2 ^ k) = n + 2 ^ k
          · exact Or.inr ⟨c4, c3⟩
          · exact Or.inl (by omega)
        · rw [ite_eq_right c3] at h1
          exact Or.inl (by omega)
    · have c2 : q = 2 ^ (t - 1) := by
        by_cases c3 : q = 2 ^ (t - 1)
        · exact c3
        · exfalso
          have u2 := Nat.mul_le_mul_right (2 ^ k) (show 2 ^ (t - 1) + 1 ≤ q by omega)
          rw [Nat.add_mul, Nat.one_mul] at u2
          rw [ite_eq_right c3] at h1
          by_cases c5 : q % 2 = 0
          · rw [ite_eq_left c5] at h1; omega
          · rw [ite_eq_right c5] at h1; omega
      subst c2
      rw [ite_eq_left rfl] at h1
      match k with
      | 0 => simp only [Nat.pow_zero] at h1 c; omega
      | j + 1 =>
        have hj : 0 < 2 ^ j := Nat.two_pow_pos j
        rw [← two_pow_eq_boundary ht1] at h1 c ⊢
        have q1 : 2 ^ (j + 1) / 2 = 2 ^ j := by rw [Nat.pow_succ]; omega
        rw [q1] at h1
        have m1 := Nat.mul_le_mul_right (2 ^ j) (Nat.two_pow_pos (t - 1))
        rw [show Nat.succ 0 = 1 from rfl, Nat.one_mul] at m1
        have m2 : 2 ^ t * 2 ^ j = 2 * (2 ^ (t - 1) * 2 ^ j) := by
          rw [two_pow_pred ht1, Nat.mul_assoc]
        have e' : ∀ x : Nat, x * 2 ^ (j + 1) = 2 * (x * 2 ^ j) := fun x => by
          rw [Nat.pow_succ, Nat.mul_comm (2 ^ j) 2, Nat.mul_left_comm]
        refine rneN_binade ht1 (by rw [e']; omega) (by rw [e']; omega) ?_ (Or.inl (by omega))
        by_cases c4 : 2 * (2 ^ t * 2 ^ j) = n + 2 ^ j
        · exact Or.inr ⟨c4, hQ⟩
        · exact Or.inl (by omega)

theorem rnaN_idem {t : Nat} (ht : 1 ≤ t) (n : Nat) : rnaN t (rnaN t n) = rnaN t n := by
  refine rnaN_of_mem ht (rnaN_rep ht n) ?_ ?_
  · unfold loRNAN; omega
  · unfold hiRNAN; omega

theorem rneN_idem {t : Nat} (ht : 2 ≤ t) (n : Nat) : rneN t (rneN t n) = rneN t n := by
  refine rneN_of_mem ht (rneN_rep (by omega) n) ?_ ?_
  · unfold loRNEN; omega
  · unfold hiRNEN; omega

/-! ## Gauge (power-of-two scale) invariance -/

theorem bitLength_mul_pow {n : Nat} (hn : n ≠ 0) (k : Nat) :
    bitLength (n * 2 ^ k) = bitLength n + k := by
  have hk : 0 < 2 ^ k := Nat.two_pow_pos k
  have h1 := Nat.mul_le_mul_right (2 ^ k) (Nat.log2_self_le hn)
  have h2 := Nat.mul_lt_mul_of_pos_right (Nat.lt_log2_self (n := n)) hk
  rw [← Nat.pow_add] at h1 h2
  have e : bitLength n = n.log2 + 1 := by unfold bitLength; rw [ite_eq_right hn]
  rw [bitLength_eq h1 (by rw [show n.log2 + k + 1 = n.log2 + 1 + k by omega]; exact h2), e]
  omega

theorem rnaN_exact {t n c : Nat} (h : n = c * stepN t n) : rnaN t n = n := by
  have hs : 0 < stepN t n := Nat.two_pow_pos _
  unfold rnaN
  have : (n + stepN t n / 2) / stepN t n = c := by
    apply Nat.div_eq_of_lt_le
    · omega
    · show _ < (c + 1) * _
      rw [Nat.add_mul, Nat.one_mul]; omega
  rw [this]; exact h.symm

theorem rneN_exact {t n c : Nat} (h : n = c * stepN t n) : rneN t n = n := by
  have hs : 0 < stepN t n := Nat.two_pow_pos _
  have h1 : n % stepN t n = 0 := by
    generalize stepN t n = s at *
    rw [h, Nat.mul_mod_left]
  have h2 : n / stepN t n * stepN t n = n := by
    have := Nat.div_add_mod n (stepN t n)
    rw [Nat.mul_comm, h1] at this; exact this
  unfold rneN
  rw [h1, ite_eq_left (by omega)]; exact h2

theorem scale_split {t n : Nat} (hn : n ≠ 0) (k : Nat) :
    (rnaN t n = n ∧ rneN t n = n ∧ ∃ c, n * 2 ^ k = c * stepN t (n * 2 ^ k)) ∨
    (∃ i, stepN t n = 2 * 2 ^ i ∧ stepN t (n * 2 ^ k) = 2 * 2 ^ i * 2 ^ k) := by
  by_cases h : bitLength n ≤ t
  · have hs : stepN t n = 1 := by unfold stepN; rw [Nat.sub_eq_zero_of_le h]
    have h1 : n = n * stepN t n := by rw [hs, Nat.mul_one]
    refine Or.inl ⟨rnaN_exact h1, rneN_exact h1, n * 2 ^ (k - (bitLength n + k - t)), ?_⟩
    unfold stepN
    rw [bitLength_mul_pow hn, Nat.mul_assoc, ← Nat.pow_add,
      show k - (bitLength n + k - t) + (bitLength n + k - t) = k by omega]
  · refine Or.inr ⟨bitLength n - t - 1, ?_, ?_⟩
    · unfold stepN
      rw [← Nat.pow_succ', show (bitLength n - t - 1).succ = bitLength n - t by omega]
    · unfold stepN
      rw [bitLength_mul_pow hn, ← Nat.pow_succ', ← Nat.pow_add,
        show (bitLength n - t - 1).succ + k = bitLength n + k - t by omega]

theorem rnaN_scale (t n k : Nat) : rnaN t (n * 2 ^ k) = rnaN t n * 2 ^ k := by
  have hk : 0 < 2 ^ k := Nat.two_pow_pos k
  by_cases hn : n = 0
  · subst hn; rw [Nat.zero_mul, rnaN_small (Nat.two_pow_pos t), Nat.zero_mul]
  · rcases scale_split (t := t) hn k with ⟨h1, -, c, h2⟩ | ⟨i, h1, h2⟩
    · rw [h1, rnaN_exact h2]
    · unfold rnaN
      rw [h1, h2]
      have e1 : 2 * 2 ^ i * 2 ^ k / 2 = 2 * 2 ^ i / 2 * 2 ^ k := by
        rw [show 2 * 2 ^ i / 2 = 2 ^ i by omega, Nat.mul_assoc]; omega
      rw [e1, ← Nat.add_mul, Nat.mul_div_mul_right _ _ hk, ← Nat.mul_assoc]

theorem rneN_scale (t n k : Nat) : rneN t (n * 2 ^ k) = rneN t n * 2 ^ k := by
  have hk : 0 < 2 ^ k := Nat.two_pow_pos k
  by_cases hn : n = 0
  · subst hn; rw [Nat.zero_mul, rneN_small (Nat.two_pow_pos t), Nat.zero_mul]
  · rcases scale_split (t := t) hn k with ⟨-, h1, c, h2⟩ | ⟨i, h1, h2⟩
    · rw [h1, rneN_exact h2]
    · unfold rneN
      rw [h1, h2, Nat.mul_div_mul_right _ _ hk, Nat.mul_mod_mul_right]
      generalize 2 * 2 ^ i = s
      have m : ∀ a b : Nat, (a * 2 ^ k < b * 2 ^ k) = (a < b) := fun a b =>
        propext ⟨fun h => Nat.lt_of_not_le fun h' =>
          Nat.lt_irrefl _ (Nat.lt_of_lt_of_le h (Nat.mul_le_mul_right _ h')), fun h => Nat.mul_lt_mul_of_pos_right h hk⟩
      have c1 : (2 * (n % s * 2 ^ k) < s * 2 ^ k) = (2 * (n % s) < s) := by
        rw [← Nat.mul_assoc]; exact m _ _
      have c2 : (s * 2 ^ k < 2 * (n % s * 2 ^ k)) = (s < 2 * (n % s)) := by
        rw [← Nat.mul_assoc]; exact m _ _
      simp only [c1, c2]
      rw [← Nat.mul_assoc]

/-! ## Lifting to `Int` -/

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

/-- Gauge invariance of RNA: scaling by `2^k` commutes with rounding. -/
theorem roundRNA_scale_pow2 (t k : Nat) (a : Int) :
    roundRNA t (a * 2 ^ k) = roundRNA t a * 2 ^ k := by
  rw [← natCast_two_pow]
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [← Int.natCast_mul, roundRNA_nat, roundRNA_nat, rnaN_scale, Int.natCast_mul]
  · rw [Int.neg_mul, ← Int.natCast_mul, roundRNA_neg_nat, roundRNA_neg_nat, rnaN_scale,
      Int.natCast_mul, Int.neg_mul]

/-- Gauge invariance of RNE. -/
theorem roundRNE_scale_pow2 (t k : Nat) (a : Int) :
    roundRNE t (a * 2 ^ k) = roundRNE t a * 2 ^ k := by
  rw [← natCast_two_pow]
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [← Int.natCast_mul, roundRNE_nat, roundRNE_nat, rneN_scale, Int.natCast_mul]
  · rw [Int.neg_mul, ← Int.natCast_mul, roundRNE_neg_nat, roundRNE_neg_nat, rneN_scale,
      Int.natCast_mul, Int.neg_mul]

/-- Integers of magnitude below `2^t` are exact under RNA. -/
theorem roundRNA_exact_small {t : Nat} {a : Int} (h1 : -2 ^ t < a) (h2 : a < 2 ^ t) :
    roundRNA t a = a := by
  rw [← natCast_two_pow] at h1 h2
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNA_nat, rnaN_small (by omega)]
  · rw [roundRNA_neg_nat, rnaN_small (by omega)]

theorem roundRNA_idem {t : Nat} (ht : 1 ≤ t) (a : Int) :
    roundRNA t (roundRNA t a) = roundRNA t a := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNA_nat, roundRNA_nat, rnaN_idem ht]
  · rw [roundRNA_neg_nat, roundRNA_neg_nat, rnaN_idem ht]

theorem roundRNE_idem {t : Nat} (ht : 2 ≤ t) (a : Int) :
    roundRNE t (roundRNE t a) = roundRNE t a := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [roundRNE_nat, roundRNE_nat, rneN_idem ht]
  · rw [roundRNE_neg_nat, roundRNE_neg_nat, rneN_idem ht]

theorem endpoints_nat (t z : Nat) :
    loRNA t (z : Int) = (loRNAN t z : Int) ∧ hiRNA t (z : Int) = (hiRNAN t z : Int) ∧
    loRNE t (z : Int) = (loRNEN t z : Int) ∧ hiRNE t (z : Int) = (hiRNEN t z : Int) := by
  unfold loRNA hiRNA loRNE hiRNE
  have h : (0 : Int) ≤ (z : Int) := by omega
  simp only [ite_eq_left h, Int.natAbs_natCast]
  exact ⟨trivial, trivial, trivial, trivial⟩

theorem endpoints_neg (t z : Nat) :
    loRNA t (-(z : Int)) = -(hiRNAN t z : Int) ∧ hiRNA t (-(z : Int)) = -(loRNAN t z : Int) ∧
    loRNE t (-(z : Int)) = -(hiRNEN t z : Int) ∧ hiRNE t (-(z : Int)) = -(loRNEN t z : Int) := by
  by_cases hz : z = 0
  · subst hz
    obtain ⟨a, b, c, d⟩ := cell_small (Nat.two_pow_pos t)
    obtain ⟨a', b', c', d'⟩ := endpoints_nat t 0
    rw [show (-((0 : Nat) : Int)) = ((0 : Nat) : Int) from rfl, a', b', c', d', a, b, c, d]
    exact ⟨rfl, rfl, rfl, rfl⟩
  · unfold loRNA hiRNA loRNE hiRNE
    have h : ¬ (0 : Int) ≤ -(z : Int) := by omega
    simp only [ite_eq_right h, Int.natAbs_neg, Int.natAbs_natCast]
    exact ⟨trivial, trivial, trivial, trivial⟩

/-- Exact cell membership, RNA. -/
theorem roundRNA_mem_cell {t : Nat} (ht : 1 ≤ t) (a : Int) :
    loRNA t (roundRNA t a) ≤ a ∧ a ≤ hiRNA t (roundRNA t a) := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · have := rnaN_mem ht n
    rw [roundRNA_nat, (endpoints_nat _ _).1, (endpoints_nat _ _).2.1]
    exact ⟨by omega, by omega⟩
  · have := rnaN_mem ht n
    rw [roundRNA_neg_nat, (endpoints_neg _ _).1, (endpoints_neg _ _).2.1]
    exact ⟨by omega, by omega⟩

/-- Exact cell membership, RNE. -/
theorem roundRNE_mem_cell {t : Nat} (ht : 2 ≤ t) (a : Int) :
    loRNE t (roundRNE t a) ≤ a ∧ a ≤ hiRNE t (roundRNE t a) := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · have := rneN_mem ht n
    rw [roundRNE_nat, (endpoints_nat _ _).2.2.1, (endpoints_nat _ _).2.2.2]
    exact ⟨by omega, by omega⟩
  · have := rneN_mem ht n
    rw [roundRNE_neg_nat, (endpoints_neg _ _).2.2.1, (endpoints_neg _ _).2.2.2]
    exact ⟨by omega, by omega⟩

/-- Exact RNA cell characterisation in every binade: for each representable `z`, the integers
that round to `z` are exactly those in `[loRNA t z, hiRNA t z]`. -/
theorem roundRNA_eq_iff {t : Nat} (ht : 1 ≤ t) {z : Int} (hz : roundRNA t z = z) (a : Int) :
    roundRNA t a = z ↔ loRNA t z ≤ a ∧ a ≤ hiRNA t z := by
  constructor
  · intro h; rw [← h]; exact roundRNA_mem_cell ht a
  · rintro ⟨h1, h2⟩
    rcases int_cases z with ⟨m, rfl⟩ | ⟨m, rfl⟩
    · rw [roundRNA_nat] at hz
      have hm : rnaN t m = m := by omega
      rw [(endpoints_nat _ _).1] at h1
      rw [(endpoints_nat _ _).2.1] at h2
      obtain ⟨n, rfl⟩ : ∃ n : Nat, a = n := ⟨a.natAbs, by omega⟩
      rw [roundRNA_nat, rnaN_of_mem ht (hm ▸ rnaN_rep ht m) (by omega) (by omega)]
    · rw [roundRNA_neg_nat] at hz
      have hm : rnaN t m = m := by omega
      rw [(endpoints_neg _ _).1] at h1
      rw [(endpoints_neg _ _).2.1] at h2
      obtain ⟨n, rfl⟩ : ∃ n : Nat, a = -(n : Int) := ⟨a.natAbs, by omega⟩
      rw [roundRNA_neg_nat, rnaN_of_mem ht (hm ▸ rnaN_rep ht m) (by omega) (by omega)]

/-- Exact RNE cell characterisation in every binade. -/
theorem roundRNE_eq_iff {t : Nat} (ht : 2 ≤ t) {z : Int} (hz : roundRNE t z = z) (a : Int) :
    roundRNE t a = z ↔ loRNE t z ≤ a ∧ a ≤ hiRNE t z := by
  have ht1 : 1 ≤ t := by omega
  constructor
  · intro h; rw [← h]; exact roundRNE_mem_cell ht a
  · rintro ⟨h1, h2⟩
    rcases int_cases z with ⟨m, rfl⟩ | ⟨m, rfl⟩
    · rw [roundRNE_nat] at hz
      have hm : rneN t m = m := by omega
      rw [(endpoints_nat _ _).2.2.1] at h1
      rw [(endpoints_nat _ _).2.2.2] at h2
      obtain ⟨n, rfl⟩ : ∃ n : Nat, a = n := ⟨a.natAbs, by omega⟩
      rw [roundRNE_nat, rneN_of_mem ht (hm ▸ rneN_rep ht1 m) (by omega) (by omega)]
    · rw [roundRNE_neg_nat] at hz
      have hm : rneN t m = m := by omega
      rw [(endpoints_neg _ _).2.2.1] at h1
      rw [(endpoints_neg _ _).2.2.2] at h2
      obtain ⟨n, rfl⟩ : ∃ n : Nat, a = -(n : Int) := ⟨a.natAbs, by omega⟩
      rw [roundRNE_neg_nat, rneN_of_mem ht (hm ▸ rneN_rep ht1 m) (by omega) (by omega)]

/-! ## Cell shapes: the complete list of cells, binade by binade -/

/-- The four kinds of RNA cell `[lo, hi]` around a representable magnitude `z`, with `Q = 2^t`:
exact integers; pairs `{z-1, z}` in the first rounded binade; binade boundaries `z = 2gQ`;
interior cells of width `4g - 1`. -/
def ShapeRNA (Q z lo hi : Int) : Prop :=
  (lo = z ∧ hi = z ∧ z ≤ Q ∧ 0 ≤ z) ∨
  (lo = z - 1 ∧ hi = z ∧ z % 2 = 0 ∧ Q + 2 ≤ z ∧ z < 2 * Q) ∨
  (∃ g, 1 ≤ g ∧ (g = 1 ∨ g % 2 = 0) ∧ z = 2 * (g * Q) ∧ lo = z - g ∧ hi = z + 2 * g - 1) ∨
  (∃ g, 1 ≤ g ∧ 2 * (g * Q) + 4 * g ≤ z ∧ lo = z - 2 * g ∧ hi = z + 2 * g - 1 ∧ z % 2 = 0)

/-- The five kinds of RNE cell. -/
def ShapeRNE (Q lo hi : Int) : Prop :=
  lo = hi ∨ (lo = Q ∧ hi = Q + 1) ∨ (hi = lo + 2 ∧ Q + 3 ≤ lo ∧ lo % 2 = 1) ∨
  (∃ g, 1 ≤ g ∧ lo = 2 * (g * Q) - g ∧ hi = 2 * (g * Q) + 2 * g) ∨
  (∃ g, 1 ≤ g ∧ 2 * (g * Q) + 2 * g ≤ lo ∧ hi ≤ lo + 4 * g)

theorem shapeRNA_of_rep {t z : Nat} (ht : 1 ≤ t) (hz : Rep t z) :
    ShapeRNA (2 ^ t) z (loRNAN t z) (hiRNAN t z) := by
  rw [← natCast_two_pow]
  rcases hz with h | ⟨k, q, rfl, b1, b2⟩
  · rw [(cell_small h).1, (cell_small h).2.1]
    exact Or.inl ⟨rfl, rfl, by omega, by omega⟩
  · obtain ⟨e1, e2⟩ := cellRNA_explicit (k := k) ht b1 b2
    rw [e1, e2]
    have hP := two_pow_pred ht
    have hP0 := Nat.two_pow_pos (t - 1)
    clear e1 e2
    generalize 2 ^ (t - 1) = P at *
    generalize 2 ^ t = Q at *
    subst hP
    rcases pow_half k with h | ⟨g, g1, g2, h⟩
    · rw [h, Nat.mul_one]
      by_cases c : q = P
      · rw [ite_eq_left c]; exact Or.inl ⟨by omega, by omega, by omega, by omega⟩
      · rw [ite_eq_right c]
        exact Or.inr (Or.inl ⟨by omega, by omega, by omega, by omega, by omega⟩)
    · rw [h]
      have r1 : q * (2 * g) = 2 * (g * q) := by rw [Nat.mul_left_comm, Nat.mul_comm q g]
      have m1 : g * 1 ≤ g * P := Nat.mul_le_mul_left g hP0
      have r2 : (g : Int) * ((2 * P : Nat) : Int) = 2 * ((g * P : Nat) : Int) := by
        rw [Int.natCast_mul, Int.natCast_mul, Int.mul_left_comm]; rfl
      rw [r1]
      by_cases c : q = P
      · rw [ite_eq_left c]
        subst c
        exact Or.inr (Or.inr (Or.inl ⟨g, by omega, by omega, by rw [r2]; omega, by omega, by omega⟩))
      · rw [ite_eq_right c]
        have m2 := Nat.mul_le_mul_left g (show P + 1 ≤ q by omega)
        rw [Nat.mul_add, Nat.mul_one] at m2
        exact Or.inr (Or.inr (Or.inr ⟨g, by omega, by rw [r2]; omega, by omega, by omega, by omega⟩))

theorem shapeRNE_of_rep {t z : Nat} (ht : 2 ≤ t) (hz : Rep t z) :
    ShapeRNE (2 ^ t) (loRNEN t z) (hiRNEN t z) := by
  rw [← natCast_two_pow]
  have hP2 : 2 ^ (t - 1) % 2 = 0 := by
    rw [two_pow_pred (show 1 ≤ t - 1 by omega)]; omega
  rcases hz with h | ⟨k, q, rfl, b1, b2⟩
  · rw [(cell_small h).2.2.1, (cell_small h).2.2.2]
    exact Or.inl rfl
  · obtain ⟨e1, e2⟩ := cellRNE_explicit (k := k) (show 1 ≤ t by omega) b1 b2
    rw [e1, e2]
    have hP := two_pow_pred (show 1 ≤ t by omega)
    have hP0 := Nat.two_pow_pos (t - 1)
    clear e1 e2
    generalize 2 ^ (t - 1) = P at *
    generalize 2 ^ t = Q at *
    subst hP
    rcases pow_half k with h | ⟨g, g1, g2, h⟩
    · rw [h, Nat.mul_one]
      by_cases c : q = P
      · rw [ite_eq_left c, ite_eq_left (show q % 2 = 0 by omega)]
        exact Or.inr (Or.inl ⟨by omega, by omega⟩)
      · rw [ite_eq_right c]
        by_cases c2 : q % 2 = 0
        · rw [ite_eq_left c2]
          exact Or.inr (Or.inr (Or.inl ⟨by omega, by omega, by omega⟩))
        · rw [ite_eq_right c2]
          exact Or.inl (by omega)
    · rw [h]
      have r1 : q * (2 * g) = 2 * (g * q) := by rw [Nat.mul_left_comm, Nat.mul_comm q g]
      have m1 : g * 1 ≤ g * P := Nat.mul_le_mul_left g hP0
      have r2 : (g : Int) * ((2 * P : Nat) : Int) = 2 * ((g * P : Nat) : Int) := by
        rw [Int.natCast_mul, Int.natCast_mul, Int.mul_left_comm]; rfl
      rw [r1]
      by_cases c : q = P
      · rw [ite_eq_left c, ite_eq_left (show q % 2 = 0 by omega)]
        subst c
        exact Or.inr (Or.inr (Or.inr (Or.inl
          ⟨g, by omega, by rw [r2]; omega, by rw [r2]; omega⟩)))
      · rw [ite_eq_right c]
        have m2 := Nat.mul_le_mul_left g (show P + 1 ≤ q by omega)
        rw [Nat.mul_add, Nat.mul_one] at m2
        by_cases c2 : q % 2 = 0
        · rw [ite_eq_left c2]
          exact Or.inr (Or.inr (Or.inr (Or.inr ⟨g, by omega, by rw [r2]; omega, by omega⟩)))
        · rw [ite_eq_right c2]
          exact Or.inr (Or.inr (Or.inr (Or.inr ⟨g, by omega, by rw [r2]; omega, by omega⟩)))

/-! ## Scalar inequalities on shapes -/

theorem sq_nonneg (n : Int) : 0 ≤ n * n := by
  rcases int_cases n with ⟨m, rfl⟩ | ⟨m, rfl⟩
  · exact Int.mul_nonneg (by omega) (by omega)
  · rw [Int.neg_mul_neg]; exact Int.mul_nonneg (by omega) (by omega)

theorem sq_mono {a b : Int} (h0 : 0 ≤ a) (h : a ≤ b) : a * a ≤ b * b :=
  Int.mul_le_mul h h h0 (by omega)

/-- `Q ≥ 8` gives `Q² ≥ 8Q`. -/
theorem sq_ge_eight {Q : Int} (hQ : 8 ≤ Q) : 8 * Q ≤ Q * Q :=
  Int.mul_le_mul_of_nonneg_right hQ (by omega)

/-- If `c R ≤ α n` and `α² w ≤ c²` then `R² w ≤ n²`. -/
theorem sq_bound {α c n w R : Int} (hα : 0 < α) (h0 : 0 ≤ c * R) (h : c * R ≤ α * n)
    (hc : α * α * w ≤ c * c) : R * R * w ≤ n * n := by
  have h1 := sq_mono h0 h
  have h2 := Int.mul_le_mul_of_nonneg_left hc (sq_nonneg R)
  have h3 : α * α * (R * R * w) ≤ α * α * (n * n) := by
    have e1 : R * R * (α * α * w) = α * α * (R * R * w) := by ac_rfl
    have e2 : R * R * (c * c) = c * R * (c * R) := by ac_rfl
    have e3 : α * n * (α * n) = α * α * (n * n) := by ac_rfl
    omega
  exact Int.le_of_mul_le_mul_left h3 (Int.mul_pos hα hα)

theorem prod_ge {g Q c : Int} (hg : 1 ≤ g) (hQ : c ≤ Q) : c * g ≤ g * Q := by
  rw [Int.mul_comm c g]; exact Int.mul_le_mul_of_nonneg_left hQ (by omega)

theorem shapeRNA_even_bound {Q z lo hi n : Int} (hQ : 8 ≤ Q) (h : ShapeRNA Q z lo hi)
    (h1 : lo ≤ n) (h2 : n ≤ hi) (hn : n % 2 = 0) :
    (Q + 2) * (Q + 2) * (hi - lo) ≤ n * n := by
  rcases h with ⟨rfl, rfl, -, -⟩ | ⟨rfl, rfl, a1, a2, -⟩ | ⟨g, g1, g2, rfl, rfl, rfl⟩ |
    ⟨g, g1, g2, rfl, rfl, g3⟩
  · rw [Int.sub_self, Int.mul_zero]; exact sq_nonneg n
  · rw [show hi - (hi - 1) = 1 by omega, Int.mul_one]
    exact sq_mono (by omega) (by omega)
  · have m1 := prod_ge g1 hQ
    refine sq_bound (α := 2) (c := 3 * g) (by omega) ?_ ?_ ?_
    · exact Int.mul_nonneg (by omega) (by omega)
    · have e : 3 * g * (Q + 2) = 3 * (g * Q) + 6 * g := by nl_omega
      omega
    · have := sq_nonneg (3 * g - 2)
      nl_omega
  · have m1 := prod_ge g1 hQ
    refine sq_bound (α := 10) (c := 18 * g) (by omega) ?_ ?_ ?_
    · exact Int.mul_nonneg (by omega) (by omega)
    · have e : 18 * g * (Q + 2) = 18 * (g * Q) + 36 * g := by nl_omega
      omega
    · have := Int.mul_nonneg (show 0 ≤ g - 1 by omega) (show 0 ≤ 324 * g - 76 by omega)
      nl_omega

/-- Restricted to one parity, a cell either has width zero, or is heavy, or is the unique
critical pair `{2Q-1, 2Q+1}` at the binade boundary `2Q = 2^(t+1)`. -/
theorem shapeRNA_parity {Q z lo hi n : Int} (hQ : 8 ≤ Q) (h : ShapeRNA Q z lo hi)
    (h1 : lo ≤ n) (h2 : n ≤ hi) :
    (hiPar (n % 2) hi - loPar (n % 2) lo = 0 ∧ z ≠ 2 * Q) ∨
    ((2 * (Q * Q) + 1) * (hiPar (n % 2) hi - loPar (n % 2) lo) + 1 ≤ n * n ∧
      (n % 2 = 0 ∨ z ≠ 2 * Q)) ∨
    (z = 2 * Q ∧ lo = 2 * Q - 1 ∧ hi = 2 * Q + 1 ∧ n % 2 = 1) := by
  have hQQ := sq_ge_eight hQ
  unfold hiPar loPar
  rcases h with ⟨rfl, rfl, a, -⟩ | ⟨rfl, rfl, a1, a2, a3⟩ | ⟨g, g1, g2, hz, hl, hh⟩ |
    ⟨g, g1, g2, rfl, rfl, g3⟩
  · have : n = hi := by omega
    subst this
    rw [ite_eq_left rfl, ite_eq_left rfl]
    exact Or.inl ⟨by omega, by omega⟩
  · refine Or.inl ⟨?_, by omega⟩
    split <;> split <;> omega
  · have m1 := prod_ge g1 hQ
    rcases g2 with rfl | g2
    · rw [Int.one_mul] at hz
      by_cases c : n % 2 = 1
      · exact Or.inr (Or.inr ⟨hz, by omega, by omega, c⟩)
      · have c0 : n % 2 = 0 := by omega
        rw [c0, ite_eq_right (by omega), ite_eq_right (by omega)]
        refine Or.inr (Or.inl ⟨?_, Or.inl rfl⟩)
        rw [show hi - 1 - (lo + 1) = 0 by omega, Int.mul_zero]
        have := sq_mono (show (0 : Int) ≤ 1 by omega) (show 1 ≤ n by omega)
        omega
    · have g3 := prod_ge (show 1 ≤ Q by omega) (show 2 ≤ g by omega)
      rw [Int.mul_comm Q g] at g3
      have w : (if hi % 2 = n % 2 then hi else hi - 1) - (if lo % 2 = n % 2 then lo else lo + 1)
          = 3 * g - 2 := by
        split <;> split <;> omega
      rw [w]
      refine Or.inr (Or.inl ⟨?_, Or.inr (by omega)⟩)
      have s1 := sq_mono (show 0 ≤ 2 * (g * Q) - g by omega) (show 2 * (g * Q) - g ≤ n by omega)
      have s2 : 0 ≤ (g * g) * (2 * (Q * Q) - 8 * Q - 1) :=
        Int.mul_nonneg (sq_nonneg g) (by omega)
      have s3 : 0 ≤ 3 * ((g - 1) * (g - 1)) * (2 * (Q * Q) + 1) :=
        Int.mul_nonneg (by have := sq_nonneg (g - 1); omega) (by omega)
      nl_omega
  · have m1 := prod_ge g1 hQ
    have w : (if (z + 2 * g - 1) % 2 = n % 2 then z + 2 * g - 1 else z + 2 * g - 1 - 1) -
        (if (z - 2 * g) % 2 = n % 2 then z - 2 * g else z - 2 * g + 1) = 4 * g - 2 := by
      split <;> split <;> omega
    rw [w]
    refine Or.inr (Or.inl ⟨?_, Or.inr (by have := prod_ge (show 1 ≤ Q by omega) g1; nl_omega)⟩)
    have s1 := sq_mono (show 0 ≤ 2 * (g * Q) + 2 * g by omega)
      (show 2 * (g * Q) + 2 * g ≤ n by omega)
    have s2 : 0 ≤ ((g - 1) * (g - 1)) * (4 * (Q * Q)) :=
      Int.mul_nonneg (sq_nonneg _) (by omega)
    have s3 : 0 ≤ (g * g - g) * Q := by
      refine Int.mul_nonneg ?_ (by omega)
      have := prod_ge g1 g1
      omega
    have s4 := prod_ge g1 (show 1 ≤ g from g1)
    have s5 := prod_ge (show 1 ≤ Q by omega) g1
    nl_omega

/-- Two integers of equal parity in one RNA cell, both of magnitude `≤ 2Q`, are equal. -/
theorem shapeRNA_max {Q z lo hi a b : Int} (hQ : 8 ≤ Q) (h : ShapeRNA Q z lo hi)
    (a1 : lo ≤ a) (a2 : a ≤ hi) (b1 : lo ≤ b) (b2 : b ≤ hi) (hp : a % 2 = b % 2)
    (ha : a ≤ 2 * Q) (hb : b ≤ 2 * Q) : a = b := by
  rcases h with ⟨rfl, rfl, -, -⟩ | ⟨rfl, rfl, -, -, -⟩ | ⟨g, g1, g2, rfl, rfl, rfl⟩ |
    ⟨g, g1, g2, rfl, rfl, g3⟩
  · omega
  · omega
  · rcases g2 with rfl | g2
    · rw [Int.one_mul] at *; omega
    · exfalso
      have m1 : 2 * Q ≤ g * Q := Int.mul_le_mul_of_nonneg_right (by omega) (by omega)
      have m2 : 2 * (Q - 1) ≤ g * (Q - 1) := Int.mul_le_mul_of_nonneg_right (by omega) (by omega)
      rw [Int.mul_sub g, Int.mul_one g] at m2
      omega
  · exfalso
    have m1 : 1 * Q ≤ g * Q := Int.mul_le_mul_of_nonneg_right (by omega) (by omega)
    omega

/-- In an RNE cell with more than one integer, odd members are at least `Q + 1`. -/
theorem shapeRNE_odd {Q lo hi a b : Int} (hQ : 8 ≤ Q) (hQ2 : Q % 2 = 0) (h : ShapeRNE Q lo hi)
    (a1 : lo ≤ a) (a2 : a ≤ hi) (b1 : lo ≤ b) (b2 : b ≤ hi) (hne : a ≠ b)
    (ha : a % 2 = 1) : Q + 1 ≤ a := by
  rcases h with rfl | ⟨rfl, rfl⟩ | ⟨rfl, c, -⟩ | ⟨g, g1, rfl, rfl⟩ | ⟨g, g1, g2, g3⟩
  · omega
  · omega
  · omega
  · have m2 : 1 * (Q - 1) ≤ g * (Q - 1) := Int.mul_le_mul_of_nonneg_right g1 (by omega)
    rw [Int.mul_sub g, Int.mul_one g] at m2
    have m1 : 1 * Q ≤ g * Q := Int.mul_le_mul_of_nonneg_right g1 (by omega)
    omega
  · have m1 : 1 * Q ≤ g * Q := Int.mul_le_mul_of_nonneg_right g1 (by omega)
    omega

/-- Pair energy bound for RNE: distinct integers `a < b` of equal parity in one cell. -/
theorem shapeRNE_pair {Q lo hi a b : Int} (hQ : 8 ≤ Q) (h : ShapeRNE Q lo hi)
    (a1 : lo ≤ a) (b2 : b ≤ hi) (hlt : a < b) (hp : a % 2 = b % 2) :
    (Q + 4) * (Q + 4) * (b - a) + 2 ≤ a * a + b * b ∧
    (a % 2 = 0 → ((Q + 4) * (Q + 4) + 1) * (b - a) ≤ a * a + b * b) := by
  have hQQ := sq_ge_eight hQ
  have key : (hi = lo + 2 ∧ Q + 3 ≤ lo ∧ lo % 2 = 1) ∨
      ((Q + 4) * (Q + 4) + 1) * (b - a) ≤ a * a + b * b := by
    rcases h with rfl | ⟨rfl, rfl⟩ | c | ⟨g, g1, rfl, rfl⟩ | ⟨g, g1, g2, g3⟩
    · omega
    · omega
    · exact Or.inl c
    · right
      have m1 := prod_ge g1 hQ
      have s0 : ((Q + 4) * (Q + 4) + 1) * (b - a) ≤ ((Q + 4) * (Q + 4) + 1) * (3 * g) :=
        Int.mul_le_mul_of_nonneg_left (by omega) (by have := sq_nonneg (Q + 4); omega)
      have s1 := sq_mono (show 0 ≤ 2 * (g * Q) - g by omega) a1
      have s2 := sq_mono (show 0 ≤ a by omega) (show a ≤ b by omega)
      have s3 : 0 ≤ g * (5 * (Q * Q) - 32 * Q - 49) := Int.mul_nonneg (by omega) (by omega)
      have s4 : 0 ≤ (g * (g - 1)) * (2 * ((2 * Q - 1) * (2 * Q - 1))) :=
        Int.mul_nonneg (Int.mul_nonneg (by omega) (by omega))
          (by have := sq_nonneg (2 * Q - 1); omega)
      nl_omega
    · right
      have m1 := prod_ge g1 hQ
      have s0 : ((Q + 4) * (Q + 4) + 1) * (b - a) ≤ ((Q + 4) * (Q + 4) + 1) * (4 * g) :=
        Int.mul_le_mul_of_nonneg_left (by omega) (by have := sq_nonneg (Q + 4); omega)
      have s1 := sq_mono (show 0 ≤ 2 * (g * Q) + 2 * g by omega)
        (show 2 * (g * Q) + 2 * g ≤ a by omega)
      have s2 := sq_mono (show 0 ≤ a by omega) (show a ≤ b by omega)
      have s3 : 0 ≤ g * (Q * Q - 4 * Q - 15) := Int.mul_nonneg (by omega) (by omega)
      have s4 : 0 ≤ (g * (g - 1)) * ((Q + 1) * (Q + 1)) :=
        Int.mul_nonneg (Int.mul_nonneg (by omega) (by omega)) (sq_nonneg _)
      nl_omega
  have hbig : 0 ≤ (Q + 4) * (Q + 4) := sq_nonneg _
  rcases key with ⟨c1, c2, c3⟩ | c
  · have e1 : a = lo := by omega
    have e2 : b = lo + 2 := by omega
    subst e1; subst e2
    rw [show a + 2 - a = 2 by omega]
    refine ⟨?_, ?_⟩
    · have := sq_mono (show 0 ≤ Q + 4 by omega) (show Q + 4 ≤ a + 1 by omega)
      clear c1 c2 c3 h a1 b2
      nl_omega
    · intro he; omega
  · refine ⟨?_, fun _ => c⟩
    rw [Int.add_mul, Int.one_mul] at c
    omega

/-! ## Universal inequalities for the actual rounding cells -/

theorem two_pow_ge_eight {t : Nat} (ht : 3 ≤ t) : (8 : Int) ≤ 2 ^ t := by
  have h : 2 ^ 3 ≤ 2 ^ t := Nat.pow_le_pow_right (by omega) ht
  rw [← natCast_two_pow]; omega

theorem two_pow_even {t : Nat} (ht : 1 ≤ t) : (2 : Int) ^ t % 2 = 0 := by
  have h := two_pow_pred ht
  rw [← natCast_two_pow]; omega

theorem sq_eq (a : Int) : a ^ 2 = a * a := by
  rw [Int.pow_succ, Int.pow_succ, Int.pow_zero, Int.one_mul]

/-- Up to a global sign, the cell of `roundRNA t a` is one of the four listed shapes. -/
theorem rna_data {t : Nat} (ht : 1 ≤ t) (a : Int) :
    ∃ z lo hi, ShapeRNA (2 ^ t) z lo hi ∧
      ((roundRNA t a = z ∧ loRNA t (roundRNA t a) = lo ∧ hiRNA t (roundRNA t a) = hi) ∨
       (roundRNA t a = -z ∧ loRNA t (roundRNA t a) = -hi ∧ hiRNA t (roundRNA t a) = -lo)) := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · refine ⟨_, _, _, shapeRNA_of_rep ht (rnaN_rep ht n), Or.inl ?_⟩
    rw [roundRNA_nat]
    exact ⟨rfl, (endpoints_nat _ _).1, (endpoints_nat _ _).2.1⟩
  · refine ⟨_, _, _, shapeRNA_of_rep ht (rnaN_rep ht n), Or.inr ?_⟩
    rw [roundRNA_neg_nat]
    exact ⟨rfl, (endpoints_neg _ _).1, (endpoints_neg _ _).2.1⟩

/-- Up to a global sign, the cell of `roundRNE t a` is one of the five listed shapes. -/
theorem rne_data {t : Nat} (ht : 2 ≤ t) (a : Int) :
    ∃ lo hi, ShapeRNE (2 ^ t) lo hi ∧
      ((loRNE t (roundRNE t a) = lo ∧ hiRNE t (roundRNE t a) = hi) ∨
       (loRNE t (roundRNE t a) = -hi ∧ hiRNE t (roundRNE t a) = -lo)) := by
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · refine ⟨_, _, shapeRNE_of_rep ht (rneN_rep (by omega) n), Or.inl ?_⟩
    rw [roundRNE_nat]
    exact ⟨(endpoints_nat _ _).2.2.1, (endpoints_nat _ _).2.2.2⟩
  · refine ⟨_, _, shapeRNE_of_rep ht (rneN_rep (by omega) n), Or.inr ?_⟩
    rw [roundRNE_neg_nat]
    exact ⟨(endpoints_neg _ _).2.2.1, (endpoints_neg _ _).2.2.2⟩

/-- **(a) Universal even-cell bound.**  For every `t ≥ 3` and every even `a`,
`(2^t + 2)² · wRNA(round a) ≤ a²`. -/
theorem rna_even_cell_bound {t : Nat} (ht : 3 ≤ t) {a : Int} (ha : a % 2 = 0) :
    (2 ^ t + 2) ^ 2 * wRNA t (roundRNA t a) ≤ a ^ 2 := by
  have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
  obtain ⟨z, lo, hi, hs, ⟨-, h1, h2⟩ | ⟨-, h1, h2⟩⟩ := rna_data (show 1 ≤ t by omega) a
  · unfold wRNA
    rw [h1, h2] at hm ⊢
    rw [sq_eq, sq_eq]
    exact shapeRNA_even_bound (two_pow_ge_eight ht) hs hm.1 hm.2 ha
  · unfold wRNA
    rw [h1, h2] at hm ⊢
    rw [sq_eq, sq_eq, show -lo - -hi = hi - lo by omega, ← Int.neg_mul_neg a a]
    exact shapeRNA_even_bound (two_pow_ge_eight ht) hs (by omega) (by omega) (by omega)

/-- The even-cell bound is strict (indeed the width vanishes) for `0 < |a| < 2^t + 2`. -/
theorem rna_even_cell_bound_strict {t : Nat} (ht : 3 ≤ t) {a : Int} (ha : a % 2 = 0)
    (h0 : a ≠ 0) (h1 : -(2 ^ t + 2) < a) (h2 : a < 2 ^ t + 2) :
    (2 ^ t + 2) ^ 2 * wRNA t (roundRNA t a) < a ^ 2 := by
  have hb := rna_even_cell_bound ht ha
  have h8 := two_pow_ge_eight ht
  have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
  have hsq : a * a < (2 ^ t + 2) * (2 ^ t + 2) := by
    have := Int.mul_pos (show 0 < 2 ^ t + 2 - a by omega) (show 0 < 2 ^ t + 2 + a by omega)
    generalize (2 : Int) ^ t = Q at *
    clear hb
    nl_omega
  have hpos : 1 ≤ a * a := by
    rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
    · exact sq_mono (a := 1) (by omega) (by omega)
    · rw [Int.neg_mul_neg]; exact sq_mono (a := 1) (by omega) (by omega)
  rw [sq_eq, sq_eq] at *
  have hw : wRNA t (roundRNA t a) = 0 := by
    have hw0 : 0 ≤ wRNA t (roundRNA t a) := by unfold wRNA; omega
    by_cases c : wRNA t (roundRNA t a) = 0
    · exact c
    · have := Int.mul_le_mul_of_nonneg_left (show 1 ≤ wRNA t (roundRNA t a) by omega)
        (sq_nonneg (2 ^ t + 2))
      omega
  rw [hw, Int.mul_zero]; omega

theorem loPar_neg (p x : Int) : loPar p (-x) = -hiPar p x := by
  unfold loPar hiPar
  have : (-x) % 2 = x % 2 := by omega
  rw [this]; split <;> omega

theorem hiPar_neg (p x : Int) : hiPar p (-x) = -loPar p x := by
  unfold loPar hiPar
  have : (-x) % 2 = x % 2 := by omega
  rw [this]; split <;> omega

/-- The midpoint of the parity-restricted cell is within half its width of every member. -/
theorem parity_midpoint_error {lo hi a : Int} (h1 : lo ≤ a) (h2 : a ≤ hi) :
    ((2 * a - (loPar (a % 2) lo + hiPar (a % 2) hi)).natAbs : Int) ≤
      hiPar (a % 2) hi - loPar (a % 2) lo := by
  unfold loPar hiPar
  split <;> split <;> omega

/-- The same statement for the unrestricted cell. -/
theorem midpoint_error {lo hi a : Int} (h1 : lo ≤ a) (h2 : a ≤ hi) :
    ((2 * a - (lo + hi)).natAbs : Int) ≤ hi - lo := by
  omega

/-- Shape form of the known-parity midpoint bounds. -/
theorem shapeRNA_mid {Q z lo hi n : Int} (hQ : 8 ≤ Q) (h : ShapeRNA Q z lo hi)
    (h1 : lo ≤ n) (h2 : n ≤ hi) :
    (n % 2 = 1 → (2 * (Q * Q) - 2 * Q) * (hiPar (n % 2) hi - loPar (n % 2) lo) + 1 ≤ n * n) ∧
    (n % 2 = 0 → (2 * (Q * Q) - 2 * Q + 1) * (hiPar (n % 2) hi - loPar (n % 2) lo) ≤ n * n) := by
  have hw := parity_midpoint_error h1 h2
  rcases shapeRNA_parity hQ h h1 h2 with ⟨c, -⟩ | ⟨c, -⟩ | ⟨-, c1, c2, c3⟩
  · rw [c, Int.mul_zero, Int.mul_zero]
    refine ⟨fun hn => ?_, fun _ => sq_nonneg n⟩
    have : 1 ≤ n * n := by
      rcases int_cases n with ⟨m, rfl⟩ | ⟨m, rfl⟩
      · exact sq_mono (a := 1) (by omega) (by omega)
      · rw [Int.neg_mul_neg]; exact sq_mono (a := 1) (by omega) (by omega)
    omega
  · generalize hiPar (n % 2) hi - loPar (n % 2) lo = w at *
    have m1 : (2 * (Q * Q) - 2 * Q) * w ≤ (2 * (Q * Q) + 1) * w :=
      Int.mul_le_mul_of_nonneg_right (by omega) (by omega)
    have m2 : (2 * (Q * Q) - 2 * Q + 1) * w ≤ (2 * (Q * Q) + 1) * w :=
      Int.mul_le_mul_of_nonneg_right (by omega) (by omega)
    exact ⟨fun _ => by omega, fun _ => by omega⟩
  · refine ⟨fun _ => ?_, fun hn => by omega⟩
    have hhi : hiPar (n % 2) hi = 2 * Q + 1 := by
      unfold hiPar; rw [ite_eq_left (by omega), c2]
    have hlo : loPar (n % 2) lo = 2 * Q - 1 := by
      unfold loPar; rw [ite_eq_left (by omega), c1]
    rw [hhi, hlo, show 2 * Q + 1 - (2 * Q - 1) = 2 by omega]
    have := sq_mono (show 0 ≤ 2 * Q - 1 by omega) (show 2 * Q - 1 ≤ n by omega)
    clear hw hhi hlo h
    nl_omega

/-- **(b) Known-parity cell bounds (plain midpoint constant).**  With `Q = 2^t`:
odd `a` satisfy `(2Q² - 2Q)·w₁ + 1 ≤ a²`, even `a` satisfy `(2Q² - 2Q + 1)·w₀ ≤ a²`. -/
theorem rna_parity_mid_bound {t : Nat} (ht : 3 ≤ t) (a : Int) :
    (a % 2 = 1 → (2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t) * wRNAOdd t (roundRNA t a) + 1 ≤ a * a) ∧
    (a % 2 = 0 → (2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t + 1) * wRNAEven t (roundRNA t a) ≤ a * a) := by
  have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
  unfold wRNAOdd wRNAEven wRNAPar
  obtain ⟨z, lo, hi, hs, ⟨-, h1, h2⟩ | ⟨-, h1, h2⟩⟩ := rna_data (show 1 ≤ t by omega) a
  · rw [h1, h2] at hm ⊢
    obtain ⟨k1, k2⟩ := shapeRNA_mid (two_pow_ge_eight ht) hs hm.1 hm.2
    exact ⟨fun h => by rw [h] at k1; exact k1 rfl, fun h => by rw [h] at k2; exact k2 rfl⟩
  · rw [h1, h2] at hm ⊢
    obtain ⟨k1, k2⟩ := shapeRNA_mid (n := -a) (two_pow_ge_eight ht) hs (by omega) (by omega)
    rw [show (-a) % 2 = a % 2 by omega, Int.neg_mul_neg] at k1 k2
    rw [loPar_neg, hiPar_neg, loPar_neg, hiPar_neg,
      show -loPar 1 lo - -hiPar 1 hi = hiPar 1 hi - loPar 1 lo by omega,
      show -loPar 0 lo - -hiPar 0 hi = hiPar 0 hi - loPar 0 lo by omega]
    exact ⟨fun h => by rw [h] at k1; exact k1 rfl, fun h => by rw [h] at k2; exact k2 rfl⟩

/-- Scaled (by `2^(t+1)`) representative of the parity-restricted RNA cell of `z`.
It is the midpoint `2^t (lo_p + hi_p)` except on the critical odd cell `{2^(t+1) ± 1}`, where
it is shifted towards zero by `2`, i.e. by `2^(-t)` in the original units. -/
def repRNAPar (t : Nat) (p z : Int) : Int :=
  2 ^ t * (loPar p (loRNA t z) + hiPar p (hiRNA t z)) -
    (if p = 1 then (if z = 2 ^ (t + 1) then 2 else if z = -2 ^ (t + 1) then -2 else 0) else 0)

/-- Shape form of the biased representative bounds. -/
theorem shapeRNA_bias {Q z lo hi n : Int} (hQ : 8 ≤ Q) (h : ShapeRNA Q z lo hi)
    (h1 : lo ≤ n) (h2 : n ≤ hi) :
    (n % 2 = 1 → 2 * Q * ((2 * Q * n - (Q * (loPar 1 lo + hiPar 1 hi) -
      (if z = 2 * Q then 2 else 0))).natAbs : Int) + 1 ≤ n * n) ∧
    (n % 2 = 0 → (2 * (Q * Q) + 1) * ((2 * Q * n - Q * (loPar 0 lo + hiPar 0 hi)).natAbs : Int)
      ≤ Q * (n * n)) := by
  have hw := parity_midpoint_error h1 h2
  have scaled : ∀ m w : Int, (m.natAbs : Int) ≤ w → ((Q * m).natAbs : Int) ≤ Q * w := by
    intro m w hmw
    have a1 := Int.mul_le_mul_of_nonneg_left (show m ≤ w by omega) (show 0 ≤ Q by omega)
    have a2 := Int.mul_le_mul_of_nonneg_left (show -w ≤ m by omega) (show 0 ≤ Q by omega)
    rw [Int.mul_neg] at a2
    omega
  have hs := scaled _ _ hw
  have dist : ∀ s : Int, 2 * Q * n - Q * s = Q * (2 * n - s) := by
    intro s; rw [Int.mul_sub, Int.mul_left_comm Q 2 n, Int.mul_assoc]
  refine ⟨fun hn => ?_, fun hn => ?_⟩
  · rw [hn] at hw hs
    have hbase := shapeRNA_parity hQ h h1 h2
    rw [hn] at hbase
    rcases hbase with ⟨c, c'⟩ | ⟨c, c'⟩ | ⟨c0, c1, c2, -⟩
    · rw [ite_eq_right c', Int.sub_zero, dist]
      rw [c, Int.mul_zero] at hs
      have e0 : (((Q * (2 * n - (loPar 1 lo + hiPar 1 hi))).natAbs : Nat) : Int) = 0 := by omega
      rw [e0, Int.mul_zero]
      have : 1 ≤ n * n := by
        rcases int_cases n with ⟨m, rfl⟩ | ⟨m, rfl⟩
        · exact sq_mono (a := 1) (by omega) (by omega)
        · rw [Int.neg_mul_neg]; exact sq_mono (a := 1) (by omega) (by omega)
      omega
    · have c'' : z ≠ 2 * Q := by omega
      rw [ite_eq_right c'', Int.sub_zero, dist]
      have k := Int.mul_le_mul_of_nonneg_left hs (show 0 ≤ 2 * Q by omega)
      generalize hiPar 1 hi - loPar 1 lo = w at *
      have e1 : 2 * Q * (Q * w) = 2 * (Q * Q) * w := by ac_rfl
      rw [Int.add_mul, Int.one_mul] at c
      omega
    · have hhi : hiPar 1 hi = 2 * Q + 1 := by
        unfold hiPar; rw [ite_eq_left (by omega), c2]
      have hlo : loPar 1 lo = 2 * Q - 1 := by
        unfold loPar; rw [ite_eq_left (by omega), c1]
      rw [hhi, hlo, ite_eq_left c0]
      have hn2 : n = 2 * Q - 1 ∨ n = 2 * Q + 1 := by omega
      clear hs hw scaled dist hhi hlo c0 c1 c2 h h1 h2
      rcases hn2 with rfl | rfl
      · have e : 2 * Q * (2 * Q - 1) - (Q * (2 * Q - 1 + (2 * Q + 1)) - 2) = -(2 * Q - 2) := by
          nl_omega
        rw [e, Int.natAbs_neg, show (((2 * Q - 2).natAbs : Nat) : Int) = 2 * Q - 2 by omega]
        nl_omega
      · have e : 2 * Q * (2 * Q + 1) - (Q * (2 * Q - 1 + (2 * Q + 1)) - 2) = 2 * Q + 2 := by
          nl_omega
        rw [e, show (((2 * Q + 2).natAbs : Nat) : Int) = 2 * Q + 2 by omega]
        nl_omega
  · rw [hn] at hw hs
    rw [dist]
    have hQQ := sq_nonneg Q
    have k := Int.mul_le_mul_of_nonneg_left hs (show 0 ≤ 2 * (Q * Q) + 1 by omega)
    have hbase := shapeRNA_parity hQ h h1 h2
    rw [hn] at hbase
    have c : (2 * (Q * Q) + 1) * (hiPar 0 hi - loPar 0 lo) ≤ n * n := by
      rcases hbase with ⟨c, -⟩ | ⟨c, -⟩ | ⟨-, -, -, c⟩
      · rw [c, Int.mul_zero]; exact sq_nonneg n
      · omega
      · omega
    have k2 := Int.mul_le_mul_of_nonneg_left c (show 0 ≤ Q by omega)
    rw [Int.mul_left_comm] at k2
    omega

theorem two_pow_succ_int (t : Nat) : (2 : Int) ^ (t + 1) = 2 * 2 ^ t := by
  rw [Int.pow_succ, Int.mul_comm]

/-- **(b′) Known-parity bounds for the biased representative.**  These carry the full sharp
constant `2^(2t+1) + 1`. -/
theorem rna_parity_bias_bound {t : Nat} (ht : 3 ≤ t) (a : Int) :
    (a % 2 = 1 →
      2 * 2 ^ t * ((2 * 2 ^ t * a - repRNAPar t 1 (roundRNA t a)).natAbs : Int) + 1 ≤ a * a) ∧
    (a % 2 = 0 →
      (2 * (2 ^ t * 2 ^ t) + 1) * ((2 * 2 ^ t * a - repRNAPar t 0 (roundRNA t a)).natAbs : Int)
        ≤ 2 ^ t * (a * a)) := by
  have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
  have h8 := two_pow_ge_eight ht
  unfold repRNAPar
  rw [two_pow_succ_int, ite_eq_left (rfl : (1 : Int) = 1),
    ite_eq_right (show ¬ (0 : Int) = 1 by omega), Int.sub_zero]
  obtain ⟨z, lo, hi, hs, ⟨h0, h1, h2⟩ | ⟨h0, h1, h2⟩⟩ := rna_data (show 1 ≤ t by omega) a
  · rw [h1, h2] at hm ⊢
    obtain ⟨k1, k2⟩ := shapeRNA_bias h8 hs hm.1 hm.2
    refine ⟨fun h => ?_, k2⟩
    have := k1 h
    rw [h0]
    by_cases c : z = 2 * 2 ^ t
    · rw [ite_eq_left c] at this ⊢; exact this
    · rw [ite_eq_right c] at this ⊢
      have hz : ¬ z = -(2 * 2 ^ t) := by
        intro e
        have g0 : ∀ g : Int, 1 ≤ g → 0 ≤ g * 2 ^ t := fun g hg =>
          Int.mul_nonneg (by omega) (by omega)
        rcases hs with ⟨-, -, -, s⟩ | ⟨-, -, -, s, -⟩ | ⟨g, g1, -, s, -⟩ | ⟨g, g1, s, -⟩
        · omega
        · omega
        · have := g0 g g1; omega
        · have := g0 g g1; omega
      rw [ite_eq_right hz]; exact this
  · rw [h1, h2] at hm ⊢
    obtain ⟨k1, k2⟩ := shapeRNA_bias (n := -a) h8 hs (by omega) (by omega)
    rw [Int.neg_mul_neg] at k1 k2
    refine ⟨fun h => ?_, fun h => ?_⟩
    · have := k1 (by omega)
      rw [h0, loPar_neg, hiPar_neg]
      have hz : ¬ -z = 2 * 2 ^ t := by
        intro e
        have g0 : ∀ g : Int, 1 ≤ g → 0 ≤ g * 2 ^ t := fun g hg =>
          Int.mul_nonneg (by omega) (by omega)
        rcases hs with ⟨-, -, -, s⟩ | ⟨-, -, -, s, -⟩ | ⟨g, g1, -, s, -⟩ | ⟨g, g1, s, -⟩
        · omega
        · omega
        · have := g0 g g1; omega
        · have := g0 g g1; omega
      rw [ite_eq_right hz]
      have e1 : (2 : Int) ^ t * (-hiPar 1 hi + -loPar 1 lo) =
          -(2 ^ t * (loPar 1 lo + hiPar 1 hi)) := by
        rw [← Int.mul_neg]; congr 1; omega
      rw [e1]
      rw [Int.mul_neg] at this
      by_cases c : z = 2 * 2 ^ t
      · rw [ite_eq_left c] at this
        rw [ite_eq_left (show -z = -(2 * 2 ^ t) by omega)]
        rw [← Int.natAbs_neg]
        have e2 : ∀ x y : Int, -(x - (-y - -2)) = -x - (y - 2) := fun x y => by omega
        rw [e2]; exact this
      · rw [ite_eq_right c] at this
        rw [ite_eq_right (show ¬ -z = -(2 * 2 ^ t) by omega)]
        rw [← Int.natAbs_neg]
        have e2 : ∀ x y : Int, -(x - (-y - 0)) = -x - (y - 0) := fun x y => by omega
        rw [e2]; exact this
    · have := k2 (by omega)
      rw [loPar_neg, hiPar_neg]
      have e1 : (2 : Int) ^ t * (-hiPar 0 hi + -loPar 0 lo) =
          -(2 ^ t * (loPar 0 lo + hiPar 0 hi)) := by
        rw [← Int.mul_neg]; congr 1; omega
      rw [e1, ← Int.natAbs_neg]
      rw [Int.mul_neg] at this
      have e2 : ∀ x y : Int, -(x - -y) = -x - y := fun x y => by omega
      rw [e2]; exact this

/-- **Known-parity RNA pair bound.**  Two integers of equal parity with the same RNA rounding
satisfy `(2^(2t+2) + 1)·|a - b| ≤ a² + b²`. -/
theorem rna_pair_bound {t : Nat} (ht : 3 ≤ t) {a b : Int} (hp : a % 2 = b % 2)
    (h : roundRNA t a = roundRNA t b) :
    (4 * (2 ^ t * 2 ^ t) + 1) * ((a - b).natAbs : Int) ≤ a * a + b * b := by
  have h8 := two_pow_ge_eight ht
  have core : ∀ {z lo hi a b : Int}, ShapeRNA (2 ^ t) z lo hi → lo ≤ a → a ≤ hi → lo ≤ b →
      b ≤ hi → a % 2 = b % 2 →
      (4 * (2 ^ t * 2 ^ t) + 1) * ((a - b).natAbs : Int) ≤ a * a + b * b := by
    intro z lo hi a b hs a1 a2 b1 b2 hp
    have wa := parity_midpoint_error a1 a2
    have wb := parity_midpoint_error b1 b2
    have pa := shapeRNA_parity h8 hs a1 a2
    have pb := shapeRNA_parity h8 hs b1 b2
    rw [← hp] at wb pb
    have hd : ((a - b).natAbs : Int) ≤ hiPar (a % 2) hi - loPar (a % 2) lo := by omega
    have na := sq_nonneg a
    have nb := sq_nonneg b
    generalize (2 : Int) ^ t = Q at *
    have hQQ := sq_nonneg Q
    by_cases c : hiPar (a % 2) hi - loPar (a % 2) lo = 0
    · rw [show (((a - b).natAbs : Nat) : Int) = 0 by omega, Int.mul_zero]; omega
    · rcases pa with ⟨c1, -⟩ | ⟨c1, c1'⟩ | ⟨c0, c1, c2, c3⟩
      · exact absurd c1 c
      · rcases pb with ⟨c4, -⟩ | ⟨c4, -⟩ | ⟨c0, -, -, c4⟩
        · exact absurd c4 c
        · have k := Int.mul_le_mul_of_nonneg_left hd (show 0 ≤ 4 * (Q * Q) + 1 by omega)
          generalize hiPar (a % 2) hi - loPar (a % 2) lo = w at *
          rw [Int.add_mul, Int.one_mul, Int.mul_assoc] at c1 c4
          have e : (4 * (Q * Q) + 1) * w = 4 * (Q * Q * w) + w := by
            rw [Int.add_mul, Int.one_mul, Int.mul_assoc]
          rw [e] at k
          omega
        · exfalso; omega
      · by_cases hab : a = b
        · subst hab
          rw [Int.sub_self]; show _ * ((0 : Nat) : Int) ≤ _
          rw [show ((0 : Nat) : Int) = 0 from rfl, Int.mul_zero]; omega
        · have : (a = 2 * Q - 1 ∧ b = 2 * Q + 1) ∨ (a = 2 * Q + 1 ∧ b = 2 * Q - 1) := by
            by_cases ca : a = 2 * Q - 1
            · exact Or.inl ⟨ca, by omega⟩
            · exact Or.inr ⟨by omega, by omega⟩
          clear wa wb pb hd na nb c hs hp hab a1 a2 b1 b2 c0 c1 c2 c3
          rcases this with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
          · rw [show (((2 * Q - 1 - (2 * Q + 1)).natAbs : Nat) : Int) = 2 by omega]; nl_omega
          · rw [show (((2 * Q + 1 - (2 * Q - 1)).natAbs : Nat) : Int) = 2 by omega]; nl_omega
  have ha := roundRNA_mem_cell (show 1 ≤ t by omega) a
  have hb := roundRNA_mem_cell (show 1 ≤ t by omega) b
  rw [← h] at hb
  obtain ⟨z, lo, hi, hs, ⟨-, h1, h2⟩ | ⟨-, h1, h2⟩⟩ := rna_data (show 1 ≤ t by omega) a
  · rw [h1, h2] at ha hb
    exact core hs ha.1 ha.2 hb.1 hb.2 hp
  · rw [h1, h2] at ha hb
    have := core (a := -a) (b := -b) hs (by omega) (by omega) (by omega) (by omega) (by omega)
    rw [Int.neg_mul_neg, Int.neg_mul_neg, show -a - -b = -(a - b) by omega,
      Int.natAbs_neg] at this
    exact this

/-- Distinct integers of equal parity with the same RNA rounding: one of them exceeds
`2^(t+1)` in magnitude. -/
theorem rna_pair_max {t : Nat} (ht : 3 ≤ t) {a b : Int} (hp : a % 2 = b % 2)
    (h : roundRNA t a = roundRNA t b) (ha' : (a.natAbs : Int) ≤ 2 * 2 ^ t)
    (hb' : (b.natAbs : Int) ≤ 2 * 2 ^ t) : a = b := by
  have h8 := two_pow_ge_eight ht
  have ha := roundRNA_mem_cell (show 1 ≤ t by omega) a
  have hb := roundRNA_mem_cell (show 1 ≤ t by omega) b
  rw [← h] at hb
  obtain ⟨z, lo, hi, hs, ⟨-, h1, h2⟩ | ⟨-, h1, h2⟩⟩ := rna_data (show 1 ≤ t by omega) a
  · rw [h1, h2] at ha hb
    exact shapeRNA_max h8 hs ha.1 ha.2 hb.1 hb.2 hp (by omega) (by omega)
  · rw [h1, h2] at ha hb
    have := shapeRNA_max (a := -a) (b := -b) h8 hs (by omega) (by omega) (by omega) (by omega)
      (by omega) (by omega) (by omega)
    omega

/-- **RNE pair bound.**  Distinct integers of equal parity with the same RNE rounding satisfy
`(2^t + 4)²·|a - b| + 2 ≤ a² + b²`, improved by `|a - b|` for even integers. -/
theorem rne_pair_bound {t : Nat} (ht : 3 ≤ t) {a b : Int} (hne : a ≠ b) (hp : a % 2 = b % 2)
    (h : roundRNE t a = roundRNE t b) :
    (2 ^ t + 4) * (2 ^ t + 4) * ((a - b).natAbs : Int) + 2 ≤ a * a + b * b ∧
    (a % 2 = 0 → ((2 ^ t + 4) * (2 ^ t + 4) + 1) * ((a - b).natAbs : Int) ≤ a * a + b * b) := by
  have h8 := two_pow_ge_eight ht
  have core : ∀ {lo hi a b : Int}, ShapeRNE (2 ^ t) lo hi → lo ≤ a → a ≤ hi → lo ≤ b →
      b ≤ hi → a ≠ b → a % 2 = b % 2 →
      (2 ^ t + 4) * (2 ^ t + 4) * ((a - b).natAbs : Int) + 2 ≤ a * a + b * b ∧
      (a % 2 = 0 → ((2 ^ t + 4) * (2 ^ t + 4) + 1) * ((a - b).natAbs : Int) ≤ a * a + b * b) := by
    intro lo hi a b hs a1 a2 b1 b2 hne hp
    by_cases c : a < b
    · have := shapeRNE_pair h8 hs a1 b2 c hp
      rw [show (((a - b).natAbs : Nat) : Int) = b - a by omega]
      exact this
    · obtain ⟨k1, k2⟩ := shapeRNE_pair h8 hs b1 a2 (show b < a by omega) hp.symm
      rw [show (((a - b).natAbs : Nat) : Int) = a - b by omega, Int.add_comm (a * a)]
      exact ⟨k1, fun h => k2 (by omega)⟩
  have ha := roundRNE_mem_cell (show 2 ≤ t by omega) a
  have hb := roundRNE_mem_cell (show 2 ≤ t by omega) b
  rw [← h] at hb
  obtain ⟨lo, hi, hs, ⟨h1, h2⟩ | ⟨h1, h2⟩⟩ := rne_data (show 2 ≤ t by omega) a
  · rw [h1, h2] at ha hb
    exact core hs ha.1 ha.2 hb.1 hb.2 hne hp
  · rw [h1, h2] at ha hb
    have := core (a := -a) (b := -b) hs (by omega) (by omega) (by omega) (by omega) (by omega)
      (by omega)
    rw [Int.neg_mul_neg, Int.neg_mul_neg, show -a - -b = -(a - b) by omega,
      Int.natAbs_neg] at this
    exact ⟨this.1, fun h => this.2 (by omega)⟩

/-- If an odd integer shares its RNE rounding with another integer, then `a² ≥ (2^t + 1)²`. -/
theorem rne_odd_bound {t : Nat} (ht : 3 ≤ t) {a b : Int} (hne : a ≠ b)
    (h : roundRNE t a = roundRNE t b) (ho : a % 2 = 1) :
    (2 ^ t + 1) * (2 ^ t + 1) ≤ a * a := by
  have h8 := two_pow_ge_eight ht
  have h2t := two_pow_even (show 1 ≤ t by omega)
  have ha := roundRNE_mem_cell (show 2 ≤ t by omega) a
  have hb := roundRNE_mem_cell (show 2 ≤ t by omega) b
  rw [← h] at hb
  obtain ⟨lo, hi, hs, ⟨h1, h2⟩ | ⟨h1, h2⟩⟩ := rne_data (show 2 ≤ t by omega) a
  · rw [h1, h2] at ha hb
    exact sq_mono (by omega) (shapeRNE_odd h8 h2t hs ha.1 ha.2 hb.1 hb.2 hne ho)
  · rw [h1, h2] at ha hb
    have := shapeRNE_odd (a := -a) (b := -b) h8 h2t hs (by omega) (by omega) (by omega) (by omega)
      (by omega) (by omega)
    rw [← Int.neg_mul_neg a a]
    exact sq_mono (by omega) this

/-! ## Explicit values at the critical points -/

theorem critical_nat {t : Nat} (ht : 3 ≤ t) :
    rnaN t (2 ^ t + 1) = 2 ^ t + 2 ∧ rnaN t (2 ^ t + 2) = 2 ^ t + 2 ∧
    rnaN t (2 ^ t + 3) = 2 ^ t + 4 ∧ rnaN t (2 ^ t + 5) = 2 ^ t + 6 ∧
    rnaN t (2 * 2 ^ t - 1) = 2 * 2 ^ t ∧ rnaN t (2 * 2 ^ t + 1) = 2 * 2 ^ t ∧
    rneN t (2 ^ t + 3) = 2 ^ t + 4 ∧ rneN t (2 ^ t + 5) = 2 ^ t + 4 := by
  have ht1 : 1 ≤ t := by omega
  have hP := two_pow_pred ht1
  have hP2 := two_pow_pred (show 1 ≤ t - 1 by omega)
  have hP4 : 2 ^ 1 ≤ 2 ^ (t - 1 - 1) := Nat.pow_le_pow_right (by omega) (by omega)
  have A := fun n q => @rnaN_binade t 0 n q ht1
  have B := fun n q => @rnaN_binade t 1 n q ht1
  have E := fun n q => @rneN_binade t 0 n q ht1
  simp only [Nat.pow_zero, Nat.mul_one, Nat.zero_add, Nat.pow_one] at A E B hP4
  rw [show 2 ^ (1 + 1) = 4 from rfl] at B
  generalize 2 ^ (t - 1 - 1) = R at *
  generalize 2 ^ (t - 1) = P at *
  generalize 2 ^ t = Q at *
  subst hP2
  subst hP
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · have := A (2 * (2 * R) + 1) (2 * R + 1) (by omega) (by omega) (by omega) (by omega); omega
  · have := A (2 * (2 * R) + 2) (2 * R + 1) (by omega) (by omega) (by omega) (by omega); omega
  · have := A (2 * (2 * R) + 3) (2 * R + 2) (by omega) (by omega) (by omega) (by omega); omega
  · have := A (2 * (2 * R) + 5) (2 * R + 3) (by omega) (by omega) (by omega) (by omega); omega
  · have := A (2 * (2 * (2 * R)) - 1) (2 * (2 * R)) (by omega) (by omega) (by omega) (by omega)
    omega
  · have := B (2 * (2 * (2 * R)) + 1) (2 * R) (by omega) (by omega) (by omega) (by omega); omega
  · have := E (2 * (2 * R) + 3) (2 * R + 2) (by omega) (by omega)
      (Or.inr ⟨by omega, by omega⟩) (Or.inl (by omega))
    omega
  · have := E (2 * (2 * R) + 5) (2 * R + 2) (by omega) (by omega)
      (Or.inl (by omega)) (Or.inr ⟨by omega, by omega⟩)
    omega

/-- The critical rounding values, as integers. -/
theorem critical_values {t : Nat} (ht : 3 ≤ t) :
    roundRNA t (2 ^ t + 1) = 2 ^ t + 2 ∧ roundRNA t (2 ^ t + 2) = 2 ^ t + 2 ∧
    roundRNA t (2 ^ t + 3) = 2 ^ t + 4 ∧ roundRNA t (2 ^ t + 5) = 2 ^ t + 6 ∧
    roundRNA t (2 * 2 ^ t - 1) = 2 * 2 ^ t ∧ roundRNA t (2 * 2 ^ t + 1) = 2 * 2 ^ t ∧
    roundRNE t (2 ^ t + 3) = 2 ^ t + 4 ∧ roundRNE t (2 ^ t + 5) = 2 ^ t + 4 := by
  have h8 := two_pow_ge_eight ht
  obtain ⟨c1, c2, c3, c4, c5, c6, c7, c8⟩ := critical_nat ht
  rw [← natCast_two_pow] at *
  generalize 2 ^ t = Q at *
  have n1 := roundRNA_nat t (Q + 1)
  have n2 := roundRNA_nat t (Q + 2)
  have n3 := roundRNA_nat t (Q + 3)
  have n4 := roundRNA_nat t (Q + 5)
  have n5 := roundRNA_nat t (2 * Q - 1)
  have n6 := roundRNA_nat t (2 * Q + 1)
  have n7 := roundRNE_nat t (Q + 3)
  have n8 := roundRNE_nat t (Q + 5)
  rw [c1] at n1; rw [c2] at n2; rw [c3] at n3; rw [c4] at n4
  rw [c5] at n5; rw [c6] at n6; rw [c7] at n7; rw [c8] at n8
  rw [show ((2 * Q - 1 : Nat) : Int) = 2 * (Q : Int) - 1 by omega] at n5
  exact ⟨n1, n2, n3, n4, n5, n6, n7, n8⟩

/-- Equality in the even-cell bound at `a = 2^t + 2`: the constant `(2^t + 2)²` is optimal. -/
theorem rna_even_cell_bound_tight {t : Nat} (ht : 3 ≤ t) :
    (2 ^ t + 2) ^ 2 * wRNA t (roundRNA t (2 ^ t + 2)) = (2 ^ t + 2) ^ 2 := by
  have h8 := two_pow_ge_eight ht
  obtain ⟨c1, c2, -⟩ := critical_values ht
  have hu := rna_even_cell_bound ht (a := 2 ^ t + 2)
    (by have := two_pow_even (show 1 ≤ t by omega); omega)
  have m1 := roundRNA_mem_cell (show 1 ≤ t by omega) (2 ^ t + 1)
  have m2 := roundRNA_mem_cell (show 1 ≤ t by omega) (2 ^ t + 2)
  rw [c1] at m1
  rw [c2] at m2 hu ⊢
  have hw : 1 ≤ wRNA t (2 ^ t + 2) := by unfold wRNA; omega
  have := Int.mul_le_mul_of_nonneg_left hw (show 0 ≤ (2 ^ t + 2) ^ 2 by rw [sq_eq]; exact sq_nonneg _)
  omega

/-- The single-point odd analogue with constant `2^(2t+1) + 1` is **false**: it fails at
`a = 2^(t+1) - 1` for every `t ≥ 3`.  This is why the plain midpoint decoder loses radius. -/
theorem rna_odd_single_point_bound_fails {t : Nat} (ht : 3 ≤ t) :
    (2 * 2 ^ t - 1) ^ 2 < (2 ^ (2 * t + 1) + 1) * wRNAOdd t (roundRNA t (2 * 2 ^ t - 1)) := by
  have h8 := two_pow_ge_eight ht
  obtain ⟨-, -, -, -, c1, c2, -⟩ := critical_values ht
  have m1 := roundRNA_mem_cell (show 1 ≤ t by omega) (2 * 2 ^ t - 1)
  have m2 := roundRNA_mem_cell (show 1 ≤ t by omega) (2 * 2 ^ t + 1)
  rw [c1] at m1
  rw [c2] at m2
  rw [c1]
  have hw : 2 ≤ wRNAOdd t (2 * 2 ^ t) := by
    unfold wRNAOdd wRNAPar loPar hiPar
    split <;> split <;> omega
  have e : (2 : Int) ^ (2 * t + 1) = 2 * (2 ^ t * 2 ^ t) := by
    rw [two_pow_succ_int, Nat.two_mul, Int.pow_add]
  rw [e, sq_eq]
  generalize wRNAOdd t (2 * 2 ^ t) = w at *
  generalize (2 : Int) ^ t = Q at *
  have hQ := sq_nonneg Q
  have := Int.mul_le_mul_of_nonneg_left hw (show 0 ≤ 2 * (Q * Q) + 1 by omega)
  clear m1 m2 c1 c2 e
  nl_omega

/-- `t = 2` counterexample: the even-cell bound fails at `a = 8` (`36·2 > 64`). -/
theorem rna_even_cell_bound_fails_t2 :
    ¬ ((2 ^ 2 + 2) ^ 2 * wRNA 2 (roundRNA 2 8) ≤ (8 : Int) ^ 2) := by decide +kernel
