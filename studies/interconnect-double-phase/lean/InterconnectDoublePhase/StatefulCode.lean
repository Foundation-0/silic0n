import InterconnectDoublePhase.BellmanUpper

/-
Definitions and small kernel checks for Pillar 4: masks given by binary words, and the ten-state
codebook. The eight `StatefulStatus` modules check the 512 twin statuses in parallel.
-/
namespace InterconnectDoublePhase

/-- No two neighbouring wires both switch. -/
def NoAdj (n : Nat) (m : Nat → Bool) : Prop := ∀ j, j < n - 1 → (m j && m (j + 1)) = false

/-- Non-adjacent pairs `i + 1 < j < n` of free positions. -/
def pairList (f : Nat → Bool) : Nat → List (Nat × Nat)
  | 0 => []
  | n + 1 => pairList f n ++
      (if f n then ((List.range (n - 1)).filter f).map (fun i => (i, n)) else [])

/-! ### Static codebooks: a witness of weight 503 -/

/-- Mask on `n` wires given by the bits of a number. -/
def ofWord (n z : Nat) : Mask n := fun i => z.testBit i.val

theorem ofWord_ext (n z i : Nat) (hi : i < n) : (ofWord n z).ext i = z.testBit i := by
  unfold Mask.ext ofWord; rw [dite_eq_left hi]

theorem and_eq_of_maskSub {n a b : Nat} (ha : a < 2 ^ n)
    (h : maskSub (ofWord n a) (ofWord n b)) : a &&& b = a := by
  refine Nat.eq_of_testBit_eq (fun i => ?_)
  rw [Nat.testBit_and]
  by_cases hi : i < n
  · have h1 := h i hi
    rw [ofWord_ext n a i hi, ofWord_ext n b i hi] at h1
    cases hb : a.testBit i
    · rfl
    · rw [h1 hb]; rfl
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha
      (Nat.pow_le_pow_right (by decide) (by omega)))]; rfl

/-- Words `a`, `b` are incomparable as sets of bits. -/
def incomparable (a b : Nat) : Bool :=
  !(Nat.beq (Nat.land a b) a) && !(Nat.beq (Nat.land a b) b)

/-- Every two entries at different places carry incomparable words. -/
def pairsOk {α : Type _} (f : α → Nat) : List α → Bool
  | [] => true
  | x :: l => l.all (fun y => incomparable (f x) (f y)) && pairsOk f l

theorem not_beq {a b : Nat} (h : (!(Nat.beq a b)) = true) : a ≠ b := by
  intro e; rw [e, Nat.beq_refl] at h; exact nomatch h

theorem pairsOk_spec {α : Type _} (f : α → Nat) : ∀ (l : List α), pairsOk f l = true →
    l.Nodup ∧ ∀ x, x ∈ l → ∀ y, y ∈ l → x ≠ y → f x &&& f y ≠ f x
  | [], _ => ⟨List.Pairwise.nil, fun _ h => nomatch h⟩
  | z :: l, h => by
    have h := and_true' h
    have ih := pairsOk_spec f l h.2
    have hz : ∀ y, y ∈ l → f z &&& f y ≠ f z ∧ f z &&& f y ≠ f y := fun y hy =>
      have h1 := and_true' (List.all_eq_true.1 h.1 y hy)
      ⟨not_beq h1.1, not_beq h1.2⟩
    refine ⟨List.nodup_cons.2 ⟨fun hm => (hz z hm).1 (Nat.and_self _), ih.1⟩, ?_⟩
    intro x hx y hy hxy
    rcases List.mem_cons.1 hx with ex | hx <;> rcases List.mem_cons.1 hy with ey | hy
    · exact absurd (ex.trans ey.symm) hxy
    · rw [ex]; exact (hz y hy).1
    · rw [ey, Nat.and_comm]; exact (hz x hx).2
    · exact ih.2 x hx y hy hxy

