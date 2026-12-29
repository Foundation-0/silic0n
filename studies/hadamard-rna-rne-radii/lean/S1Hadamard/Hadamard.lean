import S1Hadamard.DyadicRound

/-
# Inductive Walsh-Hadamard algebra for every `N = 2^m`

`Vec m` is a perfect binary tree with `2^m` integer leaves, i.e. an integer vector of length `2^m`
split recursively into halves.  This matches the Sylvester block form `[[H, H], [H, -H]]`, so all
identities follow by structural induction without index casts.  `Vec.get`, `Vec.ofFn` and
`Vec.ext_get` connect it to ordinary coordinates `0 ≤ i < 2^m`, and `fwht_eq_sylvester` identifies
the fast transform with the explicit `±1` Sylvester matrix.
-/

namespace S1Hadamard

/-- Integer vectors of length `2^m`. -/
inductive Vec : Nat → Type
  | leaf : Int → Vec 0
  | node {m : Nat} : Vec m → Vec m → Vec (m + 1)
deriving DecidableEq

namespace Vec

/-! ## Coordinates -/

/-- Coordinate `i` (junk-free for `i < 2^m`). -/
def get : {m : Nat} → Vec m → Nat → Int
  | _, .leaf a, _ => a
  | _, .node (m := m) u v, i => if i < 2 ^ m then get u i else get v (i - 2 ^ m)

/-- Vector with prescribed coordinates `f 0, ..., f (2^m - 1)`. -/
def ofFn : (m : Nat) → (Nat → Int) → Vec m
  | 0, f => .leaf (f 0)
  | m + 1, f => .node (ofFn m f) (ofFn m (fun i => f (i + 2 ^ m)))

theorem get_ofFn : ∀ (m : Nat) (f : Nat → Int) (i : Nat), i < 2 ^ m → get (ofFn m f) i = f i
  | 0, f, i, h => by
    have : i = 0 := by rw [Nat.pow_zero] at h; omega
    subst this; rfl
  | m + 1, f, i, h => by
    rw [Nat.pow_succ] at h
    unfold ofFn get
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]; exact get_ofFn m f i c
    · rw [ite_eq_right c, get_ofFn m _ _ (by omega)]
      show f (i - 2 ^ m + 2 ^ m) = f i
      rw [Nat.sub_add_cancel (by omega)]

/-- Vectors are determined by their coordinates `i < 2^m`. -/
theorem ext_get : ∀ {m : Nat} (x y : Vec m), (∀ i, i < 2 ^ m → get x i = get y i) → x = y
  | _, .leaf a, .leaf b, h => by
    have := h 0 (by rw [Nat.pow_zero]; omega)
    exact congrArg Vec.leaf this
  | _, .node (m := m) u v, .node u' v', h => by
    have h1 : u = u' := ext_get u u' fun i hi => by
      have := h i (by rw [Nat.pow_succ]; omega)
      unfold get at this
      rw [ite_eq_left hi, ite_eq_left hi] at this
      exact this
    have h2 : v = v' := ext_get v v' fun i hi => by
      have := h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega)
      unfold get at this
      rw [ite_eq_right (by omega), ite_eq_right (by omega), Nat.add_sub_cancel] at this
      exact this
    rw [h1, h2]

/-! ## Pointwise operations -/

def map (f : Int → Int) : {m : Nat} → Vec m → Vec m
  | _, .leaf a => .leaf (f a)
  | _, .node u v => .node (map f u) (map f v)

def zip (f : Int → Int → Int) : {m : Nat} → Vec m → Vec m → Vec m
  | _, .leaf a, .leaf b => .leaf (f a b)
  | _, .node u v, .node u' v' => .node (zip f u u') (zip f v v')

def sum : {m : Nat} → Vec m → Int
  | _, .leaf a => a
  | _, .node u v => sum u + sum v

/-- Constant vector. -/
def const : (m : Nat) → Int → Vec m
  | 0, a => .leaf a
  | m + 1, a => .node (const m a) (const m a)

/-- Every coordinate satisfies `P`. -/
def All (P : Int → Prop) : {m : Nat} → Vec m → Prop
  | _, .leaf a => P a
  | _, .node u v => All P u ∧ All P v

/-- Every pair of corresponding coordinates satisfies `P`. -/
def All2 (P : Int → Int → Prop) : {m : Nat} → Vec m → Vec m → Prop
  | _, .leaf a, .leaf b => P a b
  | _, .node u v, .node u' v' => All2 P u u' ∧ All2 P v v'

