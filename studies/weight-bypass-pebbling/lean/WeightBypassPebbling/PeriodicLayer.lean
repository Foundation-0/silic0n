/-
One layer at a time, for every `(d, L, K)`.  A run is cut at the moment its first layer completes,
the remainder is relabelled to start at layer zero again, and any two boundary states differ in
remaining cost by at most `d * (d - 1) + K`.
-/
import WeightBypassPebbling.PeriodicSearch

namespace W1

/-- All weight pages. -/
def allPages (d L : Nat) : List Page :=
  (List.range L).flatMap fun m => (List.range d).flatMap fun i =>
    (List.range d).map fun k => ⟨m, i, k⟩

theorem mem_allPages {d L : Nat} {x : Page} :
    x ∈ allPages d L ↔ x.mat < L ∧ x.row < d ∧ x.col < d := by
  constructor
  · intro h
    obtain ⟨m, hm, h⟩ := List.mem_flatMap.mp h
    obtain ⟨i, hi, h⟩ := List.mem_flatMap.mp h
    obtain ⟨k, hk, rfl⟩ := List.mem_map.mp h
    exact ⟨List.mem_range.mp hm, List.mem_range.mp hi, List.mem_range.mp hk⟩
  · intro ⟨h1, h2, h3⟩
    exact List.mem_flatMap.mpr ⟨x.mat, List.mem_range.mpr h1, List.mem_flatMap.mpr
      ⟨x.row, List.mem_range.mpr h2, List.mem_map.mpr ⟨x.col, List.mem_range.mpr h3, rfl⟩⟩⟩

theorem allPages_nodup (d L : Nat) : (allPages d L).Nodup := by
  refine nodup_flatMap' (nodup_range' L) (fun m _ => nodup_flatMap' (nodup_range' d)
    (fun i _ => nodup_map' (nodup_range' d) fun k _ k' _ h => by injection h) ?_) ?_
  · intro i _ i' _ z hz hz'
    obtain ⟨k, _, rfl⟩ := List.mem_map.mp hz
    obtain ⟨k', _, h⟩ := List.mem_map.mp hz'
    injection h with _ h _; exact h.symm
  · intro m _ m' _ z hz hz'
    obtain ⟨i, _, hz⟩ := List.mem_flatMap.mp hz
    obtain ⟨k, _, rfl⟩ := List.mem_map.mp hz
    obtain ⟨i', _, hz'⟩ := List.mem_flatMap.mp hz'
    obtain ⟨k', _, h⟩ := List.mem_map.mp hz'
    injection h with h _ _; exact h.symm

/-- A legal cache. -/
def Good (d L K : Nat) (C : List Page) : Prop :=
  C.Nodup ∧ C.length ≤ K ∧ ∀ x, x ∈ C → x ∈ allPages d L

theorem DRun.good {d L K : Nat} (hL : 1 ≤ L) {σ τ : DS} {o : List Mac} {n : Nat}
    (h : DRun d L K σ o n τ) : Good d L K σ.cache → Good d L K τ.cache := by
  induction h with
  | refl _ => exact fun h => h
  | evict hn hs _ ih =>
    exact fun h => ih ⟨hn, Nat.le_trans (length_le_of_nodup_subset hn hs) h.2.1,
      fun x hx => h.2.2 x (hs x hx)⟩
  | hit _ _ _ ih => exact ih
  | miss hr hw hc _ ih =>
    refine fun h => ih ⟨List.nodup_cons.mpr ⟨hw, h.1⟩, hc, fun x hx => ?_⟩
    cases hx with
    | head => exact mem_allPages.mpr ⟨Nat.mod_lt _ hL, hr.1, hr.2.1⟩
    | tail _ hx => exact h.2.2 x hx

/-! ### Relabelling layers -/

/-- Page name as seen one layer later, and its inverse. -/
def rot (L : Nat) (x : Page) : Page := ⟨(x.mat + (L - 1)) % L, x.row, x.col⟩
def unrot (L : Nat) (x : Page) : Page := ⟨(x.mat + 1) % L, x.row, x.col⟩

theorem rot_unrot {L : Nat} {x : Page} (h : x.mat < L) : rot L (unrot L x) = x := by
  have : ((x.mat + 1) % L + (L - 1)) % L = x.mat := by
    rw [Nat.mod_add_mod, show x.mat + 1 + (L - 1) = x.mat + L by omega, Nat.add_mod_right,
      Nat.mod_eq_of_lt h]
  simp only [rot, unrot, this]

