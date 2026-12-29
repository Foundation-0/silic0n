/-
A computable optimum for every `(d, L, K)`: exhaustive search over progress runs with lazy
eviction, together with its specification.
-/
import WeightBypassPebbling.ProfileTrie
import WeightBypassPebbling.Progress

namespace W1

/-! ### Minima of optional costs -/

def omin : Option Nat → Option Nat → Option Nat
  | none, y => y
  | some a, none => some a
  | some a, some b => some (min a b)

def oadd : Option Nat → Option Nat → Option Nat
  | some a, some b => some (a + b)
  | _, _ => none

/-- Minimum of `g` over a list. -/
def minL {α : Type} (l : List α) (g : α → Option Nat) : Option Nat :=
  l.foldr (fun x acc => omin (g x) acc) none

theorem omin_sound {x y : Option Nat} {c : Nat} (h : omin x y = some c) :
    x = some c ∨ y = some c := by
  cases x with
  | none => exact .inr h
  | some a =>
    cases y with
    | none => exact .inl h
    | some b =>
      have h' : min a b = c := Option.some.inj h
      by_cases hab : a ≤ b
      · rw [Nat.min_eq_left hab] at h'; exact .inl (congrArg some h')
      · rw [Nat.min_eq_right (Nat.le_of_not_le hab)] at h'; exact .inr (congrArg some h')

theorem omin_le {x y : Option Nat} {c : Nat} (h : LEv x c ∨ LEv y c) : LEv (omin x y) c := by
  cases h with
  | inl h =>
    obtain ⟨a, rfl, ha⟩ := h
    cases y with
    | none => exact ⟨a, rfl, ha⟩
    | some b => exact ⟨min a b, rfl, Nat.le_trans (Nat.min_le_left _ _) ha⟩
  | inr h =>
    obtain ⟨b, rfl, hb⟩ := h
    cases x with
    | none => exact ⟨b, rfl, hb⟩
    | some a => exact ⟨min a b, rfl, Nat.le_trans (Nat.min_le_right _ _) hb⟩

theorem minL_sound {α : Type} {g : α → Option Nat} : ∀ {l : List α} {c : Nat},
    minL l g = some c → ∃ x, x ∈ l ∧ g x = some c
  | [], _, h => nomatch h
  | a :: l, c, h => by
    cases omin_sound (show omin (g a) (minL l g) = some c from h) with
    | inl h => exact ⟨a, List.mem_cons_self, h⟩
    | inr h => obtain ⟨x, hx, h⟩ := minL_sound h; exact ⟨x, List.mem_cons_of_mem _ hx, h⟩

theorem minL_le {α : Type} {g : α → Option Nat} {x : α} {c : Nat} : ∀ {l : List α},
    x ∈ l → LEv (g x) c → LEv (minL l g) c
  | [], h, _ => absurd h List.not_mem_nil
  | a :: l, h, hc => by
    show LEv (omin (g a) (minL l g)) c
    cases h with
    | head => exact omin_le (.inl hc)
    | tail _ h => exact omin_le (.inr (minL_le h hc))

/-- `o` is the minimum of the set `A`, or `none` if `A` is empty. -/
def IsMinO (A : Nat → Prop) (o : Option Nat) : Prop :=
  (∀ c, o = some c → A c) ∧ ∀ c, A c → LEv o c

