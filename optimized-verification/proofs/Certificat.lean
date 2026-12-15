import Std

namespace Sauts

def gap (a b : Nat) := if a ≤ b then b-a else a-b

theorem gap_symm (a b : Nat) : gap a b = gap b a := by unfold gap; split <;> split <;> omega

theorem gap_le {a b K : Nat} (h : a ≤ K) (g : b ≤ K) : gap a b ≤ K := by
  unfold gap; split <;> omega

def row (f : Nat → Nat) : Nat → Nat → Nat
  | 0, i => f i
  | r+1, i => gap (row f r i) (row f r (i+1))

-- k=0 is the half-gap (5-3)/2, with right endpoint prime number 3.
-- Entries outside the finite triangle are set to zero.
def cell (b : Nat → Nat) : Nat → Nat → Nat
  | 0, k => b k
  | _+1, 0 => 0
  | r+1, k+1 => if r ≤ k then gap (cell b r k) (cell b r (k+1)) else 0

theorem aligned (b : Nat → Nat) (r i : Nat) : cell b r (i+r) = row b r i := by
  induction r generalizing i with
  | zero => rfl
  | succ r ih =>
    change cell b (r+1) ((i+r)+1) = _
    simp only [cell, show r ≤ i+r by omega, ite_true, row, ih i]
    rw [show i+r+1 = (i+1)+r by omega, ih (i+1)]

def Bound (b : Nat → Nat) (a s d K : Nat) : Prop :=
  ∀ j, j ≤ s → ∀ r, d ≤ r → cell b r (a+j) ≤ K

-- The initial bound need only cover the incoming column and the new half-gaps.
theorem columnBound (b : Nat → Nat) (a s M : Nat)
    (start : ∀ r, cell b r a ≤ M)
    (future : ∀ j, 0 < j → j ≤ s → b (a+j) ≤ M) :
    Bound b a s 0 M := by
  intro j hj
  induction j with
  | zero => exact fun r _ => start r
  | succ j ih =>
    intro r _
    induction r with
    | zero => exact future (j+1) (by omega) hj
    | succ r inner =>
      change (if r ≤ a+j then gap (cell b r (a+j)) (cell b r (a+j+1)) else 0) ≤ M
      split
      · exact gap_le (ih (by omega) r (by omega)) (inner (by omega))
      · omega

-- An interior value reaches the next column at the same depth or one row later.
-- From that point on both parents are strictly below K.
theorem propagate (b : Nat → Nat) (a s t K : Nat) (room : t ≤ a)
    (cap : Bound b a s t K)
    (old : ∀ r ≥ t, cell b r a < K)
    (hit : 0 < cell b t a) :
    ∀ j ≤ s, ∀ r ≥ t+j, cell b r (a+j) ≤ K-1 := by
  have path (j : Nat) (hj : j ≤ s) :
      ∃ u, t ≤ u ∧ u ≤ t+j ∧ 0 < cell b u (a+j) ∧
        ∀ r ≥ u, cell b r (a+j) < K := by
    induction j with
    | zero => exact ⟨t, by omega, by omega, by simpa using hit, by simpa using old⟩
    | succ j ih =>
      obtain ⟨u, htu, huj, pos, small⟩ := ih (by omega)
      have interior := small u (by omega)
      have cur := cap (j+1) hj u htu
      have relation : cell b (u+1) (a+(j+1)) =
          gap (cell b u (a+j)) (cell b u (a+(j+1))) := by
        change (if u ≤ a+j then _ else 0) = _
        simp [show u ≤ a+j by omega, Nat.add_assoc]
      have start : ∃ v, u ≤ v ∧ v ≤ u+1 ∧ 0 < cell b v (a+(j+1)) ∧
          cell b v (a+(j+1)) < K := by
        by_cases ok : 0 < cell b u (a+(j+1)) ∧ cell b u (a+(j+1)) < K
        · exact ⟨u, by omega, by omega, ok⟩
        · refine ⟨u+1, by omega, by omega, ?_⟩
          rw [relation]; unfold gap; split <;> omega
      obtain ⟨v, huv, hv, hp, hs⟩ := start
      refine ⟨v, by omega, by omega, hp, ?_⟩
      intro r hr
      obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hr
      clear hr
      induction d with
      | zero => exact hs
      | succ d ih =>
        have left := small (v+d) (by omega)
        change (if v+d ≤ a+j then gap _ _ else 0) < K
        split
        · change gap (cell b (v+d) (a+j)) (cell b (v+d) ((a+j)+1)) < K
          rw [Nat.add_assoc a j 1]
          exact Nat.lt_of_le_of_lt (gap_le (K := K-1) (by omega) (by omega)) (by omega)
        · omega
  intro j hj r hr
  obtain ⟨u, _, hu, _, stable⟩ := path j hj
  have := stable r (by omega)
  omega

