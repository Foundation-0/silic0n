/-
The boundary recurrence for `d = L = 2` computes the scalar MAC DAG optimum exactly.
Soundness: every finite table entry is the cost of a real run.  Dominance: every run, with any
eviction policy, is matched by a table entry of no larger cost whose cache contains the run's.
-/
import WeightBypassPebbling.ProfileTrie
import WeightBypassPebbling.Progress

namespace W1

/-- States reachable from the cold start, built from the last move. -/
inductive Reach (d L K : Nat) : (Nat → Nat → Nat) → List Page → Nat → Prop where
  | start : Reach d L K zeroProg [] 0
  | evict {f : Nat → Nat → Nat} {C D : List Page} {n : Nat} (h : Reach d L K f C n)
      (hn : D.Nodup) (hs : ∀ x, x ∈ D → x ∈ C) : Reach d L K f D n
  | hit {f : Nat → Nat → Nat} {C : List Page} {n t i : Nat} (h : Reach d L K f C n)
      (hr : Ready d f t i) (hw : (⟨t % L, i, f t i⟩ : Page) ∈ C) : Reach d L K (bump f t i) C n
  | miss {f : Nat → Nat → Nat} {C : List Page} {n t i : Nat} (h : Reach d L K f C n)
      (hr : Ready d f t i) (hw : (⟨t % L, i, f t i⟩ : Page) ∉ C) (hc : C.length < K) :
      Reach d L K (bump f t i) (⟨t % L, i, f t i⟩ :: C) (n + 1)

theorem reach_of_drun {d L K : Nat} {σ τ : DS} {o : List Mac} {n : Nat} (h : DRun d L K σ o n τ) :
    ∀ {c}, Reach d L K σ.prog σ.cache c → Reach d L K τ.prog τ.cache (c + n) := by
  induction h with
  | refl _ => exact fun h => h
  | evict hn hs _ ih => exact fun h => ih (h.evict hn hs)
  | hit hr hw _ ih => exact fun h => ih (h.hit hr hw)
  | miss hr hw hc _ ih =>
    intro c h
    have := ih (h.miss hr hw hc)
    rw [Nat.add_assoc, Nat.add_comm 1] at this
    exact this

theorem drun_of_reach {d L K : Nat} {f : Nat → Nat → Nat} {C : List Page} {n : Nat}
    (h : Reach d L K f C n) : ∃ o, DRun d L K ⟨zeroProg, []⟩ o n ⟨f, C⟩ := by
  induction h with
  | start => exact ⟨_, .refl _⟩
  | evict _ hn hs ih => obtain ⟨o, h⟩ := ih; exact ⟨_, h.trans (.evict hn hs (.refl _))⟩
  | hit _ hr hw ih => obtain ⟨o, h⟩ := ih; exact ⟨_, h.trans (.hit hr hw (.refl _))⟩
  | miss _ hr hw hc ih => obtain ⟨o, h⟩ := ih; exact ⟨_, h.trans (.miss hr hw hc (.refl _))⟩

theorem hcost_iff_reach {d L T K h : Nat} (hd : 1 ≤ d) :
    HCost d L T K h ↔ ∃ E, Reach d L K (fullProg d T) E h := by
  rw [hcost_iff hd]
  constructor
  · intro ⟨o, E, h⟩
    have := reach_of_drun h .start
    rw [Nat.zero_add] at this
    exact ⟨E, this⟩
  · intro ⟨E, h⟩
    obtain ⟨o, h⟩ := drun_of_reach h
    exact ⟨o, E, h⟩

namespace Two

/-- Page stored at trie level `q` when layer `j` is the current layer. -/
def pg (j q : Nat) : Page := ⟨(j + q % 2) % 2, q / 4, q / 2 % 2⟩

theorem pg_inj {j q r : Nat} (_ : q < 8) (_ : r < 8) (h : pg j q = pg j r) : q = r := by
  injection h with h1 h2 h3
  omega

/-- The cache a path stands for. -/
def cset (j : Nat) (p : List Bool) : List Page := ((List.range 8).filter (has p)).map (pg j)

theorem mem_cset {j : Nat} {p : List Bool} {x : Page} :
    x ∈ cset j p ↔ ∃ q, q < 8 ∧ has p q = true ∧ x = pg j q := by
  constructor
  · intro h
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp h
    have := List.mem_filter.mp hq
    exact ⟨q, List.mem_range.mp this.1, this.2, rfl⟩
  · intro ⟨q, h1, h2, h3⟩
    exact List.mem_map.mpr ⟨q, List.mem_filter.mpr ⟨List.mem_range.mpr h1, h2⟩, h3.symm⟩

theorem cset_nodup (j : Nat) (p : List Bool) : (cset j p).Nodup := by
  refine nodup_map' (List.Pairwise.filter _ (nodup_range' 8)) ?_
  intro x hx y hy h
  exact pg_inj (List.mem_range.mp (List.mem_filter.mp hx).1)
    (List.mem_range.mp (List.mem_filter.mp hy).1) h

