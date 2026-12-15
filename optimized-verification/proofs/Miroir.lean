import Certificat

namespace Sauts
theorem baseBound (b : Nat → Nat) (a s M : Nat) (h : ∀ k ≤ a+s, b k ≤ M) :
    Bound b a s 0 M := by
  have all (r : Nat) : ∀ k ≤ a+s, cell b r k ≤ M := by
    induction r with
    | zero => exact h
    | succ r ih =>
      intro k hk
      cases k with
      | zero => simp [cell]
      | succ k => simp only [cell]; split
                  · exact gap_le (ih k (by omega)) (ih (k+1) hk)
                  · omega
  intro j hj r _; exact all r (a+j) (by omega)

-- a is the last index of the half-gap block, not its length.
def revAt (b : Nat → Nat) (a : Nat) (i : Nat) := b (a-i)

theorem rev_row (b : Nat → Nat) (a r i : Nat) (hi : i+r ≤ a) :
    row (revAt b a) r i = row b r (a-(i+r)) := by
  induction r generalizing i with
  | zero => simp [row, revAt]
  | succ r ih =>
    simp only [row]
    rw [ih i (by omega), ih (i+1) (by omega)]
    rw [gap_symm, show a-(i+1+r) = a-(i+(r+1)) by omega,
        show a-(i+r) = a-(i+(r+1))+1 by omega]

theorem rev_apex (b : Nat → Nat) (a r : Nat) (hr : r ≤ a) :
    cell (revAt b a) r r = cell b r a := by
  have h := aligned (revAt b a) r 0
  rw [Nat.zero_add, rev_row b a r 0 (by omega), Nat.zero_add] at h
  have g := aligned b r (a-r)
  rw [show a-r+r = a by omega] at g
  exact h.trans g.symm

-- A reverse sweep needs only a local binary row at depth D, without
-- requiring the artificial left edge of the reversed primes to be one.
inductive Sweep (x : Nat → Nat) (D M : Nat) : Nat → (Nat → Nat) → Prop where
  | start {a : Nat} (binary : ∀ k ≤ a, cell x D k ≤ 1) :
      Sweep x D M a (fun _ => D)
  | restart {a : Nat} (apices : ∀ r, D ≤ r → r ≤ a → cell x r r ≤ 1)
      (input : Profile x a M (fun _ => D)) : Sweep x D M a (fun _ => D)
  | more {a s last : Nat} {A C : Nat → Nat}
      (earlier : Sweep x D M a A) (sched : Schedule x a s A C M 0 last)
      (cap : ∀ k ≤ a+s, x k ≤ M) :
      Sweep x D M (a+s) C

theorem sweep_sound {x D M a A} (h : Sweep x D M a A) :
    Profile x a M A ∧ ∀ r, D ≤ r → r ≤ a → cell x r r ≤ 1 := by
  induction h with
  | @start a binary =>
    refine ⟨native_profile binary, ?_⟩
    intro r hd hr
    have small : Profile x r 2 (fun _ => D) :=
      native_profile (fun k hk => binary k (by omega))
    exact small 1 (by omega) (by omega) r hd
  | restart apices input => exact ⟨input, apices⟩
  | @more a s last A C earlier sched cap ih =>
    have first := baseBound x a s M cap
    obtain ⟨plan, out⟩ := compose sched ih.1 first
    refine ⟨out, ?_⟩
    intro r hd hr
    by_cases old : r ≤ a
    · exact ih.2 r hd old
    · have next := plan_sound plan first (fun j hj => first j hj (a+j) (by omega)) (r-a) (by omega)
      rwa [show a+(r-a) = r by omega] at next

-- The two sweeps can have independent step sizes. Only this theorem
-- is needed to give the forward sweep a new constant profile.
theorem mirror_refresh {b D a M A} (h : Sweep (revAt b a) D M a A) (P : Nat) :
    Profile b a P (fun _ => D) := by
  intro K hk _ r hr
  by_cases inside : r ≤ a
  · rw [← rev_apex b a r inside]
    exact Nat.le_trans ((sweep_sound h).2 r hr inside) hk
  · have zero : cell b r a = 0 := by
      cases r with
      | zero => omega
      | succ r =>
        cases a with
        | zero => simp [cell]
        | succ a => simp [cell, show ¬r ≤ a by omega]
    omega

