import InterconnectDoublePhase.StatefulStatus0
import InterconnectDoublePhase.StatefulStatus1
import InterconnectDoublePhase.StatefulStatus2
import InterconnectDoublePhase.StatefulStatus3
import InterconnectDoublePhase.StatefulStatus4
import InterconnectDoublePhase.StatefulStatus5
import InterconnectDoublePhase.StatefulStatus6
import InterconnectDoublePhase.StatefulStatus7

/-
Pillar 4. Delay-insensitive codes with Miller coefficient at most `2`, for 33 wires and
256 messages.

* `static_di_q0_optimum_503`: a fixed codebook without adjacent ones has total weight at least
  `503`, and an explicit codebook reaches `503`.
* `stateful_di_10state_beats_503`: a codebook that depends on the bus state keeps total weight
  `503` and pays less coupling energy on average, so it beats every such fixed codebook for
  every `λ > 0`.
-/
namespace InterconnectDoublePhase

/-! ### Static codebooks: lower bound -/

theorem q_zero_of_noAdj {n : Nat} {m : Nat → Bool} (h : NoAdj n m) (u : Nat → Bool) :
    q n u m = 0 :=
  cnt_eq_zero_iff.2 (fun j hj => by unfold opp; rw [h j hj]; rfl)

/-- A fixed mask has no opposite adjacent switching in *every* bus state exactly when it has
no two adjacent ones. -/
theorem noAdj_iff_q_zero (n : Nat) (m : Nat → Bool) : NoAdj n m ↔ ∀ u, q n u m = 0 := by
  refine ⟨q_zero_of_noAdj, fun h j hj => ?_⟩
  have h1 := cnt_eq_zero_iff.1 (h (fun i => Nat.beq (i % 2) 0)) j hj
  have h2 : (Nat.beq (j % 2) 0 ^^ Nat.beq ((j + 1) % 2) 0) = true := by
    by_cases h3 : j % 2 = 0
    · rw [h3, show (j + 1) % 2 = 1 by omega]; rfl
    · rw [show j % 2 = 1 by omega, show (j + 1) % 2 = 0 by omega]; rfl
  unfold opp at h1
  dsimp only at h1
  rwa [h2, Bool.and_true] at h1

theorem cnt_compl (n : Nat) (p : Nat → Bool) : cnt n p + cnt n (fun i => !p i) = n := by
  induction n with
  | zero => rfl
  | succ n ih => rw [cnt, cnt]; cases p n <;> simp <;> omega

theorem mem_pairList (f : Nat → Bool) {i j : Nat} : ∀ n, j < n → i + 1 < j →
    f i = true → f j = true → (i, j) ∈ pairList f n
  | 0, h, _, _, _ => absurd h (Nat.not_lt_zero _)
  | n + 1, h, hij, hi, hj => by
    rw [pairList]
    by_cases hjn : j = n
    · subst hjn
      rw [ite_eq_left hj]
      exact List.mem_append.2 (Or.inr (List.mem_map.2 ⟨i,
        List.mem_filter.2 ⟨List.mem_range.2 (by omega), hi⟩, rfl⟩))
    · exact List.mem_append.2 (Or.inl (mem_pairList f n (by omega) hij hi hj))

/-- `2 #pairs + 2 #edges + c = c²`, where `c` counts free positions and `#edges` counts
adjacent free pairs. -/
theorem pairList_count (f : Nat → Bool) (n : Nat) :
    2 * (pairList f n).length + 2 * cnt (n - 1) (fun j => f j && f (j + 1)) + cnt n f
      = cnt n f * cnt n f := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [pairList, List.length_append, Nat.add_sub_cancel]
    cases n with
    | zero =>
      show 2 * (0 + _) + 2 * 0 + (0 + (f 0).toNat) = (0 + (f 0).toNat) * (0 + (f 0).toNat)
      cases f 0 <;> rfl
    | succ n =>
      rw [Nat.add_sub_cancel] at ih ⊢
      have e1 : cnt (n + 1 + 1) f = cnt (n + 1) f + (f (n + 1)).toNat := rfl
      have e2 : cnt (n + 1) (fun j => f j && f (j + 1))
          = cnt n (fun j => f j && f (j + 1)) + (f n && f (n + 1)).toNat := rfl
      have e3 : cnt (n + 1) f = cnt n f + (f n).toNat := rfl
      rw [e1, e2]
      cases hf : f (n + 1)
      · rw [ite_eq_right Bool.false_ne_true]
        simp only [Bool.toNat_false, Bool.and_false, Nat.add_zero, List.length_nil]
        exact ih
      · rw [ite_eq_left rfl, List.length_map, ← cnt_eq_length]
        simp only [Bool.toNat_true, Bool.and_true]
        have e4 : (cnt (n + 1) f + 1) * (cnt (n + 1) f + 1)
            = cnt (n + 1) f * cnt (n + 1) f + 2 * cnt (n + 1) f + 1 := by
          rw [Nat.add_mul, Nat.mul_add, Nat.one_mul, Nat.mul_one]; omega
        rw [e4, ← ih]
        omega

/-- Removing `k` vertices from a path on `n` vertices destroys at most `2k` of its `n-1` edges. -/
theorem path_edges (f : Nat → Bool) (n : Nat) :
    n + 1 + (!f n).toNat + 2 * cnt (n + 1) f
      ≤ cnt n (fun j => f j && f (j + 1)) + 2 * (n + 1) + 1 := by
  induction n with
  | zero =>
    show 0 + 1 + (!f 0).toNat + 2 * (0 + (f 0).toNat) ≤ 0 + 2 * (0 + 1) + 1
    cases f 0 <;> decide
  | succ n ih =>
    have e1 : cnt (n + 1 + 1) f = cnt (n + 1) f + (f (n + 1)).toNat := rfl
    have e2 : cnt (n + 1) (fun j => f j && f (j + 1))
        = cnt n (fun j => f j && f (j + 1)) + (f n && f (n + 1)).toNat := rfl
    rw [e1, e2]
    revert ih
    cases f n <;> cases f (n + 1) <;>
      simp only [Bool.not_false, Bool.not_true, Bool.toNat_true, Bool.toNat_false,
        Bool.and_true, Bool.and_false] <;> intro ih <;> omega

theorem exists_two {n : Nat} {p : Nat → Bool} (h : 2 ≤ cnt n p) :
    ∃ i j, i < j ∧ j < n ∧ p i = true ∧ p j = true := by
  induction n with
  | zero => exact absurd h (by show ¬ 2 ≤ 0; decide)
  | succ n ih =>
    rw [cnt] at h
    cases hp : p n
    · rw [hp] at h
      obtain ⟨i, j, h1, h2, h3, h4⟩ := ih h
      exact ⟨i, j, h1, by omega, h3, h4⟩
    · rw [hp, Bool.toNat_true] at h
      obtain ⟨i, hi, hpi⟩ := exists_of_cnt_pos (show 1 ≤ cnt n p by omega)
      exact ⟨i, n, hi, Nat.lt_succ_self n, hpi, hp⟩

/-- Second switching wire. -/
def second {n : Nat} (m : Mask n) : Nat :=
  firstTrue n (fun i => m.ext i && Nat.blt (leftmost m) i)

theorem second_spec {n : Nat} (m : Mask n) (h : 2 ≤ w n m.ext) :
    leftmost m < second m ∧ second m < n ∧ m.ext (leftmost m) = true ∧ m.ext (second m) = true := by
  obtain ⟨i, j, hij, hj, hi, hmj⟩ := exists_two h
  have h1 := firstTrue_spec (n := n) (by omega) hi
  have h2 : leftmost m < j := by
    by_cases hc : leftmost m < j
    · exact hc
    · have h3 := firstTrue_min n m.ext i (by unfold leftmost at hc; omega)
      rw [hi] at h3; exact nomatch h3
  have h4 := firstTrue_spec (n := n) (i := j) (p := fun i => m.ext i && Nat.blt (leftmost m) i) hj
    (by show (m.ext j && Nat.blt (leftmost m) j) = true
        rw [hmj, show Nat.blt (leftmost m) j = true from Nat.ble_eq_true_of_le h2]; rfl)
  have h5 := and_true' h4.2
  exact ⟨Nat.le_of_ble_eq_true h5.2, h4.1, h1.2, h5.1⟩