abbrev add {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a + b) x y
abbrev sub {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a - b) x y
abbrev mul {m : Nat} (x y : Vec m) : Vec m := zip (fun a b => a * b) x y
abbrev smul {m : Nat} (c : Int) (x : Vec m) : Vec m := map (fun a => c * a) x

/-- Inner product. -/
def dot {m : Nat} (x y : Vec m) : Int := sum (mul x y)
/-- Squared Euclidean norm. -/
def normSq {m : Nat} (x : Vec m) : Int := sum (map (fun a => a * a) x)
/-- Absolute-value sum. -/
def l1 {m : Nat} (x : Vec m) : Int := sum (map (fun a => (a.natAbs : Int)) x)
/-- Parity of the coordinate sum, `0` or `1`. -/
def parity {m : Nat} (x : Vec m) : Int := sum x % 2

theorem all_iff_get (P : Int → Prop) : ∀ {m : Nat} (x : Vec m),
    All P x ↔ ∀ i, i < 2 ^ m → P (get x i)
  | _, .leaf a => ⟨fun h _ _ => h, fun h => h 0 (by rw [Nat.pow_zero]; omega)⟩
  | _, .node (m := m) u v => by
    unfold All
    rw [all_iff_get P u, all_iff_get P v]
    constructor
    · rintro ⟨h1, h2⟩ i hi
      rw [Nat.pow_succ] at hi
      unfold get
      by_cases c : i < 2 ^ m
      · rw [ite_eq_left c]; exact h1 i c
      · rw [ite_eq_right c]; exact h2 _ (by omega)
    · intro h
      constructor
      · intro i hi
        have := h i (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_left hi] at this; exact this
      · intro i hi
        have := h (i + 2 ^ m) (by rw [Nat.pow_succ]; omega)
        unfold get at this
        rw [ite_eq_right (by omega), Nat.add_sub_cancel] at this; exact this

theorem get_map (f : Int → Int) : ∀ {m : Nat} (x : Vec m) (i : Nat), get (map f x) i = f (get x i)
  | _, .leaf a, _ => rfl
  | _, .node (m := m) u v, i => by
    unfold map get
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c]; exact get_map f u i
    · rw [ite_eq_right c, ite_eq_right c]; exact get_map f v _

theorem get_zip (f : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m) (i : Nat),
    get (zip f x y) i = f (get x i) (get y i)
  | _, .leaf a, .leaf b, _ => rfl
  | _, .node (m := m) u v, .node u' v', i => by
    simp only [zip, get]
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c, ite_eq_left c]; exact get_zip f u u' i
    · rw [ite_eq_right c, ite_eq_right c, ite_eq_right c]; exact get_zip f v v' _

theorem All.imp {P Q : Int → Prop} (h : ∀ a, P a → Q a) : ∀ {m : Nat} (x : Vec m), All P x → All Q x
  | _, .leaf a, hx => h a hx
  | _, .node u v, hx => ⟨All.imp h u hx.1, All.imp h v hx.2⟩

theorem All.of_forall {P : Int → Prop} (h : ∀ a, P a) : ∀ {m : Nat} (x : Vec m), All P x
  | _, .leaf a => h a
  | _, .node u v => ⟨All.of_forall h u, All.of_forall h v⟩

theorem map_congr {f g : Int → Int} : ∀ {m : Nat} (x : Vec m), All (fun a => f a = g a) x →
    map f x = map g x
  | _, .leaf a, h => congrArg Vec.leaf h
  | _, .node u v, h => by unfold map; rw [map_congr u h.1, map_congr v h.2]

theorem map_id' {f : Int → Int} (h : ∀ a, f a = a) : ∀ {m : Nat} (x : Vec m), map f x = x
  | _, .leaf a => congrArg Vec.leaf (h a)
  | _, .node u v => by unfold map; rw [map_id' h u, map_id' h v]

theorem map_map (f g : Int → Int) : ∀ {m : Nat} (x : Vec m), map f (map g x) = map (fun a => f (g a)) x
  | _, .leaf _ => rfl
  | _, .node u v => by simp only [map, map_map f g u, map_map f g v]

