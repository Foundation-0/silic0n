/-
Execution facts for spill schedules: states by move position, provenance of activations,
the run word of the weight letters, and the trace of each sample.
-/
import WeightBypassPebbling.SpillLowerAux1

namespace W1.Spill

/-- Weight letters of the compute events, in time order. -/
def compWord (L : Nat) (ms : List SMove) : List Nat :=
  ms.filterMap fun
    | .comp _ t => some (t % L)
    | _ => none

/-- Append a letter unless it repeats the last one. -/
def runStep (acc : List Nat) (a : Nat) : List Nat :=
  if acc.getLast? = some a then acc else acc ++ [a]

/-- Compress maximal equal runs to one letter. -/
def runs (w : List Nat) : List Nat := w.foldl runStep []

/-- Number of runs of letter `i`. -/
def runHist (L : Nat) (ms : List SMove) (i : Nat) : Nat := (runs (compWord L ms)).count i

namespace Lower

/-- State before move `i`. -/
def st (P : SParams) (ms : List SMove) (i : Nat) : SMem :=
  (ms.take i).foldl (SMem.apply P.T) SMem.init

/-- Activations on chip before move `i`. -/
def chip (P : SParams) (ms : List SMove) (i : Nat) : List Act :=
  (st P ms i).sram ++ (st P ms i).slc

theorem exec_facts {P : SParams} {σ τ : SMem} {ms : List SMove} (h : Exec P σ ms τ) :
    τ = ms.foldl (SMem.apply P.T) σ ∧
    (∀ i m, ms[i]? = some m → Enabled P ((ms.take i).foldl (SMem.apply P.T) σ) m) ∧
    (∀ i, Fits P σ → Fits P ((ms.take i).foldl (SMem.apply P.T) σ)) := by
  induction h with
  | nil σ =>
    refine ⟨rfl, fun i m hm => ?_, fun i hf => ?_⟩
    · rw [List.getElem?_nil] at hm; cases hm
    · rw [List.take_nil]; exact hf
  | cons he hf _ ih =>
    refine ⟨ih.1, fun i m hm => ?_, fun i h0 => ?_⟩
    · cases i with
      | zero =>
        rw [List.getElem?_cons_zero] at hm
        cases hm; exact he
      | succ i =>
        rw [List.getElem?_cons_succ] at hm
        exact ih.2.1 i m hm
    · cases i with
      | zero => exact h0
      | succ i => exact ih.2.2 i hf

theorem st_succ (P : SParams) {ms : List SMove} {i : Nat} {m : SMove} (h : ms[i]? = some m) :
    st P ms (i + 1) = (st P ms i).apply P.T m := by
  unfold st
  rw [List.take_add_one, h, List.foldl_append]
  rfl

theorem st_succ_none (P : SParams) {ms : List SMove} {i : Nat} (h : ms[i]? = none) :
    st P ms (i + 1) = st P ms i := by
  unfold st
  rw [List.take_add_one, h, Option.toList_none, List.append_nil]

