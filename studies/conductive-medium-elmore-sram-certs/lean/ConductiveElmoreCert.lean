prelude
import Init.Data.Int.Lemmas
import Init.Conv
import Init.RCases
import Init.NotationExtra
import Init.TacticsExtra

/- Small arithmetic basis. Use the computational definition of signed differences
   so that even the order and distributivity proofs need no extra principles. -/
theorem nam (a b c : Nat) : (a+b)*c = a*c+b*c := by
  rw [Nat.mul_comm, Nat.mul_add, Nat.mul_comm c, Nat.mul_comm c]

theorem nma (a b c : Nat) : a*b*c = a*(b*c) := by
  induction c with
  | zero => rfl
  | succ c ih => rw [Nat.mul_succ, ih, Nat.mul_succ b, Nat.mul_add]

theorem nlc (a b c : Nat) : a*(b*c) = b*(a*c) := by
  rw [← nma, Nat.mul_comm a b, nma]

abbrev D := Int.subNatNat

theorem dRight (a : Nat) : D a 0 = Int.ofNat a :=
  Int.subNatNat_of_sub_eq_zero (Nat.zero_sub a)

theorem dLeft (a : Nat) : D 0 a = -Int.ofNat a := by cases a <;> rfl

theorem dStep (a b : Nat) : D (a+1) (b+1) = D a b := by
  unfold D Int.subNatNat
  rw [Nat.succ_sub_succ_eq_sub, Nat.succ_sub_succ_eq_sub]

theorem dShift (a b k : Nat) : D (a+k) (b+k) = D a b := by
  induction k with
  | zero => rfl
  | succ k ih => exact (dStep _ _).trans ih

theorem reducePair (P : Nat → Nat → Prop)
    (l : ∀ n, P 0 n) (r : ∀ n, P n 0)
    (s : ∀ i j, P i j → P (i+1) (j+1)) (a b : Nat) : P a b := by
  induction a generalizing b with
  | zero => exact l b
  | succ a ih =>
    cases b with
    | zero => exact r _
    | succ b => exact s _ _ (ih b)

theorem dAdd (a b c d : Nat) : D a b + D c d = D (a+c) (b+d) := by
  have step (i j k l : Nat) : D (i+1) (j+1) + D k l = D (i+k) (j+l) →
      D (i+1) (j+1) + D k l = D (i+1+k) (j+1+l) := by
    rw [Nat.succ_add, Nat.succ_add j, dStep (i+k)]
    exact id
  induction a, b using reducePair with
  | s a b ih => exact step a b c d (by rw [dStep]; exact ih)
  | l b =>
    induction c, d using reducePair with
    | s c d ih => rw [dStep c d]; exact ih.trans (dStep (0+c) (b+d)).symm
    | l d =>
      rw [dLeft, dLeft, dLeft]
      cases b <;> cases d
      · rfl
      · rename_i n; rw [Nat.zero_add]; exact dLeft (n+1)
      · exact Int.add_zero _
      · rw [Nat.succ_add]; rfl
    | r c =>
      rw [dLeft, dRight, Nat.zero_add]
      cases b
      · exact congrArg Int.ofNat (Nat.zero_add c) |>.trans (dRight c).symm
      · rfl
  | r a =>
    induction c, d using reducePair with
    | s c d ih => rw [dStep c d]; exact ih.trans (dStep (a+c) (0+d)).symm
    | l d =>
      rw [dRight, dLeft, Nat.zero_add]
      cases d
      · exact (Int.add_zero _).trans (dRight a).symm
      · rfl
    | r c => rw [dRight, dRight, dRight]; rfl

theorem diffCongr {a b c d : Nat} (h : a = c) (k : b = d) : D a b = D c d := by
  rw [h, k]

theorem dMul (a b c d : Nat) :
    D a b * D c d = D (a*c+b*d) (a*d+b*c) := by
  induction a, b using reducePair with
  | s a b ih =>
    rw [dStep, ih, Nat.succ_mul, Nat.succ_mul, Nat.succ_mul, Nat.succ_mul]
    refine (dShift _ _ (c+d)).symm.trans ?_
    apply diffCongr <;> (
      conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.zero_add, Nat.add_zero]
      conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.zero_add, Nat.add_zero]
      )
  | l b =>
    induction c, d using reducePair with
    | s c d ih =>
      rw [dStep c d, ih, Nat.zero_mul, Nat.zero_mul, Nat.zero_mul, Nat.zero_mul,
          Nat.mul_succ, Nat.mul_succ, ← Nat.add_assoc, ← Nat.add_assoc]
      exact (dShift _ _ b).symm
    | l d =>
      rw [Nat.zero_mul, Nat.zero_mul, Nat.zero_add, Nat.zero_add, Nat.mul_zero, dLeft, dLeft, dRight]
      cases b <;> cases d
      · rfl
      · rename_i n; change Int.negOfNat (0*(n+1)) = Int.ofNat (0*(n+1)); rw [Nat.zero_mul]; rfl
      · rfl
      · rfl
    | r c =>
      rw [Nat.zero_mul, Nat.zero_mul, Nat.zero_add, Nat.zero_add, Nat.mul_zero, dLeft, dRight, dLeft]
      cases b
      · change Int.ofNat (0*c) = -Int.ofNat (0*c); rw [Nat.zero_mul]; rfl
      · rfl
  | r a =>
    rw [Nat.zero_mul, Nat.zero_mul, Nat.add_zero, Nat.add_zero, dRight]
    induction c, d using reducePair with
    | s c d ih => rw [dStep, ih, Nat.mul_succ, Nat.mul_succ, dShift]
    | l d =>
      rw [Nat.mul_zero, dLeft, dLeft]
      cases d <;> rfl
    | r c => rw [Nat.mul_zero, dRight, dRight]; rfl