-- The incoming profile supplies 'old'. Each node requires a positive entry in the incoming column.
inductive Plan (b : Nat → Nat) (a s : Nat) : Nat → Nat → Nat → Prop where
  | done (d : Nat) : Plan b a s 1 d d
  | lower {K d t last : Nat} (hd : d ≤ t) (room : t ≤ a)
      (old : ∀ r ≥ t, cell b r a ≤ K+1)
      (hit : 0 < cell b t a)
      (rest : Plan b a s (K+1) (t+s) last) : Plan b a s (K+2) d last

-- The last uniform cut can exceed a. In column a+j only the bottom at
-- offset a+j must be bounded. The moving bound t+j always reaches it.
theorem plan_sound {b a s M d last} (c : Plan b a s M d last)
    (cap : Bound b a s d M)
    (bottom : ∀ j ≤ s, cell b (a+j) (a+j) ≤ M) :
    ∀ j ≤ s, cell b (a+j) (a+j) ≤ 1 := by
  induction c with
  | done => exact bottom
  | @lower K d t last hd room old hit rest ih =>
    have moving := propagate b a s t (K+2) room
      (fun j hj r hr => cap j hj r (by omega))
      (fun r hr => Nat.lt_succ_of_le (old r hr)) hit
    exact ih (fun j hj r hr => moving j hj r (by omega))
             (fun j hj => moving j hj (a+j) (by omega))

def edge (b : Nat → Nat) : Nat → Nat
  | 0 => 1
  | k+1 => gap (edge b k) (2*cell b k k)

theorem accepted_edges {b a s M last} (c : Plan b a s M 0 last)
    (initial : Bound b a s 0 M)
    (incoming : edge b (a+1) = 1) :
    ∀ j ≤ s, edge b (a+1+j) = 1 := by
  have binary := plan_sound c initial (fun j hj => initial j hj (a+j) (by omega))
  intro j hj
  induction j with
  | zero => exact incoming
  | succ j ih =>
    have top := binary (j+1) hj
    rw [show a+(j+1) = a+1+j by omega] at top
    change gap (edge b (a+1+j)) (2*cell b (a+1+j) (a+1+j)) = 1
    rw [ih (by omega)]; unfold gap; split <;> omega

theorem twice_gap (u v : Nat) : gap (2*u) (2*v) = 2*gap u v := by
  unfold gap; split <;> split <;> omega

theorem true_edge (g b : Nat → Nat) (one : g 0 = 1) (hg : ∀ i, g (i+1) = 2*b i)
    (r : Nat) : row g r 0 = edge b r := by
  have interior (d i : Nat) : row g d (i+1) = 2*row b d i := by
    induction d generalizing i with
    | zero => exact hg i
    | succ d ih => simp only [row, ih i, ih (i+1), twice_gap]
  induction r with
  | zero => exact one
  | succ r ih =>
    change gap (row g r 0) (row g r 1) = gap (edge b r) (2*cell b r r)
    rw [ih, interior r 0, ← aligned b r 0, Nat.zero_add]

theorem row_first (p : Nat → Nat) (d i : Nat) :
    row p (d+1) i = row (fun j => gap (p j) (p (j+1))) d i := by
  induction d generalizing i with
  | zero => rfl
  | succ d ih => change gap _ _ = gap _ _; rw [ih i, ih (i+1)]

-- A counterexample at ANY of the crossed prime ranks contradicts admission.
-- Lemma 1. There are m half-gaps in the prefix ending at prime rank m+2.
theorem binary_iff (p b : Nat → Nat) (m : Nat)
    (first : gap (p 0) (p 1) = 1)
    (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i) :
    (∀ i ≤ m, row p (i+1) 0 = 1) ↔ (∀ k < m, cell b k k ≤ 1) := by
  have link (i : Nat) : row p (i+1) 0 = edge b i := by
    rw [row_first, true_edge _ b first half]
  simp only [link]
  constructor
  · intro ones k hk
    have next := ones (k+1) hk
    change gap (edge b k) (2*cell b k k) = 1 at next
    rw [ones k (by omega)] at next
    unfold gap at next
    split at next <;> omega
  · intro binary i hi
    induction i with
    | zero => rfl
    | succ i ih =>
      have bound := binary i hi
      change gap (edge b i) (2*cell b i i) = 1
      rw [ih (by omega)]
      unfold gap
      split <;> omega

