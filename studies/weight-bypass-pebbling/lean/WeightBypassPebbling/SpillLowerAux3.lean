/-
Gaps of the traces: retained gaps occupy the chip, broken gaps cost a spill and a reload.
-/
import WeightBypassPebbling.SpillLowerAux2

namespace W1.Spill.Lower

/-- The gaps `(s, t)`: activation `(s, t + 1)` between its compute and its use. -/
def gaps (S T : Nat) : List Act :=
  (List.range S).flatMap fun s => (List.range (T - 1)).map fun t => (s, t)

theorem mem_gaps {S T : Nat} {a : Act} : a ∈ gaps S T ↔ a.1 < S ∧ a.2 + 1 < T := by
  unfold gaps
  constructor
  · intro h
    obtain ⟨s, hs, h⟩ := List.mem_flatMap.mp h
    obtain ⟨t, ht, e⟩ := List.mem_map.mp h
    subst e
    have h1 := List.mem_range.mp hs
    have h2 := List.mem_range.mp ht
    exact ⟨h1, by simp only; omega⟩
  · intro h
    refine List.mem_flatMap.mpr ⟨a.1, List.mem_range.mpr h.1,
      List.mem_map.mpr ⟨a.2, List.mem_range.mpr ?_, rfl⟩⟩
    omega

theorem nodup_gaps (S T : Nat) : (gaps S T).Nodup := by
  refine nodup_flatMap' (nodup_range' S) (fun s _ => ?_) (fun x _ y _ z hx hy => ?_)
  · exact nodup_map' (nodup_range' _) (fun x _ y _ e => (Prod.mk.inj e).2)
  · obtain ⟨_, _, e1⟩ := List.mem_map.mp hx
    obtain ⟨_, _, e2⟩ := List.mem_map.mp hy
    exact (Prod.mk.inj (e1.trans e2.symm)).1

theorem length_gaps (S T : Nat) : (gaps S T).length = S * (T - 1) := by
  unfold gaps
  rw [length_flatMap_const (c := T - 1), List.length_range]
  intro _ _
  rw [List.length_map, List.length_range]

theorem countP_gaps (S T : Nat) (p : Nat → Bool) :
    (gaps S T).countP (fun a => p a.2) = S * sumTo (T - 1) (fun t => ind (p t)) := by
  unfold gaps
  induction S with
  | zero => simp only [List.range_zero, List.flatMap_nil, List.countP_nil, Nat.zero_mul]
  | succ S ih =>
    rw [List.range_succ, List.flatMap_append, List.countP_append, ih, Nat.succ_mul]
    congr 1
    rw [List.flatMap_cons, List.flatMap_nil, List.append_nil, List.countP_map, ← countP_range]
    rfl

theorem countP_gaps_eq {S T i : Nat} (hi : i + 1 < T) :
    (gaps S T).countP (fun a => a.2 == i) = S := by
  rw [countP_gaps S T (fun t => t == i)]
  have : sumTo (T - 1) (fun t => ind (t == i)) = 1 := by
    have h : sumTo (T - 1) (fun t => ind (t == i)) = sumTo (T - 1) (fun t => ind (i == t)) :=
      sumTo_congr (fun t _ => by rw [nbeq_comm])
    rw [h, sum_ind_eq (by omega)]
  rw [this, Nat.mul_one]

/-- A gap is broken when its activation is reloaded between production and use. -/
def broken (P : SParams) (ms : List SMove) (a : Act) : Bool :=
  (List.range (gev P ms a.1 (a.2 + 1))).any fun r =>
    decide (gev P ms a.1 a.2 < r) &&
      (decide (ms[r]? = some (.reload (a.1, a.2 + 1))) ||
        decide (ms[r]? = some (.reloadSlc (a.1, a.2 + 1))))

def Valid (P : SParams) (a : Act) : Prop := a.1 < P.S ∧ a.2 + 1 < P.T

section
variable {P : SParams} {ms : List SMove} (h : Run P ms)
include h

theorem retained_mem {a : Act} (ha : Valid P a) (hb : broken P ms a = false) {τ : Nat}
    (h1 : gev P ms a.1 a.2 < τ) (h2 : τ ≤ gev P ms a.1 (a.2 + 1)) :
    (a.1, a.2 + 1) ∈ chip P ms τ := by
  have hk := gev_spec h ha.1 ha.2
  have hx : (a.1, a.2 + 1) ∈ (st P ms (gev P ms a.1 (a.2 + 1))).sram := (h.en _ _ hk).2.2.1
  refine keep h a.1 a.2 τ _ h2 (List.mem_append.mpr (.inl hx)) (fun r hr1 hr2 => ?_)
  have hr : gev P ms a.1 a.2 < r := Nat.lt_of_lt_of_le h1 hr1
  have hany := List.any_eq_false.mp hb r (List.mem_range.mpr hr2)
  refine ⟨(gev_step h ha.1 ha.2).2 r hr hr2, fun e => hany ?_, fun e => hany ?_⟩
  · simp only [hr, e, decide_true, Bool.and_self, Bool.true_or]
  · simp only [hr, e, decide_true, Bool.and_self, Bool.or_true]

