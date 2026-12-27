/-
Fan-out model.  `B` distinguishable branches share a prefix of `P` steps with pairwise distinct
weights, disjoint from the suffix weights, and then each execute the same `T = L * R` cyclic
suffix word.  One weight slot, `N` pooled activation slots, no activation spills.
-/
import WeightBypassPebbling.Util

namespace W1.Fork

structure FParams where
  P : Nat
  L : Nat
  R : Nat
  B : Nat
  N : Nat

def FParams.T (Q : FParams) : Nat := Q.L * Q.R

/-- `pre z` is the shared prefix after `z` steps, `br b t` is branch `b` after `t` suffix steps. -/
inductive Act where
  | pre (z : Nat)
  | br (b t : Nat)
  deriving DecidableEq, Repr

inductive Wt where
  | pre (z : Nat)
  | suf (j : Nat)
  deriving DecidableEq, Repr

structure FMem where
  chip : List Act
  wt : Option Wt
  out : List Nat
  deriving DecidableEq, Repr

inductive FMove where
  | load (w : Wt)
  | input
  | stepPre (z : Nat)
  | fork (b : Nat)            -- consumes one copy of the finished prefix
  | stepSuf (b t : Nat)
  | emit (b : Nat)
  | dup (x : Act)
  | drop (x : Act)
  deriving DecidableEq, Repr

def FMem.apply (Q : FParams) (σ : FMem) : FMove → FMem
  | .load w => { σ with wt := some w }
  | .input => { σ with chip := .pre 0 :: σ.chip }
  | .stepPre z => { σ with chip := .pre (z + 1) :: σ.chip.erase (.pre z) }
  | .fork b => { σ with chip := .br b 0 :: σ.chip.erase (.pre Q.P) }
  | .stepSuf b t => { σ with chip := .br b (t + 1) :: σ.chip.erase (.br b t) }
  | .emit b => { σ with chip := σ.chip.erase (.br b Q.T), out := b :: σ.out }
  | .dup x => { σ with chip := x :: σ.chip }
  | .drop x => { σ with chip := σ.chip.erase x }

def Enabled (Q : FParams) (σ : FMem) : FMove → Prop
  | .load _ => True
  | .input => True
  | .stepPre z => z < Q.P ∧ .pre z ∈ σ.chip ∧ σ.wt = some (.pre z)
  | .fork b => b < Q.B ∧ .pre Q.P ∈ σ.chip
  | .stepSuf b t => b < Q.B ∧ t < Q.T ∧ .br b t ∈ σ.chip ∧ σ.wt = some (.suf (t % Q.L))
  | .emit b => .br b Q.T ∈ σ.chip
  | .dup x => x ∈ σ.chip
  | .drop x => x ∈ σ.chip

inductive Exec (Q : FParams) : FMem → List FMove → FMem → Prop where
  | nil (σ : FMem) : Exec Q σ [] σ
  | cons {σ τ : FMem} {m : FMove} {ms : List FMove} (he : Enabled Q σ m)
      (hf : (σ.apply Q m).chip.length ≤ Q.N) (ht : Exec Q (σ.apply Q m) ms τ) :
      Exec Q σ (m :: ms) τ

def FMem.init : FMem := { chip := [], wt := none, out := [] }

def Complete (Q : FParams) (σ : FMem) : Prop := ∀ b, b < Q.B → b ∈ σ.out

def Schedule (Q : FParams) (ms : List FMove) : Prop :=
  ∃ τ, Exec Q FMem.init ms τ ∧ Complete Q τ

def FMove.isLoad : FMove → Bool
  | .load _ => true
  | _ => false

def loads (ms : List FMove) : Nat := ms.countP FMove.isLoad

/-- Cost of `q` disjoint suffix groups. -/
def groupCost (Q : FParams) (q : Nat) : Nat := Q.T * q + Q.P * max 1 (Q.B - q * (Q.N - 1))

/-- `min` of `groupCost` over `ceilDiv B N ≤ q ≤ B`. -/
def forkOpt (Q : FParams) : Nat :=
  ((List.range (Q.B + 1 - ceilDiv Q.B Q.N)).map fun j => groupCost Q (ceilDiv Q.B Q.N + j)).foldl
    min (groupCost Q Q.B)

end W1.Fork