theorem unrot_rot {L : Nat} {x : Page} (h : x.mat < L) : unrot L (rot L x) = x := by
  have : ((x.mat + (L - 1)) % L + 1) % L = x.mat := by
    rw [Nat.mod_add_mod, show x.mat + (L - 1) + 1 = x.mat + L by omega, Nat.add_mod_right,
      Nat.mod_eq_of_lt h]
  simp only [rot, unrot, this]

theorem rot_page {L t i k : Nat} (hL : 1 ≤ L) : rot L ⟨(t + 1) % L, i, k⟩ = ⟨t % L, i, k⟩ := by
  have : ((t + 1) % L + (L - 1)) % L = t % L := by
    rw [Nat.mod_add_mod, show t + 1 + (L - 1) = t + L by omega, Nat.add_mod_right]
  simp only [rot, this]

theorem unrot_page {L t i k : Nat} : unrot L ⟨t % L, i, k⟩ = ⟨(t + 1) % L, i, k⟩ := by
  simp only [unrot, Nat.mod_add_mod]

/-- Forget a completed first layer. -/
def shiftF (f : Nat → Nat → Nat) : Nat → Nat → Nat := fun t i => f (t + 1) i

/-- Put a completed first layer in front. -/
def unF (d : Nat) (f : Nat → Nat → Nat) : Nat → Nat → Nat
  | 0, i => if i < d then d else 0
  | t + 1, i => f t i

theorem shiftF_bump (f : Nat → Nat → Nat) (t i : Nat) :
    shiftF (bump f (t + 1) i) = bump (shiftF f) t i := by
  funext t' i'
  by_cases h : t' = t ∧ i' = i
  · obtain ⟨rfl, rfl⟩ := h
    rw [bump_same]; exact bump_same f _ _
  · have : ¬ (t' + 1 = t + 1 ∧ i' = i) := fun e => h ⟨Nat.succ.inj e.1, e.2⟩
    simp only [shiftF, bump, ite_eq_right h, ite_eq_right this]

theorem unF_bump (d : Nat) (f : Nat → Nat → Nat) (t i : Nat) :
    unF d (bump f t i) = bump (unF d f) (t + 1) i := by
  funext t' i'
  cases t' with
  | zero => exact (bump_ne (f := unF d f) (i := i) (.inl (Nat.succ_ne_zero t).symm)).symm
  | succ t' =>
    by_cases h : t' = t ∧ i' = i
    · obtain ⟨rfl, rfl⟩ := h
      rw [bump_same]; exact bump_same f _ _
    · have : ¬ (t' + 1 = t + 1 ∧ i' = i) := fun e => h ⟨Nat.succ.inj e.1, e.2⟩
      simp only [unF, bump, ite_eq_right h, ite_eq_right this]

theorem map_nodup_of_inv {φ ψ : Page → Page} {C : List Page} (hC : C.Nodup)
    (h : ∀ x, x ∈ C → ψ (φ x) = x) : (C.map φ).Nodup :=
  nodup_map' hC fun x hx y hy e => by rw [← h x hx, e, h y hy]