theorem asDiff (x : Int) : ∃ a b, x = D a b := by
  cases x with
  | ofNat n => exact ⟨n, 0, (dRight _).symm⟩
  | negSucc n => exact ⟨0, n+1, (dLeft (n+1)).symm⟩

theorem acm (x y : Int) : x+y = y+x := by
  obtain ⟨a,b,rfl⟩ := asDiff x
  obtain ⟨c,d,rfl⟩ := asDiff y
  rw [dAdd, dAdd, Nat.add_comm a, Nat.add_comm b]

theorem aas (x y z : Int) : x+y+z = x+(y+z) := by
  obtain ⟨a,b,rfl⟩ := asDiff x
  obtain ⟨c,d,rfl⟩ := asDiff y
  obtain ⟨e,f,rfl⟩ := asDiff z
  rw [dAdd, dAdd, dAdd, dAdd, Nat.add_assoc, Nat.add_assoc b]

theorem alc (x y z : Int) : x+(y+z) = y+(x+z) := by
  rw [← aas, acm x, aas]

theorem za (x : Int) : 0+x = x := (acm _ _).trans (Int.add_zero _)

theorem mcm (x y : Int) : x*y = y*x := by
  obtain ⟨a,b,rfl⟩ := asDiff x
  obtain ⟨c,d,rfl⟩ := asDiff y
  rw [dMul, dMul, Nat.mul_comm a, Nat.mul_comm b, Nat.mul_comm a, Nat.mul_comm b,
      Nat.add_comm (d*a)]

theorem mz (x : Int) : 0*x = 0 := (mcm _ _).trans (Int.mul_zero _)

theorem mas (x y z : Int) : x*y*z = x*(y*z) := by
  obtain ⟨a,b,rfl⟩ := asDiff x
  obtain ⟨c,d,rfl⟩ := asDiff y
  obtain ⟨e,f,rfl⟩ := asDiff z
  rw [dMul, dMul, dMul, dMul]
  apply diffCongr <;> (
    conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    )

theorem mlc (x y z : Int) : x*(y*z) = y*(x*z) := by
  rw [← mas, mcm x, mas]

theorem mad (x y z : Int) : x*(y+z) = x*y+x*z := by
  obtain ⟨a,b,rfl⟩ := asDiff x
  obtain ⟨c,d,rfl⟩ := asDiff y
  obtain ⟨e,f,rfl⟩ := asDiff z
  rw [dAdd, dMul, dMul, dMul, dAdd]
  apply diffCongr <;> (
    conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    )

theorem amd (x y z : Int) : (x+y)*z = x*z+y*z := by
  rw [mcm, mad, mcm z, mcm z]

theorem inv (x : Int) : x + -x = 0 := by
  have h (n : Nat) : D n n = 0 := by
    have e := dShift 0 0 n
    rw [Nat.zero_add] at e
    exact e
  cases x with
  | ofNat n => cases n with
    | zero => rfl
    | succ n => exact h (n+1)
  | negSucc n => exact h (n+1)

theorem cancel (x y z : Int) (h : x+z = y+z) : x = y := by
  have e := congrArg (· + -z) h
  rw [aas, aas, inv, Int.add_zero, Int.add_zero] at e
  exact e

theorem sd (x y : Int) : x-y+y = x := by
  rw [Int.sub_eq_add_neg, aas, acm (-y), inv, Int.add_zero]

theorem subZero (x : Int) : x-0 = x := Int.add_zero x

theorem diffZero (x y : Int) : x-y = 0 ↔ x = y := by
  constructor
  · intro h
    have e := sd x y
    rw [h, za] at e
    exact e.symm
  · intro h; rw [h]; exact inv y

theorem toSub (x y a : Int) (h : x+y = a) : x = a-y := by
  apply cancel _ _ y
  rw [sd, h]

theorem subAdd (x y a b : Int) : (x-y)+(a-b) = (x+a)-(y+b) := by
  apply toSub
  rw [aas, alc (a-b), ← aas, sd, sd]

theorem mulSub (x y z : Int) : x*(y-z) = x*y-x*z := by
  apply toSub
  rw [← mad, sd]

theorem subMul (x y z : Int) : (x-y)*z = x*z-y*z := by
  apply toSub
  rw [← amd, sd]

theorem subDiff (x y a b : Int) : (x-y)-(a-b) = (x+b)-(y+a) := by
  symm
  apply toSub
  rw [subAdd]
  apply cancel _ _ (y+a+b)
  rw [sd, aas y, ← aas (x-y), sd, aas x b a, acm b a]

theorem prodDiff (x y a b : Int) : (x-y)*(a-b) = (x*a+y*b)-(x*b+y*a) := by
  rw [mulSub, subMul, subMul, subDiff, acm (y*a)]

theorem diffEq (x y a b : Int) (h : x+b = a+y) : x-y = a-b := by
  apply toSub
  apply cancel _ _ y
  rw [aas, acm b, ← aas, sd, h]

