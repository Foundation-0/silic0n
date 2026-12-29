/- Which values a lifted schedule keeps in Green, and why they fit. -/
import WeightBypassPebbling.ProjectLiftAux1

namespace W1.Proj

/-- Number of MACs of row `(t, i)` in the list `D`. -/
def prog (D : List Mac) (t i : Nat) : Nat := D.countP fun y => y.layer == t && y.row == i

def full (d : Nat) (D : List Mac) (t : Nat) : Bool := (List.range d).all fun i => prog D t i == d

def used (d : Nat) (D : List Mac) (k : Nat) : Bool :=
  (List.range d).any fun i => decide (k < prog D 0 i)

theorem full_iff {d : Nat} {D : List Mac} {t : Nat} :
    full d D t = true ↔ ∀ i, i < d → prog D t i = d := by
  unfold full
  simp only [List.all_eq_true, List.mem_range, nbeq]

theorem used_iff {d : Nat} {D : List Mac} {k : Nat} :
    used d D k = true ↔ ∃ i, i < d ∧ k < prog D 0 i := by
  unfold used
  simp only [List.any_eq_true, List.mem_range, decide_eq_true_eq]

theorem prog_snoc (D : List Mac) (x : Mac) (t i : Nat) :
    prog (D ++ [x]) t i = prog D t i + (if x.layer = t ∧ x.row = i then 1 else 0) := by
  unfold prog
  rw [List.countP_append, List.countP_cons, List.countP_nil, Nat.zero_add]
  simp only [Bool.and_eq_true, nbeq]

/-- A valid, duplicate free, predecessor closed set of MACs. -/
structure Down (d T : Nat) (D : List Mac) : Prop where
  nodup : D.Nodup
  valid : ∀ x, x ∈ D → x.Valid d T
  pred : ∀ x, x ∈ D → ∀ y, Pred d y x → y ∈ D

theorem col_down {d T : Nat} {D : List Mac} (h : Down d T D) {t i : Nat} :
    ∀ n j, (⟨t, i, j + n⟩ : Mac) ∈ D → (⟨t, i, j⟩ : Mac) ∈ D := by
  intro n
  induction n with
  | zero => exact fun _ h => h
  | succ n ih =>
    intro j hj
    exact ih j (h.pred _ hj ⟨t, i, j + n⟩ (.inl ⟨rfl, rfl, rfl⟩))

/-- Columns present in one row of `D`. -/
def cols (D : List Mac) (t i : Nat) : List Nat :=
  (D.filter fun y => y.layer == t && y.row == i).map Mac.col

theorem length_cols (D : List Mac) (t i : Nat) : (cols D t i).length = prog D t i := by
  unfold cols prog
  rw [List.length_map, List.countP_eq_length_filter]

theorem mem_cols {D : List Mac} {t i k : Nat} : k ∈ cols D t i ↔ (⟨t, i, k⟩ : Mac) ∈ D := by
  unfold cols
  simp only [List.mem_map, List.mem_filter, Bool.and_eq_true, nbeq]
  constructor
  · rintro ⟨⟨a, b, c⟩, ⟨hm, h1, h2⟩, h3⟩
    simp only at h1 h2 h3
    subst h1 h2 h3; exact hm
  · intro hm
    exact ⟨_, ⟨hm, rfl, rfl⟩, rfl⟩

theorem nodup_cols {D : List Mac} (h : D.Nodup) (t i : Nat) : (cols D t i).Nodup := by
  refine nodup_map' (List.Pairwise.filter _ h) (fun a ha b hb e => ?_)
  obtain ⟨_, ha⟩ := List.mem_filter.mp ha
  obtain ⟨_, hb⟩ := List.mem_filter.mp hb
  simp only [Bool.and_eq_true, nbeq] at ha hb
  cases a; cases b
  simp only at ha hb e
  rw [ha.1, ha.2, hb.1, hb.2, e]

