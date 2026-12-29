import InterconnectDoublePhase.Energy

/-
Pillar 2. Phase I lower bounds.

* `threshold_dual_le_subset_sum`: a lower bound for any `M`-subset that needs no sorting.
* `bellman_lower_telescopes_history`: a one-step bound holds over any horizon for any
  history-dependent encoder.
* `ext_dp_eq_binomial_upto_32`: two independent counts of the wires outside the window agree.
* `verifyPhase1Window_sound`: the executable window checker is sound for the full
  `n`-wire energy, over all `2^(n-1)` masks that flip the strobe.
-/
namespace InterconnectDoublePhase

/-! ### Threshold dual -/

/-- `max 0 x`. -/
def pos (x : Int) : Int := max 0 x

theorem pos_nonneg (x : Int) : 0 ≤ pos x := Int.le_max_left ..
theorem le_pos (x : Int) : x ≤ pos x := Int.le_max_right ..
theorem pos_mono {x y : Int} (h : x ≤ y) : pos x ≤ pos y :=
  Int.max_le.2 ⟨Int.le_max_left .., Int.le_trans h (Int.le_max_right ..)⟩
theorem pos_of_nonneg {x : Int} (h : 0 ≤ x) : pos x = x := Int.max_eq_right h
theorem pos_of_nonpos {x : Int} (h : x ≤ 0) : pos x = 0 := Int.max_eq_left h

/-- **Threshold dual.** For every threshold `τ` and every duplicate-free `S ⊆ U` of size `M`,
`M τ - Σ_{x ∈ U} max 0 (τ - c x) ≤ Σ_{x ∈ S} c x`. (`U` itself may even have repeats.) -/
theorem threshold_dual_le_subset_sum {α : Type _} (U S : List α) (c : α → Int) (tau : Int)
    (M : Nat) (hS : S.Nodup) (hsub : ∀ x, x ∈ S → x ∈ U) (hM : S.length = M) :
    (M : Int) * tau - lsum (fun x => pos (tau - c x)) U ≤ lsum c S := by
  have h1 := lsum_le_of_inj (fun x => pos (tau - c x)) (fun x => x) S U hS
    (fun _ _ _ _ h => h) hsub (fun _ => pos_nonneg _)
  have h2 : lsum (fun _ => tau) S ≤ lsum (fun x => c x + pos (tau - c x)) S :=
    lsum_le (fun x _ => by have := le_pos (tau - c x); omega)
  rw [lsum_const, lsum_add, hM] at h2
  omega

/-- Number of entries of a list of integers equal to `z`. -/
def countZ (z : Int) (l : List Int) : Nat := (l.filter (fun y => decide (y = z))).length

/-- Number of elements a histogram assigns to cost `z`. -/
def histCount (z : Int) : List (Int × Nat) → Nat
  | [] => 0
  | e :: h => (if e.1 = z then e.2 else 0) + histCount z h

/-- The histogram counts the elements of `U` correctly at every cost. -/
def HistFaithful {α : Type _} (hist : List (Int × Nat)) (U : List α) (c : α → Int) : Prop :=
  ∀ z, histCount z hist = countZ z (U.map c)

/-- Weighted sum over a histogram: `Σ cnt * g cost`. -/
def wsum {κ : Type _} (g : κ → Int) (l : List (κ × Nat)) : Int :=
  lsum (fun e => (e.2 : Int) * g e.1) l

theorem countZ_append (z : Int) (a b : List Int) : countZ z (a ++ b) = countZ z a + countZ z b := by
  unfold countZ; rw [List.filter_append, List.length_append]

theorem countZ_cons (z y : Int) (l : List Int) :
    countZ z (y :: l) = (if y = z then 1 else 0) + countZ z l := by
  unfold countZ
  by_cases h : y = z
  · rw [List.filter_cons_of_pos (p := fun y => decide (y = z)) (decide_eq_true h), ite_eq_left h, List.length_cons, Nat.add_comm]
  · rw [List.filter_cons_of_neg (p := fun y => decide (y = z)) (fun e => h (of_decide_eq_true e)), ite_eq_right h, Nat.zero_add]

theorem lsum_eq_of_countZ (g : Int → Int) : ∀ (a b : List Int),
    (∀ z, countZ z a = countZ z b) → lsum g a = lsum g b
  | [], [], _ => rfl
  | [], y :: b, h => by
    have h1 := h y
    rw [countZ_cons, ite_eq_left rfl] at h1
    have h2 : countZ y [] = 0 := rfl
    omega
  | x :: a, b, h => by
    have h1 := h x
    rw [countZ_cons, ite_eq_left rfl] at h1
    have hmem : x ∈ b := by
      cases hb : b.filter (fun y => decide (y = x)) with
      | nil => unfold countZ at h1; rw [hb, List.length_nil] at h1; exact absurd h1 (by omega)
      | cons y l =>
        have hy : y ∈ b.filter (fun y => decide (y = x)) := by rw [hb]; exact List.mem_cons_self ..
        have hy' := List.mem_filter.1 hy
        exact of_decide_eq_true hy'.2 ▸ hy'.1
    obtain ⟨s, t, rfl⟩ := List.append_of_mem hmem
    have ih := lsum_eq_of_countZ g a (s ++ t) (fun z => by
      have h2 := h z
      rw [countZ_cons, countZ_append, countZ_cons] at h2
      rw [countZ_append]; omega)
    rw [lsum_append] at ih
    rw [lsum_cons, lsum_append, lsum_cons]
    omega

theorem countZ_replicate (z y : Int) (k : Nat) :
    countZ z (List.replicate k y) = if y = z then k else 0 := by
  induction k with
  | zero => split <;> rfl
  | succ k ih =>
    rw [List.replicate_succ, countZ_cons, ih]
    by_cases h : y = z
    · rw [ite_eq_left h, ite_eq_left h, ite_eq_left h]; omega
    · rw [ite_eq_right h, ite_eq_right h, ite_eq_right h]

/-- A faithful histogram computes every sum over `U` that depends on the cost alone. -/
theorem HistFaithful.sum_eq {α : Type _} {hist : List (Int × Nat)} {U : List α} {c : α → Int}
    (h : HistFaithful hist U c) (g : Int → Int) : lsum (fun x => g (c x)) U = wsum g hist := by
  rw [← lsum_map g c U,
    lsum_eq_of_countZ g (U.map c) (hist.flatMap (fun e => List.replicate e.2 e.1)) ?_]
  · rw [lsum_flatMap]
    unfold wsum
    refine lsum_congr (fun e _ => ?_)
    generalize e.2 = k
    induction k with
    | zero => simp
    | succ k ih =>
      rw [List.replicate_succ, lsum_cons, ih, Int.natCast_add, Int.add_mul]
      omega
  · intro z
    rw [← h z]
    clear h
    induction hist with
    | nil => rfl
    | cons e l ih => rw [List.flatMap_cons, countZ_append, countZ_replicate, histCount, ih]

/-- **Threshold dual, histogram form.** -/
theorem threshold_dual_le_subset_sum_hist {α : Type _} (U S : List α) (c : α → Int) (tau : Int)
    (M : Nat) (hist : List (Int × Nat)) (hhist : HistFaithful hist U c)
    (hS : S.Nodup) (hsub : ∀ x, x ∈ S → x ∈ U) (hM : S.length = M) :
    (M : Int) * tau - lsum (fun e => (e.2 : Int) * pos (tau - e.1)) hist ≤ lsum c S := by
  have h := threshold_dual_le_subset_sum U S c tau M hS hsub hM
  rw [hhist.sum_eq (fun z => pos (tau - z))] at h
  exact h

/-! ### Telescoping over causal, history-dependent encoders -/

section telescope
variable {σ α : Type _} {M : Nat}

/-- All `M^T` message sequences of length `T`. -/
def msgSeqs (M : Nat) : Nat → List (List (Fin M))
  | 0 => [[]]
  | T + 1 => (List.finRange M).flatMap (fun m => (msgSeqs M T).map (fun ms => m :: ms))

/-- Total cost of sending the messages `ms`, starting in state `a` with past messages `hist`.
The codeword sent at each step may depend on the whole history. -/
def pathCost (enc : List (Fin M) → Fin M → α) (step : σ → α → σ) (cost : σ → α → Int) :
    List (Fin M) → σ → List (Fin M) → Int
  | _, _, [] => 0
  | hist, a, m :: ms =>
    cost a (enc hist m) + pathCost enc step cost (hist ++ [m]) (step a (enc hist m)) ms

