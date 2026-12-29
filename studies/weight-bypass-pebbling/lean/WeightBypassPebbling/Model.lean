/-
Pillar 1 model.  Ordered-MAC tiled weight-tied matrix chains in a three tier memory whose
middle (Green) tier refuses weights.

Layers, samples, rows and columns are numbered from zero: layer `t < T = L * R` uses matrix
`t % L`; `acc s t i k` is the accumulator of row `i` of layer `t` after `k` ordered MACs, so
`acc s t i 0` is the zero accumulator and `acc s t i d` is output coordinate `i` of layer `t`.
-/
import WeightBypassPebbling.Util

namespace W1

/-- Opaque scalar values.  Equal numerical contents never identify two of them. -/
inductive Val where
  | weight (m i k : Nat)
  | input (s k : Nat)
  | acc (s t i k : Nat)
  deriving DecidableEq, Repr

def Val.isWeight : Val → Bool
  | .weight .. => true
  | _ => false

/-- Activation consumed by column `k` of layer `t`. -/
def operand (d s : Nat) : Nat → Nat → Val
  | 0, k => .input s k
  | t + 1, k => .acc s t k d

/-- `b` spare weight slots (`M₁ = 3 + b`), `p` Green slots.  `greenWeights = false` is the
hardware bypass; `true` is the comparison model in which Green may cache weights. -/
structure Params where
  d : Nat
  L : Nat
  R : Nat
  S : Nat
  b : Nat
  p : Nat
  greenWeights : Bool := false

namespace Params
def T (P : Params) : Nat := P.L * P.R
def K (P : Params) : Nat := P.b + 1
def M1 (P : Params) : Nat := 3 + P.b
end Params

/-- Contents of cold SRAM, Green SLC and Blue DRAM.  A list may hold several copies. -/
structure Mem where
  sram : List Val
  green : List Val
  blue : List Val

inductive Move where
  | read (v : Val)
  | readGreen (v : Val)
  | write (v : Val)
  | writeGreen (v : Val)
  | toGreen (v : Val)
  | toSram (v : Val)
  | dupSram (v : Val)
  | dupGreen (v : Val)
  | dropSram (v : Val)
  | dropGreen (v : Val)
  | zero (s t i : Nat)
  | mac (s t i k : Nat)
  deriving DecidableEq, Repr

/-- One unit per scalar that crosses the DRAM boundary; everything else is free. -/
def Move.cost : Move → Nat
  | .read _ | .readGreen _ | .write _ | .writeGreen _ => 1
  | _ => 0

def dramCost (ms : List Move) : Nat := (ms.map Move.cost).sum

/-- Effect of a move.  A MAC overwrites its accumulator in place. -/
def Mem.apply (σ : Mem) : Move → Mem
  | .read v => { σ with sram := v :: σ.sram }
  | .readGreen v => { σ with green := v :: σ.green }
  | .write v => { σ with blue := v :: σ.blue }
  | .writeGreen v => { σ with blue := v :: σ.blue }
  | .toGreen v => { σ with green := v :: σ.green }
  | .toSram v => { σ with sram := v :: σ.sram }
  | .dupSram v => { σ with sram := v :: σ.sram }
  | .dupGreen v => { σ with green := v :: σ.green }
  | .dropSram v => { σ with sram := σ.sram.erase v }
  | .dropGreen v => { σ with green := σ.green.erase v }
  | .zero s t i => { σ with sram := .acc s t i 0 :: σ.sram }
  | .mac s t i k => { σ with sram := .acc s t i (k + 1) :: σ.sram.erase (.acc s t i k) }

/-- Side condition of a move, before capacities. -/
def Enabled (P : Params) (σ : Mem) : Move → Prop
  | .read v => v ∈ σ.blue
  | .readGreen v => v ∈ σ.blue ∧ (v.isWeight = true → P.greenWeights = true)
  | .write v => v ∈ σ.sram
  | .writeGreen v => v ∈ σ.green
  | .toGreen v => v ∈ σ.sram ∧ (v.isWeight = true → P.greenWeights = true)
  | .toSram v => v ∈ σ.green
  | .dupSram v => v ∈ σ.sram
  | .dupGreen v => v ∈ σ.green
  | .dropSram v => v ∈ σ.sram
  | .dropGreen v => v ∈ σ.green
  | .zero s t i => s < P.S ∧ t < P.T ∧ i < P.d
  | .mac s t i k => (s < P.S ∧ t < P.T ∧ i < P.d ∧ k < P.d) ∧
      Val.weight (t % P.L) i k ∈ σ.sram ∧ operand P.d s t k ∈ σ.sram ∧ Val.acc s t i k ∈ σ.sram

/-- Both capacities hold. -/
def Fits (P : Params) (σ : Mem) : Prop := σ.sram.length ≤ P.M1 ∧ σ.green.length ≤ P.p

/-- Legal execution of a move list.  Capacities are enforced after every single move. -/
inductive Exec (P : Params) : Mem → List Move → Mem → Prop where
  | nil (σ : Mem) : Exec P σ [] σ
  | cons {σ τ : Mem} {m : Move} {ms : List Move} (he : Enabled P σ m) (hf : Fits P (σ.apply m))
      (ht : Exec P (σ.apply m) ms τ) : Exec P σ (m :: ms) τ

