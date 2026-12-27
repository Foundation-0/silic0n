import InterconnectDoublePhase.Energy

/-
Pillar 1. A delay-insensitive codebook is an antichain of nonempty masks. One-run masks are
intervals, and incomparable intervals have different left ends, so an antichain on `n` wires
holds at most `n` one-run masks. This gives an energy floor for every such codebook.
No delay cap is assumed anywhere in this file.
-/
namespace InterconnectDoublePhase

/-- `m₁` is contained in `m₂`. -/
def maskSub {n : Nat} (m₁ m₂ : Mask n) : Prop :=
  ∀ i, i < n → m₁.ext i = true → m₂.ext i = true

/-- Delay-insensitive codebook: distinct nonempty masks, none contained in another. -/
structure Antichain (n : Nat) (C : List (Mask n)) : Prop where
  nodup : C.Nodup
  nonempty : ∀ m, m ∈ C → 1 ≤ w n m.ext
  anti : ∀ m₁, m₁ ∈ C → ∀ m₂, m₂ ∈ C → m₁ ≠ m₂ → ¬ maskSub m₁ m₂

/-- Smallest `i < n` with `p i = true`, or `n` if there is none. -/
def firstTrue : Nat → (Nat → Bool) → Nat
  | 0, _ => 0
  | n + 1, p => if firstTrue n p < n then firstTrue n p else if p n then n else n + 1

theorem firstTrue_le (n : Nat) (p : Nat → Bool) : firstTrue n p ≤ n := by
  induction n with
  | zero => exact Nat.le_refl _
  | succ n ih =>
    rw [firstTrue]
    by_cases h : firstTrue n p < n
    · rw [ite_eq_left h]; omega
    · rw [ite_eq_right h]
      by_cases h2 : p n = true
      · rw [ite_eq_left h2]; omega
      · rw [ite_eq_right h2]; exact Nat.le_refl _

theorem firstTrue_min (n : Nat) (p : Nat → Bool) : ∀ i, i < firstTrue n p → p i = false := by
  induction n with
  | zero => intro i hi; rw [firstTrue] at hi; omega
  | succ n ih =>
    intro i hi
    rw [firstTrue] at hi
    by_cases h : firstTrue n p < n
    · rw [ite_eq_left h] at hi; exact ih i hi
    · rw [ite_eq_right h] at hi
      have hle := firstTrue_le n p
      by_cases h2 : p n = true
      · rw [ite_eq_left h2] at hi; exact ih i (by omega)
      · rw [ite_eq_right h2] at hi
        by_cases hin : i = n
        · subst hin; exact Bool.eq_false_iff.2 h2
        · exact ih i (by omega)

theorem firstTrue_spec {n i : Nat} {p : Nat → Bool} (hi : i < n) (hp : p i = true) :
    firstTrue n p < n ∧ p (firstTrue n p) = true := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [firstTrue]
    by_cases h : firstTrue n p < n
    · rw [ite_eq_left h]
      refine ⟨by omega, ?_⟩
      by_cases h3 : p (firstTrue n p) = true
      · exact h3
      · by_cases hin : i < n
        · exact (ih hin).2
        · -- the recursive value below `n` is always a true position
          exact absurd (firstTrue_true n p h) h3
    · rw [ite_eq_right h]
      by_cases h2 : p n = true
      · rw [ite_eq_left h2]; exact ⟨by omega, h2⟩
      · by_cases hin : i = n
        · subst hin; exact absurd hp h2
        · exact absurd (ih (by omega)).1 h
where
  firstTrue_true (n : Nat) (p : Nat → Bool) (h : firstTrue n p < n) :
      p (firstTrue n p) = true := by
    induction n with
    | zero => omega
    | succ n ih =>
      rw [firstTrue] at h ⊢
      by_cases h1 : firstTrue n p < n
      · rw [ite_eq_left h1]; exact ih h1
      · rw [ite_eq_right h1] at h ⊢
        by_cases h2 : p n = true
        · rw [ite_eq_left h2]; exact h2
        · rw [ite_eq_right h2] at h; omega

