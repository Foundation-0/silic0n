/- What every trie operation of the boundary recurrence does to the cost stored at a cache. -/
import WeightBypassPebbling.ProfileTable

namespace W1

/-- Number of pages in a cache path. -/
def cnt : List Bool → Nat
  | [] => 0
  | true :: p => cnt p + 1
  | false :: p => cnt p

/-- Page `q` is cached. -/
def has : List Bool → Nat → Bool
  | [], _ => false
  | b :: _, 0 => b
  | _ :: p, q + 1 => has p q

/-- Set the bit of page `q`. -/
def put : List Bool → Nat → Bool → List Bool
  | [], _, _ => []
  | _ :: p, 0, c => c :: p
  | b :: p, q + 1, c => b :: put p q c

theorem put_length : ∀ (p : List Bool) (q : Nat) (c : Bool), (put p q c).length = p.length
  | [], _, _ => rfl
  | _ :: _, 0, _ => rfl
  | _ :: p, q + 1, c => congrArg (· + 1) (put_length p q c)

theorem has_put_ne : ∀ (p : List Bool) {q r : Nat} (c : Bool), r ≠ q → has (put p q c) r = has p r
  | [], _, _, _, _ => rfl
  | _ :: _, 0, 0, _, h => absurd rfl h
  | _ :: _, 0, _ + 1, _, _ => rfl
  | _ :: _, _ + 1, 0, _, _ => rfl
  | _ :: p, _ + 1, _ + 1, c, h => has_put_ne p c (fun e => h (congrArg (· + 1) e))

theorem has_put_eq : ∀ (p : List Bool) {q : Nat} (c : Bool), q < p.length → has (put p q c) q = c
  | [], _, _, h => absurd h (Nat.not_lt_zero _)
  | _ :: _, 0, _, _ => rfl
  | _ :: p, _ + 1, c, h => has_put_eq p c (Nat.lt_of_succ_lt_succ h)

theorem has_lt : ∀ (p : List Bool) {q : Nat}, has p q = true → q < p.length
  | [], _, h => nomatch h
  | _ :: _, 0, _ => Nat.succ_pos _
  | _ :: p, _ + 1, h => Nat.succ_lt_succ (has_lt p h)

theorem cnt_put_true : ∀ (p : List Bool) {q : Nat}, q < p.length → has p q = false →
    cnt (put p q true) = cnt p + 1
  | [], _, h, _ => absurd h (Nat.not_lt_zero _)
  | false :: _, 0, _, _ => rfl
  | true :: p, _ + 1, h, h' => congrArg (· + 1) (cnt_put_true p (Nat.lt_of_succ_lt_succ h) h')
  | false :: p, _ + 1, h, h' => cnt_put_true p (Nat.lt_of_succ_lt_succ h) h'

theorem cnt_put_false : ∀ (p : List Bool) {q : Nat}, has p q = true →
    cnt (put p q false) + 1 = cnt p
  | [], _, h => nomatch h
  | true :: _, 0, _ => rfl
  | true :: p, _ + 1, h => congrArg (· + 1) (cnt_put_false p h)
  | false :: p, _ + 1, h => cnt_put_false p h

theorem put_self : ∀ (p : List Bool) {q : Nat} {c : Bool}, has p q = c → put p q c = p
  | [], _, _, _ => rfl
  | _ :: _, 0, _, h => by rw [← h]; rfl
  | b :: p, _ + 1, _, h => congrArg (b :: ·) (put_self p h)

theorem put_put : ∀ (p : List Bool) (q : Nat) (c c' : Bool), put (put p q c) q c' = put p q c'
  | [], _, _, _ => rfl
  | _ :: _, 0, _, _ => rfl
  | b :: p, q + 1, c, c' => congrArg (b :: ·) (put_put p q c c')

/-- Some cost at most `c` is present. -/
def LEv (x : Option Nat) (c : Nat) : Prop := ∃ c', x = some c' ∧ c' ≤ c

theorem LEv.mono {x : Option Nat} {c c' : Nat} (h : LEv x c) (hc : c ≤ c') : LEv x c' :=
  let ⟨a, h1, h2⟩ := h; ⟨a, h1, Nat.le_trans h2 hc⟩

namespace Tr

theorem get_nil : ∀ p, get nil p = none
  | [] => rfl
  | false :: p => get_nil p
  | true :: p => get_nil p

