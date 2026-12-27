import InterconnectDoublePhase.Basic

/-
Coupling-weighted transition energy of an `n`-wire bus, the Miller delay coefficient,
the strobe-relative window transition, and mask recovery from walls plus one strobe.

Bus states are functions `Nat → Bool`; only the values at `0, ..., n-1` matter.
-/
namespace InterconnectDoublePhase

/-- Transition mask `m i = u i xor v i`. -/
def mask (u v : Nat → Bool) : Nat → Bool := fun i => u i ^^ v i

/-- Bus state reached from `u` by the transition mask `m`. -/
def flip (u m : Nat → Bool) : Nat → Bool := fun i => u i ^^ m i

/-- `true ↦ 1`, `false ↦ 0` in `Int`. -/
def b2i (b : Bool) : Int := if b then 1 else 0

/-- Signed wire transition `d i ∈ {-1, 0, 1}`. -/
def delta (u v : Nat → Bool) (i : Nat) : Int := b2i (v i) - b2i (u i)

/-- Self (ground) part of the energy: `Σ_{i<n} d_i²`. -/
def selfE (n : Nat) (u v : Nat → Bool) : Int :=
  sumN n (fun i => delta u v i * delta u v i)

/-- Coupling part: `d_0² + Σ_{j<n-1} (d_{j+1} - d_j)² + d_{n-1}²`. -/
def coupE (n : Nat) (u v : Nat → Bool) : Int :=
  delta u v 0 * delta u v 0
    + sumN (n - 1) (fun j => (delta u v (j + 1) - delta u v j) * (delta u v (j + 1) - delta u v j))
    + delta u v (n - 1) * delta u v (n - 1)

/-- Energy with integer weights `α` (self) and `β` (coupling). A rational `λ = β / α`
is covered by this form after clearing the denominator. -/
def E_ab (n : Nat) (α β : Int) (u v : Nat → Bool) : Int := α * selfE n u v + β * coupE n u v

/-- The coupling-weighted quadratic transition energy `E_λ`. -/
def E_lam (n : Nat) (lam : Int) (u v : Nat → Bool) : Int := selfE n u v + lam * coupE n u v

theorem E_ab_one (n : Nat) (lam : Int) (u v : Nat → Bool) : E_ab n 1 lam u v = E_lam n lam u v := by
  unfold E_ab E_lam; rw [Int.one_mul]

/-- Weight: the number of switching wires. -/
def w (n : Nat) (m : Nat → Bool) : Nat := cnt n m

/-- Start of a run of switching wires. -/
@[inline] def rise (m : Nat → Bool) (i : Nat) : Bool := m i && (i == 0 || !m (i - 1))

/-- Number of maximal runs of switching wires. -/
def r (n : Nat) (m : Nat → Bool) : Nat := cnt n (rise m)

/-- Adjacent pair that switches in opposite directions. -/
@[inline] def opp (u m : Nat → Bool) (j : Nat) : Bool := m j && m (j + 1) && (u j ^^ u (j + 1))

/-- Number of adjacent pairs that switch in opposite directions. -/
def q (n : Nat) (u m : Nat → Bool) : Nat := cnt (n - 1) (opp u m)

theorem selfE_eq (n : Nat) (u v : Nat → Bool) : selfE n u v = (w n (mask u v) : Int) := by
  unfold selfE w
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [sumN, cnt, ih, Int.natCast_add]
    congr 1
    unfold delta mask
    cases u n <;> cases v n <;> rfl

theorem coupE_eq (n : Nat) (hn : 1 ≤ n) (u v : Nat → Bool) :
    coupE n u v = 2 * (r n (mask u v) : Int) + 4 * (q n u (mask u v) : Int) := by
  unfold coupE r q
  obtain ⟨n, rfl⟩ : ∃ k, n = k + 1 := ⟨n - 1, by omega⟩
  simp only [Nat.add_sub_cancel]
  induction n with
  | zero =>
    simp only [sumN, cnt, rise, delta, mask]
    cases u 0 <;> cases v 0 <;> rfl
  | succ n ih =>
    have ih := ih (by omega)
    rw [cnt, sumN]
    rw [show cnt (n + 1) (opp u (mask u v))
      = cnt n (opp u (mask u v)) + (opp u (mask u v) n).toNat from rfl]
    have key : (delta u v (n + 1) - delta u v n) * (delta u v (n + 1) - delta u v n)
        + delta u v (n + 1) * delta u v (n + 1)
        = delta u v n * delta u v n + 2 * ((rise (mask u v) (n + 1)).toNat : Int)
          + 4 * ((opp u (mask u v) n).toNat : Int) := by
      have hz : (n + 1 == 0) = false := rfl
      simp only [delta, rise, opp, mask, hz, Nat.add_sub_cancel, Bool.false_or]
      cases u n <;> cases v n <;> cases u (n + 1) <;> cases v (n + 1) <;> rfl
    rw [Int.natCast_add, Int.natCast_add]
    omega

