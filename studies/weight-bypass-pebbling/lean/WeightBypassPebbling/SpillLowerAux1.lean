/-
Counting toolkit for the spill lower bound: `countP` as a sum, fibres, extrema.
-/
import WeightBypassPebbling.SpillModel

namespace W1.Spill.Lower

/-! Choice-free facts about `==` on numbers: the general lemmas can pick up classical instances. -/

theorem nbeq_self (a : Nat) : (a == a) = true := decide_eq_true rfl

theorem nbeq_iff (a b : Nat) : (a == b) = true ↔ a = b := ⟨of_decide_eq_true, decide_eq_true⟩

theorem nbeq_false (a b : Nat) : (a == b) = false ↔ a ≠ b := decide_eq_false_iff_not

theorem nbeq_comm (a b : Nat) : (a == b) = (b == a) :=
  decide_eq_decide.mpr ⟨Eq.symm, Eq.symm⟩

theorem obeq_self (a : Nat) : (some a == some a) = true := nbeq_self a

theorem countP_zero {α : Type} (l : List α) (p : α → Bool) (h : ∀ a, a ∈ l → p a = false) :
    l.countP p = 0 := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    rw [List.countP_cons, ih (fun x hx => h x (List.mem_cons_of_mem _ hx)), h a List.mem_cons_self]
    rfl

/-- Indicator of a Boolean. -/
def ind (b : Bool) : Nat := if b then 1 else 0

theorem countP_range (n : Nat) (p : Nat → Bool) :
    (List.range n).countP p = sumTo n (fun i => ind (p i)) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ, List.countP_append, ih]
    simp only [sumTo, List.countP_cons, List.countP_nil, ind, Nat.zero_add]

theorem countP_split {α : Type} (l : List α) (p b : α → Bool) :
    l.countP p = l.countP (fun a => p a && b a) + l.countP (fun a => p a && !b a) := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    simp only [List.countP_cons]
    cases hp : p a <;> cases hb : b a <;>
      simp only [Bool.and_true, Bool.and_false, Bool.not_true, Bool.not_false,
        Bool.false_eq_true, ite_true, ite_false] <;> omega

theorem sum_ind_eq {n k : Nat} (h : k < n) : sumTo n (fun i => ind (k == i)) = 1 := by
  induction n with
  | zero => exact absurd h (Nat.not_lt_zero _)
  | succ n ih =>
    simp only [sumTo]
    by_cases hk : k = n
    · subst hk
      have h0 : sumTo k (fun i => ind (k == i)) = 0 := by
        refine sumTo_zero (fun i hi => ?_)
        have : (k == i) = false := (nbeq_false _ _).mpr (by omega)
        simp only [this, ind, Bool.false_eq_true, ite_false]
      rw [h0]; simp only [ind, nbeq_self, ite_true]
    · have : (k == n) = false := (nbeq_false _ _).mpr hk
      rw [ih (by omega)]
      simp only [this, ind, Bool.false_eq_true, ite_false]

/-- Sum over the fibres of `key` never exceeds the total. -/
theorem sum_fiber_le {α : Type} (l : List α) (p : α → Bool) (key : α → Nat) (n : Nat) :
    sumTo n (fun i => l.countP (fun a => p a && (key a == i))) ≤ l.countP p := by
  induction l with
  | nil =>
    simp only [List.countP_nil]
    exact Nat.le_of_eq (sumTo_zero (fun _ _ => rfl))
  | cons a l ih =>
    simp only [List.countP_cons]
    rw [sumTo_add]
    refine Nat.add_le_add ih ?_
    cases hp : p a
    · simp only [Bool.false_and, Bool.false_eq_true, ite_false]
      exact Nat.le_of_eq (sumTo_zero (fun _ _ => rfl))
    · simp only [Bool.true_and, ite_true]
      clear ih
      show sumTo n (fun i => ind (key a == i)) ≤ 1
      induction n with
      | zero => exact Nat.zero_le _
      | succ n ih =>
        show sumTo n (fun i => ind (key a == i)) + ind (key a == n) ≤ 1
        by_cases hk : key a = n
        · have h0 : sumTo n (fun i => ind (key a == i)) = 0 := by
            refine sumTo_zero (fun i hi => ?_)
            have : (key a == i) = false := (nbeq_false _ _).mpr (by omega)
            simp only [this, ind, Bool.false_eq_true, ite_false]
          have h1 : ind (key a == n) ≤ 1 := by unfold ind; split <;> omega
          omega
        · have : (key a == n) = false := (nbeq_false _ _).mpr hk
          have h1 : ind (key a == n) = 0 := by simp only [this, ind, Bool.false_eq_true, ite_false]
          omega