theorem mk_lo (l r : Tr) : (mk l r).lo = l := by cases l <;> cases r <;> rfl
theorem mk_hi (l r : Tr) : (mk l r).hi = r := by cases l <;> cases r <;> rfl
theorem mk_val (l r : Tr) : (mk l r).val = none := by cases l <;> cases r <;> rfl

theorem get_mk_f (l r : Tr) (p : List Bool) : get (mk l r) (false :: p) = get l p := by
  show get (mk l r).lo p = _; rw [mk_lo]
theorem get_mk_t (l r : Tr) (p : List Bool) : get (mk l r) (true :: p) = get r p := by
  show get (mk l r).hi p = _; rw [mk_hi]

theorem get_leaf_cons (a : Nat) (b : Bool) (p : List Bool) : get (leaf a) (b :: p) = none := by
  cases b <;> exact get_nil p

theorem merge_node (n : Nat) (l r l' r' : Tr) :
    merge (n + 1) (node l r) (node l' r') = mk (merge n l l') (merge n r r') := rfl
theorem having_node (q : Nat) (l r : Tr) :
    having (q + 1) (node l r) = mk (having q l) (having q r) := rfl
theorem insert_node (q : Nat) (l r : Tr) :
    insert (q + 1) (node l r) = mk (insert q l) (insert q r) := rfl
theorem exact_node (n k : Nat) (l r : Tr) :
    exact (n + 1) (k + 1) (node l r) = mk (exact n (k + 1) l) (exact n k r) := rfl
theorem exact_node_zero (n : Nat) (l r : Tr) :
    exact (n + 1) 0 (node l r) = mk (exact n 0 l) nil := rfl
theorem room_node (n k : Nat) (l r : Tr) : room (n + 1) (k + 1) (node l r) =
    mk (merge n (room n (k + 1) l) (exact n k r)) (room n k r) := rfl
theorem room_node_zero (n : Nat) (l r : Tr) :
    room (n + 1) 0 (node l r) = mk (room n 0 l) nil := rfl
theorem swap_node (n : Nat) (l r : Tr) : swap (n + 1) (node l r) =
    mk (mk (swap n l.lo) (swap n r.lo)) (mk (swap n l.hi) (swap n r.hi)) := rfl
theorem shift_node (c : Nat) (l r : Tr) : shift c (node l r) = node (shift c l) (shift c r) := rfl

/-- Any value of a merge comes from one side. -/
theorem merge_sound : ∀ {n : Nat} {s t : Tr} {p : List Bool} {c : Nat}, p.length = n →
    get (merge n s t) p = some c → get s p = some c ∨ get t p = some c := by
  intro n
  induction n with
  | zero =>
    intro s t p c hp h
    cases p with
    | cons _ _ => cases hp
    | nil =>
      cases s <;> cases t <;> first | exact .inl h | exact .inr h | skip
      rename_i a b
      have h' : min a b = c := Option.some.inj h
      by_cases hab : a ≤ b
      · rw [Nat.min_eq_left hab] at h'; exact .inl (congrArg some h')
      · rw [Nat.min_eq_right (Nat.le_of_not_le hab)] at h'; exact .inr (congrArg some h')
  | succ n ih =>
    intro s t p c hp h
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      cases s <;> cases t <;> first | exact .inl h | exact .inr h | skip
      rename_i l r l' r'
      rw [merge_node] at h
      cases b
      · rw [get_mk_f] at h; have := ih hp' h; exact this
      · rw [get_mk_t] at h; have := ih hp' h; exact this

