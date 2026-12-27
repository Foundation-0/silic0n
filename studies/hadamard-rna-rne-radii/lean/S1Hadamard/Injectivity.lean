import S1Hadamard.Hadamard

/-
# Theorem S1: exact sharp radii and constructive decoders

Throughout `A = H_N diag(d)`, `N = 2^m`, `d` any `±1` diagonal, `t ≥ 3` bits of precision.

| data                                   | exact injectivity radius (`‖x‖² <`) |
|----------------------------------------|--------------------------------------|
| RNA, no side information               | `(2^t + 2)²`                         |
| RNA, parity of `Σ x_j` known           | `2^(2t+1) + 1`                       |
| RNE, with or without the parity        | `2 (2^(t-1) + 2)² + 1`               |

Remark on the decoder with known parity.  The plain midpoint `(lo_p + hi_p)/2` is **not** sound on
the whole ball `‖x‖² < 2^(2t+1) + 1`: see `midpoint_parity_decoder_fails` (`t = 3`) and
`midpoint_parity_decoder_fails_binary16` (`t = 11`, `N = 256`).  It is sound for
`‖x‖² < 2^(2t+1) - 2^(t+1) + 1` (all `t ≥ 3`), and that radius is attained at `t = 3` and
`t = 11`.  Shifting the representative of the single critical odd cell
`{2^(t+1) ± 1}` by `2^(-t)` towards zero repairs it, and the repaired decoder
`decodeRNA_withParity` is sound on the whole sharp ball.
-/

namespace S1Hadamard

open Vec

/-- Coordinatewise RNA rounding. -/
def roundRNA_vec (t : Nat) {m : Nat} (y : Vec m) : Vec m := map (roundRNA t) y
/-- Coordinatewise RNE rounding. -/
def roundRNE_vec (t : Nat) {m : Nat} (y : Vec m) : Vec m := map (roundRNE t) y

/-! ## Arithmetic helpers -/

/-- Nearest integer to `n / q` (`q > 0`), in exact integer arithmetic. -/
def nearestInt (n q : Int) : Int := (2 * n + q) / (2 * q)

theorem nearestInt_correct {n q x : Int} (hq : 0 < q) (h : 2 * ((q * x - n).natAbs : Int) < q) :
    nearestInt n q = x := by
  unfold nearestInt
  have e := Int.emod_add_mul_ediv (2 * n + q) (2 * q)
  have h1 := Int.emod_nonneg (2 * n + q) (show 2 * q ≠ 0 by omega)
  have h2 := Int.emod_lt_of_pos (2 * n + q) (show 0 < 2 * q by omega)
  generalize (2 * n + q) / (2 * q) = d at *
  generalize (2 * n + q) % (2 * q) = r at *
  rw [Int.mul_assoc] at e
  by_cases c1 : d < x
  · have := Int.mul_le_mul_of_nonneg_left (show d + 1 ≤ x by omega) (show 0 ≤ q by omega)
    rw [Int.mul_add, Int.mul_one] at this
    omega
  · by_cases c2 : x < d
    · have := Int.mul_le_mul_of_nonneg_left (show x + 1 ≤ d by omega) (show 0 ≤ q by omega)
      rw [Int.mul_add, Int.mul_one] at this
      omega
    · omega

theorem lt_of_weighted {K W N S : Int} (hK : 0 < K) (hN : 0 < N) (h : K * W ≤ N * S)
    (hS : S < K) : W < N := by
  apply Int.lt_of_not_ge; intro hc
  have h1 := Int.mul_le_mul_of_nonneg_left hc (show 0 ≤ K by omega)
  have h2 := Int.mul_lt_mul_of_pos_left hS hN
  rw [Int.mul_comm K N] at h1
  omega

theorem two_pow_pos_int (m : Nat) : (0 : Int) < 2 ^ m := by
  rw [← natCast_two_pow]
  have := Nat.two_pow_pos m
  omega

theorem parity_cases {m : Nat} (x : Vec m) : parity x = 0 ∨ parity x = 1 := by
  unfold parity; omega

/-! ## Decoders -/

/-- Accept a candidate only if it re-encodes to the received data. -/
def checked (t m : Nat) (d z cand : Vec m) : Option (Vec m) :=
  if roundRNA_vec t (signedHad m d cand) = z then some cand else none

/-- Midpoint candidate from full RNA cells: nearest integers to `Aᵀ(lo + hi) / (2N)`. -/
def candFull (t m : Nat) (d z : Vec m) : Vec m :=
  map (fun s => nearestInt s (2 * 2 ^ m)) (adjoint d (map (fun z => loRNA t z + hiRNA t z) z))

/-- Midpoint candidate from parity-restricted RNA cells: nearest integers to
`Aᵀ(lo_p + hi_p) / (2N)`. -/
def candParityMid (t m : Nat) (d : Vec m) (p : Int) (z : Vec m) : Vec m :=
  map (fun s => nearestInt s (2 * 2 ^ m))
    (adjoint d (map (fun z => loPar p (loRNA t z) + hiPar p (hiRNA t z)) z))

/-- Candidate from the biased representatives: nearest integers to `Aᵀ rep / (2^(t+1) N)`. -/
def candParity (t m : Nat) (d : Vec m) (p : Int) (z : Vec m) : Vec m :=
  map (fun s => nearestInt s (2 * 2 ^ t * 2 ^ m)) (adjoint d (map (repRNAPar t p) z))

/-- Decoder without side information.  If the total cell width `W` is below `N` the full-cell
midpoint is used; `W ≥ N` certifies odd parity, and the odd sub-cells are used. -/
def decodeRNA_zeroBits (t m : Nat) (d z : Vec m) : Option (Vec m) :=
  checked t m d z
    (if sum (map (wRNA t) z) < 2 ^ m then candFull t m d z else candParityMid t m d 1 z)

/-- Decoder with one known parity bit, sound on the whole sharp ball. -/
def decodeRNA_withParity (t m : Nat) (d : Vec m) (p : Int) (z : Vec m) : Option (Vec m) :=
  checked t m d z (candParity t m d p z)

/-- Decoder with one known parity bit using plain midpoints (smaller exact radius). -/
def decodeRNA_withParityMidpoint (t m : Nat) (d : Vec m) (p : Int) (z : Vec m) : Option (Vec m) :=
  checked t m d z (candParityMid t m d p z)

theorem checked_ok {t m : Nat} {d x cand : Vec m} (h : cand = x) :
    checked t m d (roundRNA_vec t (signedHad m d x)) cand = some x := by
  unfold checked; rw [h, ite_eq_left rfl]