/-- State reached after sending `ms`. -/
def pathState (enc : List (Fin M) → Fin M → α) (step : σ → α → σ) :
    List (Fin M) → σ → List (Fin M) → σ
  | _, a, [] => a
  | hist, a, m :: ms => pathState enc step (hist ++ [m]) (step a (enc hist m)) ms

/-- `T`-step cost summed over all `M^T` message sequences. -/
def totalCost (enc : List (Fin M) → Fin M → α) (step : σ → α → σ) (cost : σ → α → Int)
    (hist : List (Fin M)) (a : σ) (T : Nat) : Int :=
  lsum (pathCost enc step cost hist a) (msgSeqs M T)

theorem msgSeqs_length (M T : Nat) : ((msgSeqs M T).length : Int) = (M : Int) ^ T := by
  induction T with
  | zero => rfl
  | succ T ih =>
    have h : ∀ l : List (Fin M), ((l.flatMap (fun m => (msgSeqs M T).map (fun ms => m :: ms))).length : Int)
        = (l.length : Int) * (M : Int) ^ T := by
      intro l
      induction l with
      | nil => simp
      | cons x l ihl =>
        rw [List.flatMap_cons, List.length_append, Int.natCast_add, ihl, List.length_map, ih,
          List.length_cons, Int.natCast_add, Int.add_mul]
        omega
    rw [msgSeqs, h, List.length_finRange, Int.pow_succ, Int.mul_comm]

theorem totalCost_succ (enc : List (Fin M) → Fin M → α) (step : σ → α → σ) (cost : σ → α → Int)
    (hist : List (Fin M)) (a : σ) (T : Nat) :
    totalCost enc step cost hist a (T + 1) =
      lsum (fun m => (M : Int) ^ T * cost a (enc hist m)
        + totalCost enc step cost (hist ++ [m]) (step a (enc hist m)) T) (List.finRange M) := by
  unfold totalCost
  rw [msgSeqs, lsum_flatMap]
  refine lsum_congr (fun m _ => ?_)
  rw [lsum_map]
  simp only [pathCost]
  rw [lsum_add, lsum_const, msgSeqs_length]

/-- `stepCount M T = T * M^(T-1)`, by recursion. -/
def stepCount (M : Nat) : Nat → Int
  | 0 => 0
  | T + 1 => (M : Int) ^ T + (M : Int) * stepCount M T

theorem stepCount_eq (M T : Nat) : stepCount M T = (T : Int) * (M : Int) ^ (T - 1) := by
  induction T with
  | zero => simp [stepCount]
  | succ T ih =>
    rw [stepCount, ih, Nat.add_sub_cancel]
    cases T with
    | zero => simp
    | succ T =>
      rw [Nat.add_sub_cancel, Int.natCast_add (T + 1) 1, Int.add_mul (((T + 1 : Nat)) : Int),
        Int.mul_left_comm, Int.mul_comm (M : Int), ← Int.pow_succ]
      show _ + _ * (M : Int) ^ (T + 1) = _
      omega

theorem pow_nonneg' (M T : Nat) : 0 ≤ (M : Int) ^ T := by
  induction T with
  | zero => exact Int.le_of_lt Int.one_pos
  | succ T ih => rw [Int.pow_succ]; exact Int.mul_nonneg ih (Int.natCast_nonneg M)

