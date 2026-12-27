/-
The barrier obstruction: weight miss lower bounds from cache cuts, the layer barrier gap
packing, and the exact one-slot optimum.
-/
import WeightBypassPebbling.BarrierObstructionAux1

namespace W1

namespace Barrier

/-! ### Saved weights -/

/-- The MAC `L` layers later, which requests the same weight page. -/
def up (L : Nat) (x : Mac) : Mac := ⟨x.layer + L, x.row, x.col⟩

/-- A cache trace for the order `o` with `K` slots. -/
def Trace (L K : Nat) (o : List Mac) (C : Nat → List Page) : Prop :=
  ∀ (n : Nat) x, o[n]? = some x → (C n).Nodup ∧ (C n).length ≤ K ∧ x.page L ∈ C n

/-- The weight of `x` stays cached from `x` until the MAC `up L x`. -/
structure Saved (d L T : Nat) (o : List Mac) (C : Nat → List Page) (x : Mac) : Prop where
  valid : x.Valid d T
  lt : x.layer + L < T
  keep : ∀ n, idx x o ≤ n → n < idx (up L x) o → x.page L ∈ C n

theorem up_valid {d L T : Nat} {o : List Mac} {C : Nat → List Page} {x : Mac}
    (h : Saved d L T o C x) : (up L x).Valid d T :=
  ⟨h.lt, h.valid.2.1, h.valid.2.2⟩