theorem map_zip (f : Int → Int) (g : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    map f (zip g x y) = zip (fun a b => f (g a b)) x y
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by simp only [map, zip, map_zip f g u u', map_zip f g v v']

theorem zip_map_map (f g : Int → Int) (h : Int → Int → Int) : ∀ {m : Nat} (x : Vec m),
    zip h (map f x) (map g x) = map (fun a => h (f a) (g a)) x
  | _, .leaf _ => rfl
  | _, .node u v => by simp only [map, zip, zip_map_map f g h u, zip_map_map f g h v]

/-- Coordinatewise identities in two variables lift to vectors. -/
theorem zip_congr {f g : Int → Int → Int} (h : ∀ a b, f a b = g a b) : ∀ {m : Nat} (x y : Vec m),
    zip f x y = zip g x y
  | _, .leaf a, .leaf b => congrArg Vec.leaf (h a b)
  | _, .node u v, .node u' v' => by simp only [zip]; rw [zip_congr h u u', zip_congr h v v']

/-! ## Sums -/

theorem sum_const : ∀ (m : Nat) (a : Int), sum (const m a) = 2 ^ m * a
  | 0, a => by rw [Int.pow_zero, Int.one_mul]; rfl
  | m + 1, a => by
    unfold const sum
    rw [sum_const m a, Int.pow_succ, Int.mul_assoc, Int.mul_left_comm]; omega

theorem sum_zip_add (f g : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a b => f a b + g a b) x y) = sum (zip f x y) + sum (zip g x y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_add f g u u', sum_zip_add f g v v']; omega

theorem sum_zip_smul (c : Int) (f : Int → Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a b => c * f a b) x y) = c * sum (zip f x y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_smul c f u u', sum_zip_smul c f v v', Int.mul_add]

theorem sum_zip_left (f : Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun a _ => f a) x y) = sum (map f x)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum, map]
    rw [sum_zip_left f u u', sum_zip_left f v v']

theorem sum_zip_right (f : Int → Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun _ b => f b) x y) = sum (map f y)
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum, map]
    rw [sum_zip_right f u u', sum_zip_right f v v']

theorem sum_zip_const (c : Int) : ∀ {m : Nat} (x y : Vec m),
    sum (zip (fun _ _ => c) x y) = 2 ^ m * c
  | _, .leaf _, .leaf _ => by rw [Int.pow_zero, Int.one_mul]; rfl
  | _, .node u v, .node u' v' => by
    simp only [zip, sum]
    rw [sum_zip_const c u u', sum_zip_const c v v', Int.pow_succ, Int.mul_assoc,
      Int.mul_left_comm]; omega

theorem sum_map_smul (c : Int) (f : Int → Int) : ∀ {m : Nat} (x : Vec m),
    sum (map (fun a => c * f a) x) = c * sum (map f x)
  | _, .leaf _ => rfl
  | _, .node u v => by
    unfold map sum
    rw [sum_map_smul c f u, sum_map_smul c f v, Int.mul_add]

theorem sum_map_add_const (c : Int) (f : Int → Int) : ∀ {m : Nat} (x : Vec m),
    sum (map (fun a => f a + c) x) = sum (map f x) + 2 ^ m * c
  | _, .leaf _ => by rw [Int.pow_zero, Int.one_mul]; rfl
  | _, .node (m := m) u v => by
    unfold map sum
    rw [sum_map_add_const c f u, sum_map_add_const c f v, Int.pow_succ, Int.mul_assoc,
      Int.mul_left_comm]; omega

theorem sum_map_le {f g : Int → Int} : ∀ {m : Nat} (x : Vec m), All (fun a => f a ≤ g a) x →
    sum (map f x) ≤ sum (map g x)
  | _, .leaf _, h => h
  | _, .node u v, h => Int.add_le_add (sum_map_le u h.1) (sum_map_le v h.2)

theorem sum_zip_le {f g : Int → Int → Int} : ∀ {m : Nat} (x y : Vec m),
    All2 (fun a b => f a b ≤ g a b) x y → sum (zip f x y) ≤ sum (zip g x y)
  | _, .leaf _, .leaf _, h => h
  | _, .node u v, .node u' v', h => Int.add_le_add (sum_zip_le u u' h.1) (sum_zip_le v v' h.2)

/-- Combine coordinatewise facts about `x`, about `y`, and equality of images. -/
theorem all2_of {P : Int → Prop} {R : Int → Prop} {f : Int → Int} {S : Int → Int → Prop}
    (h : ∀ a b, P a → R b → f a = f b → S a b) : ∀ {m : Nat} (x y : Vec m),
    All P x → All R y → map f x = map f y → All2 S x y
  | _, .leaf a, .leaf b, hx, hy, e => h a b hx hy (Vec.leaf.inj e)
  | _, .node u v, .node u' v', hx, hy, e => by
    have e' := Vec.node.inj e
    exact ⟨all2_of h u u' hx.1 hy.1 e'.1, all2_of h v v' hx.2 hy.2 e'.2⟩

theorem normSq_nonneg {m : Nat} (x : Vec m) : 0 ≤ normSq x := by
  have := sum_map_le (f := fun _ => (0 : Int) * 0) (g := fun a => a * a) x
    (All.of_forall (fun a => sq_nonneg a) x)
  rw [sum_map_smul 0 (fun _ => 0) x, Int.zero_mul] at this
  exact this