theorem no_skipped_counterexample (p b : Nat → Nat) {a s M last : Nat}
    (first : gap (p 0) (p 1) = 1)
    (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i)
    (c : Plan b a s M 0 last) (initial : Bound b a s 0 M)
    (incoming : edge b (a+1) = 1) :
    ∀ j ≤ s, row p ((a+1+j)+1) 0 = 1 := by
  intro j hj
  rw [row_first, true_edge _ b first half]
  exact accepted_edges c initial incoming j hj

-- A and C are indexed by the remaining ceiling, rather than by the loss h.
-- This numerical witness chain can be checked from the input and output profiles.
inductive Schedule (b : Nat → Nat) (a s : Nat) (A C : Nat → Nat) :
    Nat → Nat → Nat → Prop where
  | done (d : Nat) : Schedule b a s A C 1 d d
  | lower {K d t last : Nat} (before : A (K+1) ≤ t) (previous : d ≤ t)
      (inside : t ≤ a) (outgoing : C (K+1) = t+s) (hit : 0 < cell b t a)
      (rest : Schedule b a s A C (K+1) (t+s) last) : Schedule b a s A C (K+2) d last

def Profile (b : Nat → Nat) (a M : Nat) (A : Nat → Nat) : Prop :=
  ∀ K, 1 ≤ K → K < M → ∀ r ≥ A K, cell b r a ≤ K

theorem native_profile {b a G M} (binary : ∀ k ≤ a, cell b G k ≤ 1) :
    Profile b a M (fun _ => G) := by
  have persist (t : Nat) : ∀ k ≤ a, cell b (G+t) k ≤ 1 := by
    induction t with
    | zero => exact binary
    | succ t ih =>
      intro k hk
      cases k with
      | zero => simp [cell]
      | succ k =>
        change (if G+t ≤ k then gap (cell b (G+t) k) (cell b (G+t) (k+1)) else 0) ≤ 1
        split
        · exact gap_le (ih k (by omega)) (ih (k+1) hk)
        · omega
  intro K pos _ r hr
  obtain ⟨t,rfl⟩ := Nat.exists_eq_add_of_le hr
  exact Nat.le_trans (persist t a (by omega)) pos

theorem compose {b a s A C M d last} (z : Schedule b a s A C M d last)
    (input : Profile b a M A) (start : Bound b a s d M) :
    Plan b a s M d last ∧ Profile b (a+s) M C := by
  induction z with
  | done =>
    exact ⟨Plan.done _, fun K pos small => by omega⟩
  | @lower K d t last hA hd inside hC hit rest ih =>
    have old : ∀ r ≥ t, cell b r a ≤ K+1 := fun r hr =>
      input (K+1) (by omega) (by omega) r (by omega)
    have moving := propagate b a s t (K+2) inside
      (fun j hj r hr => start j hj r (by omega))
      (fun r hr => Nat.lt_succ_of_le (old r hr)) hit
    have next : Bound b a s (t+s) (K+1) :=
      fun j hj r hr => moving j hj r (by omega)
    obtain ⟨plan, prof⟩ := ih (fun k hk lt => input k hk (by omega)) next
    refine ⟨Plan.lower hd inside old hit plan, ?_⟩
    intro k pos lt r hr
    by_cases eq : k = K+1
    · subst k; rw [hC] at hr; exact next s (by omega) r hr
    · exact prof k pos (by omega) r hr

theorem certified_jump {p b : Nat → Nat} {a s M last : Nat} {A C : Nat → Nat}
    (first : gap (p 0) (p 1) = 1) (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i)
    (z : Schedule b a s A C M 0 last) (input : Profile b a M A)
    (start : ∀ r, cell b r a ≤ M)
    (future : ∀ j, 0 < j → j ≤ s → b (a+j) ≤ M)
    (incoming : edge b (a+1) = 1) :
    Profile b (a+s) M C ∧ ∀ j ≤ s, row p ((a+1+j)+1) 0 = 1 := by
  have initial := columnBound b a s M start future
  obtain ⟨c, output⟩ := compose z input initial
  exact ⟨output, no_skipped_counterexample p b first half c initial incoming⟩