/-- Core of every decoder: if the representatives `r` satisfy `2 Σ |c y_i - r(y_i)| < c N`, then
rounding `Aᵀ r(y) / (c N)` to nearest recovers `x` from `y = A x`. -/
theorem decode_core {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) (r : Int → Int) {c : Int}
    (hc : 0 < c)
    (h : 2 * sum (map (fun a => ((c * a - r a).natAbs : Int)) (signedHad m d x)) < c * 2 ^ m) :
    map (fun s => nearestInt s (c * 2 ^ m)) (adjoint d (map r (signedHad m d x))) = x := by
  have hN := two_pow_pos_int m
  have hE : map (fun a => c * a - r a) (signedHad m d x) =
      sub (smul c (signedHad m d x)) (map r (signedHad m d x)) := (zip_map_map _ _ _ _).symm
  have hA := adjoint_abs_le_l1 hd (map (fun a => c * a - r a) (signedHad m d x))
  have hl : l1 (map (fun a => c * a - r a) (signedHad m d x)) =
      sum (map (fun a => ((c * a - r a).natAbs : Int)) (signedHad m d x)) := by
    unfold l1; rw [map_map]
  rw [hl, hE, adjoint_sub, adjoint_smul, signedHad_adjoint_vec hd] at hA
  apply ext_get; intro i hi
  have hi' := (all_iff_get _ _).1 hA i hi
  rw [get_zip, get_map, get_map] at hi'
  rw [get_map]
  refine nearestInt_correct (Int.mul_pos hc hN) ?_
  rw [Int.mul_assoc]
  omega

/-! ## Width budgets from Parseval -/

theorem sum_sq_signedHad {m : Nat} {d : Vec m} (hd : IsSign d) (x : Vec m) :
    sum (map (fun a => a * a) (signedHad m d x)) = 2 ^ m * normSq x := hadamard_parseval hd x

/-- Even data inside the zero-side-information ball have total cell width below `N`. -/
theorem even_width_budget {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x : Vec m}
    (hp : parity x = 0) (hx : normSq x < (2 ^ t + 2) ^ 2) :
    sum (map (fun a => wRNA t (roundRNA t a)) (signedHad m d x)) < 2 ^ m := by
  have h8 := two_pow_ge_eight ht
  have hall := hadamard_common_parity_all hd x
  rw [hp] at hall
  have h1 := sum_map_le (f := fun a => (2 ^ t + 2) ^ 2 * wRNA t (roundRNA t a))
    (g := fun a => a * a) _ (All.imp (fun a ha => by
      have := rna_even_cell_bound ht (a := a) ha
      rw [sq_eq a] at this; exact this) _ hall)
  rw [sum_map_smul, sum_sq_signedHad hd] at h1
  refine lt_of_weighted ?_ (two_pow_pos_int m) h1 hx
  rw [sq_eq]; exact Int.mul_pos (by omega) (by omega)

/-- Known-parity width budget on the ball `‖x‖² < 2Q² - 2Q + 1`, `Q = 2^t`. -/
theorem parity_width_budget {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x : Vec m}
    (hx : normSq x < 2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t + 1) :
    sum (map (fun a => wRNAPar t (parity x) (roundRNA t a)) (signedHad m d x)) < 2 ^ m := by
  have h8 := two_pow_ge_eight ht
  have hQQ := sq_ge_eight h8
  have hall := hadamard_common_parity_all hd x
  rcases parity_cases x with hp | hp <;> rw [hp] at hall ⊢
  · have h1 := sum_map_le
      (f := fun a => (2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t + 1) * wRNAPar t 0 (roundRNA t a))
      (g := fun a => a * a) _
      (All.imp (fun a ha => (rna_parity_mid_bound ht a).2 ha) _ hall)
    rw [sum_map_smul, sum_sq_signedHad hd] at h1
    exact lt_of_weighted (by omega) (two_pow_pos_int m) h1 hx
  · have h1 := sum_map_le
      (f := fun a => (2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t) * wRNAPar t 1 (roundRNA t a) + 1)
      (g := fun a => a * a) _
      (All.imp (fun a ha => (rna_parity_mid_bound ht a).1 ha) _ hall)
    rw [sum_map_add_const, sum_map_smul, sum_sq_signedHad hd, Int.mul_one] at h1
    refine lt_of_weighted (K := 2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t) (S := normSq x - 1) (by omega) (two_pow_pos_int m) ?_ (by omega)
    rw [Int.mul_sub, Int.mul_one]
    omega

/-- Error budget for the biased representatives on the full sharp ball. -/
theorem parity_bias_budget {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x : Vec m}
    (hx : normSq x < 2 * (2 ^ t * 2 ^ t) + 1) :
    sum (map (fun a => ((2 * 2 ^ t * a - repRNAPar t (parity x) (roundRNA t a)).natAbs : Int))
      (signedHad m d x)) < 2 ^ t * 2 ^ m := by
  have h8 := two_pow_ge_eight ht
  have hQQ := sq_ge_eight h8
  have hN := two_pow_pos_int m
  have hall := hadamard_common_parity_all hd x
  have hpos : (0 : Int) < 2 ^ t * 2 ^ m := Int.mul_pos (by omega) hN
  rcases parity_cases x with hp | hp <;> rw [hp] at hall ⊢
  · have h1 := sum_map_le
      (f := fun a => (2 * (2 ^ t * 2 ^ t) + 1) *
        ((2 * 2 ^ t * a - repRNAPar t 0 (roundRNA t a)).natAbs : Int))
      (g := fun a => 2 ^ t * (a * a)) _
      (All.imp (fun a ha => (rna_parity_bias_bound ht a).2 ha) _ hall)
    rw [sum_map_smul, sum_map_smul, sum_sq_signedHad hd,
      ← Int.mul_assoc (2 ^ t) (2 ^ m)] at h1
    exact lt_of_weighted (by omega) hpos h1 hx
  · have h1 := sum_map_le
      (f := fun a => 2 * 2 ^ t *
        ((2 * 2 ^ t * a - repRNAPar t 1 (roundRNA t a)).natAbs : Int) + 1)
      (g := fun a => a * a) _
      (All.imp (fun a ha => (rna_parity_bias_bound ht a).1 ha) _ hall)
    rw [sum_map_add_const, sum_map_smul, sum_sq_signedHad hd, Int.mul_one] at h1
    generalize sum (map (fun a => ((2 * 2 ^ t * a - repRNAPar t 1 (roundRNA t a)).natAbs : Int))
      (signedHad m d x)) = E at *
    generalize normSq x = X at *
    apply Int.lt_of_not_ge; intro hc
    have k1 := Int.mul_le_mul_of_nonneg_left hc (show 0 ≤ 2 * (2 : Int) ^ t by omega)
    have k2 := Int.mul_le_mul_of_nonneg_left (show X ≤ 2 * (2 ^ t * 2 ^ t) by omega)
      (show 0 ≤ (2 : Int) ^ m by omega)
    have e : 2 * (2 : Int) ^ t * (2 ^ t * 2 ^ m) = 2 ^ m * (2 * (2 ^ t * 2 ^ t)) := by ac_rfl
    omega

/-! ## (7) Decoder soundness -/

