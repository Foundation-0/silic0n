/-
Row level building blocks for progress-state runs: run a stretch of columns of a row as misses,
as hits, or as misses that keep their pages.
-/
import WeightBypassPebbling.Progress

namespace W1.Fusion

/-- Some run of MACs, all satisfying `A`, leads from `σ` to `τ` with `n` misses. -/
def Run (d L K : Nat) (A : Mac → Prop) (σ : DS) (n : Nat) (τ : DS) : Prop :=
  ∃ o, DRun d L K σ o n τ ∧ ∀ x, x ∈ o → A x

theorem Run.refl {d L K : Nat} {A : Mac → Prop} (σ : DS) : Run d L K A σ 0 σ :=
  ⟨[], .refl σ, fun _ h => absurd h List.not_mem_nil⟩

theorem Run.trans {d L K : Nat} {A : Mac → Prop} {σ τ υ : DS} {n m k : Nat}
    (h : Run d L K A σ n τ) (h' : Run d L K A τ m υ) (e : n + m = k) : Run d L K A σ k υ := by
  obtain ⟨o, h, ha⟩ := h
  obtain ⟨o', h', ha'⟩ := h'
  refine ⟨o ++ o', e ▸ h.trans h', fun x hx => ?_⟩
  cases List.mem_append.mp hx with
  | inl h => exact ha x h
  | inr h => exact ha' x h

theorem Run.evict {d L K : Nat} {A : Mac → Prop} {f : Nat → Nat → Nat} {C D : List Page}
    (hn : D.Nodup) (hs : ∀ x, x ∈ D → x ∈ C) : Run d L K A ⟨f, C⟩ 0 ⟨f, D⟩ :=
  ⟨[], .evict hn hs (.refl _), fun _ h => absurd h List.not_mem_nil⟩

theorem nodup_from (a n : Nat) : (List.range' a n).Nodup := by
  rw [List.range'_eq_map_range]
  exact nodup_map' (nodup_range' n) (fun x _ y _ h => Nat.add_left_cancel h)

theorem nil_of_no_mem {α : Type} {l : List α} (h : ∀ a, a ∈ l → False) : l = [] := by
  cases l with
  | nil => rfl
  | cons a l => exact (h a List.mem_cons_self).elim

def setRow (f : Nat → Nat → Nat) (t i v : Nat) : Nat → Nat → Nat :=
  fun t' i' => if t' = t ∧ i' = i then v else f t' i'

local instance (priority := high) natMemDec (a : Nat) (l : List Nat) : Decidable (a ∈ l) := decMem a l

def setRows (f : Nat → Nat → Nat) (t : Nat) (I : List Nat) (e : Nat → Nat) : Nat → Nat → Nat :=
  fun t' i' => if t' = t ∧ i' ∈ I then e i' else f t' i'

theorem setRow_same (f : Nat → Nat → Nat) (t i v : Nat) : setRow f t i v t i = v := by
  simp only [setRow, and_self, ite_true]

theorem setRow_layer {f : Nat → Nat → Nat} {t i v t' i' : Nat} (h : t' ≠ t) :
    setRow f t i v t' i' = f t' i' := by
  unfold setRow
  exact ite_eq_right (fun e => h e.1)

theorem setRow_row {f : Nat → Nat → Nat} {t i v t' i' : Nat} (h : i' ≠ i) :
    setRow f t i v t' i' = f t' i' := by
  unfold setRow
  exact ite_eq_right (fun e => h e.2)

theorem setRow_self (f : Nat → Nat → Nat) (t i : Nat) : setRow f t i (f t i) = f := by
  funext t' i'
  unfold setRow
  by_cases h : t' = t ∧ i' = i
  · rw [ite_eq_left h, h.1, h.2]
  · rw [ite_eq_right h]

theorem setRow_setRow (f : Nat → Nat → Nat) (t i v w : Nat) :
    setRow (setRow f t i v) t i w = setRow f t i w := by
  funext t' i'
  unfold setRow
  by_cases h : t' = t ∧ i' = i
  · rw [ite_eq_left h, ite_eq_left h]
  · rw [ite_eq_right h, ite_eq_right h, ite_eq_right h]

/-- The pages of columns `a, ..., a + n - 1` of row `i` of layer `t`. -/
def segPages (L t i a n : Nat) : List Page := (List.range' a n).map fun k => ⟨t % L, i, k⟩

theorem mem_segPages {L t i a n : Nat} {p : Page} :
    p ∈ segPages L t i a n ↔ p.mat = t % L ∧ p.row = i ∧ a ≤ p.col ∧ p.col < a + n := by
  unfold segPages
  rw [List.mem_map]
  constructor
  · rintro ⟨k, hk, rfl⟩
    have := List.mem_range'_1.mp hk
    exact ⟨rfl, rfl, this.1, this.2⟩
  · intro ⟨h1, h2, h3, h4⟩
    refine ⟨p.col, List.mem_range'_1.mpr ⟨h3, h4⟩, ?_⟩
    obtain ⟨a, b, c⟩ := p
    simp only at h1 h2
    rw [h1, h2]

section
variable {d L K t : Nat} {A : Mac → Prop}

/-- A row may execute columns `f t i, ..., f t i + n - 1`. -/
def Open (d : Nat) (f : Nat → Nat → Nat) (t i n : Nat) : Prop :=
  i < d ∧ f t i + n ≤ d ∧ ∀ t', t = t' + 1 → ∀ k, f t i ≤ k → k < f t i + n → f t' k = d

theorem Open.ready {f : Nat → Nat → Nat} {t i n : Nat} (h : Open d f t i (n + 1)) :
    Ready d f t i := by
  have h2 := h.2.1
  refine ⟨h.1, by omega, fun t' ht => h.2.2 t' ht _ (Nat.le_refl _) (by omega)⟩

theorem Open.next {f : Nat → Nat → Nat} {t i n : Nat} (h : Open d f t i (n + 1)) :
    Open d (bump f t i) t i n := by
  have h2 := h.2.1
  refine ⟨h.1, by rw [bump_same]; omega, fun t' ht k hk hk' => ?_⟩
  rw [bump_same] at hk hk'
  rw [bump_ne (.inl (by omega))]
  exact h.2.2 t' ht k (by omega) (by omega)

theorem bump_setRow (f : Nat → Nat → Nat) (t i n : Nat) :
    setRow (bump f t i) t i (bump f t i t i + n) = setRow f t i (f t i + (n + 1)) := by
  have e : bump f t i = setRow f t i (f t i + 1) := rfl
  rw [bump_same, e, setRow_setRow, Nat.add_assoc, Nat.add_comm 1 n]

/-- All misses, each page dropped right after use. -/
theorem missSeg (hA : ∀ i k, A ⟨t, i, k⟩) {C : List Page} (hC : C.Nodup) (hK : C.length < K)
    (i n : Nat) (f : Nat → Nat → Nat) (ho : Open d f t i n)
    (hp : ∀ p, p ∈ segPages L t i (f t i) n → p ∉ C) :
    Run d L K A ⟨f, C⟩ n ⟨setRow f t i (f t i + n), C⟩ := by
  induction n generalizing f with
  | zero => rw [Nat.add_zero, setRow_self]; exact Run.refl _
  | succ n ih =>
    have hw : (⟨t % L, i, f t i⟩ : Page) ∉ C := hp _ (mem_segPages.mpr
      ⟨rfl, rfl, Nat.le_refl _, Nat.lt_add_of_pos_right (Nat.succ_pos _)⟩)
    have h1 : Run d L K A ⟨f, C⟩ 1 ⟨bump f t i, C⟩ := by
      refine ⟨[⟨t, i, f t i⟩], .miss ho.ready hw hK (.evict hC ?_ (.refl _)), fun x hx => ?_⟩
      · exact fun x hx => List.mem_cons_of_mem _ hx
      · rw [List.mem_singleton.mp hx]; exact hA _ _
    have h2 := ih (bump f t i) ho.next (fun p hm => hp p (by
      rw [mem_segPages, bump_same] at hm
      exact mem_segPages.mpr ⟨hm.1, hm.2.1, by omega, by omega⟩))
    rw [bump_setRow] at h2
    exact h1.trans h2 (Nat.add_comm _ _)

/-- All hits; the cache is unchanged. -/
theorem hitSeg (hA : ∀ i k, A ⟨t, i, k⟩) {C : List Page}
    (i n : Nat) (f : Nat → Nat → Nat) (ho : Open d f t i n)
    (hp : ∀ p, p ∈ segPages L t i (f t i) n → p ∈ C) :
    Run d L K A ⟨f, C⟩ 0 ⟨setRow f t i (f t i + n), C⟩ := by
  induction n generalizing f with
  | zero => rw [Nat.add_zero, setRow_self]; exact Run.refl _
  | succ n ih =>
    have hw : (⟨t % L, i, f t i⟩ : Page) ∈ C := hp _ (mem_segPages.mpr
      ⟨rfl, rfl, Nat.le_refl _, Nat.lt_add_of_pos_right (Nat.succ_pos _)⟩)
    have h1 : Run d L K A ⟨f, C⟩ 0 ⟨bump f t i, C⟩ := by
      refine ⟨[⟨t, i, f t i⟩], .hit ho.ready hw (.refl _), fun x hx => ?_⟩
      rw [List.mem_singleton.mp hx]; exact hA _ _
    have h2 := ih (bump f t i) ho.next (fun p hm => hp p (by
      rw [mem_segPages, bump_same] at hm
      exact mem_segPages.mpr ⟨hm.1, hm.2.1, by omega, by omega⟩))
    rw [bump_setRow] at h2
    exact h1.trans h2 rfl

/-- All misses, every page kept. -/
theorem saveSeg (hA : ∀ i k, A ⟨t, i, k⟩) (i n : Nat) (f : Nat → Nat → Nat) (C : List Page)
    (hC : C.Nodup) (hK : C.length + n ≤ K) (ho : Open d f t i n)
    (hp : ∀ p, p ∈ segPages L t i (f t i) n → p ∉ C) :
    ∃ D : List Page, D.Nodup ∧ D.length = C.length + n ∧
      (∀ p, p ∈ D ↔ p ∈ C ∨ p ∈ segPages L t i (f t i) n) ∧
      Run d L K A ⟨f, C⟩ n ⟨setRow f t i (f t i + n), D⟩ := by
  induction n generalizing f C with
  | zero =>
    refine ⟨C, hC, rfl, fun p => ⟨.inl, fun h => ?_⟩, ?_⟩
    · cases h with
      | inl h => exact h
      | inr h => exact absurd (mem_segPages.mp h) (fun h => by omega)
    · rw [Nat.add_zero, setRow_self]; exact Run.refl _
  | succ n ih =>
    have hw : (⟨t % L, i, f t i⟩ : Page) ∉ C := hp _ (mem_segPages.mpr
      ⟨rfl, rfl, Nat.le_refl _, Nat.lt_add_of_pos_right (Nat.succ_pos _)⟩)
    have h1 : Run d L K A ⟨f, C⟩ 1 ⟨bump f t i, ⟨t % L, i, f t i⟩ :: C⟩ := by
      refine ⟨[⟨t, i, f t i⟩], .miss ho.ready hw (by omega) (.refl _), fun x hx => ?_⟩
      rw [List.mem_singleton.mp hx]; exact hA _ _
    obtain ⟨D, hD, hlen, hmem, h2⟩ := ih (bump f t i) (⟨t % L, i, f t i⟩ :: C)
      (List.nodup_cons.mpr ⟨hw, hC⟩) (by rw [List.length_cons]; omega) ho.next
      (fun p hm h => by
        rw [mem_segPages, bump_same] at hm
        cases List.mem_cons.mp h with
        | inl e => rw [e] at hm; simp only at hm; omega
        | inr h => exact hp p (mem_segPages.mpr ⟨hm.1, hm.2.1, by omega, by omega⟩) h)
    rw [bump_setRow] at h2
    refine ⟨D, hD, by rw [hlen, List.length_cons]; omega, fun p => ?_,
      h1.trans h2 (Nat.add_comm _ _)⟩
    rw [hmem, List.mem_cons, mem_segPages, mem_segPages, bump_same]
    constructor
    · intro h
      rcases h with (e | h) | h
      · right; rw [e]; exact ⟨rfl, rfl, Nat.le_refl _, by simp only; omega⟩
      · exact .inl h
      · right; exact ⟨h.1, h.2.1, by omega, by omega⟩
    · intro h
      rcases h with h | h
      · exact .inl (.inr h)
      · by_cases hc : p.col = f t i
        · left; left
          obtain ⟨a, b, c⟩ := p
          simp only at h hc
          rw [h.1, h.2.1, hc]
        · right; exact ⟨h.1, h.2.1, by omega, by omega⟩

/-- Rows run one after another from their current column to `e i`, all misses. -/
theorem missRows (hA : ∀ i k, A ⟨t, i, k⟩) {C : List Page} (hC : C.Nodup) (hK : C.length < K)
    (e : Nat → Nat) (I : List Nat) (hI : I.Nodup) (f : Nat → Nat → Nat)
    (hr : ∀ i, i ∈ I → i < d ∧ f t i ≤ e i ∧ e i ≤ d)
    (hprev : ∀ t', t = t' + 1 → ∀ k, k < d → f t' k = d)
    (hp : ∀ p, p ∈ C → p.mat = t % L → p.row ∈ I → False) :
    Run d L K A ⟨f, C⟩ ((I.map fun i => e i - f t i).sum) ⟨setRows f t I e, C⟩ := by
  induction I generalizing f with
  | nil =>
    have : setRows f t [] e = f := by
      funext t' i'
      exact ite_eq_right (fun h => List.not_mem_nil h.2)
    rw [this]; exact Run.refl _
  | cons i I ih =>
    have hI' := List.nodup_cons.mp hI
    have hi := hr i List.mem_cons_self
    have hn : f t i + (e i - f t i) = e i := by omega
    have h1 := missSeg (d := d) (L := L) (K := K) hA hC hK i (e i - f t i) f
      ⟨hi.1, by omega, fun t' ht k _ hk => hprev t' ht k (by omega)⟩
      (fun p hm hc => by
        have := mem_segPages.mp hm
        exact hp p hc this.1 (this.2.1 ▸ List.mem_cons_self))
    rw [hn] at h1
    have hne : ∀ x, x ∈ I → setRow f t i (e i) t x = f t x :=
      fun x hx => setRow_row (fun h => hI'.1 (h ▸ hx))
    have h2 := ih hI'.2 (setRow f t i (e i))
      (fun x hx => by rw [hne x hx]; exact hr x (List.mem_cons_of_mem _ hx))
      (fun t' ht k hk => by rw [setRow_layer (by omega)]; exact hprev t' ht k hk)
      (fun p hc hm hx => hp p hc hm (List.mem_cons_of_mem _ hx))
    have hs : (I.map fun x => e x - setRow f t i (e i) t x) = I.map fun x => e x - f t x :=
      List.map_congr_left (fun x hx => by rw [hne x hx])
    have hf : setRows (setRow f t i (e i)) t I e = setRows f t (i :: I) e := by
      funext t' i'
      unfold setRows setRow
      by_cases ht : t' = t
      · by_cases hx : i' ∈ I
        · rw [ite_eq_left ⟨ht, hx⟩, ite_eq_left ⟨ht, List.mem_cons_of_mem _ hx⟩]
        · rw [ite_eq_right (fun h => hx h.2)]
          by_cases hii : i' = i
          · rw [ite_eq_left ⟨ht, hii⟩, ite_eq_left ⟨ht, hii ▸ List.mem_cons_self⟩, hii]
          · rw [ite_eq_right (fun h => hii h.2), ite_eq_right (fun h => ?_)]
            exact (List.mem_cons.mp h.2).elim hii hx
      · rw [ite_eq_right (fun h => ht h.1), ite_eq_right (fun h => ht h.1),
          ite_eq_right (fun h => ht h.1)]
    rw [hs, hf] at h2
    exact h1.trans h2 (by rw [List.map_cons, List.sum_cons])

/-- Rows hit one after another from their current column to `e i`; the cache is unchanged. -/
theorem hitRows (hA : ∀ i k, A ⟨t, i, k⟩) {C : List Page}
    (e : Nat → Nat) (I : List Nat) (hI : I.Nodup) (f : Nat → Nat → Nat)
    (hr : ∀ i, i ∈ I → i < d ∧ f t i ≤ e i ∧ e i ≤ d)
    (hprev : ∀ t', t = t' + 1 → ∀ i, i ∈ I → ∀ k, k < e i → f t' k = d)
    (hp : ∀ i, i ∈ I → ∀ k, f t i ≤ k → k < e i → (⟨t % L, i, k⟩ : Page) ∈ C) :
    Run d L K A ⟨f, C⟩ 0 ⟨setRows f t I e, C⟩ := by
  induction I generalizing f with
  | nil =>
    have : setRows f t [] e = f := by
      funext t' i'
      exact ite_eq_right (fun h => List.not_mem_nil h.2)
    rw [this]; exact Run.refl _
  | cons i I ih =>
    have hI' := List.nodup_cons.mp hI
    have hi := hr i List.mem_cons_self
    have hn : f t i + (e i - f t i) = e i := by omega
    have h1 := hitSeg (d := d) (L := L) (K := K) (C := C) hA i (e i - f t i) f
      ⟨hi.1, by omega, fun t' ht k _ hk => hprev t' ht i List.mem_cons_self k (by omega)⟩
      (fun p hm => by
        have := mem_segPages.mp hm
        have h := hp i List.mem_cons_self p.col this.2.2.1 (by omega)
        obtain ⟨a, b, c⟩ := p
        simp only at this h
        rw [this.1, this.2.1]; exact h)
    rw [hn] at h1
    have hne : ∀ x, x ∈ I → setRow f t i (e i) t x = f t x :=
      fun x hx => setRow_row (fun h => hI'.1 (h ▸ hx))
    have h2 := ih hI'.2 (setRow f t i (e i))
      (fun x hx => by rw [hne x hx]; exact hr x (List.mem_cons_of_mem _ hx))
      (fun t' ht x hx k hk => by
        rw [setRow_layer (by omega)]; exact hprev t' ht x (List.mem_cons_of_mem _ hx) k hk)
      (fun x hx k hk hk' => hp x (List.mem_cons_of_mem _ hx) k (by rwa [hne x hx] at hk) hk')
    have hf : setRows (setRow f t i (e i)) t I e = setRows f t (i :: I) e := by
      funext t' i'
      unfold setRows setRow
      by_cases ht : t' = t
      · by_cases hx : i' ∈ I
        · rw [ite_eq_left ⟨ht, hx⟩, ite_eq_left ⟨ht, List.mem_cons_of_mem _ hx⟩]
        · rw [ite_eq_right (fun h => hx h.2)]
          by_cases hii : i' = i
          · rw [ite_eq_left ⟨ht, hii⟩, ite_eq_left ⟨ht, hii ▸ List.mem_cons_self⟩, hii]
          · rw [ite_eq_right (fun h => hii h.2), ite_eq_right (fun h => ?_)]
            exact (List.mem_cons.mp h.2).elim hii hx
      · rw [ite_eq_right (fun h => ht h.1), ite_eq_right (fun h => ht h.1),
          ite_eq_right (fun h => ht h.1)]
    rw [hf] at h2
    exact h1.trans h2 rfl

/-- Finish one row, keeping the pages of columns `u, ..., u + s - 1` and dropping the others. -/
theorem saveRow (hA : ∀ i k, A ⟨t, i, k⟩) {C : List Page} (hC : C.Nodup) (hK : C.length < K)
    (i u s : Nat) (f : Nat → Nat → Nat) (hi : i < d) (hu : f t i ≤ u) (hs : u + s ≤ d)
    (hprev : ∀ t', t = t' + 1 → ∀ k, k < d → f t' k = d)
    (hroom : C.length + s ≤ K) (hmore : u + s < d → C.length + s < K)
    (hp : ∀ p, p ∈ C → p.mat = t % L → p.row = i → False) :
    ∃ D : List Page, D.Nodup ∧ D.length = C.length + s ∧
      (∀ p, p ∈ D ↔ p ∈ C ∨ p ∈ segPages L t i u s) ∧
      Run d L K A ⟨f, C⟩ (d - f t i) ⟨setRow f t i d, D⟩ := by
  have hfresh : ∀ a n p, p ∈ segPages L t i a n → p ∉ C := fun a n p hm hc => by
    have := mem_segPages.mp hm
    exact hp p hc this.1 this.2.1
  have opn : ∀ (g : Nat → Nat → Nat) (n : Nat), (∀ t', t' ≠ t → ∀ k, g t' k = f t' k) →
      g t i + n ≤ d → Open d g t i n := fun g n hg hn =>
    ⟨hi, hn, fun t' ht k _ hk => by
      rw [hg t' (by omega)]; exact hprev t' ht k (by omega)⟩
  -- misses up to column u
  have h1 := missSeg (d := d) (L := L) (K := K) hA hC hK i (u - f t i) f
    (opn f _ (fun _ _ _ => rfl) (by omega)) (hfresh _ _)
  have e1 : f t i + (u - f t i) = u := by omega
  rw [e1] at h1
  -- the kept columns
  obtain ⟨D, hD, hlen, hmem, h2⟩ := saveSeg (d := d) (L := L) (K := K) hA i s (setRow f t i u) C
    hC hroom (opn _ _ (fun t' h k => setRow_layer h) (by rw [setRow_same]; exact hs)) (hfresh _ _)
  rw [setRow_same] at hmem h2
  rw [setRow_setRow] at h2
  refine ⟨D, hD, hlen, hmem, ?_⟩
  by_cases hlast : u + s = d
  · rw [hlast] at h2
    exact h1.trans h2 (by omega)
  · have hlt : u + s < d := by omega
    have h3 := missSeg (d := d) (L := L) (K := K) (C := D) hA hD (by rw [hlen]; exact hmore hlt)
      i (d - (u + s)) (setRow f t i (u + s))
      (opn _ _ (fun t' h k => setRow_layer h) (by rw [setRow_same]; omega))
      (fun p hm h => by
        rw [setRow_same] at hm
        have hm' := mem_segPages.mp hm
        cases (hmem p).mp h with
        | inl h => exact hp p h hm'.1 hm'.2.1
        | inr h => have := mem_segPages.mp h; omega)
    rw [setRow_same, setRow_setRow] at h3
    have e2 : u + s + (d - (u + s)) = d := by omega
    rw [e2] at h3
    exact h1.trans (h2.trans h3 rfl) (by omega)

end

end W1.Fusion