theorem twoMul (x : Int) : 2*x = x+x := by
  have one : x*1 = x := by
    cases x with
    | ofNat n => exact congrArg Int.ofNat (Nat.mul_one n)
    | negSucc n => exact congrArg Int.negOfNat (Nat.mul_one (n+1))
  rw [mcm, show (2:Int) = 1+1 from rfl, mad, one]

theorem nonneg (x : Int) : 0 ≤ x ↔ Int.NonNeg x := by
  change Int.NonNeg (x-0) ↔ _
  rw [subZero]

theorem plusNN {x y : Int} (hx : 0 ≤ x) (hy : 0 ≤ y) : 0 ≤ x+y := by
  apply (nonneg _).mpr
  cases (nonneg _).mp hx with
  | mk i => cases (nonneg _).mp hy with
    | mk j => exact Int.NonNeg.mk (i+j)

theorem timesNN {x y : Int} (hx : 0 ≤ x) (hy : 0 ≤ y) : 0 ≤ x*y := by
  apply (nonneg _).mpr
  cases (nonneg _).mp hx with
  | mk i => cases (nonneg _).mp hy with
    | mk j => exact Int.NonNeg.mk (i*j)

theorem sqNN (x : Int) : 0 ≤ x*x := by
  apply (nonneg _).mpr
  cases x with
  | ofNat n => exact Int.NonNeg.mk (n*n)
  | negSucc n => exact Int.NonNeg.mk ((n+1)*(n+1))

theorem plusLe (x : Int) {y : Int} (h : 0 ≤ y) : x ≤ x+y := by
  change Int.NonNeg (x+y-x)
  rw [acm, Int.sub_eq_add_neg, aas, inv, Int.add_zero]
  exact (nonneg _).mp h

theorem posForm {x : Int} (h : 0 < x) : ∃ n : Nat, x = Int.ofNat (n+1) := by
  have e : Int.NonNeg (x-1) := h
  have f := sd x 1
  generalize (x-1) = z at e f
  cases e with
  | mk n => exact ⟨n, f.symm⟩

theorem natPos {n : Nat} (h : 0 < n) : 0 < Int.ofNat n := by
  obtain ⟨k,hk⟩ := Nat.le.dest h
  change 1+k = n at hk
  rw [Nat.add_comm] at hk
  rw [← hk]
  change Int.NonNeg (Int.ofNat k + 1 - 1)
  rw [Int.sub_eq_add_neg, aas, inv, Int.add_zero]
  exact Int.NonNeg.mk _

theorem posNN {x : Int} (h : 0 < x) : 0 ≤ x := by
  obtain ⟨n,rfl⟩ := posForm h
  exact (nonneg _).mpr (.mk _)

theorem posNe {x : Int} (h : 0 < x) : x ≠ 0 := by
  obtain ⟨n,rfl⟩ := posForm h
  intro e
  exact Nat.noConfusion (Int.ofNat.inj e)

theorem timesPos {x y : Int} (hx : 0 < x) (hy : 0 < y) : 0 < x*y := by
  obtain ⟨i,rfl⟩ := posForm hx
  obtain ⟨j,rfl⟩ := posForm hy
  exact natPos (Nat.mul_pos (Nat.succ_pos i) (Nat.succ_pos j))

theorem sqPos {x : Int} (h : x ≠ 0) : 0 < x*x := by
  cases x with
  | ofNat n => cases n with
    | zero => exact False.elim (h rfl)
    | succ n => exact timesPos (natPos (Nat.succ_pos n)) (natPos (Nat.succ_pos n))
  | negSucc n => exact natPos (Nat.mul_pos (Nat.succ_pos n) (Nat.succ_pos n))

theorem plusPos {x y : Int} (hx : 0 < x) (hy : 0 ≤ y) : 0 < x+y := by
  obtain ⟨i,rfl⟩ := posForm hx
  cases (nonneg _).mp hy with
  | mk n => exact natPos (Nat.lt_of_lt_of_le (Nat.succ_pos i) (Nat.le_add_right _ n))

theorem plusLt (x : Int) {y : Int} (h : 0 < y) : x < x+y := by
  obtain ⟨i,rfl⟩ := posForm h
  change x+1 ≤ x+(Int.ofNat i + 1)
  rw [acm (Int.ofNat i), ← aas]
  exact plusLe _ ((nonneg _).mpr (.mk _))

/- Finite networks. Vertices are numbered below n. Parallel edges and
   repeated endpoints are allowed. Each physical edge is listed once. -/
structure Edge where
  i : Nat
  j : Nat
  g : Int

abbrev Field := Nat → Int

def esum (f : Edge → Int) : List Edge → Int
  | [] => 0
  | e::es => f e + esum f es

def dropV (v : Field) (e : Edge) := v e.i - v e.j
def flow (v : Field) (e : Edge) := e.g * dropV v e
def power (es : List Edge) (v : Field) := esum (fun e => flow v e * dropV v e) es
def mixed (es : List Edge) (v h : Field) := esum (fun e => flow v e * dropV h e) es
def bump (i : Nat) (x : Int) : Field := fun j => if j = i then x else 0
def net (es : List Edge) (v : Field) : Field := fun j =>
  esum (fun e => bump e.i (flow v e) j - bump e.j (flow v e) j) es

def dot (h f : Field) : Nat → Int
  | 0 => 0
  | n+1 => dot h f n + h n * f n

