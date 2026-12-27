/-
The boundary system of the single-sample chain for every fixed `(d, L, K)`: a finite list of
boundary states, its min-plus recursion, the trimming bound `d * (d - 1) + K`, and eventual affine
periodicity of the optimum.
-/
import WeightBypassPebbling.PeriodicLayer
import WeightBypassPebbling.PeriodicMinPlus
import WeightBypassPebbling.BarrierObstruction

namespace W1

/-! ### Finite lists of rows and caches -/

/-- Tabulate the first `n` values. -/
def tab : Nat → (Nat → Nat) → List Nat
  | 0, _ => []
  | n + 1, f => f 0 :: tab n fun i => f (i + 1)

theorem tab_getD : ∀ {n : Nat} {f : Nat → Nat} {i : Nat}, i < n → (tab n f).getD i 0 = f i
  | _ + 1, _, 0, _ => rfl
  | n + 1, f, _ + 1, h => tab_getD (n := n) (f := fun i => f (i + 1)) (Nat.lt_of_succ_lt_succ h)

/-- All length-`n` lists with entries below `d`. -/
def tuples (d : Nat) : Nat → List (List Nat)
  | 0 => [[]]
  | n + 1 => (List.range d).flatMap fun a => (tuples d n).map (a :: ·)

theorem tab_mem {d : Nat} : ∀ {n : Nat} {f : Nat → Nat}, (∀ i, i < n → f i < d) →
    tab n f ∈ tuples d n
  | 0, _, _ => List.mem_cons_self
  | n + 1, f, h => List.mem_flatMap.mpr ⟨f 0, List.mem_range.mpr (h 0 (Nat.succ_pos n)),
      List.mem_map.mpr ⟨_, tab_mem fun i hi => h (i + 1) (Nat.succ_lt_succ hi), rfl⟩⟩

theorem tuples_getD {d : Nat} : ∀ {n : Nat} {l : List Nat}, l ∈ tuples d n → ∀ i, i < n →
    l.getD i 0 < d
  | 0, _, _, i, hi => absurd hi (Nat.not_lt_zero i)
  | n + 1, l, h, i, hi => by
    obtain ⟨a, ha, h⟩ := List.mem_flatMap.mp h
    obtain ⟨l', hl', rfl⟩ := List.mem_map.mp h
    cases i with
    | zero => exact List.mem_range.mp ha
    | succ i => exact tuples_getD hl' i (Nat.lt_of_succ_lt_succ hi)

/-- All sublists. -/
def subs : List Page → List (List Page)
  | [] => [[]]
  | a :: l => subs l ++ (subs l).map (a :: ·)

