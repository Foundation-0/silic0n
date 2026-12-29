prelude
import Init.Omega
import Init.Data.List.Lemmas

namespace ClocklessPareto

-- The two counting premises come from maximal chains through subsets.
-- Every chosen word consumes at least f chains and none share a chain.
theorem chainBound (words middle f chains : Nat) (positive : 0 < f)
    (disjoint : words * f ≤ chains) (cover : chains = middle * f) :
    words ≤ middle := by
  rw [cover] at disjoint
  exact Nat.le_of_mul_le_mul_right disjoint positive

def fact : Nat → Nat
  | 0 => 1
  | n+1 => (n+1) * fact n

def binom (n k : Nat) := fact n / (fact k * fact (n-k))

theorem capacity31 :
    binom 33 16 < 2^31 ∧ 2^31 ≤ binom 34 17 ∧
    binom 34 15 < 2^31 ∧ 2^31 ≤ binom 34 16 ∧
    binom 31 4 = 31465 := by decide

theorem rowLimit :
    8*255*255*4128 < 2^31-1 ∧ 2^31-1 ≤ 8*255*255*4129 := by decide

-- One slice returns parity and forwards one binary carry.
theorem sliceAdd (d x : Nat) (hd : d ≤ 2) (hx : x ≤ 1) :
    (d+x)%2 + 2*((d+x)/2) = d+x ∧ (d+x)/2 ≤ 1 := by omega

def value : List Nat → Nat
  | [] => 0
  | d::ds => d + 2 * value ds

theorem middleUnique (ds : List Nat) (digits : ∀ d ∈ ds, d ≤ 2)
    (h : value ds = value (List.replicate ds.length 1)) :
    ds = List.replicate ds.length 1 := by
  induction ds with
  | nil => rfl
  | cons d ds ih =>
    have hd : d ≤ 2 := digits d (by simp)
    simp only [List.length_cons, List.replicate_succ, value] at h ⊢
    have ht : value ds = value (List.replicate ds.length 1) := by omega
    have he : d = 1 := by omega
    have hs := ih (fun a ha => digits a (by simp [ha])) ht
    exact (congrArg (fun b => b :: ds) he).trans (congrArg (List.cons 1) hs)

-- Checking a canonical claim by adding its one's complement.
theorem exactRow (g y m : Nat) (hg : g < m) (hy : y < m) :
    (g + (m-y)) % m = 0 ↔ g = y := by
  by_cases h : g < y
  · rw [Nat.mod_eq_of_lt (show g + (m-y) < m by omega)]
    omega
  · rw [Nat.mod_eq_sub_mod (show m ≤ g + (m-y) by omega)]
    rw [Nat.mod_eq_of_lt (show g + (m-y) - m < m by omega)]
    omega

theorem batchCollision (r : Nat) :
    10*r + 10*r = 11*r + 9*r ∧ (10:Nat) ≠ 11 := by omega

end ClocklessPareto

#print axioms ClocklessPareto.chainBound
#print axioms ClocklessPareto.capacity31
#print axioms ClocklessPareto.rowLimit
#print axioms ClocklessPareto.sliceAdd
#print axioms ClocklessPareto.middleUnique
#print axioms ClocklessPareto.exactRow
#print axioms ClocklessPareto.batchCollision