/-- A duplicate-free selection from a list with pairwise incomparable words is an antichain. -/
theorem antichain_of_pairsOk {α : Type _} (n : Nat) (f : α → Nat) (l k : List α)
    (hl : pairsOk f l = true) (hk : k.Nodup) (hsub : ∀ x, x ∈ k → x ∈ l)
    (hlt : ∀ x, x ∈ l → f x < 2 ^ n) (hpos : ∀ x, x ∈ l → 1 ≤ w n (ofWord n (f x)).ext) :
    Antichain n (k.map (fun x => ofWord n (f x))) := by
  have hs := pairsOk_spec f l hl
  have key : ∀ x, x ∈ k → ∀ y, y ∈ k → x ≠ y → ¬ maskSub (ofWord n (f x)) (ofWord n (f y)) :=
    fun x hx y hy hxy h => hs.2 x (hsub x hx) y (hsub y hy) hxy
      (and_eq_of_maskSub (hlt x (hsub x hx)) h)
  refine ⟨?_, ?_, ?_⟩
  · refine (List.pairwise_map).2 (List.Pairwise.imp_of_mem ?_ hk)
    intro x y hx hy hxy e
    exact key x hx y hy hxy (fun i _ h => by rw [← e]; exact h)
  · intro m hm
    obtain ⟨x, hx, rfl⟩ := List.mem_map.1 hm
    exact hpos x (hsub x hx)
  · intro m₁ h₁ m₂ h₂ hne
    obtain ⟨x, hx, rfl⟩ := List.mem_map.1 h₁
    obtain ⟨y, hy, rfl⟩ := List.mem_map.1 h₂
    exact key x hx y hy (fun e => hne (by rw [e]))

theorem w_ofWord (n z : Nat) : w n (ofWord n z).ext = popc n z 0 := by
  rw [popc_eq, Nat.zero_add]; exact cnt_congr (fun i hi => ofWord_ext n z i hi)

theorem noAdj_ofWord {z : Nat} (h : Nat.beq (Nat.land z (z >>> 1)) 0 = true) :
    NoAdj 33 (ofWord 33 z).ext := by
  intro j hj
  rw [ofWord_ext _ _ _ (by omega), ofWord_ext _ _ _ (by omega)]
  have h1 : (z &&& (z >>> 1)).testBit j = false := by
    rw [show z &&& (z >>> 1) = 0 from Nat.eq_of_beq_eq_true h, Nat.zero_testBit]
  rwa [Nat.testBit_and, Nat.testBit_shiftRight, Nat.add_comm 1 j] at h1

/-! ### The ten-state codebook

Wires `3r, 3r+1` for `r < 9` form twin `r`; wires `3r+2` for `r < 9` carry the single-wire words;
wires `27, ..., 32` are free. A twin is *intact* in bus state `u` if its two wires agree. An intact
twin can be switched together with no opposite transition, at the price of one run instead of two. -/

/-- Table of bit counts of the numbers below `512`, four bits each. -/
def popTable : Nat :=
  0x98878776877676658776766576656554877676657665655476656554655454438776766576656554766565546554544376656554655454436554544354434332877676657665655476656554655454437665655465545443655454435443433276656554655454436554544354434332655454435443433254434332433232218776766576656554766565546554544376656554655454436554544354434332766565546554544365545443544343326554544354434332544343324332322176656554655454436554544354434332655454435443433254434332433232216554544354434332544343324332322154434332433232214332322132212110

/-- Bit count of a number below `512`. -/
def pop9 (x : Nat) : Nat := Nat.land (popTable >>> (4 * x)) 15

/-- Single-wire words, as `(word, twin flips)`. -/
def singles : List (Nat × Nat) := (List.range 9).map (fun r => (2 ^ (3 * r + 2), 0))

/-- Word of twin `r`; switching both wires leaves its status unchanged. -/
def twin (r : Nat) : Nat × Nat := (3 * 2 ^ (3 * r), 0)