theorem page_ne_mat {L : Nat} {x y : Mac} (h : x.layer < y.layer) (h' : y.layer < x.layer + L) :
    x.page L ≠ y.page L := by
  intro e
  have e1 : x.layer % L = y.layer % L := congrArg Page.mat e
  have a := Nat.div_add_mod x.layer L
  have b := Nat.div_add_mod y.layer L
  have hq : x.layer / L ≤ y.layer / L := Nat.div_le_div_right (by omega)
  by_cases q : x.layer / L = y.layer / L
  · rw [q] at a; omega
  · have := Nat.mul_le_mul_left L (show x.layer / L + 1 ≤ y.layer / L by omega)
    rw [Nat.mul_add, Nat.mul_one] at this
    omega

theorem page_gap {L : Nat} {x y : Mac} (e : x.page L = y.page L) (h : x.layer < y.layer) :
    x.layer + L ≤ y.layer := by
  by_cases a : x.layer + L ≤ y.layer
  · exact a
  · exact absurd e (page_ne_mat h (by omega))

theorem page_inj {L : Nat} {x y : Mac} (e : x.page L = y.page L)
    (h : x.layer < y.layer + L) (h' : y.layer < x.layer + L) : x = y := by
  by_cases a : x.layer < y.layer
  · exact absurd e (page_ne_mat a h')
  by_cases b : y.layer < x.layer
  · exact absurd e.symm (page_ne_mat b h)
  obtain ⟨s, r, c⟩ := x
  obtain ⟨s', r', c'⟩ := y
  have e2 : r = r' := congrArg Page.row e
  have e3 : c = c' := congrArg Page.col e
  have e1 : s = s' := by simp only at a b; omega
  subst e1 e2 e3; rfl

theorem page_up (L : Nat) (x : Mac) : (up L x).page L = x.page L := by
  simp only [Mac.page, up, Nat.add_mod_right]

/-- Every run yields saved weights, one for each cache hit. -/
theorem saved_list {d L T K h : Nat} (hL : 2 ≤ L) {o : List Mac} (ho : IsTopo d T o)
    {E : List Page} (hs : Serve K [] (o.map (Mac.page L)) h E) :
    ∃ (C : Nat → List Page) (S : List Mac), Trace L K o C ∧ S.Nodup ∧ T * d * d ≤ h + S.length ∧
      ∀ x, x ∈ S → Saved d L T o C x := by
  obtain ⟨C, H, r⟩ := run_of_serve hs List.Pairwise.nil (Nat.zero_le _)
  have get : ∀ (n : Nat) x, o[n]? = some x → (o.map (Mac.page L))[n]? = some (x.page L) := by
    intro n x e
    rw [List.getElem?_map, e]; rfl
  have tr : Trace L K o C := fun n x e => r.at_req n _ (get n x e)
  -- a page cached before position `j` was requested earlier and kept since
  have back : ∀ (p : Page) (m : Nat), m < o.length → p ∈ C m →
      ∃ m0 z, m0 ≤ m ∧ o[m0]? = some z ∧ z.page L = p ∧ ∀ n, m0 ≤ n → n ≤ m → p ∈ C n := by
    intro p m
    induction m with
    | zero =>
      intro hm hp
      have e : o[0]? = some o[0] := List.getElem?_eq_getElem hm
      cases r.step 0 _ p (get 0 _ e) hp with
      | inl h1 =>
        refine ⟨0, _, Nat.le_refl _, e, h1.symm, fun n _ hn => ?_⟩
        have : n = 0 := by omega
        subst this; exact hp
      | inr h1 => exact absurd h1 List.not_mem_nil
    | succ m ih =>
      intro hm hp
      have e : o[m + 1]? = some o[m + 1] := List.getElem?_eq_getElem hm
      cases r.step (m + 1) _ p (get _ _ e) hp with
      | inl h1 =>
        refine ⟨m + 1, _, Nat.le_refl _, e, h1.symm, fun n h2 h3 => ?_⟩
        have : n = m + 1 := by omega
        subst this; exact hp
      | inr h1 =>
        obtain ⟨m0, z, a, b, c, f⟩ := ih (by omega) h1
        refine ⟨m0, z, by omega, b, c, fun n h2 h3 => ?_⟩
        by_cases hn : n = m + 1
        · subst hn; exact hp
        · exact f n h2 (by omega)
  have key : ∀ j, j ∈ H → ∃ y, o[j]? = some y ∧ L ≤ y.layer ∧
      Saved d L T o C ⟨y.layer - L, y.row, y.col⟩ := by
    intro j hj
    obtain ⟨w, hw, hp⟩ := r.hit j hj
    rw [List.getElem?_map] at hw
    obtain ⟨y, hy, ew⟩ := Option.map_eq_some_iff.mp hw
    subst ew
    cases j with
    | zero => exact absurd hp List.not_mem_nil
    | succ m =>
      have hm : m + 1 < o.length := (List.getElem?_eq_some_iff.mp hy).1
      obtain ⟨m0, z, a, b, c, f⟩ := back _ m (by omega) hp
      have hyv : y.Valid d T := (ho.mem_iff y).mp (mem_of_get hy)
      have hzv : z.Valid d T := (ho.mem_iff z).mp (mem_of_get b)
      have iy : idx y o = m + 1 := idx_get ho.nodup hy
      have iz : idx z o = m0 := idx_get ho.nodup b
      have zy : z ≠ y := fun e => by rw [e, iy] at iz; omega
      have hlt : z.layer + L ≤ y.layer := by
        refine page_gap c ?_
        by_cases q : z.layer < y.layer
        · exact q
        by_cases q2 : y.layer < z.layer
        · have g := page_gap c.symm q2
          have := lt_far ho hyv hzv (by omega)
          omega
        · exact absurd (page_inj c (by omega) (by omega)) zy
      have hyL : L ≤ y.layer := by omega
      refine ⟨y, hy, hyL, ?_⟩
      have eup : up L ⟨y.layer - L, y.row, y.col⟩ = y := by
        obtain ⟨s, i, k⟩ := y
        simp only [up] at hyL ⊢
        rw [Nat.sub_add_cancel hyL]
      have hxv : Mac.Valid d T ⟨y.layer - L, y.row, y.col⟩ :=
        ⟨by have := hyv.1; show y.layer - L < T; omega, hyv.2.1, hyv.2.2⟩
      have epage : Mac.page L ⟨y.layer - L, y.row, y.col⟩ = y.page L := by
        rw [← page_up, eup]
      have hzx : m0 ≤ idx ⟨y.layer - L, y.row, y.col⟩ o := by
        have ez : z.page L = Mac.page L ⟨y.layer - L, y.row, y.col⟩ := by rw [epage]; exact c
        by_cases q : z.layer < y.layer - L
        · have g := page_gap ez q
          have := lt_far ho hzv hxv (by show z.layer + 2 ≤ y.layer - L; simp only at g; omega)
          omega
        · have e : z = ⟨y.layer - L, y.row, y.col⟩ :=
            page_inj ez (by show z.layer < y.layer - L + L; omega)
              (by show y.layer - L < z.layer + L; omega)
          rw [← e, iz]; exact Nat.le_refl _
      refine ⟨hxv, by have := hyv.1; show y.layer - L + L < T; omega, fun n h1 h2 => ?_⟩
      rw [eup, iy] at h2
      rw [epage]
      exact f n (by omega) (by omega)
  refine ⟨C, H.map (fun j => match o[j]? with
      | some y => ⟨y.layer - L, y.row, y.col⟩
      | none => ⟨0, 0, 0⟩), tr, ?_, ?_, ?_⟩
  · refine nodup_map' r.nodup (fun a ha b hb e => ?_)
    obtain ⟨y, hy, hyL, _⟩ := key a ha
    obtain ⟨y', hy', hyL', _⟩ := key b hb
    simp only [hy, hy', Mac.mk.injEq] at e
    have ey : y = y' := by
      obtain ⟨s, i, k⟩ := y
      obtain ⟨s', i', k'⟩ := y'
      simp only at e hyL hyL'
      obtain ⟨e1, e2, e3⟩ := e
      have : s = s' := by omega
      subst this e2 e3; rfl
    subst ey
    rw [← idx_get ho.nodup hy, ← idx_get ho.nodup hy']
  · have := r.count
    rw [List.length_map, topo_length ho] at this
    rw [List.length_map]; exact this
  · intro x hx
    obtain ⟨j, hj, e⟩ := List.mem_map.mp hx
    obtain ⟨y, hy, _, s⟩ := key j hj
    simp only [hy] at e
    exact e ▸ s

/-! ### The cut -/

theorem exists_argmin (f : Nat → Nat) (n : Nat) (hn : 0 < n) :
    ∃ i, i < n ∧ ∀ i', i' < n → f i ≤ f i' := by
  induction n with
  | zero => exact absurd hn (Nat.lt_irrefl 0)
  | succ n ih =>
    by_cases h0 : n = 0
    · subst h0
      refine ⟨0, hn, fun i' hi' => ?_⟩
      have : i' = 0 := by omega
      subst this; exact Nat.le_refl _
    obtain ⟨i, hi, hm⟩ := ih (by omega)
    by_cases h : f i ≤ f n
    · refine ⟨i, by omega, fun i' hi' => ?_⟩
      by_cases e : i' = n
      · subst e; exact h
      · exact hm i' (by omega)
    · refine ⟨n, by omega, fun i' hi' => ?_⟩
      by_cases e : i' = n
      · subst e; exact Nat.le_refl _
      · have := hm i' (by omega); omega

/-- At most `K - 1` saved weights cross any interior layer. -/
theorem cut_bound {d L T K : Nat} (hd : 1 ≤ d) {o : List Mac} (ho : IsTopo d T o)
    {C : Nat → List Page} (tr : Trace L K o C) {F : List Mac} (hF : F.Nodup)
    (hs : ∀ x, x ∈ F → Saved d L T o C x) {j : Nat} (hj : j < T)
    (hw : ∀ x, x ∈ F → x.layer < j ∧ j < x.layer + L) : F.length + 1 ≤ K := by
  obtain ⟨i, hi, hmin⟩ := exists_argmin (fun i => idx ⟨j, i, d - 1⟩ o) d hd
  have hd1 : d - 1 < d := by omega
  have hc : Mac.Valid d T ⟨j, i, d - 1⟩ := ⟨hj, hi, hd1⟩
  have before : ∀ z : Mac, z.Valid d T → z.layer < j → idx z o < idx ⟨j, i, d - 1⟩ o := by
    intro z hz hl
    by_cases q : z.layer + 2 ≤ j
    · exact lt_far ho hz hc q
    · have e : j = z.layer + 1 := by omega
      subst e
      exact lt_next_last ho hj hi hz rfl
  have after : ∀ y : Mac, y.Valid d T → j < y.layer → idx ⟨j, i, d - 1⟩ o < idx y o := by
    intro y hy hl
    by_cases q : j + 2 ≤ y.layer
    · exact lt_far ho hc hy q
    · obtain ⟨s, r, k⟩ := y
      obtain ⟨h1, h2, h3⟩ := hy
      simp only at h1 h2 h3 hl q
      have e : s = j + 1 := by omega
      subst e
      exact Nat.lt_of_le_of_lt (hmin k h3) (lt_next ho h1 h2 h3)
  obtain ⟨_, hlen, hmem⟩ := tr (idx ⟨j, i, d - 1⟩ o) _ (get_idx ((ho.mem_iff _).mpr hc))
  have hsub : ∀ p, p ∈ Mac.page L ⟨j, i, d - 1⟩ :: F.map (Mac.page L) →
      p ∈ C (idx ⟨j, i, d - 1⟩ o) := by
    intro p hp
    cases List.mem_cons.mp hp with
    | inl e => exact e ▸ hmem
    | inr m =>
      obtain ⟨x, hx, e⟩ := List.mem_map.mp m
      subst e
      have S := hs x hx
      obtain ⟨a, b⟩ := hw x hx
      exact S.keep _ (Nat.le_of_lt (before x S.valid a)) (after _ (up_valid S) b)
  have hnd : (Mac.page L ⟨j, i, d - 1⟩ :: F.map (Mac.page L)).Nodup := by
    refine List.nodup_cons.mpr ⟨fun m => ?_, nodup_map' hF (fun x hx y hy e => ?_)⟩
    · obtain ⟨x, hx, e⟩ := List.mem_map.mp m
      obtain ⟨a, b⟩ := hw x hx
      exact page_ne_mat (L := L) (x := x) (y := ⟨j, i, d - 1⟩) a b e
    · have a := hw x hx
      have b := hw y hy
      exact page_inj e (by omega) (by omega)
  have := length_le_of_nodup_subset hnd hsub
  simp only [List.length_cons, List.length_map] at this
  omega

theorem length_le_fibers {α : Type} (f : α → Nat) (b B : Nat) (S : List α) (hS : S.Nodup)
    (h1 : ∀ x, x ∈ S → f x < B)
    (h2 : ∀ m, m < B → ∀ F : List α, F.Nodup → (∀ x, x ∈ F → x ∈ S ∧ f x = m) → F.length ≤ b) :
    S.length ≤ B * b := by
  induction B generalizing S with
  | zero =>
    cases S with
    | nil => exact Nat.zero_le _
    | cons a S => exact absurd (h1 a List.mem_cons_self) (Nat.not_lt_zero _)
  | succ B ih =>
    have split : ∀ l : List α, l.length =
        (l.filter (fun x => decide (f x < B))).length +
        (l.filter (fun x => !decide (f x < B))).length := by
      intro l
      induction l with
      | nil => rfl
      | cons a l ihl =>
        by_cases q : f a < B
        · simp only [List.filter_cons, q, decide_true, Bool.not_true, Bool.false_eq_true,
            ite_true, ite_false, List.length_cons]; omega
        · simp only [List.filter_cons, q, decide_false, Bool.not_false, Bool.false_eq_true,
            ite_true, ite_false, List.length_cons]; omega
    have A : (S.filter (fun x => decide (f x < B))).length ≤ B * b := by
      refine ih _ (hS.filter _) (fun x hx => ?_) (fun m hm F hF hFm => ?_)
      · exact of_decide_eq_true (List.mem_filter.mp hx).2
      · exact h2 m (by omega) F hF
          (fun x hx => ⟨(List.mem_filter.mp (hFm x hx).1).1, (hFm x hx).2⟩)
    have Z : (S.filter (fun x => !decide (f x < B))).length ≤ b := by
      refine h2 B (by omega) _ (hS.filter _) (fun x hx => ?_)
      obtain ⟨m, q⟩ := List.mem_filter.mp hx
      have : ¬ f x < B := by simpa only [Bool.not_eq_true', decide_eq_false_iff_not] using q
      have := h1 x m
      exact ⟨m, by omega⟩
    have := split S
    rw [Nat.succ_mul]; omega

/-! ### Barrier orders -/

theorem lt_bar {d T : Nat} {o : List Mac} (ho : IsTopo d T o) (hb : IsBarrier d T o) {x y : Mac}
    (hx : x.Valid d T) (hy : y.Valid d T) (h : y.layer < x.layer) : idx y o < idx x o :=
  idx_lt_of_prefix ho.nodup ((ho.mem_iff x).mpr hx) (fun l₁ l₂ e => hb l₁ x l₂ e y hy h)

/-- Gaps between consecutive entries. -/
def gl : List Nat → List Nat
  | a :: b :: r => (b - a) :: gl (b :: r)
  | _ => []

theorem gl_length (a : Nat) (r : List Nat) : (gl (a :: r)).length = r.length := by
  induction r generalizing a with
  | nil => rfl
  | cons b r ih => simp only [gl, List.length_cons, ih]

theorem gl_sum (M a : Nat) (r : List Nat) (hp : (a :: r).Pairwise (· < ·))
    (hM : ∀ z, z ∈ a :: r → z ≤ M) : a + (gl (a :: r)).sum ≤ M := by
  induction r generalizing a with
  | nil => simpa only [gl, List.sum_nil, Nat.add_zero] using hM a List.mem_cons_self
  | cons b r ih =>
    have hc := List.pairwise_cons.mp hp
    have hab : a < b := hc.1 b List.mem_cons_self
    have := ih b hc.2 (fun z hz => hM z (List.mem_cons_of_mem _ hz))
    simp only [gl, List.sum_cons]
    omega

end Barrier

open Barrier

/-- No interior layers means no weight can be saved across a barrier. -/
theorem mBarrier_zero {L R : Nat} (h : L * (R - 1) = 0) : mBarrier L R = 0 := by
  unfold mBarrier
  rw [ite_eq_left h]

/-- The closed form of `m(L, R)` is the largest `s` whose minimal gap packing fits. -/
theorem mBarrier_spec {L R : Nat} (hL : 2 ≤ L) (hn : 0 < L * (R - 1)) :
    1 ≤ mBarrier L R ∧
    (mBarrier L R - 1) * (L - 1) + (mBarrier L R - 1) / 2 ≤ L * (R - 1) - 1 ∧
    ∀ s, 1 ≤ s → (s - 1) * (L - 1) + (s - 1) / 2 ≤ L * (R - 1) - 1 → s ≤ mBarrier L R := by
  unfold mBarrier
  rw [ite_eq_right (by omega)]
  generalize L * (R - 1) - 1 = N
  have hdm := Nat.div_add_mod N (2 * L - 1)
  have hr : N % (2 * L - 1) < 2 * L - 1 := Nat.mod_lt _ (by omega)
  generalize N / (2 * L - 1) = q at *
  generalize N % (2 * L - 1) = r at *
  obtain ⟨a, ha⟩ : ∃ a, L = a + 1 := ⟨L - 1, by omega⟩
  subst ha
  have e1 : a + 1 - 1 = a := by omega
  have e2 : 2 * (a + 1) - 1 = 2 * a + 1 := by omega
  rw [e1]
  rw [e2] at hdm hr
  obtain ⟨p, hp⟩ : ∃ p, p = q * a := ⟨_, rfl⟩
  have hPq : (2 * a + 1) * q = 2 * p + q := by
    rw [Nat.add_mul, Nat.one_mul, Nat.mul_assoc, Nat.mul_comm a q, ← hp]
  have even : (2 * q) * a = 2 * p := by rw [Nat.mul_assoc, ← hp]
  have odd : (2 * q + 1) * a = 2 * p + a := by rw [Nat.add_mul, Nat.one_mul, even]
  have nxt : (2 * q + 2) * a = 2 * p + 2 * a := by rw [Nat.add_mul, even]
  rw [hPq] at hdm
  have upper : ∀ m s, (∀ u, u = m → N < u * a + u / 2) → 1 ≤ s →
      (s - 1) * a + (s - 1) / 2 ≤ N → s ≤ m := by
    intro m s hm _ hf
    by_cases c : s ≤ m
    · exact c
    have h1 : m * a ≤ (s - 1) * a := Nat.mul_le_mul_right a (by omega)
    have h2 := hm m rfl
    omega
  by_cases c : a ≤ r
  · rw [ite_eq_left c]
    have em : 1 + 2 * q + 1 - 1 = 2 * q + 1 := by omega
    refine ⟨by omega, ?_, fun s h1 h2 => upper _ s (fun u hu => ?_) h1 h2⟩
    · rw [em, odd]; omega
    · have : u = 2 * q + 2 := by omega
      subst this; rw [nxt]; omega
  · rw [ite_eq_right c]
    have em : 1 + 2 * q + 0 - 1 = 2 * q := by omega
    refine ⟨by omega, ?_, fun s h1 h2 => upper _ s (fun u hu => ?_) h1 h2⟩
    · rw [em, even]; omega
    · have : u = 2 * q + 1 := by omega
      subst this; rw [odd]; omega

/-- Sample values of `m(L, R)`. -/
theorem mBarrier_values :
    mBarrier 2 5 = 6 ∧ mBarrier 2 3 = 3 ∧ mBarrier 2 20 = 26 ∧ mBarrier 3 10 = 11 := by
  decide

/-- Gap lists with gaps at least `b` and no two consecutive tight gaps. A `true` flag forbids a
tight gap at this position. -/
inductive LegalGaps (b : Nat) : Bool → List Nat → Prop
  | nil (prev) : LegalGaps b prev []
  | tight {xs} (h : LegalGaps b true xs) : LegalGaps b false (b :: xs)
  | loose {g xs prev} (hg : b < g) (h : LegalGaps b false xs) : LegalGaps b prev (g :: xs)

/-- The packing bound: every other gap must be at least `b + 1`. -/
theorem legalGaps_lower {b p xs} (h : LegalGaps b p xs) :
    xs.length * b + (xs.length + p.toNat) / 2 ≤ xs.sum := by
  induction h with
  | nil p => cases p <;> simp [Bool.toNat]
  | tight h ih =>
    simp [List.length_cons, List.sum_cons, Nat.succ_mul, Bool.toNat] at *
    omega
  | @loose g ys prev hg h ih =>
    cases prev <;>
    simp [List.length_cons, List.sum_cons, Nat.succ_mul, Bool.toNat] at *
    all_goals omega

/-- With `b + 1` weight slots, at most `b` misses are saved per block of `L - 1` layers. -/
theorem fusion_cut {d L R b h : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R)
    (hc : HCost d L (L * R) (b + 1) h) : L * R * d * d - b * ceilDiv (L * R - L) (L - 1) ≤ h := by
  obtain ⟨o, ho, E, hs⟩ := hc
  obtain ⟨C, S, tr, hS, hcount, hsav⟩ := saved_list hL ho hs
  have hLR : L ≤ L * R := Nat.le_mul_of_pos_right L hR
  have hbound : S.length ≤ ceilDiv (L * R - L) (L - 1) * b := by
    refine length_le_fibers (fun x : Mac => x.layer / (L - 1)) b _ S hS (fun x hx => ?_)
      (fun m _ F hF hFm => ?_)
    · have := (hsav x hx).lt
      unfold ceilDiv
      refine (Nat.le_div_iff_mul_le (by omega : 0 < L - 1)).mpr ?_
      rw [Nat.succ_mul]
      have := Nat.div_mul_le_self x.layer (L - 1)
      omega
    · cases F with
      | nil => exact Nat.zero_le _
      | cons x0 F0 =>
        have win : ∀ x, x ∈ x0 :: F0 →
            x.layer < (m + 1) * (L - 1) ∧ (m + 1) * (L - 1) < x.layer + L := by
          intro x hx
          have e : x.layer / (L - 1) = m := (hFm x hx).2
          have h1 := Nat.div_add_mod x.layer (L - 1)
          have h2 := Nat.mod_lt x.layer (show 0 < L - 1 by omega)
          rw [e, Nat.mul_comm] at h1
          rw [Nat.succ_mul]
          exact ⟨by omega, by omega⟩
        have hj : (m + 1) * (L - 1) < L * R := by
          have := (win x0 List.mem_cons_self).2
          have := (hsav x0 (hFm x0 List.mem_cons_self).1).lt
          omega
        have := cut_bound (by omega : 1 ≤ d) ho tr hF (fun x hx => hsav x (hFm x hx).1) hj win
        omega
  rw [Nat.mul_comm b]
  omega

/-- A gap of exactly `L - 1` layers between saved weights forces the first and last columns. -/
theorem barrier_tight_columns {d L R : Nat} (hL : 2 ≤ L) {o : List Mac}
    (ho : IsTopo d (L * R) o) (hb : IsBarrier d (L * R) o) {C : Nat → List Page}
    (tr : Trace L 2 o C) {x x' : Mac} (hx : Saved d L (L * R) o C x)
    (hx' : Saved d L (L * R) o C x') (h : x'.layer = x.layer + (L - 1)) :
    x.col = 0 ∧ x'.col + 1 = d := by
  have hy := up_valid hx
  have uy : (up L x).layer = x.layer + L := rfl
  have uy' : (up L x').layer = x'.layer + L := rfl
  have three : ∀ z : Mac, z.Valid d (L * R) → idx x o ≤ idx z o → idx z o < idx (up L x) o →
      idx x' o ≤ idx z o → idx z o < idx (up L x') o →
      x.page L ≠ z.page L → x'.page L ≠ z.page L → False := by
    intro z hz a1 a2 a3 a4 n1 n2
    obtain ⟨_, hlen, hmem⟩ := tr (idx z o) z (get_idx ((ho.mem_iff z).mpr hz))
    have hnd : [x.page L, x'.page L, z.page L].Nodup := by
      have n0 : x.page L ≠ x'.page L := page_ne_mat (by omega) (by omega)
      simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or,
        not_false_eq_true, List.nodup_nil, and_true]
      exact ⟨⟨n0, n1⟩, n2⟩
    have := length_le_of_nodup_subset hnd (m := C (idx z o)) (fun p hp => by
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with e | e | e
      · exact e ▸ hx.keep _ a1 a2
      · exact e ▸ hx'.keep _ a3 a4
      · exact e ▸ hmem)
    simp only [List.length_cons, List.length_nil] at this
    omega
  have x'y : idx x' o < idx (up L x) o := lt_bar ho hb hy hx'.valid (by omega)
  have last : ∀ z : Mac, z.Valid d (L * R) → z.layer = x'.layer → ¬ idx x' o < idx z o := by
    intro z hz hzl hlt
    have xz : idx x o < idx z o := lt_bar ho hb hz hx.valid (by omega)
    have zy : idx z o < idx (up L x) o := lt_bar ho hb hy hz (by omega)
    have zy' : idx z o < idx (up L x') o := lt_bar ho hb (up_valid hx') hz (by omega)
    refine three z hz (by omega) zy (by omega) zy' (page_ne_mat (by omega) (by omega))
      (fun e => ?_)
    have e' : x' = z := page_inj e (by omega) (by omega)
    rw [e'] at hlt
    exact Nat.lt_irrefl _ hlt
  have first : ∀ z : Mac, z.Valid d (L * R) → z.layer = (up L x).layer →
      ¬ idx z o < idx (up L x) o := by
    intro z hz hzl hlt
    have x'z : idx x' o < idx z o := lt_bar ho hb hz hx'.valid (by omega)
    have xx' : idx x o < idx x' o := lt_bar ho hb hx'.valid hx.valid (by omega)
    have zy' : idx z o < idx (up L x') o := lt_bar ho hb (up_valid hx') hz (by omega)
    refine three z hz (by omega) hlt (by omega) zy' (fun e => ?_) (page_ne_mat (by omega) (by omega))
    have e' : up L x = z := page_inj (L := L) (by rw [page_up]; exact e) (by omega) (by omega)
    rw [e'] at hlt
    exact Nat.lt_irrefl _ hlt
  constructor
  · by_cases c : x.col = 0
    · exact c
    exfalso
    have hz : Mac.Valid d (L * R) ⟨x.layer + L, x.row, x.col - 1⟩ :=
      ⟨hx.lt, hx.valid.2.1, by have := hx.valid.2.2; show x.col - 1 < d; omega⟩
    refine first _ hz rfl ?_
    exact lt_col ho hx.lt hx.valid.2.1 (by omega) hx.valid.2.2
  · by_cases c : x'.col + 1 = d
    · exact c
    exfalso
    have hk : x'.col + 1 < d := by have := hx'.valid.2.2; omega
    have hz : Mac.Valid d (L * R) ⟨x'.layer, x'.row, x'.col + 1⟩ :=
      ⟨hx'.valid.1, hx'.valid.2.1, hk⟩
    refine last _ hz rfl ?_
    exact lt_col ho hx'.valid.1 hx'.valid.2.1 (Nat.lt_succ_self _) hk

/-- With two weight slots, distinct saved weights start at least `L - 1` layers apart. -/
theorem barrier_gap_ge {d L T : Nat} (hL : 2 ≤ L) {o : List Mac} (ho : IsTopo d T o)
    {C : Nat → List Page} (tr : Trace L 2 o C) {x x' : Mac} (hx : Saved d L T o C x)
    (hx' : Saved d L T o C x') (hne : x ≠ x') (hle : x.layer ≤ x'.layer) :
    x.layer + (L - 1) ≤ x'.layer := by
  by_cases c : x.layer + (L - 1) ≤ x'.layer
  · exact c
  exfalso
  have hd : 1 ≤ d := by have := hx.valid.2.1; omega
  have := cut_bound hd ho tr (F := [x, x']) (j := x.layer + (L - 1))
    (by simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_false_eq_true,
          List.nodup_nil, and_true]; exact hne)
    (fun z hz => by
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hz
      rcases hz with e | e
      · exact e ▸ hx
      · exact e ▸ hx')
    (by have := hx.lt; omega)
    (fun z hz => by
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hz
      rcases hz with e | e <;> subst e <;> exact ⟨by omega, by omega⟩)
  simp only [List.length_cons, List.length_nil] at this
  omega

/-- Under layer barriers with two weight slots, at most `m(L, R)` misses are saved. -/
theorem barrier_lower {d L R h : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R)
    (hc : HCostBarrier d L (L * R) 2 h) : L * R * d * d - mBarrier L R ≤ h := by
  have _ := hR
  obtain ⟨o, ho, hb, E, hs⟩ := hc
  obtain ⟨C, S, tr, hS, hcount, hsav⟩ := saved_list hL ho hs
  suffices hm : S.length ≤ mBarrier L R by omega
  have inj : ∀ x, x ∈ S → ∀ y, y ∈ S → x.layer = y.layer → x = y := by
    intro x hx y hy e
    by_cases c : x = y
    · exact c
    have := barrier_gap_ge hL ho tr (hsav x hx) (hsav y hy) c (by omega)
    exfalso; omega
  obtain ⟨l, hl⟩ : ∃ l, l = (List.range (L * R)).filter (fun t => S.any (fun x => decide (x.layer = t))) :=
    ⟨_, rfl⟩
  have lmem : ∀ t, t ∈ l → ∃ x, x ∈ S ∧ x.layer = t := by
    intro t ht
    rw [hl] at ht
    obtain ⟨x, hx, e⟩ := List.any_eq_true.mp (List.mem_filter.mp ht).2
    exact ⟨x, hx, of_decide_eq_true e⟩
  have lsorted : l.Pairwise (· < ·) := by rw [hl]; exact (range_lt _).filter _
  have llen : S.length ≤ l.length := by
    have := length_le_of_nodup_subset (nodup_map' (f := Mac.layer) hS inj) (m := l) (fun t ht => by
      obtain ⟨x, hx, e⟩ := List.mem_map.mp ht
      rw [hl]
      refine List.mem_filter.mpr ⟨List.mem_range.mpr ?_,
        List.any_eq_true.mpr ⟨x, hx, decide_eq_true e⟩⟩
      have := (hsav x hx).valid.1
      omega)
    simpa only [List.length_map] using this
  have legal : ∀ (r : List Nat) (a : Nat) (p : Bool), (a :: r).Pairwise (· < ·) →
      (∀ z, z ∈ a :: r → ∃ x, x ∈ S ∧ x.layer = z) →
      (p = true → ∀ x, x ∈ S → x.layer = a → x.col + 1 = d) →
      LegalGaps (L - 1) p (gl (a :: r)) := by
    intro r
    induction r with
    | nil => intro a p _ _ _; exact .nil _
    | cons b r ih =>
      intro a p hp hm hf
      have hpc := List.pairwise_cons.mp hp
      have hab : a < b := hpc.1 b List.mem_cons_self
      obtain ⟨x, hx, ex⟩ := hm a List.mem_cons_self
      obtain ⟨x', hx', ex'⟩ := hm b (List.mem_cons_of_mem _ List.mem_cons_self)
      have hne : x ≠ x' := fun e => by rw [e] at ex; omega
      have gap := barrier_gap_ge hL ho tr (hsav x hx) (hsav x' hx') hne (by omega)
      have hm' : ∀ z, z ∈ b :: r → ∃ x, x ∈ S ∧ x.layer = z :=
        fun z hz => hm z (List.mem_cons_of_mem _ hz)
      show LegalGaps (L - 1) p ((b - a) :: gl (b :: r))
      by_cases t : b - a = L - 1
      · obtain ⟨c0, c1⟩ := barrier_tight_columns hL ho hb tr (hsav x hx) (hsav x' hx')
          (by omega)
        cases p with
        | true =>
          have := hf rfl x hx ex
          exfalso; omega
        | false =>
          rw [t]
          refine .tight (ih b true hpc.2 hm' (fun _ z hz ez => ?_))
          have e : z = x' := inj z hz x' hx' (by omega)
          rw [e]; exact c1
      · exact .loose (by omega) (ih b false hpc.2 hm' (fun e => Bool.noConfusion e))
  cases l with
  | nil => exact Nat.le_trans llen (Nat.zero_le _)
  | cons a r =>
    have lt_end : ∀ z, z ∈ a :: r → z + L < L * R := by
      intro z hz
      obtain ⟨x, hx, e⟩ := lmem z hz
      have := (hsav x hx).lt
      omega
    have eLR : L * (R - 1) = L * R - L := Nat.mul_sub_one L R
    have ha := lt_end a List.mem_cons_self
    have npos : 0 < L * (R - 1) := by omega
    have sumle := gl_sum (L * (R - 1) - 1) a r lsorted (fun z hz => by
      have := lt_end z hz; omega)
    have low := legalGaps_lower (legal r a false lsorted lmem (fun e => Bool.noConfusion e))
    rw [gl_length] at low
    simp only [Bool.toNat_false, Nat.add_zero] at low
    have e1 : r.length + 1 - 1 = r.length := by omega
    have := (mBarrier_spec hL npos).2.2 (r.length + 1) (by omega) (by rw [e1]; omega)
    simp only [List.length_cons] at llen
    omega

/-- Evicting everything before each request gives a schedule with one miss per MAC. -/
theorem hcost_exists {d L T K : Nat} (hK : 1 ≤ K) : HCost d L T K (T * d * d) := by
  obtain ⟨E, h⟩ := serve_all hK ((canon d T).map (Mac.page L)) []
  rw [List.length_map, canon_length] at h
  exact ⟨canon d T, canon_topo d T, E, h⟩

/-- With a single weight slot every MAC misses, and this is optimal. -/
theorem hopt_one {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R) :
    HOpt d L (L * R) 1 (L * R * d * d) := by
  refine ⟨hcost_exists (Nat.le_refl 1), fun n hn => ?_⟩
  have := fusion_cut (b := 0) hd hL hR hn
  simpa only [Nat.zero_mul, Nat.sub_zero] using this

end W1