theorem drun_shift {d L K : Nat} (hL : 1 ≤ L) {σ τ : DS} {o : List Mac} {n : Nat}
    (h : DRun d L K σ o n τ) : (∀ i, i < d → σ.prog 0 i = d) → Good d L K σ.cache →
    ∃ o', DRun d L K ⟨shiftF σ.prog, σ.cache.map (rot L)⟩ o' n
      ⟨shiftF τ.prog, τ.cache.map (rot L)⟩ := by
  have hmat : ∀ {x : Page}, x ∈ allPages d L → x.mat < L := fun h => (mem_allPages.mp h).1
  induction h with
  | refl _ => exact fun _ _ => ⟨[], .refl _⟩
  | evict hn hs h ih =>
    intro h0 hG
    have hG' := (DRun.evict hn hs (.refl _) : DRun d L K _ _ _ _).good hL hG
    obtain ⟨o', h'⟩ := ih h0 hG'
    refine ⟨o', .evict (map_nodup_of_inv hn fun x hx => unrot_rot (hmat (hG'.2.2 x hx))) ?_ h'⟩
    intro x hx
    obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hx
    exact List.mem_map.mpr ⟨y, hs y hy, rfl⟩
  | @hit f C o n τ t i hr hw h ih =>
    intro h0 hG
    obtain ⟨u, rfl⟩ : ∃ u, t = u + 1 := by
      cases t with
      | zero => exact absurd hr.2.1 (Nat.not_lt.mpr (Nat.le_of_eq (h0 i hr.1).symm))
      | succ u => exact ⟨u, rfl⟩
    obtain ⟨o', h'⟩ := ih (fun j hj => (bump_ne (i := i) (.inl (Nat.succ_ne_zero u).symm)).trans (h0 j hj)) hG
    dsimp only at h'
    rw [shiftF_bump] at h'
    refine ⟨_, .hit ⟨hr.1, hr.2.1, fun t' e => ?_⟩ ?_ h'⟩
    · exact hr.2.2 (t' + 1) (congrArg (· + 1) e)
    · exact List.mem_map.mpr ⟨_, hw, rot_page hL⟩
  | @miss f C o n τ t i hr hw hc h ih =>
    intro h0 hG
    obtain ⟨u, rfl⟩ : ∃ u, t = u + 1 := by
      cases t with
      | zero => exact absurd hr.2.1 (Nat.not_lt.mpr (Nat.le_of_eq (h0 i hr.1).symm))
      | succ u => exact ⟨u, rfl⟩
    have hG' := (DRun.miss hr hw hc (.refl _) : DRun d L K _ _ _ _).good hL hG
    obtain ⟨o', h'⟩ := ih (fun j hj => (bump_ne (i := i) (.inl (Nat.succ_ne_zero u).symm)).trans (h0 j hj)) hG'
    dsimp only at h'
    rw [shiftF_bump, List.map_cons, rot_page hL] at h'
    refine ⟨_, .miss ⟨hr.1, hr.2.1, fun t' e => ?_⟩ ?_ (by rw [List.length_map]; exact hc) h'⟩
    · exact hr.2.2 (t' + 1) (congrArg (· + 1) e)
    · intro hm
      obtain ⟨y, hy, e⟩ := List.mem_map.mp hm
      have h1 := unrot_rot (hmat (hG.2.2 y hy))
      rw [e] at h1
      have h2 : unrot L ⟨u % L, i, f (u + 1) i⟩ = ⟨(u + 1) % L, i, f (u + 1) i⟩ := unrot_page
      exact hw (h2 ▸ h1.trans rfl ▸ hy)

theorem drun_unshift {d L K : Nat} (hL : 1 ≤ L) {σ τ : DS} {o : List Mac} {n : Nat}
    (h : DRun d L K σ o n τ) : Good d L K σ.cache →
    ∃ o', DRun d L K ⟨unF d σ.prog, σ.cache.map (unrot L)⟩ o' n
      ⟨unF d τ.prog, τ.cache.map (unrot L)⟩ := by
  have hmat : ∀ {x : Page}, x ∈ allPages d L → x.mat < L := fun h => (mem_allPages.mp h).1
  have ready : ∀ {f : Nat → Nat → Nat} {t i : Nat}, Ready d f t i → Ready d (unF d f) (t + 1) i := by
    intro f t i hr
    refine ⟨hr.1, hr.2.1, fun t' e => ?_⟩
    have : t' = t := (Nat.succ.inj e).symm
    subst this
    cases t' with
    | zero => exact ite_eq_left hr.2.1
    | succ t' => exact hr.2.2 t' rfl
  induction h with
  | refl _ => exact fun _ => ⟨[], .refl _⟩
  | evict hn hs h ih =>
    intro hG
    have hG' := (DRun.evict hn hs (.refl _) : DRun d L K _ _ _ _).good hL hG
    obtain ⟨o', h'⟩ := ih hG'
    refine ⟨o', .evict (map_nodup_of_inv hn fun x hx => rot_unrot (hmat (hG'.2.2 x hx))) ?_ h'⟩
    intro x hx
    obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hx
    exact List.mem_map.mpr ⟨y, hs y hy, rfl⟩
  | @hit f C o n τ t i hr hw h ih =>
    intro hG
    obtain ⟨o', h'⟩ := ih hG
    dsimp only at h'
    rw [unF_bump] at h'
    exact ⟨_, .hit (ready hr) (List.mem_map.mpr ⟨_, hw, unrot_page⟩) h'⟩
  | @miss f C o n τ t i hr hw hc h ih =>
    intro hG
    have hG' := (DRun.miss hr hw hc (.refl _) : DRun d L K _ _ _ _).good hL hG
    obtain ⟨o', h'⟩ := ih hG'
    dsimp only at h'
    rw [unF_bump, List.map_cons, unrot_page] at h'
    refine ⟨_, .miss (ready hr) (fun hm => ?_) (by rw [List.length_map]; exact hc) h'⟩
    obtain ⟨y, hy, e⟩ := List.mem_map.mp hm
    have h1 := rot_unrot (hmat (hG.2.2 y hy))
    have h2 : rot L ⟨(t + 1) % L, i, f t i⟩ = ⟨t % L, i, f t i⟩ := rot_page hL
    have h3 : y = ⟨t % L, i, f t i⟩ := by rw [← h1, e]; exact h2
    exact hw (h3 ▸ hy)

