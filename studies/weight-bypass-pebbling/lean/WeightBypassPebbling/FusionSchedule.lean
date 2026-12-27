/-
Attainment: a layer barrier schedule with two weight slots and a fused schedule with `b + 1`
weight slots, and the arithmetic showing that their gap grows linearly in `R`.
-/
import WeightBypassPebbling.FusionScheduleAux3
import WeightBypassPebbling.BarrierObstruction

namespace W1

open Fusion

/-- With two weight slots a layer by layer order saves at least `mBarrier L R` misses. -/
theorem barrier_attain {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R) :
    ∃ h, HCostBarrier d L (L * R) 2 h ∧ h ≤ L * R * d * d - mBarrier L R := by
  have run : ∀ J, ∃ o n, DRun d L 2 ⟨progB d 0, cacheB d L R 0⟩ o n ⟨progB d J, cacheB d L R J⟩ ∧
      n + sumTo J (fun j => if L ≤ j ∧ Start L R (j - L) then 1 else 0) = J * (d * d) ∧
      o.Pairwise (fun x y => x.layer ≤ y.layer) ∧ ∀ x, x ∈ o → x.layer < J := by
    intro J
    induction J with
    | zero =>
      exact ⟨[], 0, .refl _, by rw [Nat.zero_mul]; rfl, List.Pairwise.nil,
        fun _ h => absurd h List.not_mem_nil⟩
    | succ J ih =>
      obtain ⟨o, n, h, hc, hs, hlt⟩ := ih
      obtain ⟨m, hm, o', h', hl⟩ := stageB (d := d) (L := L) (R := R) (j := J) hd hL
      refine ⟨o ++ o', n + m, h.trans h', ?_, ?_, ?_⟩
      · simp only [sumTo]; rw [Nat.succ_mul]; omega
      · refine List.pairwise_append.mpr ⟨hs, ?_, fun x hx y hy => ?_⟩
        · exact List.pairwise_of_forall_mem_list (fun x hx y hy => by
            rw [hl x hx, hl y hy]; exact Nat.le_refl _)
        · rw [hl y hy]; exact Nat.le_of_lt (hlt x hx)
      · intro x hx
        cases List.mem_append.mp hx with
        | inl h => exact Nat.lt_succ_of_lt (hlt x h)
        | inr h => rw [hl x h]; exact Nat.lt_succ_self _
  obtain ⟨o, n, h, hc, hs, _⟩ := run (L * R)
  have e0 : progB d 0 = zeroProg := by
    funext t i; exact ite_eq_right (fun h => Nat.not_lt_zero _ h.1)
  have c0 : cacheB d L R 0 = [] := by
    unfold cacheB
    rw [ite_eq_right (fun h => by omega)]
    rfl
  rw [e0, c0] at h
  have htop := DRun.topo (T := L * R) (d := d) h
  have hT : L * R = L + L * (R - 1) := by
    have := Nat.mul_le_mul_left L hR
    rw [Nat.mul_one] at this
    rw [Nat.mul_sub_one]; omega
  have hn : L * R - L = L * (R - 1) := (Nat.mul_sub_one _ _).symm
  have hcount : sumTo (L * R) (fun j => if L ≤ j ∧ Start L R (j - L) then 1 else 0)
      = mBarrier L R := by
    conv => lhs; arg 1; rw [hT]
    rw [sumTo_shift, ← count_mBarrier hL]
    refine sumTo_congr (fun t ht => ?_)
    have e : Start L R t ↔ (t % (2 * L - 1) = 0 ∨ t % (2 * L - 1) = L - 1) :=
      ⟨fun h => h.2, fun h => ⟨by rw [hn]; exact ht, h⟩⟩
    by_cases h : Start L R t
    · rw [ite_eq_left h, ite_eq_left (e.mp h)]
    · rw [ite_eq_right h, ite_eq_right (fun h' => h (e.mpr h'))]
  rw [hcount] at hc
  refine ⟨n, ⟨o, htop.1, barrier_of_sorted htop.1 hs, _, htop.2⟩, ?_⟩
  rw [Nat.mul_assoc]; omega

