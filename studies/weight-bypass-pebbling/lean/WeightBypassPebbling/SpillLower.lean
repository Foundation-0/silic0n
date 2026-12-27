/-
Lower bounds on spill and reload pairs as a function of the number of weight loads.
`min (writes ms) (reads ms)` is the certified number of spill pairs of a schedule.
-/
import WeightBypassPebbling.SpillLowerAux3

namespace W1.Spill

open Lower

/-! ### The run word -/

theorem Lower.mem_foldl_runStep {x : Nat} (w acc : List Nat) (h : x ∈ w.foldl runStep acc) :
    x ∈ acc ∨ x ∈ w := by
  induction w generalizing acc with
  | nil => exact .inl h
  | cons a w ih =>
    rcases ih (runStep acc a) h with h | h
    · unfold runStep at h
      split at h
      · exact .inl h
      · rcases List.mem_append.mp h with h | h
        · exact .inl h
        · rw [List.mem_singleton.mp h]; exact .inr List.mem_cons_self
    · exact .inr (List.mem_cons_of_mem _ h)

/-- The run histogram over the `L` letters accounts for every run. -/
theorem runHist_sum {L : Nat} {ms : List SMove} (hL : 1 ≤ L) :
    sumTo L (runHist L ms) = (runs (compWord L ms)).length := by
  refine sum_count L _ (fun x hx => ?_)
  rcases mem_foldl_runStep _ _ hx with hx | hx
  · exact absurd hx List.not_mem_nil
  · unfold compWord at hx
    obtain ⟨m, _, e⟩ := List.mem_filterMap.mp hx
    cases m <;> cases e
    exact Nat.mod_lt _ hL

/-- Every run of weight letters needs its own weight load. -/
theorem runs_le_loads {P : SParams} {ms : List SMove} (h : Schedule P ms) :
    (runs (compWord P.L ms)).length ≤ loads ms := by
  have hr := run_of_schedule h
  have key : ∀ i, (pre P.L ms i).length +
      (match (st P ms i).wt with
        | none => 0
        | some w => if (pre P.L ms i).getLast? = some w then 0 else 1)
      ≤ (ms.take i).countP SMove.isLoad := by
    intro i
    induction i with
    | zero => exact Nat.le_refl 0
    | succ i ih =>
      cases hm : ms[i]? with
      | none =>
        have e : pre P.L ms (i + 1) = pre P.L ms i := by
          unfold pre
          rw [List.take_add_one, hm, Option.toList_none, List.append_nil]
        rw [e, st_succ_none P hm, List.take_add_one, hm, Option.toList_none, List.append_nil]
        exact ih
      | some m =>
        have he := hr.en i m hm
        have hc : (ms.take (i + 1)).countP SMove.isLoad
            = (ms.take i).countP SMove.isLoad + (if m.isLoad then 1 else 0) := by
          rw [List.take_add_one, hm, List.countP_append]
          simp only [Option.toList_some, List.countP_cons, List.countP_nil, Nat.zero_add]
        rw [hc, st_succ P hm, pre_succ P.L hm]
        cases m
        case load j =>
          simp only [SMem.apply, stepMove, SMove.isLoad, ite_true]
          by_cases h1 : (pre P.L ms i).getLast? = some j <;>
            simp only [h1, ite_true, ite_false] <;> omega
        case comp s t =>
          have hw : (st P ms i).wt = some (t % P.L) := he.2.2.2
          simp only [SMem.apply, stepMove, SMove.isLoad, Bool.false_eq_true, ite_false,
            Nat.add_zero, hw, runStep_getLast, ite_true]
          rw [hw] at ih
          unfold runStep
          split
          case isTrue h1 => simp only [h1, ite_true] at ih; omega
          case isFalse h1 =>
            simp only [h1, ite_false] at ih
            rw [List.length_append, List.length_singleton]; exact ih
        all_goals
          simp only [SMem.apply, stepMove, SMove.isLoad, Bool.false_eq_true, ite_false,
            Nat.add_zero]
          exact ih
  have := key ms.length
  rw [pre_full, List.take_length] at this
  unfold loads
  omega

/-! ### Variation of a sequence -/

/-- Along a path, the adjacent minima miss at least the largest entry. -/
theorem path_variation (q : Nat → Nat) {L m : Nat} (hm : m < L) (hmax : ∀ i, i < L → q i ≤ q m) :
    sumTo (L - 1) (fun i => min (q i) (q (i + 1))) + q m ≤ sumTo L q := by
  have _ := hmax
  obtain ⟨k, hk⟩ : ∃ k, L = m + 1 + k := ⟨L - m - 1, by omega⟩
  subst hk
  have e : m + 1 + k - 1 = m + k := by omega
  rw [e, sumTo_split m k, sumTo_split (m + 1) k]
  have h1 : sumTo m (fun i => min (q i) (q (i + 1))) ≤ sumTo m q :=
    sumTo_le (fun i _ => Nat.min_le_left _ _)
  have h2 : sumTo k (fun i => min (q (m + i)) (q (m + i + 1))) ≤ sumTo k (fun i => q (m + 1 + i)) :=
    sumTo_le (fun i _ => by
      have : m + i + 1 = m + 1 + i := by omega
      rw [this]; exact Nat.min_le_right _ _)
  have h3 : sumTo (m + 1) q = sumTo m q + q m := rfl
  omega

/-- Around a cycle, the adjacent minima never exceed the total. -/
theorem cycle_variation (q : Nat → Nat) {L : Nat} (hL : 1 ≤ L) :
    sumTo (L - 1) (fun i => min (q i) (q (i + 1))) + min (q (L - 1)) (q 0) ≤ sumTo L q := by
  obtain ⟨m, hm, hmax⟩ := exists_argmax q L hL
  have h1 := path_variation q hm hmax
  have h2 : min (q (L - 1)) (q 0) ≤ q m :=
    Nat.le_trans (Nat.min_le_right _ _) (hmax 0 (by omega))
  omega

/-- For a non-constant sequence the cyclic inequality is strict. -/
theorem cycle_variation_strict (q : Nat → Nat) {L : Nat} (hL : 1 ≤ L)
    (hne : ∃ i, i < L ∧ ∃ j, j < L ∧ q i ≠ q j) :
    sumTo (L - 1) (fun i => min (q i) (q (i + 1))) + min (q (L - 1)) (q 0) + 1 ≤ sumTo L q := by
  obtain ⟨i0, hi0, j0, hj0, hij⟩ := hne
  obtain ⟨m, hm, hmax⟩ := exists_argmax q L hL
  have h1 := path_variation q hm hmax
  have h0 := hmax 0 (by omega)
  have hlast := hmax (L - 1) (by omega)
  have hr : min (q (L - 1)) (q 0) ≤ q 0 := Nat.min_le_right _ _
  have hl : min (q (L - 1)) (q 0) ≤ q (L - 1) := Nat.min_le_left _ _
  by_cases hlt : min (q (L - 1)) (q 0) < q m
  · omega
  have e0 : q 0 = q m := by omega
  have eL : q (L - 1) = q m := by omega
  have desc : ∀ j, q j < q m → ∃ i, i < j ∧ q (i + 1) < q i := by
    intro j
    induction j with
    | zero => intro h; omega
    | succ j ih =>
      intro h
      by_cases hc : q j < q m
      · obtain ⟨i, hi, h'⟩ := ih hc
        exact ⟨i, Nat.lt_succ_of_lt hi, h'⟩
      · exact ⟨j, Nat.lt_succ_self j, by omega⟩
  have hj : ∃ j, j < L ∧ q j < q m := by
    have a := hmax i0 hi0
    have b := hmax j0 hj0
    by_cases hc : q i0 < q m
    · exact ⟨i0, hi0, hc⟩
    · exact ⟨j0, hj0, by omega⟩
  obtain ⟨j, hjL, hjq⟩ := hj
  obtain ⟨i, hi, hd⟩ := desc j hjq
  have strict : ∀ n, i < n →
      sumTo n (fun i => min (q i) (q (i + 1))) + 1 ≤ sumTo n q := by
    intro n
    induction n with
    | zero => intro h; exact absurd h (Nat.not_lt_zero _)
    | succ n ih =>
      intro h
      simp only [sumTo]
      by_cases hc : i = n
      · subst hc
        have h2 : sumTo i (fun i => min (q i) (q (i + 1))) ≤ sumTo i q :=
          sumTo_le (fun i _ => Nat.min_le_left _ _)
        have h3 : min (q i) (q (i + 1)) ≤ q (i + 1) := Nat.min_le_right _ _
        omega
      · have h2 := ih (by omega)
        have h3 : min (q n) (q (n + 1)) ≤ q n := Nat.min_le_left _ _
        omega
  have h2 := strict (L - 1) (by omega)
  have h3 : sumTo L q = sumTo (L - 1) q + q (L - 1) := by
    have e : L = (L - 1) + 1 := by omega
    have : sumTo ((L - 1) + 1) q = sumTo (L - 1) q + q (L - 1) := rfl
    rwa [← e] at this
  omega