/-! ### Cutting a run when its first layer completes -/

/-- The first layer is unfinished and the second has only started where that is allowed. -/
def Inside (d : Nat) (f : Nat → Nat → Nat) : Prop :=
  (∃ i, i < d ∧ f 0 i < d) ∧ (∀ i, i < d → f 0 i ≤ d) ∧
  (∀ i, i < d → ∀ k, k < f 1 i → f 0 k = d) ∧ (∀ t i, 2 ≤ t → f t i = 0) ∧
  (∀ t i, d ≤ i → f t i = 0)

/-- The first layer is complete and every row of the second is a proper prefix. -/
def AtCut (d : Nat) (f : Nat → Nat → Nat) : Prop :=
  (∀ i, i < d → f 0 i = d) ∧ (∀ i, i < d → f 1 i < d) ∧ (∀ t i, 2 ≤ t → f t i = 0) ∧
  (∀ t i, d ≤ i → f t i = 0)

theorem Inside.row1 {d : Nat} {f : Nat → Nat → Nat} (h : Inside d f) {i : Nat} (hi : i < d) :
    f 1 i < d := by
  obtain ⟨⟨j, hj, hlt⟩, _, h3, _, _⟩ := h
  refine Nat.lt_of_not_le fun hle => ?_
  have := h3 i hi j (by omega)
  omega

theorem inside_bump {d t i : Nat} {f : Nat → Nat → Nat} (h : Inside d f) (hr : Ready d f t i) :
    Inside d (bump f t i) ∨ AtCut d (bump f t i) := by
  have hrow := fun {i} (hi : i < d) => h.row1 hi
  obtain ⟨⟨j₀, hj₀, hl₀⟩, h2, h3, h4, h5⟩ := h
  obtain ⟨hi, hlt, hop⟩ := hr
  have h5' : ∀ t' i', d ≤ i' → bump f t i t' i' = 0 := fun t' i' h => by
    rw [bump_ne (.inr (by omega)), h5 t' i' h]
  match t, hlt, hop with
  | 0, hlt, _ =>
    have h4' : ∀ t' i', 2 ≤ t' → bump f 0 i t' i' = 0 := fun t' i' h => by
      rw [bump_ne (.inl (by omega)), h4 t' i' h]
    have hr1 : ∀ i', bump f 0 i 1 i' = f 1 i' := fun i' => bump_ne (.inl (by omega))
    have hle : ∀ j, j < d → bump f 0 i 0 j ≤ d := fun j hj => by
      by_cases e : j = i
      · subst e; rw [bump_same]; exact hlt
      · rw [bump_ne (.inr e)]; exact h2 j hj
    cases search (p := fun j => bump f 0 i 0 j < d) (fun _ => Nat.decLt _ _) d with
    | inl hs =>
      refine .inl ⟨hs, hle, fun j hj k hk => ?_, h4', h5'⟩
      rw [hr1] at hk
      have hfk := h3 j hj k hk
      by_cases e : k = i
      · subst e; omega
      · rw [bump_ne (.inr e)]; exact hfk
    | inr hs =>
      refine .inr ⟨fun j hj => Nat.le_antisymm (hle j hj) (Nat.le_of_not_lt (hs j hj)),
        fun j hj => ?_, h4', h5'⟩
      rw [hr1]; exact hrow hj
  | 1, hlt, hop =>
    left
    have hr0 : ∀ i', bump f 1 i 0 i' = f 0 i' := fun i' => bump_ne (.inl (by omega))
    refine ⟨?_, fun j hj => by rw [hr0]; exact h2 j hj, fun j hj k hk => ?_, fun t' i' h => ?_, h5'⟩
    · exact ⟨j₀, hj₀, by rw [hr0]; exact hl₀⟩
    · rw [hr0]
      by_cases e : j = i
      · subst e
        rw [bump_same] at hk
        cases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hk) with
        | inl hk => exact h3 j hj k hk
        | inr hk => rw [hk]; exact hop 0 rfl
      · rw [bump_ne (.inr e)] at hk; exact h3 j hj k hk
    · rw [bump_ne (.inl (by omega)), h4 t' i' h]
  | t + 2, _, hop =>
    exfalso
    have ho := hop (t + 1) rfl
    rw [h4 (t + 2) i (by omega)] at ho
    cases t with
    | zero => exact absurd ho (Nat.ne_of_lt (hrow (Nat.lt_of_le_of_lt (Nat.zero_le i) hi)))
    | succ t =>
      rw [h4 (t + 1 + 1) 0 (Nat.le_add_left 2 t)] at ho
      rw [← ho] at hi; exact Nat.not_lt_zero _ hi

