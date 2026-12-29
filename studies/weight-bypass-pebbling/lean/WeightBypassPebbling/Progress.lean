/-
Progress-state runs.  Because every row accumulates its columns in order, the set of executed
MACs of one sample is described by a counter per row.  `DRun` executes MACs on counters and
pages weights at the same time; it is equivalent to a topological order together with `Serve`.
-/
import WeightBypassPebbling.Model

namespace W1

/-- Row counters `prog t i` (columns finished in row `i` of layer `t`) and the weight cache. -/
structure DS where
  prog : Nat → Nat → Nat
  cache : List Page

/-- Advance row `(t, i)` by one column. -/
def bump (f : Nat → Nat → Nat) (t i : Nat) : Nat → Nat → Nat :=
  fun t' i' => if t' = t ∧ i' = i then f t i + 1 else f t' i'

/-- Row `(t, i)` can execute its next MAC. -/
def Ready (d : Nat) (f : Nat → Nat → Nat) (t i : Nat) : Prop :=
  i < d ∧ f t i < d ∧ ∀ t', t = t' + 1 → f t' (f t i) = d

/-- `DRun d L K σ o n τ`: from `σ` execute the MACs `o` in order with `n` misses, ending in `τ`. -/
inductive DRun (d L K : Nat) : DS → List Mac → Nat → DS → Prop where
  | refl (σ : DS) : DRun d L K σ [] 0 σ
  | evict {f : Nat → Nat → Nat} {C D : List Page} {o : List Mac} {n : Nat} {τ : DS} (hn : D.Nodup)
      (hs : ∀ x, x ∈ D → x ∈ C) (h : DRun d L K ⟨f, D⟩ o n τ) : DRun d L K ⟨f, C⟩ o n τ
  | hit {f : Nat → Nat → Nat} {C : List Page} {o : List Mac} {n : Nat} {τ : DS} {t i : Nat}
      (hr : Ready d f t i) (hw : (⟨t % L, i, f t i⟩ : Page) ∈ C)
      (h : DRun d L K ⟨bump f t i, C⟩ o n τ) : DRun d L K ⟨f, C⟩ (⟨t, i, f t i⟩ :: o) n τ
  | miss {f : Nat → Nat → Nat} {C : List Page} {o : List Mac} {n : Nat} {τ : DS} {t i : Nat}
      (hr : Ready d f t i) (hw : (⟨t % L, i, f t i⟩ : Page) ∉ C) (hc : C.length < K)
      (h : DRun d L K ⟨bump f t i, ⟨t % L, i, f t i⟩ :: C⟩ o n τ) :
      DRun d L K ⟨f, C⟩ (⟨t, i, f t i⟩ :: o) (n + 1) τ

/-- Nothing executed. -/
def zeroProg : Nat → Nat → Nat := fun _ _ => 0

/-- Exactly the first `T` layers complete. -/
def fullProg (d T : Nat) : Nat → Nat → Nat := fun t i => if t < T ∧ i < d then d else 0

theorem bump_same (f : Nat → Nat → Nat) (t i : Nat) : bump f t i t i = f t i + 1 := by
  simp only [bump, and_self, ite_true]

theorem bump_ne {f : Nat → Nat → Nat} {t i t' i' : Nat} (h : t' ≠ t ∨ i' ≠ i) :
    bump f t i t' i' = f t' i' := by
  have : ¬ (t' = t ∧ i' = i) := fun e => h.elim (fun h => h e.1) (fun h => h e.2)
  simp only [bump, ite_eq_right this]

theorem le_bump (f : Nat → Nat → Nat) (t i t' i' : Nat) : f t' i' ≤ bump f t i t' i' := by
  by_cases h : t' = t ∧ i' = i
  · obtain ⟨rfl, rfl⟩ := h; rw [bump_same]; exact Nat.le_succ _
  · simp only [bump, ite_eq_right h]; exact Nat.le_refl _