/-- The 262 non-adjacent pairs of wires outside the single wires, as `(word, twin flips)`:
bit `r` of the second entry says that the pair changes the status of twin `r`. -/
def pairTab : List (Nat × Nat) := [
  (9, 3), (10, 3), (17, 3), (18, 3), (65, 5), (66, 5), (72, 6), (80, 6), (129, 5), (130, 5),
  (136, 6), (144, 6), (513, 9), (514, 9), (520, 10), (528, 10), (576, 12), (640, 12), (1025, 9),
  (1026, 9), (1032, 10), (1040, 10), (1088, 12), (1152, 12), (4097, 17), (4098, 17), (4104, 18),
  (4112, 18), (4160, 20), (4224, 20), (4608, 24), (5120, 24), (8193, 17), (8194, 17), (8200, 18),
  (8208, 18), (8256, 20), (8320, 20), (8704, 24), (9216, 24), (32769, 33), (32770, 33),
  (32776, 34), (32784, 34), (32832, 36), (32896, 36), (33280, 40), (33792, 40), (36864, 48),
  (40960, 48), (65537, 33), (65538, 33), (65544, 34), (65552, 34), (65600, 36), (65664, 36),
  (66048, 40), (66560, 40), (69632, 48), (73728, 48), (262145, 65), (262146, 65), (262152, 66),
  (262160, 66), (262208, 68), (262272, 68), (262656, 72), (263168, 72), (266240, 80),
  (270336, 80), (294912, 96), (327680, 96), (524289, 65), (524290, 65), (524296, 66),
  (524304, 66), (524352, 68), (524416, 68), (524800, 72), (525312, 72), (528384, 80),
  (532480, 80), (557056, 96), (589824, 96), (2097153, 129), (2097154, 129), (2097160, 130),
  (2097168, 130), (2097216, 132), (2097280, 132), (2097664, 136), (2098176, 136), (2101248, 144),
  (2105344, 144), (2129920, 160), (2162688, 160), (2359296, 192), (2621440, 192), (4194305, 129),
  (4194306, 129), (4194312, 130), (4194320, 130), (4194368, 132), (4194432, 132), (4194816, 136),
  (4195328, 136), (4198400, 144), (4202496, 144), (4227072, 160), (4259840, 160), (4456448, 192),
  (4718592, 192), (16777217, 257), (16777218, 257), (16777224, 258), (16777232, 258),
  (16777280, 260), (16777344, 260), (16777728, 264), (16778240, 264), (16781312, 272),
  (16785408, 272), (16809984, 288), (16842752, 288), (17039360, 320), (17301504, 320),
  (18874368, 384), (20971520, 384), (33554433, 257), (33554434, 257), (33554440, 258),
  (33554448, 258), (33554496, 260), (33554560, 260), (33554944, 264), (33555456, 264),
  (33558528, 272), (33562624, 272), (33587200, 288), (33619968, 288), (33816576, 320),
  (34078720, 320), (35651584, 384), (37748736, 384), (134217729, 1), (134217730, 1),
  (134217736, 2), (134217744, 2), (134217792, 4), (134217856, 4), (134218240, 8), (134218752, 8),
  (134221824, 16), (134225920, 16), (134250496, 32), (134283264, 32), (134479872, 64),
  (134742016, 64), (136314880, 128), (138412032, 128), (150994944, 256), (167772160, 256),
  (268435457, 1), (268435458, 1), (268435464, 2), (268435472, 2), (268435520, 4), (268435584, 4),
  (268435968, 8), (268436480, 8), (268439552, 16), (268443648, 16), (268468224, 32),
  (268500992, 32), (268697600, 64), (268959744, 64), (270532608, 128), (272629760, 128),
  (285212672, 256), (301989888, 256), (536870913, 1), (536870914, 1), (536870920, 2),
  (536870928, 2), (536870976, 4), (536871040, 4), (536871424, 8), (536871936, 8),
  (536875008, 16), (536879104, 16), (536903680, 32), (536936448, 32), (537133056, 64),
  (537395200, 64), (538968064, 128), (541065216, 128), (553648128, 256), (570425344, 256),
  (671088640, 0), (1073741825, 1), (1073741826, 1), (1073741832, 2), (1073741840, 2),
  (1073741888, 4), (1073741952, 4), (1073742336, 8), (1073742848, 8), (1073745920, 16),
  (1073750016, 16), (1073774592, 32), (1073807360, 32), (1074003968, 64), (1074266112, 64),
  (1075838976, 128), (1077936128, 128), (1090519040, 256), (1107296256, 256), (1207959552, 0),
  (1342177280, 0), (2147483649, 1), (2147483650, 1), (2147483656, 2), (2147483664, 2),
  (2147483712, 4), (2147483776, 4), (2147484160, 8), (2147484672, 8), (2147487744, 16),
  (2147491840, 16), (2147516416, 32), (2147549184, 32), (2147745792, 64), (2148007936, 64),
  (2149580800, 128), (2151677952, 128), (2164260864, 256), (2181038080, 256), (2281701376, 0),
  (2415919104, 0), (2684354560, 0), (4294967297, 1), (4294967298, 1), (4294967304, 2),
  (4294967312, 2), (4294967360, 4), (4294967424, 4), (4294967808, 8), (4294968320, 8),
  (4294971392, 16), (4294975488, 16), (4295000064, 32), (4295032832, 32), (4295229440, 64),
  (4295491584, 64), (4297064448, 128), (4299161600, 128), (4311744512, 256), (4328521728, 256),
  (4429185024, 0), (4563402752, 0), (4831838208, 0), (5368709120, 0)]

