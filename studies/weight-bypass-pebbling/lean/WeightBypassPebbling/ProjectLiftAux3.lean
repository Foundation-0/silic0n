/- The lifted schedule: one topological order run for all samples at once. -/
import WeightBypassPebbling.ProjectLiftAux2

namespace W1.Proj

theorem exec_append {P : Params} {σ τ υ : Mem} {a c : List Move} (h : Exec P σ a τ)
    (h' : Exec P τ c υ) : Exec P σ (a ++ c) υ := by
  induction h with
  | nil => exact h'
  | cons he hf _ ih => exact .cons he hf (ih h')

theorem exec_one {P : Params} {σ : Mem} {m : Move} (he : Enabled P σ m)
    (hf : Fits P (σ.apply m)) : Exec P σ [m] (σ.apply m) :=
  .cons he hf (.nil _)

theorem mem_erase_iff {l : List Val} (h : l.Nodup) {a v : Val} :
    v ∈ l.erase a ↔ v ∈ l ∧ v ≠ a := by
  constructor
  · intro hv
    exact ⟨mem_of_mem_erase' hv, fun e => (nodup_erase' h).2 (e ▸ hv)⟩
  · intro ⟨h1, h2⟩
    exact mem_erase_of_ne' h2 h1

theorem erase_le (a : Val) (l : List Val) : (l.erase a).length ≤ l.length :=
  List.length_erase_le

/-- A list of moves that neither cross to DRAM nor matter for the traffic counts. -/
def Silent (ms : List Move) : Prop :=
  dramCost ms = 0 ∧ (∀ v, ms.count (.read v) = 0) ∧ ∀ v, ms.count (.write v) = 0

theorem silent_map {f : Val → Move} (h0 : ∀ v, (f v).cost = 0) (hr : ∀ u v, f u ≠ .read v)
    (hw : ∀ u v, f u ≠ .write v) (l : List Val) : Silent (l.map f) := by
  refine ⟨?_, fun v => List.count_eq_zero.mpr (fun h => ?_),
    fun v => List.count_eq_zero.mpr (fun h => ?_)⟩
  · induction l with
    | nil => rfl
    | cons a l ih => rw [List.map_cons, dramCost_cons, h0, ih]
  · obtain ⟨u, _, e⟩ := List.mem_map.mp h
    exact hr _ _ e
  · obtain ⟨u, _, e⟩ := List.mem_map.mp h
    exact hw _ _ e

theorem drop_greens {P : Params} (l : List Val) (hl : l.Nodup) (σ : Mem)
    (hs : σ.sram.length ≤ P.M1) (hg : σ.green.Nodup) (hlen : σ.green.length ≤ P.p)
    (hsub : ∀ v, v ∈ l → v ∈ σ.green) :
    ∃ g, Exec P σ (l.map .dropGreen) { σ with green := g } ∧ g.Nodup ∧ g.length ≤ P.p ∧
      ∀ v, v ∈ g ↔ v ∈ σ.green ∧ v ∉ l := by
  induction l generalizing σ with
  | nil =>
    exact ⟨σ.green, .nil _, hg, hlen, fun v => ⟨fun h => ⟨h, List.not_mem_nil⟩, fun h => h.1⟩⟩
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    have ha := hsub a List.mem_cons_self
    have hlen' : (σ.green.erase a).length ≤ P.p := Nat.le_trans (erase_le _ _) hlen
    obtain ⟨g, he, gn, gl, gm⟩ := ih hc.2 { σ with green := σ.green.erase a } hs
      (nodup_erase' hg).1 hlen' (fun v hv => (mem_erase_iff hg).mpr
        ⟨hsub v (List.mem_cons_of_mem _ hv), fun e => hc.1 (e ▸ hv)⟩)
    refine ⟨g, .cons (m := .dropGreen a) ha ⟨hs, hlen'⟩ he, gn, gl, fun v => ?_⟩
    rw [gm]
    show v ∈ σ.green.erase a ∧ v ∉ l ↔ _
    rw [mem_erase_iff hg, List.mem_cons, not_or, and_assoc]

theorem drop_srams {P : Params} (l : List Val) (hl : l.Nodup) (σ : Mem)
    (hs : σ.sram.length ≤ P.M1) (hg : σ.sram.Nodup) (hlen : σ.green.length ≤ P.p)
    (hsub : ∀ v, v ∈ l → v ∈ σ.sram) :
    ∃ a, Exec P σ (l.map .dropSram) { σ with sram := a } ∧ a.Nodup ∧ a.length ≤ P.M1 ∧
      ∀ v, v ∈ a ↔ v ∈ σ.sram ∧ v ∉ l := by
  induction l generalizing σ with
  | nil =>
    exact ⟨σ.sram, .nil _, hg, hs, fun v => ⟨fun h => ⟨h, List.not_mem_nil⟩, fun h => h.1⟩⟩
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    have ha := hsub a List.mem_cons_self
    have hlen' : (σ.sram.erase a).length ≤ P.M1 := Nat.le_trans (erase_le _ _) hs
    obtain ⟨g, he, gn, gl, gm⟩ := ih hc.2 { σ with sram := σ.sram.erase a } hlen'
      (nodup_erase' hg).1 hlen (fun v hv => (mem_erase_iff hg).mpr
        ⟨hsub v (List.mem_cons_of_mem _ hv), fun e => hc.1 (e ▸ hv)⟩)
    refine ⟨g, .cons (m := .dropSram a) ha ⟨hlen', hlen⟩ he, gn, gl, fun v => ?_⟩
    rw [gm]
    show v ∈ σ.sram.erase a ∧ v ∉ l ↔ _
    rw [mem_erase_iff hg, List.mem_cons, not_or, and_assoc]

theorem read_greens {P : Params} (hgw : P.greenWeights = true) (l : List Val) (hl : l.Nodup)
    (σ : Mem) (hs : σ.sram.length ≤ P.M1) (hg : σ.green.Nodup)
    (hlen : σ.green.length + l.length ≤ P.p)
    (hsub : ∀ v, v ∈ l → v ∈ σ.blue) (hnew : ∀ v, v ∈ l → v ∉ σ.green) :
    ∃ g, Exec P σ (l.map .readGreen) { σ with green := g } ∧ g.Nodup ∧
      ∀ v, v ∈ g ↔ v ∈ σ.green ∨ v ∈ l := by
  induction l generalizing σ with
  | nil =>
    exact ⟨σ.green, .nil _, hg, fun v => ⟨.inl, fun h => h.elim id
      (fun h => absurd h List.not_mem_nil)⟩⟩
  | cons a l ih =>
    have hc := List.nodup_cons.mp hl
    have hlen1 : (a :: σ.green).length + l.length ≤ P.p := by
      simp only [List.length_cons] at hlen ⊢; omega
    obtain ⟨g, he, gn, gm⟩ := ih hc.2 { σ with green := a :: σ.green } hs
      (List.nodup_cons.mpr ⟨hnew a List.mem_cons_self, hg⟩) hlen1
      (fun v hv => hsub v (List.mem_cons_of_mem _ hv))
      (fun v hv hm => by
        cases List.mem_cons.mp hm with
        | inl e => exact hc.1 (e ▸ hv)
        | inr e => exact hnew v (List.mem_cons_of_mem _ hv) e)
    have hfit : Fits P (σ.apply (.readGreen a)) := ⟨hs, by
      show (a :: σ.green).length ≤ P.p
      omega⟩
    refine ⟨g, .cons (m := .readGreen a) ⟨hsub a List.mem_cons_self, fun _ => hgw⟩ hfit he,
      gn, fun v => ?_⟩
    rw [gm]
    show v ∈ a :: σ.green ∨ v ∈ l ↔ _
    rw [List.mem_cons, List.mem_cons]
    constructor
    · rintro ((h | h) | h)
      · exact .inr (.inl h)
      · exact .inl h
      · exact .inr (.inr h)
    · rintro (h | h | h)
      · exact .inl (.inr h)
      · exact .inl (.inl h)
      · exact .inr h

/-! one sample, one MAC -/

def newIn (P : Params) (D : List Mac) (x : Mac) : Bool :=
  x.layer == 0 && !used P.d D x.col

def final (P : Params) (x : Mac) : Bool := x.layer == P.T - 1 && x.col + 1 == P.d

/-- `Dn D x n s`: the MACs sample `s` has run once samples below `n` have run `x`. -/
def Dn (D : List Mac) (x : Mac) (n s : Nat) : List Mac := if s < n then D ++ [x] else D

/-- Green, blue and the fixed SRAM contents `R` while the samples run `x`. -/
structure Mid3 (P : Params) (m : Bool) (D : List Mac) (x : Mac) (R : List Val) (n : Nat)
    (σ : Mem) : Prop where
  sram : σ.sram = R
  gn : σ.green.Nodup
  gm : ∀ v, v ∈ σ.green ↔ v ∈ base P m ∨ keepB P (Dn D x n (smp v)) v = true
  gl : σ.green.length ≤ P.p
  src : ∀ v, v ∈ sources P → v ∈ σ.blue
  out : ∀ s, s < P.S → ∀ i, i < P.d → prog (Dn D x n s) (P.T - 1) i = P.d →
    output P s i ∈ σ.blue

theorem operand_exec {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {s : Nat}
    (hs : s < P.S) {σ : Mem} (hsl : σ.sram.length + 1 ≤ P.M1) (hgl : σ.green.length ≤ P.p)
    (src : ∀ v, v ∈ sources P → v ∈ σ.blue)
    (hg : ∀ v, keepB P D v = true → smp v = s → v ∈ σ.green)
    (hfit : newIn P D x = true → (Val.input s x.col :: σ.green).length ≤ P.p) :
    ∃ ms, Exec P σ ms
        { σ with
          sram := operand P.d s x.layer x.col :: σ.sram
          green := if newIn P D x then .input s x.col :: σ.green else σ.green } ∧
      dramCost ms = (if newIn P D x then 1 else 0) ∧
      (∀ v, ms.count (.read v) = if newIn P D x = true ∧ .input s x.col = v then 1 else 0) ∧
      ∀ v, ms.count (.write v) = 0 := by
  have hcol : x.col < P.d := N.valid.2.2
  have hsl' : ∀ v : Val, (v :: σ.sram).length ≤ P.M1 := fun v => by
    rw [List.length_cons]; exact hsl
  cases hl : x.layer with
  | zero =>
    cases hu : used P.d D x.col with
    | true =>
      have e : newIn P D x = false := by unfold newIn; rw [hl, hu]; rfl
      have hk : keepB P D (.input s x.col) = true :=
        keep_input.mpr ⟨hs, hcol, hu, N.notFull (by omega)⟩
      refine ⟨[.toSram (.input s x.col)], ?_, ?_, fun v => ?_, fun v => ?_⟩
      · rw [e]
        exact exec_one (m := .toSram (.input s x.col)) (hg _ hk rfl) ⟨hsl' _, hgl⟩
      · rw [e]; rfl
      · rw [e]
        simp only [Bool.false_eq_true, false_and, ite_false]
        exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
      · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
    | false =>
      have e : newIn P D x = true := by unfold newIn; rw [hl, hu]; rfl
      have hsrc : Val.input s x.col ∈ sources P := by
        unfold sources
        exact List.mem_append_right _ (List.mem_flatMap.mpr ⟨s, List.mem_range.mpr hs,
          List.mem_map.mpr ⟨x.col, List.mem_range.mpr hcol, rfl⟩⟩)
      refine ⟨[.read (.input s x.col), .toGreen (.input s x.col)], ?_, ?_, fun v => ?_,
        fun v => ?_⟩
      · rw [e]
        refine .cons (m := .read (.input s x.col)) (src _ hsrc) ⟨hsl' _, hgl⟩
          (exec_one (m := .toGreen (.input s x.col)) ⟨List.mem_cons_self,
            fun h => Bool.noConfusion h⟩ ⟨hsl' _, hfit e⟩)
      · rw [e]; rfl
      · rw [e]
        simp only [true_and]
        by_cases hv : Val.input s x.col = v
        · subst hv
          rw [ite_eq_left rfl, List.count_cons_self, List.count_cons_of_ne
            (fun h => Move.noConfusion h), List.count_nil]
        · rw [ite_eq_right hv]
          refine List.count_eq_zero.mpr (fun h => ?_)
          simp only [List.mem_cons, List.not_mem_nil, or_false, reduceCtorEq, Move.read.injEq] at h
          exact hv h.symm
      · refine List.count_eq_zero.mpr (fun h => ?_)
        simp only [List.mem_cons, List.not_mem_nil, or_false, reduceCtorEq] at h
  | succ t =>
    have e : newIn P D x = false := by unfold newIn; rw [hl]; rfl
    have hk : keepB P D (.acc s t x.col P.d) = true := by
      have := N.valid.1
      refine keep_acc.mpr ⟨hs, by omega, hcol, (N.prevCol hl).symm, N.d_pos, ?_⟩
      exact N.notFull (by omega)
    refine ⟨[.toSram (.acc s t x.col P.d)], ?_, ?_, fun v => ?_, fun v => ?_⟩
    · rw [e]
      exact exec_one (m := .toSram (.acc s t x.col P.d)) (hg _ hk rfl) ⟨hsl' _, hgl⟩
    · rw [e]; rfl
    · rw [e]
      simp only [Bool.false_eq_true, false_and, ite_false]
      exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
    · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))

theorem acc_exec {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {s : Nat}
    (hs : s < P.S) {σ : Mem} (hsl : σ.sram.length + 1 ≤ P.M1) (hgl : σ.green.length ≤ P.p)
    (hg : x.col ≠ 0 → Val.acc s x.layer x.row x.col ∈ σ.green) :
    ∃ ms, Exec P σ ms
        { σ with
          sram := .acc s x.layer x.row x.col :: σ.sram
          green := if x.col = 0 then σ.green
            else σ.green.erase (.acc s x.layer x.row x.col) } ∧ Silent ms := by
  have hsl' : ∀ v : Val, (v :: σ.sram).length ≤ P.M1 := fun v => by
    rw [List.length_cons]; exact hsl
  by_cases h0 : x.col = 0
  · refine ⟨[.zero s x.layer x.row], ?_, rfl, fun v => ?_, fun v => ?_⟩
    · rw [ite_eq_left h0, h0]
      exact exec_one (m := .zero s x.layer x.row) ⟨hs, N.valid.1, N.valid.2.1⟩ ⟨hsl' _, hgl⟩
    · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
    · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
  · refine ⟨[.toSram (.acc s x.layer x.row x.col), .dropGreen (.acc s x.layer x.row x.col)],
      ?_, rfl, fun v => ?_, fun v => ?_⟩
    · rw [ite_eq_right h0]
      refine .cons (m := .toSram (.acc s x.layer x.row x.col)) (hg h0) ⟨hsl' _, hgl⟩
        (exec_one (m := .dropGreen (.acc s x.layer x.row x.col)) (hg h0)
          ⟨hsl' _, Nat.le_trans (erase_le _ _) hgl⟩)
    · refine List.count_eq_zero.mpr (fun h => ?_)
      simp only [List.mem_cons, List.not_mem_nil, or_false, reduceCtorEq] at h
    · refine List.count_eq_zero.mpr (fun h => ?_)
      simp only [List.mem_cons, List.not_mem_nil, or_false, reduceCtorEq] at h

theorem finish_exec {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) {s : Nat}
    (hs : s < P.S) {R g blue : List Val} {op : Val} (hR : R.length + 2 ≤ P.M1)
    (hw : wt (x.page P.L) ∈ R) (hop : op = operand P.d s x.layer x.col)
    (hgl : g.length ≤ P.p)
    (hgl' : (Val.acc s x.layer x.row (x.col + 1) :: g).length ≤ P.p) :
    ∃ ms blue', Exec P ⟨.acc s x.layer x.row x.col :: op :: R, g, blue⟩ ms
        ⟨R, .acc s x.layer x.row (x.col + 1) :: g, blue'⟩ ∧
      (∀ v, v ∈ blue → v ∈ blue') ∧
      (final P x = true → Val.acc s x.layer x.row (x.col + 1) ∈ blue') ∧
      dramCost ms = (if final P x then 1 else 0) ∧
      (∀ v, ms.count (.read v) = 0) ∧
      ∀ v, ms.count (.write v) =
        if final P x = true ∧ .acc s x.layer x.row (x.col + 1) = v then 1 else 0 := by
  generalize hnew : Val.acc s x.layer x.row (x.col + 1) = new at hgl'
  generalize hold : Val.acc s x.layer x.row x.col = old
  have l2 : ∀ a c : Val, (a :: c :: R).length ≤ P.M1 := fun a c => hR
  have l1 : ∀ a : Val, (a :: R).length ≤ P.M1 := fun a => by
    rw [List.length_cons]; omega
  have l0 : R.length ≤ P.M1 := by omega
  have emac : Mem.apply ⟨old :: op :: R, g, blue⟩ (.mac s x.layer x.row x.col)
      = ⟨new :: op :: R, g, blue⟩ := by
    simp only [Mem.apply, hold, hnew, List.erase_cons_head]
  have hmac : Exec P ⟨old :: op :: R, g, blue⟩
      [.mac s x.layer x.row x.col, .toGreen new] ⟨new :: op :: R, new :: g, blue⟩ := by
    refine .cons (m := .mac s x.layer x.row x.col) ?_ (by rw [emac]; exact ⟨l2 _ _, hgl⟩) ?_
    · refine ⟨⟨hs, N.valid.1, N.valid.2.1, N.valid.2.2⟩, ?_, ?_, ?_⟩
      · exact List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hw)
      · rw [← hop]; exact List.mem_cons_of_mem _ List.mem_cons_self
      · rw [hold]; exact List.mem_cons_self
    · rw [emac]
      refine exec_one (m := .toGreen new) ⟨List.mem_cons_self, fun h => ?_⟩ ⟨l2 _ _, hgl'⟩
      rw [← hnew] at h; exact Bool.noConfusion h
  have hdrop : ∀ blue' : List Val, Exec P ⟨new :: op :: R, new :: g, blue'⟩
      [.dropSram new, .dropSram op] ⟨R, new :: g, blue'⟩ := by
    intro blue'
    have e1 : Mem.apply ⟨new :: op :: R, new :: g, blue'⟩ (.dropSram new)
        = ⟨op :: R, new :: g, blue'⟩ := by
      simp only [Mem.apply, List.erase_cons_head]
    have e2 : Mem.apply ⟨op :: R, new :: g, blue'⟩ (.dropSram op) = ⟨R, new :: g, blue'⟩ := by
      simp only [Mem.apply, List.erase_cons_head]
    refine .cons (m := .dropSram new) List.mem_cons_self (by rw [e1]; exact ⟨l1 _, hgl'⟩) ?_
    rw [e1]
    refine .cons (m := .dropSram op) List.mem_cons_self (by rw [e2]; exact ⟨l0, hgl'⟩) ?_
    rw [e2]; exact .nil _
  cases hf : final P x with
  | false =>
    refine ⟨[.mac s x.layer x.row x.col, .toGreen new] ++ [.dropSram new, .dropSram op], blue,
      exec_append hmac (hdrop _), fun _ h => h, fun h => Bool.noConfusion h, rfl,
      fun v => ?_, fun v => ?_⟩
    · refine List.count_eq_zero.mpr (fun h => ?_)
      simp only [List.cons_append, List.nil_append, List.mem_cons, List.not_mem_nil, or_false,
        reduceCtorEq] at h
    · simp only [Bool.false_eq_true, false_and, ite_false]
      refine List.count_eq_zero.mpr (fun h => ?_)
      simp only [List.cons_append, List.nil_append, List.mem_cons, List.not_mem_nil, or_false,
        reduceCtorEq] at h
  | true =>
    have hwr : Exec P ⟨new :: op :: R, new :: g, blue⟩ [.write new]
        ⟨new :: op :: R, new :: g, new :: blue⟩ :=
      exec_one (m := .write new) List.mem_cons_self ⟨l2 _ _, hgl'⟩
    refine ⟨[.mac s x.layer x.row x.col, .toGreen new] ++ ([.write new] ++
      [.dropSram new, .dropSram op]), new :: blue, exec_append hmac (exec_append hwr (hdrop _)),
      fun _ h => List.mem_cons_of_mem _ h, fun _ => List.mem_cons_self, rfl, fun v => ?_,
      fun v => ?_⟩
    · refine List.count_eq_zero.mpr (fun h => ?_)
      simp only [List.cons_append, List.nil_append, List.mem_cons, List.not_mem_nil, or_false,
        reduceCtorEq] at h
    · simp only [true_and, List.cons_append, List.nil_append]
      rw [List.count_cons_of_ne (fun h => Move.noConfusion h),
        List.count_cons_of_ne (fun h => Move.noConfusion h)]
      have z : List.count (Move.write v) [.dropSram new, .dropSram op] = 0 := by
        refine List.count_eq_zero.mpr (fun h => ?_)
        simp only [List.mem_cons, List.not_mem_nil, or_false, reduceCtorEq] at h
      by_cases hv : new = v
      · subst hv
        rw [List.count_cons_self, z, ite_eq_left rfl]
      · rw [List.count_cons_of_ne (fun h => hv (Move.write.inj h)), z, ite_eq_right hv]

theorem sample_exec {P : Params} {m : Bool} {D : List Mac} {x : Mac} (N : Next P D x)
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p)
    {R : List Val} (hR : R.length + 2 ≤ P.M1) (hw : wt (x.page P.L) ∈ R)
    {s : Nat} (hs : s < P.S) {σ : Mem} (I : Mid3 P m D x R s σ) :
    ∃ ms τ, Exec P σ ms τ ∧ Mid3 P m D x R (s + 1) τ ∧
      dramCost ms = (if newIn P D x then 1 else 0) + (if final P x then 1 else 0) ∧
      (∀ v, ms.count (.read v) = if newIn P D x = true ∧ .input s x.col = v then 1 else 0) ∧
      ∀ v, ms.count (.write v) =
        if final P x = true ∧ .acc s x.layer x.row (x.col + 1) = v then 1 else 0 := by
  obtain ⟨sram, green, blue⟩ := σ
  have e : R = sram := I.sram.symm
  subst e
  have gn : green.Nodup := I.gn
  have gm : ∀ v, v ∈ green ↔ v ∈ base P m ∨ keepB P (Dn D x s (smp v)) v = true := I.gm
  have keepD : ∀ v, keepB P D v = true → smp v = s → v ∈ green := by
    intro v hv he
    refine (gm v).mpr (.inr ?_)
    unfold Dn
    rw [he, ite_eq_right (Nat.lt_irrefl s)]; exact hv
  -- the values present before the old accumulator leaves
  have qA : ∀ v, v ∈ green → Q P m D x (fun a => decide (a < s)) v := by
    intro v hv
    rcases (gm v).mp hv with h | h
    · exact .inl h
    refine .inr ?_
    unfold Dn at h
    by_cases hlt : smp v < s
    · rw [ite_eq_left hlt] at h
      have nw : v.isWeight = false := by
        cases v
        · exact Bool.noConfusion h
        · rfl
        · rfl
      refine ⟨nw, Nat.lt_trans hlt hs, .inl ⟨decide_eq_true hlt, ?_⟩⟩
      rcases keep_next N h with h | h
      · exact .inr h
      · exact .inl ⟨h.2, h.1⟩
    · rw [ite_eq_right hlt] at h
      cases v with
      | weight => exact Bool.noConfusion h
      | input a k =>
        exact ⟨rfl, (keep_input.mp h).1, .inr ⟨decide_eq_false hlt, .inl h⟩⟩
      | acc a t i k =>
        exact ⟨rfl, (keep_acc.mp h).1, .inr ⟨decide_eq_false hlt, .inl h⟩⟩
  have newin : newIn P D x = true → x.layer = 0 ∧ used P.d D x.col = false := by
    intro h
    unfold newIn at h
    rw [Bool.and_eq_true, nbeq, Bool.not_eq_true'] at h
    exact h
  have inNot : newIn P D x = true → Val.input s x.col ∉ green := by
    intro h hm
    rcases (gm _).mp hm with hb | hk
    · exact Bool.noConfusion (base_weight hb)
    · unfold Dn smp at hk
      rw [ite_eq_right (Nat.lt_irrefl s)] at hk
      have := (keep_input.mp hk).2.2.1
      rw [(newin h).2] at this; exact Bool.noConfusion this
  generalize hgA : (if newIn P D x then Val.input s x.col :: green else green) = gA
  have mA : ∀ v, v ∈ gA → v ∈ green ∨ newIn P D x = true ∧ v = .input s x.col := by
    intro v hv
    rw [← hgA] at hv
    cases h : newIn P D x
    · rw [h] at hv; exact .inl hv
    · rw [h] at hv
      cases List.mem_cons.mp hv with
      | inl e => exact .inr ⟨rfl, e⟩
      | inr e => exact .inl e
  have subA : ∀ v, v ∈ green → v ∈ gA := by
    intro v hv
    rw [← hgA]
    cases newIn P D x
    · exact hv
    · exact List.mem_cons_of_mem _ hv
  have nA : gA.Nodup := by
    rw [← hgA]
    cases h : newIn P D x
    · exact gn
    · exact List.nodup_cons.mpr ⟨inNot h, gn⟩
  have qA' : ∀ v, v ∈ gA → Q P m D x (fun a => decide (a < s)) v := by
    intro v hv
    rcases mA v hv with h | ⟨h, rfl⟩
    · exact qA v h
    · exact .inr ⟨rfl, hs, .inr ⟨decide_eq_false (Nat.lt_irrefl s),
        .inr ⟨(newin h).1, rfl⟩⟩⟩
  have lA : gA.length ≤ P.p := cap N hp nA qA'
  have m1 : R.length + 1 ≤ P.M1 := by omega
  obtain ⟨msA, eA, cA, rA, wA⟩ := operand_exec N hs (σ := ⟨R, green, blue⟩) m1
    I.gl I.src keepD (fun h => by
      rw [h, ite_eq_left rfl] at hgA
      show (Val.input s x.col :: green).length ≤ P.p
      rw [hgA]; exact lA)
  replace eA : Exec P ⟨R, green, blue⟩ msA
      ⟨operand P.d s x.layer x.col :: R, gA, blue⟩ := hgA ▸ eA
  have oldG : x.col ≠ 0 → Val.acc s x.layer x.row x.col ∈ gA := by
    intro h
    refine subA _ (keepD _ (keep_acc.mpr ⟨hs, N.valid.1, N.valid.2.1, N.col.symm,
      Nat.pos_of_ne_zero h, N.notFull (Nat.le_succ _)⟩) rfl)
  obtain ⟨msB, eB, sB⟩ := acc_exec N hs (σ := ⟨operand P.d s x.layer x.col :: R, gA, blue⟩)
    (by show (R.length + 1) + 1 ≤ P.M1; omega) lA oldG
  generalize hgB : (if x.col = 0 then gA else gA.erase (.acc s x.layer x.row x.col)) = gB
  replace eB : Exec P ⟨operand P.d s x.layer x.col :: R, gA, blue⟩ msB
      ⟨.acc s x.layer x.row x.col :: operand P.d s x.layer x.col :: R, gB, blue⟩ := hgB ▸ eB
  have oldNot : x.col = 0 → Val.acc s x.layer x.row x.col ∉ gA := by
    intro h hm
    rcases mA _ hm with hm | ⟨_, e⟩
    · rcases (gm _).mp hm with hb | hk
      · exact Bool.noConfusion (base_weight hb)
      · unfold Dn smp at hk
        rw [ite_eq_right (Nat.lt_irrefl s)] at hk
        have := (keep_acc.mp hk).2.2.2.2.1
        omega
    · exact Val.noConfusion e
  have mB : ∀ v, v ∈ gB ↔ v ∈ gA ∧ v ≠ .acc s x.layer x.row x.col := by
    intro v
    rw [← hgB]
    by_cases h : x.col = 0
    · rw [ite_eq_left h]
      exact ⟨fun hv => ⟨hv, fun e => oldNot h (e ▸ hv)⟩, fun hv => hv.1⟩
    · rw [ite_eq_right h]; exact mem_erase_iff nA
  have nB : gB.Nodup := by
    rw [← hgB]
    by_cases h : x.col = 0
    · rw [ite_eq_left h]; exact nA
    · rw [ite_eq_right h]; exact (nodup_erase' nA).1
  have newNot : Val.acc s x.layer x.row (x.col + 1) ∉ gB := by
    intro hm
    rcases mA _ ((mB _).mp hm).1 with hm | ⟨_, e⟩
    · rcases (gm _).mp hm with hb | hk
      · exact Bool.noConfusion (base_weight hb)
      · unfold Dn smp at hk
        rw [ite_eq_right (Nat.lt_irrefl s)] at hk
        have := (keep_acc.mp hk).2.2.2.1
        rw [N.col] at this; omega
    · exact Val.noConfusion e
  have nC : (Val.acc s x.layer x.row (x.col + 1) :: gB).Nodup :=
    List.nodup_cons.mpr ⟨newNot, nB⟩
  have qC : ∀ v, v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB →
      Q P m D x (fun a => decide (a < s + 1)) v := by
    intro v hv
    rcases List.mem_cons.mp hv with rfl | hv
    · exact .inr ⟨rfl, hs, .inl ⟨decide_eq_true (show s < s + 1 by omega), .inr rfl⟩⟩
    obtain ⟨hv, hne⟩ := (mB v).mp hv
    rcases qA' v hv with h | ⟨nw, hS, ⟨h1, h⟩ | ⟨h1, h⟩⟩
    · exact .inl h
    · have hlt : smp v < s := of_decide_eq_true h1
      exact .inr ⟨nw, hS, .inl ⟨decide_eq_true (Nat.lt_succ_of_lt hlt), h⟩⟩
    · have hlt : ¬ smp v < s := of_decide_eq_false h1
      by_cases heq : smp v = s
      · refine .inr ⟨nw, hS, .inl ⟨decide_eq_true (show smp v < s + 1 by omega), .inl ⟨h, ?_⟩⟩⟩
        rw [heq]; exact hne
      · exact .inr ⟨nw, hS, .inr ⟨decide_eq_false (show ¬ smp v < s + 1 by omega), h⟩⟩
  have lC := cap N hp nC qC
  have lB : gB.length ≤ P.p := by
    rw [List.length_cons] at lC; omega
  obtain ⟨msC, blue', eC, bsub, bout, cC, rC, wC⟩ := finish_exec N hs (g := gB) (blue := blue)
    hR hw rfl lB lC
  -- drop what no later MAC needs
  generalize hstale : (Val.acc s x.layer x.row (x.col + 1) :: gB).filter
    (fun v => !v.isWeight && (smp v == s) && !keepB P (D ++ [x]) v) = stale
  have mstale : ∀ v, v ∈ stale ↔ v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB ∧
      v.isWeight = false ∧ smp v = s ∧ keepB P (D ++ [x]) v = false := by
    intro v
    rw [← hstale, List.mem_filter]
    simp only [Bool.and_eq_true, Bool.not_eq_true', nbeq, and_assoc]
  obtain ⟨g, eD, ng, lg, mg⟩ := drop_greens (P := P) stale
    (hstale ▸ List.Pairwise.filter _ nC)
    ⟨R, .acc s x.layer x.row (x.col + 1) :: gB, blue'⟩ (show R.length ≤ P.M1 by omega) nC lC
    (fun v hv => ((mstale v).mp hv).1)
  have sD : Silent (stale.map Move.dropGreen) := silent_map (fun _ => rfl)
    (fun _ _ h => Move.noConfusion h) (fun _ _ h => Move.noConfusion h) _
  refine ⟨msA ++ (msB ++ (msC ++ stale.map Move.dropGreen)), ⟨R, g, blue'⟩,
    exec_append eA (exec_append eB (exec_append eC eD)), ?_, ?_, fun v => ?_, fun v => ?_⟩
  · refine ⟨rfl, ng, fun v => ?_, lg, fun v hv => bsub _ (I.src v hv), fun a ha i hi h => ?_⟩
    · show v ∈ g ↔ _
      rw [mg]
      show v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB ∧ v ∉ stale ↔ _
      rw [mstale]
      by_cases other : v.isWeight = false ∧ smp v = s
      · obtain ⟨nw, hsv⟩ := other
        have eDn : Dn D x (s + 1) (smp v) = D ++ [x] := by
          unfold Dn; rw [hsv, ite_eq_left (Nat.lt_succ_self s)]
        rw [eDn]
        constructor
        · intro ⟨h1, h2⟩
          cases hk : keepB P (D ++ [x]) v
          · exact absurd ⟨h1, nw, hsv, hk⟩ h2
          · exact .inr rfl
        · rintro (h | h)
          · rw [base_weight h] at nw; exact Bool.noConfusion nw
          refine ⟨?_, fun hh => ?_⟩
          · rcases keep_next N h with e | ⟨hne, hmid⟩
            · rw [e, hsv]; exact List.mem_cons_self
            refine List.mem_cons_of_mem _ ((mB v).mpr ⟨?_, hsv ▸ hne⟩)
            rcases hmid with hk | ⟨h0, e⟩
            · exact subA _ (keepD v hk hsv)
            · rw [hsv] at e
              cases hu : used P.d D x.col
              · have : newIn P D x = true := by unfold newIn; rw [h0, hu]; rfl
                rw [e, ← hgA, this]; exact List.mem_cons_self
              · rw [e]
                exact subA _ (keepD _ (keep_input.mpr ⟨hs, N.valid.2.2, hu,
                  N.notFull (by omega)⟩) rfl)
          · rw [h] at hh; exact Bool.noConfusion hh.2.2.2
      · have eDn : keepB P (Dn D x (s + 1) (smp v)) v = keepB P (Dn D x s (smp v)) v := by
          by_cases nw : v.isWeight = false
          · have : smp v ≠ s := fun e => other ⟨nw, e⟩
            unfold Dn
            by_cases hlt : smp v < s
            · rw [ite_eq_left hlt, ite_eq_left (Nat.lt_succ_of_lt hlt)]
            · rw [ite_eq_right hlt, ite_eq_right (by omega)]
          · cases v with
            | weight => rfl
            | input => exact absurd rfl nw
            | acc => exact absurd rfl nw
        rw [eDn, ← gm]
        have h3 : (v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB ∧
            ¬(v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB ∧
              v.isWeight = false ∧ smp v = s ∧ keepB P (D ++ [x]) v = false)) ↔
            v ∈ Val.acc s x.layer x.row (x.col + 1) :: gB :=
          ⟨fun h => h.1, fun h => ⟨h, fun hh => other ⟨hh.2.1, hh.2.2.1⟩⟩⟩
        rw [h3, List.mem_cons, mB]
        constructor
        · rintro (rfl | ⟨hv, _⟩)
          · exact absurd ⟨rfl, rfl⟩ other
          rcases mA v hv with h | ⟨_, rfl⟩
          · exact h
          · exact absurd ⟨rfl, rfl⟩ other
        · intro hv
          refine .inr ⟨subA _ hv, fun e => other ?_⟩
          subst e; exact ⟨rfl, rfl⟩
    · show output P a i ∈ blue'
      unfold Dn at h
      by_cases hlt : a < s
      · rw [ite_eq_left (Nat.lt_succ_of_lt hlt)] at h
        refine bsub _ (I.out a ha i hi ?_)
        unfold Dn; rw [ite_eq_left hlt]; exact h
      · have old : prog D (P.T - 1) i = P.d → output P a i ∈ blue' := by
          intro h'
          refine bsub _ (I.out a ha i hi ?_)
          unfold Dn; rw [ite_eq_right hlt]; exact h'
        by_cases heq : a = s
        · subst heq
          rw [ite_eq_left (Nat.lt_succ_self a), prog_snoc] at h
          by_cases hc : x.layer = P.T - 1 ∧ x.row = i
          · rw [ite_eq_left hc] at h
            obtain ⟨c1, c2⟩ := hc
            have h2 := N.col
            rw [c1, c2] at h2
            have hc1 : x.col + 1 = P.d := by omega
            have hf : final P x = true := by
              unfold final
              rw [Bool.and_eq_true, nbeq, nbeq]; exact ⟨c1, hc1⟩
            have := bout hf
            unfold output
            rw [← c1, ← c2, ← hc1]; exact this
          · rw [ite_eq_right hc] at h
            exact old h
        · rw [ite_eq_right (by omega)] at h
          exact old h
  · rw [dramCost_append, dramCost_append, dramCost_append, cA, sB.1, cC, sD.1]
    omega
  · rw [List.count_append, List.count_append, List.count_append, rA, sB.2.1, rC, sD.2.1]
    omega
  · rw [List.count_append, List.count_append, List.count_append, wA, sB.2.2, wC, sD.2.2]
    omega

end W1.Proj
