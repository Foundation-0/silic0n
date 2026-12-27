/-
Small finite-sum and counting toolkit, pure `Init`.

Many library lemmas (for instance `List.nodup_range`) depend on `Classical.choice`,
so the few facts needed here are proved directly.
-/
namespace InterconnectDoublePhase

/-- `lsum f l` is the integer sum of `f x` over the list `l`. -/
def lsum {α : Type _} (f : α → Int) : List α → Int
  | [] => 0
  | x :: xs => f x + lsum f xs

/-- `sumN n f = f 0 + ... + f (n-1)`. -/
def sumN : Nat → (Nat → Int) → Int
  | 0, _ => 0
  | n + 1, f => sumN n f + f n

/-- `cnt n p` is the number of `i < n` with `p i = true`. -/
@[specialize] def cnt : Nat → (Nat → Bool) → Nat
  | 0, _ => 0
  | n + 1, p => cnt n p + (p n).toNat

/-- Boolean equality on `Nat` is equality. (The library instance uses choice.) -/
theorem nat_of_beq {a b : Nat} (h : (a == b) = true) : a = b := Nat.eq_of_beq_eq_true h

theorem nat_beq {a b : Nat} (h : a = b) : (a == b) = true := by subst h; exact Nat.beq_refl a

/-! ### Sums over lists -/

section lsum
variable {α : Type _} {β : Type _}

@[simp] theorem lsum_nil (f : α → Int) : lsum f [] = 0 := rfl
@[simp] theorem lsum_cons (f : α → Int) (x : α) (l : List α) :
    lsum f (x :: l) = f x + lsum f l := rfl

theorem lsum_append (f : α → Int) (l₁ l₂ : List α) :
    lsum f (l₁ ++ l₂) = lsum f l₁ + lsum f l₂ := by
  induction l₁ with
  | nil => simp
  | cons x l ih => simp only [List.cons_append, lsum_cons, ih]; omega

theorem lsum_map (f : β → Int) (g : α → β) (l : List α) :
    lsum f (l.map g) = lsum (fun x => f (g x)) l := by
  induction l with
  | nil => rfl
  | cons x l ih => simp only [List.map_cons, lsum_cons, ih]

theorem lsum_flatMap (f : β → Int) (g : α → List β) (l : List α) :
    lsum f (l.flatMap g) = lsum (fun x => lsum f (g x)) l := by
  induction l with
  | nil => rfl
  | cons x l ih => simp only [List.flatMap_cons, lsum_append, lsum_cons, ih]

theorem lsum_congr {f g : α → Int} {l : List α} (h : ∀ x, x ∈ l → f x = g x) :
    lsum f l = lsum g l := by
  induction l with
  | nil => rfl
  | cons x l ih =>
    rw [lsum_cons, lsum_cons, h x (List.mem_cons_self ..),
      ih (fun y hy => h y (List.mem_cons_of_mem _ hy))]

theorem lsum_le {f g : α → Int} {l : List α} (h : ∀ x, x ∈ l → f x ≤ g x) :
    lsum f l ≤ lsum g l := by
  induction l with
  | nil => exact Int.le_refl _
  | cons x l ih =>
    exact Int.add_le_add (h x (List.mem_cons_self ..))
      (ih (fun y hy => h y (List.mem_cons_of_mem _ hy)))

theorem lsum_add (f g : α → Int) (l : List α) :
    lsum (fun x => f x + g x) l = lsum f l + lsum g l := by
  induction l with
  | nil => rfl
  | cons x l ih => simp only [lsum_cons, ih]; omega

theorem lsum_mul (c : Int) (f : α → Int) (l : List α) :
    lsum (fun x => c * f x) l = c * lsum f l := by
  induction l with
  | nil => simp
  | cons x l ih => simp only [lsum_cons, ih, Int.mul_add]