theorem mem_iff_prog {d T : Nat} {D : List Mac} (h : Down d T D) {t i k : Nat} :
    (⟨t, i, k⟩ : Mac) ∈ D ↔ k < prog D t i := by
  constructor
  · intro hm
    have := length_le_of_nodup_subset (nodup_range' (k + 1)) (m := cols D t i) (fun j hj => by
      have hj := List.mem_range.mp hj
      refine mem_cols.mpr (col_down h (k - j) j ?_)
      have e : j + (k - j) = k := by omega
      rw [e]; exact hm)
    rw [List.length_range, length_cols] at this
    omega
  · intro hk
    cases decMem (⟨t, i, k⟩ : Mac) D with
    | isTrue h => exact h
    | isFalse hn =>
      have := length_le_of_nodup_subset (nodup_cols h.nodup t i) (m := List.range k) (fun j hj => by
        refine List.mem_range.mpr (Nat.lt_of_not_le (fun hkj => hn ?_))
        refine col_down h (j - k) k ?_
        have e : k + (j - k) = j := by omega
        rw [e]; exact mem_cols.mp hj)
      rw [List.length_range, length_cols] at this
      omega

theorem prog_le {d T : Nat} {D : List Mac} (h : Down d T D) (t i : Nat) : prog D t i ≤ d := by
  have := length_le_of_nodup_subset (nodup_cols h.nodup t i) (m := List.range d) (fun j hj =>
    List.mem_range.mpr (h.valid _ (mem_cols.mp hj)).2.2)
  rwa [List.length_range, length_cols] at this

theorem full_of_last {d T : Nat} {D : List Mac} (h : Down d T D) (hd : 1 ≤ d) {t r : Nat}
    (hm : (⟨t + 1, r, d - 1⟩ : Mac) ∈ D) : full d D t = true := by
  refine full_iff.mpr (fun k hk => ?_)
  have h1 : (⟨t + 1, r, k⟩ : Mac) ∈ D := by
    refine col_down h (d - 1 - k) k ?_
    have e : k + (d - 1 - k) = d - 1 := by omega
    rw [e]; exact hm
  have h2 : (⟨t, k, d - 1⟩ : Mac) ∈ D :=
    h.pred _ h1 _ (.inr ⟨rfl, rfl, by show d - 1 + 1 = d; omega⟩)
  have := (mem_iff_prog h).mp h2
  have := prog_le h t k
  omega

theorem full_far {d T : Nat} {D : List Mac} (h : Down d T D) (hd : 1 ≤ d) {t i : Nat}
    (hp : 0 < prog D (t + 2) i) : full d D t = true := by
  have h1 : (⟨t + 2, i, 0⟩ : Mac) ∈ D := (mem_iff_prog h).mpr hp
  have h2 : (⟨t + 1, 0, d - 1⟩ : Mac) ∈ D :=
    h.pred _ h1 _ (.inr ⟨rfl, rfl, by show d - 1 + 1 = d; omega⟩)
  exact full_of_last h hd h2

