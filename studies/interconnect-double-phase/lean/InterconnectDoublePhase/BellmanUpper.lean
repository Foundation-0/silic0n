import InterconnectDoublePhase.IntervalAntichain
import InterconnectDoublePhase.BellmanDual

/-
Pillar 3. Phase II upper bounds.

* `bellman_upper_telescopes`: one-step potential inequalities on a closed state set bound the
  exact `T`-step total of a causal policy.
* `double_phase_crossover_exact`: once `λ` passes an explicit value, that policy uses strictly
  less energy than every delay-insensitive codebook.
* `verifyPhase2Policy_sound`: the executable policy checker is sound for the full bus energy.

Rational `λ = β / α` is covered by the weighted versions (`α` = denominator, `β` = numerator).
-/
namespace InterconnectDoublePhase

/-! ### Telescoping upper bound -/

section upper
variable {σ : Type _} {M : Nat}

/-- Total cost of a stationary policy over all `M^T` message sequences: in state `i`, message `m`
moves to `pol i m` at cost `edge i (pol i m)`. -/
def policyCost (pol : σ → Fin M → σ) (edge : σ → σ → Int) (i₀ : σ) (T : Nat) : Int :=
  totalCost (fun _ m => m) pol (fun i m => edge i (pol i m)) [] i₀ T

theorem pathCost_linear {α : Type _} (enc : List (Fin M) → Fin M → α) (step : σ → α → σ)
    (x y : Int) (c₁ c₂ c₃ : σ → α → Int) (h : ∀ a z, c₃ a z = x * c₁ a z + y * c₂ a z) :
    ∀ (ms : List (Fin M)) (hist : List (Fin M)) (a : σ),
      pathCost enc step c₃ hist a ms
        = x * pathCost enc step c₁ hist a ms + y * pathCost enc step c₂ hist a ms
  | [], _, _ => by simp only [pathCost, Int.mul_zero, Int.add_zero]
  | m :: ms, hist, a => by
    simp only [pathCost]
    rw [pathCost_linear enc step x y c₁ c₂ c₃ h ms, h, Int.mul_add, Int.mul_add]
    omega

theorem totalCost_linear {α : Type _} (enc : List (Fin M) → Fin M → α) (step : σ → α → σ)
    (x y : Int) (c₁ c₂ c₃ : σ → α → Int) (h : ∀ a z, c₃ a z = x * c₁ a z + y * c₂ a z)
    (hist : List (Fin M)) (a : σ) (T : Nat) :
    totalCost enc step c₃ hist a T
      = x * totalCost enc step c₁ hist a T + y * totalCost enc step c₂ hist a T := by
  unfold totalCost
  rw [← lsum_mul, ← lsum_mul, ← lsum_add]
  exact lsum_congr (fun ms _ => pathCost_linear enc step x y c₁ c₂ c₃ h ms hist a)

/-- Upper telescoping for a single cost on any state type. -/
theorem bellman_upper_single (pol : σ → Fin M → σ) (edge : σ → σ → Int) (V : σ → Int)
    (B U sp : Int) (hsp : ∀ a b, V a - V b ≤ sp)
    (hstep : ∀ i, lsum (fun m => B * edge i (pol i m) + V (pol i m) - V i) (List.finRange M) ≤ U)
    (i₀ : σ) (T : Nat) :
    B * policyCost pol edge i₀ T ≤ (T : Int) * (M : Int) ^ (T - 1) * U + (M : Int) ^ T * sp := by
  have h := bellman_lower_telescopes (M := M) (fun _ m => m) pol
    (fun i m => -1 * edge i (pol i m)) (fun _ c => c = fun m => m) (fun i => -V i) B (-U) sp
    (fun a b => by have := hsp b a; omega)
    (fun i c hc => by
      subst hc
      have h1 := hstep i
      have h2 : lsum (fun m => B * (-1 * edge i (pol i m)) + -V (pol i m) - -V i) (List.finRange M)
          = -1 * lsum (fun m => B * edge i (pol i m) + V (pol i m) - V i) (List.finRange M) := by
        rw [← lsum_mul]
        refine lsum_congr (fun m _ => ?_)
        rw [Int.mul_left_comm]; omega
      rw [h2]; omega)
    i₀ (fun _ => rfl) T
  rw [totalCost_linear (fun _ m => m) pol (-1) 0 (fun i m => edge i (pol i m)) (fun _ _ => 0)
    (fun i m => -1 * edge i (pol i m)) (fun _ _ => by omega)] at h
  unfold policyCost
  rw [Int.zero_mul, Int.add_zero, Int.mul_left_comm, Int.mul_neg] at h
  omega

/-- Upper telescoping with weights `α, β ≥ 0` on the two costs, for any state type. -/
theorem bellman_upper_weighted (pol : σ → Fin M → σ) (edgeEinf edgeW edgeE : σ → σ → Int)
    (Vi Vw : σ → Int) (B U_inf U_w spi spw : Int)
    (hspi : ∀ a b, Vi a - Vi b ≤ spi) (hspw : ∀ a b, Vw a - Vw b ≤ spw)
    (hinf : ∀ i, lsum (fun m => B * edgeEinf i (pol i m) + Vi (pol i m) - Vi i)
      (List.finRange M) ≤ U_inf)
    (hw : ∀ i, lsum (fun m => B * edgeW i (pol i m) + Vw (pol i m) - Vw i)
      (List.finRange M) ≤ U_w)
    (α β : Int) (hα : 0 ≤ α) (hβ : 0 ≤ β)
    (hE : ∀ i m, edgeE i (pol i m) = α * edgeW i (pol i m) + β * edgeEinf i (pol i m))
    (i₀ : σ) (T : Nat) :
    B * policyCost pol edgeE i₀ T
      ≤ (T : Int) * (M : Int) ^ (T - 1) * (α * U_w + β * U_inf)
        + (M : Int) ^ T * (α * spw + β * spi) := by
  have h1 := Int.mul_le_mul_of_nonneg_left
    (bellman_upper_single pol edgeW Vw B U_w spw hspw hw i₀ T) hα
  have h2 := Int.mul_le_mul_of_nonneg_left
    (bellman_upper_single pol edgeEinf Vi B U_inf spi hspi hinf i₀ T) hβ
  have h3 : policyCost pol edgeE i₀ T
      = α * policyCost pol edgeW i₀ T + β * policyCost pol edgeEinf i₀ T :=
    totalCost_linear _ _ _ _ _ _ _ hE _ _ _
  rw [h3]
  rw [Int.mul_add] at h1 h2
  rw [Int.mul_add, Int.mul_add, Int.mul_add, Int.mul_left_comm B, Int.mul_left_comm B,
    Int.mul_left_comm _ α, Int.mul_left_comm _ β, Int.mul_left_comm _ α, Int.mul_left_comm _ β]
  omega