/-- **Energy identity.** `E_λ = w(m) + 2λ r(m) + 4λ q(u, m)`. -/
theorem energy_runs_opposite_exact (n : Nat) (hn : 1 ≤ n) (lam : Int) (u v : Nat → Bool) :
    E_lam n lam u v = (w n (mask u v) : Int) + 2 * lam * (r n (mask u v) : Int)
      + 4 * lam * (q n u (mask u v) : Int) := by
  unfold E_lam
  rw [selfE_eq, coupE_eq n hn, Int.mul_add]
  rw [Int.mul_left_comm lam 2, Int.mul_left_comm lam 4, Int.mul_assoc, Int.mul_assoc]
  omega

/-- The weighted form of the energy identity. -/
theorem energy_ab_runs (n : Nat) (hn : 1 ≤ n) (α β : Int) (u v : Nat → Bool) :
    E_ab n α β u v = α * (w n (mask u v) : Int)
      + β * (2 * (r n (mask u v) : Int) + 4 * (q n u (mask u v) : Int)) := by
  unfold E_ab; rw [selfE_eq, coupE_eq n hn]

/-! ### Miller delay -/

/-- Miller coefficient of wire `i`: `2 - d_i (d_{i-1} + d_{i+1})` with `d_{-1} = d_n = 0`.
The delay factor of the wire is `1 + λ * millerCoeff`. -/
def millerCoeff (n : Nat) (d : Nat → Int) (i : Nat) : Int :=
  2 - d i * ((if i = 0 then 0 else d (i - 1)) + (if i + 1 < n then d (i + 1) else 0))

theorem delta_mul_nonneg (u v : Nat → Bool) (j : Nat) (h : opp u (mask u v) j = false) :
    0 ≤ delta u v j * delta u v (j + 1) := by
  revert h
  simp only [opp, mask, delta]
  cases u j <;> cases v j <;> cases u (j + 1) <;> cases v (j + 1) <;> decide

/-- **Delay bound.** With no opposite adjacent transitions every switching wire has
Miller coefficient at most `2`. -/
theorem miller_delay_le_two_of_q_zero (n : Nat) (u v : Nat → Bool)
    (hq : q n u (mask u v) = 0) (i : Nat) (hi : i < n) (_hd : delta u v i ≠ 0) :
    millerCoeff n (delta u v) i ≤ 2 := by
  have hz := cnt_eq_zero_iff.1 hq
  unfold millerCoeff
  rw [Int.mul_add]
  have h1 : 0 ≤ delta u v i * (if i = 0 then 0 else delta u v (i - 1)) := by
    by_cases h : i = 0
    · rw [ite_eq_left h, Int.mul_zero]; exact Int.le_refl _
    · rw [ite_eq_right h, Int.mul_comm]
      have h2 := delta_mul_nonneg u v (i - 1) (hz (i - 1) (by omega))
      rwa [show i - 1 + 1 = i by omega] at h2
  have h2 : 0 ≤ delta u v i * (if i + 1 < n then delta u v (i + 1) else 0) := by
    by_cases h : i + 1 < n
    · rw [ite_eq_left h]; exact delta_mul_nonneg u v i (hz i (by omega))
    · rw [ite_eq_right h, Int.mul_zero]; exact Int.le_refl _
  omega

/-- The delay factor form: `1 + λ * coeff ≤ 1 + 2λ` for `λ ≥ 0`. -/
theorem miller_delay_factor_le (n : Nat) (lam : Int) (hlam : 0 ≤ lam) (u v : Nat → Bool)
    (hq : q n u (mask u v) = 0) (i : Nat) (hi : i < n) (hd : delta u v i ≠ 0) :
    1 + lam * millerCoeff n (delta u v) i ≤ 1 + 2 * lam := by
  have h := Int.mul_le_mul_of_nonneg_left (miller_delay_le_two_of_q_zero n u v hq i hi hd) hlam
  omega