/-- Every run that completes the first layer passes through a boundary state. -/
theorem drun_cut {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ) :
    Inside d σ.prog → (∀ i, i < d → τ.prog 0 i = d) →
    ∃ o₁ o₂ n₁ n₂ ρ, DRun d L K σ o₁ n₁ ρ ∧ DRun d L K ρ o₂ n₂ τ ∧ n = n₁ + n₂ ∧
      AtCut d ρ.prog := by
  induction h with
  | refl σ =>
    intro ⟨⟨i, hi, hlt⟩, _⟩ hf
    rw [hf i hi] at hlt; exact absurd hlt (Nat.lt_irrefl _)
  | evict hn hs _ ih =>
    intro hI hf
    obtain ⟨o₁, o₂, n₁, n₂, ρ, h1, h2, h3, h4⟩ := ih hI hf
    exact ⟨o₁, o₂, n₁, n₂, ρ, .evict hn hs h1, h2, h3, h4⟩
  | hit hr hw h ih =>
    intro hI hf
    cases inside_bump hI hr with
    | inl hI' =>
      obtain ⟨o₁, o₂, n₁, n₂, ρ, h1, h2, h3, h4⟩ := ih hI' hf
      exact ⟨_, o₂, n₁, n₂, ρ, .hit hr hw h1, h2, h3, h4⟩
    | inr hc => exact ⟨_, _, 0, _, _, .hit hr hw (.refl _), h, (Nat.zero_add _).symm, hc⟩
  | miss hr hw hk h ih =>
    intro hI hf
    cases inside_bump hI hr with
    | inl hI' =>
      obtain ⟨o₁, o₂, n₁, n₂, ρ, h1, h2, h3, h4⟩ := ih hI' hf
      exact ⟨_, o₂, n₁ + 1, n₂, ρ, .miss hr hw hk h1, h2, by omega, h4⟩
    | inr hc => exact ⟨_, _, 0 + 1, _, _, .miss hr hw hk (.refl _), h, by omega, hc⟩

/-! ### Cost difference of two boundary states -/

