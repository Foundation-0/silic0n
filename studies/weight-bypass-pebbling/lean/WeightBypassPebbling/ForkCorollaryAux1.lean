/-
Lower bound for the fan-out corollary: trace analysis of an arbitrary schedule.
-/
import WeightBypassPebbling.ForkModel

namespace W1.Fork.Aux

open W1.Fork

/-- State after the first `i` moves. -/
def st (Q : FParams) (ms : List FMove) (i : Nat) : FMem :=
  (ms.take i).foldl (FMem.apply Q) FMem.init

def isPre : Wt → Bool
  | .pre _ => true
  | .suf _ => false

def isSuf : Wt → Bool
  | .pre _ => false
  | .suf _ => true

def isLoadP (p : Wt → Bool) : FMove → Bool
  | .load w => p w
  | _ => false

/-- Number of loads of weights satisfying `p` among the first `i` moves. -/
def K (p : Wt → Bool) (ms : List FMove) (i : Nat) : Nat := (ms.take i).countP (isLoadP p)

theorem st_succ (Q : FParams) (ms : List FMove) (i : Nat) :
    st Q ms (i + 1) = (match ms[i]? with
      | some m => (st Q ms i).apply Q m
      | none => st Q ms i) := by
  unfold st
  rw [List.take_add_one, List.foldl_append]
  cases ms[i]? with
  | none => rfl
  | some m => rfl

theorem st_succ_some {Q : FParams} {ms : List FMove} {i : Nat} {m : FMove} (h : ms[i]? = some m) :
    st Q ms (i + 1) = (st Q ms i).apply Q m := by
  rw [st_succ, h]

theorem st_succ_none {Q : FParams} {ms : List FMove} {i : Nat} (h : ms[i]? = none) :
    st Q ms (i + 1) = st Q ms i := by
  rw [st_succ, h]

theorem K_succ (p : Wt → Bool) (ms : List FMove) (i : Nat) :
    K p ms (i + 1) = K p ms i + (ms[i]?).toList.countP (isLoadP p) := by
  unfold K
  rw [List.take_add_one, List.countP_append]

theorem K_mono (p : Wt → Bool) (ms : List FMove) {i j : Nat} (h : i ≤ j) : K p ms i ≤ K p ms j := by
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih =>
    rw [Nat.succ_eq_add_one, K_succ]
    omega

theorem exec_facts {Q : FParams} {σ τ : FMem} {ms : List FMove} (h : Exec Q σ ms τ) :
    τ = ms.foldl (FMem.apply Q) σ ∧ (∀ i m, ms[i]? = some m →
      Enabled Q ((ms.take i).foldl (FMem.apply Q) σ) m) ∧
    (σ.chip.length ≤ Q.N → ∀ i, ((ms.take i).foldl (FMem.apply Q) σ).chip.length ≤ Q.N) := by
  induction h with
  | nil σ =>
    refine ⟨rfl, fun i m hm => ?_, fun h0 i => ?_⟩
    · rw [List.getElem?_nil] at hm; cases hm
    · rw [List.take_nil]; exact h0
  | cons he hf _ ih =>
    refine ⟨ih.1, fun i m hm => ?_, fun h0 i => ?_⟩
    · cases i with
      | zero =>
        rw [List.getElem?_cons_zero] at hm
        cases hm; exact he
      | succ i =>
        rw [List.getElem?_cons_succ] at hm
        exact ih.2.1 i m hm
    · cases i with
      | zero => exact h0
      | succ i => exact ih.2.2 hf i

