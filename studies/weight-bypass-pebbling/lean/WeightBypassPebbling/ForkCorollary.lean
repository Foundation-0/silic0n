/-
Fan-out corollary: the minimum number of weight loads is the best grouped cost.
-/
import WeightBypassPebbling.ForkCorollaryAux1
import WeightBypassPebbling.ForkCorollaryAux2

namespace W1.Fork

namespace Aux

theorem ceil_le_iff {B N q : Nat} (hN : 1 ≤ N) : ceilDiv B N ≤ q ↔ B ≤ q * N := by
  unfold ceilDiv
  rw [← Nat.lt_succ_iff, Nat.div_lt_iff_lt_mul (show 0 < N by omega), Nat.succ_mul]
  constructor <;> intro h <;> omega

theorem foldl_min_spec (l : List Nat) :
    ∀ a, (l.foldl min a = a ∨ l.foldl min a ∈ l) ∧ l.foldl min a ≤ a ∧
      ∀ x, x ∈ l → l.foldl min a ≤ x := by
  induction l with
  | nil => exact fun a => ⟨Or.inl rfl, Nat.le_refl _, fun x hx => absurd hx List.not_mem_nil⟩
  | cons y l ih =>
    intro a
    obtain ⟨h1, h2, h3⟩ := ih (min a y)
    rw [List.foldl_cons]
    refine ⟨?_, by omega, fun x hx => ?_⟩
    · cases h1 with
      | inl h =>
        cases Nat.lt_or_ge y a with
        | inl hlt =>
          have : min a y = y := by omega
          exact Or.inr (by rw [h, this]; exact List.mem_cons_self)
        | inr hge =>
          have : min a y = a := by omega
          exact Or.inl (by rw [h, this])
      | inr h => exact Or.inr (List.mem_cons_of_mem _ h)
    · cases List.mem_cons.mp hx with
      | inl h => omega
      | inr h => exact h3 x h

end Aux

/-- Every schedule pays at least the grouped cost of some admissible number of groups `q`. -/
theorem fork_lower {Q : FParams} (hP : 1 ≤ Q.P) (hL : 2 ≤ Q.L) (hR : 1 ≤ Q.R) (hB : 1 ≤ Q.B)
    (hN : 1 ≤ Q.N) {ms : List FMove} (h : Schedule Q ms) :
    ∃ q, ceilDiv Q.B Q.N ≤ q ∧ q ≤ Q.B ∧ groupCost Q q ≤ loads ms := by
  obtain ⟨q, h1, h2, h3⟩ := Aux.lower hP hL hR hB hN h
  exact ⟨q, (Aux.ceil_le_iff hN).mpr h2, h1, h3⟩

/-- Every admissible number of groups `q` is realised by a schedule with exactly its cost. -/
theorem fork_attain {Q : FParams} (_hP : 1 ≤ Q.P) (_hL : 2 ≤ Q.L) (_hR : 1 ≤ Q.R) (_hB : 1 ≤ Q.B)
    (hN : 1 ≤ Q.N) {q : Nat} (h1 : ceilDiv Q.B Q.N ≤ q) (_h2 : q ≤ Q.B) :
    ∃ ms, Schedule Q ms ∧ loads ms = groupCost Q q :=
  Aux.attain hN ((Aux.ceil_le_iff hN).mp h1)

/-- The minimum number of weight loads over all schedules is `forkOpt`. -/
theorem fork_opt {Q : FParams} (hP : 1 ≤ Q.P) (hL : 2 ≤ Q.L) (hR : 1 ≤ Q.R) (hB : 1 ≤ Q.B)
    (hN : 1 ≤ Q.N) : IsMin (fun n => ∃ ms, Schedule Q ms ∧ loads ms = n) (forkOpt Q) := by
  have hcB : ceilDiv Q.B Q.N ≤ Q.B :=
    (Aux.ceil_le_iff hN).mpr (Nat.le_mul_of_pos_right _ hN)
  obtain ⟨c, hc⟩ : ∃ c, c = ceilDiv Q.B Q.N := ⟨_, rfl⟩
  have hspec := Aux.foldl_min_spec
    ((List.range (Q.B + 1 - c)).map fun j => groupCost Q (c + j)) (groupCost Q Q.B)
  have hopt : forkOpt Q = ((List.range (Q.B + 1 - c)).map fun j => groupCost Q (c + j)).foldl
      min (groupCost Q Q.B) := by
    rw [hc]; rfl
  rw [← hopt] at hspec
  refine ⟨?_, fun n hn => ?_⟩
  · have hq : ∃ q, ceilDiv Q.B Q.N ≤ q ∧ q ≤ Q.B ∧ forkOpt Q = groupCost Q q := by
      cases hspec.1 with
      | inl h => exact ⟨Q.B, hcB, Nat.le_refl _, h⟩
      | inr h =>
        obtain ⟨j, hj, he⟩ := List.mem_map.mp h
        have := List.mem_range.mp hj
        exact ⟨c + j, by omega, by omega, he.symm⟩
    obtain ⟨q, h1, h2, h3⟩ := hq
    rw [h3]
    exact fork_attain hP hL hR hB hN h1 h2
  · obtain ⟨ms, hs, hl⟩ := hn
    obtain ⟨q, h1, h2, h3⟩ := fork_lower hP hL hR hB hN hs
    have h4 := hspec.2.2 (groupCost Q q) (List.mem_map.mpr
      ⟨q - c, List.mem_range.mpr (by omega), by rw [show c + (q - c) = q by omega]⟩)
    omega

/-- Sample values: prefix lengths 1, 3, 5 with `L = 3, R = 1, B = 8, N = 2` cost 16, 24, 26. -/
theorem forkOpt_values :
    forkOpt ⟨1, 3, 1, 8, 2⟩ = 16 ∧ forkOpt ⟨3, 3, 1, 8, 2⟩ = 24 ∧
      forkOpt ⟨5, 3, 1, 8, 2⟩ = 26 := by
  decide

end W1.Fork