theorem l1_add_le : ∀ {m : Nat} (x y : Vec m), l1 (add x y) ≤ l1 x + l1 y
  | _, .leaf a, .leaf b => by
    show ((a + b).natAbs : Int) ≤ (a.natAbs : Int) + (b.natAbs : Int); omega
  | _, .node u v, .node u' v' => by
    have h1 := l1_add_le u u'
    have h2 := l1_add_le v v'
    unfold l1 at *
    simp only [add, zip, map, sum] at *; omega

theorem l1_sub_le : ∀ {m : Nat} (x y : Vec m), l1 (sub x y) ≤ l1 x + l1 y
  | _, .leaf a, .leaf b => by
    show ((a - b).natAbs : Int) ≤ (a.natAbs : Int) + (b.natAbs : Int); omega
  | _, .node u v, .node u' v' => by
    have h1 := l1_sub_le u u'
    have h2 := l1_sub_le v v'
    unfold l1 at *
    simp only [sub, zip, map, sum] at *; omega

theorem parity_add (x y : Int) : (x - y) % 2 = (x + y) % 2 := by omega

theorem sum_add {m : Nat} (x y : Vec m) : sum (add x y) = sum x + sum y := by
  have h := sum_zip_add (fun a _ => a) (fun _ b => b) x y
  rw [sum_zip_left (fun a => a), sum_zip_right (fun a => a), map_id' (fun _ => rfl),
    map_id' (fun _ => rfl)] at h
  exact h

theorem sum_sub : ∀ {m : Nat} (x y : Vec m), sum (sub x y) = sum x - sum y
  | _, .leaf _, .leaf _ => rfl
  | _, .node u v, .node u' v' => by
    have h1 := sum_sub u u'
    have h2 := sum_sub v v'
    simp only [sub, zip, sum] at *; omega

end Vec

open Vec

/-! ## The transform -/

/-- Fast Walsh-Hadamard transform (Sylvester order, unnormalised). -/
def fwht : (m : Nat) → Vec m → Vec m
  | 0, x => x
  | m + 1, .node u v => .node (fwht m (add u v)) (fwht m (sub u v))

/-- All coordinates of `d` are `±1`. -/
def IsSign {m : Nat} (d : Vec m) : Prop := All (fun a => a = 1 ∨ a = -1) d

/-- `A x` for `A = H_N · diag(d)`. -/
def signedHad (m : Nat) (d x : Vec m) : Vec m := fwht m (mul d x)

/-- `Aᵀ y = diag(d) · H_N y`. -/
def adjoint {m : Nat} (d y : Vec m) : Vec m := mul d (fwht m y)

/-- Row `i` of the Sylvester matrix `[[H, H], [H, -H]]`. -/
def sylvesterRow : (m : Nat) → Nat → Vec m
  | 0, _ => .leaf 1
  | m + 1, i =>
    if i < 2 ^ m then .node (sylvesterRow m i) (sylvesterRow m i)
    else .node (sylvesterRow m (i - 2 ^ m)) (smul (-1) (sylvesterRow m (i - 2 ^ m)))

theorem sylvesterRow_sign : ∀ (m i : Nat), IsSign (sylvesterRow m i)
  | 0, _ => Or.inl rfl
  | m + 1, i => by
    unfold sylvesterRow
    have neg : ∀ {k : Nat} (x : Vec k), IsSign x → IsSign (smul (-1) x) := by
      intro k x
      induction x with
      | leaf a => 
        intro h
        rcases h with h | h
        · subst h; exact Or.inr rfl
        · subst h; exact Or.inl rfl
      | node u v ihu ihv => intro h; exact ⟨ihu h.1, ihv h.2⟩
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c]; exact ⟨sylvesterRow_sign m i, sylvesterRow_sign m i⟩
    · rw [ite_eq_right c]; exact ⟨sylvesterRow_sign m _, neg _ (sylvesterRow_sign m _)⟩

theorem dot_add_right : ∀ {m : Nat} (r x y : Vec m), dot r (add x y) = dot r x + dot r y
  | _, .leaf _, .leaf _, .leaf _ => Int.mul_add _ _ _
  | _, .node r s, .node u v, .node u' v' => by
    have h1 := dot_add_right r u u'
    have h2 := dot_add_right s v v'
    unfold dot at *
    simp only [add, mul, zip, sum] at *; omega