theorem dotZero (h f : Field) (n : Nat) (hf : ∀ i, i < n → h i * f i = 0) :
    dot h f n = 0 := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change dot h f n + h n * f n = 0
    rw [hf n (Nat.lt_succ_self _), Int.add_zero]
    exact ih fun i hi => hf i (Nat.lt_succ_of_lt hi)

theorem dotAdd (h f g : Field) (n : Nat) :
    dot h (fun i => f i + g i) n = dot h f n + dot h g n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change dot h _ n + h n * (f n + g n) =
      (dot h f n + h n * f n) + (dot h g n + h n * g n)
    rw [ih, mad]
    conv => lhs; simp only [acm, alc, aas, za, Int.add_zero]
    conv => rhs; simp only [acm, alc, aas, za, Int.add_zero]

theorem dotSub (h f g : Field) (n : Nat) :
    dot h (fun i => f i - g i) n = dot h f n - dot h g n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change dot h _ n + h n * (f n - g n) =
      (dot h f n + h n * f n) - (dot h g n + h n * g n)
    rw [ih, mulSub, subAdd]

theorem dotBump (h : Field) (x : Int) (i n : Nat) (hi : i < n) :
    dot h (bump i x) n = h i * x := by
  induction n with
  | zero => exact False.elim (Nat.not_lt_zero _ hi)
  | succ n ih =>
    change dot h (bump i x) n + h n * (if n = i then x else 0) = _
    cases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hi) with
    | inl hlt => rw [ite_eq_right (Ne.symm (Nat.ne_of_lt hlt)), Int.mul_zero, Int.add_zero, ih hlt]
    | inr he =>
      subst i
      rw [ite_eq_left rfl, dotZero, za]
      intro j hj
      unfold bump
      rw [ite_eq_right (Nat.ne_of_lt hj), Int.mul_zero]

def inside (es : List Edge) (n : Nat) :=
  ∀ e, e ∈ es → e.i < n ∧ e.j < n

def conductive (es : List Edge) := ∀ e, e ∈ es → 0 < e.g

theorem green (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n) :
    dot h (net es v) n = mixed es v h := by
  induction es with
  | nil => exact dotZero h _ n fun i _ => Int.mul_zero (h i)
  | cons e es ih =>
    have p := ok e (.head _)
    change dot h (fun j => (bump e.i (flow v e) j - bump e.j (flow v e) j) + net es v j) n =
      flow v e * (h e.i - h e.j) + mixed es v h
    rw [dotAdd, dotSub, dotBump _ _ _ _ p.1, dotBump _ _ _ _ p.2,
        ih (fun f hf => ok f (.tail _ hf)), ← subMul, mcm]

theorem orthogonal (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n)
    (bc : ∀ i, i < n → h i = 0 ∨ net es v i = 0) : mixed es v h = 0 := by
  rw [← green es n v h ok]
  apply dotZero
  intro i hi
  cases bc i hi with
  | inl e => rw [e, mz]
  | inr e => rw [e, Int.mul_zero]

theorem crossZero (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n)
    (bc : ∀ i, i < n → h i = 0 ∨ net es v i = 0) : 2 * mixed es v h = 0 := by
  rw [orthogonal es n v h ok bc, Int.mul_zero]

theorem powerNN (es : List Edge) (v : Field) (pos : conductive es) : 0 ≤ power es v := by
  induction es with
  | nil => exact (nonneg _).mpr (.mk 0)
  | cons e es ih =>
    change e.g * dropV v e * dropV v e + power es v ≥ 0
    rw [mas]
    exact plusNN (timesNN (posNN (pos e (.head _))) (sqNN _))
      (ih (fun f hf => pos f (.tail _ hf)))

theorem powerPos (es : List Edge) (v : Field) (pos : conductive es)
    (e : Edge) (mem : e ∈ es) (jump : v e.i ≠ v e.j) : 0 < power es v := by
  induction es with
  | nil => cases mem
  | cons f es ih =>
    have tail : conductive es := fun a ha => pos a (.tail _ ha)
    change 0 < f.g * dropV v f * dropV v f + power es v
    rw [mas]
    cases mem with
    | head =>
      exact plusPos (timesPos (pos _ (.head _)) (sqPos (fun eq => jump ((diffZero _ _).mp eq))))
        (powerNN es v tail)
    | tail _ he =>
      rw [acm]
      exact plusPos (ih tail he) (timesNN (posNN (pos _ (.head _))) (sqNN _))

def shift (v h : Field) : Field := fun i => v i + h i

theorem polarization (es : List Edge) (v h : Field) :
    power es (shift v h) = power es v + power es h + 2 * mixed es v h := by
  induction es with
  | nil => rfl
  | cons e es ih =>
    have de : dropV (shift v h) e = dropV v e + dropV h e := (subAdd _ _ _ _).symm
    change e.g * dropV (shift v h) e * dropV (shift v h) e + power es (shift v h) =
      e.g * dropV v e * dropV v e + power es v +
      (e.g * dropV h e * dropV h e + power es h) +
      2 * (e.g * dropV v e * dropV h e + mixed es v h)
    rw [de, ih, twoMul, twoMul]
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem thomson (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n)
    (bc : ∀ i, i < n → h i = 0 ∨ net es v i = 0) :
    power es (shift v h) = power es v + power es h := by
  rw [polarization, crossZero es n v h ok bc, Int.add_zero]

