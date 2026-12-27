/-
Attainment of the spill lower bounds (divisible, single-pass and two-pass cases), the price
geometry of the three extreme schedules, and a split-pass schedule that beats all three.
-/
import WeightBypassPebbling.SpillUpperAux1

namespace W1.Spill.Upper

theorem cost_le (L l : Nat) : cost L l ≤ l := by
  unfold cost; split <;> omega

theorem cost_mul {L x : Nat} (_hL : 2 ≤ L) : cost L (L * x) = L * x := by
  unfold cost
  rw [Nat.mul_mod_right, ite_eq_right (by omega)]

theorem cost_mul_succ {L x : Nat} (hL : 2 ≤ L) : cost L (L * x + 1) = L * x := by
  unfold cost
  rw [Nat.mul_add_mod, Nat.mod_eq_of_lt (show 1 < L by omega), ite_eq_left rfl, Nat.add_sub_cancel]

theorem total_append (a b : List (Nat × Nat)) : total (a ++ b) = total a + total b := by
  induction a with
  | nil => simp only [List.nil_append, total, Nat.zero_add]
  | cons g a ih => simp only [List.cons_append, total, ih, Nat.add_assoc]

theorem scost_append (L : Nat) (a b : List (Nat × Nat)) :
    scost L (a ++ b) = scost L a + scost L b := by
  induction a with
  | nil => simp only [List.nil_append, scost, Nat.zero_add]
  | cons g a ih => simp only [List.cons_append, scost, ih, Nat.add_assoc]

theorem ssum_append (f : Nat → Nat) (a b : List (Nat × Nat)) :
    ssum f (a ++ b) = ssum f a + ssum f b := by
  induction a with
  | nil => simp only [List.nil_append, ssum, Nat.zero_add]
  | cons g a ih => simp only [List.cons_append, ssum, ih, Nat.add_assoc]

theorem total_replicate (n a l : Nat) : total (List.replicate n (a, l)) = n * a := by
  induction n with
  | zero => simp only [List.replicate_zero, total, Nat.zero_mul]
  | succ n ih => simp only [List.replicate_succ, total, ih, Nat.succ_mul, Nat.add_comm]

theorem scost_replicate (L n a l : Nat) :
    scost L (List.replicate n (a, l)) = n * cost L l := by
  induction n with
  | zero => simp only [List.replicate_zero, scost, Nat.zero_mul]
  | succ n ih => simp only [List.replicate_succ, scost, ih, Nat.succ_mul, Nat.add_comm]

theorem ssum_replicate (f : Nat → Nat) (n a l : Nat) :
    ssum f (List.replicate n (a, l)) = n * (a * f l) := by
  induction n with
  | zero => simp only [List.replicate_zero, ssum, Nat.zero_mul]
  | succ n ih => simp only [List.replicate_succ, ssum, ih, Nat.succ_mul, Nat.add_comm]