/-- If every fibre of `key` is bounded by `b`, the list is bounded by the sum of `b`. -/
theorem length_le_sum_fiber {α : Type} (l : List α) (key : α → Nat) (n : Nat) (b : Nat → Nat)
    (hk : ∀ a, a ∈ l → key a < n)
    (hb : ∀ i, i < n → l.countP (fun a => key a == i) ≤ b i) : l.length ≤ sumTo n b := by
  have h : ∀ l : List α, (∀ a, a ∈ l → key a < n) →
      l.length = sumTo n (fun i => l.countP (fun a => key a == i)) := by
    intro l
    induction l with
    | nil =>
      intro _
      exact (sumTo_zero (fun _ _ => rfl)).symm
    | cons a l ih =>
      intro hk
      simp only [List.countP_cons, List.length_cons]
      rw [sumTo_add, ← ih (fun x hx => hk x (List.mem_cons_of_mem _ hx))]
      exact congrArg (l.length + ·) (sum_ind_eq (hk a List.mem_cons_self)).symm
  rw [h l hk]
  exact sumTo_le hb

theorem sum_take_count (W : List Nat) (i n : Nat) :
    sumTo n (fun e => ind (W[e]? == some i)) = (W.take n).count i := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.take_add_one, List.count_append, ← ih]
    show _ + ind (W[n]? == some i) = _
    cases h : W[n]? with
    | none => rfl
    | some v =>
      simp only [Option.toList_some, List.count_cons, List.count_nil, Nat.zero_add, ind,
        Option.some_beq_some]
      rfl

theorem countP_range_getElem (W : List Nat) (i : Nat) :
    (List.range W.length).countP (fun e => W[e]? == some i) = W.count i := by
  rw [countP_range, sum_take_count, List.take_length]

theorem countP_remove {n e0 : Nat} (E : Nat → Bool) (h0 : e0 < n) (hE : E e0 = true) :
    (List.range n).countP (fun e => E e && !(e == e0)) + 1 = (List.range n).countP E := by
  rw [countP_split (List.range n) E (fun e => e == e0)]
  have : (List.range n).countP (fun a => E a && (a == e0)) = 1 := by
    rw [countP_range]
    have h : sumTo n (fun i => ind (E i && (i == e0))) = sumTo n (fun i => ind (e0 == i)) := by
      refine sumTo_congr (fun i _ => ?_)
      by_cases hi : i = e0
      · subst hi; simp only [hE, nbeq_self, Bool.and_self]
      · have h1 : (i == e0) = false := (nbeq_false _ _).mpr hi
        have h2 : (e0 == i) = false := (nbeq_false _ _).mpr (fun h => hi h.symm)
        simp only [h1, h2, Bool.and_false]
    rw [h, sum_ind_eq h0]
  omega

theorem sum_count (L : Nat) (l : List Nat) (h : ∀ x, x ∈ l → x < L) :
    sumTo L (fun e => l.count e) = l.length := by
  induction l with
  | nil => exact sumTo_zero (fun _ _ => rfl)
  | cons a l ih =>
    simp only [List.count_cons, List.length_cons]
    rw [sumTo_add, ih (fun x hx => h x (List.mem_cons_of_mem _ hx))]
    exact congrArg (l.length + ·) (sum_ind_eq (h a List.mem_cons_self))

theorem exists_argmax (q : Nat → Nat) : ∀ n, 1 ≤ n → ∃ m, m < n ∧ ∀ i, i < n → q i ≤ q m
  | 0, h => absurd h (Nat.not_succ_le_zero _)
  | 1, _ => ⟨0, Nat.one_pos, fun i hi => by
      have : i = 0 := by omega
      subst this; exact Nat.le_refl _⟩
  | n + 2, _ => by
    obtain ⟨m, hm, h⟩ := exists_argmax q (n + 1) (by omega)
    by_cases hq : q m ≤ q (n + 1)
    · refine ⟨n + 1, by omega, fun i hi => ?_⟩
      by_cases hi' : i = n + 1
      · subst hi'; exact Nat.le_refl _
      · exact Nat.le_trans (h i (by omega)) hq
    · refine ⟨m, by omega, fun i hi => ?_⟩
      by_cases hi' : i = n + 1
      · subst hi'; omega
      · exact h i (by omega)