theorem minimumPower (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n)
    (pos : conductive es) (bc : ∀ i, i < n → h i = 0 ∨ net es v i = 0) :
    power es v ≤ power es (shift v h) := by
  rw [thomson es n v h ok bc]
  exact plusLe _ (powerNN es h pos)

theorem strictMinimum (es : List Edge) (n : Nat) (v h : Field) (ok : inside es n)
    (pos : conductive es) (bc : ∀ i, i < n → h i = 0 ∨ net es v i = 0)
    (e : Edge) (mem : e ∈ es) (jump : h e.i ≠ h e.j) :
    power es v < power es (shift v h) := by
  rw [thomson es n v h ok bc]
  exact plusLt _ (powerPos es h pos e mem jump)

/- Two series arms and a three-terminal star. x,y,z are center-to-terminal
   voltage drops. The common perturbation changes the center only. -/
def joule (g x : Int) := g*x*x
def series (a b x y : Int) := joule a x + joule b y
def star (a b c x y z : Int) := series a b x y + joule c z

theorem seriesSplit (a b x y h : Int) :
    series a b (x+h) (y+h) = series a b x y + series a b h h + 2*(a*x+b*y)*h := by
  unfold series joule
  rw [twoMul]
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem seriesThomson (a b x y h : Int) (bal : a*x+b*y = 0) :
    series a b (x+h) (y+h) = series a b x y + series a b h h := by
  rw [seriesSplit, bal, Int.mul_zero, mz, Int.add_zero]

theorem seriesEffective (a b u : Int) :
    a*((a+b)*u-a*u) = a*b*u := by
  rw [amd, acm (a*u), Int.sub_eq_add_neg, aas, inv, Int.add_zero, mas]

theorem seriesBalance (a b u : Int) :
    a*((a+b)*u-a*u) = b*(a*u) := by
  rw [seriesEffective, mcm a b, mas]

theorem starThomson (a b c x y z h : Int) (bal : a*x+b*y+c*z = 0) :
    star a b c (x+h) (y+h) (z+h) = star a b c x y z + star a b c h h h := by
  have e : star a b c (x+h) (y+h) (z+h) =
      star a b c x y z + star a b c h h h + 2*(a*x+b*y+c*z)*h := by
    unfold star series joule
    rw [twoMul]
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  rw [e, bal, Int.mul_zero, mz, Int.add_zero]

-- Dividing by a+b+c gives each terminal current. Permute the three arms.
theorem starDeltaCurrent (a b c x y z u : Int)
    (center : (a+b+c)*u = a*x+b*y+c*z) :
    (a+b+c)*(a*(x-u)) = a*b*(x-y)+a*c*(x-z) := by
  rw [mcm _ (a*_ ), mas, mcm (x-u), mulSub, center, mulSub, mulSub, mulSub, subAdd]
  apply diffEq
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem sqDiff (x y : Int) : (x-y)*(x-y) = (x*x+y*y)-(x*y+y*x) :=
  prodDiff _ _ _ _

-- Weighted variance with the balanced center at the origin.
set_option maxHeartbeats 800000 in
theorem starDeltaPower (a b c x y z : Int) (bal : a*x+b*y+c*z = 0) :
    (a+b+c)*star a b c x y z =
      joule (a*b) (x-y) + joule (a*c) (x-z) + joule (b*c) (y-z) := by
  have j (g p q : Int) : joule g (p-q) = g*(p*p+q*q)-g*(p*q+q*p) := by
    unfold joule
    rw [mas, sqDiff, mulSub]
  rw [j, j, j, subAdd, subAdd]
  apply toSub
  have e : (a*x+b*y+c*z)*(a*x+b*y+c*z) = 0 := by rw [bal, mz]
  conv => rhs; rw [← Int.add_zero (_+_), ← e]
  unfold star series joule
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

/- Bridge arms a,b (left) and c,d (right), shunt t. Unit drive is
   multiplied by det; X and Y below are the scaled interior potentials. -/
def det (a b c d t : Int) := (a+b)*(c+d) + t*(a+b+c+d)
def leftV (a c d t : Int) := a*(c+d)+t*(a+c)
def rightV (a b c t : Int) := c*(a+b)+t*(a+c)

theorem detPositive (a b c d t : Int) (ha : 0<a) (hb : 0<b) (hc : 0<c)
    (hd : 0<d) (ht : 0<t) : 0 < det a b c d t := by
  have ab := plusPos ha (posNN hb)
  exact plusPos (timesPos ab (plusPos hc (posNN hd)))
    (timesNN (posNN ht) (plusNN (plusNN (posNN ab) (posNN hc)) (posNN hd)))

theorem bridgeLeft (a b c d t : Int) :
    (a+b+t)*leftV a c d t = a*det a b c d t + t*rightV a b c t := by
  unfold det leftV rightV
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem bridgeRight (a b c d t : Int) :
    (c+d+t)*rightV a b c t = c*det a b c d t + t*leftV a c d t := by
  unfold det leftV rightV
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem bridgeDrop (a b c d t : Int) :
    leftV a c d t - rightV a b c t = a*d-b*c := by
  unfold leftV rightV
  apply diffEq
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem bridgeBalance (a b c d t : Int) :
    a*d = b*c ↔ leftV a c d t - rightV a b c t = 0 := by
  rw [bridgeDrop]
  exact (diffZero _ _).symm