/-- Leftmost switching wire of a mask. -/
def leftmost {n : Nat} (m : Mask n) : Nat := firstTrue n m.ext

theorem exists_of_cnt_pos {n : Nat} {p : Nat → Bool} (h : 1 ≤ cnt n p) :
    ∃ i, i < n ∧ p i = true := by
  induction n with
  | zero => exact absurd h (Nat.not_succ_le_zero 0)
  | succ n ih =>
    by_cases h2 : p n = true
    · exact ⟨n, Nat.lt_succ_self n, h2⟩
    · rw [cnt, Bool.eq_false_iff.2 h2] at h
      obtain ⟨i, hi, hp⟩ := ih h
      exact ⟨i, by omega, hp⟩

theorem rise_true {m : Nat → Bool} {i : Nat} (hi : m i = true)
    (h : i = 0 ∨ m (i - 1) = false) : rise m i = true := by
  unfold rise
  rw [hi]
  rcases h with h | h
  · subst h; rfl
  · rw [h]; cases (i == 0) <;> rfl

/-- Between a silent wire and a later switching wire some run starts. -/
theorem exists_rise {m : Nat → Bool} {t R : Nat} (htR : t < R) (ht : m t = false)
    (hR : m R = true) : ∃ i, t < i ∧ i ≤ R ∧ rise m i = true := by
  induction R with
  | zero => exact absurd htR (Nat.not_lt_zero _)
  | succ R ih =>
    by_cases h : m R = true
    · have hne : t ≠ R := fun e => by rw [e, h] at ht; exact nomatch ht
      obtain ⟨i, h1, h2, h3⟩ := ih (by omega) h
      exact ⟨i, h1, by omega, h3⟩
    · exact ⟨R + 1, htR, Nat.le_refl _, rise_true hR (Or.inr (Bool.eq_false_iff.2 h))⟩

theorem rise_first {n : Nat} {m : Nat → Bool} (h : m (firstTrue n m) = true) :
    rise m (firstTrue n m) = true := by
  refine rise_true h ?_
  by_cases h0 : firstTrue n m = 0
  · exact Or.inl h0
  · exact Or.inr (firstTrue_min n m _ (by omega))

/-- If a mask has one run, all wires from the leftmost switching wire up to any switching
wire switch. -/
theorem one_run_fill {n : Nat} {m : Nat → Bool} (h : r n m = 1) {i t : Nat} (hi : i < n)
    (hmi : m i = true) (hlt : firstTrue n m ≤ t) (hti : t ≤ i) : m t = true := by
  by_cases ht : m t = true
  · exact ht
  · have ht := Bool.eq_false_iff.2 ht
    have hs := firstTrue_spec hi hmi
    have hne : t ≠ i := fun e => by rw [e, hmi] at ht; exact nomatch ht
    obtain ⟨j, h1, h2, h3⟩ := exists_rise (show t < i by omega) ht hmi
    have h4 := two_le_cnt (n := n) (p := rise m) (i := firstTrue n m) (j := j)
      (by omega) hs.1 (by omega) (rise_first hs.2) h3
    unfold r at h
    omega

theorem w_pos_of_r_pos {n : Nat} {m : Nat → Bool} (h : 1 ≤ r n m) : 1 ≤ w n m := by
  obtain ⟨i, hi, hr⟩ := exists_of_cnt_pos h
  refine cnt_pos hi ?_
  revert hr; unfold rise; cases m i
  · intro h; exact nomatch h
  · intro _; rfl

theorem r_pos_of_w_pos {n : Nat} {m : Nat → Bool} (h : 1 ≤ w n m) : 1 ≤ r n m := by
  obtain ⟨i, hi, hm⟩ := exists_of_cnt_pos h
  have hs := firstTrue_spec hi hm
  exact cnt_pos hs.1 (rise_first hs.2)

