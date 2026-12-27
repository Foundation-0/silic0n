/- Projection and lifting: the weight traffic of many samples is that of one sample. -/
import WeightBypassPebbling.ProjectLiftAux3
import WeightBypassPebbling.BarrierObstruction
import WeightBypassPebbling.PeriodicSearch

namespace W1.Proj

theorem topo_down {d T : Nat} {o a c : List Mac} (h : IsTopo d T o) (e : o = a ++ c) :
    Down d T a := by
  subst e
  refine ⟨(List.nodup_append.mp h.nodup).1,
    fun x hx => (h.mem_iff x).mp (List.mem_append_left _ hx), fun x hx y hy => ?_⟩
  obtain ⟨l₁, l₂, e⟩ := List.append_of_mem hx
  have := h.pred_mem l₁ x (l₂ ++ c) (by rw [e, List.append_assoc, List.cons_append]) y hy
  rw [e]; exact List.mem_append_left _ this

theorem topo_next {P : Params} {o D rest : List Mac} {x : Mac} (h : IsTopo P.d P.T o)
    (e : o = D ++ x :: rest) : Next P D x := by
  have hD : Down P.d P.T D := topo_down h e
  have hD' : Down P.d P.T (D ++ [x]) := topo_down h (c := rest) (by
    rw [e, List.append_assoc, List.singleton_append])
  have preds : ∀ y, Pred P.d y x → y ∈ D := h.pred_mem D x rest e
  have valid : x.Valid P.d P.T := hD'.valid x (List.mem_append_right _ List.mem_cons_self)
  have fresh : x ∉ D := fun hx =>
    (List.nodup_append.mp hD'.nodup).2.2 x hx x List.mem_cons_self rfl
  refine ⟨hD, hD', valid, preds, ?_⟩
  obtain ⟨t, i, k⟩ := x
  show prog D t i = k
  have h1 : ¬ k < prog D t i := fun hk => fresh ((mem_iff_prog hD).mpr hk)
  cases k with
  | zero => omega
  | succ k =>
    have := (mem_iff_prog hD).mp (preds ⟨t, i, k⟩ (.inl ⟨rfl, rfl, rfl⟩))
    omega

/-! the all-samples step -/

theorem samples_exec {P : Params} {m : Bool} {D : List Mac} {x : Mac} (N : Next P D x)
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p)
    {R : List Val} (hR : R.length + 2 ≤ P.M1) (hw : wt (x.page P.L) ∈ R)
    {σ : Mem} (I : Mid3 P m D x R 0 σ) : ∀ n, n ≤ P.S →
    ∃ ms τ, Exec P σ ms τ ∧ Mid3 P m D x R n τ ∧
      dramCost ms = n * ((newIn P D x).toNat + (final P x).toNat) ∧
      (∀ a k, ms.count (.read (.input a k)) =
        if a < n then (newIn P D x && k == x.col).toNat else 0) ∧
      ∀ a i, ms.count (.write (output P a i)) =
        if a < n then (final P x && i == x.row).toNat else 0 := by
  intro n
  induction n with
  | zero =>
    intro _
    refine ⟨[], σ, .nil _, I, by rw [Nat.zero_mul]; rfl, fun a k => ?_, fun a i => ?_⟩
    · rw [ite_eq_right (Nat.not_lt_zero a)]; rfl
    · rw [ite_eq_right (Nat.not_lt_zero a)]; rfl
  | succ n ih =>
    intro hn
    obtain ⟨ms, τ, e, J, c, r, w⟩ := ih (by omega)
    obtain ⟨ms', τ', e', J', c', r', w'⟩ := sample_exec N hp hR hw (s := n) (by omega) J
    refine ⟨ms ++ ms', τ', exec_append e e', J', ?_, fun a k => ?_, fun a i => ?_⟩
    · rw [dramCost_append, c, c', Nat.succ_mul]
      cases newIn P D x <;> cases final P x <;> rfl
    · rw [List.count_append, r, r']
      by_cases ha : a = n
      · subst ha
        rw [ite_eq_right (Nat.lt_irrefl a), ite_eq_left (Nat.lt_succ_self a), Nat.zero_add]
        cases hb : newIn P D x
        · rfl
        · by_cases hk : k = x.col
          · subst hk
            rw [ite_eq_left ⟨rfl, rfl⟩, nbeq_self]; rfl
          · rw [ite_eq_right (fun h => by injection h.2 with _ h; exact hk h.symm),
              nbeq_false hk]; rfl
      · have z : ¬ (newIn P D x = true ∧ (Val.input n x.col) = .input a k) := fun h => by
          injection h.2 with h _; exact ha h.symm
        rw [ite_eq_right z, Nat.add_zero]
        by_cases hlt : a < n
        · rw [ite_eq_left hlt, ite_eq_left (Nat.lt_succ_of_lt hlt)]
        · rw [ite_eq_right hlt, ite_eq_right (show ¬ a < n + 1 by omega)]
    · rw [List.count_append, w, w']
      by_cases ha : a = n
      · subst ha
        rw [ite_eq_right (Nat.lt_irrefl a), ite_eq_left (Nat.lt_succ_self a), Nat.zero_add]
        cases hb : final P x
        · rfl
        · have hf := hb
          unfold final at hf
          rw [Bool.and_eq_true, nbeq, nbeq] at hf
          by_cases hi : i = x.row
          · subst hi
            have : Val.acc a x.layer x.row (x.col + 1) = output P a x.row := by
              unfold output; rw [hf.1, hf.2]
            rw [ite_eq_left ⟨rfl, this⟩, nbeq_self]; rfl
          · rw [ite_eq_right (fun h => by
              unfold output at h
              injection h.2 with _ _ h; exact hi h.symm), nbeq_false hi]; rfl
      · have z : ¬ (final P x = true ∧
            (Val.acc n x.layer x.row (x.col + 1)) = output P a i) := fun h => by
          unfold output at h
          injection h.2 with h _; exact ha h.symm
        rw [ite_eq_right z, Nat.add_zero]
        by_cases hlt : a < n
        · rw [ite_eq_left hlt, ite_eq_left (Nat.lt_succ_of_lt hlt)]
        · rw [ite_eq_right hlt, ite_eq_right (show ¬ a < n + 1 by omega)]

/-! the potential: input columns read and output rows finished -/

def doneB (P : Params) (D : List Mac) (i : Nat) : Bool := prog D (P.T - 1) i == P.d

def pot (P : Params) (D : List Mac) : Nat :=
  (List.range P.d).countP (used P.d D) + (List.range P.d).countP (doneB P D)

theorem used_step {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) (k : Nat) :
    (used P.d (D ++ [x]) k).toNat =
      (used P.d D k).toNat + (newIn P D x && k == x.col).toNat := by
  have iff : used P.d (D ++ [x]) k = true ↔ used P.d D k = true ∨ x.layer = 0 ∧ k = x.col := by
    rw [used_iff, used_iff]
    constructor
    · rintro ⟨i, hi, h⟩
      rw [prog_snoc] at h
      by_cases hk : k < prog D 0 i
      · exact .inl ⟨i, hi, hk⟩
      by_cases hc : x.layer = 0 ∧ x.row = i
      · rw [ite_eq_left hc] at h
        have := N.col
        rw [hc.1, hc.2] at this
        exact .inr ⟨hc.1, by omega⟩
      · rw [ite_eq_right hc] at h
        exact absurd h hk
    · rintro (⟨i, hi, h⟩ | ⟨h0, rfl⟩)
      · refine ⟨i, hi, ?_⟩
        rw [prog_snoc]; omega
      · refine ⟨x.row, N.valid.2.1, ?_⟩
        rw [prog_snoc, ite_eq_left ⟨h0, rfl⟩]
        have := N.col
        rw [h0] at this; omega
  cases hu : used P.d D k
  · cases hn : (newIn P D x && k == x.col)
    · cases hu' : used P.d (D ++ [x]) k
      · rfl
      · rcases iff.mp hu' with h | ⟨h0, hk⟩
        · rw [hu] at h; exact Bool.noConfusion h
        · subst hk
          unfold newIn at hn
          simp only [h0, hu, nbeq_self, Bool.not_false, Bool.and_self,
            Bool.true_eq_false] at hn
    · unfold newIn at hn
      rw [Bool.and_eq_true, Bool.and_eq_true, nbeq, nbeq] at hn
      rw [iff.mpr (.inr ⟨hn.1.1, hn.2⟩)]; rfl
  · have : (newIn P D x && k == x.col) = false := by
      cases hk : k == x.col
      · exact Bool.and_false _
      · rw [nbeq] at hk
        unfold newIn
        rw [← hk, hu]
        simp only [Bool.not_true, Bool.and_false, Bool.false_and]
    rw [this, iff.mpr (.inl hu)]; rfl

theorem done_step {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) (i : Nat) :
    (doneB P (D ++ [x]) i).toNat = (doneB P D i).toNat + (final P x && i == x.row).toNat := by
  have hcol := N.col
  have hk := N.valid.2.2
  unfold doneB final
  rw [prog_snoc]
  by_cases hc : x.layer = P.T - 1 ∧ x.row = i
  · obtain ⟨h1, h2⟩ := hc
    subst h2
    rw [ite_eq_left ⟨h1, rfl⟩, ← h1, hcol]
    have e1 : (x.col == P.d) = false := nbeq_false (by omega)
    rw [e1, nbeq_self, nbeq_self, Bool.true_and, Bool.and_true,
      Bool.toNat_false, Nat.zero_add]
  · rw [ite_eq_right hc, Nat.add_zero]
    have : (x.layer == P.T - 1 && x.col + 1 == P.d && i == x.row) = false := by
      cases h : (x.layer == P.T - 1 && x.col + 1 == P.d && i == x.row)
      · rfl
      · rw [Bool.and_eq_true, Bool.and_eq_true, nbeq, nbeq, nbeq] at h
        exact absurd ⟨h.1.1, h.2.symm⟩ hc
    rw [this, Bool.toNat_false, Nat.add_zero]

theorem countP_add_single {p q : Nat → Bool} {a : Nat} {c : Bool} {l : List Nat} (hl : l.Nodup)
    (ha : a ∈ l) (h : ∀ k, (q k).toNat = (p k).toNat + (c && k == a).toNat) :
    l.countP q = l.countP p + c.toNat := by
  have one : l.countP (fun k => c && k == a) = c.toNat := by
    cases c
    · rw [countP_zero.mpr]
      · rfl
      · intro k _ hk; exact Bool.noConfusion hk
    · have h1 : l.countP (fun k => true && k == a) ≤ 1 :=
        countP_le_one hl (fun x y hx hy => by
          rw [Bool.true_and, nbeq] at hx hy
          rw [hx, hy])
      have h2 : 0 < l.countP (fun k => true && k == a) :=
        List.countP_pos_iff.mpr ⟨a, ha, by rw [Bool.true_and, nbeq_self]⟩
      rw [Bool.toNat_true]; omega
  rw [← one]
  clear one ha hl
  induction l with
  | nil => rfl
  | cons b l ih =>
    have hb := h b
    simp only [List.countP_cons]
    rw [ih]
    generalize (c && b == a) = e at hb ⊢
    generalize p b = u at hb ⊢
    generalize q b = v at hb ⊢
    cases e <;> cases u <;> cases v <;> revert hb <;>
      simp only [Bool.toNat_false, Bool.toNat_true, Bool.false_eq_true, ite_false, ite_true] <;>
      omega

theorem pot_step {P : Params} {D : List Mac} {x : Mac} (N : Next P D x) :
    pot P (D ++ [x]) = pot P D + ((newIn P D x).toNat + (final P x).toNat) := by
  unfold pot
  rw [countP_add_single (nodup_range' _) (List.mem_range.mpr N.valid.2.2) (used_step N),
    countP_add_single (nodup_range' _) (List.mem_range.mpr N.valid.2.1) (done_step N)]
  omega

/-! following the paging run -/

structure St (P : Params) (m : Bool) (D : List Mac) (C : List Page) (σ : Mem) : Prop where
  sn : σ.sram.Nodup
  sm : ∀ v, v ∈ σ.sram ↔ v ∈ C.map wt
  gn : σ.green.Nodup
  gm : ∀ v, v ∈ σ.green ↔ v ∈ base P m ∨ keepB P D v = true
  gl : σ.green.length ≤ P.p
  src : ∀ v, v ∈ sources P → v ∈ σ.blue
  out : ∀ s, s < P.S → ∀ i, i < P.d → prog D (P.T - 1) i = P.d → output P s i ∈ σ.blue

theorem St.len {P : Params} {m : Bool} {D : List Mac} {C : List Page} {σ : Mem}
    (I : St P m D C σ) : σ.sram.length ≤ C.length := by
  have := length_le_of_nodup_subset I.sn (m := C.map wt) (fun v hv => (I.sm v).mp hv)
  rwa [List.length_map] at this

def Post (P : Params) (m : Bool) (o D : List Mac) (n : Nat) (σ : Mem) (ms : List Move) (τ : Mem) :
    Prop :=
  Exec P σ ms τ ∧ (∃ C, St P m o C τ) ∧
    dramCost ms + P.S * pot P D = (if m then 0 else n) + P.S * pot P o ∧
    (∀ s, s < P.S → ∀ k, k < P.d →
      ms.count (.read (.input s k)) + (used P.d D k).toNat = (used P.d o k).toNat) ∧
    ∀ s, s < P.S → ∀ i, i < P.d →
      ms.count (.write (output P s i)) + (doneB P D i).toNat = (doneB P o i).toNat

/-- Run the MAC `x` for every sample once its weight is in SRAM. -/
theorem mac_step {P : Params} {m : Bool} {D : List Mac} {x : Mac} (N : Next P D x)
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p)
    {C : List Page} (hC : C.length ≤ P.b + 1) (hw : x.page P.L ∈ C) {σ : Mem}
    (I : St P m D C σ) :
    ∃ ms τ, Exec P σ ms τ ∧ St P m (D ++ [x]) C τ ∧
      dramCost ms = P.S * ((newIn P D x).toNat + (final P x).toNat) ∧
      (∀ a, a < P.S → ∀ k, ms.count (.read (.input a k)) = (newIn P D x && k == x.col).toNat) ∧
      ∀ a, a < P.S → ∀ i, ms.count (.write (output P a i)) = (final P x && i == x.row).toNat := by
  have hlen : σ.sram.length + 2 ≤ P.M1 := by
    have := I.len
    show _ ≤ 3 + P.b
    omega
  have J : Mid3 P m D x σ.sram 0 σ :=
    { sram := rfl, gn := I.gn, gl := I.gl, src := I.src
      gm := fun v => by
        unfold Dn; rw [ite_eq_right (Nat.not_lt_zero _)]; exact I.gm v
      out := fun s hs i hi h => I.out s hs i hi (by
        unfold Dn at h; rwa [ite_eq_right (Nat.not_lt_zero _)] at h) }
  obtain ⟨ms, τ, e, K, c, r, w⟩ := samples_exec N hp hlen
    ((I.sm _).mpr (List.mem_map.mpr ⟨_, hw, rfl⟩)) J P.S (Nat.le_refl _)
  refine ⟨ms, τ, e, ?_, c, fun a ha k => ?_, fun a ha i => ?_⟩
  · refine
      { sn := K.sram ▸ I.sn, sm := fun v => K.sram ▸ I.sm v, gn := K.gn, gl := K.gl, src := K.src
        gm := fun v => ?_
        out := fun s hs i hi h => K.out s hs i hi (by
          unfold Dn; rw [ite_eq_left hs]; exact h) }
    rw [K.gm]
    unfold Dn
    by_cases hv : smp v < P.S
    · rw [ite_eq_left hv]
    · have no : ∀ D', keepB P D' v = false := by
        intro D'
        cases h : keepB P D' v
        · rfl
        · cases v with
          | weight => exact Bool.noConfusion h
          | input => exact absurd (keep_input.mp h).1 hv
          | acc => exact absurd (keep_acc.mp h).1 hv
      rw [ite_eq_right hv, no, no]
  · rw [r, ite_eq_left ha]
  · rw [w, ite_eq_left ha]

theorem serve_run {P : Params} {m : Bool} (hgw : m = true → P.greenWeights = true) {K : Nat}
    (hK : K ≤ P.b + 1) (hL : 1 ≤ P.L)
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p) {o : List Mac}
    (ho : IsTopo P.d P.T o) {C : List Page} {ws : List Page} {n : Nat} {E : List Page}
    (h : Serve K C ws n E) :
    ∀ D rest σ, o = D ++ rest → ws = rest.map (Mac.page P.L) → C.length ≤ K → St P m D C σ →
      ∃ ms τ, Post P m o D n σ ms τ := by
  induction h with
  | nil C =>
    intro D rest σ e hws _ I
    have : rest = [] := List.map_eq_nil_iff.mp hws.symm
    rw [this, List.append_nil] at e
    subst e
    refine ⟨[], σ, .nil _, ⟨C, I⟩, ?_, fun s _ k _ => ?_, fun s _ i _ => ?_⟩
    · cases m <;> rfl
    · rw [List.count_nil, Nat.zero_add]
    · rw [List.count_nil, Nat.zero_add]
  | @evict C C' E ws n hn hs _ ih =>
    intro D rest σ e hws hC I
    have hC' : C'.length ≤ K := Nat.le_trans (length_le_of_nodup_subset hn hs) hC
    generalize hl : σ.sram.filter (fun v => !(@decide (v ∈ C'.map wt) (decMem _ _))) = l
    have ml : ∀ v, v ∈ l ↔ v ∈ σ.sram ∧ v ∉ C'.map wt := by
      intro v
      rw [← hl, List.mem_filter, Bool.not_eq_true', ← Bool.not_eq_true,
        @decide_eq_true_iff _ (decMem _ _)]
    have hlen : σ.sram.length ≤ P.M1 := by
      have := I.len
      show _ ≤ 3 + P.b
      omega
    obtain ⟨a, ex, an, _, am⟩ := drop_srams (P := P) l (hl ▸ List.Pairwise.filter _ I.sn) σ
      hlen I.sn I.gl (fun v hv => ((ml v).mp hv).1)
    have sl : Silent (l.map Move.dropSram) := silent_map (fun _ => rfl)
      (fun _ _ h => Move.noConfusion h) (fun _ _ h => Move.noConfusion h) _
    have J : St P m D C' { σ with sram := a } := by
      refine ⟨an, fun v => ?_, I.gn, I.gm, I.gl, I.src, I.out⟩
      show v ∈ a ↔ _
      rw [am, ml]
      constructor
      · intro ⟨h1, h2⟩
        cases decMem v (C'.map wt) with
        | isTrue h => exact h
        | isFalse h => exact absurd ⟨h1, h⟩ h2
      · intro h
        refine ⟨(I.sm v).mpr ?_, fun hh => hh.2 h⟩
        obtain ⟨c, hc, rfl⟩ := List.mem_map.mp h
        exact List.mem_map.mpr ⟨c, hs c hc, rfl⟩
    obtain ⟨ms, τ, ex', f, c, r, w⟩ := ih D rest _ e hws hC' J
    refine ⟨l.map .dropSram ++ ms, τ, exec_append ex ex', f, ?_, fun s hs k hk => ?_,
      fun s hs i hi => ?_⟩
    · rw [dramCost_append, sl.1, Nat.zero_add]; exact c
    · rw [List.count_append, sl.2.1, Nat.zero_add]; exact r s hs k hk
    · rw [List.count_append, sl.2.2, Nat.zero_add]; exact w s hs i hi
  | @hit C E w ws n hw _ ih =>
    intro D rest σ e hws hC I
    cases rest with
    | nil => exact absurd hws (List.cons_ne_nil _ _)
    | cons x rest =>
      injection hws with h1 h2
      have N := topo_next ho e
      obtain ⟨ms, τ, ex, J, c, r, wr⟩ := mac_step N hp (Nat.le_trans hC hK) (h1 ▸ hw) I
      obtain ⟨ms', τ', ex', f, c', r', w'⟩ := ih (D ++ [x]) rest τ
        (by rw [e, List.append_assoc, List.singleton_append]) h2 hC J
      refine ⟨ms ++ ms', τ', exec_append ex ex', f, ?_, fun s hs k hk => ?_,
        fun s hs i hi => ?_⟩
      · rw [pot_step N, Nat.mul_add] at c'
        rw [dramCost_append, c]; omega
      · have := r' s hs k hk
        rw [used_step N] at this
        rw [List.count_append, r s hs]; omega
      · have := w' s hs i hi
        rw [done_step N] at this
        rw [List.count_append, wr s hs]; omega
  | @miss C E w ws n hw hc _ ih =>
    intro D rest σ e hws _ I
    cases rest with
    | nil => exact absurd hws (List.cons_ne_nil _ _)
    | cons x rest =>
      injection hws with h1 h2
      have N := topo_next ho e
      have hC1 : (w :: C).length ≤ K := by rw [List.length_cons]; omega
      have hpage : w ∈ allPages P.L P.d := by
        rw [h1]
        exact mem_allPages.mpr ⟨Nat.mod_lt _ (by omega), N.valid.2.1, N.valid.2.2⟩
      have hsl : (wt w :: σ.sram).length ≤ P.M1 := by
        have := I.len
        rw [List.length_cons]
        show _ ≤ 3 + P.b
        omega
      obtain ⟨f, fe, fc, fr, fw⟩ : ∃ f : Move,
          Exec P σ [f] { σ with sram := wt w :: σ.sram } ∧
          dramCost [f] = (if m then 0 else 1) ∧
          (∀ s k, [f].count (.read (.input s k)) = 0) ∧
          ∀ v, [f].count (.write v) = 0 := by
        cases m with
        | true =>
          refine ⟨.toSram (wt w), exec_one (m := .toSram (wt w)) ?_ ⟨hsl, I.gl⟩, rfl,
            fun s k => ?_, fun v => ?_⟩
          · exact (I.gm _).mpr (.inl (List.mem_map.mpr ⟨w, hpage, rfl⟩))
          · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
          · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
        | false =>
          refine ⟨.read (wt w), exec_one (m := .read (wt w)) (I.src _ ?_) ⟨hsl, I.gl⟩, rfl,
            fun s k => ?_, fun v => ?_⟩
          · have hv := mem_allPages.mp hpage
            unfold sources
            exact List.mem_append_left _ (List.mem_flatMap.mpr ⟨_, List.mem_range.mpr hv.1,
              List.mem_flatMap.mpr ⟨_, List.mem_range.mpr hv.2.1,
                List.mem_map.mpr ⟨_, List.mem_range.mpr hv.2.2, rfl⟩⟩⟩)
          · refine List.count_eq_zero.mpr (fun h => ?_)
            have h := List.mem_singleton.mp h
            injection h with h
            exact Val.noConfusion h
          · exact List.count_eq_zero.mpr (fun h => Move.noConfusion (List.mem_singleton.mp h))
      have J : St P m D (w :: C) { σ with sram := wt w :: σ.sram } := by
        refine ⟨List.nodup_cons.mpr ⟨fun h => ?_, I.sn⟩, fun v => ?_, I.gn, I.gm, I.gl,
          I.src, I.out⟩
        · obtain ⟨c, hc, e⟩ := List.mem_map.mp ((I.sm _).mp h)
          exact hw (wt_inj e ▸ hc)
        · show v ∈ wt w :: σ.sram ↔ v ∈ wt w :: C.map wt
          rw [List.mem_cons, List.mem_cons, I.sm]
      obtain ⟨ms, τ, ex, J', c, r, wr⟩ := mac_step N hp (Nat.le_trans hC1 hK)
        (h1 ▸ List.mem_cons_self) J
      obtain ⟨ms', τ', ex', g, c', r', w'⟩ := ih (D ++ [x]) rest τ
        (by rw [e, List.append_assoc, List.singleton_append]) h2 hC1 J'
      refine ⟨[f] ++ (ms ++ ms'), τ', exec_append fe (exec_append ex ex'), g, ?_,
        fun s hs k hk => ?_, fun s hs i hi => ?_⟩
      · rw [pot_step N, Nat.mul_add] at c'
        rw [dramCost_append, dramCost_append, c, fc]
        cases m
        · simp only [Bool.false_eq_true, ite_false] at c' ⊢; omega
        · simp only [ite_true] at c' ⊢; omega
      · have := r' s hs k hk
        rw [used_step N] at this
        rw [List.count_append, List.count_append, fr, r s hs]; omega
      · have := w' s hs i hi
        rw [done_step N] at this
        rw [List.count_append, List.count_append, fw, wr s hs]; omega

/-- A schedule from a paging run, with weights taken from DRAM or from a preloaded Green. -/
theorem run {P : Params} {m : Bool} (hgw : m = true → P.greenWeights = true) {K : Nat}
    (hK : K ≤ P.b + 1) (hd : 1 ≤ P.d) (hL : 1 ≤ P.L) (hT : 1 ≤ P.T)
    (hp : (if m then P.L * P.d * P.d else 0) + 3 * P.d * P.S ≤ P.p) {n : Nat}
    (h : HCost P.d P.L P.T K n) :
    ∃ ms, Schedule P ms ∧ dramCost ms = (if m then P.L * P.d * P.d else n) + 2 * P.d * P.S ∧
      (∀ s, s < P.S → ∀ k, k < P.d → ms.count (.read (.input s k)) = 1) ∧
      ∀ s, s < P.S → ∀ i, i < P.d → ms.count (.write (output P s i)) = 1 := by
  obtain ⟨o, ho, E, hsv⟩ := h
  -- preload
  obtain ⟨pre, g, pe, pc, pr, pw, gn, gm, gl⟩ : ∃ pre g,
      Exec P (Mem.init P) pre ⟨[], g, sources P⟩ ∧
      dramCost pre = (if m then P.L * P.d * P.d else 0) ∧
      (∀ s k, pre.count (.read (.input s k)) = 0) ∧
      (∀ v, pre.count (.write v) = 0) ∧
      g.Nodup ∧ (∀ v, v ∈ g ↔ v ∈ base P m) ∧ g.length ≤ P.p := by
    cases m with
    | false =>
      exact ⟨[], [], .nil _, rfl, fun _ _ => rfl, fun _ => rfl, List.Pairwise.nil,
        fun _ => Iff.rfl, Nat.zero_le _⟩
    | true =>
      have nd : ((allPages P.L P.d).map wt).Nodup :=
        nodup_map' (nodup_allPages _ _) (fun _ _ _ _ e => wt_inj e)
      have len : ((allPages P.L P.d).map wt).length = P.L * P.d * P.d := by
        rw [List.length_map, length_allPages]
      have hp' : P.L * P.d * P.d + 3 * P.d * P.S ≤ P.p := hp
      obtain ⟨g, e, gn, gm⟩ := read_greens (hgw rfl) _ nd (Mem.init P) (Nat.zero_le _)
        List.Pairwise.nil (by show 0 + _ ≤ _; omega)
        (fun v hv => by
          obtain ⟨c, hc, rfl⟩ := List.mem_map.mp hv
          have hv := mem_allPages.mp hc
          show wt c ∈ sources P
          unfold sources
          exact List.mem_append_left _ (List.mem_flatMap.mpr ⟨_, List.mem_range.mpr hv.1,
            List.mem_flatMap.mpr ⟨_, List.mem_range.mpr hv.2.1,
              List.mem_map.mpr ⟨_, List.mem_range.mpr hv.2.2, rfl⟩⟩⟩))
        (fun _ _ h => absurd h List.not_mem_nil)
      have gm' : ∀ v, v ∈ g ↔ v ∈ base P true := fun v =>
        (gm v).trans ⟨fun h => h.elim (fun h => absurd h List.not_mem_nil) id, .inr⟩
      refine ⟨_, g, e, ?_, fun s k => ?_, fun v => ?_, gn, gm', ?_⟩
      · show _ = P.L * P.d * P.d
        rw [← len]
        generalize (allPages P.L P.d).map wt = l
        induction l with
        | nil => rfl
        | cons a l ih =>
          rw [List.map_cons, dramCost_cons, ih, List.length_cons, Nat.add_comm]; rfl
      · refine List.count_eq_zero.mpr (fun h => ?_)
        obtain ⟨_, _, e⟩ := List.mem_map.mp h
        exact Move.noConfusion e
      · refine List.count_eq_zero.mpr (fun h => ?_)
        obtain ⟨_, _, e⟩ := List.mem_map.mp h
        exact Move.noConfusion e
      · have := length_le_of_nodup_subset gn (m := (allPages P.L P.d).map wt)
          (fun v hv => (gm' v).mp hv)
        omega
  have p0 : ∀ t i, prog [] t i = 0 := fun _ _ => rfl
  have I : St P m [] [] ⟨[], g, sources P⟩ := by
    refine ⟨List.Pairwise.nil, fun _ => Iff.rfl, gn, fun v => ?_, gl, fun _ h => h,
      fun _ _ i _ h => ?_⟩
    · have no : keepB P [] v = false := by
        cases h : keepB P [] v
        · rfl
        · cases v with
          | weight => exact Bool.noConfusion h
          | input =>
            obtain ⟨i, _, h⟩ := used_iff.mp (keep_input.mp h).2.2.1
            rw [p0] at h; omega
          | acc =>
            obtain ⟨_, _, _, h1, h2, _⟩ := keep_acc.mp h
            rw [p0] at h1; omega
      rw [no]
      exact (gm v).trans ⟨.inl, fun h => h.elim id (fun h => Bool.noConfusion h)⟩
    · rw [p0] at h; omega
  obtain ⟨ms, τ, ex, ⟨C, J⟩, c, r, w⟩ := serve_run hgw hK hL hp ho hsv [] o _ rfl rfl
    (Nat.zero_le _) I
  -- the end state
  have down : Down P.d P.T o := topo_down ho (List.append_nil o).symm
  have all : ∀ t i, t < P.T → i < P.d → prog o t i = P.d := by
    intro t i ht hi
    have h1 : (⟨t, i, P.d - 1⟩ : Mac) ∈ o :=
      (ho.mem_iff _).mpr ⟨ht, hi, show P.d - 1 < P.d by omega⟩
    have := (mem_iff_prog down).mp h1
    have := prog_le down t i
    omega
  have used0 : ∀ k, used P.d [] k = false := by
    intro k
    cases h : used P.d [] k
    · rfl
    · obtain ⟨i, _, h⟩ := used_iff.mp h
      rw [p0] at h; omega
  have used1 : ∀ k, k < P.d → used P.d o k = true := by
    intro k hk
    refine used_iff.mpr ⟨0, by omega, ?_⟩
    rw [all 0 0 (by omega) (by omega)]; exact hk
  have done0 : ∀ i, doneB P [] i = false := by
    intro i
    unfold doneB
    rw [p0]
    exact nbeq_false (by omega)
  have done1 : ∀ i, i < P.d → doneB P o i = true := by
    intro i hi
    unfold doneB
    rw [all _ i (by omega) hi]
    exact nbeq_self _
  have pot0 : pot P [] = 0 := by
    unfold pot
    rw [countP_zero.mpr (fun k _ h => by rw [used0] at h; exact Bool.noConfusion h),
      countP_zero.mpr (fun k _ h => by rw [done0] at h; exact Bool.noConfusion h)]
  have pot1 : pot P o = 2 * P.d := by
    unfold pot
    rw [List.countP_eq_length.mpr (fun k hk => used1 k (List.mem_range.mp hk)),
      List.countP_eq_length.mpr (fun k hk => done1 k (List.mem_range.mp hk)), List.length_range]
    omega
  refine ⟨pre ++ ms, ⟨τ, exec_append pe ex, fun s hs i hi => ?_⟩, ?_, fun s hs k hk => ?_,
    fun s hs i hi => ?_⟩
  · exact J.out s hs i hi (all _ i (by omega) hi)
  · rw [pot0, pot1, Nat.mul_zero, Nat.add_zero] at c
    have e : P.S * (2 * P.d) = 2 * P.d * P.S := Nat.mul_comm _ _
    rw [dramCost_append, pc, c, e]
    cases m
    · simp only [Bool.false_eq_true, ite_false]; omega
    · simp only [ite_true]; omega
  · have := r s hs k hk
    rw [used0, used1 k hk] at this
    rw [List.count_append, pr, Nat.zero_add]
    exact this
  · have := w s hs i hi
    rw [done0, done1 i hi] at this
    rw [List.count_append, pw, Nat.zero_add]
    exact this

end W1.Proj

namespace W1

/-- Lower bound, for every Green size: any schedule pays for each input and output once, plus
the weight misses of a single topological order. -/
theorem project_lower {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hg : P.greenWeights = false) {ms : List Move} (h : Schedule P ms) :
    ∃ n, HCost P.d P.L P.T P.K n ∧ 2 * P.d * P.S + n ≤ dramCost ms :=
  Proj.lower hd (Nat.le_trans (by omega) hL) (Nat.mul_pos (Nat.le_trans (by omega) hL) hR)
    hS hg h

/-- Lifting: with Green large enough, any one-sample paging order serves all samples, reading
each input once and writing each output once. -/
theorem lift_upper {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hp : 3 * P.d * P.S ≤ P.p) {n : Nat} (h : HCost P.d P.L P.T P.K n) :
    ∃ ms, Schedule P ms ∧ dramCost ms = 2 * P.d * P.S + n ∧
      (∀ s, s < P.S → ∀ k, k < P.d → ms.count (.read (.input s k)) = 1) ∧
      (∀ s, s < P.S → ∀ i, i < P.d → ms.count (.write (output P s i)) = 1) := by
  have _ := hS
  have hL1 : 1 ≤ P.L := Nat.le_trans (by omega) hL
  obtain ⟨ms, h1, h2, h3, h4⟩ := Proj.run (P := P) (m := false) (K := P.K)
    (fun h => Bool.noConfusion h) (Nat.le_refl _) (Nat.le_trans (by omega) hd) hL1
    (Nat.mul_pos hL1 hR) (show 0 + 3 * P.d * P.S ≤ P.p by omega) h
  refine ⟨ms, h1, ?_, h3, h4⟩
  rw [h2]
  simp only [Bool.false_eq_true, ite_false]
  omega

/-- The exact DRAM optimum is one read per input, one write per output, plus the one-sample
weight optimum. -/
theorem qopt_iff_hopt {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hg : P.greenWeights = false) (hp : 3 * P.d * P.S ≤ P.p) (h : Nat) :
    HOpt P.d P.L P.T P.K h → QOpt P (2 * P.d * P.S + h) := by
  intro hh
  obtain ⟨ms, h1, h2, _, _⟩ := lift_upper hd hL hR hS hp hh.1
  refine ⟨⟨ms, h1, h2⟩, fun q hq => ?_⟩
  obtain ⟨ms', hs, rfl⟩ := hq
  obtain ⟨n, hn, hle⟩ := project_lower hd hL hR hS hg hs
  have := hh.2 n hn
  omega

/-- If Green may hold weights and fits all of them, each weight is read exactly once overall. -/
theorem green_weights_qopt {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R)
    (hS : 1 ≤ P.S) (hg : P.greenWeights = true)
    (hp : P.L * P.d * P.d + 3 * P.d * P.S ≤ P.p) (hex : ∃ n, HCost P.d P.L P.T 1 n) :
    QOpt P (2 * P.d * P.S + P.L * P.d * P.d) := by
  have hd1 : 1 ≤ P.d := Nat.le_trans (by omega) hd
  have hL1 : 1 ≤ P.L := Nat.le_trans (by omega) hL
  have hT : 1 ≤ P.T := Nat.mul_pos hL1 hR
  have hLT : P.L ≤ P.T := Nat.le_mul_of_pos_right _ hR
  obtain ⟨n, hn⟩ := hex
  obtain ⟨ms, h1, h2, _, _⟩ := Proj.run (P := P) (m := true) (K := 1) (fun _ => hg)
    (Nat.succ_le_succ (Nat.zero_le _)) hd1 hL1 hT hp hn
  refine ⟨⟨ms, h1, by rw [h2]; simp only [ite_true]; omega⟩, fun q hq => ?_⟩
  obtain ⟨ms', hs, rfl⟩ := hq
  have nd : (Proj.ioKeys P ++ (Proj.allPages P.L P.d).map
      (fun w => (false, Proj.wt w))).Nodup := by
    refine nodup_append' (Proj.nodup_ioKeys P)
      (nodup_map' (Proj.nodup_allPages _ _) (fun _ _ _ _ e => Proj.wt_inj (Prod.mk.inj e).2)) ?_
    intro x hx hy
    obtain ⟨c, _, rfl⟩ := List.mem_map.mp hy
    cases List.mem_append.mp hx with
    | inl hx =>
      obtain ⟨_, _, hx⟩ := List.mem_flatMap.mp hx
      obtain ⟨_, _, e⟩ := List.mem_map.mp hx
      exact Val.noConfusion (Prod.mk.inj e).2
    | inr hx =>
      obtain ⟨_, _, hx⟩ := List.mem_flatMap.mp hx
      obtain ⟨_, _, e⟩ := List.mem_map.mp hx
      exact Bool.noConfusion (Prod.mk.inj e).1
  have le := length_le_of_nodup_subset nd (m := ms'.filterMap Proj.key) (fun x hx => by
    cases List.mem_append.mp hx with
    | inl hx => exact Proj.ioKeys_sub hd1 hT hs x hx
    | inr hx =>
      obtain ⟨c, hc, rfl⟩ := List.mem_map.mp hx
      have hv := Proj.mem_allPages.mp hc
      have hf := (Proj.forced hd1 hT hs).2 0 hS c.mat (Nat.lt_of_lt_of_le hv.1 hLT) c.row hv.2.1
      have := Proj.F_weight hf c.col hv.2.2
      rw [Nat.mod_eq_of_lt hv.1] at this
      exact this)
  rw [List.length_append, Proj.length_ioKeys, List.length_map, Proj.length_allPages,
    ← Proj.dramCost_eq_keys] at le
  exact le

/-! ### Exact projection and bypass separation -/

/-- **Projection equality.**  With weights barred from Green, the DRAM optimum over all complete
schedules is `2 * d * S` plus the exact one-sample weight optimum. -/
theorem qopt_exact {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hg : P.greenWeights = false) (hp : 3 * P.d * P.S ≤ P.p) :
    HOpt P.d P.L P.T P.K (Hopt P.d P.L P.K P.T) ∧
      QOpt P (2 * P.d * P.S + Hopt P.d P.L P.K P.T) := by
  have h := (hopt_spec (L := P.L) (K := P.K) (T := P.T) (Nat.le_of_succ_le hd)
    ⟨_, hcost_exists (Nat.succ_pos _)⟩).2
  exact ⟨h, qopt_iff_hopt hd hL hR hS hg hp _ h⟩

/-- `Q_opt = 2 * d * S + H_opt`, in both directions. -/
theorem qopt_iff {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hg : P.greenWeights = false) (hp : 3 * P.d * P.S ≤ P.p) (h : Nat) :
    QOpt P (2 * P.d * P.S + h) ↔ HOpt P.d P.L P.T P.K h := by
  refine ⟨fun hq => ?_, qopt_iff_hopt hd hL hR hS hg hp h⟩
  obtain ⟨h1, h2⟩ := qopt_exact hd hL hR hS hg hp
  have e : h = Hopt P.d P.L P.K P.T := Nat.add_left_cancel (IsMin.unique hq h2)
  rw [e]; exact h1

/-- **Bypass at `b = 0`.**  With one weight slot and weights barred from Green, every MAC pays
for its weight, even when recomputation is allowed. -/
theorem bypass_qopt {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hS : 1 ≤ P.S)
    (hg : P.greenWeights = false) (hb : P.b = 0) (hp : 3 * P.d * P.S ≤ P.p) :
    QOpt P (2 * P.d * P.S + P.T * P.d * P.d) := by
  refine qopt_iff_hopt hd hL hR hS hg hp _ ?_
  have hK : P.K = 1 := congrArg (· + 1) hb
  rw [hK]; exact hopt_one hd hL hR

/-- **Green memory that may hold weights.**  Each distinct weight is read exactly once. -/
theorem green_qopt {P : Params} (hd : 2 ≤ P.d) (hL : 2 ≤ P.L) (hR : 1 ≤ P.R)
    (hS : 1 ≤ P.S) (hg : P.greenWeights = true) (hp : P.L * P.d * P.d + 3 * P.d * P.S ≤ P.p) :
    QOpt P (2 * P.d * P.S + P.L * P.d * P.d) :=
  green_weights_qopt hd hL hR hS hg hp ⟨_, hcost_exists (Nat.le_refl 1)⟩

/-- **Unbounded separation.**  With everything but `R` fixed, and the same Green size for both
machines, the ratio of bypass traffic to weight-caching traffic exceeds every constant `c`. -/
theorem bypass_unbounded {d L S p : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hS : 1 ≤ S)
    (hp : L * d * d + 3 * d * S ≤ p) (c : Nat) :
    ∃ R₀, ∀ R, R₀ ≤ R → ∃ q q',
      QOpt { d, L, R, S, b := 0, p, greenWeights := true } q ∧
      QOpt { d, L, R, S, b := 0, p, greenWeights := false } q' ∧ c * q < q' := by
  refine ⟨c * (2 * d * S + L * d * d) + 1, fun R hR => ?_⟩
  have hR1 : 1 ≤ R := Nat.le_trans (Nat.succ_pos _) hR
  refine ⟨_, _, green_qopt (P := { d, L, R, S, b := 0, p, greenWeights := true }) hd hL hR1 hS
    rfl hp, bypass_qopt (P := { d, L, R, S, b := 0, p, greenWeights := false }) hd hL hR1 hS rfl rfl
    (Nat.le_trans (Nat.le_add_left _ _) hp), ?_⟩
  show c * (2 * d * S + L * d * d) < 2 * d * S + L * R * d * d
  have h1 : 1 * R ≤ L * R := Nat.mul_le_mul_right _ (by omega)
  have h2 : L * R * 1 ≤ L * R * d := Nat.mul_le_mul_left _ (by omega)
  have h3 : L * R * d * 1 ≤ L * R * d * d := Nat.mul_le_mul_left _ (by omega)
  omega

end W1