theorem dot_sub_right : ∀ {m : Nat} (r x y : Vec m), dot r (sub x y) = dot r x - dot r y
  | _, .leaf _, .leaf _, .leaf _ => Int.mul_sub _ _ _
  | _, .node r s, .node u v, .node u' v' => by
    have h1 := dot_sub_right r u u'
    have h2 := dot_sub_right s v v'
    unfold dot at *
    simp only [sub, mul, zip, sum] at *; omega

theorem dot_smul_left : ∀ {m : Nat} (c : Int) (x y : Vec m), dot (smul c x) y = c * dot x y
  | _, _, .leaf _, .leaf _ => Int.mul_assoc _ _ _
  | _, c, .node u v, .node u' v' => by
    have h1 := dot_smul_left c u u'
    have h2 := dot_smul_left c v v'
    unfold dot at *
    simp only [smul, map, mul, zip, sum] at *
    rw [h1, h2, Int.mul_add]

theorem dot_comm : ∀ {m : Nat} (x y : Vec m), dot x y = dot y x
  | _, .leaf _, .leaf _ => Int.mul_comm _ _
  | _, .node u v, .node u' v' => by
    have h1 := dot_comm u u'
    have h2 := dot_comm v v'
    unfold dot at *
    simp only [mul, zip, sum] at *; omega

/-- The fast transform is the Sylvester matrix: `(H x)_i = Σ_j H_{ij} x_j`. -/
theorem fwht_eq_sylvester : ∀ (m : Nat) (x : Vec m) (i : Nat),
    get (fwht m x) i = dot (sylvesterRow m i) x
  | 0, .leaf a, _ => by
    show a = 1 * a; rw [Int.one_mul]
  | m + 1, .node u v, i => by
    simp only [fwht, sylvesterRow, Vec.get]
    by_cases c : i < 2 ^ m
    · rw [ite_eq_left c, ite_eq_left c, fwht_eq_sylvester m, dot_add_right]; rfl
    · rw [ite_eq_right c, ite_eq_right c, fwht_eq_sylvester m, dot_sub_right]
      show _ = dot (sylvesterRow m (i - 2 ^ m)) u + dot (smul (-1) (sylvesterRow m (i - 2 ^ m))) v
      rw [dot_smul_left]; omega

/-! ## Linearity -/

theorem fwht_add : ∀ (m : Nat) (x y : Vec m), fwht m (add x y) = add (fwht m x) (fwht m y)
  | 0, _, _ => rfl
  | m + 1, .node u v, .node u' v' => by
    have e1 : add (add u u') (add v v') = add (add u v) (add u' v') := by
      apply ext_get; intro i _; simp only [get_zip]; omega
    have e2 : sub (add u u') (add v v') = add (sub u v) (sub u' v') := by
      apply ext_get; intro i _; simp only [get_zip]; omega
    show Vec.node (fwht m (add (add u u') (add v v'))) (fwht m (sub (add u u') (add v v'))) =
      Vec.node (add (fwht m (add u v)) (fwht m (add u' v')))
        (add (fwht m (sub u v)) (fwht m (sub u' v')))
    rw [e1, e2, fwht_add m (add u v), fwht_add m (sub u v)]

theorem fwht_smul (c : Int) : ∀ (m : Nat) (x : Vec m), fwht m (smul c x) = smul c (fwht m x)
  | 0, _ => rfl
  | m + 1, .node u v => by
    have e1 : add (smul c u) (smul c v) = smul c (add u v) := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_add]
    have e2 : sub (smul c u) (smul c v) = smul c (sub u v) := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_sub]
    show Vec.node (fwht m (add (smul c u) (smul c v))) (fwht m (sub (smul c u) (smul c v))) =
      Vec.node (smul c (fwht m (add u v))) (smul c (fwht m (sub u v)))
    rw [e1, e2, fwht_smul c m, fwht_smul c m]

theorem sub_eq_add_smul {m : Nat} (x y : Vec m) : sub x y = add x (smul (-1) y) := by
  apply ext_get; intro i _; simp only [get_zip, get_map]; omega

theorem fwht_sub (m : Nat) (x y : Vec m) : fwht m (sub x y) = sub (fwht m x) (fwht m y) := by
  rw [sub_eq_add_smul, fwht_add, fwht_smul, ← sub_eq_add_smul]

/-! ## Involution, adjoint, Parseval, common parity -/

