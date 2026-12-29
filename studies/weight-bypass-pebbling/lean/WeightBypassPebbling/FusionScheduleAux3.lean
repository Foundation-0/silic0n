/-
The fused schedule with `b + 1` weight slots, and the counting facts for both schedules.
-/
import WeightBypassPebbling.FusionScheduleAux2

namespace W1.Fusion

theorem succ_divmod {p : Nat} (hp : 0 < p) (m : Nat) :
    (m % p + 1 < p ∧ (m + 1) / p = m / p ∧ (m + 1) % p = m % p + 1) ∨
    (m % p + 1 = p ∧ (m + 1) / p = m / p + 1 ∧ (m + 1) % p = 0) := by
  have h1 := Nat.div_add_mod m p
  have h2 := Nat.mod_lt m hp
  by_cases h : m % p + 1 < p
  · have e : m + 1 = p * (m / p) + (m % p + 1) := by omega
    refine .inl ⟨h, ?_, ?_⟩
    · conv => lhs; rw [e]
      rw [Nat.mul_add_div hp, Nat.div_eq_of_lt h, Nat.add_zero]
    · conv => lhs; rw [e]
      rw [Nat.mul_add_mod, Nat.mod_eq_of_lt h]
  · have e : m + 1 = p * (m / p + 1) := by rw [Nat.mul_add, Nat.mul_one]; omega
    refine .inr ⟨by omega, ?_, ?_⟩
    · conv => lhs; rw [e]
      rw [Nat.mul_div_cancel_left _ hp]
    · rw [e, Nat.mul_mod_right]

theorem count_starts {L : Nat} (hL : 2 ≤ L) (m : Nat) :
    sumTo m (fun t => if t % (2 * L - 1) = 0 ∨ t % (2 * L - 1) = L - 1 then 1 else 0) =
      2 * (m / (2 * L - 1)) + (if 0 < m % (2 * L - 1) then 1 else 0) +
        (if L - 1 < m % (2 * L - 1) then 1 else 0) := by
  have hp : 0 < 2 * L - 1 := by omega
  induction m with
  | zero => simp only [sumTo, Nat.zero_div, Nat.zero_mod, Nat.mul_zero, Nat.lt_irrefl,
      Nat.not_lt_zero, ite_false, Nat.add_zero]
  | succ m ih =>
    simp only [sumTo]
    rw [ih]
    have hm := Nat.mod_lt m hp
    rcases succ_divmod hp m with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
    · rw [h2, h3]
      generalize m % (2 * L - 1) = s at *
      generalize m / (2 * L - 1) = q
      split <;> split <;> split <;> split <;> split <;> omega
    · rw [h2, h3]
      generalize m % (2 * L - 1) = s at *
      generalize m / (2 * L - 1) = q
      split <;> split <;> split <;> split <;> split <;> omega

/-- The number of barrier starts below `L * (R - 1)` is `mBarrier L R`. -/
theorem count_mBarrier {L R : Nat} (hL : 2 ≤ L) :
    sumTo (L * (R - 1)) (fun t => if t % (2 * L - 1) = 0 ∨ t % (2 * L - 1) = L - 1 then 1 else 0)
      = mBarrier L R := by
  rw [count_starts hL]
  unfold mBarrier
  have hp : 0 < 2 * L - 1 := by omega
  generalize L * (R - 1) = n
  cases n with
  | zero => simp only [Nat.zero_div, Nat.zero_mod, Nat.mul_zero, Nat.lt_irrefl,
      Nat.not_lt_zero, ite_false, Nat.add_zero, ite_true]
  | succ m =>
    rw [ite_eq_right (Nat.succ_ne_zero m), Nat.add_sub_cancel]
    have hm := Nat.mod_lt m hp
    rcases succ_divmod hp m with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
    · rw [h2, h3]
      generalize m % (2 * L - 1) = s at *
      generalize m / (2 * L - 1) = q
      split <;> split <;> split <;> omega
    · rw [h2, h3]
      generalize m % (2 * L - 1) = s at *
      generalize m / (2 * L - 1) = q
      split <;> split <;> split <;> omega

