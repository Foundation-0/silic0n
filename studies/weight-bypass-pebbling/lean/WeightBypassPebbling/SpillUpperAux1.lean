/-
Pooled view of the spill model and the block schedule used for every attainment result.
SRAM and SLC activation slots are treated as one pool of `N = k + p` slots.
-/
import WeightBypassPebbling.SpillModel

namespace W1.Spill.Upper

/-- Merged state: one on-chip pool. -/
structure Pool where
  chip : List Act
  dram : List Act
  wt : Option Nat
  out : List Nat

/-- The tiered state `σ` realises the pooled state `c`. -/
def Sim (P : SParams) (c : Pool) (σ : SMem) : Prop :=
  σ.dram = c.dram ∧ σ.wt = c.wt ∧ σ.out = c.out ∧ (σ.sram ++ σ.slc).Perm c.chip ∧ Fits P σ

/-- From any realisation of `c` some moves reach a state satisfying `Q`, with at most `l`
loads, exactly `w` writes and exactly `r` reads. -/
def Reach (P : SParams) (c : Pool) (Q : Pool → Prop) (l w r : Nat) : Prop :=
  ∀ σ, Sim P c σ → ∃ ms τ c', Exec P σ ms τ ∧ Sim P c' τ ∧ Q c' ∧
    loads ms ≤ l ∧ writes ms = w ∧ reads ms = r

theorem exec_append {P : SParams} {σ τ υ : SMem} {a b : List SMove}
    (h1 : Exec P σ a τ) (h2 : Exec P τ b υ) : Exec P σ (a ++ b) υ := by
  induction h1 with
  | nil => exact h2
  | cons he hf _ ih => exact .cons he hf (ih h2)

theorem loads_append (a b : List SMove) : loads (a ++ b) = loads a + loads b :=
  List.countP_append
theorem writes_append (a b : List SMove) : writes (a ++ b) = writes a + writes b :=
  List.countP_append
theorem reads_append (a b : List SMove) : reads (a ++ b) = reads a + reads b :=
  List.countP_append

theorem Reach.done {P : SParams} {c : Pool} {Q : Pool → Prop} (h : Q c) : Reach P c Q 0 0 0 :=
  fun σ hs => ⟨[], σ, c, .nil σ, hs, h, Nat.le_refl 0, rfl, rfl⟩

theorem Reach.trans {P : SParams} {c : Pool} {Q Q' : Pool → Prop} {l w r l' w' r' : Nat}
    (h : Reach P c Q l w r) (h' : ∀ c', Q c' → Reach P c' Q' l' w' r') :
    Reach P c Q' (l + l') (w + w') (r + r') := by
  intro σ hs
  obtain ⟨m1, τ1, c1, e1, s1, q1, a1, b1, d1⟩ := h σ hs
  obtain ⟨m2, τ2, c2, e2, s2, q2, a2, b2, d2⟩ := h' c1 q1 τ1 s1
  refine ⟨m1 ++ m2, τ2, c2, exec_append e1 e2, s2, q2, ?_, ?_, ?_⟩
  · rw [loads_append]; omega
  · rw [writes_append]; omega
  · rw [reads_append]; omega