/-- With `b + 1` weight slots fusing layers saves `b` misses once every `L - 1` layers. -/
theorem fused_attain {d L R b r : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R) (hr : 1 ≤ r)
    (hrd : r < d)
    (hb : (3 ≤ L ∧ b ≤ r * (d - r)) ∨ (L = 2 ∧ b ≤ r * ((d - r) / 2))) :
    ∃ h, HCost d L (L * R) (b + 1) h ∧ h ≤ L * R * d * d - b * ceilDiv (L * R - L) (L - 1) := by
  have _ := hd
  have run : ∀ J, ∃ n, n + sumTo J (fun j => sumTo d (inLen L R b r j)) = J * (d * d) ∧
      Run d L (b + 1) (fun _ => True) ⟨progF d L R b r 0, cacheF d L R b r 0⟩ n
        ⟨progF d L R b r J, cacheF d L R b r J⟩ := by
    intro J
    induction J with
    | zero => exact ⟨0, by rw [Nat.zero_mul]; rfl, Run.refl _⟩
    | succ J ih =>
      obtain ⟨n, hc, h⟩ := ih
      obtain ⟨m, hm, h'⟩ := stageF (d := d) (L := L) (R := R) (b := b) (r := r) (j := J)
        hL hr hrd hb
      refine ⟨n + m, ?_, h.trans h' rfl⟩
      simp only [sumTo]; rw [Nat.succ_mul]; omega
  obtain ⟨n, hc, o, h, _⟩ := run (L * R)
  have hz : ∀ i, inLen L R b r 0 i = 0 := fun i => ite_eq_right (fun h => by omega)
  have e0 : progF d L R b r 0 = zeroProg := by
    funext t i
    unfold progF zeroProg
    rw [hz]
    split
    · rw [ite_eq_right (Nat.not_lt_zero _), ite_self]
    · rfl
  have hT : L * R = L + (L * R - L) := by
    have := Nat.mul_le_mul_left L hR
    rw [Nat.mul_one] at this
    omega
  have eT : progF d L R b r (L * R) = fullProg d (L * R) := by
    funext t i
    have hlast : inLen L R b r (L * R) i = 0 := by
      unfold inLen klen
      split
      · exact ite_eq_right (fun h => Nat.lt_irrefl _ h.1.2)
      · rfl
    unfold progF fullProg
    rw [hlast, ite_self]
    by_cases hi : i < d
    · by_cases ht : t < L * R
      · rw [ite_eq_left hi, ite_eq_left ht, ite_eq_left ⟨ht, hi⟩]
      · rw [ite_eq_left hi, ite_eq_right ht, ite_eq_right (fun h => ht h.1)]
    · rw [ite_eq_right hi, ite_eq_right (fun h => hi h.2)]
  have c0 : cacheF d L R b r 0 = [] := rfl
  rw [e0, c0, eT] at h
  have hcount : sumTo (L * R) (fun j => sumTo d (inLen L R b r j))
      = b * ceilDiv (L * R - L) (L - 1) := by
    have h1 : ∀ j, sumTo d (inLen L R b r j)
        = if L ≤ j ∧ Sel L R (j - L) then b else 0 := by
      intro j
      by_cases hj : L ≤ j
      · have : inLen L R b r j = klen L R b r (j - L) := by
          funext i; exact ite_eq_left hj
        rw [this, sum_klen hr hrd hb]
        by_cases hs : Sel L R (j - L)
        · rw [ite_eq_left hs, ite_eq_left ⟨hj, hs⟩]
        · rw [ite_eq_right hs, ite_eq_right (fun h => hs h.2)]
      · rw [ite_eq_right (fun h => hj h.1)]
        exact sumTo_zero (fun i _ => ite_eq_right hj)
    rw [sumTo_congr (fun j _ => h1 j)]
    conv => lhs; arg 1; rw [hT]
    rw [sumTo_shift, ← count_multiples (show 0 < L - 1 by omega)]
    refine sumTo_congr (fun t ht => ?_)
    unfold Sel
    simp only [ht, and_true]
  rw [hcount] at hc
  have htop := DRun.topo (T := L * R) (d := d) h
  refine ⟨n, ⟨o, htop.1, _, htop.2⟩, ?_⟩
  rw [Nat.mul_assoc]; omega