theorem DRun.trans {d L K : Nat} {σ τ υ : DS} {o o' : List Mac} {n n' : Nat}
    (h : DRun d L K σ o n τ) (h' : DRun d L K τ o' n' υ) : DRun d L K σ (o ++ o') (n + n') υ := by
  induction h with
  | refl σ => rw [Nat.zero_add]; exact h'
  | evict hn hs _ ih => exact .evict hn hs (ih h')
  | hit hr hw _ ih => exact .hit hr hw (ih h')
  | miss hr hw hc _ ih => rw [Nat.add_right_comm]; exact .miss hr hw hc (ih h')

theorem DRun.mono {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ) :
    ∀ t i, σ.prog t i ≤ τ.prog t i := by
  induction h with
  | refl σ => exact fun _ _ => Nat.le_refl _
  | evict _ _ _ ih => exact ih
  | hit _ _ _ ih => exact fun t i => Nat.le_trans (le_bump _ _ _ _ _) (ih t i)
  | miss _ _ _ _ ih => exact fun t i => Nat.le_trans (le_bump _ _ _ _ _) (ih t i)

/-- The paging half of a run. -/
theorem DRun.serve {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ) :
    Serve K σ.cache (o.map (Mac.page L)) n τ.cache := by
  induction h with
  | refl σ => exact .nil _
  | evict hn hs _ ih => exact .evict hn hs ih
  | hit hr hw _ ih => exact .hit hw ih
  | miss hr hw hc _ ih => exact .miss hw hc ih

/-- One counter step: which MACs are new. -/
theorem lt_bump_iff {f : Nat → Nat → Nat} {t i : Nat} {x : Mac} :
    x.col < bump f t i x.layer x.row ↔ x.col < f x.layer x.row ∨ x = ⟨t, i, f t i⟩ := by
  obtain ⟨a, b, c⟩ := x
  by_cases h : a = t ∧ b = i
  · obtain ⟨rfl, rfl⟩ := h
    rw [bump_same]
    constructor
    · intro hc
      cases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hc) with
      | inl h => exact .inl h
      | inr h => simp only at h; subst h; exact .inr rfl
    · intro hc
      cases hc with
      | inl h => exact Nat.lt_succ_of_lt h
      | inr h => injection h with _ _ h; simp only [h]; exact Nat.lt_succ_self _
  · simp only [bump, ite_eq_right h]
    constructor
    · exact .inl
    · intro hc
      cases hc with
      | inl h => exact h
      | inr e => injection e with e1 e2 _; exact absurd ⟨e1, e2⟩ h

/-- The executed list contains exactly the counter difference, once, in dependency order. -/
theorem DRun.order {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ) :
    o.Nodup ∧
    (∀ x, x ∈ o ↔ σ.prog x.layer x.row ≤ x.col ∧ x.col < τ.prog x.layer x.row) ∧
    (∀ l₁ x l₂, o = l₁ ++ x :: l₂ → ∀ y, Pred d y x →
      y.col < σ.prog y.layer y.row ∨ y ∈ l₁) := by
  have key : ∀ {f : Nat → Nat → Nat} {t i : Nat} {o : List Mac} {τ : DS} (_ : Ready d f t i)
      (_ : ∀ t' i', bump f t i t' i' ≤ τ.prog t' i')
      (_ : o.Nodup ∧
        (∀ x, x ∈ o ↔ bump f t i x.layer x.row ≤ x.col ∧ x.col < τ.prog x.layer x.row) ∧
        (∀ l₁ x l₂, o = l₁ ++ x :: l₂ → ∀ y, Pred d y x →
          y.col < bump f t i y.layer y.row ∨ y ∈ l₁)),
      ((⟨t, i, f t i⟩ :: o : List Mac).Nodup ∧
        (∀ x, x ∈ (⟨t, i, f t i⟩ :: o : List Mac) ↔
          f x.layer x.row ≤ x.col ∧ x.col < τ.prog x.layer x.row) ∧
        (∀ l₁ x l₂, (⟨t, i, f t i⟩ :: o : List Mac) = l₁ ++ x :: l₂ → ∀ y, Pred d y x →
          y.col < f y.layer y.row ∨ y ∈ l₁)) := by
    intro f t i o τ hr hm ⟨h1, h2, h3⟩
    refine ⟨List.nodup_cons.mpr ⟨fun hx => ?_, h1⟩, fun x => ?_, ?_⟩
    · have := ((h2 _).mp hx).1
      simp only [bump_same] at this
      exact absurd this (Nat.not_succ_le_self _)
    · have hb := @lt_bump_iff f t i x
      constructor
      · intro hx
        cases hx with
        | head =>
          refine ⟨Nat.le_refl _, ?_⟩
          have := hm t i
          rw [bump_same] at this
          exact this
        | tail _ hx =>
          have := (h2 x).mp hx
          exact ⟨Nat.le_trans (le_bump f t i _ _) this.1, this.2⟩
      · intro hx
        by_cases hlt : x.col < bump f t i x.layer x.row
        · cases hb.mp hlt with
          | inl h => exact absurd h (Nat.not_lt.mpr hx.1)
          | inr h => rw [h]; exact List.mem_cons_self
        · exact List.mem_cons_of_mem _ ((h2 x).mpr ⟨Nat.not_lt.mp hlt, hx.2⟩)
    · intro l₁ x l₂ he y hy
      cases l₁ with
      | nil =>
        rw [List.nil_append] at he
        injection he with he _
        subst he
        left
        cases hy with
        | inl h =>
          obtain ⟨a, b, c⟩ := h
          simp only at a b c
          rw [a, b, ← c]; exact Nat.lt_succ_self _
        | inr h =>
          obtain ⟨a, b, c⟩ := h
          simp only at a b
          have := hr.2.2 y.layer a.symm
          rw [b, this, ← c]; exact Nat.lt_succ_self _
      | cons z l₁ =>
        rw [List.cons_append] at he
        injection he with he1 he2
        cases h3 l₁ x l₂ he2 y hy with
        | inl h =>
          cases lt_bump_iff.mp h with
          | inl h => exact .inl h
          | inr h => right; rw [h, he1]; exact List.mem_cons_self
        | inr h => exact .inr (List.mem_cons_of_mem _ h)
  induction h with
  | refl σ =>
    refine ⟨List.Pairwise.nil, fun x => ⟨fun h => absurd h List.not_mem_nil, fun h =>
      absurd (Nat.lt_of_le_of_lt h.1 h.2) (Nat.lt_irrefl _)⟩, fun l₁ x l₂ h => ?_⟩
    cases l₁ <;> cases h
  | evict _ _ _ ih => exact ih
  | hit hr _ h ih => exact key hr h.mono ih
  | miss hr _ _ h ih => exact key hr h.mono ih

/-- A run from nothing to `T` complete layers is a topological order with its paging cost. -/
theorem DRun.topo {d L K T : Nat} {C E : List Page} {o : List Mac} {n : Nat}
    (h : DRun d L K ⟨zeroProg, C⟩ o n ⟨fullProg d T, E⟩) :
    IsTopo d T o ∧ Serve K C (o.map (Mac.page L)) n E := by
  obtain ⟨h1, h2, h3⟩ := h.order
  refine ⟨⟨h1, fun x => (h2 x).trans ?_, fun l₁ x l₂ he y hy => ?_⟩, h.serve⟩
  · show 0 ≤ x.col ∧ x.col < (if x.layer < T ∧ x.row < d then d else 0) ↔ _
    by_cases hx : x.layer < T ∧ x.row < d
    · rw [ite_eq_left hx]
      exact ⟨fun h => ⟨hx.1, hx.2, h.2⟩, fun h => ⟨Nat.zero_le _, h.2.2⟩⟩
    · rw [ite_eq_right hx]
      exact ⟨fun h => absurd h.2 (Nat.not_lt_zero _), fun h => absurd ⟨h.1, h.2.1⟩ hx⟩
  · cases h3 l₁ x l₂ he y hy with
    | inl h => exact absurd h (Nat.not_lt_zero _)
    | inr h => exact h

/-- Conversely every topological order with a paging run is a progress run. -/
theorem drun_of_topo {d L K T : Nat} (hd : 1 ≤ d) {o : List Mac} (ho : IsTopo d T o) {n : Nat}
    {E : List Page} (hs : Serve K [] (o.map (Mac.page L)) n E) :
    DRun d L K ⟨zeroProg, []⟩ o n ⟨fullProg d T, E⟩ := by
  have key : ∀ {C ws n E}, Serve K C ws n E → ∀ (l₁ l₂ : List Mac) (f : Nat → Nat → Nat),
      ws = l₂.map (Mac.page L) → o = l₁ ++ l₂ →
      (∀ x, x ∈ l₁ ↔ x.col < f x.layer x.row) →
      DRun d L K ⟨f, C⟩ l₂ n ⟨fullProg d T, E⟩ := by
    -- the next MAC of the order is exactly the next column of its row, and it is ready
    have next : ∀ (l₁ l₂ : List Mac) (x : Mac) (f : Nat → Nat → Nat), o = l₁ ++ x :: l₂ →
        (∀ x, x ∈ l₁ ↔ x.col < f x.layer x.row) →
        x.col = f x.layer x.row ∧ Ready d f x.layer x.row ∧
        (∀ y, y ∈ l₁ ++ [x] ↔ y.col < bump f x.layer x.row y.layer y.row) := by
      intro l₁ l₂ x f he hf
      have hv : x.Valid d T := (ho.mem_iff x).mp (by rw [he]; exact List.mem_append_right _ List.mem_cons_self)
      have hnot : x ∉ l₁ := by
        have hn := ho.nodup
        rw [he] at hn
        intro hx
        exact (List.pairwise_append.mp hn).2.2 x hx x List.mem_cons_self rfl
      have hge : f x.layer x.row ≤ x.col := Nat.not_lt.mp (fun h => hnot ((hf x).mpr h))
      have hcol : x.col = f x.layer x.row := by
        refine Nat.le_antisymm ?_ hge
        cases hc : x.col with
        | zero => exact Nat.zero_le _
        | succ c =>
          have := (hf ⟨x.layer, x.row, c⟩).mp (ho.pred_mem l₁ x l₂ he _ (.inl ⟨rfl, rfl, hc.symm⟩))
          exact this
      refine ⟨hcol, ⟨hv.2.1, hcol ▸ hv.2.2, fun t' ht' => ?_⟩, fun y => ?_⟩
      · have hp : (⟨t', x.col, d - 1⟩ : Mac) ∈ l₁ :=
          ho.pred_mem l₁ x l₂ he _ (.inr ⟨ht'.symm, rfl, Nat.sub_add_cancel hd⟩)
        have h1 : d - 1 < f t' x.col := (hf _).mp hp
        rw [← hcol]
        refine Nat.le_antisymm (Nat.not_lt.mp fun h2 => ?_) (by omega)
        have h3 : (⟨t', x.col, d⟩ : Mac) ∈ l₁ := (hf _).mpr h2
        have h4 : (⟨t', x.col, d⟩ : Mac).Valid d T :=
          (ho.mem_iff _).mp (by rw [he]; exact List.mem_append_left _ h3)
        exact absurd h4.2.2 (Nat.lt_irrefl _)
      · rw [lt_bump_iff, List.mem_append, List.mem_singleton, hf y, ← hcol]
    intro C ws n E hs
    induction hs with
    | nil C =>
      intro l₁ l₂ f hw he hf
      cases l₂ with
      | cons _ _ => cases hw
      | nil =>
        rw [List.append_nil] at he
        subst he
        have : f = fullProg d T := by
          funext t i
          simp only [fullProg]
          have hm := fun k => (hf ⟨t, i, k⟩).symm.trans (ho.mem_iff ⟨t, i, k⟩)
          simp only [Mac.Valid] at hm
          by_cases h : t < T ∧ i < d
          · rw [ite_eq_left h]
            have h1 := (hm (d - 1)).mpr ⟨h.1, h.2, by omega⟩
            have h2 : ¬ d < f t i := fun h2 => Nat.lt_irrefl _ ((hm d).mp h2).2.2
            omega
          · rw [ite_eq_right h]
            cases hz : f t i with
            | zero => rfl
            | succ m =>
              have := (hm 0).mp (by rw [hz]; exact Nat.succ_pos _)
              exact absurd ⟨this.1, this.2.1⟩ h
        rw [this]
        exact .refl _
    | evict hn hs _ ih => exact fun l₁ l₂ f hw he hf => .evict hn hs (ih l₁ l₂ f hw he hf)
    | hit hw' _ ih =>
      intro l₁ l₂ f hw he hf
      cases l₂ with
      | nil => cases hw
      | cons x l₂ =>
        rw [List.map_cons] at hw
        injection hw with hw1 hw2
        obtain ⟨hc, hr, hb⟩ := next l₁ l₂ x f he hf
        have := ih (l₁ ++ [x]) l₂ _ hw2 (by rw [he, List.append_assoc]; rfl) hb
        subst hw1
        obtain ⟨t, i, k⟩ := x
        simp only at hc hr this
        subst hc
        exact .hit hr hw' this
    | miss hw' hk _ ih =>
      intro l₁ l₂ f hw he hf
      cases l₂ with
      | nil => cases hw
      | cons x l₂ =>
        rw [List.map_cons] at hw
        injection hw with hw1 hw2
        obtain ⟨hc, hr, hb⟩ := next l₁ l₂ x f he hf
        have := ih (l₁ ++ [x]) l₂ _ hw2 (by rw [he, List.append_assoc]; rfl) hb
        subst hw1
        obtain ⟨t, i, k⟩ := x
        simp only at hc hr this
        subst hc
        exact .miss hr hw' hk this
  exact key hs [] o zeroProg rfl rfl
    (fun x => ⟨fun h => absurd h List.not_mem_nil, fun h => absurd h (Nat.not_lt_zero _)⟩)

/-- Single-sample costs are exactly the costs of progress runs. -/
theorem hcost_iff {d L T K h : Nat} (hd : 1 ≤ d) :
    HCost d L T K h ↔ ∃ o E, DRun d L K ⟨zeroProg, []⟩ o h ⟨fullProg d T, E⟩ :=
  ⟨fun ⟨o, ho, E, hs⟩ => ⟨o, E, drun_of_topo hd ho hs⟩,
    fun ⟨o, E, h⟩ => ⟨o, h.topo.1, E, h.topo.2⟩⟩

/-- A run whose layers never decrease respects the layer barrier. -/
theorem barrier_of_sorted {d T : Nat} {o : List Mac} (ho : IsTopo d T o)
    (hs : o.Pairwise (fun x y => x.layer ≤ y.layer)) : IsBarrier d T o := by
  intro l₁ x l₂ he y hy hlt
  have hm : y ∈ l₁ ++ x :: l₂ := he ▸ (ho.mem_iff y).mpr hy
  rw [he] at hs
  cases List.mem_append.mp hm with
  | inl h => exact h
  | inr h =>
    exfalso
    cases h with
    | head => exact Nat.lt_irrefl _ hlt
    | tail _ h =>
      have := (List.pairwise_cons.mp (List.pairwise_append.mp hs).2.1).1 y h
      omega

end W1
