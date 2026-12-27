/-
Theorems E1.1 and E1.2: exact spill optima, the three-regime price frontier, and the partial-pass
regime.  Corollary E3 (`W1.Fork.fork_opt`) is re-exported by the import.
-/
import WeightBypassPebbling.SpillLower
import WeightBypassPebbling.SpillUpper
import WeightBypassPebbling.ForkCorollary

namespace W1.Spill

/-- A spill count that is a lower bound for both directions and is attained is optimal. -/
theorem bOpt_of {P : SParams} {H b : Nat}
    (hlow : ∀ ms, Schedule P ms → loads ms ≤ H → b ≤ min (writes ms) (reads ms))
    (hatt : ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = b ∧ reads ms = b) : BOpt P H b := by
  obtain ⟨ms, h1, h2, h3, h4⟩ := hatt
  refine ⟨⟨ms, h1, h2, by rw [h3, h4, Nat.two_mul]⟩, fun n ⟨ms', h1', h2', h3'⟩ => ?_⟩
  have h := hlow ms' h1' (Nat.le_of_eq h2')
  rw [← h3', Nat.two_mul]
  exact Nat.add_le_add (Nat.le_trans h (Nat.min_le_left _ _)) (Nat.le_trans h (Nat.min_le_right _ _))

/-- **Divisible batches, `S = G * N`.**  For every load budget `H ≥ T` the least number of spill
and reload pairs is exactly `bStar`. -/
theorem bopt_divisible {P : SParams} (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hk : 1 ≤ P.k) {G H : Nat}
    (hG : 1 ≤ G) (hS : P.S = G * P.N) (hH : P.T ≤ H) :
    BOpt P H (bStar P.L P.R P.S P.N H) := by
  have hN : 1 ≤ P.N := Nat.le_trans hk (Nat.le_add_right _ _)
  have hS1 : 1 ≤ P.S := by rw [hS]; exact Nat.mul_pos hG hN
  exact bOpt_of (fun ms h hle => spill_lower_bStar hL hR hS1 h hle)
    (attain_divisible hL hR hk hG hS hH)

/-- **Single pass, `R = 1`, any batch size.** -/
theorem bopt_one {P : SParams} (hL : 2 ≤ P.L) (hR : P.R = 1) (hk : 1 ≤ P.k) (hS : 1 ≤ P.S)
    {H : Nat} (hH : P.T ≤ H) : BOpt P H (bOne P.L P.S P.N H) :=
  bOpt_of (fun _ h hle => spill_lower_one hL hR hS h hle) (attain_one hL hk hR hS hH)

/-- **Two passes, `R = 2`, `S = N + h` with `1 ≤ 2 * h ≤ N`.** -/
theorem bopt_two {P : SParams} (hL : 2 ≤ P.L) (hR : P.R = 2) (hk : 1 ≤ P.k) {h : Nat}
    (hN : P.S = P.N + h) (hh : 1 ≤ h) (h2 : 2 * h ≤ P.N) {H : Nat} (hH : P.T ≤ H) :
    BOpt P H (bTwo P.L h H) :=
  bOpt_of (fun _ hs hle => spill_lower_two hL hR (by omega) hs hN hh h2 hle)
    (attain_two hL hk hR hN hh h2 hH)

/-- The single-pass law as displayed in the text, with `r = H / L`, `t = H % L` and
`z = S - N * r`. -/
theorem bOne_eq (L S N H : Nat) : bOne L S N H =
    (L - 1) * (S - N * (H / L)) - (if 1 ≤ H % L then H % L - 1 else 0) * min (S - N * (H / L)) N := by
  by_cases h : 1 ≤ H % L
  · rw [ite_eq_left h]; rfl
  · rw [ite_eq_right h, bOne, show H % L = 0 by omega]

/-- **Three-regime frontier.**  For `S = G * N` and all prices `w, a ≥ 1` the least DRAM traffic
in bytes over all complete schedules is the cheapest of full streaming, the hybrid and full
pinning. -/
theorem frontier_hull {P : SParams} (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hk : 1 ≤ P.k) {G w a : Nat}
    (hG : 1 ≤ G) (hS : P.S = G * P.N) (hw : 1 ≤ w) (ha : 1 ≤ a) :
    IsMin (fun n => ∃ ms, Schedule P ms ∧ bytes w a ms = n)
      (min (streamCost P.L P.R P.S P.N w a)
        (min (hybridCost P.L P.R G P.S P.N w a) (pinnedCost P.L P.R G w))) := by
  have hN : 1 ≤ P.N := Nat.le_trans hk (Nat.le_add_right _ _)
  have hS1 : 1 ≤ P.S := by rw [hS]; exact Nat.mul_pos hG hN
  obtain ⟨v1, v2, v3⟩ := hull_vertices hL hR hG hN
  -- a schedule with `H` loads and the exact number of pairs
  have att : ∀ H, P.T ≤ H → ∃ ms, Schedule P ms ∧
      bytes w a ms = w * H + 2 * a * bStar P.L P.R P.S P.N H := fun H hH => by
    obtain ⟨ms, h1, h2, h3, h4⟩ := attain_divisible hL hR hk hG hS hH
    refine ⟨ms, h1, ?_⟩
    rw [bytes, h2, h3, h4, ← Nat.two_mul, Nat.mul_left_comm, ← Nat.mul_assoc]
  have hT2 : P.T ≤ P.L * ((P.R - 1) * G + 1) := by
    refine Nat.mul_le_mul_left _ ?_
    have := Nat.mul_le_mul_left (P.R - 1) hG
    omega
  have hT3 : P.T ≤ P.L * P.R * G := Nat.le_mul_of_pos_right _ hG
  have a1 := att P.T (Nat.le_refl _)
  have a2 := att _ hT2
  have a3 := att _ hT3
  rw [hS] at a1 a2 a3 ⊢
  rw [show P.T = P.L * P.R from rfl, v1] at a1
  rw [v2] at a2
  rw [v3, Nat.mul_zero, Nat.add_zero] at a3
  constructor
  · have pick : ∀ x y : Nat, min x y = x ∨ min x y = y := fun x y => by
      by_cases h : x ≤ y
      · exact .inl (Nat.min_eq_left h)
      · exact .inr (Nat.min_eq_right (Nat.le_of_not_le h))
    cases pick (streamCost P.L P.R (G * P.N) P.N w a)
      (min (hybridCost P.L P.R G (G * P.N) P.N w a) (pinnedCost P.L P.R G w)) with
    | inl e => rw [e]; exact a1
    | inr e =>
      rw [e]
      cases pick (hybridCost P.L P.R G (G * P.N) P.N w a) (pinnedCost P.L P.R G w) with
      | inl e => rw [e]; exact a2
      | inr e => rw [e]; exact a3
  · clear a1 a2 a3 att
    intro n ⟨ms, h1, h2⟩
    have hB := spill_lower_bStar hL hR hS1 h1 (Nat.le_refl _)
    rw [hS] at hB
    refine Nat.le_trans (hull_lower hL hR hG hN hw ha (loads_ge hL hS1 h1) hB) ?_
    rw [← h2, bytes]
    have h3 := Nat.min_le_left (writes ms) (reads ms)
    have h4 := Nat.min_le_right (writes ms) (reads ms)
    have h5 : 2 * min (writes ms) (reads ms) ≤ writes ms + reads ms := by omega
    have h6 := Nat.mul_le_mul_left a h5
    rw [show 2 * a * min (writes ms) (reads ms) = a * (2 * min (writes ms) (reads ms)) by
      rw [Nat.mul_comm 2 a, Nat.mul_assoc]]
    omega

end W1.Spill