theorem lift_profile {b a M N A} (input : Profile b a M A)
    (base : ∀ r, cell b r a ≤ M) :
    Profile b a N (fun K => if K < M then A K else 0) := by
  intro k pos lt r hr
  by_cases h : k < M
  · exact input k pos h r (by simpa [h] using hr)
  · have := base r; omega

-- Executable reference for the exact fallback; it selects the first failing order.
def scan (p : Nat → Nat) : Nat → Option (Nat × Nat)
  | 0 => none
  | k+1 => match scan p k with
    | some w => some w
    | none => if row p (k+1) 0 = 1 then none else some (k+1, row p (k+1) 0)

theorem scan_spec (p : Nat → Nat) (k : Nat) :
    match scan p k with
    | none => ∀ j, 0 < j → j ≤ k → row p j 0 = 1
    | some (j,v) => 0 < j ∧ j ≤ k ∧ v = row p j 0 ∧ v ≠ 1 ∧
        ∀ i, 0 < i → i < j → row p i 0 = 1 := by
  induction k with
  | zero => intro j hj hk; omega
  | succ k ih =>
    cases h : scan p k with
    | none =>
      rw [h] at ih
      by_cases ok : row p (k+1) 0 = 1
      · simp only [scan, h, ok, ite_true]
        intro j hj hk
        by_cases eq : j = k+1
        · simpa [eq] using ok
        · exact ih j hj (by omega)
      · simp only [scan, h, ok, ite_false]
        exact ⟨by omega, by omega, by trivial, by simpa using ok, fun i hi lt => ih i hi (by omega)⟩
    | some w =>
      obtain ⟨j,v⟩ := w
      rw [h] at ih
      simp only [scan, h]
      exact ⟨ih.1, Nat.le.step ih.2.1, ih.2.2⟩

-- The in-place inner loop in exact.cpp reads the previous right diagonal.
def push (previous : Nat → Nat) (x : Nat) : Nat → Nat
  | 0 => x
  | r+1 => gap (previous r) (push previous x r)

def diagonal (p : Nat → Nat) : Nat → Nat → Nat
  | 0 => fun _ => p 0
  | n+1 => push (diagonal p n) (p (n+1))

theorem diagonal_correct (p : Nat → Nat) (n r : Nat) (valid : r ≤ n) :
    diagonal p n r = row p r (n-r) := by
  induction n generalizing r with
  | zero =>
    have eq : r = 0 := by omega
    subst r; rfl
  | succ n ih =>
    induction r with
    | zero => rfl
    | succ r ir =>
      change gap (diagonal p n r) (diagonal p (n+1) r) = gap _ _
      rw [ih r (by omega), ir (by omega)]
      have h1 : (n+1)-(r+1) = n-r := by omega
      have h2 : (n+1)-r = n-r+1 := by omega
      rw [h1, h2]

def scanDiagonal (p : Nat → Nat) : Nat → Option (Nat × Nat)
  | 0 => none
  | n+1 => match scanDiagonal p n with
    | some w => some w
    | none => let e := diagonal p (n+1) (n+1)
              if e = 1 then none else some (n+1,e)

theorem exact_implementation (p : Nat → Nat) (n : Nat) : scanDiagonal p n = scan p n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [scanDiagonal, scan, ih, diagonal_correct p (n+1) (n+1) (by omega), Nat.sub_self]

theorem detects_failure (p : Nat → Nat) (n i : Nat) (pos : 0 < i) (le : i ≤ n)
    (bad : row p i 0 ≠ 1) :
    ∃ j v, scanDiagonal p n = some (j,v) ∧ 0 < j ∧ j ≤ i ∧
      v = row p j 0 ∧ v ≠ 1 ∧ ∀ k, 0 < k → k < j → row p k 0 = 1 := by
  rw [exact_implementation]
  have spec := scan_spec p n
  cases h : scan p n with
  | none => rw [h] at spec; exact False.elim (bad (spec i pos le))
  | some w =>
    obtain ⟨j,v⟩ := w
    rw [h] at spec
    obtain ⟨hj, _, value, fails, early⟩ := spec
    have loc : j ≤ i := by
      by_cases ahead : i < j
      · exact False.elim (bad (early i pos ahead))
      · omega
    exact ⟨j,v,rfl,hj,loc,value,fails,early⟩

#print axioms binary_iff
#print axioms propagate
#print axioms detects_failure
#print axioms exact_implementation
#print axioms certified_jump
#print axioms lift_profile
#print axioms no_skipped_counterexample
#print axioms scan_spec
end Sauts
