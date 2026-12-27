/-
Pins the exact statements of the headline theorems.  Every `example` below repeats the full type,
so a weakened statement in the library makes this file fail to elaborate.
-/
import WeightBypassPebbling

namespace W1.CheckSignatures
open W1

/-! ### Definitions the statements rest on -/

example (A : Nat → Prop) (m : Nat) : IsMin A m ↔ (A m ∧ ∀ n, A n → m ≤ n) := Iff.rfl
example (a b : Nat) : ceilDiv a b = (a + b - 1) / b := rfl
example (P : Params) : P.T = P.L * P.R ∧ P.K = P.b + 1 ∧ P.M1 = 3 + P.b := ⟨rfl, rfl, rfl⟩
example (P : Params) (σ : Mem) :
    Complete P σ ↔ ∀ s, s < P.S → ∀ i, i < P.d → Val.acc s (P.T - 1) i P.d ∈ σ.blue := Iff.rfl
example (P : Params) (ms : List Move) :
    Schedule P ms ↔ ∃ τ, Exec P (Mem.init P) ms τ ∧ Complete P τ := Iff.rfl
example (P : Params) (q : Nat) :
    QOpt P q ↔ IsMin (fun n => ∃ ms, Schedule P ms ∧ dramCost ms = n) q := Iff.rfl
example (P : Params) (σ : Mem) (v : Val) :
    Enabled P σ (.toGreen v) ↔ v ∈ σ.sram ∧ (v.isWeight = true → P.greenWeights = true) := Iff.rfl
example (P : Params) (σ : Mem) (v : Val) :
    Enabled P σ (.readGreen v) ↔ v ∈ σ.blue ∧ (v.isWeight = true → P.greenWeights = true) := Iff.rfl
example (P : Params) (σ : Mem) (s t i k : Nat) :
    Enabled P σ (.mac s t i k) ↔ (s < P.S ∧ t < P.T ∧ i < P.d ∧ k < P.d) ∧
      Val.weight (t % P.L) i k ∈ σ.sram ∧ operand P.d s t k ∈ σ.sram ∧ Val.acc s t i k ∈ σ.sram :=
  Iff.rfl
example (d L T K h : Nat) : HOpt d L T K h ↔
    IsMin (fun h => ∃ o, IsTopo d T o ∧ ∃ E, Serve K [] (o.map (Mac.page L)) h E) h := Iff.rfl
example (d L T K h : Nat) : HOptBarrier d L T K h ↔
    IsMin (fun h => ∃ o, IsTopo d T o ∧ IsBarrier d T o ∧
      ∃ E, Serve K [] (o.map (Mac.page L)) h E) h := Iff.rfl

/-! ### Theorem E2.1 -/

example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → P.greenWeights = false →
    ∀ {ms : List Move}, Schedule P ms →
      ∃ n, HCost P.d P.L P.T P.K n ∧ 2 * P.d * P.S + n ≤ dramCost ms := @project_lower
example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → 3 * P.d * P.S ≤ P.p →
    ∀ {n : Nat}, HCost P.d P.L P.T P.K n → ∃ ms, Schedule P ms ∧ dramCost ms = 2 * P.d * P.S + n ∧
      (∀ s, s < P.S → ∀ k, k < P.d → ms.count (.read (.input s k)) = 1) ∧
      (∀ s, s < P.S → ∀ i, i < P.d → ms.count (.write (output P s i)) = 1) := @lift_upper
example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → P.greenWeights = false →
    3 * P.d * P.S ≤ P.p → ∀ h, QOpt P (2 * P.d * P.S + h) ↔ HOpt P.d P.L P.T P.K h := @qopt_iff
example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → P.greenWeights = false →
    3 * P.d * P.S ≤ P.p → HOpt P.d P.L P.T P.K (Hopt P.d P.L P.K P.T) ∧
      QOpt P (2 * P.d * P.S + Hopt P.d P.L P.K P.T) := @qopt_exact
example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → P.greenWeights = true →
    P.L * P.d * P.d + 3 * P.d * P.S ≤ P.p → QOpt P (2 * P.d * P.S + P.L * P.d * P.d) := @green_qopt