end upper

/-- **Upper telescoping.** If every state of a closed set satisfies both potential inequalities
and every transition has energy `w + λ einf` (no opposite adjacent switching), then for every
`λ ≥ 0`, horizon `T ≥ 1` and start state, the exact total over all `M^T` message sequences obeys
`B * total ≤ T M^(T-1) (U_w + λ U_inf) + M^T (span Vw + λ span Vi)`. -/
theorem bellman_upper_telescopes {S M : Nat} (pol : Fin S → Fin M → Fin S)
    (edgeEinf edgeW edgeE : Fin S → Fin S → Int) (Vi Vw : Fin S → Int)
    (B U_inf_num U_w_num : Int) (_hB : 0 < B)
    (hinf : ∀ i, lsum (fun m => B * edgeEinf i (pol i m) + Vi (pol i m) - Vi i)
      (List.finRange M) ≤ U_inf_num)
    (hw : ∀ i, lsum (fun m => B * edgeW i (pol i m) + Vw (pol i m) - Vw i)
      (List.finRange M) ≤ U_w_num)
    (lam : Int) (hlam : 0 ≤ lam)
    (hE : ∀ i m, edgeE i (pol i m) = edgeW i (pol i m) + lam * edgeEinf i (pol i m))
    (T : Nat) (_hT : 1 ≤ T) (i₀ : Fin S) :
    B * policyCost pol edgeE i₀ T
      ≤ (T : Int) * (M : Int) ^ (T - 1) * (U_w_num + lam * U_inf_num)
        + (M : Int) ^ T * (span Vw + lam * span Vi) := by
  have h := bellman_upper_weighted pol edgeEinf edgeW edgeE Vi Vw B U_inf_num U_w_num
    (span Vi) (span Vw) (sub_le_span Vi) (sub_le_span Vw) hinf hw 1 lam (by decide) hlam
    (fun i m => by rw [hE, Int.one_mul]) i₀ T
  rwa [Int.one_mul, Int.one_mul] at h

/-! ### Crossover -/

/-- The slope comparison, for `λ = β / α`. -/
theorem crossover_slope (B K U_inf U_w α β : Int)
    (hx : α * (U_w - B * K) < β * (2 * B * K - U_inf)) :
    α * U_w + β * U_inf < B * K * (α + 2 * β) := by
  rw [Int.mul_sub, Int.mul_sub] at hx
  rw [Int.mul_add, Int.mul_comm (B * K) α]
  have h : B * K * (2 * β) = β * (2 * B * K) := by
    rw [Int.mul_comm, Int.mul_comm 2 β, Int.mul_assoc, Int.mul_assoc 2 B K]
  omega

/-- From a strict per-step gap to a strict gap at an explicit finite horizon. -/
theorem strict_at_horizon (M T : Nat) (hM : 1 ≤ M) (hT : 1 ≤ T) (X Y sp Z : Int)
    (h : Z ≤ (T : Int) * (M : Int) ^ (T - 1) * X + (M : Int) ^ T * sp)
    (hT' : (M : Int) * sp < (T : Int) * (Y - X)) :
    Z < (T : Int) * (M : Int) ^ (T - 1) * Y := by
  have hp : 0 < (M : Int) ^ (T - 1) := Int.pow_pos (by omega)
  have h1 := Int.mul_lt_mul_of_pos_left hT' hp
  have h2 : (M : Int) ^ T = (M : Int) ^ (T - 1) * M := by
    rw [← Int.pow_succ]; congr 1; omega
  rw [h2, Int.mul_assoc ((M : Int) ^ (T - 1))] at h
  generalize (M : Int) ^ (T - 1) = P at *
  have e : P * ((T : Int) * (Y - X)) = (T : Int) * P * Y - (T : Int) * P * X := by
    rw [Int.mul_sub, Int.mul_sub, ← Int.mul_assoc, ← Int.mul_assoc, Int.mul_comm P T]
  rw [e] at h1
  omega

/-- **Crossover, weighted form.** `λ = β / α` with `α > 0`, `β ≥ 0`. If the policy's coupling
slope beats the universal delay-insensitive slope, `U_inf < 2B(2M-n)`, and `λ` is past the
explicit crossover, then

1. the policy's per-step bound is strictly below the universal floor (stated with the positive
   denominators `M B α` cleared), and
2. at every horizon `T` past an explicit length, the policy's exact total over all `M^T`
   sequences is strictly below `T M^(T-1)` times the one-step energy of *any* antichain codebook
   of size `M` from *any* bus state. -/
