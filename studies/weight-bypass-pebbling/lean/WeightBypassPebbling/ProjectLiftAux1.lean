/- Lower bound side of the projection/lifting theorem. -/
import WeightBypassPebbling.Model

namespace W1.Proj

def wt (p : Page) : Val := .weight p.mat p.row p.col

def allPages (L d : Nat) : List Page :=
  (List.range L).flatMap fun m => (List.range d).flatMap fun i =>
    (List.range d).map fun k => ⟨m, i, k⟩

theorem mem_allPages {L d : Nat} {p : Page} :
    p ∈ allPages L d ↔ p.mat < L ∧ p.row < d ∧ p.col < d := by
  unfold allPages
  simp only [List.mem_flatMap, List.mem_map, List.mem_range]
  constructor
  · rintro ⟨m, hm, i, hi, k, hk, rfl⟩
    exact ⟨hm, hi, hk⟩
  · intro h
    exact ⟨p.mat, h.1, p.row, h.2.1, p.col, h.2.2, rfl⟩

theorem nodup_allPages (L d : Nat) : (allPages L d).Nodup := by
  unfold allPages
  refine nodup_flatMap' (nodup_range' L) (fun m _ => ?_) (fun a _ c _ z hz hz' => ?_)
  · refine nodup_flatMap' (nodup_range' d) (fun i _ => ?_) (fun a _ c _ z hz hz' => ?_)
    · exact nodup_map' (nodup_range' d) (fun a _ c _ h => (Page.mk.inj h).2.2)
    · obtain ⟨k, _, rfl⟩ := List.mem_map.mp hz
      obtain ⟨k', _, h⟩ := List.mem_map.mp hz'
      exact (Page.mk.inj h).2.1.symm
  · obtain ⟨i, _, hz⟩ := List.mem_flatMap.mp hz
    obtain ⟨i', _, hz'⟩ := List.mem_flatMap.mp hz'
    obtain ⟨k, _, rfl⟩ := List.mem_map.mp hz
    obtain ⟨k', _, h⟩ := List.mem_map.mp hz'
    exact (Page.mk.inj h).1.symm

theorem length_allPages (L d : Nat) : (allPages L d).length = L * d * d := by
  unfold allPages
  rw [length_flatMap_const (c := d * d), List.length_range, Nat.mul_assoc]
  intro m _
  rw [length_flatMap_const (c := d), List.length_range]
  intro i _
  rw [List.length_map, List.length_range]

theorem wt_inj {a b : Page} (h : wt a = wt b) : a = b := by
  cases a; cases b
  unfold wt at h
  injection h with h1 h2 h3
  subst h1 h2 h3; rfl

/-! counting (choice free) -/

theorem nbeq {a b : Nat} : (a == b) = true ↔ a = b := decide_eq_true_iff

theorem nbeq_self (a : Nat) : (a == a) = true := decide_eq_true rfl

theorem nbeq_false {a b : Nat} (h : a ≠ b) : (a == b) = false := decide_eq_false h

theorem countP_zero {α : Type} {p : α → Bool} {l : List α} :
    l.countP p = 0 ↔ ∀ a, a ∈ l → ¬ p a = true := by
  induction l with
  | nil => exact ⟨fun _ _ h => absurd h List.not_mem_nil, fun _ => rfl⟩
  | cons b l ih =>
    rw [List.countP_cons]
    cases hb : p b
    · simp only [Bool.false_eq_true, ite_false, Nat.add_zero, ih, List.mem_cons]
      constructor
      · intro h a ha
        cases ha with
        | inl e => rw [e, hb]; exact Bool.noConfusion
        | inr e => exact h a e
      · exact fun h a ha => h a (.inr ha)
    · simp only [ite_true]
      exact ⟨fun h => by omega, fun h => absurd hb (h b List.mem_cons_self)⟩

theorem countP_le_add {α : Type} {p q r : α → Bool} {l : List α}
    (h : ∀ x, x ∈ l → p x = true → q x = true ∨ r x = true) :
    l.countP p ≤ l.countP q + l.countP r := by
  induction l with
  | nil => exact Nat.zero_le _
  | cons a l ih =>
    have ih' := ih (fun x hx => h x (List.mem_cons_of_mem _ hx))
    have ha := h a List.mem_cons_self
    simp only [List.countP_cons]
    cases hp : p a
    · simp only [Bool.false_eq_true, ite_false]; omega
    · cases ha hp with
      | inl hq => simp only [hq, ite_true]; omega
      | inr hr => simp only [hr, ite_true]; omega

theorem countP_lt {α : Type} {p q : α → Bool} {l : List α} {a : α}
    (h : ∀ x, x ∈ l → p x = true → q x = true) (ha : a ∈ l) (hq : q a = true)
    (hp : p a = false) : l.countP p + 1 ≤ l.countP q := by
  induction l with
  | nil => exact absurd ha List.not_mem_nil
  | cons b l ih =>
    have h' : ∀ x, x ∈ l → p x = true → q x = true := fun x hx => h x (List.mem_cons_of_mem _ hx)
    simp only [List.countP_cons]
    cases ha with
    | head =>
      have := List.countP_mono_left h'
      simp only [hp, hq, Bool.false_eq_true, ite_false, ite_true]; omega
    | tail _ ha =>
      have := ih h' ha
      cases hpb : p b
      · simp only [Bool.false_eq_true, ite_false]; omega
      · simp only [h b List.mem_cons_self hpb, ite_true]; omega

theorem countP_le_one {α : Type} {p : α → Bool} {l : List α} (hl : l.Nodup)
    (h : ∀ x y, p x = true → p y = true → x = y) : l.countP p ≤ 1 := by
  induction l with
  | nil => exact Nat.zero_le _
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    rw [List.countP_cons]
    cases hp : p a
    · simp only [Bool.false_eq_true, ite_false]; exact ih hc.2
    · have : l.countP p = 0 := by
        rw [countP_zero]
        intro x hx hpx
        exact hc.1 (h x a hpx hp ▸ hx)
      simp only [this, ite_true]; omega

/-! traffic -/

/-- DRAM crossing: `false` is a read, `true` a write. -/
def key : Move → Option (Bool × Val)
  | .read v => some (false, v)
  | .readGreen v => some (false, v)
  | .write v => some (true, v)
  | .writeGreen v => some (true, v)
  | _ => none

