/-
Cache traces, the canonical order and the order facts for the barrier obstruction.
-/
import WeightBypassPebbling.Model

namespace W1.Barrier

/-! ### Cache trace -/

/-- Cache visible just before request `j`. -/
def prev (C0 : List Page) (C : Nat → List Page) : Nat → List Page
  | 0 => C0
  | j + 1 => C j

def push (D : List Page) (C : Nat → List Page) : Nat → List Page
  | 0 => D
  | j + 1 => C j

theorem prev_push (C0 D : List Page) (C : Nat → List Page) (j : Nat) :
    prev C0 (push D C) (j + 1) = prev D C j := by
  cases j <;> rfl

structure Run (K : Nat) (C0 ws : List Page) (n : Nat) (C : Nat → List Page) (H : List Nat) :
    Prop where
  at_req : ∀ (j : Nat) w, ws[j]? = some w → (C j).Nodup ∧ (C j).length ≤ K ∧ w ∈ C j
  step : ∀ (j : Nat) w x, ws[j]? = some w → x ∈ C j → x = w ∨ x ∈ prev C0 C j
  nodup : H.Nodup
  count : ws.length ≤ n + H.length
  hit : ∀ j, j ∈ H → ∃ w, ws[j]? = some w ∧ w ∈ prev C0 C j

theorem nodup_succ {H : List Nat} (h : H.Nodup) : (H.map Nat.succ).Nodup :=
  nodup_map' h (fun _ _ _ _ e => Nat.succ.inj e)

theorem zero_notin_succ (H : List Nat) : (0 : Nat) ∉ H.map Nat.succ := by
  intro h
  obtain ⟨y, _, e⟩ := List.mem_map.mp h
  exact Nat.succ_ne_zero y e

theorem run_of_serve {K : Nat} {C0 ws : List Page} {n : Nat} {E : List Page}
    (h : Serve K C0 ws n E) : C0.Nodup → C0.length ≤ K → ∃ C H, Run K C0 ws n C H := by
  induction h with
  | nil C0 =>
    intro _ _
    refine ⟨fun _ => [], [], ?_, ?_, List.Pairwise.nil, Nat.zero_le _, ?_⟩
    · intro j w hw; simp only [List.getElem?_nil, reduceCtorEq] at hw
    · intro j w x hw; simp only [List.getElem?_nil, reduceCtorEq] at hw
    · intro j hj; exact absurd hj List.not_mem_nil
  | @evict C0 D E ws n hn hs _ ih =>
    intro _ hl
    have hD : D.length ≤ K := Nat.le_trans (length_le_of_nodup_subset hn hs) hl
    obtain ⟨C, H, r⟩ := ih hn hD
    have sub : ∀ j x, x ∈ prev D C j → x ∈ prev C0 C j := by
      intro j x hx
      cases j with
      | zero => exact hs x hx
      | succ j => exact hx
    refine ⟨C, H, r.at_req, ?_, r.nodup, r.count, ?_⟩
    · intro j w x hw hx
      cases r.step j w x hw hx with
      | inl e => exact Or.inl e
      | inr m => exact Or.inr (sub j x m)
    · intro j hj
      obtain ⟨w, h1, h2⟩ := r.hit j hj
      exact ⟨w, h1, sub j w h2⟩
  | @hit C0 E w ws n hw _ ih =>
    intro hn hl
    obtain ⟨C, H, r⟩ := ih hn hl
    refine ⟨push C0 C, 0 :: H.map Nat.succ, ?_, ?_, ?_, ?_, ?_⟩
    · intro j v hv
      cases j with
      | zero =>
        simp only [List.getElem?_cons_zero, Option.some.injEq] at hv
        subst hv; exact ⟨hn, hl, hw⟩
      | succ j => exact r.at_req j v (by simpa only [List.getElem?_cons_succ] using hv)
    · intro j v x hv hx
      cases j with
      | zero => exact Or.inr hx
      | succ j =>
        rw [prev_push]
        exact r.step j v x (by simpa only [List.getElem?_cons_succ] using hv) hx
    · exact List.nodup_cons.mpr ⟨zero_notin_succ H, nodup_succ r.nodup⟩
    · have := r.count
      simp only [List.length_cons, List.length_map]; omega
    · intro j hj
      cases List.mem_cons.mp hj with
      | inl e => subst e; exact ⟨w, rfl, hw⟩
      | inr m =>
        obtain ⟨i, hi, e⟩ := List.mem_map.mp m
        subst e
        obtain ⟨v, h1, h2⟩ := r.hit i hi
        refine ⟨v, by simpa only [Nat.succ_eq_add_one, List.getElem?_cons_succ] using h1, ?_⟩
        rw [Nat.succ_eq_add_one, prev_push]; exact h2
  | @miss C0 E w ws n hw hc _ ih =>
    intro hn hl
    have hn' : (w :: C0).Nodup := List.nodup_cons.mpr ⟨hw, hn⟩
    have hl' : (w :: C0).length ≤ K := hc
    obtain ⟨C, H, r⟩ := ih hn' hl'
    refine ⟨push (w :: C0) C, H.map Nat.succ, ?_, ?_, nodup_succ r.nodup, ?_, ?_⟩
    · intro j v hv
      cases j with
      | zero =>
        simp only [List.getElem?_cons_zero, Option.some.injEq] at hv
        subst hv; exact ⟨hn', hl', List.mem_cons_self⟩
      | succ j => exact r.at_req j v (by simpa only [List.getElem?_cons_succ] using hv)
    · intro j v x hv hx
      cases j with
      | zero =>
        simp only [List.getElem?_cons_zero, Option.some.injEq] at hv
        subst hv
        exact List.mem_cons.mp hx
      | succ j =>
        rw [prev_push]
        exact r.step j v x (by simpa only [List.getElem?_cons_succ] using hv) hx
    · have := r.count
      simp only [List.length_cons, List.length_map]; omega
    · intro j hj
      obtain ⟨i, hi, e⟩ := List.mem_map.mp hj
      subst e
      obtain ⟨v, h1, h2⟩ := r.hit i hi
      refine ⟨v, by simpa only [Nat.succ_eq_add_one, List.getElem?_cons_succ] using h1, ?_⟩
      rw [Nat.succ_eq_add_one, prev_push]; exact h2