theorem lsum_const (c : Int) (l : List α) : lsum (fun _ => c) l = (l.length : Int) * c := by
  induction l with
  | nil => simp
  | cons x l ih =>
    simp only [lsum_cons, ih, List.length_cons, Int.natCast_add, Int.add_mul]
    omega

theorem lsum_nonneg {f : α → Int} {l : List α} (h : ∀ x, x ∈ l → 0 ≤ f x) : 0 ≤ lsum f l := by
  induction l with
  | nil => exact Int.le_refl _
  | cons x l ih =>
    exact Int.add_nonneg (h x (List.mem_cons_self ..))
      (ih (fun y hy => h y (List.mem_cons_of_mem _ hy)))

theorem lsum_comm (f : α → β → Int) (l : List α) (k : List β) :
    lsum (fun x => lsum (f x) k) l = lsum (fun y => lsum (fun x => f x y) l) k := by
  induction l with
  | nil =>
    simp only [lsum_nil]
    rw [lsum_const]; simp
  | cons x l ih => simp only [lsum_cons, ih, lsum_add]

theorem lsum_perm {f : α → Int} {l₁ l₂ : List α} (h : l₁.Perm l₂) : lsum f l₁ = lsum f l₂ := by
  induction h with
  | nil => rfl
  | cons x _ ih => simp only [lsum_cons, ih]
  | swap x y l => simp only [lsum_cons]; omega
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

/-- Weighted pigeonhole: a nonnegative sum over the image of an injective map into `P`
is at most the sum over `P`. -/
theorem lsum_le_of_inj (g : β → Int) (f : α → β) :
    ∀ (L : List α) (P : List β), L.Nodup →
      (∀ a, a ∈ L → ∀ b, b ∈ L → f a = f b → a = b) →
      (∀ a, a ∈ L → f a ∈ P) → (∀ y, 0 ≤ g y) →
      lsum (fun x => g (f x)) L ≤ lsum g P
  | [], P, _, _, _, hg => lsum_nonneg (fun y _ => hg y)
  | a :: L, P, hnd, hinj, hmem, hg => by
    obtain ⟨s, t, hP⟩ := List.append_of_mem (hmem a (List.mem_cons_self ..))
    have hnd' := List.nodup_cons.1 hnd
    have ih := lsum_le_of_inj g f L (s ++ t) hnd'.2
      (fun x hx y hy => hinj x (List.mem_cons_of_mem _ hx) y (List.mem_cons_of_mem _ hy))
      (fun x hx => by
        have h1 := hmem x (List.mem_cons_of_mem _ hx)
        rw [hP] at h1
        have hne : f x ≠ f a := fun h => hnd'.1
          (hinj x (List.mem_cons_of_mem _ hx) a (List.mem_cons_self ..) h ▸ hx)
        rcases List.mem_append.1 h1 with h | h
        · exact List.mem_append.2 (Or.inl h)
        · rcases List.mem_cons.1 h with h | h
          · exact absurd h hne
          · exact List.mem_append.2 (Or.inr h))
      hg
    rw [hP, lsum_append, lsum_cons, lsum_cons]
    rw [lsum_append] at ih
    omega

/-- Pigeonhole for lists. -/
theorem length_le_of_inj (f : α → β) (L : List α) (P : List β) (hnd : L.Nodup)
    (hinj : ∀ a, a ∈ L → ∀ b, b ∈ L → f a = f b → a = b)
    (hmem : ∀ a, a ∈ L → f a ∈ P) : L.length ≤ P.length := by
  have h := lsum_le_of_inj (fun _ => 1) f L P hnd hinj hmem (fun _ => by decide)
  rw [lsum_const, lsum_const] at h
  omega