theorem inter_count {C C' D : List Page} (hC : C'.Nodup) (hD : D.Nodup)
    (h1 : ∀ x, x ∈ C' → x ∈ C) (h2 : ∀ x, x ∈ D → x ∈ C) :
    ∃ I : List Page, I.Nodup ∧ (∀ x, x ∈ I → x ∈ C' ∧ x ∈ D) ∧
      C'.length + D.length ≤ C.length + I.length := by
  induction C' generalizing C D with
  | nil =>
    refine ⟨[], List.Pairwise.nil, fun x hx => absurd hx List.not_mem_nil, ?_⟩
    have := length_le_of_nodup_subset hD h2
    simp only [List.length_nil]; omega
  | cons a C' ih =>
    have hn := List.nodup_cons.mp hC
    have ha : a ∈ C := h1 a List.mem_cons_self
    have hl := erase_len ha
    have h1' : ∀ x, x ∈ C' → x ∈ C.erase a := fun x hx =>
      mem_erase_of_ne' (fun e => hn.1 (e ▸ hx)) (h1 x (List.mem_cons_of_mem _ hx))
    cases decMem a D with
    | isTrue hd =>
      have hl' := erase_len hd
      have hne := nodup_erase' (a := a) hD
      obtain ⟨I, i1, i2, i3⟩ := ih hn.2 hne.1 h1' (fun x hx =>
        mem_erase_of_ne' (fun e => hne.2 (e ▸ hx)) (h2 x (mem_of_mem_erase' hx)))
      refine ⟨a :: I, List.nodup_cons.mpr ⟨fun hm => hn.1 (i2 a hm).1, i1⟩, fun x hx => ?_, ?_⟩
      · cases hx with
        | head => exact ⟨List.mem_cons_self, hd⟩
        | tail _ hx => exact ⟨List.mem_cons_of_mem _ (i2 x hx).1, mem_of_mem_erase' (i2 x hx).2⟩
      · simp only [List.length_cons]; omega
    | isFalse hd =>
      obtain ⟨I, i1, i2, i3⟩ := ih hn.2 hD h1' (fun x hx =>
        mem_erase_of_ne' (fun e => hd (e ▸ hx)) (h2 x hx))
      refine ⟨I, i1, fun x hx => ⟨List.mem_cons_of_mem _ (i2 x hx).1, (i2 x hx).2⟩, ?_⟩
      simp only [List.length_cons]; omega