theorem len_filter : ∀ (p : List Bool) (n : Nat),
    ((List.range' n p.length).filter fun q => has p (q - n)).length = cnt p
  | [], _ => rfl
  | b :: p, n => by
    have ih := len_filter p (n + 1)
    have hc : ((List.range' (n + 1) p.length).filter fun q => has (b :: p) (q - n)) =
        (List.range' (n + 1) p.length).filter fun q => has p (q - (n + 1)) := by
      refine List.filter_congr fun q hq => ?_
      have := (List.mem_range'_1.mp hq).1
      obtain ⟨m, rfl⟩ : ∃ m, q = n + 1 + m := ⟨q - (n + 1), by omega⟩
      rw [show n + 1 + m - n = m + 1 by omega, show n + 1 + m - (n + 1) = m by omega]
      rfl
    rw [List.length_cons, List.range'_succ, List.filter_cons, hc, Nat.sub_self]
    cases b
    · exact ih
    · exact congrArg (· + 1) ih

theorem cset_length (j : Nat) {p : List Bool} (hp : p.length = 8) :
    (cset j p).length = cnt p := by
  rw [cset, List.length_map, ← len_filter p 0, hp, List.range_eq_range']
  rfl

/-! ### Soundness -/

/-- Every finite entry of `t` is the cost of a run reaching progress `f`. -/
def Snd (K : Nat) (f : Nat → Nat → Nat) (j : Nat) (t : Tr) : Prop :=
  ∀ p, p.length = 8 → ∀ c, t.get p = some c → Reach 2 2 K f (cset j p) c

theorem snd_nil (K : Nat) (f : Nat → Nat → Nat) (j : Nat) : Snd K f j .nil := by
  intro p _ c h; rw [Tr.get_nil] at h; cases h

theorem Snd.merge {K : Nat} {f : Nat → Nat → Nat} {j : Nat} {s t : Tr} (hs : Snd K f j s)
    (ht : Snd K f j t) : Snd K f j (Tr.merge 8 s t) := by
  intro p hp c h
  cases Tr.merge_sound hp h with
  | inl h => exact hs p hp c h
  | inr h => exact ht p hp c h

theorem Snd.serve {K : Nat} {f : Nat → Nat → Nat} {j : Nat} {t : Tr} (hs : Snd K f j t)
    {q l i : Nat} (hq : q < 8) (hr : Ready 2 f l i) (hw : (⟨l % 2, i, f l i⟩ : Page) = pg j q) :
    Snd K (bump f l i) j (serve K q t) := by
  intro p hp c h
  cases Tr.merge_sound hp h with
  | inl h =>
    rw [Tr.get_having (by omega)] at h
    by_cases hb : has p q = true
    · rw [ite_eq_left hb] at h
      refine (hs p hp c h).hit hr ?_
      rw [hw]; exact mem_cset.mpr ⟨q, hq, hb, rfl⟩
    · rw [ite_eq_right hb] at h; cases h
  | inr h =>
    rw [Tr.get_shift, Tr.get_insert (by omega)] at h
    by_cases hb : has p q = true
    · rw [ite_eq_left hb] at h
      cases hg : Tr.get (Tr.room 8 K t) (put p q false) with
      | none => rw [hg] at h; cases h
      | some c₀ =>
        rw [hg] at h
        have hc : c₀ + 1 = c := Option.some.inj h
        subst hc
        have hp0 : (put p q false).length = 8 := (put_length p q false).trans hp
        have hoff : has (put p q false) q = false := has_put_eq p false (by omega)
        have key : cnt (put p q false) < K → Reach 2 2 K f (cset j (put p q false)) c₀ →
            Reach 2 2 K (bump f l i) (cset j p) (c₀ + 1) := by
          intro hk hR
          have hni : (⟨l % 2, i, f l i⟩ : Page) ∉ cset j (put p q false) := by
            rw [hw]
            intro hm
            obtain ⟨r, hr1, hr2, hr3⟩ := mem_cset.mp hm
            rw [← pg_inj hq hr1 hr3, hoff] at hr2
            cases hr2
          refine (hR.miss hr hni (by rw [cset_length j hp0]; exact hk)).evict (cset_nodup j p) ?_
          intro x hx
          obtain ⟨r, hr1, hr2, rfl⟩ := mem_cset.mp hx
          by_cases hrq : r = q
          · subst hrq; rw [hw]; exact List.mem_cons_self
          · refine List.mem_cons_of_mem _ (mem_cset.mpr ⟨r, hr1, ?_, rfl⟩)
            rw [has_put_ne p false hrq]; exact hr2
        cases Tr.room_sound hp0 hg with
        | inl h => exact key h.2 (hs _ hp0 _ h.1)
        | inr h =>
          obtain ⟨h1, m, h2, h3, h4⟩ := h
          refine key (by omega) ((hs _ ((put_length _ m true).trans hp0) _ h4).evict
            (cset_nodup j _) ?_)
          intro x hx
          obtain ⟨r, hr1, hr2, rfl⟩ := mem_cset.mp hx
          refine mem_cset.mpr ⟨r, hr1, ?_, rfl⟩
          have : r ≠ m := fun e => by rw [e, h3] at hr2; cases hr2
          rw [has_put_ne _ true this]; exact hr2
    · rw [ite_eq_right hb] at h; cases h

theorem swp_facts : ∀ (p : List Bool), p.length = 8 → (Tr.swp p).length = 8 ∧
    Tr.swp (Tr.swp p) = p ∧ cnt (Tr.swp p) = cnt p ∧
    ∀ q, q < 8 → has (Tr.swp p) (q + 1 - 2 * (q % 2)) = has p q := by
  intro p hp
  match p, hp with
  | [a, b, c, d, e, f, g, h], _ =>
    refine ⟨rfl, rfl, ?_, ?_⟩
    · cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases f <;> cases g <;>
        cases h <;> rfl
    · intro q hq
      match q, hq with
      | 0, _ | 1, _ | 2, _ | 3, _ | 4, _ | 5, _ | 6, _ | 7, _ => rfl

theorem pg_swap (j : Nat) {q : Nat} (hq : q < 8) : pg (j + 1) (q + 1 - 2 * (q % 2)) = pg j q := by
  have h1 : (j + 1 + (q + 1 - 2 * (q % 2)) % 2) % 2 = (j + q % 2) % 2 := by omega
  have h2 : (q + 1 - 2 * (q % 2)) / 4 = q / 4 := by omega
  have h3 : (q + 1 - 2 * (q % 2)) / 2 % 2 = q / 2 % 2 := by omega
  simp only [pg, h1, h2, h3]

theorem mem_cset_swap (j : Nat) {p : List Bool} (hp : p.length = 8) {x : Page}
    (h : x ∈ cset j p) : x ∈ cset (j + 1) (Tr.swp p) := by
  obtain ⟨q, h1, h2, rfl⟩ := mem_cset.mp h
  refine mem_cset.mpr ⟨q + 1 - 2 * (q % 2), by omega, ?_, (pg_swap j h1).symm⟩
  rw [(swp_facts p hp).2.2.2 q h1]; exact h2

theorem mem_cset_unswap (j : Nat) {p : List Bool} (hp : p.length = 8) {x : Page}
    (h : x ∈ cset (j + 1) p) : x ∈ cset j (Tr.swp p) := by
  obtain ⟨q, h1, h2, rfl⟩ := mem_cset.mp h
  refine mem_cset.mpr ⟨q + 1 - 2 * (q % 2), by omega, ?_, ?_⟩
  · rw [(swp_facts p hp).2.2.2 q h1]; exact h2
  · have h3 := pg_swap j (q := q + 1 - 2 * (q % 2)) (by omega)
    rw [← h3]
    congr 1
    omega

theorem Snd.swap {K : Nat} {f : Nat → Nat → Nat} {j : Nat} {t : Tr} (hs : Snd K f j t) :
    Snd K f (j + 1) (t.swap 4) := by
  intro p hp c h
  rw [Tr.get_swap hp] at h
  exact (hs _ (swp_facts p hp).1 c h).evict (cset_nodup _ _) fun x hx => mem_cset_unswap j hp hx

/-! ### Dominance -/

/-- Some entry of `t` costs at most `c` and its cache contains `E`. -/
def Cov (K j : Nat) (t : Tr) (E : List Page) (c : Nat) : Prop :=
  ∃ p, p.length = 8 ∧ cnt p ≤ K ∧ (∀ x, x ∈ E → x ∈ cset j p) ∧ LEv (t.get p) c

theorem Cov.left {K j : Nat} {s : Tr} {E : List Page} {c : Nat} (h : Cov K j s E c) (t : Tr) :
    Cov K j (Tr.merge 8 s t) E c :=
  let ⟨p, h1, h2, h3, h4⟩ := h
  ⟨p, h1, h2, h3, Tr.merge_le h1 (.inl h4)⟩

theorem Cov.right {K j : Nat} {t : Tr} {E : List Page} {c : Nat} (h : Cov K j t E c) (s : Tr) :
    Cov K j (Tr.merge 8 s t) E c :=
  let ⟨p, h1, h2, h3, h4⟩ := h
  ⟨p, h1, h2, h3, Tr.merge_le h1 (.inr h4)⟩

theorem Cov.having {K j q : Nat} {t : Tr} {E : List Page} {p : List Bool} {c : Nat}
    (h1 : p.length = 8) (h2 : cnt p ≤ K) (h3 : ∀ x, x ∈ E → x ∈ cset j p) (h4 : LEv (t.get p) c)
    (hq : q < 8) (hb : has p q = true) : Cov K j (W1.serve K q t) E c := by
  refine Cov.left ⟨p, h1, h2, h3, ?_⟩ _
  rw [Tr.get_having (by omega), ite_eq_left hb]; exact h4

theorem Cov.hit {K j q : Nat} {t : Tr} {E : List Page} {c : Nat} (h : Cov K j t E c)
    (hq : q < 8) (hw : pg j q ∈ E) : Cov K j (W1.serve K q t) E c := by
  obtain ⟨p, h1, h2, h3, h4⟩ := h
  refine Cov.having h1 h2 h3 h4 hq ?_
  obtain ⟨r, hr1, hr2, hr3⟩ := mem_cset.mp (h3 _ hw)
  rw [pg_inj hq hr1 hr3]; exact hr2

theorem Cov.miss {K j q : Nat} {t : Tr} {E : List Page} {c : Nat} (h : Cov K j t E c)
    (hq : q < 8) (hK : E.length < K) : Cov K j (W1.serve K q t) (pg j q :: E) (c + 1) := by
  obtain ⟨p, h1, h2, h3, h4⟩ := h
  by_cases hb : has p q = true
  · refine Cov.having h1 h2 (fun x hx => ?_) (h4.mono (Nat.le_succ c)) hq hb
    cases hx with
    | head => exact mem_cset.mpr ⟨q, hq, hb, rfl⟩
    | tail _ hx => exact h3 x hx
  · have hb : has p q = false := by cases h : has p q <;> first | rfl | exact absurd h hb
    -- a path with room for page `q` that still covers `E`
    have key : ∀ p', p'.length = 8 → cnt p' < K → has p' q = false →
        (∀ x, x ∈ E → x ∈ cset j p') → LEv (Tr.get (Tr.room 8 K t) p') c →
        Cov K j (W1.serve K q t) (pg j q :: E) (c + 1) := by
      intro p' h1' h2' hb' h3' h4'
      have hon : has (put p' q true) q = true := has_put_eq p' true (by omega)
      refine Cov.right ⟨put p' q true, (put_length _ _ _).trans h1', ?_, ?_, ?_⟩ _
      · rw [cnt_put_true p' (by omega) hb']; exact h2'
      · intro x hx
        cases hx with
        | head => exact mem_cset.mpr ⟨q, hq, hon, rfl⟩
        | tail _ hx =>
          obtain ⟨r, hr1, hr2, hr3⟩ := mem_cset.mp (h3' x hx)
          refine mem_cset.mpr ⟨r, hr1, ?_, hr3⟩
          by_cases hrq : r = q
          · rw [hrq]; exact hon
          · rw [has_put_ne p' true hrq]; exact hr2
      · rw [Tr.get_shift, Tr.get_insert (by rw [put_length]; omega), ite_eq_left hon, put_put,
          put_self p' hb']
        obtain ⟨a, ha1, ha2⟩ := h4'
        exact ⟨a + 1, by rw [ha1]; rfl, Nat.succ_le_succ ha2⟩
    obtain ⟨a, ha1, ha2⟩ := h4
    by_cases hk : cnt p < K
    · exact key p h1 hk hb h3 ((Tr.room_keep h1 ha1 hk).mono ha2)
    · have hk' : cnt p = K := by omega
      -- a full table cache holds a page the run does not have
      have hv : ∃ i, i < 8 ∧ has p i = true ∧ pg j i ∉ E := by
        have dec : ∀ i, Decidable (has p i = true ∧ pg j i ∉ E) := fun i =>
          have := decMem (pg j i) E
          inferInstance
        have search : ∀ n, (∃ i, i < n ∧ has p i = true ∧ pg j i ∉ E) ∨
            ∀ i, i < n → ¬ (has p i = true ∧ pg j i ∉ E) := by
          intro n
          induction n with
          | zero => exact .inr fun i hi => absurd hi (Nat.not_lt_zero i)
          | succ n ih =>
            cases ih with
            | inl h => obtain ⟨i, h1, h2⟩ := h; exact .inl ⟨i, Nat.lt_succ_of_lt h1, h2⟩
            | inr h =>
              cases dec n with
              | isTrue hd => exact .inl ⟨n, Nat.lt_succ_self n, hd⟩
              | isFalse hd =>
                refine .inr fun i hi => ?_
                cases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hi) with
                | inl hi => exact h i hi
                | inr hi => rw [hi]; exact hd
        cases search 8 with
        | inl h => exact h
        | inr hall =>
          have : (cset j p).length ≤ E.length := by
            refine length_le_of_nodup_subset (cset_nodup j p) fun x hx => ?_
            obtain ⟨r, hr1, hr2, rfl⟩ := mem_cset.mp hx
            cases decMem (pg j r) E with
            | isTrue h => exact h
            | isFalse h => exact absurd ⟨hr2, h⟩ (hall r hr1)
          rw [cset_length j h1] at this
          omega
      obtain ⟨i, hi1, hi2, hi3⟩ := hv
      have hiq : i ≠ q := fun e => by rw [e, hb] at hi2; cases hi2
      refine key (put p i false) ((put_length _ _ _).trans h1) ?_ ?_ ?_
        ((Tr.room_drop h1 ha1 hk' hi2).mono ha2)
      · have := cnt_put_false p hi2; omega
      · rw [has_put_ne p false (fun e => hiq e.symm)]; exact hb
      · intro x hx
        obtain ⟨r, hr1, hr2, hr3⟩ := mem_cset.mp (h3 x hx)
        refine mem_cset.mpr ⟨r, hr1, ?_, hr3⟩
        have : r ≠ i := fun e => hi3 (by rw [← e, ← hr3]; exact hx)
        rw [has_put_ne p false this]; exact hr2

theorem Cov.swap {K j : Nat} {t : Tr} {E : List Page} {c : Nat} (h : Cov K j t E c) :
    Cov K (j + 1) (t.swap 4) E c := by
  obtain ⟨p, h1, h2, h3, h4⟩ := h
  have hf := swp_facts p h1
  refine ⟨Tr.swp p, hf.1, by rw [hf.2.2.1]; exact h2, fun x hx => mem_cset_swap j h1 (h3 x hx), ?_⟩
  rw [Tr.get_swap hf.1, hf.2.1]; exact h4

/-! ### The profile at every point inside a layer -/

section nodes
variable (K : Nat) (P : Profile)

def n10 : Tr := Tr.merge 8 P.p10 (serve K 0 P.p00)
def n01 : Tr := Tr.merge 8 P.p01 (serve K 4 P.p00)
def n11 : Tr := Tr.merge 8 P.p11 (Tr.merge 8 (serve K 4 (n10 K P)) (serve K 0 (n01 K P)))
def n20 : Tr := serve K 2 (n10 K P)
def n02 : Tr := serve K 6 (n01 K P)
def n21 : Tr := Tr.merge 8 (serve K 4 (n20 K P)) (serve K 2 (n11 K P))
def n12 : Tr := Tr.merge 8 (serve K 6 (n11 K P)) (serve K 0 (n02 K P))
def n2010 : Tr := serve K 1 (n20 K P)
def n2001 : Tr := serve K 5 (n20 K P)
def n2011 : Tr := Tr.merge 8 (serve K 1 (n2001 K P)) (serve K 5 (n2010 K P))
def n2110 : Tr := Tr.merge 8 (serve K 4 (n2010 K P)) (serve K 1 (n21 K P))
def n2101 : Tr := Tr.merge 8 (serve K 4 (n2001 K P)) (serve K 5 (n21 K P))
def n2111 : Tr := Tr.merge 8 (serve K 4 (n2011 K P))
  (Tr.merge 8 (serve K 1 (n2101 K P)) (serve K 5 (n2110 K P)))
def n22 : Tr := Tr.merge 8 (serve K 6 (n21 K P)) (serve K 2 (n12 K P))

theorem step_eq : step K P = ⟨(n22 K P).swap 4, (serve K 6 (n2101 K P)).swap 4,
    (serve K 6 (n2110 K P)).swap 4, (serve K 6 (n2111 K P)).swap 4⟩ := rfl

end nodes

/-- Progress inside layer `j`: rows at `a, b`, next layer at `c, d`. -/
def lp (j a b c d : Nat) : Nat → Nat → Nat := fun t i =>
  if i = 0 then (if t < j then 2 else if t = j then a else if t = j + 1 then c else 0)
  else if i = 1 then (if t < j then 2 else if t = j then b else if t = j + 1 then d else 0)
  else 0

theorem lp_lt (j a b c d : Nat) {t i : Nat} (ht : t < j) (hi : i < 2) : lp j a b c d t i = 2 := by
  match i, hi with
  | 0, _ => simp only [lp, ite_true, ite_eq_left ht]
  | 1, _ => simp only [lp, ite_true, ite_eq_left ht]; rfl
theorem lp_a (j a b c d : Nat) : lp j a b c d j 0 = a := by
  simp only [lp, ite_true, Nat.lt_irrefl, ite_false]
theorem lp_b (j a b c d : Nat) : lp j a b c d j 1 = b := by
  simp only [lp, ite_true, Nat.lt_irrefl, ite_false]; rfl
theorem lp_c (j a b c d : Nat) : lp j a b c d (j + 1) 0 = c := by
  have h1 : ¬ j + 1 < j := by omega
  have h2 : ¬ j + 1 = j := by omega
  simp only [lp, ite_true, h1, h2, ite_false]
theorem lp_d (j a b c d : Nat) : lp j a b c d (j + 1) 1 = d := by
  have h1 : ¬ j + 1 < j := by omega
  have h2 : ¬ j + 1 = j := by omega
  simp only [lp, ite_true, h1, h2, ite_false]; rfl
theorem lp_far (j a b c d : Nat) {t i : Nat} (ht : j + 1 < t) : lp j a b c d t i = 0 := by
  have h1 : ¬ t < j := by omega
  have h2 : ¬ t = j := by omega
  have h3 : ¬ t = j + 1 := by omega
  simp only [lp, h1, h2, h3, ite_false, ite_self]
theorem lp_row (j a b c d : Nat) {t i : Nat} (hi : 2 ≤ i) : lp j a b c d t i = 0 := by
  have h1 : ¬ i = 0 := by omega
  have h2 : ¬ i = 1 := by omega
  simp only [lp, h1, h2, ite_false]

/-- A progress function is `lp` as soon as it has the right values. -/
theorem eq_lp {f : Nat → Nat → Nat} {j a b c d : Nat} (h1 : ∀ t i, t < j → i < 2 → f t i = 2)
    (ha : f j 0 = a) (hb : f j 1 = b) (hc : f (j + 1) 0 = c) (hd : f (j + 1) 1 = d)
    (hf : ∀ t i, j + 1 < t → f t i = 0) (hr : ∀ t i, 2 ≤ i → f t i = 0) : f = lp j a b c d := by
  funext t i
  by_cases hi : 2 ≤ i
  · rw [hr t i hi, lp_row _ _ _ _ _ hi]
  · have hi : i < 2 := Nat.lt_of_not_le hi
    cases Nat.lt_or_ge t j with
    | inl h => rw [h1 t i h hi, lp_lt _ _ _ _ _ h hi]
    | inr h =>
      by_cases h2 : t = j
      · subst h2
        match i, hi with
        | 0, _ => rw [ha, lp_a]
        | 1, _ => rw [hb, lp_b]
      · by_cases h3 : t = j + 1
        · subst h3
          match i, hi with
          | 0, _ => rw [hc, lp_c]
          | 1, _ => rw [hd, lp_d]
        · rw [hf t i (by omega), lp_far _ _ _ _ _ (by omega)]

theorem bump_a (j a b c d : Nat) : bump (lp j a b c d) j 0 = lp j (a + 1) b c d := by
  apply eq_lp
  · intro t i h1 h2; rw [bump_ne (.inl (by omega)), lp_lt _ _ _ _ _ h1 h2]
  · rw [bump_same, lp_a]
  · rw [bump_ne (.inr (by omega)), lp_b]
  · rw [bump_ne (.inl (by omega)), lp_c]
  · rw [bump_ne (.inl (by omega)), lp_d]
  · intro t i h; rw [bump_ne (.inl (by omega)), lp_far _ _ _ _ _ h]
  · intro t i h; rw [bump_ne (.inr (by omega)), lp_row _ _ _ _ _ h]
theorem bump_b (j a b c d : Nat) : bump (lp j a b c d) j 1 = lp j a (b + 1) c d := by
  apply eq_lp
  · intro t i h1 h2; rw [bump_ne (.inl (by omega)), lp_lt _ _ _ _ _ h1 h2]
  · rw [bump_ne (.inr (by omega)), lp_a]
  · rw [bump_same, lp_b]
  · rw [bump_ne (.inl (by omega)), lp_c]
  · rw [bump_ne (.inl (by omega)), lp_d]
  · intro t i h; rw [bump_ne (.inl (by omega)), lp_far _ _ _ _ _ h]
  · intro t i h; rw [bump_ne (.inr (by omega)), lp_row _ _ _ _ _ h]
theorem bump_c (j a b c d : Nat) : bump (lp j a b c d) (j + 1) 0 = lp j a b (c + 1) d := by
  apply eq_lp
  · intro t i h1 h2; rw [bump_ne (.inl (by omega)), lp_lt _ _ _ _ _ h1 h2]
  · rw [bump_ne (.inl (by omega)), lp_a]
  · rw [bump_ne (.inl (by omega)), lp_b]
  · rw [bump_same, lp_c]
  · rw [bump_ne (.inr (by omega)), lp_d]
  · intro t i h; rw [bump_ne (.inl (by omega)), lp_far _ _ _ _ _ h]
  · intro t i h; rw [bump_ne (.inr (by omega)), lp_row _ _ _ _ _ h]
theorem bump_d (j a b c d : Nat) : bump (lp j a b c d) (j + 1) 1 = lp j a b c (d + 1) := by
  apply eq_lp
  · intro t i h1 h2; rw [bump_ne (.inl (by omega)), lp_lt _ _ _ _ _ h1 h2]
  · rw [bump_ne (.inl (by omega)), lp_a]
  · rw [bump_ne (.inl (by omega)), lp_b]
  · rw [bump_ne (.inr (by omega)), lp_c]
  · rw [bump_same, lp_d]
  · intro t i h; rw [bump_ne (.inl (by omega)), lp_far _ _ _ _ _ h]
  · intro t i h; rw [bump_ne (.inr (by omega)), lp_row _ _ _ _ _ h]

/-- A completed layer becomes the boundary of the next one. -/
theorem lp_next (j c d : Nat) : lp j 2 2 c d = lp (j + 1) c d 0 0 := by
  apply eq_lp
  · intro t i h1 h2
    cases Nat.lt_or_ge t j with
    | inl h => exact lp_lt _ _ _ _ _ h h2
    | inr h =>
      have : t = j := by omega
      subst this
      match i, h2 with
      | 0, _ => exact lp_a ..
      | 1, _ => exact lp_b ..
  · exact lp_c ..
  · exact lp_d ..
  · exact lp_far _ _ _ _ _ (by omega)
  · exact lp_far _ _ _ _ _ (by omega)
  · intro t i h; exact lp_far _ _ _ _ _ (by omega)
  · intro t i h; exact lp_row _ _ _ _ _ h

theorem ready_cur {j a b c d i : Nat} (hi : i < 2) (h : lp j a b c d j i < 2) :
    Ready 2 (lp j a b c d) j i :=
  ⟨hi, h, fun t' ht => lp_lt _ _ _ _ _ (by omega) h⟩

theorem ready_c (j b d : Nat) : Ready 2 (lp j 2 b 0 d) (j + 1) 0 := by
  refine ⟨by omega, by rw [lp_c]; omega, fun t' ht => ?_⟩
  have : t' = j := by omega
  subst this; rw [lp_c, lp_a]
theorem ready_d (j b c : Nat) : Ready 2 (lp j 2 b c 0) (j + 1) 1 := by
  refine ⟨by omega, by rw [lp_d]; omega, fun t' ht => ?_⟩
  have : t' = j := by omega
  subst this; rw [lp_d, lp_a]

theorem page_a (j a b c d : Nat) (ha : a < 2) :
    (⟨j % 2, 0, lp j a b c d j 0⟩ : Page) = pg j (2 * a) := by
  rw [lp_a]
  match a, ha with
  | 0, _ => rfl
  | 1, _ => rfl
theorem page_b (j a b c d : Nat) (hb : b < 2) :
    (⟨j % 2, 1, lp j a b c d j 1⟩ : Page) = pg j (4 + 2 * b) := by
  rw [lp_b]
  match b, hb with
  | 0, _ => rfl
  | 1, _ => rfl
theorem page_c (j a b d : Nat) :
    (⟨(j + 1) % 2, 0, lp j a b 0 d (j + 1) 0⟩ : Page) = pg j 1 := by rw [lp_c]; rfl
theorem page_d (j a b c : Nat) :
    (⟨(j + 1) % 2, 1, lp j a b c 0 (j + 1) 1⟩ : Page) = pg j 5 := by rw [lp_d]; rfl

section soundstep
variable {K j b c d : Nat} {t : Tr}

theorem Snd.a0 (h : Snd K (lp j 0 b c d) j t) : Snd K (lp j 1 b c d) j (W1.serve K 0 t) :=
  bump_a j 0 b c d ▸ h.serve (by omega) (ready_cur (by omega) (by rw [lp_a]; omega))
    (page_a j 0 b c d (by omega))
theorem Snd.a1 (h : Snd K (lp j 1 b c d) j t) : Snd K (lp j 2 b c d) j (W1.serve K 2 t) :=
  bump_a j 1 b c d ▸ h.serve (by omega) (ready_cur (by omega) (by rw [lp_a]; omega))
    (page_a j 1 b c d (by omega))
theorem Snd.b0 {a : Nat} (h : Snd K (lp j a 0 c d) j t) : Snd K (lp j a 1 c d) j (W1.serve K 4 t) :=
  bump_b j a 0 c d ▸ h.serve (by omega) (ready_cur (by omega) (by rw [lp_b]; omega))
    (page_b j a 0 c d (by omega))
theorem Snd.b1 {a : Nat} (h : Snd K (lp j a 1 c d) j t) : Snd K (lp j a 2 c d) j (W1.serve K 6 t) :=
  bump_b j a 1 c d ▸ h.serve (by omega) (ready_cur (by omega) (by rw [lp_b]; omega))
    (page_b j a 1 c d (by omega))
theorem Snd.c0 (h : Snd K (lp j 2 b 0 d) j t) : Snd K (lp j 2 b 1 d) j (W1.serve K 1 t) :=
  bump_c j 2 b 0 d ▸ h.serve (by omega) (ready_c j b d) (page_c j 2 b d)
theorem Snd.d0 (h : Snd K (lp j 2 b c 0) j t) : Snd K (lp j 2 b c 1) j (W1.serve K 5 t) :=
  bump_d j 2 b c 0 ▸ h.serve (by omega) (ready_d j b c) (page_d j 2 b c)

end soundstep

/-- All four tries of a boundary profile are sound at layer `j`. -/
def SndP (K j : Nat) (P : Profile) : Prop :=
  Snd K (lp j 0 0 0 0) j P.p00 ∧ Snd K (lp j 0 1 0 0) j P.p01 ∧
  Snd K (lp j 1 0 0 0) j P.p10 ∧ Snd K (lp j 1 1 0 0) j P.p11

theorem SndP.step {K j : Nat} {P : Profile} (h : SndP K j P) : SndP K (j + 1) (step K P) := by
  obtain ⟨h00, h01, h10, h11⟩ := h
  have a10 : Snd K _ j (n10 K P) := h10.merge h00.a0
  have a01 : Snd K _ j (n01 K P) := h01.merge h00.b0
  have a11 : Snd K _ j (n11 K P) := h11.merge (a10.b0.merge a01.a0)
  have a20 : Snd K _ j (n20 K P) := a10.a1
  have a02 : Snd K _ j (n02 K P) := a01.b1
  have a21 : Snd K _ j (n21 K P) := a20.b0.merge a11.a1
  have a12 : Snd K _ j (n12 K P) := a11.b1.merge a02.a0
  have a2010 : Snd K _ j (n2010 K P) := a20.c0
  have a2001 : Snd K _ j (n2001 K P) := a20.d0
  have a2011 : Snd K _ j (n2011 K P) := a2001.c0.merge a2010.d0
  have a2110 : Snd K _ j (n2110 K P) := a2010.b0.merge a21.c0
  have a2101 : Snd K _ j (n2101 K P) := a2001.b0.merge a21.d0
  have a2111 : Snd K _ j (n2111 K P) := a2011.b0.merge (a2101.c0.merge a2110.d0)
  have a22 : Snd K _ j (n22 K P) := a21.b1.merge a12.a1
  rw [step_eq]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [← lp_next]; exact a22.swap
  · rw [← lp_next]; exact a2101.b1.swap
  · rw [← lp_next]; exact a2110.b1.swap
  · rw [← lp_next]; exact a2111.b1.swap

theorem stepN_succ (K : Nat) : ∀ (n : Nat) (P : Profile),
    stepN K (n + 1) P = step K (stepN K n P)
  | 0, _ => rfl
  | n + 1, P => stepN_succ K n (step K P)

theorem lp_zero : lp 0 0 0 0 0 = zeroProg :=
  (eq_lp (fun _ _ h => absurd h (Nat.not_lt_zero _)) rfl rfl rfl rfl (fun _ _ _ => rfl)
    (fun _ _ _ => rfl)).symm

theorem start_get {p : List Bool} (hp : p.length = 8) {c : Nat} (h : start.p00.get p = some c) :
    p = [false, false, false, false, false, false, false, false] ∧ c = 0 := by
  match p, hp with
  | [a, b, c', d, e, f, g, i], _ =>
    cases a <;> cases b <;> cases c' <;> cases d <;> cases e <;> cases f <;> cases g <;>
      cases i <;> first | exact ⟨rfl, (Option.some.inj h).symm⟩ | cases h

theorem sndP (K : Nat) : ∀ j, SndP K j (stepN K j start)
  | 0 => by
    refine ⟨?_, snd_nil _ _ _, snd_nil _ _ _, snd_nil _ _ _⟩
    intro p hp c h
    obtain ⟨rfl, rfl⟩ := start_get hp h
    rw [lp_zero]; exact .start
  | j + 1 => by rw [stepN_succ]; exact (sndP K j).step

/-- Profile at a point inside a layer. -/
def tab (K : Nat) (P : Profile) : Nat → Nat → Nat → Nat → Tr
  | 0, 0, 0, 0 => P.p00
  | 1, 0, 0, 0 => n10 K P
  | 0, 1, 0, 0 => n01 K P
  | 1, 1, 0, 0 => n11 K P
  | 0, 2, 0, 0 => n02 K P
  | 1, 2, 0, 0 => n12 K P
  | 2, 0, 0, 0 => n20 K P
  | 2, 0, 1, 0 => n2010 K P
  | 2, 0, 0, 1 => n2001 K P
  | 2, 0, 1, 1 => n2011 K P
  | 2, 1, 0, 0 => n21 K P
  | 2, 1, 1, 0 => n2110 K P
  | 2, 1, 0, 1 => n2101 K P
  | 2, 1, 1, 1 => n2111 K P
  | 2, 2, 0, 0 => n22 K P
  | 2, 2, 1, 0 => serve K 6 (n2110 K P)
  | 2, 2, 0, 1 => serve K 6 (n2101 K P)
  | 2, 2, 1, 1 => serve K 6 (n2111 K P)
  | _, _, _, _ => .nil

/-- Reachable shapes of the four row counters while layer `j` is unfinished. -/
def Shape (a b c d : Nat) : Prop :=
  (a < 2 ∧ b ≤ 2 ∧ c = 0 ∧ d = 0) ∨ (a = 2 ∧ b < 2 ∧ c ≤ 1 ∧ d ≤ 1)

/-- The run state `(f, E)` with cost `c` is matched by the table of some layer. -/
def Matched (K : Nat) (f : Nat → Nat → Nat) (E : List Page) (c : Nat) : Prop :=
  ∃ j a b c' d', Shape a b c' d' ∧ f = lp j a b c' d' ∧
    Cov K j (tab K (stepN K j start) a b c' d') E c

theorem matched_done {K j c' d' : Nat} {E : List Page} {c : Nat} (hc : c' ≤ 1) (hd : d' ≤ 1)
    (h : Cov K j (tab K (stepN K j start) 2 2 c' d') E c) : Matched K (lp j 2 2 c' d') E c := by
  refine ⟨j + 1, c', d', 0, 0, .inl ⟨by omega, by omega, rfl, rfl⟩, lp_next j c' d', ?_⟩
  rw [stepN_succ, step_eq]
  match c', hc, d', hd with
  | 0, _, 0, _ => exact h.swap
  | 0, _, 1, _ => exact h.swap.left _
  | 1, _, 0, _ => exact h.swap.left _
  | 1, _, 1, _ => exact h.swap.left _

/-- Table entries dominate every one-MAC extension. -/
theorem adv_a {K j a b : Nat} {P : Profile} {E : List Page} {c : Nat} (ha : a < 2) (hb : b ≤ 2)
    (h : Cov K j (W1.serve K (2 * a) (tab K P a b 0 0)) E c) :
    Cov K j (tab K P (a + 1) b 0 0) E c := by
  match a, ha, b, hb with
  | 0, _, 0, _ => exact h.right _
  | 0, _, 1, _ => exact (h.right _).right _
  | 0, _, 2, _ => exact h.right _
  | 1, _, 0, _ => exact h
  | 1, _, 1, _ => exact h.right _
  | 1, _, 2, _ => exact h.right _

theorem adv_b {K j a b c' d' : Nat} {P : Profile} {E : List Page} {c : Nat} (hb : b < 2)
    (hs : (a < 2 ∧ c' = 0 ∧ d' = 0) ∨ (a = 2 ∧ c' ≤ 1 ∧ d' ≤ 1))
    (h : Cov K j (W1.serve K (4 + 2 * b) (tab K P a b c' d')) E c) :
    Cov K j (tab K P a (b + 1) c' d') E c := by
  cases hs with
  | inl hs =>
    obtain ⟨ha, rfl, rfl⟩ := hs
    match a, ha, b, hb with
    | 0, _, 0, _ => exact h.right _
    | 0, _, 1, _ => exact h
    | 1, _, 0, _ => exact (h.left _).right _
    | 1, _, 1, _ => exact h.left _
  | inr hs =>
    obtain ⟨rfl, hc, hd⟩ := hs
    match b, hb, c', hc, d', hd with
    | 0, _, 0, _, 0, _ => exact h.left _
    | 0, _, 1, _, 0, _ => exact h.left _
    | 0, _, 0, _, 1, _ => exact h.left _
    | 0, _, 1, _, 1, _ => exact h.left _
    | 1, _, 0, _, 0, _ => exact h.left _
    | 1, _, 1, _, 0, _ => exact h
    | 1, _, 0, _, 1, _ => exact h
    | 1, _, 1, _, 1, _ => exact h

theorem adv_c {K j b d' : Nat} {P : Profile} {E : List Page} {c : Nat} (hb : b < 2) (hd : d' ≤ 1)
    (h : Cov K j (W1.serve K 1 (tab K P 2 b 0 d')) E c) : Cov K j (tab K P 2 b 1 d') E c := by
  match b, hb, d', hd with
  | 0, _, 0, _ => exact h
  | 0, _, 1, _ => exact h.left _
  | 1, _, 0, _ => exact h.right _
  | 1, _, 1, _ => exact (h.left _).right _

theorem adv_d {K j b c' : Nat} {P : Profile} {E : List Page} {c : Nat} (hb : b < 2) (hc : c' ≤ 1)
    (h : Cov K j (W1.serve K 5 (tab K P 2 b c' 0)) E c) : Cov K j (tab K P 2 b c' 1) E c := by
  match b, hb, c', hc with
  | 0, _, 0, _ => exact h
  | 0, _, 1, _ => exact h.right _
  | 1, _, 0, _ => exact h.right _
  | 1, _, 1, _ => exact (h.right _).right _

/-- One MAC of the run, hit or miss, seen as a `serve` of the matching page. -/
theorem matched_step {K t i : Nat} {f : Nat → Nat → Nat} {E E' : List Page} {c c' : Nat}
    (hm : Matched K f E c) (hr : Ready 2 f t i)
    (hs : ∀ (j q : Nat) (u : Tr), q < 8 → (⟨t % 2, i, f t i⟩ : Page) = pg j q →
      Cov K j u E c → Cov K j (W1.serve K q u) E' c') : Matched K (bump f t i) E' c' := by
  obtain ⟨j, a, b, x, y, hsh, rfl, hc⟩ := hm
  obtain ⟨hi, hlt, hop⟩ := hr
  have hx : x ≤ 1 := by cases hsh <;> omega
  have hy : y ≤ 1 := by cases hsh <;> omega
  cases Nat.lt_or_ge t j with
  | inl h => rw [lp_lt _ _ _ _ _ h hi] at hlt; exact absurd hlt (Nat.lt_irrefl _)
  | inr hge =>
    by_cases h1 : t = j
    · subst h1
      match i, hi with
      | 0, _ =>
        rw [lp_a] at hlt
        have hsh' : b ≤ 2 ∧ x = 0 ∧ y = 0 := match hsh with
          | .inl h => h.2
          | .inr h => absurd h.1 (by omega)
        obtain ⟨hb, rfl, rfl⟩ := hsh'
        have hc := adv_a hlt hb (hs t _ _ (by omega) (page_a t a b 0 0 hlt) hc)
        rw [bump_a]
        by_cases he : a + 1 = 2 ∧ b = 2
        · obtain ⟨h1, rfl⟩ := he
          rw [h1] at hc ⊢
          exact matched_done (by omega) (by omega) hc
        · refine ⟨t, a + 1, b, 0, 0, ?_, rfl, hc⟩
          by_cases h2 : a + 1 = 2
          · have : b ≠ 2 := fun e => he ⟨h2, e⟩
            clear he
            exact .inr ⟨h2, by omega, by omega, by omega⟩
          · clear he
            exact .inl ⟨by omega, hb, rfl, rfl⟩
      | 1, _ =>
        rw [lp_b] at hlt
        have hc := adv_b hlt (match hsh with
            | .inl h => .inl ⟨h.1, h.2.2⟩
            | .inr h => .inr ⟨h.1, h.2.2⟩)
          (hs t _ _ (by omega) (page_b t a b x y hlt) hc)
        rw [bump_b]
        by_cases he : a = 2 ∧ b + 1 = 2
        · obtain ⟨rfl, h1⟩ := he
          rw [h1] at hc ⊢
          exact matched_done hx hy hc
        · refine ⟨t, a, b + 1, x, y, ?_, rfl, hc⟩
          cases hsh with
          | inl h => clear he; exact .inl ⟨h.1, by omega, h.2.2⟩
          | inr h =>
            have : b + 1 ≠ 2 := fun e => he ⟨h.1, e⟩
            clear he
            exact .inr ⟨h.1, by omega, h.2.2⟩
    · by_cases h2 : t = j + 1
      · subst h2
        match i, hi with
        | 0, _ =>
          have ho := hop j rfl
          rw [lp_c] at ho
          have hx0 : x = 0 ∧ a = 2 := by
            match x, hx with
            | 0, _ => rw [lp_a] at ho; exact ⟨rfl, ho⟩
            | 1, _ => rw [lp_b] at ho; exfalso; cases hsh <;> omega
          obtain ⟨rfl, rfl⟩ := hx0
          have hb : b < 2 := by cases hsh <;> omega
          rw [bump_c]
          exact ⟨j, 2, b, 1, y, .inr ⟨rfl, hb, by omega, hy⟩, rfl,
            adv_c hb hy (hs j _ _ (by omega) (page_c j 2 b y) hc)⟩
        | 1, _ =>
          have ho := hop j rfl
          rw [lp_d] at ho
          have hy0 : y = 0 ∧ a = 2 := by
            match y, hy with
            | 0, _ => rw [lp_a] at ho; exact ⟨rfl, ho⟩
            | 1, _ => rw [lp_b] at ho; exfalso; cases hsh <;> omega
          obtain ⟨rfl, rfl⟩ := hy0
          have hb : b < 2 := by cases hsh <;> omega
          rw [bump_d]
          exact ⟨j, 2, b, x, 1, .inr ⟨rfl, hb, hx, by omega⟩, rfl,
            adv_d hb hx (hs j _ _ (by omega) (page_d j 2 b x) hc)⟩
      · exfalso
        obtain ⟨u, rfl⟩ : ∃ u, t = u + 1 := ⟨t - 1, by omega⟩
        have ho := hop u rfl
        rw [lp_far _ _ _ _ _ (by omega : j + 1 < u + 1)] at ho
        cases Nat.lt_or_ge (j + 1) u with
        | inl h => rw [lp_far _ _ _ _ _ h] at ho; omega
        | inr h =>
          have : u = j + 1 := by omega
          subst this
          rw [lp_c] at ho; omega

/-- Dominance: the table is at least as good as any run with any eviction policy. -/
theorem matched {K : Nat} {f : Nat → Nat → Nat} {E : List Page} {c : Nat}
    (h : Reach 2 2 K f E c) : Matched K f E c := by
  induction h with
  | start =>
    refine ⟨0, 0, 0, 0, 0, .inl ⟨by omega, by omega, rfl, rfl⟩, lp_zero.symm,
      [false, false, false, false, false, false, false, false], rfl, Nat.zero_le _,
      fun x hx => absurd hx List.not_mem_nil, 0, rfl, Nat.le_refl _⟩
  | evict _ _ hs ih =>
    obtain ⟨j, a, b, x, y, h1, h2, p, h3, h4, h5, h6⟩ := ih
    exact ⟨j, a, b, x, y, h1, h2, p, h3, h4, fun z hz => h5 z (hs z hz), h6⟩
  | hit _ hr hw ih =>
    exact matched_step ih hr fun j q u hq he hc => hc.hit hq (he ▸ hw)
  | miss _ hr _ hK ih =>
    refine matched_step ih hr fun j q u hq he hc => ?_
    rw [he]; exact hc.miss hq hK

theorem fullProg_eq (T : Nat) : fullProg 2 T = lp T 0 0 0 0 := by
  apply eq_lp
  · intro t i h1 h2; exact ite_eq_left ⟨h1, h2⟩
  · exact ite_eq_right fun h => Nat.lt_irrefl _ h.1
  · exact ite_eq_right fun h => Nat.lt_irrefl _ h.1
  · exact ite_eq_right fun h => absurd h.1 (by omega)
  · exact ite_eq_right fun h => absurd h.1 (by omega)
  · intro t i h; exact ite_eq_right fun h' => absurd h'.1 (by omega)
  · intro t i h; exact ite_eq_right fun h' => absurd h'.2 (by omega)

theorem lp_full {T j a b c d : Nat} (hs : Shape a b c d) (h : lp T 0 0 0 0 = lp j a b c d) :
    j = T ∧ a = 0 ∧ b = 0 ∧ c = 0 ∧ d = 0 := by
  have e := fun t i => congrFun (congrFun h t) i
  cases Nat.lt_trichotomy j T with
  | inl hj =>
    have h0 := e j 0
    have h1 := e j 1
    rw [lp_lt _ _ _ _ _ hj (by omega), lp_a] at h0
    rw [lp_lt _ _ _ _ _ hj (by omega), lp_b] at h1
    cases hs <;> omega
  | inr hj =>
    cases hj with
    | inr hj => have h0 := e T 0; rw [lp_a, lp_lt _ _ _ _ _ hj (by omega)] at h0; cases h0
    | inl hj =>
      subst hj
      have h0 := e j 0
      have h1 := e j 1
      have h2 := e (j + 1) 0
      have h3 := e (j + 1) 1
      rw [lp_a, lp_a] at h0
      rw [lp_b, lp_b] at h1
      rw [lp_c, lp_c] at h2
      rw [lp_d, lp_d] at h3
      exact ⟨rfl, h0.symm, h1.symm, h2.symm, h3.symm⟩

end Two

/-- For `d = L = 2` the boundary recurrence at zero lookahead is the exact single-sample DAG
optimum, for every number of layers and every cache size. -/
theorem hopt_two_iff (T K h : Nat) : HOpt 2 2 T K h ↔ minZero (stepN K T start) = some h := by
  have ach : ∀ {c}, minZero (stepN K T start) = some c → HCost 2 2 T K c := by
    intro c hc
    obtain ⟨p, hp, hg⟩ := Tr.least_sound hc
    refine (hcost_iff_reach (by omega)).mpr ⟨Two.cset T p, ?_⟩
    rw [Two.fullProg_eq]
    exact (Two.sndP K T).1 p hp c hg
  have low : ∀ {n}, HCost 2 2 T K n → LEv (minZero (stepN K T start)) n := by
    intro n hn
    obtain ⟨E, hE⟩ := (hcost_iff_reach (by omega)).mp hn
    rw [Two.fullProg_eq] at hE
    obtain ⟨j, a, b, c, d, hs, he, hc⟩ := Two.matched hE
    obtain ⟨rfl, rfl, rfl, rfl, rfl⟩ := Two.lp_full hs he
    obtain ⟨p, h1, _, _, x, h4, h5⟩ := hc
    exact (Tr.least_le h1 h4).mono h5
  constructor
  · intro ⟨h1, h2⟩
    obtain ⟨c, hc, hle⟩ := low h1
    rw [hc, Nat.le_antisymm hle (h2 c (ach hc))]
  · intro hm
    refine ⟨ach hm, fun n hn => ?_⟩
    obtain ⟨c, hc, hle⟩ := low hn
    rw [hm] at hc
    rw [Option.some.inj hc]; exact hle

end W1