theorem IsMinO.ext {A B : Nat → Prop} {o o' : Option Nat} (h : IsMinO A o) (h' : IsMinO B o')
    (h1 : ∀ c, A c → ∃ c', B c' ∧ c' ≤ c) (h2 : ∀ c, B c → ∃ c', A c' ∧ c' ≤ c) : o = o' := by
  cases ho : o with
  | none =>
    cases ho' : o' with
    | none => rfl
    | some b =>
      obtain ⟨c, hc, _⟩ := h2 b (h'.1 b ho')
      obtain ⟨x, hx, _⟩ := h.2 c hc
      rw [ho] at hx; cases hx
  | some a =>
    obtain ⟨c, hc, hca⟩ := h1 a (h.1 a ho)
    obtain ⟨b, hb, hbc⟩ := h'.2 c hc
    obtain ⟨c', hc', hcb⟩ := h2 b (h'.1 b hb)
    obtain ⟨a', ha', hac⟩ := h.2 c' hc'
    rw [ho] at ha'
    have : a = a' := Option.some.inj ha'
    rw [hb]
    exact congrArg some (by omega)

/-- Finite search with a constructive verdict. -/
theorem search {p : Nat → Prop} (hp : ∀ i, Decidable (p i)) : ∀ n,
    (∃ i, i < n ∧ p i) ∨ ∀ i, i < n → ¬ p i
  | 0 => .inr fun i hi => absurd hi (Nat.not_lt_zero i)
  | n + 1 => by
    cases search hp n with
    | inl h => obtain ⟨i, h1, h2⟩ := h; exact .inl ⟨i, Nat.lt_succ_of_lt h1, h2⟩
    | inr h =>
      cases hp n with
      | isTrue hd => exact .inl ⟨n, Nat.lt_succ_self n, hd⟩
      | isFalse hd =>
        refine .inr fun i hi => ?_
        cases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hi) with
        | inl hi => exact h i hi
        | inr hi => rw [hi]; exact hd

/-- A longer duplicate-free list has an element outside a shorter list. -/
theorem exists_not_mem {C E : List Page} (hC : C.Nodup) (h : E.length < C.length) :
    ∃ x, x ∈ C ∧ x ∉ E := by
  induction C generalizing E with
  | nil => exact absurd h (Nat.not_lt_zero _)
  | cons a C ih =>
    cases decMem a E with
    | isFalse ha => exact ⟨a, List.mem_cons_self, ha⟩
    | isTrue ha =>
      have hn := List.nodup_cons.mp hC
      have hl := erase_len ha
      rw [List.length_cons] at h
      obtain ⟨x, hx, hx'⟩ := ih (E := E.erase a) hn.2 (by omega)
      refine ⟨x, List.mem_cons_of_mem _ hx, fun hm => hx' (mem_erase_of_ne' ?_ hm)⟩
      intro e; rw [e] at hx; exact hn.1 hx

/-! ### Counting MACs -/

/-- Zero outside the first `h` layers and `d` rows. -/
def Supp (d h : Nat) (f : Nat → Nat → Nat) : Prop := ∀ t i, ¬ (t < h ∧ i < d) → f t i = 0

/-- MACs executed in the first `h` layers. -/
def tot (d h : Nat) (f : Nat → Nat → Nat) : Nat := sumTo h fun t => sumTo d (f t)

theorem sumTo_succ_at {n i : Nat} {f g : Nat → Nat} (hi : i < n) (h : g i = f i + 1)
    (hne : ∀ j, j ≠ i → g j = f j) : sumTo n g = sumTo n f + 1 := by
  induction n with
  | zero => exact absurd hi (Nat.not_lt_zero _)
  | succ n ih =>
    simp only [sumTo]
    by_cases hin : i = n
    · subst hin
      rw [h, sumTo_congr (g := f) fun j hj => hne j (Nat.ne_of_lt hj)]
      omega
    · rw [ih (by omega), hne n (fun e => hin e.symm)]; omega

theorem tot_bump {d h t i : Nat} {f : Nat → Nat → Nat} (ht : t < h) (hi : i < d) :
    tot d h (bump f t i) = tot d h f + 1 := by
  refine sumTo_succ_at ht ?_ ?_
  · exact sumTo_succ_at hi (bump_same f t i) fun j hj => bump_ne (.inr hj)
  · intro j hj
    exact sumTo_congr fun k _ => bump_ne (.inl hj)

theorem supp_bump {d h t i : Nat} {f : Nat → Nat → Nat} (hf : Supp d h f) (ht : t < h)
    (hi : i < d) : Supp d h (bump f t i) := by
  intro t' i' hn
  rw [bump_ne, hf t' i' hn]
  by_cases h1 : t' = t
  · exact .inr fun h2 => hn ⟨h1 ▸ ht, h2 ▸ hi⟩
  · exact .inl h1