/-! ### Loads -/

/-- Each step of the chain needs a fresh run, so there are at least `T` weight loads. -/
theorem loads_ge {P : SParams} {ms : List SMove} (hL : 2 ≤ P.L) (hS : 1 ≤ P.S)
    (h : Schedule P ms) : P.T ≤ loads ms := by
  have hr := run_of_schedule h
  have h1 := runs_le_loads h
  by_cases hT : P.T = 0
  · omega
  have h2 := rho_trace hr (s := 0) hS 0 (P.T - 1) (by omega) hL
  rw [Nat.zero_add] at h2
  have h3 := (rho_spec P.L (gev_spec hr (s := 0) (t := P.T - 1) hS (by omega))).2
  omega

/-! ### Broken gaps cost DRAM traffic -/

def Lower.readArg : SMove → Option Act
  | .reload x => some x
  | .reloadSlc x => some x
  | _ => none

def Lower.writeArg : SMove → Option Act
  | .spill x => some x
  | .spillSlc x => some x
  | _ => none

theorem Lower.length_readArg (ms : List SMove) : (ms.filterMap readArg).length = reads ms := by
  unfold reads
  induction ms with
  | nil => rfl
  | cons m ms ih =>
    cases m <;> simp only [List.filterMap_cons, List.countP_cons, readArg, SMove.isRead,
      List.length_cons, Bool.false_eq_true, ite_false, ite_true, Nat.add_zero, ih]

theorem Lower.length_writeArg (ms : List SMove) : (ms.filterMap writeArg).length = writes ms := by
  unfold writes
  induction ms with
  | nil => rfl
  | cons m ms ih =>
    cases m <;> simp only [List.filterMap_cons, List.countP_cons, writeArg, SMove.isWrite,
      List.length_cons, Bool.false_eq_true, ite_false, ite_true, Nat.add_zero, ih]

theorem Lower.broken_le {P : SParams} {ms : List SMove} (h : Run P ms) :
    (gaps P.S P.T).countP (broken P ms) ≤ min (writes ms) (reads ms) := by
  have hn : (((gaps P.S P.T).filter (broken P ms)).map fun a => (a.1, a.2 + 1)).Nodup := by
    refine nodup_map' ((nodup_gaps _ _).filter _) (fun x _ y _ e => ?_)
    exact Prod.ext (Prod.mk.inj e).1 (Nat.succ.inj (Prod.mk.inj e).2)
  have key : ∀ x, x ∈ (((gaps P.S P.T).filter (broken P ms)).map fun a => (a.1, a.2 + 1)) →
      x ∈ ms.filterMap writeArg ∧ x ∈ ms.filterMap readArg := by
    intro x hx
    obtain ⟨a, ha, e⟩ := List.mem_map.mp hx
    subst e
    obtain ⟨r, _, hr⟩ := List.any_eq_true.mp (List.mem_filter.mp ha).2
    have hr' := (Bool.and_eq_true_iff.mp hr).2
    have hrd : ∃ m : SMove, ms[r]? = some m ∧
        (m = .reload (a.1, a.2 + 1) ∨ m = .reloadSlc (a.1, a.2 + 1)) := by
      rcases Bool.or_eq_true_iff.mp hr' with e | e
      · exact ⟨_, of_decide_eq_true e, .inl rfl⟩
      · exact ⟨_, of_decide_eq_true e, .inr rfl⟩
    obtain ⟨m, hm, hmk⟩ := hrd
    have hen := h.en r m hm
    have hd : (a.1, a.2 + 1) ∈ (st P ms r).dram := by
      rcases hmk with e | e <;> subst e <;> exact hen
    obtain ⟨j, hj⟩ := spilled h _ _ hd
    refine ⟨?_, List.mem_filterMap.mpr ⟨m, List.mem_of_getElem? hm, ?_⟩⟩
    · rcases hj with hj | hj
      · exact List.mem_filterMap.mpr ⟨_, List.mem_of_getElem? hj, rfl⟩
      · exact List.mem_filterMap.mpr ⟨_, List.mem_of_getElem? hj, rfl⟩
    · rcases hmk with e | e <;> subst e <;> rfl
  have h1 := length_le_of_nodup_subset hn (fun x hx => (key x hx).1)
  have h2 := length_le_of_nodup_subset hn (fun x hx => (key x hx).2)
  rw [List.length_map, ← List.countP_eq_length_filter, length_writeArg] at h1
  rw [List.length_map, ← List.countP_eq_length_filter, length_readArg] at h2
  omega

/-! ### Retained gaps by type -/

theorem Lower.mem_hist {W : List Nat} {i e : Nat} (h : W[e]? = some i) : 1 ≤ W.count i := by
  rw [← countP_range_getElem]
  exact List.countP_pos_iff.mpr ⟨e, List.mem_range.mpr (List.getElem?_eq_some_iff.mp h).1,
    by rw [h]; exact obeq_self _⟩

theorem Lower.of_hist {W : List Nat} {i : Nat} (h : 1 ≤ W.count i) : ∃ e : Nat, W[e]? = some i := by
  rw [← countP_range_getElem] at h
  obtain ⟨e, _, he⟩ := List.countP_pos_iff.mp h
  cases hw : W[e]? with
  | none => rw [hw] at he; exact Bool.noConfusion he
  | some v =>
    rw [hw] at he
    exact ⟨e, hw.trans (congrArg some ((nbeq_iff _ _).mp he))⟩

section
variable {P : SParams} {ms : List SMove} (h : Run P ms) (hL : 2 ≤ P.L)
include h hL

theorem Lower.hist_pos (hR : 1 ≤ P.R) (hS : 1 ≤ P.S) {i : Nat} (hi : i < P.L) :
    1 ≤ runHist P.L ms i := by
  have _ := hL
  have hiT : i < P.T := Nat.lt_of_lt_of_le hi (Nat.le_mul_of_pos_right _ hR)
  have h1 := (rho_spec P.L (gev_spec h (s := 0) (t := i) hS hiT)).1
  rw [Nat.mod_eq_of_lt hi] at h1
  exact mem_hist h1