/-- One extra weight slot already saves one miss every `L - 1` layers, except for `d = L = 2`. -/
theorem fused_attain_one {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R)
    (hne : d ≠ 2 ∨ L ≠ 2) :
    ∃ h, HCost d L (L * R) (1 + 1) h ∧ h ≤ L * R * d * d - 1 * ceilDiv (L * R - L) (L - 1) := by
  refine fused_attain (r := 1) hd hL hR (Nat.le_refl _) (by omega) ?_
  rw [Nat.one_mul, Nat.one_mul]
  by_cases h : L = 2
  · exact .inr ⟨h, by omega⟩
  · exact .inl ⟨by omega, by omega⟩

/-- Arithmetic: the fused saving exceeds the barrier saving by an amount linear in `R`. -/
theorem gap_linear {L R : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) :
    L * (R - 1) + (L - 1) * (2 * L - 1) * mBarrier L R ≤
      (L - 1) * (2 * L - 1) * ceilDiv (L * R - L) (L - 1) + 2 * ((L - 1) * (L - 1)) := by
  have _ := hR
  rw [← Nat.mul_sub_one]
  have hm : (2 * L - 1) * mBarrier L R ≤ 2 * (L * (R - 1)) + 2 * (L - 1) := by
    unfold mBarrier
    generalize L * (R - 1) = n
    by_cases hn : n = 0
    · rw [ite_eq_left hn, Nat.mul_zero]; exact Nat.zero_le _
    rw [ite_eq_right hn]
    have h1 := Nat.div_add_mod (n - 1) (2 * L - 1)
    generalize (n - 1) % (2 * L - 1) = s at *
    generalize (n - 1) / (2 * L - 1) = q at *
    rw [Nat.mul_add, Nat.mul_add, Nat.mul_one, Nat.mul_left_comm]
    generalize hx : (2 * L - 1) * q = x at *
    split
    · rw [Nat.mul_one]; omega
    · rw [Nat.mul_zero]; omega
  have hc : L * (R - 1) ≤ (L - 1) * ceilDiv (L * (R - 1)) (L - 1) := by
    rw [Nat.mul_comm (L - 1)]
    exact le_ceil_mul _ _ (by omega)
  have e : 2 * L - 1 = 2 * (L - 1) + 1 := by omega
  generalize L * (R - 1) = n at *
  generalize mBarrier L R = m at *
  generalize ceilDiv n (L - 1) = c at *
  rw [e] at hm ⊢
  generalize L - 1 = a at *
  have h1 := Nat.mul_le_mul_left a hm
  have h2 := Nat.mul_le_mul_left (2 * a + 1) hc
  have e1 : a * (2 * a + 1) * m = a * ((2 * a + 1) * m) := Nat.mul_assoc _ _ _
  have e2 : a * (2 * a + 1) * c = (2 * a + 1) * (a * c) := by
    rw [Nat.mul_comm a (2 * a + 1), Nat.mul_assoc]
  have e3 : (2 * a + 1) * n = 2 * (a * n) + n := by
    rw [Nat.add_mul, Nat.one_mul, Nat.mul_assoc]
  have e4 : a * (2 * n + 2 * a) = 2 * (a * n) + 2 * (a * a) := by
    rw [Nat.mul_add, Nat.mul_left_comm a 2 n, Nat.mul_left_comm a 2 a]
  omega

/-! ### Exact optima and strict separation -/