theorem count_multiples {a : Nat} (ha : 0 < a) (b m : Nat) :
    sumTo m (fun t => if t % a = 0 then b else 0) = b * ceilDiv m a := by
  have key : ∀ m, ceilDiv m a = m / a + (if m % a = 0 then 0 else 1) := by
    intro m
    have h1 := Nat.div_add_mod m a
    have h2 := Nat.mod_lt m ha
    unfold ceilDiv
    by_cases h : m % a = 0
    · have e : m + a - 1 = a * (m / a) + (a - 1) := by omega
      rw [ite_eq_left h, e, Nat.mul_add_div ha, Nat.div_eq_of_lt (by omega : a - 1 < a)]
    · have e : m + a - 1 = a * (m / a + 1) + (m % a - 1) := by
        rw [Nat.mul_add, Nat.mul_one]; omega
      rw [ite_eq_right h, e, Nat.mul_add_div ha, Nat.div_eq_of_lt (by omega : m % a - 1 < a),
        Nat.add_zero]
  induction m with
  | zero => rw [key, Nat.zero_div, Nat.zero_mod]; rfl
  | succ m ih =>
    have step : ceilDiv (m + 1) a = ceilDiv m a + (if m % a = 0 then 1 else 0) := by
      rw [key, key]
      rcases succ_divmod ha m with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
      · rw [h2, h3, ite_eq_right (Nat.succ_ne_zero _)]
        split <;> omega
      · rw [h2, h3]
        split <;> split <;> omega
    simp only [sumTo]
    rw [ih, step, Nat.mul_add]
    split
    · rw [Nat.mul_one]
    · rw [Nat.mul_zero]

theorem sumTo_shift {L n : Nat} (P : Nat → Prop) [DecidablePred P] (c : Nat) :
    sumTo (L + n) (fun j => if L ≤ j ∧ P (j - L) then c else 0) =
      sumTo n (fun t => if P t then c else 0) := by
  rw [sumTo_split, sumTo_zero (fun i hi => ite_eq_right (fun h => by omega)), Nat.zero_add]
  refine sumTo_congr (fun i _ => ?_)
  rw [Nat.add_sub_cancel_left]
  by_cases h : P i
  · rw [ite_eq_left h, ite_eq_left ⟨Nat.le_add_right _ _, h⟩]
  · rw [ite_eq_right h, ite_eq_right (fun h' => h h'.2)]

/-! ### The fused schedule -/

variable (d L R b r : Nat)

/-- Layer `t` keeps `b` weight entries for layer `t + L`. -/
def Sel (L R t : Nat) : Prop := t % (L - 1) = 0 ∧ t < L * R - L

instance (L R t : Nat) : Decidable (Sel L R t) := by unfold Sel; infer_instance

/-- First row of the kept entries of layer `t`. -/
def base (L b r t : Nat) : Nat := r + (if L = 2 then (t / L) % 2 else 0) * ceilDiv b r

/-- Number of kept columns of row `i` of layer `t`. -/
def klen (L R b r t i : Nat) : Nat :=
  if Sel L R t ∧ base L b r t ≤ i then min r (b - (i - base L b r t) * r) else 0

def keep (t : Nat) : List Page :=
  (List.range d).flatMap fun i => segPages L t i 0 (klen L R b r t i)

def inLen (j i : Nat) : Nat := if L ≤ j then klen L R b r (j - L) i else 0

def progF (j : Nat) : Nat → Nat → Nat :=
  fun t i => if i < d then (if t < j then d else if t = j then inLen L R b r j i else 0) else 0

def cacheF (j : Nat) : List Page :=
  if j = 0 then [] else keep d L R b r ((j - 1) / (L - 1) * (L - 1))

/-- The side condition on the row parameters. -/
def Room (d L b r : Nat) : Prop :=
  (3 ≤ L ∧ b ≤ r * (d - r)) ∨ (L = 2 ∧ b ≤ r * ((d - r) / 2))

theorem le_ceil_mul (hr : 1 ≤ r) : b ≤ ceilDiv b r * r := by
  unfold ceilDiv
  have h1 := Nat.div_add_mod (b + r - 1) r
  have h2 := Nat.mod_lt (b + r - 1) hr
  rw [Nat.mul_comm] at h1
  generalize (b + r - 1) / r * r = x at *
  omega

theorem ceil_le {c : Nat} (hr : 1 ≤ r) (h : b ≤ r * c) : ceilDiv b r ≤ c := by
  unfold ceilDiv
  apply Nat.le_of_lt_succ
  rw [Nat.div_lt_iff_lt_mul hr, Nat.succ_mul, Nat.mul_comm]
  omega

variable {d L R b r}

theorem klen_le (t i : Nat) : klen L R b r t i ≤ r := by
  unfold klen; split
  · exact Nat.min_le_left _ _
  · exact Nat.zero_le _

theorem klen_pos {t i : Nat} (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r)
    (h : 0 < klen L R b r t i) : Sel L R t ∧ r ≤ i ∧ i < d := by
  unfold klen at h
  split at h
  case isFalse => omega
  case isTrue hc =>
    have hb : r ≤ base L b r t := Nat.le_add_right _ _
    refine ⟨hc.1, Nat.le_trans hb hc.2, ?_⟩
    have hq : i - base L b r t < ceilDiv b r := by
      apply Nat.lt_of_not_le
      intro hle
      have h1 := Nat.mul_le_mul_right r hle
      have h2 := le_ceil_mul b r hr
      omega
    have htop : base L b r t + ceilDiv b r ≤ d := by
      unfold base
      rcases hroom with ⟨h3, hb3⟩ | ⟨h2, hb2⟩
      · have := ceil_le b r hr hb3
        rw [ite_eq_right (by omega : ¬ L = 2), Nat.zero_mul]
        omega
      · have := ceil_le b r hr hb2
        rw [ite_eq_left h2]
        have h4 := Nat.mul_le_mul_right (ceilDiv b r)
          (show (t / L) % 2 ≤ 1 by omega)
        rw [Nat.one_mul] at h4
        omega
    omega

