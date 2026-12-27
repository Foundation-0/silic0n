/-
Pillar 2 model.  `S` atomic activation chains, each needing weights `0, ..., L-1` cyclically for
`T = L * R` steps.  SRAM has one weight slot and `k` activation slots, SLC has `p` activation
slots and refuses weights, DRAM is unbounded.  `(s, t)` is the activation of sample `s` after
`t` steps.  Copying, recomputation and speculative spills are allowed.
-/
import WeightBypassPebbling.Util

namespace W1.Spill

abbrev Act := Nat × Nat

structure SParams where
  L : Nat
  R : Nat
  S : Nat
  k : Nat
  p : Nat

namespace SParams
def T (P : SParams) : Nat := P.L * P.R
def N (P : SParams) : Nat := P.k + P.p
end SParams

/-- `wt` is the single SRAM weight slot. -/
structure SMem where
  sram : List Act
  slc : List Act
  dram : List Act
  wt : Option Nat
  out : List Nat
  deriving DecidableEq, Repr

inductive SMove where
  | load (j : Nat)            -- weight from DRAM, replacing the resident one
  | input (s : Nat)           -- reproducible network input
  | comp (s t : Nat)          -- step `t` of sample `s`, in place
  | emit (s : Nat)            -- finished sample leaves the chip
  | dupSram (x : Act)
  | dupSlc (x : Act)
  | dropSram (x : Act)
  | dropSlc (x : Act)
  | park (x : Act)            -- SRAM to SLC
  | fetch (x : Act)           -- SLC to SRAM
  | swap (x y : Act)          -- free exchange of SRAM `x` with SLC `y`
  | spill (x : Act)           -- SRAM to DRAM
  | spillSlc (x : Act)
  | reload (x : Act)          -- DRAM to SRAM
  | reloadSlc (x : Act)
  deriving DecidableEq, Repr

/-- Effect of a move; `T` is the chain length. -/
def SMem.apply (T : Nat) (σ : SMem) : SMove → SMem
  | .load j => { σ with wt := some j }
  | .input s => { σ with sram := (s, 0) :: σ.sram }
  | .comp s t => { σ with sram := (s, t + 1) :: σ.sram.erase (s, t) }
  | .emit s => { σ with sram := σ.sram.erase (s, T), out := s :: σ.out }
  | .dupSram x => { σ with sram := x :: σ.sram }
  | .dupSlc x => { σ with slc := x :: σ.slc }
  | .dropSram x => { σ with sram := σ.sram.erase x }
  | .dropSlc x => { σ with slc := σ.slc.erase x }
  | .park x => { σ with sram := σ.sram.erase x, slc := x :: σ.slc }
  | .fetch x => { σ with sram := x :: σ.sram, slc := σ.slc.erase x }
  | .swap x y => { σ with sram := y :: σ.sram.erase x, slc := x :: σ.slc.erase y }
  | .spill x => { σ with dram := x :: σ.dram }
  | .spillSlc x => { σ with dram := x :: σ.dram }
  | .reload x => { σ with sram := x :: σ.sram }
  | .reloadSlc x => { σ with slc := x :: σ.slc }

/-- Side condition of a move, before capacities. -/
def Enabled (P : SParams) (σ : SMem) : SMove → Prop
  | .load j => j < P.L
  | .input s => s < P.S
  | .comp s t => s < P.S ∧ t < P.T ∧ (s, t) ∈ σ.sram ∧ σ.wt = some (t % P.L)
  | .emit s => (s, P.T) ∈ σ.sram
  | .dupSram x => x ∈ σ.sram
  | .dupSlc x => x ∈ σ.slc
  | .dropSram x => x ∈ σ.sram
  | .dropSlc x => x ∈ σ.slc
  | .park x => x ∈ σ.sram
  | .fetch x => x ∈ σ.slc
  | .swap x y => x ∈ σ.sram ∧ y ∈ σ.slc
  | .spill x => x ∈ σ.sram
  | .spillSlc x => x ∈ σ.slc
  | .reload x => x ∈ σ.dram
  | .reloadSlc x => x ∈ σ.dram

def Fits (P : SParams) (σ : SMem) : Prop := σ.sram.length ≤ P.k ∧ σ.slc.length ≤ P.p

