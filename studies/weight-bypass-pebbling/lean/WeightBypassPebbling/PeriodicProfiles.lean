/-
Theorem E2.3.  The `d = L = 2` period table for `K = 1, ..., 8`, the closed form of its `K = 2`
row, and the general statement: for every fixed `(d, L, K)` the exact optimum is eventually affine
periodic in the number of layers.
-/
import WeightBypassPebbling.ProfileCorrect
import WeightBypassPebbling.ProfileRow1
import WeightBypassPebbling.ProfileRow2
import WeightBypassPebbling.ProfileRow3
import WeightBypassPebbling.ProfileRow4
import WeightBypassPebbling.ProfileRow5
import WeightBypassPebbling.ProfileRow6
import WeightBypassPebbling.ProfileRow7
import WeightBypassPebbling.ProfileRow8
import WeightBypassPebbling.PeriodicGeneral
import WeightBypassPebbling.ProjectLift
import WeightBypassPebbling.FusionSchedule

namespace W1

/-! ### Translation invariance -/

/-- Repeating a period `q` times raises the profile by `q * Δ`. -/
theorem stepN_periods {K p Δ : Nat} {v : Profile} (h : stepN K p v = v.shift Δ) :
    ∀ q, stepN K (p * q) v = v.shift (q * Δ)
  | 0 => by rw [Nat.mul_zero, Nat.zero_mul, Profile.shift_zero]; rfl
  | q + 1 => by
    rw [Nat.mul_succ, stepN_add, stepN_periods h q, stepN_shift, h, Profile.shift_add,
      Nat.succ_mul]
    first | rfl | rw [Nat.add_comm]

/-- **Periodicity lemma.**  If `p` further layers raise the profile reached after `s` layers by
`Δ`, then for all `q` and `r` the readout after `s + p * q + r` layers is the readout after
`s + r` layers plus `q * Δ`. -/
theorem minZero_periodic {K s p Δ : Nat} {v₀ : Profile}
    (h : stepN K p (stepN K s v₀) = (stepN K s v₀).shift Δ) (q r : Nat) :
    minZero (stepN K (s + p * q + r) v₀) = (minZero (stepN K (s + r) v₀)).map (· + q * Δ) := by
  rw [stepN_add, stepN_add, stepN_periods h, stepN_shift, minZero_shift, ← stepN_add]

/-! ### The period table -/

/-- One row of the table for `d = L = 2` and `K` weight slots: the profile equality with
preperiod `s`, period `p` and increment `Δ`; the exact optima for `0, ..., s + p - 1` layers; and
the number of boundary states present after `s` layers. -/
structure PeriodRow (K s p Δ : Nat) (minima : List Nat) (states : Nat) : Prop where
  period : stepN K p (stepN K s start) = (stepN K s start).shift Δ
  length : minima.length = s + p
  optimum : ∀ j, j < s + p → HOpt 2 2 j K (minima.getD j 0)
  size : (stepN K s start).size = states

theorem periodRow_of_check {K s p Δ : Nat} {ms : List Nat} {c : Nat}
    (h : checkRow K s p Δ ms c = true) : PeriodRow K s p Δ ms c := by
  have h1 := h
  rw [checkRow] at h1
  obtain ⟨h1, h2⟩ := (Bool.and_eq_true_iff).mp h1
  obtain ⟨h2, h3⟩ := (Bool.and_eq_true_iff).mp h2
  obtain ⟨h3, h4⟩ := (Bool.and_eq_true_iff).mp h3
  refine ⟨Profile.beq_sound h1, Nat.eq_of_beq_eq_true h3, fun j hj => ?_,
    Nat.eq_of_beq_eq_true h4⟩
  obtain ⟨h5, h6⟩ := (Bool.and_eq_true_iff).mp (List.all_eq_true.mp h2 j (List.mem_range.mpr hj))
  refine (hopt_two_iff j K _).mpr ?_
  match hm : minZero (stepN K j start), h5, h6 with
  | some m, h5, _ =>
    exact congrArg some (Nat.eq_of_beq_eq_true h5)

/-- Beyond the preperiod, every period adds exactly `Δ` to the optimum. -/
theorem PeriodRow.extend {K s p Δ : Nat} {ms : List Nat} {c : Nat} (h : PeriodRow K s p Δ ms c)
    (q : Nat) {r : Nat} (hr : r < p) :
    HOpt 2 2 (s + p * q + r) K (ms.getD (s + r) 0 + q * Δ) := by
  have h1 := (hopt_two_iff _ _ _).mp (h.optimum (s + r) (Nat.add_lt_add_left hr s))
  refine (hopt_two_iff _ _ _).mpr ?_
  rw [minZero_periodic h.period, h1]; rfl