theorem shuntZero (a b c d t : Int) (ht : 0<t) :
    t*(leftV a c d t - rightV a b c t) = 0 ↔ a*d = b*c := by
  refine Iff.trans ?_ (bridgeBalance a b c d t).symm
  change _ ↔ leftV a c d t - rightV a b c t = 0
  generalize leftV a c d t - rightV a b c t = x
  constructor
  · intro e
    cases decEq x 0 with
    | isTrue h => exact h
    | isFalse h =>
      have p := posNe (timesPos ht (sqPos h))
      rw [← mas, e, mz] at p
      exact False.elim (p rfl)
  · intro e; rw [e, Int.mul_zero]

-- Current supplied at the low terminal, hence the numerator of G_eff.
theorem bridgeEffective (a b c d t : Int) :
    a*(det a b c d t-leftV a c d t)+c*(det a b c d t-rightV a b c t) =
    b*leftV a c d t+d*rightV a b c t := by
  rw [mulSub, mulSub, subAdd]
  symm
  apply toSub
  unfold det leftV rightV
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

-- x,y and z,w are outward arm drops, q is the left-to-right drop.
def bridge (a b c d t x y z w q : Int) :=
  series a b x y + series c d z w + joule t q

theorem bridgeThomson (a b c d t x y z w q h k : Int)
    (l : a*x+b*y+t*q = 0) (r : c*z+d*w = t*q) :
    bridge a b c d t (x+h) (y+h) (z+k) (w+k) (q+(h-k)) =
    bridge a b c d t x y z w q + bridge a b c d t h h k k (h-k) := by
  have j : joule t (q+(h-k)) = joule t q + joule t (h-k) + 2*(t*q)*(h-k) := by
    unfold joule
    rw [twoMul]
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  have cross : 2*(a*x+b*y)*h + 2*(c*z+d*w)*k + 2*(t*q)*(h-k) = 0 := by
    rw [r, mulSub, aas, acm (2*(t*q)*k), sd, ← amd, ← mad, l, Int.mul_zero, mz]
  unfold bridge
  rw [seriesSplit, seriesSplit, j]
  conv => rhs; rw [← Int.add_zero (_+_), ← cross]
  conv => lhs; simp only [acm, alc, aas, za, Int.add_zero]
  conv => rhs; simp only [acm, alc, aas, za, Int.add_zero]

-- The negative control uses n = 2^27, written here as k+1.
theorem nearBalance (k : Nat) : (k+1)*(k+1) = k*(k+2)+1 := by
  rw [Nat.succ_mul, Nat.mul_succ k (k+1), Nat.add_assoc]

/- Elmore sums and the segmented quadratic wire model. -/
def triSum : Nat → Nat
  | 0 => 0
  | n+1 => triSum n + (n+1)

theorem triangular (n : Nat) : 2 * triSum n = n*(n+1) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change 2 * (triSum n + (n+1)) = (n+1)*(n+1+1)
    rw [Nat.mul_add, ih, ← nam, Nat.add_assoc n 1 1, Nat.mul_comm (n+1)]

theorem elmore (r c n : Nat) : 2*(r*c*triSum n) = r*c*n*(n+1) := by
  rw [nlc, triangular, nma (r*c)]

theorem squareGap (x y : Int) :
    (x+y)*(x+y) = 4*x*y + (x-y)*(x-y) := by
  rw [sqDiff, show (4:Int) = 2+2 from rfl, amd 2 2, twoMul]
  have e (a b c : Int) : a+(b-c) = a+b-c := by
    apply toSub
    rw [aas, sd]
  rw [e]
  apply toSub
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

theorem repeaterBound (A B m : Int) :
    4*m*m*A*B ≤ (A+m*m*B)*(A+m*m*B) := by
  have h : 4*m*m*A*B = 4*A*(m*m*B) := by
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  rw [squareGap, h]
  exact plusLe _ (sqNN _)

theorem repeaterTight (A B m : Int) :
    (A+m*m*B)*(A+m*m*B) = 4*m*m*A*B ↔ A = m*m*B := by
  have h : 4*m*m*A*B = 4*A*(m*m*B) := by
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  rw [squareGap, h]
  constructor
  · intro e
    have z := cancel _ 0 (4*A*(m*m*B)) ((acm _ _).trans (e.trans (za _).symm))
    cases decEq A (m*m*B) with
    | isTrue ha => exact ha
    | isFalse ha => exact False.elim (posNe (sqPos (fun u => ha ((diffZero _ _).mp u))) z)
  · intro e
    rw [(diffZero _ _).mpr e, mz, Int.add_zero]

theorem linearLower (a b n m : Int) :
    m*m*(4*a*b)*(n*n) ≤ (a*n*n+m*m*b)*(a*n*n+m*m*b) := by
  have h : m*m*(4*a*b)*(n*n) = 4*m*m*(a*n*n)*b := by
    conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
    conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  rw [h]
  exact repeaterBound _ _ _

theorem linearWitness (a b n : Int) :
    a*n*n+n*n*b = n*((a+b)*n) := by
  conv => lhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]
  conv => rhs; simp only [acm, alc, aas, mcm, mlc, mas, amd, mad, za, Int.add_zero, mz, Int.mul_zero]

-- Compare against bare A. Costs are multiplied by the positive segment count.
def beatsBare (A B m : Nat) := A+m*m*B < m*A