theorem DRun.len {d L K h : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (hr : DRun d L K σ o n τ)
    (hg : Supp d h τ.prog) : o.length + tot d h σ.prog = tot d h τ.prog := by
  have key : ∀ {f : Nat → Nat → Nat} {C : List Page} {o : List Mac} {n t i : Nat} {τ : DS},
      Supp d h τ.prog → DRun d L K ⟨bump f t i, C⟩ o n τ → t < h ∧ i < d := by
    intro f C o n t i τ hg hr
    have : bump f t i t i ≤ τ.prog t i := hr.mono t i
    rw [bump_same] at this
    by_cases hb : t < h ∧ i < d
    · exact hb
    · rw [hg t i hb] at this; exact absurd this (Nat.not_succ_le_zero _)
  induction hr with
  | refl _ => exact Nat.zero_add _
  | evict _ _ _ ih => exact ih hg
  | hit _ _ h' ih =>
    have hb := key hg h'
    have := ih hg
    rw [tot_bump hb.1 hb.2] at this
    dsimp only at this ⊢
    rw [List.length_cons]; omega
  | miss _ _ _ h' ih =>
    have hb := key hg h'
    have := ih hg
    rw [tot_bump hb.1 hb.2] at this
    dsimp only at this ⊢
    rw [List.length_cons]; omega

/-! ### Exhaustive search with lazy eviction -/

instance decReady (d : Nat) (f : Nat → Nat → Nat) (i : Nat) : (t : Nat) → Decidable (Ready d f t i)
  | 0 => decidable_of_iff (i < d ∧ f 0 i < d)
      ⟨fun h => ⟨h.1, h.2, fun _ e => nomatch e⟩, fun h => ⟨h.1, h.2.1⟩⟩
  | t + 1 => decidable_of_iff (i < d ∧ f (t + 1) i < d ∧ f t (f (t + 1) i) = d)
      ⟨fun h => ⟨h.1, h.2.1, fun _ e => by cases e; exact h.2.2⟩,
        fun h => ⟨h.1, h.2.1, h.2.2 t rfl⟩⟩

def box (d h : Nat) : List (Nat × Nat) :=
  (List.range h).flatMap fun t => (List.range d).map fun i => (t, i)

theorem mem_box {d h t i : Nat} : (t, i) ∈ box d h ↔ t < h ∧ i < d := by
  constructor
  · intro hm
    obtain ⟨t', ht', hm⟩ := List.mem_flatMap.mp hm
    obtain ⟨i', hi', e⟩ := List.mem_map.mp hm
    cases e
    exact ⟨List.mem_range.mp ht', List.mem_range.mp hi'⟩
  · intro ⟨h1, h2⟩
    exact List.mem_flatMap.mpr ⟨t, List.mem_range.mpr h1, List.mem_map.mpr
      ⟨i, List.mem_range.mpr h2, rfl⟩⟩

def decAll {α : Type} {p : α → Prop} (hp : ∀ x, Decidable (p x)) :
    (l : List α) → Decidable (∀ x, x ∈ l → p x)
  | [] => isTrue fun _ h => absurd h List.not_mem_nil
  | a :: l => match hp a, decAll hp l with
    | isTrue h1, isTrue h2 => isTrue fun x hx => by
        cases hx with
        | head => exact h1
        | tail _ hx => exact h2 x hx
    | isFalse h1, _ => isFalse fun h => h1 (h a List.mem_cons_self)
    | _, isFalse h2 => isFalse fun h => h2 fun x hx => h x (List.mem_cons_of_mem _ hx)

/-- The search has arrived: same progress inside the box, and `D` is cached. -/
def Arrived (d h : Nat) (f g : Nat → Nat → Nat) (C D : List Page) : Prop :=
  (∀ x : Nat × Nat, x ∈ box d h → f x.1 x.2 = g x.1 x.2) ∧ ∀ x, x ∈ D → x ∈ C

instance (d h : Nat) (f g : Nat → Nat → Nat) (C D : List Page) :
    Decidable (Arrived d h f g C D) :=
  @instDecidableAnd _ _ (decAll (fun x : Nat × Nat => Nat.decEq (f x.1 x.2) (g x.1 x.2)) _)
    (decAll (fun x => decMem x C) _)

/-- Least misses of an `n`-MAC run from `(f, C)` to progress `g` with `D` still cached. -/
def opt (d L K h : Nat) (g : Nat → Nat → Nat) (D : List Page) :
    Nat → (Nat → Nat → Nat) → List Page → Option Nat
  | 0, f, C => if Arrived d h f g C D then some 0 else none
  | n + 1, f, C => minL (box d h) fun x =>
      if Ready d f x.1 x.2 then
        match decMem (⟨x.1 % L, x.2, f x.1 x.2⟩ : Page) C with
        | isTrue _ => opt d L K h g D n (bump f x.1 x.2) C
        | isFalse _ =>
          if C.length < K then
            (opt d L K h g D n (bump f x.1 x.2) (⟨x.1 % L, x.2, f x.1 x.2⟩ :: C)).map (· + 1)
          else minL C fun y =>
            (opt d L K h g D n (bump f x.1 x.2)
              (⟨x.1 % L, x.2, f x.1 x.2⟩ :: C.erase y)).map (· + 1)
      else none

theorem map_succ_sound {o : Option Nat} {c : Nat} (h : o.map (· + 1) = some c) :
    ∃ c', o = some c' ∧ c = c' + 1 := by
  cases o with
  | none => cases h
  | some a => exact ⟨a, rfl, (Option.some.inj h).symm⟩

theorem opt_sound {d L K h : Nat} {g : Nat → Nat → Nat} {D : List Page} (hg : Supp d h g) :
    ∀ {n : Nat} {f : Nat → Nat → Nat} {C : List Page} {c : Nat}, Supp d h f → C.Nodup →
      C.length ≤ K → opt d L K h g D n f C = some c →
      ∃ o E, DRun d L K ⟨f, C⟩ o c ⟨g, E⟩ ∧ ∀ x, x ∈ D → x ∈ E := by
  intro n
  induction n with
  | zero =>
    intro f C c hf hC _ he
    rw [opt] at he
    by_cases ha : Arrived d h f g C D
    · rw [ite_eq_left ha] at he
      have : f = g := by
        funext t i
        by_cases hb : t < h ∧ i < d
        · exact ha.1 (t, i) (mem_box.mpr hb)
        · rw [hf t i hb, hg t i hb]
      subst this
      rw [← Option.some.inj he]
      exact ⟨[], C, .refl _, ha.2⟩
    · rw [ite_eq_right ha] at he; cases he
  | succ n ih =>
    intro f C c hf hC hK he
    rw [opt] at he
    obtain ⟨⟨t, i⟩, hx, he⟩ := minL_sound he
    obtain ⟨ht, hi⟩ := mem_box.mp hx
    by_cases hr : Ready d f t i
    · rw [ite_eq_left hr] at he
      have hf' := supp_bump hf ht hi
      cases hd : decMem (⟨t % L, i, f t i⟩ : Page) C with
      | isTrue hw =>
        simp only [hd] at he
        obtain ⟨o, E, h1, h2⟩ := ih hf' hC hK he
        exact ⟨_, E, .hit hr hw h1, h2⟩
      | isFalse hw =>
        simp only [hd] at he
        by_cases hlt : C.length < K
        · rw [ite_eq_left hlt] at he
          obtain ⟨c', he', rfl⟩ := map_succ_sound he
          obtain ⟨o, E, h1, h2⟩ := ih hf' (List.nodup_cons.mpr ⟨hw, hC⟩) hlt he'
          exact ⟨_, E, .miss hr hw hlt h1, h2⟩
        · rw [ite_eq_right hlt] at he
          obtain ⟨y, hy, he⟩ := minL_sound he
          obtain ⟨c', he', rfl⟩ := map_succ_sound he
          have hl := erase_len hy
          have hw' : (⟨t % L, i, f t i⟩ : Page) ∉ C.erase y := fun hm => hw (mem_of_mem_erase' hm)
          have hn := (nodup_erase' (a := y) hC).1
          obtain ⟨o, E, h1, h2⟩ := ih hf' (List.nodup_cons.mpr ⟨hw', hn⟩)
            (by rw [List.length_cons]; omega) he'
          exact ⟨_, E, .evict hn (fun _ => mem_of_mem_erase') (.miss hr hw' (by omega) h1), h2⟩
    · rw [ite_eq_right hr] at he; cases he