theorem r_le_w (n : Nat) (m : Nat → Bool) : r n m ≤ w n m := by
  refine cnt_mono (fun i _ => ?_)
  unfold rise; cases m i
  · intro h; exact nomatch h
  · intro _; rfl

/-- **One run means one interval.** -/
theorem one_run_is_interval {n : Nat} (m : Mask n) (h : r n m.ext = 1) :
    ∃ L R, L ≤ R ∧ R < n ∧ ∀ i, m.ext i = true ↔ (L ≤ i ∧ i ≤ R) := by
  obtain ⟨i₀, hi₀, hm₀⟩ := exists_of_cnt_pos (w_pos_of_r_pos (Nat.le_of_eq h.symm))
  have hs := firstTrue_spec hi₀ hm₀
  -- the last switching wire, found by reading the mask backwards
  have hrev : (fun j => m.ext (n - 1 - j)) (n - 1 - i₀) = true := by
    show m.ext (n - 1 - (n - 1 - i₀)) = true
    rw [show n - 1 - (n - 1 - i₀) = i₀ by omega]; exact hm₀
  have hs' := firstTrue_spec (n := n) (i := n - 1 - i₀)
    (p := fun j => m.ext (n - 1 - j)) (by omega) hrev
  have hmin := firstTrue_min n (fun j => m.ext (n - 1 - j))
  generalize firstTrue n (fun j => m.ext (n - 1 - j)) = R' at hs' hmin
  have hupper : ∀ i, m.ext i = true → i ≤ n - 1 - R' := by
    intro i hi
    have hin : i < n := by
      by_cases hin : i < n
      · exact hin
      · unfold Mask.ext at hi; rw [dite_eq_right hin] at hi; exact nomatch hi
    by_cases hc : i ≤ n - 1 - R'
    · exact hc
    · have h2 := hmin (n - 1 - i) (by omega)
      have h2 : m.ext (n - 1 - (n - 1 - i)) = false := h2
      rw [show n - 1 - (n - 1 - i) = i by omega, hi] at h2
      exact nomatch h2
  refine ⟨firstTrue n m.ext, n - 1 - R', hupper _ hs.2, by omega, fun i => ⟨fun hi => ⟨?_, hupper i hi⟩,
    fun hi => one_run_fill h (by omega) hs'.2 hi.1 hi.2⟩⟩
  by_cases hc : firstTrue n m.ext ≤ i
  · exact hc
  · have := firstTrue_min n m.ext i (by omega)
    rw [hi] at this; exact nomatch this

/-- Two one-run masks with the same left end are nested. -/
theorem one_run_nested {n : Nat} (m₁ m₂ : Mask n) (h₁ : r n m₁.ext = 1) (h₂ : r n m₂.ext = 1)
    (hl : leftmost m₁ = leftmost m₂) : maskSub m₁ m₂ ∨ maskSub m₂ m₁ := by
  obtain ⟨L₁, R₁, hLR₁, hR₁, H₁⟩ := one_run_is_interval m₁ h₁
  obtain ⟨L₂, R₂, hLR₂, hR₂, H₂⟩ := one_run_is_interval m₂ h₂
  have hL : ∀ (m : Mask n) (L R : Nat), L ≤ R → R < n → (∀ i, m.ext i = true ↔ (L ≤ i ∧ i ≤ R)) →
      leftmost m = L := by
    intro m L R hLR hR H
    have hs := firstTrue_spec (n := n) (i := L) (p := m.ext) (by omega) ((H L).2 ⟨Nat.le_refl _, hLR⟩)
    have h1 := ((H _).1 hs.2).1
    have h2 := firstTrue_min n m.ext L
    unfold leftmost
    by_cases hc : L < firstTrue n m.ext
    · have h3 := h2 hc
      rw [(H L).2 ⟨Nat.le_refl _, hLR⟩] at h3; exact nomatch h3
    · omega
  rw [hL m₁ L₁ R₁ hLR₁ hR₁ H₁, hL m₂ L₂ R₂ hLR₂ hR₂ H₂] at hl
  by_cases hR : R₁ ≤ R₂
  · left; intro i _ hi
    have := (H₁ i).1 hi
    exact (H₂ i).2 ⟨by omega, by omega⟩
  · right; intro i _ hi
    have := (H₂ i).1 hi
    exact (H₁ i).2 ⟨by omega, by omega⟩