theorem twoWins (A B : Nat) : beatsBare A B 2 ↔ 4*B < A := by
  change A+4*B < 2*A ↔ _
  rw [Nat.succ_mul 1 A, Nat.one_mul]
  constructor
  · intro e
    cases Nat.lt_or_ge (4*B) A with
    | inl h => exact h
    | inr h => exact False.elim (Nat.not_le_of_lt e (Nat.add_le_add_left h A))
  · intro e; exact Nat.add_lt_add_left e A

theorem crossover (A B : Nat) : (∃ k, beatsBare A B (k+2)) ↔ 4*B < A := by
  constructor
  · intro e
    obtain ⟨k,h⟩ := e
    cases Nat.lt_or_ge (4*B) A with
    | inl p => exact p
    | inr p =>
      have sq : (k+2)*(k+2)*B = (k+1)*(4*B)+k*k*B := by
        rw [show (2:Nat) = 1+1 from rfl, show (4:Nat) = (1+1)+(1+1) from rfl]
        conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
        conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
      apply False.elim
      apply Nat.not_le_of_lt h
      rw [sq, Nat.succ_mul (k+1), Nat.add_comm _ A]
      exact Nat.add_le_add_left (Nat.le_trans (Nat.mul_le_mul_left _ p)
        (Nat.le_add_right _ _)) _
  · intro h; exact ⟨0, (twoWins A B).mpr h⟩

theorem crossoverLength (a n b : Nat) :
    (∃ k, beatsBare (a*n*n) b (k+2)) ↔ 4*b < a*n*n := crossover _ _

theorem drivenTwo (A B : Nat) : A+2*2*B < 2*(A+B) ↔ 2*B < A := by
  have h : A+2*2*B = (A+2*B)+2*B := by
    rw [Nat.add_assoc, ← nam, show 2*2 = 2+2 from rfl]
  have j : 2*(A+B) = (A+2*B)+A := by
    rw [Nat.mul_add, Nat.succ_mul 1 A, Nat.one_mul, Nat.add_assoc,
        Nat.add_comm A (2*B), ← Nat.add_assoc, Nat.add_comm (2*B) A]
  rw [h, j]
  constructor
  · intro e
    cases Nat.lt_or_ge (2*B) A with
    | inl p => exact p
    | inr p => exact False.elim (Nat.not_le_of_lt e (Nat.add_le_add_left p _))
  · intro p; exact Nat.add_lt_add_left p _

-- For j = m+k, compare the two cleared costs after removing a common term.
theorem splitCosts (A B m j k : Nat) (h : m+k = j) :
    j*(A+m*m*B) = (m*A+j*m*m*B)+k*A ∧
    m*(A+j*j*B) = (m*A+j*m*m*B)+k*(m*j*B) := by
  constructor
  · rw [Nat.mul_add, ← h, nam]
    conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
  · rw [Nat.mul_add]
    have e : m*(j*j*B) = j*m*m*B+k*(m*j*B) := by
      calc
        m*(j*j*B) = j*(m*j*B) := by rw [nma j j, nlc m, nma m j]
        _ = (m+k)*(m*j*B) := by rw [h]
        _ = j*m*m*B+k*(m*j*B) := by
          rw [nam]
          conv => lhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
          conv => rhs; simp only [Nat.add_comm, Nat.add_left_comm, Nat.add_assoc, Nat.mul_comm, nlc, nma, Nat.mul_add, nam, Nat.zero_add, Nat.add_zero, Nat.mul_zero, Nat.zero_mul]
    rw [e, Nat.add_assoc]

-- Both neighbor comparisons together certify a global minimum, including ties.
theorem optimalSegments (A B i j : Nat)
    (low : i*(i+1)*B ≤ A) (high : A ≤ (i+1)*(i+2)*B) :
    j*(A+(i+1)*(i+1)*B) ≤ (i+1)*(A+j*j*B) := by
  cases Nat.lt_trichotomy j (i+1) with
  | inl lt =>
    obtain ⟨k,h⟩ := Nat.le.dest (Nat.le_of_lt lt)
    have e := splitCosts A B j (i+1) k h
    rw [e.1, e.2]
    have p := Nat.mul_le_mul_right B (Nat.mul_le_mul_right (i+1) (Nat.le_of_lt_succ lt))
    exact Nat.add_le_add_left (Nat.mul_le_mul_left k (Nat.le_trans p low)) _
  | inr rest =>
    cases rest with
    | inl eq => rw [eq]; exact Nat.le_refl _
    | inr lt =>
      obtain ⟨k,h⟩ := Nat.le.dest (Nat.le_of_lt lt)
      have e := splitCosts A B (i+1) j k h
      rw [e.1, e.2]
      have p := Nat.mul_le_mul_right B (Nat.mul_le_mul_left (i+1) (Nat.succ_le_of_lt lt))
      exact Nat.add_le_add_left (Nat.mul_le_mul_left k (Nat.le_trans high p)) _

theorem drivenCrossover (A B : Nat) :
    (∃ k, A+(k+2)*(k+2)*B < (k+2)*(A+B)) ↔ 2*B < A := by
  constructor
  · intro e
    obtain ⟨k,h⟩ := e
    cases Nat.lt_or_ge (2*B) A with
    | inl p => exact p
    | inr p =>
      have z : 0*1*B ≤ A := by rw [Nat.zero_mul]; exact Nat.zero_le _
      have q := optimalSegments A B 0 (k+2) z p
      change (k+2)*(A+1*B) ≤ 1*(A+(k+2)*(k+2)*B) at q
      rw [Nat.one_mul, Nat.one_mul] at q
      exact False.elim (Nat.not_le_of_lt h q)
  · intro h; exact ⟨0, (drivenTwo A B).mpr h⟩