/-- **Layer-barrier optimum.**  With two weight slots, every order that finishes each layer
before the next one starts pays at least `T * d * d - mBarrier L R`, and this is attained. -/
theorem hopt_barrier {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R) :
    HOptBarrier d L (L * R) 2 (L * R * d * d - mBarrier L R) := by
  obtain ⟨h, hc, hle⟩ := barrier_attain hd hL hR
  rw [Nat.le_antisymm hle (barrier_lower hd hL hR hc)] at hc
  exact ⟨hc, fun _ => barrier_lower hd hL hR⟩

/-- **Fused optimum.**  The cut bound is attained whenever some `r` with `1 ≤ r < d` satisfies the
stated condition. -/
theorem hopt_fused {d L R b r : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R) (hr : 1 ≤ r)
    (hrd : r < d) (hb : (3 ≤ L ∧ b ≤ r * (d - r)) ∨ (L = 2 ∧ b ≤ r * ((d - r) / 2))) :
    HOpt d L (L * R) (b + 1) (L * R * d * d - b * ceilDiv (L * R - L) (L - 1)) := by
  obtain ⟨h, hc, hle⟩ := fused_attain hd hL hR hr hrd hb
  rw [Nat.le_antisymm hle (fusion_cut hd hL hR hc)] at hc
  exact ⟨hc, fun _ => fusion_cut hd hL hR⟩

/-- With one spare slot the cut bound is exact for every `(d, L)` other than `(2, 2)`. -/
theorem hopt_fused_one {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R)
    (hne : d ≠ 2 ∨ L ≠ 2) :
    HOpt d L (L * R) 2 (L * R * d * d - ceilDiv (L * R - L) (L - 1)) := by
  obtain ⟨h, hc, hle⟩ := fused_attain_one hd hL hR hne
  have hlow : ∀ n, HCost d L (L * R) 2 n →
      L * R * d * d - ceilDiv (L * R - L) (L - 1) ≤ n := fun n hn => by
    have := fusion_cut (b := 1) hd hL hR hn
    rw [Nat.one_mul] at this; exact this
  rw [Nat.one_mul] at hle
  have e := Nat.le_antisymm hle (hlow h hc)
  rw [← e]; exact ⟨hc, fun n hn => e ▸ hlow n hn⟩

/-- The savings of both kinds fit inside the total number of MACs. -/
theorem saving_le {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) :
    ceilDiv (L * R - L) (L - 1) ≤ L * R * d * d := by
  have h1 : ceilDiv (L * R - L) (L - 1) ≤ L * R - L := by
    obtain ⟨a, rfl⟩ : ∃ a, L = a + 2 := ⟨L - 2, by omega⟩
    generalize (a + 2) * R - (a + 2) = n
    show (n + (a + 1) - 1) / (a + 1) ≤ n
    cases n with
    | zero => exact Nat.le_of_eq (Nat.div_eq_of_lt (by omega))
    | succ n =>
      refine Nat.div_le_of_le_mul ?_
      rw [Nat.succ_mul, Nat.mul_succ]; omega
  have h2 : L * R * 1 ≤ L * R * d := Nat.mul_le_mul_left _ (by omega)
  have h3 : L * R * d * 1 ≤ L * R * d * d := Nat.mul_le_mul_left _ (by omega)
  omega