/-- **Distinct left ends.** Incomparable one-run masks start at different wires. -/
theorem interval_antichain_left_injective {n : Nat} (m₁ m₂ : Mask n) (_hne : m₁ ≠ m₂)
    (h₁ : r n m₁.ext = 1) (h₂ : r n m₂.ext = 1)
    (hs₁ : ¬ maskSub m₁ m₂) (hs₂ : ¬ maskSub m₂ m₁) : leftmost m₁ ≠ leftmost m₂ :=
  fun hl => (one_run_nested m₁ m₂ h₁ h₂ hl).elim hs₁ hs₂

theorem r_eq_one_of_w_eq_one {n : Nat} {m : Nat → Bool} (h : w n m = 1) : r n m = 1 := by
  have h1 := r_le_w n m
  have h2 := r_pos_of_w_pos (n := n) (m := m) (Nat.le_of_eq h.symm)
  omega

theorem mask_eq_decidable {n : Nat} (m₁ m₂ : Mask n) : m₁ = m₂ ∨ m₁ ≠ m₂ :=
  if h : (List.finRange n).all (fun i => m₁ i == m₂ i) = true then
    Or.inl (funext fun i => eq_of_beq (List.all_eq_true.1 h i (List.mem_finRange i)))
  else Or.inr fun e => h (List.all_eq_true.2 fun i _ => by rw [e]; exact beq_self_eq_true _)

