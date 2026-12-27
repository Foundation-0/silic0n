/-
The stationary boundary-state recurrence for `d = L = 2`.

A profile assigns an `Option Nat` cost to every state `(a, b, mask)`: `a, b ∈ {0, 1}` are the
prefix lengths already executed in the two rows of the next layer, `mask` is the set of cached
weights among the 8 pages.  Page `4 * m + 2 * i + k` is entry `(i, k)` of the matrix used by the
next layer (`m = 0`) or by the layer after it (`m = 1`).

Masks are stored in a binary trie whose levels read the pages in the order 0,4,1,5,2,6,3,7, so
that relabelling matrices by XOR 4 swaps the two bits of each consecutive pair of levels.
-/
import WeightBypassPebbling.Util

namespace W1

/-- Sparse binary trie with `Nat` leaves; `nil` means "no state here". -/
inductive Tr where
  | nil
  | leaf (n : Nat)
  | node (l r : Tr)
  deriving DecidableEq, Repr

namespace Tr

def lo : Tr → Tr
  | node l _ => l
  | _ => nil

def hi : Tr → Tr
  | node _ r => r
  | _ => nil

/-- Node constructor that keeps empty subtries collapsed. -/
def mk : Tr → Tr → Tr
  | nil, nil => nil
  | l, r => node l r

def val : Tr → Option Nat
  | leaf n => some n
  | _ => none

/-- Cost stored at a bit path. -/
def get : Tr → List Bool → Option Nat
  | t, [] => t.val
  | t, false :: p => get t.lo p
  | t, true :: p => get t.hi p

/-- Pointwise minimum of two tries of depth `n`.  The recursions on depth are written with
`Nat.rec`, which the kernel reduces much faster than compiled structural recursion. -/
def merge (n : Nat) : Tr → Tr → Tr :=
  Nat.rec (motive := fun _ => Tr → Tr → Tr)
    (fun s t => match s, t with
      | leaf a, leaf b => leaf (min a b)
      | leaf a, _ => leaf a
      | _, t => t)
    (fun _ ih s t => match s, t with
      | node l r, node l' r' => mk (ih l l') (ih r r')
      | node l r, _ => node l r
      | _, t => t) n

/-- Add `c` to every cost. -/
def shift (c : Nat) : Tr → Tr
  | nil => nil
  | leaf n => leaf (n + c)
  | node l r => node (shift c l) (shift c r)

/-- States whose cache contains page (level) `q`. -/
def having (q : Nat) : Tr → Tr :=
  Nat.rec (motive := fun _ => Tr → Tr) (fun t => mk nil t.hi)
    (fun _ ih t => match t with
      | node l r => mk (ih l) (ih r)
      | _ => nil) q

/-- States whose cache lacks page `q`, with page `q` inserted. -/
def insert (q : Nat) : Tr → Tr :=
  Nat.rec (motive := fun _ => Tr → Tr) (fun t => mk nil t.lo)
    (fun _ ih t => match t with
      | node l r => mk (ih l) (ih r)
      | _ => nil) q

/-- States holding exactly `k` pages. -/
def exact (n : Nat) : Nat → Tr → Tr :=
  Nat.rec (motive := fun _ => Nat → Tr → Tr)
    (fun k t => match k with
      | 0 => t
      | _ + 1 => nil)
    (fun _ ih k t => match t, k with
      | node l _, 0 => mk (ih 0 l) nil
      | node l r, k + 1 => mk (ih (k + 1) l) (ih k r)
      | _, _ => nil) n

/-- Make room for one page: states below `k` pages are kept, states with exactly `k` pages
drop any one page. -/
def room (n : Nat) : Nat → Tr → Tr :=
  Nat.rec (motive := fun _ => Nat → Tr → Tr)
    (fun k t => match k with
      | 0 => nil
      | _ + 1 => t)
    (fun n ih k t => match t, k with
      | node l _, 0 => mk (ih 0 l) nil
      | node l r, k + 1 => mk (merge n (ih (k + 1) l) (exact n k r)) (ih k r)
      | _, _ => nil) n

/-- Exchange the two matrices (XOR 4 on page numbers); `n` counts pairs of levels. -/
def swap (n : Nat) : Tr → Tr :=
  Nat.rec (motive := fun _ => Tr → Tr) (fun t => t)
    (fun _ ih t => match t with
      | node l r => mk (mk (ih l.lo) (ih r.lo)) (mk (ih l.hi) (ih r.hi))
      | _ => nil) n

/-- Minimum cost stored at depth `n`. -/
def least : Nat → Tr → Option Nat
  | 0, t => t.val
  | n + 1, t => match least n t.lo, least n t.hi with
    | none, x => x
    | some a, none => some a
    | some a, some b => some (min a b)

/-- Number of states with a finite cost. -/
def size : Tr → Nat
  | nil => 0
  | leaf _ => 1
  | node l r => size l + size r