theorem dramCost_nil : dramCost [] = 0 := rfl

theorem dramCost_cons (m : Move) (ms : List Move) : dramCost (m :: ms) = m.cost + dramCost ms := by
  unfold dramCost; rw [List.map_cons, List.sum_cons]

theorem dramCost_append (a c : List Move) : dramCost (a ++ c) = dramCost a + dramCost c := by
  unfold dramCost; rw [List.map_append, List.sum_append]

theorem dramCost_eq_keys (ms : List Move) : dramCost ms = (ms.filterMap key).length := by
  induction ms with
  | nil => rfl
  | cons m ms ih =>
    rw [dramCost_cons, ih]
    cases m <;> simp only [Move.cost, key, List.filterMap_cons, List.length_cons] <;> omega

/-! provenance -/

/-- `F Rd d L s t i k`: everything needed for the first `k` MACs of row `i`, layer `t`, was read. -/
def F (Rd : Val → Prop) (d L s : Nat) : Nat → Nat → Nat → Prop
  | 0, i, k => ∀ j, j < k → Rd (.weight (0 % L) i j) ∧ Rd (.input s j)
  | t + 1, i, k => ∀ j, j < k → Rd (.weight ((t + 1) % L) i j) ∧ F Rd d L s t j d

def Prov (Rd : Val → Prop) (d L : Nat) : Val → Prop
  | .weight m i k => Rd (.weight m i k)
  | .input s k => Rd (.input s k)
  | .acc s t i k => F Rd d L s t i k

theorem F_zero (Rd : Val → Prop) (d L s t i : Nat) : F Rd d L s t i 0 := by
  cases t <;> exact fun j hj => absurd hj (Nat.not_lt_zero j)

theorem F_succ {Rd : Val → Prop} {d L s t i k : Nat} (h : F Rd d L s t i k)
    (hw : Rd (.weight (t % L) i k)) (ho : Prov Rd d L (operand d s t k)) :
    F Rd d L s t i (k + 1) := by
  cases t with
  | zero =>
    intro j hj
    by_cases hjk : j = k
    · subst hjk; exact ⟨hw, ho⟩
    · exact h j (by omega)
  | succ t =>
    intro j hj
    by_cases hjk : j = k
    · subst hjk; exact ⟨hw, ho⟩
    · exact h j (by omega)

def Good (Rd : Val → Prop) (d L : Nat) (σ : Mem) : Prop :=
  (∀ v, v ∈ σ.sram ∨ v ∈ σ.green → Prov Rd d L v) ∧
  (∀ s t i k, Val.acc s t i k ∈ σ.blue → F Rd d L s t i k)