theorem subs_good : ∀ {P C : List Page}, P.Nodup → C ∈ subs P → C.Nodup ∧ ∀ x, x ∈ C → x ∈ P
  | [], C, _, h => by
    cases h with
    | head => exact ⟨List.Pairwise.nil, fun _ h => h⟩
    | tail _ h => cases h
  | a :: P, C, hP, h => by
    have hn := List.nodup_cons.mp hP
    cases List.mem_append.mp h with
    | inl h =>
      have h' := subs_good hn.2 h
      exact ⟨h'.1, fun x hx => List.mem_cons_of_mem _ (h'.2 x hx)⟩
    | inr h =>
      obtain ⟨C', hC', rfl⟩ := List.mem_map.mp h
      have h' := subs_good hn.2 hC'
      refine ⟨List.nodup_cons.mpr ⟨fun hm => hn.1 (h'.2 a hm), h'.1⟩, fun x hx => ?_⟩
      cases hx with
      | head => exact List.mem_cons_self
      | tail _ hx => exact List.mem_cons_of_mem _ (h'.2 x hx)

/-- The members of `C`, listed in the order of `P`. -/
def canon (C : List Page) : List Page → List Page
  | [] => []
  | a :: P => match decMem a C with
    | isTrue _ => a :: canon C P
    | isFalse _ => canon C P

theorem canon_mem_subs (C : List Page) : ∀ P, canon C P ∈ subs P
  | [] => List.mem_cons_self
  | a :: P => by
    rw [canon]
    cases decMem a C with
    | isTrue _ =>
      exact List.mem_append.mpr (.inr (List.mem_map.mpr ⟨_, canon_mem_subs C P, rfl⟩))
    | isFalse _ => exact List.mem_append.mpr (.inl (canon_mem_subs C P))

theorem mem_canon {C : List Page} {x : Page} : ∀ {P : List Page}, x ∈ canon C P ↔ x ∈ P ∧ x ∈ C
  | [] => ⟨fun h => absurd h List.not_mem_nil, fun h => absurd h.1 List.not_mem_nil⟩
  | a :: P => by
    rw [canon]
    cases decMem a C with
    | isTrue ha =>
      constructor
      · intro h
        cases h with
        | head => exact ⟨List.mem_cons_self, ha⟩
        | tail _ h =>
          have := mem_canon.mp h
          exact ⟨List.mem_cons_of_mem _ this.1, this.2⟩
      · intro ⟨h, h'⟩
        cases h with
        | head => exact List.mem_cons_self
        | tail _ h => exact List.mem_cons_of_mem _ (mem_canon.mpr ⟨h, h'⟩)
    | isFalse ha =>
      constructor
      · intro h
        have := mem_canon.mp h
        exact ⟨List.mem_cons_of_mem _ this.1, this.2⟩
      · intro ⟨h, h'⟩
        cases h with
        | head => exact absurd h' ha
        | tail _ h => exact mem_canon.mpr ⟨h, h'⟩

/-! ### Boundary states -/

/-- Row prefixes of the first unfinished layer, and the cache. -/
structure BState where
  rows : List Nat
  cache : List Page

/-- Every boundary state: proper row prefixes and at most `K` cached pages. -/
def bstates (d L K : Nat) : List BState :=
  (tuples d d).flatMap fun a => (subs (allPages d L)).flatMap fun C =>
    if C.length ≤ K then [⟨a, C⟩] else []

theorem mem_bstates {d L K : Nat} {x : BState} (h : x ∈ bstates d L K) :
    (∀ i, i < d → x.rows.getD i 0 < d) ∧ Good d L K x.cache := by
  obtain ⟨a, ha, h⟩ := List.mem_flatMap.mp h
  obtain ⟨C, hC, h⟩ := List.mem_flatMap.mp h
  by_cases hK : C.length ≤ K
  · rw [ite_eq_left hK] at h
    cases h with
    | head =>
      have := subs_good (allPages_nodup d L) hC
      exact ⟨tuples_getD ha, this.1, hK, this.2⟩
    | tail _ h => cases h
  · rw [ite_eq_right hK] at h; cases h

/-- Progress at the start of a boundary state. -/
def startProg (d : Nat) (a : List Nat) : Nat → Nat → Nat :=
  fun t i => if t = 0 ∧ i < d then a.getD i 0 else 0

/-- Progress when the first layer is complete and the next has prefixes `a`. -/
def cutProg (d : Nat) (a : List Nat) : Nat → Nat → Nat := unF d (startProg d a)

theorem supp_start (d h : Nat) (a : List Nat) : Supp d (h + 1) (startProg d a) :=
  fun _ _ hn => ite_eq_right fun ⟨h1, h2⟩ => hn ⟨h1 ▸ Nat.succ_pos h, h2⟩

theorem supp_cut (d h : Nat) (a : List Nat) : Supp d (h + 2) (cutProg d a) := by
  intro t i hn
  cases t with
  | zero => exact ite_eq_right fun h' => hn ⟨Nat.succ_pos _, h'⟩
  | succ t => exact supp_start d h a t i fun h' => hn ⟨Nat.succ_lt_succ h'.1, h'.2⟩

theorem supp_full' (d h : Nat) : Supp d (h + 1) (fullProg d h) :=
  fun _ _ hn => ite_eq_right fun h' => hn ⟨Nat.lt_succ_of_lt h'.1, h'.2⟩

/-- Cost of one layer: from boundary state `x` to boundary state `y`, one layer later. -/
def layerCost (d L K : Nat) (x y : BState) : Option Nat :=
  best d L K 2 (startProg d x.rows) x.cache (cutProg d y.rows) (y.cache.map (unrot L))

/-- Cost of finishing `h` more layers from boundary state `x`. -/
def costToGo (d L K h : Nat) (x : BState) : Option Nat :=
  best d L K (h + 1) (startProg d x.rows) x.cache (fullProg d h) []

theorem layerCost_spec {d L K : Nat} {x : BState} (hx : x ∈ bstates d L K) (y : BState) :
    IsMinO (RunTo d L K (startProg d x.rows) x.cache (cutProg d y.rows) (y.cache.map (unrot L)))
      (layerCost d L K x y) :=
  best_spec (supp_start d 1 _) (supp_cut d 0 _) (mem_bstates hx).2.1 (mem_bstates hx).2.2.1

theorem costToGo_spec {d L K : Nat} {x : BState} (hx : x ∈ bstates d L K) (h : Nat) :
    IsMinO (RunTo d L K (startProg d x.rows) x.cache (fullProg d h) []) (costToGo d L K h x) :=
  best_spec (supp_start d h _) (supp_full' d h) (mem_bstates hx).2.1 (mem_bstates hx).2.2.1

theorem unF_full (d h : Nat) : unF d (fullProg d h) = fullProg d (h + 1) := by
  funext t i
  cases t with
  | zero =>
    show (if i < d then d else 0) = if 0 < h + 1 ∧ i < d then d else 0
    by_cases hi : i < d
    · rw [ite_eq_left hi, ite_eq_left ⟨Nat.succ_pos h, hi⟩]
    · rw [ite_eq_right hi, ite_eq_right fun e => hi e.2]
  | succ t =>
    show (if t < h ∧ i < d then d else 0) = if t + 1 < h + 1 ∧ i < d then d else 0
    by_cases ht : t < h ∧ i < d
    · rw [ite_eq_left ht, ite_eq_left ⟨Nat.succ_lt_succ ht.1, ht.2⟩]
    · rw [ite_eq_right ht, ite_eq_right fun e => ht ⟨Nat.lt_of_succ_lt_succ e.1, e.2⟩]

theorem shiftF_full (d h : Nat) : shiftF (fullProg d (h + 1)) = fullProg d h := by
  rw [← unF_full]; rfl

theorem inside_start {d : Nat} (hd : 1 ≤ d) {a : List Nat} (ha : ∀ i, i < d → a.getD i 0 < d) :
    Inside d (startProg d a) := by
  have h0 : ∀ i, i < d → startProg d a 0 i = a.getD i 0 := fun i hi => ite_eq_left ⟨rfl, hi⟩
  have h1 : ∀ t i, t ≠ 0 → startProg d a t i = 0 := fun t i ht => ite_eq_right fun e => ht e.1
  refine ⟨⟨0, hd, by rw [h0 0 hd]; exact ha 0 hd⟩, fun i hi => ?_, fun i _ k hk => ?_,
    fun t i ht => h1 t i (Nat.ne_of_gt (Nat.lt_of_lt_of_le Nat.two_pos ht)), fun t i hi => ?_⟩
  · rw [h0 i hi]; exact Nat.le_of_lt (ha i hi)
  · rw [h1 1 i Nat.one_ne_zero] at hk; exact absurd hk (Nat.not_lt_zero _)
  · exact ite_eq_right fun e => Nat.not_lt.mpr hi e.2

theorem cut_eq {d : Nat} {f : Nat → Nat → Nat} (h : AtCut d f) :
    f = cutProg d (tab d (f 1)) := by
  obtain ⟨h0, _, h2, h3⟩ := h
  funext t i
  by_cases hi : i < d
  · match t with
    | 0 => exact (h0 i hi).trans (ite_eq_left hi).symm
    | 1 => exact ((ite_eq_left (show 0 = 0 ∧ i < d from ⟨rfl, hi⟩)).trans (tab_getD hi)).symm
    | t + 2 =>
      have hn : ¬ (t + 1 = 0 ∧ i < d) := fun e => Nat.succ_ne_zero t e.1
      have h4 : cutProg d (tab d (f 1)) (t + 2) i = 0 := by
        show (if t + 1 = 0 ∧ i < d then (tab d (f 1)).getD i 0 else 0) = 0
        exact ite_eq_right hn
      rw [h4]; exact h2 _ i (Nat.le_add_left 2 t)
  · rw [h3 t i (Nat.le_of_not_lt hi)]
    match t with
    | 0 => exact (ite_eq_right hi).symm
    | t + 1 => exact (ite_eq_right (show ¬ (t = 0 ∧ i < d) from fun e => hi e.2)).symm

/-- One-layer recursion for the remaining cost. -/
theorem costToGo_succ {d L K : Nat} (hd : 1 ≤ d) (hL : 1 ≤ L) (h : Nat) {x : BState}
    (hx : x ∈ bstates d L K) :
    costToGo d L K (h + 1) x =
      minL (bstates d L K) fun y => oadd (layerCost d L K x y) (costToGo d L K h y) := by
  have hZ := costToGo_spec hx (h + 1)
  obtain ⟨ha, hG⟩ := mem_bstates hx
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨o, E, hr, _⟩ := hZ.1 c hc
    obtain ⟨o₁, o₂, n₁, n₂, ρ, r1, r2, rfl, hcut⟩ := drun_cut hr (inside_start hd ha)
      fun i hi => ite_eq_left ⟨Nat.succ_pos h, hi⟩
    have hGρ := r1.good hL hG
    obtain ⟨o₃, r3⟩ := drun_shift hL r2 hcut.1 hGρ
    -- the boundary state reached
    let y : BState := ⟨tab d (ρ.prog 1), canon (ρ.cache.map (rot L)) (allPages d L)⟩
    have hin : ∀ z, z ∈ ρ.cache.map (rot L) → z ∈ allPages d L := by
      intro z hz
      obtain ⟨w, hw, rfl⟩ := List.mem_map.mp hz
      have := mem_allPages.mp (hGρ.2.2 w hw)
      exact mem_allPages.mpr ⟨Nat.mod_lt _ hL, this.2⟩
    have hnd : (ρ.cache.map (rot L)).Nodup :=
      map_nodup_of_inv hGρ.1 fun z hz => unrot_rot (mem_allPages.mp (hGρ.2.2 z hz)).1
    have hsub := canon_mem_subs (ρ.cache.map (rot L)) (allPages d L)
    have hlen : (canon (ρ.cache.map (rot L)) (allPages d L)).length ≤ K :=
      Nat.le_trans (length_le_of_nodup_subset (subs_good (allPages_nodup d L) hsub).1
        fun z hz => (mem_canon.mp hz).2) (by rw [List.length_map]; exact hGρ.2.1)
    have hy : y ∈ bstates d L K := by
      refine List.mem_flatMap.mpr ⟨_, tab_mem hcut.2.1, List.mem_flatMap.mpr ⟨_, hsub, ?_⟩⟩
      rw [ite_eq_left hlen]; exact List.mem_cons_self
    have hprog : ρ.prog = cutProg d y.rows := cut_eq hcut
    refine minL_le hy (oadd_le ((layerCost_spec hx y).2 n₁ ?_) ((costToGo_spec hy h).2 n₂ ?_))
    · refine ⟨o₁, ρ.cache, ?_, fun z hz => ?_⟩
      · rw [← hprog]; exact r1
      · obtain ⟨w, hw, rfl⟩ := List.mem_map.mp hz
        obtain ⟨v, hv, rfl⟩ := List.mem_map.mp (mem_canon.mp hw).2
        rw [unrot_rot (mem_allPages.mp (hGρ.2.2 v hv)).1]; exact hv
    · refine ⟨o₃, E.map (rot L), .evict hnd (fun z hz => mem_canon.mpr ⟨hin z hz, hz⟩) ?_,
        fun _ hz => absurd hz List.not_mem_nil⟩
      have e : shiftF ρ.prog = startProg d y.rows := by rw [hprog]; rfl
      dsimp only at r3
      rw [e, shiftF_full] at r3
      exact r3
  · obtain ⟨y, hy, e⟩ := minL_sound hc
    obtain ⟨w, z, hw, hz, rfl⟩ := oadd_sound e
    obtain ⟨o₁, E, r1, hE⟩ := (layerCost_spec hx y).1 w hw
    obtain ⟨o₂, E', r2, _⟩ := (costToGo_spec hy h).1 z hz
    have hGy := (mem_bstates hy).2
    obtain ⟨o₃, r3⟩ := drun_unshift hL r2 hGy
    dsimp only at r3
    rw [unF_full] at r3
    exact hZ.2 _ ⟨_, _, r1.trans (.evict (map_nodup_of_inv hGy.1 fun v hv =>
      rot_unrot (mem_allPages.mp (hGy.2.2 v hv)).1) hE r3), fun _ hz => absurd hz List.not_mem_nil⟩

/-! ### The trimming bound -/

/-- Finishing row prefixes of the first layer costs at most one miss per MAC. -/
theorem climb {d L K : Nat} (hK : 1 ≤ K) {g : Nat → Nat → Nat} (hg : ∀ t i, g t i ≤ d) :
    ∀ (m : Nat) (f : Nat → Nat → Nat) (C : List Page), (∀ t i, f t i ≤ g t i) →
      (∀ t i, ¬ (t = 0 ∧ i < d) → f t i = g t i) →
      sumTo d (fun i => g 0 i - f 0 i) = m → ∃ o, DRun d L K ⟨f, C⟩ o m ⟨g, []⟩
  | m, f, C, h1, h2, hm => by
    cases search (p := fun i => f 0 i < g 0 i) (fun _ => Nat.decLt _ _) d with
    | inr hs =>
      have e : f = g := by
        funext t i
        by_cases hb : t = 0 ∧ i < d
        · obtain ⟨rfl, hi⟩ := hb
          exact Nat.le_antisymm (h1 0 i) (Nat.le_of_not_lt (hs i hi))
        · exact h2 t i hb
      subst e
      have h0 : m = 0 := by
        rw [← hm, sumTo_congr (g := fun _ => 0) fun i _ => Nat.sub_self _]
        exact (sumTo_const d 0).trans (Nat.mul_zero d)
      subst h0
      exact ⟨[], .evict List.Pairwise.nil (fun _ h => absurd h List.not_mem_nil) (.refl _)⟩
    | inl hs =>
      obtain ⟨i, hi, hlt⟩ := hs
      have hstep : sumTo d (fun j => g 0 j - f 0 j) =
          sumTo d (fun j => g 0 j - bump f 0 i 0 j) + 1 := by
        refine sumTo_succ_at hi ?_ fun j hj => ?_
        · rw [bump_same]; omega
        · rw [bump_ne (.inr hj)]
      match m, hm with
      | 0, hm => rw [hstep] at hm; cases hm
      | m + 1, hm =>
        rw [hstep] at hm
        have h1' : ∀ t j, bump f 0 i t j ≤ g t j := fun t j => by
          by_cases e : t = 0 ∧ j = i
          · obtain ⟨rfl, rfl⟩ := e; rw [bump_same]; exact hlt
          · simp only [bump, ite_eq_right e]; exact h1 t j
        have h2' : ∀ t j, ¬ (t = 0 ∧ j < d) → bump f 0 i t j = g t j := fun t j hb => by
          have : ¬ (t = 0 ∧ j = i) := fun e => hb ⟨e.1, e.2 ▸ hi⟩
          simp only [bump, ite_eq_right this]; exact h2 t j hb
        obtain ⟨o, hr⟩ := climb hK hg m (bump f 0 i) [⟨0 % L, i, f 0 i⟩] h1' h2' (Nat.succ.inj hm)
        exact ⟨_, .evict List.Pairwise.nil (fun _ h => absurd h List.not_mem_nil)
          (.miss ⟨hi, Nat.lt_of_lt_of_le hlt (hg 0 i), fun _ e => nomatch e⟩ List.not_mem_nil
            hK hr)⟩

/-- With at least one layer left, two boundary states differ in remaining cost by at most
`d * (d - 1) + K`. -/
theorem costToGo_spread {d L K : Nat} (hK : 1 ≤ K) {h : Nat} (hh : 1 ≤ h)
    {x x' : BState} (hx : x ∈ bstates d L K) (hx' : x' ∈ bstates d L K) {c : Nat}
    (hc : costToGo d L K h x = some c) :
    LEv (costToGo d L K h x') (c + (d * (d - 1) + K)) := by
  obtain ⟨o, E, hr, _⟩ := (costToGo_spec hx h).1 c hc
  obtain ⟨ha, hG⟩ := mem_bstates hx
  obtain ⟨ha', _⟩ := mem_bstates hx'
  let g : Nat → Nat → Nat := fun t i => max (startProg d x.rows t i) (startProg d x'.rows t i)
  have hlt : ∀ {a : List Nat}, (∀ i, i < d → a.getD i 0 < d) → ∀ i, startProg d a 0 i ≤ d - 1 := by
    intro a ha i
    by_cases hi : i < d
    · rw [show startProg d a 0 i = a.getD i 0 from ite_eq_left ⟨rfl, hi⟩]
      exact Nat.le_sub_one_of_lt (ha i hi)
    · rw [show startProg d a 0 i = 0 from ite_eq_right fun e => hi e.2]; exact Nat.zero_le _
  have hz : ∀ (a : List Nat) {t i : Nat}, ¬ (t = 0 ∧ i < d) → startProg d a t i = 0 :=
    fun a _ _ hn => ite_eq_right hn
  have hg0 : ∀ i, g 0 i ≤ d - 1 := fun i => Nat.max_le.mpr ⟨hlt ha i, hlt ha' i⟩
  have hgz : ∀ {t i : Nat}, ¬ (t = 0 ∧ i < d) → g t i = 0 := fun hn => by
    show max _ _ = 0
    rw [hz _ hn, hz _ hn]; rfl
  have hfull : ∀ t i, t = 0 ∧ i < d → fullProg d h t i = d := fun t i hb =>
    ite_eq_left ⟨hb.1 ▸ hh, hb.2⟩
  have hgd : ∀ t i, g t i ≤ d := by
    intro t i
    by_cases hb : t = 0 ∧ i < d
    · rw [hb.1]; exact Nat.le_trans (hg0 i) (Nat.sub_le d 1)
    · rw [hgz hb]; exact Nat.zero_le _
  obtain ⟨o₁, r1⟩ := climb (L := L) hK hgd _ (startProg d x'.rows) x'.cache
    (fun _ _ => Nat.le_max_right _ _) (fun _ _ hn => (hz _ hn).trans (hgz hn).symm) rfl
  obtain ⟨o₂, n, E', r2, hn⟩ := drun_follow hr
    (fun t i => by
      show (if t < h ∧ i < d then d else 0) ≤ d
      by_cases hb : t < h ∧ i < d
      · rw [ite_eq_left hb]; exact Nat.le_refl d
      · rw [ite_eq_right hb]; exact Nat.zero_le d)
    hG.1 hG.2.1 g [] (fun _ _ => Nat.le_max_left _ _)
    (fun t i => by
      by_cases hb : t = 0 ∧ i < d
      · dsimp only; rw [hfull t i hb]; exact hgd t i
      · rw [hgz hb]; exact Nat.zero_le _)
    List.Pairwise.nil (fun _ hm => absurd hm List.not_mem_nil)
  have hsum : sumTo d (fun i => g 0 i - startProg d x'.rows 0 i) ≤ d * (d - 1) := by
    have := sumTo_le (n := d) (f := fun i => g 0 i - startProg d x'.rows 0 i)
      (g := fun _ => d - 1) fun i _ => Nat.le_trans (Nat.sub_le _ _) (hg0 i)
    rw [sumTo_const] at this; exact this
  refine ((costToGo_spec hx' h).2 _ ⟨_, _, r1.trans r2,
    fun _ hm => absurd hm List.not_mem_nil⟩).mono ?_
  have hCK := hG.2.1
  dsimp only [List.length_nil] at hn
  omega

/-! ### Main theorems -/

/-- The trimming window. -/
def trimBound (d K : Nat) : Nat := d * (d - 1) + K

/-- Optimum over a boundary profile `v` with `h` layers still to run. -/
def profileOpt (d L K h : Nat) (v : BState → Option Nat) : Option Nat :=
  pairing (bstates d L K) (costToGo d L K) h v

/-- Trimming a profile to `min + d * (d - 1) + K` keeps every positive-horizon optimum. -/
theorem trim_preserves {d L K : Nat} (hK : 1 ≤ K) {h : Nat} (hh : 1 ≤ h)
    (v : BState → Option Nat) :
    profileOpt d L K h (trim (bstates d L K) (trimBound d K) v) = profileOpt d L K h v :=
  pairing_trim _ _ _ (fun _ hx _ hx' _ hc => costToGo_spread hK hh hx hx' hc) v

/-- The empty start: nothing computed, nothing cached. -/
def emptyState (d : Nat) : BState := ⟨tab d fun _ => 0, []⟩

/-- Profile after one layer. -/
def firstProfile (d L K : Nat) : BState → Option Nat := layerCost d L K (emptyState d)

/-- Trimmed profile after `j + 1` layers. -/
def trimmedProfile (d L K : Nat) : Nat → BState → Option Nat :=
  trimmed (bstates d L K) (layerCost d L K) (trimBound d K) (firstProfile d L K)

theorem empty_mem {d : Nat} (hd : 1 ≤ d) (L K : Nat) : emptyState d ∈ bstates d L K := by
  refine List.mem_flatMap.mpr ⟨_, tab_mem fun _ _ => hd, List.mem_flatMap.mpr ⟨[], ?_, ?_⟩⟩
  · have : ∀ P : List Page, [] ∈ subs P := by
      intro P
      induction P with
      | nil => exact List.mem_cons_self
      | cons a P ih => exact List.mem_append.mpr (.inl ih)
    exact this _
  · rw [ite_eq_left (show ([] : List Page).length ≤ K from Nat.zero_le K)]
    exact List.mem_cons_self

theorem costToGo_empty {d L K : Nat} (hd : 1 ≤ d) (hK : 1 ≤ K) (T : Nat) :
    costToGo d L K T (emptyState d) = some (Hopt d L K T) := by
  have hs := costToGo_spec (empty_mem hd L K) T
  have e : startProg d (emptyState d).rows = zeroProg := by
    funext t i
    by_cases hb : t = 0 ∧ i < d
    · exact (ite_eq_left hb).trans (tab_getD hb.2)
    · exact ite_eq_right hb
  rw [e] at hs
  have hb := best_spec (L := L) (K := K) (D := []) (supp_zero d T) (supp_full d T)
    List.Pairwise.nil (Nat.zero_le K)
  exact (hs.ext hb (fun c hc => ⟨c, hc, Nat.le_refl c⟩) fun c hc => ⟨c, hc, Nat.le_refl c⟩).trans
    (hopt_spec hd ⟨_, hcost_exists hK⟩).1

/-- The trimmed profiles give the exact optimum at every later depth. -/
theorem trimmedProfile_opt {d L K : Nat} (hd : 1 ≤ d) (hL : 1 ≤ L) (hK : 1 ≤ K) (j : Nat) {h : Nat}
    (hh : 1 ≤ h) :
    profileOpt d L K h (trimmedProfile d L K j) = some (Hopt d L K (j + h + 1)) := by
  refine (pairing_trimmed (bstates d L K) (layerCost d L K) (costToGo d L K) (trimBound d K)
    (fun h x hx => costToGo_succ hd hL h hx)
    (fun h hh _ hx _ hx' _ hc => costToGo_spread hK hh hx hx' hc) _ j h hh).trans ?_
  exact (costToGo_succ hd hL (j + h) (empty_mem hd L K)).symm.trans (costToGo_empty hd hK _)

/-- For every fixed `(d, L, K)` the optimum is eventually affine periodic in the number of layers,
with an explicit bound on where the period is found. -/
theorem hopt_eventually_periodic {d L K : Nat} (hd : 1 ≤ d) (hL : 1 ≤ L) (hK : 1 ≤ K) :
    ∃ s p Δ, 0 < p ∧ s + p ≤ (trimBound d K + 2) ^ (bstates d L K).length + 2 ∧
      ∀ j, s ≤ j → Hopt d L K (j + p) = Hopt d L K j + Δ := by
  obtain ⟨i, p, D, hp, hb, hs⟩ := trimmed_repeats (bstates d L K) (layerCost d L K)
    (trimBound d K) (v := firstProfile d L K) fun j => by
      obtain ⟨x, hx, e⟩ := minL_sound (trimmedProfile_opt hd hL hK j (Nat.le_refl 1))
      obtain ⟨a, _, ha, _, _⟩ := oadd_sound e
      obtain ⟨m, hm, _⟩ := minL_le hx (.refl ha)
      exact ⟨m, hm⟩
  refine ⟨i + 2, p, D, hp, by omega, fun j hj => ?_⟩
  obtain ⟨n, rfl⟩ : ∃ n, j = i + 2 + n := ⟨j - (i + 2), (Nat.add_sub_cancel' hj).symm⟩
  have h1 := trimmedProfile_opt hd hL hK (i + n) (Nat.le_refl 1)
  have h2 := trimmedProfile_opt hd hL hK (i + p + n) (Nat.le_refl 1)
  have h3 : profileOpt d L K 1 (trimmedProfile d L K (i + p + n)) =
      (profileOpt d L K 1 (trimmedProfile d L K (i + n))).map (· + D) :=
    pairing_shifted _ _ (hs n)
  rw [h1, h2] at h3
  have h4 : Hopt d L K (i + p + n + 1 + 1) = Hopt d L K (i + n + 1 + 1) + D := Option.some.inj h3
  rw [show i + 2 + n + p = i + p + n + 1 + 1 by omega, show i + 2 + n = i + n + 1 + 1 by omega]
  exact h4

end W1
