import Parites

/-!
Section 2 of "Finite verification of the Proth–Gilbreath conjecture up to 10¹⁶".
The half-gap gₙ is b (n-3), and hₙ,ᵣ is cell b (r-1) (n-3).
The shared definitions and the parity identity are in Certificat and Parites.
-/
namespace FiniteVerification
open Sauts

/-- Starting with a binary value, we can pass every binary parent.
The last parent used has depth t-1. The parent at t is unrestricted. -/
theorem skip_binary (b : Nat → Nat) (k r t : Nat)
    (start : cell b r (k+1) ≤ 1) (le : r ≤ t) (valid : t ≤ k+1)
    (parents : ∀ j, r ≤ j → j < t → cell b j k ≤ 1) :
    cell b t (k+1) ≤ 1 := by
  induction t with
  | zero => simpa [show r = 0 by omega] using start
  | succ t ih =>
    by_cases endAtStart : r = t+1
    · exact endAtStart ▸ start
    have cur := ih (by omega) (by omega) (fun j h u => parents j h (by omega))
    rw [cell, ite_eq_left (by omega)]
    exact gap_le (parents t (by omega) (by omega)) cur

/-- Recover the value at the next stored parent and resume the ordinary
recurrence there. The parent itself may be nonbinary. -/
theorem resume_exact (b : Nat → Nat) (k r t : Nat) (bits : List Bool)
    (start : cell b r (k+1) ≤ 1) (le : r ≤ t) (valid : t ≤ k)
    (parents : ∀ j, r ≤ j → j < t → cell b j k ≤ 1)
    (digits : depth bits 1 = t) :
    let v := foldBits (fun i => b (k+1-i)) bits 1 0
    cell b t (k+1) = v ∧ cell b (t+1) (k+1) = gap (cell b t k) v := by
  have small := skip_binary b k r t start le (by omega) parents
  have recover := bit_witness b (k+1) bits (by omega)
  rw [digits, Nat.mod_eq_of_lt (by omega : cell b t (k+1) < 2)] at recover
  dsimp only
  refine ⟨recover.symm, ?_⟩
  rw [cell, ite_eq_left valid, recover]

/-- With no more nonbinary parents, the column bottom preserves the edge. -/
theorem finish_column (b : Nat → Nat) (k r : Nat)
    (start : cell b r (k+1) ≤ 1) (valid : r ≤ k+1)
    (parents : ∀ j, r ≤ j → j ≤ k → cell b j k ≤ 1)
    (previous : edge b (k+1) = 1) :
    edge b (k+2) = 1 := by
  have bottom := skip_binary b k r (k+1) start valid (by omega)
    (fun j h u => parents j h (by omega))
  rw [edge, previous]
  unfold gap
  split <;> omega

/-- Figure 1. The set bits of 265-1 are 3 and 8. The four inputs and
the binary run of parents can be checked separately from the prime list. -/
theorem figure_one (b : Nat → Nat) (k : Nat) (valid : 264 ≤ k)
    (start : cell b 258 (k+1) = 0)
    (parents : ∀ j, 258 ≤ j → j < 264 → cell b j k ≤ 1)
    (next : cell b 264 k = 3)
    (g0 : b (k+1) = 30) (g8 : b (k+1-8) = 12)
    (g256 : b (k+1-256) = 61) (g264 : b (k+1-264) = 6) :
    cell b 264 (k+1) = 1 ∧ cell b 265 (k+1) = 2 := by
  have h := resume_exact b k 258 264
    [false, false, false, true, false, false, false, false, true]
    (by omega) (by omega) valid parents (by decide)
  change cell b 264 (k+1) = ((b (k+1) % 2 + b (k+1-256) % 2) % 2 +
    (b (k+1-8) % 2 + b (k+1-264) % 2) % 2) % 2 ∧ _ at h
  rw [g0, g8, g256, g264] at h
  have one : cell b 264 (k+1) = 1 := h.1
  exact ⟨one, by rw [cell, ite_eq_left valid, next, one]; rfl⟩

end FiniteVerification

#print axioms FiniteVerification.skip_binary
#print axioms FiniteVerification.resume_exact
#print axioms FiniteVerification.finish_column
#print axioms FiniteVerification.figure_one