theorem stepCount_nonneg (M T : Nat) : 0 ≤ stepCount M T := by
  rw [stepCount_eq]; exact Int.mul_nonneg (Int.natCast_nonneg T) (pow_nonneg' M _)

theorem telescope_core (enc : List (Fin M) → Fin M → α) (step : σ → α → σ) (cost : σ → α → Int)
    (Legal : σ → (Fin M → α) → Prop) (H : σ → Int) (B L hi : Int) (hhi : ∀ a, H a ≤ hi)
    (hstep : ∀ a c, Legal a c →
      L ≤ lsum (fun m => B * cost a (c m) + H (step a (c m)) - H a) (List.finRange M)) :
    ∀ (T : Nat) (hist : List (Fin M)) (a : σ),
      (∀ h', Legal (pathState enc step hist a h') (enc (hist ++ h'))) →
      stepCount M T * L + (M : Int) ^ T * (H a - hi) ≤ B * totalCost enc step cost hist a T := by
  intro T
  induction T with
  | zero =>
    intro hist a _
    have := hhi a
    simp only [stepCount, totalCost, msgSeqs, pathCost, lsum_cons, lsum_nil, Int.pow_zero]
    omega
  | succ T ih =>
    intro hist a hleg
    rw [totalCost_succ, ← lsum_mul]
    have h0 := hleg []
    rw [List.append_nil] at h0
    have h1 := hstep a (enc hist) h0
    have h2 : lsum (fun m => (M : Int) ^ T * (B * cost a (enc hist m) + H (step a (enc hist m)) - H a)
          + (stepCount M T * L + (M : Int) ^ T * (H a - hi))) (List.finRange M)
        ≤ lsum (fun m => B * ((M : Int) ^ T * cost a (enc hist m)
          + totalCost enc step cost (hist ++ [m]) (step a (enc hist m)) T)) (List.finRange M) := by
      refine lsum_le (fun m _ => ?_)
      have h3 := ih (hist ++ [m]) (step a (enc hist m)) (fun h' => by
        have := hleg (m :: h')
        rwa [show hist ++ m :: h' = hist ++ [m] ++ h' by rw [List.append_assoc]; rfl] at this)
      rw [Int.mul_add B, Int.mul_left_comm B, Int.mul_sub, Int.mul_add, Int.mul_sub]
      rw [Int.mul_sub] at h3
      omega
    refine Int.le_trans ?_ h2
    rw [lsum_add, lsum_mul, lsum_const, List.length_finRange]
    have h4 := Int.mul_le_mul_of_nonneg_left h1 (pow_nonneg' M T)
    rw [stepCount, Int.pow_succ, Int.add_mul, Int.mul_add (M : Int), Int.mul_assoc (M : Int),
      Int.mul_comm ((M : Int) ^ T) M, Int.mul_assoc (M : Int)]
    omega

/-- General telescoping lower bound on any state type, with an explicit span bound. -/
theorem bellman_lower_telescopes (enc : List (Fin M) → Fin M → α) (step : σ → α → σ)
    (cost : σ → α → Int) (Legal : σ → (Fin M → α) → Prop) (H : σ → Int) (B L sp : Int)
    (hsp : ∀ a b, H a - H b ≤ sp)
    (hstep : ∀ a c, Legal a c →
      L ≤ lsum (fun m => B * cost a (c m) + H (step a (c m)) - H a) (List.finRange M))
    (a₀ : σ) (hleg : ∀ h, Legal (pathState enc step [] a₀ h) (enc h)) (T : Nat) :
    (T : Int) * (M : Int) ^ (T - 1) * L - (M : Int) ^ T * sp
      ≤ B * totalCost enc step cost [] a₀ T := by
  have h := telescope_core enc step cost Legal H B L (H a₀ + sp)
    (fun a => by have := hsp a a₀; omega) hstep T [] a₀ hleg
  rw [stepCount_eq, show H a₀ - (H a₀ + sp) = -sp by omega, Int.mul_neg] at h
  omega

/-- Largest entry of a list of integers, at least `0`. -/
def lmax : List Int → Int
  | [] => 0
  | x :: l => max x (lmax l)

theorem le_lmax {x : Int} {l : List Int} (h : x ∈ l) : x ≤ lmax l := by
  induction l with
  | nil => exact nomatch h
  | cons y l ih =>
    rcases List.mem_cons.1 h with h | h
    · subst h; exact Int.le_max_left ..
    · exact Int.le_trans (ih h) (Int.le_max_right ..)

/-- `span H = max H - min H`, written as the largest difference of two values. -/
def span {S : Nat} (H : Fin S → Int) : Int :=
  lmax ((List.finRange S).flatMap (fun a => (List.finRange S).map (fun b => H a - H b)))

theorem sub_le_span {S : Nat} (H : Fin S → Int) (a b : Fin S) : H a - H b ≤ span H :=
  le_lmax (List.mem_flatMap.2 ⟨a, List.mem_finRange a,
    List.mem_map.2 ⟨b, List.mem_finRange b, rfl⟩⟩)

/-- **Lower telescoping.** If every legal `M`-codebook at every state satisfies the one-step
bound, then any causal history-dependent encoder pays at least
`T M^(T-1) L_num - M^T span H` in total (times `B`) over all `M^T` message sequences.
`c : Fin M → α` lists the codewords of one codebook; `Legal` can demand that they differ. -/
theorem bellman_lower_telescopes_history {S : Nat} (step : Fin S → α → Fin S)
    (cost : Fin S → α → Int) (Legal : Fin S → (Fin M → α) → Prop) (H : Fin S → Int)
    (B L_num : Int) (_hB : 0 < B)
    (hstep : ∀ a c, Legal a c →
      L_num ≤ lsum (fun m => B * cost a (c m) + H (step a (c m)) - H a) (List.finRange M))
    (enc : List (Fin M) → Fin M → α) (a₀ : Fin S)
    (hleg : ∀ h, Legal (pathState enc step [] a₀ h) (enc h)) (T : Nat) (_hT : 1 ≤ T) :
    (T : Int) * (M : Int) ^ (T - 1) * L_num - (M : Int) ^ T * span H
      ≤ B * totalCost enc step cost [] a₀ T :=
  bellman_lower_telescopes enc step cost Legal H B L_num (span H) (sub_le_span H) hstep a₀ hleg T

end telescope

/-! ### Wires outside the window: two independent counts -/

/-- Merge two histograms sorted by `lt`, adding the counts of equal keys. -/
@[specialize] def mergeIns {κ : Type _} (lt : κ → κ → Bool) (k : κ) (c : Nat)
    (rest : List (κ × Nat) → List (κ × Nat)) : List (κ × Nat) → List (κ × Nat)
  | [] => (k, c) :: rest []
  | e :: l =>
    if lt k e.1 then (k, c) :: rest (e :: l)
    else if lt e.1 k then e :: mergeIns lt k c rest l
    else (k, c + e.2) :: rest l

@[specialize] def merge {κ : Type _} (lt : κ → κ → Bool) :
    List (κ × Nat) → List (κ × Nat) → List (κ × Nat)
  | [] => fun l => l
  | e :: l₁ => mergeIns lt e.1 e.2 (merge lt l₁)

theorem wsum_cons {κ : Type _} (g : κ → Int) (e : κ × Nat) (l : List (κ × Nat)) :
    wsum g (e :: l) = (e.2 : Int) * g e.1 + wsum g l := rfl

theorem wsum_append {κ : Type _} (g : κ → Int) (l₁ l₂ : List (κ × Nat)) :
    wsum g (l₁ ++ l₂) = wsum g l₁ + wsum g l₂ := lsum_append _ _ _

/-- Merging changes no weighted sum, provided keys that compare neither way are equal. -/
theorem wsum_merge {κ : Type _} (lt : κ → κ → Bool)
    (htri : ∀ a b, lt a b = false → lt b a = false → a = b) (g : κ → Int) :
    ∀ l₁ l₂, wsum g (merge lt l₁ l₂) = wsum g l₁ + wsum g l₂ := by
  intro l₁
  induction l₁ with
  | nil => intro l₂; exact (Int.zero_add _).symm
  | cons e l₁ ih =>
    intro l₂
    rw [merge, wsum_cons]
    induction l₂ with
    | nil => rw [mergeIns, wsum_cons, ih]; dsimp only; omega
    | cons f l₂ ih₂ =>
      rw [mergeIns]
      cases h1 : lt e.1 f.1
      · cases h2 : lt f.1 e.1
        · rw [ite_eq_right Bool.false_ne_true, ite_eq_right Bool.false_ne_true,
            wsum_cons, wsum_cons, ih, ← htri _ _ h1 h2, Int.natCast_add, Int.add_mul]
          dsimp only; omega
        · rw [ite_eq_right Bool.false_ne_true, ite_eq_left rfl, wsum_cons, wsum_cons, ih₂]
          omega
      · rw [ite_eq_left rfl, wsum_cons, ih]; dsimp only; omega

/-- Lexicographic order on `(weight, runs)`. -/
def ltWR (a b : Nat × Nat) : Bool := Nat.blt a.1 b.1 || (Nat.beq a.1 b.1 && Nat.blt a.2 b.2)

theorem ltWR_tri (a b : Nat × Nat) (h₁ : ltWR a b = false) (h₂ : ltWR b a = false) : a = b := by
  have conv : ∀ x y : Nat × Nat, ltWR x y = false → ¬ x.1 < y.1 ∧ (x.1 = y.1 → ¬ x.2 < y.2) := by
    intro x y h
    unfold ltWR at h
    refine ⟨fun hlt => ?_, fun he hlt => ?_⟩
    · rw [show Nat.blt x.1 y.1 = true from Nat.ble_eq_true_of_le hlt] at h; exact nomatch h
    · rw [show Nat.blt x.2 y.2 = true from Nat.ble_eq_true_of_le hlt, he, Nat.beq_refl] at h
      cases hb : Nat.blt y.1 y.1 <;> rw [hb] at h <;> exact nomatch h
  have h₁ := conv a b h₁
  have h₂ := conv b a h₂
  have e1 : a.1 = b.1 := by have := h₁.1; have := h₂.1; omega
  have e2 : a.2 = b.2 := by have := h₁.2 e1; have := h₂.2 e1.symm; omega
  exact Prod.ext e1 e2

/-- One transfer-matrix step. The pair holds the `(weight, runs)` histograms of strings
whose newest bit is `0` and `1`. -/
def extStep (d : List ((Nat × Nat) × Nat) × List ((Nat × Nat) × Nat)) :
    List ((Nat × Nat) × Nat) × List ((Nat × Nat) × Nat) :=
  (merge ltWR d.1 d.2,
   merge ltWR (d.2.map (fun e => ((e.1.1 + 1, e.1.2), e.2)))
     (d.1.map (fun e => ((e.1.1 + 1, e.1.2 + 1), e.2))))

def extTab : Nat → List ((Nat × Nat) × Nat) × List ((Nat × Nat) × Nat)
  | 0 => ([((0, 0), 1)], [])
  | L + 1 => extStep (extTab L)

/-- **Oracle A**: bit-by-bit transfer-matrix count of `L`-bit strings by
(newest bit, weight, runs). -/
def extDP (L : Nat) : List ((Bool × Nat × Nat) × Nat) :=
  (extTab L).1.map (fun e => ((false, e.1), e.2)) ++ (extTab L).2.map (fun e => ((true, e.1), e.2))

/-- Binomial coefficient by Pascal's rule. -/
def choose : Nat → Nat → Nat
  | _, 0 => 1
  | 0, _ + 1 => 0
  | n + 1, k + 1 => choose n k + choose n (k + 1)

def fact : Nat → Nat
  | 0 => 1
  | n + 1 => (n + 1) * fact n

/-- Binomial coefficient by factorials; fast to evaluate. -/
def chooseF (n k : Nat) : Nat := if Nat.ble k n then fact n / (fact k * fact (n - k)) else 0

/-- **Oracle B**: stars and bars. A string of length `L` with weight `w ≥ 1`, `r` runs and
newest bit `b` is counted by `C(w-1, r-1) * C(L-w, r-b)`. Zero counts are left out. -/
def extBinom (L : Nat) : List ((Bool × Nat × Nat) × Nat) :=
  let part := fun (b : Bool) =>
    (List.range L).flatMap (fun w' => (List.range (w' + 1)).filterMap (fun r' =>
      let c := chooseF w' r' * chooseF (L - (w' + 1)) (r' + 1 - b.toNat)
      if Nat.beq c 0 then none else some ((b, w' + 1, r' + 1), c)))
  ((false, 0, 0), 1) :: part false ++ part true

/-- Total number of strings counted by a histogram. -/
def extTotal (l : List ((Bool × Nat × Nat) × Nat)) : Nat := l.foldl (fun s e => s + e.2) 0

/-- Equality test for histograms. -/
def extBeq : List ((Bool × Nat × Nat) × Nat) → List ((Bool × Nat × Nat) × Nat) → Bool
  | [], [] => true
  | ((b, x, y), c) :: l, ((b', x', y'), c') :: l' =>
    (b == b' && Nat.beq x x' && Nat.beq y y' && Nat.beq c c') && extBeq l l'
  | _, _ => false

theorem and_true' {a b : Bool} (h : (a && b) = true) : a = true ∧ b = true := by
  revert h; cases a <;> cases b <;> decide

theorem extBeq_eq : ∀ l l', extBeq l l' = true → l = l'
  | [], [], _ => rfl
  | ((b, x, y), c) :: l, ((b', x', y'), c') :: l', h => by
    rw [extBeq] at h
    obtain ⟨h, h5⟩ := and_true' h
    obtain ⟨h, h4⟩ := and_true' h
    obtain ⟨h, h3⟩ := and_true' h
    obtain ⟨h1, h2⟩ := and_true' h
    rw [eq_of_beq h1, Nat.eq_of_beq_eq_true h2, Nat.eq_of_beq_eq_true h3,
      Nat.eq_of_beq_eq_true h4, extBeq_eq l l' h5]
  | [], _ :: _, h => nomatch h
  | _ :: _, [], h => nomatch h

theorem chooseF_check : (List.range 33).all (fun n => (List.range 34).all (fun k =>
    Nat.beq (chooseF n 0) 1 && Nat.beq (chooseF 0 (k + 1)) 0 &&
    Nat.beq (chooseF (n + 1) (k + 1)) (chooseF n k + chooseF n (k + 1)))) = true := by
  decide +kernel

/-- The factorial formula equals Pascal's rule on the range used here. -/
theorem chooseF_eq_choose : ∀ n k, n ≤ 33 → k ≤ 34 → chooseF n k = choose n k := by
  have hc : ∀ n k, n < 33 → k < 34 → chooseF n 0 = 1 ∧ chooseF 0 (k + 1) = 0 ∧
      chooseF (n + 1) (k + 1) = chooseF n k + chooseF n (k + 1) := by
    intro n k hn hk
    have h := List.all_eq_true.1 (List.all_eq_true.1 chooseF_check n (List.mem_range.2 hn))
      k (List.mem_range.2 hk)
    obtain ⟨h, h3⟩ := and_true' h
    obtain ⟨h1, h2⟩ := and_true' h
    exact ⟨Nat.eq_of_beq_eq_true h1, Nat.eq_of_beq_eq_true h2, Nat.eq_of_beq_eq_true h3⟩
  intro n
  induction n with
  | zero =>
    intro k _ hk
    cases k with
    | zero => rfl
    | succ k => rw [(hc 0 k (by omega) (by omega)).2.1]; rfl
  | succ n ih =>
    intro k hn hk
    cases k with
    | zero =>
      have : ∀ m, 0 < fact m := by
        intro m; induction m with
        | zero => decide
        | succ m ih => exact Nat.mul_pos (Nat.succ_pos m) ih
      unfold chooseF choose
      rw [ite_eq_left (Nat.ble_eq_true_of_le (Nat.zero_le _)), Nat.sub_zero]
      show fact (n + 1) / (1 * fact (n + 1)) = 1
      rw [Nat.one_mul, Nat.div_self (this _)]
    | succ k =>
      rw [(hc n k (by omega) (by omega)).2.2, ih k (by omega) (by omega),
        ih (k + 1) (by omega) (by omega)]
      rfl

theorem ext_check : (List.range 33).all (fun L =>
    extBeq (extDP L) (extBinom L) && Nat.beq (extTotal (extDP L)) (2 ^ L)) = true := by
  decide +kernel

/-- **The two counts agree** for every `L ≤ 32`, and they count all `2^L` strings. -/
theorem ext_dp_eq_binomial_upto_32 (L : Nat) (hL : L ≤ 32) :
    extDP L = extBinom L ∧ extTotal (extDP L) = 2 ^ L ∧ extTotal (extBinom L) = 2 ^ L := by
  have h := and_true' (List.all_eq_true.1 ext_check L (List.mem_range.2 (by omega)))
  have h1 := extBeq_eq _ _ h.1
  have h2 := Nat.eq_of_beq_eq_true h.2
  exact ⟨h1, h2, h1 ▸ h2⟩

/-! ### The counts really count bit strings -/

/-- All bit strings of length `L`; the head is the newest bit. -/
def allBits : Nat → List (List Bool)
  | 0 => [[]]
  | L + 1 => (allBits L).map (fun x => false :: x) ++ (allBits L).map (fun x => true :: x)

/-- Newest bit (`false` for the empty string). -/
def hd : List Bool → Bool
  | [] => false
  | b :: _ => b

/-- Weight of a bit string. -/
def ws : List Bool → Nat
  | [] => 0
  | b :: x => ws x + b.toNat

/-- Number of runs of ones in a bit string. -/
def rs : List Bool → Nat
  | [] => 0
  | b :: x => rs x + (b && !hd x).toNat

theorem mem_allBits : ∀ (L : Nat) (x : List Bool), x.length = L → x ∈ allBits L
  | 0, [], _ => List.mem_cons_self ..
  | L + 1, b :: x, h => by
    have ih := mem_allBits L x (Nat.succ.inj h)
    refine List.mem_append.2 ?_
    cases b
    · exact Or.inl (List.mem_map.2 ⟨x, ih, rfl⟩)
    · exact Or.inr (List.mem_map.2 ⟨x, ih, rfl⟩)

theorem wsum_map {κ κ' : Type _} (g : κ' → Int) (f : κ → κ') (l : List (κ × Nat)) :
    wsum g (l.map (fun e => (f e.1, e.2))) = wsum (fun k => g (f k)) l := by
  unfold wsum; rw [lsum_map]

/-- The transfer-matrix table computes every sum over all bit strings that depends only on
newest bit, weight and runs. -/
theorem extTab_faithful (L : Nat) : ∀ g : Bool → Nat × Nat → Int,
    lsum (fun x => g (hd x) (ws x, rs x)) (allBits L)
      = wsum (g false) (extTab L).1 + wsum (g true) (extTab L).2 := by
  induction L with
  | zero => intro g; simp [allBits, extTab, wsum, hd, ws, rs]
  | succ L ih =>
    intro g
    rw [allBits, lsum_append, lsum_map, lsum_map]
    have h0 := ih (fun _ k => g false k)
    have h1 := ih (fun b k => g true (k.1 + 1, k.2 + (!b).toNat))
    have e0 : lsum (fun x => g (hd (false :: x)) (ws (false :: x), rs (false :: x))) (allBits L)
        = lsum (fun x => g false (ws x, rs x)) (allBits L) := lsum_congr (fun x _ => rfl)
    have e1 : lsum (fun x => g (hd (true :: x)) (ws (true :: x), rs (true :: x))) (allBits L)
        = lsum (fun x => g true (ws x + 1, rs x + (!hd x).toNat)) (allBits L) :=
      lsum_congr (fun x _ => rfl)
    rw [e0, e1, h0, h1, extTab, extStep]
    rw [wsum_merge ltWR ltWR_tri, wsum_merge ltWR ltWR_tri,
      wsum_map (g true) (fun k : Nat × Nat => (k.1 + 1, k.2)),
      wsum_map (g true) (fun k : Nat × Nat => (k.1 + 1, k.2 + 1))]
    exact congrArg (_ + ·) (Int.add_comm _ _)

/-- `extDP` is a faithful histogram of all `L`-bit strings. -/
theorem extDP_faithful (L : Nat) (g : Bool × Nat × Nat → Int) :
    lsum (fun x => g (hd x, ws x, rs x)) (allBits L) = wsum g (extDP L) := by
  have h := extTab_faithful L (fun b k => g (b, k))
  unfold extDP
  rw [wsum_append, wsum_map g (fun k => (false, k)), wsum_map g (fun k => (true, k))]
  exact h

/-! ### Cost histogram of the exterior -/

def ltInt (a b : Int) : Bool := decide (a < b)

theorem ltInt_tri (a b : Int) (h₁ : ltInt a b = false) (h₂ : ltInt b a = false) : a = b := by
  have h₁ := of_decide_eq_false h₁
  have h₂ := of_decide_eq_false h₂
  omega

/-- Energy (times `B`) of an exterior part with weight `wr.1` and `wr.2` runs. If its bit next
to the window and the window's edge bit `p` are both set, one run is shared. -/
def sideCost (α β B : Int) (p : Bool) (k : Bool × Nat × Nat) : Int :=
  B * (α * (k.2.1 : Int) + 2 * β * ((k.2.2 : Int) - (p && k.1).toNat))

/-- Histogram of `sideCost` over all `2^L` strings, as a sorted merged list. -/
def sideHist (α β B : Int) (p : Bool) (L : Nat) : List (Int × Nat) :=
  (extDP L).foldr (fun e acc => merge ltInt [(sideCost α β B p e.1, e.2)] acc) []

/-- Histogram of a sum of two independent costs. -/
def convHist (l k : List (Int × Nat)) : List (Int × Nat) :=
  l.foldr (fun e acc => merge ltInt (k.map (fun f => (e.1 + f.1, e.2 * f.2))) acc) []

theorem wsum_sideHist (α β B : Int) (p : Bool) (L : Nat) (g : Int → Int) :
    wsum g (sideHist α β B p L)
      = lsum (fun x => g (sideCost α β B p (hd x, ws x, rs x))) (allBits L) := by
  rw [extDP_faithful L (fun k => g (sideCost α β B p k))]
  unfold sideHist
  induction extDP L with
  | nil => rfl
  | cons e l ih =>
    rw [List.foldr_cons, wsum_merge ltInt ltInt_tri, ih, wsum_cons, wsum_cons]
    show (e.2 : Int) * g (sideCost α β B p e.1) + (0 : Int) + _ = _
    omega

theorem wsum_convHist (g : Int → Int) (l k : List (Int × Nat)) :
    wsum g (convHist l k) = wsum (fun a => wsum (fun b => g (a + b)) k) l := by
  unfold convHist
  induction l with
  | nil => rfl
  | cons e l ih =>
    rw [List.foldr_cons, wsum_merge ltInt ltInt_tri, ih, wsum_cons]
    congr 1
    unfold wsum
    rw [lsum_map, ← lsum_mul]
    refine lsum_congr (fun f _ => ?_)
    show ((e.2 * f.2 : Nat) : Int) * _ = _
    rw [Int.natCast_mul, Int.mul_assoc]

/-- The cost list is sorted. -/
def sortedB : List (Int × Nat) → Bool
  | [] => true
  | [_] => true
  | e :: f :: l => decide (e.1 ≤ f.1) && sortedB (f :: l)

/-- `Σ cnt * max 0 (t - cost)` over a sorted histogram, stopping at the first `cost ≥ t`. -/
def deficit (t : Int) : List (Int × Nat) → Int
  | [] => 0
  | e :: l => if t ≤ e.1 then 0 else (e.2 : Int) * (t - e.1) + deficit t l

theorem wsum_pos_zero (t : Int) : ∀ (l : List (Int × Nat)), sortedB l = true →
    (∀ e, e ∈ l.head? → t ≤ e.1) → wsum (fun c => pos (t - c)) l = 0
  | [], _, _ => rfl
  | [e], _, h => by
    have := h e rfl
    rw [wsum_cons, pos_of_nonpos (by omega), Int.mul_zero]; rfl
  | e :: f :: l, hs, h => by
    have h0 := h e rfl
    have hs := and_true' hs
    have h1 := of_decide_eq_true hs.1
    rw [wsum_cons, pos_of_nonpos (by omega), Int.mul_zero, Int.zero_add]
    refine wsum_pos_zero t (f :: l) hs.2 (fun e' he => ?_)
    have he : f = e' := Option.some.inj he
    subst he; omega

theorem deficit_eq (t : Int) : ∀ (l : List (Int × Nat)), sortedB l = true →
    deficit t l = wsum (fun c => pos (t - c)) l
  | [], _ => rfl
  | e :: l, hs => by
    rw [deficit]
    by_cases h : t ≤ e.1
    · rw [ite_eq_left h, wsum_pos_zero t (e :: l) hs (fun e' he => by
        have he : e = e' := Option.some.inj he
        subst he; exact h)]
    · rw [ite_eq_right h, wsum_cons, pos_of_nonneg (by omega), deficit_eq t l ?_]
      cases l with
      | nil => rfl
      | cons f l => exact (and_true' hs).2

/-! ### Window states -/

/-- Pack the bits `g 0, ..., g (k-1)` into a number. -/
def pack : Nat → (Nat → Bool) → Nat
  | 0, _ => 0
  | k + 1, g => 2 ^ k * (g k).toNat + pack k g

theorem pack_lt (k : Nat) (g : Nat → Bool) : pack k g < 2 ^ k := by
  induction k with
  | zero => exact Nat.one_pos
  | succ k ih =>
    rw [pack, Nat.pow_succ]
    cases g k <;> simp only [Bool.toNat_false, Bool.toNat_true] <;> omega

theorem testBit_pack (k : Nat) (g : Nat → Bool) (i : Nat) :
    (pack k g).testBit i = (decide (i < k) && g i) := by
  induction k with
  | zero => rw [pack, Nat.zero_testBit]; rfl
  | succ k ih =>
    rw [pack, Nat.testBit_two_pow_mul_add _ (pack_lt k g)]
    by_cases h : i < k
    · rw [ite_eq_left h, ih, decide_eq_true h, decide_eq_true (Nat.lt_succ_of_lt h)]
    · rw [ite_eq_right h]
      by_cases h2 : i = k
      · subst h2
        rw [Nat.sub_self, decide_eq_true (Nat.lt_succ_self i)]
        cases g i <;> rfl
      · rw [decide_eq_false (show ¬ i < k + 1 by omega), Bool.false_and]
        exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (Bool.toNat_lt _)
          (Nat.pow_le_pow_right (n := 2) (by decide) (show 1 ≤ i - k by omega)))

theorem testBit_ones (k i : Nat) : (2 ^ k - 1).testBit i = decide (i < k) := by
  have h : ∀ k, pack k (fun _ => true) = 2 ^ k - 1 := by
    intro k
    induction k with
    | zero => rfl
    | succ k ih =>
      have := Nat.two_pow_pos k
      rw [pack, ih, Nat.pow_succ]
      simp only [Bool.toNat_true]
      omega
  rw [← h, testBit_pack, Bool.and_true]

/-- Window bit `j` for the state index `x`: the strobe bit at place `sl` is not stored,
and is read as `b`. -/
@[inline] def winBit (sl : Nat) (b : Bool) (x j : Nat) : Bool :=
  if j < sl then x.testBit j else if j = sl then b else x.testBit (j - 1)

/-- Index of a window state: all window bits except the strobe bit. -/
def winIdx (W sl : Nat) (f : Nat → Bool) : Nat :=
  pack (W - 1) (fun j => f (if j < sl then j else j + 1))

theorem winBit_winIdx (W sl : Nat) (f : Nat → Bool) (j : Nat) (hj : j < W) (hsl : sl < W) :
    winBit sl (f sl) (winIdx W sl f) j = f j := by
  unfold winBit winIdx
  by_cases h : j < sl
  · rw [ite_eq_left h, testBit_pack, ite_eq_left h, decide_eq_true (show j < W - 1 by omega)]
    exact Bool.true_and _
  · rw [ite_eq_right h]
    by_cases h2 : j = sl
    · rw [ite_eq_left h2, h2]
    · rw [ite_eq_right h2, testBit_pack, decide_eq_true (show j - 1 < W - 1 by omega),
        ite_eq_right (show ¬ j - 1 < sl by omega), show j - 1 + 1 = j by omega]
      exact Bool.true_and _

theorem winIdx_lt (W sl : Nat) (f : Nat → Bool) : winIdx W sl f < 2 ^ (W - 1) := pack_lt _ _

/-- In index form the window moves by `a' = a xor p xor (all ones)`. -/
theorem winIdx_step (W sl : Nat) (a p a' : Nat → Bool)
    (h : ∀ j, j < W → a' j = ((a j ^^ p j) ^^ true)) :
    winIdx W sl a' = (winIdx W sl a ^^^ winIdx W sl p) ^^^ (2 ^ (W - 1) - 1) := by
  refine Nat.eq_of_testBit_eq (fun i => ?_)
  rw [Nat.testBit_xor, Nat.testBit_xor, testBit_ones]
  unfold winIdx
  rw [testBit_pack, testBit_pack, testBit_pack]
  by_cases hi : i < W - 1
  · rw [decide_eq_true hi, h _ (by by_cases h2 : i < sl
                                   · rw [ite_eq_left h2]; omega
                                   · rw [ite_eq_right h2]; omega)]
    simp only [Bool.true_and]
  · rw [decide_eq_false hi]; rfl

/-! ### Splitting a mask into left part, window, right part -/

/-- Bits `m (k-1), ..., m 0`. The head is next to the window. -/
def leftList (m : Nat → Bool) : Nat → List Bool
  | 0 => []
  | k + 1 => m k :: leftList m k

/-- Bits `m i, ..., m (i+k-1)`. The head is next to the window. -/
def rightList (m : Nat → Bool) : Nat → Nat → List Bool
  | _, 0 => []
  | i, k + 1 => m i :: rightList m (i + 1) k

theorem leftList_length (m : Nat → Bool) (k : Nat) : (leftList m k).length = k := by
  induction k with
  | zero => rfl
  | succ k ih => rw [leftList, List.length_cons, ih]

theorem rightList_length (m : Nat → Bool) (k : Nat) : ∀ i, (rightList m i k).length = k := by
  induction k with
  | zero => intro i; rfl
  | succ k ih => intro i; rw [rightList, List.length_cons, ih]

theorem leftList_inj {m m' : Nat → Bool} {k : Nat} (h : leftList m k = leftList m' k) :
    ∀ i, i < k → m i = m' i := by
  induction k with
  | zero => intro i hi; exact absurd hi (Nat.not_lt_zero _)
  | succ k ih =>
    intro i hi
    rw [leftList, leftList] at h
    injection h with h1 h2
    by_cases hik : i = k
    · rw [hik, h1]
    · exact ih h2 i (by omega)

theorem rightList_inj {m m' : Nat → Bool} {k : Nat} : ∀ {j : Nat},
    rightList m j k = rightList m' j k → ∀ i, j ≤ i → i < j + k → m i = m' i := by
  induction k with
  | zero => intro j _ i h1 h2; exact absurd h2 (Nat.not_lt.2 h1)
  | succ k ih =>
    intro j h i h1 h2
    rw [rightList, rightList] at h
    injection h with h3 h4
    by_cases hij : i = j
    · rw [hij, h3]
    · exact ih h4 i (by omega) (by omega)

theorem ws_leftList (m : Nat → Bool) (k : Nat) : ws (leftList m k) = cnt k m := by
  induction k with
  | zero => rfl
  | succ k ih => rw [leftList, ws, cnt, ih]

theorem hd_leftList (m : Nat → Bool) (k : Nat) :
    hd (leftList m k) = (!(k == 0) && m (k - 1)) := by
  cases k <;> rfl

theorem rs_leftList (m : Nat → Bool) (k : Nat) : rs (leftList m k) = cnt k (rise m) := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [leftList, rs, cnt, ih, hd_leftList]
    unfold rise
    cases m k <;> cases (k == 0) <;> cases m (k - 1) <;> rfl

theorem ws_rightList (m : Nat → Bool) (k : Nat) :
    ∀ i, ws (rightList m i k) = cnt k (fun j => m (i + j)) := by
  induction k with
  | zero => intro i; rfl
  | succ k ih =>
    intro i
    rw [rightList, ws, cnt_succ_left, ih, Nat.add_comm]
    congr 1
    exact cnt_congr (fun j _ => by rw [Nat.add_assoc, Nat.add_comm 1 j])

/-- Runs of the right part, given the window bit `m i` just before it. -/
theorem rs_rightList (m : Nat → Bool) (k : Nat) : ∀ i,
    cnt k (fun j => rise m (i + 1 + j)) + (m i && hd (rightList m (i + 1) k)).toNat
      = rs (rightList m (i + 1) k) := by
  induction k with
  | zero => intro i; cases h : m i <;> rfl
  | succ k ih =>
    intro i
    have h := ih (i + 1)
    rw [rightList, rs, ← h, cnt_succ_left]
    rw [cnt_congr (q := fun j => rise m (i + 1 + 1 + j)) (fun j _ => by
      show rise m (i + 1 + (j + 1)) = rise m (i + 1 + 1 + j)
      rw [show i + 1 + (j + 1) = i + 1 + 1 + j by omega])]
    have hr : rise m (i + 1 + 0) = (m (i + 1) && !m i) := by
      unfold rise
      rw [Nat.add_zero, Nat.add_sub_cancel, show (i + 1 == 0) = false from rfl, Bool.false_or]
    rw [hr]
    generalize cnt k (fun j => rise m (i + 1 + 1 + j)) = c
    generalize hd (rightList m (i + 1 + 1) k) = b
    simp only [hd]
    cases m i <;> cases m (i + 1) <;> cases b <;> simp <;> omega

/-- Runs inside the window, given the bit just before it. -/
theorem r_window (m : Nat → Bool) (L W : Nat) (hW : 1 ≤ W) :
    cnt W (fun j => rise m (L + j)) + (m L && hd (leftList m L)).toNat
      = r W (fun j => m (L + j)) := by
  obtain ⟨W, rfl⟩ : ∃ k, W = k + 1 := ⟨W - 1, by omega⟩
  unfold r
  rw [cnt_succ_left, cnt_succ_left, hd_leftList]
  have h : cnt W (fun i => rise m (L + (i + 1))) = cnt W (fun i => rise (fun j => m (L + j)) (i + 1)) := by
    refine cnt_congr (fun j _ => ?_)
    unfold rise
    rw [show (L + (j + 1) == 0) = false from rfl, show (j + 1 == 0) = false from rfl,
      show L + (j + 1) - 1 = L + (j + 1 - 1) by omega]
  rw [h]
  unfold rise
  rw [Nat.add_zero]
  show _ + _ + _ = (m (L + 0) && (true || _)).toNat + _
  rw [Nat.add_zero, Bool.true_or, Bool.and_true]
  cases m L <;> cases (L == 0) <;> cases m (L - 1) <;> simp <;> omega

/-- Exact split of weight and runs, and a lower bound for the opposite-pair count. -/
theorem split_counts (u m : Nat → Bool) (L W nR : Nat) (hW : 1 ≤ W) :
    w (L + W + nR) m = ws (leftList m L) + w W (fun j => m (L + j)) + ws (rightList m (L + W) nR) ∧
    r (L + W + nR) m + (m L && hd (leftList m L)).toNat
        + (m (L + W - 1) && hd (rightList m (L + W) nR)).toNat
      = rs (leftList m L) + r W (fun j => m (L + j)) + rs (rightList m (L + W) nR) ∧
    q W (fun j => u (L + j)) (fun j => m (L + j)) ≤ q (L + W + nR) u m := by
  refine ⟨?_, ?_, ?_⟩
  · unfold w
    rw [cnt_add, cnt_add, ws_leftList, ws_rightList]
  · have h1 := r_window m L W hW
    have h2 := rs_rightList m nR (L + W - 1)
    rw [show L + W - 1 + 1 = L + W by omega] at h2
    have h3 : r (L + W + nR) m = cnt L (rise m) + cnt W (fun j => rise m (L + j))
        + cnt nR (fun j => rise m (L + W + j)) := by
      unfold r; rw [cnt_add, cnt_add]
    rw [rs_leftList]
    omega
  · unfold q
    rw [show L + W + nR - 1 = L + (W - 1) + nR by omega, cnt_add, cnt_add]
    refine Nat.le_trans ?_ (Nat.le_add_right _ _)
    exact Nat.le_add_left _ _

/-! ### The checker -/

/-- One Phase I window certificate. `α, β` are the weights of the self and coupling energy:
`(1, λ)` for `E_λ`, `(0, 1)` for the coupling-only relaxation. The window is
`[max 0 (s-k), min (n-1) (s+k)]`. -/
structure Phase1Cert where
  n : Nat
  M : Nat
  s : Nat
  k : Nat
  α : Int
  β : Int
  B : Int
  H : Array Int
  tau : Array Int
  minDual : Int
  maxDual : Int
  Hspan : Int

namespace Phase1Cert

/-- Left end of the window. -/
def L (c : Phase1Cert) : Nat := c.s - c.k
/-- Number of wires right of the window. -/
def nR (c : Phase1Cert) : Nat := c.n - 1 - (c.s + c.k)
/-- Width of the window. -/
def W (c : Phase1Cert) : Nat := c.n - c.nR - c.L
/-- Place of the strobe inside the window. -/
def sl (c : Phase1Cert) : Nat := c.s - c.L
/-- Number of window states. -/
def S (c : Phase1Cert) : Nat := 2 ^ (c.W - 1)
/-- Potential, read with default `0`. -/
def Hat (c : Phase1Cert) (i : Nat) : Int := c.H.getD i 0

/-- Exterior cost histogram for window edge bits `p0`, `p1`. -/
def hist (c : Phase1Cert) (p0 p1 : Bool) : List (Int × Nat) :=
  convHist (sideHist c.α c.β c.B p0 c.L) (sideHist c.α c.β c.B p1 c.nR)

/-- Window part of the one-step cost for state `a` and pattern `p`, potentials included. -/
def base (c : Phase1Cert) (a p : Nat) : Int :=
  let P := winBit c.sl true p
  c.B * (c.α * (cnt c.W P : Int)
      + c.β * (2 * (cnt c.W (rise P) : Int)
        + 4 * (cnt (c.W - 1) (opp (winBit c.sl false a) P) : Int)))
    + c.Hat ((a ^^^ p) ^^^ (2 ^ (c.W - 1) - 1)) - c.Hat a

/-- The sorting-free dual value at state `a`, for four given exterior histograms. -/
def dualWith (c : Phase1Cert) (h00 h01 h10 h11 : List (Int × Nat)) (a : Nat) : Int :=
  let t := c.tau.getD a 0
  (c.M : Int) * t - lsum (fun p =>
    deficit (t - c.base a p)
      (if winBit c.sl true p 0 then (if winBit c.sl true p (c.W - 1) then h11 else h10)
       else (if winBit c.sl true p (c.W - 1) then h01 else h00))) (List.range c.S)

/-- The dual values of all window states. -/
def duals (c : Phase1Cert) : List Int :=
  let h00 := c.hist false false
  let h01 := c.hist false true
  let h10 := c.hist true false
  let h11 := c.hist true true
  (List.range c.S).map (c.dualWith h00 h01 h10 h11)

def sortedHists (c : Phase1Cert) : Bool :=
  sortedB (c.hist false false) && sortedB (c.hist false true) &&
  sortedB (c.hist true false) && sortedB (c.hist true true)

/-- The potentials lie in an interval of length `Hspan`. -/
def spanOk (c : Phase1Cert) : Bool :=
  let hi := c.H.foldl max (c.Hat 0)
  (List.range c.S).all (fun i => decide (c.Hat i ≤ hi) && decide (hi - c.Hspan ≤ c.Hat i))

end Phase1Cert

/-- **Phase I window checker.** Recomputes the dual at every window state over all
`2^(n-1)` masks and compares the minimum and maximum with the certificate. -/
def verifyPhase1Window (c : Phase1Cert) : Bool :=
  decide (c.s < c.n) && decide (0 < c.B) && decide (0 ≤ c.β) && Nat.beq c.H.size c.S &&
  Nat.beq c.tau.size c.S && c.sortedHists && c.spanOk &&
  (let ds := c.duals
   ds.all (fun d => decide (c.minDual ≤ d) && decide (d ≤ c.maxDual)) &&
   ds.any (fun d => decide (d = c.minDual)) && ds.any (fun d => decide (d = c.maxDual)))

/-! ### Soundness -/

/-- State of the bus seen relative to the strobe wire. -/
def relState (u : Nat → Bool) (s : Nat) : Nat → Bool := fun i => u i ^^ u s

/-- Window state index of a bus state. -/
def Phase1Cert.idx (c : Phase1Cert) (u : Nat → Bool) : Nat :=
  winIdx c.W c.sl (fun j => relState u c.s (c.L + j))

/-- The potential of a bus state. -/
def Phase1Cert.potential (c : Phase1Cert) (u : Nat → Bool) : Int := c.Hat (c.idx u)

/-- Codes for masks: window pattern, left bits, right bits. -/
def Phase1Cert.code (c : Phase1Cert) (m : Nat → Bool) : Nat × List Bool × List Bool :=
  (winIdx c.W c.sl (fun j => m (c.L + j)), leftList m c.L, rightList m (c.L + c.W) c.nR)

/-- The set of all codes. -/
def Phase1Cert.codes (c : Phase1Cert) : List (Nat × List Bool × List Bool) :=
  (List.range c.S).flatMap (fun p => (allBits c.L).flatMap (fun x =>
    (allBits c.nR).map (fun y => (p, x, y))))

/-- Cost assigned to a code: window part plus the two exterior parts. -/
def Phase1Cert.codeCost (c : Phase1Cert) (a : Nat) (z : Nat × List Bool × List Bool) : Int :=
  c.base a z.1
    + sideCost c.α c.β c.B (winBit c.sl true z.1 0) (hd z.2.1, ws z.2.1, rs z.2.1)
    + sideCost c.α c.β c.B (winBit c.sl true z.1 (c.W - 1)) (hd z.2.2, ws z.2.2, rs z.2.2)

theorem Phase1Cert.dims (c : Phase1Cert) (hs : c.s < c.n) :
    c.L + c.W + c.nR = c.n ∧ c.sl < c.W ∧ 1 ≤ c.W ∧ c.L + c.sl = c.s := by
  unfold Phase1Cert.W Phase1Cert.sl Phase1Cert.nR Phase1Cert.L
  refine ⟨?_, ?_, ?_, ?_⟩ <;> omega

/-- The dual computed by the checker is the threshold dual over the full set of codes. -/
theorem Phase1Cert.dualWith_eq (c : Phase1Cert) (hs : c.sortedHists = true) (a : Nat) :
    c.dualWith (c.hist false false) (c.hist false true) (c.hist true false) (c.hist true true) a
      = (c.M : Int) * c.tau.getD a 0
        - lsum (fun z => pos (c.tau.getD a 0 - c.codeCost a z)) c.codes := by
  unfold Phase1Cert.sortedHists at hs
  obtain ⟨hs, h11⟩ := and_true' hs
  obtain ⟨hs, h10⟩ := and_true' hs
  obtain ⟨h00, h01⟩ := and_true' hs
  have hsort : ∀ p0 p1, sortedB (c.hist p0 p1) = true := by
    intro p0 p1; cases p0 <;> cases p1 <;> assumption
  unfold Phase1Cert.dualWith Phase1Cert.codes
  dsimp only
  congr 1
  rw [lsum_flatMap]
  refine lsum_congr (fun p _ => ?_)
  rw [lsum_flatMap]
  have hsel : (if winBit c.sl true p 0 = true then
        (if winBit c.sl true p (c.W - 1) = true then c.hist true true else c.hist true false)
      else (if winBit c.sl true p (c.W - 1) = true then c.hist false true else c.hist false false))
      = c.hist (winBit c.sl true p 0) (winBit c.sl true p (c.W - 1)) := by
    cases winBit c.sl true p 0 <;> cases winBit c.sl true p (c.W - 1) <;> rfl
  rw [hsel, deficit_eq _ _ (hsort _ _)]
  unfold Phase1Cert.hist
  rw [wsum_convHist, wsum_sideHist]
  refine lsum_congr (fun x _ => ?_)
  rw [wsum_sideHist, lsum_map]
  refine lsum_congr (fun y _ => ?_)
  congr 1
  unfold Phase1Cert.codeCost
  dsimp only
  omega

theorem Phase1Cert.code_mem (c : Phase1Cert) (m : Nat → Bool) : c.code m ∈ c.codes :=
  List.mem_flatMap.2 ⟨_, List.mem_range.2 (winIdx_lt ..),
    List.mem_flatMap.2 ⟨_, mem_allBits _ _ (leftList_length ..),
      List.mem_map.2 ⟨_, mem_allBits _ _ (rightList_length ..), rfl⟩⟩⟩

theorem Phase1Cert.code_inj (c : Phase1Cert) (hs : c.s < c.n) (m m' : Nat → Bool)
    (hm : m c.s = true) (hm' : m' c.s = true) (h : c.code m = c.code m') :
    ∀ i, i < c.n → m i = m' i := by
  obtain ⟨hn, hsl, _, hLs⟩ := c.dims hs
  unfold Phase1Cert.code at h
  injection h with h1 h2
  injection h2 with h2 h3
  intro i hi
  by_cases hL : i < c.L
  · exact leftList_inj h2 i hL
  · by_cases hR : i < c.L + c.W
    · have e1 := winBit_winIdx c.W c.sl (fun j => m (c.L + j)) (i - c.L) (by omega) hsl
      have e2 := winBit_winIdx c.W c.sl (fun j => m' (c.L + j)) (i - c.L) (by omega) hsl
      rw [hLs, hm, show c.L + (i - c.L) = i by omega] at e1
      rw [hLs, hm', show c.L + (i - c.L) = i by omega, ← h1] at e2
      exact e1.symm.trans e2
    · exact rightList_inj h3 i (by omega) (by omega)

/-- The code cost never exceeds the true one-step cost with potentials. -/
theorem Phase1Cert.codeCost_le (c : Phase1Cert) (hs : c.s < c.n) (hB : 0 ≤ c.B) (hβ : 0 ≤ c.β)
    (u m : Nat → Bool) (hm : m c.s = true) :
    c.codeCost (c.idx u) (c.code m)
      ≤ c.B * E_ab c.n c.α c.β u (flip u m) + c.potential (flip u m) - c.potential u := by
  obtain ⟨hn, hsl, hW, hLs⟩ := c.dims hs
  have hstep : c.idx (flip u m) = (c.idx u ^^^ (c.code m).1) ^^^ (2 ^ (c.W - 1) - 1) := by
    refine winIdx_step c.W c.sl (fun j => relState u c.s (c.L + j)) (fun j => m (c.L + j))
      (fun j => relState (flip u m) c.s (c.L + j)) (fun j _ => ?_)
    unfold relState flip
    rw [hm]
    cases u (c.L + j) <;> cases m (c.L + j) <;> cases u c.s <;> rfl
  have hP : ∀ j, j < c.W → winBit c.sl true (c.code m).1 j = m (c.L + j) := by
    intro j hj
    have h := winBit_winIdx c.W c.sl (fun j => m (c.L + j)) j hj hsl
    rwa [hLs, hm] at h
  have hA : ∀ j, j < c.W → winBit c.sl false (c.idx u) j = relState u c.s (c.L + j) := by
    intro j hj
    have h := winBit_winIdx c.W c.sl (fun j => relState u c.s (c.L + j)) j hj hsl
    rwa [hLs, show relState u c.s c.s = false from Bool.xor_self _] at h
  obtain ⟨sw, sr, sq⟩ := split_counts u m c.L c.W c.nR hW
  rw [hn] at sw sr sq
  have ew : cnt c.W (winBit c.sl true (c.code m).1) = w c.W (fun j => m (c.L + j)) :=
    cnt_congr hP
  have er : cnt c.W (rise (winBit c.sl true (c.code m).1)) = r c.W (fun j => m (c.L + j)) := by
    refine cnt_congr (fun j hj => ?_)
    unfold rise
    rw [hP j hj, hP (j - 1) (by omega)]
  have eq : cnt (c.W - 1) (opp (winBit c.sl false (c.idx u)) (winBit c.sl true (c.code m).1))
      = q c.W (fun j => u (c.L + j)) (fun j => m (c.L + j)) := by
    refine cnt_congr (fun j hj => ?_)
    unfold opp
    rw [hP j (by omega), hP (j + 1) (by omega), hA j (by omega), hA (j + 1) (by omega)]
    unfold relState
    dsimp only
    cases u (c.L + j) <;> cases u (c.L + (j + 1)) <;> cases u c.s <;> rfl
  unfold Phase1Cert.codeCost Phase1Cert.base Phase1Cert.potential
  dsimp only
  rw [ew, er, eq, hstep, hP 0 (by omega), hP (c.W - 1) (by omega), Nat.add_zero,
    show c.L + (c.W - 1) = c.L + c.W - 1 by omega,
    energy_ab_runs c.n (by omega) c.α c.β, mask_flip]
  unfold sideCost
  show _ + _ + c.B * (c.α * (ws (leftList m c.L) : Int) + 2 * c.β *
      ((rs (leftList m c.L) : Int) - ((m c.L && hd (leftList m c.L)).toNat : Int)))
    + c.B * (c.α * (ws (rightList m (c.L + c.W) c.nR) : Int) + 2 * c.β *
      ((rs (rightList m (c.L + c.W) c.nR) : Int)
        - ((m (c.L + c.W - 1) && hd (rightList m (c.L + c.W) c.nR)).toNat : Int))) ≤ _
  generalize ws (leftList m c.L) = wl at *
  generalize ws (rightList m (c.L + c.W) c.nR) = wr at *
  generalize rs (leftList m c.L) = rl at *
  generalize rs (rightList m (c.L + c.W) c.nR) = rr at *
  generalize (m c.L && hd (leftList m c.L)).toNat = dl at *
  generalize (m (c.L + c.W - 1) && hd (rightList m (c.L + c.W) c.nR)).toNat = dr at *
  generalize w c.W (fun j => m (c.L + j)) = ww at *
  generalize r c.W (fun j => m (c.L + j)) = rw' at *
  generalize q c.W (fun j => u (c.L + j)) (fun j => m (c.L + j)) = qw at *
  generalize r c.n m = rn at *
  generalize q c.n u m = qn at *
  rw [sw]
  have h1 : (rl : Int) - dl + (rr - dr) + rw' = rn := by omega
  have h2 : c.B * (c.β * (4 * (qw : Int))) ≤ c.B * (c.β * (4 * (qn : Int))) :=
    Int.mul_le_mul_of_nonneg_left (Int.mul_le_mul_of_nonneg_left (by omega) hβ) hB
  rw [← h1]
  simp only [Int.natCast_add, Int.mul_add, Int.mul_sub, Int.mul_assoc,
    Int.mul_left_comm c.β 2] at h2 ⊢
  omega

/-- Facts extracted from a successful run of the checker. -/
theorem verifyPhase1Window_facts (c : Phase1Cert) (h : verifyPhase1Window c = true) :
    c.s < c.n ∧ 0 ≤ c.B ∧ 0 ≤ c.β ∧ c.sortedHists = true ∧
    (∀ a, a < c.S → c.minDual ≤ c.dualWith (c.hist false false) (c.hist false true)
      (c.hist true false) (c.hist true true) a) ∧
    (∀ a b, a < c.S → b < c.S → c.Hat a - c.Hat b ≤ c.Hspan) := by
  unfold verifyPhase1Window at h
  obtain ⟨h, hd⟩ := and_true' h
  obtain ⟨h, hspan⟩ := and_true' h
  obtain ⟨h, hsort⟩ := and_true' h
  obtain ⟨h, _⟩ := and_true' h
  obtain ⟨h, _⟩ := and_true' h
  obtain ⟨h, hβ⟩ := and_true' h
  obtain ⟨hs, hB⟩ := and_true' h
  have hd := (and_true' (and_true' hd).1).1
  refine ⟨of_decide_eq_true hs, Int.le_of_lt (of_decide_eq_true hB), of_decide_eq_true hβ, hsort, ?_, ?_⟩
  · intro a ha
    exact of_decide_eq_true (and_true' (List.all_eq_true.1 hd _
      (List.mem_map.2 ⟨a, List.mem_range.2 ha, rfl⟩))).1
  · intro a b ha hb
    have h1 := of_decide_eq_true (and_true' (List.all_eq_true.1 hspan a (List.mem_range.2 ha))).1
    have h2 := of_decide_eq_true (and_true' (List.all_eq_true.1 hspan b (List.mem_range.2 hb))).2
    omega

/-- **Soundness of the window checker.** If the checker accepts, then for every bus state `u`
and every set `C` of `M` distinct masks on all `n` wires that flip the strobe, the exact one-step
cost with potentials is at least the certified integer `minDual`. -/
theorem verifyPhase1Window_sound (c : Phase1Cert) (h : verifyPhase1Window c = true)
    (u : Nat → Bool) (C : List (Mask c.n)) (hC : C.Nodup) (hM : C.length = c.M)
    (hs : ∀ m, m ∈ C → m.ext c.s = true) :
    c.minDual ≤ lsum (fun m => c.B * E_ab c.n c.α c.β u (flip u m.ext)
      + c.potential (flip u m.ext) - c.potential u) C := by
  obtain ⟨hsn, hB, hβ, hsort, hmin, _⟩ := verifyPhase1Window_facts c h
  have h1 := hmin (c.idx u) (winIdx_lt ..)
  rw [c.dualWith_eq hsort] at h1
  have h2 := threshold_dual_le_subset_sum c.codes (C.map (fun m => c.code m.ext))
    (c.codeCost (c.idx u)) (c.tau.getD (c.idx u) 0) c.M
    (nodup_map_of_inj (fun a ha b hb hab =>
      Mask.eq_of_ext (c.code_inj hsn _ _ (hs a ha) (hs b hb) hab)) hC)
    (fun x hx => by
      obtain ⟨m, _, rfl⟩ := List.mem_map.1 hx
      exact c.code_mem _)
    (by rw [List.length_map, hM])
  rw [lsum_map] at h2
  refine Int.le_trans h1 (Int.le_trans h2 (lsum_le (fun m hm => ?_)))
  exact c.codeCost_le hsn hB hβ u m.ext (hs m hm)

/-- **Phase I bound over any horizon.** An accepted certificate bounds the total energy of every
causal, history-dependent encoder on the full `n`-wire bus whose `M` codewords at each step are
distinct and flip the strobe wire. -/
theorem phase1_certified_lower_bound (c : Phase1Cert) (h : verifyPhase1Window c = true)
    (enc : List (Fin c.M) → Fin c.M → Mask c.n)
    (hinj : ∀ hist i j, enc hist i = enc hist j → i = j)
    (hstrobe : ∀ hist i, (enc hist i).ext c.s = true) (u₀ : Nat → Bool) (T : Nat) :
    (T : Int) * (c.M : Int) ^ (T - 1) * c.minDual - (c.M : Int) ^ T * c.Hspan
      ≤ c.B * totalCost enc (fun u m => flip u m.ext)
          (fun u m => E_ab c.n c.α c.β u (flip u m.ext)) [] u₀ T := by
  obtain ⟨_, _, _, _, _, hspan⟩ := verifyPhase1Window_facts c h
  refine bellman_lower_telescopes enc _ _
    (fun _ code => (∀ i j, code i = code j → i = j) ∧ ∀ i, (code i).ext c.s = true)
    c.potential c.B c.minDual c.Hspan
    (fun a b => hspan _ _ (winIdx_lt ..) (winIdx_lt ..)) ?_ u₀
    (fun hist => ⟨hinj hist, hstrobe hist⟩) T
  intro u code hcode
  have h1 := verifyPhase1Window_sound c h u ((List.finRange c.M).map code)
    (nodup_map_of_inj (fun a _ b _ hab => hcode.1 a b hab) (nodup_finRange' _))
    (by rw [List.length_map, List.length_finRange])
    (fun m hm => by obtain ⟨i, _, rfl⟩ := List.mem_map.1 hm; exact hcode.2 i)
  rwa [lsum_map] at h1

end InterconnectDoublePhase