/-- **Fusion beats every layer barrier.**  At `b = 1`, for every `(d, L)` other than `(2, 2)`,
the exact gap between the two optima grows at least like `L * (R - 1) / ((L - 1) * (2 * L - 1))`,
and it is strictly positive once `L * (R - 1) > 2 * (L - 1) ^ 2`. -/
theorem fusion_separation {d L R : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hR : 1 ≤ R)
    (hne : d ≠ 2 ∨ L ≠ 2) :
    ∃ f g, HOpt d L (L * R) 2 f ∧ HOptBarrier d L (L * R) 2 g ∧ f ≤ g ∧
      L * (R - 1) ≤ (L - 1) * (2 * L - 1) * (g - f) + 2 * ((L - 1) * (L - 1)) ∧
      (2 * ((L - 1) * (L - 1)) < L * (R - 1) → f < g) := by
  have hf := hopt_fused_one hd hL hR hne
  have hg := hopt_barrier hd hL hR
  have hfg : L * R * d * d - ceilDiv (L * R - L) (L - 1) ≤ L * R * d * d - mBarrier L R := by
    obtain ⟨⟨o, h1, _, h2⟩, _⟩ := hg
    exact hf.2 _ ⟨o, h1, h2⟩
  have hs := saving_le (R := R) hd hL
  have hlin := gap_linear hL hR
  have key : L * (R - 1) ≤ (L - 1) * (2 * L - 1) *
      ((L * R * d * d - mBarrier L R) - (L * R * d * d - ceilDiv (L * R - L) (L - 1))) +
      2 * ((L - 1) * (L - 1)) := by
    generalize (L - 1) * (2 * L - 1) = A at hlin ⊢
    generalize ceilDiv (L * R - L) (L - 1) = c at *
    generalize mBarrier L R = m at *
    generalize L * R * d * d = W at *
    by_cases hmc : m ≤ c
    · obtain ⟨e, rfl⟩ : ∃ e, c = m + e := ⟨c - m, by omega⟩
      rw [show (W - m) - (W - (m + e)) = e by omega]
      rw [Nat.mul_add] at hlin; omega
    · have := Nat.mul_le_mul_left A (Nat.le_of_not_le hmc)
      omega
  refine ⟨_, _, hf, hg, hfg, key, fun hbig => ?_⟩
  refine Nat.lt_of_not_le fun hle => ?_
  rw [Nat.sub_eq_zero_of_le hle, Nat.mul_zero] at key
  omega

/-- The gap exceeds any bound once `R` is large enough. -/
theorem fusion_gap_unbounded {d L : Nat} (hd : 2 ≤ d) (hL : 2 ≤ L) (hne : d ≠ 2 ∨ L ≠ 2)
    (c : Nat) : ∃ R₀, ∀ R, R₀ ≤ R → ∃ f g, HOpt d L (L * R) 2 f ∧ HOptBarrier d L (L * R) 2 g ∧
      f + c < g := by
  refine ⟨(L - 1) * (2 * L - 1) * c + 2 * ((L - 1) * (L - 1)) + 2, fun R hR => ?_⟩
  obtain ⟨f, g, hf, hg, hle, hlin, _⟩ := fusion_separation (R := R) hd hL (by omega) hne
  refine ⟨f, g, hf, hg, Nat.lt_of_not_le fun hcon => ?_⟩
  have h1 : (L - 1) * (2 * L - 1) * (g - f) ≤ (L - 1) * (2 * L - 1) * c :=
    Nat.mul_le_mul_left _ (by omega)
  have h2 : 1 * (R - 1) ≤ L * (R - 1) := Nat.mul_le_mul_right _ (by omega)
  omega

/-- The three worked instances: `50 < 51`, `322 < 334` and `106 < 109`. -/
theorem fusion_instances :
    (HOpt 3 2 6 2 50 ∧ HOptBarrier 3 2 6 2 51) ∧
    (HOpt 3 2 40 2 322 ∧ HOptBarrier 3 2 40 2 334) ∧
    (HOpt 2 3 30 2 106 ∧ HOptBarrier 2 3 30 2 109) :=
  have h22 : (2 : Nat) ≤ 2 := Nat.le_refl 2
  have h23 : (2 : Nat) ≤ 3 := Nat.le_succ 2
  have h32 : (3 : Nat) ≠ 2 := Nat.succ_ne_self 2
  ⟨⟨hopt_fused_one (R := 3) h23 h22 (Nat.succ_pos _) (.inl h32),
      hopt_barrier (R := 3) h23 h22 (Nat.succ_pos _)⟩,
    ⟨hopt_fused_one (R := 20) h23 h22 (Nat.succ_pos _) (.inl h32),
      hopt_barrier (R := 20) h23 h22 (Nat.succ_pos _)⟩,
    hopt_fused_one (R := 10) h22 h23 (Nat.succ_pos _) (.inr h32),
    hopt_barrier (R := 10) h22 h23 (Nat.succ_pos _)⟩

end W1