def beq : Tr → Tr → Bool
  | nil, nil => true
  | leaf a, leaf b => Nat.beq a b
  | node l r, node l' r' => (beq l l').and (beq r r')
  | _, _ => false

theorem beq_sound : ∀ {s t : Tr}, beq s t = true → s = t
  | nil, nil, _ => rfl
  | leaf a, leaf b, h => congrArg leaf (Nat.eq_of_beq_eq_true h)
  | node l r, node l' r', h => by
    have h' : (beq l l' && beq r r') = true := h
    rw [Bool.and_eq_true] at h'
    rw [beq_sound h'.1, beq_sound h'.2]
  | nil, leaf _, h | nil, node _ _, h | leaf _, nil, h | leaf _, node _ _, h
  | node _ _, nil, h | node _ _, leaf _, h => nomatch h

end Tr

/-- Serve one request for page (level) `q` with `K` slots, in all states at once. -/
def serve (K q : Nat) (t : Tr) : Tr :=
  Tr.merge 8 (Tr.having q t) (Tr.shift 1 (Tr.insert q (Tr.room 8 K t)))

/-- A boundary profile: one trie for each pair `(a, b)` of prefix lengths. -/
structure Profile where
  p00 : Tr
  p01 : Tr
  p10 : Tr
  p11 : Tr
  deriving DecidableEq, Repr

/-- One layer: advance both current rows to completion, looking ahead at most one MAC in each row
of the following layer, then relabel the matrices.  `nABCD` is the profile at row lengths
`A, B` (current layer) and `C, D` (next layer). -/
def step (K : Nat) (P : Profile) : Profile :=
  let S := serve K
  let U := Tr.merge 8
  let n00 := P.p00
  let n10 := U P.p10 (S 0 n00)
  let n01 := U P.p01 (S 4 n00)
  let n11 := U P.p11 (U (S 4 n10) (S 0 n01))
  let n20 := S 2 n10
  let n02 := S 6 n01
  let n21 := U (S 4 n20) (S 2 n11)
  let n12 := U (S 6 n11) (S 0 n02)
  let n2010 := S 1 n20
  let n2001 := S 5 n20
  let n2011 := U (S 1 n2001) (S 5 n2010)
  let n2110 := U (S 4 n2010) (S 1 n21)
  let n2101 := U (S 4 n2001) (S 5 n21)
  let n2111 := U (S 4 n2011) (U (S 1 n2101) (S 5 n2110))
  let W := Tr.swap 4
  ⟨W (U (S 6 n21) (S 2 n12)), W (S 6 n2101), W (S 6 n2110), W (S 6 n2111)⟩

/-- `step` iterated. -/
def stepN (K : Nat) : Nat → Profile → Profile
  | 0, P => P
  | n + 1, P => stepN K n (step K P)

/-- All mass at the cold start: no prefixes, empty cache, cost zero. -/
def start : Profile :=
  let z := Tr.node (.node (.node (.node (.node (.node (.node (.node (.leaf 0) .nil) .nil) .nil)
    .nil) .nil) .nil) .nil) .nil
  ⟨z, .nil, .nil, .nil⟩

def Profile.shift (c : Nat) (P : Profile) : Profile :=
  ⟨P.p00.shift c, P.p01.shift c, P.p10.shift c, P.p11.shift c⟩

/-- Minimum over the states with zero lookahead. -/
def minZero (P : Profile) : Option Nat := P.p00.least 8

def Profile.size (P : Profile) : Nat := P.p00.size + P.p01.size + P.p10.size + P.p11.size

def Profile.beq (P Q : Profile) : Bool :=
  (P.p00.beq Q.p00).and ((P.p01.beq Q.p01).and ((P.p10.beq Q.p10).and (P.p11.beq Q.p11)))

theorem Profile.beq_sound {P Q : Profile} (h : P.beq Q = true) : P = Q := by
  obtain ⟨a, b, c, d⟩ := P
  obtain ⟨a', b', c', d'⟩ := Q
  have h' : (a.beq a' && (b.beq b' && (c.beq c' && d.beq d'))) = true := h
  simp only [Bool.and_eq_true] at h'
  rw [Tr.beq_sound h'.1, Tr.beq_sound h'.2.1, Tr.beq_sound h'.2.2.1, Tr.beq_sound h'.2.2.2]

/-- Everything the period table claims about one capacity: the profile after `s + p` layers is
the profile after `s` layers with every cost raised by `D`, the zero-lookahead minima of layers
`0, ..., s + p - 1` are `ms`, and the profile at layer `s` has `c` states. -/
def checkRow (K s p D : Nat) (ms : List Nat) (c : Nat) : Bool :=
  let v := stepN K s start
  (Profile.beq (stepN K p v) (v.shift D)).and
    (((List.range (s + p)).all fun j => (minZero (stepN K j start)).getD 0 == ms.getD j 0 &&
      (minZero (stepN K j start)).isSome) && (ms.length == s + p && v.size == c))

end W1