theorem Reach.weaken {P : SParams} {c : Pool} {Q : Pool → Prop} {l w r l' w' r' : Nat}
    (h : Reach P c Q l w r) (hl : l ≤ l') (hw : w = w') (hr : r = r') :
    Reach P c Q l' w' r' := by
  intro σ hs
  obtain ⟨m, τ, c1, e, s, q, a, b, d⟩ := h σ hs
  exact ⟨m, τ, c1, e, s, q, Nat.le_trans a hl, hw ▸ b, hr ▸ d⟩

theorem Reach.mono {P : SParams} {c : Pool} {Q Q' : Pool → Prop} {l w r : Nat}
    (h : Reach P c Q l w r) (hq : ∀ c', Q c' → Q' c') : Reach P c Q' l w r := by
  intro σ hs
  obtain ⟨m, τ, c1, e, s, q, a, b, d⟩ := h σ hs
  exact ⟨m, τ, c1, e, s, hq _ q, a, b, d⟩

theorem Reach.perm {P : SParams} {a b d : List Act} {wt : Option Nat} {o : List Nat}
    {Q : Pool → Prop} {l w r : Nat} (hp : a.Perm b) (h : Reach P ⟨b, d, wt, o⟩ Q l w r) :
    Reach P ⟨a, d, wt, o⟩ Q l w r := by
  intro σ hs
  exact h σ ⟨hs.1, hs.2.1, hs.2.2.1, hs.2.2.2.1.trans hp, hs.2.2.2.2⟩

theorem Reach.permOut {P : SParams} {c : Pool} {a b d : List Act} {wt : Option Nat}
    {o : List Nat} {l w r : Nat} (h : Reach P c (fun c' => c' = ⟨a, d, wt, o⟩) l w r)
    (hp : a.Perm b) : Reach P c (fun c' => c' = ⟨b, d, wt, o⟩) l w r := by
  intro σ hs
  obtain ⟨m, τ, c1, e, s, q, x, y, z⟩ := h σ hs
  subst q
  exact ⟨m, τ, ⟨b, d, wt, o⟩, e, ⟨s.1, s.2.1, s.2.2.1, s.2.2.2.1.trans hp, s.2.2.2.2⟩, rfl, x, y, z⟩

/-! ### Primitive operations -/

/-- Stated generically so that the lawfulness instance comes from decidable equality. -/
theorem erase_head {α : Type} [DecidableEq α] (a : α) (l : List α) : (a :: l).erase a = l :=
  List.erase_cons_head a l

/-- Bring a pooled item into SRAM for free. -/
theorem bring {P : SParams} (hk : 1 ≤ P.k) {c : Pool} {σ : SMem} (hs : Sim P c σ) {x : Act}
    (hx : x ∈ c.chip) : ∃ ms τ, Exec P σ ms τ ∧ Sim P c τ ∧ x ∈ τ.sram ∧
      loads ms = 0 ∧ writes ms = 0 ∧ reads ms = 0 := by
  obtain ⟨h1, h2, h3, h4, h5⟩ := hs
  have := decMem x σ.sram
  by_cases hm : x ∈ σ.sram
  · exact ⟨[], σ, .nil σ, ⟨h1, h2, h3, h4, h5⟩, hm, rfl, rfl, rfl⟩
  have hx' : x ∈ σ.slc := by
    cases List.mem_append.mp (h4.mem_iff.mpr hx) with
    | inl h => exact absurd h hm
    | inr h => exact h
  have hlen := erase_len hx'
  have hslc := perm_cons_erase' hx'
  by_cases hr : σ.sram.length < P.k
  · have hf : Fits P (σ.apply P.T (.fetch x)) := by
      refine ⟨?_, ?_⟩
      · show (x :: σ.sram).length ≤ P.k
        rw [List.length_cons]; omega
      · show (σ.slc.erase x).length ≤ P.p
        have := h5.2; omega
    refine ⟨[.fetch x], _, .cons (m := .fetch x) hx' hf (.nil _), ⟨h1, h2, h3, ?_, hf⟩,
      List.mem_cons_self, rfl, rfl, rfl⟩
    show (x :: σ.sram ++ σ.slc.erase x).Perm c.chip
    exact ((List.perm_middle.trans (List.Perm.refl _)).symm.trans
      (List.Perm.append_left σ.sram hslc.symm)).trans h4
  · cases hsr : σ.sram with
    | nil => rw [hsr] at hr; exact absurd hk hr
    | cons y rest =>
      have hy : y ∈ σ.sram := by rw [hsr]; exact List.mem_cons_self
      have hylen := erase_len hy
      have he : Enabled P σ (.swap y x) := ⟨hy, hx'⟩
      have hf : Fits P (σ.apply P.T (.swap y x)) := by
        refine ⟨?_, ?_⟩
        · show (x :: σ.sram.erase y).length ≤ P.k
          have := h5.1; rw [List.length_cons]; omega
        · show (y :: σ.slc.erase x).length ≤ P.p
          have := h5.2; rw [List.length_cons]; omega
      refine ⟨[.swap y x], _, .cons (m := (.swap y x)) he hf (.nil _), ⟨h1, h2, h3, ?_, hf⟩,
        List.mem_cons_self, rfl, rfl, rfl⟩
      show (x :: σ.sram.erase y ++ y :: σ.slc.erase x).Perm c.chip
      have e : σ.sram.erase y = rest := by rw [hsr]; exact erase_head y rest
      rw [e]
      refine List.Perm.trans ?_ h4
      rw [hsr]
      show (x :: (rest ++ y :: σ.slc.erase x)).Perm (y :: (rest ++ σ.slc))
      refine (List.Perm.cons x List.perm_middle).trans ((List.Perm.swap y x _).trans
        (List.Perm.cons y ?_))
      exact List.perm_middle.symm.trans (List.Perm.append_left rest hslc.symm)

/-- Free an SRAM slot while the pool has room. -/
theorem room {P : SParams} (hk : 1 ≤ P.k) {c : Pool} {σ : SMem} (hs : Sim P c σ)
    (hc : c.chip.length < P.N) : ∃ ms τ, Exec P σ ms τ ∧ Sim P c τ ∧ τ.sram.length < P.k ∧
      loads ms = 0 ∧ writes ms = 0 ∧ reads ms = 0 := by
  obtain ⟨h1, h2, h3, h4, h5⟩ := hs
  by_cases hr : σ.sram.length < P.k
  · exact ⟨[], σ, .nil σ, ⟨h1, h2, h3, h4, h5⟩, hr, rfl, rfl, rfl⟩
  have hl := h4.length_eq
  rw [List.length_append] at hl
  unfold SParams.N at hc
  cases hsr : σ.sram with
  | nil => rw [hsr] at hr; exact absurd hk hr
  | cons y rest =>
    have hy : y ∈ σ.sram := by rw [hsr]; exact List.mem_cons_self
    have hylen := erase_len hy
    have he : Enabled P σ (.park y) := hy
    have hf : Fits P (σ.apply P.T (.park y)) := by
      refine ⟨?_, ?_⟩
      · show (σ.sram.erase y).length ≤ P.k
        have := h5.1; omega
      · show (y :: σ.slc).length ≤ P.p
        have := h5.1; rw [List.length_cons]; omega
    refine ⟨[.park y], _, .cons (m := (.park y)) he hf (.nil _), ⟨h1, h2, h3, ?_, hf⟩, ?_, rfl, rfl, rfl⟩
    · show (σ.sram.erase y ++ y :: σ.slc).Perm c.chip
      refine List.perm_middle.trans (List.Perm.trans ?_ h4)
      exact List.Perm.append_right σ.slc (perm_cons_erase' hy).symm
    · show (σ.sram.erase y).length < P.k
      have := h5.1; omega

theorem rLoad {P : SParams} {c d : List Act} {wt : Option Nat} {o : List Nat} {j : Nat}
    (hj : j < P.L) : Reach P ⟨c, d, wt, o⟩ (fun c' => c' = ⟨c, d, some j, o⟩) 1 0 0 := by
  intro σ hs
  obtain ⟨h1, _, h3, h4, h5⟩ := hs
  have hf : Fits P (σ.apply P.T (.load j)) := h5
  exact ⟨[.load j], _, ⟨c, d, some j, o⟩, .cons (m := .load j) hj hf (.nil _), ⟨h1, rfl, h3, h4, h5⟩, rfl,
    Nat.le_refl 1, rfl, rfl⟩

theorem erase_rest {σ : SMem} {x : Act} {rest c : List Act} (hm : x ∈ σ.sram)
    (h : (σ.sram ++ σ.slc).Perm c) (hc : c.Perm (x :: rest)) :
    (σ.sram.erase x ++ σ.slc).Perm rest :=
  List.Perm.cons_inv (a := x)
    ((List.Perm.append_right σ.slc (perm_cons_erase' hm).symm).trans (h.trans hc))

theorem rComp {P : SParams} (hk : 1 ≤ P.k) {rest d : List Act} {o : List Nat} {s t : Nat}
    (hs : s < P.S) (ht : t < P.T) :
    Reach P ⟨(s, t) :: rest, d, some (t % P.L), o⟩
      (fun c' => c' = ⟨(s, t + 1) :: rest, d, some (t % P.L), o⟩) 0 0 0 := by
  intro σ hsim
  obtain ⟨m, τ, e, hτ, hx, a, b, c⟩ := bring hk hsim (x := (s, t)) List.mem_cons_self
  obtain ⟨h1, h2, h3, h4, h5⟩ := hτ
  have he : Enabled P τ (.comp s t) := ⟨hs, ht, hx, h2⟩
  have hlen := erase_len hx
  have hf : Fits P (τ.apply P.T (.comp s t)) := by
    refine ⟨?_, h5.2⟩
    show ((s, t + 1) :: τ.sram.erase (s, t)).length ≤ P.k
    have := h5.1; rw [List.length_cons]; omega
  refine ⟨m ++ [.comp s t], τ.apply P.T (.comp s t), ⟨(s, t + 1) :: rest, d, some (t % P.L), o⟩,
    exec_append e (.cons (m := (.comp s t)) he hf (.nil _)), ⟨h1, h2, h3, ?_, hf⟩, rfl, ?_, ?_, ?_⟩
  · exact List.Perm.cons _ (erase_rest hx h4 (List.Perm.refl _))
  · rw [loads_append, a]; exact Nat.le_refl 0
  · rw [writes_append, b]; rfl
  · rw [reads_append, c]; rfl

theorem rEmit {P : SParams} (hk : 1 ≤ P.k) {rest d : List Act} {wt : Option Nat} {o : List Nat}
    {s : Nat} : Reach P ⟨(s, P.T) :: rest, d, wt, o⟩
      (fun c' => c' = ⟨rest, d, wt, s :: o⟩) 0 0 0 := by
  intro σ hsim
  obtain ⟨m, τ, e, hτ, hx, a, b, c⟩ := bring hk hsim (x := (s, P.T)) List.mem_cons_self
  obtain ⟨h1, h2, h3, h4, h5⟩ := hτ
  have he : Enabled P τ (.emit s) := hx
  have hlen := erase_len hx
  have hf : Fits P (τ.apply P.T (.emit s)) := by
    refine ⟨?_, h5.2⟩
    show (τ.sram.erase (s, P.T)).length ≤ P.k
    have := h5.1; omega
  refine ⟨m ++ [.emit s], τ.apply P.T (.emit s), ⟨rest, d, wt, s :: o⟩,
    exec_append e (.cons (m := (.emit s)) he hf (.nil _)), ⟨h1, h2, ?_, ?_, hf⟩, rfl, ?_, ?_, ?_⟩
  · show s :: τ.out = s :: o
    rw [h3]
  · exact erase_rest hx h4 (List.Perm.refl _)
  · rw [loads_append, a]; exact Nat.le_refl 0
  · rw [writes_append, b]; rfl
  · rw [reads_append, c]; rfl

theorem rSpill {P : SParams} (hk : 1 ≤ P.k) {rest d : List Act} {wt : Option Nat} {o : List Nat}
    {x : Act} : Reach P ⟨x :: rest, d, wt, o⟩
      (fun c' => c' = ⟨rest, x :: d, wt, o⟩) 0 1 0 := by
  intro σ hsim
  obtain ⟨m, τ, e, hτ, hx, a, b, c⟩ := bring hk hsim (x := x) List.mem_cons_self
  obtain ⟨h1, h2, h3, h4, h5⟩ := hτ
  have he : Enabled P τ (.spill x) := hx
  have hf : Fits P (τ.apply P.T (.spill x)) := h5
  have he2 : Enabled P (τ.apply P.T (.spill x)) (.dropSram x) := hx
  have hlen := erase_len hx
  have hf2 : Fits P ((τ.apply P.T (.spill x)).apply P.T (.dropSram x)) := by
    refine ⟨?_, h5.2⟩
    show (τ.sram.erase x).length ≤ P.k
    have := h5.1; omega
  refine ⟨m ++ [.spill x, .dropSram x], (τ.apply P.T (.spill x)).apply P.T (.dropSram x), ⟨rest, x :: d, wt, o⟩,
    exec_append e (.cons (m := .spill x) he hf (.cons (m := .dropSram x) he2 hf2 (.nil _))), ⟨?_, h2, h3, ?_, hf2⟩, rfl, ?_, ?_, ?_⟩
  · show x :: τ.dram = x :: d
    rw [h1]
  · exact erase_rest hx h4 (List.Perm.refl _)
  · rw [loads_append, a]; exact Nat.le_refl 0
  · rw [writes_append, b]; rfl
  · rw [reads_append, c]; rfl

theorem rInput {P : SParams} (hk : 1 ≤ P.k) {c d : List Act} {wt : Option Nat} {o : List Nat}
    {s : Nat} (hs : s < P.S) (hc : c.length < P.N) :
    Reach P ⟨c, d, wt, o⟩ (fun c' => c' = ⟨(s, 0) :: c, d, wt, o⟩) 0 0 0 := by
  intro σ hsim
  obtain ⟨m, τ, e, hτ, hr, a, b, cc⟩ := room hk hsim hc
  obtain ⟨h1, h2, h3, h4, h5⟩ := hτ
  have he : Enabled P τ (.input s) := hs
  have hf : Fits P (τ.apply P.T (.input s)) := by
    refine ⟨?_, h5.2⟩
    show ((s, 0) :: τ.sram).length ≤ P.k
    rw [List.length_cons]; omega
  refine ⟨m ++ [.input s], τ.apply P.T (.input s), ⟨(s, 0) :: c, d, wt, o⟩,
    exec_append e (.cons (m := (.input s)) he hf (.nil _)), ⟨h1, h2, h3, List.Perm.cons _ h4, hf⟩, rfl, ?_, ?_, ?_⟩
  · rw [loads_append, a]; exact Nat.le_refl 0
  · rw [writes_append, b]; rfl
  · rw [reads_append, cc]; rfl

theorem rReload {P : SParams} (hk : 1 ≤ P.k) {c d : List Act} {wt : Option Nat} {o : List Nat}
    {x : Act} (hx : x ∈ d) (hc : c.length < P.N) :
    Reach P ⟨c, d, wt, o⟩ (fun c' => c' = ⟨x :: c, d, wt, o⟩) 0 0 1 := by
  intro σ hsim
  obtain ⟨m, τ, e, hτ, hr, a, b, cc⟩ := room hk hsim hc
  obtain ⟨h1, h2, h3, h4, h5⟩ := hτ
  have he : Enabled P τ (.reload x) := show x ∈ τ.dram from h1 ▸ hx
  have hf : Fits P (τ.apply P.T (.reload x)) := by
    refine ⟨?_, h5.2⟩
    show (x :: τ.sram).length ≤ P.k
    rw [List.length_cons]; omega
  refine ⟨m ++ [.reload x], τ.apply P.T (.reload x), ⟨x :: c, d, wt, o⟩,
    exec_append e (.cons (m := (.reload x)) he hf (.nil _)), ⟨h1, h2, h3, List.Perm.cons _ h4, hf⟩, rfl, ?_, ?_, ?_⟩
  · rw [loads_append, a]; exact Nat.le_refl 0
  · rw [writes_append, b]; rfl
  · rw [reads_append, cc]; rfl

/-! ### Block operations -/

/-- Advance every item of `X` by `n` steps. -/
def bump (n : Nat) (X : List Act) : List Act := X.map fun x => (x.1, x.2 + n)

/-- Samples `q`, all at depth `t`. -/
def dep (t : Nat) (q : List Nat) : List Act := q.map fun s => (s, t)

theorem bump_zero (X : List Act) : bump 0 X = X := by
  induction X with
  | nil => rfl
  | cons a X ih => exact congrArg (List.cons a) ih

theorem bump_bump (n m : Nat) (X : List Act) : bump n (bump m X) = bump (m + n) X := by
  simp only [bump, List.map_map]
  apply List.map_congr_left
  intro x _
  simp only [Function.comp, Nat.add_assoc]

theorem bump_dep (n t : Nat) (q : List Nat) : bump n (dep t q) = dep (t + n) q := by
  simp only [bump, dep, List.map_map]
  rfl

theorem dep_length (t : Nat) (q : List Nat) : (dep t q).length = q.length := List.length_map _

theorem mem_dep {t : Nat} {q : List Nat} {x : Act} (h : x ∈ dep t q) : x.1 ∈ q ∧ x.2 = t := by
  obtain ⟨s, hs, e⟩ := List.mem_map.mp h
  subst e
  exact ⟨hs, rfl⟩

/-- One weight is resident; advance all of `X` one step, keeping the bystanders `B`. -/
theorem compAll {P : SParams} (hk : 1 ≤ P.k) {d : List Act} {o : List Nat} {j : Nat}
    (X B : List Act) (h : ∀ x, x ∈ X → x.1 < P.S ∧ x.2 < P.T ∧ x.2 % P.L = j) :
    Reach P ⟨X ++ B, d, some j, o⟩ (fun c => c = ⟨bump 1 X ++ B, d, some j, o⟩) 0 0 0 := by
  induction X generalizing B with
  | nil => exact Reach.done rfl
  | cons x X ih =>
    obtain ⟨s, t⟩ := x
    obtain ⟨h1, h2, h3⟩ := h _ List.mem_cons_self
    subst h3
    refine (rComp hk h1 h2).trans (l' := 0) (w' := 0) (r' := 0) fun c hc => ?_
    subst hc
    refine Reach.perm List.perm_middle.symm ?_
    exact (ih ((s, t + 1) :: B) fun y hy => h y (List.mem_cons_of_mem _ hy)).permOut
      List.perm_middle
theorem step {P : SParams} (hk : 1 ≤ P.k) {d : List Act} {wt : Option Nat} {o : List Nat}
    {j : Nat} (hj : j < P.L) (X B : List Act)
    (h : ∀ x, x ∈ X → x.1 < P.S ∧ x.2 < P.T ∧ x.2 % P.L = j) :
    Reach P ⟨X ++ B, d, wt, o⟩ (fun c => c = ⟨bump 1 X ++ B, d, some j, o⟩)
      (if wt = some j then 0 else 1) 0 0 := by
  by_cases hw : wt = some j
  · rw [ite_eq_left hw, hw]; exact compAll hk X B h
  · rw [ite_eq_right hw]
    refine (rLoad hj).trans (l' := 0) (w' := 0) (r' := 0) fun c hc => ?_
    subst hc
    exact compAll hk X B h

theorem mod_succ {a t L : Nat} (h : a % L = t % L) : (a + 1) % L = (t + 1) % L := by
  rw [Nat.add_mod, h, ← Nat.add_mod]

/-- `n` consecutive steps for a group whose depths agree modulo `L`. -/
theorem advance {P : SParams} (hk : 1 ≤ P.k) (hL : 0 < P.L) {d : List Act} {o : List Nat}
    (B : List Act) (n : Nat) (X : List Act) (t : Nat) (wt : Option Nat)
    (h : ∀ x, x ∈ X → x.1 < P.S ∧ x.2 + n ≤ P.T ∧ x.2 % P.L = t % P.L) :
    Reach P ⟨X ++ B, d, wt, o⟩
      (fun c => c.chip = bump n X ++ B ∧ c.dram = d ∧ c.out = o ∧
        c.wt = if n = 0 then wt else some ((t + n - 1) % P.L))
      (n - if wt = some (t % P.L) then 1 else 0) 0 0 := by
  induction n generalizing X t wt with
  | zero =>
    refine (Reach.done (P := P) (c := ⟨X ++ B, d, wt, o⟩) ?_).weaken (Nat.zero_le _) rfl rfl
    exact ⟨by rw [bump_zero], rfl, rfl, rfl⟩
  | succ n ih =>
    have h1 := step hk (d := d) (wt := wt) (o := o) (Nat.mod_lt t hL) X B fun x hx =>
      ⟨(h x hx).1, by have := (h x hx).2.1; omega, (h x hx).2.2⟩
    have hb : ∀ x, x ∈ bump 1 X → x.1 < P.S ∧ x.2 + n ≤ P.T ∧ x.2 % P.L = (t + 1) % P.L := by
      intro x hx
      obtain ⟨y, hy, e⟩ := List.mem_map.mp hx
      subst e
      obtain ⟨a, b, c⟩ := h y hy
      exact ⟨a, by show y.2 + 1 + n ≤ P.T; omega, mod_succ c⟩
    have h2 := h1.trans (Q' := fun c => c.chip = bump (n + 1) X ++ B ∧ c.dram = d ∧ c.out = o ∧
        c.wt = if n + 1 = 0 then wt else some ((t + (n + 1) - 1) % P.L))
      (l' := n) (w' := 0) (r' := 0) fun c hc => by
      subst hc
      refine ((ih (bump 1 X) (t + 1) (some (t % P.L)) hb).mono fun c hc => ?_).weaken
        (Nat.sub_le _ _) rfl rfl
      obtain ⟨c1, c2, c3, c4⟩ := hc
      refine ⟨by rw [c1, bump_bump, Nat.add_comm 1 n], c2, c3, ?_⟩
      rw [c4, ite_eq_right (Nat.succ_ne_zero n)]
      cases n with
      | zero => rfl
      | succ m =>
        have e : t + 1 + (m + 1) - 1 = t + (m + 1 + 1) - 1 := by omega
        rw [ite_eq_right (Nat.succ_ne_zero m), e]
    refine h2.weaken ?_ rfl rfl
    split <;> omega

theorem inputAll {P : SParams} (hk : 1 ≤ P.k) {d : List Act} {wt : Option Nat} {o : List Nat}
    (A : List Nat) (B : List Act) (hS : ∀ s, s ∈ A → s < P.S) (hc : A.length + B.length ≤ P.N) :
    Reach P ⟨B, d, wt, o⟩ (fun c => c = ⟨dep 0 A ++ B, d, wt, o⟩) 0 0 0 := by
  induction A generalizing B with
  | nil => exact Reach.done rfl
  | cons a A ih =>
    rw [List.length_cons] at hc
    refine (rInput hk (hS a List.mem_cons_self) (by omega)).trans (l' := 0) (w' := 0) (r' := 0)
      fun c hc' => ?_
    subst hc'
    refine (ih ((a, 0) :: B) (fun s hs => hS s (List.mem_cons_of_mem _ hs))
      (by rw [List.length_cons]; omega)).permOut ?_
    exact List.perm_middle

theorem spillAll {P : SParams} (hk : 1 ≤ P.k) {wt : Option Nat} {o : List Nat}
    (X B d : List Act) :
    Reach P ⟨X ++ B, d, wt, o⟩ (fun c => c.chip = B ∧ c.wt = wt ∧ c.out = o ∧
      (∀ x, x ∈ X → x ∈ c.dram) ∧ (∀ x, x ∈ d → x ∈ c.dram)) 0 X.length 0 := by
  induction X generalizing d with
  | nil => exact Reach.done ⟨rfl, rfl, rfl, fun x hx => absurd hx List.not_mem_nil, fun _ h => h⟩
  | cons a X ih =>
    refine ((rSpill hk (x := a)).trans (l' := 0) (w' := X.length) (r' := 0) fun c hc => ?_).weaken
      (Nat.le_refl _) (by rw [List.length_cons, Nat.add_comm]) rfl
    subst hc
    refine (ih (a :: d)).mono fun c hc => ?_
    obtain ⟨c1, c2, c3, c4, c5⟩ := hc
    refine ⟨c1, c2, c3, fun x hx => ?_, fun x hx => c5 x (List.mem_cons_of_mem _ hx)⟩
    cases List.mem_cons.mp hx with
    | inl e => exact e ▸ c5 a List.mem_cons_self
    | inr h => exact c4 x h

theorem emitAll {P : SParams} (hk : 1 ≤ P.k) {wt : Option Nat} {d : List Act}
    (A : List Nat) (B : List Act) (o : List Nat) :
    Reach P ⟨dep P.T A ++ B, d, wt, o⟩ (fun c => c.chip = B ∧ c.wt = wt ∧ c.dram = d ∧
      (∀ s, s ∈ A → s ∈ c.out) ∧ (∀ s, s ∈ o → s ∈ c.out)) 0 0 0 := by
  induction A generalizing o with
  | nil => exact Reach.done ⟨rfl, rfl, rfl, fun x hx => absurd hx List.not_mem_nil, fun _ h => h⟩
  | cons a A ih =>
    refine (rEmit hk (s := a)).trans (l' := 0) (w' := 0) (r' := 0) fun c hc => ?_
    subst hc
    refine (ih (a :: o)).mono fun c hc => ?_
    obtain ⟨c1, c2, c3, c4, c5⟩ := hc
    refine ⟨c1, c2, c3, fun x hx => ?_, fun x hx => c5 x (List.mem_cons_of_mem _ hx)⟩
    cases List.mem_cons.mp hx with
    | inl e => exact e ▸ c5 a List.mem_cons_self
    | inr h => exact c4 x h

theorem reloadAll {P : SParams} (hk : 1 ≤ P.k) {wt : Option Nat} {d : List Act} {o : List Nat}
    (X B : List Act) (hx : ∀ x, x ∈ X → x ∈ d) (hc : X.length + B.length ≤ P.N) :
    Reach P ⟨B, d, wt, o⟩ (fun c => c = ⟨X ++ B, d, wt, o⟩) 0 0 X.length := by
  induction X generalizing B with
  | nil => exact Reach.done rfl
  | cons a X ih =>
    rw [List.length_cons] at hc
    refine ((rReload hk (hx a List.mem_cons_self) (by omega)).trans (l' := 0) (w' := 0)
      (r' := X.length) fun c hc' => ?_).weaken (Nat.le_refl _) rfl
      (by rw [List.length_cons, Nat.add_comm])
    subst hc'
    refine (ih (a :: B) (fun s hs => hx s (List.mem_cons_of_mem _ hs))
      (by rw [List.length_cons]; omega)).permOut ?_
    exact List.perm_middle

/-! ### Streaming -/

/-- Sample `s` is safely stored at depth `t`: in DRAM, or emitted if `t` is the full depth. -/
def Have (P : SParams) (t s : Nat) (c : Pool) : Prop :=
  if t < P.T then (s, t) ∈ c.dram else s ∈ c.out

def Grows (d : List Act) (o : List Nat) (c : Pool) : Prop :=
  (∀ x, x ∈ d → x ∈ c.dram) ∧ (∀ s, s ∈ o → s ∈ c.out)

theorem Have.grows {P : SParams} {t s : Nat} {c c' : Pool} (h : Have P t s c)
    (g : Grows c.dram c.out c') : Have P t s c' := by
  unfold Have at h ⊢
  split
  · rename_i hh
    rw [ite_eq_left hh] at h
    exact g.1 _ h
  · rename_i hh
    rw [ite_eq_right hh] at h
    exact g.2 _ h

theorem Grows.trans {d : List Act} {o : List Nat} {c c' : Pool} (h : Grows d o c)
    (h' : Grows c.dram c.out c') : Grows d o c' :=
  ⟨fun x hx => h'.1 x (h.1 x hx), fun s hs => h'.2 s (h.2 s hs)⟩

/-- Retire the resident sample `s`, which has just reached depth `u`. -/
theorem retire {P : SParams} (hk : 1 ≤ P.k) {rest d : List Act} {wt : Option Nat} {o : List Nat}
    {s u : Nat} (hu : u ≤ P.T) : Reach P ⟨(s, u) :: rest, d, wt, o⟩
      (fun c => c.chip = rest ∧ c.wt = wt ∧ Have P u s c ∧ Grows d o c)
      0 (if u < P.T then 1 else 0) 0 := by
  by_cases h : u < P.T
  · rw [ite_eq_left h]
    refine (rSpill hk).mono fun c hc => ?_
    subst hc
    refine ⟨rfl, rfl, ?_, fun x hx => List.mem_cons_of_mem _ hx, fun _ h => h⟩
    unfold Have
    rw [ite_eq_left h]
    exact List.mem_cons_self
  · have e : u = P.T := by omega
    subst e
    rw [ite_eq_right h]
    refine (rEmit hk).mono fun c hc => ?_
    subst hc
    refine ⟨rfl, rfl, ?_, fun _ h => h, fun x hx => List.mem_cons_of_mem _ hx⟩
    unfold Have
    rw [ite_eq_right h]
    exact List.mem_cons_self

/-- One step's rotation: each waiting sample replaces the front resident. -/
theorem rotate {P : SParams} (hk : 1 ≤ P.k) {t : Nat} (ht : t < P.T) (W q : List Nat)
    (d : List Act) (o : List Nat) (hq : 1 ≤ q.length) (hqN : q.length ≤ P.N)
    (hqS : ∀ s, s ∈ q → s < P.S) (hW : ∀ s, s ∈ W → s < P.S ∧ (s, t) ∈ d) :
    Reach P ⟨dep (t + 1) q, d, some (t % P.L), o⟩
      (fun c => ∃ q' W' : List Nat, c.chip = dep (t + 1) q' ∧ c.wt = some (t % P.L) ∧
        q'.length = q.length ∧ W'.length = W.length ∧ (∀ s, s ∈ q' → s < P.S) ∧
        (∀ s, s ∈ W' → s < P.S ∧ Have P (t + 1) s c) ∧
        (∀ s, s ∈ q ∨ s ∈ W → s ∈ q' ∨ s ∈ W') ∧ Grows d o c)
      0 (W.length * if t + 1 < P.T then 1 else 0) W.length := by
  induction W generalizing q d o with
  | nil =>
    refine (Reach.done (P := P) (c := ⟨dep (t + 1) q, d, some (t % P.L), o⟩) ?_).weaken
      (Nat.le_refl 0) (by rw [List.length_nil, Nat.zero_mul]) rfl
    exact ⟨q, [], rfl, rfl, rfl, rfl, hqS, fun s hs => absurd hs List.not_mem_nil,
      fun s hs => hs, fun _ h => h, fun _ h => h⟩
  | cons w W ih =>
    cases q with
    | nil => exact absurd hq (by simp only [List.length_nil]; omega)
    | cons a q =>
      have hw := hW w List.mem_cons_self
      have haS := hqS a List.mem_cons_self
      have hret := retire hk (rest := dep (t + 1) q) (d := d) (wt := some (t % P.L)) (o := o)
        (s := a) (u := t + 1) (by omega)
      have hlen : (dep (t + 1) q).length < P.N := by
        rw [dep_length]; rw [List.length_cons] at hqN; omega
      refine (hret.trans (l' := 0) (w' := W.length * if t + 1 < P.T then 1 else 0)
        (r' := W.length + 1) (Q' := fun c => ∃ q' W' : List Nat, c.chip = dep (t + 1) q' ∧
          c.wt = some (t % P.L) ∧ q'.length = (a :: q).length ∧ W'.length = (w :: W).length ∧
          (∀ s, s ∈ q' → s < P.S) ∧ (∀ s, s ∈ W' → s < P.S ∧ Have P (t + 1) s c) ∧
          (∀ s, s ∈ a :: q ∨ s ∈ w :: W → s ∈ q' ∨ s ∈ W') ∧ Grows d o c) fun c hc => ?_).weaken
        (Nat.le_refl 0) (by rw [List.length_cons, Nat.succ_mul, Nat.add_comm])
        (by rw [List.length_cons, Nat.zero_add])
      obtain ⟨c1, c2, c3, c4⟩ := hc
      obtain ⟨chip, dram, wt, out⟩ := c
      dsimp only at c1 c2
      subst c1 c2
      have hrel := rReload hk (P := P) (c := dep (t + 1) q) (d := dram) (wt := some (t % P.L))
        (o := out) (x := (w, t)) (c4.1 _ hw.2) hlen
      refine (hrel.trans (l' := 0) (w' := W.length * if t + 1 < P.T then 1 else 0)
        (r' := W.length) fun c hc => ?_).weaken (Nat.le_refl 0) (Nat.zero_add _) (Nat.add_comm _ _)
      subst hc
      refine (rComp hk hw.1 ht).trans (l' := 0) (l := 0) (w := 0) (r := 0) (w' := _) (r' := _)
        (fun c hc => ?_) |>.weaken (Nat.le_refl 0) (Nat.zero_add _) (Nat.zero_add _)
      subst hc
      have hp : ((w, t + 1) :: dep (t + 1) q).Perm (dep (t + 1) (q ++ [w])) := by
        unfold dep
        rw [List.map_append]
        exact (List.perm_append_singleton _ _).symm
      refine Reach.perm hp ?_
      have hql : (q ++ [w]).length = (a :: q).length := by
        rw [List.length_append]; rfl
      refine (ih (q ++ [w]) dram out (by rw [hql]; exact hq) (by rw [hql]; exact hqN) ?_ ?_).mono
        fun c hc => ?_
      · intro s hs
        cases List.mem_append.mp hs with
        | inl h => exact hqS s (List.mem_cons_of_mem _ h)
        | inr h => exact List.mem_singleton.mp h ▸ hw.1
      · intro s hs
        have := hW s (List.mem_cons_of_mem _ hs)
        exact ⟨this.1, c4.1 _ this.2⟩
      · obtain ⟨q', W', e1, e2, e3, e4, e5, e6, e7, e8⟩ := hc
        refine ⟨q', a :: W', e1, e2, e3.trans hql, by rw [List.length_cons, e4, List.length_cons],
          e5, ?_, ?_, c4.trans e8⟩
        · intro s hs
          cases List.mem_cons.mp hs with
          | inl h => exact h ▸ ⟨haS, c3.grows e8⟩
          | inr h => exact e6 s h
        · intro s hs
          have key : s = a ∨ s ∈ q ++ [w] ∨ s ∈ W := by
            cases hs with
            | inl h =>
              cases List.mem_cons.mp h with
              | inl h => exact .inl h
              | inr h => exact .inr (.inl (List.mem_append_left _ h))
            | inr h =>
              cases List.mem_cons.mp h with
              | inl h => exact .inr (.inl (List.mem_append_right _ (List.mem_singleton.mpr h)))
              | inr h => exact .inr (.inr h)
          cases key with
          | inl h => exact .inr (h ▸ List.mem_cons_self)
          | inr h =>
            cases e7 s h with
            | inl h => exact .inl h
            | inr h => exact .inr (List.mem_cons_of_mem _ h)

/-- Weighted block count: sum of `size * f length`. -/
def wsum (f : Nat → Nat) : List (List Nat × Nat) → Nat
  | [] => 0
  | g :: bs => g.1.length * f g.2 + wsum f bs

def joiners (t : Nat) : List (List Nat × Nat) → List Nat
  | [] => []
  | g :: bs => if g.2 = t then g.1 ++ joiners t bs else joiners t bs

def later (t : Nat) : List (List Nat × Nat) → List (List Nat × Nat)
  | [] => []
  | g :: bs => if g.2 = t then later t bs else g :: later t bs

theorem wsum_split (f : Nat → Nat) (t : Nat) (bs : List (List Nat × Nat)) :
    wsum f bs = (joiners t bs).length * f t + wsum f (later t bs) := by
  induction bs with
  | nil => simp only [wsum, joiners, later, List.length_nil, Nat.zero_mul]
  | cons g bs ih =>
    unfold joiners later
    by_cases h : g.2 = t
    · rw [ite_eq_left h, ite_eq_left h]
      simp only [wsum, List.length_append, Nat.add_mul, ih, h, Nat.add_assoc]
    · rw [ite_eq_right h, ite_eq_right h]
      simp only [wsum, ih]
      omega

theorem mem_joiners {t s : Nat} {bs : List (List Nat × Nat)} (h : s ∈ joiners t bs) :
    ∃ g, g ∈ bs ∧ g.2 = t ∧ s ∈ g.1 := by
  induction bs with
  | nil => exact absurd h List.not_mem_nil
  | cons g bs ih =>
    unfold joiners at h
    by_cases hg : g.2 = t
    · rw [ite_eq_left hg] at h
      cases List.mem_append.mp h with
      | inl h => exact ⟨g, List.mem_cons_self, hg, h⟩
      | inr h =>
        obtain ⟨g', a, b⟩ := ih h
        exact ⟨g', List.mem_cons_of_mem _ a, b⟩
    · rw [ite_eq_right hg] at h
      obtain ⟨g', a, b⟩ := ih h
      exact ⟨g', List.mem_cons_of_mem _ a, b⟩

theorem mem_later {t : Nat} {g : List Nat × Nat} {bs : List (List Nat × Nat)}
    (h : g ∈ later t bs) : g ∈ bs ∧ g.2 ≠ t := by
  induction bs with
  | nil => exact absurd h List.not_mem_nil
  | cons a bs ih =>
    unfold later at h
    by_cases ha : a.2 = t
    · rw [ite_eq_left ha] at h
      exact ⟨List.mem_cons_of_mem _ (ih h).1, (ih h).2⟩
    · rw [ite_eq_right ha] at h
      cases List.mem_cons.mp h with
      | inl e => exact ⟨e ▸ List.mem_cons_self, e ▸ ha⟩
      | inr h => exact ⟨List.mem_cons_of_mem _ (ih h).1, (ih h).2⟩

theorem cover_split {t s : Nat} {g : List Nat × Nat} {bs : List (List Nat × Nat)} (hg : g ∈ bs)
    (hs : s ∈ g.1) : s ∈ joiners t bs ∨ g ∈ later t bs := by
  induction bs with
  | nil => exact absurd hg List.not_mem_nil
  | cons a bs ih =>
    unfold joiners later
    by_cases ha : a.2 = t
    · rw [ite_eq_left ha, ite_eq_left ha]
      cases List.mem_cons.mp hg with
      | inl e => exact .inl (List.mem_append_left _ (e ▸ hs))
      | inr h =>
        cases ih h with
        | inl h => exact .inl (List.mem_append_right _ h)
        | inr h => exact .inr h
    · rw [ite_eq_right ha, ite_eq_right ha]
      cases List.mem_cons.mp hg with
      | inl e => exact .inr (e ▸ List.mem_cons_self)
      | inr h =>
        cases ih h with
        | inl h => exact .inl h
        | inr h => exact .inr (List.mem_cons_of_mem _ h)

/-- The stream: residents and waiting samples at depth `t` run to completion, and blocks
spilled at later depths join on the way. -/
theorem stream {P : SParams} (hk : 1 ≤ P.k) (hL : 0 < P.L) (n t : Nat) (hn : t + n = P.T)
    (r W : List Nat) (bs : List (List Nat × Nat)) (d : List Act) (wt : Option Nat)
    (o : List Nat) (hr : 1 ≤ r.length) (hrN : r.length ≤ P.N) (hrS : ∀ s, s ∈ r → s < P.S)
    (hW : ∀ s, s ∈ W → s < P.S ∧ Have P t s ⟨dep t r, d, wt, o⟩)
    (hbs : ∀ g, g ∈ bs → t ≤ g.2 ∧ g.2 ≤ P.T ∧
      ∀ s, s ∈ g.1 → s < P.S ∧ Have P g.2 s ⟨dep t r, d, wt, o⟩) :
    Reach P ⟨dep t r, d, wt, o⟩
      (fun c => (∀ s, s ∈ r → s ∈ c.out) ∧ (∀ s, s ∈ W → s ∈ c.out) ∧
        (∀ g, g ∈ bs → ∀ s, s ∈ g.1 → s ∈ c.out))
      (n - if wt = some (t % P.L) then 1 else 0)
      (W.length * (n - 1) + wsum (fun l => P.T - 1 - l) bs)
      (W.length * n + wsum (fun l => P.T - l) bs) := by
  induction n generalizing t r W bs d wt o with
  | zero =>
    have ht : t = P.T := by omega
    subst ht
    have hz : ∀ f : Nat → Nat, f P.T = 0 → wsum f bs = 0 := by
      intro f hf
      clear hW
      induction bs with
      | nil => rfl
      | cons g bs ih =>
        have hg := hbs g List.mem_cons_self
        have e : g.2 = P.T := by omega
        simp only [wsum, e, hf, Nat.mul_zero, Nat.zero_add]
        exact ih fun g hg => hbs g (List.mem_cons_of_mem _ hg)
    have h := emitAll hk (P := P) (wt := wt) (d := d) r [] o
    rw [List.append_nil] at h
    refine (h.mono fun c hc => ?_).weaken (Nat.zero_le _)
      (by rw [hz _ (by omega), Nat.zero_sub, Nat.mul_zero])
      (by rw [hz _ (by omega), Nat.mul_zero])
    obtain ⟨_, _, _, c4, c5⟩ := hc
    refine ⟨c4, fun s hs => c5 _ ?_, fun g hg s hs => c5 _ ?_⟩
    · have := (hW s hs).2
      unfold Have at this
      rwa [ite_eq_right (Nat.lt_irrefl _)] at this
    · have hg' := hbs g hg
      have e : g.2 = P.T := by omega
      have := (hg'.2.2 s hs).2
      unfold Have at this
      rwa [e, ite_eq_right (Nat.lt_irrefl _)] at this
  | succ n ih =>
    have ht : t < P.T := by omega
    have hW' : ∀ s, s ∈ W ++ joiners t bs → s < P.S ∧ (s, t) ∈ d := by
      intro s hs
      have key : s < P.S ∧ Have P t s ⟨dep t r, d, wt, o⟩ := by
        cases List.mem_append.mp hs with
        | inl h => exact hW s h
        | inr h =>
          obtain ⟨g, hg, e, hsg⟩ := mem_joiners h
          exact e ▸ (hbs g hg).2.2 s hsg
      unfold Have at key
      rwa [ite_eq_left ht] at key
    have h1 := step hk (P := P) (d := d) (wt := wt) (o := o) (Nat.mod_lt t hL) (dep t r) [] (by
      intro x hx
      obtain ⟨a, b⟩ := mem_dep hx
      exact ⟨hrS _ a, b ▸ ht, by rw [b]⟩)
    rw [List.append_nil, List.append_nil, bump_dep] at h1
    have hmul : (W ++ joiners t bs).length * (if t + 1 < P.T then 1 else 0)
        + (W ++ joiners t bs).length * (n - 1) = (W ++ joiners t bs).length * n := by
      rw [← Nat.mul_add]
      congr 1
      split <;> omega
    have hw : (W ++ joiners t bs).length * (if t + 1 < P.T then 1 else 0)
        + ((W ++ joiners t bs).length * (n - 1) + wsum (fun l => P.T - 1 - l) (later t bs))
        = W.length * (n + 1 - 1) + wsum (fun l => P.T - 1 - l) bs := by
      rw [← Nat.add_assoc, hmul, wsum_split (fun l => P.T - 1 - l) t bs,
        List.length_append, Nat.add_mul, Nat.add_sub_cancel]
      have e : P.T - 1 - t = n := by omega
      rw [e, Nat.add_assoc]
    have hrd : (W ++ joiners t bs).length
        + ((W ++ joiners t bs).length * n + wsum (fun l => P.T - l) (later t bs))
        = W.length * (n + 1) + wsum (fun l => P.T - l) bs := by
      rw [wsum_split (fun l => P.T - l) t bs]
      have e : P.T - t = n + 1 := by omega
      rw [e, List.length_append, Nat.add_mul, Nat.mul_succ, Nat.mul_succ]
      omega
    refine (h1.trans (l' := n) (w' := W.length * (n + 1 - 1) + wsum (fun l => P.T - 1 - l) bs)
      (r' := W.length * (n + 1) + wsum (fun l => P.T - l) bs)
      (Q' := fun c => (∀ s, s ∈ r → s ∈ c.out) ∧ (∀ s, s ∈ W → s ∈ c.out) ∧
        (∀ g, g ∈ bs → ∀ s, s ∈ g.1 → s ∈ c.out)) fun c hc => ?_).weaken
      (by split <;> omega) (Nat.zero_add _) (Nat.zero_add _)
    subst hc
    have h2 := rotate hk ht (W ++ joiners t bs) r d o hr hrN hrS hW'
    refine (h2.trans (l' := n) fun c hc => ?_).weaken (Nat.le_of_eq (Nat.zero_add _)) hw hrd
    obtain ⟨q', W', e1, e2, e3, e4, e5, e6, e7, e8⟩ := hc
    obtain ⟨chip, dram, wt', out⟩ := c
    dsimp only at e1 e2
    subst e1 e2
    have h3 := ih (t + 1) (by omega) q' W' (later t bs) dram (some (t % P.L)) out
      (by omega) (by omega) e5 e6 (by
        intro g hg
        obtain ⟨hg1, hg2⟩ := mem_later hg
        obtain ⟨a, b, c⟩ := hbs g hg1
        exact ⟨by omega, b, fun s hs => ⟨(c s hs).1, (c s hs).2.grows e8⟩⟩)
    rw [e4] at h3
    refine (h3.mono fun c hc => ?_).weaken (Nat.sub_le _ _) rfl rfl
    obtain ⟨f1, f2, f3⟩ := hc
    have f : ∀ s, s ∈ r ∨ s ∈ W ++ joiners t bs → s ∈ c.out := by
      intro s hs
      cases e7 s hs with
      | inl h => exact f1 s h
      | inr h => exact f2 s h
    refine ⟨fun s hs => f s (.inl hs), fun s hs => f s (.inr (List.mem_append_left _ hs)),
      fun g hg s hs => ?_⟩
    cases cover_split (t := t) hg hs with
    | inl h => exact f s (.inr (List.mem_append_right _ h))
    | inr h => exact f3 g h s hs

/-! ### Prefix blocks and the block schedule -/

/-- Load cost of a prefix of length `l`: a prefix ending on weight zero lends it onward. -/
def cost (L l : Nat) : Nat := if l % L = 1 then l - 1 else l

def phi (wt : Option Nat) : Nat := if wt = some 0 then 1 else 0

/-- A prefix block run from an empty chip. -/
theorem prefixBlock {P : SParams} (hk : 1 ≤ P.k) (hL : 0 < P.L) (A : List Nat) (l : Nat)
    (d : List Act) (wt : Option Nat) (o : List Nat) (hA : A.length ≤ P.N) (h1 : 1 ≤ l)
    (h2 : l ≤ P.T) (hS : ∀ s, s ∈ A → s < P.S) :
    Reach P ⟨[], d, wt, o⟩
      (fun c => c.chip = [] ∧ c.wt = some ((l - 1) % P.L) ∧ (∀ s, s ∈ A → Have P l s c) ∧
        Grows d o c)
      (l - phi wt) (A.length * if l < P.T then 1 else 0) 0 := by
  have hin := inputAll hk (P := P) (d := d) (wt := wt) (o := o) A [] hS (by simpa using hA)
  rw [List.append_nil] at hin
  refine (hin.trans (l' := l - phi wt) (w' := A.length * if l < P.T then 1 else 0) (r' := 0)
    fun c hc => ?_).weaken (Nat.le_of_eq (Nat.zero_add _)) (Nat.zero_add _) rfl
  subst hc
  have had := advance hk hL (d := d) (o := o) [] l (dep 0 A) 0 wt (by
    intro x hx
    obtain ⟨a, b⟩ := mem_dep hx
    exact ⟨hS _ a, by omega, by rw [b]⟩)
  rw [List.append_nil] at had
  refine (had.trans (l' := 0) (w' := A.length * if l < P.T then 1 else 0) (r' := 0)
    fun c hc => ?_).weaken (show (l - if wt = some (0 % P.L) then 1 else 0) + 0 ≤ l - phi wt by
        unfold phi; rw [Nat.zero_mod]; exact Nat.le_refl _)
      (Nat.zero_add _) rfl
  obtain ⟨c1, c2, c3, c4⟩ := hc
  obtain ⟨chip, dram, wt', out⟩ := c
  dsimp only at c1 c2 c3 c4
  rw [List.append_nil, bump_dep, Nat.zero_add] at c1
  rw [ite_eq_right (show l ≠ 0 by omega), Nat.zero_add] at c4
  subst c1 c2 c3 c4
  by_cases h : l < P.T
  · rw [ite_eq_left h, Nat.mul_one]
    have hsp := spillAll hk (P := P) (wt := some ((l - 1) % P.L)) (o := out) (dep l A) [] dram
    rw [List.append_nil, dep_length] at hsp
    refine hsp.mono fun c hc => ?_
    obtain ⟨e1, e2, e3, e4, e5⟩ := hc
    refine ⟨e1, e2, fun s hs => ?_, e5, fun s hs => e3 ▸ hs⟩
    unfold Have
    rw [ite_eq_left h]
    exact e4 _ (List.mem_map.mpr ⟨s, hs, rfl⟩)
  · have e : l = P.T := by omega
    subst e
    rw [ite_eq_right h, Nat.mul_zero]
    have hem := emitAll hk (P := P) (wt := some ((P.T - 1) % P.L)) (d := dram) A [] out
    rw [List.append_nil] at hem
    refine hem.mono fun c hc => ?_
    obtain ⟨e1, e2, e3, e4, e5⟩ := hc
    refine ⟨e1, e2, fun s hs => ?_, fun x hx => e3 ▸ hx, e5⟩
    unfold Have
    rw [ite_eq_right h]
    exact e4 s hs

def csum (L : Nat) : List (List Nat × Nat) → Nat
  | [] => 0
  | g :: bs => cost L g.2 + csum L bs

theorem wsum_append (f : Nat → Nat) (a b : List (List Nat × Nat)) :
    wsum f (a ++ b) = wsum f a + wsum f b := by
  induction a with
  | nil => simp only [List.nil_append, wsum, Nat.zero_add]
  | cons g a ih => simp only [List.cons_append, wsum, ih, Nat.add_assoc]

/-- Run the remaining prefix blocks `todo`, then input the main block and stream. -/
theorem blocks {P : SParams} (hk : 1 ≤ P.k) (hL : 0 < P.L) (hT : 1 ≤ P.T) (A0 : List Nat)
    (h0 : 1 ≤ A0.length) (h0N : A0.length ≤ P.N) (h0S : ∀ s, s ∈ A0 → s < P.S)
    (todo done : List (List Nat × Nat)) (d : List Act) (wt : Option Nat) (o : List Nat)
    (htodo : ∀ g, g ∈ todo → g.1.length ≤ P.N ∧ 1 ≤ g.2 ∧ g.2 ≤ P.T ∧ ∀ s, s ∈ g.1 → s < P.S)
    (hdone : ∀ g, g ∈ done → g.2 ≤ P.T ∧
      ∀ s, s ∈ g.1 → s < P.S ∧ Have P g.2 s ⟨[], d, wt, o⟩) :
    Reach P ⟨[], d, wt, o⟩
      (fun c => (∀ s, s ∈ A0 → s ∈ c.out) ∧ (∀ g, g ∈ done ++ todo → ∀ s, s ∈ g.1 → s ∈ c.out))
      (P.T + csum P.L todo - phi wt)
      (wsum (fun l => P.T - l) todo + wsum (fun l => P.T - 1 - l) done)
      (wsum (fun l => P.T - l) todo + wsum (fun l => P.T - l) done) := by
  induction todo generalizing done d wt o with
  | nil =>
    have hin := inputAll hk (P := P) (d := d) (wt := wt) (o := o) A0 [] h0S (by simpa using h0N)
    rw [List.append_nil] at hin
    refine (hin.trans (l' := P.T - phi wt) (w' := wsum (fun l => P.T - 1 - l) done)
      (r' := wsum (fun l => P.T - l) done) fun c hc => ?_).weaken
      (by simp only [csum, Nat.add_zero, Nat.zero_add, Nat.le_refl])
      (by simp only [wsum, Nat.zero_add]) (by simp only [wsum])
    subst hc
    have hpos : ∀ g, g ∈ done → 0 ≤ g.2 ∧ g.2 ≤ P.T ∧
        ∀ s, s ∈ g.1 → s < P.S ∧ Have P g.2 s ⟨dep 0 A0, d, wt, o⟩ := fun g hg =>
      ⟨Nat.zero_le _, (hdone g hg).1, (hdone g hg).2⟩
    have hs := stream hk hL P.T 0 (Nat.zero_add _) A0 [] done d wt o h0 h0N h0S
      (fun s hs => absurd hs List.not_mem_nil) hpos
    refine (hs.mono fun c hc => ?_).weaken
      (show (P.T - if wt = some (0 % P.L) then 1 else 0) ≤ P.T - phi wt by
        unfold phi; rw [Nat.zero_mod]; exact Nat.le_refl _)
      (by rw [List.length_nil, Nat.zero_mul, Nat.zero_add])
      (by rw [List.length_nil, Nat.zero_mul, Nat.zero_add])
    exact ⟨hc.1, fun g hg => hc.2.2 g (by simpa using hg)⟩
  | cons g todo ih =>
    obtain ⟨hg1, hg2, hg3, hg4⟩ := htodo g List.mem_cons_self
    have hp := prefixBlock hk hL g.1 g.2 d wt o hg1 hg2 hg3 hg4
    have hphi : phi wt ≤ 1 := by unfold phi; split <;> omega
    have hwr : g.1.length * (if g.2 < P.T then 1 else 0)
        + g.1.length * (P.T - 1 - g.2) = g.1.length * (P.T - g.2) := by
      rw [← Nat.mul_add]
      congr 1
      split <;> omega
    refine (hp.trans (l' := P.T + csum P.L todo - (if g.2 % P.L = 1 then 1 else 0))
      (w' := wsum (fun l => P.T - l) todo + wsum (fun l => P.T - 1 - l) (done ++ [g]))
      (r' := wsum (fun l => P.T - l) todo + wsum (fun l => P.T - l) (done ++ [g]))
      (Q' := fun c => (∀ s, s ∈ A0 → s ∈ c.out) ∧
        (∀ h, h ∈ done ++ g :: todo → ∀ s, s ∈ h.1 → s ∈ c.out)) fun c hc => ?_).weaken
      (by
        simp only [csum, cost]
        split <;> omega)
      (by
        simp only [wsum, wsum_append, Nat.add_zero]
        omega)
      (by
        simp only [wsum, wsum_append, Nat.add_zero]
        omega)
    obtain ⟨c1, c2, c3, c4⟩ := hc
    obtain ⟨chip, dram, wt', out⟩ := c
    dsimp only at c1 c2
    subst c1 c2
    have hi := ih (done ++ [g]) dram (some ((g.2 - 1) % P.L)) out
      (fun h hh => htodo h (List.mem_cons_of_mem _ hh)) (by
        intro h hh
        cases List.mem_append.mp hh with
        | inl hh =>
          exact ⟨(hdone h hh).1, fun s hs =>
            ⟨((hdone h hh).2 s hs).1, ((hdone h hh).2 s hs).2.grows c4⟩⟩
        | inr hh =>
          have e := List.mem_singleton.mp hh
          subst e
          exact ⟨hg3, fun s hs => ⟨hg4 s hs, c3 s hs⟩⟩)
    refine (hi.mono fun c hc => ?_).weaken ?_ rfl rfl
    · exact ⟨hc.1, fun h hh => hc.2 h (by simpa using hh)⟩
    · have : (if g.2 % P.L = 1 then 1 else 0) ≤ phi (some ((g.2 - 1) % P.L)) := by
        split
        · rename_i h
          have e : (g.2 - 1) % P.L = 0 := by
            have h3 := Nat.div_add_mod g.2 P.L
            have e : g.2 - 1 = P.L * (g.2 / P.L) := by omega
            rw [e, Nat.mul_mod_right]
          simp only [phi, e, ite_true, Nat.le_refl]
        · exact Nat.zero_le _
      omega

/-- Blocks given by (size, prefix length), numbered consecutively from `a`. -/
def mk : Nat → List (Nat × Nat) → List (List Nat × Nat)
  | _, [] => []
  | a, g :: gs => (List.range' a g.1, g.2) :: mk (a + g.1) gs

def total : List (Nat × Nat) → Nat
  | [] => 0
  | g :: gs => g.1 + total gs

def ssum (f : Nat → Nat) : List (Nat × Nat) → Nat
  | [] => 0
  | g :: gs => g.1 * f g.2 + ssum f gs

def scost (L : Nat) : List (Nat × Nat) → Nat
  | [] => 0
  | g :: gs => cost L g.2 + scost L gs

theorem wsum_mk (f : Nat → Nat) (a : Nat) (gs : List (Nat × Nat)) :
    wsum f (mk a gs) = ssum f gs := by
  induction gs generalizing a with
  | nil => rfl
  | cons g gs ih => simp only [mk, wsum, ssum, ih, List.length_range']

theorem csum_mk (L a : Nat) (gs : List (Nat × Nat)) : csum L (mk a gs) = scost L gs := by
  induction gs generalizing a with
  | nil => rfl
  | cons g gs ih => simp only [mk, csum, scost, ih]

theorem mk_spec {N T : Nat} (gs : List (Nat × Nat)) (a : Nat)
    (h : ∀ g, g ∈ gs → g.1 ≤ N ∧ 1 ≤ g.2 ∧ g.2 ≤ T) :
    ∀ b, b ∈ mk a gs → b.1.length ≤ N ∧ 1 ≤ b.2 ∧ b.2 ≤ T ∧ ∀ s, s ∈ b.1 → s < a + total gs := by
  induction gs generalizing a with
  | nil => exact fun b hb => absurd hb List.not_mem_nil
  | cons g gs ih =>
    intro b hb
    unfold mk at hb
    unfold total
    cases List.mem_cons.mp hb with
    | inl e =>
      subst e
      obtain ⟨x, y, z⟩ := h g List.mem_cons_self
      refine ⟨by rwa [List.length_range'], y, z, fun s hs => ?_⟩
      have := List.mem_range'_1.mp hs
      omega
    | inr hb =>
      obtain ⟨x, y, z, w⟩ := ih (a + g.1) (fun g hg => h g (List.mem_cons_of_mem _ hg)) b hb
      exact ⟨x, y, z, fun s hs => by have := w s hs; omega⟩

theorem mk_cover (gs : List (Nat × Nat)) (a s : Nat) (h1 : a ≤ s) (h2 : s < a + total gs) :
    ∃ b, b ∈ mk a gs ∧ s ∈ b.1 := by
  induction gs generalizing a with
  | nil => exact absurd h2 (show ¬ s < a + 0 by omega)
  | cons g gs ih =>
    unfold total at h2
    unfold mk
    by_cases h : s < a + g.1
    · exact ⟨_, List.mem_cons_self, List.mem_range'_1.mpr ⟨h1, h⟩⟩
    · obtain ⟨b, hb, hs⟩ := ih (a + g.1) (by omega) (by omega)
      exact ⟨b, List.mem_cons_of_mem _ hb, hs⟩

/-- Extra weight loads at the end are harmless. -/
theorem pad {P : SParams} (hL : 0 < P.L) (n : Nat) (σ : SMem) (hf : Fits P σ) :
    ∃ τ, Exec P σ (List.replicate n (.load 0)) τ ∧ τ.out = σ.out ∧
      loads (List.replicate n (.load 0)) = n ∧ writes (List.replicate n (.load 0)) = 0 ∧
      reads (List.replicate n (.load 0)) = 0 := by
  induction n generalizing σ with
  | zero => exact ⟨σ, .nil σ, rfl, rfl, rfl, rfl⟩
  | succ n ih =>
    have hf' : Fits P (σ.apply P.T (.load 0)) := hf
    obtain ⟨τ, e, ho, a, b, c⟩ := ih (σ.apply P.T (.load 0)) hf'
    refine ⟨τ, .cons (m := .load 0) hL hf' e, ho, ?_, ?_, ?_⟩
    · exact (List.countP_cons_of_pos (by rfl)).trans (congrArg (· + 1) a)
    · exact (List.countP_cons_of_neg (by simp [SMove.isWrite])).trans b
    · exact (List.countP_cons_of_neg (by simp [SMove.isRead])).trans c

/-- A pooled run from the empty state that emits everything gives a schedule with exactly
`H` loads. -/
theorem finish {P : SParams} (hL : 0 < P.L) {H B l : Nat}
    (h : Reach P ⟨[], [], none, []⟩ (fun c => ∀ s, s < P.S → s ∈ c.out) l B B) (hl : l ≤ H) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = B ∧ reads ms = B := by
  have hinit : Sim P ⟨[], [], none, []⟩ SMem.init :=
    ⟨rfl, rfl, rfl, List.Perm.nil, Nat.zero_le _, Nat.zero_le _⟩
  obtain ⟨ms, τ, c, e, hs, hq, a, b, r⟩ := h SMem.init hinit
  obtain ⟨τ', e', ho, a', b', r'⟩ := pad hL (H - loads ms) τ hs.2.2.2.2
  refine ⟨ms ++ List.replicate (H - loads ms) (.load 0), ⟨τ', exec_append e e', ?_⟩, ?_, ?_, ?_⟩
  · intro s hsS
    rw [ho, hs.2.2.1]
    exact hq s hsS
  · rw [loads_append, a']; omega
  · rw [writes_append, b', b, Nat.add_zero]
  · rw [reads_append, r', r, Nat.add_zero]

/-- The block schedule: a main block of `n0` samples and prefix blocks `gs`. -/
theorem block_schedule {P : SParams} (hk : 1 ≤ P.k) (hL : 0 < P.L) (hT : 1 ≤ P.T)
    (n0 : Nat) (gs : List (Nat × Nat)) (h0 : 1 ≤ n0) (h0N : n0 ≤ P.N)
    (hgs : ∀ g, g ∈ gs → g.1 ≤ P.N ∧ 1 ≤ g.2 ∧ g.2 ≤ P.T) (hS : P.S = n0 + total gs)
    {H B : Nat} (hH : P.T + scost P.L gs ≤ H) (hB : ssum (fun l => P.T - l) gs = B) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = B ∧ reads ms = B := by
  have h := blocks hk hL hT (List.range' 0 n0) (by rwa [List.length_range'])
    (by rwa [List.length_range']) (fun s hs => by have := List.mem_range'_1.mp hs; omega)
    (mk n0 gs) [] [] none [] (by
      intro g hg
      obtain ⟨a, b, c, e⟩ := mk_spec gs n0 hgs g hg
      exact ⟨a, b, c, fun s hs => hS ▸ e s hs⟩) (fun g hg => absurd hg List.not_mem_nil)
  rw [csum_mk] at h
  simp only [wsum_mk, wsum, Nat.add_zero, hB] at h
  refine finish hL (h.mono fun c hq s hsS => ?_) (Nat.le_trans (Nat.sub_le _ _) hH)
  by_cases h : s < n0
  · exact hq.1 s (List.mem_range'_1.mpr ⟨Nat.zero_le _, by omega⟩)
  · obtain ⟨g, hg, hsg⟩ := mk_cover gs n0 s (by omega) (by omega)
    exact hq.2 g hg s hsg

end W1.Spill.Upper