/-- A merge is at most either side. -/
theorem merge_le : ∀ {n : Nat} {s t : Tr} {p : List Bool} {c : Nat}, p.length = n →
    LEv (get s p) c ∨ LEv (get t p) c → LEv (get (merge n s t) p) c := by
  intro n
  induction n with
  | zero =>
    intro s t p c hp h
    cases p with
    | cons _ _ => cases hp
    | nil =>
      cases s <;> cases t
      case leaf.leaf a b =>
        refine ⟨min a b, rfl, ?_⟩
        cases h with
        | inl h =>
          obtain ⟨x, hx, hc⟩ := h
          cases hx; exact Nat.le_trans (Nat.min_le_left _ _) hc
        | inr h =>
          obtain ⟨x, hx, hc⟩ := h
          cases hx; exact Nat.le_trans (Nat.min_le_right _ _) hc
      all_goals
        cases h with
        | inl h => first | exact h | (obtain ⟨_, hx, _⟩ := h; cases hx)
        | inr h => first | exact h | (obtain ⟨_, hx, _⟩ := h; cases hx)
  | succ n ih =>
    intro s t p c hp h
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      have hno : ∀ {u : Tr}, u = nil ∨ (∃ a, u = leaf a) → ¬ LEv (get u (b :: p)) c := by
        intro u hu ⟨x, hx, _⟩
        cases hu with
        | inl h => subst h; rw [get_nil] at hx; cases hx
        | inr h => obtain ⟨a, rfl⟩ := h; rw [get_leaf_cons] at hx; cases hx
      cases s <;> cases t
      case node.node l r l' r' =>
        cases b
        · show LEv (get (mk _ _) _) c
          rw [get_mk_f]; exact ih hp' h
        · show LEv (get (mk _ _) _) c
          rw [get_mk_t]; exact ih hp' h
      all_goals
        cases h with
        | inl h => first
          | exact h
          | exact absurd h (hno (.inl rfl))
          | exact absurd h (hno (.inr ⟨_, rfl⟩))
        | inr h => first
          | exact h
          | exact absurd h (hno (.inl rfl))
          | exact absurd h (hno (.inr ⟨_, rfl⟩))

theorem get_shift : ∀ (c : Nat) (t : Tr) (p : List Bool),
    get (shift c t) p = (get t p).map (· + c)
  | _, nil, p => by rw [shift, get_nil]; rfl
  | _, leaf _, [] => rfl
  | _, leaf a, b :: p => by rw [shift, get_leaf_cons, get_leaf_cons]; rfl
  | _, node _ _, [] => rfl
  | c, node l _, false :: p => get_shift c l p
  | c, node _ r, true :: p => get_shift c r p