theorem exists_greatest (p : Nat → Bool) (n : Nat) (h : ∃ j, j < n ∧ p j = true) :
    ∃ m, m < n ∧ p m = true ∧ ∀ j, j < n → p j = true → j ≤ m := by
  induction n with
  | zero => obtain ⟨j, hj, _⟩ := h; exact absurd hj (Nat.not_lt_zero _)
  | succ n ih =>
    cases hn : p n
    · have h' : ∃ j, j < n ∧ p j = true := by
        obtain ⟨j, hj, hp⟩ := h
        refine ⟨j, ?_, hp⟩
        by_cases hjn : j = n
        · rw [hjn, hn] at hp; exact Bool.noConfusion hp
        · omega
      obtain ⟨m, hm, hpm, hmax⟩ := ih h'
      clear h h'
      refine ⟨m, by omega, hpm, fun j hj hp => ?_⟩
      by_cases hjn : j = n
      · rw [hjn, hn] at hp; exact Bool.noConfusion hp
      · exact hmax j (by omega) hp
    · exact ⟨n, Nat.lt_succ_self n, hn, fun j hj _ => Nat.le_of_lt_succ hj⟩

/-- Largest index below `n` satisfying `p` (zero if there is none). -/
def lastLt (p : Nat → Bool) : Nat → Nat
  | 0 => 0
  | n + 1 => if p n then n else lastLt p n

theorem lastLt_spec (p : Nat → Bool) (n : Nat) (h : ∃ j, j < n ∧ p j = true) :
    lastLt p n < n ∧ p (lastLt p n) = true ∧ ∀ j, lastLt p n < j → j < n → p j = false := by
  induction n with
  | zero => obtain ⟨j, hj, _⟩ := h; exact absurd hj (Nat.not_lt_zero _)
  | succ n ih =>
    cases hn : p n
    · have e : lastLt p (n + 1) = lastLt p n := by
        simp only [lastLt, hn, Bool.false_eq_true, ite_false]
      have h' : ∃ j, j < n ∧ p j = true := by
        obtain ⟨j, hj, hp⟩ := h
        refine ⟨j, ?_, hp⟩
        by_cases hjn : j = n
        · rw [hjn, hn] at hp; exact Bool.noConfusion hp
        · omega
      clear h
      obtain ⟨h1, h2, h3⟩ := ih h'
      clear h'
      rw [e]
      refine ⟨by omega, h2, fun j hj hj' => ?_⟩
      by_cases hjn : j = n
      · rw [hjn]; exact hn
      · exact h3 j hj (by omega)
    · have e : lastLt p (n + 1) = n := by simp only [lastLt, hn, ite_true]
      rw [e]
      exact ⟨Nat.lt_succ_self n, hn,
        fun j hj hj' => absurd hj (Nat.not_lt.mpr (Nat.le_of_lt_succ hj'))⟩

/-- Adjacent marked pairs are fewer than marked points. -/
theorem adj_count (b : Nat → Bool) (m : Nat) :
    sumTo m (fun i => ind (b i && b (i + 1))) ≤ sumTo (m + 1) (fun i => ind (b i)) - 1 := by
  have key : ∀ m, sumTo m (fun i => ind (b i && b (i + 1))) ≤ sumTo (m + 1) (fun i => ind (b i)) - 1
      ∧ (b m = true → sumTo m (fun i => ind (b i && b (i + 1))) + 1
          ≤ sumTo (m + 1) (fun i => ind (b i))) := by
    intro m
    induction m with
    | zero =>
      refine ⟨Nat.zero_le _, fun h => ?_⟩
      simp only [sumTo, ind, h, ite_true]
      omega
    | succ m ih =>
      have e1 : sumTo (m + 1) (fun i => ind (b i && b (i + 1)))
          = sumTo m (fun i => ind (b i && b (i + 1))) + ind (b m && b (m + 1)) := rfl
      have e2 : sumTo (m + 1 + 1) (fun i => ind (b i))
          = sumTo (m + 1) (fun i => ind (b i)) + ind (b (m + 1)) := rfl
      rw [e1, e2]
      cases h1 : b m <;> cases h2 : b (m + 1) <;>
        simp only [ind, Bool.and_true, Bool.and_false, Bool.false_eq_true, ite_true, ite_false]
      · exact ⟨by have := ih.1; unfold ind at this; omega, fun h => h.elim⟩
      · have := ih.1
        unfold ind at this
        exact ⟨by omega, fun _ => by omega⟩
      · have := ih.1
        unfold ind at this
        exact ⟨by omega, fun h => h.elim⟩
      · have := ih.2 h1
        unfold ind at this
        exact ⟨by omega, fun _ => by omega⟩
  exact (key m).1

end W1.Spill.Lower
