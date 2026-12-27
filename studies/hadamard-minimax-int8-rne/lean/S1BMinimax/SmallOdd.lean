import S1BMinimax.Core

/-
# Exact continuous maximin values for `m = 1, 3, 5`

`rho_cont(H_{2^m}) = 2^((m-1)/2)` for `m ∈ {1, 3, 5}`, in integer-scaled form: an upper bound for
every rational point of the cube and an explicit point attaining it.

The upper bound for `m = 5` comes from two constructive facts.

* **Eight-point lemma**: any eight distinct points of `F_2^5` contain four with XOR sum `0`.
* **Derivative lifting**: every `f : F_2^5 → F_2` is affine on a 3-flat through any prescribed
  nonzero direction `a`.

Uniform dual weight on a `d`-flat where the sign pattern is affine then gives `R / M ≤ 2^(m-d)`.
-/

namespace S1BMinimax

open Vec

/-! ## A constructive pigeonhole principle -/

theorem filter_length_split (p : Nat → Bool) : ∀ l : List Nat,
    (l.filter p).length + (l.filter (fun a => !p a)).length = l.length
  | [] => rfl
  | a :: l => by
    have ih := filter_length_split p l
    cases h : p a
    · rw [List.filter_cons_of_neg (by rw [h]; exact Bool.false_ne_true),
        List.filter_cons_of_pos (by rw [h]; rfl)]
      simp only [List.length_cons]; omega
    · rw [List.filter_cons_of_pos h,
        List.filter_cons_of_neg (by rw [h]; exact Bool.false_ne_true)]
      simp only [List.length_cons]; omega

theorem filter_length_mono {p q : Nat → Bool} (h : ∀ a, p a = true → q a = true) : ∀ l : List Nat,
    (l.filter p).length ≤ (l.filter q).length
  | [] => Nat.le_refl _
  | a :: l => by
    have ih := filter_length_mono h l
    cases hp : p a
    · rw [List.filter_cons_of_neg (by rw [hp]; exact Bool.false_ne_true)]
      cases hq : q a
      · rw [List.filter_cons_of_neg (by rw [hq]; exact Bool.false_ne_true)]; exact ih
      · rw [List.filter_cons_of_pos hq, List.length_cons]; omega
    · rw [List.filter_cons_of_pos hp, List.filter_cons_of_pos (h a hp), List.length_cons,
        List.length_cons]
      omega

/-- If more than `n k` items receive labels below `n`, some label is used more than `k` times. -/
theorem pigeonhole (f : Nat → Nat) (k : Nat) : ∀ (n : Nat) (l : List Nat),
    (∀ a, a ∈ l → f a < n) → n * k < l.length →
    ∃ v, v < n ∧ k < (l.filter (fun a => f a == v)).length
  | 0, [], _, h => absurd h (by rw [List.length_nil]; omega)
  | 0, a :: _, h, _ => absurd (h a List.mem_cons_self) (Nat.not_lt_zero _)
  | n + 1, l, h, hl => by
    by_cases c : k < (l.filter (fun a => f a == n)).length
    · exact ⟨n, Nat.lt_succ_self n, c⟩
    · have hs := filter_length_split (fun a => f a == n) l
      rw [Nat.add_mul, Nat.one_mul] at hl
      obtain ⟨v, hv, hk⟩ := pigeonhole f k n (l.filter (fun a => !(f a == n))) (by
        intro a ha
        obtain ⟨h1, h2⟩ := List.mem_filter.1 ha
        have h3 := h a h1
        have h4 : f a ≠ n := by
          intro e
          rw [e, show (n == n) = true from decide_eq_true rfl] at h2
          exact Bool.false_ne_true h2
        omega) (by omega)
      refine ⟨v, Nat.lt_succ_of_lt hv, Nat.lt_of_lt_of_le hk ?_⟩
      rw [List.filter_filter]
      refine filter_length_mono (fun a ha => ?_) l
      rw [Bool.and_eq_true] at ha
      exact ha.1

theorem range_sorted (n : Nat) : List.Pairwise (fun a b : Nat => a < b) (List.range n) :=
  List.pairwise_iff_getElem.2 (fun i j hi hj hij => by
    rw [List.getElem_range, List.getElem_range]; exact hij)

/-! ## The eight-point lemma -/

/-- XOR of `p i` over a list of indices. -/
def xorAll (p : Nat → Nat) : List Nat → Nat
  | [] => 0
  | i :: l => p i ^^^ xorAll p l

/-- Indices `< 7` selected by the bits of `w`. -/
def sel (w : Nat) : List Nat := (List.range 7).filter (fun i => w.testBit i)

/-- XOR of `p i` over the selected indices of `l`, written as a sum over all of `l`. -/
def xorMask (p : Nat → Nat) (w : Nat) : List Nat → Nat
  | [] => 0
  | i :: l => (if w.testBit i then p i else 0) ^^^ xorMask p w l

theorem xorMask_eq (p : Nat → Nat) (w : Nat) : ∀ l : List Nat,
    xorMask p w l = xorAll p (l.filter (fun i => w.testBit i))
  | [] => rfl
  | i :: l => by
    unfold xorMask
    rw [xorMask_eq p w l]
    cases h : w.testBit i
    · rw [List.filter_cons_of_neg (by rw [h]; exact Bool.false_ne_true),
        ite_eq_right Bool.false_ne_true, Nat.zero_xor]
    · rw [List.filter_cons_of_pos h, ite_eq_left rfl]; rfl

theorem xor_swap4 (a b c d : Nat) : (a ^^^ b) ^^^ (c ^^^ d) = (a ^^^ c) ^^^ (b ^^^ d) := by
  rw [Nat.xor_assoc, Nat.xor_assoc, ← Nat.xor_assoc b c d, Nat.xor_comm b c, Nat.xor_assoc c b d]