/-- **(a) Involution**, vector form: `H (H x) = 2^m x`. -/
theorem hadamard_involution_vec : ∀ (m : Nat) (x : Vec m), fwht m (fwht m x) = smul (2 ^ m) x
  | 0, x => by
    rw [Int.pow_zero]; exact (map_id' (fun a => Int.one_mul a) x).symm
  | m + 1, .node u v => by
    have e1 : add (add u v) (sub u v) = smul 2 u := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; omega
    have e2 : sub (add u v) (sub u v) = smul 2 v := by
      apply ext_get; intro i _; simp only [get_zip, get_map]; omega
    show Vec.node (fwht m (add (fwht m (add u v)) (fwht m (sub u v))))
      (fwht m (sub (fwht m (add u v)) (fwht m (sub u v)))) =
      Vec.node (smul (2 ^ (m + 1)) u) (smul (2 ^ (m + 1)) v)
    have e3 : ∀ w : Vec m, smul (2 ^ m) (smul 2 w) = smul (2 ^ (m + 1)) w := by
      intro w; apply ext_get; intro i _; simp only [get_map]; rw [Int.pow_succ, Int.mul_assoc]
    rw [← fwht_add, ← fwht_sub, e1, e2, hadamard_involution_vec m, hadamard_involution_vec m,
      e3, e3]

/-- **(a) Involution**, coordinate form: `(H (H x))_j = 2^m x_j`. -/
theorem hadamard_involution (m : Nat) (x : Vec m) (j : Nat) :
    get (fwht m (fwht m x)) j = 2 ^ m * get x j := by
  rw [hadamard_involution_vec, get_map]

theorem sign_mul_self {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) : mul d (mul d x) = x := by
  apply ext_get; intro i hi
  simp only [get_zip]
  rcases (all_iff_get _ d).1 hd i hi with h | h <;> rw [h] <;> omega

theorem signedHad_adjoint_vec {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    adjoint d (signedHad m d x) = smul (2 ^ m) x := by
  unfold adjoint signedHad
  rw [hadamard_involution_vec]
  have e : mul d (smul (2 ^ m) (mul d x)) = smul (2 ^ m) (mul d (mul d x)) := by
    apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_left_comm]
  rw [e, sign_mul_self hd]

/-- **(a) Adjoint inversion**: `(Aᵀ A x)_j = 2^m x_j` for every sign diagonal. -/
theorem signedHad_adjoint {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (j : Nat) :
    get (adjoint d (signedHad m d x)) j = 2 ^ m * get x j := by
  rw [signedHad_adjoint_vec hd, get_map]

theorem dot_add_left {m : Nat} (r x y : Vec m) : dot (add x y) r = dot x r + dot y r := by
  rw [dot_comm, dot_add_right, dot_comm r x, dot_comm r y]

theorem dot_sub_left {m : Nat} (r x y : Vec m) : dot (sub x y) r = dot x r - dot y r := by
  rw [dot_comm, dot_sub_right, dot_comm r x, dot_comm r y]

/-- The transform is symmetric. -/
theorem fwht_symm : ∀ (m : Nat) (x y : Vec m), dot (fwht m x) y = dot x (fwht m y)
  | 0, _, _ => rfl
  | m + 1, .node u v, .node u' v' => by
    show dot (fwht m (add u v)) u' + dot (fwht m (sub u v)) v' =
      dot u (fwht m (add u' v')) + dot v (fwht m (sub u' v'))
    rw [fwht_symm m, fwht_symm m, dot_add_left, dot_sub_left, fwht_add, fwht_sub, dot_add_right,
      dot_sub_right]
    omega

/-- `adjoint d` really is the transpose of `signedHad m d`. -/
theorem signedHad_dot_adjoint {m : Nat} (d x y : Vec m) :
    dot (signedHad m d x) y = dot x (adjoint d y) := by
  unfold signedHad adjoint
  rw [fwht_symm]
  unfold dot
  congr 1
  apply ext_get; intro i _; simp only [get_zip]
  rw [Int.mul_comm (get d i), Int.mul_assoc]

theorem normSq_eq_dot : ∀ {m : Nat} (x : Vec m), normSq x = dot x x
  | _, .leaf _ => rfl
  | _, .node u v => by
    have h1 := normSq_eq_dot u
    have h2 := normSq_eq_dot v
    unfold normSq dot at *
    simp only [map, mul, zip, sum] at *; omega

/-- **(b) Parseval**: `Σ_i (A x)_i² = 2^m Σ_j x_j²`. -/
theorem hadamard_parseval {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    normSq (signedHad m d x) = 2 ^ m * normSq x := by
  rw [normSq_eq_dot, signedHad_dot_adjoint, signedHad_adjoint_vec hd, dot_comm, dot_smul_left,
    normSq_eq_dot]

theorem fwht_common_parity : ∀ (m : Nat) (x : Vec m), All (fun a => a % 2 = parity x) (fwht m x)
  | 0, .leaf _ => rfl
  | m + 1, .node u v => by
    have h1 := fwht_common_parity m (add u v)
    have h2 := fwht_common_parity m (sub u v)
    unfold parity at *
    rw [sum_add] at h1
    rw [sum_sub, parity_add] at h2
    exact ⟨h1, h2⟩

theorem parity_sign : ∀ {m : Nat} (d x : Vec m), IsSign d → parity (mul d x) = parity x
  | _, .leaf a, .leaf b, h => by
    show a * b % 2 = b % 2
    rcases h with h | h <;> subst h <;> omega
  | _, .node d d', .node u v, h => by
    have h1 := parity_sign d u h.1
    have h2 := parity_sign d' v h.2
    unfold parity at *
    simp only [mul, zip, sum] at *; omega

/-- **(c) Common parity**, all-coordinates form. -/
theorem hadamard_common_parity_all {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    All (fun a => a % 2 = parity x) (signedHad m d x) := by
  have := fwht_common_parity m (mul d x)
  rw [parity_sign d x hd] at this
  exact this

/-- **(c) Common parity**: `(A x)_i ≡ Σ_j x_j (mod 2)` for every row `i`. -/
theorem hadamard_common_parity {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (i : Nat)
    (hi : i < 2 ^ m) : get (signedHad m d x) i % 2 = sum x % 2 :=
  (all_iff_get _ _).1 (hadamard_common_parity_all hd x) i hi

/-- Every coordinate of `H x` is at most `Σ |x_j|` in magnitude. -/
theorem fwht_abs_le_l1 : ∀ (m : Nat) (x : Vec m), All (fun a => (a.natAbs : Int) ≤ l1 x) (fwht m x)
  | 0, .leaf _ => Int.le_refl _
  | m + 1, .node u v => by
    have h1 := fwht_abs_le_l1 m (add u v)
    have h2 := fwht_abs_le_l1 m (sub u v)
    have k1 := l1_add_le u v
    have k2 := l1_sub_le u v
    have e : l1 (Vec.node u v) = l1 u + l1 v := rfl
    rw [e]
    exact ⟨All.imp (fun a h => Int.le_trans h k1) _ h1, All.imp (fun a h => Int.le_trans h k2) _ h2⟩

theorem adjoint_abs_le_l1 {m : Nat} {d : Vec m} (hd : IsSign d) (y : Vec m) :
    All (fun a => (a.natAbs : Int) ≤ l1 y) (adjoint d y) := by
  rw [all_iff_get]
  intro i hi
  have h := (all_iff_get _ _).1 (fwht_abs_le_l1 m y) i hi
  unfold adjoint
  rw [get_zip]
  rcases (all_iff_get _ d).1 hd i hi with e | e <;> rw [e] <;> omega

theorem adjoint_sub {m : Nat} (d x y : Vec m) :
    adjoint d (sub x y) = sub (adjoint d x) (adjoint d y) := by
  unfold adjoint
  rw [fwht_sub]
  apply ext_get; intro i _; simp only [get_zip]; rw [Int.mul_sub]

theorem adjoint_smul {m : Nat} (c : Int) (d x : Vec m) :
    adjoint d (smul c x) = smul c (adjoint d x) := by
  unfold adjoint
  rw [fwht_smul]
  apply ext_get; intro i _; simp only [get_zip, get_map]; rw [Int.mul_left_comm]

theorem signedHad_sub {m : Nat} (d x y : Vec m) :
    signedHad m d (sub x y) = sub (signedHad m d x) (signedHad m d y) := by
  unfold signedHad
  rw [← fwht_sub]
  congr 1
  apply ext_get; intro i _; simp only [get_zip]; rw [Int.mul_sub]

/-! ## The bent diagonal used on hardware -/

/-- Parity of the inner product of two 2-bit words. -/
def bent4Bit (j : Nat) : Nat := ((j % 2) * (j / 4 % 2) + (j / 2 % 2) * (j / 8 % 2)) % 2

/-- Maiorana-McFarland bent function on the four low index bits,
`d_j = (-1)^⟨j₁j₀, j₃j₂⟩ = (-1)^popcount((j & 3) & ((j >> 2) & 3))`, on 256 coordinates. -/
def d_bent4 : Vec 8 := ofFn 8 (fun j => if bent4Bit j = 0 then 1 else -1)

/-- The arithmetic definition agrees with the bitwise one on all 256 indices. -/
theorem bent4Bit_eq_bitwise : ∀ j : Fin 256,
    bent4Bit j.1 = (((j.1 &&& 3) &&& ((j.1 >>> 2) &&& 3)) % 2 +
      ((j.1 &&& 3) &&& ((j.1 >>> 2) &&& 3)) / 2) % 2 := by decide +kernel

theorem ofFn_all {P : Int → Prop} : ∀ (m : Nat) (f : Nat → Int), (∀ j, P (f j)) → All P (ofFn m f)
  | 0, _, h => h 0
  | m + 1, _, h => ⟨ofFn_all m _ h, ofFn_all m _ (fun _ => h _)⟩

/-- `d_bent4` is a `±1` diagonal. -/
theorem d_bent4_isSign : IsSign d_bent4 := by
  refine ofFn_all 8 _ (fun j => ?_)
  show (if bent4Bit j = 0 then (1 : Int) else -1) = 1 ∨ (if bent4Bit j = 0 then (1 : Int) else -1) = -1
  by_cases c : bent4Bit j = 0
  · rw [ite_eq_left c]; exact Or.inl rfl
  · rw [ite_eq_right c]; exact Or.inr rfl

/-- Coordinate form: every entry of `d_bent4` is `1` or `-1`. -/
theorem d_bent4_sign (j : Nat) (hj : j < 256) : get d_bent4 j = 1 ∨ get d_bent4 j = -1 :=
  (all_iff_get _ _).1 d_bent4_isSign j hj

/-- Bentness of the underlying 16-point function: its Walsh spectrum is flat, `|·| = 4`. -/
theorem bent4_flat_spectrum :
    map (fun a => a * a) (fwht 4 (ofFn 4 (fun j => if bent4Bit j = 0 then 1 else -1)))
      = const 4 16 := by decide +kernel

/-! ## Boundary cases `N = 1` and `N = 2`

The sharp parity-known collisions live on the sphere `‖x‖² = 2^(2t+1) + 1`.  Already for `t = 3`
(`‖x‖² = 129`) that sphere has no integer point in dimension `1` or `2`, while dimension `4`
contains `(0, 1, 8, -8)`.  So the extremal configuration genuinely needs `N ≥ 4`.  The matching
statement for all `t ≥ 3` is `rna_parity_radius_not_sharp_small_N` in `Injectivity.lean`. -/

theorem natAbs_sq (a : Int) : ((a.natAbs * a.natAbs : Nat) : Int) = a * a := by
  rw [Int.natCast_mul]
  rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
  · rw [Int.natAbs_natCast]
  · rw [Int.natAbs_neg, Int.natAbs_natCast, Int.neg_mul_neg]

theorem natAbs_lt_twelve {a : Int} (h : a * a ≤ 129) : a.natAbs < 12 := by
  apply Nat.lt_of_not_le; intro hc
  have := Nat.mul_le_mul hc hc
  have := natAbs_sq a
  omega

/-- `N = 1`: the critical sphere for `t = 3` is empty. -/
theorem critical_sphere_empty_N1 (x : Vec 0) : normSq x ≠ 2 ^ (2 * 3 + 1) + 1 := by
  match x with
  | .leaf a =>
    intro h
    have h' : a * a = 129 := h
    have hb := natAbs_lt_twelve (by omega : a * a ≤ 129)
    have hs := natAbs_sq a
    have fin : ∀ i : Fin 12, i.1 * i.1 ≠ 129 := by decide +kernel
    exact fin ⟨a.natAbs, hb⟩ (show a.natAbs * a.natAbs = 129 by omega)

/-- `N = 2`: the critical sphere for `t = 3` is empty. -/
theorem critical_sphere_empty_N2 (x : Vec 1) : normSq x ≠ 2 ^ (2 * 3 + 1) + 1 := by
  match x with
  | .node (.leaf a) (.leaf b) =>
    intro h
    have h' : a * a + b * b = 129 := h
    have ha := sq_nonneg a
    have hb := sq_nonneg b
    have ha' := natAbs_lt_twelve (by omega : a * a ≤ 129)
    have hb' := natAbs_lt_twelve (by omega : b * b ≤ 129)
    have hsa := natAbs_sq a
    have hsb := natAbs_sq b
    have fin : ∀ i j : Fin 12, i.1 * i.1 + j.1 * j.1 ≠ 129 := by decide +kernel
    exact fin ⟨a.natAbs, ha'⟩ ⟨b.natAbs, hb'⟩
      (show a.natAbs * a.natAbs + b.natAbs * b.natAbs = 129 by omega)

/-- `N = 4`: the critical sphere for `t = 3` is not empty. -/
theorem critical_sphere_nonempty_N4 : ∃ x : Vec 2, normSq x = 2 ^ (2 * 3 + 1) + 1 :=
  ⟨.node (.node (.leaf 0) (.leaf 1)) (.node (.leaf 8) (.leaf (-8))), by decide +kernel⟩

end S1Hadamard