theorem wt_change {Q : FParams} {ms : List FMove} {p : Wt → Bool} {w : Wt} (hp : p w = true)
    {i j : Nat} (hij : i ≤ j) (hi : (st Q ms i).wt ≠ some w) (hj : (st Q ms j).wt = some w) :
    K p ms i + 1 ≤ K p ms j := by
  induction j with
  | zero =>
    have : i = 0 := by omega
    subst this
    exact absurd hj hi
  | succ j ih =>
    have hij' : i ≤ j := by
      cases Nat.lt_or_ge j i with
      | inl h =>
        have : i = j + 1 := by omega
        subst this
        exact absurd hj hi
      | inr h => exact h
    by_cases hw : (st Q ms j).wt = some w
    · exact Nat.le_trans (ih hij' hw) (K_mono p ms (Nat.le_succ j))
    · have h1 : K p ms i ≤ K p ms j := K_mono p ms hij'
      rw [K_succ]
      cases hm : ms[j]? with
      | none =>
        rw [st_succ_none hm] at hj
        exact absurd hj hw
      | some m =>
        rw [st_succ_some hm] at hj
        cases m with
        | load w' =>
          have : w' = w := Option.some.inj hj
          subst this
          have : [FMove.load w'].countP (isLoadP p) = 1 := by
            rw [List.countP_cons_of_pos (show isLoadP p (.load w') = true from hp)]
            rfl
          rw [Option.toList_some, this]
          omega
        | input => exact absurd hj hw
        | stepPre _ => exact absurd hj hw
        | fork _ => exact absurd hj hw
        | stepSuf _ _ => exact absurd hj hw
        | emit _ => exact absurd hj hw
        | dup _ => exact absurd hj hw
        | drop _ => exact absurd hj hw

/-- The last time an item absent at time `a` appeared on chip before time `i`. -/
theorem birth {Q : FParams} {ms : List FMove} {x : Act} {a i : Nat} (hai : a ≤ i)
    (ha : x ∉ (st Q ms a).chip) (hi : x ∈ (st Q ms i).chip) :
    ∃ j, a ≤ j ∧ j < i ∧ x ∉ (st Q ms j).chip ∧ ∀ k, j < k → k ≤ i → x ∈ (st Q ms k).chip := by
  induction i with
  | zero =>
    have : a = 0 := by omega
    subst this
    exact absurd hi ha
  | succ i ih =>
    have hai' : a ≤ i := by
      cases Nat.lt_or_ge i a with
      | inl h =>
        have : a = i + 1 := by omega
        subst this
        exact absurd hi ha
      | inr h => exact h
    cases decMem x (st Q ms i).chip with
    | isTrue h =>
      obtain ⟨j, h1, h2, h3, h4⟩ := ih hai' h
      refine ⟨j, h1, by omega, h3, fun k hk hk' => ?_⟩
      cases Nat.lt_or_ge i k with
      | inl hik =>
        have : k = i + 1 := by omega
        subst this; exact hi
      | inr hik => exact h4 k hk hik
    | isFalse h =>
      refine ⟨i, hai', by omega, h, fun k hk hk' => ?_⟩
      have : k = i + 1 := by omega
      subst this; exact hi

theorem creation {Q : FParams} {ms : List FMove} {x : Act} {j : Nat}
    (hen : ∀ m, ms[j]? = some m → Enabled Q (st Q ms j) m)
    (h0 : x ∉ (st Q ms j).chip) (h1 : x ∈ (st Q ms (j + 1)).chip) :
    (x = .pre 0 ∧ ms[j]? = some .input) ∨
    (∃ z, x = .pre (z + 1) ∧ ms[j]? = some (.stepPre z)) ∨
    (∃ b, x = .br b 0 ∧ ms[j]? = some (.fork b)) ∨
    (∃ b t, x = .br b (t + 1) ∧ ms[j]? = some (.stepSuf b t)) := by
  cases hm : ms[j]? with
  | none =>
    rw [st_succ_none hm] at h1
    exact absurd h1 h0
  | some m =>
    rw [st_succ_some hm] at h1
    have he := hen m hm
    cases m with
    | load _ => exact absurd h1 h0
    | input =>
      cases List.mem_cons.mp h1 with
      | inl h => exact Or.inl ⟨h, rfl⟩
      | inr h => exact absurd h h0
    | stepPre z =>
      cases List.mem_cons.mp h1 with
      | inl h => exact Or.inr (Or.inl ⟨z, h, rfl⟩)
      | inr h => exact absurd (mem_of_mem_erase' h) h0
    | fork b =>
      cases List.mem_cons.mp h1 with
      | inl h => exact Or.inr (Or.inr (Or.inl ⟨b, h, rfl⟩))
      | inr h => exact absurd (mem_of_mem_erase' h) h0
    | stepSuf b t =>
      cases List.mem_cons.mp h1 with
      | inl h => exact Or.inr (Or.inr (Or.inr ⟨b, t, h, rfl⟩))
      | inr h => exact absurd (mem_of_mem_erase' h) h0
    | emit _ => exact absurd (mem_of_mem_erase' h1) h0
    | dup y =>
      cases List.mem_cons.mp h1 with
      | inl h => exact absurd (h ▸ he) h0
      | inr h => exact absurd h h0
    | drop _ => exact absurd (mem_of_mem_erase' h1) h0

section run

variable {Q : FParams} {ms : List FMove}
  (hen : ∀ i m, ms[i]? = some m → Enabled Q (st Q ms i) m)

include hen

/-- Rebuilding the prefix from a state without prefix items costs `z + 1` prefix loads. -/
theorem pre_chain {a : Nat} (hno : ∀ z, Act.pre z ∉ (st Q ms a).chip)
    (hwa : ∀ z, (st Q ms a).wt ≠ some (.pre z)) (z : Nat) :
    ∀ i, a ≤ i → Act.pre z ∈ (st Q ms i).chip → (st Q ms i).wt = some (.pre z) →
      K isPre ms a + (z + 1) ≤ K isPre ms i := by
  induction z with
  | zero =>
    intro i hai _ hw
    exact wt_change (p := isPre) rfl hai (hwa 0) hw
  | succ z ih =>
    intro i hai hx hw
    obtain ⟨j, h1, h2, h3, h4⟩ := birth hai (hno (z + 1)) hx
    have h5 := h4 (j + 1) (by omega) (by omega)
    rcases creation (hen j) h3 h5 with ⟨h, _⟩ | ⟨z', h, hm⟩ | ⟨_, h, _⟩ | ⟨_, _, h, _⟩
    · injection h with h; omega
    · injection h with h
      have : z = z' := by omega
      subst this
      have he := hen j _ hm
      have h6 := ih j h1 he.2.1 he.2.2
      have h7 : (st Q ms j).wt ≠ some (Wt.pre (z + 1)) := by
        rw [he.2.2]; intro h
        injection h with h; injection h with h; omega
      have h8 := wt_change (p := isPre) rfl (Nat.le_of_lt h2) h7 hw
      omega
    · cases h
    · cases h

theorem pre_cost (hP : 1 ≤ Q.P) {a i : Nat} (hno : ∀ z, Act.pre z ∉ (st Q ms a).chip)
    (hwa : ∀ z, (st Q ms a).wt ≠ some (.pre z)) (hai : a ≤ i)
    (hx : Act.pre Q.P ∈ (st Q ms i).chip) : K isPre ms a + Q.P ≤ K isPre ms i := by
  obtain ⟨j, h1, h2, h3, h4⟩ := birth hai (hno Q.P) hx
  have h5 := h4 (j + 1) (by omega) (by omega)
  rcases creation (hen j) h3 h5 with ⟨h, _⟩ | ⟨z, h, hm⟩ | ⟨_, h, _⟩ | ⟨_, _, h, _⟩
  · injection h with h; omega
  · injection h with h
    have he := hen j _ hm
    have h6 := pre_chain hen hno hwa z j h1 he.2.1 he.2.2
    have h7 := K_mono isPre ms (Nat.le_of_lt h2)
    omega
  · cases h
  · cases h

/-- Backward trace of one branch item. -/
theorem br_trace (hL : 2 ≤ Q.L) (b t : Nat) :
    ∀ i, Act.br b t ∈ (st Q ms i).chip → (st Q ms i).wt = some (.suf (t % Q.L)) →
      ∃ f s, ms[f]? = some (.fork b) ∧
        (∀ j, f < j → j ≤ i → ∃ u, Act.br b u ∈ (st Q ms j).chip) ∧
        f < s ∧ s ≤ i ∧ (st Q ms s).wt = some (.suf 0) ∧ K isSuf ms s + t ≤ K isSuf ms i := by
  have h00 : ∀ u, Act.br b u ∉ (st Q ms 0).chip := fun u => List.not_mem_nil
  induction t with
  | zero =>
    intro i hx hw
    obtain ⟨j, _, h2, h3, h4⟩ := birth (Nat.zero_le i) (h00 0) hx
    have h5 := h4 (j + 1) (by omega) (by omega)
    rcases creation (hen j) h3 h5 with ⟨h, _⟩ | ⟨_, h, _⟩ | ⟨b', h, hm⟩ | ⟨_, _, h, _⟩
    · cases h
    · cases h
    · injection h with h
      subst h
      rw [Nat.zero_mod] at hw
      exact ⟨j, i, hm, fun k hk hk' => ⟨0, h4 k hk hk'⟩, h2, Nat.le_refl _, hw, Nat.le_refl _⟩
    · injection h with _ h; exact absurd h (Nat.succ_ne_zero _).symm
  | succ t ih =>
    intro i hx hw
    obtain ⟨j, _, h2, h3, h4⟩ := birth (Nat.zero_le i) (h00 (t + 1)) hx
    have h5 := h4 (j + 1) (by omega) (by omega)
    rcases creation (hen j) h3 h5 with ⟨h, _⟩ | ⟨_, h, _⟩ | ⟨_, h, _⟩ | ⟨b', t', h, hm⟩
    · cases h
    · cases h
    · injection h with _ h; exact absurd h (Nat.succ_ne_zero _)
    · injection h with hb ht
      subst hb
      have : t = t' := by omega
      subst this
      have he := hen j _ hm
      obtain ⟨f, s, c1, c2, c3, c4, c5, c6⟩ := ih j he.2.2.1 he.2.2.2
      have hne : (st Q ms j).wt ≠ some (.suf ((t + 1) % Q.L)) := by
        rw [he.2.2.2]; intro h
        injection h with h; injection h with h
        have hr := Nat.mod_lt t (show 0 < Q.L by omega)
        have h1 : 1 % Q.L = 1 := Nat.mod_eq_of_lt (by omega)
        rw [Nat.add_mod, h1] at h
        cases Nat.lt_or_ge (t % Q.L + 1) Q.L with
        | inl hlt => rw [Nat.mod_eq_of_lt hlt] at h; omega
        | inr hge =>
          have : t % Q.L + 1 = Q.L := by omega
          rw [this, Nat.mod_self] at h; omega
      have h8 := wt_change (p := isSuf) rfl (Nat.le_of_lt h2) hne hw
      refine ⟨f, s, c1, fun k hk hk' => ?_, c3, by omega, c5, by omega⟩
      cases Nat.lt_or_ge j k with
      | inl hjk => exact ⟨_, h4 k hjk hk'⟩
      | inr hjk => exact c2 k hk hjk

end run

structure Info where
  b : Nat
  f : Nat
  s : Nat
  e : Nat

/-- Facts about the trace of one branch. -/
structure Good (Q : FParams) (ms : List FMove) (d : Info) : Prop where
  fs : d.f < d.s
  se : d.s ≤ d.e
  fork : Act.pre Q.P ∈ (st Q ms d.f).chip
  isFork : ms[d.f]? = some (.fork d.b)
  isLast : ms[d.e]? = some (.stepSuf d.b (Q.T - 1))
  wts : (st Q ms d.s).wt = some (.suf 0)
  wte : (st Q ms d.e).wt = some (.suf (Q.L - 1))
  len : K isSuf ms d.s + Q.T ≤ K isSuf ms d.e + 1
  occ : ∀ j, d.f < j → j ≤ d.e → ∃ u, Act.br d.b u ∈ (st Q ms j).chip

theorem out_emit {Q : FParams} {ms : List FMove}
    (hen : ∀ i m, ms[i]? = some m → Enabled Q (st Q ms i) m) (b i : Nat)
    (h : b ∈ (st Q ms i).out) : ∃ j, Act.br b Q.T ∈ (st Q ms j).chip := by
  induction i with
  | zero => exact absurd h List.not_mem_nil
  | succ i ih =>
    cases hm : ms[i]? with
    | none => rw [st_succ_none hm] at h; exact ih h
    | some m =>
      rw [st_succ_some hm] at h
      cases m with
      | emit b' =>
        cases List.mem_cons.mp h with
        | inl h' => subst h'; exact ⟨i, hen i _ hm⟩
        | inr h' => exact ih h'
      | load _ => exact ih h
      | input => exact ih h
      | stepPre _ => exact ih h
      | fork _ => exact ih h
      | stepSuf _ _ => exact ih h
      | dup _ => exact ih h
      | drop _ => exact ih h

theorem occupy (l : List Nat) (hl : l.Nodup) (chip : List Act)
    (h : ∀ b, b ∈ l → ∃ u, Act.br b u ∈ chip) :
    ∃ w : List Act, w.length = l.length ∧ w.Nodup ∧ (∀ x, x ∈ w → x ∈ chip) ∧
      (∀ x, x ∈ w → ∃ b u, b ∈ l ∧ x = Act.br b u) := by
  induction l with
  | nil =>
    exact ⟨[], rfl, List.Pairwise.nil, fun x hx => absurd hx List.not_mem_nil,
      fun x hx => absurd hx List.not_mem_nil⟩
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    obtain ⟨w, h1, h2, h3, h4⟩ := ih hc.2 (fun b hb => h b (List.mem_cons_of_mem _ hb))
    obtain ⟨u, hu⟩ := h a List.mem_cons_self
    refine ⟨Act.br a u :: w, by rw [List.length_cons, List.length_cons, h1],
      List.nodup_cons.mpr ⟨fun hm => ?_, h2⟩, fun x hx => ?_, fun x hx => ?_⟩
    · obtain ⟨b, u', hb, he⟩ := h4 _ hm
      injection he with he _
      exact hc.1 (he ▸ hb)
    · cases List.mem_cons.mp hx with
      | inl h => rw [h]; exact hu
      | inr h => exact h3 x h
    · cases List.mem_cons.mp hx with
      | inl h => exact ⟨a, u, List.mem_cons_self, h⟩
      | inr h =>
        obtain ⟨b, u', hb, he⟩ := h4 x h
        exact ⟨b, u', List.mem_cons_of_mem _ hb, he⟩

theorem occ_bound (l : List Nat) (hl : l.Nodup) (chip : List Act) (N : Nat) (hc : chip.length ≤ N)
    (h : ∀ b, b ∈ l → ∃ u, Act.br b u ∈ chip) :
    l.length ≤ N ∧ ∀ x, x ∈ chip → (∀ b u, b ∈ l → x ≠ Act.br b u) → l.length + 1 ≤ N := by
  obtain ⟨w, h1, h2, h3, h4⟩ := occupy l hl chip h
  refine ⟨?_, fun x hx hne => ?_⟩
  · have := length_le_of_nodup_subset h2 h3
    omega
  · have hnd : (x :: w).Nodup := List.nodup_cons.mpr ⟨fun hm => by
      obtain ⟨b, u, hb, he⟩ := h4 x hm
      exact hne b u hb he, h2⟩
    have := length_le_of_nodup_subset (m := chip) hnd (fun y hy => by
      cases List.mem_cons.mp hy with
      | inl h => rw [h]; exact hx
      | inr h => exact h3 y h)
    rw [List.length_cons] at this
    omega

theorem exists_min_e (D : List Info) (h : D ≠ []) : ∃ m, m ∈ D ∧ ∀ d, d ∈ D → m.e ≤ d.e := by
  induction D with
  | nil => exact absurd rfl h
  | cons a D ih =>
    cases D with
    | nil =>
      refine ⟨a, List.mem_cons_self, fun d hd => ?_⟩
      cases List.mem_cons.mp hd with
      | inl h => rw [h]; exact Nat.le_refl _
      | inr h => exact absurd h List.not_mem_nil
    | cons a' D =>
      obtain ⟨m, hm, hmin⟩ := ih (List.cons_ne_nil _ _)
      cases Nat.lt_or_ge a.e m.e with
      | inl hlt =>
        refine ⟨a, List.mem_cons_self, fun d hd => ?_⟩
        cases List.mem_cons.mp hd with
        | inl h => rw [h]; exact Nat.le_refl _
        | inr h => have := hmin d h; omega
      | inr hge =>
        refine ⟨m, List.mem_cons_of_mem _ hm, fun d hd => ?_⟩
        cases List.mem_cons.mp hd with
        | inl h => rw [h]; exact hge
        | inr h => exact hmin d h

theorem filter_split (p : Info → Bool) (D : List Info) :
    D.length = (D.filter p).length + (D.filter fun d => !p d).length := by
  induction D with
  | nil => rfl
  | cons a D ih =>
    cases h : p a with
    | true =>
      rw [List.filter_cons_of_pos h, List.filter_cons_of_neg (by rw [h]; decide),
        List.length_cons, List.length_cons]
      omega
    | false =>
      rw [List.filter_cons_of_neg (by rw [h]; decide), List.filter_cons_of_pos (by rw [h]; rfl),
        List.length_cons, List.length_cons]
      omega

theorem inj_of_nodup_map (D : List Info) (h : (D.map Info.b).Nodup) :
    ∀ x, x ∈ D → ∀ y, y ∈ D → x.b = y.b → x = y := by
  induction D with
  | nil => exact fun x hx => absurd hx List.not_mem_nil
  | cons z D ih =>
    rw [List.map_cons] at h
    have hc := List.nodup_cons.mp h
    intro x hx y hy hxy
    cases List.mem_cons.mp hx with
    | inl ex =>
      cases List.mem_cons.mp hy with
      | inl ey => rw [ex, ey]
      | inr ey => exact absurd (List.mem_map.mpr ⟨y, ey, by rw [← hxy, ex]⟩) hc.1
    | inr ex =>
      cases List.mem_cons.mp hy with
      | inl ey => exact absurd (List.mem_map.mpr ⟨x, ex, by rw [hxy, ey]⟩) hc.1
      | inr ey => exact ih hc.2 x ex y ey hxy

/-- Greedy grouping: `q` time-disjoint groups, `c` of which may be charged a prefix rebuild. -/
theorem grouping {Q : FParams} {ms : List FMove}
    (hen : ∀ i m, ms[i]? = some m → Enabled Q (st Q ms i) m)
    (hcap : ∀ i, (st Q ms i).chip.length ≤ Q.N)
    (hP : 1 ≤ Q.P) (hL : 2 ≤ Q.L) (hN : 1 ≤ Q.N) (D : List Info) :
    (D.map Info.b).Nodup → (∀ d, d ∈ D → Good Q ms d) →
    ∀ a a', (∀ d, d ∈ D → K isSuf ms a + 1 ≤ K isSuf ms d.s) →
      (∀ z, Act.pre z ∉ (st Q ms a').chip) → (∀ z, (st Q ms a').wt ≠ some (.pre z)) →
      (∀ d, d ∈ D → a' ≤ d.f) →
      ∃ q c, q ≤ D.length ∧ c ≤ q ∧ D.length ≤ q * (Q.N - 1) + c ∧
        K isSuf ms a + Q.T * q ≤ K isSuf ms ms.length ∧
        K isPre ms a' + Q.P * c ≤ K isPre ms ms.length := by
  have hKn : ∀ p i, K p ms i ≤ K p ms ms.length := by
    intro p i
    unfold K
    rw [List.take_length]
    exact (List.take_sublist i ms).countP_le
  induction hn : D.length using Nat.strongRecOn generalizing D with
  | ind n ih =>
    intro hnd hg a a' hs hno hwa hf
    by_cases hD : D = []
    · subst hD
      rw [List.length_nil] at hn
      refine ⟨0, 0, by omega, Nat.le_refl _, by omega, ?_, ?_⟩
      · rw [Nat.mul_zero]; exact hKn _ _
      · rw [Nat.mul_zero]; exact hKn _ _
    · obtain ⟨m, hm, hmin⟩ := exists_min_e D hD
      obtain ⟨G, hG⟩ : ∃ G, G = D.filter fun d => decide (d.s ≤ m.e) := ⟨_, rfl⟩
      obtain ⟨E, hE⟩ : ∃ E, E = D.filter fun d => !decide (d.s ≤ m.e) := ⟨_, rfl⟩
      have hlen : D.length = G.length + E.length := by
        rw [hG, hE]; exact filter_split _ D
      have hmG : m ∈ G := by
        rw [hG]
        exact List.mem_filter.mpr ⟨hm, decide_eq_true (hg m hm).se⟩
      have hGpos : 0 < G.length := List.length_pos_of_mem hmG
      have hGsub : ∀ d, d ∈ G → d ∈ D ∧ d.s ≤ m.e := by
        intro d hd
        rw [hG] at hd
        have h := List.mem_filter.mp hd
        exact ⟨h.1, of_decide_eq_true h.2⟩
      have hEsub : ∀ d, d ∈ E → d ∈ D ∧ m.e < d.s := by
        intro d hd
        rw [hE] at hd
        have h := List.mem_filter.mp hd
        refine ⟨h.1, ?_⟩
        have h2 := h.2
        cases Nat.lt_or_ge m.e d.s with
        | inl h => exact h
        | inr h => rw [decide_eq_true h] at h2; cases h2
      have hGnd : (G.map Info.b).Nodup := by
        rw [hG]
        exact List.Pairwise.sublist (List.filter_sublist.map Info.b) hnd
      have hEnd : (E.map Info.b).Nodup := by
        rw [hE]
        exact List.Pairwise.sublist (List.filter_sublist.map Info.b) hnd
      have hGocc : ∀ b, b ∈ G.map Info.b → ∃ u, Act.br b u ∈ (st Q ms m.e).chip := by
        intro b hb
        obtain ⟨d, hd, he⟩ := List.mem_map.mp hb
        have h1 := hGsub d hd
        have h2 := hg d h1.1
        rw [← he]
        exact h2.occ m.e (Nat.lt_of_lt_of_le h2.fs h1.2) (hmin d h1.1)
      have hbound := occ_bound _ hGnd _ Q.N (hcap m.e) hGocc
      rw [List.length_map] at hbound
      have hmg := hg m hm
      have hsE : ∀ d, d ∈ E → K isSuf ms m.e + 1 ≤ K isSuf ms d.s := by
        intro d hd
        have h1 := hEsub d hd
        refine wt_change (p := isSuf) rfl (Nat.le_of_lt h1.2) ?_ (hg d h1.1).wts
        rw [hmg.wte]
        intro h
        injection h with h; injection h with h; omega
      have hsm : K isSuf ms a + Q.T ≤ K isSuf ms m.e := by
        have h1 := hs m hm
        have h2 := hmg.len
        omega
      have hElt : E.length < n := by omega
      have hgE : ∀ d, d ∈ E → Good Q ms d := fun d hd => hg d (hEsub d hd).1
      cases Nat.lt_or_ge G.length Q.N with
      | inl hshort =>
        obtain ⟨q, c, h1, h2, h3, h4, h5⟩ := ih E.length hElt E rfl hEnd hgE m.e a' hsE hno hwa
          (fun d hd => hf d (hEsub d hd).1)
        refine ⟨q + 1, c, by omega, by omega, ?_, ?_, h5⟩
        · rw [Nat.succ_mul]; omega
        · rw [Nat.mul_succ]; omega
      | inr hfull =>
        have hno' : ∀ z, Act.pre z ∉ (st Q ms m.e).chip := by
          intro z hz
          have := hbound.2 _ hz (fun b u _ h => by cases h)
          omega
        have hwa' : ∀ z, (st Q ms m.e).wt ≠ some (.pre z) := by
          intro z
          rw [hmg.wte]
          intro h
          injection h with h; cases h
        have hfE : ∀ d, d ∈ E → m.e ≤ d.f := by
          intro d hd
          have h1 := hEsub d hd
          have h2 := hg d h1.1
          cases Nat.lt_or_ge d.f m.e with
          | inr h => exact h
          | inl h =>
            have hocc := h2.occ m.e h (hmin d h1.1)
            obtain ⟨u, hu⟩ := hocc
            have hne : ∀ b u', b ∈ G.map Info.b → Act.br d.b u ≠ Act.br b u' := by
              intro b u' hb h
              injection h with h _
              obtain ⟨d', hd', he'⟩ := List.mem_map.mp hb
              have h3 := hGsub d' hd'
              have : d' = d := inj_of_nodup_map D hnd d' h3.1 d h1.1 (he'.trans h.symm)
              subst this
              omega
            have := hbound.2 _ hu hne
            omega
        obtain ⟨q, c, h1, h2, h3, h4, h5⟩ := ih E.length hElt E rfl hEnd hgE m.e m.e hsE hno' hwa' hfE
        have hpre : K isPre ms a' + Q.P ≤ K isPre ms m.e := by
          have h6 := pre_cost hen hP hno hwa (hf m hm) hmg.fork
          have h7 := K_mono isPre ms (show m.f ≤ m.e from Nat.le_trans (Nat.le_of_lt hmg.fs) hmg.se)
          omega
        refine ⟨q + 1, c + 1, by omega, by omega, ?_, ?_, ?_⟩
        · rw [Nat.succ_mul]; omega
        · rw [Nat.mul_succ]; omega
        · rw [Nat.mul_succ]; omega

theorem loads_split (ms : List FMove) : loads ms = K isSuf ms ms.length + K isPre ms ms.length := by
  unfold K loads
  rw [List.take_length]
  induction ms with
  | nil => rfl
  | cons m ms ih =>
    rw [List.countP_cons, List.countP_cons, List.countP_cons, ih]
    have : (if FMove.isLoad m = true then 1 else 0) =
        (if isLoadP isSuf m = true then 1 else 0) + (if isLoadP isPre m = true then 1 else 0) := by
      cases m with
      | load w => cases w <;> rfl
      | input => rfl
      | stepPre _ => rfl
      | fork _ => rfl
      | stepSuf _ _ => rfl
      | emit _ => rfl
      | dup _ => rfl
      | drop _ => rfl
    omega

theorem infos {Q : FParams} {ms : List FMove} (l : List Nat)
    (h : ∀ b, b ∈ l → ∃ d, d.b = b ∧ Good Q ms d) :
    ∃ D : List Info, D.map Info.b = l ∧ ∀ d, d ∈ D → Good Q ms d := by
  induction l with
  | nil => exact ⟨[], rfl, fun d hd => absurd hd List.not_mem_nil⟩
  | cons a l ih =>
    obtain ⟨D, h1, h2⟩ := ih (fun b hb => h b (List.mem_cons_of_mem _ hb))
    obtain ⟨d, hd, hg⟩ := h a List.mem_cons_self
    refine ⟨d :: D, by rw [List.map_cons, h1, hd], fun x hx => ?_⟩
    cases List.mem_cons.mp hx with
    | inl h => rw [h]; exact hg
    | inr h => exact h2 x h

theorem lower {Q : FParams} (hP : 1 ≤ Q.P) (hL : 2 ≤ Q.L) (hR : 1 ≤ Q.R) (hB : 1 ≤ Q.B)
    (hN : 1 ≤ Q.N) {ms : List FMove} (h : Schedule Q ms) :
    ∃ q, q ≤ Q.B ∧ Q.B ≤ q * Q.N ∧ groupCost Q q ≤ loads ms := by
  obtain ⟨τ, hex, hcomp⟩ := h
  have hfacts := exec_facts hex
  have hen : ∀ i m, ms[i]? = some m → Enabled Q (st Q ms i) m := hfacts.2.1
  have hcap : ∀ i, (st Q ms i).chip.length ≤ Q.N := hfacts.2.2 (Nat.zero_le _)
  have hτ : τ = st Q ms ms.length := by
    unfold st; rw [List.take_length]; exact hfacts.1
  have hT : 1 ≤ Q.T := Nat.mul_pos (by omega) hR
  have hTmod : (Q.T - 1) % Q.L = Q.L - 1 := by
    have h1 : Q.T - 1 = Q.L * (Q.R - 1) + (Q.L - 1) := by
      unfold FParams.T
      obtain ⟨r, hr⟩ : ∃ r, Q.R = r + 1 := ⟨Q.R - 1, by omega⟩
      rw [hr, Nat.mul_succ, Nat.add_sub_cancel]
      omega
    rw [h1, Nat.mul_add_mod, Nat.mod_eq_of_lt (by omega)]
  have hinfo : ∀ b, b ∈ List.range Q.B → ∃ d, d.b = b ∧ Good Q ms d := by
    intro b hb
    have hbB := List.mem_range.mp hb
    have hout := hcomp b hbB
    rw [hτ] at hout
    obtain ⟨i, hi⟩ := out_emit hen b _ hout
    obtain ⟨j, _, h2, h3, h4⟩ := birth (Nat.zero_le i)
      (show Act.br b Q.T ∉ (st Q ms 0).chip from List.not_mem_nil) hi
    have h5 := h4 (j + 1) (by omega) (by omega)
    rcases creation (hen j) h3 h5 with ⟨h, _⟩ | ⟨_, h, _⟩ | ⟨_, h, _⟩ | ⟨b', t', h, hm⟩
    · cases h
    · cases h
    · injection h with _ h; exact absurd (show Q.T = 0 from h) (Nat.ne_of_gt hT)
    · injection h with hb ht
      subst hb
      have : t' = Q.T - 1 := by omega
      subst this
      have he := hen j _ hm
      obtain ⟨f, s, c1, c2, c3, c4, c5, c6⟩ := br_trace hen hL b (Q.T - 1) j he.2.2.1 he.2.2.2
      refine ⟨⟨b, f, s, j⟩, rfl, ?_⟩
      refine ⟨c3, c4, (hen f _ c1).2, c1, hm, c5, ?_, ?_, c2⟩
      · rw [← hTmod]; exact he.2.2.2
      · show K isSuf ms s + Q.T ≤ K isSuf ms j + 1
        omega
  obtain ⟨D, hD, hg⟩ := infos _ hinfo
  have hDlen : D.length = Q.B := by
    have := congrArg List.length hD
    rwa [List.length_map, List.length_range] at this
  have h0no : ∀ z, Act.pre z ∉ (st Q ms 0).chip := fun _ => List.not_mem_nil
  have h0wt : ∀ w, (st Q ms 0).wt ≠ some w := fun _ h => by cases h
  obtain ⟨q, c, h1, h2, h3, h4, h5⟩ := grouping hen hcap hP hL hN D
    (hD ▸ nodup_range' _) hg 0 0
    (fun d hd => wt_change (p := isSuf) rfl (Nat.zero_le _) (h0wt _) (hg d hd).wts)
    h0no (fun _ => h0wt _) (fun _ _ => Nat.zero_le _)
  have hPany : Q.P ≤ K isPre ms ms.length := by
    have hne : D ≠ [] := by
      intro h; rw [h, List.length_nil] at hDlen; omega
    obtain ⟨d, hd, _⟩ := exists_min_e D hne
    have h6 := pre_cost hen hP h0no (fun _ => h0wt _) (Nat.zero_le d.f) (hg d hd).fork
    have h7 : K isPre ms d.f ≤ K isPre ms ms.length := by
      unfold K
      rw [List.take_length]
      exact (List.take_sublist _ ms).countP_le
    omega
  refine ⟨q, by omega, ?_, ?_⟩
  · have : q * (Q.N - 1) + q = q * Q.N := by
      rw [← Nat.mul_succ]; congr 1; omega
    omega
  · have k0 : ∀ p, K p ms 0 = 0 := fun _ => rfl
    rw [k0] at h4 h5
    rw [loads_split]
    unfold groupCost
    have hmax : Q.P * max 1 (Q.B - q * (Q.N - 1)) ≤ K isPre ms ms.length := by
      cases Nat.lt_or_ge (Q.B - q * (Q.N - 1)) 2 with
      | inl hlt =>
        have : max 1 (Q.B - q * (Q.N - 1)) = 1 := by omega
        rw [this, Nat.mul_one]; exact hPany
      | inr hge =>
        have h6 : max 1 (Q.B - q * (Q.N - 1)) ≤ c := by omega
        have h7 := Nat.mul_le_mul_left Q.P h6
        omega
    omega

end W1.Fork.Aux