/-! ### The canonical order -/

def canon (d T : Nat) : List Mac :=
  (List.range T).flatMap fun t => (List.range d).flatMap fun i =>
    (List.range d).map fun k => ⟨t, i, k⟩

def Lex (a b : Mac) : Prop :=
  a.layer < b.layer ∨ (a.layer = b.layer ∧ (a.row < b.row ∨ (a.row = b.row ∧ a.col < b.col)))

theorem mem_canon {d T : Nat} {x : Mac} : x ∈ canon d T ↔ x.Valid d T := by
  constructor
  · intro h
    obtain ⟨t, ht, h⟩ := List.mem_flatMap.mp h
    obtain ⟨i, hi, h⟩ := List.mem_flatMap.mp h
    obtain ⟨k, hk, e⟩ := List.mem_map.mp h
    subst e
    exact ⟨List.mem_range.mp ht, List.mem_range.mp hi, List.mem_range.mp hk⟩
  · intro ⟨h1, h2, h3⟩
    exact List.mem_flatMap.mpr ⟨x.layer, List.mem_range.mpr h1,
      List.mem_flatMap.mpr ⟨x.row, List.mem_range.mpr h2,
        List.mem_map.mpr ⟨x.col, List.mem_range.mpr h3, rfl⟩⟩⟩

theorem range_lt (n : Nat) : (List.range n).Pairwise (· < ·) := by
  induction n with
  | zero => exact List.Pairwise.nil
  | succ n ih =>
    rw [List.range_succ]
    refine List.pairwise_append.mpr ⟨ih, List.pairwise_singleton _ _, ?_⟩
    intro a ha b hb
    have h1 := List.mem_range.mp ha
    have h2 := List.mem_singleton.mp hb
    omega

theorem pairwise_flat {α β : Type} {R : β → β → Prop} {S : α → α → Prop} {f : α → List β}
    {l : List α} (hl : l.Pairwise S) (h1 : ∀ a, (f a).Pairwise R)
    (h2 : ∀ a b, S a b → ∀ x, x ∈ f a → ∀ y, y ∈ f b → R x y) : (l.flatMap f).Pairwise R := by
  induction hl with
  | nil => exact List.Pairwise.nil
  | @cons a l ha _ ih =>
    rw [List.flatMap_cons]
    refine List.pairwise_append.mpr ⟨h1 a, ih, ?_⟩
    intro x hx y hy
    obtain ⟨b, hb, hy⟩ := List.mem_flatMap.mp hy
    exact h2 a b (ha b hb) x hx y hy