/-- Each kept set has exactly `b` entries. -/
theorem sum_klen {t : Nat} (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r) :
    sumTo d (klen L R b r t) = if Sel L R t then b else 0 := by
  by_cases hs : Sel L R t
  case neg =>
    rw [ite_eq_right hs]
    exact sumTo_zero (fun i _ => ite_eq_right (fun h => hs h.1))
  rw [ite_eq_left hs]
  have tri : ∀ m, sumTo m (fun q => min r (b - q * r)) = min (m * r) b := by
    intro m
    induction m with
    | zero => rw [Nat.zero_mul, Nat.zero_min]; rfl
    | succ m ih =>
      simp only [sumTo]
      rw [ih, Nat.succ_mul]
      generalize m * r = x
      omega
  have hq := le_ceil_mul b r hr
  have htop : base L b r t + ceilDiv b r ≤ d := by
    unfold base
    rcases hroom with ⟨h3, hb3⟩ | ⟨h2, hb2⟩
    · have := ceil_le b r hr hb3
      rw [ite_eq_right (by omega : ¬ L = 2), Nat.zero_mul]
      omega
    · have := ceil_le b r hr hb2
      rw [ite_eq_left h2]
      have h4 := Nat.mul_le_mul_right (ceilDiv b r) (show (t / L) % 2 ≤ 1 by omega)
      rw [Nat.one_mul] at h4
      omega
  have e : d = base L b r t + (d - base L b r t) := by omega
  conv => lhs; arg 1; rw [e]
  rw [sumTo_split, sumTo_zero (fun i hi => by
    unfold klen; exact ite_eq_right (fun h => by omega)), Nat.zero_add]
  rw [sumTo_congr (g := fun q => min r (b - q * r)) (fun q _ => by
    unfold klen
    rw [ite_eq_left ⟨hs, Nat.le_add_right _ _⟩, Nat.add_sub_cancel_left])]
  rw [tri]
  have := Nat.mul_le_mul_right r (show ceilDiv b r ≤ d - base L b r t by omega)
  omega

theorem mem_keep {t : Nat} (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r) {p : Page} :
    p ∈ keep d L R b r t ↔ p.mat = t % L ∧ p.col < klen L R b r t p.row := by
  unfold keep
  rw [List.mem_flatMap]
  constructor
  · intro ⟨i, _, h⟩
    have h' := mem_segPages.mp h
    rw [h'.2.1]; exact ⟨h'.1, by omega⟩
  · intro ⟨h1, h2⟩
    have := (klen_pos hr hrd hroom (Nat.zero_lt_of_lt h2)).2.2
    exact ⟨p.row, List.mem_range.mpr this, mem_segPages.mpr ⟨h1, rfl, Nat.zero_le _, by omega⟩⟩

theorem keep_nodup (t : Nat) : (keep d L R b r t).Nodup := by
  unfold keep
  refine nodup_flatMap' (nodup_range' d) (fun i _ => ?_) (fun x _ y _ p hx hy => ?_)
  · exact nodup_map' (nodup_from _ _) (fun x _ y _ h => congrArg Page.col h)
  · rw [← (mem_segPages.mp hx).2.1, ← (mem_segPages.mp hy).2.1]