theorem good_step {P : Params} {Rd : Val → Prop} {σ : Mem} {m : Move}
    (h : Good Rd P.d P.L σ) (he : Enabled P σ m)
    (hr : ∀ v, key m = some (false, v) → v.isWeight = true ∨ (∃ s k, v = .input s k) → Rd v) :
    Good Rd P.d P.L (σ.apply m) := by
  obtain ⟨h1, h2⟩ := h
  have hread : ∀ v, key m = some (false, v) → v ∈ σ.blue → Prov Rd P.d P.L v := by
    intro v hk hv
    cases v with
    | weight a i k => exact hr _ hk (.inl rfl)
    | input s k => exact hr _ hk (.inr ⟨s, k, rfl⟩)
    | acc s t i k => exact h2 _ _ _ _ hv
  have hs : ∀ u, u ∈ σ.sram → Prov Rd P.d P.L u := fun u hu => h1 u (.inl hu)
  have hg : ∀ u, u ∈ σ.green → Prov Rd P.d P.L u := fun u hu => h1 u (.inr hu)
  have sramCons : ∀ v, Prov Rd P.d P.L v → ∀ l : List Val, (∀ u, u ∈ l → Prov Rd P.d P.L u) →
      ∀ u, u ∈ v :: l → Prov Rd P.d P.L u := by
    intro v hv l hl u hu
    cases List.mem_cons.mp hu with
    | inl e => exact e ▸ hv
    | inr e => exact hl u e
  have mk : ∀ (a g c : List Val), (∀ u, u ∈ a → Prov Rd P.d P.L u) →
      (∀ u, u ∈ g → Prov Rd P.d P.L u) →
      (∀ s t i k, Val.acc s t i k ∈ c → F Rd P.d P.L s t i k) →
      Good Rd P.d P.L ⟨a, g, c⟩ := by
    intro a g c ha hg hc
    exact ⟨fun v hv => hv.elim (ha v) (hg v), hc⟩
  have writes : ∀ v, Prov Rd P.d P.L v → ∀ s t i k, Val.acc s t i k ∈ v :: σ.blue →
      F Rd P.d P.L s t i k := by
    intro v hv s t i k hm
    cases List.mem_cons.mp hm with
    | inl e => subst e; exact hv
    | inr e => exact h2 _ _ _ _ e
  cases m with
  | read v => exact mk _ _ _ (sramCons v (hread v rfl he) _ hs) hg h2
  | readGreen v => exact mk _ _ _ hs (sramCons v (hread v rfl he.1) _ hg) h2
  | write v => exact mk _ _ _ hs hg (writes v (hs v he))
  | writeGreen v => exact mk _ _ _ hs hg (writes v (hg v he))
  | toGreen v => exact mk _ _ _ hs (sramCons v (hs v he.1) _ hg) h2
  | toSram v => exact mk _ _ _ (sramCons v (hg v he) _ hs) hg h2
  | dupSram v => exact mk _ _ _ (sramCons v (hs v he) _ hs) hg h2
  | dupGreen v => exact mk _ _ _ hs (sramCons v (hg v he) _ hg) h2
  | dropSram v => exact mk _ _ _ (fun u hu => hs u (mem_of_mem_erase' hu)) hg h2
  | dropGreen v => exact mk _ _ _ hs (fun u hu => hg u (mem_of_mem_erase' hu)) h2
  | zero s t i => exact mk _ _ _ (sramCons (.acc s t i 0) (F_zero Rd _ _ _ _ _) _ hs) hg h2
  | mac s t i k =>
    refine mk _ _ _ (sramCons _ ?_ _ (fun u hu => hs u (mem_of_mem_erase' hu))) hg h2
    exact F_succ (hs _ he.2.2.2) (hs _ he.2.1) (hs _ he.2.2.1)

theorem good_exec {P : Params} {Rd : Val → Prop} {σ τ : Mem} {ms : List Move}
    (h : Exec P σ ms τ) (hg : Good Rd P.d P.L σ)
    (hr : ∀ v, (false, v) ∈ ms.filterMap key → Rd v) : Good Rd P.d P.L τ := by
  induction h with
  | nil σ => exact hg
  | cons he hf ht ih =>
    refine ih (good_step hg he (fun v hk _ => hr v ?_)) (fun v hv => hr v ?_)
    · exact List.mem_filterMap.mpr ⟨_, List.mem_cons_self, hk⟩
    · obtain ⟨m', hm, hk⟩ := List.mem_filterMap.mp hv
      exact List.mem_filterMap.mpr ⟨m', List.mem_cons_of_mem _ hm, hk⟩

theorem not_acc_sources (P : Params) (s t i k : Nat) : Val.acc s t i k ∉ sources P := by
  intro h
  unfold sources at h
  simp only [List.mem_append, List.mem_flatMap, List.mem_map] at h
  rcases h with ⟨_, _, _, _, _, _, h⟩ | ⟨_, _, _, _, h⟩ <;> exact Val.noConfusion h

theorem written_exec {P : Params} {σ τ : Mem} {ms : List Move} (h : Exec P σ ms τ) (v : Val)
    (hv : v ∈ τ.blue) : v ∈ σ.blue ∨ (true, v) ∈ ms.filterMap key := by
  induction h with
  | nil σ => exact .inl hv
  | @cons σ τ m ms he hf ht ih =>
    have up : (true, v) ∈ ms.filterMap key → (true, v) ∈ (m :: ms).filterMap key := by
      intro hh
      obtain ⟨m', hm, hk⟩ := List.mem_filterMap.mp hh
      exact List.mem_filterMap.mpr ⟨m', List.mem_cons_of_mem _ hm, hk⟩
    have here : key m = some (true, v) → (true, v) ∈ (m :: ms).filterMap key :=
      fun hk => List.mem_filterMap.mpr ⟨m, List.mem_cons_self, hk⟩
    cases ih hv with
    | inr h => exact .inr (up h)
    | inl h =>
      cases m with
      | write u =>
        cases List.mem_cons.mp h with
        | inl e => exact .inr (here (e ▸ rfl))
        | inr e => exact .inl e
      | writeGreen u =>
        cases List.mem_cons.mp h with
        | inl e => exact .inr (here (e ▸ rfl))
        | inr e => exact .inl e
      | _ => exact .inl h

/-- What completeness forces: outputs are written and every ancestor was read. -/
theorem forced {P : Params} (hd : 1 ≤ P.d) (hT : 1 ≤ P.T) {ms : List Move}
    (h : Schedule P ms) :
    (∀ s, s < P.S → ∀ i, i < P.d → (true, output P s i) ∈ ms.filterMap key) ∧
    (∀ s, s < P.S → ∀ t, t < P.T → ∀ i, i < P.d →
      F (fun v => (false, v) ∈ ms.filterMap key) P.d P.L s t i P.d) := by
  obtain ⟨τ, he, hc⟩ := h
  have hw : ∀ s, s < P.S → ∀ i, i < P.d → (true, output P s i) ∈ ms.filterMap key := by
    intro s hs i hi
    cases written_exec he _ (hc s hs i hi) with
    | inl h => exact absurd h (not_acc_sources P _ _ _ _)
    | inr h => exact h
  refine ⟨hw, fun s hs t ht => ?_⟩
  have hg : Good (fun v => (false, v) ∈ ms.filterMap key) P.d P.L τ := by
    refine good_exec he ⟨fun v hv => ?_, fun s t i k hm => ?_⟩ (fun v hv => hv)
    · cases hv with
      | inl h => exact absurd h List.not_mem_nil
      | inr h => exact absurd h List.not_mem_nil
    · exact absurd hm (not_acc_sources P _ _ _ _)
  have key1 : ∀ n t, t + n + 1 = P.T → ∀ i, i < P.d →
      F (fun v => (false, v) ∈ ms.filterMap key) P.d P.L s t i P.d := by
    intro n
    induction n with
    | zero =>
      intro t ht i hi
      have h := hg.2 _ _ _ _ (hc s hs i hi)
      have e : P.T - 1 = t := by omega
      rw [e] at h; exact h
    | succ n ih =>
      intro t ht i hi
      have h := ih (t + 1) (by omega) 0 (by omega)
      exact (h i hi).2
  intro i hi
  exact key1 (P.T - 1 - t) t (by omega) i hi

theorem F_weight {Rd : Val → Prop} {d L s t i k : Nat} (h : F Rd d L s t i k) :
    ∀ j, j < k → Rd (.weight (t % L) i j) := by
  cases t with
  | zero => exact fun j hj => (h j hj).1
  | succ t => exact fun j hj => (h j hj).1

/-! keys that completeness forces -/

def inKeys (S d : Nat) : List (Bool × Val) :=
  (List.range S).flatMap fun s => (List.range d).map fun k => (false, Val.input s k)

def outKeys (P : Params) : List (Bool × Val) :=
  (List.range P.S).flatMap fun s => (List.range P.d).map fun i => (true, output P s i)

theorem nodup_grid {α : Type} (S d : Nat) (f : Nat → Nat → α)
    (h : ∀ s k s' k', f s k = f s' k' → s = s' ∧ k = k') :
    ((List.range S).flatMap fun s => (List.range d).map fun k => f s k).Nodup := by
  refine nodup_flatMap' (nodup_range' S) (fun s _ => ?_) (fun a _ c _ z hz hz' => ?_)
  · exact nodup_map' (nodup_range' d) (fun a _ c _ e => (h _ _ _ _ e).2)
  · obtain ⟨k, _, rfl⟩ := List.mem_map.mp hz
    obtain ⟨k', _, e⟩ := List.mem_map.mp hz'
    exact (h _ _ _ _ e).1.symm

theorem length_grid {α : Type} (S d : Nat) (f : Nat → Nat → α) :
    ((List.range S).flatMap fun s => (List.range d).map fun k => f s k).length = S * d := by
  rw [length_flatMap_const (c := d), List.length_range]
  intro m _
  rw [List.length_map, List.length_range]

def ioKeys (P : Params) : List (Bool × Val) := inKeys P.S P.d ++ outKeys P

theorem nodup_ioKeys (P : Params) : (ioKeys P).Nodup := by
  refine nodup_append' (nodup_grid _ _ _ ?_) (nodup_grid _ _ _ ?_) ?_
  · intro s k s' k' e
    injection e with _ e
    injection e with e1 e2
    exact ⟨e1, e2⟩
  · intro s k s' k' e
    injection e with _ e
    unfold output at e
    injection e with e1 _ e2
    exact ⟨e1, e2⟩
  · intro x hx hy
    obtain ⟨_, _, hx⟩ := List.mem_flatMap.mp hx
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
    obtain ⟨_, _, hy⟩ := List.mem_flatMap.mp hy
    obtain ⟨_, _, e⟩ := List.mem_map.mp hy
    exact Bool.noConfusion (Prod.mk.inj e).1

theorem length_ioKeys (P : Params) : (ioKeys P).length = 2 * P.d * P.S := by
  unfold ioKeys inKeys outKeys
  rw [List.length_append, length_grid, length_grid, Nat.mul_assoc, Nat.mul_comm P.S]
  omega

theorem ioKeys_sub {P : Params} (hd : 1 ≤ P.d) (hT : 1 ≤ P.T) {ms : List Move}
    (h : Schedule P ms) : ∀ x, x ∈ ioKeys P → x ∈ ms.filterMap key := by
  obtain ⟨hw, hf⟩ := forced hd hT h
  intro x hx
  cases List.mem_append.mp hx with
  | inl hx =>
    obtain ⟨s, hs, hx⟩ := List.mem_flatMap.mp hx
    obtain ⟨k, hk, rfl⟩ := List.mem_map.mp hx
    exact (hf s (List.mem_range.mp hs) 0 (by omega) 0 (by omega) k (List.mem_range.mp hk)).2
  | inr hx =>
    obtain ⟨s, hs, hx⟩ := List.mem_flatMap.mp hx
    obtain ⟨k, hk, rfl⟩ := List.mem_map.mp hx
    exact hw s (List.mem_range.mp hs) k (List.mem_range.mp hk)

def isWR (x : Bool × Val) : Bool := !x.1 && x.2.isWeight

theorem io_add_weightReads {P : Params} (hd : 1 ≤ P.d) (hT : 1 ≤ P.T) {ms : List Move}
    (h : Schedule P ms) : 2 * P.d * P.S + (ms.filterMap key).countP isWR ≤ dramCost ms := by
  have h1 : (ioKeys P).length ≤ ((ms.filterMap key).filter (fun x => !isWR x)).length := by
    refine length_le_of_nodup_subset (nodup_ioKeys P) (fun x hx => ?_)
    refine List.mem_filter.mpr ⟨ioKeys_sub hd hT h x hx, ?_⟩
    cases List.mem_append.mp hx with
    | inl hx =>
      obtain ⟨s, _, hx⟩ := List.mem_flatMap.mp hx
      obtain ⟨k, _, rfl⟩ := List.mem_map.mp hx
      rfl
    | inr hx =>
      obtain ⟨s, _, hx⟩ := List.mem_flatMap.mp hx
      obtain ⟨k, _, rfl⟩ := List.mem_map.mp hx
      rfl
  have h2 : (ms.filterMap key).countP isWR +
      ((ms.filterMap key).filter (fun x => !isWR x)).length = (ms.filterMap key).length := by
    generalize ms.filterMap key = l
    induction l with
    | nil => rfl
    | cons a l ih =>
      cases ha : isWR a <;>
        simp only [List.countP_cons, List.filter_cons, ha, Bool.not_false, Bool.not_true,
          Bool.false_eq_true, ite_false, ite_true, List.length_cons] <;> omega
  rw [length_ioKeys] at h1
  rw [dramCost_eq_keys]; omega

/-! the single-sample walk -/

def Closed (d : Nat) (o : List Mac) : Prop :=
  ∀ l₁ x l₂, o = l₁ ++ x :: l₂ → ∀ y, Pred d y x → y ∈ l₁

theorem closed_snoc {d : Nat} {o : List Mac} {x : Mac} (h : Closed d o)
    (hx : ∀ y, Pred d y x → y ∈ o) : Closed d (o ++ [x]) := by
  intro l₁ z l₂ e y hy
  rcases List.eq_nil_or_concat l₂ with rfl | ⟨l, a, rfl⟩
  · have := List.append_inj' e rfl
    obtain ⟨e1, e2⟩ := this
    injection e2 with e2
    subst e1 e2; exact hx y hy
  · have e' : o ++ [x] = (l₁ ++ z :: l) ++ [a] := by
      rw [e, List.concat_eq_append, List.append_assoc, List.cons_append]
    exact h l₁ z l (List.append_inj' e' rfl).1 y hy

def Seen (σ : Mem) (v : Val) : Prop := v ∈ σ.sram ∨ v ∈ σ.green ∨ v ∈ σ.blue

def AccOK (o : List Mac) (σ : Mem) : Prop :=
  ∀ t i k, Seen σ (.acc 0 t i k) → ∀ j, j < k → (⟨t, i, j⟩ : Mac) ∈ o

structure Inv (P : Params) (o : List Mac) (C : List Page) (σ : Mem) : Prop where
  cn : C.Nodup
  cs : ∀ c, c ∈ C → wt c ∈ σ.sram
  on : o.Nodup
  ov : ∀ x, x ∈ o → x.Valid P.d P.T
  oc : Closed P.d o
  acc : AccOK o σ
  gw : ∀ v, v ∈ σ.green → v.isWeight = false
  len : σ.sram.length ≤ 3 + P.b

def cachedB (σ : Mem) (c : Page) : Bool := @decide (wt c ∈ σ.sram) (decMem _ _)

theorem cachedB_iff {σ : Mem} {c : Page} : cachedB σ c = true ↔ wt c ∈ σ.sram := by
  unfold cachedB; exact @decide_eq_true_iff _ (decMem _ _)

def inC (C : List Page) (c : Page) : Bool := @decide (c ∈ C) (decMem _ _)

theorem inC_iff {C : List Page} {c : Page} : inC C c = true ↔ c ∈ C := by
  unfold inC; exact @decide_eq_true_iff _ (decMem _ _)

/-- Weights sitting in SRAM that the lazy cache has not paid for yet. -/
def phi (P : Params) (σ : Mem) (C : List Page) : Nat :=
  (allPages P.L P.d).countP fun c => cachedB σ c && !inC C c

theorem phi_true {σ : Mem} {C : List Page} {c : Page} :
    (cachedB σ c && !inC C c) = true ↔ wt c ∈ σ.sram ∧ c ∉ C := by
  rw [Bool.and_eq_true, Bool.not_eq_true', cachedB_iff, ← Bool.not_eq_true, inC_iff]

/-- Effect of one move on the green and blue tiers, as far as accumulators go. -/
theorem seen_apply {P : Params} {σ : Mem} {m : Move} (he : Enabled P σ m) {t i k : Nat}
    (h : Seen (σ.apply m) (.acc 0 t i k)) :
    Seen σ (.acc 0 t i k) ∨ m = .zero 0 t i ∧ k = 0 ∨
      ∃ k', m = .mac 0 t i k' ∧ k = k' + 1 := by
  have cons : ∀ (v : Val) (l : List Val), Val.acc 0 t i k ∈ v :: l → (Val.acc 0 t i k = v → Seen σ v) →
      (∀ u, u ∈ l → Seen σ u) → Seen σ (.acc 0 t i k) := by
    intro v l hm hv hl
    cases List.mem_cons.mp hm with
    | inl e => exact e ▸ hv e
    | inr e => exact hl _ e
  have hs : ∀ u, u ∈ σ.sram → Seen σ u := fun u hu => .inl hu
  have hg : ∀ u, u ∈ σ.green → Seen σ u := fun u hu => .inr (.inl hu)
  have hb : ∀ u, u ∈ σ.blue → Seen σ u := fun u hu => .inr (.inr hu)
  have tri : ∀ a g c : List Val, Seen ⟨a, g, c⟩ (.acc 0 t i k) →
      (Val.acc 0 t i k ∈ a → Seen σ (.acc 0 t i k)) →
      (Val.acc 0 t i k ∈ g → Seen σ (.acc 0 t i k)) →
      (Val.acc 0 t i k ∈ c → Seen σ (.acc 0 t i k)) → Seen σ (.acc 0 t i k) := by
    intro a g c h ha hg hc
    rcases h with h | h | h
    · exact ha h
    · exact hg h
    · exact hc h
  cases m with
  | read v =>
    exact .inl (tri _ _ _ h (fun x => cons v _ x (fun _ => hb v he) hs) (hg _) (hb _))
  | readGreen v =>
    exact .inl (tri _ _ _ h (hs _) (fun x => cons v _ x (fun _ => hb v he.1) hg) (hb _))
  | write v =>
    exact .inl (tri _ _ _ h (hs _) (hg _) (fun x => cons v _ x (fun _ => hs v he) hb))
  | writeGreen v =>
    exact .inl (tri _ _ _ h (hs _) (hg _) (fun x => cons v _ x (fun _ => hg v he) hb))
  | toGreen v =>
    exact .inl (tri _ _ _ h (hs _) (fun x => cons v _ x (fun _ => hs v he.1) hg) (hb _))
  | toSram v =>
    exact .inl (tri _ _ _ h (fun x => cons v _ x (fun _ => hg v he) hs) (hg _) (hb _))
  | dupSram v =>
    exact .inl (tri _ _ _ h (fun x => cons v _ x (fun _ => hs v he) hs) (hg _) (hb _))
  | dupGreen v =>
    exact .inl (tri _ _ _ h (hs _) (fun x => cons v _ x (fun _ => hg v he) hg) (hb _))
  | dropSram v =>
    exact .inl (tri _ _ _ h (fun x => hs _ (mem_of_mem_erase' x)) (hg _) (hb _))
  | dropGreen v =>
    exact .inl (tri _ _ _ h (hs _) (fun x => hg _ (mem_of_mem_erase' x)) (hb _))
  | zero s t' i' =>
    rcases h with h | h | h
    · cases List.mem_cons.mp h with
      | inl e =>
        injection e with e1 e2 e3 e4
        subst e1 e2 e3 e4; exact .inr (.inl ⟨rfl, rfl⟩)
      | inr e => exact .inl (hs _ e)
    · exact .inl (hg _ h)
    · exact .inl (hb _ h)
  | mac s t' i' k' =>
    rcases h with h | h | h
    · cases List.mem_cons.mp h with
      | inl e =>
        injection e with e1 e2 e3 e4
        subst e1 e2 e3 e4; exact .inr (.inr ⟨_, rfl, rfl⟩)
      | inr e => exact .inl (hs _ (mem_of_mem_erase' e))
    · exact .inl (hg _ h)
    · exact .inl (hb _ h)

theorem green_apply {P : Params} (hg : P.greenWeights = false) {σ : Mem} {m : Move}
    (he : Enabled P σ m) (h : ∀ v, v ∈ σ.green → v.isWeight = false) :
    ∀ v, v ∈ (σ.apply m).green → v.isWeight = false := by
  have no : ∀ v : Val, (v.isWeight = true → P.greenWeights = true) → v.isWeight = false := by
    intro v hv
    cases hw : v.isWeight
    · rfl
    · have := hv hw
      rw [hg] at this; exact Bool.noConfusion this
  have cons : ∀ u : Val, u.isWeight = false → ∀ v, v ∈ u :: σ.green → v.isWeight = false := by
    intro u hu v hv
    cases List.mem_cons.mp hv with
    | inl e => exact e ▸ hu
    | inr e => exact h v e
  cases m with
  | readGreen v => exact cons v (no v he.2)
  | toGreen v => exact cons v (no v he.2)
  | dupGreen v => exact cons v (h v he)
  | dropGreen v => exact fun u hu => h u (mem_of_mem_erase' hu)
  | _ => exact h

/-- Only a DRAM read can bring a new weight into SRAM. -/
theorem weight_apply {σ : Mem} {m : Move} {P : Params} (he : Enabled P σ m)
    (h : ∀ v, v ∈ σ.green → v.isWeight = false) {c : Page} (hc : wt c ∈ (σ.apply m).sram) :
    wt c ∈ σ.sram ∨ m = .read (wt c) := by
  have cons : ∀ (v : Val) (l : List Val), wt c ∈ v :: l → (wt c = v → wt c ∈ σ.sram) →
      (wt c ∈ l → wt c ∈ σ.sram) → wt c ∈ σ.sram := by
    intro v l hm hv hl
    cases List.mem_cons.mp hm with
    | inl e => exact hv e
    | inr e => exact hl e
  cases m with
  | read v =>
    cases List.mem_cons.mp hc with
    | inl e => exact .inr (e ▸ rfl)
    | inr e => exact .inl e
  | toSram v =>
    refine .inl (cons v _ hc (fun e => ?_) id)
    have := h v he
    rw [← e] at this; exact Bool.noConfusion this
  | dupSram v => exact .inl (cons v _ hc (fun e => e ▸ he) id)
  | dropSram v => exact .inl (mem_of_mem_erase' hc)
  | zero s t i => exact .inl (cons _ _ hc (fun e => Val.noConfusion e) id)
  | mac s t i k => exact .inl (cons _ _ hc (fun e => Val.noConfusion e) mem_of_mem_erase')
  | _ => exact .inl hc

def wrOf (m : Move) : Nat := ([m].filterMap key).countP isWR

theorem wr_cons (m : Move) (ms : List Move) :
    ((m :: ms).filterMap key).countP isWR = wrOf m + (ms.filterMap key).countP isWR := by
  unfold wrOf
  rw [← List.countP_append, ← List.filterMap_append, List.singleton_append]

theorem phi_step {P : Params} {σ : Mem} {m : Move} {C C' : List Page}
    (he : Enabled P σ m) (h : ∀ v, v ∈ σ.green → v.isWeight = false)
    (hC : ∀ c, c ∈ C → wt c ∈ (σ.apply m).sram → c ∈ C') :
    phi P (σ.apply m) C' ≤ phi P σ C + wrOf m := by
  have other : (∀ c, m ≠ .read (wt c)) → phi P (σ.apply m) C' ≤ phi P σ C + wrOf m := by
    intro hm
    refine Nat.le_trans ?_ (Nat.le_add_right _ _)
    refine List.countP_mono_left (fun c _ hc => ?_)
    obtain ⟨hc1, hc2⟩ := phi_true.mp hc
    have hnC : c ∉ C := fun x => hc2 (hC c x hc1)
    cases weight_apply he h hc1 with
    | inl x => exact phi_true.mpr ⟨x, hnC⟩
    | inr x => exact absurd x (hm c)
  cases m with
  | read v =>
    cases v with
    | weight a i k =>
      obtain ⟨c0, e⟩ : ∃ c0 : Page, Val.weight a i k = wt c0 := ⟨⟨a, i, k⟩, rfl⟩
      rw [e] at he hC ⊢
      have h1 : wrOf (.read (wt c0)) = 1 := rfl
      have h2 : (allPages P.L P.d).countP (fun c => decide (c = c0)) ≤ 1 :=
        countP_le_one (nodup_allPages _ _) (fun x y hx hy =>
          (of_decide_eq_true hx).trans (of_decide_eq_true hy).symm)
      have h3 : phi P (σ.apply (.read (wt c0))) C' ≤ phi P σ C +
          (allPages P.L P.d).countP (fun c => decide (c = c0)) := by
        refine countP_le_add (fun c _ hc => ?_)
        obtain ⟨hc1, hc2⟩ := (phi_true).mp hc
        have hnC : c ∉ C := fun x => hc2 (hC c x hc1)
        cases weight_apply he h hc1 with
        | inl x => exact .inl ((phi_true).mpr ⟨x, hnC⟩)
        | inr x =>
          injection x with x
          exact .inr (decide_eq_true (wt_inj x).symm)
      omega
    | input => exact other (fun c e => by injection e with e; exact Val.noConfusion e)
    | acc => exact other (fun c e => by injection e with e; exact Val.noConfusion e)
  | _ => exact other (fun c e => Move.noConfusion e)

def Concl (P : Params) (o : List Mac) (C : List Page) (σ τ : Mem) (ms : List Move) : Prop :=
  ∃ rest n E, Serve P.K C (rest.map (Mac.page P.L)) n E ∧ (o ++ rest).Nodup ∧
    (∀ x, x ∈ o ++ rest → x.Valid P.d P.T) ∧ Closed P.d (o ++ rest) ∧
    AccOK (o ++ rest) τ ∧ n ≤ phi P σ C + (ms.filterMap key).countP isWR

theorem walk {P : Params} (hL : 1 ≤ P.L) (hg : P.greenWeights = false)
    {σ τ : Mem} {ms : List Move} (h : Exec P σ ms τ) :
    ∀ o C, Inv P o C σ → Concl P o C σ τ ms := by
  induction h with
  | nil σ =>
    intro o C I
    refine ⟨[], 0, C, .nil C, ?_⟩
    rw [List.append_nil]
    exact ⟨I.on, I.ov, I.oc, I.acc, Nat.zero_le _⟩
  | @cons σ τ m ms he hf ht ih =>
    intro o C I
    have hgreen := green_apply hg he I.gw
    have hlen : (σ.apply m).sram.length ≤ 3 + P.b := hf.1
    -- every move other than a first-time MAC of sample 0
    have generic : AccOK o (σ.apply m) → Concl P o C σ τ (m :: ms) := by
      intro hacc
      have Cn' : (C.filter (cachedB (σ.apply m))).Nodup := List.Pairwise.filter _ I.cn
      have I' : Inv P o (C.filter (cachedB (σ.apply m))) (σ.apply m) :=
        { cn := Cn'
          cs := fun c hc => cachedB_iff.mp (List.mem_filter.mp hc).2
          on := I.on, ov := I.ov, oc := I.oc, acc := hacc, gw := hgreen, len := hlen }
      obtain ⟨rest, n, E, hS, a, b, c, d, e⟩ := ih _ _ I'
      have hp := phi_step (P := P) (C := C) (C' := C.filter (cachedB (σ.apply m))) he I.gw
        (fun c hc hs => List.mem_filter.mpr ⟨hc, cachedB_iff.mpr hs⟩)
      refine ⟨rest, n, E, .evict Cn' (fun x hx => (List.mem_filter.mp hx).1) hS, a, b, c, d, ?_⟩
      rw [wr_cons]; omega
    have simpleAcc : (∀ t i, m ≠ .zero 0 t i → ∀ k, m ≠ .mac 0 t i k) → AccOK o (σ.apply m) := by
      intro hne t i k hs j hj
      rcases seen_apply he hs with h | ⟨_, rfl⟩ | ⟨k', e, _⟩
      · exact I.acc _ _ _ h j hj
      · omega
      · exact absurd e (hne t i (by rw [e]; exact fun x => Move.noConfusion x) k')
    cases m with
    | zero s t i =>
      refine generic (fun t' i' k hs j hj => ?_)
      rcases seen_apply he hs with h | ⟨_, rfl⟩ | ⟨k', e, _⟩
      · exact I.acc _ _ _ h j hj
      · omega
      · exact Move.noConfusion e
    | mac s t i k =>
      by_cases hs0 : s = 0
      case neg =>
        refine generic (simpleAcc (fun t' i' _ k' e => ?_))
        injection e with e
        exact hs0 e
      subst hs0
      obtain ⟨⟨_, htT, hid, hkd⟩, hwm, hopm, haccm⟩ := he
      have he : Enabled P σ (.mac 0 t i k) := ⟨⟨by assumption, htT, hid, hkd⟩, hwm, hopm, haccm⟩
      have accNew : ∀ o' : List Mac, (∀ y, y ∈ o → y ∈ o') → (⟨t, i, k⟩ : Mac) ∈ o' →
          AccOK o' (σ.apply (.mac 0 t i k)) := by
        intro o' hsub hx t' i' k' hs j hj
        rcases seen_apply he hs with h | ⟨e, _⟩ | ⟨k'', e, rfl⟩
        · exact hsub _ (I.acc _ _ _ h j hj)
        · exact Move.noConfusion e
        · injection e with _ e1 e2 e3
          subst e1 e2 e3
          by_cases hjk : j = k
          · subst hjk; exact hx
          · exact hsub _ (I.acc t i k (.inl haccm) j (by omega))
      cases decMem (⟨t, i, k⟩ : Mac) o with
      | isTrue hx => exact generic (accNew o (fun _ h => h) hx)
      | isFalse hx =>
        have hpred : ∀ y, Pred P.d y ⟨t, i, k⟩ → y ∈ o := by
          intro y hy
          obtain ⟨yl, yr, yc⟩ := y
          rcases hy with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
          · simp only at h1 h2 h3
            subst h1 h2
            exact I.acc _ _ _ (.inl haccm) yc (by omega)
          · simp only at h1 h2 h3
            subst h1 h2
            exact I.acc _ _ _ (.inl hopm) yc (by omega)
        have on' : (o ++ [(⟨t, i, k⟩ : Mac)]).Nodup := by
          refine nodup_append' I.on (List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩) ?_
          intro y hy hy'
          exact hx (List.mem_singleton.mp hy' ▸ hy)
        have ov' : ∀ y, y ∈ o ++ [(⟨t, i, k⟩ : Mac)] → y.Valid P.d P.T := by
          intro y hy
          cases List.mem_append.mp hy with
          | inl h => exact I.ov y h
          | inr h => rw [List.mem_singleton.mp h]; exact ⟨htT, hid, hkd⟩
        have hsram : ∀ c, wt c ∈ σ.sram → wt c ∈ (σ.apply (.mac 0 t i k)).sram := by
          intro c hc
          exact List.mem_cons_of_mem _ (mem_erase_of_ne' (fun e => Val.noConfusion e) hc)
        have acc' := accNew (o ++ [(⟨t, i, k⟩ : Mac)]) (fun _ h => List.mem_append_left _ h)
          (List.mem_append_right _ List.mem_cons_self)
        have oc' := closed_snoc I.oc hpred
        -- the rest of the execution, from a cache `C'` that holds the page
        have finish : ∀ (C' : List Page) (inc : Nat), C'.Nodup → (∀ c, c ∈ C' → wt c ∈ σ.sram) →
            phi P (σ.apply (.mac 0 t i k)) C' + inc ≤ phi P σ C →
            (∀ ws n E, Serve P.K C' ws n E →
              Serve P.K C ((⟨t % P.L, i, k⟩ : Page) :: ws) (n + inc) E) →
            Concl P o C σ τ (.mac 0 t i k :: ms) := by
          intro C' inc cn cs hphi hserve
          have I' : Inv P (o ++ [⟨t, i, k⟩]) C' (σ.apply (.mac 0 t i k)) :=
            { cn := cn, cs := fun c hc => hsram c (cs c hc), on := on', ov := ov', oc := oc',
              acc := acc', gw := hgreen, len := hlen }
          obtain ⟨rest, n, E, hS, a, b, c, d, e⟩ := ih _ _ I'
          rw [List.append_assoc, List.singleton_append] at a b c d
          refine ⟨⟨t, i, k⟩ :: rest, n + inc, E, hserve _ _ _ hS, a, b, c, d, ?_⟩
          rw [wr_cons]; omega
        cases decMem (⟨t % P.L, i, k⟩ : Page) C with
        | isTrue hw =>
          refine finish C 0 I.cn I.cs ?_ (fun ws n E h => .hit hw h)
          have := phi_step (P := P) (C := C) (C' := C) he I.gw (fun _ hc _ => hc)
          exact this
        | isFalse hw =>
          have cn : ((⟨t % P.L, i, k⟩ : Page) :: C).Nodup := List.nodup_cons.mpr ⟨hw, I.cn⟩
          have cs : ∀ c, c ∈ (⟨t % P.L, i, k⟩ : Page) :: C → wt c ∈ σ.sram := by
            intro c hc
            cases List.mem_cons.mp hc with
            | inl e => exact e ▸ hwm
            | inr e => exact I.cs c e
          have room : C.length < P.K := by
            have hop : (operand P.d 0 t k).isWeight = false := by
              cases t <;> rfl
            have hne : operand P.d 0 t k ≠ .acc 0 t i k := by
              cases t with
              | zero => exact fun e => Val.noConfusion e
              | succ t =>
                intro e
                injection e with _ e
                omega
            have nd : (operand P.d 0 t k :: .acc 0 t i k ::
                ((⟨t % P.L, i, k⟩ : Page) :: C).map wt).Nodup := by
              have nw : ∀ v : Val, v.isWeight = false →
                  v ∉ ((⟨t % P.L, i, k⟩ : Page) :: C).map wt := by
                intro v hv hm
                obtain ⟨c, _, e⟩ := List.mem_map.mp hm
                rw [← e] at hv; exact Bool.noConfusion hv
              refine List.nodup_cons.mpr ⟨?_, List.nodup_cons.mpr ⟨nw _ rfl,
                nodup_map' cn (fun a _ b _ e => wt_inj e)⟩⟩
              intro hm
              cases List.mem_cons.mp hm with
              | inl e => exact hne e
              | inr e => exact nw _ hop e
            have := length_le_of_nodup_subset nd (m := σ.sram) (by
              intro v hv
              rcases List.mem_cons.mp hv with rfl | hv
              · exact hopm
              rcases List.mem_cons.mp hv with rfl | hv
              · exact haccm
              obtain ⟨c, hc, rfl⟩ := List.mem_map.mp hv
              exact cs c hc)
            simp only [List.length_cons, List.length_map] at this
            have := I.len
            show C.length < P.b + 1
            omega
          refine finish _ 1 cn cs ?_ (fun ws n E h => .miss hw room h)
          refine countP_lt (a := (⟨t % P.L, i, k⟩ : Page)) (fun c _ hc => ?_)
            (mem_allPages.mpr ⟨Nat.mod_lt _ (by omega), hid, hkd⟩)
            ((phi_true).mpr ⟨hwm, hw⟩) ?_
          · obtain ⟨hc1, hc2⟩ := (phi_true).mp hc
            have hnC : c ∉ C := fun x => hc2 (List.mem_cons_of_mem _ x)
            cases weight_apply he I.gw hc1 with
            | inl x => exact (phi_true).mpr ⟨x, hnC⟩
            | inr x => exact Move.noConfusion x
          · cases h : (cachedB (σ.apply (.mac 0 t i k)) ⟨t % P.L, i, k⟩ &&
              !inC (⟨t % P.L, i, k⟩ :: C) ⟨t % P.L, i, k⟩)
            · rfl
            · exact absurd List.mem_cons_self ((phi_true).mp h).2
    | _ =>
      exact generic (simpleAcc (fun _ _ _ _ e => Move.noConfusion e))

theorem lower {P : Params} (hd : 2 ≤ P.d) (hL : 1 ≤ P.L) (hT : 1 ≤ P.T)
    (hS : 1 ≤ P.S) (hg : P.greenWeights = false) {ms : List Move} (h : Schedule P ms) :
    ∃ n, HCost P.d P.L P.T P.K n ∧ 2 * P.d * P.S + n ≤ dramCost ms := by
  have hio := io_add_weightReads (by omega) hT h
  obtain ⟨τ, he, hc⟩ := h
  have I : Inv P [] [] (Mem.init P) :=
    { cn := List.Pairwise.nil
      cs := fun _ h => absurd h List.not_mem_nil
      on := List.Pairwise.nil
      ov := fun _ h => absurd h List.not_mem_nil
      oc := fun l₁ x l₂ e => by
        have h := congrArg List.length e
        simp only [List.length_nil, List.length_append, List.length_cons] at h
        omega
      acc := fun t i k hs => by
        rcases hs with h | h | h
        · exact absurd h List.not_mem_nil
        · exact absurd h List.not_mem_nil
        · exact absurd h (not_acc_sources P _ _ _ _)
      gw := fun _ h => absurd h List.not_mem_nil
      len := Nat.zero_le _ }
  obtain ⟨o, n, E, hsv, on, ov, oc, acc, hn⟩ := walk hL hg he [] [] I
  rw [List.nil_append] at on ov oc acc
  have hphi : phi P (Mem.init P) [] = 0 := by
    unfold phi
    rw [countP_zero]
    intro c _ h
    exact absurd ((phi_true).mp h).1 List.not_mem_nil
  have pred : ∀ x, x ∈ o → ∀ y, Pred P.d y x → y ∈ o := by
    intro x hx y hy
    obtain ⟨l₁, l₂, e⟩ := List.append_of_mem hx
    rw [e]; exact List.mem_append_left _ (oc l₁ x l₂ e y hy)
  -- all MACs are in `o`
  have row : ∀ t i, (⟨t, i, P.d - 1⟩ : Mac) ∈ o → ∀ n j, j + n + 1 = P.d → (⟨t, i, j⟩ : Mac) ∈ o := by
    intro t i h n
    induction n with
    | zero =>
      intro j hj
      have : j = P.d - 1 := by omega
      exact this ▸ h
    | succ n ih =>
      intro j hj
      exact pred _ (ih (j + 1) (by omega)) ⟨t, i, j⟩ (.inl ⟨rfl, rfl, rfl⟩)
  have layer : ∀ n t, t + n + 1 = P.T → ∀ i, i < P.d → ∀ j, j < P.d → (⟨t, i, j⟩ : Mac) ∈ o := by
    intro n
    induction n with
    | zero =>
      intro t ht i hi j hj
      have e : P.T - 1 = t := by omega
      have hb : Seen τ (.acc 0 t i P.d) := by
        refine .inr (.inr ?_)
        have := hc 0 (by omega) i hi
        unfold output at this
        rw [e] at this; exact this
      exact acc _ _ _ hb j hj
    | succ n ih =>
      intro t ht i hi j hj
      have h1 := ih (t + 1) (by omega) 0 (by omega) i hi
      have h2 : (⟨t, i, P.d - 1⟩ : Mac) ∈ o :=
        pred _ h1 _ (.inr ⟨rfl, rfl, by show P.d - 1 + 1 = P.d; omega⟩)
      exact row t i h2 (P.d - 1 - j) j (by omega)
  refine ⟨n, ⟨o, ⟨on, fun x => ⟨ov x, fun hx => ?_⟩, oc⟩, E, hsv⟩, by omega⟩
  obtain ⟨t, i, j⟩ := x
  obtain ⟨ht, hi, hj⟩ := hx
  simp only at ht hi hj
  exact layer (P.T - 1 - t) t (by omega) i hi j hj

end W1.Proj