theorem full_mono {d T : Nat} {D : List Mac} (h : Down d T D) (hd : 1 ≤ d) {t t' : Nat}
    (hle : t ≤ t') (hf : full d D t' = true) : full d D t = true := by
  induction t' with
  | zero =>
    have : t = 0 := by omega
    exact this ▸ hf
  | succ n ih =>
    by_cases e : t = n + 1
    · exact e ▸ hf
    · refine ih (by omega) ?_
      have h0 := full_iff.mp hf 0 hd
      exact full_of_last h hd (r := 0) ((mem_iff_prog h).mpr (by omega))

def keepB (P : Params) (D : List Mac) : Val → Bool
  | .weight .. => false
  | .input s k => decide (s < P.S) && decide (k < P.d) && used P.d D k && !full P.d D 0
  | .acc s t i k => decide (s < P.S) && decide (t < P.T) && decide (i < P.d) &&
      decide (k = prog D t i) && decide (0 < k) && !full P.d D (t + 1)

theorem keep_input {P : Params} {D : List Mac} {s k : Nat} :
    keepB P D (.input s k) = true ↔
      s < P.S ∧ k < P.d ∧ used P.d D k = true ∧ ¬ full P.d D 0 = true := by
  simp only [keepB, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true', Bool.not_eq_true,
    and_assoc]

theorem keep_acc {P : Params} {D : List Mac} {s t i k : Nat} :
    keepB P D (.acc s t i k) = true ↔
      s < P.S ∧ t < P.T ∧ i < P.d ∧ k = prog D t i ∧ 0 < k ∧ ¬ full P.d D (t + 1) = true := by
  simp only [keepB, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true', Bool.not_eq_true,
    and_assoc]

def smp : Val → Nat
  | .weight .. => 0
  | .input s _ => s
  | .acc s _ _ _ => s

/-- Green slot of a non-weight value: sample, layer modulo three, row. -/
def slot : Val → Nat × Nat × Nat
  | .weight .. => (0, 0, 0)
  | .input s k => (s, 0, k)
  | .acc s t i _ => (s, (t + 1) % 3, i)

/-- The next MAC `x` of a topological order, after the prefix `D`. -/
structure Next (P : Params) (D : List Mac) (x : Mac) : Prop where
  down : Down P.d P.T D
  down' : Down P.d P.T (D ++ [x])
  valid : x.Valid P.d P.T
  preds : ∀ y, Pred P.d y x → y ∈ D
  col : prog D x.layer x.row = x.col

namespace Next
variable {P : Params} {D : List Mac} {x : Mac}

theorem d_pos (N : Next P D x) : 1 ≤ P.d := by have := N.valid.2.1; omega

theorem notFull (N : Next P D x) {t : Nat} (h : x.layer ≤ t) : ¬ full P.d D t = true := by
  intro hf
  have hf := full_mono N.down N.d_pos h hf
  have h1 := full_iff.mp hf x.row N.valid.2.1
  have h2 := N.col
  have h3 := N.valid.2.2
  omega

theorem prevCol (N : Next P D x) {t : Nat} (h : x.layer = t + 1) : prog D t x.col = P.d := by
  have hd := N.d_pos
  have hm : (⟨t, x.col, P.d - 1⟩ : Mac) ∈ D :=
    N.preds _ (.inr ⟨h.symm, rfl, by show P.d - 1 + 1 = P.d; omega⟩)
  have := (mem_iff_prog N.down).mp hm
  have := prog_le N.down t x.col
  omega

theorem prevFull (N : Next P D x) {t : Nat} (h : x.layer = t + 2) : full P.d D t = true := by
  have hd := N.d_pos
  have h1 := N.prevCol (t := t + 1) h
  exact full_of_last N.down hd (r := x.col) ((mem_iff_prog N.down).mpr (by omega))

end Next

theorem keep_slot {P : Params} {D : List Mac} (h : Down P.d P.T D) (hd : 1 ≤ P.d) {u v : Val}
    (hu : keepB P D u = true) (hv : keepB P D v = true) (e : slot u = slot v) : u = v := by
  have inacc : ∀ s k s' t i k', keepB P D (.input s k) = true → keepB P D (.acc s' t i k') = true →
      slot (.input s k) = slot (.acc s' t i k') → False := by
    intro s k s' t i k' h1 h2 e
    obtain ⟨_, _, _, h1⟩ := keep_input.mp h1
    obtain ⟨_, _, _, h3, h4, _⟩ := keep_acc.mp h2
    simp only [slot, Prod.mk.injEq] at e
    obtain ⟨n, rfl⟩ : ∃ n, t = n + 2 := ⟨t - 2, by omega⟩
    exact h1 (full_mono h hd (Nat.zero_le n) (full_far h hd (i := i) (by omega)))
  have acclt : ∀ s t i k s' t' i' k', keepB P D (.acc s t i k) = true →
      keepB P D (.acc s' t' i' k') = true → t + 3 ≤ t' → False := by
    intro s t i k s' t' i' k' h1 h2 hlt
    obtain ⟨_, _, _, _, _, h1⟩ := keep_acc.mp h1
    obtain ⟨_, _, _, h3, h4, _⟩ := keep_acc.mp h2
    obtain ⟨n, rfl⟩ : ∃ n, t' = n + 2 := ⟨t' - 2, by omega⟩
    exact h1 (full_mono h hd (t := t + 1) (t' := n) (by omega) (full_far h hd (i := i') (by omega)))
  cases u with
  | weight => exact Bool.noConfusion hu
  | input s k =>
    cases v with
    | weight => exact Bool.noConfusion hv
    | input s' k' =>
      simp only [slot, Prod.mk.injEq] at e
      rw [e.1, e.2.2]
    | acc s' t i k' => exact (inacc _ _ _ _ _ _ hu hv e).elim
  | acc s t i k =>
    cases v with
    | weight => exact Bool.noConfusion hv
    | input s' k' => exact (inacc _ _ _ _ _ _ hv hu e.symm).elim
    | acc s' t' i' k' =>
      simp only [slot, Prod.mk.injEq] at e
      obtain ⟨es, et, ei⟩ := e
      subst es ei
      by_cases htt : t = t'
      · subst htt
        have h1 := (keep_acc.mp hu).2.2.2.1
        have h2 := (keep_acc.mp hv).2.2.2.1
        rw [h1, h2]
      · by_cases hlt : t < t'
        · exact (acclt _ _ _ _ _ _ _ _ hu hv (by omega)).elim
        · exact (acclt _ _ _ _ _ _ _ _ hv hu (by omega)).elim