theorem three_mul_length_le {α : Type _} (f : α → Nat) (C : List α) (h : ∀ m, m ∈ C → 1 ≤ f m) :
    3 * (C.length : Int) ≤ lsum (fun m => (f m : Int)) C
      + 2 * ((C.filter (fun m => f m == 1)).length : Int)
      + ((C.filter (fun m => f m == 2)).length : Int) := by
  induction C with
  | nil => exact Int.le_refl 0
  | cons x C ih =>
    have ih := ih (fun m hm => h m (List.mem_cons_of_mem _ hm))
    have hx := h x (List.mem_cons_self ..)
    rw [lsum_cons, List.length_cons]
    have hc : f x = 1 ∨ f x = 2 ∨ 3 ≤ f x := by omega
    rcases hc with hc | hc | hc
    · rw [List.filter_cons_of_pos (p := fun m => f m == 1) (nat_beq hc),
        List.filter_cons_of_neg (p := fun m => f m == 2)
          (fun e => by have := nat_of_beq e; omega), List.length_cons]
      omega
    · rw [List.filter_cons_of_neg (p := fun m => f m == 1)
          (fun e => by have := nat_of_beq e; omega),
        List.filter_cons_of_pos (p := fun m => f m == 2) (nat_beq hc), List.length_cons]
      omega
    · rw [List.filter_cons_of_neg (p := fun m => f m == 1)
          (fun e => by have := nat_of_beq e; omega),
        List.filter_cons_of_neg (p := fun m => f m == 2)
          (fun e => by have := nat_of_beq e; omega)]
      omega

theorem filter_one_two_le {α : Type _} (f : α → Nat) (C : List α) :
    (C.filter (fun m => f m == 1)).length + (C.filter (fun m => f m == 2)).length
      ≤ C.length := by
  induction C with
  | nil => exact Nat.le_refl 0
  | cons x C ih =>
    by_cases hc : f x = 1
    · rw [List.filter_cons_of_pos (p := fun m => f m == 1) (nat_beq hc),
        List.filter_cons_of_neg (p := fun m => f m == 2)
          (fun e => by have := nat_of_beq e; omega), List.length_cons, List.length_cons]
      omega
    · rw [List.filter_cons_of_neg (p := fun m => f m == 1) (fun e => hc (nat_of_beq e))]
      have h2 := List.length_filter_le (fun m => f m == 2) [x]
      have h3 : (List.filter (fun m => f m == 2) (x :: C)).length
          = (List.filter (fun m => f m == 2) [x]).length
            + (List.filter (fun m => f m == 2) C).length := by
        rw [← List.length_append, ← List.filter_append]; rfl
      rw [h3, List.length_cons]
      have h4 : [x].length = 1 := rfl
      omega

/-- The finite arithmetic behind the bound: `k` weight-one words, `c` free wires. -/
theorem static_arith : ∀ k, k < 34 → ∀ c, c < 34 → k ≤ 9 ∨ 33 < c + k ∨
    1006 + 4 * k + c * c ≤ 1536 + c + 2 * (2 * c - 34) := by decide

/-- Wire `i` carries a weight-one word of `C`. -/
def used {n : Nat} (C : List (Mask n)) (i : Nat) : Bool := C.any (fun m => (w n m.ext == 1) && m.ext i)

def free {n : Nat} (C : List (Mask n)) (i : Nat) : Bool := !used C i