theorem canon_sorted (d T : Nat) : (canon d T).Pairwise Lex := by
  refine pairwise_flat (range_lt T) (fun t => ?_) (fun a b hab x hx y hy => ?_)
  · refine pairwise_flat (range_lt d) (fun i => ?_) (fun a b hab x hx y hy => ?_)
    · exact List.pairwise_map.mpr ((range_lt d).imp (fun h => Or.inr ⟨rfl, Or.inr ⟨rfl, h⟩⟩))
    · obtain ⟨_, _, e⟩ := List.mem_map.mp hx
      obtain ⟨_, _, e'⟩ := List.mem_map.mp hy
      subst e e'
      exact Or.inr ⟨rfl, Or.inl hab⟩
  · obtain ⟨_, _, hx⟩ := List.mem_flatMap.mp hx
    obtain ⟨_, _, e⟩ := List.mem_map.mp hx
    obtain ⟨_, _, hy⟩ := List.mem_flatMap.mp hy
    obtain ⟨_, _, e'⟩ := List.mem_map.mp hy
    subst e e'
    exact Or.inl hab

theorem lex_irrefl (a : Mac) : ¬ Lex a a := by
  unfold Lex; omega

theorem lex_asymm {a b : Mac} (h : Lex a b) : ¬ Lex b a := by
  unfold Lex at *; omega

theorem canon_nodup (d T : Nat) : (canon d T).Nodup :=
  List.Pairwise.imp (S := (· ≠ ·)) (fun {a b} (h : Lex a b) (e : a = b) => by
    subst e; exact lex_irrefl a h) (canon_sorted d T)

theorem canon_length (d T : Nat) : (canon d T).length = T * d * d := by
  unfold canon
  rw [length_flatMap_const (c := d * d), List.length_range, Nat.mul_assoc]
  intro t _
  rw [length_flatMap_const (c := d), List.length_range]
  intro i _
  rw [List.length_map, List.length_range]

theorem canon_topo (d T : Nat) : IsTopo d T (canon d T) where
  nodup := canon_nodup d T
  mem_iff _ := mem_canon
  pred_mem := by
    intro l₁ x l₂ e y hy
    have hx : x.Valid d T := mem_canon.mp (e ▸ List.mem_append_right _ List.mem_cons_self)
    have hyx : Lex y x := by
      cases hy with
      | inl h =>
        obtain ⟨a, b, c⟩ := h
        exact Or.inr ⟨a, Or.inr ⟨b, by omega⟩⟩
      | inr h => exact Or.inl (by have := h.1; omega)
    have hyv : y.Valid d T := by
      obtain ⟨h1, h2, h3⟩ := hx
      cases hy with
      | inl h =>
        obtain ⟨a, b, c⟩ := h
        exact ⟨by omega, by omega, by omega⟩
      | inr h =>
        obtain ⟨a, b, c⟩ := h
        exact ⟨by omega, by omega, by omega⟩
    have hm : y ∈ l₁ ++ x :: l₂ := e ▸ mem_canon.mpr hyv
    have hs : (l₁ ++ x :: l₂).Pairwise Lex := by rw [← e]; exact canon_sorted d T
    cases List.mem_append.mp hm with
    | inl h => exact h
    | inr h =>
      cases List.mem_cons.mp h with
      | inl h => exact absurd (h ▸ hyx) (lex_irrefl x)
      | inr h =>
        have := (List.pairwise_cons.mp (List.pairwise_append.mp hs).2.1).1 y h
        exact absurd hyx (lex_asymm this)

theorem serve_all {K : Nat} (hK : 1 ≤ K) (ws C : List Page) :
    ∃ E, Serve K C ws ws.length E := by
  induction ws generalizing C with
  | nil => exact ⟨C, .nil C⟩
  | cons w ws ih =>
    obtain ⟨E, h⟩ := ih [w]
    exact ⟨E, .evict (D := []) List.Pairwise.nil (fun x hx => absurd hx List.not_mem_nil)
      (.miss List.not_mem_nil hK h)⟩