/-- Values possibly in Green for sample `s` before the MAC `x` writes its result. -/
def Mid (P : Params) (D : List Mac) (x : Mac) (s : Nat) (v : Val) : Prop :=
  keepB P D v = true ∨ x.layer = 0 ∧ v = .input s x.col

/-- The same after the old accumulator was replaced by the new one. -/
def Mid2 (P : Params) (D : List Mac) (x : Mac) (s : Nat) (v : Val) : Prop :=
  Mid P D x s v ∧ v ≠ .acc s x.layer x.row x.col ∨ v = .acc s x.layer x.row (x.col + 1)

theorem mid_slot {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {s : Nat} {u v : Val}
    (hu : Mid P D x s u) (hv : Mid P D x s v) (e : slot u = slot v) : u = v := by
  have hd := N.d_pos
  have new : ∀ w, x.layer = 0 → keepB P D w = true → slot (.input s x.col) = slot w →
      (.input s x.col : Val) = w := by
    intro w h0 hw e
    cases w with
    | weight => exact Bool.noConfusion hw
    | input s' k' =>
      simp only [slot, Prod.mk.injEq] at e
      rw [e.1, e.2.2]
    | acc s' t i k' =>
      obtain ⟨_, _, _, h3, h4, _⟩ := keep_acc.mp hw
      simp only [slot, Prod.mk.injEq] at e
      obtain ⟨n, rfl⟩ : ∃ n, t = n + 2 := ⟨t - 2, by omega⟩
      have := full_mono N.down hd (Nat.zero_le n) (full_far N.down hd (i := i) (by omega))
      exact absurd this (N.notFull (by omega))
  rcases hu with hu | ⟨h0, rfl⟩ <;> rcases hv with hv | ⟨h0', rfl⟩
  · exact keep_slot N.down hd hu hv e
  · exact (new u h0' hu e.symm).symm
  · exact new v h0 hv e
  · rfl

theorem mid2_slot {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {s : Nat} {u v : Val}
    (hu : Mid2 P D x s u) (hv : Mid2 P D x s v) (e : slot u = slot v) : u = v := by
  have hd := N.d_pos
  have new : ∀ w, Mid P D x s w → w ≠ .acc s x.layer x.row x.col →
      slot (.acc s x.layer x.row (x.col + 1)) = slot w → False := by
    intro w hw hne e
    rcases hw with hw | ⟨h0, rfl⟩
    · cases w with
      | weight => exact Bool.noConfusion hw
      | input s' k' =>
        obtain ⟨_, _, _, h1⟩ := keep_input.mp hw
        simp only [slot, Prod.mk.injEq] at e
        obtain ⟨n, hn⟩ : ∃ n, x.layer = n + 2 := ⟨x.layer - 2, by omega⟩
        exact h1 (full_mono N.down hd (Nat.zero_le n) (N.prevFull hn))
      | acc s' t i k' =>
        obtain ⟨_, _, _, h3, h4, h5⟩ := keep_acc.mp hw
        simp only [slot, Prod.mk.injEq] at e
        obtain ⟨es, et, ei⟩ := e
        subst es ei
        by_cases htt : t = x.layer
        · subst htt
          rw [N.col] at h3
          exact hne (by rw [h3])
        · by_cases hlt : x.layer < t
          · obtain ⟨n, rfl⟩ : ∃ n, t = n + 2 := ⟨t - 2, by omega⟩
            have := full_far N.down hd (t := n) (i := x.row) (by omega)
            exact N.notFull (by omega) this
          · obtain ⟨n, hn⟩ : ∃ n, x.layer = n + 2 := ⟨x.layer - 2, by omega⟩
            exact h5 (full_mono N.down hd (by omega) (N.prevFull hn))
    · simp only [slot, Prod.mk.injEq] at e
      omega
  rcases hu with ⟨hu, hu'⟩ | rfl <;> rcases hv with ⟨hv, hv'⟩ | rfl
  · exact mid_slot N hu hv e
  · exact (new u hu hu' e.symm).elim
  · exact (new v hv hv' e).elim
  · rfl

theorem keep_next {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {v : Val}
    (h : keepB P (D ++ [x]) v = true) :
    v = .acc (smp v) x.layer x.row (x.col + 1) ∨
      v ≠ .acc (smp v) x.layer x.row x.col ∧ Mid P D x (smp v) v := by
  have mono : ∀ t, full P.d D t = true → full P.d (D ++ [x]) t = true := by
    intro t ht
    refine full_iff.mpr (fun i hi => ?_)
    have h1 := full_iff.mp ht i hi
    have h2 := prog_le N.down' t i
    rw [prog_snoc] at h2 ⊢
    omega
  cases v with
  | weight => exact Bool.noConfusion h
  | input s k =>
    refine .inr ⟨fun e => Val.noConfusion e, ?_⟩
    obtain ⟨hs, hk, hu, hf⟩ := keep_input.mp h
    cases hu' : used P.d D k with
    | true => exact .inl (keep_input.mpr ⟨hs, hk, hu', fun hf' => hf (mono _ hf')⟩)
    | false =>
      obtain ⟨i, hi, hki⟩ := used_iff.mp hu
      rw [prog_snoc] at hki
      have hle : ¬ k < prog D 0 i := fun hlt => by
        have := used_iff.mpr ⟨i, hi, hlt⟩
        rw [hu'] at this; exact Bool.noConfusion this
      by_cases hc : x.layer = 0 ∧ x.row = i
      · rw [ite_eq_left hc] at hki
        have h2 := N.col
        rw [hc.1, hc.2] at h2
        have : k = x.col := by omega
        exact .inr ⟨hc.1, by rw [this]; rfl⟩
      · rw [ite_eq_right hc] at hki
        exact absurd hki hle
  | acc s t i k =>
    obtain ⟨hs, ht, hi, hk, hpos, hf⟩ := keep_acc.mp h
    rw [prog_snoc] at hk
    by_cases hc : x.layer = t ∧ x.row = i
    · rw [ite_eq_left hc] at hk
      obtain ⟨rfl, rfl⟩ := hc
      rw [N.col] at hk
      exact .inl (by rw [hk]; rfl)
    · rw [ite_eq_right hc, Nat.add_zero] at hk
      refine .inr ⟨fun e => ?_, .inl (keep_acc.mpr ⟨hs, ht, hi, hk, hpos,
        fun hf' => hf (mono _ hf')⟩)⟩
      injection e with _ e1 e2 _
      exact hc ⟨e1.symm, e2.symm⟩

/-! capacity -/

def base (P : Params) (m : Bool) : List Val :=
  if m then (allPages P.L P.d).map wt else []

theorem base_weight {P : Params} {m : Bool} {v : Val} (h : v ∈ base P m) : v.isWeight = true := by
  cases m
  · exact absurd h List.not_mem_nil
  · obtain ⟨p, _, rfl⟩ := List.mem_map.mp h; rfl

theorem length_base (P : Params) (m : Bool) :
    (base P m).length = if m then P.L * P.d * P.d else 0 := by
  cases m
  · rfl
  · show ((allPages P.L P.d).map wt).length = P.L * P.d * P.d
    rw [List.length_map, length_allPages]

/-- Everything Green may hold while the samples run the MAC `x`; `φ s` says sample `s` moved on. -/
def Q (P : Params) (m : Bool) (D : List Mac) (x : Mac) (φ : Nat → Bool) (v : Val) : Prop :=
  v ∈ base P m ∨ v.isWeight = false ∧ smp v < P.S ∧
    (φ (smp v) = true ∧ Mid2 P D x (smp v) v ∨ φ (smp v) = false ∧ Mid P D x (smp v) v)

def slots (S d : Nat) : List (Nat × Nat × Nat) :=
  (List.range S).flatMap fun s => (List.range 3).flatMap fun r =>
    (List.range d).map fun i => (s, r, i)

theorem length_slots (S d : Nat) : (slots S d).length = S * (3 * d) := by
  unfold slots
  rw [length_flatMap_const (c := 3 * d), List.length_range]
  intro s _
  rw [length_flatMap_const (c := d), List.length_range]
  intro r _
  rw [List.length_map, List.length_range]

theorem cap {P : Params} {m : Bool} {D : List Mac} {x : Mac} (N : Next P D x) {φ : Nat → Bool}
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p)
    {l : List Val} (hl : l.Nodup) (h : ∀ v, v ∈ l → Q P m D x φ v) : l.length ≤ P.p := by
  have split : (l.filter Val.isWeight).length + (l.filter fun v => !v.isWeight).length
      = l.length := by
    clear hl h
    induction l with
    | nil => rfl
    | cons a l ih =>
      cases ha : a.isWeight <;>
        simp only [List.filter_cons, ha, Bool.not_false, Bool.not_true, Bool.false_eq_true,
          ite_false, ite_true, List.length_cons] <;> omega
  have h1 : (l.filter Val.isWeight).length ≤ (base P m).length := by
    refine length_le_of_nodup_subset (List.Pairwise.filter _ hl) (fun v hv => ?_)
    obtain ⟨hv, hw⟩ := List.mem_filter.mp hv
    cases h v hv with
    | inl h => exact h
    | inr h => rw [h.1] at hw; exact Bool.noConfusion hw
  have non : ∀ v, v ∈ l.filter (fun v => !v.isWeight) → v.isWeight = false ∧ smp v < P.S ∧
      (φ (smp v) = true ∧ Mid2 P D x (smp v) v ∨ φ (smp v) = false ∧ Mid P D x (smp v) v) := by
    intro v hv
    obtain ⟨hv, hw⟩ := List.mem_filter.mp hv
    cases h v hv with
    | inl h => rw [base_weight h] at hw; exact Bool.noConfusion hw
    | inr h => exact h
  have hsmp : ∀ v : Val, v.isWeight = false → (slot v).1 = smp v := by
    intro v hv
    cases v
    · exact Bool.noConfusion hv
    · rfl
    · rfl
  have nd : ((l.filter fun v => !v.isWeight).map slot).Nodup := by
    refine nodup_map' (List.Pairwise.filter _ hl) (fun u hu v hv e => ?_)
    obtain ⟨wu, _, hu⟩ := non u hu
    obtain ⟨wv, _, hv⟩ := non v hv
    have es : smp u = smp v := by rw [← hsmp u wu, ← hsmp v wv, e]
    rw [← es] at hv
    rcases hu with ⟨h1, hu⟩ | ⟨h1, hu⟩ <;> rcases hv with ⟨h2, hv⟩ | ⟨h2, hv⟩
    · exact mid2_slot N hu hv e
    · rw [h1] at h2; exact Bool.noConfusion h2
    · rw [h1] at h2; exact Bool.noConfusion h2
    · exact mid_slot N hu hv e
  have h2 := length_le_of_nodup_subset nd (m := slots P.S P.d) (fun y hy => by
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hy
    obtain ⟨wv, hs, hm⟩ := non v hv
    have mem : ∀ a r i, a < P.S → r < 3 → i < P.d → (a, r, i) ∈ slots P.S P.d := by
      intro a r i ha hr hi
      exact List.mem_flatMap.mpr ⟨a, List.mem_range.mpr ha, List.mem_flatMap.mpr
        ⟨r, List.mem_range.mpr hr, List.mem_map.mpr ⟨i, List.mem_range.mpr hi, rfl⟩⟩⟩
    have old : ∀ w, keepB P D w = true → smp w < P.S → slot w ∈ slots P.S P.d := by
      intro w hw hs
      cases w with
      | weight => exact Bool.noConfusion hw
      | input a k => exact mem _ _ _ hs (by omega) (keep_input.mp hw).2.1
      | acc a t i k =>
        exact mem _ _ _ hs (Nat.mod_lt _ (by omega)) (keep_acc.mp hw).2.2.1
    have mid : ∀ w, Mid P D x (smp v) w → w = v → slot w ∈ slots P.S P.d := by
      intro w hw e
      rcases hw with hw | ⟨_, hw⟩
      · exact old w hw (e ▸ hs)
      · rw [hw]; exact mem _ _ _ hs (by omega) N.valid.2.2
    rcases hm with ⟨_, hm⟩ | ⟨_, hm⟩
    · rcases hm with ⟨hm, _⟩ | hm
      · exact mid v hm rfl
      · have e : slot v = (smp v, (x.layer + 1) % 3, x.row) := by
          generalize smp v = a at hm ⊢
          subst hm; rfl
        rw [e]
        exact mem _ _ _ hs (Nat.mod_lt _ (by omega)) N.valid.2.1
    · exact mid v hm rfl)
  rw [List.length_map, length_slots] at h2
  rw [length_base] at h1
  have e : P.S * (3 * P.d) = 3 * P.d * P.S := Nat.mul_comm _ _
  omega

end W1.Proj