theorem nodup_map_of_inj {f : α → β} {l : List α}
    (hinj : ∀ a, a ∈ l → ∀ b, b ∈ l → f a = f b → a = b) (h : l.Nodup) : (l.map f).Nodup := by
  induction l with
  | nil => exact List.Pairwise.nil
  | cons x l ih =>
    have h' := List.nodup_cons.1 h
    rw [List.map_cons]
    refine List.nodup_cons.2 ⟨fun hm => ?_, ih (fun a ha b hb =>
      hinj a (List.mem_cons_of_mem _ ha) b (List.mem_cons_of_mem _ hb)) h'.2⟩
    obtain ⟨y, hy, hxy⟩ := List.mem_map.1 hm
    exact h'.1 (hinj y (List.mem_cons_of_mem _ hy) x (List.mem_cons_self ..) hxy ▸ hy)

theorem nodup_filter {l : List α} (p : α → Bool) (h : l.Nodup) : (l.filter p).Nodup :=
  List.Pairwise.sublist List.filter_sublist h

theorem nodup_append' {l₁ l₂ : List α} (h₁ : l₁.Nodup) (h₂ : l₂.Nodup)
    (h : ∀ a, a ∈ l₁ → ¬ a ∈ l₂) : (l₁ ++ l₂).Nodup :=
  List.pairwise_append.2 ⟨h₁, h₂, fun a ha _ hb hab => h a ha (hab ▸ hb)⟩

end lsum

/-! ### Sums and counts over ranges -/

theorem nodup_range' (n : Nat) : (List.range n).Nodup := by
  induction n with
  | zero => exact List.Pairwise.nil
  | succ n ih =>
    rw [List.range_succ]
    refine nodup_append' ih (List.nodup_cons.2 ⟨fun h => (nomatch h), List.Pairwise.nil⟩) ?_
    intro a ha hb
    have h1 := List.mem_range.1 ha
    have h2 := List.mem_singleton.1 hb
    omega

theorem nodup_finRange' (n : Nat) : (List.finRange n).Nodup := by
  induction n with
  | zero => exact List.Pairwise.nil
  | succ n ih =>
    rw [List.finRange_succ]
    refine List.nodup_cons.2 ⟨fun h => ?_, nodup_map_of_inj
      (fun a _ b _ h => Fin.succ_inj.1 h) ih⟩
    obtain ⟨y, _, hy⟩ := List.mem_map.1 h
    exact Fin.succ_ne_zero y hy

theorem cnt_eq_length (n : Nat) (p : Nat → Bool) : cnt n p = ((List.range n).filter p).length := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ, List.filter_append, List.length_append, cnt, ih]
    cases h : p n <;> simp [h]

theorem cnt_congr {n : Nat} {p q : Nat → Bool} (h : ∀ i, i < n → p i = q i) :
    cnt n p = cnt n q := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [cnt, cnt, h n (Nat.lt_succ_self n), ih (fun i hi => h i (Nat.lt_succ_of_lt hi))]

theorem cnt_mono {n : Nat} {p q : Nat → Bool} (h : ∀ i, i < n → p i = true → q i = true) :
    cnt n p ≤ cnt n q := by
  induction n with
  | zero => exact Nat.le_refl _
  | succ n ih =>
    have h1 := ih (fun i hi => h i (Nat.lt_succ_of_lt hi))
    have h2 := h n (Nat.lt_succ_self n)
    rw [cnt, cnt]
    cases hp : p n
    · simp only [Bool.toNat_false]; omega
    · rw [h2 hp]; omega

theorem cnt_add (a b : Nat) (p : Nat → Bool) :
    cnt (a + b) p = cnt a p + cnt b (fun i => p (a + i)) := by
  induction b with
  | zero => rfl
  | succ b ih => rw [← Nat.add_assoc, cnt, cnt, ih]; omega

theorem cnt_succ_left (n : Nat) (p : Nat → Bool) :
    cnt (n + 1) p = (p 0).toNat + cnt n (fun i => p (i + 1)) := by
  rw [Nat.add_comm n 1, cnt_add 1 n p]
  have h : (fun i => p (1 + i)) = (fun i => p (i + 1)) := by
    funext i; rw [Nat.add_comm]
  rw [h]; simp [cnt]