theorem LEv.succ {o : Option Nat} {c : Nat} (h : LEv o c) : LEv (o.map (· + 1)) (c + 1) :=
  let ⟨a, h1, h2⟩ := h
  ⟨a + 1, by rw [h1]; rfl, Nat.succ_le_succ h2⟩

theorem opt_le {d L K h : Nat} {D : List Page} {σ τ : DS} {o : List Mac} {c : Nat}
    (hr : DRun d L K σ o c τ) (hg : Supp d h τ.prog) (hD : ∀ x, x ∈ D → x ∈ τ.cache) :
    ∀ C', C'.Nodup → C'.length ≤ K → (∀ x, x ∈ σ.cache → x ∈ C') →
      LEv (opt d L K h τ.prog D o.length σ.prog C') c := by
  -- one MAC, whatever the run did with its cache
  have key : ∀ {f : Nat → Nat → Nat} {C C₁ C' : List Page} {o : List Mac} {n m t i : Nat} {τ : DS},
      Supp d h τ.prog → Ready d f t i → DRun d L K ⟨bump f t i, C₁⟩ o n τ →
      C'.Nodup → C'.length ≤ K → (∀ x, x ∈ C → x ∈ C') →
      (∀ x, x ∈ C₁ → x = ⟨t % L, i, f t i⟩ ∨ x ∈ C) → n ≤ m →
      ((⟨t % L, i, f t i⟩ : Page) ∉ C' → C.length < K ∧ n + 1 ≤ m) →
      (∀ C'', C''.Nodup → C''.length ≤ K → (∀ x, x ∈ C₁ → x ∈ C'') →
        LEv (opt d L K h τ.prog D o.length (bump f t i) C'') n) →
      LEv (opt d L K h τ.prog D (o.length + 1) f C') m := by
    intro f C C₁ C' o n m t i τ hg hr hrun hn hK hs h₁ hnm hmiss ih
    have hb : t < h ∧ i < d := by
      have : bump f t i t i ≤ τ.prog t i := hrun.mono t i
      rw [bump_same] at this
      by_cases hb : t < h ∧ i < d
      · exact hb
      · rw [hg t i hb] at this; exact absurd this (Nat.not_succ_le_zero _)
    rw [opt]
    refine minL_le (mem_box.mpr hb) ?_
    rw [ite_eq_left hr]
    cases hd : decMem (⟨t % L, i, f t i⟩ : Page) C' with
    | isTrue hw =>
      dsimp only
      refine (ih C' hn hK fun x hx => ?_).mono hnm
      cases h₁ x hx with
      | inl e => rw [e]; exact hw
      | inr hx => exact hs x hx
    | isFalse hw =>
      dsimp only
      obtain ⟨hCK, hm⟩ := hmiss hw
      by_cases hlt : C'.length < K
      · rw [ite_eq_left hlt]
        refine (LEv.succ (ih _ (List.nodup_cons.mpr ⟨hw, hn⟩) hlt fun x hx => ?_)).mono hm
        cases h₁ x hx with
        | inl e => rw [e]; exact List.mem_cons_self
        | inr hx => exact List.mem_cons_of_mem _ (hs x hx)
      · rw [ite_eq_right hlt]
        obtain ⟨y, hy, hyC⟩ := exists_not_mem (E := C) hn (by omega)
        have hl := erase_len hy
        refine minL_le hy ((LEv.succ (ih _ (List.nodup_cons.mpr
          ⟨fun hm => hw (mem_of_mem_erase' hm), (nodup_erase' hn).1⟩)
          (by rw [List.length_cons]; omega) fun x hx => ?_)).mono hm)
        cases h₁ x hx with
        | inl e => rw [e]; exact List.mem_cons_self
        | inr hx =>
          exact List.mem_cons_of_mem _ (mem_erase_of_ne' (fun e => hyC (e ▸ hx)) (hs x hx))
  induction hr with
  | refl σ =>
    intro C' _ _ hs
    show LEv (if Arrived d h σ.prog σ.prog C' D then some 0 else none) 0
    rw [ite_eq_left (show Arrived d h σ.prog σ.prog C' D from
      ⟨fun _ _ => rfl, fun x hx => hs x (hD x hx)⟩)]
    exact ⟨0, rfl, Nat.le_refl _⟩
  | evict _ hs' _ ih => exact fun C' hn hK hs => ih hg hD C' hn hK fun x hx => hs x (hs' x hx)
  | hit hr hw h' ih =>
    exact fun C' hn hK hs => key hg hr h' hn hK hs (fun x hx => .inr hx) (Nat.le_refl _)
      (fun hw' => absurd (hs _ hw) hw') (ih hg hD)
  | miss hr hw hc h' ih =>
    refine fun C' hn hK hs => key hg hr h' hn hK hs (fun x hx => ?_) (Nat.le_succ _)
      (fun _ => ⟨hc, Nat.le_refl _⟩) (ih hg hD)
    cases hx with
    | head => exact .inl rfl
    | tail _ hx => exact .inr hx

/-- Runs from `(f, C)` to progress `g` that end with `D` cached. -/
def RunTo (d L K : Nat) (f : Nat → Nat → Nat) (C : List Page) (g : Nat → Nat → Nat)
    (D : List Page) (c : Nat) : Prop :=
  ∃ o E, DRun d L K ⟨f, C⟩ o c ⟨g, E⟩ ∧ ∀ x, x ∈ D → x ∈ E

/-- The search with the right number of MACs. -/
def best (d L K h : Nat) (f : Nat → Nat → Nat) (C : List Page) (g : Nat → Nat → Nat)
    (D : List Page) : Option Nat :=
  opt d L K h g D (tot d h g - tot d h f) f C

theorem best_spec {d L K h : Nat} {f g : Nat → Nat → Nat} {C D : List Page} (hf : Supp d h f)
    (hg : Supp d h g) (hC : C.Nodup) (hK : C.length ≤ K) :
    IsMinO (RunTo d L K f C g D) (best d L K h f C g D) := by
  refine ⟨fun c hc => opt_sound hg hf hC hK hc, fun c ⟨o, E, h1, h2⟩ => ?_⟩
  have hl := h1.len hg
  have hl' : tot d h g - tot d h f = o.length := by
    have : o.length + tot d h f = tot d h g := hl
    omega
  rw [best, hl']
  exact opt_le h1 hg h2 C hC hK fun _ hx => hx

theorem supp_zero (d h : Nat) : Supp d h zeroProg := fun _ _ _ => rfl

theorem supp_full (d h : Nat) : Supp d h (fullProg d h) := fun _ _ hn => ite_eq_right hn

/-- The exact single-sample optimum, as a computable function of the number of layers. -/
def Hopt (d L K T : Nat) : Nat := (best d L K T zeroProg [] (fullProg d T) []).getD 0

theorem hopt_spec {d L K T : Nat} (hd : 1 ≤ d) (hex : ∃ n, HCost d L T K n) :
    best d L K T zeroProg [] (fullProg d T) [] = some (Hopt d L K T) ∧
      HOpt d L T K (Hopt d L K T) := by
  have hs := best_spec (L := L) (K := K) (D := []) (supp_zero d T) (supp_full d T)
    List.Pairwise.nil (Nat.zero_le K)
  have hiff : ∀ c, HCost d L T K c ↔ RunTo d L K zeroProg [] (fullProg d T) [] c := fun c =>
    (hcost_iff hd).trans ⟨fun ⟨o, E, h⟩ => ⟨o, E, h, fun _ hx => absurd hx List.not_mem_nil⟩,
      fun ⟨o, E, h, _⟩ => ⟨o, E, h⟩⟩
  obtain ⟨n, hn⟩ := hex
  obtain ⟨m, hm, _⟩ := hs.2 n ((hiff n).mp hn)
  have he : Hopt d L K T = m := by rw [Hopt, hm]; rfl
  rw [he]
  refine ⟨hm, (hiff m).mpr (hs.1 m hm), fun c hc => ?_⟩
  obtain ⟨m', hm', hle⟩ := hs.2 c ((hiff c).mp hc)
  rw [hm] at hm'
  rw [Option.some.inj hm']; exact hle

end W1