/-- DRAM initially holds every weight and every input. -/
def sources (P : Params) : List Val :=
  ((List.range P.L).flatMap fun m => (List.range P.d).flatMap fun i =>
    (List.range P.d).map fun k => Val.weight m i k) ++
  ((List.range P.S).flatMap fun s => (List.range P.d).map fun k => Val.input s k)

def Mem.init (P : Params) : Mem := { sram := [], green := [], blue := sources P }

/-- Final output coordinate `i` of sample `s`. -/
def output (P : Params) (s i : Nat) : Val := .acc s (P.T - 1) i P.d

/-- Completion predicate: every final output has been emitted to DRAM. -/
def Complete (P : Params) (σ : Mem) : Prop :=
  ∀ s, s < P.S → ∀ i, i < P.d → output P s i ∈ σ.blue

/-- A complete legal schedule. -/
def Schedule (P : Params) (ms : List Move) : Prop :=
  ∃ τ, Exec P (Mem.init P) ms τ ∧ Complete P τ

/-- `q` is the exact minimum DRAM traffic over all complete legal schedules. -/
def QOpt (P : Params) (q : Nat) : Prop :=
  IsMin (fun n => ∃ ms, Schedule P ms ∧ dramCost ms = n) q

/-! ### One sample: the ordered scalar MAC DAG and offline weight paging -/

structure Mac where
  layer : Nat
  row : Nat
  col : Nat
  deriving DecidableEq, Repr

structure Page where
  mat : Nat
  row : Nat
  col : Nat
  deriving DecidableEq, Repr

/-- The weight entry a MAC requests. -/
def Mac.page (L : Nat) (x : Mac) : Page := ⟨x.layer % L, x.row, x.col⟩

def Mac.Valid (d T : Nat) (x : Mac) : Prop := x.layer < T ∧ x.row < d ∧ x.col < d

/-- `Pred d y x`: MAC `x` consumes the result of MAC `y`, either through its accumulator or
because `y` completes the coordinate `x` reads. -/
def Pred (d : Nat) (y x : Mac) : Prop :=
  (y.layer = x.layer ∧ y.row = x.row ∧ y.col + 1 = x.col) ∨
  (y.layer + 1 = x.layer ∧ y.row = x.col ∧ y.col + 1 = d)

/-- Topological order of the scalar MAC DAG of one sample with `T` layers. -/
structure IsTopo (d T : Nat) (o : List Mac) : Prop where
  nodup : o.Nodup
  mem_iff : ∀ x, x ∈ o ↔ x.Valid d T
  pred_mem : ∀ l₁ x l₂, o = l₁ ++ x :: l₂ → ∀ y, Pred d y x → y ∈ l₁

/-- Layer barrier: every MAC of an earlier layer precedes every MAC of a later one. -/
def IsBarrier (d T : Nat) (o : List Mac) : Prop :=
  ∀ l₁ x l₂, o = l₁ ++ x :: l₂ → ∀ y : Mac, y.Valid d T → y.layer < x.layer → y ∈ l₁

/-- Offline demand paging with `K` slots.  `Serve K C ws n C'`: starting from cache `C`, the
request word `ws` is served with `n` misses.  Pages may be evicted at any time. -/
inductive Serve (K : Nat) : List Page → List Page → Nat → List Page → Prop where
  | nil (C : List Page) : Serve K C [] 0 C
  | evict {C D E : List Page} {ws : List Page} {n : Nat} (hn : D.Nodup)
      (hs : ∀ x, x ∈ D → x ∈ C) (h : Serve K D ws n E) : Serve K C ws n E
  | hit {C E : List Page} {w : Page} {ws : List Page} {n : Nat} (hw : w ∈ C)
      (h : Serve K C ws n E) : Serve K C (w :: ws) n E
  | miss {C E : List Page} {w : Page} {ws : List Page} {n : Nat} (hw : w ∉ C)
      (hc : C.length < K) (h : Serve K (w :: C) ws n E) : Serve K C (w :: ws) (n + 1) E

/-- `h` weight misses are achievable by some topological order of `T` layers with `K` slots. -/
def HCost (d L T K h : Nat) : Prop :=
  ∃ o, IsTopo d T o ∧ ∃ E, Serve K [] (o.map (Mac.page L)) h E

/-- Same, restricted to layer-barrier orders. -/
def HCostBarrier (d L T K h : Nat) : Prop :=
  ∃ o, IsTopo d T o ∧ IsBarrier d T o ∧ ∃ E, Serve K [] (o.map (Mac.page L)) h E

/-- `h` is the exact single-sample optimum. -/
def HOpt (d L T K h : Nat) : Prop := IsMin (HCost d L T K) h

def HOptBarrier (d L T K h : Nat) : Prop := IsMin (HCostBarrier d L T K) h

/-- `m(L, R)`, in closed form.  `mBarrier_spec` identifies it with the maximum in the text. -/
def mBarrier (L R : Nat) : Nat :=
  if L * (R - 1) = 0 then 0
  else 1 + 2 * ((L * (R - 1) - 1) / (2 * L - 1)) +
    (if L - 1 ≤ (L * (R - 1) - 1) % (2 * L - 1) then 1 else 0)

end W1