-- At depth r the left entry is the bottom of column r, and the
-- right entry lies in column a. The two orientations can use different caps.
theorem two_boundaries {b D a M A P C} (left : Sweep b D M a A)
    (right : Sweep (revAt b a) D P a C) :
    ∀ r, D ≤ r → r ≤ a → cell b r r ≤ 1 ∧ cell b r a ≤ 1 := by
  intro r hd hr
  refine ⟨(sweep_sound left).2 r hd hr, ?_⟩
  rw [← rev_apex b a r hr]
  exact (sweep_sound right).2 r hd hr

-- Two sweeps on the same block supply the two boundaries needed at the next scale.
theorem restart_pair {b D a M A P C} (left : Sweep b D M a A)
    (right : Sweep (revAt b a) D P a C) (Q : Nat) :
    Sweep b D Q a (fun _ => D) :=
  Sweep.restart (sweep_sound left).2 (mirror_refresh right Q)

-- A partial last jump uses the same witnesses. The smaller outgoing
-- cuts are irrelevant once the target has been reached.
theorem shorten {b a s A C M d last} (sched : Schedule b a s A C M d last)
    {u : Nat} (le : u ≤ s) (input : Profile b a M A) :
    ∃ l ≤ last, Plan b a u M d l := by
  induction sched with
  | done => exact ⟨_, Nat.le_refl _, Plan.done _⟩
  | @lower K d t last before previous inside outgoing odd rest ih =>
    have prior : ∀ r ≥ t, cell b r a ≤ K+1 :=
      fun r hr => input (K+1) (by omega) (by omega) r (by omega)
    obtain ⟨q, hq, tail⟩ := ih (fun k hk lt => input k hk (by omega))
    have weaken : ∀ {H v w l}, Plan b a u H v l → w ≤ v →
        ∃ l' ≤ l, Plan b a u H w l' := by
      intro H v w l z hw
      cases z with
      | done => exact ⟨w, hw, Plan.done _⟩
      | lower h room old hit lower =>
        exact ⟨_, Nat.le_refl _, Plan.lower (by omega) room old hit lower⟩
    obtain ⟨l', hl, z⟩ := weaken tail (show t+u ≤ t+s by omega)
    exact ⟨l', Nat.le_trans hl hq, Plan.lower previous (by omega) prior odd z⟩

-- A published record may raise the ceiling during the forward sweep.
-- Old bounds stay true. New levels start at depth zero.
theorem raise_for_jump {b D a M A} (h : Sweep b D M a A)
    (raw : ∀ k ≤ a, b k ≤ M) (P : Nat) :
    Profile b a P (fun K => if K < M then A K else 0) := by
  apply lift_profile (sweep_sound h).1
  intro r
  exact baseBound b a 0 M raw 0 (by omega) r (by omega)

theorem after_refresh {p b D a M A s P C last}
    (first : gap (p 0) (p 1) = 1) (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i)
    (forward : edge b (a+1) = 1) (back : Sweep (revAt b a) D M a A)
    (sched : Schedule b a s (fun _ => D) C P 0 last)
    (cap : ∀ k ≤ a+s, b k ≤ P) :
    Profile b (a+s) P C ∧ ∀ j ≤ s, row p ((a+1+j)+1) 0 = 1 :=
  certified_jump first half sched (mirror_refresh back P)
    (fun r => baseBound b a s P cap 0 (by omega) r (by omega))
    (fun j _ hj => cap (a+j) (by omega)) forward

#print axioms two_boundaries
#print axioms mirror_refresh
#print axioms restart_pair
#print axioms shorten
#print axioms raise_for_jump
#print axioms after_refresh
end Sauts
