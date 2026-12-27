import S1BMinimax.Dim7

/-
# RNE collisions of signed `int8` vectors of length `256`

`roundRNE 11` is binary16 rounding on the finite range.  In the box `[-B, B]^256` with `B ≤ 127` all
exact outputs are at most `256 · 127 = 32512`, so the finite range is never left.

* Two distinct colliding inputs in such a box differ by a vector of squared norm `2`.
* Folding the 256 columns in pairs along that difference gives a 128-point vector with entries at
  most `2 B` and all outputs at least `2052`, so `B ≤ 94` contradicts `rho_cont(H_128) < 513/47`.
* An explicit pair with `B = 125` collides on all 256 RNE outputs for every sign diagonal, while the
  RNA outputs separate it and determine both inputs exactly.
-/

namespace S1BMinimax

open Vec

/-! ## Elementary facts about integer norms -/

theorem normSq_parity : ∀ {m : Nat} (x : Vec m), normSq x % 2 = sum x % 2
  | _, .leaf a => by
    show a * a % 2 = a % 2
    have h : a % 2 = 0 ∨ a % 2 = 1 := by omega
    rw [Int.mul_emod]
    rcases h with h | h <;> rw [h] <;> rfl
  | _, .node u v => by
    have h1 := normSq_parity u
    have h2 := normSq_parity v
    show (normSq u + normSq v) % 2 = (sum u + sum v) % 2
    omega

theorem natAbs_le_sq (a : Int) : (a.natAbs : Int) ≤ a * a := by
  rw [← natAbs_sq_int]
  by_cases h : a.natAbs = 0
  · rw [h]; exact Int.le_refl _
  · have := Int.mul_le_mul_of_nonneg_left (show (1 : Int) ≤ (a.natAbs : Int) by omega)
      (show (0 : Int) ≤ (a.natAbs : Int) by omega)
    omega

theorem l1_le_normSq {m : Nat} (x : Vec m) : l1 x ≤ normSq x :=
  sum_map_le x (All.of_forall natAbs_le_sq x)

theorem eq_zero_of_normSq : ∀ {m : Nat} (x : Vec m), normSq x = 0 → x = const m 0
  | _, .leaf a, h => by
    have h' : a * a = 0 := h
    have := natAbs_le_sq a
    exact congrArg Vec.leaf (show a = 0 by omega)
  | _, .node u v, h => by
    have h' : normSq u + normSq v = 0 := h
    have h1 := normSq_nonneg u
    have h2 := normSq_nonneg v
    rw [eq_zero_of_normSq u (by omega), eq_zero_of_normSq v (by omega)]; rfl

theorem get_const (m : Nat) (a : Int) (i : Nat) : get (const m a) i = a := by
  induction m generalizing i with
  | zero => rfl
  | succ m ih =>
    show (if i < 2 ^ m then get (const m a) i else get (const m a) (i - 2 ^ m)) = a
    rw [ih, ih]
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]
    · rw [ite_eq_right c]

theorem eq_of_normSq_sub {m : Nat} {x y : Vec m} (h : normSq (sub x y) = 0) : x = y := by
  have e := eq_zero_of_normSq _ h
  apply ext_get; intro i _
  have := congrArg (fun z => get z i) e
  simp only [get_zip, get_const] at this
  omega

theorem normSq_sub_comm {m : Nat} (x y : Vec m) : normSq (sub x y) = normSq (sub y x) := by
  unfold normSq
  congr 1
  apply ext_get; intro i _
  simp only [get_map, get_zip]
  rw [← Int.neg_mul_neg, Int.neg_sub]