/-- **The complete table for `d = L = 2`, `K = 1, ..., 8`**, checked by kernel reduction. -/
theorem period_table :
    PeriodRow 1 1 1 4 [0, 4] 5 ∧
    PeriodRow 2 2 7 22 [0, 4, 8, 11, 14, 17, 20, 23, 26] 34 ∧
    PeriodRow 3 6 5 12 [0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26] 99 ∧
    PeriodRow 4 5 4 7 [0, 4, 8, 9, 10, 12, 14, 16, 17] 160 ∧
    PeriodRow 5 6 6 7 [0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18] 155 ∧
    PeriodRow 6 5 7 5 [0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14] 90 ∧
    PeriodRow 7 2 3 1 [0, 4, 8, 8, 8] 29 ∧
    PeriodRow 8 2 1 0 [0, 4, 8] 4 :=
  ⟨periodRow_of_check row1, periodRow_of_check row2, periodRow_of_check row3,
    periodRow_of_check row4, periodRow_of_check row5, periodRow_of_check row6,
    periodRow_of_check row7, periodRow_of_check row8⟩

/-! ### The exceptional case `d = L = 2`, `b = 1` -/

/-- **Closed form.**  For every `R ≥ 1` the exact one-sample optimum with two weight slots is
`6 * R + 2 + (2 * R - 2) / 7`. -/
theorem hopt_two_two {R : Nat} (hR : 1 ≤ R) :
    HOpt 2 2 (2 * R) 2 (6 * R + 2 + (2 * R - 2) / 7) := by
  have hr : (2 * R - 2) % 7 < 7 := Nat.mod_lt _ (Nat.succ_pos 6)
  have h := period_table.2.1.extend ((2 * R - 2) / 7) hr
  have hdm := Nat.div_add_mod (2 * R - 2) 7
  have e : ([0, 4, 8, 11, 14, 17, 20, 23, 26] : List Nat).getD (2 + (2 * R - 2) % 7) 0
      = 8 + 3 * ((2 * R - 2) % 7) := by
    generalize (2 * R - 2) % 7 = r at hr
    match r, hr with
    | 0, _ => rfl
    | 1, _ => rfl
    | 2, _ => rfl
    | 3, _ => rfl
    | 4, _ => rfl
    | 5, _ => rfl
    | 6, _ => rfl
  rw [e] at h
  rw [show 2 * R = 2 + 7 * ((2 * R - 2) / 7) + (2 * R - 2) % 7 by omega,
    show 6 * R + 2 + (2 + 7 * ((2 * R - 2) / 7) + (2 * R - 2) % 7 - 2) / 7
      = 8 + 3 * ((2 * R - 2) % 7) + (2 * R - 2) / 7 * 22 by omega]
  exact h

/-- The matching DRAM optimum: `4 * S + 6 * R + 2 + (2 * R - 2) / 7`. -/
theorem qopt_two_two {P : Params} (hd : P.d = 2) (hL : P.L = 2) (hb : P.b = 1) (hR : 1 ≤ P.R)
    (hS : 1 ≤ P.S) (hg : P.greenWeights = false) (hp : 6 * P.S ≤ P.p) :
    QOpt P (4 * P.S + 6 * P.R + 2 + (2 * P.R - 2) / 7) := by
  obtain ⟨d, L, R, S, b, p, g⟩ := P
  dsimp only at hd hL hb hR hS hg hp ⊢
  subst hd hL hb
  have h := qopt_iff_hopt (P := ⟨2, 2, R, S, 1, p, g⟩) (Nat.le_refl 2) (Nat.le_refl 2) hR hS hg hp
    _ (hopt_two_two hR)
  dsimp only at h
  rw [show 4 * S + 6 * R + 2 + (2 * R - 2) / 7 = 2 * 2 * S + (6 * R + 2 + (2 * R - 2) / 7) by omega]
  exact h

/-- At ten layers the exact optimum `33` lies strictly between the cut bound `32` and the
layer-barrier optimum `34`. -/
theorem two_two_five :
    HOpt 2 2 10 2 33 ∧ HOptBarrier 2 2 10 2 34 ∧ 2 * 5 * 2 * 2 - 1 * ceilDiv (2 * 5 - 2) (2 - 1) = 32 :=
  ⟨hopt_two_two (R := 5) (Nat.succ_pos _),
    hopt_barrier (R := 5) (Nat.le_refl 2) (Nat.le_refl 2) (Nat.succ_pos _), rfl⟩

/-! ### Every fixed `(d, L, K)` -/

/-- **Eventual affine periodicity.**  For every fixed `(d, L, K)` the exact one-sample optimum,
as a function of the number of layers, is eventually affine periodic.  No irreducibility is
assumed. -/
theorem eventually_affine_periodic {d L K : Nat} (hd : 1 ≤ d) (hL : 1 ≤ L) (hK : 1 ≤ K) :
    ∃ f : Nat → Nat, (∀ T, HOpt d L T K (f T)) ∧
      ∃ s p Δ, 0 < p ∧ ∀ j, s ≤ j → f (j + p) = f j + Δ := by
  obtain ⟨s, p, D, hp, _, h⟩ := hopt_eventually_periodic hd hL hK
  exact ⟨Hopt d L K, fun T => (hopt_spec hd ⟨_, hcost_exists hK⟩).2, s, p, D, hp, h⟩

end W1
