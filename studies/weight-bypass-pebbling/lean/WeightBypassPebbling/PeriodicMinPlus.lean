/-
A finite min-plus system: profiles over a finite state list, trimming to a window above the
minimum, and eventual affine periodicity by a constructive pigeonhole.  Nothing here assumes that
the transition matrix is irreducible.
-/
import WeightBypassPebbling.PeriodicSearch

namespace W1

theorem oadd_sound {a b : Option Nat} {c : Nat} (h : oadd a b = some c) :
    ∃ x y, a = some x ∧ b = some y ∧ x + y = c := by
  match a, b, h with
  | some x, some y, h => exact ⟨x, y, rfl, rfl, Option.some.inj h⟩

theorem oadd_le {a b : Option Nat} {x y : Nat} (h : LEv a x) (h' : LEv b y) :
    LEv (oadd a b) (x + y) := by
  obtain ⟨a', rfl, ha⟩ := h
  obtain ⟨b', rfl, hb⟩ := h'
  exact ⟨a' + b', rfl, Nat.add_le_add ha hb⟩

theorem LEv.refl {a : Option Nat} {c : Nat} (h : a = some c) : LEv a c := ⟨c, h, Nat.le_refl c⟩

/-- Two optional costs are equal if each value of one is matched by a value of the other. -/
theorem opt_ext {o o' : Option Nat} (h : ∀ c, o = some c → LEv o' c)
    (h' : ∀ c, o' = some c → LEv o c) : o = o' :=
  IsMinO.ext (A := fun c => o = some c) (B := fun c => o' = some c)
    ⟨fun _ h => h, fun _ h => .refl h⟩ ⟨fun _ h => h, fun _ h => .refl h⟩ h h'

theorem minL_congr {α : Type} {l : List α} {g g' : α → Option Nat}
    (h : ∀ x, x ∈ l → g x = g' x) : minL l g = minL l g' := by
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    exact minL_le hx (.refl (h x hx ▸ e))
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    exact minL_le hx (.refl ((h x hx).trans e))

/-! ### Constructive pigeonhole -/

theorem pigeonhole : ∀ (N : Nat) (f : Nat → Nat), (∀ i, i ≤ N → f i < N) →
    ∃ i j, i < j ∧ j ≤ N ∧ f i = f j
  | 0, f, h => absurd (h 0 (Nat.le_refl 0)) (Nat.not_lt_zero _)
  | N + 1, f, h => by
    cases search (p := fun i => f i = f (N + 1)) (fun _ => Nat.decEq _ _) (N + 1) with
    | inl hs =>
      obtain ⟨i, hi, e⟩ := hs
      exact ⟨i, N + 1, hi, Nat.le_refl _, e⟩
    | inr hs =>
      have hlast := h (N + 1) (Nat.le_refl _)
      have hg : ∀ i, i ≤ N → (if f i = N then f (N + 1) else f i) < N := by
        intro i hi
        have h1 := h i (Nat.le_succ_of_le hi)
        have h2 := hs i (Nat.lt_succ_of_le hi)
        by_cases e : f i = N
        · rw [ite_eq_left e]; omega
        · rw [ite_eq_right e]; omega
      obtain ⟨i, j, hij, hj, e⟩ := pigeonhole N _ hg
      refine ⟨i, j, hij, Nat.le_succ_of_le hj, ?_⟩
      have h2 := hs i (by omega)
      have h3 := hs j (by omega)
      by_cases e1 : f i = N
      · by_cases e2 : f j = N
        · rw [e1, e2]
        · rw [ite_eq_left e1, ite_eq_right e2] at e; exact absurd e.symm h3
      · by_cases e2 : f j = N
        · rw [ite_eq_right e1, ite_eq_left e2] at e; exact absurd e h2
        · rw [ite_eq_right e1, ite_eq_right e2] at e; exact e

/-- Base-`B` code of the values of a bounded function on a finite list. -/
def encode {α : Type} (B : Nat) (g : α → Nat) : List α → Nat
  | [] => 0
  | x :: l => g x + B * encode B g l

theorem encode_lt {α : Type} {B : Nat} {g : α → Nat} : ∀ {l : List α},
    (∀ x, x ∈ l → g x < B) → encode B g l < B ^ l.length
  | [], _ => Nat.one_pos
  | x :: l, h => by
    have h1 := h x List.mem_cons_self
    have h2 := encode_lt (l := l) fun y hy => h y (List.mem_cons_of_mem _ hy)
    rw [encode, List.length_cons, Nat.pow_succ, Nat.mul_comm (B ^ l.length)]
    have h3 := Nat.mul_le_mul_left B (Nat.succ_le_of_lt h2)
    rw [Nat.mul_succ] at h3
    omega

theorem encode_inj {α : Type} {B : Nat} {g g' : α → Nat} : ∀ {l : List α},
    (∀ x, x ∈ l → g x < B) → (∀ x, x ∈ l → g' x < B) → encode B g l = encode B g' l →
    ∀ x, x ∈ l → g x = g' x
  | [], _, _, _, _, hx => absurd hx List.not_mem_nil
  | a :: l, h, h', e, x, hx => by
    have h1 := h a List.mem_cons_self
    have h1' := h' a List.mem_cons_self
    rw [encode, encode] at e
    have hB : 0 < B := Nat.lt_of_le_of_lt (Nat.zero_le _) h1
    have m := congrArg (· % B) e
    have q := congrArg (· / B) e
    simp only [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt h1, Nat.mod_eq_of_lt h1'] at m
    simp only [Nat.add_mul_div_left _ _ hB, Nat.div_eq_of_lt h1, Nat.div_eq_of_lt h1',
      Nat.zero_add] at q
    cases hx with
    | head => exact m
    | tail _ hx =>
      exact encode_inj (fun y hy => h y (List.mem_cons_of_mem _ hy))
        (fun y hy => h' y (List.mem_cons_of_mem _ hy)) q x hx

/-! ### Profiles, transitions and trimming -/

section
variable {X : Type} (S : List X) (W : X → X → Option Nat) (Z : Nat → X → Option Nat) (C : Nat)

/-- Best total cost from profile `v` with `h` layers still to run. -/
def pairing (h : Nat) (v : X → Option Nat) : Option Nat := minL S fun x => oadd (v x) (Z h x)

/-- One min-plus step. -/
def advance (v : X → Option Nat) : X → Option Nat := fun y => minL S fun x => oadd (v x) (W x y)

/-- Drop every entry more than `C` above the profile minimum. -/
def trim (v : X → Option Nat) : X → Option Nat := fun x =>
  match minL S v, v x with
  | some m, some a => if a ≤ m + C then some a else none
  | _, _ => none

/-- The trimmed profile sequence. -/
def trimmed (v : X → Option Nat) : Nat → X → Option Nat
  | 0 => trim S C v
  | j + 1 => trim S C (advance S W (trimmed v j))

theorem trim_sound {v : X → Option Nat} {x : X} {a : Nat} (h : trim S C v x = some a) :
    v x = some a ∧ ∃ m, minL S v = some m ∧ a ≤ m + C := by
  rw [trim] at h
  match hm : minL S v, hv : v x, h with
  | some m, some b, h =>
    dsimp only at h
    by_cases hb : b ≤ m + C
    · rw [ite_eq_left hb] at h
      have e := Option.some.inj h
      subst e
      exact ⟨rfl, m, rfl, hb⟩
    · rw [ite_eq_right hb] at h; cases h

theorem trim_keep {v : X → Option Nat} {x : X} {a m : Nat} (hm : minL S v = some m)
    (hv : v x = some a) (h : a ≤ m + C) : trim S C v x = some a := by
  rw [trim, hm, hv]; exact ite_eq_left h

theorem minL_lower {v : X → Option Nat} {x : X} {a m : Nat} (hx : x ∈ S) (hm : minL S v = some m)
    (hv : v x = some a) : m ≤ a := by
  obtain ⟨m', h1, h2⟩ := minL_le hx (.refl hv)
  rw [hm] at h1; cases h1; exact h2

theorem minL_trim (v : X → Option Nat) : minL S (trim S C v) = minL S v := by
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    exact minL_le hx (.refl (trim_sound S C e).1)
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    exact minL_le hx (.refl (trim_keep S C hc e (Nat.le_add_right _ _)))

/-- Trimming keeps the optimum whenever remaining costs differ by at most `C`. -/
theorem pairing_trim {h : Nat}
    (hZ : ∀ x, x ∈ S → ∀ x', x' ∈ S → ∀ c, Z h x = some c → LEv (Z h x') (c + C))
    (v : X → Option Nat) : pairing S Z h (trim S C v) = pairing S Z h v := by
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    obtain ⟨a, z, ha, hz, rfl⟩ := oadd_sound e
    exact minL_le hx (oadd_le (.refl (trim_sound S C ha).1) (.refl hz))
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    obtain ⟨a, z, ha, hz, rfl⟩ := oadd_sound e
    obtain ⟨m, hm, hma⟩ := minL_le hx (.refl ha)
    by_cases hb : a ≤ m + C
    · exact minL_le hx (oadd_le (.refl (trim_keep S C hm ha hb)) (.refl hz))
    · obtain ⟨x₀, hx₀, e₀⟩ := minL_sound hm
      refine (minL_le hx₀ (oadd_le (.refl (trim_keep S C hm e₀ (Nat.le_add_right _ _)))
        (hZ x hx x₀ hx₀ z hz))).mono ?_
      omega

theorem pairing_advance {h : Nat}
    (hW : ∀ x, x ∈ S → Z (h + 1) x = minL S fun y => oadd (W x y) (Z h y))
    (v : X → Option Nat) : pairing S Z h (advance S W v) = pairing S Z (h + 1) v := by
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨y, hy, e⟩ := minL_sound hc
    obtain ⟨b, z, hb, hz, rfl⟩ := oadd_sound e
    obtain ⟨x, hx, e⟩ := minL_sound hb
    obtain ⟨a, w, ha, hw, rfl⟩ := oadd_sound e
    refine minL_le hx ((oadd_le (.refl ha) (y := w + z) ?_).mono (by omega))
    rw [hW x hx]
    exact minL_le hy (oadd_le (.refl hw) (.refl hz))
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    obtain ⟨a, r, ha, hr, rfl⟩ := oadd_sound e
    rw [hW x hx] at hr
    obtain ⟨y, hy, e⟩ := minL_sound hr
    obtain ⟨w, z, hw, hz, rfl⟩ := oadd_sound e
    refine minL_le hy ((oadd_le (x := a + w) ?_ (.refl hz)).mono (by omega))
    exact minL_le hx (oadd_le (.refl ha) (.refl hw))

/-- Every positive-horizon optimum can be read from the trimmed profiles. -/
theorem pairing_trimmed
    (hW : ∀ h x, x ∈ S → Z (h + 1) x = minL S fun y => oadd (W x y) (Z h y))
    (hZ : ∀ h, 1 ≤ h → ∀ x, x ∈ S → ∀ x', x' ∈ S → ∀ c, Z h x = some c →
      LEv (Z h x') (c + C))
    (v : X → Option Nat) : ∀ j h, 1 ≤ h → pairing S Z h (trimmed S W C v j) = pairing S Z (j + h) v
  | 0, h, hh => by
    rw [Nat.zero_add]; exact pairing_trim S Z C (hZ h hh) v
  | j + 1, h, hh => by
    rw [trimmed, pairing_trim S Z C (hZ h hh), pairing_advance S W Z (hW h),
      pairing_trimmed hW hZ v j (h + 1) (Nat.succ_pos h), show j + (h + 1) = j + 1 + h by omega]

/-- Same profile up to an additive constant. -/
def Shifted (D : Nat) (u u' : X → Option Nat) : Prop := ∀ x, x ∈ S → u' x = (u x).map (· + D)

theorem minL_shifted {D : Nat} {u u' : X → Option Nat} (h : Shifted S D u u') :
    minL S u' = (minL S u).map (· + D) := by
  refine opt_ext (fun c hc => ?_) (fun c hc => ?_)
  · obtain ⟨x, hx, e⟩ := minL_sound hc
    rw [h x hx] at e
    match hu : u x, e with
    | some a, e =>
      obtain ⟨m, hm, hma⟩ := minL_le hx (.refl hu)
      rw [hm]
      have : a + D = c := Option.some.inj e
      exact ⟨m + D, rfl, by omega⟩
  · match hm : minL S u, hc with
    | some m, hc =>
      obtain ⟨x, hx, e⟩ := minL_sound hm
      have : m + D = c := Option.some.inj hc
      exact minL_le hx ⟨m + D, by rw [h x hx, e]; rfl, Nat.le_of_eq this⟩

theorem oadd_map (D : Nat) (a b : Option Nat) :
    oadd (a.map (· + D)) b = (oadd a b).map (· + D) := by
  match a, b with
  | none, _ => rfl
  | some _, none => rfl
  | some a, some b => exact congrArg some (Nat.add_right_comm a D b)

theorem advance_shifted {D : Nat} {u u' : X → Option Nat} (h : Shifted S D u u') :
    Shifted S D (advance S W u) (advance S W u') := fun y _ =>
  minL_shifted S (u := fun x => oadd (u x) (W x y)) (u' := fun x => oadd (u' x) (W x y))
    fun x hx => by dsimp only; rw [h x hx]; exact oadd_map D _ _

theorem pairing_shifted {D h : Nat} {u u' : X → Option Nat} (hs : Shifted S D u u') :
    pairing S Z h u' = (pairing S Z h u).map (· + D) :=
  minL_shifted S (u := fun x => oadd (u x) (Z h x)) (u' := fun x => oadd (u' x) (Z h x))
    fun x hx => by dsimp only; rw [hs x hx]; exact oadd_map D _ _

theorem trim_shifted {D : Nat} {u u' : X → Option Nat} (h : Shifted S D u u') :
    Shifted S D (trim S C u) (trim S C u') := by
  intro x hx
  rw [trim, trim, minL_shifted S h, h x hx]
  match minL S u, u x with
  | none, none => rfl
  | none, some _ => rfl
  | some _, none => rfl
  | some m, some a =>
    show (if a + D ≤ m + D + C then some (a + D) else none) = _
    by_cases ha : a ≤ m + C
    · rw [ite_eq_left (by omega)]; dsimp only; rw [ite_eq_left ha]; rfl
    · rw [ite_eq_right (by omega)]; dsimp only; rw [ite_eq_right ha]; rfl

theorem trimmed_shifted {D i j : Nat} {v : X → Option Nat}
    (h : Shifted S D (trimmed S W C v i) (trimmed S W C v j)) :
    ∀ n, Shifted S D (trimmed S W C v (i + n)) (trimmed S W C v (j + n))
  | 0 => h
  | n + 1 => trim_shifted S C (advance_shifted S W (trimmed_shifted h n))

/-- Normalized entry: `0` for unreachable, otherwise one more than the height above the minimum. -/
def level (u : X → Option Nat) (x : X) : Nat :=
  match minL S u, u x with
  | some m, some a => a - m + 1
  | _, _ => 0

/-- After trimming, a normalized profile takes at most `C + 2` values. -/
theorem level_lt (v : X → Option Nat) (x : X) : level S (trim S C v) x < C + 2 := by
  rw [level, minL_trim]
  match hm : minL S v, ht : trim S C v x with
  | none, _ => exact Nat.succ_pos _
  | some _, none => exact Nat.succ_pos _
  | some m, some a =>
    obtain ⟨_, m', hm', ha⟩ := trim_sound S C ht
    rw [hm] at hm'; cases hm'
    dsimp only
    omega

theorem trimmed_level_lt (v : X → Option Nat) (j : Nat) (x : X) :
    level S (trimmed S W C v j) x < C + 2 := by
  cases j with
  | zero => exact level_lt S C _ x
  | succ j => exact level_lt S C _ x

theorem shifted_of_level {u u' : X → Option Nat} {m m' : Nat} (hm : minL S u = some m)
    (hm' : minL S u' = some m') (hle : m ≤ m') (h : ∀ x, x ∈ S → level S u x = level S u' x) :
    Shifted S (m' - m) u u' := by
  intro x hx
  have e := h x hx
  rw [level, level, hm, hm'] at e
  match hu : u x, hu' : u' x, e with
  | none, none, _ => rfl
  | none, some _, e => cases e
  | some _, none, e => cases e
  | some a, some a', e =>
    have h1 := minL_lower S hx hm hu
    have h2 := minL_lower S hx hm' hu'
    dsimp only at e
    exact congrArg some (show a' = a + (m' - m) by omega)

theorem advance_min_le {u : X → Option Nat} {m' : Nat} (h : minL S (advance S W u) = some m') :
    LEv (minL S u) m' := by
  obtain ⟨y, _, e⟩ := minL_sound h
  obtain ⟨x, hx, e⟩ := minL_sound e
  obtain ⟨a, w, ha, _, rfl⟩ := oadd_sound e
  exact (minL_le hx (.refl ha)).mono (Nat.le_add_right _ _)

theorem trimmed_min_mono {v : X → Option Nat} (i : Nat) : ∀ n m',
    minL S (trimmed S W C v (i + n)) = some m' → LEv (minL S (trimmed S W C v i)) m'
  | 0, _, h => .refl h
  | n + 1, m', h => by
    rw [← Nat.add_assoc, trimmed, minL_trim] at h
    obtain ⟨m, hm, hle⟩ := advance_min_le S W h
    exact (trimmed_min_mono i n m hm).mono hle

/-- Two trimmed profiles among the first `(C + 2) ^ |S| + 1` agree up to a constant. -/
theorem trimmed_repeats {v : X → Option Nat}
    (hex : ∀ j, ∃ m, minL S (trimmed S W C v j) = some m) :
    ∃ i p D, 0 < p ∧ i + p ≤ (C + 2) ^ S.length ∧
      ∀ n, Shifted S D (trimmed S W C v (i + n)) (trimmed S W C v (i + p + n)) := by
  obtain ⟨i, j, hij, hj, e⟩ := pigeonhole ((C + 2) ^ S.length)
    (fun j => encode (C + 2) (level S (trimmed S W C v j)) S)
    fun j _ => encode_lt fun x _ => trimmed_level_lt S W C v j x
  have hl := encode_inj (fun x _ => trimmed_level_lt S W C v i x)
    (fun x _ => trimmed_level_lt S W C v j x) e
  obtain ⟨m', hm'⟩ := hex j
  obtain ⟨m, hm, hle⟩ := trimmed_min_mono S W C i (j - i) m'
    (by rw [Nat.add_sub_cancel' (Nat.le_of_lt hij)]; exact hm')
  refine ⟨i, j - i, m' - m, Nat.sub_pos_of_lt hij, by omega, ?_⟩
  rw [Nat.add_sub_cancel' (Nat.le_of_lt hij)]
  exact trimmed_shifted S W C (shifted_of_level S hm hm' hle hl)

end

end W1