theorem normSq_mul_sign {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    normSq (mul d x) = normSq x := by
  unfold normSq
  congr 1
  apply ext_get; intro i hi
  simp only [get_map, get_zip]
  rcases (all_iff_get _ _).1 hd i hi with h | h <;> rw [h]
  · rw [Int.one_mul]
  · rw [Int.neg_mul, Int.one_mul, Int.neg_mul_neg]

theorem box_mul_sign {m : Nat} {B : Int} {d x : Vec m} (hd : IsSign d)
    (hx : All (fun a => (a.natAbs : Int) ≤ B) x) : All (fun a => (a.natAbs : Int) ≤ B) (mul d x) := by
  rw [all_iff_get] at hx ⊢
  intro i hi
  have h1 := hx i hi
  rw [get_zip]
  rcases (all_iff_get _ _).1 hd i hi with h | h <;> rw [h] <;> omega

theorem mul_sign_inj {m : Nat} {d x y : Vec m} (hd : IsSign d) (h : mul d x = mul d y) : x = y := by
  rw [← sign_mul_self hd x, h, sign_mul_self hd]

theorem signedHad_mul_self {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    signedHad m d (mul d x) = fwht m x := by
  unfold signedHad; rw [sign_mul_self hd]

/-- Sum the pointwise inequality `c (a - b)² ≤ j a² + k b²`. -/
theorem sum_diff_sq {c j k : Int} : ∀ {m : Nat} (x y : Vec m),
    All2 (fun a b => c * ((a - b) * (a - b)) ≤ j * (a * a) + k * (b * b)) x y →
    c * normSq (sub x y) ≤ j * normSq x + k * normSq y
  | _, .leaf _, .leaf _, h => h
  | _, .node u v, .node u' v', h => by
    have h1 := sum_diff_sq u u' h.1
    have h2 := sum_diff_sq v v' h.2
    show c * (normSq (sub u u') + normSq (sub v v')) ≤
      j * (normSq u + normSq v) + k * (normSq u' + normSq v')
    rw [Int.mul_add, Int.mul_add, Int.mul_add]; omega

/-! ## Row estimates for an RNE collision -/

theorem collision_rows {m : Nat} {y y' : Vec m} (h : roundRNE_vec 11 y = roundRNE_vec 11 y') :
    ∀ i, roundRNE 11 (get y i) = roundRNE 11 (get y' i) := by
  intro i
  have := congrArg (fun z => get z i) h
  simp only [roundRNE_vec, get_map] at this
  exact this

/-- In a collision `2048 |a - b| ≤ |a| + |b|`. -/
theorem row_gap {a b : Int} (h : roundRNE 11 a = roundRNE 11 b) :
    2048 * ((a - b).natAbs : Int) ≤ (a.natAbs : Int) + (b.natAbs : Int) := by
  have h1 : ((roundRNE 11 a - a).natAbs : Int) * 2048 ≤ (a.natAbs : Int) :=
    roundRNE_err (t := 11) (by omega) a
  have h2 : ((roundRNE 11 b - b).natAbs : Int) * 2048 ≤ (b.natAbs : Int) :=
    roundRNE_err (t := 11) (by omega) b
  rw [h] at h1
  omega

theorem mul_sq (c x : Int) : c * x * (c * x) = c * c * (x * x) := by
  rw [Int.mul_assoc, Int.mul_left_comm x c x, ← Int.mul_assoc]

theorem sq_le_sq {a b : Int} (h : (a.natAbs : Int) ≤ (b.natAbs : Int)) : a * a ≤ b * b := by
  rw [← natAbs_sq_int a, ← natAbs_sq_int b]
  exact Int.mul_le_mul h h (by omega) (by omega)

/-- Squared form, both endpoints: `2048² (a - b)² ≤ 2 a² + 2 b²`. -/
theorem row_gap_sq {a b : Int} (h : roundRNE 11 a = roundRNE 11 b) :
    4194304 * ((a - b) * (a - b)) ≤ 2 * (a * a) + 2 * (b * b) := by
  have h1 := row_gap h
  have h2 := sq_le_sq (a := 2048 * (a - b)) (b := ((a.natAbs : Int) + (b.natAbs : Int))) (by omega)
  have h3 := sq_nonneg ((a.natAbs : Int) - (b.natAbs : Int))
  rw [← natAbs_sq_int a, ← natAbs_sq_int b]
  rw [mul_sq] at h2
  generalize (a.natAbs : Int) = p at *
  generalize (b.natAbs : Int) = q at *
  rw [Int.sub_mul, Int.mul_sub, Int.mul_sub, Int.mul_comm q p] at h3
  rw [Int.add_mul, Int.mul_add, Int.mul_add, Int.mul_comm q p] at h2
  omega

/-- Squared form, one endpoint: `2047² (a - b)² ≤ 4 a²`. -/
theorem row_gap_sq_one {a b : Int} (h : roundRNE 11 a = roundRNE 11 b) :
    4190209 * ((a - b) * (a - b)) ≤ 4 * (a * a) + 0 * (b * b) := by
  have h1 := row_gap h
  have h2 := sq_le_sq (a := 2047 * (a - b)) (b := 2 * a) (by omega)
  rw [mul_sq, mul_sq 2 a] at h2
  omega

/-- If the coordinate sums differ in parity, each endpoint has squared norm at least `2048²`. -/
theorem odd_diff_norm {m : Nat} {x x' : Vec m} (hodd : sum (sub x' x) % 2 = 1)
    (h : roundRNE_vec 11 (fwht m x) = roundRNE_vec 11 (fwht m x')) : 4194304 ≤ normSq x := by
  have hrow := collision_rows h
  have hpar := fwht_common_parity m (sub x' x)
  have hs := sum_quad (k := 0) (j := -1) (q := fun _ => 0) (c := -4194304) (fwht m x) (by
    rw [all_iff_get] at *
    intro i hi
    have h1 := hpar i hi
    rw [get_fwht_sub] at h1
    unfold parity at h1
    have h2 := roundRNE_collision_ge (t := 11) (by omega) (hrow i) (by
      intro e; rw [e] at h1; omega)
    have h3 : (2048 : Int) ≤ ((get (fwht m x) i).natAbs : Int) := h2
    have h4 := Int.mul_le_mul h3 h3 (by omega) (by omega)
    rw [natAbs_sq_int] at h4
    omega)
  rw [sum_map_zero, fwht_parseval] at hs
  have hN := two_pow_pos_int m
  apply Int.le_of_not_gt; intro hc
  have := Int.mul_lt_mul_of_pos_left hc hN
  omega

/-- Parseval form of the row estimate. -/
theorem collision_norms {m : Nat} {c j k : Int} {x x' : Vec m}
    (hpt : ∀ i, i < 2 ^ m → c * ((get (fwht m x) i - get (fwht m x') i) *
      (get (fwht m x) i - get (fwht m x') i)) ≤ j * (get (fwht m x) i * get (fwht m x) i) +
      k * (get (fwht m x') i * get (fwht m x') i)) :
    c * normSq (sub x' x) ≤ j * normSq x + k * normSq x' := by
  have h := sum_diff_sq (c := c) (j := j) (k := k) (fwht m x) (fwht m x')
    ((all2_iff_get _ _ _).2 hpt)
  rw [← fwht_sub, fwht_parseval, fwht_parseval, fwht_parseval, normSq_sub_comm x x',
    Int.mul_left_comm, Int.mul_left_comm j, Int.mul_left_comm k, ← Int.mul_add] at h
  exact Int.le_of_mul_le_mul_left h (two_pow_pos_int m)

theorem box_normSq {m : Nat} {B : Int} {x : Vec m} (hB : B ≤ 127)
    (hx : All (fun a => (a.natAbs : Int) ≤ B) x) : normSq x ≤ 2 ^ m * 16129 := by
  have := sum_quad (k := 0) (j := 1) (q := fun _ => 0) (c := 16129) x
    (All.imp (fun a (ha : (a.natAbs : Int) ≤ B) => by
      have h1 : (a.natAbs : Int) ≤ 127 := by omega
      have := Int.mul_le_mul h1 h1 (by omega) (by omega)
      rw [natAbs_sq_int] at this
      omega) x hx)
  rw [sum_map_zero] at this
  omega

/-- **Exact box reduction**: for `B ≤ 127`, two distinct vectors of `[-B, B]^256` with the same
RNE-rounded transform differ by a vector of squared norm exactly `2`. -/
theorem box_collision_diff_norm_sq_eq_2 {B : Int} (hB : B ≤ 127) {x x' : Vec 8}
    (hx : All (fun a => (a.natAbs : Int) ≤ B) x) (hx' : All (fun a => (a.natAbs : Int) ≤ B) x')
    (hne : x ≠ x') (h : roundRNE_vec 11 (fwht 8 x) = roundRNE_vec 11 (fwht 8 x')) :
    normSq (sub x' x) = 2 := by
  have hrow := collision_rows h
  have n1 := box_normSq hB hx
  have n2 := box_normSq hB hx'
  have e8 : (2 : Int) ^ 8 = 256 := rfl
  rw [e8] at n1 n2
  have h1 := collision_norms (c := 4194304) (j := 2) (k := 2) (x := x) (x' := x')
    (fun i _ => row_gap_sq (hrow i))
  have h2 := normSq_nonneg (sub x' x)
  have h3 : normSq (sub x' x) ≠ 0 := fun e => hne (eq_of_normSq_sub e).symm
  have h4 := normSq_parity (sub x' x)
  have h5 : sum (sub x' x) % 2 = 0 := by
    have hp : sum (sub x' x) % 2 = 0 ∨ sum (sub x' x) % 2 = 1 := by omega
    rcases hp with hp | hp
    · exact hp
    · have := odd_diff_norm hp h; omega
  omega

/-! ## Folding along a two-unit difference -/

theorem additive_zero {m n : Nat} {F : Vec m → Vec n} (hF : ∀ x y, F (add x y) = add (F x) (F y)) :
    F (const m 0) = const n 0 := by
  have e : add (const m 0) (const m 0) = const m 0 := by
    apply ext_get; intro i _; rw [get_zip, get_const]; rfl
  have h := hF (const m 0) (const m 0)
  rw [e] at h
  apply ext_get; intro i _
  have := congrArg (fun z => get z i) h
  simp only [get_zip] at this
  rw [get_const]; omega

theorem sq_cases {a : Int} (h : a * a = 1) : a = 1 ∨ a = -1 := by
  have := natAbs_le_sq a
  have h0 : a ≠ 0 := by intro e; rw [e] at h; omega
  omega

theorem sq_ne_two (a : Int) : a * a ≠ 2 := by
  intro h
  have h1 := natAbs_le_sq a
  have h2 : a = 0 ∨ a = 1 ∨ a = -1 ∨ a = 2 ∨ a = -2 := by omega
  rcases h2 with rfl | rfl | rfl | rfl | rfl <;> omega

theorem split_one {p q : Int} (hp : 0 ≤ p) (hq : 0 ≤ q) (h : p + q = 1) :
    (p = 1 ∧ q = 0) ∨ (p = 0 ∧ q = 1) := by
  by_cases c : p = 0
  · exact Or.inr ⟨c, by omega⟩
  · exact Or.inl ⟨by omega, by omega⟩

/-- Between two signed unit vectors `a, b` there is an index translation with sign, `S`, mapping `b`
to `a`.  It keeps coordinate boxes and only changes signs of transform outputs. -/
theorem unit_shift : ∀ {m : Nat} (a b : Vec m), normSq a = 1 → normSq b = 1 →
    ∃ S : Vec m → Vec m, (∀ x y, S (add x y) = add (S x) (S y)) ∧
      (∀ (B : Int) (x : Vec m), All (fun a => (a.natAbs : Int) ≤ B) x →
        All (fun a => (a.natAbs : Int) ≤ B) (S x)) ∧
      (∀ i, i < 2 ^ m → ∃ e : Int, (e = 1 ∨ e = -1) ∧
        ∀ x, get (fwht m (S x)) i = e * get (fwht m x) i) ∧
      S b = a
  | _, .leaf a, .leaf b, ha, hb => by
    have ha' := sq_cases (show a * a = 1 from ha)
    have hb' := sq_cases (show b * b = 1 from hb)
    have hc : a * b = 1 ∨ a * b = -1 := by
      rcases ha' with rfl | rfl <;> rcases hb' with rfl | rfl
      · exact Or.inl rfl
      · exact Or.inr rfl
      · exact Or.inr rfl
      · exact Or.inl rfl
    refine ⟨fun x => smul (a * b) x, ?_, ?_, ?_, ?_⟩
    · intro x y; apply ext_get; intro i _; simp only [get_map, get_zip]; rw [Int.mul_add]
    · intro B x hx
      rw [all_iff_get] at *
      intro i hi
      have := hx i hi
      rw [get_map]
      rcases hc with h | h <;> rw [h] <;> omega
    · intro i _
      exact ⟨a * b, hc, fun x => get_map _ x i⟩
    · refine congrArg Vec.leaf ?_
      show a * b * b = a
      rw [Int.mul_assoc, show b * b = 1 from hb, Int.mul_one]
  | _, .node (m := m) a1 a2, .node b1 b2, ha, hb => by
    have ha' : normSq a1 + normSq a2 = 1 := ha
    have hb' : normSq b1 + normSq b2 = 1 := hb
    have na1 := normSq_nonneg a1
    have na2 := normSq_nonneg a2
    have nb1 := normSq_nonneg b1
    have nb2 := normSq_nonneg b2
    -- the same shift on both halves
    have same : ∀ S : Vec m → Vec m, (∀ x y, S (add x y) = add (S x) (S y)) →
        (∀ (B : Int) (x : Vec m), All (fun a => (a.natAbs : Int) ≤ B) x →
          All (fun a => (a.natAbs : Int) ≤ B) (S x)) →
        (∀ i, i < 2 ^ m → ∃ e : Int, (e = 1 ∨ e = -1) ∧
          ∀ x, get (fwht m (S x)) i = e * get (fwht m x) i) → S b1 = a1 → S b2 = a2 →
        ∃ S : Vec (m + 1) → Vec (m + 1), (∀ x y, S (add x y) = add (S x) (S y)) ∧
          (∀ (B : Int) (x : Vec (m + 1)), All (fun a => (a.natAbs : Int) ≤ B) x →
            All (fun a => (a.natAbs : Int) ≤ B) (S x)) ∧
          (∀ i, i < 2 ^ (m + 1) → ∃ e : Int, (e = 1 ∨ e = -1) ∧
            ∀ x, get (fwht (m + 1) (S x)) i = e * get (fwht (m + 1) x) i) ∧
          S (.node b1 b2) = .node a1 a2 := by
      intro S h1 h2 h3 h4 h5
      refine ⟨fun x => match x with | .node u v => .node (S u) (S v), ?_, ?_, ?_, ?_⟩
      · intro x y
        match x, y with
        | .node u v, .node u' v' =>
          show Vec.node (S (add u u')) (S (add v v')) =
            Vec.node (add (S u) (S u')) (add (S v) (S v'))
          rw [h1, h1]
      · intro B x hx
        match x, hx with
        | .node u v, hx => exact ⟨h2 B u hx.1, h2 B v hx.2⟩
      · intro i hi
        rw [Nat.pow_succ] at hi
        by_cases c : i < 2 ^ m
        · obtain ⟨e, he, hs⟩ := h3 i c
          refine ⟨e, he, fun x => ?_⟩
          match x with
          | .node u v =>
            show (if i < 2 ^ m then get (fwht m (add (S u) (S v))) i else _) =
              e * (if i < 2 ^ m then get (fwht m (add u v)) i else _)
            rw [ite_eq_left c, ite_eq_left c, get_fwht_add, get_fwht_add, hs, hs, Int.mul_add]
        · obtain ⟨e, he, hs⟩ := h3 (i - 2 ^ m) (by omega)
          refine ⟨e, he, fun x => ?_⟩
          match x with
          | .node u v =>
            show (if i < 2 ^ m then _ else get (fwht m (sub (S u) (S v))) (i - 2 ^ m)) =
              e * (if i < 2 ^ m then _ else get (fwht m (sub u v)) (i - 2 ^ m))
            rw [ite_eq_right c, ite_eq_right c, get_fwht_sub, get_fwht_sub, hs, hs, Int.mul_sub]
      · show Vec.node (S b1) (S b2) = _
        rw [h4, h5]
    -- the shift combined with exchanging the two halves
    have swap : ∀ S : Vec m → Vec m, (∀ x y, S (add x y) = add (S x) (S y)) →
        (∀ (B : Int) (x : Vec m), All (fun a => (a.natAbs : Int) ≤ B) x →
          All (fun a => (a.natAbs : Int) ≤ B) (S x)) →
        (∀ i, i < 2 ^ m → ∃ e : Int, (e = 1 ∨ e = -1) ∧
          ∀ x, get (fwht m (S x)) i = e * get (fwht m x) i) → S b2 = a1 → S b1 = a2 →
        ∃ S : Vec (m + 1) → Vec (m + 1), (∀ x y, S (add x y) = add (S x) (S y)) ∧
          (∀ (B : Int) (x : Vec (m + 1)), All (fun a => (a.natAbs : Int) ≤ B) x →
            All (fun a => (a.natAbs : Int) ≤ B) (S x)) ∧
          (∀ i, i < 2 ^ (m + 1) → ∃ e : Int, (e = 1 ∨ e = -1) ∧
            ∀ x, get (fwht (m + 1) (S x)) i = e * get (fwht (m + 1) x) i) ∧
          S (.node b1 b2) = .node a1 a2 := by
      intro S h1 h2 h3 h4 h5
      refine ⟨fun x => match x with | .node u v => .node (S v) (S u), ?_, ?_, ?_, ?_⟩
      · intro x y
        match x, y with
        | .node u v, .node u' v' =>
          show Vec.node (S (add v v')) (S (add u u')) =
            Vec.node (add (S v) (S v')) (add (S u) (S u'))
          rw [h1, h1]
      · intro B x hx
        match x, hx with
        | .node u v, hx => exact ⟨h2 B v hx.2, h2 B u hx.1⟩
      · intro i hi
        rw [Nat.pow_succ] at hi
        by_cases c : i < 2 ^ m
        · obtain ⟨e, he, hs⟩ := h3 i c
          refine ⟨e, he, fun x => ?_⟩
          match x with
          | .node u v =>
            show (if i < 2 ^ m then get (fwht m (add (S v) (S u))) i else _) =
              e * (if i < 2 ^ m then get (fwht m (add u v)) i else _)
            rw [ite_eq_left c, ite_eq_left c, get_fwht_add, get_fwht_add, hs, hs, Int.mul_add,
              Int.add_comm]
        · obtain ⟨e, he, hs⟩ := h3 (i - 2 ^ m) (by omega)
          refine ⟨-e, by omega, fun x => ?_⟩
          match x with
          | .node u v =>
            show (if i < 2 ^ m then _ else get (fwht m (sub (S v) (S u))) (i - 2 ^ m)) =
              -e * (if i < 2 ^ m then _ else get (fwht m (sub u v)) (i - 2 ^ m))
            rw [ite_eq_right c, ite_eq_right c, get_fwht_sub, get_fwht_sub, hs, hs, Int.neg_mul,
              Int.mul_sub]
            omega
      · show Vec.node (S b2) (S b1) = _
        rw [h4, h5]
    have ca : (normSq a1 = 1 ∧ normSq a2 = 0) ∨ (normSq a1 = 0 ∧ normSq a2 = 1) :=
      split_one na1 na2 ha'
    have cb : (normSq b1 = 1 ∧ normSq b2 = 0) ∨ (normSq b1 = 0 ∧ normSq b2 = 1) :=
      split_one nb1 nb2 hb'
    rcases ca with ⟨p, q⟩ | ⟨p, q⟩ <;> rcases cb with ⟨p', q'⟩ | ⟨p', q'⟩
    · obtain ⟨S, h1, h2, h3, h4⟩ := unit_shift a1 b1 p p'
      exact same S h1 h2 h3 h4 (by
        rw [eq_zero_of_normSq _ q, eq_zero_of_normSq _ q', additive_zero h1])
    · obtain ⟨S, h1, h2, h3, h4⟩ := unit_shift a1 b2 p q'
      exact swap S h1 h2 h3 h4 (by
        rw [eq_zero_of_normSq _ q, eq_zero_of_normSq _ p', additive_zero h1])
    · obtain ⟨S, h1, h2, h3, h4⟩ := unit_shift a2 b1 q p'
      exact swap S h1 h2 h3 (by
        rw [eq_zero_of_normSq _ p, eq_zero_of_normSq _ q', additive_zero h1]) h4
    · obtain ⟨S, h1, h2, h3, h4⟩ := unit_shift a2 b2 q q'
      exact same S h1 h2 h3 (by
        rw [eq_zero_of_normSq _ p, eq_zero_of_normSq _ p', additive_zero h1]) h4

/-- A signed unit vector has a transform of constant magnitude `1`. -/
theorem unit_fwht {m : Nat} {a : Vec m} (ha : normSq a = 1) :
    ∀ i, i < 2 ^ m → ((get (fwht m a) i).natAbs : Int) = 1 := by
  intro i hi
  have h1 := (all_iff_get _ _).1 (fwht_abs_le_l1 m a) i hi
  have h2 := (all_iff_get _ _).1 (fwht_common_parity m a) i hi
  have h3 := l1_le_normSq a
  have h4 := normSq_parity a
  unfold parity at h2
  omega

/-- Properties of a pairwise column fold adapted to the two-unit difference `δ`: additive, at most
doubling the box, every folded output is an output of the full transform, and `F δ = 2 g` with
`|H (F δ)| = 2` everywhere. -/
def IsFold {m : Nat} (δ : Vec (m + 1)) (F : Vec (m + 1) → Vec m) : Prop :=
  (∀ x y, F (add x y) = add (F x) (F y)) ∧
  (∀ (B : Int) (x : Vec (m + 1)), All (fun a => (a.natAbs : Int) ≤ B) x →
    All (fun a => (a.natAbs : Int) ≤ 2 * B) (F x)) ∧
  (∀ i, i < 2 ^ m → ∃ k, k < 2 ^ (m + 1) ∧
    ∀ x, get (fwht m (F x)) i = get (fwht (m + 1) x) k) ∧
  (∃ g : Vec m, F δ = smul 2 g) ∧
  (∀ i, i < 2 ^ m → ((get (fwht m (F δ)) i).natAbs : Int) = 2)

/-- Fold when the two unit entries lie in different halves. -/
theorem fold_cross {m : Nat} {δ1 δ2 : Vec m} (h1 : normSq δ1 = 1) (h2 : normSq δ2 = 1) :
    ∃ F, IsFold (.node δ1 δ2) F := by
  obtain ⟨S, s1, s2, s3, s4⟩ := unit_shift δ1 δ2 h1 h2
  have hFd : add δ1 (S δ2) = smul 2 δ1 := by
    rw [s4]; apply ext_get; intro i _; simp only [get_zip, get_map]; omega
  refine ⟨fun x => match x with | .node u v => add u (S v), ?_, ?_, ?_, ⟨δ1, hFd⟩, ?_⟩
  · intro x y
    match x, y with
    | .node u v, .node u' v' =>
      show add (add u u') (S (add v v')) = add (add u (S v)) (add u' (S v'))
      rw [s1]; apply ext_get; intro i _; simp only [get_zip]; omega
  · intro B x hx
    match x, hx with
    | .node u v, hx =>
      have a1 := (all_iff_get _ _).1 hx.1
      have a2 := (all_iff_get _ _).1 (s2 B v hx.2)
      show All _ (add u (S v))
      rw [all_iff_get]
      intro i hi
      have b1 := a1 i hi
      have b2 := a2 i hi
      rw [get_zip]; omega
  · intro i hi
    obtain ⟨e, he, hs⟩ := s3 i hi
    rcases he with rfl | rfl
    · refine ⟨i, by rw [Nat.pow_succ]; omega, fun x => ?_⟩
      match x with
      | .node u v =>
        show get (fwht m (add u (S v))) i = (if i < 2 ^ m then get (fwht m (add u v)) i else _)
        rw [ite_eq_left hi, get_fwht_add, get_fwht_add, hs, Int.one_mul]
    · refine ⟨i + 2 ^ m, by rw [Nat.pow_succ]; omega, fun x => ?_⟩
      match x with
      | .node u v =>
        show get (fwht m (add u (S v))) i =
          (if i + 2 ^ m < 2 ^ m then _ else get (fwht m (sub u v)) (i + 2 ^ m - 2 ^ m))
        rw [ite_eq_right (by omega), Nat.add_sub_cancel, get_fwht_add, get_fwht_sub, hs]
        omega
  · intro i hi
    show ((get (fwht m (add δ1 (S δ2))) i).natAbs : Int) = 2
    have := unit_fwht h1 i hi
    rw [hFd, fwht_smul, get_map]; omega

/-- Lift a fold of one half to the full vector when both unit entries lie in that half. -/
theorem fold_lift {m : Nat} {δ : Vec (m + 1)} {F : Vec (m + 1) → Vec m} (hF : IsFold δ F) :
    IsFold (.node δ (const (m + 1) 0)) (fun x => match x with | .node u v => .node (F u) (F v)) ∧
    IsFold (.node (const (m + 1) 0) δ) (fun x => match x with | .node u v => .node (F u) (F v)) := by
  obtain ⟨f1, f2, f3, ⟨g, hg⟩, f5⟩ := hF
  have f0 := additive_zero f1
  have hadd : ∀ x y : Vec (m + 2),
      (fun x : Vec (m + 2) => match x with | .node u v => Vec.node (F u) (F v)) (add x y) =
      add ((fun x : Vec (m + 2) => match x with | .node u v => Vec.node (F u) (F v)) x)
        ((fun x : Vec (m + 2) => match x with | .node u v => Vec.node (F u) (F v)) y) := by
    intro x y
    match x, y with
    | .node u v, .node u' v' =>
      show Vec.node (F (add u u')) (F (add v v')) = Vec.node (add (F u) (F u')) (add (F v) (F v'))
      rw [f1, f1]
  have hbox : ∀ (B : Int) (x : Vec (m + 2)), All (fun a => (a.natAbs : Int) ≤ B) x →
      All (fun a => (a.natAbs : Int) ≤ 2 * B)
        ((fun x : Vec (m + 2) => match x with | .node u v => Vec.node (F u) (F v)) x) := by
    intro B x hx
    match x, hx with
    | .node u v, hx => exact ⟨f2 B u hx.1, f2 B v hx.2⟩
  have hrow : ∀ i, i < 2 ^ (m + 1) → ∃ k, k < 2 ^ (m + 2) ∧ ∀ x : Vec (m + 2),
      get (fwht (m + 1)
        ((fun x : Vec (m + 2) => match x with | .node u v => Vec.node (F u) (F v)) x)) i =
      get (fwht (m + 2) x) k := by
    intro i hi
    have e1 : (2 : Nat) ^ (m + 1) = 2 ^ m * 2 := Nat.pow_succ _ _
    have e2 : (2 : Nat) ^ (m + 2) = 2 ^ (m + 1) * 2 := Nat.pow_succ _ _
    by_cases c : i < 2 ^ m
    · obtain ⟨k, hk, hs⟩ := f3 i c
      refine ⟨k, by omega, fun x => ?_⟩
      match x with
      | .node u v =>
        show (if i < 2 ^ m then get (fwht m (add (F u) (F v))) i else _) =
          (if k < 2 ^ (m + 1) then get (fwht (m + 1) (add u v)) k else _)
        rw [ite_eq_left c, ite_eq_left hk, get_fwht_add, get_fwht_add, hs, hs]
    · obtain ⟨k, hk, hs⟩ := f3 (i - 2 ^ m) (by omega)
      refine ⟨k + 2 ^ (m + 1), by omega, fun x => ?_⟩
      match x with
      | .node u v =>
        show (if i < 2 ^ m then _ else get (fwht m (sub (F u) (F v))) (i - 2 ^ m)) =
          (if k + 2 ^ (m + 1) < 2 ^ (m + 1) then _
            else get (fwht (m + 1) (sub u v)) (k + 2 ^ (m + 1) - 2 ^ (m + 1)))
        rw [ite_eq_right c, ite_eq_right (by omega), Nat.add_sub_cancel, get_fwht_sub,
          get_fwht_sub, hs, hs]
  have z : ∀ i, get (fwht m (const m 0)) i = 0 := by
    intro i
    have h := get_fwht_add (const m 0) (const m 0) i
    have e : add (const m 0) (const m 0) = const m 0 := by
      apply ext_get; intro i _; rw [get_zip, get_const]; rfl
    rw [e] at h; omega
  constructor
  · refine ⟨hadd, hbox, hrow, ⟨.node g (const m 0), ?_⟩, ?_⟩
    · show Vec.node (F δ) (F (const (m + 1) 0)) = Vec.node (smul 2 g) (smul 2 (const m 0))
      rw [hg, f0]
      congr 1
      apply ext_get; intro i _; rw [get_map, get_const]; rfl
    · intro i hi
      rw [Nat.pow_succ] at hi
      show ((get (Vec.node (fwht m (add (F δ) (F (const (m + 1) 0))))
        (fwht m (sub (F δ) (F (const (m + 1) 0))))) i).natAbs : Int) = 2
      rw [f0]
      show ((if i < 2 ^ m then get (fwht m (add (F δ) (const m 0))) i
        else get (fwht m (sub (F δ) (const m 0))) (i - 2 ^ m)).natAbs : Int) = 2
      by_cases c : i < 2 ^ m
      · have := f5 i c
        rw [ite_eq_left c, get_fwht_add, z]; omega
      · have := f5 (i - 2 ^ m) (by omega)
        rw [ite_eq_right c, get_fwht_sub, z]; omega
  · refine ⟨hadd, hbox, hrow, ⟨.node (const m 0) g, ?_⟩, ?_⟩
    · show Vec.node (F (const (m + 1) 0)) (F δ) = Vec.node (smul 2 (const m 0)) (smul 2 g)
      rw [hg, f0]
      congr 1
      apply ext_get; intro i _; rw [get_map, get_const]; rfl
    · intro i hi
      rw [Nat.pow_succ] at hi
      show ((get (Vec.node (fwht m (add (F (const (m + 1) 0)) (F δ)))
        (fwht m (sub (F (const (m + 1) 0)) (F δ)))) i).natAbs : Int) = 2
      rw [f0]
      show ((if i < 2 ^ m then get (fwht m (add (const m 0) (F δ))) i
        else get (fwht m (sub (const m 0) (F δ))) (i - 2 ^ m)).natAbs : Int) = 2
      by_cases c : i < 2 ^ m
      · have := f5 i c
        rw [ite_eq_left c, get_fwht_add, z]; omega
      · have := f5 (i - 2 ^ m) (by omega)
        rw [ite_eq_right c, get_fwht_sub, z]; omega

/-- Every integer vector of squared norm `2` admits a fold. -/
theorem fold_exists : ∀ (m : Nat) (δ : Vec (m + 1)), normSq δ = 2 → ∃ F, IsFold δ F
  | 0, .node (.leaf a) (.leaf b), h => by
    have h' : a * a + b * b = 2 := h
    have h1 := sq_nonneg a
    have h2 := sq_nonneg b
    have h3 := sq_ne_two a
    have h4 := sq_ne_two b
    exact fold_cross (show a * a = 1 by omega) (show b * b = 1 by omega)
  | m + 1, .node u v, h => by
    have h' : normSq u + normSq v = 2 := h
    have h1 := normSq_nonneg u
    have h2 := normSq_nonneg v
    have hc : (normSq u = 1 ∧ normSq v = 1) ∨ (normSq u = 2 ∧ normSq v = 0) ∨
        (normSq u = 0 ∧ normSq v = 2) := by
      have h3 : normSq u = 0 ∨ normSq u = 1 ∨ normSq u = 2 := by omega
      rcases h3 with p | p | p
      · exact Or.inr (Or.inr ⟨p, by omega⟩)
      · exact Or.inl ⟨p, by omega⟩
      · exact Or.inr (Or.inl ⟨p, by omega⟩)
    rcases hc with ⟨p, q⟩ | ⟨p, q⟩ | ⟨p, q⟩
    · exact fold_cross p q
    · obtain ⟨F, hF⟩ := fold_exists m u p
      rw [eq_zero_of_normSq v q]
      exact ⟨_, (fold_lift hF).1⟩
    · obtain ⟨F, hF⟩ := fold_exists m v q
      rw [eq_zero_of_normSq u p]
      exact ⟨_, (fold_lift hF).2⟩

/-- **Reduction to 128 points**: a collision in `[-B, B]^256`, `B ≤ 127`, gives a 128-point vector
with entries at most `2 B` and all outputs at least `2052`; equivalently
`rho_cont(H_128) ≥ 1026 / B`. -/
theorem box_collision_implies_m7_minimax {B : Int} (hB : B ≤ 127) {x x' : Vec 8}
    (hx : All (fun a => (a.natAbs : Int) ≤ B) x) (hx' : All (fun a => (a.natAbs : Int) ≤ B) x')
    (hne : x ≠ x') (h : roundRNE_vec 11 (fwht 8 x) = roundRNE_vec 11 (fwht 8 x')) :
    ∃ u : Vec 7, AttainsMinimax 7 (2 * B) 2052 u := by
  obtain ⟨F, f1, f2, f3, ⟨g, hg⟩, f5⟩ :=
    fold_exists 7 (sub x' x) (box_collision_diff_norm_sq_eq_2 hB hx hx' hne h)
  have hsum : x' = add x (sub x' x) := by
    apply ext_get; intro i _; simp only [get_zip]; omega
  have hFx' : F x' = add (F x) (smul 2 g) := by
    rw [← hg, ← f1, ← hsum]
  refine ⟨add (F x) g, ?_, ?_⟩
  · have a1 := f2 B x hx
    have a2 := f2 B x' hx'
    rw [hFx'] at a2
    rw [all_iff_get] at *
    intro i hi
    have b1 := a1 i hi
    have b2 := a2 i hi
    rw [get_zip, get_map] at b2
    rw [get_zip]; omega
  · rw [all_iff_get]
    intro i hi
    obtain ⟨k, _, hk⟩ := f3 i hi
    have c1 := hk x
    have c2 := hk x'
    have c3 := f5 i hi
    have c4 := collision_rows h k
    rw [hFx', get_fwht_add, fwht_smul, get_map] at c2
    rw [hg, fwht_smul, get_map] at c3
    rw [← c1, ← c2] at c4
    rw [get_fwht_add]
    generalize get (fwht 7 (F x)) i = a at *
    generalize get (fwht 7 g) i = b at *
    have hb : b = 1 ∨ b = -1 := by omega
    rcases hb with rfl | rfl
    · exact roundRNE_gap_two c4
    · have := roundRNE_gap_two (a := a + 2 * -1) (by
        rw [show a + 2 * -1 + 2 = a by omega]; exact c4.symm)
      omega

/-- **Injectivity for `B ≤ 94`**: RNE rounding of `H diag(d)` is injective on `[-B, B]^256` for
every `±1` diagonal `d`. -/
theorem box_injective_le_94 {B : Int} (hB : B ≤ 94) {d : Vec 8} (hd : IsSign d) {x x' : Vec 8}
    (hx : All (fun a => (a.natAbs : Int) ≤ B) x) (hx' : All (fun a => (a.natAbs : Int) ≤ B) x')
    (h : roundRNE_vec 11 (signedHad 8 d x) = roundRNE_vec 11 (signedHad 8 d x')) : x = x' := by
  by_cases hne : mul d x = mul d x'
  · exact mul_sign_inj hd hne
  · exfalso
    have w : ∀ y : Vec 8, All (fun a => (a.natAbs : Int) ≤ B) y →
        All (fun a => (a.natAbs : Int) ≤ 94) y := fun y hy =>
      All.imp (fun a (ha : (a.natAbs : Int) ≤ B) => by omega) y hy
    obtain ⟨u, hu⟩ := box_collision_implies_m7_minimax (B := 94) (by omega)
      (box_mul_sign hd (w x hx)) (box_mul_sign hd (w x' hx')) hne h
    have := rho_cont_m7_upper (by omega) hu
    omega

/-! ## The explicit collision at `B = 125` -/

/-- Orbit values of the integer 128-point vector behind the `B = 125` pair. -/
def b125Vals : List Int :=
  [104, 98, -125, -2, -125, 21, 110, 115, 21, -125, -64, 83, -125, -125, 98, -79, -125, -125, 125,
   -125, -64, 110, -125, -125, 52, -119, -111, 76, 125, 125, 76, -77, 123, -37, -77, -111, -125, 98,
   -116, 41, -125, 52, 123, 125]

def b125 : Vec 7 := orbitVec7 b125Vals

/-- Columns `(b_j, -b_j)` at positions `2 j, 2 j + 1`, minus the unit vector at position `s`. -/
def interleave (b : Vec 7) (s : Nat) : Vec 8 :=
  ofFn 8 (fun j => (if j % 2 = 0 then get b (j / 2) else -get b (j / 2)) - (if j = s then 1 else 0))

/-- First endpoint: `(b_j, -b_j) - e_0`. -/
def x125 : Vec 8 := interleave b125 0
/-- Second endpoint: `(b_j, -b_j) - e_1`. -/
def xp125 : Vec 8 := interleave b125 1

theorem maxAbs_x125 : maxAbs x125 = 125 ∧ maxAbs xp125 = 125 := ⟨by decide +kernel, by decide +kernel⟩

theorem normSq_x125 : normSq x125 = 2675905 := by decide +kernel
theorem normSq_xp125 : normSq xp125 = 2676321 := by decide +kernel
theorem x125_ne : x125 ≠ xp125 := by decide +kernel

/-- All 256 RNE outputs agree. -/
theorem x125_rne_collision : roundRNE_vec 11 (fwht 8 x125) = roundRNE_vec 11 (fwht 8 xp125) := by
  decide +kernel

/-- The RNA outputs differ, in exactly 128 rows. -/
theorem x125_rna_separated_rows :
    sum (zip (fun a b => if a = b then 0 else 1) (roundRNA_vec 11 (fwht 8 x125))
      (roundRNA_vec 11 (fwht 8 xp125))) = 128 := by decide +kernel

theorem x125_rna_ne : roundRNA_vec 11 (fwht 8 x125) ≠ roundRNA_vec 11 (fwht 8 xp125) := by
  decide +kernel

/-- Total RNA cell widths are `128 < 256` for both endpoints. -/
theorem x125_width : sum (map (wRNA 11) (roundRNA_vec 11 (fwht 8 x125))) = 128 ∧
    sum (map (wRNA 11) (roundRNA_vec 11 (fwht 8 xp125))) = 128 :=
  ⟨by decide +kernel, by decide +kernel⟩

theorem box125 : All (fun a => (a.natAbs : Int) ≤ 125) x125 ∧
    All (fun a => (a.natAbs : Int) ≤ 125) xp125 :=
  ⟨(maxAbs_le_iff (B := 125) _).1 (Nat.le_of_eq maxAbs_x125.1),
    (maxAbs_le_iff (B := 125) _).1 (Nat.le_of_eq maxAbs_x125.2)⟩

/-- **Hardware separation at `B = 125`, for every `±1` diagonal `d`.**  The two signed `int8` inputs
`d · x125` and `d · xp125` are distinct, lie in `[-125, 125]^256`, collide on all 256 RNE outputs of
`H diag(d)`, are separated by RNA, and each is recovered from its RNA outputs alone. -/
theorem int8_125_rne_collision_rna_recovers {d : Vec 8} (hd : IsSign d) :
    mul d x125 ≠ mul d xp125 ∧
    All (fun a => (a.natAbs : Int) ≤ 125) (mul d x125) ∧
    All (fun a => (a.natAbs : Int) ≤ 125) (mul d xp125) ∧
    roundRNE_vec 11 (signedHad 8 d (mul d x125)) = roundRNE_vec 11 (signedHad 8 d (mul d xp125)) ∧
    roundRNA_vec 11 (signedHad 8 d (mul d x125)) ≠ roundRNA_vec 11 (signedHad 8 d (mul d xp125)) ∧
    decodeRNA_zeroBits 11 8 d (roundRNA_vec 11 (signedHad 8 d (mul d x125))) = some (mul d x125) ∧
    decodeRNA_zeroBits 11 8 d (roundRNA_vec 11 (signedHad 8 d (mul d xp125))) =
      some (mul d xp125) := by
  have e8 : (2 : Int) ^ 8 = 256 := rfl
  refine ⟨fun h => x125_ne (mul_sign_inj hd h), box_mul_sign hd box125.1, box_mul_sign hd box125.2,
    ?_, ?_, ?_, ?_⟩
  · rw [signedHad_mul_self hd, signedHad_mul_self hd]; exact x125_rne_collision
  · rw [signedHad_mul_self hd, signedHad_mul_self hd]; exact x125_rna_ne
  · refine decodeRNA_zeroBits_sound (by omega) hd _ ?_
    rw [signedHad_mul_self hd, x125_width.1, e8]; omega
  · refine decodeRNA_zeroBits_sound (by omega) hd _ ?_
    rw [signedHad_mul_self hd, x125_width.2, e8]; omega

/-- The box `[-125, 125]` lies inside the signed `int8` range `[-128, 127]`. -/
theorem int8_range_of_box {m : Nat} {x : Vec m} (h : All (fun a => (a.natAbs : Int) ≤ 125) x) :
    All (fun a => -128 ≤ a ∧ a ≤ 127) x :=
  All.imp (fun a (ha : (a.natAbs : Int) ≤ 125) => ⟨by omega, by omega⟩) x h

theorem const_one_isSign : ∀ m : Nat, IsSign (const m 1)
  | 0 => Or.inl rfl
  | m + 1 => ⟨const_one_isSign m, const_one_isSign m⟩

theorem mul_const_one {m : Nat} (x : Vec m) : mul (const m 1) x = x := by
  apply ext_get; intro i _; rw [get_zip, get_const, Int.one_mul]

/-- Specialisation to `d = I`. -/
theorem int8_125_identity :
    x125 ≠ xp125 ∧
    roundRNE_vec 11 (fwht 8 x125) = roundRNE_vec 11 (fwht 8 xp125) ∧
    roundRNA_vec 11 (fwht 8 x125) ≠ roundRNA_vec 11 (fwht 8 xp125) ∧
    decodeRNA_zeroBits 11 8 (const 8 1) (roundRNA_vec 11 (fwht 8 x125)) = some x125 ∧
    decodeRNA_zeroBits 11 8 (const 8 1) (roundRNA_vec 11 (fwht 8 xp125)) = some xp125 := by
  obtain ⟨-, -, -, -, -, h1, h2⟩ := int8_125_rne_collision_rna_recovers (const_one_isSign 8)
  rw [signedHad_mul_self (const_one_isSign 8), mul_const_one] at h1 h2
  exact ⟨x125_ne, x125_rne_collision, x125_rna_ne, h1, h2⟩

/-- Specialisation to the bent diagonal `d_bent4`. -/
theorem int8_125_bent4 :
    mul d_bent4 x125 ≠ mul d_bent4 xp125 ∧
    roundRNE_vec 11 (signedHad 8 d_bent4 (mul d_bent4 x125)) =
      roundRNE_vec 11 (signedHad 8 d_bent4 (mul d_bent4 xp125)) ∧
    roundRNA_vec 11 (signedHad 8 d_bent4 (mul d_bent4 x125)) ≠
      roundRNA_vec 11 (signedHad 8 d_bent4 (mul d_bent4 xp125)) ∧
    decodeRNA_zeroBits 11 8 d_bent4 (roundRNA_vec 11 (signedHad 8 d_bent4 (mul d_bent4 x125))) =
      some (mul d_bent4 x125) ∧
    decodeRNA_zeroBits 11 8 d_bent4 (roundRNA_vec 11 (signedHad 8 d_bent4 (mul d_bent4 xp125))) =
      some (mul d_bent4 xp125) := by
  obtain ⟨h1, -, -, h2, h3, h4, h5⟩ := int8_125_rne_collision_rna_recovers d_bent4_isSign
  exact ⟨h1, h2, h3, h4, h5⟩

/-! ## The bracket `95 ≤ B_min ≤ 125` -/

/-- The box `[-B, B]^256` contains two distinct inputs with equal RNE outputs under
`H diag(d)`. -/
def HasRNECollision (d : Vec 8) (B : Int) : Prop :=
  ∃ x x' : Vec 8, x ≠ x' ∧ All (fun a => (a.natAbs : Int) ≤ B) x ∧
    All (fun a => (a.natAbs : Int) ≤ B) x' ∧
    roundRNE_vec 11 (signedHad 8 d x) = roundRNE_vec 11 (signedHad 8 d x')

/-- **Box bracket**, for every sign diagonal: no collision for `B ≤ 94`, a collision for every
`B ≥ 125`. -/
theorem box_bracket_95_125 {d : Vec 8} (hd : IsSign d) :
    (∀ B : Int, B ≤ 94 → ¬ HasRNECollision d B) ∧ (∀ B : Int, 125 ≤ B → HasRNECollision d B) := by
  refine ⟨fun B hB ⟨x, x', hne, hx, hx', h⟩ => hne (box_injective_le_94 hB hd hx hx' h),
    fun B hB => ?_⟩
  obtain ⟨h1, h2, h3, h4, -⟩ := int8_125_rne_collision_rna_recovers hd
  exact ⟨_, _, h1, All.imp (fun a (ha : (a.natAbs : Int) ≤ 125) => by omega) _ h2,
    All.imp (fun a (ha : (a.natAbs : Int) ≤ 125) => by omega) _ h3, h4⟩

/-! ## The smallest endpoint norm without a box -/

/-- `(1026, -1025, 0, ..., 0)`. -/
def xMin : Vec 8 := ofFn 8 (fun j => if j = 0 then 1026 else if j = 1 then -1025 else 0)
/-- `(1027, -1026, 0, ..., 0)`. -/
def xpMin : Vec 8 := ofFn 8 (fun j => if j = 0 then 1027 else if j = 1 then -1026 else 0)

/-- Lower bound: each endpoint of any RNE collision of `H_256` has squared norm at least
`2103301`. -/
theorem collision_endpoint_ge {x x' : Vec 8} (hne : x ≠ x')
    (h : roundRNE_vec 11 (fwht 8 x) = roundRNE_vec 11 (fwht 8 x')) : 2103301 ≤ normSq x := by
  apply Int.le_of_not_gt; intro hc
  have hrow := collision_rows h
  have h1 := collision_norms (c := 4190209) (j := 4) (k := 0) (x := x) (x' := x')
    (fun i _ => row_gap_sq_one (hrow i))
  have h2 := normSq_nonneg (sub x' x)
  have h3 : normSq (sub x' x) ≠ 0 := fun e => hne (eq_of_normSq_sub e).symm
  have h4 := normSq_parity (sub x' x)
  have h5 : sum (sub x' x) % 2 = 0 := by
    have hp : sum (sub x' x) % 2 = 0 ∨ sum (sub x' x) % 2 = 1 := by omega
    rcases hp with hp | hp
    · exact hp
    · have := odd_diff_norm hp h; omega
  have h6 : normSq (sub x' x) = 2 := by omega
  have h7 := collision_norms (c := 4206601) (j := 4) (k := 0) (x := x) (x' := x') (by
    intro i hi
    have a1 := (all_iff_get _ _).1 (fwht_abs_le_l1 8 (sub x' x)) i hi
    have a2 := (all_iff_get _ _).1 (fwht_common_parity 8 (sub x' x)) i hi
    have a3 := l1_le_normSq (sub x' x)
    have a4 := hrow i
    unfold parity at a2
    rw [get_fwht_sub] at a1 a2
    generalize get (fwht 8 x) i = a at *
    generalize get (fwht 8 x') i = b at *
    have a5 : b = a ∨ b = a + 2 ∨ b = a - 2 := by omega
    have big : 2051 ≤ (a.natAbs : Int) → 4206601 ≤ a * a := by
      intro hb
      have := Int.mul_le_mul hb hb (by omega) (by omega)
      rw [natAbs_sq_int] at this
      omega
    rcases a5 with rfl | rfl | rfl
    · have := sq_nonneg b
      rw [Int.sub_self]; omega
    · have := big (by have := roundRNE_gap_two a4; omega)
      rw [show a - (a + 2) = -2 by omega]; omega
    · have := big (by
        have := roundRNE_gap_two (a := a - 2) (by
          rw [show a - 2 + 2 = a by omega]; exact a4.symm)
        omega)
      rw [show a - (a - 2) = 2 by omega]; omega)
  omega

/-- **Exact minimum of the endpoint norm**: for every sign diagonal, each endpoint of a collision
has squared norm at least `2103301`, and the pair `d · (1026, -1025, 0, ...)`,
`d · (1027, -1026, 0, ...)` attains it. -/
theorem unrestricted_min_endpoint_sq_eq_2103301 {d : Vec 8} (hd : IsSign d) :
    (∀ x x' : Vec 8, x ≠ x' →
      roundRNE_vec 11 (signedHad 8 d x) = roundRNE_vec 11 (signedHad 8 d x') →
      2103301 ≤ normSq x ∧ 2103301 ≤ normSq x') ∧
    mul d xMin ≠ mul d xpMin ∧
    roundRNE_vec 11 (signedHad 8 d (mul d xMin)) = roundRNE_vec 11 (signedHad 8 d (mul d xpMin)) ∧
    normSq (mul d xMin) = 2103301 := by
  have hne : xMin ≠ xpMin := by decide +kernel
  refine ⟨fun x x' hx h => ?_, fun h => hne (mul_sign_inj hd h), ?_, ?_⟩
  · have hx' : mul d x ≠ mul d x' := fun e => hx (mul_sign_inj hd e)
    have h1 := collision_endpoint_ge hx' h
    have h2 := collision_endpoint_ge (fun e => hx' e.symm) h.symm
    rw [normSq_mul_sign hd] at h1 h2
    exact ⟨h1, h2⟩
  · rw [signedHad_mul_self hd, signedHad_mul_self hd]
    decide +kernel
  · rw [normSq_mul_sign hd]
    decide +kernel

end S1BMinimax