instance decEnabled (P : SParams) (σ : SMem) : (m : SMove) → Decidable (Enabled P σ m)
  | .load j => inferInstanceAs (Decidable (j < P.L))
  | .input s => inferInstanceAs (Decidable (s < P.S))
  | .comp s t =>
    have := decMem (s, t) σ.sram
    inferInstanceAs (Decidable (s < P.S ∧ t < P.T ∧ (s, t) ∈ σ.sram ∧ σ.wt = some (t % P.L)))
  | .emit s => decMem (s, P.T) σ.sram
  | .dupSram x => decMem x σ.sram
  | .dupSlc x => decMem x σ.slc
  | .dropSram x => decMem x σ.sram
  | .dropSlc x => decMem x σ.slc
  | .park x => decMem x σ.sram
  | .fetch x => decMem x σ.slc
  | .swap x y =>
    have := decMem x σ.sram
    have := decMem y σ.slc
    inferInstanceAs (Decidable (x ∈ σ.sram ∧ y ∈ σ.slc))
  | .spill x => decMem x σ.sram
  | .spillSlc x => decMem x σ.slc
  | .reload x => decMem x σ.dram
  | .reloadSlc x => decMem x σ.dram

instance (P : SParams) (σ : SMem) : Decidable (Fits P σ) := by unfold Fits; infer_instance

/-- Legal execution; capacities are enforced after every move. -/
inductive Exec (P : SParams) : SMem → List SMove → SMem → Prop where
  | nil (σ : SMem) : Exec P σ [] σ
  | cons {σ τ : SMem} {m : SMove} {ms : List SMove} (he : Enabled P σ m)
      (hf : Fits P (σ.apply P.T m)) (ht : Exec P (σ.apply P.T m) ms τ) : Exec P σ (m :: ms) τ

def SMem.init : SMem := { sram := [], slc := [], dram := [], wt := none, out := [] }

/-- Completion: every sample has been finished and emitted. -/
def Complete (P : SParams) (σ : SMem) : Prop := ∀ s, s < P.S → s ∈ σ.out

def Schedule (P : SParams) (ms : List SMove) : Prop :=
  ∃ τ, Exec P SMem.init ms τ ∧ Complete P τ

def SMove.isLoad : SMove → Bool
  | .load _ => true
  | _ => false

def SMove.isWrite : SMove → Bool
  | .spill _ | .spillSlc _ => true
  | _ => false

def SMove.isRead : SMove → Bool
  | .reload _ | .reloadSlc _ => true
  | _ => false

/-- Weight loads `H`. -/
def loads (ms : List SMove) : Nat := ms.countP SMove.isLoad

/-- Activation words written to DRAM. -/
def writes (ms : List SMove) : Nat := ms.countP SMove.isWrite

/-- Activation words read back from DRAM. -/
def reads (ms : List SMove) : Nat := ms.countP SMove.isRead

/-- DRAM bytes: `w` per weight load, `a` per activation word in either direction, so one
spill and reload pair costs `2 * a`. -/
def bytes (w a : Nat) (ms : List SMove) : Nat := w * loads ms + a * (writes ms + reads ms)

/-- `b` spill and reload pairs is the exact minimum over complete schedules whose weight
loads number exactly `H`. -/
def BOpt (P : SParams) (H b : Nat) : Prop :=
  IsMin (fun n => ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms + reads ms = n) (2 * b)

/-- Divisible-case value of `B*(H)`, with `r = H / L` and `t = H % L`.  Truncated subtraction
supplies the `max 0`. -/
def bStar (L R S N H : Nat) : Nat :=
  max (S * (L * R - 1) - N * (L * (H / L) - 1) - N * (H % L - 1))
    ((L - 1) * (S * R) - (L - 1) * (N * (H / L)) - N * (H % L - 1))

/-- Single-pass value of `B*(H)`. -/
def bOne (L S N H : Nat) : Nat :=
  (L - 1) * (S - N * (H / L)) - (H % L - 1) * min (S - N * (H / L)) N

/-- Two-pass value of `B*(H)` for `S = N + h`. -/
def bTwo (L h H : Nat) : Nat :=
  if H < 3 * L then h * (2 * L - max 1 (H - 2 * L)) else if H < 4 * L then h else 0

def streamCost (L R S N w a : Nat) : Nat := w * (L * R) + 2 * a * ((S - N) * (L * R - 1))
def hybridCost (L R G S N w a : Nat) : Nat :=
  w * (L * ((R - 1) * G + 1)) + 2 * a * ((S - N) * (L - 1))
def pinnedCost (L R G w : Nat) : Nat := w * (L * R * G)

end W1.Spill