theorem topo_length {d T : Nat} {o : List Mac} (h : IsTopo d T o) : o.length = T * d * d := by
  rw [← canon_length d T]
  exact Nat.le_antisymm
    (length_le_of_nodup_subset h.nodup (fun x hx => mem_canon.mpr ((h.mem_iff x).mp hx)))
    (length_le_of_nodup_subset (canon_nodup d T) (fun x hx => (h.mem_iff x).mpr (mem_canon.mp hx)))

/-! ### Positions in an order -/

def idx (x : Mac) : List Mac → Nat
  | [] => 0
  | a :: l => if a = x then 0 else idx x l + 1

theorem get_idx {x : Mac} {l : List Mac} (h : x ∈ l) : l[idx x l]? = some x := by
  induction l with
  | nil => exact absurd h List.not_mem_nil
  | cons a l ih =>
    unfold idx
    by_cases e : a = x
    · rw [ite_eq_left e, e]; rfl
    · rw [ite_eq_right e, List.getElem?_cons_succ]
      cases List.mem_cons.mp h with
      | inl h => exact absurd h.symm e
      | inr h => exact ih h

theorem mem_of_get {x : Mac} {l : List Mac} {j : Nat} (h : l[j]? = some x) : x ∈ l :=
  List.mem_of_getElem? h

theorem idx_get {x : Mac} {l : List Mac} (hn : l.Nodup) {j : Nat} (h : l[j]? = some x) :
    idx x l = j := by
  induction l generalizing j with
  | nil => simp only [List.getElem?_nil, reduceCtorEq] at h
  | cons a l ih =>
    have hc := List.nodup_cons.mp hn
    unfold idx
    cases j with
    | zero =>
      simp only [List.getElem?_cons_zero, Option.some.injEq] at h
      rw [ite_eq_left h]
    | succ j =>
      rw [List.getElem?_cons_succ] at h
      have e : a ≠ x := fun e => hc.1 (e ▸ mem_of_get h)
      rw [ite_eq_right e, ih hc.2 h]

theorem idx_inj {x y : Mac} {l : List Mac} (hx : x ∈ l) (hy : y ∈ l) (e : idx x l = idx y l) :
    x = y := by
  have h1 := get_idx hx
  rw [e, get_idx hy] at h1
  exact (Option.some.inj h1).symm

theorem idx_split {x : Mac} {l₁ l₂ : List Mac} (h : x ∉ l₁) :
    idx x (l₁ ++ x :: l₂) = l₁.length := by
  induction l₁ with
  | nil => simp only [List.nil_append, idx, ite_true, List.length_nil]
  | cons a l ih =>
    have e : a ≠ x := fun e => h (e ▸ List.mem_cons_self)
    simp only [List.cons_append, idx, ite_eq_right e, List.length_cons,
      ih (fun m => h (List.mem_cons_of_mem _ m))]

theorem idx_lt_of_mem {y : Mac} {l₁ l₂ : List Mac} (h : y ∈ l₁) :
    idx y (l₁ ++ l₂) < l₁.length := by
  induction l₁ with
  | nil => exact absurd h List.not_mem_nil
  | cons a l ih =>
    simp only [List.cons_append, idx, List.length_cons]
    by_cases e : a = y
    · rw [ite_eq_left e]; omega
    · rw [ite_eq_right e]
      cases List.mem_cons.mp h with
      | inl h => exact absurd h.symm e
      | inr h => exact Nat.succ_lt_succ (ih h)

theorem split_of_mem {x : Mac} {l : List Mac} (h : x ∈ l) (hn : l.Nodup) :
    ∃ l₁ l₂, l = l₁ ++ x :: l₂ ∧ x ∉ l₁ := by
  obtain ⟨l₁, l₂, e⟩ := List.append_of_mem h
  refine ⟨l₁, l₂, e, fun m => ?_⟩
  rw [e] at hn
  exact (List.pairwise_append.mp hn).2.2 x m x List.mem_cons_self rfl

/-- `y` precedes `x` when `y` is in every prefix before `x`. -/
theorem idx_lt_of_prefix {o : List Mac} (hn : o.Nodup) {x y : Mac} (hx : x ∈ o)
    (h : ∀ l₁ l₂, o = l₁ ++ x :: l₂ → y ∈ l₁) : idx y o < idx x o := by
  obtain ⟨l₁, l₂, e, hxl⟩ := split_of_mem hx hn
  have hy := h l₁ l₂ e
  rw [e, idx_split hxl]
  exact idx_lt_of_mem hy

