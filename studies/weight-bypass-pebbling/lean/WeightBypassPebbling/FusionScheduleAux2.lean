/-
The layer barrier schedule with two weight slots.
-/
import WeightBypassPebbling.FusionScheduleAux1

namespace W1.Fusion

/-- Layer `t` sends one weight entry to layer `t + L`. -/
def Start (L R t : Nat) : Prop :=
  t < L * R - L ∧ (t % (2 * L - 1) = 0 ∨ t % (2 * L - 1) = L - 1)

instance (L R t : Nat) : Decidable (Start L R t) := by unfold Start; infer_instance

def erow (L t : Nat) : Nat := if t % (2 * L - 1) = 0 then 1 else 0
def ecol (d L t : Nat) : Nat := if t % (2 * L - 1) = 0 then 0 else d - 1
def entry (d L t : Nat) : Page := ⟨t % L, erow L t, ecol d L t⟩

/-- Entries saved before the layer `j - 1` and still needed after layer `j`. -/
def older (d L R j : Nat) : List Page :=
  ((List.range j).filter fun u => decide (Start L R u ∧ j < u + L)).map (entry d L)

def cacheB (d L R j : Nat) : List Page :=
  if L ≤ j ∧ Start L R (j - L) then entry d L (j - L) :: older d L R j else older d L R j

theorem mem_older {d L R j : Nat} {p : Page} :
    p ∈ older d L R j ↔ ∃ u, u < j ∧ (Start L R u ∧ j < u + L) ∧ entry d L u = p := by
  unfold older
  rw [List.mem_map]
  constructor
  · intro ⟨u, hu, he⟩
    have := List.mem_filter.mp hu
    exact ⟨u, List.mem_range.mp this.1, of_decide_eq_true this.2, he⟩
  · intro ⟨u, h1, h2, he⟩
    exact ⟨u, List.mem_filter.mpr ⟨List.mem_range.mpr h1, decide_eq_true h2⟩, he⟩

theorem mod_ne_of_close {L a b : Nat} (h1 : a < b) (h2 : b < a + L) : a % L ≠ b % L := by
  intro h
  have ha := Nat.div_add_mod a L
  have hb := Nat.div_add_mod b L
  by_cases hq : b / L ≤ a / L
  · have := Nat.mul_le_mul_left L hq
    omega
  · have := Nat.mul_le_mul_left L (show a / L + 1 ≤ b / L by omega)
    rw [Nat.mul_add, Nat.mul_one] at this
    omega

/-- Two starts at distance at most `L` alternate between the two kinds. -/
theorem start_gap {L R a b : Nat} (hL : 2 ≤ L) (ha : Start L R a) (hb : Start L R b)
    (h1 : a < b) (h2 : b ≤ a + L) :
    (a % (2 * L - 1) = 0 ∧ b = a + (L - 1) ∧ b % (2 * L - 1) = L - 1) ∨
    (a % (2 * L - 1) = L - 1 ∧ b = a + L ∧ b % (2 * L - 1) = 0) := by
  have ea := Nat.div_add_mod a (2 * L - 1)
  have eb := Nat.div_add_mod b (2 * L - 1)
  have ha' := ha.2
  have hb' := hb.2
  generalize hp : 2 * L - 1 = p at *
  generalize a % p = r at *
  generalize b % p = s at *
  generalize a / p = q at *
  generalize b / p = w at *
  have hw : w = q ∨ w = q + 1 := by
    by_cases h : w < q
    · have := Nat.mul_le_mul_left p (show w + 1 ≤ q by omega)
      rw [Nat.mul_add, Nat.mul_one] at this
      omega
    · by_cases h' : q + 2 ≤ w
      · have := Nat.mul_le_mul_left p h'
        rw [Nat.mul_add] at this
        omega
      · omega
  have hw' : (w = q ∧ b + r = a + s) ∨ (w = q + 1 ∧ b + r = a + s + p) := by
    cases hw with
    | inl h =>
      subst h
      exact .inl ⟨rfl, by omega⟩
    | inr h =>
      subst h
      rw [Nat.mul_add, Nat.mul_one] at eb
      exact .inr ⟨rfl, by omega⟩
  have key : (r = 0 ∧ s = L - 1 ∧ b = a + (L - 1)) ∨ (r = L - 1 ∧ s = 0 ∧ b = a + L) := by
    rcases ha' with h | h <;> rcases hb' with h' | h' <;> rcases hw' with ⟨_, e⟩ | ⟨_, e⟩
    all_goals first
      | exact .inl ⟨by omega, by omega, by omega⟩
      | exact .inr ⟨by omega, by omega, by omega⟩
      | exact absurd e (by omega)
  rcases key with ⟨k1, k2, k3⟩ | ⟨k1, k2, k3⟩
  · exact .inl ⟨k1, k3, k2⟩
  · exact .inr ⟨k1, k3, k2⟩