theorem xorMask_xor (p : Nat → Nat) (w w' : Nat) : ∀ l : List Nat,
    xorMask p (w ^^^ w') l = xorMask p w l ^^^ xorMask p w' l
  | [] => (Nat.xor_self 0).symm
  | i :: l => by
    unfold xorMask
    rw [xorMask_xor p w w' l, Nat.testBit_xor, xor_swap4]
    congr 1
    cases w.testBit i <;> cases w'.testBit i
    · exact (Nat.xor_self 0).symm
    · exact (Nat.zero_xor _).symm
    · exact (Nat.xor_zero _).symm
    · exact (Nat.xor_self _).symm

theorem xorMask_lt {p : Nat → Nat} (w : Nat) : ∀ l : List Nat, (∀ i, i ∈ l → p i < 32) →
    xorMask p w l < 32
  | [], _ => by unfold xorMask; omega
  | i :: l, h => by
    refine Nat.xor_lt_two_pow (n := 5) ?_ (xorMask_lt w l (fun j hj => h j (List.mem_cons_of_mem _ hj)))
    cases w.testBit i
    · rw [ite_eq_right Bool.false_ne_true]; omega
    · rw [ite_eq_left rfl]; exact h i List.mem_cons_self

/-- Among two distinct nonzero 7-bit words and their sum, one has weight at most four. -/
theorem small_weight_of_two : ∀ x y : Fin 128, x.1 ≠ 0 → y.1 ≠ 0 → x.1 ≠ y.1 →
    (sel x.1).length ≤ 4 ∨ (sel y.1).length ≤ 4 ∨ (sel (x.1 ^^^ y.1)).length ≤ 4 := by
  decide +kernel

theorem sel_ne_nil : ∀ x : Fin 128, x.1 ≠ 0 → sel x.1 ≠ [] := by decide +kernel

theorem xor_ne_zero {a b : Nat} (h : a ≠ b) : a ^^^ b ≠ 0 := by
  intro e
  have := congrArg (fun z => z ^^^ b) e
  simp only [Nat.xor_assoc, Nat.xor_self, Nat.xor_zero, Nat.zero_xor] at this
  exact h this

theorem eq_of_xor_eq_zero {a b : Nat} (h : a ^^^ b = 0) : a = b := by
  have := congrArg (fun z => z ^^^ b) h
  simp only [Nat.xor_assoc, Nat.xor_self, Nat.xor_zero, Nat.zero_xor] at this
  exact this

/-- A short dependency: a nonzero 7-bit word of weight at most four killed by `xorMask`. -/
theorem small_dependency (p : Nat → Nat) (hp : ∀ i, i < 7 → p i < 32) :
    ∃ w, w < 128 ∧ w ≠ 0 ∧ (sel w).length ≤ 4 ∧ xorMask p w (List.range 7) = 0 := by
  have hlt : ∀ w, xorMask p w (List.range 7) < 32 := fun w =>
    xorMask_lt w _ (fun i hi => hp i (List.mem_range.1 hi))
  obtain ⟨v, -, hv⟩ := pigeonhole (fun w => xorMask p w (List.range 7)) 2 32 (List.range 128)
    (fun w _ => hlt w) (by rw [List.length_range]; omega)
  have hpw : List.Pairwise (fun a b : Nat => a < b)
      ((List.range 128).filter (fun a => xorMask p a (List.range 7) == v)) :=
    List.Pairwise.filter _ (range_sorted _)
  have hmem : ∀ a, a ∈ (List.range 128).filter (fun a => xorMask p a (List.range 7) == v) →
      a < 128 ∧ xorMask p a (List.range 7) = v := by
    intro a ha
    obtain ⟨h1, h2⟩ := List.mem_filter.1 ha
    exact ⟨List.mem_range.1 h1, eq_of_beq h2⟩
  revert hv hpw hmem
  generalize (List.range 128).filter (fun a => xorMask p a (List.range 7) == v) = L
  intro hv hpw hmem
  match L, hv, hpw, hmem with
  | [], hv, _, _ => exact absurd hv (Nat.not_lt_zero _)
  | [_], hv, _, _ => exact absurd hv (by simp only [List.length_cons, List.length_nil]; omega)
  | [_, _], hv, _, _ => exact absurd hv (by simp only [List.length_cons, List.length_nil]; omega)
  | a :: b :: c :: L, _, hpw, hmem =>
    obtain ⟨a1, a2⟩ := hmem a List.mem_cons_self
    obtain ⟨b1, b2⟩ := hmem b (List.mem_cons_of_mem _ List.mem_cons_self)
    obtain ⟨c1, c2⟩ := hmem c (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ List.mem_cons_self))
    have hab := (List.pairwise_cons.1 hpw).1 b List.mem_cons_self
    have hac := (List.pairwise_cons.1 hpw).1 c (List.mem_cons_of_mem _ List.mem_cons_self)
    have hbc := (List.pairwise_cons.1 (List.pairwise_cons.1 hpw).2).1 c List.mem_cons_self
    have ker : ∀ x y, xorMask p x (List.range 7) = v → xorMask p y (List.range 7) = v →
        xorMask p (x ^^^ y) (List.range 7) = 0 := by
      intro x y hx hy; rw [xorMask_xor, hx, hy, Nat.xor_self]
    have lx := Nat.xor_lt_two_pow (n := 7) a1 b1
    have ly := Nat.xor_lt_two_pow (n := 7) a1 c1
    have lz := Nat.xor_lt_two_pow (n := 7) b1 c1
    have nx : a ^^^ b ≠ 0 := xor_ne_zero (Nat.ne_of_lt hab)
    have ny : a ^^^ c ≠ 0 := xor_ne_zero (Nat.ne_of_lt hac)
    have nz : b ^^^ c ≠ 0 := xor_ne_zero (Nat.ne_of_lt hbc)
    have e : (a ^^^ b) ^^^ (a ^^^ c) = b ^^^ c := by
      rw [xor_swap4, Nat.xor_self, Nat.zero_xor]
    have nxy : a ^^^ b ≠ a ^^^ c := by
      intro h
      rw [h, Nat.xor_self] at e
      exact nz e.symm
    rcases small_weight_of_two ⟨a ^^^ b, lx⟩ ⟨a ^^^ c, ly⟩ nx ny nxy with h | h | h
    · exact ⟨_, lx, nx, h, ker a b a2 b2⟩
    · exact ⟨_, ly, ny, h, ker a c a2 c2⟩
    · refine ⟨b ^^^ c, lz, nz, ?_, ker b c b2 c2⟩
      have h' : (sel ((a ^^^ b) ^^^ (a ^^^ c))).length ≤ 4 := h
      rw [e] at h'; exact h'

/-- **Eight-point lemma**, natural-number form: eight distinct values `p 0, ..., p 7 < 32` contain
four at increasing positions whose XOR sum is `0`. -/
theorem eight_point_nat (p : Nat → Nat) (hp : ∀ i, i < 8 → p i < 32)
    (hinj : ∀ i j, i < j → j < 8 → p i ≠ p j) :
    ∃ i j k l, i < j ∧ j < k ∧ k < l ∧ l < 8 ∧ p i ^^^ p j ^^^ p k ^^^ p l = 0 := by
  obtain ⟨w, hw, hw0, hlen, hker⟩ := small_dependency (fun i => p (i + 1) ^^^ p 0) (by
    intro i hi
    exact Nat.xor_lt_two_pow (n := 5) (hp _ (by omega)) (hp _ (by omega)))
  rw [xorMask_eq] at hker
  change xorAll _ (sel w) = 0 at hker
  have hne := sel_ne_nil ⟨w, hw⟩ hw0
  have hpw : List.Pairwise (fun a b : Nat => a < b) (sel w) :=
    List.Pairwise.filter _ (range_sorted _)
  have hmem : ∀ a, a ∈ sel w → a < 7 := fun a ha => List.mem_range.1 (List.mem_filter.1 ha).1
  change sel w ≠ [] at hne
  generalize sel w = L at hlen hker hne hpw hmem
  match L, hlen, hker, hne, hpw, hmem with
  | [], _, _, hne, _, _ => exact absurd rfl hne
  | [i], _, hker, _, _, hmem =>
    have hi := hmem i List.mem_cons_self
    have h : (p (i + 1) ^^^ p 0) ^^^ 0 = 0 := hker
    rw [Nat.xor_zero] at h
    exact absurd (eq_of_xor_eq_zero h).symm (hinj 0 (i + 1) (by omega) (by omega))
  | [i, j], _, hker, _, hpw, hmem =>
    have hj := hmem j (List.mem_cons_of_mem _ List.mem_cons_self)
    have hij := (List.pairwise_cons.1 hpw).1 j List.mem_cons_self
    have h : (p (i + 1) ^^^ p 0) ^^^ ((p (j + 1) ^^^ p 0) ^^^ 0) = 0 := hker
    rw [Nat.xor_zero, xor_swap4, Nat.xor_self, Nat.xor_zero] at h
    exact absurd (eq_of_xor_eq_zero h) (hinj (i + 1) (j + 1) (by omega) (by omega))
  | [i, j, k], _, hker, _, hpw, hmem =>
    have hk := hmem k (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ List.mem_cons_self))
    have hij := (List.pairwise_cons.1 hpw).1 j List.mem_cons_self
    have hjk := (List.pairwise_cons.1 (List.pairwise_cons.1 hpw).2).1 k List.mem_cons_self
    refine ⟨0, i + 1, j + 1, k + 1, by omega, by omega, by omega, by omega, ?_⟩
    have h : (p (i + 1) ^^^ p 0) ^^^ ((p (j + 1) ^^^ p 0) ^^^ ((p (k + 1) ^^^ p 0) ^^^ 0)) = 0 :=
      hker
    refine Eq.trans ?_ h
    rw [Nat.xor_zero, xor_swap4 (p (j + 1)), Nat.xor_self, Nat.xor_zero,
      Nat.xor_comm (p (i + 1)) (p 0)]
    simp only [Nat.xor_assoc]
  | [i, j, k, l], _, hker, _, hpw, hmem =>
    have hl := hmem l (List.mem_cons_of_mem _ (List.mem_cons_of_mem _
      (List.mem_cons_of_mem _ List.mem_cons_self)))
    have hij := (List.pairwise_cons.1 hpw).1 j List.mem_cons_self
    have hjk := (List.pairwise_cons.1 (List.pairwise_cons.1 hpw).2).1 k List.mem_cons_self
    have hkl := (List.pairwise_cons.1 (List.pairwise_cons.1 (List.pairwise_cons.1 hpw).2).2).1 l
      List.mem_cons_self
    refine ⟨i + 1, j + 1, k + 1, l + 1, by omega, by omega, by omega, by omega, ?_⟩
    have h : (p (i + 1) ^^^ p 0) ^^^ ((p (j + 1) ^^^ p 0) ^^^ ((p (k + 1) ^^^ p 0) ^^^
      ((p (l + 1) ^^^ p 0) ^^^ 0))) = 0 := hker
    rw [← h, Nat.xor_zero, xor_swap4 (p (k + 1)), Nat.xor_self, Nat.xor_zero,
      ← Nat.xor_assoc (p (i + 1) ^^^ p 0), xor_swap4 (p (i + 1)), Nat.xor_self, Nat.xor_zero,
      Nat.xor_assoc]
  | _ :: _ :: _ :: _ :: _ :: _, hlen, _, _, _, _ =>
    exact absurd hlen (by simp only [List.length_cons]; omega)

/-- **Eight-point lemma**: any eight distinct points of `F_2^5` contain an affine 2-flat, i.e. four
distinct points with XOR sum `0`. -/
theorem eight_point_two_flat (p : Fin 8 → Fin 32) (hp : ∀ i j, p i = p j → i = j) :
    ∃ i j k l : Fin 8, i < j ∧ j < k ∧ k < l ∧
      (p i).1 ^^^ (p j).1 ^^^ (p k).1 ^^^ (p l).1 = 0 := by
  have ev : ∀ i (h : i < 8), (p (Fin.ofNat 8 i)).1 = (p ⟨i, h⟩).1 := by
    intro i h
    rw [show Fin.ofNat 8 i = ⟨i, h⟩ from Fin.ext (Nat.mod_eq_of_lt h)]
  obtain ⟨i, j, k, l, h1, h2, h3, h4, h⟩ := eight_point_nat (fun i => (p (Fin.ofNat 8 i)).1)
    (fun i _ => (p (Fin.ofNat 8 i)).2) (by
      intro i j hij hj e
      have e : (p (Fin.ofNat 8 i)).1 = (p (Fin.ofNat 8 j)).1 := e
      rw [ev i (by omega), ev j hj] at e
      have := congrArg Fin.val (hp _ _ (Fin.ext e))
      exact absurd this (Nat.ne_of_lt hij))
  have h : (p (Fin.ofNat 8 i)).1 ^^^ (p (Fin.ofNat 8 j)).1 ^^^ (p (Fin.ofNat 8 k)).1 ^^^
    (p (Fin.ofNat 8 l)).1 = 0 := h
  rw [ev i (by omega), ev j (by omega), ev k (by omega), ev l h4] at h
  exact ⟨⟨i, by omega⟩, ⟨j, by omega⟩, ⟨k, by omega⟩, ⟨l, h4⟩, h1, h2, h3, h⟩

/-! ## Affine flats -/

/-- The `2^d` points `x0 ⊕ span(vs)`, listed with multiplicity. -/
def flatPts (x0 : Nat) : List Nat → List Nat
  | [] => [x0]
  | v :: vs => flatPts x0 vs ++ (flatPts x0 vs).map (fun x => x ^^^ v)

/-- The directions `vs` are independent: the `2^d` listed points are distinct. -/
def IsFlat (x0 : Nat) (vs : List Nat) : Prop := (flatPts x0 vs).Nodup

/-- `f` is affine on the flat `x0 ⊕ span(vs)`: its derivative along each generator is constant on
the flat spanned by the later generators. -/
def AffineOnFlat (f : Nat → Bool) (x0 : Nat) : List Nat → Prop
  | [] => True
  | v :: vs => AffineOnFlat f x0 vs ∧
      ∃ e : Bool, ∀ x, x ∈ flatPts x0 vs → f (x ^^^ v) = Bool.xor (f x) e

theorem flatPts_length (x0 : Nat) : ∀ vs : List Nat, (flatPts x0 vs).length = 2 ^ vs.length
  | [] => rfl
  | v :: vs => by
    unfold flatPts
    rw [List.length_append, List.length_map, flatPts_length x0 vs, List.length_cons, Nat.pow_succ]
    omega

theorem flatPts_lt {m x0 : Nat} (h0 : x0 < 2 ^ m) : ∀ vs : List Nat, (∀ v, v ∈ vs → v < 2 ^ m) →
    ∀ x, x ∈ flatPts x0 vs → x < 2 ^ m
  | [], _, x, hx => by
    rw [List.mem_singleton.1 hx]; exact h0
  | v :: vs, hv, x, hx => by
    have ih := flatPts_lt h0 vs (fun w hw => hv w (List.mem_cons_of_mem _ hw))
    rcases List.mem_append.1 hx with h | h
    · exact ih x h
    · obtain ⟨y, hy, rfl⟩ := List.mem_map.1 h
      exact Nat.xor_lt_two_pow (ih y hy) (hv v List.mem_cons_self)

/-! ## Derivative lifting -/

theorem topbit_table : ∀ a : Fin 32, a.1 ≠ 0 → a.1.testBit a.1.log2 = true ∧
    ((List.range 32).filter (fun x => !x.testBit a.1.log2)).length = 16 := by decide +kernel

/-- Splitting off the direction `a`: if `S` avoids the top bit of `a`, then `S ⊕ e a = 0` forces
both `e = 0` and `S = 0`. -/
theorem split_direction {a t S : Nat} {e : Bool} (ha : a.testBit t = true)
    (hS : S.testBit t = false) (h : S ^^^ (if e then a else 0) = 0) : e = false ∧ S = 0 := by
  cases e
  · rw [ite_eq_right Bool.false_ne_true, Nat.xor_zero] at h; exact ⟨rfl, h⟩
  · rw [ite_eq_left rfl] at h
    rw [eq_of_xor_eq_zero h, ha] at hS
    exact absurd hS.symm Bool.false_ne_true

theorem lift_xor (a x y : Nat) (e e' : Bool) :
    (x ^^^ (if e then a else 0)) ^^^ (y ^^^ (if e' then a else 0)) =
      (x ^^^ y) ^^^ (if Bool.xor e e' then a else 0) := by
  rw [xor_swap4]
  congr 1
  cases e <;> cases e'
  · exact Nat.xor_self 0
  · exact Nat.zero_xor _
  · exact Nat.xor_zero _
  · exact Nat.xor_self _

/-- Data of a 3-flat with affine restriction, from four points of a transversal of `⟨a⟩` with XOR
sum zero, equal derivative and even value sum. -/
theorem affine_3flat_of_four {f : Nat → Bool} {a t x y z w : Nat} {c : Bool}
    (ha : a.testBit t = true)
    (bx : x.testBit t = false) (bz : z.testBit t = false)
    (byy : y.testBit t = false) (bw : w.testBit t = false)
    (hxy : x ≠ y) (hxz : x ≠ z) (hxw : x ≠ w) (hyz : y ≠ z) (hyw : y ≠ w) (hzw : z ≠ w)
    (hs : x ^^^ y ^^^ z ^^^ w = 0)
    (hf : Bool.xor (Bool.xor (f x) (f y)) (Bool.xor (f z) (f w)) = false)
    (dx : Bool.xor (f (x ^^^ a)) (f x) = c) (dy : Bool.xor (f (y ^^^ a)) (f y) = c)
    (dz : Bool.xor (f (z ^^^ a)) (f z) = c) (dw : Bool.xor (f (w ^^^ a)) (f w) = c) :
    IsFlat x [a, x ^^^ z, x ^^^ y] ∧ AffineOnFlat f x [a, x ^^^ z, x ^^^ y] := by
  have e1 : x ^^^ (x ^^^ y) = y := by rw [← Nat.xor_assoc, Nat.xor_self, Nat.zero_xor]
  have e2 : x ^^^ (x ^^^ z) = z := by rw [← Nat.xor_assoc, Nat.xor_self, Nat.zero_xor]
  have e3 : y ^^^ (x ^^^ z) = w := by
    rw [← Nat.xor_assoc, Nat.xor_comm y x]; exact eq_of_xor_eq_zero hs
  have hpts : flatPts x [x ^^^ z, x ^^^ y] = [x, y, z, w] := by
    show [x, x ^^^ (x ^^^ y), x ^^^ (x ^^^ z), (x ^^^ (x ^^^ y)) ^^^ (x ^^^ z)] = _
    rw [e1, e2, e3]
  have hpts1 : flatPts x [x ^^^ y] = [x, y] := by
    show [x, x ^^^ (x ^^^ y)] = _
    rw [e1]
  have cancel : ∀ p q : Nat, p ^^^ a = q ^^^ a → p = q := by
    intro p q h
    have := congrArg (fun z => z ^^^ a) h
    simp only [Nat.xor_assoc, Nat.xor_self, Nat.xor_zero] at this
    exact this
  have cross : ∀ p q : Nat, p.testBit t = false → q.testBit t = false → p ≠ q ^^^ a := by
    intro p q hp hq h
    rw [h, Nat.testBit_xor, hq, ha] at hp
    exact Bool.false_ne_true hp.symm
  have der : ∀ p : Nat, Bool.xor (f (p ^^^ a)) (f p) = c → f (p ^^^ a) = Bool.xor (f p) c := by
    intro p h
    rw [← h]
    cases f p <;> cases f (p ^^^ a) <;> rfl
  constructor
  · show (flatPts x [x ^^^ z, x ^^^ y] ++ (flatPts x [x ^^^ z, x ^^^ y]).map (fun p => p ^^^ a)).Nodup
    rw [hpts]
    have h4 : [x, y, z, w].Nodup := by
      simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or]
      exact ⟨⟨hxy, hxz, hxw⟩, ⟨hyz, hyw⟩, hzw, fun h => h, List.nodup_nil⟩
    have hb : ∀ p, p ∈ [x, y, z, w] → p.testBit t = false := by
      intro p hp
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl | rfl | rfl
      · exact bx
      · exact byy
      · exact bz
      · exact bw
    refine List.nodup_append.2 ⟨h4, ?_, ?_⟩
    · exact List.pairwise_map.2 (h4.imp (fun hne he => hne (cancel _ _ he)))
    · intro p hp q hq
      obtain ⟨r, hr, rfl⟩ := List.mem_map.1 hq
      exact cross p r (hb p hp) (hb r hr)
  · refine ⟨⟨⟨trivial, Bool.xor (f y) (f x), ?_⟩, Bool.xor (f z) (f x), ?_⟩, c, ?_⟩
    · intro p hp
      rw [List.mem_singleton.1 hp, e1]
      cases f x <;> cases f y <;> rfl
    · rw [hpts1]
      intro p hp
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl
      · rw [e2]; cases f p <;> cases f z <;> rfl
      · rw [e3]
        revert hf
        cases f x <;> cases f p <;> cases f z <;> cases f w <;> intro hf <;>
          first | rfl | exact Bool.noConfusion hf
    · rw [hpts]
      intro p hp
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl | rfl | rfl
      · exact der _ dx
      · exact der _ dy
      · exact der _ dz
      · exact der _ dw

/-- **Derivative lifting**, list form. -/
theorem f5_flat_nat (f : Nat → Bool) {a : Nat} (ha : a < 32) (ha0 : a ≠ 0) :
    ∃ x v1 v2, x < 32 ∧ v1 < 32 ∧ v2 < 32 ∧ IsFlat x [a, v2, v1] ∧
      AffineOnFlat f x [a, v2, v1] := by
  obtain ⟨hbit, hlen⟩ := topbit_table ⟨a, ha⟩ ha0
  change a.testBit a.log2 = true at hbit
  change ((List.range 32).filter (fun x => !x.testBit a.log2)).length = 16 at hlen
  generalize a.log2 = t at *
  let h : Nat → Bool := fun x => Bool.xor (f (x ^^^ a)) (f x)
  obtain ⟨v, -, hv⟩ := pigeonhole (fun x => (h x).toNat) 7 2
    ((List.range 32).filter (fun x => !x.testBit t)) (fun x _ => Bool.toNat_lt _) (by omega)
  have hpw : List.Pairwise (fun a b : Nat => a < b)
      (((List.range 32).filter (fun x => !x.testBit t)).filter (fun x => (h x).toNat == v)) :=
    List.Pairwise.filter _ (List.Pairwise.filter _ (range_sorted _))
  have hmem : ∀ x, x ∈ ((List.range 32).filter (fun x => !x.testBit t)).filter
      (fun x => (h x).toNat == v) → x < 32 ∧ x.testBit t = false ∧ (h x).toNat = v := by
    intro x hx
    obtain ⟨h1, h2⟩ := List.mem_filter.1 hx
    obtain ⟨h3, h4⟩ := List.mem_filter.1 h1
    exact ⟨List.mem_range.1 h3, by cases e : x.testBit t <;> rw [e] at h4 <;> first | rfl | exact h4.symm, eq_of_beq h2⟩
  revert hv hpw hmem
  generalize ((List.range 32).filter (fun x => !x.testBit t)).filter
    (fun x => (h x).toNat == v) = L
  intro hv hpw hmem
  have hget : ∀ i, i < 8 → L.getD i 0 ∈ L := by
    intro i hi
    rw [← List.getElem_eq_getD (h := by omega) 0]
    exact List.getElem_mem _
  have hlt : ∀ i j, i < j → j < 8 → L.getD i 0 < L.getD j 0 := by
    intro i j hij hj
    rw [← List.getElem_eq_getD (h := by omega) 0, ← List.getElem_eq_getD (h := by omega) 0]
    exact List.pairwise_iff_getElem.1 hpw i j (by omega) (by omega) hij
  let G : Nat → Nat := fun x => x ^^^ (if f x then a else 0)
  obtain ⟨i, j, k, l, hij, hjk, hkl, hl, hsum⟩ := eight_point_nat (fun i => G (L.getD i 0)) (by
      intro i hi
      refine Nat.xor_lt_two_pow (n := 5) (hmem _ (hget i hi)).1 ?_
      cases f (L.getD i 0)
      · rw [ite_eq_right Bool.false_ne_true]; omega
      · rw [ite_eq_left rfl]; exact ha) (by
      intro i j hij hj e
      have e' : G (L.getD i 0) ^^^ G (L.getD j 0) = 0 := by
        rw [show G (L.getD i 0) = G (L.getD j 0) from e, Nat.xor_self]
      change (L.getD i 0 ^^^ (if f (L.getD i 0) then a else 0)) ^^^
        (L.getD j 0 ^^^ (if f (L.getD j 0) then a else 0)) = 0 at e'
      rw [lift_xor] at e'
      have := (split_direction hbit (by
        rw [Nat.testBit_xor, (hmem _ (hget i (by omega))).2.1, (hmem _ (hget j hj)).2.1]; rfl) e').2
      have h1 := eq_of_xor_eq_zero this
      have h2 := hlt i j hij hj
      omega)
  have mi := hmem _ (hget i (by omega))
  have mj := hmem _ (hget j (by omega))
  have mk := hmem _ (hget k (by omega))
  have ml := hmem _ (hget l hl)
  have oij := hlt i j hij (by omega)
  have ojk := hlt j k hjk (by omega)
  have okl := hlt k l hkl hl
  generalize L.getD i 0 = x at *
  generalize L.getD j 0 = y at *
  generalize L.getD k 0 = z at *
  generalize L.getD l 0 = w at *
  have hsum' : (x ^^^ (if f x then a else 0)) ^^^ (y ^^^ (if f y then a else 0)) ^^^
      (z ^^^ (if f z then a else 0)) ^^^ (w ^^^ (if f w then a else 0)) = 0 := hsum
  rw [Nat.xor_assoc ((x ^^^ _) ^^^ _), lift_xor, lift_xor, lift_xor] at hsum'
  obtain ⟨hf, hs⟩ := split_direction hbit (by
    rw [Nat.testBit_xor, Nat.testBit_xor, Nat.testBit_xor, mi.2.1, mj.2.1, mk.2.1, ml.2.1]; rfl)
    hsum'
  have hc : ∀ p, (h p).toNat = v → h p = h x := by
    intro p hp
    have := hp.trans mi.2.2.symm
    revert this
    cases h p <;> cases h x <;> intro e <;> first | rfl | exact absurd e (by decide)
  have := affine_3flat_of_four (f := f) (c := h x) hbit mi.2.1 mk.2.1 mj.2.1 ml.2.1 (by omega)
    (by omega) (by omega) (by omega) (by omega) (by omega)
    (by rw [Nat.xor_assoc (x ^^^ y)]; exact hs) hf rfl (hc y mj.2.2) (hc z mk.2.2) (hc w ml.2.2)
  exact ⟨x, x ^^^ y, x ^^^ z, mi.1, Nat.xor_lt_two_pow (n := 5) mi.1 mj.1,
    Nat.xor_lt_two_pow (n := 5) mi.1 mk.1, this.1, this.2⟩

/-- `true` selects the direction `v`, `false` selects `0`. -/
def pick (t : Bool) (v : Fin 32) : Fin 32 := if t then v else 0

theorem fin_xor_val (a b : Fin 32) : (a ^^^ b).1 = a.1 ^^^ b.1 :=
  Nat.mod_eq_of_lt (Nat.xor_lt_two_pow (n := 5) a.2 b.2)

/-- **Derivative-lifting theorem.**  For every `f : F_2^5 → F_2` and every nonzero direction `a`
there is a 3-flat `{x0 ⊕ t1 v1 ⊕ t2 v2 ⊕ t3 a}` with eight distinct points on which `f` is affine:
`f = c ⊕ t1 e1 ⊕ t2 e2 ⊕ t3 e3`. -/
theorem every_f5_has_affine_3flat (f : Fin 32 → Bool) (a : Fin 32) (ha : a ≠ 0) :
    ∃ (x0 v1 v2 : Fin 32) (c e1 e2 e3 : Bool),
      IsFlat x0.1 [a.1, v2.1, v1.1] ∧
      ∀ t1 t2 t3 : Bool, f (x0 ^^^ pick t1 v1 ^^^ pick t2 v2 ^^^ pick t3 a) =
        Bool.xor (Bool.xor (Bool.xor c (t1 && e1)) (t2 && e2)) (t3 && e3) := by
  obtain ⟨x, v1, v2, hx, h1, h2, hflat, haff⟩ :=
    f5_flat_nat (fun i => f (Fin.ofNat 32 i)) a.2 (fun e => ha (Fin.ext e))
  obtain ⟨⟨⟨-, e1, d1⟩, e2, d2⟩, e3, d3⟩ := haff
  refine ⟨⟨x, hx⟩, ⟨v1, h1⟩, ⟨v2, h2⟩, f ⟨x, hx⟩, e1, e2, e3, hflat, ?_⟩
  have key : ∀ p : Fin 32, f p = f (Fin.ofNat 32 p.1) := fun p =>
    congrArg f (Fin.ext (Nat.mod_eq_of_lt p.2).symm)
  have m0 : x ∈ flatPts x [] := List.mem_singleton.2 rfl
  have m1 : x ∈ flatPts x [v1] := List.mem_append_left _ m0
  have m2 : x ^^^ v1 ∈ flatPts x [v1] := List.mem_append_right _ (List.mem_map.2 ⟨x, m0, rfl⟩)
  have n : ∀ p, p ∈ flatPts x [v1] → p ∈ flatPts x [v2, v1] ∧ p ^^^ v2 ∈ flatPts x [v2, v1] :=
    fun p hp => ⟨List.mem_append_left _ hp, List.mem_append_right _ (List.mem_map.2 ⟨p, hp, rfl⟩)⟩
  have hpick : ∀ (t : Bool) (v : Fin 32), (pick t v).1 = cond t v.1 0 := by
    intro t v; cases t <;> rfl
  have base := key ⟨x, hx⟩
  intro t1 t2 t3
  rw [key (_ ^^^ pick t3 a), fin_xor_val, fin_xor_val, fin_xor_val, hpick, hpick, hpick, base]
  have r0 : ∀ p v : Nat, p ^^^ cond false v 0 = p := fun p _ => Nat.xor_zero p
  have s1 : f (Fin.ofNat 32 (x ^^^ v1)) = Bool.xor (f (Fin.ofNat 32 x)) e1 := d1 x m0
  have s2 : f (Fin.ofNat 32 (x ^^^ v2)) = Bool.xor (f (Fin.ofNat 32 x)) e2 := d2 x m1
  have s3 : f (Fin.ofNat 32 (x ^^^ v1 ^^^ v2)) = Bool.xor (f (Fin.ofNat 32 (x ^^^ v1))) e2 := d2 _ m2
  have q : ∀ p, p ∈ flatPts x [v2, v1] →
      f (Fin.ofNat 32 (p ^^^ a.1)) = Bool.xor (f (Fin.ofNat 32 p)) e3 := d3
  have q1 := q x (n x m1).1
  have q2 := q _ (n _ m2).1
  have q3 := q _ (n x m1).2
  have q4 := q _ (n _ m2).2
  cases t1 <;> cases t2 <;> cases t3 <;>
    simp only [r0, Bool.cond_true, q1, q2, q3, q4, s1, s2, s3, Bool.false_and,
      Bool.true_and, Bool.xor_false]

/-! ## Uniform dual weight on an affine flat -/

/-- `±1` vector of a Boolean function: `(-1)^(f i)`. -/
def signVec (m : Nat) (f : Nat → Bool) : Vec m := ofFn m (fun i => if f i then -1 else 1)

/-- Indicator vector of a list of points. -/
def indicator (m : Nat) (pts : List Nat) : Vec m := ofFn m (fun i => if i ∈ pts then 1 else 0)

/-- Sum of an integer function over a list. -/
def lsum (F : Nat → Int) : List Nat → Int
  | [] => 0
  | a :: l => F a + lsum F l

theorem lsum_append (F : Nat → Int) : ∀ l l' : List Nat, lsum F (l ++ l') = lsum F l + lsum F l'
  | [], l' => (Int.zero_add _).symm
  | a :: l, l' => by
    show F a + lsum F (l ++ l') = F a + lsum F l + lsum F l'
    rw [lsum_append F l l', Int.add_assoc]

theorem sum_ofFn_zero : ∀ (m : Nat) (F : Nat → Int), (∀ i, i < 2 ^ m → F i = 0) →
    sum (ofFn m F) = 0
  | 0, F, h => h 0 (by rw [Nat.pow_zero]; omega)
  | m + 1, F, h => by
    show sum (ofFn m F) + sum (ofFn m (fun i => F (i + 2 ^ m))) = 0
    rw [sum_ofFn_zero m F (fun i hi => h i (by rw [Nat.pow_succ]; omega)),
      sum_ofFn_zero m _ (fun i hi => h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega))]
    rfl

/-- A vector supported at one coordinate. -/
theorem sum_ofFn_single : ∀ (m : Nat) (F : Nat → Int) (a : Nat), a < 2 ^ m →
    sum (ofFn m (fun i => if i = a then F i else 0)) = F a
  | 0, F, a, h => by
    have : a = 0 := by rw [Nat.pow_zero] at h; omega
    subst this; rfl
  | m + 1, F, a, h => by
    rw [Nat.pow_succ] at h
    show sum (ofFn m (fun i => if i = a then F i else 0)) +
      sum (ofFn m (fun i => if i + 2 ^ m = a then F (i + 2 ^ m) else 0)) = F a
    by_cases c : a < 2 ^ m
    · rw [sum_ofFn_single m F a c, sum_ofFn_zero m _ (fun i _ => ite_eq_right (by omega)),
        Int.add_zero]
    · have e : ofFn m (fun i => if i + 2 ^ m = a then F (i + 2 ^ m) else 0) =
          ofFn m (fun i => if i = a - 2 ^ m then F (i + 2 ^ m) else 0) := by
        apply ext_get; intro i hi
        rw [get_ofFn m _ i hi, get_ofFn m _ i hi]
        by_cases d : i = a - 2 ^ m
        · rw [ite_eq_left d, ite_eq_left (by omega)]
        · rw [ite_eq_right d, ite_eq_right (by omega)]
      rw [e, sum_ofFn_zero m _ (fun i hi => ite_eq_right (by omega)),
        sum_ofFn_single m (fun i => F (i + 2 ^ m)) (a - 2 ^ m) (by omega), Int.zero_add]
      show F (a - 2 ^ m + 2 ^ m) = F a
      rw [Nat.sub_add_cancel (by omega)]

theorem sum_ofFn_add : ∀ (m : Nat) (F G : Nat → Int),
    sum (ofFn m (fun i => F i + G i)) = sum (ofFn m F) + sum (ofFn m G)
  | 0, _, _ => rfl
  | m + 1, F, G => by
    show sum (ofFn m (fun i => F i + G i)) +
      sum (ofFn m (fun i => F (i + 2 ^ m) + G (i + 2 ^ m))) =
      (sum (ofFn m F) + sum (ofFn m (fun i => F (i + 2 ^ m)))) +
      (sum (ofFn m G) + sum (ofFn m (fun i => G (i + 2 ^ m))))
    rw [sum_ofFn_add m F G, sum_ofFn_add m (fun i => F (i + 2 ^ m)) (fun i => G (i + 2 ^ m))]
    omega

theorem ofFn_congr {m : Nat} {F G : Nat → Int} (h : ∀ i, i < 2 ^ m → F i = G i) :
    ofFn m F = ofFn m G := by
  apply ext_get; intro i hi
  rw [get_ofFn m _ i hi, get_ofFn m _ i hi]; exact h i hi

/-- Summing over the indicator of a duplicate-free list is summing over the list. -/
theorem sum_indicator (m : Nat) (F : Nat → Int) : ∀ l : List Nat, l.Nodup →
    (∀ x, x ∈ l → x < 2 ^ m) → sum (ofFn m (fun i => F i * (if i ∈ l then 1 else 0))) = lsum F l
  | [], _, _ => sum_ofFn_zero m _ (fun i _ => by
      rw [ite_eq_right List.not_mem_nil, Int.mul_zero])
  | a :: l, hn, hl => by
    obtain ⟨h1, h2⟩ := List.nodup_cons.1 hn
    have e : ofFn m (fun i => F i * (if i ∈ a :: l then 1 else 0)) =
        ofFn m (fun i => (if i = a then F i else 0) + F i * (if i ∈ l then 1 else 0)) := by
      apply ofFn_congr; intro i _
      by_cases c : i = a
      · subst c
        rw [ite_eq_left List.mem_cons_self, ite_eq_left rfl, ite_eq_right h1]; omega
      · rw [ite_eq_right c]
        by_cases d : i ∈ l
        · rw [ite_eq_left d, ite_eq_left (List.mem_cons_of_mem _ d)]; omega
        · rw [ite_eq_right d, ite_eq_right (fun h => (List.mem_cons.1 h).elim c d)]; omega
    rw [e, sum_ofFn_add, sum_ofFn_single m F a (hl a List.mem_cons_self),
      sum_indicator m F l h2 (fun x hx => hl x (List.mem_cons_of_mem _ hx))]
    rfl

theorem sum_eq_ofFn_get : ∀ {m : Nat} (x : Vec m), sum x = sum (ofFn m (fun i => get x i)) := by
  intro m x
  congr 1
  apply ext_get; intro i hi
  rw [get_ofFn m _ i hi]

/-- Rows of the Sylvester matrix are characters: `H_{i, x ⊕ v} = H_{i,x} H_{i,v}`. -/
theorem sylvester_character : ∀ (m i x v : Nat), x < 2 ^ m → v < 2 ^ m →
    get (sylvesterRow m i) (x ^^^ v) = get (sylvesterRow m i) x * get (sylvesterRow m i) v
  | 0, _, _, _, _, _ => rfl
  | m + 1, i, x, v, hx, hv => by
    rw [Nat.pow_succ] at hx hv
    have hp := Nat.two_pow_pos m
    obtain ⟨c, r, hr⟩ : ∃ (c : Int) (r : Vec m), sylvesterRow (m + 1) i = .node r (smul c r) ∧
        c * c = 1 ∧ ∀ y w, y < 2 ^ m → w < 2 ^ m → get r (y ^^^ w) = get r y * get r w := by
      unfold sylvesterRow
      by_cases h : i < 2 ^ m
      · refine ⟨1, sylvesterRow m i, ?_, rfl, fun y w => sylvester_character m i y w⟩
        rw [ite_eq_left h]
        congr 1
        exact (map_id' (fun a => Int.one_mul a) _).symm
      · refine ⟨-1, sylvesterRow m (i - 2 ^ m), ?_, rfl,
          fun y w => sylvester_character m (i - 2 ^ m) y w⟩
        rw [ite_eq_right h]
    obtain ⟨hs, hc, ih⟩ := hr
    rw [hs]
    have ev : ∀ z, z < 2 ^ m * 2 → get (Vec.node r (smul c r)) z =
        (if z / 2 ^ m = 0 then 1 else c) * get r (z % 2 ^ m) := by
      intro z hz
      show (if z < 2 ^ m then get r z else get (smul c r) (z - 2 ^ m)) = _
      by_cases h : z < 2 ^ m
      · rw [ite_eq_left h, ite_eq_left (Nat.div_eq_of_lt h), Nat.mod_eq_of_lt h, Int.one_mul]
      · have h1 : z / 2 ^ m = 1 := Nat.div_eq_of_lt_le (by omega) (by
          rw [show (1 + 1) * 2 ^ m = 2 ^ m * 2 by omega]; exact hz)
        have h2 : z % 2 ^ m = z - 2 ^ m := by
          rw [Nat.mod_eq_sub_mod (by omega), Nat.mod_eq_of_lt (by omega)]
        rw [ite_eq_right h, h1, h2, ite_eq_right (by omega), get_map]
    have hxv : x ^^^ v < 2 ^ m * 2 := by
      rw [← Nat.pow_succ] at hx hv ⊢
      exact Nat.xor_lt_two_pow hx hv
    rw [ev _ hxv, ev x hx, ev v hv, Nat.xor_mod_two_pow, Nat.xor_div_two_pow,
      ih _ _ (Nat.mod_lt _ hp) (Nat.mod_lt _ hp)]
    have q : ∀ z, z < 2 ^ m * 2 → z / 2 ^ m = 0 ∨ z / 2 ^ m = 1 := by
      intro z hz
      have : z / 2 ^ m < 2 := (Nat.div_lt_iff_lt_mul hp).2 (by omega)
      generalize z / 2 ^ m = d at *
      omega
    generalize get r (x % 2 ^ m) = A
    generalize get r (v % 2 ^ m) = B
    have z1 : (if (0 : Nat) = 0 then (1 : Int) else c) = 1 := ite_eq_left rfl
    have z2 : (if (1 : Nat) = 0 then (1 : Int) else c) = c := ite_eq_right (by omega)
    rcases q x hx with h | h <;> rcases q v hv with h' | h' <;> rw [h, h']
    · rw [show (0 : Nat) ^^^ 0 = 0 from rfl, z1]; simp only [Int.one_mul]
    · rw [show (0 : Nat) ^^^ 1 = 1 from rfl, z1, z2, Int.one_mul, Int.mul_left_comm]
    · rw [show (1 : Nat) ^^^ 0 = 1 from rfl, z1, z2, Int.one_mul, Int.mul_assoc]
    · rw [show (1 : Nat) ^^^ 1 = 0 from rfl, z1, z2, Int.one_mul, Int.mul_assoc,
        Int.mul_left_comm A c B, ← Int.mul_assoc c c, hc, Int.one_mul]

theorem sylvester_get_sign (m i x : Nat) (hx : x < 2 ^ m) :
    get (sylvesterRow m i) x = 1 ∨ get (sylvesterRow m i) x = -1 :=
  (all_iff_get _ _).1 (sylvesterRow_sign m i) x hx

/-- Summing a function that changes by a fixed sign along each generator gives `0` or `±2^d`. -/
theorem lsum_flat {F : Nat → Int} {x0 : Nat} (h0 : F x0 = 1 ∨ F x0 = -1) : ∀ vs : List Nat,
    (∀ (v : Nat) (ws : List Nat), (v :: ws) <:+ vs →
      ∃ e : Int, (e = 1 ∨ e = -1) ∧ ∀ x, x ∈ flatPts x0 ws → F (x ^^^ v) = e * F x) →
    lsum F (flatPts x0 vs) = 0 ∨ ((lsum F (flatPts x0 vs)).natAbs : Int) = 2 ^ vs.length
  | [], _ => by
    right
    show ((F x0 + 0).natAbs : Int) = 1
    omega
  | v :: vs, h => by
    have ih := lsum_flat h0 vs (fun w ws hw => h w ws (hw.trans (List.suffix_cons _ _)))
    obtain ⟨e, he, hF⟩ := h v vs (List.suffix_refl _)
    have hm : ∀ l : List Nat, (∀ x, x ∈ l → F (x ^^^ v) = e * F x) →
        lsum F (l.map (fun x => x ^^^ v)) = e * lsum F l := by
      intro l
      induction l with
      | nil => intro _; exact (Int.mul_zero _).symm
      | cons a l ihl =>
        intro hl
        show F (a ^^^ v) + lsum F (l.map (fun x => x ^^^ v)) = e * (F a + lsum F l)
        rw [hl a List.mem_cons_self, ihl (fun x hx => hl x (List.mem_cons_of_mem _ hx)), Int.mul_add]
    unfold flatPts
    rw [lsum_append, hm _ hF, List.length_cons, Int.pow_succ]
    generalize lsum F (flatPts x0 vs) = S at *
    generalize (2 : Int) ^ vs.length = N at *
    rcases he with rfl | rfl
    · rcases ih with rfl | ih
      · left; omega
      · right; omega
    · left; omega

theorem affine_suffix {f : Nat → Bool} {x0 : Nat} : ∀ {vs : List Nat}, AffineOnFlat f x0 vs →
    ∀ (v : Nat) (ws : List Nat), (v :: ws) <:+ vs →
      ∃ e : Bool, ∀ x, x ∈ flatPts x0 ws → f (x ^^^ v) = Bool.xor (f x) e
  | [], _, v, ws, h => absurd (List.suffix_nil.1 h) (List.cons_ne_nil _ _)
  | u :: us, haff, v, ws, h => by
    rcases List.suffix_cons_iff.1 h with e | h'
    · injection e with e1 e2
      subst e1; subst e2; exact haff.2
    · exact affine_suffix haff.1 v ws h'

/-- **Uniform dual on an affine flat.**  If `f` is affine on the `d`-flat `x0 ⊕ span(vs)` inside
`F_2^m`, the indicator `w` of the flat has mass `2^d` and `‖H (s w)‖₁ = 2^m`, `s = (-1)^f`. -/
theorem affine_flat_dual_l1 {m : Nat} {f : Nat → Bool} {x0 : Nat} {vs : List Nat}
    (hx0 : x0 < 2 ^ m) (hvs : ∀ v, v ∈ vs → v < 2 ^ m) (hflat : IsFlat x0 vs)
    (haff : AffineOnFlat f x0 vs) :
    sum (indicator m (flatPts x0 vs)) = 2 ^ vs.length ∧
      l1 (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) = 2 ^ m := by
  have hb := flatPts_lt hx0 vs hvs
  have hsum : sum (indicator m (flatPts x0 vs)) = 2 ^ vs.length := by
    have h := sum_indicator m (fun _ => 1) _ hflat hb
    have e : ofFn m (fun i => (1 : Int) * (if i ∈ flatPts x0 vs then 1 else 0)) =
        indicator m (flatPts x0 vs) := ofFn_congr (fun i _ => Int.one_mul _)
    rw [e] at h
    rw [h]
    have : ∀ l : List Nat, lsum (fun _ => 1) l = (l.length : Int) := by
      intro l
      induction l with
      | nil => rfl
      | cons a l ih =>
        show 1 + lsum (fun _ => 1) l = ((l.length + 1 : Nat) : Int)
        rw [ih]; omega
    rw [this, flatPts_length, natCast_two_pow]
  refine ⟨hsum, ?_⟩
  -- every output is `0` or `±2^d`
  have hval : ∀ i, i < 2 ^ m →
      get (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) i = 0 ∨
      ((get (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) i).natAbs : Int) =
        2 ^ vs.length := by
    intro i hi
    have hrow : get (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) i =
        lsum (fun j => get (sylvesterRow m i) j * (if f j then -1 else 1)) (flatPts x0 vs) := by
      rw [fwht_eq_sylvester, ← sum_indicator m _ _ hflat hb]
      unfold dot
      rw [sum_eq_ofFn_get]
      congr 1
      apply ofFn_congr; intro j hj
      simp only [get_zip]
      unfold signVec indicator
      rw [get_ofFn m _ j hj, get_ofFn m _ j hj, Int.mul_assoc]
    rw [hrow]
    apply lsum_flat
    · rcases sylvester_get_sign m i x0 hx0 with h | h <;> rw [h] <;> cases f x0
      · exact Or.inl rfl
      · exact Or.inr rfl
      · exact Or.inr rfl
      · exact Or.inl rfl
    · intro v ws hw
      obtain ⟨e, he⟩ := affine_suffix haff v ws hw
      have hv := hvs v (hw.subset List.mem_cons_self)
      have hbw := flatPts_lt hx0 ws
        (fun u hu => hvs u (hw.subset (List.mem_cons_of_mem _ hu)))
      refine ⟨get (sylvesterRow m i) v * (if e then -1 else 1), ?_, fun x hx => ?_⟩
      · rcases sylvester_get_sign m i v hv with h | h <;> rw [h] <;> cases e
        · exact Or.inl rfl
        · exact Or.inr rfl
        · exact Or.inr rfl
        · exact Or.inl rfl
      · show get (sylvesterRow m i) (x ^^^ v) * (if f (x ^^^ v) then -1 else 1) =
          get (sylvesterRow m i) v * (if e then -1 else 1) *
            (get (sylvesterRow m i) x * (if f x then -1 else 1))
        rw [sylvester_character m i x v (hbw x hx) hv, he x hx]
        generalize get (sylvesterRow m i) x = A
        generalize get (sylvesterRow m i) v = B
        have sg : ∀ b c : Bool, (if Bool.xor b c then (-1 : Int) else 1) =
            (if c then -1 else 1) * (if b then -1 else 1) := by
          intro b c; cases b <;> cases c <;> rfl
        rw [sg]
        generalize (if e = true then (-1 : Int) else 1) = P
        generalize (if f x = true then (-1 : Int) else 1) = Q
        rw [Int.mul_comm A B, Int.mul_assoc, Int.mul_assoc, Int.mul_left_comm A P Q]
  -- Parseval turns flatness of the spectrum into the `ℓ₁` norm
  have hpos : (0 : Int) < 2 ^ vs.length := two_pow_pos_int _
  have hsq : normSq (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) =
      2 ^ m * 2 ^ vs.length := by
    rw [normSq_eq_dot, fwht_symm, hadamard_involution_vec, dot_comm, dot_smul_left, ← hsum,
      ← normSq_eq_dot]
    congr 1
    unfold normSq signVec indicator
    rw [sum_eq_ofFn_get, sum_eq_ofFn_get (ofFn m _)]
    congr 1
    apply ofFn_congr; intro i hi
    have g1 : get (ofFn m (fun i => if f i then (-1 : Int) else 1)) i = if f i then -1 else 1 :=
      get_ofFn m _ i hi
    have g2 : get (ofFn m (fun i => if i ∈ flatPts x0 vs then (1 : Int) else 0)) i =
      if i ∈ flatPts x0 vs then 1 else 0 := get_ofFn m _ i hi
    rw [get_ofFn m _ i hi]
    simp only [get_map, get_zip]
    rw [g1, g2]
    by_cases c : i ∈ flatPts x0 vs
    · rw [ite_eq_left c]; cases f i <;> rfl
    · rw [ite_eq_right c]; cases f i <;> rfl
  have hl : normSq (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) =
      2 ^ vs.length * l1 (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) := by
    unfold normSq l1
    rw [← sum_map_smul]
    congr 1
    apply Vec.map_congr
    rw [all_iff_get]
    intro i hi
    have hv := hval i hi
    generalize get (fwht m (mul (signVec m f) (indicator m (flatPts x0 vs)))) i = z at *
    rcases hv with rfl | h
    · exact (Int.mul_zero _).symm
    · rw [← h, ← Int.natCast_mul, Int.natAbs_mul_self]
  rw [hl, Int.mul_comm (2 ^ m)] at hsq
  exact Int.eq_of_mul_eq_mul_left (Int.ne_of_gt hpos) hsq

/-! ## Transfer to the maximin value -/

/-- If the sign pattern of `H u` is affine on some `d`-flat, then `2^d R ≤ 2^m M`. -/
theorem minimax_le_of_flat {m : Nat} {M R : Int} {u : Vec m} (h : AttainsMinimax m M R u)
    {x0 : Nat} {vs : List Nat} (hx0 : x0 < 2 ^ m) (hvs : ∀ v, v ∈ vs → v < 2 ^ m)
    (hflat : IsFlat x0 vs)
    (haff : AffineOnFlat (fun i => decide (get (fwht m u) i < 0)) x0 vs) :
    2 ^ vs.length * R ≤ M * 2 ^ m := by
  obtain ⟨h1, h2⟩ := affine_flat_dual_l1 hx0 hvs hflat haff
  have e : signVec m (fun i => decide (get (fwht m u) i < 0)) = signOf (fwht m u) := by
    apply ext_get; intro i hi
    unfold signVec signOf
    rw [get_ofFn m _ i hi, get_map]
    by_cases c : get (fwht m u) i < 0
    · rw [ite_eq_left (decide_eq_true c), ite_eq_right (by omega)]
    · rw [ite_eq_right (fun h => c (of_decide_eq_true h)), ite_eq_left (by omega)]
  have h3 := dual_upper_bound_self h (p := indicator m (flatPts x0 vs)) (fun i hi => by
    unfold indicator
    rw [get_ofFn m _ i hi]
    by_cases c : i ∈ flatPts x0 vs
    · rw [ite_eq_left c]; omega
    · rw [ite_eq_right c]; omega) h1 (two_pow_pos_int _)
  rw [← e, h2] at h3
  exact h3

/-- The point `(1, 0)`; its transform is `(1, 1)`. -/
def e1 : Vec 1 := .node (.leaf 1) (.leaf 0)

theorem e1_attains : AttainsMinimax 1 1 1 e1 := attains_of_check (by decide +kernel)

/-- Every Boolean function is affine on every line. -/
theorem affine_on_line (f : Nat → Bool) (x v : Nat) : AffineOnFlat f x [v] := by
  refine ⟨trivial, Bool.xor (f (x ^^^ v)) (f x), fun p hp => ?_⟩
  rw [List.mem_singleton.1 hp]
  cases f x <;> cases f (x ^^^ v) <;> rfl

/-- **`m = 1`**: `rho_cont(H_2) = 1`. -/
theorem rho_cont_m1_exact :
    (∀ (M R : Int) (u : Vec 1), 0 < M → AttainsMinimax 1 M R u → R ≤ 1 * M) ∧
    AttainsMinimax 1 1 1 e1 := by
  refine ⟨fun M R u _ h => ?_, e1_attains⟩
  have h1 := minimax_le_of_flat h (x0 := 0) (vs := [1]) (by decide)
    (fun v hv => by rw [List.mem_singleton.1 hv]; decide) (by unfold IsFlat; decide)
    (affine_on_line _ 0 1)
  change 2 * R ≤ M * 2 at h1
  omega

/-- Every `f : F_2^3 → F_2` is affine on a 2-flat. -/
theorem f3_flat_nat (f : Nat → Bool) : ∃ x v, x < 8 ∧ v < 8 ∧ IsFlat x [1, v] ∧
    AffineOnFlat f x [1, v] := by
  have mk : ∀ x v, (x ^^^ v) ^^^ v = x → x < 8 → v < 8 → IsFlat x [1, v] →
      Bool.xor (f (x ^^^ 1)) (f x) = Bool.xor (f ((x ^^^ v) ^^^ 1)) (f (x ^^^ v)) →
      ∃ x v, x < 8 ∧ v < 8 ∧ IsFlat x [1, v] ∧ AffineOnFlat f x [1, v] := by
    intro x v _ hx hv hfl h
    refine ⟨x, v, hx, hv, hfl, ⟨trivial, Bool.xor (f (x ^^^ v)) (f x), ?_⟩,
      Bool.xor (f (x ^^^ 1)) (f x), ?_⟩
    · intro p hp
      rw [List.mem_singleton.1 hp]
      cases f x <;> cases f (x ^^^ v) <;> rfl
    · intro p hp
      have hp' : p ∈ [x, x ^^^ v] := hp
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp'
      rcases hp' with rfl | rfl
      · cases f p <;> cases f (p ^^^ 1) <;> rfl
      · rw [h]
        cases f (x ^^^ v) <;> cases f ((x ^^^ v) ^^^ 1) <;> rfl
  by_cases h1 : Bool.xor (f (0 ^^^ 1)) (f 0) = Bool.xor (f ((0 ^^^ 2) ^^^ 1)) (f (0 ^^^ 2))
  · exact mk 0 2 (by decide) (by decide) (by decide) (by unfold IsFlat; decide) h1
  · by_cases h2 : Bool.xor (f (0 ^^^ 1)) (f 0) = Bool.xor (f ((0 ^^^ 4) ^^^ 1)) (f (0 ^^^ 4))
    · exact mk 0 4 (by decide) (by decide) (by decide) (by unfold IsFlat; decide) h2
    · refine mk 2 6 (by decide) (by decide) (by decide) (by unfold IsFlat; decide) ?_
      change ¬ Bool.xor (f 1) (f 0) = Bool.xor (f 3) (f 2) at h1
      change ¬ Bool.xor (f 1) (f 0) = Bool.xor (f 5) (f 4) at h2
      show Bool.xor (f 3) (f 2) = Bool.xor (f 5) (f 4)
      revert h1 h2
      generalize Bool.xor (f 1) (f 0) = a
      generalize Bool.xor (f 3) (f 2) = b
      generalize Bool.xor (f 5) (f 4) = c
      cases a <;> cases b <;> cases c <;> intro h1 h2 <;>
        first | rfl | exact absurd rfl h1 | exact absurd rfl h2

/-- **`m = 3`**: `rho_cont(H_8) = 2`. -/
theorem rho_cont_m3_exact :
    (∀ (M R : Int) (u : Vec 3), 0 < M → AttainsMinimax 3 M R u → R ≤ 2 * M) ∧
    AttainsMinimax 3 1 2 (bentLift e1 1) := by
  refine ⟨fun M R u _ h => ?_, bentLift_attains e1_attains 1⟩
  obtain ⟨x, v, hx, hv, hfl, haff⟩ := f3_flat_nat (fun i => decide (get (fwht 3 u) i < 0))
  have h1 := minimax_le_of_flat h hx (fun w hw => by
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
    rcases hw with rfl | rfl
    · decide
    · exact hv) hfl haff
  change 4 * R ≤ M * 8 at h1
  omega

/-- **`m = 5`**: `rho_cont(H_32) = 4`. -/
theorem rho_cont_m5_exact :
    (∀ (M R : Int) (u : Vec 5), 0 < M → AttainsMinimax 5 M R u → R ≤ 4 * M) ∧
    AttainsMinimax 5 1 4 (bentLift e1 2) := by
  refine ⟨fun M R u _ h => ?_, bentLift_attains e1_attains 2⟩
  obtain ⟨x, v1, v2, hx, h1, h2, hfl, haff⟩ :=
    f5_flat_nat (fun i => decide (get (fwht 5 u) i < 0)) (a := 1) (by omega) (by omega)
  have h3 := minimax_le_of_flat h hx (fun w hw => by
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hw
    rcases hw with rfl | rfl | rfl
    · decide
    · exact h2
    · exact h1) hfl haff
  change 8 * R ≤ M * 32 at h3
  omega

end S1BMinimax