/-- **At most `n` one-run words** and at most `n` weight-one words in an antichain. -/
theorem antichain_at_most_n_one_run {n : Nat} {C : List (Mask n)} (hC : Antichain n C) :
    (C.filter (fun m => r n m.ext == 1)).length ≤ n ∧
    (C.filter (fun m => w n m.ext == 1)).length ≤ n := by
  have key : ∀ p : Mask n → Bool, (∀ m, p m = true → r n m.ext = 1) → (C.filter p).length ≤ n := by
    intro p hp
    have h := length_le_of_inj (leftmost (n := n)) (C.filter p) (List.range n)
      (nodup_filter _ hC.nodup) ?_ ?_
    · rwa [List.length_range] at h
    · intro a ha b hb hab
      have ha' := List.mem_filter.1 ha
      have hb' := List.mem_filter.1 hb
      rcases mask_eq_decidable a b with h | h
      · exact h
      · exact absurd hab (interval_antichain_left_injective a b h (hp a ha'.2) (hp b hb'.2)
          (hC.anti a ha'.1 b hb'.1 h) (hC.anti b hb'.1 a ha'.1 (Ne.symm h)))
    · intro a ha
      have ha' := List.mem_filter.1 ha
      obtain ⟨i, hi, hm⟩ := exists_of_cnt_pos (hC.nonempty a ha'.1)
      exact List.mem_range.2 (firstTrue_spec hi hm).1
  exact ⟨key _ (fun m h => nat_of_beq h), key _ (fun m h => r_eq_one_of_w_eq_one (nat_of_beq h))⟩

/-- If all values are at least one, the sum is at least twice the length minus the
number of ones. -/
theorem two_mul_length_le {α : Type _} (f : α → Nat) (C : List α) (h : ∀ m, m ∈ C → 1 ≤ f m) :
    2 * (C.length : Int) ≤ lsum (fun m => (f m : Int)) C
      + ((C.filter (fun m => f m == 1)).length : Int) := by
  induction C with
  | nil => exact Int.le_refl 0
  | cons x C ih =>
    have ih := ih (fun m hm => h m (List.mem_cons_of_mem _ hm))
    have hx := h x (List.mem_cons_self ..)
    rw [lsum_cons, List.length_cons]
    by_cases h1 : (f x == 1) = true
    · rw [List.filter_cons_of_pos (p := fun m => f m == 1) h1, List.length_cons]
      have := nat_of_beq h1
      clear h1
      omega
    · rw [List.filter_cons_of_neg (p := fun m => f m == 1) h1]
      have h2 : f x ≠ 1 := fun e => h1 (nat_beq e)
      clear h1
      omega

/-- Weighted energy floor, covering rational `λ = β / α`. -/
theorem universal_di_energy_floor_ab (n : Nat) (hn : 1 ≤ n) (α β : Int) (hα : 0 ≤ α) (hβ : 0 ≤ β)
    (u : Nat → Bool) (C : List (Mask n)) (hC : Antichain n C) :
    (2 * (C.length : Int) - n) * (α + 2 * β) ≤ lsum (fun m => E_ab n α β u (flip u m.ext)) C := by
  have hcount := antichain_at_most_n_one_run hC
  have hW := two_mul_length_le (fun m : Mask n => w n m.ext) C hC.nonempty
  have hR := two_mul_length_le (fun m : Mask n => r n m.ext) C
    (fun m hm => r_pos_of_w_pos (hC.nonempty m hm))
  have h1 : lsum (fun m : Mask n => α * (w n m.ext : Int) + 2 * β * (r n m.ext : Int)) C
      ≤ lsum (fun m => E_ab n α β u (flip u m.ext)) C := by
    refine lsum_le (fun m _ => ?_)
    rw [energy_ab_runs n hn, mask_flip, Int.mul_add, ← Int.mul_assoc β 2, Int.mul_comm β 2]
    have h4 : 0 ≤ β * (4 * (q n u m.ext : Int)) := Int.mul_nonneg hβ (by omega)
    omega
  rw [lsum_add, lsum_mul, lsum_mul] at h1
  have h2 := Int.mul_le_mul_of_nonneg_left
    (show 2 * (C.length : Int) - n ≤ lsum (fun m : Mask n => (w n m.ext : Int)) C by omega) hα
  have h3 := Int.mul_le_mul_of_nonneg_left
    (show 2 * (C.length : Int) - n ≤ lsum (fun m : Mask n => (r n m.ext : Int)) C by omega)
    (show 0 ≤ 2 * β by omega)
  rw [Int.mul_add, Int.mul_comm _ α, Int.mul_comm _ (2 * β)]
  omega

/-- **Universal delay-insensitive energy floor**, with no delay constraint. -/
theorem universal_di_energy_floor (n : Nat) (hn : 1 ≤ n) (lam : Int) (hlam : 0 ≤ lam)
    (u : Nat → Bool) (C : List (Mask n)) (M : Nat) (hM : C.length = M) (_hMn : n ≤ M)
    (hC : Antichain n C) :
    (2 * (M : Int) - n) * (1 + 2 * lam) ≤ lsum (fun m => E_lam n lam u (flip u m.ext)) C := by
  have h := universal_di_energy_floor_ab n hn 1 lam (by decide) hlam u C hC
  rw [hM] at h
  rwa [lsum_congr (fun m _ => E_ab_one n lam u (flip u m.ext))] at h

/-- **The floor for 33 wires and 256 messages**: `479 + 958 λ`. -/
theorem universal_di_energy_floor_33_256 (lam : Int) (hlam : 0 ≤ lam) (u : Nat → Bool)
    (C : List (Mask 33)) (hM : C.length = 256) (hC : Antichain 33 C) :
    479 + 958 * lam ≤ lsum (fun m => E_lam 33 lam u (flip u m.ext)) C := by
  have h := universal_di_energy_floor 33 (by decide) lam hlam u C 256 hM (by decide) hC
  omega

end InterconnectDoublePhase
