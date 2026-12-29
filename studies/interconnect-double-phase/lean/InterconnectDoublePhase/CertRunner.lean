import InterconnectDoublePhase.StaticAndStatefulDI

/-
`check_s2_certs <data_dir>`: checks the sealed certificates in `data_dir` (default `../data`).

The accept decisions for Phase I and Phase II are made by `verifyPhase1Window` and
`verifyPhase2Policy`, whose soundness theorems are proved in this library. The code in this file
(JSON and CSV reading, state enumeration, policy selection) is not trusted for soundness: a mistake
here can make a check fail, or make it check a different certificate than the file describes, but it
cannot make an unsound certificate pass `verify...`. This program runs as compiled code, so its
output is a computation result and not a kernel proof.
-/
open InterconnectDoublePhase

namespace CertRunner

/-! ### A small JSON reader (integers only) -/

inductive J where
  | null
  | bool (b : Bool)
  | int (i : Int)
  | str (s : String)
  | arr (a : Array J)
  | obj (l : List (String × J))
  deriving Inhabited

@[inline] def byteAt (b : ByteArray) (i : Nat) : UInt8 := if h : i < b.size then b[i] else 0

def skipWs (b : ByteArray) : Nat → Nat → Nat
  | 0, i => i
  | f + 1, i =>
    let c := byteAt b i
    if c == 32 || c == 10 || c == 13 || c == 9 then skipWs b f (i + 1) else i

def readNat (b : ByteArray) : Nat → Nat → Nat → Nat × Nat
  | 0, i, acc => (acc, i)
  | f + 1, i, acc =>
    let c := byteAt b i
    if 48 ≤ c && c ≤ 57 then readNat b f (i + 1) (acc * 10 + (c.toNat - 48)) else (acc, i)

/-- Plain strings only; an escape makes the parse fail. -/
def readStr (b : ByteArray) : Nat → Nat → String → Option (String × Nat)
  | 0, _, _ => none
  | f + 1, i, acc =>
    let c := byteAt b i
    if c == 34 then some (acc, i + 1)
    else if c == 92 || c < 32 then none
    else readStr b f (i + 1) (acc.push (Char.ofNat c.toNat))

def matchLit (b : ByteArray) (i : Nat) (lit : List UInt8) : Bool :=
  match lit with
  | [] => true
  | x :: xs => i < b.size && byteAt b i == x && matchLit b (i + 1) xs