theorem get_having : ∀ {q : Nat} {t : Tr} {p : List Bool}, q < p.length →
    get (having q t) p = if has p q = true then get t p else none := by
  intro q
  induction q with
  | zero =>
    intro t p hp
    cases p with
    | nil => exact absurd hp (Nat.not_lt_zero _)
    | cons b p =>
      cases b
      · exact (get_mk_f _ _ p).trans (get_nil p)
      · exact get_mk_t _ _ p
  | succ q ih =>
    intro t p hp
    cases p with
    | nil => exact absurd hp (Nat.not_lt_zero _)
    | cons b p =>
      have hp' : q < p.length := Nat.lt_of_succ_lt_succ hp
      show _ = if has p q = true then _ else _
      cases t with
      | nil => rw [get_nil]; show get nil _ = _; rw [get_nil, ite_self]
      | leaf a => rw [get_leaf_cons]; show get nil _ = _; rw [get_nil, ite_self]
      | node l r =>
        cases b
        · exact (get_mk_f _ _ p).trans (ih hp')
        · exact (get_mk_t _ _ p).trans (ih hp')

theorem get_insert : ∀ {q : Nat} {t : Tr} {p : List Bool}, q < p.length →
    get (insert q t) p = if has p q = true then get t (put p q false) else none := by
  intro q
  induction q with
  | zero =>
    intro t p hp
    cases p with
    | nil => exact absurd hp (Nat.not_lt_zero _)
    | cons b p =>
      cases b
      · exact (get_mk_f _ _ p).trans (get_nil p)
      · exact get_mk_t _ _ p
  | succ q ih =>
    intro t p hp
    cases p with
    | nil => exact absurd hp (Nat.not_lt_zero _)
    | cons b p =>
      have hp' : q < p.length := Nat.lt_of_succ_lt_succ hp
      show _ = if has p q = true then get t (b :: put p q false) else _
      cases t with
      | nil => rw [get_nil]; show get nil _ = _; rw [get_nil, ite_self]
      | leaf a => rw [get_leaf_cons]; show get nil _ = _; rw [get_nil, ite_self]
      | node l r =>
        cases b
        · exact (get_mk_f _ _ p).trans (ih hp')
        · exact (get_mk_t _ _ p).trans (ih hp')

theorem get_exact : ∀ {n k : Nat} {t : Tr} {p : List Bool}, p.length = n →
    get (exact n k t) p = if cnt p = k then get t p else none := by
  intro n
  induction n with
  | zero =>
    intro k t p hp
    cases p with
    | cons _ _ => cases hp
    | nil => cases k <;> rfl
  | succ n ih =>
    intro k t p hp
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      cases t with
      | nil => rw [get_nil]; show get nil _ = _; rw [get_nil, ite_self]
      | leaf a => rw [get_leaf_cons]; show get nil _ = _; rw [get_nil, ite_self]
      | node l r =>
        cases b <;> cases k
        · exact (get_mk_f _ _ p).trans (ih hp')
        · exact (get_mk_f _ _ p).trans (ih hp')
        · refine (get_mk_t _ _ p).trans ((get_nil p).trans ?_)
          exact (ite_eq_right (Nat.succ_ne_zero _)).symm
        · refine (get_mk_t _ _ p).trans ((ih hp').trans ?_)
          show _ = if cnt p + 1 = _ + 1 then _ else _
          rename_i k
          by_cases h : cnt p = k
          · rw [ite_eq_left h, ite_eq_left (congrArg (· + 1) h)]; rfl
          · rw [ite_eq_right h, ite_eq_right (fun e => h (Nat.succ.inj e))]

/-- A value of `room` is an old value with a free slot, or an old full one minus a page. -/
theorem room_sound : ∀ {n k : Nat} {t : Tr} {p : List Bool} {c : Nat}, p.length = n →
    get (room n k t) p = some c →
    (get t p = some c ∧ cnt p < k) ∨
    (cnt p + 1 = k ∧ ∃ i, i < n ∧ has p i = false ∧ get t (put p i true) = some c) := by
  intro n
  induction n with
  | zero =>
    intro k t p c hp h
    cases p with
    | cons _ _ => cases hp
    | nil =>
      cases k with
      | zero => cases h
      | succ k => exact .inl ⟨h, Nat.succ_pos _⟩
  | succ n ih =>
    intro k t p c hp h
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      cases t with
      | nil => rw [show room (n + 1) k nil = nil from rfl, get_nil] at h; cases h
      | leaf a => rw [show room (n + 1) k (leaf a) = nil from rfl, get_nil] at h; cases h
      | node l r =>
        have low : get (room n k l) p = some c → b = false →
            (get (node l r) (b :: p) = some c ∧ cnt (b :: p) < k) ∨
            (cnt (b :: p) + 1 = k ∧ ∃ i, i < n + 1 ∧ has (b :: p) i = false ∧
              get (node l r) (put (b :: p) i true) = some c) := by
          intro hlow hb
          subst hb
          cases ih hp' hlow with
          | inl h => exact .inl h
          | inr h =>
            obtain ⟨h1, i, h2, h3, h4⟩ := h
            exact .inr ⟨h1, i + 1, Nat.succ_lt_succ h2, h3, h4⟩
        cases k with
        | zero =>
          rw [room_node_zero] at h
          cases b with
          | false => rw [get_mk_f] at h; exact low h rfl
          | true => rw [get_mk_t, get_nil] at h; cases h
        | succ k =>
          rw [room_node] at h
          cases b with
          | false =>
            rw [get_mk_f] at h
            cases merge_sound hp' h with
            | inl h => exact low h rfl
            | inr h =>
              rw [get_exact hp'] at h
              by_cases hk : cnt p = k
              · rw [ite_eq_left hk] at h
                exact .inr ⟨congrArg (· + 1) hk, 0, Nat.succ_pos _, rfl, h⟩
              · rw [ite_eq_right hk] at h; cases h
          | true =>
            rw [get_mk_t] at h
            cases ih hp' h with
            | inl h => exact .inl ⟨h.1, Nat.succ_lt_succ h.2⟩
            | inr h =>
              obtain ⟨h1, i, h2, h3, h4⟩ := h
              exact .inr ⟨congrArg (· + 1) h1, i + 1, Nat.succ_lt_succ h2, h3, h4⟩

theorem room_keep : ∀ {n k : Nat} {t : Tr} {p : List Bool} {c : Nat}, p.length = n →
    get t p = some c → cnt p < k → LEv (get (room n k t) p) c := by
  intro n
  induction n with
  | zero =>
    intro k t p c hp h hk
    cases p with
    | cons _ _ => cases hp
    | nil =>
      cases k with
      | zero => exact absurd hk (Nat.not_lt_zero _)
      | succ k => exact ⟨c, h, Nat.le_refl _⟩
  | succ n ih =>
    intro k t p c hp h hk
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      cases t with
      | nil => rw [get_nil] at h; cases h
      | leaf a => rw [get_leaf_cons] at h; cases h
      | node l r =>
        cases k with
        | zero => exact absurd hk (Nat.not_lt_zero _)
        | succ k =>
          show LEv (get (mk (merge n (room n (k + 1) l) (exact n k r)) (room n k r)) (b :: p)) c
          cases b with
          | false => rw [get_mk_f]; exact merge_le hp' (.inl (ih hp' h hk))
          | true => rw [get_mk_t]; exact ih hp' h (Nat.lt_of_succ_lt_succ hk)

theorem room_drop : ∀ {n k : Nat} {t : Tr} {p : List Bool} {c i : Nat}, p.length = n →
    get t p = some c → cnt p = k → has p i = true → LEv (get (room n k t) (put p i false)) c := by
  intro n
  induction n with
  | zero =>
    intro k t p c i hp _ _ hi
    cases p with
    | cons _ _ => cases hp
    | nil => cases hi
  | succ n ih =>
    intro k t p c i hp h hk hi
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      cases t with
      | nil => rw [get_nil] at h; cases h
      | leaf a => rw [get_leaf_cons] at h; cases h
      | node l r =>
        cases b with
        | false =>
          cases i with
          | zero => cases hi
          | succ i =>
            have := ih hp' h hk hi
            cases k with
            | zero =>
              show LEv (get (mk (room n 0 l) nil) (false :: put p i false)) c
              rw [get_mk_f]; exact this
            | succ k =>
              show LEv (get (mk (merge n (room n (k + 1) l) (exact n k r)) _)
                (false :: put p i false)) c
              rw [get_mk_f]
              exact merge_le ((put_length p i false).trans hp') (.inl this)
        | true =>
          cases k with
          | zero => cases hk
          | succ k =>
            have hk' : cnt p = k := Nat.succ.inj hk
            cases i with
            | zero =>
              show LEv (get (mk (merge n (room n (k + 1) l) (exact n k r)) _) (false :: p)) c
              rw [get_mk_f]
              refine merge_le hp' (.inr ⟨c, ?_, Nat.le_refl _⟩)
              rw [get_exact hp', ite_eq_left hk']; exact h
            | succ i =>
              show LEv (get (mk _ (room n k r)) (true :: put p i false)) c
              rw [get_mk_t]; exact ih hp' h hk' hi

/-- Swap the two bits of each consecutive pair. -/
def swp : List Bool → List Bool
  | a :: b :: p => b :: a :: swp p
  | p => p

theorem get_swap : ∀ {n : Nat} {t : Tr} {p : List Bool}, p.length = 2 * n →
    get (swap n t) p = get t (swp p) := by
  intro n
  induction n with
  | zero =>
    intro t p hp
    cases p with
    | cons _ _ => cases hp
    | nil => rfl
  | succ n ih =>
    intro t p hp
    match p, hp with
    | [], hp => cases hp
    | [_], hp => simp only [List.length_cons, List.length_nil] at hp; omega
    | a :: b :: p, hp =>
      have hp' : p.length = 2 * n := by simp only [List.length_cons] at hp; omega
      cases t with
      | nil => show get nil _ = _; rw [get_nil, get_nil]
      | leaf x =>
        show get nil _ = get (leaf x) (b :: a :: swp p)
        rw [get_nil, get_leaf_cons]
      | node l r =>
        show get (mk (mk _ _) (mk _ _)) (a :: b :: p) = get (node l r) (b :: a :: swp p)
        cases a <;> cases b
        · rw [get_mk_f, get_mk_f]; exact ih hp'
        · rw [get_mk_f, get_mk_t]; exact ih hp'
        · rw [get_mk_t, get_mk_f]; exact ih hp'
        · rw [get_mk_t, get_mk_t]; exact ih hp'

theorem least_sound : ∀ {n : Nat} {t : Tr} {c : Nat}, least n t = some c →
    ∃ p, p.length = n ∧ get t p = some c := by
  intro n
  induction n with
  | zero => exact fun h => ⟨[], rfl, h⟩
  | succ n ih =>
    intro t c h
    rw [least] at h
    cases hl : least n t.lo with
    | none =>
      rw [hl] at h
      obtain ⟨p, h1, h2⟩ := ih h
      exact ⟨true :: p, congrArg (· + 1) h1, h2⟩
    | some a =>
      obtain ⟨p, h1, h2⟩ := ih hl
      cases hr : least n t.hi with
      | none =>
        rw [hl, hr] at h
        exact ⟨false :: p, congrArg (· + 1) h1, h2.trans h⟩
      | some b =>
        rw [hl, hr] at h
        obtain ⟨p', h1', h2'⟩ := ih hr
        have h' : min a b = c := Option.some.inj h
        by_cases hab : a ≤ b
        · rw [Nat.min_eq_left hab] at h'
          exact ⟨false :: p, congrArg (· + 1) h1, h2.trans (congrArg some h')⟩
        · rw [Nat.min_eq_right (Nat.le_of_not_le hab)] at h'
          exact ⟨true :: p', congrArg (· + 1) h1', h2'.trans (congrArg some h')⟩

theorem least_le : ∀ {n : Nat} {t : Tr} {p : List Bool} {c : Nat}, p.length = n →
    get t p = some c → LEv (least n t) c := by
  intro n
  induction n with
  | zero =>
    intro t p c hp h
    cases p with
    | cons _ _ => cases hp
    | nil => exact ⟨c, h, Nat.le_refl _⟩
  | succ n ih =>
    intro t p c hp h
    cases p with
    | nil => cases hp
    | cons b p =>
      have hp' : p.length = n := Nat.succ.inj hp
      rw [least]
      cases b with
      | false =>
        obtain ⟨a, h1, h2⟩ := ih (t := t.lo) hp' h
        rw [h1]
        cases least n t.hi with
        | none => exact ⟨a, rfl, h2⟩
        | some b => exact ⟨min a b, rfl, Nat.le_trans (Nat.min_le_left _ _) h2⟩
      | true =>
        obtain ⟨a, h1, h2⟩ := ih (t := t.hi) hp' h
        rw [h1]
        cases least n t.lo with
        | none => exact ⟨a, rfl, h2⟩
        | some b => exact ⟨min b a, rfl, Nat.le_trans (Nat.min_le_right _ _) h2⟩

/-! ### Raising all costs commutes with every operation -/

theorem lo_shift (c : Nat) (t : Tr) : (shift c t).lo = shift c t.lo := by cases t <;> rfl
theorem hi_shift (c : Nat) (t : Tr) : (shift c t).hi = shift c t.hi := by cases t <;> rfl
theorem mk_shift (c : Nat) (l r : Tr) : mk (shift c l) (shift c r) = shift c (mk l r) := by
  cases l <;> cases r <;> rfl

theorem shift_shift (a b : Nat) : ∀ t : Tr, shift a (shift b t) = shift b (shift a t)
  | nil => rfl
  | leaf n => congrArg leaf (Nat.add_right_comm n b a)
  | node l r => by
    show node _ _ = node _ _
    rw [shift_shift a b l, shift_shift a b r]

theorem shift_add (a b : Nat) : ∀ t : Tr, shift a (shift b t) = shift (b + a) t
  | nil => rfl
  | leaf n => congrArg leaf (Nat.add_assoc n b a)
  | node l r => by
    show node _ _ = node _ _
    rw [shift_add a b l, shift_add a b r]

theorem shift_zero : ∀ t : Tr, shift 0 t = t
  | nil => rfl
  | leaf _ => rfl
  | node l r => by show node _ _ = _; rw [shift_zero l, shift_zero r]

theorem merge_shift (c : Nat) : ∀ (n : Nat) (s t : Tr),
    merge n (shift c s) (shift c t) = shift c (merge n s t) := by
  intro n
  induction n with
  | zero =>
    intro s t
    cases s <;> cases t <;> first | rfl | skip
    exact congrArg leaf (Nat.add_min_add_right _ _ _)
  | succ n ih =>
    intro s t
    cases s <;> cases t <;> first | rfl | skip
    rw [merge_node, shift_node, shift_node, merge_node, ih, ih, mk_shift]

theorem having_shift (c : Nat) : ∀ (q : Nat) (t : Tr),
    having q (shift c t) = shift c (having q t) := by
  intro q
  induction q with
  | zero =>
    intro t
    show mk nil _ = shift c (mk nil _)
    rw [hi_shift, ← mk_shift]; rfl
  | succ q ih =>
    intro t
    cases t <;> first | rfl | skip
    rw [shift_node, having_node, having_node, ih, ih, mk_shift]

theorem insert_shift (c : Nat) : ∀ (q : Nat) (t : Tr),
    insert q (shift c t) = shift c (insert q t) := by
  intro q
  induction q with
  | zero =>
    intro t
    show mk nil _ = shift c (mk nil _)
    rw [lo_shift, ← mk_shift]; rfl
  | succ q ih =>
    intro t
    cases t <;> first | rfl | skip
    rw [shift_node, insert_node, insert_node, ih, ih, mk_shift]

theorem mk_shift_nil (c : Nat) (l : Tr) : mk (shift c l) nil = shift c (mk l nil) :=
  mk_shift c l nil

theorem exact_shift (c : Nat) : ∀ (n k : Nat) (t : Tr),
    exact n k (shift c t) = shift c (exact n k t) := by
  intro n
  induction n with
  | zero => intro k t; cases k <;> rfl
  | succ n ih =>
    intro k t
    cases t <;> cases k <;> first | rfl | skip
    · rw [shift_node, exact_node_zero, exact_node_zero, ih, mk_shift_nil]
    · rw [shift_node, exact_node, exact_node, ih, ih, mk_shift]

theorem room_shift (c : Nat) : ∀ (n k : Nat) (t : Tr),
    room n k (shift c t) = shift c (room n k t) := by
  intro n
  induction n with
  | zero => intro k t; cases k <;> rfl
  | succ n ih =>
    intro k t
    cases t <;> cases k <;> first | rfl | skip
    · rw [shift_node, room_node_zero, room_node_zero, ih, mk_shift_nil]
    · rw [shift_node, room_node, room_node, ih, ih, exact_shift, merge_shift, mk_shift]

theorem swap_shift (c : Nat) : ∀ (n : Nat) (t : Tr), swap n (shift c t) = shift c (swap n t) := by
  intro n
  induction n with
  | zero => intro t; rfl
  | succ n ih =>
    intro t
    cases t <;> first | rfl | skip
    rw [shift_node, swap_node, swap_node]
    simp only [lo_shift, hi_shift, ih, mk_shift]

theorem least_shift (c : Nat) : ∀ (n : Nat) (t : Tr),
    least n (shift c t) = (least n t).map (· + c) := by
  intro n
  induction n with
  | zero => intro t; cases t <;> rfl
  | succ n ih =>
    intro t
    rw [least, least, lo_shift, hi_shift, ih, ih]
    cases least n t.lo <;> cases least n t.hi <;> first | rfl | skip
    exact congrArg some (Nat.add_min_add_right _ _ _)

end Tr

theorem serve_shift (c K q : Nat) (t : Tr) : serve K q (t.shift c) = (serve K q t).shift c := by
  simp only [serve, Tr.having_shift, Tr.room_shift, Tr.insert_shift, Tr.shift_shift 1 c,
    Tr.merge_shift]

theorem step_shift (c K : Nat) (P : Profile) : step K (P.shift c) = (step K P).shift c := by
  simp only [step, Profile.shift, serve_shift, Tr.merge_shift, Tr.swap_shift]

theorem stepN_shift (c K : Nat) : ∀ (n : Nat) (P : Profile),
    stepN K n (P.shift c) = (stepN K n P).shift c
  | 0, _ => rfl
  | n + 1, P => by rw [stepN, step_shift, stepN_shift c K n]; rfl

theorem stepN_add (K : Nat) : ∀ (m n : Nat) (P : Profile),
    stepN K (m + n) P = stepN K n (stepN K m P)
  | 0, n, P => by rw [Nat.zero_add]; rfl
  | m + 1, n, P => by rw [Nat.succ_add]; exact stepN_add K m n (step K P)

theorem minZero_shift (c : Nat) (P : Profile) : minZero (P.shift c) = (minZero P).map (· + c) :=
  Tr.least_shift c 8 P.p00

theorem Profile.shift_add (a b : Nat) (P : Profile) :
    (P.shift b).shift a = P.shift (b + a) := by
  simp only [Profile.shift, Tr.shift_add]

theorem Profile.shift_zero (P : Profile) : P.shift 0 = P := by
  simp only [Profile.shift, Tr.shift_zero]

end W1