theorem keep_length {t : Nat} (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r) :
    (keep d L R b r t).length ≤ b := by
  have h : (keep d L R b r t).length = sumTo d (klen L R b r t) := by
    unfold keep
    rw [List.length_flatMap, ← sum_map_range]
    congr 1
    exact List.map_congr_left (fun i _ => by
      unfold segPages; rw [List.length_map, List.length_range'])
  rw [h, sum_klen hr hrd hroom]
  split
  · exact Nat.le_refl _
  · exact Nat.zero_le _

theorem disjoint_in_out {j i : Nat} (hL : 2 ≤ L) (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r)
    (h : 0 < klen L R b r j i) : inLen L R b r j i = 0 := by
  unfold inLen
  split
  case isFalse => rfl
  case isTrue hj =>
    apply Nat.eq_zero_of_not_pos
    intro h'
    have s1 := (klen_pos hr hrd hroom h).1
    have s2 := (klen_pos hr hrd hroom h').1
    by_cases h2 : L = 2
    · -- consecutive starts two layers apart use different row groups
      unfold klen at h h'
      split at h
      case isFalse => omega
      case isTrue c1 =>
        split at h'
        case isFalse => omega
        case isTrue c2 =>
          have hg : (j / L) % 2 ≠ ((j - L) / L) % 2 := by
            have : j / L = (j - L) / L + 1 := by
              conv => lhs; rw [show j = j - L + L by omega]
              rw [Nat.add_div_right _ (by omega : 0 < L)]
            omega
          have hb1 := c1.2
          have hb2 := c2.2
          unfold base at h h' hb1 hb2
          rw [ite_eq_left h2] at h h' hb1 hb2
          have hq := le_ceil_mul b r hr
          generalize hc : ceilDiv b r = c at *
          have key : ∀ x, c ≤ x → b - x * r = 0 := fun x hx => by
            have := Nat.mul_le_mul_right r hx
            omega
          rcases Nat.mod_two_eq_zero_or_one (j / L) with e1 | e1
          · have e2 : ((j - L) / L) % 2 = 1 := by omega
            rw [e1, Nat.zero_mul, Nat.add_zero] at h hb1
            rw [e2, Nat.one_mul] at h' hb2
            rw [key (i - r) (by omega)] at h
            omega
          · have e2 : ((j - L) / L) % 2 = 0 := by omega
            rw [e1, Nat.one_mul] at h hb1
            rw [e2, Nat.zero_mul, Nat.add_zero] at h' hb2
            rw [key (i - r) (by omega)] at h'
            omega
    · -- otherwise `L - 1` cannot divide both starts
      have h3 : (j - L) % (L - 1) = 0 := s2.1
      have h4 : j % (L - 1) = 0 := s1.1
      have e : j = (j - L) + 1 + (L - 1) := by omega
      rw [e, Nat.add_mod_right, Nat.add_mod, h3, Nat.zero_add, Nat.mod_mod,
        Nat.mod_eq_of_lt (by omega : 1 < L - 1)] at h4
      omega

theorem stageF {j : Nat} (hL : 2 ≤ L) (hr : 1 ≤ r) (hrd : r < d) (hroom : Room d L b r) :
    ∃ n, n + sumTo d (inLen L R b r j) = d * d ∧
      Run d L (b + 1) (fun _ => True) ⟨progF d L R b r j, cacheF d L R b r j⟩ n
        ⟨progF d L R b r (j + 1), cacheF d L R b r (j + 1)⟩ := by
  have hm : 0 < L - 1 := by omega
  have hA : ∀ t i k : Nat, (fun _ : Mac => True) ⟨t, i, k⟩ := fun _ _ _ => trivial
  have hin_le : ∀ j i, inLen L R b r j i ≤ r := by
    intro j i; unfold inLen; split
    · exact klen_le _ _
    · exact Nat.zero_le _
  have hin_pos : ∀ j i, 0 < inLen L R b r j i → L ≤ j ∧ Sel L R (j - L) ∧ r ≤ i ∧ i < d := by
    intro j i h
    unfold inLen at h
    split at h
    case isFalse => omega
    case isTrue hj => exact ⟨hj, klen_pos hr hrd hroom h⟩
  -- the live start before stage `j`
  have hlive : 0 < j → (j - 1) / (L - 1) * (L - 1) < j ∧
      j < (j - 1) / (L - 1) * (L - 1) + L := by
    intro hj
    have h1 := Nat.div_add_mod (j - 1) (L - 1)
    have h2 := Nat.mod_lt (j - 1) hm
    rw [Nat.mul_comm] at h1
    generalize (j - 1) / (L - 1) * (L - 1) = x at *
    exact ⟨by omega, by omega⟩
  have hQlen : (cacheF d L R b r j).length ≤ b := by
    unfold cacheF; split
    · exact Nat.zero_le _
    · exact keep_length hr hrd hroom
  have hQnd : (cacheF d L R b r j).Nodup := by
    unfold cacheF; split
    · exact List.Pairwise.nil
    · exact keep_nodup _
  have hQmem : ∀ p, p ∈ cacheF d L R b r j → r ≤ p.row ∧ p.mat ≠ j % L := by
    intro p hp
    unfold cacheF at hp
    split at hp
    case isTrue => exact absurd hp List.not_mem_nil
    case isFalse hj =>
      have h := (mem_keep hr hrd hroom).mp hp
      have hl := hlive (Nat.pos_of_ne_zero hj)
      refine ⟨(klen_pos hr hrd hroom (Nat.zero_lt_of_lt h.2)).2.1, ?_⟩
      rw [h.1]; exact mod_ne_of_close hl.1 hl.2
  have hP : ∀ i, i < d → progF d L R b r j j i = inLen L R b r j i := by
    intro i hi
    unfold progF
    rw [ite_eq_left hi, ite_eq_right (Nat.lt_irrefl _), ite_eq_left rfl]
  have hPlt : ∀ t i, t < j → i < d → progF d L R b r j t i = d := by
    intro t i ht hi
    unfold progF
    rw [ite_eq_left hi, ite_eq_left ht]
  have hPnext : ∀ i, progF d L R b r j (j + 1) i = 0 := by
    intro i
    unfold progF
    split
    · rw [ite_eq_right (by omega), ite_eq_right (by omega)]
    · rfl
  -- rows `0, ..., r - 1` of layer `j`
  have part1 := missRows (d := d) (L := L) (K := b + 1) (t := j) (A := fun _ => True) (hA j)
    (C := cacheF d L R b r j) hQnd (Nat.lt_succ_of_le hQlen) (fun _ => d) (List.range r)
    (nodup_range' r) (progF d L R b r j)
    (fun i hi => by
      have h := List.mem_range.mp hi
      have h0 : inLen L R b r j i = 0 := Nat.eq_zero_of_not_pos
        (fun h' => by have := (hin_pos j i h').2.2; omega)
      rw [hP i (by omega), h0]; exact ⟨by omega, Nat.zero_le _, Nat.le_refl _⟩)
    (fun t' ht k hk => hPlt t' k (by omega) hk)
    (fun p hp _ hrow => by
      have := (hQmem p hp).1
      have := List.mem_range.mp hrow
      omega)
  have hsum1 : ((List.range r).map fun i => d - progF d L R b r j j i).sum = r * d := by
    have : ((List.range r).map fun i => d - progF d L R b r j j i)
        = (List.range r).map fun _ => d := List.map_congr_left (fun i hi => by
      have h := List.mem_range.mp hi
      have h0 : inLen L R b r j i = 0 := Nat.eq_zero_of_not_pos
        (fun h' => by have := (hin_pos j i h').2.2; omega)
      rw [hP i (by omega), h0, Nat.sub_zero])
    rw [this, List.map_const', List.sum_replicate_nat, List.length_range]
  rw [hsum1] at part1
  generalize hf1 : setRows (progF d L R b r j) j (List.range r) (fun _ => d) = f1 at part1
  have hf1l : ∀ t' i, t' ≠ j → f1 t' i = progF d L R b r j t' i := by
    intro t' i ht; rw [← hf1]; exact ite_eq_right (fun h => ht h.1)
  have hf1lo : ∀ i, i < r → f1 j i = d := by
    intro i hi; rw [← hf1]; exact ite_eq_left ⟨rfl, List.mem_range.mpr hi⟩
  have hf1hi : ∀ i, ¬ i < r → f1 j i = progF d L R b r j j i := by
    intro i hi; rw [← hf1]; exact ite_eq_right (fun h => hi (List.mem_range.mp h.2))
  -- hits in layer `j + 1`
  have part2 := hitRows (d := d) (L := L) (K := b + 1) (t := j + 1) (A := fun _ => True) (hA (j + 1))
    (C := cacheF d L R b r j) (inLen L R b r (j + 1)) (List.range d) (nodup_range' d) f1
    (fun i hi => by
      rw [hf1l _ _ (by omega), hPnext]
      have := hin_le (j + 1) i
      exact ⟨List.mem_range.mp hi, Nat.zero_le _, by omega⟩)
    (fun t' ht i _ k hk => by
      have e : t' = j := by omega
      have := hin_le (j + 1) i
      rw [e]; exact hf1lo k (by omega))
    (fun i _ k _ hk => by
      have h := hin_pos (j + 1) i (Nat.zero_lt_of_lt hk)
      have h1 : (j + 1 - L) % (L - 1) = 0 := h.2.1.1
      have hLj := h.1
      have e : j = (j + 1 - L) + (L - 1) := by
        rw [← Nat.add_sub_assoc (show 1 ≤ L by omega), Nat.sub_add_cancel hLj, Nat.add_sub_cancel]
      have hj0 : j ≠ 0 := by omega
      have hlv : (j - 1) / (L - 1) * (L - 1) = j + 1 - L := by
        have h2 := Nat.div_add_mod (j + 1 - L) (L - 1)
        rw [h1, Nat.add_zero] at h2
        have e1 : j - 1 = (L - 1) * ((j + 1 - L) / (L - 1)) + (L - 2) := by omega
        rw [e1, Nat.mul_add_div hm, Nat.div_eq_of_lt (by omega : L - 2 < L - 1), Nat.add_zero,
          Nat.mul_comm]
        exact h2
      unfold cacheF
      rw [ite_eq_right hj0, hlv, mem_keep hr hrd hroom]
      refine ⟨?_, ?_⟩
      · show (j + 1) % L = (j + 1 - L) % L
        conv => lhs; rw [show j + 1 = j + 1 - L + L by have := h.1; omega]
        rw [Nat.add_mod_right]
      · show k < klen L R b r (j + 1 - L) i
        unfold inLen at hk; rwa [ite_eq_left h.1] at hk)
  generalize hf2 : setRows f1 (j + 1) (List.range d) (inLen L R b r (j + 1)) = f2 at part2
  have hf2l : ∀ t' i, t' ≠ j + 1 → f2 t' i = f1 t' i := by
    intro t' i ht; rw [← hf2]; exact ite_eq_right (fun h => ht h.1)
  have hf2n : ∀ i, i < d → f2 (j + 1) i = inLen L R b r (j + 1) i := by
    intro i hi; rw [← hf2]; exact ite_eq_left ⟨rfl, List.mem_range.mpr hi⟩
  have hf2nn : ∀ i, ¬ i < d → f2 (j + 1) i = 0 := by
    intro i hi
    have : f2 (j + 1) i = f1 (j + 1) i := by
      rw [← hf2]; exact ite_eq_right (fun h => hi (List.mem_range.mp h.2))
    rw [this, hf1l _ _ (by omega), hPnext]
  -- drop the consumed entries
  generalize hC3 : (if j % (L - 1) = 0 then [] else cacheF d L R b r j) = C3
  have hC3nd : C3.Nodup := by
    rw [← hC3]; split
    · exact List.Pairwise.nil
    · exact hQnd
  have part3 := Run.evict (d := d) (L := L) (K := b + 1) (A := fun _ => True) (f := f2)
    (C := cacheF d L R b r j) hC3nd (fun x hx => by
      rw [← hC3] at hx; split at hx
      · exact absurd hx List.not_mem_nil
      · exact hx)
  -- rows `r, ..., d - 1` of layer `j`
  have hC3mem : ∀ p, p ∈ C3 → p.mat ≠ j % L := by
    intro p hp
    rw [← hC3] at hp
    split at hp
    · exact absurd hp List.not_mem_nil
    · exact (hQmem p hp).2
  have hf2j : ∀ i, f2 j i = f1 j i := fun i => hf2l j i (by omega)
  have hmemI : ∀ i, i ∈ List.range' r (d - r) ↔ r ≤ i ∧ i < d := by
    intro i; rw [List.mem_range'_1]
    have e : r + (d - r) = d := by omega
    rw [e]
  have rows : ∀ (I : List Nat), I.Nodup → ∀ (f : Nat → Nat → Nat) (C : List Page), C.Nodup →
      (∀ i, i ∈ I → r ≤ i ∧ i < d) → (∀ i, i ∈ I → f j i = inLen L R b r j i) →
      (∀ t', t' < j → ∀ k, k < d → f t' k = d) →
      C.length + (I.map (klen L R b r j)).sum ≤ b →
      (∀ p, p ∈ C → p.mat = j % L → p.row ∈ I → False) →
      ∃ D : List Page, D.Nodup ∧
        (∀ p, p ∈ C ∨ (p.mat = j % L ∧ p.row ∈ I ∧ p.col < klen L R b r j p.row) → p ∈ D) ∧
        Run d L (b + 1) (fun _ => True) ⟨f, C⟩ ((I.map fun i => d - inLen L R b r j i).sum)
          ⟨setRows f j I (fun _ => d), D⟩ := by
    intro I
    induction I with
    | nil =>
      intro _ f C hC _ _ _ _ _
      have : setRows f j [] (fun _ => d) = f := by
        funext t' i'
        exact ite_eq_right (fun h => List.not_mem_nil h.2)
      refine ⟨C, hC, fun p hp => ?_, this.symm ▸ Run.refl _⟩
      exact hp.elim id (fun h => absurd h.2.1 List.not_mem_nil)
    | cons i I ih =>
      intro hI f C hC hr' hf hprev hlen hcol
      have hI' := List.nodup_cons.mp hI
      have hi := hr' i List.mem_cons_self
      have hfi := hf i List.mem_cons_self
      rw [List.map_cons, List.sum_cons] at hlen
      have hkr := klen_le (L := L) (R := R) (b := b) (r := r) j i
      have hil := hin_le j i
      have hsave : inLen L R b r j i + klen L R b r j i ≤ d ∧
          inLen L R b r j i ≤ inLen L R b r j i := by
        refine ⟨?_, Nat.le_refl _⟩
        by_cases h : 0 < klen L R b r j i
        · rw [disjoint_in_out hL hr hrd hroom h]; omega
        · omega
      obtain ⟨D, hD, hDlen, hDmem, h1⟩ := saveRow (d := d) (L := L) (K := b + 1) (t := j)
        (A := fun _ => True) (hA j) hC (by omega) i (inLen L R b r j i) (klen L R b r j i) f
        hi.2 (by omega) hsave.1 (fun t' ht k hk => hprev t' (by omega) k hk) (by omega)
        (fun _ => by omega) (fun p hp hm hrow => hcol p hp hm (hrow ▸ List.mem_cons_self))
      rw [hfi] at h1
      have hne : ∀ x, x ∈ I → setRow f j i d j x = f j x :=
        fun x hx => setRow_row (fun h => hI'.1 (h ▸ hx))
      obtain ⟨E, hE, hEmem, h2⟩ := ih hI'.2 (setRow f j i d) D hD
        (fun x hx => hr' x (List.mem_cons_of_mem _ hx))
        (fun x hx => by rw [hne x hx]; exact hf x (List.mem_cons_of_mem _ hx))
        (fun t' ht k hk => by rw [setRow_layer (by omega)]; exact hprev t' ht k hk)
        (by omega)
        (fun p hp hm hrow => by
          cases (hDmem p).mp hp with
          | inl h => exact hcol p h hm (List.mem_cons_of_mem _ hrow)
          | inr h => exact hI'.1 ((mem_segPages.mp h).2.1 ▸ hrow))
      have hset : setRows (setRow f j i d) j I (fun _ => d)
          = setRows f j (i :: I) (fun _ => d) := by
        funext t' i'
        unfold setRows setRow
        by_cases ht : t' = j
        · have : Decidable (i' ∈ I) := decMem i' I
          by_cases hx : i' ∈ I
          · rw [ite_eq_left ⟨ht, hx⟩, ite_eq_left ⟨ht, List.mem_cons_of_mem _ hx⟩]
          · rw [ite_eq_right (fun h => hx h.2)]
            by_cases hii : i' = i
            · rw [ite_eq_left ⟨ht, hii⟩, ite_eq_left ⟨ht, hii ▸ List.mem_cons_self⟩]
            · rw [ite_eq_right (fun h => hii h.2), ite_eq_right (fun h => ?_)]
              exact (List.mem_cons.mp h.2).elim hii hx
        · rw [ite_eq_right (fun h => ht h.1), ite_eq_right (fun h => ht h.1),
            ite_eq_right (fun h => ht h.1)]
      rw [hset] at h2
      refine ⟨E, hE, fun p hp => hEmem p ?_, h1.trans h2 (by rw [List.map_cons, List.sum_cons])⟩
      rcases hp with hp | ⟨hm1, hm2, hm3⟩
      · exact .inl ((hDmem p).mpr (.inl hp))
      · cases List.mem_cons.mp hm2 with
        | inl h =>
          refine .inl ((hDmem p).mpr (.inr (mem_segPages.mpr ?_)))
          rw [h] at hm3
          rw [disjoint_in_out hL hr hrd hroom (Nat.zero_lt_of_lt hm3)]
          exact ⟨hm1, h, Nat.zero_le _, by omega⟩
        | inr h => exact .inr ⟨hm1, h, hm3⟩
  have hbound : C3.length + ((List.range' r (d - r)).map (klen L R b r j)).sum ≤ b := by
    have h1 : ((List.range' r (d - r)).map (klen L R b r j)).sum ≤ sumTo d (klen L R b r j) := by
      rw [← sum_map_range]
      have e : List.range d = List.range r ++ List.range' r (d - r) := by
        rw [List.range_eq_range', List.range_eq_range']
        have := List.range'_append_1 (s := 0) (m := r) (n := d - r)
        rw [Nat.zero_add, show r + (d - r) = d by omega] at this
        exact this.symm
      rw [e, List.map_append, List.sum_append_nat]
      exact Nat.le_add_left _ _
    rw [sum_klen hr hrd hroom] at h1
    by_cases hj : j % (L - 1) = 0
    · rw [← hC3, ite_eq_left hj, List.length_nil]
      split at h1 <;> omega
    · rw [ite_eq_right (fun h : Sel L R j => hj h.1)] at h1
      rw [← hC3, ite_eq_right hj]
      omega
  obtain ⟨D, hD, hDmem, part4⟩ := rows (List.range' r (d - r)) (nodup_from _ _) f2 C3 hC3nd
    (fun i hi => (hmemI i).mp hi)
    (fun i hi => by
      have h := (hmemI i).mp hi
      rw [hf2j, hf1hi i (by omega), hP i h.2])
    (fun t' ht k hk => by
      rw [hf2l t' k (by omega), hf1l t' k (by omega)]; exact hPlt t' k ht hk)
    hbound (fun p hp hm _ => hC3mem p hp hm)
  -- normalise the cache
  have hQsub : ∀ p, p ∈ cacheF d L R b r (j + 1) → p ∈ D := by
    intro p hp
    apply hDmem
    unfold cacheF at hp
    rw [ite_eq_right (Nat.succ_ne_zero j), Nat.add_sub_cancel] at hp
    by_cases hj : j % (L - 1) = 0
    · have e : j / (L - 1) * (L - 1) = j := by
        have := Nat.div_add_mod j (L - 1)
        rw [hj, Nat.add_zero, Nat.mul_comm] at this
        exact this
      rw [e] at hp
      have h := (mem_keep hr hrd hroom).mp hp
      have h' := klen_pos hr hrd hroom (Nat.zero_lt_of_lt h.2)
      exact .inr ⟨h.1, (hmemI _).mpr h'.2, h.2⟩
    · have hj0 : j ≠ 0 := fun h => hj (by rw [h, Nat.zero_mod])
      have e : j / (L - 1) = (j - 1) / (L - 1) := by
        rcases succ_divmod hm (j - 1) with ⟨_, h2, _⟩ | ⟨_, _, h3⟩
        · rwa [show j - 1 + 1 = j by omega] at h2
        · rw [show j - 1 + 1 = j by omega] at h3; exact absurd h3 hj
      refine .inl ?_
      rw [← hC3, ite_eq_right hj]
      unfold cacheF
      rw [ite_eq_right hj0, ← e]; exact hp
  have part5 := Run.evict (d := d) (L := L) (K := b + 1) (A := fun _ => True)
    (f := setRows f2 j (List.range' r (d - r)) (fun _ => d))
    (show (cacheF d L R b r (j + 1)).Nodup by
      unfold cacheF; rw [ite_eq_right (Nat.succ_ne_zero j)]; exact keep_nodup _) hQsub
  have hprog : setRows f2 j (List.range' r (d - r)) (fun _ => d) = progF d L R b r (j + 1) := by
    funext t i
    by_cases h1 : t = j
    · subst h1
      have hR : progF d L R b r (t + 1) t i = if i < d then d else 0 := by
        unfold progF
        rw [ite_eq_left (Nat.lt_succ_self t)]
      rw [hR]
      by_cases hi : i < d
      · rw [ite_eq_left hi]
        by_cases hir : i < r
        · have : i ∉ List.range' r (d - r) := fun h => by
            have := (hmemI i).mp h; omega
          unfold setRows
          rw [ite_eq_right (fun h => this h.2), hf2j, hf1lo i hir]
        · exact ite_eq_left ⟨rfl, (hmemI i).mpr ⟨by omega, hi⟩⟩
      · have : i ∉ List.range' r (d - r) := fun h => hi ((hmemI i).mp h).2
        unfold setRows
        rw [ite_eq_right (fun h => this h.2), ite_eq_right hi, hf2j, hf1hi i (by omega)]
        unfold progF
        rw [ite_eq_right hi]
    · have hs : setRows f2 j (List.range' r (d - r)) (fun _ => d) t i = f2 t i :=
        ite_eq_right (fun h => h1 h.1)
      rw [hs]
      by_cases h2 : t = j + 1
      · subst h2
        have hR : progF d L R b r (j + 1) (j + 1) i
            = if i < d then inLen L R b r (j + 1) i else 0 := by
          unfold progF
          rw [ite_eq_right (Nat.lt_irrefl (j + 1)), ite_eq_left rfl]
        rw [hR]
        by_cases hi : i < d
        · rw [ite_eq_left hi, hf2n i hi]
        · rw [ite_eq_right hi, hf2nn i hi]
      · rw [hf2l t i h2, hf1l t i h1]
        unfold progF
        by_cases hi : i < d
        · rw [ite_eq_left hi, ite_eq_left hi]
          by_cases ht : t < j
          · rw [ite_eq_left ht, ite_eq_left (show t < j + 1 by omega)]
          · rw [ite_eq_right ht, ite_eq_right h1, ite_eq_right (show ¬ t < j + 1 by omega),
              ite_eq_right h2]
        · rw [ite_eq_right hi, ite_eq_right hi]
  rw [hprog] at part4 part5
  have htotal := part1.trans (part2.trans (part3.trans (part4.trans part5 rfl) rfl) rfl) rfl
  refine ⟨_, ?_, htotal⟩
  have hsq : r * d + ((List.range' r (d - r)).map fun i => d - inLen L R b r j i).sum
      + sumTo d (inLen L R b r j) = d * d := by
    have hz : ∀ i, i < r → inLen L R b r j i = 0 := fun i hi =>
      Nat.eq_zero_of_not_pos (fun h' => by have := (hin_pos j i h').2.2; omega)
    have hcount : ∀ n, n ≤ d - r →
        ((List.range' r n).map fun i => d - inLen L R b r j i).sum
          + sumTo (r + n) (inLen L R b r j) = n * d := by
      intro n
      induction n with
      | zero =>
        intro _
        rw [Nat.zero_mul, Nat.add_zero, sumTo_zero hz]; rfl
      | succ n ih =>
        intro hn
        have h := ih (by omega)
        rw [List.range'_1_concat, List.map_append, List.sum_append_nat, ← Nat.add_assoc r n 1,
          Nat.succ_mul]
        simp only [sumTo, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero]
        have := hin_le j (r + n)
        omega
    have h := hcount (d - r) (Nat.le_refl _)
    rw [show r + (d - r) = d by omega] at h
    rw [Nat.add_assoc, h, ← Nat.add_mul, show r + (d - r) = d by omega]
  simp only [Nat.zero_add, Nat.add_zero]
  exact hsq

end W1.Fusion