theorem ones_le_used {n : Nat} {C : List (Mask n)} (hC : Antichain n C) :
    (C.filter (fun m => w n m.ext == 1)).length ≤ cnt n (used C) := by
  rw [cnt_eq_length]
  refine length_le_of_inj (leftmost (n := n)) _ _ (nodup_filter _ hC.nodup) ?_ ?_
  · intro a ha b hb hab
    have ha' := List.mem_filter.1 ha
    have hb' := List.mem_filter.1 hb
    rcases mask_eq_decidable a b with h | h
    · exact h
    · exact absurd hab (interval_antichain_left_injective a b h
        (r_eq_one_of_w_eq_one (nat_of_beq ha'.2)) (r_eq_one_of_w_eq_one (nat_of_beq hb'.2))
        (hC.anti a ha'.1 b hb'.1 h) (hC.anti b hb'.1 a ha'.1 (Ne.symm h)))
  · intro a ha
    have ha' := List.mem_filter.1 ha
    obtain ⟨i, hi, hm⟩ := exists_of_cnt_pos (hC.nonempty a ha'.1)
    have hs := firstTrue_spec hi hm
    refine List.mem_filter.2 ⟨List.mem_range.2 hs.1, List.any_eq_true.2 ⟨a, ha'.1, ?_⟩⟩
    show ((w n a.ext == 1) && a.ext (leftmost a)) = true
    rw [ha'.2]; exact hs.2

theorem twos_le_pairs {n : Nat} {C : List (Mask n)} (hC : Antichain n C)
    (hadj : ∀ m, m ∈ C → NoAdj n m.ext) :
    (C.filter (fun m => w n m.ext == 2)).length ≤ (pairList (free C) n).length := by
  refine length_le_of_inj (fun m : Mask n => (leftmost m, second m)) _ _
    (nodup_filter _ hC.nodup) ?_ ?_
  · intro a ha b hb hab
    have wa := nat_of_beq (List.mem_filter.1 ha).2
    have wb := nat_of_beq (List.mem_filter.1 hb).2
    have sa := second_spec a (by omega)
    have sb := second_spec b (by omega)
    have e1 : leftmost a = leftmost b := congrArg Prod.fst hab
    have e2 : second a = second b := congrArg Prod.snd hab
    have only : ∀ m : Mask n, w n m.ext = 2 → ∀ i, i < n → m.ext i = true →
        i = leftmost m ∨ i = second m := by
      intro m hw i hi hmi
      have s := second_spec m (by omega)
      by_cases h1 : i = leftmost m
      · exact Or.inl h1
      · by_cases h2 : i = second m
        · exact Or.inr h2
        · have := three_le_cnt (n := n) (p := m.ext) h1 h2 (Nat.ne_of_lt s.1) hi
            (by omega) s.2.1 hmi s.2.2.1 s.2.2.2
          unfold w at hw; omega
    have sub : ∀ x y : Mask n, w n x.ext = 2 → y.ext (leftmost x) = true →
        y.ext (second x) = true → ∀ i, i < n → x.ext i = true → y.ext i = true := by
      intro x y hw h1 h2 i hi hx
      rcases only x hw i hi hx with e | e <;> rw [e] <;> assumption
    refine Mask.eq_of_ext (fun i hi => ?_)
    have hab := sub a b wa (e1 ▸ sb.2.2.1) (e2 ▸ sb.2.2.2) i hi
    have hba := sub b a wb (e1 ▸ sa.2.2.1) (e2 ▸ sa.2.2.2) i hi
    cases h1 : a.ext i <;> cases h2 : b.ext i
    · rfl
    · rw [hba h2] at h1; exact nomatch h1
    · rw [hab h1] at h2; exact nomatch h2
    · rfl
  · intro a ha
    have ha' := List.mem_filter.1 ha
    have wa := nat_of_beq ha'.2
    have s := second_spec a (by omega)
    have hne : second a ≠ leftmost a + 1 := by
      intro e
      have h1 := hadj a ha'.1 (leftmost a) (by omega)
      rw [← e, s.2.2.1, s.2.2.2] at h1; exact nomatch h1
    -- a weight-one word cannot sit inside a weight-two word
    have hfree : ∀ i, i < n → a.ext i = true → free C i = true := by
      intro i hi hai
      cases hu : used C i
      · show (!used C i) = true; rw [hu]; rfl
      · obtain ⟨b, hb, hbi⟩ := List.any_eq_true.1 hu
        have hbi := and_true' hbi
        have wb := nat_of_beq hbi.1
        refine absurd (fun k hk hbk => ?_) (hC.anti b hb a ha'.1 (fun e => by
          rw [e] at wb; omega))
        by_cases hki : k = i
        · rw [hki]; exact hai
        · have := two_le_cnt hki hk hi hbk hbi.2
          unfold w at wb; omega
    exact mem_pairList (free C) n s.2.1 (by omega) (hfree _ (by omega) s.2.2.1)
      (hfree _ s.2.1 s.2.2.2)

/-- **Static lower bound.** An antichain of 256 masks on 33 wires without adjacent ones has
total weight at least `503`. -/
theorem static_di_q0_lower (C : List (Mask 33)) (hC : Antichain 33 C) (hlen : C.length = 256)
    (hadj : ∀ m, m ∈ C → NoAdj 33 m.ext) : 503 ≤ lsum (fun m => (w 33 m.ext : Int)) C := by
  have h3 := three_mul_length_le (fun m : Mask 33 => w 33 m.ext) C hC.nonempty
  have h12 := filter_one_two_le (fun m : Mask 33 => w 33 m.ext) C
  have hk := ones_le_used hC
  have ht := twos_le_pairs hC hadj
  have hc : cnt 33 (used C) + cnt 33 (free C) = 33 := cnt_compl 33 (used C)
  have hp : 2 * (pairList (free C) 33).length + 2 * cnt 32 (fun j => free C j && free C (j + 1))
      + cnt 33 (free C) = cnt 33 (free C) * cnt 33 (free C) := pairList_count (free C) 33
  have he : 32 + 1 + (!free C 32).toNat + 2 * cnt 33 (free C)
      ≤ cnt 32 (fun j => free C j && free C (j + 1)) + 2 * (32 + 1) + 1 := path_edges (free C) 32
  have ha := static_arith (C.filter (fun m => w 33 m.ext == 1)).length
    (by omega) (cnt 33 (free C)) (Nat.lt_succ_of_le (cnt_le 33 (free C)))
  rw [hlen] at h3 h12
  generalize cnt 33 (free C) * cnt 33 (free C) = cc at hp ha
  generalize cnt 32 (fun j => free C j && free C (j + 1)) = ee at hp he
  generalize cnt 33 (free C) = c at hp ha he hc
  generalize (pairList (free C) 33).length = pp at hp ht
  generalize (C.filter (fun m => w 33 m.ext == 1)).length = k at h3 h12 hk ha
  generalize (C.filter (fun m => w 33 m.ext == 2)).length = t at h3 h12 ht
  generalize lsum (fun m : Mask 33 => (w 33 m.ext : Int)) C = W at h3 ⊢
  clear hadj hC
  rcases ha with ha | ha | ha <;> omega

/-- Energy form of the lower bound, for `λ = β / α` and any bus state. -/
theorem static_di_q0_energy_floor (C : List (Mask 33)) (hC : Antichain 33 C)
    (hlen : C.length = 256) (hadj : ∀ m, m ∈ C → NoAdj 33 m.ext) (α β : Int)
    (hα : 0 ≤ α) (hβ : 0 ≤ β) (u : Nat → Bool) :
    503 * (α + 2 * β) ≤ lsum (fun m => E_ab 33 α β u (flip u m.ext)) C := by
  have h := Int.mul_le_mul_of_nonneg_left (static_di_q0_lower C hC hlen hadj)
    (show 0 ≤ α + 2 * β by omega)
  rw [← lsum_mul, Int.mul_comm] at h
  refine Int.le_trans h (lsum_le (fun m hm => ?_))
  have hq := q_zero_of_noAdj (hadj m hm) u
  have hr : r 33 m.ext = w 33 m.ext := by
    have h1 : r 33 m.ext + cnt 32 (fun j => m.ext j && m.ext (j + 1)) = w 33 m.ext :=
      runs_add_adj 32 m.ext
    have h2 : cnt 32 (fun j => m.ext j && m.ext (j + 1)) = 0 := cnt_eq_zero_iff.2 (hadj m hm)
    omega
  rw [energy_ab_runs 33 (by decide), mask_flip, hq, hr, Int.add_mul, Int.mul_add β,
    Int.mul_assoc 2, Int.mul_left_comm 2]
  omega

/-- The explicit codebook: 9 single wires `{2, 5, ..., 26}` and 247 non-adjacent pairs
of the remaining wires. -/
def staticWords : List Nat := [
  4, 32, 256, 2048, 16384, 131072, 1048576, 8388608, 67108864, 9, 17, 65, 129, 513, 1025, 4097,
  8193, 32769, 65537, 262145, 524289, 2097153, 4194305, 16777217, 33554433, 134217729, 268435457,
  536870913, 1073741825, 2147483649, 4294967297, 10, 18, 66, 130, 514, 1026, 4098, 8194, 32770,
  65538, 262146, 524290, 2097154, 4194306, 16777218, 33554434, 134217730, 268435458, 536870914,
  1073741826, 2147483650, 4294967298, 72, 136, 520, 1032, 4104, 8200, 32776, 65544, 262152,
  524296, 2097160, 4194312, 16777224, 33554440, 134217736, 268435464, 536870920, 1073741832,
  2147483656, 4294967304, 80, 144, 528, 1040, 4112, 8208, 32784, 65552, 262160, 524304, 2097168,
  4194320, 16777232, 33554448, 134217744, 268435472, 536870928, 1073741840, 2147483664,
  4294967312, 576, 1088, 4160, 8256, 32832, 65600, 262208, 524352, 2097216, 4194368, 16777280,
  33554496, 134217792, 268435520, 536870976, 1073741888, 2147483712, 4294967360, 640, 1152, 4224,
  8320, 32896, 65664, 262272, 524416, 2097280, 4194432, 16777344, 33554560, 134217856, 268435584,
  536871040, 1073741952, 2147483776, 4294967424, 4608, 8704, 33280, 66048, 262656, 524800,
  2097664, 4194816, 16777728, 33554944, 134218240, 268435968, 536871424, 1073742336, 2147484160,
  4294967808, 5120, 9216, 33792, 66560, 263168, 525312, 2098176, 4195328, 16778240, 33555456,
  134218752, 268436480, 536871936, 1073742848, 2147484672, 4294968320, 36864, 69632, 266240,
  528384, 2101248, 4198400, 16781312, 33558528, 134221824, 268439552, 536875008, 1073745920,
  2147487744, 4294971392, 40960, 73728, 270336, 532480, 2105344, 4202496, 16785408, 33562624,
  134225920, 268443648, 536879104, 1073750016, 2147491840, 4294975488, 294912, 557056, 2129920,
  4227072, 16809984, 33587200, 134250496, 268468224, 536903680, 1073774592, 2147516416,
  4295000064, 327680, 589824, 2162688, 4259840, 16842752, 33619968, 134283264, 268500992,
  536936448, 1073807360, 2147549184, 4295032832, 2359296, 4456448, 17039360, 33816576, 134479872,
  268697600, 537133056, 1074003968, 2147745792, 4295229440, 2621440, 4718592, 17301504, 34078720,
  134742016, 268959744, 537395200, 1074266112, 2148007936, 4295491584, 18874368, 35651584,
  136314880, 270532608, 538968064, 1075838976, 2149580800, 4297064448, 20971520, 37748736,
  138412032, 272629760, 541065216, 1077936128, 2151677952, 4299161600, 150994944, 285212672,
  553648128, 1090519040, 2164260864, 4311744512, 167772160]

/-- Kernel-checked facts about `staticWords`. -/
def staticOk (l : List Nat) : Bool :=
  Nat.beq l.length 256 && pairsOk (fun z => z) l &&
  l.all (fun z => Nat.blt z (2 ^ 33) && Nat.ble 1 (popc 33 z 0)
    && Nat.beq (Nat.land z (z >>> 1)) 0) &&
  Nat.beq (l.foldr (fun z s => popc 33 z 0 + s) 0) 503

theorem staticOk_true : staticOk staticWords = true := by decide +kernel

def staticCode : List (Mask 33) := staticWords.map (fun z => ofWord 33 z)

theorem lsum_eq_foldr (f : Nat → Nat) (l : List Nat) :
    lsum (fun z => (f z : Int)) l = ((l.foldr (fun z s => f z + s) 0 : Nat) : Int) := by
  induction l with
  | nil => rfl
  | cons x l ih => rw [lsum_cons, ih, List.foldr_cons, Int.natCast_add]

theorem weight_words (l : List Nat) (N : Nat)
    (h : l.foldr (fun z s => popc 33 z 0 + s) 0 = N) :
    lsum (fun m => (w 33 m.ext : Int)) (l.map (fun z => ofWord 33 z)) = N := by
  rw [lsum_map, ← h, ← lsum_eq_foldr (fun z => popc 33 z 0)]
  exact lsum_congr (fun z _ => by rw [w_ofWord])

theorem staticOk_sound (l : List Nat) (h : staticOk l = true) :
    Antichain 33 (l.map (fun z => ofWord 33 z)) ∧ (l.map (fun z => ofWord 33 z)).length = 256 ∧
    (∀ m, m ∈ l.map (fun z => ofWord 33 z) → NoAdj 33 m.ext) ∧
    lsum (fun m => (w 33 m.ext : Int)) (l.map (fun z => ofWord 33 z)) = 503 := by
  obtain ⟨h, hsum⟩ := and_true' h
  obtain ⟨h, hall⟩ := and_true' h
  obtain ⟨hlen, hp⟩ := and_true' h
  have hall : ∀ z, z ∈ l → z < 2 ^ 33 ∧ 1 ≤ popc 33 z 0 ∧
      Nat.beq (Nat.land z (z >>> 1)) 0 = true := fun z hz =>
    have h1 := and_true' (List.all_eq_true.1 hall z hz)
    have h2 := and_true' h1.1
    ⟨Nat.le_of_ble_eq_true h2.1, Nat.le_of_ble_eq_true h2.2, h1.2⟩
  refine ⟨antichain_of_pairsOk 33 (fun z => z) l l hp (pairsOk_spec _ _ hp).1
    (fun _ h => h) (fun z hz => (hall z hz).1)
    (fun z hz => by rw [w_ofWord]; exact (hall z hz).2.1), ?_, ?_, ?_⟩
  · rw [List.length_map]; exact Nat.eq_of_beq_eq_true hlen
  · intro m hm
    obtain ⟨z, hz, rfl⟩ := List.mem_map.1 hm
    exact noAdj_ofWord (hall z hz).2.2
  · exact weight_words l 503 (Nat.eq_of_beq_eq_true hsum)

/-- **Static optimum.** Among antichains of 256 masks on 33 wires with no adjacent ones
(equivalently, no opposite adjacent switching in any bus state), the least total weight is
exactly `503`. -/
theorem static_di_q0_optimum_503 :
    (∀ C : List (Mask 33), Antichain 33 C → C.length = 256 →
      (∀ m, m ∈ C → NoAdj 33 m.ext) → 503 ≤ lsum (fun m => (w 33 m.ext : Int)) C) ∧
    (Antichain 33 staticCode ∧ staticCode.length = 256 ∧
      (∀ m, m ∈ staticCode → NoAdj 33 m.ext) ∧
      lsum (fun m => (w 33 m.ext : Int)) staticCode = 503) := by
  exact ⟨static_di_q0_lower, staticOk_sound staticWords staticOk_true⟩

/-! ### The ten-state codebook: counting -/

theorem dig_lt (n : Nat) (f : Nat → Nat) (h : ∀ i, i < n → f i < 2 ^ 16) :
    dig n f < 2 ^ (16 * n) := by
  induction n with
  | zero => exact Nat.one_pos
  | succ n ih =>
    have h1 := ih (fun i hi => h i (Nat.lt_succ_of_lt hi))
    have h2 : (f n + 1) * 2 ^ (16 * n) ≤ 2 ^ 16 * 2 ^ (16 * n) :=
      Nat.mul_le_mul_right _ (h n (Nat.lt_succ_self n))
    rw [dig, show 16 * (n + 1) = 16 + 16 * n by omega, Nat.pow_add]
    rw [Nat.add_mul, Nat.one_mul] at h2
    omega

/-- Digits below `2^16` are determined by the packed number. -/
theorem dig_inj (n : Nat) (f g : Nat → Nat) (hf : ∀ i, i < n → f i < 2 ^ 16)
    (hg : ∀ i, i < n → g i < 2 ^ 16) (h : dig n f = dig n g) : ∀ i, i < n → f i = g i := by
  induction n with
  | zero => intro i hi; exact absurd hi (Nat.not_lt_zero _)
  | succ n ih =>
    have lf := dig_lt n f (fun i hi => hf i (Nat.lt_succ_of_lt hi))
    have lg := dig_lt n g (fun i hi => hg i (Nat.lt_succ_of_lt hi))
    have hp : 0 < 2 ^ (16 * n) := Nat.two_pow_pos _
    rw [dig, dig] at h
    have h1 : f n = g n := by
      have h2 := congrArg (· / 2 ^ (16 * n)) h
      rwa [Nat.add_mul_div_right _ _ hp, Nat.add_mul_div_right _ _ hp, Nat.div_eq_of_lt lf,
        Nat.div_eq_of_lt lg, Nat.zero_add, Nat.zero_add] at h2
    rw [h1] at h
    intro i hi
    by_cases hin : i = n
    · rw [hin, h1]
    · exact ih (fun i hi => hf i (Nat.lt_succ_of_lt hi)) (fun i hi => hg i (Nat.lt_succ_of_lt hi))
        (Nat.add_right_cancel h) i (by omega)

/-- How many entries of `l` have class `t`. -/
def classCount {α : Type _} (c : α → Nat) (l : List α) (t : Nat) : Nat :=
  (l.filter (fun x => Nat.beq (c x) t)).length

theorem classCount_cons {α : Type _} (c : α → Nat) (x : α) (l : List α) (t : Nat) :
    classCount c (x :: l) t = (if c x = t then 1 else 0) + classCount c l t := by
  unfold classCount
  by_cases h : c x = t
  · rw [List.filter_cons_of_pos (p := fun x => Nat.beq (c x) t) (nat_beq h), ite_eq_left h,
      List.length_cons, Nat.add_comm]
  · rw [List.filter_cons_of_neg (p := fun x => Nat.beq (c x) t) (fun e => h (nat_of_beq e)),
      ite_eq_right h, Nat.zero_add]

theorem dig_unit (n a : Nat) (f : Nat → Nat) (ha : a < n) :
    dig n (fun t => (if a = t then 1 else 0) + f t) = 2 ^ (16 * a) + dig n f := by
  induction n with
  | zero => exact absurd ha (Nat.not_lt_zero _)
  | succ n ih =>
    rw [dig, dig]
    by_cases h : a = n
    · have hz : ∀ k, k ≤ n → dig k (fun t => (if a = t then 1 else 0) + f t) = dig k f := by
        intro k
        induction k with
        | zero => intro _; rfl
        | succ k ihk =>
          intro hk
          rw [dig, dig, ihk (by omega), ite_eq_right (show ¬ a = k by omega), Nat.zero_add]
      rw [hz n (Nat.le_refl n), ite_eq_left h, Nat.add_mul, Nat.one_mul, h]; omega
    · rw [ih (by omega), ite_eq_right h, Nat.zero_add]; omega

theorem packed_eq_dig {α : Type _} (n : Nat) (c : α → Nat) (l : List α)
    (h : ∀ x, x ∈ l → c x < n) :
    l.foldr (fun e s => 2 ^ (16 * c e) + s) 0 = dig n (classCount c l) := by
  induction l with
  | nil =>
    clear h
    induction n with
    | zero => rfl
    | succ n ih => rw [dig, ← ih]; show 0 = 0 + 0 * _; rw [Nat.zero_mul]
  | cons x l ih =>
    rw [List.foldr_cons, ih (fun y hy => h y (List.mem_cons_of_mem _ hy)),
      ← dig_unit n (c x) _ (h x (List.mem_cons_self ..))]
    congr 1
    funext t
    exact (classCount_cons c x l t).symm

theorem lsum_range_unit (g : Nat → Int) (a : Nat) : ∀ n, a < n →
    lsum (fun t => ((if a = t then 1 else 0 : Nat) : Int) * g t) (List.range n) = g a := by
  have hz : ∀ k, k ≤ a →
      lsum (fun t => ((if a = t then 1 else 0 : Nat) : Int) * g t) (List.range k) = 0 := by
    intro k
    induction k with
    | zero => intro _; rfl
    | succ k ih =>
      intro hk
      rw [List.range_succ, lsum_append, ih (by omega), lsum_cons,
        ite_eq_right (show ¬ a = k by omega)]
      show 0 + (((0 : Nat) : Int) * g k + 0) = 0
      rw [Int.natCast_zero, Int.zero_mul]; rfl
  intro n
  induction n with
  | zero => intro h; exact absurd h (Nat.not_lt_zero _)
  | succ n ih =>
    intro h
    rw [List.range_succ, lsum_append, lsum_cons, lsum_nil]
    by_cases hn : a = n
    · rw [hz n (by omega), ite_eq_left hn, hn, Int.natCast_one, Int.one_mul]; omega
    · rw [ih (by omega), ite_eq_right hn, Int.natCast_zero, Int.zero_mul]; omega

/-- A sum that depends only on the class can be taken class by class. -/
theorem lsum_by_class {α : Type _} (n : Nat) (c : α → Nat) (g : Nat → Int) (l : List α)
    (h : ∀ x, x ∈ l → c x < n) :
    lsum (fun x => g (c x)) l = lsum (fun t => (classCount c l t : Int) * g t) (List.range n) := by
  induction l with
  | nil =>
    rw [lsum_nil, lsum_congr (g := fun _ => 0) (fun t _ => by
      show ((0 : Nat) : Int) * g t = 0; rw [Int.natCast_zero, Int.zero_mul]), lsum_const,
      Int.mul_zero]
  | cons x l ih =>
    rw [lsum_cons, ih (fun y hy => h y (List.mem_cons_of_mem _ hy)),
      ← lsum_range_unit g (c x) n (h x (List.mem_cons_self ..)), ← lsum_add]
    refine lsum_congr (fun t _ => ?_)
    rw [classCount_cons, Int.natCast_add, Int.add_mul]

theorem status_all (x : Nat) (hx : x < 512) : statusOk x = true := by
  have key : ∀ k, (List.range 64).all (fun i => statusOk (k + i)) = true → k ≤ x → x < k + 64 →
      statusOk x = true := by
    intro k h h1 h2
    have h3 := List.all_eq_true.1 h (x - k) (List.mem_range.2 (by omega))
    rwa [show k + (x - k) = x by omega] at h3
  by_cases h0 : x < 64
  · exact key 0 status_block_0 (by omega) (by omega)
  by_cases h1 : x < 128
  · exact key 64 status_block_1 (by omega) (by omega)
  by_cases h2 : x < 192
  · exact key 128 status_block_2 (by omega) (by omega)
  by_cases h3 : x < 256
  · exact key 192 status_block_3 (by omega) (by omega)
  by_cases h4 : x < 320
  · exact key 256 status_block_4 (by omega) (by omega)
  by_cases h5 : x < 384
  · exact key 320 status_block_5 (by omega) (by omega)
  by_cases h6 : x < 448
  · exact key 384 status_block_6 (by omega) (by omega)
  exact key 448 status_block_7 (by omega) (by omega)

theorem pop9_eq (x : Nat) (hx : x < 512) : pop9 x = cnt 9 x.testBit := by
  have h := Nat.eq_of_beq_eq_true (List.all_eq_true.1 pop9_check x (List.mem_range.2 hx))
  rw [h, popc_eq, Nat.zero_add]

theorem mem_filter_of {α : Type _} {p : α → Bool} {l : List α} {x : α} (h : x ∈ l.filter p) :
    x ∈ l := (List.mem_filter.1 h).1

theorem prio_sub (x : Nat) (e : Nat × Nat) (h : e ∈ prio x) : e ∈ pairTab := by
  obtain ⟨d, _, hd⟩ := List.mem_flatMap.1 h
  exact mem_filter_of hd

theorem code_sub_master (x : Nat) (e : Nat × Nat) (h : e ∈ code x) : e ∈ master := by
  rcases List.mem_append.1 h with h | h
  · exact List.mem_append.2 (Or.inl h)
  · refine List.mem_append.2 (Or.inr (List.mem_append.2 ?_))
    rcases List.mem_append.1 h with h | h
    · obtain ⟨r, hr, rfl⟩ := List.mem_map.1 h
      exact Or.inl (List.mem_map.2 ⟨r, mem_filter_of hr, rfl⟩)
    · exact Or.inr (prio_sub x e (List.mem_of_mem_take h))

theorem prio_nodup (x : Nat) (h : pairTab.Nodup) : (prio x).Nodup := by
  have key : ∀ ds : List Nat, ds.Nodup → (ds.flatMap (fun d =>
      pairTab.filter (fun e => Nat.beq (pop9 (x ^^^ e.2) + d) (pop9 x + 2)))).Nodup := by
    intro ds
    induction ds with
    | nil => intro _; exact List.Pairwise.nil
    | cons d ds ih =>
      intro hd
      have hd := List.nodup_cons.1 hd
      rw [List.flatMap_cons]
      refine nodup_append' (nodup_filter _ h) (ih hd.2) (fun e h1 h2 => ?_)
      obtain ⟨d', hd', h3⟩ := List.mem_flatMap.1 h2
      have e1 := nat_of_beq (List.mem_filter.1 h1).2
      have e2 := nat_of_beq (List.mem_filter.1 h3).2
      have e3 : d = d' := by omega
      exact hd.1 (e3 ▸ hd')
  exact key _ (nodup_range' 5)

theorem code_nodup (x : Nat) : (code x).Nodup := by
  have h := (pairsOk_spec _ _ master_pairs).1
  obtain ⟨h1, h2, h3⟩ := List.pairwise_append.1 h
  obtain ⟨h4, h5, h6⟩ := List.pairwise_append.1 h2
  have hpow : ∀ i j, i < j → 2 ^ i < 2 ^ j := fun i j hij =>
    Nat.lt_of_lt_of_le (Nat.pow_lt_pow_succ (a := 2) (by decide))
      (Nat.pow_le_pow_right (by decide) (show i + 1 ≤ j from hij))
  have htw : ∀ l : List Nat, l.Nodup → (l.map twin).Nodup := by
    intro l hl
    refine nodup_map_of_inj (fun a _ b _ hab => ?_) hl
    have h7 : 3 * 2 ^ (3 * a) = 3 * 2 ^ (3 * b) := congrArg Prod.fst hab
    have h8 : 2 ^ (3 * a) = 2 ^ (3 * b) := by omega
    rcases Nat.lt_trichotomy (3 * a) (3 * b) with h9 | h9 | h9
    · exact absurd h8 (Nat.ne_of_lt (hpow _ _ h9))
    · omega
    · exact absurd h8 (Nat.ne_of_gt (hpow _ _ h9))
  refine nodup_append' h1 (nodup_append' (htw _ (nodup_filter _ (nodup_range' 9)))
    (List.Pairwise.sublist (List.take_sublist _ _) (prio_nodup x h5)) ?_) ?_
  · intro e he he'
    obtain ⟨r, hr, rfl⟩ := List.mem_map.1 he
    exact h6 _ (List.mem_map.2 ⟨r, mem_filter_of hr, rfl⟩) _
      (prio_sub x _ (List.mem_of_mem_take he')) rfl
  · intro e he he'
    refine h3 e he e ?_ rfl
    rcases List.mem_append.1 he' with h | h
    · obtain ⟨r, hr, rfl⟩ := List.mem_map.1 h
      exact List.mem_append.2 (Or.inl (List.mem_map.2 ⟨r, mem_filter_of hr, rfl⟩))
    · exact List.mem_append.2 (Or.inr (prio_sub x _ (List.mem_of_mem_take h)))

theorem master_facts (e : Nat × Nat) (h : e ∈ master) :
    e.1 < 2 ^ 33 ∧ 1 ≤ popc 33 e.1 0 ∧ e.2 < 512 ∧ e.2 = flipsOf e.1 := by
  obtain ⟨h, h4⟩ := and_true' (List.all_eq_true.1 master_ok e h)
  obtain ⟨h, h3⟩ := and_true' h
  obtain ⟨h1, h2⟩ := and_true' h
  exact ⟨Nat.le_of_ble_eq_true h1, Nat.le_of_ble_eq_true h2, Nat.le_of_ble_eq_true h3,
    Nat.eq_of_beq_eq_true h4⟩

/-- Next intact-twin counts of a codeword stay below ten. -/
theorem next_lt (x : Nat) (hx : x < 512) (e : Nat × Nat) (h : e ∈ code x) :
    pop9 (x ^^^ e.2) < 10 := by
  have h2 := (master_facts e (code_sub_master x e h)).2.2.1
  rw [pop9_eq _ (Nat.xor_lt_two_pow (n := 9) hx h2)]
  exact Nat.lt_succ_of_le (cnt_le 9 _)

theorem tc_small : (List.range 10).all (fun t => (List.range 10).all (fun t' =>
    Nat.blt (tc t t') (2 ^ 16))) = true := by decide +kernel

/-- What the kernel check says about twin status `x`. -/
theorem status_facts (x : Nat) (hx : x < 512) :
    (code x).length = 256 ∧ ((List.range 9).filter (fun r => x.testBit r)).length = pop9 x ∧
    ∀ t', t' < 10 → classCount (fun e : Nat × Nat => pop9 (x ^^^ e.2)) (code x) t'
      = tc (pop9 x) t' := by
  obtain ⟨h, h3⟩ := and_true' (status_all x hx)
  obtain ⟨h1, h2⟩ := and_true' h
  have h1 := Nat.eq_of_beq_eq_true h1
  refine ⟨h1, Nat.eq_of_beq_eq_true h2, ?_⟩
  have h3 := Nat.eq_of_beq_eq_true h3
  rw [packed_eq_dig 10 (fun e : Nat × Nat => pop9 (x ^^^ e.2)) (code x) (next_lt x hx)] at h3
  refine dig_inj 10 _ _ (fun t _ => ?_) (fun t ht => ?_) h3
  · refine Nat.lt_of_le_of_lt (List.length_filter_le _ _) ?_
    rw [h1]; decide
  · have h4 : pop9 x < 10 := by
      rw [pop9_eq x hx]; exact Nat.lt_succ_of_le (cnt_le 9 _)
    exact Nat.le_of_ble_eq_true (List.all_eq_true.1 (List.all_eq_true.1 tc_small _
      (List.mem_range.2 h4)) t (List.mem_range.2 ht))

/-- A sum over the codebook whose terms are fixed on each of the three kinds of words. -/
theorem code_sum (x : Nat) (hx : x < 512) (f : Nat × Nat → Int) (a b c : Int)
    (ha : ∀ e, e ∈ singles → f e = a)
    (hb : ∀ r, r < 9 → f (twin r) = b) (hc : ∀ e, e ∈ pairTab → f e = c) :
    lsum f (code x) = 9 * a + (pop9 x : Int) * b + (247 - (pop9 x : Int)) * c := by
  obtain ⟨h1, h2, _⟩ := status_facts x hx
  have h3 : singles.length = 9 := rfl
  unfold code at h1 ⊢
  rw [List.length_append, List.length_append, List.length_map, h2, h3] at h1
  rw [lsum_append, lsum_append, lsum_congr (fun e he => ha e he), lsum_const, lsum_map,
    lsum_congr (fun r hr => hb r (List.mem_range.1 (mem_filter_of hr))), lsum_const, h2,
    lsum_congr (fun e he => hc e (prio_sub x e (List.mem_of_mem_take he))), lsum_const, h3]
  generalize ((prio x).take (247 - pop9 x)).length = L at h1 ⊢
  rw [show (L : Int) = 247 - (pop9 x : Int) by omega]
  omega

/-! ### The ten-state codebook on the bus -/

/-- Twin `r` is intact in `u`: wires `3r` and `3r+1` agree. -/
def intact (u : Nat → Bool) (r : Nat) : Bool := !(u (3 * r) ^^ u (3 * r + 1))

/-- Number of intact twins: the state `t ∈ {0, ..., 9}`. -/
def intactCount (u : Nat → Bool) : Nat := cnt 9 (intact u)

/-- Twin status of a bus state as a 9-bit number. -/
def status (u : Nat → Bool) : Nat := pack 9 (intact u)

theorem status_lt (u : Nat → Bool) : status u < 512 := pack_lt 9 _

theorem pop9_status (u : Nat → Bool) : pop9 (status u) = intactCount u := by
  rw [pop9_eq _ (status_lt u)]
  refine cnt_congr (fun i hi => ?_)
  unfold status
  rw [testBit_pack, decide_eq_true hi, Bool.true_and]

/-- The codebook used in bus state `u`. -/
def diCode (u : Nat → Bool) : List (Mask 33) := (code (status u)).map (fun e => ofWord 33 e.1)

/-- A codeword moves the twin status by its recorded flips. -/
theorem intactCount_flip (u : Nat → Bool) (e : Nat × Nat) (h : e ∈ master) :
    intactCount (flip u (ofWord 33 e.1).ext) = pop9 (status u ^^^ e.2) := by
  obtain ⟨_, _, h3, h4⟩ := master_facts e h
  rw [pop9_eq _ (Nat.xor_lt_two_pow (n := 9) (status_lt u) h3)]
  refine cnt_congr (fun i hi => ?_)
  rw [Nat.testBit_xor, h4]
  unfold status flipsOf intact flip
  rw [testBit_pack, testBit_pack, decide_eq_true hi, ofWord_ext _ _ _ (by omega),
    ofWord_ext _ _ _ (by omega)]
  cases u (3 * i) <;> cases u (3 * i + 1) <;> cases e.1.testBit (3 * i) <;>
    cases e.1.testBit (3 * i + 1) <;> rfl

theorem runs33 (m : Nat → Bool) :
    r 33 m + cnt 32 (fun j => m j && m (j + 1)) = w 33 m := runs_add_adj 32 m

theorem adj_ofWord (z : Nat) : cnt 32 (fun j => (ofWord 33 z).ext j && (ofWord 33 z).ext (j + 1))
    = popc 32 (Nat.land z (z >>> 1)) 0 := by
  rw [popc_eq, Nat.zero_add]
  refine cnt_congr (fun j hj => ?_)
  rw [ofWord_ext _ _ _ (by omega), ofWord_ext _ _ _ (by omega)]
  show _ = (z &&& (z >>> 1)).testBit j
  rw [Nat.testBit_and, Nat.testBit_shiftRight, Nat.add_comm 1 j]

theorem single_facts (e : Nat × Nat) (h : e ∈ singles) :
    NoAdj 33 (ofWord 33 e.1).ext ∧ w 33 (ofWord 33 e.1).ext = 1 ∧ r 33 (ofWord 33 e.1).ext = 1 := by
  have h := and_true' (List.all_eq_true.1 singles_ok e h)
  have h1 := noAdj_ofWord h.2
  have h2 : w 33 (ofWord 33 e.1).ext = 1 := by rw [w_ofWord]; exact Nat.eq_of_beq_eq_true h.1
  exact ⟨h1, h2, r_eq_one_of_w_eq_one h2⟩

theorem pair_facts (e : Nat × Nat) (h : e ∈ pairTab) :
    NoAdj 33 (ofWord 33 e.1).ext ∧ w 33 (ofWord 33 e.1).ext = 2 ∧ r 33 (ofWord 33 e.1).ext = 2 := by
  have h := and_true' (List.all_eq_true.1 pairs_ok e h)
  have h1 := noAdj_ofWord h.2
  have h2 : w 33 (ofWord 33 e.1).ext = 2 := by rw [w_ofWord]; exact Nat.eq_of_beq_eq_true h.1
  have h3 := runs33 (ofWord 33 e.1).ext
  have h4 : cnt 32 (fun j => (ofWord 33 e.1).ext j && (ofWord 33 e.1).ext (j + 1)) = 0 :=
    cnt_eq_zero_iff.2 h1
  exact ⟨h1, h2, by omega⟩

theorem twin_facts (r' : Nat) (h : r' < 9) :
    w 33 (ofWord 33 (twin r').1).ext = 2 ∧ r 33 (ofWord 33 (twin r').1).ext = 1 ∧
    ∀ j, j < 32 → ((ofWord 33 (twin r').1).ext j && (ofWord 33 (twin r').1).ext (j + 1)) = true →
      j = 3 * r' := by
  obtain ⟨h, h3⟩ := and_true' (List.all_eq_true.1 twins_ok r' (List.mem_range.2 h))
  obtain ⟨h1, h2⟩ := and_true' h
  have h1 : w 33 (ofWord 33 (twin r').1).ext = 2 := by
    rw [w_ofWord]; exact Nat.eq_of_beq_eq_true h1
  have h4 := runs33 (ofWord 33 (twin r').1).ext
  rw [adj_ofWord, Nat.eq_of_beq_eq_true h2] at h4
  refine ⟨h1, by omega, fun j hj hb => ?_⟩
  have h5 := List.all_eq_true.1 h3 j (List.mem_range.2 hj)
  rw [ofWord_ext _ _ _ (by omega), ofWord_ext _ _ _ (by omega)] at hb
  have h6 : (Nat.land (twin r').1 ((twin r').1 >>> 1)).testBit j = true := by
    show ((twin r').1 &&& ((twin r').1 >>> 1)).testBit j = true
    rw [Nat.testBit_and, Nat.testBit_shiftRight, Nat.add_comm 1 j]; exact hb
  rw [h6] at h5
  exact Nat.eq_of_beq_eq_true h5

/-- Every codeword used in state `u` has no opposite adjacent transition in `u`. -/
theorem diCode_q_zero (u : Nat → Bool) (e : Nat × Nat) (h : e ∈ code (status u)) :
    q 33 u (ofWord 33 e.1).ext = 0 := by
  rcases List.mem_append.1 h with h | h
  · exact q_zero_of_noAdj (single_facts e h).1 u
  · rcases List.mem_append.1 h with h | h
    · obtain ⟨r', hr, rfl⟩ := List.mem_map.1 h
      have hr := List.mem_filter.1 hr
      have hr9 := List.mem_range.1 hr.1
      have hi := hr.2
      unfold status at hi
      rw [testBit_pack, decide_eq_true hr9, Bool.true_and] at hi
      refine cnt_eq_zero_iff.2 (fun j hj => ?_)
      unfold opp
      cases hb : ((ofWord 33 (twin r').1).ext j && (ofWord 33 (twin r').1).ext (j + 1))
      · rfl
      · have hj3 := (twin_facts r' hr9).2.2 j hj hb
        subst hj3
        unfold intact at hi
        revert hi
        cases u (3 * r') <;> cases u (3 * r' + 1) <;> decide
    · exact q_zero_of_noAdj (pair_facts e (prio_sub _ e (List.mem_of_mem_take h))).1 u

/-- **The codebook in every bus state.** For every `u` with `t` intact twins: 256 words, an
antichain, no opposite adjacent transition, total weight `503`, total coupling `1006 - 2t`, and
exactly `tc t t'` words lead to a state with `t'` intact twins. -/
theorem stateful_code_facts (u : Nat → Bool) :
    (diCode u).length = 256 ∧ Antichain 33 (diCode u) ∧
    (∀ m, m ∈ diCode u → q 33 u m.ext = 0) ∧
    lsum (fun m => (w 33 m.ext : Int)) (diCode u) = 503 ∧
    lsum (fun m => 2 * (r 33 m.ext : Int)) (diCode u) = 1006 - 2 * (intactCount u : Int) ∧
    intactCount u < 10 ∧
    ∀ t', t' < 10 → classCount (fun m : Mask 33 => intactCount (flip u m.ext)) (diCode u) t'
      = tc (intactCount u) t' := by
  have hx := status_lt u
  obtain ⟨h1, _, h3⟩ := status_facts _ hx
  have ht := pop9_status u
  unfold diCode
  refine ⟨by rw [List.length_map, h1], ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact antichain_of_pairsOk 33 (fun e : Nat × Nat => e.1) master (code (status u)) master_pairs
      (code_nodup _) (code_sub_master _) (fun e he => (master_facts e he).1)
      (fun e he => by rw [w_ofWord]; exact (master_facts e he).2.1)
  · intro m hm
    obtain ⟨e, he, rfl⟩ := List.mem_map.1 hm
    exact diCode_q_zero u e he
  · rw [lsum_map, code_sum _ hx _ 1 2 2 (fun e he => by rw [(single_facts e he).2.1]; rfl)
      (fun r' hr => by rw [(twin_facts r' hr).1]; rfl)
      (fun e he => by rw [(pair_facts e he).2.1]; rfl)]
    omega
  · rw [lsum_map, code_sum _ hx _ 2 2 4 (fun e he => by rw [(single_facts e he).2.2]; rfl)
      (fun r' hr => by rw [(twin_facts r' hr).2.1]; rfl)
      (fun e he => by rw [(pair_facts e he).2.2]; rfl), ht]
    omega
  · exact Nat.lt_succ_of_le (cnt_le 9 _)
  · intro t' ht'
    rw [← ht, ← h3 t' ht']
    unfold classCount
    have key : ∀ l : List (Nat × Nat), (∀ e, e ∈ l → e ∈ master) →
        ((l.map (fun e => ofWord 33 e.1)).filter
          (fun m => Nat.beq (intactCount (flip u m.ext)) t')).length
        = (l.filter (fun e => Nat.beq (pop9 (status u ^^^ e.2)) t')).length := by
      intro l
      induction l with
      | nil => intro _; rfl
      | cons e l ih =>
        intro hl
        have h4 := intactCount_flip u e (hl e (List.mem_cons_self ..))
        have h5 := ih (fun y hy => hl y (List.mem_cons_of_mem _ hy))
        rw [List.map_cons, List.filter_cons, List.filter_cons, h4]
        cases Nat.beq (pop9 (status u ^^^ e.2)) t'
        · exact h5
        · exact congrArg (· + 1) h5
    exact key _ (code_sub_master _)

/-- Kernel check of the ten Bellman inequalities. -/
theorem ten_state_bellman : ∀ t : Nat, t < 10 →
    65536 * (1006 - 2 * (t : Int))
      + lsum (fun t' => (tc t t' : Int) * (Vt t' - Vt t)) (List.range 10) ≤ 65281702 := by
  decide +kernel

theorem Vt_span : ∀ a, a < 10 → ∀ b, b < 10 → Vt a - Vt b ≤ 14161 := by decide +kernel

/-- Next bus state after sending message `m` in bus state `u`. -/
def diNext (u : Nat → Bool) (m : Fin 256) : Nat → Bool :=
  flip u (ofWord 33 ((code (status u)).getD m.val (0, 0)).1).ext

theorem diNext_mem (u : Nat → Bool) (m : Fin 256) :
    (code (status u)).getD m.val (0, 0) ∈ code (status u) := by
  have h : m.val < (code (status u)).length := by
    rw [(status_facts _ (status_lt u)).1]; exact m.isLt
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h]
  exact List.getElem_mem h

/-- A sum over messages is the sum over the codebook. -/
theorem diNext_sum (u : Nat → Bool) (f : (Nat → Bool) → Int) :
    lsum (fun m => f (diNext u m)) (List.finRange 256)
      = lsum (fun m => f (flip u m.ext)) (diCode u) := by
  unfold diCode
  rw [lsum_map]
  exact lsum_finRange_getD (0, 0) (fun e : Nat × Nat => f (flip u (ofWord 33 e.1).ext))
    (code (status u)) 256 (status_facts _ (status_lt u)).1

/-- Every step of the ten-state code: no opposite adjacent transition, Miller coefficient at most
`2`, and energy exactly `w + λ (2r)`. -/
theorem diNext_step (u : Nat → Bool) (m : Fin 256) :
    q 33 u (mask u (diNext u m)) = 0 ∧
    (∀ i, i < 33 → delta u (diNext u m) i ≠ 0 → millerCoeff 33 (delta u (diNext u m)) i ≤ 2) ∧
    ∀ α β, E_ab 33 α β u (diNext u m) = α * (w 33 (mask u (diNext u m)) : Int)
      + β * (2 * (r 33 (mask u (diNext u m)) : Int)) := by
  have hq : q 33 u (mask u (diNext u m)) = 0 := by
    unfold diNext; rw [mask_flip]; exact diCode_q_zero u _ (diNext_mem u m)
  refine ⟨hq, fun i hi hd => miller_delay_le_two_of_q_zero 33 u _ hq i hi hd, fun α β => ?_⟩
  rw [energy_ab_runs 33 (by decide), hq, Int.natCast_zero, Int.mul_zero, Int.add_zero]

theorem di_step_weight (u : Nat → Bool) :
    lsum (fun m => (w 33 (mask u (diNext u m)) : Int)) (List.finRange 256) = 503 := by
  rw [diNext_sum u (fun v => (w 33 (mask u v) : Int)), ← (stateful_code_facts u).2.2.2.1]
  exact lsum_congr (fun m _ => by rw [mask_flip])

theorem di_step_coupling (u : Nat → Bool) :
    lsum (fun m => 65536 * (2 * (r 33 (mask u (diNext u m)) : Int))
      + Vt (intactCount (diNext u m)) - Vt (intactCount u)) (List.finRange 256) ≤ 65281702 := by
  obtain ⟨_, _, _, _, hr, ht, hcount⟩ := stateful_code_facts u
  refine Int.le_trans (Int.le_of_eq ?_) (ten_state_bellman (intactCount u) ht)
  rw [diNext_sum u (fun v => 65536 * (2 * (r 33 (mask u v) : Int))
    + Vt (intactCount v) - Vt (intactCount u))]
  rw [lsum_congr (g := fun m : Mask 33 => 65536 * (2 * (r 33 m.ext : Int))
    + (Vt (intactCount (flip u m.ext)) - Vt (intactCount u)))
    (fun m _ => by rw [mask_flip]; omega)]
  rw [lsum_add, lsum_mul, hr,
    lsum_by_class 10 (fun m : Mask 33 => intactCount (flip u m.ext))
      (fun t' => Vt t' - Vt (intactCount u)) (diCode u)
      (fun m _ => Nat.lt_succ_of_le (cnt_le 9 _))]
  congr 1
  exact lsum_congr (fun t' ht' => by rw [hcount t' (List.mem_range.1 ht')])

/-- Total energy of the ten-state code over all `256^T` message sequences, `λ = β / α`. -/
def diTotal (α β : Int) (u₀ : Nat → Bool) (T : Nat) : Int :=
  policyCost diNext (fun u v => E_ab 33 α β u v) u₀ T

/-- The total weight is exactly `503` per step and message slot, i.e. `503/256` on average. -/
theorem di_weight_exact (u₀ : Nat → Bool) (T : Nat) :
    policyCost diNext (fun u v => (w 33 (mask u v) : Int)) u₀ T
      = (T : Int) * (256 : Int) ^ (T - 1) * 503 := by
  have hup := bellman_upper_single diNext (fun u v => (w 33 (mask u v) : Int)) (fun _ => 0) 1 503 0
    (fun _ _ => Int.le_refl _) (fun u => by
      refine Int.le_of_eq (Eq.trans (lsum_congr (fun m _ => ?_)) (di_step_weight u))
      omega) u₀ T
  have hlo := bellman_lower_telescopes (M := 256) (fun _ m => m) diNext
    (fun u m => (w 33 (mask u (diNext u m)) : Int)) (fun _ c => c = fun m => m) (fun _ => 0) 1 503 0
    (fun _ _ => Int.le_refl _) (fun u c hc => by
      subst hc
      refine Int.le_of_eq (Eq.trans (di_step_weight u).symm (lsum_congr (fun m _ => ?_)))
      dsimp only
      omega) u₀ (fun _ => rfl) T
  rw [Int.mul_zero, Int.one_mul] at hup hlo
  rw [Int.add_zero (_ * _)] at hup
  rw [Int.sub_zero] at hlo
  exact Int.le_antisymm hup hlo

/-- Upper bound for the ten-state code at every horizon. -/
theorem di_total_le (α β : Int) (hα : 0 ≤ α) (hβ : 0 ≤ β) (u₀ : Nat → Bool) (T : Nat) :
    65536 * diTotal α β u₀ T
      ≤ (T : Int) * (256 : Int) ^ (T - 1) * (α * (65536 * 503) + β * 65281702)
        + (256 : Int) ^ T * (α * 0 + β * 14161) :=
  bellman_upper_weighted diNext (fun u v => 2 * (r 33 (mask u v) : Int))
    (fun u v => (w 33 (mask u v) : Int)) (fun u v => E_ab 33 α β u v)
    (fun u => Vt (intactCount u)) (fun _ => 0) 65536 65281702 (65536 * 503) 14161 0
    (fun a b => Vt_span _ (Nat.lt_succ_of_le (cnt_le 9 _)) _ (Nat.lt_succ_of_le (cnt_le 9 _)))
    (fun _ _ => Int.le_refl _) di_step_coupling
    (fun u => by
      refine Int.le_of_eq (Eq.trans (lsum_congr (g := fun m =>
        65536 * (w 33 (mask u (diNext u m)) : Int)) (fun m _ => by omega)) ?_)
      rw [lsum_mul, di_step_weight])
    α β hα hβ (fun u m => (diNext_step u m).2.2 α β) u₀ T

/-- **The ten-state code beats every fixed code with Miller coefficient at most `2`.**

1. In every bus state the codebook has the stated properties.
2. The ten Bellman inequalities hold with bound `65281702 < 65929216 = 503 * 2 * 65536`.
3. Its total weight is exactly `503` per step, that is `503/256` per message.
4. Its total energy obeys the certified bound at every horizon, for every `λ = β / α ≥ 0`.
5. For **every** `λ = β / α > 0`, every horizon `T ≥ 6` and every start state, its exact total
   energy is strictly below `T 256^(T-1)` times the one-step energy, in any bus state, of any
   256-word antichain without adjacent ones. -/
theorem stateful_di_10state_beats_503 :
    (∀ u : Nat → Bool, (diCode u).length = 256 ∧ Antichain 33 (diCode u) ∧
      (∀ m, m ∈ diCode u → q 33 u m.ext = 0) ∧
      lsum (fun m => (w 33 m.ext : Int)) (diCode u) = 503 ∧
      lsum (fun m => 2 * (r 33 m.ext : Int)) (diCode u) = 1006 - 2 * (intactCount u : Int) ∧
      intactCount u < 10 ∧
      ∀ t', t' < 10 → classCount (fun m : Mask 33 => intactCount (flip u m.ext)) (diCode u) t'
        = tc (intactCount u) t') ∧
    ((∀ t : Nat, t < 10 → 65536 * (1006 - 2 * (t : Int))
        + lsum (fun t' => (tc t t' : Int) * (Vt t' - Vt t)) (List.range 10) ≤ 65281702) ∧
      (65281702 : Int) < 65929216 ∧ (65929216 : Int) = 503 * 2 * 65536) ∧
    (∀ (u₀ : Nat → Bool) (T : Nat), policyCost diNext (fun u v => (w 33 (mask u v) : Int)) u₀ T
      = (T : Int) * (256 : Int) ^ (T - 1) * 503) ∧
    (∀ (α β : Int), 0 ≤ α → 0 ≤ β → ∀ (u₀ : Nat → Bool) (T : Nat), 65536 * diTotal α β u₀ T
      ≤ (T : Int) * (256 : Int) ^ (T - 1) * (α * (65536 * 503) + β * 65281702)
        + (256 : Int) ^ T * (α * 0 + β * 14161)) ∧
    (∀ (α β : Int), 0 ≤ α → 0 < β → ∀ (T : Nat), 6 ≤ T → ∀ (u₀ u : Nat → Bool)
      (C : List (Mask 33)), Antichain 33 C → C.length = 256 → (∀ m, m ∈ C → NoAdj 33 m.ext) →
      diTotal α β u₀ T
        < (T : Int) * (256 : Int) ^ (T - 1) * lsum (fun m => E_ab 33 α β u (flip u m.ext)) C) := by
  refine ⟨stateful_code_facts, ⟨ten_state_bellman, by decide, by decide⟩, di_weight_exact,
    di_total_le, ?_⟩
  intro α β hα hβ T hT u₀ u C hC hlen hadj
  have h1 := di_total_le α β hα (Int.le_of_lt hβ) u₀ T
  have hgap : (256 : Nat) * (α * 0 + β * 14161)
      < (T : Int) * (65536 * (503 * (α + 2 * β)) - (α * (65536 * 503) + β * 65281702)) := by
    rw [show 65536 * (503 * (α + 2 * β)) - (α * (65536 * 503) + β * 65281702) = β * 647514 by omega,
      show ((256 : Nat) : Int) * (α * 0 + β * 14161) = 3625216 * β by omega]
    have h2 := Int.mul_le_mul_of_nonneg_right (show (6 : Int) ≤ T by omega)
      (show 0 ≤ β * 647514 by omega)
    omega
  have h2 := strict_at_horizon 256 T (by decide) (by omega) _ _ _ _ h1 hgap
  have h3 := static_di_q0_energy_floor C hC hlen hadj α β hα (Int.le_of_lt hβ) u
  have hp : 0 ≤ (T : Int) * (256 : Int) ^ (T - 1) :=
    Int.mul_nonneg (Int.natCast_nonneg T) (pow_nonneg' 256 _)
  have h4 := Int.mul_le_mul_of_nonneg_left h3 hp
  rw [Int.mul_left_comm _ (65536 : Int), show ((256 : Nat) : Int) = 256 from rfl] at h2
  omega

end InterconnectDoublePhase