/-- Pairs ordered by the number of intact twins they lead to, most first. -/
def prio (x : Nat) : List (Nat × Nat) :=
  (List.range 5).flatMap (fun d =>
    pairTab.filter (fun e => Nat.beq (pop9 (x ^^^ e.2) + d) (pop9 x + 2)))

/-- Codebook for twin status `x` (bit `r` set when twin `r` is intact): the 9 single wires, all
intact twins, and the first `247 - t` pairs in priority order. -/
def code (x : Nat) : List (Nat × Nat) :=
  singles ++ (((List.range 9).filter (fun r => x.testBit r)).map twin ++ (prio x).take (247 - pop9 x))

/-- The certified `10 × 10` transition counts. -/
def tcTab : List (List Nat) :=
  [[9, 103, 144, 0, 0, 0, 0, 0, 0, 0],
   [0, 48, 96, 112, 0, 0, 0, 0, 0, 0],
   [0, 11, 77, 84, 84, 0, 0, 0, 0, 0],
   [0, 0, 30, 94, 72, 60, 0, 0, 0, 0],
   [0, 0, 5, 48, 103, 60, 40, 0, 0, 0],
   [0, 0, 0, 20, 60, 104, 48, 24, 0, 0],
   [0, 0, 0, 0, 39, 72, 97, 36, 12, 0],
   [0, 0, 0, 0, 0, 62, 84, 82, 24, 4],
   [0, 0, 0, 0, 0, 0, 89, 96, 59, 12],
   [0, 0, 0, 0, 0, 0, 0, 120, 108, 28]]

def tc (t t' : Nat) : Nat := (tcTab.getD t []).getD t' 0

/-- The ten integer potentials, at scale `B = 65536`. -/
def Vtab : List Int := [0, -1678, -3297, -4902, -6493, -8035, -9571, -11103, -12633, -14161]

def Vt (t : Nat) : Int := Vtab.getD t 0

/-- `Σ_{i<n} f i * 2^(16 i)`. -/
def dig : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | n + 1, f => dig n f + f n * 2 ^ (16 * n)

/-- Everything about twin status `x` that the kernel has to compute. The last line packs the ten
transition counts into one number, 16 bits each. -/
def statusOk (x : Nat) : Bool :=
  Nat.beq (code x).length 256 &&
  Nat.beq ((List.range 9).filter (fun r => x.testBit r)).length (pop9 x) &&
  Nat.beq ((code x).foldr (fun e s => 2 ^ (16 * pop9 (x ^^^ e.2)) + s) 0) (dig 10 (tc (pop9 x)))

/-- The twin flips of a word. -/
def flipsOf (z : Nat) : Nat := pack 9 (fun r => z.testBit (3 * r) ^^ z.testBit (3 * r + 1))

def master : List (Nat × Nat) := singles ++ ((List.range 9).map twin ++ pairTab)

theorem master_pairs : pairsOk (fun e : Nat × Nat => e.1) master = true := by decide +kernel

theorem master_ok : master.all (fun e => Nat.blt e.1 (2 ^ 33) && Nat.ble 1 (popc 33 e.1 0) &&
    Nat.blt e.2 512 && Nat.beq e.2 (flipsOf e.1)) = true := by decide +kernel

theorem singles_ok : singles.all (fun e => Nat.beq (popc 33 e.1 0) 1 &&
    Nat.beq (Nat.land e.1 (e.1 >>> 1)) 0) = true := by decide +kernel

theorem pairs_ok : pairTab.all (fun e => Nat.beq (popc 33 e.1 0) 2 &&
    Nat.beq (Nat.land e.1 (e.1 >>> 1)) 0) = true := by decide +kernel

theorem twins_ok : (List.range 9).all (fun r => Nat.beq (popc 33 (twin r).1 0) 2 &&
    Nat.beq (popc 32 (Nat.land (twin r).1 ((twin r).1 >>> 1)) 0) 1 &&
    (List.range 32).all (fun j => !(Nat.land (twin r).1 ((twin r).1 >>> 1)).testBit j ||
      Nat.beq j (3 * r))) = true := by decide +kernel

/-- `pairTab` is the full list of non-adjacent pairs of wires outside the single wires. -/
theorem pairTab_words : pairTab.map (fun e => e.1) =
    (pairList (fun i => Nat.ble 27 i || !(Nat.beq (i % 3) 2)) 33).map
      (fun p => 2 ^ p.1 + 2 ^ p.2) := by decide +kernel

theorem pop9_check : (List.range 512).all (fun x => Nat.beq (pop9 x) (popc 9 x 0)) = true := by
  decide +kernel

end InterconnectDoublePhase