theorem double_phase_crossover_weighted {σ : Type _} {n M : Nat} (hn : 1 ≤ n) (hM : 1 ≤ M)
    (pol : σ → Fin M → σ) (edgeEinf edgeW edgeE : σ → σ → Int) (Vi Vw : σ → Int)
    (B U_inf U_w spi spw : Int) (hB : 0 < B)
    (hspi : ∀ a b, Vi a - Vi b ≤ spi) (hspw : ∀ a b, Vw a - Vw b ≤ spw)
    (hinf : ∀ i, lsum (fun m => B * edgeEinf i (pol i m) + Vi (pol i m) - Vi i)
      (List.finRange M) ≤ U_inf)
    (hw : ∀ i, lsum (fun m => B * edgeW i (pol i m) + Vw (pol i m) - Vw i)
      (List.finRange M) ≤ U_w)
    (α β : Int) (hα : 0 < α) (hβ : 0 ≤ β)
    (hE : ∀ i m, edgeE i (pol i m) = α * edgeW i (pol i m) + β * edgeEinf i (pol i m))
    (hx : α * (U_w - B * (2 * M - n)) < β * (2 * B * (2 * M - n) - U_inf)) :
    α * U_w + β * U_inf < B * (2 * M - n) * (α + 2 * β) ∧
    ∀ (T : Nat), 1 ≤ T →
      (M : Int) * (α * spw + β * spi)
        < T * (B * (2 * M - n) * (α + 2 * β) - (α * U_w + β * U_inf)) →
      ∀ (i₀ : σ) (u : Nat → Bool) (C : List (Mask n)), C.length = M → Antichain n C →
        policyCost pol edgeE i₀ T
          < (T : Int) * (M : Int) ^ (T - 1) * lsum (fun m => E_ab n α β u (flip u m.ext)) C := by
  have hslope := crossover_slope B (2 * M - n) U_inf U_w α β hx
  refine ⟨hslope, fun T hT hTT i₀ u C hC hA => ?_⟩
  have h1 := bellman_upper_weighted pol edgeEinf edgeW edgeE Vi Vw B U_inf U_w spi spw hspi hspw
    hinf hw α β (Int.le_of_lt hα) hβ hE i₀ T
  have h2 := strict_at_horizon M T hM hT _ _ _ _ h1 hTT
  have h3 := universal_di_energy_floor_ab n hn α β (Int.le_of_lt hα) hβ u C hA
  rw [hC] at h3
  have hp : 0 ≤ (T : Int) * (M : Int) ^ (T - 1) :=
    Int.mul_nonneg (Int.natCast_nonneg T) (pow_nonneg' M _)
  have h4 := Int.mul_le_mul_of_nonneg_left (Int.mul_le_mul_of_nonneg_left h3 hp) (Int.le_of_lt hB)
  rw [Int.mul_assoc B, Int.mul_left_comm _ B] at h2
  exact Int.lt_of_mul_lt_mul_left (Int.lt_of_lt_of_le h2 h4) (Int.le_of_lt hB)

/-- **Exact finite-`λ` crossover.** Integer `λ ≥ 0` past the crossover: the per-step bound
`(U_w + λ U_inf) / (M B)` is strictly below the universal floor `(2M-n)(1+2λ) / M`
(denominators `M B > 0` cleared), and the exact totals are strictly ordered at every horizon past
an explicit length, against every delay-insensitive codebook. -/
theorem double_phase_crossover_exact {S n M : Nat} (hn : 1 ≤ n) (hM : n ≤ M)
    (pol : Fin S → Fin M → Fin S) (edgeEinf edgeW edgeE : Fin S → Fin S → Int)
    (Vi Vw : Fin S → Int) (B U_inf_num U_w_num : Int) (hB : 0 < B)
    (hinf : ∀ i, lsum (fun m => B * edgeEinf i (pol i m) + Vi (pol i m) - Vi i)
      (List.finRange M) ≤ U_inf_num)
    (hw : ∀ i, lsum (fun m => B * edgeW i (pol i m) + Vw (pol i m) - Vw i)
      (List.finRange M) ≤ U_w_num)
    (_hbeat : U_inf_num < 2 * B * (2 * M - n)) (lam : Int) (hlam : 0 ≤ lam)
    (hE : ∀ i m, edgeE i (pol i m) = edgeW i (pol i m) + lam * edgeEinf i (pol i m))
    (hx : U_w_num - B * (2 * M - n) < lam * (2 * B * (2 * M - n) - U_inf_num)) :
    U_w_num + lam * U_inf_num < B * ((2 * M - n) * (1 + 2 * lam)) ∧
    ∀ (T : Nat), 1 ≤ T →
      (M : Int) * (span Vw + lam * span Vi)
        < T * (B * ((2 * M - n) * (1 + 2 * lam)) - (U_w_num + lam * U_inf_num)) →
      ∀ (i₀ : Fin S) (u : Nat → Bool) (C : List (Mask n)), C.length = M → Antichain n C →
        policyCost pol edgeE i₀ T
          < (T : Int) * (M : Int) ^ (T - 1) * lsum (fun m => E_lam n lam u (flip u m.ext)) C := by
  have h := double_phase_crossover_weighted hn (Nat.le_trans hn hM) pol edgeEinf edgeW edgeE Vi Vw
    B U_inf_num U_w_num (span Vi) (span Vw) hB (sub_le_span Vi) (sub_le_span Vw) hinf hw 1 lam
    (by decide) hlam (fun i m => by rw [hE, Int.one_mul]) (by rwa [Int.one_mul])
  simp only [Int.one_mul, Int.mul_assoc, E_ab_one] at h ⊢
  exact h

/-- Such a `λ` always exists once the slope is beaten, so the crossover is finite. -/
theorem crossover_exists (B K U_inf U_w : Int) (hbeat : U_inf < 2 * B * K) :
    ∃ lam₀ : Int, 0 ≤ lam₀ ∧ ∀ lam, lam₀ ≤ lam → U_w - B * K < lam * (2 * B * K - U_inf) := by
  refine ⟨pos (U_w - B * K) + 1, by have := pos_nonneg (U_w - B * K); omega, fun lam hl => ?_⟩
  have h0 := pos_nonneg (U_w - B * K)
  have h1 := le_pos (U_w - B * K)
  have h2 := Int.mul_le_mul_of_nonneg_left (show 1 ≤ 2 * B * K - U_inf by omega)
    (show 0 ≤ lam by omega)
  omega

/-! ### Phase II policy checker -/

/-- Phase II certificate. State `i` is the word `A[i]`, the bus state read relative to the strobe
wire `s`. `Vi`, `Vw` are the integer potentials. -/
structure Phase2Cert where
  n : Nat
  s : Nat
  M : Nat
  B : Int
  A : Array Nat
  Vi : Array Int
  Vw : Array Int
  maxUi : Int
  minUi : Int
  maxUw : Int
  minUw : Int
  ViSpan : Int
  VwSpan : Int
  /-- The word with all `n` bits set, stored so that it is computed once. -/
  full : Nat := 2 ^ n - 1
  full_eq : full = 2 ^ n - 1 := by rfl

/-- Add to `acc` the number of ones among the lowest `k` bits of `x`. -/
def popc : Nat → Nat → Nat → Nat
  | 0, _, acc => acc
  | k + 1, x, acc => popc k (x / 2) (acc + x % 2)

theorem popc_eq (k : Nat) : ∀ x acc, popc k x acc = acc + cnt k x.testBit := by
  induction k with
  | zero => intro x acc; rfl
  | succ k ih =>
    intro x acc
    rw [popc, ih, cnt_succ_left]
    have h1 : (fun i => x.testBit (i + 1)) = (x / 2).testBit := by
      funext i; exact Nat.testBit_succ ..
    have h2 : (x.testBit 0).toNat = x % 2 := by
      rw [Nat.testBit_zero]
      have h3 : x % 2 = 0 ∨ x % 2 = 1 := by omega
      rcases h3 with h3 | h3 <;> rw [h3] <;> rfl
    rw [h1, h2]; omega

/-- Runs plus adjacent switching pairs equals weight. -/
theorem runs_add_adj (n : Nat) (m : Nat → Bool) :
    r (n + 1) m + cnt n (fun j => m j && m (j + 1)) = w (n + 1) m := by
  unfold r w
  induction n with
  | zero => simp only [cnt, rise]; cases m 0 <;> rfl
  | succ n ih =>
    have key : (rise m (n + 1)).toNat + (m n && m (n + 1)).toNat = (m (n + 1)).toNat := by
      unfold rise
      rw [Nat.add_sub_cancel, show (n + 1 == 0) = false from rfl, Bool.false_or]
      cases m n <;> cases m (n + 1) <;> rfl
    rw [show cnt (n + 1 + 1) (rise m) = cnt (n + 1) (rise m) + (rise m (n + 1)).toNat from rfl,
      show cnt (n + 1 + 1) m = cnt (n + 1) m + (m (n + 1)).toNat from rfl,
      show cnt (n + 1) (fun j => m j && m (j + 1))
        = cnt n (fun j => m j && m (j + 1)) + (m n && m (n + 1)).toNat from rfl]
    omega

namespace Phase2Cert

def S (c : Phase2Cert) : Nat := c.A.size
def word (c : Phase2Cert) (i : Nat) : Nat := c.A.getD i 0
def vi (c : Phase2Cert) (i : Nat) : Int := c.Vi.getD i 0
def vw (c : Phase2Cert) (i : Nat) : Int := c.Vw.getD i 0

/-- Mask word of the transition `i → j`: the two relative states, complemented. -/
def edge (c : Phase2Cert) (i j : Nat) : Nat := (c.word i ^^^ c.word j) ^^^ c.full

/-- Weight of the transition. -/
def edgeW (c : Phase2Cert) (i j : Nat) : Nat := popc c.n (c.edge i j) 0

/-- Coupling cost `2 r` of the transition. -/
def edgeR2 (c : Phase2Cert) (i j : Nat) : Nat :=
  let x := c.edge i j
  2 * (popc c.n x 0 - popc (c.n - 1) (x &&& (x >>> 1)) 0)

/-- The strobe flips, no adjacent pair switches in opposite directions, target in range. -/
def edgeOk (c : Phase2Cert) (i j : Nat) : Bool :=
  let x := c.edge i j
  let a := c.word i
  Nat.blt j c.S && x.testBit c.s && Nat.beq ((x &&& (x >>> 1)) &&& (a ^^^ (a >>> 1))) 0

/-- Target words strictly increase along the row, so the targets are distinct. -/
def incB (c : Phase2Cert) : List Nat → Bool
  | [] => true
  | [_] => true
  | i :: j :: l => Nat.blt (c.word i) (c.word j) && incB c (j :: l)

/-- All checks on the row of state `i`; `row` lists its `M` targets by increasing word. -/
def rowOk (c : Phase2Cert) (i : Nat) (row : List Nat) : Bool :=
  Nat.beq row.length c.M && c.incB row && row.all (c.edgeOk i)

def rowI (c : Phase2Cert) (i : Nat) (row : List Nat) : Int :=
  lsum (fun j => c.B * (c.edgeR2 i j : Int) + c.vi j - c.vi i) row

def rowW (c : Phase2Cert) (i : Nat) (row : List Nat) : Int :=
  lsum (fun j => c.B * (c.edgeW i j : Int) + c.vw j - c.vw i) row

/-- Both Bellman sums of a row, or `none` if a check fails. -/
def rowVal (c : Phase2Cert) (i : Nat) (row : List Nat) : Option (Int × Int) :=
  if c.rowOk i row then some (c.rowI i row, c.rowW i row) else none

/-- Row values of all states, computed in parallel blocks of 256 states. -/
def vals (c : Phase2Cert) (pol : Nat → List Nat) : List (Option (Int × Int)) :=
  let tasks := (List.range (c.S / 256 + 1)).map (fun k => Task.spawn (fun _ =>
    ((List.range 256).filter (fun t => Nat.blt (k * 256 + t) c.S)).map (fun t =>
      c.rowVal (k * 256 + t) (pol (k * 256 + t)))))
  tasks.flatMap Task.get

def valOk (c : Phase2Cert) : Option (Int × Int) → Bool
  | none => false
  | some (a, b) => decide (a ≤ c.maxUi) && decide (c.minUi ≤ a) && decide (b ≤ c.maxUw) &&
      decide (c.minUw ≤ b)

/-- All values of `V` lie in an interval of length `sp`. -/
def spanOk (V : Array Int) (S : Nat) (sp : Int) : Bool :=
  let hi := V.foldl max (V.getD 0 0)
  (List.range S).all (fun i => decide (V.getD i 0 ≤ hi) && decide (hi - sp ≤ V.getD i 0))

end Phase2Cert

def isVal (f : Int × Int → Int) (z : Int) : Option (Int × Int) → Bool
  | none => false
  | some p => decide (f p = z)

/-- **Phase II policy checker.** `pol i` lists the targets of state `i`; it may come from any
untrusted procedure. -/
def verifyPhase2Policy (c : Phase2Cert) (pol : Nat → List Nat) : Bool :=
  decide (0 < c.B) && Nat.ble 1 c.n && Nat.blt c.s c.n &&
  Nat.beq c.Vi.size c.S && Nat.beq c.Vw.size c.S &&
  (List.range c.S).all (fun i => Nat.blt (c.word i) (2 ^ c.n) && !(c.word i).testBit c.s) &&
  Phase2Cert.spanOk c.Vi c.S c.ViSpan && Phase2Cert.spanOk c.Vw c.S c.VwSpan &&
  (let vs := c.vals pol
   vs.all c.valOk && vs.any (isVal Prod.fst c.maxUi) && vs.any (isVal Prod.fst c.minUi) &&
     vs.any (isVal Prod.snd c.maxUw) && vs.any (isVal Prod.snd c.minUw))

/-! ### Soundness of the policy checker -/

theorem Phase2Cert.vals_mem (c : Phase2Cert) (pol : Nat → List Nat) (i : Nat) (hi : i < c.S) :
    c.rowVal i (pol i) ∈ c.vals pol := by
  refine List.mem_flatMap.2 ⟨_, List.mem_map.2 ⟨i / 256, List.mem_range.2 ?_, rfl⟩, ?_⟩
  · omega
  · refine List.mem_map.2 ⟨i % 256, List.mem_filter.2 ⟨List.mem_range.2 (by omega), ?_⟩, ?_⟩
    · exact Nat.ble_eq_true_of_le (show i / 256 * 256 + i % 256 + 1 ≤ c.S by omega)
    · rw [show i / 256 * 256 + i % 256 = i by omega]

theorem Phase2Cert.incB_lt (c : Phase2Cert) : ∀ (l : List Nat) (i : Nat),
    c.incB (i :: l) = true → ∀ j, j ∈ l → c.word i < c.word j
  | [], _, _, _, hj => nomatch hj
  | k :: l, i, h, j, hj => by
    have h := and_true' h
    have h1 : c.word i < c.word k := Nat.le_of_ble_eq_true h.1
    rcases List.mem_cons.1 hj with e | hj
    · subst e; exact h1
    · exact Nat.lt_trans h1 (c.incB_lt l k h.2 j hj)

theorem Phase2Cert.incB_tail (c : Phase2Cert) (i : Nat) (l : List Nat)
    (h : c.incB (i :: l) = true) : c.incB l = true := by
  cases l with
  | nil => rfl
  | cons j l => exact (and_true' h).2

/-- Different positions of an accepted row carry different words. -/
theorem Phase2Cert.incB_getD (c : Phase2Cert) : ∀ (l : List Nat), c.incB l = true →
    ∀ i j, i < j → j < l.length → c.word (l.getD i 0) < c.word (l.getD j 0)
  | [], _, _, _, _, hj => absurd hj (Nat.not_lt_zero _)
  | x :: l, h, i, j, hij, hj => by
    cases j with
    | zero => exact absurd hij (Nat.not_lt_zero _)
    | succ j =>
      have hj : j < l.length := Nat.lt_of_succ_lt_succ hj
      cases i with
      | zero =>
        refine c.incB_lt l x h _ ?_
        show l.getD j 0 ∈ l
        rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hj]
        exact List.getElem_mem hj
      | succ i =>
        exact c.incB_getD l (c.incB_tail x l h) i j (Nat.lt_of_succ_lt_succ hij) hj

/-- A sum over message indices is the sum over the row. -/
theorem lsum_finRange_getD {α : Type _} (d : α) (f : α → Int) : ∀ (l : List α) (M : Nat),
    l.length = M → lsum (fun m : Fin M => f (l.getD m.val d)) (List.finRange M) = lsum f l
  | [], M, h => by subst h; rfl
  | x :: l, M, h => by
    subst h
    show lsum _ (List.finRange (l.length + 1)) = _
    rw [List.finRange_succ, lsum_cons, lsum_map, lsum_cons]
    congr 1
    exact lsum_finRange_getD d f l _ rfl

/-- Next state index for message `m`. -/
def Phase2Cert.next (c : Phase2Cert) (pol : Nat → List Nat) (i : Fin c.S) (m : Fin c.M) :
    Fin c.S :=
  if h : (pol i.val).getD m.val 0 < c.S then ⟨(pol i.val).getD m.val 0, h⟩ else i

/-- Actual bus states: a listed relative state, possibly complemented. -/
def Phase2Cert.bus (c : Phase2Cert) (x : Fin c.S × Bool) : Nat → Bool :=
  fun k => (c.word x.1.val).testBit k ^^ x.2

/-- The policy on actual bus states. The strobe flips at every step. -/
def Phase2Cert.busNext (c : Phase2Cert) (pol : Nat → List Nat) (x : Fin c.S × Bool)
    (m : Fin c.M) : Fin c.S × Bool := (c.next pol x.1 m, !x.2)

theorem Phase2Cert.testBit_edge (c : Phase2Cert) (i j k : Nat) (hk : k < c.n) :
    (c.edge i j).testBit k = (((c.word i).testBit k ^^ (c.word j).testBit k) ^^ true) := by
  unfold Phase2Cert.edge
  rw [c.full_eq, Nat.testBit_xor, Nat.testBit_xor, testBit_ones, decide_eq_true hk]

theorem Phase2Cert.mask_bus (c : Phase2Cert) (i j : Fin c.S) (b : Bool) (k : Nat) (hk : k < c.n) :
    mask (c.bus (i, b)) (c.bus (j, !b)) k = (c.edge i.val j.val).testBit k := by
  rw [c.testBit_edge _ _ _ hk]
  unfold mask Phase2Cert.bus
  cases (c.word i.val).testBit k <;> cases (c.word j.val).testBit k <;> cases b <;> rfl

theorem Phase2Cert.edgeW_eq (c : Phase2Cert) (i j : Fin c.S) (b : Bool) :
    c.edgeW i.val j.val = w c.n (mask (c.bus (i, b)) (c.bus (j, !b))) := by
  unfold Phase2Cert.edgeW w
  rw [popc_eq, Nat.zero_add]
  exact cnt_congr (fun k hk => (c.mask_bus i j b k hk).symm)

theorem Phase2Cert.edgeR2_eq (c : Phase2Cert) (hn : 1 ≤ c.n) (i j : Fin c.S) (b : Bool) :
    c.edgeR2 i.val j.val = 2 * r c.n (mask (c.bus (i, b)) (c.bus (j, !b))) := by
  have hw := c.edgeW_eq i j b
  unfold Phase2Cert.edgeW at hw
  unfold Phase2Cert.edgeR2
  dsimp only
  rw [hw, popc_eq, Nat.zero_add]
  have h := runs_add_adj (c.n - 1) (mask (c.bus (i, b)) (c.bus (j, !b)))
  rw [show c.n - 1 + 1 = c.n by omega] at h
  have h2 : cnt (c.n - 1) (c.edge i.val j.val &&& c.edge i.val j.val >>> 1).testBit
      = cnt (c.n - 1) (fun k => mask (c.bus (i, b)) (c.bus (j, !b)) k
          && mask (c.bus (i, b)) (c.bus (j, !b)) (k + 1)) := by
    refine cnt_congr (fun k hk => ?_)
    rw [Nat.testBit_and, Nat.testBit_shiftRight, c.mask_bus i j b k (by omega),
      c.mask_bus i j b (k + 1) (by omega), Nat.add_comm 1 k]
  rw [h2]; omega

theorem Phase2Cert.q_eq_zero (c : Phase2Cert) (i j : Fin c.S) (b : Bool)
    (h : c.edgeOk i.val j.val = true) :
    q c.n (c.bus (i, b)) (mask (c.bus (i, b)) (c.bus (j, !b))) = 0 := by
  have h := Nat.eq_of_beq_eq_true (and_true' h).2
  refine cnt_eq_zero_iff.2 (fun k hk => ?_)
  have h1 : ((c.edge i.val j.val &&& c.edge i.val j.val >>> 1)
      &&& (c.word i.val ^^^ c.word i.val >>> 1)).testBit k = false := by
    rw [h, Nat.zero_testBit]
  rw [Nat.testBit_and, Nat.testBit_and, Nat.testBit_xor, Nat.testBit_shiftRight,
    Nat.testBit_shiftRight, Nat.add_comm 1 k] at h1
  unfold opp
  rw [c.mask_bus i j b k (by omega), c.mask_bus i j b (k + 1) (by omega)]
  unfold Phase2Cert.bus
  dsimp only
  revert h1
  cases (c.edge i.val j.val).testBit k <;> cases (c.edge i.val j.val).testBit (k + 1) <;>
    cases (c.word i.val).testBit k <;> cases (c.word i.val).testBit (k + 1) <;> cases b <;> decide

theorem Phase2Cert.spanOk_sound {V : Array Int} {S : Nat} {sp : Int}
    (h : Phase2Cert.spanOk V S sp = true) (a b : Nat) (ha : a < S) (hb : b < S) :
    V.getD a 0 - V.getD b 0 ≤ sp := by
  have h1 := of_decide_eq_true (and_true' (List.all_eq_true.1 h a (List.mem_range.2 ha))).1
  have h2 := of_decide_eq_true (and_true' (List.all_eq_true.1 h b (List.mem_range.2 hb))).2
  omega

/-- **Soundness of the policy checker.** If it accepts, then in every actual bus state of the
closed set and for every message:

* the strobe wire flips, no adjacent pair switches in opposite directions, every switching wire
  has Miller coefficient at most `2`, and the energy is exactly `w + λ (2r)`;
* the `M` next states of a row differ on the bus, so the message can be read in one slot;
* both integer potential inequalities hold with the certified bounds. -/
theorem verifyPhase2Policy_sound (c : Phase2Cert) (pol : Nat → List Nat)
    (h : verifyPhase2Policy c pol = true) :
    (0 < c.B ∧ 1 ≤ c.n) ∧
    (∀ (x : Fin c.S × Bool) (m : Fin c.M),
      let u := c.bus x
      let v := c.bus (c.busNext pol x m)
      mask u v c.s = true ∧ q c.n u (mask u v) = 0 ∧
      (∀ i, i < c.n → delta u v i ≠ 0 → millerCoeff c.n (delta u v) i ≤ 2) ∧
      ∀ α β, E_ab c.n α β u v = α * (w c.n (mask u v) : Int) + β * (2 * (r c.n (mask u v) : Int))) ∧
    (∀ (x : Fin c.S × Bool) (m m' : Fin c.M), m ≠ m' →
      ∃ k, k < c.n ∧ c.bus (c.busNext pol x m) k ≠ c.bus (c.busNext pol x m') k) ∧
    (∀ x : Fin c.S × Bool, lsum (fun m => c.B * (2 * (r c.n (mask (c.bus x)
        (c.bus (c.busNext pol x m))) : Int)) + c.vi (c.busNext pol x m).1.val - c.vi x.1.val)
      (List.finRange c.M) ≤ c.maxUi) ∧
    (∀ x : Fin c.S × Bool, lsum (fun m => c.B * (w c.n (mask (c.bus x)
        (c.bus (c.busNext pol x m))) : Int) + c.vw (c.busNext pol x m).1.val - c.vw x.1.val)
      (List.finRange c.M) ≤ c.maxUw) ∧
    (∀ a b : Fin c.S, c.vi a.val - c.vi b.val ≤ c.ViSpan ∧ c.vw a.val - c.vw b.val ≤ c.VwSpan) := by
  unfold verifyPhase2Policy at h
  obtain ⟨h, hv⟩ := and_true' h
  obtain ⟨h, hsw⟩ := and_true' h
  obtain ⟨h, hsi⟩ := and_true' h
  obtain ⟨h, hwords⟩ := and_true' h
  obtain ⟨h, _⟩ := and_true' h
  obtain ⟨h, _⟩ := and_true' h
  obtain ⟨h, hs⟩ := and_true' h
  obtain ⟨hB, hn⟩ := and_true' h
  have hB := of_decide_eq_true hB
  have hn : 1 ≤ c.n := Nat.le_of_ble_eq_true hn
  have hs : c.s < c.n := Nat.le_of_ble_eq_true hs
  have hv := (and_true' (and_true' (and_true' (and_true' hv).1).1).1).1
  -- facts about one row
  have hrow : ∀ i : Fin c.S, c.rowOk i.val (pol i.val) = true ∧
      c.rowI i.val (pol i.val) ≤ c.maxUi ∧ c.rowW i.val (pol i.val) ≤ c.maxUw := by
    intro i
    have h1 := List.all_eq_true.1 hv _ (c.vals_mem pol i.val i.isLt)
    unfold Phase2Cert.rowVal at h1
    cases h2 : c.rowOk i.val (pol i.val)
    · rw [h2] at h1; exact nomatch h1
    · rw [h2, ite_eq_left rfl] at h1
      obtain ⟨h1, _⟩ := and_true' h1
      obtain ⟨h1, h3⟩ := and_true' h1
      exact ⟨rfl, of_decide_eq_true (and_true' h1).1, of_decide_eq_true h3⟩
  have hlen : ∀ i : Fin c.S, (pol i.val).length = c.M := fun i =>
    Nat.eq_of_beq_eq_true (and_true' (and_true' (hrow i).1).1).1
  have hedge : ∀ (i : Fin c.S) (m : Fin c.M),
      c.edgeOk i.val ((pol i.val).getD m.val 0) = true := by
    intro i m
    refine List.all_eq_true.1 (and_true' (hrow i).1).2 _ ?_
    have hm : m.val < (pol i.val).length := by rw [hlen]; exact m.isLt
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hm]
    exact List.getElem_mem hm
  have hnext : ∀ (i : Fin c.S) (m : Fin c.M),
      (c.next pol i m).val = (pol i.val).getD m.val 0 := by
    intro i m
    have h1 : (pol i.val).getD m.val 0 < c.S :=
      Nat.le_of_ble_eq_true (and_true' (and_true' (hedge i m)).1).1
    unfold Phase2Cert.next
    rw [dite_eq_left h1]
  have hedge' : ∀ (i : Fin c.S) (m : Fin c.M), c.edgeOk i.val (c.next pol i m).val = true := by
    intro i m; rw [hnext]; exact hedge i m
  refine ⟨⟨hB, hn⟩, ?_, ?_, ?_, ?_, ?_⟩
  · intro x m
    obtain ⟨i, b⟩ := x
    have hq := c.q_eq_zero i (c.next pol i m) b (hedge' i m)
    refine ⟨?_, hq, ?_, ?_⟩
    · show mask (c.bus (i, b)) (c.bus (c.next pol i m, !b)) c.s = true
      rw [c.mask_bus _ _ _ _ hs]
      exact (and_true' (and_true' (hedge' i m)).1).2
    · exact fun k hk hd => miller_delay_le_two_of_q_zero c.n _ _ hq k hk hd
    · intro α β
      show E_ab c.n α β (c.bus (i, b)) (c.bus (c.next pol i m, !b)) = _
      rw [energy_ab_runs c.n hn, hq]
      show _ + β * (2 * (r c.n (mask (c.bus (i, b)) (c.bus (c.next pol i m, !b))) : Int)
        + 4 * ((0 : Nat) : Int)) = _
      rw [Int.natCast_zero, Int.mul_zero, Int.add_zero]
      rfl
  · intro x m m' hne
    obtain ⟨i, b⟩ := x
    have hinc := (and_true' (and_true' (hrow i).1).1).2
    have hwne : c.word (c.next pol i m).val ≠ c.word (c.next pol i m').val := by
      rw [hnext, hnext]
      have hv : m.val ≠ m'.val := fun e => hne (Fin.ext e)
      rcases Nat.lt_or_gt_of_ne hv with hlt | hlt
      · exact Nat.ne_of_lt (c.incB_getD _ hinc _ _ hlt (by rw [hlen]; exact m'.isLt))
      · exact Nat.ne_of_gt (c.incB_getD _ hinc _ _ hlt (by rw [hlen]; exact m.isLt))
    have hlt : ∀ j : Fin c.S, c.word j.val < 2 ^ c.n := fun j => Nat.le_of_ble_eq_true
      (and_true' (List.all_eq_true.1 hwords j.val (List.mem_range.2 j.isLt))).1
    -- two different words below `2^n` differ in a bit below `n`
    have hcount : 1 ≤ cnt c.n (fun k => (c.word (c.next pol i m).val).testBit k
        ^^ (c.word (c.next pol i m').val).testBit k) := by
      by_cases h0 : cnt c.n (fun k => (c.word (c.next pol i m).val).testBit k
        ^^ (c.word (c.next pol i m').val).testBit k) = 0
      · refine absurd (Nat.eq_of_testBit_eq (fun k => ?_)) hwne
        by_cases hk : k < c.n
        · have h1 := cnt_eq_zero_iff.1 h0 k hk
          revert h1
          cases (c.word (c.next pol i m).val).testBit k <;>
            cases (c.word (c.next pol i m').val).testBit k <;> decide
        · have hp : 2 ^ c.n ≤ 2 ^ k := Nat.pow_le_pow_right (by decide) (by omega)
          rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (hlt _) hp),
            Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (hlt _) hp)]
      · omega
    obtain ⟨k, hk, hkk⟩ := exists_of_cnt_pos hcount
    refine ⟨k, hk, ?_⟩
    revert hkk
    unfold Phase2Cert.bus Phase2Cert.busNext
    dsimp only
    cases (c.word (c.next pol i m).val).testBit k <;>
      cases (c.word (c.next pol i m').val).testBit k <;> cases b <;> decide
  · intro x
    obtain ⟨i, b⟩ := x
    refine Int.le_trans (Int.le_of_eq ?_) (hrow i).2.1
    unfold Phase2Cert.rowI
    rw [← lsum_finRange_getD 0 _ (pol i.val) c.M (hlen i)]
    refine lsum_congr (fun m _ => ?_)
    rw [← hnext i m, c.edgeR2_eq hn i (c.next pol i m) b, Int.natCast_mul]
    rfl
  · intro x
    obtain ⟨i, b⟩ := x
    refine Int.le_trans (Int.le_of_eq ?_) (hrow i).2.2
    unfold Phase2Cert.rowW
    rw [← lsum_finRange_getD 0 _ (pol i.val) c.M (hlen i)]
    refine lsum_congr (fun m _ => ?_)
    rw [← hnext i m, c.edgeW_eq i (c.next pol i m) b]
    rfl
  · intro a b
    exact ⟨Phase2Cert.spanOk_sound hsi _ _ a.isLt b.isLt, Phase2Cert.spanOk_sound hsw _ _ a.isLt b.isLt⟩

/-- **Certified Phase II policy.** If the checker accepts, then for `λ = β / α` the exact total
energy of the policy on the real bus obeys the certified bound at every horizon and from every
start state of the closed set. -/
theorem phase2_certified_upper_bound (c : Phase2Cert) (pol : Nat → List Nat)
    (h : verifyPhase2Policy c pol = true) (α β : Int) (hα : 0 ≤ α) (hβ : 0 ≤ β)
    (x₀ : Fin c.S × Bool) (T : Nat) :
    c.B * policyCost (c.busNext pol) (fun x y => E_ab c.n α β (c.bus x) (c.bus y)) x₀ T
      ≤ (T : Int) * (c.M : Int) ^ (T - 1) * (α * c.maxUw + β * c.maxUi)
        + (c.M : Int) ^ T * (α * c.VwSpan + β * c.ViSpan) := by
  obtain ⟨_, hstep, _, hI, hW, hsp⟩ := verifyPhase2Policy_sound c pol h
  exact bellman_upper_weighted (c.busNext pol)
    (fun x y => 2 * (r c.n (mask (c.bus x) (c.bus y)) : Int))
    (fun x y => (w c.n (mask (c.bus x) (c.bus y)) : Int)) _
    (fun x => c.vi x.1.val) (fun x => c.vw x.1.val) c.B c.maxUi c.maxUw c.ViSpan c.VwSpan
    (fun a b => (hsp a.1 b.1).1) (fun a b => (hsp a.1 b.1).2) hI hW α β hα hβ
    (fun x m => (hstep x m).2.2.2 α β) x₀ T

/-- **Certified crossover.** An accepted certificate whose slope beats `2B(2M-n)` gives, for every
`λ = β / α` past the explicit crossover, a one-strobe policy with Miller coefficient at most `2`
whose exact total energy is strictly below that of every delay-insensitive codebook at every
horizon past an explicit length. -/
theorem phase2_certified_crossover (c : Phase2Cert) (pol : Nat → List Nat)
    (h : verifyPhase2Policy c pol = true) (hM : 1 ≤ c.M)
    (α β : Int) (hα : 0 < α) (hβ : 0 ≤ β)
    (hx : α * (c.maxUw - c.B * (2 * c.M - c.n)) < β * (2 * c.B * (2 * c.M - c.n) - c.maxUi)) :
    α * c.maxUw + β * c.maxUi < c.B * (2 * c.M - c.n) * (α + 2 * β) ∧
    ∀ (T : Nat), 1 ≤ T →
      (c.M : Int) * (α * c.VwSpan + β * c.ViSpan)
        < T * (c.B * (2 * c.M - c.n) * (α + 2 * β) - (α * c.maxUw + β * c.maxUi)) →
      ∀ (x₀ : Fin c.S × Bool) (u : Nat → Bool) (C : List (Mask c.n)),
        C.length = c.M → Antichain c.n C →
        policyCost (c.busNext pol) (fun x y => E_ab c.n α β (c.bus x) (c.bus y)) x₀ T
          < (T : Int) * (c.M : Int) ^ (T - 1)
            * lsum (fun m => E_ab c.n α β u (flip u m.ext)) C := by
  obtain ⟨⟨hB, hn⟩, hstep, _, hI, hW, hsp⟩ := verifyPhase2Policy_sound c pol h
  exact double_phase_crossover_weighted hn hM (c.busNext pol)
    (fun x y => 2 * (r c.n (mask (c.bus x) (c.bus y)) : Int))
    (fun x y => (w c.n (mask (c.bus x) (c.bus y)) : Int)) _
    (fun x => c.vi x.1.val) (fun x => c.vw x.1.val) c.B c.maxUi c.maxUw c.ViSpan c.VwSpan hB
    (fun a b => (hsp a.1 b.1).1) (fun a b => (hsp a.1 b.1).2) hI hW α β hα hβ
    (fun x m => (hstep x m).2.2.2 α β) hx

end InterconnectDoublePhase