/-- Retained gaps of the type `i → i + 1`. -/
theorem Lower.type_le {i : Nat} (hi : i < P.L - 1) :
    (gaps P.S P.T).countP (fun a => !broken P ms a && (a.2 % P.L == i))
      ≤ P.N * min (runHist P.L ms i) (runHist P.L ms (i + 1)) := by
  rw [List.countP_eq_length_filter]
  have hl := (nodup_gaps P.S P.T).filter (fun a => !broken P ms a && (a.2 % P.L == i))
  have hv : ∀ a, a ∈ (gaps P.S P.T).filter (fun a => !broken P ms a && (a.2 % P.L == i)) →
      (Valid P a ∧ broken P ms a = false) ∧ a.2 % P.L = i := by
    intro a ha
    have h1 := List.mem_filter.mp ha
    have h2 := Bool.and_eq_true_iff.mp h1.2
    exact ⟨⟨mem_gaps.mp h1.1, (Bool.not_eq_true' _).mp h2.1⟩, (nbeq_iff _ _).mp h2.2⟩
  have c1 := by_prod h _ hl (fun a ha => (hv a ha).1) hL
    (fun e => (runs (compWord P.L ms))[e]? == some i) (fun a ha => by
      have hav := (hv a ha).1.1
      have := (rho_spec P.L (gev_spec h hav.1 (Nat.lt_of_succ_lt hav.2))).1
      rw [this, (hv a ha).2]; exact obeq_self _)
  have c2 := by_cons h _ hl (fun a ha => (hv a ha).1) hL
    (fun e => (runs (compWord P.L ms))[e]? == some (i + 1)) (fun a ha => by
      have hav := (hv a ha).1.1
      have := (rho_spec P.L (gev_spec h hav.1 hav.2)).1
      have e : (a.2 + 1) % P.L = i + 1 := by
        rw [← Nat.mod_add_mod, (hv a ha).2, Nat.mod_eq_of_lt (by omega)]
      rw [this, e]; exact obeq_self _)
  rw [countP_range_getElem] at c1 c2
  unfold runHist
  rw [← Nat.mul_min_mul_left]
  exact Nat.le_min.mpr ⟨c1, c2⟩

/-- Retained gaps of the wrap type `L - 1 → 0` lose one run at the boundary. -/
theorem Lower.wrap_le (hR : 1 ≤ P.R) (hS : 1 ≤ P.S) :
    (gaps P.S P.T).countP (fun a => !broken P ms a && (a.2 % P.L == P.L - 1)) + P.N
      ≤ P.N * min (runHist P.L ms (P.L - 1)) (runHist P.L ms 0) := by
  rw [List.countP_eq_length_filter]
  have hl := (nodup_gaps P.S P.T).filter (fun a => !broken P ms a && (a.2 % P.L == P.L - 1))
  have hv : ∀ a, a ∈ (gaps P.S P.T).filter (fun a => !broken P ms a && (a.2 % P.L == P.L - 1)) →
      (Valid P a ∧ broken P ms a = false) ∧ a.2 % P.L = P.L - 1 := by
    intro a ha
    have h1 := List.mem_filter.mp ha
    have h2 := Bool.and_eq_true_iff.mp h1.2
    exact ⟨⟨mem_gaps.mp h1.1, (Bool.not_eq_true' _).mp h2.1⟩, (nbeq_iff _ _).mp h2.2⟩
  have hsucc : ∀ t, t % P.L = P.L - 1 → (t + 1) % P.L = 0 := by
    intro t ht
    rw [← Nat.mod_add_mod, ht]
    have : P.L - 1 + 1 = P.L := by omega
    rw [this, Nat.mod_self]
  -- the first run of letter 0
  have h0 : ∃ e : Nat, (runs (compWord P.L ms))[e]? = some 0 := by
    have := hist_pos h hL hR hS (i := 0) (by omega)
    exact of_hist this
  obtain ⟨n0, hn0⟩ := h0
  obtain ⟨e0, he0, _, hfirst⟩ :=
    exists_least (p := fun e => (runs (compWord P.L ms))[e]? = some 0) hn0
  -- the last run of letter L - 1
  have h1 : ∃ e : Nat, e < (runs (compWord P.L ms)).length ∧
      ((runs (compWord P.L ms))[e]? == some (P.L - 1)) = true := by
    have := hist_pos h hL hR hS (i := P.L - 1) (by omega)
    obtain ⟨e, he⟩ := of_hist this
    exact ⟨e, (List.getElem?_eq_some_iff.mp he).1, by rw [he]; exact obeq_self _⟩
  obtain ⟨e1, he1, hp1, hlast⟩ := exists_greatest _ _ h1
  clear h1
  have he0len : e0 < (runs (compWord P.L ms)).length := (List.getElem?_eq_some_iff.mp he0).1
  have c1 := by_prod h _ hl (fun a ha => (hv a ha).1) hL
    (fun e => ((runs (compWord P.L ms))[e]? == some (P.L - 1)) && !(e == e1)) (fun a ha => by
      have hav := (hv a ha).1.1
      have hs := (rho_spec P.L (gev_spec h hav.1 (Nat.lt_of_succ_lt hav.2))).1
      rw [hs, (hv a ha).2]
      -- the trace goes on to the last step, in a later run of the same letter
      have hT : (P.T - 1) % P.L = P.L - 1 := by
        have e : P.T - 1 = P.L * (P.R - 1) + (P.L - 1) := by
          have : P.L * (P.R - 1) + P.L = P.L * P.R := by
            rw [← Nat.mul_succ]; congr 1; omega
          unfold SParams.T; omega
        rw [e, Nat.mul_add_mod, Nat.mod_eq_of_lt (by omega)]
      have hlt : a.2 + 1 < P.T - 1 := by
        refine Nat.lt_of_le_of_ne (by have := hav.2; omega) (fun e => ?_)
        have := hsucc _ (hv a ha).2
        rw [e, hT] at this; omega
      have htr := rho_trace h hav.1 a.2 (P.T - 1 - a.2) (by have := hav.2; omega) hL
      have e : a.2 + (P.T - 1 - a.2) = P.T - 1 := by omega
      rw [e] at htr
      have hz := rho_spec P.L (gev_spec h hav.1 (t := P.T - 1) (by omega))
      have hle := hlast _ hz.2 (by rw [hz.1, hT]; exact obeq_self _)
      have hne : (rho P.L ms (gev P ms a.1 a.2) == e1) = false :=
        (nbeq_false _ _).mpr (by omega)
      rw [hne]; simp only [obeq_self, Bool.not_false, Bool.and_self])
  have c2 := by_cons h _ hl (fun a ha => (hv a ha).1) hL
    (fun e => ((runs (compWord P.L ms))[e]? == some 0) && !(e == e0)) (fun a ha => by
      have hav := (hv a ha).1.1
      have hs := (rho_spec P.L (gev_spec h hav.1 hav.2)).1
      rw [hs, hsucc _ (hv a ha).2]
      -- the trace started at step 0, in an earlier run of the same letter
      have htr := rho_trace h hav.1 0 (a.2 + 1) (by have := hav.2; omega) hL
      rw [Nat.zero_add] at htr
      have hz := (rho_spec P.L (gev_spec h hav.1 (t := 0) (by have := hav.2; omega))).1
      rw [Nat.zero_mod] at hz
      have hle : e0 ≤ rho P.L ms (gev P ms a.1 0) :=
        Nat.le_of_not_lt (fun hc => hfirst _ hc hz)
      have hne : (rho P.L ms (gev P ms a.1 (a.2 + 1)) == e0) = false :=
        (nbeq_false _ _).mpr (by omega)
      rw [hne]; simp only [obeq_self, Bool.not_false, Bool.and_self])
  have r1 := countP_remove (fun e => (runs (compWord P.L ms))[e]? == some (P.L - 1)) he1 hp1
  have r2 := countP_remove (fun e => (runs (compWord P.L ms))[e]? == some 0) he0len
    (by rw [he0]; exact obeq_self _)
  rw [countP_range_getElem] at r1 r2
  unfold runHist
  rw [← r1, ← r2, Nat.add_min_add_right, Nat.mul_add, Nat.mul_one, ← Nat.mul_min_mul_left]
  exact Nat.add_le_add_right (Nat.le_min.mpr ⟨c1, c2⟩) _

/-- All retained gaps, against the cyclic variation of the run histogram. -/
theorem Lower.total_le (hR : 1 ≤ P.R) (hS : 1 ≤ P.S) :
    (gaps P.S P.T).countP (fun a => !broken P ms a) + P.N ≤
      P.N * (sumTo (P.L - 1) (fun i => min (runHist P.L ms i) (runHist P.L ms (i + 1)))
        + min (runHist P.L ms (P.L - 1)) (runHist P.L ms 0)) := by
  have hw := wrap_le h hL hR hS
  have e : P.L = (P.L - 1) + 1 := by omega
  have hsum : (gaps P.S P.T).countP (fun a => !broken P ms a)
      ≤ sumTo P.L (fun i => (gaps P.S P.T).countP
        (fun a => !broken P ms a && (a.2 % P.L == i))) := by
    rw [List.countP_eq_length_filter]
    refine length_le_sum_fiber _ (fun a => a.2 % P.L) _ _
      (fun a _ => Nat.mod_lt _ (by omega)) (fun i _ => ?_)
    rw [List.countP_filter]
    exact Nat.le_of_eq (List.countP_congr (fun a _ => by rw [Bool.and_comm]))
  have hsplit : sumTo P.L (fun i => (gaps P.S P.T).countP
        (fun a => !broken P ms a && (a.2 % P.L == i)))
      = sumTo (P.L - 1) (fun i => (gaps P.S P.T).countP
          (fun a => !broken P ms a && (a.2 % P.L == i)))
        + (gaps P.S P.T).countP (fun a => !broken P ms a && (a.2 % P.L == P.L - 1)) := by
    conv => lhs; arg 1; rw [e]
    rfl
  have hle : sumTo (P.L - 1) (fun i => (gaps P.S P.T).countP
        (fun a => !broken P ms a && (a.2 % P.L == i)))
      ≤ P.N * sumTo (P.L - 1) (fun i => min (runHist P.L ms i) (runHist P.L ms (i + 1))) := by
    rw [← sumTo_mul]
    exact sumTo_le (fun i hi => type_le h hL hi)
  rw [Nat.mul_add]
  omega

/-- Retained gaps inside one pass of the weights miss the largest run count. -/
theorem Lower.nonwrap_le {m : Nat} (hm : m < P.L)
    (hmax : ∀ i, i < P.L → runHist P.L ms i ≤ runHist P.L ms m) :
    (gaps P.S P.T).countP (fun a => !(a.2 % P.L == P.L - 1) && !broken P ms a)
      + P.N * runHist P.L ms m ≤ P.N * (runs (compWord P.L ms)).length := by
  have hsum : (gaps P.S P.T).countP (fun a => !(a.2 % P.L == P.L - 1) && !broken P ms a)
      ≤ sumTo (P.L - 1) (fun i => (gaps P.S P.T).countP
        (fun a => !broken P ms a && (a.2 % P.L == i))) := by
    rw [List.countP_eq_length_filter]
    refine length_le_sum_fiber _ (fun a => a.2 % P.L) _ _ (fun a ha => ?_) (fun i hi => ?_)
    · have h1 := (Bool.and_eq_true_iff.mp (List.mem_filter.mp ha).2).1
      have h2 : a.2 % P.L ≠ P.L - 1 :=
        (nbeq_false _ _).mp ((Bool.not_eq_true' _).mp h1)
      have h3 : a.2 % P.L < P.L := Nat.mod_lt _ (by omega)
      omega
    · rw [List.countP_filter]
      refine List.countP_mono_left (fun a _ ha => ?_)
      have h1 := Bool.and_eq_true_iff.mp ha
      have h2 := Bool.and_eq_true_iff.mp h1.2
      exact Bool.and_eq_true_iff.mpr ⟨h2.2, h1.1⟩
  have hle : sumTo (P.L - 1) (fun i => (gaps P.S P.T).countP
        (fun a => !broken P ms a && (a.2 % P.L == i)))
      ≤ P.N * sumTo (P.L - 1) (fun i => min (runHist P.L ms i) (runHist P.L ms (i + 1))) := by
    rw [← sumTo_mul]
    exact sumTo_le (fun i hi => type_le h hL hi)
  have hv := path_variation (runHist P.L ms) hm hmax
  rw [runHist_sum (by omega : 1 ≤ P.L)] at hv
  have := Nat.mul_le_mul_left P.N hv
  rw [Nat.mul_add] at this
  omega

end

/-! ### The divisible-case bound -/

theorem Lower.sum_nonwrap (L R : Nat) (hL : 1 ≤ L) :
    sumTo (L * R - 1) (fun t => ind (!(t % L == L - 1))) = R * (L - 1) := by
  have block : sumTo L (fun t => ind (!(t % L == L - 1))) = L - 1 := by
    have e : L = (L - 1) + 1 := by omega
    have h1 : sumTo (L - 1) (fun t => ind (!(t % L == L - 1))) = L - 1 := by
      have : sumTo (L - 1) (fun t => ind (!(t % L == L - 1))) = sumTo (L - 1) (fun _ => 1) := by
        refine sumTo_congr (fun t ht => ?_)
        have : (t % L == L - 1) = false := by
          rw [Nat.mod_eq_of_lt (by omega)]; exact (nbeq_false _ _).mpr (by omega)
        rw [this]; rfl
      rw [this, sumTo_const, Nat.mul_one]
    have h2 : ind (!((L - 1) % L == L - 1)) = 0 := by
      rw [Nat.mod_eq_of_lt (by omega), nbeq_self]; rfl
    have h3 : sumTo ((L - 1) + 1) (fun t => ind (!(t % L == L - 1)))
        = sumTo (L - 1) (fun t => ind (!(t % L == L - 1))) + ind (!((L - 1) % L == L - 1)) := rfl
    rw [← e] at h3
    omega
  have full : ∀ R, sumTo (L * R) (fun t => ind (!(t % L == L - 1))) = R * (L - 1) := by
    intro R
    induction R with
    | zero => simp only [Nat.mul_zero, Nat.zero_mul, sumTo]
    | succ R ih =>
      rw [Nat.mul_succ, sumTo_split, ih, Nat.succ_mul]
      congr 1
      refine Eq.trans (sumTo_congr (fun t _ => ?_)) block
      rw [Nat.mul_add_mod]
  cases R with
  | zero => simp only [Nat.mul_zero, Nat.zero_sub, Nat.zero_mul, sumTo]
  | succ R =>
    have hpos : 1 ≤ L * (R + 1) := Nat.mul_pos hL (Nat.succ_pos _)
    have e : L * (R + 1) = (L * (R + 1) - 1) + 1 := by omega
    have hlast : (L * (R + 1) - 1) % L = L - 1 := by
      have : L * (R + 1) - 1 = L * R + (L - 1) := by rw [Nat.mul_succ]; omega
      rw [this, Nat.mul_add_mod, Nat.mod_eq_of_lt (by omega)]
    have h3 : sumTo ((L * (R + 1) - 1) + 1) (fun t => ind (!(t % L == L - 1)))
        = sumTo (L * (R + 1) - 1) (fun t => ind (!(t % L == L - 1)))
          + ind (!((L * (R + 1) - 1) % L == L - 1)) := rfl
    rw [← e, full, hlast, nbeq_self] at h3
    exact h3.symm

/-- If the maximum `m` is at least the average, the rest fits in `L - 1` passes plus `t - 1`. -/
theorem Lower.rest_le {L h m r t : Nat} (hL : 2 ≤ L) (hh : h ≤ L * r + t)
    (hm : h ≤ L * m) : h - m ≤ (L - 1) * r + (t - 1) := by
  have e : ∀ x, (L - 1) * x + x = L * x := by
    intro x
    rw [← Nat.succ_mul]; congr 1; omega
  have er := e r
  have em := e m
  rcases Nat.lt_or_ge r m with hrm | hrm
  · omega
  · have := Nat.mul_le_mul_left (L - 1) hrm
    omega

theorem Lower.le_mul_argmax {L : Nat} {q : Nat → Nat} {m : Nat}
    (hmax : ∀ i, i < L → q i ≤ q m) : sumTo L q ≤ L * q m := by
  rw [← sumTo_const]
  exact sumTo_le hmax

/-- Divisible-case lower bound: with at most `L * r + t` weight loads, spill pairs cover all
gaps (first line) and all gaps inside a weight pass (second line) that the chip cannot hold. -/
theorem spill_lower {P : SParams} (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S) {ms : List SMove}
    (h : Schedule P ms) {r t : Nat} (ht : t < P.L) (hH : loads ms ≤ P.L * r + t) :
    P.S * (P.T - 1) ≤ min (writes ms) (reads ms) + P.N * (P.L * r - 1) + P.N * (t - 1) ∧
    (P.L - 1) * (P.S * P.R)
      ≤ min (writes ms) (reads ms) + (P.L - 1) * (P.N * r) + P.N * (t - 1) := by
  have hr := run_of_schedule h
  have hb := broken_le hr
  have hW : (runs (compWord P.L ms)).length ≤ P.L * r + t := Nat.le_trans (runs_le_loads h) hH
  have hsum := runHist_sum (ms := ms) (by omega : 1 ≤ P.L)
  constructor
  · have htot := total_le hr hL hR hS
    have hsplit : P.S * (P.T - 1) = (gaps P.S P.T).countP (broken P ms)
        + (gaps P.S P.T).countP (fun a => !broken P ms a) := by
      have := countP_split (gaps P.S P.T) (fun _ => true) (broken P ms)
      simp only [Bool.true_and, List.countP_true, length_gaps] at this
      exact this
    have hcv := cycle_variation (runHist P.L ms) (by omega : 1 ≤ P.L)
    rw [hsum] at hcv
    have hC : sumTo (P.L - 1) (fun i => min (runHist P.L ms i) (runHist P.L ms (i + 1)))
        + min (runHist P.L ms (P.L - 1)) (runHist P.L ms 0) - 1
        ≤ (P.L * r - 1) + (t - 1) := by
      by_cases ht0 : t = 0
      · omega
      rcases Nat.lt_or_ge (runs (compWord P.L ms)).length (P.L * r + t) with hlt | hge
      · omega
      have hne : ∃ i, i < P.L ∧ ∃ j, j < P.L ∧ runHist P.L ms i ≠ runHist P.L ms j := by
        refine Decidable.byContradiction (fun hc => ?_)
        have hall : ∀ i, i < P.L → runHist P.L ms i = runHist P.L ms 0 := fun i hi =>
          Decidable.byContradiction (fun hne => hc ⟨i, hi, 0, by omega, hne⟩)
        rw [sumTo_congr hall, sumTo_const] at hsum
        have h1 : (runs (compWord P.L ms)).length % P.L = 0 := by
          rw [← hsum]; exact Nat.mul_mod_right _ _
        have h2 : (runs (compWord P.L ms)).length = P.L * r + t := by omega
        rw [h2, Nat.mul_add_mod, Nat.mod_eq_of_lt ht] at h1
        exact ht0 h1
      have := cycle_variation_strict (runHist P.L ms) (Nat.le_of_succ_le hL) hne
      rw [hsum] at this
      clear hne
      omega
    generalize sumTo (P.L - 1) (fun i => min (runHist P.L ms i) (runHist P.L ms (i + 1)))
        + min (runHist P.L ms (P.L - 1)) (runHist P.L ms 0) = C at htot hC
    have := Nat.mul_le_mul_left P.N hC
    rw [Nat.mul_sub_one, Nat.mul_add] at this
    omega
  · obtain ⟨m, hm, hmax⟩ := exists_argmax (runHist P.L ms) P.L (by omega)
    have hnw := nonwrap_le hr hL hm hmax
    have hsplit := countP_split (gaps P.S P.T) (fun a => !(a.2 % P.L == P.L - 1)) (broken P ms)
    have hcount : (gaps P.S P.T).countP (fun a => !(a.2 % P.L == P.L - 1))
        = (P.L - 1) * (P.S * P.R) := by
      rw [countP_gaps P.S P.T (fun t => !(t % P.L == P.L - 1))]
      unfold SParams.T
      rw [sum_nonwrap _ _ (by omega), Nat.mul_comm (P.L - 1), Nat.mul_assoc]
    have hle : (gaps P.S P.T).countP (fun a => !(a.2 % P.L == P.L - 1) && broken P ms a)
        ≤ (gaps P.S P.T).countP (broken P ms) :=
      List.countP_mono_left (fun a _ ha => (Bool.and_eq_true_iff.mp ha).2)
    have hmean := le_mul_argmax hmax
    rw [hsum] at hmean
    have hrest := rest_le hL hW hmean
    have := Nat.mul_le_mul_left P.N hrest
    rw [Nat.mul_sub, Nat.mul_add, Nat.mul_left_comm P.N (P.L - 1)] at this
    omega

/-- Spill pairs are at least `bStar` for any load budget `H`. -/
theorem spill_lower_bStar {P : SParams} (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    {ms : List SMove} (h : Schedule P ms) {H : Nat} (hH : loads ms ≤ H) :
    bStar P.L P.R P.S P.N H ≤ min (writes ms) (reads ms) := by
  have hH' : loads ms ≤ P.L * (H / P.L) + H % P.L := by rw [Nat.div_add_mod]; exact hH
  have := spill_lower hL hR hS h (Nat.mod_lt H (by omega : 0 < P.L)) hH'
  unfold bStar
  unfold SParams.T at this
  omega

/-! ### One pass: `R = 1` -/

theorem Lower.sum_except (F G : Nat → Nat) (n m : Nat) (hm : m < n)
    (h : ∀ i, i < n → F i ≤ G i) : sumTo n F + G m ≤ sumTo n G + F m := by
  induction n with
  | zero => exact absurd hm (Nat.not_lt_zero _)
  | succ n ih =>
    simp only [sumTo]
    by_cases hc : m = n
    · subst hc
      have := sumTo_le (n := m) (fun i hi => h i (Nat.lt_succ_of_lt hi))
      omega
    · have h1 := ih (by omega) (fun i hi => h i (Nat.lt_succ_of_lt hi))
      have h2 := h n (Nat.lt_succ_self n)
      omega

/-- The capped linear function `min S (N * q)` lies under its chord slope at `r`. -/
theorem Lower.capped_concave (S N r q : Nat) :
    min S (N * q) + min (S - N * r) N * r ≤ min S (N * r) + min (S - N * r) N * q := by
  rcases Nat.lt_or_ge (N * r) S with hlt | hge
  · have hg : min (S - N * r) N ≤ N := Nat.min_le_right _ _
    have hg' : min (S - N * r) N ≤ S - N * r := Nat.min_le_left _ _
    generalize hgd : min (S - N * r) N = g at *
    have e1 : min S (N * r) = N * r := Nat.min_eq_right (Nat.le_of_lt hlt)
    rw [e1]
    rcases Nat.lt_or_ge r q with hq | hq
    · obtain ⟨d, rfl⟩ : ∃ d, q = r + 1 + d := ⟨q - r - 1, by omega⟩
      have key : min S (N * (r + 1 + d)) ≤ N * r + g * (d + 1) := by
        by_cases hgN : g = N
        · subst hgN
          rw [Nat.add_assoc, Nat.add_comm 1 d, Nat.mul_add]; exact Nat.min_le_right _ _
        · have h1 : g = S - N * r := by omega
          have h2 : g ≤ g * (d + 1) := Nat.le_mul_of_pos_right _ (Nat.succ_pos _)
          have h3 := Nat.min_le_left S (N * (r + 1 + d))
          omega
      have e2 : g * (r + 1 + d) = g * r + g * (d + 1) := by
        rw [← Nat.mul_add]; congr 1; omega
      omega
    · obtain ⟨d, rfl⟩ : ∃ d, r = q + d := ⟨r - q, by omega⟩
      have h1 := Nat.mul_le_mul_right d hg
      have h2 := Nat.min_le_right S (N * q)
      rw [Nat.mul_add N, Nat.mul_add g]
      omega
  · have e0 : S - N * r = 0 := Nat.sub_eq_zero_of_le hge
    rw [e0, Nat.zero_min, Nat.zero_mul, Nat.zero_mul, Nat.min_eq_left hge]
    exact Nat.min_le_left _ _

/-- Single-pass lower bound: spill pairs are at least `bOne`. -/
theorem spill_lower_one {P : SParams} (hL : 2 ≤ P.L) (hR : P.R = 1) (hS : 1 ≤ P.S)
    {ms : List SMove} (h : Schedule P ms) {H : Nat} (hH : loads ms ≤ H) :
    bOne P.L P.S P.N H ≤ min (writes ms) (reads ms) := by
  have _ := hS
  have hr := run_of_schedule h
  have hb := broken_le hr
  have hT : P.T = P.L := by unfold SParams.T; rw [hR, Nat.mul_one]
  have ht : H % P.L < P.L := Nat.mod_lt _ (by omega)
  have hW : (runs (compWord P.L ms)).length ≤ P.L * (H / P.L) + H % P.L := by
    rw [Nat.div_add_mod]; exact Nat.le_trans (runs_le_loads h) hH
  unfold bOne
  generalize H / P.L = r at *
  generalize H % P.L = t at *
  have hsum := runHist_sum (ms := ms) (by omega : 1 ≤ P.L)
  obtain ⟨m, hm, hmax⟩ := exists_argmax (runHist P.L ms) P.L (by omega)
  -- each type has `S` gaps, of which at most `min (f q i) (f q (i+1))` are retained
  have htype : ∀ i, i < P.L - 1 → P.S ≤
      (gaps P.S P.T).countP (fun a => broken P ms a && (a.2 == i))
      + min (min P.S (P.N * runHist P.L ms i)) (min P.S (P.N * runHist P.L ms (i + 1))) := by
    intro i hi
    have hsplit := countP_split (gaps P.S P.T) (fun a => a.2 == i) (broken P ms)
    rw [countP_gaps_eq (by omega : i + 1 < P.T)] at hsplit
    have e1 : (gaps P.S P.T).countP (fun a => (a.2 == i) && broken P ms a)
        = (gaps P.S P.T).countP (fun a => broken P ms a && (a.2 == i)) :=
      List.countP_congr (fun a _ => by rw [Bool.and_comm])
    have e2 : (gaps P.S P.T).countP (fun a => (a.2 == i) && !broken P ms a)
        = (gaps P.S P.T).countP (fun a => !broken P ms a && (a.2 % P.L == i)) := by
      refine List.countP_congr (fun a ha => ?_)
      have h1 := (mem_gaps.mp ha).2
      rw [Nat.mod_eq_of_lt (by omega : a.2 < P.L), Bool.and_comm]
    have h2 := type_le hr hL hi
    rw [← e2, ← Nat.mul_min_mul_left] at h2
    omega
  have hbsum := sum_fiber_le (gaps P.S P.T) (broken P ms) (fun a => a.2) (P.L - 1)
  have h1 : (P.L - 1) * P.S ≤
      sumTo (P.L - 1) (fun i => (gaps P.S P.T).countP (fun a => broken P ms a && (a.2 == i)))
      + sumTo (P.L - 1) (fun i => min (min P.S (P.N * runHist P.L ms i))
          (min P.S (P.N * runHist P.L ms (i + 1)))) := by
    rw [← sumTo_const, ← sumTo_add]
    exact sumTo_le htype
  have mono : ∀ a b, a ≤ b → min P.S (P.N * a) ≤ min P.S (P.N * b) := by
    intro a b hab
    have := Nat.mul_le_mul_left P.N hab
    omega
  have h2 := path_variation (fun i => min P.S (P.N * runHist P.L ms i)) hm
    (fun i hi => mono _ _ (hmax i hi))
  have h3 := sum_except
    (fun i => min P.S (P.N * runHist P.L ms i) + min (P.S - P.N * r) P.N * r)
    (fun i => min P.S (P.N * r) + min (P.S - P.N * r) P.N * runHist P.L ms i) P.L m hm
    (fun i _ => capped_concave _ _ _ _)
  rw [sumTo_add, sumTo_add, sumTo_const, sumTo_const, sumTo_mul, hsum] at h3
  have hmean := le_mul_argmax hmax
  rw [hsum] at hmean
  have hrest := rest_le hL hW hmean
  have h4 : min (P.S - P.N * r) P.N * (runs (compWord P.L ms)).length
      ≤ min (P.S - P.N * r) P.N * runHist P.L ms m
        + (P.L - 1) * (min (P.S - P.N * r) P.N * r) + (t - 1) * min (P.S - P.N * r) P.N := by
    have := Nat.mul_le_mul_left (min (P.S - P.N * r) P.N)
      (show (runs (compWord P.L ms)).length
        ≤ runHist P.L ms m + ((P.L - 1) * r + (t - 1)) by omega)
    rw [Nat.mul_add, Nat.mul_add, Nat.mul_left_comm (min (P.S - P.N * r) P.N) (P.L - 1),
      Nat.mul_comm (min (P.S - P.N * r) P.N) (t - 1)] at this
    omega
  have e : ∀ x, P.L * x = (P.L - 1) * x + x := by
    intro x
    rw [← Nat.succ_mul]; congr 1; omega
  rw [e (min (P.S - P.N * r) P.N * r), e (min P.S (P.N * r))] at h3
  have hz : (P.L - 1) * (P.S - P.N * r) + (P.L - 1) * min P.S (P.N * r) = (P.L - 1) * P.S := by
    rw [← Nat.mul_add]; congr 1; omega
  omega

/-! ### Two passes: `R = 2` -/

/-- Swapping the order of a double count. -/
theorem Lower.double_count (p : Nat → Nat → Bool) (M K : Nat)
    (h : ∀ e, e < K → ∀ i j, i < M → j < M → p e i = true → p e j = true → i = j) :
    sumTo M (fun i => sumTo K (fun e => ind (p e i))) ≤ K := by
  have one : ∀ (q : Nat → Bool) (M : Nat),
      (∀ i j, i < M → j < M → q i = true → q j = true → i = j) →
      sumTo M (fun i => ind (q i)) ≤ 1 := by
    intro q M
    induction M with
    | zero => intro _; exact Nat.zero_le _
    | succ M ih =>
      intro hq
      show sumTo M (fun i => ind (q i)) + ind (q M) ≤ 1
      cases hM : q M
      · exact ih (fun i j hi hj => hq i j (Nat.lt_succ_of_lt hi) (Nat.lt_succ_of_lt hj))
      · have : sumTo M (fun i => ind (q i)) = 0 := by
          refine sumTo_zero (fun i hi => ?_)
          cases hqi : q i
          · rfl
          · have := hq i M (Nat.lt_succ_of_lt hi) (Nat.lt_succ_self M) hqi hM
            omega
        rw [this]; exact Nat.le_refl _
  induction K with
  | zero => exact Nat.le_of_eq (sumTo_zero (fun _ _ => rfl))
  | succ K ih =>
    have e : sumTo M (fun i => sumTo (K + 1) (fun e => ind (p e i)))
        = sumTo M (fun i => sumTo K (fun e => ind (p e i))) + sumTo M (fun i => ind (p K i)) := by
      rw [← sumTo_add]; rfl
    rw [e]
    exact Nat.add_le_add (ih (fun e he => h e (Nat.lt_succ_of_lt he)))
      (one (p K) M (h K (Nat.lt_succ_self K)))

theorem Lower.eq_of_countP_le_one {K x y : Nat} {p : Nat → Bool}
    (h : (List.range K).countP p ≤ 1) (hx : x < K) (hy : y < K) (px : p x = true)
    (py : p y = true) : x = y := by
  refine Decidable.byContradiction (fun hne => ?_)
  have hn : [x, y].Nodup := by
    refine List.nodup_cons.mpr ⟨fun hm => hne (List.mem_singleton.mp hm), ?_⟩
    exact List.nodup_cons.mpr ⟨List.not_mem_nil, List.Pairwise.nil⟩
  have := length_le_of_nodup_subset (m := (List.range K).filter p) hn (fun z hz => by
    rcases List.mem_cons.mp hz with e | hz
    · exact List.mem_filter.mpr ⟨List.mem_range.mpr (e ▸ hx), e ▸ px⟩
    · have e := List.mem_singleton.mp hz
      exact List.mem_filter.mpr ⟨List.mem_range.mpr (e ▸ hy), e ▸ py⟩)
  rw [← List.countP_eq_length_filter] at this
  simp only [List.length_cons, List.length_nil] at this
  omega

theorem Lower.exists_min (f : Nat → Nat) : ∀ l : List Nat, l ≠ [] →
    ∃ a, a ∈ l ∧ ∀ b, b ∈ l → f a ≤ f b
  | [], h => absurd rfl h
  | [x], _ => ⟨x, List.mem_cons_self, fun b hb => by
      rw [List.mem_singleton.mp hb]; exact Nat.le_refl _⟩
  | x :: y :: l, _ => by
    obtain ⟨a, ha, hm⟩ := exists_min f (y :: l) (List.cons_ne_nil _ _)
    by_cases hxa : f a ≤ f x
    · refine ⟨a, List.mem_cons_of_mem _ ha, fun b hb => ?_⟩
      rcases List.mem_cons.mp hb with e | hb
      · rw [e]; exact hxa
      · exact hm b hb
    · refine ⟨x, List.mem_cons_self, fun b hb => ?_⟩
      rcases List.mem_cons.mp hb with e | hb
      · rw [e]; exact Nat.le_refl _
      · have := hm b hb; omega

/-- Below `4L` loads at most `N` samples run through without a broken gap. -/
theorem Lower.two_weak {P : SParams} {ms : List SMove} (h : Run P ms) (hL : 2 ≤ P.L)
    (hR : P.R = 2) {d : Nat} (hN : P.S = P.N + d)
    (hW : (runs (compWord P.L ms)).length < 4 * P.L) :
    d ≤ (gaps P.S P.T).countP (broken P ms) := by
  have hT : P.T = P.L * 2 := by unfold SParams.T; rw [hR]
  let bs : Nat → Bool := fun s => (List.range (P.T - 1)).any (fun t => broken P ms (s, t))
  have hsplit : P.S = (List.range P.S).countP bs + (List.range P.S).countP (fun s => !bs s) := by
    have := countP_split (List.range P.S) (fun _ => true) bs
    simp only [Bool.true_and, List.countP_true, List.length_range] at this
    exact this
  have hB : (List.range P.S).countP bs ≤ (gaps P.S P.T).countP (broken P ms) := by
    rw [List.countP_eq_length_filter, List.countP_eq_length_filter]
    have := length_le_of_nodup_subset (m := ((gaps P.S P.T).filter (broken P ms)).map (·.1))
      ((nodup_range' P.S).filter bs) (fun s hs => by
        have h1 := List.mem_filter.mp hs
        obtain ⟨t, ht, hbt⟩ := List.any_eq_true.mp h1.2
        have h2 := List.mem_range.mp h1.1
        have h3 := List.mem_range.mp ht
        refine List.mem_map.mpr ⟨(s, t), List.mem_filter.mpr ⟨mem_gaps.mpr ⟨h2, ?_⟩, hbt⟩, rfl⟩
        show t + 1 < P.T
        omega)
    rwa [List.length_map] at this
  have hU : (List.range P.S).countP (fun s => !bs s) ≤ P.N := by
    rw [List.countP_eq_length_filter]
    have hUn := (nodup_range' P.S).filter (fun s => !bs s)
    have hUm : ∀ s, s ∈ (List.range P.S).filter (fun s => !bs s) →
        s < P.S ∧ ∀ t, t + 1 < P.T → broken P ms (s, t) = false := by
      intro s hs
      have h1 := List.mem_filter.mp hs
      refine ⟨List.mem_range.mp h1.1, fun t ht => ?_⟩
      have h2 := (Bool.not_eq_true' _).mp h1.2
      have h3 := List.any_eq_false.mp h2 t (List.mem_range.mpr (by omega))
      exact (Bool.not_eq_true _).mp h3
    generalize (List.range P.S).filter (fun s => !bs s) = U at hUn hUm ⊢
    refine Nat.le_of_not_lt (fun hbig => ?_)
    have hne : U ≠ [] := by
      intro e
      rw [e] at hbig
      exact Nat.not_lt_zero _ hbig
    obtain ⟨a, ha, hmin⟩ := exists_min (fun s => gev P ms s (P.T - 1)) U hne
    have haS := (hUm a ha).1
    have hstep : ∀ s, s < P.S → gev P ms s 0 < gev P ms s (P.T - 1) := by
      intro s hs
      have h1 := rho_trace h hs 0 (P.T - 1) (by omega) hL
      rw [Nat.zero_add] at h1
      refine Nat.lt_of_not_le (fun hc => ?_)
      have := rho_mono P.L ms hc
      omega
    have hsome : ∃ b, b ∈ U ∧ gev P ms a (P.T - 1) ≤ gev P ms b 0 := by
      refine Decidable.byContradiction (fun hc => ?_)
      have hall : ∀ b, b ∈ U → gev P ms b 0 < gev P ms a (P.T - 1) := fun b hb =>
        Nat.lt_of_not_le (fun hle => hc ⟨b, hb, hle⟩)
      generalize he : gev P ms a (P.T - 1) = e at hall
      let tb : Nat → Nat := fun b => lastLt (fun t => decide (gev P ms b t < e)) (P.T - 1)
      have htb : ∀ b, b ∈ U → tb b + 1 < P.T ∧ gev P ms b (tb b) < e ∧
          e ≤ gev P ms b (tb b + 1) := by
        intro b hb
        have hex : ∃ j, j < P.T - 1 ∧ decide (gev P ms b j < e) = true :=
          ⟨0, by omega, decide_eq_true (hall b hb)⟩
        have hs := lastLt_spec _ _ hex
        clear hex
        refine ⟨by have := hs.1; show lastLt _ _ + 1 < P.T; omega,
          of_decide_eq_true hs.2.1, ?_⟩
        by_cases hc' : tb b + 1 < P.T - 1
        · exact Nat.le_of_not_lt
            (of_decide_eq_false (hs.2.2 (tb b + 1) (Nat.lt_succ_self _) hc'))
        · have : tb b + 1 = P.T - 1 := by
            have : tb b < P.T - 1 := hs.1
            omega
          rw [this, ← he]; exact hmin b hb
      have hc2 := cross_at h (U.map fun b => (b, tb b))
        (nodup_map' hUn (fun x _ y _ e => (Prod.mk.inj e).1)) e
        (fun x hx => by
          obtain ⟨b, hb, rfl⟩ := List.mem_map.mp hx
          exact ⟨⟨(hUm b hb).1, (htb b hb).1⟩, (hUm b hb).2 _ (htb b hb).1⟩)
        (fun x hx => by
          obtain ⟨b, hb, rfl⟩ := List.mem_map.mp hx
          exact (htb b hb).2)
      rw [List.length_map] at hc2
      omega
    obtain ⟨b, hb, hab⟩ := hsome
    have hbS := (hUm b hb).1
    have hea := gev_spec h haS (t := P.T - 1) (by omega)
    have heb := gev_spec h hbS (t := 0) (by omega)
    have hab' : gev P ms a (P.T - 1) ≠ gev P ms b 0 := by
      intro e
      rw [e, heb] at hea
      have := (SMove.comp.inj (Option.some.inj hea)).2
      omega
    have hw : (P.T - 1) % P.L ≠ 0 % P.L := by
      have e : P.T - 1 = P.L * 1 + (P.L - 1) := by omega
      rw [e, Nat.mul_add_mod, Nat.mod_eq_of_lt (by omega), Nat.zero_mod]
      omega
    have h1 := rho_lt P.L hea heb hab hw
    have h2 := rho_trace h haS 0 (P.T - 1) (by omega) hL
    have h3 := rho_trace h hbS 0 (P.T - 1) (by omega) hL
    rw [Nat.zero_add] at h2 h3
    have h4 := (rho_spec P.L (gev_spec h hbS (t := P.T - 1) (by omega))).2
    omega
  omega

/-- Below `3L` loads, almost every pair of consecutive steps breaks `d` gaps. -/
theorem Lower.two_strong {P : SParams} {ms : List SMove} (h : Run P ms) (hL : 2 ≤ P.L)
    (hR : P.R = 2) (hS : 1 ≤ P.S) {d t : Nat} (hN : P.S = P.N + d) (ht : t < P.L)
    (hW : (runs (compWord P.L ms)).length ≤ 2 * P.L + t) :
    d * (2 * P.L - 1 - (t - 1)) ≤ (gaps P.S P.T).countP (broken P ms) := by
  have hT : P.T = 2 * P.L := by unfold SParams.T; rw [hR, Nat.mul_comm]
  generalize hK : (runs (compWord P.L ms)).length = K at hW
  -- run `e` serves step `i`
  let sv : Nat → Nat → Bool := fun e i =>
    (List.range P.S).any (fun s => rho P.L ms (gev P ms s i) == e)
  let n : Nat → Nat := fun i => (List.range K).countP (fun e => sv e i)
  have hsv : ∀ s i, s < P.S → sv (rho P.L ms (gev P ms s i)) i = true := fun s i hs =>
    List.any_eq_true.mpr ⟨s, List.mem_range.mpr hs, nbeq_self _⟩
  have hlt : ∀ s i, s < P.S → i < P.T → rho P.L ms (gev P ms s i) < K := fun s i hs hi =>
    hK ▸ (rho_spec P.L (gev_spec h hs hi)).2
  have hrange : ∀ s i, s < P.S → i < P.T →
      i ≤ rho P.L ms (gev P ms s i) ∧ rho P.L ms (gev P ms s i) ≤ i + t := by
    intro s i hs hi
    have h1 := rho_trace h hs 0 i (by omega) hL
    rw [Nat.zero_add] at h1
    have h2 := rho_trace h hs i (P.T - 1 - i) (by omega) hL
    have e : i + (P.T - 1 - i) = P.T - 1 := by omega
    rw [e] at h2
    have h3 := hlt s (P.T - 1) hs (by omega)
    exact ⟨by omega, by omega⟩
  have hn1 : ∀ i, i < P.T → 1 ≤ n i := by
    intro i hi
    exact List.countP_pos_iff.mpr ⟨_, List.mem_range.mpr (hlt 0 i hS hi), hsv 0 i hS⟩
  have hnsum : sumTo P.T n ≤ K := by
    have e : sumTo P.T n = sumTo P.T (fun i => sumTo K (fun e => ind (sv e i))) :=
      sumTo_congr (fun i _ => countP_range _ _)
    rw [e]
    refine double_count sv P.T K (fun e _ i j hi hj pi pj => ?_)
    obtain ⟨s, hs, es⟩ := List.any_eq_true.mp pi
    obtain ⟨s', hs', es'⟩ := List.any_eq_true.mp pj
    have hs := List.mem_range.mp hs
    have hs' := List.mem_range.mp hs'
    have es := (nbeq_iff _ _).mp es
    have es' := (nbeq_iff _ _).mp es'
    have h1 := (rho_spec P.L (gev_spec h hs hi)).1
    have h2 := (rho_spec P.L (gev_spec h hs' hj)).1
    rw [es] at h1
    rw [es', h1] at h2
    have hmod := Option.some.inj h2
    have r1 := hrange s i hs hi
    have r2 := hrange s' j hs' hj
    have close : ∀ i j, i ≤ j → j < i + P.L → i % P.L = j % P.L → i = j := by
      intro i j hij hj' hm
      have h0 : (j - i) % P.L = 0 := Nat.sub_mod_eq_zero_of_mod_eq hm.symm
      rw [Nat.mod_eq_of_lt (by omega)] at h0
      omega
    rcases Nat.lt_or_ge i j with hij | hij
    · exact close i j (Nat.le_of_lt hij) (by omega) hmod
    · exact (close j i hij (by omega) hmod.symm).symm
  let bad : Nat → Bool := fun i => decide (2 ≤ n i)
  have hbad : sumTo P.T (fun i => ind (bad i)) ≤ t := by
    have h1 : sumTo P.T (fun i => ind (bad i) + 1) ≤ sumTo P.T n := by
      refine sumTo_le (fun i hi => ?_)
      have := hn1 i hi
      show ind (decide (2 ≤ n i)) + 1 ≤ n i
      by_cases hc : 2 ≤ n i
      · simp only [ind, hc, decide_true, ite_true]
      · simp only [ind, hc, decide_false, Bool.false_eq_true, ite_false]; omega
    rw [sumTo_add, sumTo_const, Nat.mul_one] at h1
    omega
  have hgood : ∀ i, i < P.T - 1 → d * ind (!(bad i && bad (i + 1)))
      ≤ (gaps P.S P.T).countP (fun a => broken P ms a && (a.2 == i)) := by
    intro i hi
    cases hg : (bad i && bad (i + 1))
    case true => exact Nat.zero_le _
    case false =>
      show d * 1 ≤ _
      rw [Nat.mul_one]
      have hsame : ∀ i, i < P.T → bad i = false → ∀ a b, a < P.S → b < P.S →
          rho P.L ms (gev P ms a i) = rho P.L ms (gev P ms b i) := by
        intro i hi hb a b ha hb'
        have hn : n i ≤ 1 := by
          have := of_decide_eq_false hb
          omega
        exact eq_of_countP_le_one hn (hlt a i ha hi) (hlt b i hb' hi) (hsv a i ha) (hsv b i hb')
      have hcross : ∀ a b, a < P.S → b < P.S → gev P ms a i < gev P ms b (i + 1) := by
        intro a b ha hb
        have key : rho P.L ms (gev P ms a i) < rho P.L ms (gev P ms b (i + 1)) := by
          rcases Bool.and_eq_false_iff.mp hg with hb1 | hb1
          · rw [hsame i (by omega) hb1 a b ha hb]
            exact rho_trace h hb i 1 (by omega) hL
          · rw [← hsame (i + 1) (by omega) hb1 a b ha hb]
            exact rho_trace h ha i 1 (by omega) hL
        refine Nat.lt_of_not_le (fun hc => ?_)
        have := rho_mono P.L ms hc
        omega
      have hsplit := countP_split (gaps P.S P.T) (fun a => a.2 == i) (broken P ms)
      rw [countP_gaps_eq (by omega : i + 1 < P.T)] at hsplit
      have e1 : (gaps P.S P.T).countP (fun a => (a.2 == i) && broken P ms a)
          = (gaps P.S P.T).countP (fun a => broken P ms a && (a.2 == i)) :=
        List.countP_congr (fun a _ => by rw [Bool.and_comm])
      have hret : (gaps P.S P.T).countP (fun a => (a.2 == i) && !broken P ms a) ≤ P.N := by
        rw [List.countP_eq_length_filter]
        have hm : ∀ a, a ∈ (gaps P.S P.T).filter (fun a => (a.2 == i) && !broken P ms a) →
            (Valid P a ∧ broken P ms a = false) ∧ a.2 = i := by
          intro a ha
          have h1 := List.mem_filter.mp ha
          have h2 := Bool.and_eq_true_iff.mp h1.2
          exact ⟨⟨mem_gaps.mp h1.1, (Bool.not_eq_true' _).mp h2.2⟩, (nbeq_iff _ _).mp h2.1⟩
        refine cross h _ ((nodup_gaps _ _).filter _) (fun a ha => (hm a ha).1)
          (fun a ha b hb => ?_)
        rw [(hm a ha).2, (hm b hb).2]
        exact hcross a.1 b.1 (hm a ha).1.1.1 (hm b hb).1.1.1
      omega
  have hbsum := sum_fiber_le (gaps P.S P.T) (broken P ms) (fun a => a.2) (P.T - 1)
  have h1 := Nat.le_trans (sumTo_le hgood) hbsum
  rw [sumTo_mul] at h1
  refine Nat.le_trans (Nat.mul_le_mul_left d ?_) h1
  have hadj := adj_count bad (P.T - 1)
  have e : P.T - 1 + 1 = P.T := by omega
  rw [e] at hadj
  have htot : sumTo (P.T - 1) (fun i => ind (!(bad i && bad (i + 1))))
      + sumTo (P.T - 1) (fun i => ind (bad i && bad (i + 1))) = P.T - 1 := by
    rw [← sumTo_add]
    have : sumTo (P.T - 1) (fun i => ind (!(bad i && bad (i + 1))) + ind (bad i && bad (i + 1)))
        = sumTo (P.T - 1) (fun _ => 1) :=
      sumTo_congr (fun i _ => by cases (bad i && bad (i + 1)) <;> rfl)
    rw [this, sumTo_const, Nat.mul_one]
  omega

/-- Two-pass lower bound for `S = N + h`: spill pairs are at least `bTwo`. -/
theorem spill_lower_two {P : SParams} (hL : 2 ≤ P.L) (hR : P.R = 2) (hS : 1 ≤ P.S)
    {ms : List SMove} (hs : Schedule P ms) {h : Nat} (hN : P.S = P.N + h) (_hh : 1 ≤ h)
    (_h2 : 2 * h ≤ P.N) {H : Nat} (hH : loads ms ≤ H) :
    bTwo P.L h H ≤ min (writes ms) (reads ms) := by
  have hr := run_of_schedule hs
  have hb := broken_le hr
  have hW : (runs (compWord P.L ms)).length ≤ H := Nat.le_trans (runs_le_loads hs) hH
  have hge : P.L * 2 ≤ H := by
    have := loads_ge hL hS hs
    unfold SParams.T at this
    rw [hR] at this
    omega
  unfold bTwo
  split
  case isTrue h3 =>
    have := two_strong (t := H - 2 * P.L) hr hL hR hS hN (by omega) (by omega)
    have e : 2 * P.L - 1 - (H - 2 * P.L - 1) = 2 * P.L - max 1 (H - 2 * P.L) := by omega
    rw [e] at this
    omega
  case isFalse h3 =>
    split
    case isTrue h4 =>
      have := two_weak hr hL hR hN (by omega)
      omega
    case isFalse => exact Nat.zero_le _

end W1.Spill