theorem cnt_le (n : Nat) (p : Nat → Bool) : cnt n p ≤ n := by
  induction n with
  | zero => exact Nat.le_refl _
  | succ n ih => rw [cnt]; cases p n <;> simp only [Bool.toNat_false, Bool.toNat_true] <;> omega

theorem cnt_eq_zero_iff {n : Nat} {p : Nat → Bool} :
    cnt n p = 0 ↔ ∀ i, i < n → p i = false := by
  constructor
  · intro h i hi
    induction n with
    | zero => omega
    | succ n ih =>
      rw [cnt] at h
      have h1 : cnt n p = 0 := by omega
      have h2 : (p n).toNat = 0 := by omega
      by_cases hin : i = n
      · subst hin; cases hp : p i
        · rfl
        · rw [hp] at h2; exact absurd h2 (by decide)
      · exact ih h1 (by omega)
  · intro h
    rw [cnt_congr (q := fun _ => false) h]
    clear h
    induction n with
    | zero => rfl
    | succ n ih => rw [cnt, ih]; rfl

/-- A duplicate-free list of true positions below `n` is no longer than the count. -/
theorem length_le_cnt {n : Nat} {p : Nat → Bool} (L : List Nat) (hnd : L.Nodup)
    (h : ∀ i, i ∈ L → i < n ∧ p i = true) : L.length ≤ cnt n p := by
  rw [cnt_eq_length]
  exact length_le_of_inj id L _ hnd (fun _ _ _ _ h => h)
    (fun a ha => List.mem_filter.2 ⟨List.mem_range.2 (h a ha).1, (h a ha).2⟩)

theorem cnt_pos {n i : Nat} {p : Nat → Bool} (hi : i < n) (hp : p i = true) : 1 ≤ cnt n p :=
  length_le_cnt [i] (List.nodup_cons.2 ⟨fun h => (nomatch h), List.Pairwise.nil⟩)
    (fun j hj => by have := List.mem_singleton.1 hj; subst this; exact ⟨hi, hp⟩)

theorem two_le_cnt {n i j : Nat} {p : Nat → Bool} (hij : i ≠ j) (hi : i < n) (hj : j < n)
    (hpi : p i = true) (hpj : p j = true) : 2 ≤ cnt n p := by
  refine length_le_cnt [i, j] ?_ ?_
  · refine List.nodup_cons.2 ⟨fun h => hij (List.mem_singleton.1 h),
      List.nodup_cons.2 ⟨fun h => (nomatch h), List.Pairwise.nil⟩⟩
  · intro k hk
    rcases List.mem_cons.1 hk with h | h
    · subst h; exact ⟨hi, hpi⟩
    · have := List.mem_singleton.1 h; subst this; exact ⟨hj, hpj⟩

theorem three_le_cnt {n i j k : Nat} {p : Nat → Bool} (hij : i ≠ j) (hik : i ≠ k) (hjk : j ≠ k)
    (hi : i < n) (hj : j < n) (hk : k < n)
    (hpi : p i = true) (hpj : p j = true) (hpk : p k = true) : 3 ≤ cnt n p := by
  refine length_le_cnt [i, j, k] ?_ ?_
  · refine List.nodup_cons.2 ⟨fun h => ?_, List.nodup_cons.2 ⟨fun h => hjk (List.mem_singleton.1 h),
      List.nodup_cons.2 ⟨fun h => (nomatch h), List.Pairwise.nil⟩⟩⟩
    rcases List.mem_cons.1 h with h | h
    · exact hij h
    · exact hik (List.mem_singleton.1 h)
  · intro l hl
    rcases List.mem_cons.1 hl with h | h
    · subst h; exact ⟨hi, hpi⟩
    · rcases List.mem_cons.1 h with h | h
      · subst h; exact ⟨hj, hpj⟩
      · have := List.mem_singleton.1 h; subst this; exact ⟨hk, hpk⟩

end InterconnectDoublePhase