example : ∀ {P : Params}, 2 ≤ P.d → 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → P.greenWeights = false →
    P.b = 0 → 3 * P.d * P.S ≤ P.p → QOpt P (2 * P.d * P.S + P.T * P.d * P.d) := @bypass_qopt
example : ∀ {d L S p : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ S → L * d * d + 3 * d * S ≤ p → ∀ c,
    ∃ R₀, ∀ R, R₀ ≤ R → ∃ q q',
      QOpt { d, L, R, S, b := 0, p, greenWeights := true } q ∧
      QOpt { d, L, R, S, b := 0, p, greenWeights := false } q' ∧ c * q < q' := @bypass_unbounded

/-! ### Theorem E2.2 -/

example : ∀ {L R : Nat}, L * (R - 1) = 0 → mBarrier L R = 0 := @mBarrier_zero
example : ∀ {L R : Nat}, 2 ≤ L → 0 < L * (R - 1) → 1 ≤ mBarrier L R ∧
    (mBarrier L R - 1) * (L - 1) + (mBarrier L R - 1) / 2 ≤ L * (R - 1) - 1 ∧
    ∀ s, 1 ≤ s → (s - 1) * (L - 1) + (s - 1) / 2 ≤ L * (R - 1) - 1 → s ≤ mBarrier L R :=
  @mBarrier_spec
example : mBarrier 2 5 = 6 ∧ mBarrier 2 3 = 3 ∧ mBarrier 2 20 = 26 ∧ mBarrier 3 10 = 11 :=
  mBarrier_values
example : ∀ {b : Nat} {p : Bool} {xs : List Nat}, LegalGaps b p xs →
    xs.length * b + (xs.length + p.toNat) / 2 ≤ xs.sum := @legalGaps_lower
example : ∀ {d L T : Nat}, 2 ≤ L → ∀ {o : List Mac}, IsTopo d T o → ∀ {C : Nat → List Page},
    Barrier.Trace L 2 o C → ∀ {x x' : Mac}, Barrier.Saved d L T o C x → Barrier.Saved d L T o C x' →
    x ≠ x' → x.layer ≤ x'.layer → x.layer + (L - 1) ≤ x'.layer := @barrier_gap_ge
example : ∀ {d L R : Nat}, 2 ≤ L → ∀ {o : List Mac}, IsTopo d (L * R) o → IsBarrier d (L * R) o →
    ∀ {C : Nat → List Page}, Barrier.Trace L 2 o C → ∀ {x x' : Mac},
    Barrier.Saved d L (L * R) o C x → Barrier.Saved d L (L * R) o C x' →
    x'.layer = x.layer + (L - 1) → x.col = 0 ∧ x'.col + 1 = d := @barrier_tight_columns
example : ∀ {d L R h : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R → HCostBarrier d L (L * R) 2 h →
    L * R * d * d - mBarrier L R ≤ h := @barrier_lower
example : ∀ {d L R : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R →
    HOptBarrier d L (L * R) 2 (L * R * d * d - mBarrier L R) := @hopt_barrier
example : ∀ {d L R b h : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R → HCost d L (L * R) (b + 1) h →
    L * R * d * d - b * ceilDiv (L * R - L) (L - 1) ≤ h := @fusion_cut
example : ∀ {d L R b r : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R → 1 ≤ r → r < d →
    (3 ≤ L ∧ b ≤ r * (d - r)) ∨ (L = 2 ∧ b ≤ r * ((d - r) / 2)) →
    HOpt d L (L * R) (b + 1) (L * R * d * d - b * ceilDiv (L * R - L) (L - 1)) := @hopt_fused
example : ∀ {d L R : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R → d ≠ 2 ∨ L ≠ 2 →
    HOpt d L (L * R) 2 (L * R * d * d - ceilDiv (L * R - L) (L - 1)) := @hopt_fused_one
example : ∀ {d L R : Nat}, 2 ≤ d → 2 ≤ L → 1 ≤ R → d ≠ 2 ∨ L ≠ 2 →
    ∃ f g, HOpt d L (L * R) 2 f ∧ HOptBarrier d L (L * R) 2 g ∧ f ≤ g ∧
      L * (R - 1) ≤ (L - 1) * (2 * L - 1) * (g - f) + 2 * ((L - 1) * (L - 1)) ∧
      (2 * ((L - 1) * (L - 1)) < L * (R - 1) → f < g) := @fusion_separation
example : ∀ {d L : Nat}, 2 ≤ d → 2 ≤ L → d ≠ 2 ∨ L ≠ 2 → ∀ c, ∃ R₀, ∀ R, R₀ ≤ R →
    ∃ f g, HOpt d L (L * R) 2 f ∧ HOptBarrier d L (L * R) 2 g ∧ f + c < g := @fusion_gap_unbounded
example : (HOpt 3 2 6 2 50 ∧ HOptBarrier 3 2 6 2 51) ∧
    (HOpt 3 2 40 2 322 ∧ HOptBarrier 3 2 40 2 334) ∧
    (HOpt 2 3 30 2 106 ∧ HOptBarrier 2 3 30 2 109) := fusion_instances

/-! ### Theorem E2.3 -/

example : ∀ T K h, HOpt 2 2 T K h ↔ minZero (stepN K T start) = some h := hopt_two_iff
example : ∀ {K s p Δ : Nat} {v₀ : Profile}, stepN K p (stepN K s v₀) = (stepN K s v₀).shift Δ →
    ∀ q r, minZero (stepN K (s + p * q + r) v₀) = (minZero (stepN K (s + r) v₀)).map (· + q * Δ) :=
  @minZero_periodic
example {K s p Δ : Nat} {ms : List Nat} {c : Nat} (h : PeriodRow K s p Δ ms c) :
    stepN K p (stepN K s start) = (stepN K s start).shift Δ ∧ ms.length = s + p ∧
    (∀ j, j < s + p → HOpt 2 2 j K (ms.getD j 0)) ∧ (stepN K s start).size = c :=
  ⟨h.period, h.length, h.optimum, h.size⟩
example : PeriodRow 1 1 1 4 [0, 4] 5 ∧
    PeriodRow 2 2 7 22 [0, 4, 8, 11, 14, 17, 20, 23, 26] 34 ∧
    PeriodRow 3 6 5 12 [0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26] 99 ∧
    PeriodRow 4 5 4 7 [0, 4, 8, 9, 10, 12, 14, 16, 17] 160 ∧
    PeriodRow 5 6 6 7 [0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18] 155 ∧
    PeriodRow 6 5 7 5 [0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14] 90 ∧
    PeriodRow 7 2 3 1 [0, 4, 8, 8, 8] 29 ∧
    PeriodRow 8 2 1 0 [0, 4, 8] 4 := period_table
example : ∀ {R : Nat}, 1 ≤ R → HOpt 2 2 (2 * R) 2 (6 * R + 2 + (2 * R - 2) / 7) := @hopt_two_two
example : ∀ {P : Params}, P.d = 2 → P.L = 2 → P.b = 1 → 1 ≤ P.R → 1 ≤ P.S →
    P.greenWeights = false → 6 * P.S ≤ P.p →
    QOpt P (4 * P.S + 6 * P.R + 2 + (2 * P.R - 2) / 7) := @qopt_two_two
example : HOpt 2 2 10 2 33 ∧ HOptBarrier 2 2 10 2 34 ∧
    2 * 5 * 2 * 2 - 1 * ceilDiv (2 * 5 - 2) (2 - 1) = 32 := two_two_five
example (d K : Nat) : trimBound d K = d * (d - 1) + K := rfl
example {X : Type} (S : List X) (C : Nat) (v : X → Option Nat) (x : X) : trim S C v x =
    match minL S v, v x with
    | some m, some a => if a ≤ m + C then some a else none
    | _, _ => none := rfl
example : ∀ {d L K : Nat}, 1 ≤ K → ∀ {h : Nat}, 1 ≤ h → ∀ v : BState → Option Nat,
    profileOpt d L K h (trim (bstates d L K) (trimBound d K) v) = profileOpt d L K h v :=
  @trim_preserves
example : ∀ {d L K : Nat}, 1 ≤ d → 1 ≤ L → 1 ≤ K → ∀ j {h : Nat}, 1 ≤ h →
    profileOpt d L K h (trimmedProfile d L K j) = some (Hopt d L K (j + h + 1)) :=
  @trimmedProfile_opt
example : ∀ {d L K : Nat}, 1 ≤ d → 1 ≤ L → 1 ≤ K →
    ∃ s p Δ, 0 < p ∧ s + p ≤ (trimBound d K + 2) ^ (bstates d L K).length + 2 ∧
      ∀ j, s ≤ j → Hopt d L K (j + p) = Hopt d L K j + Δ := @hopt_eventually_periodic
example : ∀ {d L K : Nat}, 1 ≤ d → 1 ≤ L → 1 ≤ K →
    ∃ f : Nat → Nat, (∀ T, HOpt d L T K (f T)) ∧
      ∃ s p Δ, 0 < p ∧ ∀ j, s ≤ j → f (j + p) = f j + Δ := @eventually_affine_periodic

/-! ### Theorem E1.1 -/
open W1.Spill

example (P : SParams) (H b : Nat) : BOpt P H b ↔
    IsMin (fun n => ∃ ms, Spill.Schedule P ms ∧ loads ms = H ∧ writes ms + reads ms = n) (2 * b) :=
  Iff.rfl
example (w a : Nat) (ms : List SMove) :
    bytes w a ms = w * loads ms + a * (writes ms + reads ms) := rfl
example (L R S N H : Nat) : bStar L R S N H =
    max (S * (L * R - 1) - N * (L * (H / L) - 1) - N * (H % L - 1))
      ((L - 1) * (S * R) - (L - 1) * (N * (H / L)) - N * (H % L - 1)) := rfl
example (L R S N w a : Nat) :
    streamCost L R S N w a = w * (L * R) + 2 * a * ((S - N) * (L * R - 1)) := rfl
example (L R G S N w a : Nat) : hybridCost L R G S N w a =
    w * (L * ((R - 1) * G + 1)) + 2 * a * ((S - N) * (L - 1)) := rfl
example (L R G w : Nat) : pinnedCost L R G w = w * (L * R * G) := rfl
example : ∀ {P : SParams}, 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.S → ∀ {ms : List SMove}, Spill.Schedule P ms →
    ∀ {r t : Nat}, t < P.L → loads ms ≤ P.L * r + t →
    P.S * (P.T - 1) ≤ min (writes ms) (reads ms) + P.N * (P.L * r - 1) + P.N * (t - 1) ∧
    (P.L - 1) * (P.S * P.R)
      ≤ min (writes ms) (reads ms) + (P.L - 1) * (P.N * r) + P.N * (t - 1) := @spill_lower
example : ∀ (q : Nat → Nat) {L m : Nat}, m < L → (∀ i, i < L → q i ≤ q m) →
    sumTo (L - 1) (fun i => min (q i) (q (i + 1))) + q m ≤ sumTo L q := @path_variation
example : ∀ (q : Nat → Nat) {L : Nat}, 1 ≤ L → (∃ i, i < L ∧ ∃ j, j < L ∧ q i ≠ q j) →
    sumTo (L - 1) (fun i => min (q i) (q (i + 1))) + min (q (L - 1)) (q 0) + 1 ≤ sumTo L q :=
  @cycle_variation_strict
example : ∀ {P : SParams}, 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.k → ∀ {G H : Nat}, 1 ≤ G → P.S = G * P.N →
    P.T ≤ H → BOpt P H (bStar P.L P.R P.S P.N H) := @bopt_divisible
example : ∀ {P : SParams}, 2 ≤ P.L → 1 ≤ P.R → 1 ≤ P.k → ∀ {G w a : Nat}, 1 ≤ G →
    P.S = G * P.N → 1 ≤ w → 1 ≤ a →
    IsMin (fun n => ∃ ms, Spill.Schedule P ms ∧ bytes w a ms = n)
      (min (streamCost P.L P.R P.S P.N w a)
        (min (hybridCost P.L P.R G P.S P.N w a) (pinnedCost P.L P.R G w))) := @frontier_hull
example : ∀ {L R G N : Nat}, 2 ≤ L → 1 ≤ R → 1 ≤ G → 1 ≤ N →
    bStar L R (G * N) N (L * R) = (G * N - N) * (L * R - 1) ∧
    bStar L R (G * N) N (L * ((R - 1) * G + 1)) = (G * N - N) * (L - 1) ∧
    bStar L R (G * N) N (L * R * G) = 0 := @hull_vertices
example : ∀ {L R G N w a : Nat}, 2 ≤ L → 2 ≤ R → 2 ≤ G → 1 ≤ N → 1 ≤ w → 1 ≤ a →
    ((2 * a * N * (L - 1) < w * L ∧ w < 2 * a * N) ↔
      (hybridCost L R G (G * N) N w a < streamCost L R (G * N) N w a ∧
        hybridCost L R G (G * N) N w a < pinnedCost L R G w)) := @hybrid_window

/-! ### Theorem E1.2 -/

example (L S N H : Nat) : bOne L S N H = (L - 1) * (S - N * (H / L)) -
    (if 1 ≤ H % L then H % L - 1 else 0) * min (S - N * (H / L)) N := bOne_eq L S N H
example (L h H : Nat) : bTwo L h H =
    if H < 3 * L then h * (2 * L - max 1 (H - 2 * L)) else if H < 4 * L then h else 0 := rfl
example : ∀ {P : SParams}, 2 ≤ P.L → P.R = 1 → 1 ≤ P.k → 1 ≤ P.S → ∀ {H : Nat}, P.T ≤ H →
    BOpt P H (bOne P.L P.S P.N H) := @bopt_one
example : ∀ {P : SParams}, 2 ≤ P.L → P.R = 2 → 1 ≤ P.k → ∀ {h : Nat}, P.S = P.N + h → 1 ≤ h →
    2 * h ≤ P.N → ∀ {H : Nat}, P.T ≤ H → BOpt P H (bTwo P.L h H) := @bopt_two
example : Spill.Schedule ⟨3, 3, 3, 1, 1⟩ witness ∧ loads witness = 14 ∧ writes witness = 1 ∧
    reads witness = 1 := partial_pass_witness
example : bytes 3 4 witness = 50 ∧ 3 * 18 + 2 * 4 * 0 = 54 ∧ 3 * 12 + 2 * 4 * 2 = 52 ∧
    3 * 9 + 2 * 4 * 8 = 91 ∧ 50 < 54 ∧ 50 < 52 ∧ 50 < 91 := partial_pass_wins

/-! ### Corollary E3 -/

example (Q : Fork.FParams) (q : Nat) :
    Fork.groupCost Q q = Q.T * q + Q.P * max 1 (Q.B - q * (Q.N - 1)) := rfl
example : ∀ {Q : Fork.FParams}, 1 ≤ Q.P → 2 ≤ Q.L → 1 ≤ Q.R → 1 ≤ Q.B → 1 ≤ Q.N →
    ∀ {ms : List Fork.FMove}, Fork.Schedule Q ms →
      ∃ q, ceilDiv Q.B Q.N ≤ q ∧ q ≤ Q.B ∧ Fork.groupCost Q q ≤ Fork.loads ms := @Fork.fork_lower
example : ∀ {Q : Fork.FParams}, 1 ≤ Q.P → 2 ≤ Q.L → 1 ≤ Q.R → 1 ≤ Q.B → 1 ≤ Q.N →
    ∀ {q : Nat}, ceilDiv Q.B Q.N ≤ q → q ≤ Q.B →
      ∃ ms, Fork.Schedule Q ms ∧ Fork.loads ms = Fork.groupCost Q q := @Fork.fork_attain
example : ∀ {Q : Fork.FParams}, 1 ≤ Q.P → 2 ≤ Q.L → 1 ≤ Q.R → 1 ≤ Q.B → 1 ≤ Q.N →
    IsMin (fun n => ∃ ms, Fork.Schedule Q ms ∧ Fork.loads ms = n) (Fork.forkOpt Q) := @Fork.fork_opt

end W1.CheckSignatures