/-- What stays true when both runs do the same next operation. -/
theorem follow_same {d : Nat} {f f' g : Nat → Nat → Nat} {t i : Nat} (hd : ∀ t i, g t i ≤ d)
    (h1 : ∀ t i, f t i ≤ f' t i) (h2 : ∀ t i, f' t i ≤ g t i)
    (hm : ∀ t' i', bump f t i t' i' ≤ g t' i') (hr : Ready d f t i) (he : f' t i = f t i) :
    (∀ t' i', bump f t i t' i' ≤ bump f' t i t' i') ∧ (∀ t' i', bump f' t i t' i' ≤ g t' i') ∧
    Ready d f' t i := by
  refine ⟨fun t' i' => ?_, fun t' i' => ?_, hr.1, he ▸ hr.2.1, fun t' e => ?_⟩
  · by_cases e : t' = t ∧ i' = i
    · obtain ⟨rfl, rfl⟩ := e
      rw [bump_same, bump_same, he]; exact Nat.le_refl _
    · simp only [bump, ite_eq_right e]; exact h1 t' i'
  · by_cases e : t' = t ∧ i' = i
    · obtain ⟨rfl, rfl⟩ := e
      have := hm t' i'
      rw [bump_same] at this ⊢; rw [he]; exact this
    · simp only [bump, ite_eq_right e]; exact h2 t' i'
  · rw [he]
    refine Nat.le_antisymm (Nat.le_trans (h2 _ _) (hd _ _)) ?_
    have := hr.2.2 t' e
    have := h1 t' (f t i)
    omega

/-- What stays true when the run ahead has already done the next operation. -/
theorem follow_skip {f f' : Nat → Nat → Nat} {t i : Nat} (h1 : ∀ t i, f t i ≤ f' t i)
    (he : ¬ f' t i = f t i) : ∀ t' i', bump f t i t' i' ≤ f' t' i' := by
  intro t' i'
  by_cases e : t' = t ∧ i' = i
  · obtain ⟨rfl, rfl⟩ := e
    have := h1 t' i'
    rw [bump_same]; omega
  · simp only [bump, ite_eq_right e]; exact h1 t' i'

/-- A state that is further ahead and holds part of the cache can follow the same run, skipping
work already done, at an extra cost of the pages it lacks. -/
theorem drun_follow {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ)
    (hd : ∀ t i, τ.prog t i ≤ d) : σ.cache.Nodup → σ.cache.length ≤ K →
    ∀ f' C', (∀ t i, σ.prog t i ≤ f' t i) →
    (∀ t i, f' t i ≤ τ.prog t i) → C'.Nodup → (∀ x, x ∈ C' → x ∈ σ.cache) →
    ∃ o' n' E', DRun d L K ⟨f', C'⟩ o' n' ⟨τ.prog, E'⟩ ∧ n' + C'.length ≤ n + σ.cache.length := by
  induction h with
  | refl σ =>
    intro _ _ f' C' h1 h2 hC hs
    have : f' = σ.prog := by funext t i; exact Nat.le_antisymm (h2 t i) (h1 t i)
    subst this
    refine ⟨[], 0, C', .refl _, ?_⟩
    have := length_le_of_nodup_subset hC hs
    omega
  | evict hn hs' _ ih =>
    intro _ hCK f' C' h1 h2 hC hs
    obtain ⟨I, i1, i2, i3⟩ := inter_count hC hn hs hs'
    obtain ⟨o', n', E', r1, r2⟩ := ih hd hn (Nat.le_trans (length_le_of_nodup_subset hn hs') hCK)
      f' I h1 h2 i1 fun x hx => (i2 x hx).2
    refine ⟨o', n', E', .evict i1 (fun x hx => (i2 x hx).1) r1, ?_⟩
    dsimp only at r2 i3 ⊢
    omega
  | @hit f C o n τ t i hr hw h ih =>
    intro hCn hCK f' C' h1 h2 hC hs
    by_cases he : f' t i = f t i
    · obtain ⟨h1', h2', hr'⟩ := follow_same hd h1 h2 h.mono hr he
      cases decMem (⟨t % L, i, f' t i⟩ : Page) C' with
      | isTrue hm =>
        obtain ⟨o', n', E', r1, r2⟩ := ih hd hCn hCK _ C' h1' h2' hC hs
        exact ⟨_, n', E', .hit hr' hm r1, r2⟩
      | isFalse hm =>
        have hs1 : ∀ x, x ∈ (⟨t % L, i, f' t i⟩ : Page) :: C' → x ∈ C := fun x hx => by
          cases hx with
          | head => rw [he]; exact hw
          | tail _ hx => exact hs x hx
        have hn1 := List.nodup_cons.mpr ⟨hm, hC⟩
        have hlt := length_le_of_nodup_subset hn1 hs1
        rw [List.length_cons] at hlt
        obtain ⟨o', n', E', r1, r2⟩ := ih hd hCn hCK _ _ h1' h2' hn1 hs1
        refine ⟨_, n' + 1, E', .miss hr' hm (Nat.le_trans hlt hCK) r1, ?_⟩
        rw [List.length_cons] at r2
        dsimp only at r2 ⊢
        omega
    · exact ih hd hCn hCK f' C' (follow_skip h1 he) h2 hC hs
  | @miss f C o n τ t i hr hw hc h ih =>
    intro hCn hCK f' C' h1 h2 hC hs
    have hn1 : (⟨t % L, i, f t i⟩ :: C : List Page).Nodup := List.nodup_cons.mpr ⟨hw, hCn⟩
    by_cases he : f' t i = f t i
    · obtain ⟨h1', h2', hr'⟩ := follow_same hd h1 h2 h.mono hr he
      have hm : ¬ (⟨t % L, i, f' t i⟩ : Page) ∈ C' := fun hm => hw (he ▸ hs _ hm)
      have hle := length_le_of_nodup_subset hC hs
      obtain ⟨o', n', E', r1, r2⟩ := ih hd hn1 hc _ (⟨t % L, i, f' t i⟩ :: C') h1' h2'
        (List.nodup_cons.mpr ⟨hm, hC⟩) fun x hx => by
          cases hx with
          | head => rw [he]; exact List.mem_cons_self
          | tail _ hx => exact List.mem_cons_of_mem _ (hs x hx)
      refine ⟨_, n' + 1, E', .miss hr' hm (Nat.lt_of_le_of_lt hle hc) r1, ?_⟩
      rw [List.length_cons] at r2
      dsimp only at r2 hle ⊢
      rw [List.length_cons] at r2
      omega
    · obtain ⟨o', n', E', r1, r2⟩ := ih hd hn1 hc f' C' (follow_skip h1 he) h2 hC
        fun x hx => List.mem_cons_of_mem _ (hs x hx)
      refine ⟨o', n', E', r1, ?_⟩
      dsimp only at r2 ⊢
      rw [List.length_cons] at r2
      omega

end W1