/-- Prefix lengths for `m` further blocks of size `N` using `e` extra periods and `t`. -/
theorem lengths {L R N t : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) (ht : t < L) (m e : Nat)
    (h : e < m * R ∨ (e ≤ m * R ∧ t < 2)) :
    ∃ gs : List (Nat × Nat), (∀ g, g ∈ gs → g.1 = N ∧ 1 ≤ g.2 ∧ g.2 ≤ L * R) ∧
      total gs = m * N ∧ scost L gs ≤ L * e + t ∧
      ssum (fun l => L * R - l) gs = N * max (m * (L * R - 1) - L * e - (t - 1))
        ((L - 1) * (m * R - e) - (t - 1)) := by
  have hT : 1 ≤ L * R := Nat.mul_pos (by omega) hR
  have hTm : ∀ k, k * (L * R - 1) = L * (k * R) - k := fun k => by
    rw [Nat.mul_sub, Nat.mul_one, Nat.mul_left_comm]
  have hSm : ∀ D, (L - 1) * D = L * D - D := fun D => by rw [Nat.sub_mul, Nat.one_mul]
  induction m generalizing e with
  | zero =>
    have he : e = 0 := by omega
    subst he
    refine ⟨[], fun g hg => absurd hg List.not_mem_nil, (Nat.zero_mul N).symm, Nat.zero_le _, ?_⟩
    simp only [ssum, Nat.zero_mul, Nat.zero_sub, Nat.mul_zero, Nat.sub_zero, Nat.max_self]
  | succ m ih =>
    have hmR : (m + 1) * R = m * R + R := Nat.succ_mul m R
    have hR1 : (m + 1) * (R - 1) + (m + 1) = (m + 1) * R := by
      rw [← Nat.mul_succ]; congr 1; omega
    by_cases hbig : (m + 1) * (R - 1) < e
    · have hRe : R ≤ e := by
        have : R - 1 ≤ (m + 1) * (R - 1) := Nat.le_mul_of_pos_left _ (Nat.succ_pos m)
        omega
      obtain ⟨gs, g1, g2, g3, g4⟩ := ih (e - R) (by
        cases h with
        | inl h => exact .inl (by omega)
        | inr h => exact .inr ⟨by omega, h.2⟩)
      refine ⟨(N, L * R) :: gs, ?_, ?_, ?_, ?_⟩
      · intro g hg
        cases List.mem_cons.mp hg with
        | inl h => subst h; exact ⟨rfl, hT, Nat.le_refl _⟩
        | inr h => exact g1 g h
      · simp only [total, g2, Nat.succ_mul, Nat.add_comm]
      · simp only [scost]
        rw [cost_mul hL]
        have : L * e = L * R + L * (e - R) := by rw [← Nat.mul_add]; congr 1; omega
        omega
      · simp only [ssum, g4, Nat.sub_self, Nat.mul_zero, Nat.zero_add]
        congr 1
        have e1 : m * R - (e - R) = (m + 1) * R - e := by omega
        obtain ⟨D, hD⟩ : ∃ D, D = (m + 1) * R - e := ⟨_, rfl⟩
        rw [e1, ← hD, hTm, hTm, hSm]
        have hDm : D ≤ m := by omega
        have a1 : L * (m * R) = L * D + L * (e - R) := by
          rw [← Nat.mul_add]; congr 1; omega
        have a2 : L * ((m + 1) * R) = L * D + L * e := by
          rw [← Nat.mul_add]; congr 1; omega
        omega
    · cases m with
      | zero =>
        have heR : e < R := by omega
        obtain ⟨D, hD⟩ : ∃ D, R = e + D := ⟨R - e, by omega⟩
        have hLR : L * R = L * e + L * D := by rw [hD, Nat.mul_add]
        have hLD : L ≤ L * D := Nat.le_mul_of_pos_right L (by omega)
        have h2D : 2 * D ≤ L * D := Nat.mul_le_mul_right D hL
        obtain ⟨l, hl, hc, hl2⟩ : ∃ l, l = L * e + max 1 t ∧ cost L l ≤ L * e + t ∧ 1 ≤ l := by
          refine ⟨_, rfl, ?_, by omega⟩
          by_cases h2 : t < 2
          · have : max 1 t = 1 := by omega
            rw [this, cost_mul_succ hL]; omega
          · have : max 1 t = t := by omega
            rw [this]; exact cost_le _ _
        refine ⟨[(N, l)], ?_, by simp only [total, Nat.add_zero, Nat.zero_add, Nat.one_mul],
          by simpa only [scost, Nat.add_zero] using hc, ?_⟩
        · intro g hg
          have := List.mem_singleton.mp hg
          subst this
          exact ⟨rfl, hl2, show l ≤ L * R by omega⟩
        · simp only [ssum, Nat.add_zero, Nat.zero_add, Nat.one_mul]
          congr 1
          have e1 : R - e = D := by omega
          rw [e1, hSm]
          omega
      | succ m =>
        obtain ⟨a, ha⟩ : ∃ a, a = min e (R - 1) := ⟨_, rfl⟩
        have hae : a ≤ e := by omega
        have haR : a < R := by omega
        have hm1 : (m + 1) * (R - 1) + (m + 1) = (m + 1) * R := by
          rw [← Nat.mul_succ]; congr 1; omega
        have hm2 : (m + 1 + 1) * (R - 1) = (m + 1) * (R - 1) + (R - 1) := Nat.succ_mul _ _
        have hrec : e - a ≤ (m + 1) * (R - 1) := by omega
        obtain ⟨gs, g1, g2, g3, g4⟩ := ih (e - a) (.inl (by omega))
        have hLa : L * a + 1 ≤ L * R := by
          have : L * (a + 1) ≤ L * R := Nat.mul_le_mul_left L haR
          rw [Nat.mul_succ] at this; omega
        refine ⟨(N, L * a + 1) :: gs, ?_, ?_, ?_, ?_⟩
        · intro g hg
          cases List.mem_cons.mp hg with
          | inl h => subst h; exact ⟨rfl, Nat.le_add_left 1 _, hLa⟩
          | inr h => exact g1 g h
        · show N + total gs = (m + 1 + 1) * N
          rw [g2, Nat.succ_mul (m + 1), Nat.add_comm]
        · simp only [scost]
          rw [cost_mul_succ hL]
          have : L * e = L * a + L * (e - a) := by rw [← Nat.mul_add]; congr 1; omega
          omega
        · simp only [ssum, g4]
          rw [← Nat.mul_add]
          congr 1
          obtain ⟨D', hD'⟩ : ∃ D, D = (m + 1) * R - (e - a) := ⟨_, rfl⟩
          have e1 : (m + 1 + 1) * R - e = D' + (R - a) := by omega
          rw [← hD', e1, hTm, hTm, hSm, hSm]
          have hDm : m + 1 ≤ D' := by omega
          have a1 : L * ((m + 1) * R) = L * D' + L * (e - a) := by
            rw [← Nat.mul_add]; congr 1; omega
          have a2 : L * ((m + 1 + 1) * R) = L * D' + L * (R - a) + L * e := by
            rw [← Nat.mul_add, ← Nat.mul_add]; congr 1; omega
          have a3 : L * (D' + (R - a)) = L * D' + L * (R - a) := Nat.mul_add _ _ _
          have a4 : L * R = L * a + L * (R - a) := by rw [← Nat.mul_add]; congr 1; omega
          have a5 : L * (m + 1) ≤ L * D' := Nat.mul_le_mul_left L hDm
          have a6 : 2 * m ≤ L * m := Nat.mul_le_mul_right m hL
          have a7 : L * (m + 1) = L * m + L := Nat.mul_succ _ _
          have a8 : L ≤ L * (R - a) := Nat.le_mul_of_pos_right L (by omega)
          omega

theorem bStar_group {L R m N H : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) (hr : R ≤ H / L) :
    bStar L R ((m + 1) * N) N H
      = N * max (m * (L * R - 1) - L * (H / L - R) - (H % L - 1))
        ((L - 1) * (m * R - (H / L - R)) - (H % L - 1)) := by
  unfold bStar
  generalize H % L = t
  generalize hrr : H / L = r at hr ⊢
  have hT : 2 ≤ L * R := Nat.le_trans hL (Nat.le_mul_of_pos_right L hR)
  have e1 : (m + 1) * N * (L * R - 1) = N * ((m + 1) * (L * R - 1)) := by
    rw [Nat.mul_comm (m + 1) N, Nat.mul_assoc]
  have e2 : (L - 1) * ((m + 1) * N * R) = N * ((L - 1) * ((m + 1) * R)) := by
    rw [Nat.mul_comm (m + 1) N, Nat.mul_assoc, Nat.mul_left_comm]
  have e3 : (L - 1) * (N * r) = N * ((L - 1) * r) := Nat.mul_left_comm _ _ _
  rw [e1, e2, e3, ← Nat.mul_sub, ← Nat.mul_sub, ← Nat.mul_sub, ← Nat.mul_sub,
    ← Nat.mul_sub (L - 1), ← Nat.mul_max_mul_left]
  have a1 : (m + 1) * (L * R - 1) = m * (L * R - 1) + (L * R - 1) := Nat.succ_mul _ _
  have a2 : L * r = L * R + L * (r - R) := by rw [← Nat.mul_add]; congr 1; omega
  have a3 : (m + 1) * R - r = m * R - (r - R) := by rw [Nat.succ_mul]; omega
  have a4 : (m + 1) * (L * R - 1) - (L * r - 1) = m * (L * R - 1) - L * (r - R) := by omega
  rw [a3, a4]

end W1.Spill.Upper

namespace W1.Spill

open Upper

/-- When the batch is a whole number `G` of chip loads, every load budget `H ≥ T` is
attained with exactly `bStar` spill and reload pairs. -/
theorem attain_divisible {P : SParams} (hL : 2 ≤ P.L) (hR : 1 ≤ P.R) (hk : 1 ≤ P.k) {G H : Nat}
    (hG : 1 ≤ G) (hS : P.S = G * P.N) (hH : P.T ≤ H) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = bStar P.L P.R P.S P.N H ∧
      reads ms = bStar P.L P.R P.S P.N H := by
  have hT : P.T = P.L * P.R := rfl
  have hN : 1 ≤ P.N := by unfold SParams.N; omega
  have hT1 : 1 ≤ P.T := Nat.mul_pos (by omega : 0 < P.L) hR
  obtain ⟨m, rfl⟩ : ∃ m, G = m + 1 := ⟨G - 1, by omega⟩
  have hr : P.R ≤ H / P.L := by
    rw [Nat.le_div_iff_mul_le (by omega), Nat.mul_comm]; exact hH
  have ht : H % P.L < P.L := Nat.mod_lt _ (by omega)
  have hHd : H = P.T + (P.L * (H / P.L - P.R) + H % P.L) := by
    have h1 := Nat.div_add_mod H P.L
    have h2 : P.L * (H / P.L) = P.L * P.R + P.L * (H / P.L - P.R) := by
      rw [← Nat.mul_add]; congr 1; omega
    omega
  have hS' : P.S = P.N + m * P.N := by rw [hS, Nat.succ_mul, Nat.add_comm]
  have hb : bStar P.L P.R P.S P.N H = P.N * max (m * (P.L * P.R - 1)
      - P.L * (H / P.L - P.R) - (H % P.L - 1))
      ((P.L - 1) * (m * P.R - (H / P.L - P.R)) - (H % P.L - 1)) := by
    rw [hS]; exact bStar_group hL hR hr
  by_cases hc : H / P.L - P.R < m * P.R ∨ (H / P.L - P.R ≤ m * P.R ∧ H % P.L < 2)
  · obtain ⟨gs, g1, g2, g3, g4⟩ := lengths (N := P.N) hL hR ht m _ hc
    refine block_schedule hk (by omega) hT1 P.N gs hN (Nat.le_refl _) ?_ (by rw [g2]; exact hS')
      (by omega) (by rw [hb]; exact g4)
    intro g hg
    obtain ⟨a, b, c⟩ := g1 g hg
    exact ⟨Nat.le_of_eq a, b, c⟩
  · have he : m * P.R ≤ H / P.L - P.R := by omega
    have hLe : m * P.T ≤ P.L * (H / P.L - P.R) := by
      rw [hT, Nat.mul_left_comm]; exact Nat.mul_le_mul_left _ he
    refine block_schedule hk (by omega) hT1 P.N (List.replicate m (P.N, P.T)) hN (Nat.le_refl _)
      ?_ (by rw [total_replicate]; exact hS') ?_ ?_
    · intro g hg
      rw [List.eq_of_mem_replicate hg]
      exact ⟨Nat.le_refl _, hT1, Nat.le_refl _⟩
    · rw [scost_replicate, hT, cost_mul hL, ← hT]; omega
    · rw [ssum_replicate, Nat.sub_self, Nat.mul_zero, Nat.mul_zero, hb]
      have h1 : m * (P.L * P.R - 1) ≤ m * P.T := Nat.mul_le_mul_left _ (Nat.sub_le _ _)
      have h2 : m * P.R - (H / P.L - P.R) = 0 := by omega
      rw [h2, Nat.mul_zero, Nat.zero_sub]
      have h3 : m * (P.L * P.R - 1) - P.L * (H / P.L - P.R) - (H % P.L - 1) = 0 := by omega
      rw [h3, Nat.max_self, Nat.mul_zero]

/-- With a single pass through the weights (`R = 1`) every load budget `H ≥ T` is attained
with exactly `bOne` spill and reload pairs, for any batch size. -/
theorem attain_one {P : SParams} (hL : 2 ≤ P.L) (hk : 1 ≤ P.k) {H : Nat} (hR : P.R = 1)
    (hS : 1 ≤ P.S) (hH : P.T ≤ H) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = bOne P.L P.S P.N H ∧
      reads ms = bOne P.L P.S P.N H := by
  have hT : P.T = P.L := by unfold SParams.T; rw [hR, Nat.mul_one]
  have hN : 1 ≤ P.N := by unfold SParams.N; omega
  have hr : 1 ≤ H / P.L := by
    rw [Nat.le_div_iff_mul_le (by omega), Nat.one_mul]; omega
  have ht : H % P.L < P.L := Nat.mod_lt _ (by omega)
  have hH' := Nat.div_add_mod H P.L
  have hcL : cost P.L P.L = P.L := by
    have := cost_mul (x := 1) hL
    rwa [Nat.mul_one] at this
  have hc1 : cost P.L 1 = 0 := by
    have := cost_mul_succ (x := 0) hL
    rwa [Nat.mul_zero, Nat.zero_add] at this
  unfold bOne
  generalize hrr : H / P.L = r at hr hH' ⊢
  generalize htt : H % P.L = t at ht hH' ⊢
  by_cases hz : P.S ≤ P.N * r
  · rw [Nat.sub_eq_zero_of_le hz, Nat.mul_zero, Nat.zero_sub]
    obtain ⟨q, hq⟩ : ∃ q, q = (P.S - 1) / P.N := ⟨_, rfl⟩
    have h1 := Nat.div_add_mod (P.S - 1) P.N
    have h2 := Nat.mod_lt (P.S - 1) (show 0 < P.N by omega)
    rw [← hq, Nat.mul_comm] at h1
    have hqr : q < r := by
      rw [hq, Nat.div_lt_iff_lt_mul (by omega), Nat.mul_comm]; omega
    have hqL : P.L * (q + 1) ≤ P.L * r := Nat.mul_le_mul_left _ hqr
    rw [Nat.mul_succ, Nat.mul_comm] at hqL
    refine block_schedule hk (by omega) (by omega) (P.S - q * P.N) (List.replicate q (P.N, P.L))
      (by omega) (by omega) ?_ (by rw [total_replicate]; omega) ?_ ?_
    · intro g hg
      rw [List.eq_of_mem_replicate hg]
      exact ⟨Nat.le_refl _, show 1 ≤ P.L by omega, Nat.le_of_eq hT.symm⟩
    · rw [scost_replicate, hcL, hT]; omega
    · rw [ssum_replicate, hT, Nat.sub_self, Nat.mul_zero, Nat.mul_zero]
  · obtain ⟨r', rfl⟩ : ∃ r', r = r' + 1 := ⟨r - 1, by omega⟩
    obtain ⟨z, hz'⟩ : ∃ z, z = P.S - P.N * (r' + 1) := ⟨_, rfl⟩
    rw [← hz']
    have hNr : P.N * (r' + 1) = r' * P.N + P.N := by rw [Nat.mul_succ, Nat.mul_comm]
    obtain ⟨n1, hn1⟩ : ∃ n, n = min z P.N := ⟨_, rfl⟩
    rw [← hn1]
    refine block_schedule hk (by omega) (by omega) P.N
      (List.replicate r' (P.N, P.L) ++ (n1, max 1 t) :: List.replicate (z - n1) (1, 1))
      hN (Nat.le_refl _) ?_ ?_ ?_ ?_
    · intro g hg
      rw [hT]
      cases List.mem_append.mp hg with
      | inl h =>
        rw [List.eq_of_mem_replicate h]
        exact ⟨Nat.le_refl _, show 1 ≤ P.L by omega, Nat.le_refl _⟩
      | inr h =>
        cases List.mem_cons.mp h with
        | inl h =>
          subst h
          exact ⟨show n1 ≤ P.N by omega, show 1 ≤ max 1 t by omega,
            show max 1 t ≤ P.L by omega⟩
        | inr h =>
          rw [List.eq_of_mem_replicate h]
          exact ⟨hN, Nat.le_refl 1, show 1 ≤ P.L by omega⟩
    · rw [total_append, total_replicate]
      simp only [total, total_replicate, Nat.mul_one]
      omega
    · rw [scost_append, scost_replicate, hcL, hT]
      simp only [scost, scost_replicate, hc1, Nat.mul_zero, Nat.add_zero]
      have h1 : cost P.L (max 1 t) ≤ t := by
        by_cases h0 : t = 0
        · have : max 1 t = 1 := by omega
          rw [this, hc1]; omega
        · have : max 1 t = t := by omega
          rw [this]; exact cost_le _ _
      have h2 : P.L * (r' + 1) = r' * P.L + P.L := by rw [Nat.mul_succ, Nat.mul_comm]
      omega
    · rw [ssum_append, ssum_replicate, hT]
      simp only [ssum, ssum_replicate, Nat.sub_self, Nat.mul_zero, Nat.zero_add, Nat.one_mul]
      have e1 : P.L - max 1 t = (P.L - 1) - (t - 1) := by omega
      have e2 : (P.L - 1) * z = n1 * (P.L - 1) + (z - n1) * (P.L - 1) := by
        rw [← Nat.add_mul, Nat.mul_comm]; congr 1; omega
      have e3 : n1 * (t - 1) ≤ n1 * (P.L - 1) := Nat.mul_le_mul_left _ (by omega)
      rw [e1, Nat.mul_sub, e2, Nat.mul_comm (t - 1) n1]
      omega

/-- The two-pass schedule with three or more periods of loads: both passes of one group are
interleaved with a late group, at `h` spill and reload pairs. -/
theorem Upper.attain_mid {P : SParams} (hL : 2 ≤ P.L) (hk : 1 ≤ P.k) (hR : P.R = 2) {h H : Nat}
    (hN : P.S = P.N + h) (h2 : 2 * h ≤ P.N) (hH : 3 * P.L ≤ H) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = h ∧ reads ms = h := by
  have hT : P.T = P.L + P.L := by unfold SParams.T; rw [hR]; omega
  have hL0 : 0 < P.L := by omega
  obtain ⟨A, hA⟩ : ∃ A, A = List.range' 0 (P.N - h) := ⟨_, rfl⟩
  obtain ⟨B, hB⟩ : ∃ B, B = List.range' (P.N - h) h := ⟨_, rfl⟩
  obtain ⟨C, hC⟩ : ∃ C, C = List.range' P.N h := ⟨_, rfl⟩
  have lA : A.length = P.N - h := by rw [hA, List.length_range']
  have lB : B.length = h := by rw [hB, List.length_range']
  have lC : C.length = h := by rw [hC, List.length_range']
  have sA : ∀ s, s ∈ A → s < P.S := fun s hs => by
    rw [hA] at hs; have := List.mem_range'_1.mp hs; omega
  have sB : ∀ s, s ∈ B → s < P.S := fun s hs => by
    rw [hB] at hs; have := List.mem_range'_1.mp hs; omega
  have sC : ∀ s, s ∈ C → s < P.S := fun s hs => by
    rw [hC] at hs; have := List.mem_range'_1.mp hs; omega
  have cover : ∀ s, s < P.S → s ∈ A ∨ s ∈ B ∨ s ∈ C := fun s hs => by
    rw [hA, hB, hC, List.mem_range'_1, List.mem_range'_1, List.mem_range'_1]
    by_cases h1 : s < P.N - h
    · exact .inl ⟨Nat.zero_le _, by omega⟩
    by_cases h3 : s < P.N
    · exact .inr (.inl ⟨by omega, by omega⟩)
    exact .inr (.inr ⟨by omega, by omega⟩)
  have dapp : ∀ t (x y : List Nat), dep t (x ++ y) = dep t x ++ dep t y := fun _ _ _ =>
    List.map_append
  have bapp : ∀ n (x y : List Act), bump n (x ++ y) = bump n x ++ bump n y := fun _ _ _ =>
    List.map_append
  have modL : ∀ x : Nat, x = 0 ∨ x = P.L → x % P.L = 0 % P.L := fun x hx => by
    cases hx with
    | inl h => rw [h]
    | inr h => rw [h, Nat.mod_self, Nat.zero_mod]
  refine finish hL0 (l := P.L + P.L + P.L) ?_ (by omega)
  -- input the first two groups
  have i1 := inputAll hk (P := P) (d := []) (wt := none) (o := []) (A ++ B) []
    (fun s hs => by
      cases List.mem_append.mp hs with
      | inl h => exact sA s h
      | inr h => exact sB s h)
    (by rw [List.length_append, lA, lB, List.length_nil]; omega)
  rw [List.append_nil] at i1
  refine (i1.trans (l' := P.L + P.L + P.L) (w' := h) (r' := h) fun c hc => ?_).weaken
    (Nat.le_of_eq (Nat.zero_add _)) (Nat.zero_add _) (Nat.zero_add _)
  subst hc
  -- first period
  have a1 := advance hk hL0 (d := []) (o := []) [] P.L (dep 0 (A ++ B)) 0 none (by
    intro x hx
    obtain ⟨a, b⟩ := mem_dep hx
    refine ⟨?_, by omega, by rw [b]⟩
    cases List.mem_append.mp a with
    | inl h => exact sA _ h
    | inr h => exact sB _ h)
  rw [List.append_nil] at a1
  refine (a1.trans (l' := P.L + P.L) (w' := h) (r' := h) fun c hc => ?_).weaken
    (Nat.le_trans (Nat.add_le_add_right (Nat.sub_le _ _) _) (by omega)) (Nat.zero_add _) (Nat.zero_add _)
  obtain ⟨c1, c2, c3, _⟩ := hc
  obtain ⟨chip, dram, wt, out⟩ := c
  dsimp only at c1 c2 c3
  rw [List.append_nil, bump_dep, Nat.zero_add, dapp] at c1
  subst c1 c2 c3
  -- spill the second group
  refine Reach.perm List.perm_append_comm ?_
  have s1 := spillAll hk (P := P) (wt := wt) (o := []) (dep P.L B) (dep P.L A) []
  rw [dep_length, lB] at s1
  refine (s1.trans (l' := P.L + P.L) (w' := 0) (r' := h) fun c hc => ?_).weaken
    (Nat.le_of_eq (Nat.zero_add _)) (Nat.add_zero _) (Nat.zero_add _)
  obtain ⟨c1, c2, c3, c4, _⟩ := hc
  obtain ⟨chip, dram, wt', out⟩ := c
  dsimp only at c1 c2 c3 c4
  subst c1 c3
  clear c2
  -- input the late group
  have i2 := inputAll hk (P := P) (d := dram) (wt := wt') (o := []) C (dep P.L A) sC
    (by rw [dep_length, lA, lC]; omega)
  refine (i2.trans (l' := P.L + P.L) (w' := 0) (r' := h) fun c hc => ?_).weaken
    (Nat.le_of_eq (Nat.zero_add _)) (Nat.zero_add _) (Nat.zero_add _)
  subst hc
  -- second period
  have a2 := advance hk hL0 (d := dram) (o := []) [] P.L (dep 0 C ++ dep P.L A) 0 wt' (by
    intro x hx
    cases List.mem_append.mp hx with
    | inl h =>
      obtain ⟨a, b⟩ := mem_dep h
      exact ⟨sC _ a, by omega, modL _ (.inl b)⟩
    | inr h =>
      obtain ⟨a, b⟩ := mem_dep h
      exact ⟨sA _ a, by omega, modL _ (.inr b)⟩)
  rw [List.append_nil] at a2
  refine (a2.trans (l' := P.L) (w' := 0) (r' := h) fun c hc => ?_).weaken
    (Nat.add_le_add_right (Nat.sub_le _ _) _) (Nat.zero_add _) (Nat.zero_add _)
  obtain ⟨c1, c2, c3, _⟩ := hc
  obtain ⟨chip, dram', wt2, out⟩ := c
  dsimp only at c1 c2 c3
  rw [List.append_nil, bapp, bump_dep, bump_dep, Nat.zero_add, ← hT] at c1
  subst c1 c2 c3
  -- emit the first group, reload the second
  refine Reach.perm List.perm_append_comm ?_
  have e1 := emitAll hk (P := P) (wt := wt2) (d := dram') A (dep P.L C) []
  refine (e1.trans (l' := P.L) (w' := 0) (r' := h) fun c hc => ?_).weaken
    (Nat.le_of_eq (Nat.zero_add _)) (Nat.zero_add _) (Nat.zero_add _)
  obtain ⟨c1, c2, c3, c4', _⟩ := hc
  obtain ⟨chip, dram2, wt3, out⟩ := c
  dsimp only at c1 c2 c3 c4'
  subst c1 c3
  clear c2
  have r1 := reloadAll hk (P := P) (wt := wt3) (d := dram2) (o := out) (dep P.L B) (dep P.L C) c4
    (by rw [dep_length, dep_length, lB, lC]; omega)
  rw [dep_length, lB] at r1
  refine (r1.trans (l' := P.L) (w' := 0) (r' := 0) fun c hc => ?_).weaken
    (Nat.le_of_eq (Nat.zero_add _)) (Nat.zero_add _) (Nat.add_zero _)
  subst hc
  -- third period
  have a3 := advance hk hL0 (d := dram2) (o := out) [] P.L (dep P.L B ++ dep P.L C) 0 wt3 (by
    intro x hx
    cases List.mem_append.mp hx with
    | inl h =>
      obtain ⟨a, b⟩ := mem_dep h
      exact ⟨sB _ a, by omega, modL _ (.inr b)⟩
    | inr h =>
      obtain ⟨a, b⟩ := mem_dep h
      exact ⟨sC _ a, by omega, modL _ (.inr b)⟩)
  rw [List.append_nil] at a3
  refine (a3.trans (l' := 0) (w' := 0) (r' := 0) fun c hc => ?_).weaken
    (Nat.sub_le _ _) rfl rfl
  obtain ⟨c1, c2, c3, _⟩ := hc
  obtain ⟨chip, dram3, wt4, out'⟩ := c
  dsimp only at c1 c2 c3
  rw [List.append_nil, bapp, bump_dep, bump_dep, ← hT, ← dapp] at c1
  subst c1 c2 c3
  have e2 := emitAll hk (P := P) (wt := wt4) (d := dram3) (B ++ C) [] out'
  rw [List.append_nil] at e2
  refine e2.mono fun c hc s hs => ?_
  obtain ⟨_, _, _, d4, d5⟩ := hc
  cases cover s hs with
  | inl h => exact d5 _ (c4' s h)
  | inr h => exact d4 _ (List.mem_append.mpr h)

/-- With two passes (`R = 2`) and a batch exceeding the chip by `h ≤ N / 2`, every load
budget `H ≥ T` is attained with exactly `bTwo` spill and reload pairs. -/
theorem attain_two {P : SParams} (hL : 2 ≤ P.L) (hk : 1 ≤ P.k) {H : Nat} (hR : P.R = 2)
    {h : Nat} (hN : P.S = P.N + h) (hh : 1 ≤ h) (h2 : 2 * h ≤ P.N) (hH : P.T ≤ H) :
    ∃ ms, Schedule P ms ∧ loads ms = H ∧ writes ms = bTwo P.L h H ∧
      reads ms = bTwo P.L h H := by
  have hT : P.T = 2 * P.L := by unfold SParams.T; rw [hR, Nat.mul_comm]
  have hNN : 1 ≤ P.N := by omega
  unfold bTwo
  by_cases h3 : H < 3 * P.L
  · rw [ite_eq_left h3]
    obtain ⟨l, hl⟩ : ∃ l, l = max 1 (H - 2 * P.L) := ⟨_, rfl⟩
    rw [← hl]
    have hc : cost P.L l ≤ H - 2 * P.L := by
      by_cases h0 : H - 2 * P.L = 0
      · have e : l = P.L * 0 + 1 := by omega
        rw [e, cost_mul_succ hL]; omega
      · exact Nat.le_trans (cost_le _ _) (by omega)
    refine block_schedule hk (by omega) (by omega) P.N [(h, l)] hNN (Nat.le_refl _) ?_
      (by simpa only [total, Nat.add_zero] using hN)
      (by simp only [scost]; omega) (by simp only [ssum, hT, Nat.add_zero])
    intro g hg
    rw [List.mem_singleton.mp hg]
    exact ⟨show h ≤ P.N by omega, show 1 ≤ l by omega, show l ≤ P.T by omega⟩
  · rw [ite_eq_right h3]
    by_cases h4 : H < 4 * P.L
    · rw [ite_eq_left h4]
      exact Upper.attain_mid hL hk hR hN h2 (by omega)
    · rw [ite_eq_right h4]
      have hc : cost P.L (2 * P.L) = 2 * P.L := by
        have := cost_mul (x := 2) hL
        rwa [Nat.mul_comm] at this
      refine block_schedule hk (by omega) (by omega) P.N [(h, 2 * P.L)] hNN (Nat.le_refl _) ?_
        (by simpa only [total, Nat.add_zero] using hN)
        (by simp only [scost, hc]; omega)
        (by simp only [ssum, hT, Nat.sub_self, Nat.mul_zero, Nat.add_zero])
      intro g hg
      rw [List.mem_singleton.mp hg]
      exact ⟨show h ≤ P.N by omega, show 1 ≤ 2 * P.L by omega, show 2 * P.L ≤ P.T by omega⟩

end W1.Spill

/-! ### Price geometry -/

namespace W1.Spill.Upper

theorem line_one {L R S N H B : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) (hH : L * R ≤ H)
    (hB : bStar L R S N H ≤ B) : S * (L * R - 1) ≤ B + N * (H - 1) := by
  have hr : R ≤ H / L := by
    rw [Nat.le_div_iff_mul_le (by omega), Nat.mul_comm]; exact hH
  have hH' := Nat.div_add_mod H L
  have h1 := Nat.le_trans (Nat.le_max_left _ _) hB
  generalize H / L = r at h1 hr hH'
  generalize H % L = t at h1 hH'
  have hLr : 1 ≤ L * r := Nat.mul_pos (by omega) (by omega)
  have h2 : N * (L * r - 1) + N * (t - 1) ≤ N * (H - 1) := by
    rw [← Nat.mul_add]; exact Nat.mul_le_mul_left _ (by omega)
  omega

theorem line_two {L R S N H B : Nat} (hL : 2 ≤ L) (hB : bStar L R S N H ≤ B) :
    (L - 1) * (S * (L * R)) ≤ L * B + (L - 1) * (N * H) := by
  have hH' := Nat.div_add_mod H L
  have ht : H % L < L := Nat.mod_lt _ (by omega)
  have h1 := Nat.le_trans (Nat.le_max_right _ _) hB
  generalize H / L = r at h1 hH'
  generalize H % L = t at h1 ht hH'
  obtain ⟨l, rfl⟩ : ∃ l, L = l + 1 := ⟨L - 1, by omega⟩
  rw [Nat.add_sub_cancel] at h1 ⊢
  have h2 : l * (S * R) ≤ B + l * (N * r) + N * (t - 1) := by omega
  have h3 := Nat.mul_le_mul_left (l + 1) h2
  have h4 : (l + 1) * (t - 1) ≤ l * t := by
    cases t with
    | zero => exact Nat.zero_le _
    | succ u =>
      rw [Nat.add_sub_cancel, Nat.succ_mul, Nat.mul_succ]
      omega
  have h5 := Nat.mul_le_mul_left N h4
  have e1 : (l + 1) * (l * (S * R)) = l * (S * ((l + 1) * R)) := by
    simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
  have e2 : (l + 1) * (B + l * (N * r) + N * (t - 1))
      = (l + 1) * B + l * (N * ((l + 1) * r)) + N * ((l + 1) * (t - 1)) := by
    rw [Nat.mul_add, Nat.mul_add]
    congr 1
    · congr 1
      simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
    · exact Nat.mul_left_comm _ _ _
  have e3 : l * (N * H) = l * (N * ((l + 1) * r)) + N * (l * t) := by
    rw [← hH', Nat.mul_add, Nat.mul_add, Nat.mul_left_comm l N t]
  omega

/-- The hybrid vertex lies on both supporting lines. -/
theorem vertex_one (l q m N : Nat) :
    (m + 1) * N * ((l + 1) * (q + 1) - 1)
      = m * N * l + N * ((l + 1) * (q * (m + 1) + 1) - 1) := by
  have e1 : (l + 1) * (q + 1) - 1 = l * q + l + q := by
    simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one, Nat.one_mul]; omega
  have e2 : (l + 1) * (q * (m + 1) + 1) - 1 = l * q * m + l * q + q * m + q + l := by
    simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one, Nat.one_mul, Nat.mul_assoc]; omega
  rw [e1, e2]
  simp only [Nat.mul_add, Nat.mul_one, Nat.mul_comm, Nat.mul_left_comm]
  omega

theorem vertex_two (l q m N : Nat) :
    l * ((m + 1) * N * ((l + 1) * (q + 1)))
      = (l + 1) * (m * N * l) + l * (N * ((l + 1) * (q * (m + 1) + 1))) := by
  simp only [Nat.mul_add, Nat.mul_one, Nat.mul_comm, Nat.mul_left_comm]
  omega

theorem vertex_H (l q m : Nat) :
    (l + 1) * (q + 1) * (m + 1) = (l + 1) * (q * (m + 1) + 1) + (l + 1) * m := by
  simp only [Nat.mul_add, Nat.mul_one, Nat.mul_comm, Nat.mul_left_comm]
  omega

end W1.Spill.Upper

namespace W1.Spill

open Upper

/-- Price geometry: any load count `H ≥ T` with at least `bStar` pairs costs at least as much
as the cheapest of streaming, hybrid and pinned. -/
theorem hull_lower {L R G N w a H B : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) (hG : 1 ≤ G) (_hN : 1 ≤ N)
    (_hw : 1 ≤ w) (_ha : 1 ≤ a) (hH : L * R ≤ H) (hB : bStar L R (G * N) N H ≤ B) :
    min (streamCost L R (G*N) N w a) (min (hybridCost L R G (G*N) N w a) (pinnedCost L R G w))
      ≤ w * H + 2 * a * B := by
  have h1 := line_one hL hR hH hB
  have h2 := line_two hL hB
  obtain ⟨m, rfl⟩ : ∃ m, G = m + 1 := ⟨G - 1, by omega⟩
  obtain ⟨l, rfl⟩ : ∃ l, L = l + 1 := ⟨L - 1, by omega⟩
  obtain ⟨q, rfl⟩ : ∃ q, R = q + 1 := ⟨R - 1, by omega⟩
  have hS : (m + 1) * N - N = m * N := by rw [Nat.succ_mul, Nat.add_sub_cancel]
  unfold streamCost hybridCost pinnedCost
  simp only [hS, Nat.add_sub_cancel] at h2 ⊢
  by_cases hA : 2 * a * N ≤ w
  · refine Nat.le_trans (Nat.min_le_left _ _) ?_
    obtain ⟨d, rfl⟩ : ∃ d, H = (l + 1) * (q + 1) + d := ⟨H - (l + 1) * (q + 1), by omega⟩
    have hT : 1 ≤ (l + 1) * (q + 1) := Nat.mul_pos (Nat.succ_pos _) (Nat.succ_pos _)
    have e1 : (l + 1) * (q + 1) + d - 1 = ((l + 1) * (q + 1) - 1) + d := by omega
    rw [e1, Nat.mul_add N, Nat.succ_mul m, Nat.add_mul (m * N)] at h1
    have h3 : m * N * ((l + 1) * (q + 1) - 1) ≤ B + N * d := by omega
    have h4 := Nat.mul_le_mul_left (2 * a) h3
    rw [Nat.mul_add (2 * a), ← Nat.mul_assoc (2 * a) N d] at h4
    have h5 := Nat.mul_le_mul_right d hA
    rw [Nat.mul_add w]
    omega
  · refine Nat.le_trans (Nat.min_le_right _ _) ?_
    by_cases hC : w * (l + 1) ≤ 2 * a * N * l
    · refine Nat.le_trans (Nat.min_le_right _ _) ?_
      by_cases hbig : (l + 1) * (q + 1) * (m + 1) ≤ H
      · exact Nat.le_trans (Nat.mul_le_mul_left w hbig) (Nat.le_add_right _ _)
      obtain ⟨d, hd⟩ : ∃ d, (l + 1) * (q + 1) * (m + 1) = H + d :=
        ⟨(l + 1) * (q + 1) * (m + 1) - H, by omega⟩
      have e1 : (m + 1) * N * ((l + 1) * (q + 1)) = N * H + N * d := by
        rw [← Nat.mul_add, ← hd]
        simp only [Nat.mul_comm, Nat.mul_left_comm]
      rw [e1, Nat.mul_add l] at h2
      have h3 : l * (N * d) ≤ (l + 1) * B := by omega
      have h4 := Nat.mul_le_mul_right d hC
      have h5 := Nat.mul_le_mul_left (2 * a) h3
      have e2 : 2 * a * N * l * d = 2 * a * (l * (N * d)) := by
        simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
      have e3 : w * (l + 1) * d = (l + 1) * (w * d) := by
        simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
      have e4 : 2 * a * ((l + 1) * B) = (l + 1) * (2 * a * B) := Nat.mul_left_comm _ _ _
      have h6 : (l + 1) * (w * d) ≤ (l + 1) * (2 * a * B) := by omega
      have h7 := Nat.le_of_mul_le_mul_left h6 (Nat.succ_pos l)
      rw [hd, Nat.mul_add w]
      omega
    · refine Nat.le_trans (Nat.min_le_left _ _) ?_
      have v1 := vertex_one l q m N
      have v2 := vertex_two l q m N
      generalize hV : (l + 1) * (q * (m + 1) + 1) = V at v1 v2 ⊢
      have hV1 : 1 ≤ V := hV ▸ Nat.mul_pos (Nat.succ_pos _) (Nat.succ_pos _)
      by_cases hside : H ≤ V
      · obtain ⟨d, rfl⟩ : ∃ d, V = H + d := ⟨V - H, by omega⟩
        have hH1 : 1 ≤ H := Nat.le_trans (Nat.mul_pos (Nat.succ_pos _) (Nat.succ_pos _)) hH
        have e1 : H + d - 1 = (H - 1) + d := by omega
        rw [e1, Nat.mul_add N] at v1
        have h3 : m * N * l + N * d ≤ B := by omega
        have h4 := Nat.mul_le_mul_left (2 * a) h3
        rw [Nat.mul_add (2 * a), ← Nat.mul_assoc (2 * a) N d] at h4
        have h5 := Nat.mul_le_mul_right d (show w ≤ 2 * a * N by omega)
        rw [Nat.mul_add w]
        omega
      · obtain ⟨d, rfl⟩ : ∃ d, H = V + d := ⟨H - V, by omega⟩
        rw [Nat.mul_add N V d, Nat.mul_add l (N * V)] at h2
        have h3 : (l + 1) * (m * N * l) ≤ (l + 1) * B + l * (N * d) := by omega
        have h4 := Nat.mul_le_mul_left (2 * a) h3
        have h5 := Nat.mul_le_mul_right d (show 2 * a * N * l ≤ w * (l + 1) by omega)
        have e2 : 2 * a * N * l * d = 2 * a * (l * (N * d)) := by
          simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
        have e3 : w * (l + 1) * d = (l + 1) * (w * d) := by
          simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
        have e4 : 2 * a * ((l + 1) * (m * N * l)) = (l + 1) * (2 * a * (m * N * l)) :=
          Nat.mul_left_comm _ _ _
        have e5 : 2 * a * ((l + 1) * B + l * (N * d))
            = (l + 1) * (2 * a * B) + 2 * a * (l * (N * d)) := by
          rw [Nat.mul_add, Nat.mul_left_comm (2 * a) (l + 1)]
        have h6 : (l + 1) * (2 * a * (m * N * l)) ≤ (l + 1) * (2 * a * B + w * d) := by
          rw [Nat.mul_add (l + 1)]; omega
        have h7 := Nat.le_of_mul_le_mul_left h6 (Nat.succ_pos l)
        rw [Nat.mul_add w]
        omega

/-- The three breakpoints of `bStar`: streaming, hybrid and pinned. -/
theorem hull_vertices {L R G N : Nat} (hL : 2 ≤ L) (hR : 1 ≤ R) (hG : 1 ≤ G) (_hN : 1 ≤ N) :
    bStar L R (G*N) N (L*R) = (G*N - N) * (L*R - 1) ∧
    bStar L R (G*N) N (L * ((R-1)*G + 1)) = (G*N - N) * (L - 1) ∧
    bStar L R (G*N) N (L*R*G) = 0 := by
  have key : ∀ x, bStar L R (G * N) N (L * x)
      = max (G * N * (L * R - 1) - N * (L * x - 1))
        ((L - 1) * (G * N * R) - (L - 1) * (N * x)) := by
    intro x
    unfold bStar
    rw [Nat.mul_div_cancel_left x (by omega), Nat.mul_mod_right, Nat.zero_sub, Nat.mul_zero,
      Nat.sub_zero, Nat.sub_zero]
  obtain ⟨m, rfl⟩ : ∃ m, G = m + 1 := ⟨G - 1, by omega⟩
  have hS : (m + 1) * N - N = m * N := by rw [Nat.succ_mul, Nat.add_sub_cancel]
  rw [hS]
  refine ⟨?_, ?_, ?_⟩
  · rw [key]
    have e1 : (m + 1) * N * (L * R - 1) - N * (L * R - 1) = m * N * (L * R - 1) := by
      rw [← Nat.sub_mul, hS]
    have e2 : (L - 1) * ((m + 1) * N * R) - (L - 1) * (N * R) = m * N * ((L - 1) * R) := by
      rw [← Nat.mul_sub, ← Nat.sub_mul, hS, Nat.mul_left_comm]
    have h3 : (L - 1) * R ≤ L * R - 1 := by
      rw [Nat.sub_mul, Nat.one_mul]; omega
    have h4 := Nat.mul_le_mul_left (m * N) h3
    rw [e1, e2]
    omega
  · rw [key]
    obtain ⟨l, rfl⟩ : ∃ l, L = l + 1 := ⟨L - 1, by omega⟩
    obtain ⟨q, rfl⟩ : ∃ q, R = q + 1 := ⟨R - 1, by omega⟩
    simp only [Nat.add_sub_cancel l 1, Nat.add_sub_cancel q 1]
    have v1 := vertex_one l q m N
    have v2 : (m + 1) * N * (q + 1) = N * (q * (m + 1) + 1) + m * N := by
      simp only [Nat.mul_add, Nat.mul_one, Nat.mul_comm, Nat.mul_left_comm]
      omega
    rw [v1, v2, Nat.mul_add l, Nat.add_sub_cancel, Nat.add_sub_cancel_left, Nat.mul_comm l,
      Nat.max_self]
  · have e : L * R * (m + 1) = L * (R * (m + 1)) := Nat.mul_assoc _ _ _
    rw [e, key]
    have e1 : (m + 1) * N * R = N * (R * (m + 1)) := by
      simp only [Nat.mul_comm, Nat.mul_left_comm]
    have e2 : (m + 1) * N * (L * R - 1) = N * ((L * R - 1) * (m + 1)) := by
      simp only [Nat.mul_assoc, Nat.mul_comm]
    have h3 : (L * R - 1) * (m + 1) ≤ L * (R * (m + 1)) - 1 := by
      rw [Nat.sub_mul, Nat.one_mul, Nat.mul_assoc]; omega
    have h4 := Nat.mul_le_mul_left N h3
    rw [e1, e2, Nat.sub_self, Nat.sub_eq_zero_of_le h4, Nat.max_self]

/-- The hybrid schedule is strictly cheapest of the three exactly in the stated price
window. -/
theorem hybrid_window {L R G N w a : Nat} (hL : 2 ≤ L) (hR : 2 ≤ R) (hG : 2 ≤ G) (_hN : 1 ≤ N)
    (_hw : 1 ≤ w) (_ha : 1 ≤ a) :
    (2 * a * N * (L - 1) < w * L ∧ w < 2 * a * N) ↔
    (hybridCost L R G (G*N) N w a < streamCost L R (G*N) N w a ∧
      hybridCost L R G (G*N) N w a < pinnedCost L R G w) := by
  obtain ⟨m, rfl⟩ : ∃ m, G = m + 1 := ⟨G - 1, by omega⟩
  obtain ⟨l, rfl⟩ : ∃ l, L = l + 1 := ⟨L - 1, by omega⟩
  obtain ⟨q, rfl⟩ : ∃ q, R = q + 1 := ⟨R - 1, by omega⟩
  have hS : (m + 1) * N - N = m * N := by rw [Nat.succ_mul, Nat.add_sub_cancel]
  unfold streamCost hybridCost pinnedCost
  simp only [hS, Nat.add_sub_cancel]
  -- hybrid against streaming
  obtain ⟨K, hK⟩ : ∃ K, K = (l + 1) * q * m := ⟨_, rfl⟩
  have hKpos : 0 < K := hK ▸ Nat.mul_pos (Nat.mul_pos (Nat.succ_pos _) (by omega)) (by omega)
  obtain ⟨X, hX⟩ : ∃ X, X = w * ((l + 1) * (q + 1)) + 2 * a * (m * N * l) := ⟨_, rfl⟩
  have s1 : w * ((l + 1) * (q * (m + 1) + 1)) + 2 * a * (m * N * l) = X + K * w := by
    rw [hX, hK]
    simp only [Nat.mul_add, Nat.mul_one, Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
    omega
  have s2 : w * ((l + 1) * (q + 1)) + 2 * a * (m * N * ((l + 1) * (q + 1) - 1))
      = X + K * (2 * a * N) := by
    have e1 : (l + 1) * (q + 1) - 1 = l + (l + 1) * q := by
      simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one, Nat.one_mul]; omega
    rw [e1, hX, hK]
    simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one, Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
    omega
  -- hybrid against pinned
  have p1 : w * ((l + 1) * (q + 1) * (m + 1))
      = w * ((l + 1) * (q * (m + 1) + 1)) + m * (w * (l + 1)) := by
    rw [vertex_H, Nat.mul_add w]
    congr 1
    simp only [Nat.mul_comm, Nat.mul_left_comm]
  have p2 : 2 * a * (m * N * l) = m * (2 * a * N * l) := by
    simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
  have cancel : ∀ c x y : Nat, 0 < c → (c * x < c * y ↔ x < y) := fun c x y hc =>
    ⟨fun h => by
      cases Nat.lt_or_ge x y with
      | inl h' => exact h'
      | inr h' => exact absurd h (Nat.not_lt.mpr (Nat.mul_le_mul_left c h')),
    fun h => Nat.mul_lt_mul_of_pos_left h hc⟩
  have m1 : K * w < K * (2 * a * N) ↔ w < 2 * a * N := cancel _ _ _ hKpos
  have m2 : m * (2 * a * N * l) < m * (w * (l + 1)) ↔ 2 * a * N * l < w * (l + 1) :=
    cancel _ _ _ (by omega)
  have h1 : w * ((l + 1) * (q * (m + 1) + 1)) + 2 * a * (m * N * l)
      < w * ((l + 1) * (q + 1)) + 2 * a * (m * N * ((l + 1) * (q + 1) - 1))
        ↔ w < 2 * a * N := by
    rw [s1, s2, Nat.add_lt_add_iff_left, m1]
  have h2 : w * ((l + 1) * (q * (m + 1) + 1)) + 2 * a * (m * N * l)
      < w * ((l + 1) * (q + 1) * (m + 1)) ↔ 2 * a * N * l < w * (l + 1) := by
    rw [p1, p2, Nat.add_lt_add_iff_left, m2]
  rw [h1, h2]
  exact And.comm

end W1.Spill

/-! ### A split pass that beats all three -/

namespace W1.Spill.Upper

/-- Executable replay of a move list. -/
def check (P : SParams) (σ : SMem) : List SMove → Option SMem
  | [] => some σ
  | m :: ms =>
    have := decEnabled P σ m
    if Enabled P σ m ∧ Fits P (σ.apply P.T m) then check P (σ.apply P.T m) ms else none

theorem check_sound {P : SParams} {σ τ : SMem} {ms : List SMove} (h : check P σ ms = some τ) :
    Exec P σ ms τ := by
  induction ms generalizing σ with
  | nil =>
    cases h
    exact .nil _
  | cons m ms ih =>
    unfold check at h
    have := decEnabled P σ m
    by_cases hc : Enabled P σ m ∧ Fits P (σ.apply P.T m)
    · rw [ite_eq_left hc] at h
      exact .cons hc.1 hc.2 (ih h)
    · rw [ite_eq_right hc] at h
      cases h

end W1.Spill.Upper

namespace W1.Spill

open Upper

/-- A schedule for `L = R = S = 3`, `N = 2` with 14 loads and one spill and reload pair. -/
def witness : List SMove :=
  [ .input 0, .park (0,0), .input 1,
    .load 0, .comp 1 0, .swap (1,1) (0,0), .comp 0 0,
    .load 1, .comp 0 1, .swap (0,2) (1,1), .comp 1 1,
    .load 2, .comp 1 2, .swap (1,3) (0,2), .comp 0 2,
    .load 0, .comp 0 3, .swap (0,4) (1,3), .comp 1 3,
    .spill (1,4), .dropSram (1,4), .input 2, .comp 2 0,
    .load 1, .comp 2 1, .swap (2,2) (0,4), .comp 0 4,
    .load 2, .comp 0 5, .swap (0,6) (2,2), .comp 2 2,
    .load 0, .comp 2 3, .swap (2,4) (0,6), .comp 0 6,
    .load 1, .comp 0 7, .swap (0,8) (2,4), .comp 2 4,
    .load 2, .comp 2 5, .swap (2,6) (0,8), .comp 0 8,
    .emit 0, .reload (1,4),
    .load 1, .comp 1 4, .load 2, .comp 1 5,
    .load 0, .comp 1 6, .swap (1,7) (2,6), .comp 2 6,
    .load 1, .comp 2 7, .swap (2,8) (1,7), .comp 1 7,
    .load 2, .comp 1 8, .emit 1, .fetch (2,8), .comp 2 8, .emit 2 ]

/-- The witness is a legal complete schedule with 14 loads, one write and one read. -/
theorem partial_pass_witness : Schedule ⟨3,3,3,1,1⟩ witness ∧ loads witness = 14 ∧
    writes witness = 1 ∧ reads witness = 1 := by
  refine ⟨?_, by decide, by decide, by decide⟩
  have h : (check ⟨3,3,3,1,1⟩ SMem.init witness).map (fun τ => τ.out) = some [2, 1, 0] := by
    decide
  cases hc : check ⟨3,3,3,1,1⟩ SMem.init witness with
  | none => rw [hc] at h; cases h
  | some τ =>
    rw [hc] at h
    have ho : τ.out = [2, 1, 0] := Option.some.inj h
    refine ⟨τ, check_sound hc, fun s hs => ?_⟩
    have hs' : s < 3 := hs
    rw [ho]
    have : s = 0 ∨ s = 1 ∨ s = 2 := by omega
    rcases this with rfl | rfl | rfl
    · exact List.mem_cons_of_mem _ (List.mem_cons_of_mem _ List.mem_cons_self)
    · exact List.mem_cons_of_mem _ List.mem_cons_self
    · exact List.mem_cons_self

/-- At prices `w = 3`, `a = 4` the split pass costs 50 bytes, strictly less than the 54, 52
and 91 of streaming, hybrid and pinned. -/
theorem partial_pass_wins : bytes 3 4 witness = 50 ∧ 3 * 18 + 2 * 4 * 0 = 54 ∧
    3 * 12 + 2 * 4 * 2 = 52 ∧ 3 * 9 + 2 * 4 * 8 = 91 ∧ 50 < 54 ∧ 50 < 52 ∧ 50 < 91 := by
  decide

end W1.Spill