mutual
def readVal (b : ByteArray) : Nat → Nat → Option (J × Nat)
  | 0, _ => none
  | f + 1, i0 =>
    let i := skipWs b b.size i0
    let c := byteAt b i
    if c == 123 then
      let j := skipWs b b.size (i + 1)
      if byteAt b j == 125 then some (.obj [], j + 1) else readObj b f j []
    else if c == 91 then
      let j := skipWs b b.size (i + 1)
      if byteAt b j == 93 then some (.arr #[], j + 1) else readArr b f j #[]
    else if c == 34 then (readStr b b.size (i + 1) "").map (fun p => (.str p.1, p.2))
    else if matchLit b i [116, 114, 117, 101] then some (.bool true, i + 4)
    else if matchLit b i [102, 97, 108, 115, 101] then some (.bool false, i + 5)
    else if matchLit b i [110, 117, 108, 108] then some (.null, i + 4)
    else
      let neg := c == 45
      let s := if neg then i + 1 else i
      let (v, e) := readNat b b.size s 0
      -- leading zeros on multi-digit ints, fractions, and exponents are rejected
      if e == s || (byteAt b s == 48 && e > s + 1) || byteAt b e == 46 || byteAt b e == 101 || byteAt b e == 69 then none
      else some (.int (if neg then -(v : Int) else v), e)
def readArr (b : ByteArray) : Nat → Nat → Array J → Option (J × Nat)
  | 0, _, _ => none
  | f + 1, i, acc =>
    match readVal b f i with
    | none => none
    | some (v, j0) =>
      let j := skipWs b b.size j0
      let c := byteAt b j
      if c == 44 then readArr b f (j + 1) (acc.push v)
      else if c == 93 then some (.arr (acc.push v), j + 1) else none
def readObj (b : ByteArray) : Nat → Nat → List (String × J) → Option (J × Nat)
  | 0, _, _ => none
  | f + 1, i0, acc =>
    let i := skipWs b b.size i0
    if byteAt b i != 34 then none else
    match readStr b b.size (i + 1) "" with
    | none => none
    | some (k, j0) =>
      if acc.any (fun p => p.1 == k) then none else
      let j := skipWs b b.size j0
      if byteAt b j != 58 then none else
      match readVal b f (j + 1) with
      | none => none
      | some (v, e0) =>
        let e := skipWs b b.size e0
        let c := byteAt b e
        if c == 44 then readObj b f (e + 1) ((k, v) :: acc)
        else if c == 125 then some (.obj ((k, v) :: acc), e + 1) else none
end

def fail {α : Type} (msg : String) : IO α := throw (IO.userError msg)

def ensure (c : Bool) (msg : String) : IO Unit := if c then pure () else fail msg

def readJson (path : System.FilePath) : IO J := do
  let b ← IO.FS.readBinFile path
  match readVal b (b.size + 1) 0 with
  | some (v, e) =>
    ensure (skipWs b b.size e == b.size) s!"{path}: trailing data"
    pure v
  | none => fail s!"{path}: cannot parse"

def J.field (j : J) (k : String) : IO J :=
  match j with
  | .obj l => match l.find? (fun p => p.1 == k) with
    | some p => pure p.2
    | none => fail s!"missing field {k}"
  | _ => fail s!"not an object while reading {k}"

def J.asInt : J → IO Int
  | .int i => pure i
  | _ => fail "integer expected"

def J.asNat (j : J) : IO Nat := do
  let i ← j.asInt
  ensure (decide (0 ≤ i)) "natural number expected"
  pure i.toNat

def J.asArr : J → IO (Array J)
  | .arr a => pure a
  | _ => fail "array expected"

def J.getInt (j : J) (k : String) : IO Int := do (← j.field k).asInt
def J.getNat (j : J) (k : String) : IO Nat := do (← j.field k).asNat
def J.getInts (j : J) (k : String) : IO (Array Int) := do (← (← j.field k).asArr).mapM J.asInt
def J.getNats (j : J) (k : String) : IO (Array Nat) := do (← (← j.field k).asArr).mapM J.asNat
def J.getStr (j : J) (k : String) : IO String := do
  match ← j.field k with
  | .str s => pure s
  | _ => fail s!"string expected at {k}"
def J.getBool (j : J) (k : String) : IO Bool := do
  match ← j.field k with
  | .bool s => pure s
  | _ => fail s!"boolean expected at {k}"

def arrMax (a : Array Int) : Int := a.foldl (fun x y => if x < y then y else x) (a.getD 0 0)
def arrMin (a : Array Int) : Int := a.foldl (fun x y => if y < x then y else x) (a.getD 0 0)

/-! ### Phase I -/

def mkPhase1 (n M k : Nat) (infMode : Bool) (lam B : Int) (j : J) : IO Phase1Cert := do
  let H ← j.getInts "H"
  let c : Phase1Cert := {
    n, M, k, B, H, s := ← j.getNat "s"
    α := if infMode then 0 else 1, β := if infMode then 1 else lam
    tau := ← j.getInts "tau", minDual := ← j.getInt "min_dual", maxDual := ← j.getInt "max_dual"
    Hspan := ← j.getInt "H_span" }
  ensure (c.S == (← j.getNat "num_states")) "num_states mismatch"
  ensure (decide (arrMax H - arrMin H = c.Hspan)) "H_span mismatch"
  pure c

def checkPhase1 (dir : System.FilePath) : IO Unit := do
  let d ← readJson (dir / "phase1_lower_certs.json")
  ensure ((← d.getStr "schema") == "s2.phase1_lower_certs.v1") "phase1: schema"
  let n ← d.getNat "n"
  let M ← d.getNat "M"
  ensure (n == 33 && M == 256) "phase1: n, M"
  let mut all : Array (String × Phase1Cert) := #[]
  let expected : List (String × Nat × Int × Int) :=
    [("k3_lam0", 3, 0, 1024), ("k3_lam5", 3, 5, 1024), ("k3_lam7", 3, 7, 1024),
     ("k5_lam8", 5, 8, 4096)]
  let groups ← (← d.field "groups").asArr
  ensure (groups.size == expected.length) "phase1: number of groups"
  for (g, id, k, lam, B) in groups.toList.zip expected do
    ensure ((← g.getStr "id") == id && (← g.getNat "k") == k && !(← g.getBool "inf_mode") &&
      decide ((← g.getInt "lam") = lam) && decide ((← g.getInt "B") = B)) s!"phase1: header of {id}"
    let strobes ← (← g.field "strobes").asArr
    ensure (strobes.size == 17) s!"{id}: 17 strobes expected"
    for (j, s) in strobes.toList.zip (List.range 17) do
      let c ← mkPhase1 n M k false lam B j
      ensure (c.s == s && c.L == (← j.getNat "L") && c.L + c.W == (← j.getNat "R") + 1 &&
        c.W == (← j.getNat "W") && c.sl == (← j.getNat "s_loc")) s!"{id} s={s}: window mismatch"
      all := all.push (id, c)
  let relax ← (← d.field "einf_relaxation_s16").asArr
  ensure (relax.size == 3) "phase1: relaxation rows"
  for (j, k) in relax.toList.zip [3, 4, 5] do
    let B ← j.getInt "B"
    ensure ((← j.getNat "k") == k && (← j.getNat "s") == 16 && decide (B = 4096)) "phase1: relaxation header"
    all := all.push (s!"einf_relax_k{k}", ← mkPhase1 n M k true 0 B j)
  -- the verified checker, one task per window
  let tasks := all.map (fun p => (p, Task.spawn (fun _ => verifyPhase1Window p.2)))
  for (p, t) in tasks do
    ensure t.get s!"{p.1} s={p.2.s}: verifyPhase1Window rejected"
  for id in ["k3_lam0", "k3_lam5", "k3_lam7", "k5_lam8", "einf_relax_k3", "einf_relax_k4",
      "einf_relax_k5"] do
    let cs := (all.filter (fun p => p.1 == id)).map (fun p => p.2)
    let worst := arrMin (cs.map (fun c => c.minDual))
    IO.println s!"phase1 {id}: {cs.size} window(s) verified, worst min_dual = {worst}, B = {(cs.map (fun c => c.B)).getD 0 0}"
    if id == "k5_lam8" then
      ensure (decide (worst = 36332557) && decide (worst > 34 * 256 * 4096)) "k5_lam8: worst strobe"
      IO.println s!"phase1 k5_lam8: 36332557 > 34*256*4096 = {34 * 256 * 4096}"

/-! ### Phase II: untrusted policy selection -/

/-- Wall masks with at most `k` bits, by number of bits and then by bit positions. -/
def wallMasks (k : Nat) : Array Nat := Id.run do
  let mut out := #[0]
  if k ≥ 1 then
    for a in [0:32] do out := out.push (2 ^ a)
  if k ≥ 2 then
    for a in [0:32] do for b in [a+1:32] do out := out.push (2 ^ a + 2 ^ b)
  if k ≥ 3 then
    for a in [0:32] do for b in [a+1:32] do for c in [b+1:32] do
      out := out.push (2 ^ a + 2 ^ b + 2 ^ c)
  if k ≥ 4 then
    for a in [0:32] do for b in [a+1:32] do for c in [b+1:32] do for d in [c+1:32] do
      out := out.push (2 ^ a + 2 ^ b + 2 ^ c + 2 ^ d)
  return out

/-- Bus word with strobe bit 16 equal to 0 and the given walls. -/
def wordOfWalls (a : Nat) : Nat := Id.run do
  let mut u := 0
  for t in [0:16] do
    let j := 15 - t
    if (u.testBit (j + 1) ^^ a.testBit j) then u := u + 2 ^ j
  for j in [16:32] do
    if (u.testBit j ^^ a.testBit j) then u := u + 2 ^ (j + 1)
  return u

@[inline] def pop64 (x : UInt64) : UInt64 :=
  let x : UInt64 := x - ((x >>> 1) &&& (0x5555555555555555 : UInt64))
  let x : UInt64 := (x &&& (0x3333333333333333 : UInt64)) + ((x >>> 2) &&& (0x3333333333333333 : UInt64))
  let x : UInt64 := (x + (x >>> 4)) &&& (0x0f0f0f0f0f0f0f0f : UInt64)
  (x * (0x0101010101010101 : UInt64)) >>> (56 : UInt64)

/-- `rankTab[34 p + a]` counts the `p`-subsets of `{0..31}` whose least element is below `a`. -/
def rankTab : Array Nat := Id.run do
  let mut t := #[]
  for p in [0:5] do
    let mut s := 0
    for a in [0:34] do
      t := t.push s
      if p ≥ 1 && a < 32 then s := s + chooseF (31 - a) (p - 1)
  return t

/-- Marks masks with too many bits, or already covered by the first 529 states. -/
def noIndex : Nat := 1000000

/-- Index of a wall mask in `wallMasks` when it has between 3 and `maxK` bits, else `noIndex`. -/
@[inline] def indexOf (tab offs : Array Nat) (maxK : Nat) (a : UInt64) : Nat :=
  let p := (pop64 a).toNat
  if p > maxK || p < 3 then noIndex
  else
    -- peel bits from the top: the `i`-th from the top is the least element of an `i`-subset
    let rec go : Nat → Nat → UInt64 → Nat → Nat
      | 0, _, _, acc => acc
      | f + 1, i, x, acc =>
        if x == 0 then acc else
        let hi := x.log2
        let rest := x ^^^ ((1 : UInt64) <<< hi)
        let acc := acc + tab.getD (34 * i + hi.toNat) 0
        let acc := if rest == 0 then acc else acc - tab.getD (34 * i + rest.log2.toNat + 1) 0
        go f (i + 1) rest acc
    offs.getD p 0 + go 5 1 a 0

/-- Data for policy selection. `score[j]` is `w_den * Vi[j] + w_num * Vw[j] + 2^40`, and `costR`,
`costW` are `w_den * 2B`, `w_num * B`; all stay small enough to avoid big-number arithmetic. -/
structure Tier where
  maxK : Nat
  walls : Array Nat
  words : Array Nat
  score : Array Nat
  costR : Nat
  costW : Nat

@[inline] def toggle (l r : Nat) : UInt64 :=
  (if l > 0 then (1 : UInt64) <<< (l - 1).toUInt64 else 0) |||
  (if r < 32 then (1 : UInt64) <<< r.toUInt64 else 0)

/-- Sort key of a candidate with `r` runs and weight `w`: the exact integer score
`w_den * (B * 2r + Vi[j]) + w_num * (B * w + Vw[j])` (shifted by `2^40`), then the target index. -/
@[inline] def Tier.key (t : Tier) (j r w : Nat) : Nat :=
  (t.score.getD j 0 + t.costR * r + t.costW * w) * 65536 + j

/-- Candidate count and the 256 cheapest targets of state `i`, ordered by word.

Candidates are all `q = 0` moves into states with at most two walls (the first 529), and for
`maxK ≥ 3` also all `q = 0` moves with at most two runs. A mask determines its target, and each
mask with at most two runs is produced once, so repeats are avoided by leaving out the
two-run moves that land in the first 529 states: the first family already has them. -/
def Tier.row (t : Tier) (tab offs : Array Nat) (i : Nat) : Nat × Array Nat := Id.run do
  let lt := fun (x y : Nat) => Nat.blt x y
  let a := t.walls.getD i 0
  let a64 := a.toUInt64
  let u := (t.words.getD i 0).toUInt64
  let mut keys : Array Nat := Array.mkEmpty 529
  for j in [0:529] do
    let m := u ^^^ (t.words.getD j 0).toUInt64 ^^^ 0x1ffffffff
    let adj := m &&& (m >>> 1)
    if adj &&& a64 == 0 then
      let w := pop64 m
      keys := keys.push (t.key j (w - pop64 adj).toNat w.toNat)
  let mut deg := keys.size
  keys := (keys.qsort lt).extract 0 256
  if t.maxK ≥ 3 then
    -- a later candidate matters only if it is below the 256th best so far
    let cut := keys.getD 255 (2 ^ 62)
    let mut isl : Array (Nat × Nat) := #[]
    let mut st := 0
    for j in [0:32] do
      if a.testBit j then
        isl := isl.push (st, j)
        st := j + 1
    isl := isl.push (st, 32)
    let (cL, cR) := (isl.find? (fun p => p.1 ≤ 16 && 16 ≤ p.2)).getD (16, 16)
    let mut spans : Array (Nat × Nat × UInt64) := #[]
    for (x, y) in isl do
      for p in [x:y+1] do for z in [p:y+1] do spans := spans.push (p, z, toggle p z)
    for l in [cL:17] do for r in [16:cR+1] do
      let a1 := a64 ^^^ toggle l r
      let j := indexOf tab offs t.maxK a1
      if 529 ≤ j && j < noIndex then
        deg := deg + 1
        let k := t.key j 1 (r + 1 - l)
        if k < cut then keys := keys.push k
      for (p, z, tog) in spans do
        if z + 1 < l || p > r + 1 then
          let j := indexOf tab offs t.maxK (a1 ^^^ tog)
          if 529 ≤ j && j < noIndex then
            deg := deg + 1
            let k := t.key j 2 (r + 1 - l + (z + 1 - p))
            if k < cut then keys := keys.push k
    keys := (keys.qsort lt).extract 0 256
  let row := keys.map (fun k => t.words.getD (k % 65536) 0 * 65536 + k % 65536)
  return (deg, (row.qsort lt).map (fun x => x % 65536))

/-- All rows, computed in parallel blocks. -/
def Tier.rows (t : Tier) : Array (Nat × Array Nat) :=
  let tab := rankTab
  let offs := #[0, 1, 33, 529, 5489]
  let S := t.walls.size
  let tasks := (Array.range (S / 256 + 1)).map (fun b => Task.spawn (fun _ =>
    ((Array.range 256).filter (fun x => b * 256 + x < S)).map (fun x => t.row tab offs (b * 256 + x))))
  tasks.foldl (fun acc x => acc ++ x.get) #[]

def hexVal (s : String) : Option Nat :=
  if s.isEmpty then none else
  s.toList.foldl (fun acc c => acc.bind (fun n =>
    if '0' ≤ c && c ≤ '9' then some (n * 16 + (c.toNat - 48))
    else if 'a' ≤ c && c ≤ 'f' then some (n * 16 + (c.toNat - 87)) else none)) (some 0)

def readCsv (path : System.FilePath) : IO (Array Nat × Array Int × Array Int) := do
  let lines := ((← IO.FS.readFile path).splitOn "\n").filter (fun l => l != "")
  match lines with
  | [] => fail "empty csv"
  | hd :: rest =>
    ensure (hd == "idx,wall_mask_hex,Vi,Vw") "csv header"
    let mut walls := #[]
    let mut vi := #[]
    let mut vw := #[]
    for l in rest do
      match l.splitOn "," with
      | [i, h, x, y] =>
        match i.toNat?, hexVal h, x.toInt?, y.toInt? with
        | some i, some h, some x, some y =>
          ensure (i == walls.size) "csv index"
          walls := walls.push h; vi := vi.push x; vw := vw.push y
        | _, _, _, _ => fail s!"csv row: {l}"
      | _ => fail s!"csv row: {l}"
    pure (walls, vi, vw)

def checkPhase2 (dir : System.FilePath) (file : String) (maxK S : Nat) (expect : Option Int)
    (beats : Bool) : IO Unit := do
  let d ← readJson (dir / file)
  let n ← d.getNat "n"
  let s ← d.getNat "s"
  let M ← d.getNat "M"
  ensure (n == 33 && s == 16 && M == 256 && (← d.getNat "max_k") == maxK &&
    (← d.getNat "num_states") == S && (← d.getStr "tier") == s!"S_le_{maxK}") s!"{file}: header"
  let walls := wallMasks maxK
  ensure (walls.size == S) s!"{file}: state count"
  let (vi, vw) ← if maxK == 4 then do
      ensure ((← d.getStr "schema") == "s2.phase2_upper_cert_csv.v1") s!"{file}: schema"
      let (ws, vi, vw) ← readCsv (dir / (← d.getStr "potentials_csv"))
      ensure (ws == walls) s!"{file}: csv walls differ from the canonical list"
      pure (vi, vw)
    else do
      ensure ((← d.getStr "schema") == "s2.phase2_upper_cert.v1") s!"{file}: schema"
      if maxK == 2 then
        ensure ((← d.getNats "walls") == walls) s!"{file}: walls differ from the canonical list"
      pure (← d.getInts "Vi", ← d.getInts "Vw")
  let words := walls.map wordOfWalls
  ensure ((Array.range S).all (fun i =>
    (words.getD i 0 ^^^ (words.getD i 0 >>> 1)) % 2 ^ 32 == walls.getD i 0)) s!"{file}: wall words"
  let B ← d.getInt "B"
  let wNum ← d.getNat "w_num"
  let wDen ← d.getNat "w_den"
  let score := (Array.range S).map (fun j =>
    ((wDen : Int) * vi.getD j 0 + (wNum : Int) * vw.getD j 0 + 2 ^ 40).toNat)
  let t : Tier := { maxK, walls, words, score, costR := wDen * (2 * B.toNat), costW := wNum * B.toNat }
  let rows := t.rows
  let minDeg := rows.foldl (fun x p => if p.1 < x then p.1 else x) (rows.getD 0 (0, #[])).1
  ensure (minDeg == (← d.getNat "min_q0_deg")) s!"{file}: min_q0_deg, found {minDeg}"
  let cert : Phase2Cert := {
    n, s, M, B, A := words, Vi := vi, Vw := vw
    maxUi := ← d.getInt "max_u_inf", minUi := ← d.getInt "min_u_inf"
    maxUw := ← d.getInt "max_u_w", minUw := ← d.getInt "min_u_w"
    ViSpan := ← d.getInt "Vi_span", VwSpan := ← d.getInt "Vw_span" }
  ensure (decide (arrMax vi - arrMin vi = cert.ViSpan) && decide (arrMax vw - arrMin vw = cert.VwSpan))
    s!"{file}: potential spans"
  -- the verified checker decides
  ensure (verifyPhase2Policy cert (fun i => (rows.getD i (0, #[])).2.toList))
    s!"{file}: verifyPhase2Policy rejected"
  if let some e := expect then ensure (decide (cert.maxUi = e)) s!"{file}: max_u_inf value"
  let floor : Int := 958 * 65536
  IO.println s!"phase2 S_le_{maxK}: {S} states, {S * M} transitions verified, max_u_inf = {cert.maxUi}, max_u_w = {cert.maxUw}, min_q0_deg = {minDeg}"
  if beats then
    ensure (decide (cert.maxUi < floor) && decide (B = 65536)) s!"{file}: slope does not beat the floor"
    -- least integer lambda with max_u_w - B*479 < lambda * (2*B*479 - max_u_inf)
    let lam := (cert.maxUw - B * 479) / (floor - cert.maxUi) + 1
    ensure (decide (cert.maxUw - B * 479 < lam * (floor - cert.maxUi))) s!"{file}: crossover"
    IO.println s!"phase2 S_le_{maxK}: {cert.maxUi} < 958*65536 = {floor}; beats every DI code for all lambda >= {lam}"
  else
    IO.println s!"phase2 S_le_{maxK}: {cert.maxUi} vs 958*65536 = {floor}; does not beat the universal DI slope"

/-! ### Delay-insensitive codes -/

def checkDI (dir : System.FilePath) : IO Unit := do
  let d ← readJson (dir / "di_static_503_and_stateful.json")
  ensure ((← d.getStr "schema") == "s2.di_static_and_stateful.v1" && (← d.getNat "n") == 33 &&
    (← d.getNat "M") == 256) "di: header"
  ensure ((← d.getNats "singletons").toList == (List.range 9).map (fun r => 3 * r + 2)) "di: singletons"
  let ws := (← d.getNats "static_503_codewords").toList
  ensure (staticOk ws) "di: static codebook rejected"
  ensure (ws == staticWords) "di: static codebook differs from the one proved in Lean"
  IO.println "di static: 256 words, antichain, no adjacent ones, total weight 503"
  let c ← d.field "stateful_10state_cert"
  ensure ((← c.getNat "num_states") == 10 && decide ((← c.getInt "B") = 65536) &&
    (← c.getNat "exact_w_num") == 503 && (← c.getNat "exact_w_den") == 256) "di: stateful header"
  let V ← c.getInts "V"
  ensure (decide (V.toList = Vtab)) "di: potentials differ from the ones proved in Lean"
  let rows ← (← (← c.field "trans_counts").asArr).mapM (fun r => do (← r.asArr).mapM J.asNat)
  ensure (rows.toList.map Array.toList == tcTab) "di: counts differ from the ones proved in Lean"
  let vals := (Array.range 10).map (fun t : Nat => 65536 * (1006 - 2 * (t : Int))
    + lsum (fun t' : Nat => (((rows.getD t #[]).getD t' 0 : Nat) : Int) * (V.getD t' 0 - V.getD t 0))
        (List.range 10))
  ensure (decide (arrMax vals = (← c.getInt "max_u_inf")) && decide (arrMin vals = (← c.getInt "min_u_inf"))
    && decide (arrMax vals = 65281702) && decide (arrMax vals < 503 * 2 * 65536)) "di: Bellman rows"
  IO.println s!"di stateful: 10 states, max_u_inf = {arrMax vals} < 503*2*65536 = {503 * 2 * 65536}"

def run (dir : System.FilePath) : IO Unit := do
  checkPhase1 dir
  checkPhase2 dir "phase2_s2_529_cert.json" 2 529 none false
  checkPhase2 dir "phase2_s3_5489_cert.json" 3 5489 (some 62780194) true
  checkPhase2 dir "phase2_s4_41449_cert.json" 4 41449 (some 61227557) true
  checkDI dir

end CertRunner

def main (args : List String) : IO UInt32 := do
  let dir : System.FilePath := args.headD "../data"
  try
    CertRunner.run dir
    IO.println "ALL_LEAN_CERT_CHECKS_PASSED"
    pure 0
  catch e =>
    IO.eprintln s!"LEAN_CERT_CHECK_FAILED: {e}"
    pure 1
