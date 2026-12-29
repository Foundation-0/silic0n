/-
Choice-free list and counting toolkit.

Several `Init` lemmas about `List.Nodup`, `List.erase` and `List.range` depend on
`Classical.choice`.  This file re-proves the ones the library needs so that every
declaration stays within `{propext, Quot.sound}`.
-/
namespace W1

/-- `m` is the least element of the set `A` of achievable costs. -/
def IsMin (A : Nat → Prop) (m : Nat) : Prop := A m ∧ ∀ n, A n → m ≤ n

theorem IsMin.unique {A : Nat → Prop} {m n : Nat} (h : IsMin A m) (h' : IsMin A n) : m = n :=
  Nat.le_antisymm (h.2 _ h'.1) (h'.2 _ h.1)

/-- Natural-number ceiling division. -/
def ceilDiv (a b : Nat) : Nat := (a + b - 1) / b

/-- `sumTo n f = f 0 + ... + f (n-1)`. -/
def sumTo : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | n + 1, f => sumTo n f + f n

theorem sumTo_congr {n : Nat} {f g : Nat → Nat} (h : ∀ i, i < n → f i = g i) :
    sumTo n f = sumTo n g := by
  induction n with
  | zero => rfl
  | succ n ih =>
    have h1 := ih (fun i hi => h i (Nat.lt_succ_of_lt hi))
    have h2 := h n (Nat.lt_succ_self n)
    simp only [sumTo, h1, h2]

theorem sumTo_le {n : Nat} {f g : Nat → Nat} (h : ∀ i, i < n → f i ≤ g i) :
    sumTo n f ≤ sumTo n g := by
  induction n with
  | zero => exact Nat.le_refl _
  | succ n ih =>
    exact Nat.add_le_add (ih (fun i hi => h i (Nat.lt_succ_of_lt hi))) (h n (Nat.lt_succ_self n))

theorem sumTo_const (n c : Nat) : sumTo n (fun _ => c) = n * c := by
  induction n with
  | zero => simp only [sumTo, Nat.zero_mul]
  | succ n ih => simp only [sumTo, ih, Nat.succ_mul]

theorem sumTo_add (n : Nat) (f g : Nat → Nat) :
    sumTo n (fun i => f i + g i) = sumTo n f + sumTo n g := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [sumTo, ih]; omega

theorem sumTo_mul (n c : Nat) (f : Nat → Nat) :
    sumTo n (fun i => c * f i) = c * sumTo n f := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [sumTo, ih, Nat.mul_add]

theorem sumTo_split (m n : Nat) (f : Nat → Nat) :
    sumTo (m + n) f = sumTo m f + sumTo n (fun i => f (m + i)) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    show sumTo (m + n) f + f (m + n) = sumTo m f + (sumTo n (fun i => f (m + i)) + f (m + n))
    rw [ih, Nat.add_assoc]

theorem sumTo_zero {n : Nat} {f : Nat → Nat} (h : ∀ i, i < n → f i = 0) : sumTo n f = 0 := by
  rw [sumTo_congr h, sumTo_const, Nat.mul_zero]

theorem le_sumTo {n : Nat} (f : Nat → Nat) {i : Nat} (h : i < n) : f i ≤ sumTo n f := by
  induction n with
  | zero => exact absurd h (Nat.not_lt_zero _)
  | succ n ih =>
    simp only [sumTo]
    by_cases hi : i = n
    · subst hi; exact Nat.le_add_left _ _
    · have := ih (by omega)
      omega

section lists
variable {α β : Type}

theorem erase_len [DecidableEq α] {a : α} {l : List α} (h : a ∈ l) :
    (l.erase a).length + 1 = l.length := by
  induction l with
  | nil => exact absurd h List.not_mem_nil
  | cons b l ih =>
    by_cases hb : b = a
    · subst hb; rw [List.erase_cons_head]; rfl
    · rw [List.erase_cons_tail (by simp only [beq_iff_eq]; exact hb)]
      have h' : a ∈ l := by
        cases h with
        | head => exact absurd rfl hb
        | tail _ h => exact h
      simp only [List.length_cons, ih h']

theorem mem_erase_of_ne' [DecidableEq α] {a b : α} {l : List α} (hab : b ≠ a) (h : b ∈ l) :
    b ∈ l.erase a := by
  induction l with
  | nil => exact h
  | cons c l ih =>
    by_cases hc : c = a
    · subst hc; rw [List.erase_cons_head]
      cases h with
      | head => exact absurd rfl hab
      | tail _ h => exact h
    · rw [List.erase_cons_tail (by simp only [beq_iff_eq]; exact hc)]
      cases h with
      | head => exact List.mem_cons_self
      | tail _ h => exact List.mem_cons_of_mem _ (ih h)

theorem mem_of_mem_erase' [DecidableEq α] {a b : α} {l : List α} (h : b ∈ l.erase a) : b ∈ l := by
  induction l with
  | nil => exact h
  | cons c l ih =>
    by_cases hc : c = a
    · subst hc; rw [List.erase_cons_head] at h; exact List.mem_cons_of_mem _ h
    · rw [List.erase_cons_tail (by simp only [beq_iff_eq]; exact hc)] at h
      cases h with
      | head => exact List.mem_cons_self
      | tail _ h => exact List.mem_cons_of_mem _ (ih h)

theorem nodup_erase' [DecidableEq α] {a : α} {l : List α} (h : l.Nodup) :
    (l.erase a).Nodup ∧ a ∉ l.erase a := by
  induction l with
  | nil => exact ⟨h, List.not_mem_nil⟩
  | cons c l ih =>
    have hc := List.nodup_cons.mp h
    by_cases hca : c = a
    · subst hca; rw [List.erase_cons_head]; exact ⟨hc.2, hc.1⟩
    · rw [List.erase_cons_tail (by simp only [beq_iff_eq]; exact hca)]
      refine ⟨List.nodup_cons.mpr ⟨fun hm => hc.1 (mem_of_mem_erase' hm), (ih hc.2).1⟩, ?_⟩
      intro hm
      cases hm with
      | head => exact hca rfl
      | tail _ hm => exact (ih hc.2).2 hm

/-- Choice-free membership test. -/
def decMem [DecidableEq α] (a : α) : (l : List α) → Decidable (a ∈ l)
  | [] => isFalse List.not_mem_nil
  | b :: l =>
    if h : a = b then isTrue (h ▸ List.mem_cons_self)
    else match decMem a l with
      | isTrue h' => isTrue (List.mem_cons_of_mem _ h')
      | isFalse h' => isFalse (fun hm => by
          cases hm with
          | head => exact h rfl
          | tail _ hm => exact h' hm)

/-- Pigeonhole: a duplicate-free list inside `m` is no longer than `m`. -/
theorem length_le_of_nodup_subset [DecidableEq α] {l m : List α} (hl : l.Nodup)
    (hs : ∀ x, x ∈ l → x ∈ m) : l.length ≤ m.length := by
  induction l generalizing m with
  | nil => exact Nat.zero_le _
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    have ha : a ∈ m := hs a List.mem_cons_self
    have h1 : l.length ≤ (m.erase a).length := ih hc.2 (fun x hx =>
      mem_erase_of_ne' (fun e => hc.1 (e ▸ hx)) (hs x (List.mem_cons_of_mem _ hx)))
    have h2 := erase_len ha
    simp only [List.length_cons]; omega

theorem perm_cons_erase' [DecidableEq α] {a : α} {l : List α} (h : a ∈ l) :
    l.Perm (a :: l.erase a) := by
  induction l with
  | nil => exact absurd h List.not_mem_nil
  | cons c l ih =>
    by_cases hc : c = a
    · subst hc; rw [List.erase_cons_head]
    · rw [List.erase_cons_tail (by simp only [beq_iff_eq]; exact hc)]
      have h' : a ∈ l := by
        cases h with
        | head => exact absurd rfl hc
        | tail _ h => exact h
      exact ((ih h').cons c).trans (.swap a c _)

theorem perm_of_nodup_mem_iff [DecidableEq α] {l m : List α} (hl : l.Nodup) (hm : m.Nodup)
    (h : ∀ x, x ∈ l ↔ x ∈ m) : l.Perm m := by
  induction l generalizing m with
  | nil =>
    cases m with
    | nil => exact .nil
    | cons a m => exact absurd ((h a).mpr List.mem_cons_self) List.not_mem_nil
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    have ha : a ∈ m := (h a).mp List.mem_cons_self
    refine (List.Perm.cons a (ih hc.2 (nodup_erase' hm).1 (fun x => ⟨fun hx => ?_, fun hx => ?_⟩))).trans
      (perm_cons_erase' ha).symm
    · exact mem_erase_of_ne' (fun e => hc.1 (e ▸ hx)) ((h x).mp (List.mem_cons_of_mem _ hx))
    · have hxm := mem_of_mem_erase' hx
      cases (h x).mpr hxm with
      | head => exact absurd hx (nodup_erase' hm).2
      | tail _ h' => exact h'

theorem nodup_append' {l m : List α} (hl : l.Nodup) (hm : m.Nodup)
    (hd : ∀ x, x ∈ l → x ∈ m → False) : (l ++ m).Nodup := by
  induction l with
  | nil => exact hm
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    refine List.nodup_cons.mpr ⟨fun h => ?_, ih hc.2 (fun x hx => hd x (List.mem_cons_of_mem _ hx))⟩
    cases List.mem_append.mp h with
    | inl h => exact hc.1 h
    | inr h => exact hd a List.mem_cons_self h

theorem nodup_map' {f : α → β} {l : List α} (hl : l.Nodup)
    (hf : ∀ x, x ∈ l → ∀ y, y ∈ l → f x = f y → x = y) : (l.map f).Nodup := by
  induction l with
  | nil => exact List.Pairwise.nil
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    refine List.nodup_cons.mpr ⟨fun h => ?_, ih hc.2 (fun x hx y hy =>
      hf x (List.mem_cons_of_mem _ hx) y (List.mem_cons_of_mem _ hy))⟩
    obtain ⟨y, hy, he⟩ := List.mem_map.mp h
    have := hf y (List.mem_cons_of_mem _ hy) a List.mem_cons_self he
    exact hc.1 (this ▸ hy)

theorem nodup_flatMap' {f : α → List β} {l : List α} (hl : l.Nodup)
    (h1 : ∀ x, x ∈ l → (f x).Nodup)
    (h2 : ∀ x, x ∈ l → ∀ y, y ∈ l → ∀ z, z ∈ f x → z ∈ f y → x = y) : (l.flatMap f).Nodup := by
  induction l with
  | nil => exact List.Pairwise.nil
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    rw [List.flatMap_cons]
    refine nodup_append' (h1 a List.mem_cons_self) (ih hc.2
      (fun x hx => h1 x (List.mem_cons_of_mem _ hx))
      (fun x hx y hy => h2 x (List.mem_cons_of_mem _ hx) y (List.mem_cons_of_mem _ hy))) ?_
    intro z hz hz'
    obtain ⟨y, hy, hzy⟩ := List.mem_flatMap.mp hz'
    exact hc.1 (h2 a List.mem_cons_self y (List.mem_cons_of_mem _ hy) z hz hzy ▸ hy)

theorem nodup_range' (n : Nat) : (List.range n).Nodup := by
  induction n with
  | zero => exact List.Pairwise.nil
  | succ n ih =>
    rw [List.range_succ]
    refine nodup_append' ih (List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩) ?_
    intro x hx hx'
    have h1 := List.mem_range.mp hx
    have h2 := List.mem_singleton.mp hx'
    omega

theorem sum_map_range (n : Nat) (f : Nat → Nat) : ((List.range n).map f).sum = sumTo n f := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [List.range_succ, List.map_append, List.sum_append, ih, sumTo,
      List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero]

theorem length_flatMap_const {f : α → List β} {l : List α} {c : Nat}
    (h : ∀ x, x ∈ l → (f x).length = c) : (l.flatMap f).length = l.length * c := by
  induction l with
  | nil => simp only [List.flatMap_nil, List.length_nil, Nat.zero_mul]
  | cons a l ih =>
    rw [List.flatMap_cons, List.length_append, h a List.mem_cons_self,
      ih (fun x hx => h x (List.mem_cons_of_mem _ hx)), List.length_cons, Nat.succ_mul, Nat.add_comm]

end lists

/-- Constructive least-element principle for a decidable predicate with a known witness. -/
theorem exists_least {p : Nat → Prop} [DecidablePred p] {n : Nat} (h : p n) :
    ∃ m, p m ∧ m ≤ n ∧ ∀ k, k < m → ¬ p k := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases hx : ∃ k, k < n ∧ p k
    · obtain ⟨k, hk, hp⟩ := hx
      obtain ⟨m, h1, h2, h3⟩ := ih k hk hp
      exact ⟨m, h1, by omega, h3⟩
    · exact ⟨n, h, Nat.le_refl _, fun k hk hp => hx ⟨k, hk, hp⟩⟩

end W1