/-! ### Order facts -/

section
variable {d T : Nat} {o : List Mac} (ht : IsTopo d T o)
include ht

theorem lt_pred {x y : Mac} (hx : x.Valid d T) (h : Pred d y x) : idx y o < idx x o :=
  idx_lt_of_prefix ht.nodup ((ht.mem_iff x).mpr hx)
    (fun l₁ l₂ e => ht.pred_mem l₁ x l₂ e y h)

theorem lt_col {t i k k' : Nat} (h1 : t < T) (h2 : i < d) (h : k < k') (h' : k' < d) :
    idx ⟨t, i, k⟩ o < idx ⟨t, i, k'⟩ o := by
  induction k' with
  | zero => exact absurd h (Nat.not_lt_zero _)
  | succ m ih =>
    have s : idx ⟨t, i, m⟩ o < idx ⟨t, i, m + 1⟩ o :=
      lt_pred ht (x := ⟨t, i, m + 1⟩) ⟨h1, h2, h'⟩ (Or.inl ⟨rfl, rfl, rfl⟩)
    by_cases e : k = m
    · subst e; exact s
    · exact Nat.lt_trans (ih (by omega) (by omega)) s

theorem le_col {t i k k' : Nat} (h1 : t < T) (h2 : i < d) (h : k ≤ k') (h' : k' < d) :
    idx ⟨t, i, k⟩ o ≤ idx ⟨t, i, k'⟩ o := by
  by_cases e : k = k'
  · subst e; exact Nat.le_refl _
  · exact Nat.le_of_lt (lt_col ht h1 h2 (by omega) h')

/-- Column `c` of the next layer waits for the end of row `c`. -/
theorem lt_next {t i c : Nat} (h1 : t + 1 < T) (h2 : i < d) (hc : c < d) :
    idx ⟨t, c, d - 1⟩ o < idx ⟨t + 1, i, c⟩ o :=
  lt_pred ht (x := ⟨t + 1, i, c⟩) ⟨h1, h2, hc⟩
    (Or.inr ⟨rfl, rfl, by show d - 1 + 1 = d; omega⟩)

theorem lt_next_last {t i : Nat} (h1 : t + 1 < T) (h2 : i < d) {z : Mac} (hz : z.Valid d T)
    (e : z.layer = t) : idx z o < idx ⟨t + 1, i, d - 1⟩ o := by
  obtain ⟨s, r, c⟩ := z
  obtain ⟨hs, hr, hc⟩ := hz
  simp only at e hs hr hc
  subst e
  have a := le_col ht (k := c) (k' := d - 1) hs hr (by omega) (by omega)
  have b := lt_next ht (c := r) h1 h2 hr
  have c' := le_col ht (k := r) (k' := d - 1) h1 h2 (by omega) (by omega)
  omega

theorem lt_far {x y : Mac} (hx : x.Valid d T) (hy : y.Valid d T) (h : x.layer + 2 ≤ y.layer) :
    idx x o < idx y o := by
  have key : ∀ n (y : Mac), y.Valid d T → y.layer = x.layer + 2 + n → idx x o < idx y o := by
    intro n
    induction n with
    | zero =>
      intro y hy e
      obtain ⟨s, r, c⟩ := y
      obtain ⟨hs, hr, hc⟩ := hy
      simp only at e hs hr hc
      subst e
      have a := lt_next_last ht (t := x.layer) (i := c) (by omega) hc hx rfl
      have b := lt_next ht (t := x.layer + 1) (i := r) (c := c) hs hr hc
      exact Nat.lt_trans a b
    | succ n ih =>
      intro y hy e
      obtain ⟨s, r, c⟩ := y
      obtain ⟨hs, hr, hc⟩ := hy
      simp only at e hs hr hc
      have a := ih ⟨x.layer + 2 + n, c, d - 1⟩
        ⟨show x.layer + 2 + n < T by omega, hc, show d - 1 < d by omega⟩ rfl
      have b := lt_next ht (t := x.layer + 2 + n) (i := r) (c := c) (by omega) hr hc
      have es : s = x.layer + 2 + n + 1 := by omega
      subst es
      exact Nat.lt_trans a b
  exact key (y.layer - (x.layer + 2)) y hy (by omega)

end

end W1.Barrier