/-- **(7a)** The zero-side-information decoder recovers every `x` with `‖x‖² < (2^t + 2)²`. -/
theorem decodeRNA_zeroBits_sound {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) (x : Vec m)
    (hx : normSq x < (2 ^ t + 2) ^ 2) :
    decodeRNA_zeroBits t m d (roundRNA_vec t (signedHad m d x)) = some x := by
  have h8 := two_pow_ge_eight ht
  have hQQ := sq_ge_eight h8
  unfold decodeRNA_zeroBits
  apply checked_ok
  have hW : sum (map (wRNA t) (roundRNA_vec t (signedHad m d x))) =
      sum (map (fun a => wRNA t (roundRNA t a)) (signedHad m d x)) := by
    unfold roundRNA_vec; rw [map_map]
  rw [hW]
  by_cases c : sum (map (fun a => wRNA t (roundRNA t a)) (signedHad m d x)) < 2 ^ m
  · rw [ite_eq_left c]
    unfold candFull roundRNA_vec
    rw [map_map]
    refine decode_core hd x (fun a => loRNA t (roundRNA t a) + hiRNA t (roundRNA t a))
      (by omega) ?_
    have := sum_map_le
      (f := fun a => ((2 * a - (loRNA t (roundRNA t a) + hiRNA t (roundRNA t a))).natAbs : Int))
      (g := fun a => wRNA t (roundRNA t a)) (signedHad m d x)
      (All.of_forall (fun a => by
        have := roundRNA_mem_cell (show 1 ≤ t by omega) a
        exact midpoint_error this.1 this.2) _)
    omega
  · rw [ite_eq_right c]
    have hp : parity x = 1 := by
      rcases parity_cases x with hp | hp
      · exact absurd (even_width_budget ht hd hp hx) c
      · exact hp
    have hx' : normSq x < 2 * (2 ^ t * 2 ^ t) - 2 * 2 ^ t + 1 := by
      have e : ((2 : Int) ^ t + 2) ^ 2 = 2 ^ t * 2 ^ t + 4 * 2 ^ t + 4 := by
        rw [sq_eq, Int.add_mul, Int.mul_add, Int.mul_add]; omega
      omega
    have hb := parity_width_budget ht hd hx'
    rw [hp] at hb
    unfold candParityMid roundRNA_vec
    rw [map_map]
    refine decode_core hd x
      (fun a => loPar 1 (loRNA t (roundRNA t a)) + hiPar 1 (hiRNA t (roundRNA t a))) (by omega) ?_
    have hall := hadamard_common_parity_all hd x
    rw [hp] at hall
    have := sum_map_le
      (f := fun a => ((2 * a - (loPar 1 (loRNA t (roundRNA t a)) +
        hiPar 1 (hiRNA t (roundRNA t a)))).natAbs : Int))
      (g := fun a => wRNAPar t 1 (roundRNA t a)) (signedHad m d x)
      (All.imp (fun a ha => by
        have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
        have := parity_midpoint_error hm.1 hm.2
        rw [ha] at this; exact this) _ hall)
    omega

/-- `2^(2t+1) + 1` in product form. -/
theorem sharp_radius_eq (t : Nat) : (2 : Int) ^ (2 * t + 1) + 1 = 2 * (2 ^ t * 2 ^ t) + 1 := by
  rw [two_pow_succ_int, Nat.two_mul, Int.pow_add]

/-- **(7b)** The one-parity-bit decoder recovers every `x` with `‖x‖² < 2^(2t+1) + 1`. -/
theorem decodeRNA_withParity_sound {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) (x : Vec m)
    (hx : normSq x < 2 ^ (2 * t + 1) + 1) :
    decodeRNA_withParity t m d (parity x) (roundRNA_vec t (signedHad m d x)) = some x := by
  have h8 := two_pow_ge_eight ht
  rw [sharp_radius_eq] at hx
  unfold decodeRNA_withParity
  apply checked_ok
  unfold candParity roundRNA_vec
  rw [map_map]
  refine decode_core hd x (fun a => repRNAPar t (parity x) (roundRNA t a)) (by omega) ?_
  have := parity_bias_budget ht hd hx
  rw [Int.mul_assoc]
  omega

/-- **(7c)** The plain-midpoint decoder with a parity bit is sound on the smaller ball
`‖x‖² < 2^(2t+1) - 2^(t+1) + 1`. -/
theorem decodeRNA_withParityMidpoint_sound {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d)
    (x : Vec m) (hx : normSq x < 2 ^ (2 * t + 1) - 2 ^ (t + 1) + 1) :
    decodeRNA_withParityMidpoint t m d (parity x) (roundRNA_vec t (signedHad m d x)) = some x := by
  have e := sharp_radius_eq t
  rw [two_pow_succ_int t] at hx
  have hb := parity_width_budget ht hd (x := x) (by omega)
  unfold decodeRNA_withParityMidpoint
  apply checked_ok
  unfold candParityMid roundRNA_vec
  rw [map_map]
  refine decode_core hd x
    (fun a => loPar (parity x) (loRNA t (roundRNA t a)) + hiPar (parity x) (hiRNA t (roundRNA t a)))
    (by omega) ?_
  have hall := hadamard_common_parity_all hd x
  have := sum_map_le
    (f := fun a => ((2 * a - (loPar (parity x) (loRNA t (roundRNA t a)) +
      hiPar (parity x) (hiRNA t (roundRNA t a)))).natAbs : Int))
    (g := fun a => wRNAPar t (parity x) (roundRNA t a)) (signedHad m d x)
    (All.imp (fun a ha => by
      have hm := roundRNA_mem_cell (show 1 ≤ t by omega) a
      have := parity_midpoint_error hm.1 hm.2
      rw [ha] at this; exact this) _ hall)
  omega

/-! ## (1), (3) RNA injectivity -/