/-- Where an element of the chip after a move can come from. -/
theorem chip_apply (T : Nat) (σ : SMem) (m : SMove) (s t : Nat)
    (h : (s, t + 1) ∈ (σ.apply T m).sram ∨ (s, t + 1) ∈ (σ.apply T m).slc)
    {P : SParams} (he : Enabled P σ m) :
    ((s, t + 1) ∈ σ.sram ∨ (s, t + 1) ∈ σ.slc) ∨ m = .comp s t ∨
      m = .reload (s, t + 1) ∨ m = .reloadSlc (s, t + 1) := by
  cases m <;> simp only [SMem.apply] at h
  case load => exact .inl h
  case input s' =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · cases h
      · exact .inl (.inl h)
    · exact .inl (.inr h)
  case comp s' t' =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · cases h; exact .inr (.inl rfl)
      · exact .inl (.inl (mem_of_mem_erase' h))
    · exact .inl (.inr h)
  case emit =>
    rcases h with h | h
    · exact .inl (.inl (mem_of_mem_erase' h))
    · exact .inl (.inr h)
  case dupSram y =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inl (h ▸ he))
      · exact .inl (.inl h)
    · exact .inl (.inr h)
  case dupSlc y =>
    rcases h with h | h
    · exact .inl (.inl h)
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inr (h ▸ he))
      · exact .inl (.inr h)
  case dropSram =>
    rcases h with h | h
    · exact .inl (.inl (mem_of_mem_erase' h))
    · exact .inl (.inr h)
  case dropSlc =>
    rcases h with h | h
    · exact .inl (.inl h)
    · exact .inl (.inr (mem_of_mem_erase' h))
  case park y =>
    rcases h with h | h
    · exact .inl (.inl (mem_of_mem_erase' h))
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inl (h ▸ he))
      · exact .inl (.inr h)
  case fetch y =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inr (h ▸ he))
      · exact .inl (.inl h)
    · exact .inl (.inr (mem_of_mem_erase' h))
  case swap x y =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inr (h ▸ he.2))
      · exact .inl (.inl (mem_of_mem_erase' h))
    · rcases List.mem_cons.mp h with h | h
      · exact .inl (.inl (h ▸ he.1))
      · exact .inl (.inr (mem_of_mem_erase' h))
  case spill => exact .inl h
  case spillSlc => exact .inl h
  case reload y =>
    rcases h with h | h
    · rcases List.mem_cons.mp h with h | h
      · exact .inr (.inr (.inl (h ▸ rfl)))
      · exact .inl (.inl h)
    · exact .inl (.inr h)
  case reloadSlc y =>
    rcases h with h | h
    · exact .inl (.inl h)
    · rcases List.mem_cons.mp h with h | h
      · exact .inr (.inr (.inr (h ▸ rfl)))
      · exact .inl (.inr h)

theorem dram_apply (T : Nat) (σ : SMem) (m : SMove) (x : Act) (h : x ∈ (σ.apply T m).dram)
    {P : SParams} (he : Enabled P σ m) :
    x ∈ σ.dram ∨ ((x ∈ σ.sram ∨ x ∈ σ.slc) ∧ (m = .spill x ∨ m = .spillSlc x)) := by
  cases m <;> simp only [SMem.apply] at h
  case spill y =>
    rcases List.mem_cons.mp h with h | h
    · subst h; exact .inr ⟨.inl he, .inl rfl⟩
    · exact .inl h
  case spillSlc y =>
    rcases List.mem_cons.mp h with h | h
    · subst h; exact .inr ⟨.inr he, .inr rfl⟩
    · exact .inl h
  all_goals exact .inl h

theorem out_apply (T : Nat) (σ : SMem) (m : SMove) (s : Nat) (h : s ∈ (σ.apply T m).out)
    {P : SParams} (he : Enabled P σ m) (hT : P.T = T) : s ∈ σ.out ∨ (s, T) ∈ σ.sram := by
  cases m <;> simp only [SMem.apply] at h
  case emit s' =>
    rcases List.mem_cons.mp h with h | h
    · subst h; subst hT; exact .inr he
    · exact .inl h
  all_goals exact .inl h

/-- The facts about a legal schedule that the argument uses. -/
structure Run (P : SParams) (ms : List SMove) : Prop where
  en : ∀ i m, ms[i]? = some m → Enabled P (st P ms i) m
  cap : ∀ i, (chip P ms i).length ≤ P.N
  done : ∀ s, s < P.S → s ∈ (st P ms ms.length).out

theorem run_of_schedule {P : SParams} {ms : List SMove} (h : Schedule P ms) : Run P ms := by
  obtain ⟨τ, he, hc⟩ := h
  have hf := exec_facts he
  refine ⟨hf.2.1, fun i => ?_, fun s hs => ?_⟩
  · have h0 : Fits P SMem.init := ⟨Nat.zero_le _, Nat.zero_le _⟩
    have h1 := hf.2.2 i h0
    unfold chip SParams.N st
    rw [List.length_append]
    exact Nat.add_le_add h1.1 h1.2
  · unfold st
    rw [List.take_length, ← hf.1]
    exact hc s hs

section
variable {P : SParams} {ms : List SMove} (h : Run P ms)
include h

theorem provenance (i : Nat) :
    (∀ s t, ((s, t + 1) ∈ (st P ms i).sram ∨ (s, t + 1) ∈ (st P ms i).slc ∨
      (s, t + 1) ∈ (st P ms i).dram) → ∃ j, j < i ∧ ms[j]? = some (.comp s t)) ∧
    (∀ s, 1 ≤ P.T → s ∈ (st P ms i).out →
      ∃ j, j < i ∧ ms[j]? = some (.comp s (P.T - 1))) := by
  induction i with
  | zero =>
    refine ⟨fun s t hx => ?_, fun s _ hs => absurd hs List.not_mem_nil⟩
    rcases hx with hx | hx | hx <;> exact absurd hx List.not_mem_nil
  | succ i ih =>
    have lift : ∀ {m : SMove}, (∃ j, j < i ∧ ms[j]? = some m) →
        ∃ j, j < i + 1 ∧ ms[j]? = some m :=
      fun ⟨j, hj, e⟩ => ⟨j, Nat.lt_succ_of_lt hj, e⟩
    cases hm : ms[i]? with
    | none =>
      rw [st_succ_none P hm]
      exact ⟨fun s t hx => lift (ih.1 s t hx), fun s hT hs => lift (ih.2 s hT hs)⟩
    | some m =>
      have he := h.en i m hm
      rw [st_succ P hm]
      have chipCase : ∀ s t, ((s, t + 1) ∈ ((st P ms i).apply P.T m).sram ∨
          (s, t + 1) ∈ ((st P ms i).apply P.T m).slc) →
          ∃ j, j < i + 1 ∧ ms[j]? = some (.comp s t) := by
        intro s t hx
        rcases chip_apply P.T _ m s t hx he with hx | hx | hx | hx
        · exact lift (ih.1 s t (hx.elim .inl (fun h => .inr (.inl h))))
        · exact ⟨i, Nat.lt_succ_self i, hx ▸ hm⟩
        · subst hx
          exact lift (ih.1 s t (.inr (.inr he)))
        · subst hx
          exact lift (ih.1 s t (.inr (.inr he)))
      refine ⟨fun s t hx => ?_, fun s hT hs => ?_⟩
      · rcases hx with hx | hx | hx
        · exact chipCase s t (.inl hx)
        · exact chipCase s t (.inr hx)
        · rcases dram_apply P.T _ m _ hx he with hx | ⟨hx, _⟩
          · exact lift (ih.1 s t (.inr (.inr hx)))
          · exact lift (ih.1 s t (hx.elim .inl (fun h => .inr (.inl h))))
      · rcases out_apply P.T _ m s hs he rfl with hs | hs
        · exact lift (ih.2 s hT hs)
        · have e : P.T - 1 + 1 = P.T := by omega
          rw [← e] at hs
          exact lift (ih.1 s (P.T - 1) (.inl hs))

/-- A word in DRAM was spilled earlier. -/
theorem spilled (x : Act) (i : Nat) (hx : x ∈ (st P ms i).dram) :
    ∃ j : Nat, ms[j]? = some (SMove.spill x) ∨ ms[j]? = some (SMove.spillSlc x) := by
  induction i with
  | zero => exact absurd hx List.not_mem_nil
  | succ i ih =>
    cases hm : ms[i]? with
    | none => rw [st_succ_none P hm] at hx; exact ih hx
    | some m =>
      rw [st_succ P hm] at hx
      rcases dram_apply P.T _ m _ hx (h.en i m hm) with hx | ⟨_, e | e⟩
      · exact ih hx
      · exact ⟨i, .inl (e ▸ hm)⟩
      · exact ⟨i, .inr (e ▸ hm)⟩

/-- Without a compute or a reload of it, an activation on chip at `k` was there earlier. -/
theorem keep (s t i k : Nat) (hik : i ≤ k) (hx : (s, t + 1) ∈ chip P ms k)
    (hno : ∀ r, i ≤ r → r < k → ms[r]? ≠ some (.comp s t) ∧
      ms[r]? ≠ some (.reload (s, t + 1)) ∧ ms[r]? ≠ some (.reloadSlc (s, t + 1))) :
    (s, t + 1) ∈ chip P ms i := by
  induction k with
  | zero =>
    have : i = 0 := by omega
    exact this ▸ hx
  | succ k ih =>
    by_cases hi : i = k + 1
    · exact hi ▸ hx
    · have hik' : i ≤ k := by omega
      refine ih hik' ?_ (fun r h1 h2 => hno r h1 (Nat.lt_succ_of_lt h2))
      cases hm : ms[k]? with
      | none =>
        unfold chip at hx ⊢
        rwa [st_succ_none P hm] at hx
      | some m =>
        unfold chip at hx ⊢
        rw [st_succ P hm] at hx
        have hn := hno k hik' (Nat.lt_succ_self k)
        rw [hm] at hn
        apply List.mem_append.mpr
        rcases chip_apply P.T _ m s t (List.mem_append.mp hx) (h.en k m hm) with hx | e | e | e
        · exact hx
        · exact absurd (congrArg some e) hn.1
        · exact absurd (congrArg some e) hn.2.1
        · exact absurd (congrArg some e) hn.2.2

end

/-! ### Run indices -/

theorem prefix_foldl (w acc : List Nat) : acc <+: w.foldl runStep acc := by
  induction w generalizing acc with
  | nil => exact List.prefix_refl _
  | cons a w ih =>
    refine List.IsPrefix.trans ?_ (ih (runStep acc a))
    unfold runStep
    split
    · exact List.prefix_refl _
    · exact List.prefix_append _ _

theorem runStep_getLast (acc : List Nat) (a : Nat) : (runStep acc a).getLast? = some a := by
  unfold runStep
  split
  · assumption
  · exact List.getLast?_concat

/-- Runs after the first `i` moves. -/
def pre (L : Nat) (ms : List SMove) (i : Nat) : List Nat := runs (compWord L (ms.take i))

theorem pre_prefix (L : Nat) (ms : List SMove) {i j : Nat} (hij : i ≤ j) :
    pre L ms i <+: pre L ms j := by
  have e : ms.take j = ms.take i ++ (ms.take j).drop i := by
    have := (List.take_append_drop i (ms.take j)).symm
    rwa [List.take_take, Nat.min_eq_left hij] at this
  unfold pre runs compWord
  rw [e, List.filterMap_append, List.foldl_append]
  exact prefix_foldl _ _

theorem pre_full (L : Nat) (ms : List SMove) : pre L ms ms.length = runs (compWord L ms) := by
  unfold pre; rw [List.take_length]

def stepMove (L : Nat) (acc : List Nat) : SMove → List Nat
  | .comp _ t => runStep acc (t % L)
  | _ => acc

theorem pre_succ (L : Nat) {ms : List SMove} {i : Nat} {m : SMove} (h : ms[i]? = some m) :
    pre L ms (i + 1) = stepMove L (pre L ms i) m := by
  unfold pre runs compWord
  rw [List.take_add_one, h, List.filterMap_append, List.foldl_append]
  cases m <;> rfl

/-- Run index of the event at move `j`. -/
def rho (L : Nat) (ms : List SMove) (j : Nat) : Nat := (pre L ms (j + 1)).length - 1

theorem rho_mono (L : Nat) (ms : List SMove) {i j : Nat} (hij : i ≤ j) :
    rho L ms i ≤ rho L ms j := by
  have := (pre_prefix L ms (Nat.succ_le_succ hij)).length_le
  unfold rho; simp only [Nat.succ_eq_add_one] at this; omega

/-- The run word at the run index of a compute event carries its weight letter. -/
theorem rho_spec (L : Nat) {ms : List SMove} {j s t : Nat} (h : ms[j]? = some (.comp s t)) :
    (runs (compWord L ms))[rho L ms j]? = some (t % L) ∧
      rho L ms j < (runs (compWord L ms)).length := by
  have hlast : (pre L ms (j + 1)).getLast? = some (t % L) := by
    rw [pre_succ L h]; exact runStep_getLast _ _
  have hj : j < ms.length := (List.getElem?_eq_some_iff.mp h).1
  have hp : pre L ms (j + 1) <+: runs (compWord L ms) := by
    rw [← pre_full]; exact pre_prefix L ms hj
  rw [List.getLast?_eq_getElem?] at hlast
  have hlt : (pre L ms (j + 1)).length - 1 < (pre L ms (j + 1)).length :=
    (List.getElem?_eq_some_iff.mp hlast).1
  refine ⟨?_, Nat.lt_of_lt_of_le hlt hp.length_le⟩
  obtain ⟨u, hu⟩ := hp
  unfold rho
  rw [← hu, List.getElem?_append_left hlt]
  exact hlast

theorem rho_lt (L : Nat) {ms : List SMove} {i j s t s' t' : Nat}
    (hi : ms[i]? = some (.comp s t)) (hj : ms[j]? = some (.comp s' t')) (hij : i ≤ j)
    (hne : t % L ≠ t' % L) : rho L ms i < rho L ms j := by
  refine Nat.lt_of_le_of_ne (rho_mono L ms hij) (fun e => hne ?_)
  have h1 := (rho_spec L hi).1
  have h2 := (rho_spec L hj).1
  rw [e, h2] at h1
  exact (Option.some.inj h1).symm

/-! ### Traces -/

def isComp (ms : List SMove) (s t j : Nat) : Bool := decide (ms[j]? = some (.comp s t))

/-- Trace of sample `s`, counted backwards from its last step. -/
def back (T : Nat) (ms : List SMove) (s : Nat) : Nat → Nat
  | 0 => lastLt (isComp ms s (T - 1)) ms.length
  | d + 1 => lastLt (isComp ms s (T - 2 - d)) (back T ms s d)

/-- Move position of the traced compute of step `t` of sample `s`. -/
def gev (P : SParams) (ms : List SMove) (s t : Nat) : Nat := back P.T ms s (P.T - 1 - t)

theorem back_spec {P : SParams} {ms : List SMove} (h : Run P ms) {s : Nat} (hs : s < P.S) :
    ∀ d, d < P.T → ms[back P.T ms s d]? = some (.comp s (P.T - 1 - d)) := by
  intro d
  induction d with
  | zero =>
    intro hT
    have hex : ∃ j, j < ms.length ∧ isComp ms s (P.T - 1) j = true := by
      obtain ⟨j, hj, e⟩ := (provenance h ms.length).2 s hT (h.done s hs)
      exact ⟨j, hj, decide_eq_true e⟩
    have := (lastLt_spec _ _ hex).2.1
    clear hex
    exact of_decide_eq_true this
  | succ d ih =>
    intro hd
    have h1 := ih (by omega)
    have he := h.en _ _ h1
    have hx : (s, P.T - 2 - d + 1) ∈ (st P ms (back P.T ms s d)).sram := by
      have e : P.T - 2 - d + 1 = P.T - 1 - d := by omega
      rw [e]; exact he.2.2.1
    have e : P.T - 1 - (d + 1) = P.T - 2 - d := by omega
    have hex : ∃ j, j < back P.T ms s d ∧ isComp ms s (P.T - 2 - d) j = true := by
      obtain ⟨j, hj, e⟩ := (provenance h _).1 s _ (.inl hx)
      exact ⟨j, hj, decide_eq_true e⟩
    rw [e]
    exact of_decide_eq_true (lastLt_spec _ _ hex).2.1

theorem gev_spec {P : SParams} {ms : List SMove} (h : Run P ms) {s t : Nat} (hs : s < P.S)
    (ht : t < P.T) : ms[gev P ms s t]? = some (.comp s t) := by
  have := back_spec h hs (P.T - 1 - t) (by omega)
  have e : P.T - 1 - (P.T - 1 - t) = t := by omega
  rwa [e] at this

/-- Consecutive trace events are ordered, with no other compute of the producer in between. -/
theorem gev_step {P : SParams} {ms : List SMove} (h : Run P ms) {s t : Nat} (hs : s < P.S)
    (ht : t + 1 < P.T) :
    gev P ms s t < gev P ms s (t + 1) ∧
      ∀ r, gev P ms s t < r → r < gev P ms s (t + 1) → ms[r]? ≠ some (.comp s t) := by
  have h1 := gev_spec h hs ht
  have hx : (s, t + 1) ∈ (st P ms (gev P ms s (t + 1))).sram := (h.en _ _ h1).2.2.1
  have e1 : P.T - 1 - t = (P.T - 1 - (t + 1)) + 1 := by omega
  have e2 : P.T - 2 - (P.T - 1 - (t + 1)) = t := by omega
  have hex : ∃ j, j < gev P ms s (t + 1) ∧ isComp ms s t j = true := by
    obtain ⟨j, hj, e⟩ := (provenance h _).1 s _ (.inl hx)
    exact ⟨j, hj, decide_eq_true e⟩
  have e : gev P ms s t = lastLt (isComp ms s t) (gev P ms s (t + 1)) := by
    unfold gev
    rw [e1, back, e2]
  have hl := lastLt_spec _ _ hex
  rw [← e] at hl
  refine ⟨hl.1, fun r h2 h3 hr => ?_⟩
  have := hl.2.2 r h2 h3
  unfold isComp at this
  exact of_decide_eq_false this hr

end Lower
end W1.Spill