/- Energy in a common integer capacitance unit. -/
def bus (m cb : Nat) := m*cb
def localCost (m cl ca : Nat) := m*cl+ca

theorem busFloor (m cl k : Nat) :
    m*((k+1)*cl) = k*(m*cl)+m*cl := by
  rw [Nat.succ_mul, Nat.mul_add, nlc]

theorem energyBound (m cb cl ca k : Nat)
    (hc : (k+1)*cl ≤ cb) (ha : k*ca ≤ m*cl) :
    k*localCost m cl ca ≤ bus m cb := by
  unfold bus localCost
  rw [Nat.mul_add]
  have h := Nat.mul_le_mul_left m hc
  rw [busFloor] at h
  exact Nat.le_trans (Nat.add_le_add_left ha _) h

theorem energyStrict (m cb cl ca k : Nat) (hm : 0 < m)
    (hc : (k+1)*cl ≤ cb) (ha : k*ca ≤ m*cl)
    (slack : (k+1)*cl < cb ∨ k*ca < m*cl) :
    k*localCost m cl ca < bus m cb := by
  unfold bus localCost
  rw [Nat.mul_add]
  cases slack with
  | inl e =>
    have h := Nat.mul_lt_mul_of_pos_left e hm
    rw [busFloor] at h
    exact Nat.lt_of_le_of_lt (Nat.add_le_add_left ha _) h
  | inr e =>
    have h := Nat.mul_le_mul_left m hc
    rw [busFloor] at h
    exact Nat.lt_of_lt_of_le (Nat.add_lt_add_left e _) h

theorem energyEquality (m cb cl ca k : Nat) (hm : 0 < m)
    (hc : (k+1)*cl ≤ cb) (ha : k*ca ≤ m*cl) :
    k*localCost m cl ca = bus m cb ↔ (k+1)*cl = cb ∧ k*ca = m*cl := by
  constructor
  · intro h
    have no := fun s => Nat.ne_of_lt (energyStrict m cb cl ca k hm hc ha s) h
    constructor
    · exact (Nat.eq_or_lt_of_le hc).resolve_right fun e => no (.inl e)
    · exact (Nat.eq_or_lt_of_le ha).resolve_right fun e => no (.inr e)
  · intro e
    unfold bus localCost
    rw [Nat.mul_add, ← e.1, busFloor, e.2]

-- A family of positive-budget equality cases when k and cl are positive.
theorem tightBudget (k cl : Nat) :
    bus k ((k+1)*cl) = k*localCost k cl cl := by
  unfold bus localCost
  rw [Nat.succ_mul]


#print axioms nam
#print axioms nma
#print axioms nlc
#print axioms dRight
#print axioms dLeft
#print axioms dStep
#print axioms dShift
#print axioms reducePair
#print axioms dAdd
#print axioms diffCongr
#print axioms dMul
#print axioms asDiff
#print axioms acm
#print axioms aas
#print axioms alc
#print axioms za
#print axioms mcm
#print axioms mz
#print axioms mas
#print axioms mlc
#print axioms mad
#print axioms amd
#print axioms inv
#print axioms cancel
#print axioms sd
#print axioms subZero
#print axioms diffZero
#print axioms toSub
#print axioms subAdd
#print axioms mulSub
#print axioms subMul
#print axioms subDiff
#print axioms prodDiff
#print axioms diffEq
#print axioms twoMul
#print axioms nonneg
#print axioms plusNN
#print axioms timesNN
#print axioms sqNN
#print axioms plusLe
#print axioms posForm
#print axioms natPos
#print axioms posNN
#print axioms posNe
#print axioms timesPos
#print axioms sqPos
#print axioms plusPos
#print axioms plusLt
#print axioms dotZero
#print axioms dotAdd
#print axioms dotSub
#print axioms dotBump
#print axioms green
#print axioms orthogonal
#print axioms crossZero
#print axioms powerNN
#print axioms powerPos
#print axioms polarization
#print axioms thomson
#print axioms minimumPower
#print axioms strictMinimum
#print axioms seriesSplit
#print axioms seriesThomson
#print axioms seriesEffective
#print axioms seriesBalance
#print axioms starThomson
#print axioms starDeltaCurrent
#print axioms sqDiff
#print axioms starDeltaPower
#print axioms detPositive
#print axioms bridgeLeft
#print axioms bridgeRight
#print axioms bridgeDrop
#print axioms bridgeBalance
#print axioms shuntZero
#print axioms bridgeEffective
#print axioms bridgeThomson
#print axioms nearBalance
#print axioms triangular
#print axioms elmore
#print axioms squareGap
#print axioms repeaterBound
#print axioms repeaterTight
#print axioms linearLower
#print axioms linearWitness
#print axioms twoWins
#print axioms crossover
#print axioms crossoverLength
#print axioms drivenTwo
#print axioms splitCosts
#print axioms optimalSegments
#print axioms drivenCrossover
#print axioms busFloor
#print axioms energyBound
#print axioms energyStrict
#print axioms energyEquality
#print axioms tightBudget