/-- **(1)** Unconstrained RNA injectivity on `‖x‖² < (2^t + 2)²`. -/
theorem rna_injective {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (hx : normSq x < (2 ^ t + 2) ^ 2) (hx' : normSq x' < (2 ^ t + 2) ^ 2)
    (h : roundRNA_vec t (signedHad m d x) = roundRNA_vec t (signedHad m d x')) : x = x' := by
  have h1 := decodeRNA_zeroBits_sound ht hd x hx
  rw [h, decodeRNA_zeroBits_sound ht hd x' hx'] at h1
  exact (Option.some.inj h1).symm

/-- **(3)** Parity-known RNA injectivity on `‖x‖² < 2^(2t+1) + 1`. -/
theorem rna_injective_parity {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (hp : parity x = parity x') (hx : normSq x < 2 ^ (2 * t + 1) + 1)
    (hx' : normSq x' < 2 ^ (2 * t + 1) + 1)
    (h : roundRNA_vec t (signedHad m d x) = roundRNA_vec t (signedHad m d x')) : x = x' := by
  have h1 := decodeRNA_withParity_sound ht hd x hx
  rw [h, hp, decodeRNA_withParity_sound ht hd x' hx'] at h1
  exact (Option.some.inj h1).symm

/-! ## (5) RNE injectivity -/

/-- If `Σ |(A x - A x')_i| < N` then `x = x'`. -/
theorem eq_of_l1_lt {m : Nat} {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (h : l1 (sub (signedHad m d x) (signedHad m d x')) < 2 ^ m) : x = x' := by
  have hN := two_pow_pos_int m
  have hA := adjoint_abs_le_l1 hd (sub (signedHad m d x) (signedHad m d x'))
  rw [adjoint_sub, signedHad_adjoint_vec hd, signedHad_adjoint_vec hd] at hA
  apply ext_get; intro i hi
  have hi' := (all_iff_get _ _).1 hA i hi
  rw [get_zip, get_map, get_map] at hi'
  generalize get x i = a at *
  generalize get x' i = b at *
  generalize (2 : Int) ^ m = N at *
  by_cases c1 : a < b
  · have := Int.mul_le_mul_of_nonneg_left (show a + 1 ≤ b by omega) (show 0 ≤ N by omega)
    rw [Int.mul_add, Int.mul_one] at this
    omega
  · by_cases c2 : b < a
    · have := Int.mul_le_mul_of_nonneg_left (show b + 1 ≤ a by omega) (show 0 ≤ N by omega)
      rw [Int.mul_add, Int.mul_one] at this
      omega
    · omega

theorem sum_pair_sq {m : Nat} {d : Vec m} (hd : IsSign d) (x x' : Vec m) :
    sum (zip (fun a b => a * a + b * b) (signedHad m d x) (signedHad m d x')) =
      2 ^ m * (normSq x + normSq x') := by
  rw [sum_zip_add (fun a _ => a * a) (fun _ b => b * b), sum_zip_left (fun a => a * a),
    sum_zip_right (fun a => a * a), sum_sq_signedHad hd, sum_sq_signedHad hd, Int.mul_add]

theorem l1_sub_eq {m : Nat} (y y' : Vec m) :
    l1 (sub y y') = sum (zip (fun a b => ((a - b).natAbs : Int)) y y') := by
  unfold l1; rw [map_zip]

/-- The RNE radius in terms of `Q = 2^t`: `2 · radius = (Q + 4)² + 2`. -/
theorem rne_radius_eq {t : Nat} (ht : 1 ≤ t) :
    ((2 : Int) ^ t + 4) * (2 ^ t + 4) = 2 * (2 * (2 ^ (t - 1) + 2) ^ 2) := by
  have h : (2 : Int) ^ t = 2 * 2 ^ (t - 1) := by
    have := two_pow_succ_int (t - 1)
    rw [Nat.sub_add_cancel ht] at this; exact this
  rw [h, sq_eq, show (2 : Int) * 2 ^ (t - 1) + 4 = 2 * (2 ^ (t - 1) + 2) by omega]
  generalize (2 : Int) ^ (t - 1) + 2 = R
  rw [Int.mul_assoc, Int.mul_left_comm R 2 R]

/-- Data of different parity never collide under RNE inside the ball. -/
theorem rne_cross_parity {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (hp : parity x = 1) (hp' : parity x' = 0) (hx : normSq x < 2 * (2 ^ (t - 1) + 2) ^ 2 + 1)
    (h : roundRNE_vec t (signedHad m d x) = roundRNE_vec t (signedHad m d x')) : False := by
  have h8 := two_pow_ge_eight ht
  have hQQ := sq_ge_eight h8
  have hN := two_pow_pos_int m
  have er := rne_radius_eq (show 1 ≤ t by omega)
  have a1 := hadamard_common_parity_all hd x
  have a2 := hadamard_common_parity_all hd x'
  rw [hp] at a1
  rw [hp'] at a2
  have hall : All2 (fun a _ => (2 ^ t + 1) * (2 ^ t + 1) ≤ a * a)
      (signedHad m d x) (signedHad m d x') :=
    all2_of (fun a b ha hb hab => rne_odd_bound ht (show a ≠ b by omega) hab ha) _ _ a1 a2 h
  have h1 := sum_zip_le (f := fun _ _ => (2 ^ t + 1) * (2 ^ t + 1)) (g := fun a _ => a * a) _ _ hall
  rw [sum_zip_const, sum_zip_left (fun a => a * a), sum_sq_signedHad hd] at h1
  have h2 := Int.le_of_mul_le_mul_left h1 hN
  generalize 2 * ((2 : Int) ^ (t - 1) + 2) ^ 2 = B at *
  generalize normSq x = X at *
  generalize (2 : Int) ^ t = Q at *
  clear h1 hall a1 a2 h
  nl_omega

/-- **(5)** RNE injectivity on `‖x‖² < 2 (2^(t-1) + 2)² + 1`, no parity information needed. -/
theorem rne_injective {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (hx : normSq x < 2 * (2 ^ (t - 1) + 2) ^ 2 + 1)
    (hx' : normSq x' < 2 * (2 ^ (t - 1) + 2) ^ 2 + 1)
    (h : roundRNE_vec t (signedHad m d x) = roundRNE_vec t (signedHad m d x')) : x = x' := by
  have h8 := two_pow_ge_eight ht
  have hN := two_pow_pos_int m
  have er := rne_radius_eq (show 1 ≤ t by omega)
  have a1 := hadamard_common_parity_all hd x
  have a2 := hadamard_common_parity_all hd x'
  have hU := sq_nonneg ((2 : Int) ^ t + 4)
  by_cases hl : l1 (sub (signedHad m d x) (signedHad m d x')) < 2 ^ m
  · exact eq_of_l1_lt hd hl
  · exfalso
    have hl' : 2 ^ m ≤ l1 (sub (signedHad m d x) (signedHad m d x')) := by omega
    rcases parity_cases x with hp | hp <;> rcases parity_cases x' with hp' | hp'
    · rw [hp] at a1
      rw [hp'] at a2
      have h1 := sum_zip_le
        (f := fun a b => ((2 ^ t + 4) * (2 ^ t + 4) + 1) * ((a - b).natAbs : Int))
        (g := fun a b => a * a + b * b) _ _ (all2_of (fun a b ha hb hab => by
          by_cases c : a = b
          · subst c
            rw [Int.sub_self, show (((0 : Int).natAbs : Nat) : Int) = 0 from rfl, Int.mul_zero]
            have := sq_nonneg a; omega
          · exact (rne_pair_bound ht c (by omega) hab).2 ha) _ _ a1 a2 h)
      rw [sum_zip_smul, ← l1_sub_eq, sum_pair_sq hd] at h1
      have h2 := Int.mul_le_mul_of_nonneg_left hl'
        (show 0 ≤ ((2 : Int) ^ t + 4) * (2 ^ t + 4) + 1 by omega)
      rw [Int.mul_comm _ (2 ^ m)] at h2
      have h3 := Int.le_of_mul_le_mul_left (Int.le_trans h2 h1) hN
      omega
    · exact rne_cross_parity ht hd hp' hp hx' h.symm
    · exact rne_cross_parity ht hd hp hp' hx h
    · rw [hp] at a1
      rw [hp'] at a2
      have h1 := sum_zip_le
        (f := fun a b => (2 ^ t + 4) * (2 ^ t + 4) * ((a - b).natAbs : Int) + 2)
        (g := fun a b => a * a + b * b) _ _ (all2_of (fun a b ha hb hab => by
          by_cases c : a = b
          · subst c
            rw [Int.sub_self, show (((0 : Int).natAbs : Nat) : Int) = 0 from rfl, Int.mul_zero]
            have h0 : a ≠ 0 := by omega
            have : 1 ≤ a * a := by
              rcases int_cases a with ⟨n, rfl⟩ | ⟨n, rfl⟩
              · exact sq_mono (a := 1) (by omega) (by omega)
              · rw [Int.neg_mul_neg]; exact sq_mono (a := 1) (by omega) (by omega)
            omega
          · exact (rne_pair_bound ht c (by omega) hab).1) _ _ a1 a2 h)
      rw [sum_zip_add _ (fun _ _ => 2), sum_zip_smul, ← l1_sub_eq, sum_zip_const,
        sum_pair_sq hd] at h1
      have h2 := Int.mul_le_mul_of_nonneg_left hl' hU
      rw [Int.mul_comm _ (2 ^ m)] at h2
      have h3 : 2 ^ m * ((2 ^ t + 4) * (2 ^ t + 4) + 2) ≤ 2 ^ m * (normSq x + normSq x') := by
        rw [Int.mul_add]; omega
      have h4 := Int.le_of_mul_le_mul_left h3 hN
      omega

/-- **(5′)** The parity-known version, stated separately for comparison with RNA. -/
theorem rne_injective_parity {t m : Nat} (ht : 3 ≤ t) {d : Vec m} (hd : IsSign d) {x x' : Vec m}
    (_hp : parity x = parity x') (hx : normSq x < 2 * (2 ^ (t - 1) + 2) ^ 2 + 1)
    (hx' : normSq x' < 2 * (2 ^ (t - 1) + 2) ^ 2 + 1)
    (h : roundRNE_vec t (signedHad m d x) = roundRNE_vec t (signedHad m d x')) : x = x' :=
  rne_injective ht hd hx hx' h

/-! ## Explicit witness vectors -/

/-- `a · e₀`. -/
def single : (m : Nat) → Int → Vec m
  | 0, a => .leaf a
  | m + 1, a => .node (single m a) (const m 0)

/-- `(a, b, c, e, 0, ..., 0)` (truncated when `2^m < 4`). -/
def first4 : (m : Nat) → Int → Int → Int → Int → Vec m
  | 0, a, _, _, _ => .leaf a
  | 1, a, b, _, _ => .node (.leaf a) (.leaf b)
  | 2, a, b, c, e => .node (.node (.leaf a) (.leaf b)) (.node (.leaf c) (.leaf e))
  | m + 3, a, b, c, e => .node (first4 (m + 2) a b c e) (const (m + 2) 0)

/-- `(a, b, c, e)` repeated periodically. -/
def tile4 : (m : Nat) → Int → Int → Int → Int → Vec m
  | 0, a, _, _, _ => .leaf a
  | 1, a, b, _, _ => .node (.leaf a) (.leaf b)
  | 2, a, b, c, e => .node (.node (.leaf a) (.leaf b)) (.node (.leaf c) (.leaf e))
  | m + 3, a, b, c, e => .node (tile4 (m + 2) a b c e) (tile4 (m + 2) a b c e)

theorem get_const : ∀ (m : Nat) (a : Int) (i : Nat), Vec.get (const m a) i = a
  | 0, _, _ => rfl
  | m + 1, a, i => by
    simp only [const, Vec.get]
    rw [get_const m a, get_const m a]; split <;> rfl

theorem add_zero_vec {m : Nat} (x : Vec m) : add x (const m 0) = x := by
  apply ext_get; intro i _; rw [get_zip, get_const]; omega

theorem sub_zero_vec {m : Nat} (x : Vec m) : sub x (const m 0) = x := by
  apply ext_get; intro i _; rw [get_zip, get_const]; omega

theorem fwht_single : ∀ (m : Nat) (a : Int), fwht m (single m a) = const m a
  | 0, _ => rfl
  | m + 1, a => by
    simp only [single, fwht, const]
    rw [add_zero_vec, sub_zero_vec, fwht_single m a]

theorem fwht_first4 : ∀ (k : Nat) (a b c e : Int), fwht (k + 2) (first4 (k + 2) a b c e) =
    tile4 (k + 2) (a + b + c + e) (a - b + c - e) (a + b - c - e) (a - b - c + e)
  | 0, a, b, c, e => by
    show Vec.node (.node (.leaf (a + c + (b + e))) (.leaf (a + c - (b + e))))
      (.node (.leaf (a - c + (b - e))) (.leaf (a - c - (b - e)))) =
      Vec.node (.node (.leaf (a + b + c + e)) (.leaf (a - b + c - e)))
        (.node (.leaf (a + b - c - e)) (.leaf (a - b - c + e)))
    rw [show a + c + (b + e) = a + b + c + e by omega,
      show a + c - (b + e) = a - b + c - e by omega,
      show a - c + (b - e) = a + b - c - e by omega,
      show a - c - (b - e) = a - b - c + e by omega]
  | k + 1, a, b, c, e => by
    show Vec.node (fwht (k + 2) (add (first4 (k + 2) a b c e) (const (k + 2) 0)))
      (fwht (k + 2) (sub (first4 (k + 2) a b c e) (const (k + 2) 0))) = _
    rw [add_zero_vec, sub_zero_vec, fwht_first4 k]; rfl

theorem map_const (f : Int → Int) : ∀ (m : Nat) (a : Int), map f (const m a) = const m (f a)
  | 0, _ => rfl
  | m + 1, a => by simp only [const, map]; rw [map_const f m a]

theorem map_tile4 (f : Int → Int) : ∀ (k : Nat) (a b c e : Int),
    map f (tile4 (k + 2) a b c e) = tile4 (k + 2) (f a) (f b) (f c) (f e)
  | 0, _, _, _, _ => rfl
  | k + 1, a, b, c, e => by
    show Vec.node (map f (tile4 (k + 2) a b c e)) (map f (tile4 (k + 2) a b c e)) = _
    rw [map_tile4 f k]; rfl

/-- Coordinates `0..3` of the periodic vector determine it and conversely. -/
theorem tile4_inj : ∀ (k : Nat) {a b c e a' b' c' e' : Int},
    tile4 (k + 2) a b c e = tile4 (k + 2) a' b' c' e' → a = a' ∧ b = b' ∧ c = c' ∧ e = e'
  | 0, _, _, _, _, _, _, _, _, h => by
    have h1 := Vec.node.inj h
    have h2 := Vec.node.inj h1.1
    have h3 := Vec.node.inj h1.2
    exact ⟨Vec.leaf.inj h2.1, Vec.leaf.inj h2.2, Vec.leaf.inj h3.1, Vec.leaf.inj h3.2⟩
  | k + 1, _, _, _, _, _, _, _, _, h => tile4_inj k (Vec.node.inj h).1

theorem first4_inj : ∀ (k : Nat) {a b c e a' b' c' e' : Int},
    first4 (k + 2) a b c e = first4 (k + 2) a' b' c' e' → a = a' ∧ b = b' ∧ c = c' ∧ e = e'
  | 0, _, _, _, _, _, _, _, _, h => by
    have h1 := Vec.node.inj h
    have h2 := Vec.node.inj h1.1
    have h3 := Vec.node.inj h1.2
    exact ⟨Vec.leaf.inj h2.1, Vec.leaf.inj h2.2, Vec.leaf.inj h3.1, Vec.leaf.inj h3.2⟩
  | k + 1, _, _, _, _, _, _, _, _, h => first4_inj k (Vec.node.inj h).1

theorem sum_zero_vec (m : Nat) : sum (const m 0) = 0 := by rw [sum_const, Int.mul_zero]

theorem normSq_zero_vec (m : Nat) : normSq (const m 0) = 0 := by
  unfold normSq; rw [map_const, sum_const, Int.mul_zero, Int.mul_zero]

theorem single_facts : ∀ (m : Nat) (a : Int), normSq (single m a) = a * a ∧ sum (single m a) = a
  | 0, _ => ⟨rfl, rfl⟩
  | m + 1, a => by
    obtain ⟨h1, h2⟩ := single_facts m a
    have z1 := normSq_zero_vec m
    have z2 := sum_zero_vec m
    exact ⟨show normSq (single m a) + normSq (const m 0) = _ by omega,
      show sum (single m a) + sum (const m 0) = _ by omega⟩

theorem first4_facts : ∀ (k : Nat) (a b c e : Int),
    normSq (first4 (k + 2) a b c e) = a * a + b * b + (c * c + e * e) ∧
    sum (first4 (k + 2) a b c e) = a + b + (c + e)
  | 0, _, _, _, _ => ⟨rfl, rfl⟩
  | k + 1, a, b, c, e => by
    obtain ⟨h1, h2⟩ := first4_facts k a b c e
    have z1 := normSq_zero_vec (k + 2)
    have z2 := sum_zero_vec (k + 2)
    exact ⟨show normSq (first4 (k + 2) a b c e) + normSq (const (k + 2) 0) = _ by omega,
      show sum (first4 (k + 2) a b c e) + sum (const (k + 2) 0) = _ by omega⟩

theorem normSq_sign : ∀ {m : Nat} {d : Vec m} (_ : IsSign d) (x : Vec m),
    normSq (mul d x) = normSq x
  | _, .leaf a, h, .leaf b => by
    show a * b * (a * b) = b * b
    rcases h with h | h
    · subst h; rw [Int.one_mul]
    · subst h; rw [Int.neg_mul, Int.one_mul, Int.neg_mul_neg]
  | _, .node d d', h, .node u v => by
    have h1 := normSq_sign h.1 u
    have h2 := normSq_sign h.2 v
    show normSq (mul d u) + normSq (mul d' v) = normSq u + normSq v
    omega

/-- Modulating by `d` cancels the column signs. -/
theorem signedHad_mul {m : Nat} {d : Vec m} (hd : IsSign d) (v : Vec m) :
    signedHad m d (mul d v) = fwht m v := by
  unfold signedHad; rw [sign_mul_self hd]

theorem mul_sign_inj {m : Nat} {d : Vec m} (hd : IsSign d) {v w : Vec m}
    (h : mul d v = mul d w) : v = w := by
  rw [← sign_mul_self hd v, h, sign_mul_self hd]

/-! ## (2), (4), (6) Sharpness -/

/-- **(2)** Unconstrained RNA sharpness, for every `N = 2^m`: `d ⊙ (2^t + 1)e₀` and
`d ⊙ (2^t + 2)e₀` collide and the larger squared norm is exactly `(2^t + 2)²`. -/
theorem rna_sharp {t : Nat} (ht : 3 ≤ t) (m : Nat) {d : Vec m} (hd : IsSign d) :
    ∃ x x' : Vec m, x ≠ x' ∧ normSq x < (2 ^ t + 2) ^ 2 ∧ normSq x' = (2 ^ t + 2) ^ 2 ∧
      roundRNA_vec t (signedHad m d x) = roundRNA_vec t (signedHad m d x') := by
  have h8 := two_pow_ge_eight ht
  obtain ⟨c1, c2, -⟩ := critical_values ht
  refine ⟨mul d (single m (2 ^ t + 1)), mul d (single m (2 ^ t + 2)), ?_, ?_, ?_, ?_⟩
  · intro h
    have h1 := congrArg sum (mul_sign_inj hd h)
    rw [(single_facts _ _).2, (single_facts _ _).2] at h1
    omega
  · rw [normSq_sign hd, (single_facts _ _).1, sq_eq]
    generalize (2 : Int) ^ t = Q at *
    nl_omega
  · rw [normSq_sign hd, (single_facts _ _).1, sq_eq]
  · unfold roundRNA_vec
    rw [signedHad_mul hd, signedHad_mul hd, fwht_single, fwht_single, map_const, map_const, c1, c2]

/-- **(4)** Parity-known RNA sharpness for every `N = 2^m ≥ 4`: `d ⊙ (0, 1, 2^t, -2^t, 0, ...)` and
`d ⊙ (1, 0, 2^t, -2^t, 0, ...)` have equal parity, squared norm `2^(2t+1) + 1`, and collide. -/
theorem rna_parity_sharp {t : Nat} (ht : 3 ≤ t) {m : Nat} (hm : 2 ≤ m) {d : Vec m}
    (hd : IsSign d) :
    ∃ x x' : Vec m, x ≠ x' ∧ parity x = parity x' ∧
      normSq x = 2 ^ (2 * t + 1) + 1 ∧ normSq x' = 2 ^ (2 * t + 1) + 1 ∧
      roundRNA_vec t (signedHad m d x) = roundRNA_vec t (signedHad m d x') := by
  obtain ⟨k, rfl⟩ : ∃ k, m = k + 2 := ⟨m - 2, by omega⟩
  have h8 := two_pow_ge_eight ht
  obtain ⟨-, -, -, -, c1, c2, -⟩ := critical_values ht
  refine ⟨mul d (first4 (k + 2) 0 1 (2 ^ t) (-2 ^ t)), mul d (first4 (k + 2) 1 0 (2 ^ t) (-2 ^ t)),
    ?_, ?_, ?_, ?_, ?_⟩
  · intro h
    have h1 := (first4_inj k (mul_sign_inj hd h)).1
    omega
  · rw [parity_sign _ _ hd, parity_sign _ _ hd]
    unfold parity
    rw [(first4_facts _ _ _ _ _).2, (first4_facts _ _ _ _ _).2]; omega
  · rw [normSq_sign hd, (first4_facts _ _ _ _ _).1, sharp_radius_eq, Int.neg_mul_neg]; omega
  · rw [normSq_sign hd, (first4_facts _ _ _ _ _).1, sharp_radius_eq, Int.neg_mul_neg]; omega
  · unfold roundRNA_vec
    rw [signedHad_mul hd, signedHad_mul hd, fwht_first4, fwht_first4, map_tile4, map_tile4]
    generalize (2 : Int) ^ t = Q at *
    have n1 := roundRNA_odd_symm t (2 * Q - 1)
    have n2 := roundRNA_odd_symm t (2 * Q + 1)
    rw [show (0 : Int) + 1 + Q + -Q = 1 by omega, show (0 : Int) - 1 + Q - -Q = 2 * Q - 1 by omega,
      show (0 : Int) + 1 - Q - -Q = 1 by omega, show (0 : Int) - 1 - Q + -Q = -(2 * Q + 1) by omega,
      show (1 : Int) + 0 + Q + -Q = 1 by omega, show (1 : Int) - 0 + Q - -Q = 2 * Q + 1 by omega,
      show (1 : Int) + 0 - Q - -Q = 1 by omega, show (1 : Int) - 0 - Q + -Q = -(2 * Q - 1) by omega,
      n1, n2, c1, c2]

/-- **(6)** RNE sharpness and zero parity gain, for every `N = 2^m ≥ 4`: with `v = 2^(t-1) + 2`,
the equal-parity vectors `d ⊙ (0, 1, v, -v, 0, ...)` and `d ⊙ (1, 0, v, -v, 0, ...)` of squared norm
`2 v² + 1` collide under RNE but are separated by RNA. -/
theorem rne_sharp_rna_separates {t : Nat} (ht : 3 ≤ t) {m : Nat} (hm : 2 ≤ m) {d : Vec m}
    (hd : IsSign d) :
    ∃ x x' : Vec m, x ≠ x' ∧ parity x = parity x' ∧
      normSq x = 2 * (2 ^ (t - 1) + 2) ^ 2 + 1 ∧ normSq x' = 2 * (2 ^ (t - 1) + 2) ^ 2 + 1 ∧
      roundRNE_vec t (signedHad m d x) = roundRNE_vec t (signedHad m d x') ∧
      roundRNA_vec t (signedHad m d x) ≠ roundRNA_vec t (signedHad m d x') := by
  obtain ⟨k, rfl⟩ : ∃ k, m = k + 2 := ⟨m - 2, by omega⟩
  have h8 := two_pow_ge_eight ht
  obtain ⟨-, -, a1, a2, -, -, e1, e2⟩ := critical_values ht
  have hP : (2 : Int) ^ t = 2 * 2 ^ (t - 1) := by
    have := two_pow_succ_int (t - 1)
    rw [Nat.sub_add_cancel (show 1 ≤ t by omega)] at this; exact this
  rw [show (2 : Int) ^ t + 3 = 2 * (2 ^ (t - 1) + 2) - 1 by omega] at a1 e1
  rw [show (2 : Int) ^ t + 5 = 2 * (2 ^ (t - 1) + 2) + 1 by omega] at a2 e2
  rw [sq_eq]
  generalize (2 : Int) ^ (t - 1) + 2 = v at *
  have hx : signedHad (k + 2) d (mul d (first4 (k + 2) 0 1 v (-v))) =
      tile4 (k + 2) 1 (2 * v - 1) 1 (-(2 * v + 1)) := by
    rw [signedHad_mul hd, fwht_first4, show (0 : Int) + 1 + v + -v = 1 by omega,
      show (0 : Int) - 1 + v - -v = 2 * v - 1 by omega, show (0 : Int) + 1 - v - -v = 1 by omega,
      show (0 : Int) - 1 - v + -v = -(2 * v + 1) by omega]
  have hx' : signedHad (k + 2) d (mul d (first4 (k + 2) 1 0 v (-v))) =
      tile4 (k + 2) 1 (2 * v + 1) 1 (-(2 * v - 1)) := by
    rw [signedHad_mul hd, fwht_first4, show (1 : Int) + 0 + v + -v = 1 by omega,
      show (1 : Int) - 0 + v - -v = 2 * v + 1 by omega, show (1 : Int) + 0 - v - -v = 1 by omega,
      show (1 : Int) - 0 - v + -v = -(2 * v - 1) by omega]
  refine ⟨mul d (first4 (k + 2) 0 1 v (-v)), mul d (first4 (k + 2) 1 0 v (-v)),
    ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h
    have h1 := (first4_inj k (mul_sign_inj hd h)).1
    omega
  · rw [parity_sign _ _ hd, parity_sign _ _ hd]
    unfold parity
    rw [(first4_facts _ _ _ _ _).2, (first4_facts _ _ _ _ _).2]; omega
  · rw [normSq_sign hd, (first4_facts _ _ _ _ _).1, Int.neg_mul_neg]; omega
  · rw [normSq_sign hd, (first4_facts _ _ _ _ _).1, Int.neg_mul_neg]; omega
  · unfold roundRNE_vec
    rw [hx, hx', map_tile4, map_tile4, roundRNE_odd_symm, roundRNE_odd_symm, e1, e2]
  · unfold roundRNA_vec
    rw [hx, hx', map_tile4, map_tile4]
    intro h
    have := (tile4_inj k h).2.1
    rw [a1, a2] at this
    omega

/-! ## Why `N ≥ 4`, why `t ≥ 3`, and why the midpoint needs repair -/

theorem sq_le_normSq : ∀ {m : Nat} (x : Vec m), All (fun a => a * a ≤ normSq x) x
  | _, .leaf _ => Int.le_refl _
  | _, .node u v => by
    have h1 := sq_le_normSq u
    have h2 := sq_le_normSq v
    have n1 := normSq_nonneg u
    have n2 := normSq_nonneg v
    have e : normSq (Vec.node u v) = normSq u + normSq v := rfl
    rw [e]
    exact ⟨All.imp (fun a h => by omega) _ h1, All.imp (fun a h => by omega) _ h2⟩

/-- For `N = 1` and `N = 2` the radius `2^(2t+1) + 1` is **not** sharp, for any `t ≥ 3`: even on the
closed ball equal-parity data are separated.  The hypothesis `N ≥ 4` in `rna_parity_sharp` is
therefore necessary. -/
theorem rna_parity_radius_not_sharp_small_N {t m : Nat} (ht : 3 ≤ t) (hm : m ≤ 1) {d : Vec m}
    (hd : IsSign d) {x x' : Vec m} (hp : parity x = parity x')
    (hx : normSq x ≤ 2 ^ (2 * t + 1) + 1) (hx' : normSq x' ≤ 2 ^ (2 * t + 1) + 1)
    (h : roundRNA_vec t (signedHad m d x) = roundRNA_vec t (signedHad m d x')) : x = x' := by
  have h8 := two_pow_ge_eight ht
  rw [sharp_radius_eq] at hx hx'
  have hQQ := sq_nonneg ((2 : Int) ^ t)
  have small : ∀ w : Vec m, normSq w ≤ 2 * (2 ^ t * 2 ^ t) + 1 →
      All (fun a => (a.natAbs : Int) ≤ 2 * 2 ^ t ∧ a % 2 = parity w) (signedHad m d w) := by
    intro w hw
    have h1 := sq_le_normSq (signedHad m d w)
    rw [hadamard_parseval hd] at h1
    have h2 := hadamard_common_parity_all hd w
    have hb : 2 ^ m * normSq w ≤ 4 * (2 ^ t * 2 ^ t) + 2 := by
      have := normSq_nonneg w
      match m, hm with
      | 0, _ => rw [Int.pow_zero]; omega
      | 1, _ => rw [show (2 : Int) ^ 1 = 2 from rfl]; omega
    rw [all_iff_get] at h1 h2 ⊢
    intro i hi
    refine ⟨?_, h2 i hi⟩
    have h3 := h1 i hi
    generalize Vec.get (signedHad m d w) i = a at *
    apply Int.le_of_not_gt; intro hc
    have h4 := sq_mono (show 0 ≤ 2 * (2 : Int) ^ t + 1 by omega)
      (show 2 * 2 ^ t + 1 ≤ (a.natAbs : Int) by omega)
    have h5 := natAbs_sq a
    rw [Int.natCast_mul] at h5
    rw [h5] at h4
    have h6 : (2 * (2 : Int) ^ t + 1) * (2 * 2 ^ t + 1) = 4 * (2 ^ t * 2 ^ t) + 4 * 2 ^ t + 1 := by
      generalize (2 : Int) ^ t = Q
      nl_omega
    omega
  have a1 := small x hx
  have a2 := small x' hx'
  rw [← hp] at a2
  have hz : All2 (fun a b => ((a - b).natAbs : Int) ≤ 0) (signedHad m d x) (signedHad m d x') :=
    all2_of (fun a b ha hb hab => by
      have := rna_pair_max ht (show a % 2 = b % 2 by omega) hab ha.1 hb.1
      omega) _ _ a1 a2 h
  have hs := sum_zip_le (f := fun a b => ((a - b).natAbs : Int)) (g := fun _ _ => 0) _ _ hz
  rw [sum_zip_const, Int.mul_zero, ← l1_sub_eq] at hs
  exact eq_of_l1_lt hd (by have := two_pow_pos_int m; omega)

/-- `t = 2` counterexample to (1): `(0,1,4,-4)` and `(1,0,4,-4)` have squared norm
`33 < 36 = (2^2 + 2)²` and collide under RNA. -/
theorem rna_injective_fails_t2 : ∃ x x' : Vec 2, x ≠ x' ∧ normSq x < (2 ^ 2 + 2) ^ 2 ∧
    normSq x' < (2 ^ 2 + 2) ^ 2 ∧
    roundRNA_vec 2 (signedHad 2 (const 2 1) x) = roundRNA_vec 2 (signedHad 2 (const 2 1) x') :=
  ⟨first4 2 0 1 4 (-4), first4 2 1 0 4 (-4), by decide +kernel, by decide +kernel,
    by decide +kernel, by decide +kernel⟩

/-- `t = 2` counterexample to (5): `4 e₀` and `5 e₀` have squared norms `16, 25 < 33` and collide
under RNE. -/
theorem rne_injective_fails_t2 : ∃ x x' : Vec 2, x ≠ x' ∧
    normSq x < 2 * (2 ^ (2 - 1) + 2) ^ 2 + 1 ∧ normSq x' < 2 * (2 ^ (2 - 1) + 2) ^ 2 + 1 ∧
    roundRNE_vec 2 (signedHad 2 (const 2 1) x) = roundRNE_vec 2 (signedHad 2 (const 2 1) x') :=
  ⟨single 2 4, single 2 5, by decide +kernel, by decide +kernel, by decide +kernel,
    by decide +kernel⟩

/-- Test vector `(8, 1,1,1,1,1,1,1, 7, -1,-1,-1,-1,-1,-1,-1)`. -/
def midpointWitness : Vec 4 :=
  ofFn 4 (fun i => if i = 0 then 8 else if i < 8 then 1 else if i = 8 then 7 else -1)

/-- The plain-midpoint decoder with known parity is **not** sound on the sharp ball: for `t = 3`,
`N = 16` it fails on a vector with `‖x‖² = 127 < 129`. -/
theorem midpoint_parity_decoder_fails :
    normSq midpointWitness < 2 ^ (2 * 3 + 1) + 1 ∧
    decodeRNA_withParityMidpoint 3 4 (const 4 1) (parity midpointWitness)
      (roundRNA_vec 3 (signedHad 4 (const 4 1) midpointWitness)) ≠ some midpointWitness :=
  ⟨by decide +kernel, by decide +kernel⟩

/-- The failure is not a tie-breaking artefact: coordinate `0` of the midpoint estimate is `274/32`,
which is further than `1/2` from the true value `8`. -/
theorem midpoint_parity_estimate_off :
    Vec.get (adjoint (const 4 1) (map (fun z => loPar 1 (loRNA 3 z) + hiPar 1 (hiRNA 3 z))
      (roundRNA_vec 3 (signedHad 4 (const 4 1) midpointWitness)))) 0 = 274 ∧
    Vec.get midpointWitness 0 = 8 ∧ (274 : Int) - 32 * 8 > 32 / 2 :=
  ⟨by decide +kernel, by decide +kernel, by decide +kernel⟩

/-- The midpoint radius `2^(2t+1) - 2^(t+1) + 1` is attained: for `t = 3`, `N = 4` the vector
`(8, 7, 0, 0)` of squared norm exactly `113` is decoded wrongly. -/
theorem midpoint_parity_radius_tight_t3 :
    normSq (first4 2 8 7 0 0) = 2 ^ (2 * 3 + 1) - 2 ^ (3 + 1) + 1 ∧
    decodeRNA_withParityMidpoint 3 2 (const 2 1) (parity (first4 2 8 7 0 0))
      (roundRNA_vec 3 (signedHad 2 (const 2 1) (first4 2 8 7 0 0))) ≠ some (first4 2 8 7 0 0) :=
  ⟨by decide +kernel, by decide +kernel⟩

/-- The same failure for binary16 at `N = 256`: `(2048, 2047, 0, ..., 0)` has squared norm
`2^23 - 2^12 + 1 = 8384513`, inside the sharp ball `< 8388609`, and is decoded wrongly by the
plain-midpoint decoder, which computes the ties `2048.5` and `2047.5`. -/
theorem midpoint_parity_decoder_fails_binary16 :
    normSq (first4 8 2048 2047 0 0) = 2 ^ (2 * 11 + 1) - 2 ^ (11 + 1) + 1 ∧
    normSq (first4 8 2048 2047 0 0) < 2 ^ (2 * 11 + 1) + 1 ∧
    decodeRNA_withParityMidpoint 11 8 (const 8 1) (parity (first4 8 2048 2047 0 0))
      (roundRNA_vec 11 (signedHad 8 (const 8 1) (first4 8 2048 2047 0 0))) ≠
        some (first4 8 2048 2047 0 0) :=
  ⟨by decide +kernel, by decide +kernel, by decide +kernel⟩

/-! ## The binary16, `N = 256` corollary -/

/-- Every int8 vector of length 256 lies inside the zero-side-information ball of binary16
(`256 · 128² = 4194304 < 4202500 = 2050²`), so it is recovered exactly from `t = 11` RNA data. -/
theorem int8_256_binary16_decodable {d : Vec 8} (hd : IsSign d) (x : Vec 8)
    (hx : All (fun a => -128 ≤ a ∧ a ≤ 127) x) :
    decodeRNA_zeroBits 11 8 d (roundRNA_vec 11 (signedHad 8 d x)) = some x := by
  refine decodeRNA_zeroBits_sound (by omega) hd x ?_
  have h := sum_map_le (f := fun a => a * a) (g := fun _ => 16384 * 1) x
    (All.imp (fun a ha => by
      have h1 := Int.mul_nonneg (show 0 ≤ 128 - a by omega) (show 0 ≤ 128 + a by omega)
      nl_omega) _ hx)
  rw [sum_map_smul 16384 (fun _ => 1)] at h
  have h2 := sum_map_add_const 1 (fun _ => 0 * 0) x
  have h0 : sum (map (fun _ => (0 : Int) * 0) x) = 0 := by
    rw [sum_map_smul 0 (fun _ => 0) x]; exact Int.zero_mul _
  have e8 : (2 : Int) ^ 8 = 256 := by decide +kernel
  rw [h0, e8] at h2
  have h3 : sum (map (fun _ => (1 : Int)) x) = 256 := h2
  rw [h3] at h
  have e : ((2 : Int) ^ 11 + 2) ^ 2 = 4202500 := by decide +kernel
  rw [e]
  unfold normSq; omega

/-- The same for the bent diagonal used on hardware. -/
theorem int8_256_bent4_decodable (x : Vec 8) (hx : All (fun a => -128 ≤ a ∧ a ≤ 127) x) :
    decodeRNA_zeroBits 11 8 d_bent4 (roundRNA_vec 11 (signedHad 8 d_bent4 x)) = some x :=
  int8_256_binary16_decodable d_bent4_isSign x hx

end S1Hadamard