theorem older_nodup (d L R j : Nat) : (older d L R j).Nodup := by
  unfold older
  refine nodup_map' (List.Pairwise.filter _ (nodup_range' j)) (fun a ha b hb he => ?_)
  have ha' := List.mem_filter.mp ha
  have hb' := List.mem_filter.mp hb
  have h1 := List.mem_range.mp ha'.1
  have h2 := List.mem_range.mp hb'.1
  have h3 := (of_decide_eq_true ha'.2).2
  have h4 := (of_decide_eq_true hb'.2).2
  have hm : a % L = b % L := congrArg Page.mat he
  rcases Nat.lt_trichotomy a b with h | h | h
  · exact absurd hm (mod_ne_of_close h (by omega))
  · exact h
  · exact absurd hm.symm (mod_ne_of_close h (by omega))

theorem older_len {d L R j : Nat} (hL : 2 ≤ L) : (older d L R j).length ≤ 1 := by
  have hn := older_nodup d L R j
  match h : older d L R j with
  | [] => exact Nat.zero_le _
  | [_] => exact Nat.le_refl _
  | a :: b :: l =>
    rw [h] at hn
    have hab : a ≠ b := fun e => (List.nodup_cons.mp hn).1 (e ▸ List.mem_cons_self)
    have ha : a ∈ older d L R j := h ▸ List.mem_cons_self
    have hb : b ∈ older d L R j := h ▸ List.mem_cons_of_mem _ List.mem_cons_self
    obtain ⟨u, u1, u2, ue⟩ := mem_older.mp ha
    obtain ⟨v, v1, v2, ve⟩ := mem_older.mp hb
    have huv : u ≠ v := fun e => hab (by rw [← ue, ← ve, e])
    have key : ∀ x y, x < j → (Start L R x ∧ j < x + L) → y < j → (Start L R y ∧ j < y + L) →
        x < y → False := by
      intro x y x1 x2 y1 y2 hxy
      have := start_gap hL x2.1 y2.1 hxy (by omega)
      omega
    rcases Nat.lt_or_gt_of_ne huv with h | h
    · exact (key u v u1 u2 v1 v2 h).elim
    · exact (key v u v1 v2 u1 u2 h).elim

/-- Pages of earlier starts that are still live use another weight matrix than layer `j`. -/
theorem older_mat {d L R j : Nat} {p : Page} (h : p ∈ older d L R j) : p.mat ≠ j % L := by
  obtain ⟨u, h1, h2, rfl⟩ := mem_older.mp h
  exact mod_ne_of_close h1 h2.2

theorem cacheB_nodup (d L R j : Nat) : (cacheB d L R j).Nodup := by
  unfold cacheB
  by_cases h : L ≤ j ∧ Start L R (j - L)
  · rw [ite_eq_left h]
    refine List.nodup_cons.mpr ⟨fun hm => ?_, older_nodup _ _ _ _⟩
    apply older_mat hm
    show (j - L) % L = j % L
    conv => rhs; rw [show j = j - L + L by omega]
    rw [Nat.add_mod_right]
  · rw [ite_eq_right h]; exact older_nodup _ _ _ _

/-- The incoming row: misses, then the saved column as a hit (first in the row, or with only one
page cached), which frees its slot. -/
theorem consumeRow {d L t i c : Nat} {f : Nat → Nat → Nat} {C C' : List Page} {q : Page}
    (hi : i < d) (hc : c < d) (hf : f t i = 0)
    (hprev : ∀ t', t = t' + 1 → ∀ k, k < d → f t' k = d)
    (hC : C.Nodup) (hC' : C'.Nodup) (hsub : ∀ x, x ∈ C' → x ∈ C) (hlen : C'.length < 2)
    (hfirst : 0 < c → C.length < 2) (hq : q = ⟨t % L, i, c⟩) (hqC : q ∈ C)
    (hfresh : ∀ p, p ∈ C → p.mat = t % L → p.row = i → p = q) (hqC' : q ∉ C') :
    Run d L 2 (fun x => x.layer = t) ⟨f, C⟩ (d - 1) ⟨setRow f t i d, C'⟩ := by
  have hA : ∀ i k, (⟨t, i, k⟩ : Mac).layer = t := fun _ _ => rfl
  have opn : ∀ (g : Nat → Nat → Nat) (n : Nat), (∀ t', t' ≠ t → ∀ k, g t' k = f t' k) →
      g t i + n ≤ d → Open d g t i n := fun g n hg hn =>
    ⟨hi, hn, fun t' ht k _ hk => by
      rw [hg t' (by omega)]; exact hprev t' ht k (by omega)⟩
  have h1 : Run d L 2 (fun x => x.layer = t) ⟨f, C⟩ c ⟨setRow f t i c, C⟩ := by
    by_cases h0 : c = 0
    · subst h0
      have e : setRow f t i 0 = f := by rw [← hf, setRow_self]
      rw [e]; exact Run.refl _
    · have := missSeg (d := d) (L := L) (K := 2) (A := fun x => x.layer = t) hA hC (hfirst (by omega)) i c f
        (opn f c (fun _ _ _ => rfl) (by omega)) (fun p hm h => by
          have hm' := mem_segPages.mp hm
          have := hfresh p h hm'.1 hm'.2.1
          rw [this, hq, hf] at hm'
          simp only at hm'
          omega)
      rwa [hf, Nat.zero_add] at this
  have h2 := hitSeg (d := d) (L := L) (K := 2) (A := fun x => x.layer = t) (C := C) hA i 1 (setRow f t i c)
    (opn _ _ (fun t' h k => setRow_layer h) (by rw [setRow_same]; omega))
    (fun p hm => by
      rw [setRow_same] at hm
      have hm' := mem_segPages.mp hm
      have : p = q := by
        obtain ⟨a, b, k⟩ := p
        simp only at hm'
        rw [hq, hm'.1, hm'.2.1, show k = c by omega]
      rw [this]; exact hqC)
  rw [setRow_same, setRow_setRow] at h2
  have h3 := missSeg (d := d) (L := L) (K := 2) (A := fun x => x.layer = t) (C := C') hA hC' hlen i (d - (c + 1))
    (setRow f t i (c + 1))
    (opn _ _ (fun t' h k => setRow_layer h) (by rw [setRow_same]; omega))
    (fun p hm h => by
      rw [setRow_same] at hm
      have hm' := mem_segPages.mp hm
      have e := hfresh p (hsub p h) hm'.1 hm'.2.1
      exact hqC' (e ▸ h))
  rw [setRow_same, setRow_setRow] at h3
  have e : c + 1 + (d - (c + 1)) = d := by omega
  rw [e] at h3
  exact h1.trans (h2.trans ((Run.evict hC' hsub).trans h3 rfl) rfl) (by omega)

def progB (d j : Nat) : Nat → Nat → Nat := fun t i => if t < j ∧ i < d then d else 0

theorem stageB {d L R j : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) :
    ∃ n, n + (if L ≤ j ∧ Start L R (j - L) then 1 else 0) = d * d ∧
      Run d L 2 (fun x => x.layer = j) ⟨progB d j, cacheB d L R j⟩ n
        ⟨progB d (j + 1), cacheB d L R (j + 1)⟩ := by
  have hA : ∀ i k, (⟨j, i, k⟩ : Mac).layer = j := fun _ _ => rfl
  let inn : Prop := L ≤ j ∧ Start L R (j - L)
  let ri := erow L (j - L)
  let ro := erow L j
  let I := (List.range d).filter fun i => decide (¬ (inn ∧ i = ri) ∧ ¬ (Start L R j ∧ i = ro))
  have hmemI : ∀ i, i ∈ I ↔ i < d ∧ ¬ (inn ∧ i = ri) ∧ ¬ (Start L R j ∧ i = ro) := by
    intro i
    simp only [I, List.mem_filter, List.mem_range, decide_eq_true_eq]
  have hInd : I.Nodup := List.Pairwise.filter _ (nodup_range' d)
  have herow : ∀ t, erow L t < d := fun t => by unfold erow; split <;> omega
  have hecol : ∀ t, ecol d L t < d := fun t => by unfold ecol; split <;> omega
  have hprev : ∀ g : Nat → Nat → Nat, (∀ t', t' < j → ∀ k, g t' k = progB d j t' k) →
      ∀ t', j = t' + 1 → ∀ k, k < d → g t' k = d := by
    intro g hg t' ht k hk
    rw [hg t' (by omega)]
    exact ite_eq_left ⟨by omega, hk⟩
  have h0 : ∀ i, progB d j j i = 0 := fun i => ite_eq_right (fun h => Nat.lt_irrefl _ h.1)
  have hC1n := older_nodup d L R j
  have hC1l : (older d L R j).length ≤ 1 := older_len hL
  -- a start in layer j with column 0 has no other live start before it
  have hempty : Start L R j → j % (2 * L - 1) = 0 → older d L R j = [] := by
    intro _ hj
    refine nil_of_no_mem (fun p hp => ?_)
    obtain ⟨u, h1, h2, _⟩ := mem_older.mp hp
    have := start_gap hL h2.1 ‹Start L R j› h1 (by omega)
    omega
  -- incoming row
  have part1 : Run d L 2 (fun x => x.layer = j) ⟨progB d j, cacheB d L R j⟩
      (if inn then d - 1 else 0)
      ⟨setRows (progB d j) j (if inn then [ri] else []) (fun _ => d), older d L R j⟩ := by
    by_cases hin : inn
    · rw [ite_eq_left hin, ite_eq_left hin]
      have hC : cacheB d L R j = entry d L (j - L) :: older d L R j := ite_eq_left hin
      have hmat : (j - L) % L = j % L := by
        conv => rhs; rw [show j = j - L + L by have := hin.1; omega]
        rw [Nat.add_mod_right]
      have hq : entry d L (j - L) = ⟨j % L, ri, ecol d L (j - L)⟩ := by
        unfold entry; rw [hmat]
      have hqo : entry d L (j - L) ∉ older d L R j := fun h => older_mat h hmat
      have e : setRows (progB d j) j [ri] (fun _ => d) = setRow (progB d j) j ri d := by
        funext t' i'
        simp only [setRows, setRow, List.mem_singleton]
      rw [e]
      refine consumeRow (herow _) (hecol (j - L)) (h0 _) (hprev _ (fun _ _ _ => rfl))
        (cacheB_nodup _ _ _ _) hC1n ?_ (Nat.lt_succ_of_le hC1l) ?_ hq ?_ ?_ hqo
      · exact fun x hx => hC ▸ List.mem_cons_of_mem _ hx
      · intro hc
        -- the saved column is the last one, so no other start is live
        have hk : (j - L) % (2 * L - 1) ≠ 0 := fun h => by
          unfold ecol at hc; rw [ite_eq_left h] at hc; omega
        have : older d L R j = [] := by
          refine nil_of_no_mem (fun p hp => ?_)
          obtain ⟨u, h1, h2, _⟩ := mem_older.mp hp
          have hL' := hin.1
          have := start_gap hL hin.2 h2.1 (by omega) (by omega)
          omega
        rw [hC, this]; exact Nat.lt_succ_self _
      · rw [hC]; exact List.mem_cons_self
      · intro p hp hm _
        rw [hC] at hp
        cases List.mem_cons.mp hp with
        | inl h => exact h
        | inr h => exact absurd hm (older_mat h)
    · rw [ite_eq_right hin, ite_eq_right hin]
      have e : setRows (progB d j) j [] (fun _ => d) = progB d j := by
        funext t' i'
        exact ite_eq_right (fun h => List.not_mem_nil h.2)
      have hC : cacheB d L R j = older d L R j := ite_eq_right hin
      rw [e, hC]; exact Run.refl _
  generalize hf1 : setRows (progB d j) j (if inn then [ri] else []) (fun _ => d) = f1 at part1
  have hf1l : ∀ t', t' ≠ j → ∀ k, f1 t' k = progB d j t' k := by
    intro t' ht k; rw [← hf1]; exact ite_eq_right (fun h => ht h.1)
  have hf1in : ∀ i, inn → i = ri → f1 j i = d := by
    intro i hin hi
    rw [← hf1]
    exact ite_eq_left ⟨rfl, by rw [ite_eq_left hin, hi]; exact List.mem_cons_self⟩
  have hf1no : ∀ i, ¬ (inn ∧ i = ri) → f1 j i = 0 := by
    intro i hi
    rw [← hf1]
    unfold setRows
    rw [ite_eq_right, h0]
    intro h
    by_cases hin : inn
    · rw [ite_eq_left hin] at h; exact hi ⟨hin, List.mem_singleton.mp h.2⟩
    · rw [ite_eq_right hin] at h; exact List.not_mem_nil h.2
  -- the other rows
  have part2 := missRows (d := d) (L := L) (K := 2) (t := j) (A := fun x => x.layer = j) hA
    (C := older d L R j) hC1n (Nat.lt_succ_of_le hC1l) (fun _ => d) I hInd f1
    (fun i hi => by
      have h := (hmemI i).mp hi
      rw [hf1no i h.2.1]; exact ⟨h.1, Nat.zero_le _, Nat.le_refl _⟩)
    (hprev _ (fun t' ht k => hf1l t' (by omega) k))
    (fun p hp hm _ => older_mat hp hm)
  have hsum : (I.map fun i => d - f1 j i).sum = I.length * d := by
    have : (I.map fun i => d - f1 j i) = I.map fun _ => d := List.map_congr_left (fun i hi => by
      rw [hf1no i ((hmemI i).mp hi).2.1, Nat.sub_zero])
    rw [this, List.map_const', List.sum_replicate_nat]
  rw [hsum] at part2
  generalize hf2 : setRows f1 j I (fun _ => d) = f2 at part2
  have hf2l : ∀ t', t' ≠ j → ∀ k, f2 t' k = progB d j t' k := by
    intro t' ht k; rw [← hf2, ← hf1l t' ht k]; exact ite_eq_right (fun h => ht h.1)
  have hf2I : ∀ i, i ∈ I → f2 j i = d := by
    intro i hi; rw [← hf2]; exact ite_eq_left ⟨rfl, hi⟩
  have hf2nI : ∀ i, i ∉ I → f2 j i = f1 j i := by
    intro i hi; rw [← hf2]; exact ite_eq_right (fun h => hi h.2)
  -- the outgoing row
  have hne : inn → Start L R j → ro ≠ ri := by
    intro hin hout
    have hL' := hin.1
    have := start_gap hL hin.2 hout (by omega) (by omega)
    have h1 : j % (2 * L - 1) = 0 := by omega
    have h2 : (j - L) % (2 * L - 1) ≠ 0 := by omega
    simp only [ro, ri, erow, ite_eq_left h1, ite_eq_right h2]
    omega
  have part3 : ∃ D : List Page, ∃ f3, (∀ p, p ∈ cacheB d L R (j + 1) → p ∈ D) ∧
      f3 = progB d (j + 1) ∧
      Run d L 2 (fun x => x.layer = j) ⟨f2, older d L R j⟩ (if Start L R j then d else 0)
        ⟨f3, D⟩ := by
    have hnext : ∀ p, p ∈ cacheB d L R (j + 1) →
        p ∈ older d L R j ∨ (Start L R j ∧ p = entry d L j) := by
      intro p hp
      have : ∃ u, u < j + 1 ∧ Start L R u ∧ j + 1 ≤ u + L ∧ entry d L u = p := by
        unfold cacheB at hp
        by_cases h : L ≤ j + 1 ∧ Start L R (j + 1 - L)
        · rw [ite_eq_left h] at hp
          cases List.mem_cons.mp hp with
          | inl e => exact ⟨j + 1 - L, by omega, h.2, by omega, e.symm⟩
          | inr hp =>
            obtain ⟨u, h1, h2, h3⟩ := mem_older.mp hp
            exact ⟨u, h1, h2.1, by omega, h3⟩
        · rw [ite_eq_right h] at hp
          obtain ⟨u, h1, h2, h3⟩ := mem_older.mp hp
          exact ⟨u, h1, h2.1, by omega, h3⟩
      obtain ⟨u, h1, h2, h3, h4⟩ := this
      by_cases hu : u = j
      · subst hu; exact .inr ⟨h2, h4.symm⟩
      · exact .inl (mem_older.mpr ⟨u, by omega, ⟨h2, by omega⟩, h4⟩)
    have hfull : ∀ f3 : Nat → Nat → Nat, (∀ t', t' ≠ j → ∀ k, f3 t' k = progB d j t' k) →
        (∀ i, i < d → f3 j i = d) → (∀ i, ¬ i < d → f3 j i = 0) → f3 = progB d (j + 1) := by
      intro f3 h1 h2 h3
      funext t' i
      unfold progB
      by_cases ht : t' = j
      · subst ht
        by_cases hi : i < d
        · rw [h2 i hi, ite_eq_left ⟨Nat.lt_succ_self _, hi⟩]
        · rw [h3 i hi, ite_eq_right (fun h => hi h.2)]
      · rw [h1 t' ht]
        unfold progB
        by_cases h : t' < j ∧ i < d
        · rw [ite_eq_left h, ite_eq_left ⟨Nat.lt_succ_of_lt h.1, h.2⟩]
        · rw [ite_eq_right h, ite_eq_right (fun h' => h ⟨Nat.lt_of_le_of_ne (Nat.le_of_lt_succ h'.1) ht, h'.2⟩)]
    have hf2out : ∀ i, ¬ i < d → f2 j i = 0 := by
      intro i hi
      rw [hf2nI i (fun h => hi ((hmemI i).mp h).1), hf1no i]
      intro h
      exact hi (h.2 ▸ herow _)
    have hf2done : ∀ i, i < d → ¬ (Start L R j ∧ i = ro) → f2 j i = d := by
      intro i hi ho
      by_cases h : inn ∧ i = ri
      · have : i ∉ I := fun hm => ((hmemI i).mp hm).2.1 h
        rw [hf2nI i this]; exact hf1in i h.1 h.2
      · exact hf2I i ((hmemI i).mpr ⟨hi, h, ho⟩)
    by_cases hout : Start L R j
    · have hro : f2 j ro = 0 := by
        have : ro ∉ I := fun hm => ((hmemI ro).mp hm).2.2 ⟨hout, rfl⟩
        rw [hf2nI ro this]
        exact hf1no ro (fun h => hne h.1 hout h.2)
      have hroom : (older d L R j).length + 1 ≤ 2 := by omega
      have hmore : ecol d L j + 1 < d → (older d L R j).length + 1 < 2 := by
        intro h
        have h1 : j % (2 * L - 1) = 0 := by
          by_cases h1 : j % (2 * L - 1) = 0
          · exact h1
          · unfold ecol at h; rw [ite_eq_right h1] at h; omega
        rw [hempty hout h1]; exact Nat.lt_succ_self _
      obtain ⟨D, _, _, hmem, h⟩ := saveRow (d := d) (L := L) (K := 2) (t := j)
        (A := fun x => x.layer = j) hA hC1n (Nat.lt_succ_of_le hC1l) ro (ecol d L j) 1 f2
        (herow j) (by rw [hro]; exact Nat.zero_le _) (hecol j)
        (hprev _ (fun t' ht k => hf2l t' (by omega) k)) hroom hmore
        (fun p hp hm _ => older_mat hp hm)
      rw [hro, Nat.sub_zero] at h
      refine ⟨D, setRow f2 j ro d, fun p hp => ?_, ?_, by rwa [ite_eq_left hout]⟩
      · rw [hmem]
        cases hnext p hp with
        | inl h => exact .inl h
        | inr h =>
          right
          rw [h.2, mem_segPages]
          exact ⟨rfl, rfl, Nat.le_refl _, Nat.lt_succ_self _⟩
      · refine hfull _ (fun t' ht k => by rw [setRow_layer ht]; exact hf2l t' ht k)
          (fun i hi => ?_) (fun i hi => ?_)
        · by_cases h : i = ro
          · rw [h, setRow_same]
          · rw [setRow_row h]; exact hf2done i hi (fun h' => h h'.2)
        · have : i ≠ ro := fun h => hi (h ▸ herow j)
          rw [setRow_row this]; exact hf2out i hi
    · refine ⟨older d L R j, f2, fun p hp => ?_, ?_, ?_⟩
      · cases hnext p hp with
        | inl h => exact h
        | inr h => exact absurd h.1 hout
      · exact hfull _ hf2l (fun i hi => hf2done i hi (fun h => hout h.1)) hf2out
      · rw [ite_eq_right hout]; exact Run.refl _
  obtain ⟨D, f3, hsub, hf3, part3⟩ := part3
  subst hf3
  have part4 := Run.evict (d := d) (L := L) (K := 2) (A := fun x => x.layer = j)
    (f := progB d (j + 1)) (cacheB_nodup d L R (j + 1)) hsub
  have htotal := part1.trans (part2.trans (part3.trans part4 rfl) rfl) rfl
  refine ⟨_, ?_, htotal⟩
  -- counting rows
  have hlen : I.length + (if inn then 1 else 0) + (if Start L R j then 1 else 0) = d := by
    let J := (if inn then [ri] else []) ++ (if Start L R j then [ro] else [])
    have hJ : J.Nodup := by
      simp only [J]
      by_cases h1 : inn
      · by_cases h2 : Start L R j
        · rw [ite_eq_left h1, ite_eq_left h2]
          refine List.nodup_cons.mpr ⟨fun h => hne h1 h2 (List.mem_singleton.mp h).symm, ?_⟩
          exact List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩
        · rw [ite_eq_left h1, ite_eq_right h2]
          exact List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩
      · by_cases h2 : Start L R j
        · rw [ite_eq_right h1, ite_eq_left h2]
          exact List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩
        · rw [ite_eq_right h1, ite_eq_right h2]; exact List.Pairwise.nil
    have hJm : ∀ i, i ∈ J ↔ (inn ∧ i = ri) ∨ (Start L R j ∧ i = ro) := by
      intro i
      simp only [J, List.mem_append]
      refine or_congr ?_ ?_
      · by_cases h : inn
        · rw [ite_eq_left h, List.mem_singleton]; exact ⟨fun e => ⟨h, e⟩, And.right⟩
        · rw [ite_eq_right h]
          exact ⟨fun e => absurd e List.not_mem_nil, fun e => absurd e.1 h⟩
      · by_cases h : Start L R j
        · rw [ite_eq_left h, List.mem_singleton]; exact ⟨fun e => ⟨h, e⟩, And.right⟩
        · rw [ite_eq_right h]
          exact ⟨fun e => absurd e List.not_mem_nil, fun e => absurd e.1 h⟩
    have hp : (I ++ J).Perm (List.range d) := by
      refine perm_of_nodup_mem_iff (nodup_append' hInd hJ (fun x hx hx' => ?_)) (nodup_range' d)
        (fun i => ?_)
      · have h := (hmemI x).mp hx
        cases (hJm x).mp hx' with
        | inl e => exact h.2.1 e
        | inr e => exact h.2.2 e
      · rw [List.mem_append, List.mem_range, hmemI, hJm]
        constructor
        · rintro (h | h | h)
          · exact h.1
          · rw [h.2]; exact herow _
          · rw [h.2]; exact herow _
        · intro h
          by_cases h1 : inn ∧ i = ri
          · exact .inr (.inl h1)
          · by_cases h2 : Start L R j ∧ i = ro
            · exact .inr (.inr h2)
            · exact .inl ⟨h, h1, h2⟩
    have := hp.length_eq
    rw [List.length_append, List.length_range] at this
    have hJl : J.length = (if inn then 1 else 0) + (if Start L R j then 1 else 0) := by
      simp only [J, List.length_append]
      congr 1
      · by_cases h : inn
        · rw [ite_eq_left h, ite_eq_left h]; rfl
        · rw [ite_eq_right h, ite_eq_right h]; rfl
      · by_cases h : Start L R j
        · rw [ite_eq_left h, ite_eq_left h]; rfl
        · rw [ite_eq_right h, ite_eq_right h]; rfl
    omega
  show (if inn then d - 1 else 0) + (I.length * d + ((if Start L R j then d else 0) + 0)) +
    (if inn then 1 else 0) = d * d
  have hsq : d * d = (I.length + (if inn then 1 else 0) + (if Start L R j then 1 else 0)) * d := by
    rw [hlen]
  rw [hsq, Nat.add_mul, Nat.add_mul]
  generalize I.length * d = m
  by_cases h1 : inn <;> by_cases h2 : Start L R j <;>
    simp only [h1, h2, ite_true, ite_false, Nat.one_mul, Nat.zero_mul] <;> omega

end W1.Fusion
