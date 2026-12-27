/-
Attainment for the fan-out corollary: explicit grouped schedules.
-/
import WeightBypassPebbling.ForkModel

namespace W1.Fork.Aux

open W1.Fork

/-- There is a run from `(c, w)` to `(c', w')` with `n` loads that emits at least `O`. -/
def Seg (Q : FParams) (c : List Act) (w : Option Wt) (c' : List Act) (w' : Option Wt) (n : Nat)
    (O : List Nat) : Prop :=
  ∀ out, ∃ ms out', Exec Q ⟨c, w, out⟩ ms ⟨c', w', out'⟩ ∧ loads ms = n ∧
    ∀ x, x ∈ out ∨ x ∈ O → x ∈ out'

theorem exec_append {Q : FParams} {σ τ υ : FMem} {ms ms' : List FMove} (h : Exec Q σ ms τ)
    (h' : Exec Q τ ms' υ) : Exec Q σ (ms ++ ms') υ := by
  induction h with
  | nil _ => exact h'
  | cons he hf _ ih => exact .cons he hf (ih h')

theorem Seg.refl (Q : FParams) (c : List Act) (w : Option Wt) : Seg Q c w c w 0 [] := by
  intro out
  refine ⟨[], out, .nil _, rfl, fun x hx => ?_⟩
  cases hx with
  | inl h => exact h
  | inr h => exact absurd h List.not_mem_nil

theorem Seg.trans {Q : FParams} {c c' c'' : List Act} {w w' w'' : Option Wt} {n m k : Nat}
    {O O' P : List Nat} (h : Seg Q c w c' w' n O) (h' : Seg Q c' w' c'' w'' m O')
    (hk : n + m = k) (hP : ∀ x, x ∈ P → x ∈ O ∨ x ∈ O') : Seg Q c w c'' w'' k P := by
  intro out
  obtain ⟨ms, out1, h1, h2, h3⟩ := h out
  obtain ⟨ms', out2, h4, h5, h6⟩ := h' out1
  refine ⟨ms ++ ms', out2, exec_append h1 h4, ?_, fun x hx => ?_⟩
  · unfold loads at *
    rw [List.countP_append]; omega
  · cases hx with
    | inl hx => exact h6 x (Or.inl (h3 x (Or.inl hx)))
    | inr hx =>
      cases hP x hx with
      | inl h => exact h6 x (Or.inl (h3 x (Or.inr h)))
      | inr h => exact h6 x (Or.inr h)

/-- One move that does not emit. -/
theorem Seg.one {Q : FParams} {c c' : List Act} {w w' : Option Wt} {n : Nat} (m : FMove)
    (he : ∀ out, Enabled Q ⟨c, w, out⟩ m)
    (ha : ∀ out, FMem.apply Q ⟨c, w, out⟩ m = ⟨c', w', out⟩)
    (hc : c'.length ≤ Q.N) (hn : loads [m] = n) : Seg Q c w c' w' n [] := by
  intro out
  refine ⟨[m], out, .cons (he out) (by rw [ha]; exact hc) (by rw [ha]; exact .nil _), hn,
    fun x hx => ?_⟩
  cases hx with
  | inl h => exact h
  | inr h => exact absurd h List.not_mem_nil

theorem no_new {O : List Nat} : ∀ x : Nat, x ∈ ([] : List Nat) → x ∈ ([] : List Nat) ∨ x ∈ O :=
  fun _ h => Or.inl h

/-- Build the shared prefix on an empty chip. -/
theorem build {Q : FParams} (hN : 1 ≤ Q.N) (w : Option Wt) :
    ∃ w', Seg Q [] w [.pre Q.P] w' Q.P [] := by
  have h : ∀ k, k ≤ Q.P → ∃ w', Seg Q [] w [.pre k] w' k [] := by
    intro k
    induction k with
    | zero =>
      intro _
      exact ⟨w, Seg.one .input (fun _ => trivial) (fun _ => rfl) hN rfl⟩
    | succ k ih =>
      intro hk
      obtain ⟨w', h⟩ := ih (by omega)
      have h1 : Seg Q [.pre k] w' [.pre k] (some (.pre k)) 1 [] :=
        Seg.one (.load (.pre k)) (fun _ => trivial) (fun _ => rfl) hN rfl
      have h2 : Seg Q [.pre k] (some (.pre k)) [.pre (k + 1)] (some (.pre k)) 0 [] :=
        Seg.one (.stepPre k) (fun _ => ⟨by omega, List.mem_cons_self, rfl⟩)
          (fun _ => by simp only [FMem.apply, List.erase_cons_head]) hN rfl
      exact ⟨_, (h.trans h1 rfl no_new).trans h2 rfl no_new⟩
  exact h Q.P (Nat.le_refl _)

theorem erase_append_right' {a : Act} {l m : List Act} (h : a ∉ l) :
    (l ++ m).erase a = l ++ m.erase a := by
  induction l with
  | nil => rfl
  | cons b l ih =>
    have hb : b ≠ a := fun e => h (e ▸ List.mem_cons_self)
    rw [List.cons_append, List.erase_cons_tail (by simp only [beq_iff_eq]; exact hb),
      ih (fun hm => h (List.mem_cons_of_mem _ hm)), List.cons_append]

/-- Fork each branch of `bs` from a duplicate of the prefix. -/
theorem forks {Q : FParams} (bs : List Nat) (hbs : ∀ b, b ∈ bs → b < Q.B) (w : Option Wt) :
    ∀ done : List Nat, done.length + bs.length + 1 ≤ Q.N →
      Seg Q (done.map (fun b => .br b 0) ++ [.pre Q.P]) w
        ((bs.reverse ++ done).map (fun b => .br b 0) ++ [.pre Q.P]) w 0 [] := by
  induction bs with
  | nil => intro done _; exact Seg.refl _ _ _
  | cons b bs ih =>
    intro done hlen
    rw [List.length_cons] at hlen
    have hne : Act.pre Q.P ∉ done.map (fun b => Act.br b 0) := by
      intro h
      obtain ⟨_, _, h⟩ := List.mem_map.mp h
      cases h
    have hmem : Act.pre Q.P ∈ done.map (fun b => Act.br b 0) ++ [.pre Q.P] :=
      List.mem_append_right _ List.mem_cons_self
    have h1 : Seg Q (done.map (fun b => .br b 0) ++ [.pre Q.P]) w
        (.pre Q.P :: (done.map (fun b => .br b 0) ++ [.pre Q.P])) w 0 [] :=
      Seg.one (.dup (.pre Q.P)) (fun _ => hmem) (fun _ => rfl)
        (by simp only [List.length_cons, List.length_append, List.length_map, List.length_nil]; omega)
        rfl
    have h2 : Seg Q (.pre Q.P :: (done.map (fun b => .br b 0) ++ [.pre Q.P])) w
        ((b :: done).map (fun b => .br b 0) ++ [.pre Q.P]) w 0 [] :=
      Seg.one (.fork b) (fun _ => ⟨hbs b List.mem_cons_self, List.mem_cons_self⟩)
        (fun _ => by
          simp only [FMem.apply, List.erase_cons_head, List.map_cons, List.cons_append])
        (by simp only [List.length_cons, List.length_append, List.length_map, List.length_nil]; omega)
        rfl
    have h3 := ih (fun x hx => hbs x (List.mem_cons_of_mem _ hx)) (b :: done)
      (by rw [List.length_cons]; omega)
    rw [List.reverse_cons, List.append_assoc]
    exact (h1.trans h2 rfl no_new).trans h3 rfl no_new

/-- Advance every branch in `todo` by one suffix step. -/
theorem sweep {Q : FParams} {t : Nat} (ht : t < Q.T) (tail : List Act) (todo : List Nat)
    (hbs : ∀ b, b ∈ todo → b < Q.B) :
    ∀ done : List Nat, done.length + todo.length + tail.length ≤ Q.N →
      Seg Q (done.map (fun b => .br b (t + 1)) ++ (todo.map (fun b => .br b t) ++ tail))
        (some (.suf (t % Q.L)))
        ((todo.reverse ++ done).map (fun b => .br b (t + 1)) ++ tail) (some (.suf (t % Q.L))) 0 [] := by
  induction todo with
  | nil => intro done _; exact Seg.refl _ _ _
  | cons b todo ih =>
    intro done hlen
    rw [List.length_cons] at hlen
    have hne : Act.br b t ∉ done.map (fun b => Act.br b (t + 1)) := by
      intro h
      obtain ⟨_, _, h⟩ := List.mem_map.mp h
      injection h with _ h; omega
    have h1 : Seg Q (done.map (fun b => .br b (t + 1)) ++ ((b :: todo).map (fun b => .br b t) ++ tail))
        (some (.suf (t % Q.L)))
        ((b :: done).map (fun b => .br b (t + 1)) ++ (todo.map (fun b => .br b t) ++ tail))
        (some (.suf (t % Q.L))) 0 [] :=
      Seg.one (.stepSuf b t)
        (fun _ => ⟨hbs b List.mem_cons_self, ht,
          List.mem_append_right _ List.mem_cons_self, rfl⟩)
        (fun _ => by
          simp only [FMem.apply, List.map_cons, List.cons_append]
          rw [erase_append_right' hne, List.erase_cons_head])
        (by simp only [List.length_cons, List.length_append, List.length_map, List.map_cons]; omega)
        rfl
    have h3 := ih (fun x hx => hbs x (List.mem_cons_of_mem _ hx)) (b :: done)
      (by rw [List.length_cons]; omega)
    rw [List.reverse_cons, List.append_assoc]
    exact h1.trans h3 rfl no_new

/-- Run all branches in lockstep to the end, one load per step. -/
theorem lockstep {Q : FParams} (tail : List Act) (k : Nat) :
    ∀ t (bs : List Nat) (w : Option Wt), t + k = Q.T → (∀ b, b ∈ bs → b < Q.B) →
      bs.length + tail.length ≤ Q.N →
      ∃ (bs' : List Nat) (w' : Option Wt), (∀ b, b ∈ bs' ↔ b ∈ bs) ∧ bs'.length = bs.length ∧
        Seg Q (bs.map (fun b => .br b t) ++ tail) w (bs'.map (fun b => .br b Q.T) ++ tail) w' k [] := by
  induction k with
  | zero =>
    intro t bs w ht _ _
    have : t = Q.T := by omega
    subst this
    exact ⟨bs, w, fun _ => Iff.rfl, rfl, Seg.refl _ _ _⟩
  | succ k ih =>
    intro t bs w ht hbs hlen
    have h1 : Seg Q (bs.map (fun b => .br b t) ++ tail) w (bs.map (fun b => .br b t) ++ tail)
        (some (.suf (t % Q.L))) 1 [] :=
      Seg.one (.load (.suf (t % Q.L))) (fun _ => trivial) (fun _ => rfl)
        (by rw [List.length_append, List.length_map]; exact hlen) rfl
    have h2 := sweep (Q := Q) (t := t) (by omega) tail bs hbs []
      (by rw [List.length_nil]; omega)
    rw [List.append_nil, List.map_nil, List.nil_append] at h2
    obtain ⟨bs', w', h3, h4, h5⟩ := ih (t + 1) bs.reverse (some (.suf (t % Q.L))) (by omega)
      (fun b hb => hbs b (List.mem_reverse.mp hb)) (by rw [List.length_reverse]; exact hlen)
    refine ⟨bs', w', fun b => (h3 b).trans List.mem_reverse, by rw [h4, List.length_reverse], ?_⟩
    exact (h1.trans h2 rfl no_new).trans h5 (by omega) no_new

theorem emits {Q : FParams} (tail : List Act) (w : Option Wt) (bs : List Nat)
    (hlen : bs.length + tail.length ≤ Q.N) :
    Seg Q (bs.map (fun b => .br b Q.T) ++ tail) w tail w 0 bs := by
  induction bs with
  | nil => exact Seg.refl _ _ _
  | cons b bs ih =>
    rw [List.length_cons] at hlen
    intro out
    obtain ⟨ms, out', h1, h2, h3⟩ := ih (by omega) (b :: out)
    have ha : FMem.apply Q ⟨(b :: bs).map (fun b => .br b Q.T) ++ tail, w, out⟩ (.emit b)
        = ⟨bs.map (fun b => .br b Q.T) ++ tail, w, b :: out⟩ := by
      simp only [FMem.apply, List.map_cons, List.cons_append, List.erase_cons_head]
    refine ⟨.emit b :: ms, out', .cons (List.mem_append_left _ List.mem_cons_self) ?_ ?_, ?_,
      fun x hx => h3 x ?_⟩
    · rw [ha]
      show (bs.map (fun b => Act.br b Q.T) ++ tail).length ≤ Q.N
      rw [List.length_append, List.length_map]; omega
    · rw [ha]; exact h1
    · unfold loads at *
      rw [List.countP_cons_of_neg (by exact Bool.false_ne_true)]; exact h2
    · cases hx with
      | inl h => exact Or.inl (List.mem_cons_of_mem _ h)
      | inr h =>
        cases List.mem_cons.mp h with
        | inl h => rw [h]; exact Or.inl List.mem_cons_self
        | inr h => exact Or.inr h

/-- Lockstep from freshly forked branches, then emit them all. -/
theorem finish {Q : FParams} (tail : List Act) (w : Option Wt) (bs : List Nat)
    (hbs : ∀ b, b ∈ bs → b < Q.B) (hlen : bs.length + tail.length ≤ Q.N) :
    ∃ w', Seg Q (bs.map (fun b => .br b 0) ++ tail) w tail w' Q.T bs := by
  obtain ⟨bs', w', h1, h2, h3⟩ := lockstep tail Q.T 0 bs w (Nat.zero_add _) hbs hlen
  refine ⟨w', h3.trans (emits tail w' bs' (by omega)) rfl (fun x hx => Or.inr ((h1 x).mpr hx))⟩

theorem shortGroup {Q : FParams} (w : Option Wt) (bs : List Nat)
    (hbs : ∀ b, b ∈ bs → b < Q.B) (hlen : bs.length + 1 ≤ Q.N) :
    ∃ w', Seg Q [.pre Q.P] w [.pre Q.P] w' Q.T bs := by
  have h1 := forks bs hbs w [] (by rw [List.length_nil]; omega)
  rw [List.append_nil, List.map_nil, List.nil_append] at h1
  obtain ⟨w', h2⟩ := finish [.pre Q.P] w bs.reverse (fun b hb => hbs b (List.mem_reverse.mp hb))
    (by rw [List.length_reverse]; exact hlen)
  exact ⟨w', h1.trans h2 (Nat.zero_add _) (fun x hx => Or.inr (List.mem_reverse.mpr hx))⟩

theorem fullGroup {Q : FParams} (hN : 1 ≤ Q.N) (w : Option Wt) (bs : List Nat)
    (hbs : ∀ b, b ∈ bs → b < Q.B) (hlen : bs.length = Q.N) :
    ∃ w', Seg Q [.pre Q.P] w [] w' Q.T bs := by
  cases bs with
  | nil => exact absurd (show 0 = Q.N from hlen) (Nat.ne_of_lt hN)
  | cons a bs =>
    rw [List.length_cons] at hlen
    have hbs' : ∀ b, b ∈ bs → b < Q.B := fun x hx => hbs x (List.mem_cons_of_mem _ hx)
    have h1 := forks bs hbs' w [] (by rw [List.length_nil]; omega)
    rw [List.append_nil, List.map_nil, List.nil_append] at h1
    have hne : Act.pre Q.P ∉ bs.reverse.map (fun b => Act.br b 0) := by
      intro h
      obtain ⟨_, _, h⟩ := List.mem_map.mp h
      cases h
    have h2 : Seg Q (bs.reverse.map (fun b => .br b 0) ++ [.pre Q.P]) w
        ((a :: bs.reverse).map (fun b => .br b 0) ++ []) w 0 [] :=
      Seg.one (.fork a)
        (fun _ => ⟨hbs a List.mem_cons_self, List.mem_append_right _ List.mem_cons_self⟩)
        (fun _ => by
          simp only [FMem.apply, List.map_cons, List.append_nil]
          rw [erase_append_right' hne, List.erase_cons_head, List.append_nil])
        (by
          simp only [List.length_append, List.length_map, List.length_reverse, List.length_cons,
            List.length_nil]
          omega)
        rfl
    obtain ⟨w', h3⟩ := finish (Q := Q) [] w (a :: bs.reverse) (fun b hb => by
        cases List.mem_cons.mp hb with
        | inl h => rw [h]; exact hbs a List.mem_cons_self
        | inr h => exact hbs' b (List.mem_reverse.mp h))
      (by simp only [List.length_cons, List.length_reverse, List.length_nil]; omega)
    refine ⟨w', (h1.trans h2 rfl no_new).trans h3 (by omega) (fun x hx => Or.inr ?_)⟩
    cases List.mem_cons.mp hx with
    | inl h => rw [h]; exact List.mem_cons_self
    | inr h => exact List.mem_cons_of_mem _ (List.mem_reverse.mpr h)

theorem shorts {Q : FParams} (gs : List (List Nat))
    (h : ∀ g, g ∈ gs → g.length + 1 ≤ Q.N ∧ ∀ b, b ∈ g → b < Q.B) :
    ∀ w, ∃ w', Seg Q [.pre Q.P] w [.pre Q.P] w' (Q.T * gs.length) gs.flatten := by
  induction gs with
  | nil => intro w; exact ⟨w, Seg.refl _ _ _⟩
  | cons g gs ih =>
    intro w
    have hg := h g List.mem_cons_self
    obtain ⟨w1, h1⟩ := shortGroup w g hg.2 hg.1
    obtain ⟨w2, h2⟩ := ih (fun x hx => h x (List.mem_cons_of_mem _ hx)) w1
    refine ⟨w2, h1.trans h2 (by rw [List.length_cons, Nat.mul_succ, Nat.add_comm]) (fun x hx => ?_)⟩
    rw [List.flatten_cons] at hx
    exact List.mem_append.mp hx

theorem fulls {Q : FParams} (hN : 1 ≤ Q.N) (gs : List (List Nat))
    (h : ∀ g, g ∈ gs → g.length = Q.N ∧ ∀ b, b ∈ g → b < Q.B) (hne : gs ≠ []) :
    ∀ w, ∃ w', Seg Q [.pre Q.P] w [] w' (Q.T * gs.length + Q.P * (gs.length - 1)) gs.flatten := by
  induction gs with
  | nil => exact absurd rfl hne
  | cons g gs ih =>
    intro w
    have hg := h g List.mem_cons_self
    obtain ⟨w1, h1⟩ := fullGroup hN w g hg.2 hg.1
    cases gs with
    | nil =>
      refine ⟨w1, ?_⟩
      have hf : [g].flatten = g := by
        rw [List.flatten_cons, List.flatten_nil, List.append_nil]
      rw [hf, List.length_singleton, Nat.mul_one, Nat.sub_self, Nat.mul_zero, Nat.add_zero]
      exact h1
    | cons g' gs =>
      obtain ⟨w2, h2⟩ := build hN w1
      obtain ⟨w3, h3⟩ := ih (fun x hx => h x (List.mem_cons_of_mem _ hx)) (List.cons_ne_nil _ _) w2
      refine ⟨w3, (h1.trans h2 rfl (P := g) (fun x hx => Or.inl hx)).trans h3 ?_ (fun x hx => ?_)⟩
      · simp only [List.length_cons, Nat.add_sub_cancel, Nat.mul_succ]
        omega
      · rw [List.flatten_cons] at hx
        exact List.mem_append.mp hx

/-- Cut a list into `k` chunks of length at most `m`. -/
theorem chunks_le (m k : Nat) : ∀ l : List Nat, l.length ≤ k * m →
    ∃ gs : List (List Nat), gs.length = k ∧ gs.flatten = l ∧ ∀ g, g ∈ gs → g.length ≤ m := by
  induction k with
  | zero =>
    intro l hl
    rw [Nat.zero_mul] at hl
    have : l = [] := List.eq_nil_of_length_eq_zero (by omega)
    exact ⟨[], rfl, this.symm, fun g hg => absurd hg List.not_mem_nil⟩
  | succ k ih =>
    intro l hl
    rw [Nat.succ_mul] at hl
    obtain ⟨gs, h1, h2, h3⟩ := ih (l.drop m) (by rw [List.length_drop]; omega)
    refine ⟨l.take m :: gs, by rw [List.length_cons, h1],
      by rw [List.flatten_cons, h2, List.take_append_drop], fun g hg => ?_⟩
    cases List.mem_cons.mp hg with
    | inl h => rw [h]; exact List.length_take_le _ _
    | inr h => exact h3 g h

/-- Cut a list into `k` chunks of length exactly `m`. -/
theorem chunks_eq (m k : Nat) : ∀ l : List Nat, l.length = k * m →
    ∃ gs : List (List Nat), gs.length = k ∧ gs.flatten = l ∧ ∀ g, g ∈ gs → g.length = m := by
  induction k with
  | zero =>
    intro l hl
    rw [Nat.zero_mul] at hl
    have : l = [] := List.eq_nil_of_length_eq_zero hl
    exact ⟨[], rfl, this.symm, fun g hg => absurd hg List.not_mem_nil⟩
  | succ k ih =>
    intro l hl
    rw [Nat.succ_mul] at hl
    obtain ⟨gs, h1, h2, h3⟩ := ih (l.drop m) (by rw [List.length_drop]; omega)
    refine ⟨l.take m :: gs, by rw [List.length_cons, h1],
      by rw [List.flatten_cons, h2, List.take_append_drop], fun g hg => ?_⟩
    cases List.mem_cons.mp hg with
    | inl h => rw [h, List.length_take]; omega
    | inr h => exact h3 g h

theorem attain {Q : FParams} (hN : 1 ≤ Q.N) {q : Nat} (h1 : Q.B ≤ q * Q.N)
    : ∃ ms, Schedule Q ms ∧ loads ms = groupCost Q q := by
  have hqN : q * (Q.N - 1) + q = q * Q.N := by
    rw [← Nat.mul_succ]; congr 1; omega
  obtain ⟨F, hF⟩ : ∃ F, F = Q.B - q * (Q.N - 1) := ⟨_, rfl⟩
  have hFq : F ≤ q := by omega
  -- short groups cover the first `Q.B - F * Q.N` branches, full groups the rest
  have hsplit : ∃ S U : List (List Nat), S.length = q - F ∧ U.length = F ∧
      S.flatten ++ U.flatten = List.range Q.B ∧ (∀ g, g ∈ S → g.length + 1 ≤ Q.N) ∧
      (∀ g, g ∈ U → g.length = Q.N) := by
    have hFN : F * Q.N = F * (Q.N - 1) + F := by
      rw [← Nat.mul_succ]; congr 1; omega
    have hsub : (q - F) * (Q.N - 1) + F * (Q.N - 1) = q * (Q.N - 1) := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hFq]
    have hsize : F * Q.N ≤ Q.B ∧ Q.B - F * Q.N ≤ (q - F) * (Q.N - 1) := by
      cases Nat.lt_or_ge (q * (Q.N - 1)) Q.B with
      | inl h => constructor <;> omega
      | inr h =>
        have : F = 0 := by omega
        subst this
        rw [Nat.zero_mul, Nat.sub_zero, Nat.sub_zero]
        constructor <;> omega
    obtain ⟨S, s1, s2, s3⟩ := chunks_le (Q.N - 1) (q - F) ((List.range Q.B).take (Q.B - F * Q.N))
      (by rw [List.length_take, List.length_range]; omega)
    obtain ⟨U, u1, u2, u3⟩ := chunks_eq Q.N F ((List.range Q.B).drop (Q.B - F * Q.N))
      (by rw [List.length_drop, List.length_range]; omega)
    refine ⟨S, U, s1, u1, by rw [s2, u2, List.take_append_drop], fun g hg => ?_, u3⟩
    have := s3 g hg
    omega
  obtain ⟨S, U, hS, hU, hflat, hSg, hUg⟩ := hsplit
  have hlt : ∀ (L : List (List Nat)), (∀ x, x ∈ L.flatten → x ∈ List.range Q.B) →
      ∀ g, g ∈ L → ∀ b, b ∈ g → b < Q.B := fun L h g hg b hb =>
    List.mem_range.mp (h b (List.mem_flatten.mpr ⟨g, hg, hb⟩))
  have hSlt := hlt S (fun x hx => hflat ▸ List.mem_append_left _ hx)
  have hUlt := hlt U (fun x hx => hflat ▸ List.mem_append_right _ hx)
  have main : ∃ c w, Seg Q [] none c w (groupCost Q q) (List.range Q.B) := by
    obtain ⟨w0, hb⟩ := build hN none
    obtain ⟨w1, hs⟩ := shorts S (fun g hg => ⟨hSg g hg, hSlt g hg⟩) w0
    have h12 := hb.trans hs rfl (P := S.flatten) (fun x hx => Or.inr hx)
    have hcost : groupCost Q q = Q.T * q + Q.P * max 1 F := by
      unfold groupCost; rw [hF]
    have hTq : Q.T * S.length + Q.T * U.length = Q.T * q := by
      rw [← Nat.mul_add]; congr 1; omega
    by_cases hU0 : U = []
    · have hF0 : F = 0 := by rw [← hU, hU0, List.length_nil]
      refine ⟨[.pre Q.P], w1, fun out => ?_⟩
      have hr : List.range Q.B = S.flatten := by
        rw [← hflat, hU0, List.flatten_nil, List.append_nil]
      rw [hr]
      have hc : groupCost Q q = Q.P + Q.T * S.length := by
        rw [hcost, hF0, show max 1 0 = 1 from rfl, Nat.mul_one]
        rw [hU0, List.length_nil, Nat.mul_zero] at hTq
        omega
      rw [hc]
      exact h12 out
    · obtain ⟨w2, hu⟩ := fulls hN U (fun g hg => ⟨hUg g hg, hUlt g hg⟩) hU0 w1
      have hFpos : 0 < F := hU ▸ List.length_pos_iff.mpr hU0
      refine ⟨[], w2, h12.trans hu ?_ (fun x hx => ?_)⟩
      · have hPF : Q.P + Q.P * (F - 1) = Q.P * F := by
          rw [Nat.add_comm, ← Nat.mul_succ]; congr 1; omega
        rw [hcost, show max 1 F = F by omega, hU]
        rw [hU] at hTq
        omega
      · rw [← hflat] at hx
        exact List.mem_append.mp hx
  obtain ⟨c, w, h⟩ := main
  obtain ⟨ms, out, e1, e2, e3⟩ := h []
  exact ⟨ms, ⟨_, e1, fun b hb => e3 b (Or.inr (List.mem_range.mpr hb))⟩, e2⟩

end W1.Fork.Aux