/-! ### Strobe-relative windows and mask recovery -/

/-- **Relative window transition.** If the strobe wire `s` switches, the state seen relative
to the strobe wire moves by `a' = a xor m xor 1`, and its strobe entry is again `0`. -/
theorem relative_window_transition (n : Nat) (u v : Nat → Bool) (s : Nat) (_hs : s < n)
    (hm : mask u v s = true) :
    (v s ^^ v s) = false ∧
      ∀ i, i < n → (v i ^^ v s) = (((u i ^^ u s) ^^ mask u v i) ^^ true) := by
  refine ⟨Bool.xor_self _, fun i _ => ?_⟩
  revert hm
  unfold mask
  cases u i <;> cases v i <;> cases u s <;> cases v s <;> decide

/-- Wall bit between wires `j` and `j+1`. -/
def wall (u : Nat → Bool) (j : Nat) : Bool := u j ^^ u (j + 1)

/-- **Unique mask recovery.** Two masks that both flip the strobe and lead to the same
next walls are equal, so distinct next walls force distinct masks. -/
theorem unique_mask_of_walls_and_strobe (n : Nat) (u m₁ m₂ : Nat → Bool) (s : Nat) (hs : s < n)
    (h₁ : m₁ s = true) (h₂ : m₂ s = true)
    (hw : ∀ j, j < n - 1 → wall (flip u m₁) j = wall (flip u m₂) j) :
    ∀ i, i < n → m₁ i = m₂ i := by
  have step : ∀ j, j < n - 1 → (m₁ j = m₂ j ↔ m₁ (j + 1) = m₂ (j + 1)) := by
    intro j hj
    have h := hw j hj
    revert h
    unfold wall flip
    cases u j <;> cases u (j + 1) <;> cases m₁ j <;> cases m₂ j <;>
      cases m₁ (j + 1) <;> cases m₂ (j + 1) <;> decide
  have up : ∀ k, s + k < n → m₁ (s + k) = m₂ (s + k) := by
    intro k
    induction k with
    | zero => intro _; rw [Nat.add_zero, h₁, h₂]
    | succ k ih => intro hk; exact (step (s + k) (by omega)).1 (ih (by omega))
  have down : ∀ k, k ≤ s → m₁ (s - k) = m₂ (s - k) := by
    intro k
    induction k with
    | zero => intro _; rw [Nat.sub_zero, h₁, h₂]
    | succ k ih =>
      intro hk
      have h := ih (by omega)
      rw [show s - k = s - (k + 1) + 1 by omega] at h
      exact (step (s - (k + 1)) (by omega)).2 h
  intro i hi
  by_cases h : s ≤ i
  · have := up (i - s) (by omega)
    rwa [show s + (i - s) = i by omega] at this
  · have := down (s - i) (by omega)
    rwa [show s - (s - i) = i by omega] at this

/-! ### Masks as finite objects -/

/-- A transition mask on exactly `n` wires. -/
abbrev Mask (n : Nat) := Fin n → Bool

/-- Read a mask as a function on `Nat`, `false` outside the bus. -/
def Mask.ext {n : Nat} (m : Mask n) : Nat → Bool := fun i => if h : i < n then m ⟨i, h⟩ else false

theorem Mask.eq_of_ext {n : Nat} {m₁ m₂ : Mask n}
    (h : ∀ i, i < n → m₁.ext i = m₂.ext i) : m₁ = m₂ := by
  funext ⟨i, hi⟩
  have := h i hi
  unfold Mask.ext at this
  rwa [dite_eq_left hi, dite_eq_left hi] at this

theorem mask_flip (u m : Nat → Bool) : mask u (flip u m) = m := by
  funext i; unfold mask flip; cases u i <;> cases m i <;> rfl

/-- One-slot decoding for codebooks: distinct codewords that flip the strobe give
distinct next wall vectors. -/
theorem distinct_masks_distinct_walls (n : Nat) (u : Nat → Bool) (m₁ m₂ : Mask n) (s : Nat)
    (hs : s < n) (h₁ : m₁.ext s = true) (h₂ : m₂.ext s = true) (hne : m₁ ≠ m₂) :
    ¬ ∀ j, j < n - 1 → wall (flip u m₁.ext) j = wall (flip u m₂.ext) j :=
  fun hw => hne (Mask.eq_of_ext (unique_mask_of_walls_and_strobe n u _ _ s hs h₁ h₂ hw))

end InterconnectDoublePhase