theorem cross_at (l : List Act) (hl : l.Nodup) (τ : Nat)
    (hv : ∀ a, a ∈ l → Valid P a ∧ broken P ms a = false)
    (hc : ∀ a, a ∈ l → gev P ms a.1 a.2 < τ ∧ τ ≤ gev P ms a.1 (a.2 + 1)) :
    l.length ≤ P.N := by
  have hn : (l.map fun a => (a.1, a.2 + 1)).Nodup := by
    refine nodup_map' hl (fun x _ y _ e => ?_)
    have h1 := (Prod.mk.inj e).1
    have h2 := (Prod.mk.inj e).2
    exact Prod.ext h1 (Nat.succ.inj h2)
  have hs : ∀ x, x ∈ (l.map fun a => (a.1, a.2 + 1)) → x ∈ chip P ms τ := by
    intro x hx
    obtain ⟨a, ha, e⟩ := List.mem_map.mp hx
    subst e
    exact retained_mem h (hv a ha).1 (hv a ha).2 (hc a ha).1 (hc a ha).2
  have := length_le_of_nodup_subset hn hs
  rw [List.length_map] at this
  exact Nat.le_trans this (h.cap τ)

/-- Retained gaps that pairwise overlap in time number at most `N`. -/
theorem cross (l : List Act) (hl : l.Nodup)
    (hv : ∀ a, a ∈ l → Valid P a ∧ broken P ms a = false)
    (hc : ∀ a, a ∈ l → ∀ b, b ∈ l → gev P ms a.1 a.2 < gev P ms b.1 (b.2 + 1)) :
    l.length ≤ P.N := by
  cases l with
  | nil => exact Nat.zero_le _
  | cons c l' =>
    have hmax : ∀ l : List Act, l ≠ [] → ∃ a, a ∈ l ∧
        ∀ b, b ∈ l → gev P ms b.1 b.2 ≤ gev P ms a.1 a.2 := by
      intro l
      induction l with
      | nil => exact fun h => absurd rfl h
      | cons x l ih =>
        intro _
        cases l with
        | nil =>
          refine ⟨x, List.mem_cons_self, fun b hb => ?_⟩
          rw [List.mem_singleton.mp hb]; exact Nat.le_refl _
        | cons y l =>
          obtain ⟨a, ha, hm⟩ := ih (List.cons_ne_nil _ _)
          by_cases hxa : gev P ms x.1 x.2 ≤ gev P ms a.1 a.2
          · refine ⟨a, List.mem_cons_of_mem _ ha, fun b hb => ?_⟩
            rcases List.mem_cons.mp hb with e | hb
            · rw [e]; exact hxa
            · exact hm b hb
          · refine ⟨x, List.mem_cons_self, fun b hb => ?_⟩
            rcases List.mem_cons.mp hb with e | hb
            · rw [e]; exact Nat.le_refl _
            · have := hm b hb; omega
    obtain ⟨a, ha, hm⟩ := hmax (c :: l') (List.cons_ne_nil _ _)
    refine cross_at h _ hl (gev P ms a.1 a.2 + 1) hv (fun b hb => ?_)
    have h1 := hm b hb
    have h2 := hc a ha b hb
    exact ⟨Nat.lt_succ_of_le h1, Nat.succ_le_of_lt h2⟩

omit h in
theorem succ_mod_ne {L : Nat} (hL : 2 ≤ L) (n : Nat) : n % L ≠ (n + 1) % L := by
  intro e
  have h1 : n % L < L := Nat.mod_lt _ (by omega)
  have h2 : (n + 1) % L = (n % L + 1) % L := (Nat.mod_add_mod n L 1).symm
  by_cases h3 : n % L + 1 < L
  · rw [Nat.mod_eq_of_lt h3] at h2; omega
  · have h4 : n % L + 1 = L := by omega
    rw [h4, Nat.mod_self] at h2; omega

theorem rho_trace {s : Nat} (hs : s < P.S) (t d : Nat) (ht : t + d < P.T)
    (hL : 2 ≤ P.L) :
    rho P.L ms (gev P ms s t) + d ≤ rho P.L ms (gev P ms s (t + d)) := by
  induction d with
  | zero => exact Nat.le_refl _
  | succ d ih =>
    have h1 := ih (by omega)
    have h2 : t + d + 1 < P.T := by omega
    have h3 := rho_lt P.L (gev_spec h hs (Nat.lt_of_succ_lt h2)) (gev_spec h hs h2)
      (Nat.le_of_lt (gev_step h hs h2).1) (succ_mod_ne hL _)
    show _ ≤ rho P.L ms (gev P ms s (t + d + 1))
    omega

/-- Retained gaps whose producing runs lie in `E`: at most `N` per run. -/
theorem by_prod (l : List Act) (hl : l.Nodup)
    (hv : ∀ a, a ∈ l → Valid P a ∧ broken P ms a = false) (hL : 2 ≤ P.L) (E : Nat → Bool)
    (hE : ∀ a, a ∈ l → E (rho P.L ms (gev P ms a.1 a.2)) = true) :
    l.length ≤ P.N * (List.range (runs (compWord P.L ms)).length).countP E := by
  rw [countP_range, ← sumTo_mul]
  refine length_le_sum_fiber l (fun a => rho P.L ms (gev P ms a.1 a.2)) _ _ (fun a ha => ?_)
    (fun e _ => ?_)
  · have hv' := (hv a ha).1
    exact (rho_spec P.L (gev_spec h hv'.1 (Nat.lt_of_succ_lt hv'.2))).2
  · cases hEe : E e
    · have : l.countP (fun a => rho P.L ms (gev P ms a.1 a.2) == e) = 0 := by
        refine countP_zero _ _ (fun a ha => (nbeq_false _ _).mpr (fun hc => ?_))
        have := hE a ha
        rw [hc, hEe] at this
        exact Bool.noConfusion this
      rw [this]; exact Nat.zero_le _
    · simp only [ind, ite_true, Nat.mul_one]
      rw [List.countP_eq_length_filter]
      refine cross h _ (hl.filter _) (fun a ha => hv a (List.mem_filter.mp ha).1)
        (fun a ha b hb => ?_)
      have ha' := List.mem_filter.mp ha
      have hb' := List.mem_filter.mp hb
      have e1 := (nbeq_iff _ _).mp ha'.2
      have e2 := (nbeq_iff _ _).mp hb'.2
      have hbv := (hv b hb'.1).1
      have hs := rho_trace h hbv.1 b.2 1 hbv.2 hL
      refine Nat.lt_of_not_le (fun hle => ?_)
      have := rho_mono P.L ms hle
      omega

/-- Retained gaps whose consuming runs lie in `E`: at most `N` per run. -/
theorem by_cons (l : List Act) (hl : l.Nodup)
    (hv : ∀ a, a ∈ l → Valid P a ∧ broken P ms a = false) (hL : 2 ≤ P.L) (E : Nat → Bool)
    (hE : ∀ a, a ∈ l → E (rho P.L ms (gev P ms a.1 (a.2 + 1))) = true) :
    l.length ≤ P.N * (List.range (runs (compWord P.L ms)).length).countP E := by
  rw [countP_range, ← sumTo_mul]
  refine length_le_sum_fiber l (fun a => rho P.L ms (gev P ms a.1 (a.2 + 1))) _ _ (fun a ha => ?_)
    (fun e _ => ?_)
  · have hv' := (hv a ha).1
    exact (rho_spec P.L (gev_spec h hv'.1 hv'.2)).2
  · cases hEe : E e
    · have : l.countP (fun a => rho P.L ms (gev P ms a.1 (a.2 + 1)) == e) = 0 := by
        refine countP_zero _ _ (fun a ha => (nbeq_false _ _).mpr (fun hc => ?_))
        have := hE a ha
        rw [hc, hEe] at this
        exact Bool.noConfusion this
      rw [this]; exact Nat.zero_le _
    · simp only [ind, ite_true, Nat.mul_one]
      rw [List.countP_eq_length_filter]
      refine cross h _ (hl.filter _) (fun a ha => hv a (List.mem_filter.mp ha).1)
        (fun a ha b hb => ?_)
      have ha' := List.mem_filter.mp ha
      have hb' := List.mem_filter.mp hb
      have e1 := (nbeq_iff _ _).mp ha'.2
      have e2 := (nbeq_iff _ _).mp hb'.2
      have hav := (hv a ha'.1).1
      have hs := rho_trace h hav.1 a.2 1 hav.2 hL
      refine Nat.lt_of_not_le (fun hle => ?_)
      have := rho_mono P.L ms hle
      omega

end
end W1.Spill.Lower
