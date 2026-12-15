import Parites

namespace Sauts

-- Anchors are indices in the actual increasing sequence. A workers' junction
-- is a common endpoint, including when two adjacent endpoints coincide.
inductive PrimeChain (p : Nat → Nat) (G : Nat) : Nat → Nat → Prop where
  | start (u : Nat) : PrimeChain p G u u
  | append {u v w : Nat} (prior : PrimeChain p G u v)
      (ordered : v ≤ w) (small : p w - p v ≤ G) : PrimeChain p G u w

theorem chain_bounds_gaps {p : Nat → Nat} {G u w : Nat}
    (ordered : ∀ i j, i ≤ j → p i ≤ p j) (chain : PrimeChain p G u w) :
    ∀ k, u ≤ k → k < w → p (k+1) - p k ≤ G := by
  induction chain with
  | start => omega
  | @append v w prior hv small ih =>
    intro k hleft hright
    by_cases h : k < v
    · exact ih k hleft h
    · have a := ordered v k (by omega)
      have b := ordered (k+1) w (by omega)
      omega

-- Below the native cut, the cone of a cell uses at most D half-gaps.
theorem cone_ceiling {b : Nat → Nat} {r k M : Nat}
    (raw : ∀ i ≤ k, k ≤ i+r → b i ≤ M) : cell b r k ≤ M := by
  induction r generalizing k with
  | zero => exact raw k (by omega) (by omega)
  | succ r ih =>
    cases k with
    | zero => simp [cell]
    | succ k =>
      simp only [cell]
      split
      · apply gap_le
        · apply ih; intro i hi near; exact raw i (by omega) (by omega)
        · apply ih; intro i hi near; exact raw i hi (by omega)
      · omega

theorem seed_ceiling {b : Nat → Nat} {a D M : Nat}
    (positive : 1 ≤ M) (binary : ∀ k ≤ a, cell b D k ≤ 1)
    (suffix : ∀ i ≤ a, a < i+D → b i ≤ M) : ∀ r, cell b r a ≤ M := by
  intro r
  by_cases h : r < D
  · apply cone_ceiling; intro i hi near; exact suffix i hi (by omega)
  · have bound := native_profile (M := 2) binary 1 (by omega) (by omega) r (show D ≤ r by omega)
    omega

-- A whole incoming column and the new raw gaps bound every cell of the strip.
theorem strip_ceiling {b : Nat → Nat} {a s M : Nat}
    (old : ∀ r, cell b r a ≤ M) (fresh : ∀ j < s, b (a+j+1) ≤ M) :
    Bound b a s 0 M := by
  intro j hj r _
  induction r generalizing j with
  | zero =>
    cases j with
    | zero => exact old 0
    | succ j => exact fresh j (by omega)
  | succ r ih =>
    cases j with
    | zero => exact old (r+1)
    | succ j =>
      change (if r ≤ a+j then gap (cell b r (a+j)) (cell b r (a+j+1)) else 0) ≤ M
      split
      · exact gap_le (ih j (by omega) (by omega)) (ih (j+1) hj (by omega))
      · omega

theorem checked_local_jump (p b : Nat → Nat) {a s last : Nat} {A C : Nat → Nat}
    (first : gap (p 0) (p 1) = 1) (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i)
    (bits : List (List Bool)) (ok : checkCuts b a s A C last 0 bits = true)
    (input : Profile b a (bits.length+1) A) (old : ∀ r, cell b r a ≤ bits.length+1)
    (fresh : ∀ j < s, b (a+j+1) ≤ bits.length+1)
    (incoming : edge b (a+1) = 1) :
    Profile b (a+s) (bits.length+1) C ∧
    (∀ r, cell b r (a+s) ≤ bits.length+1) ∧
    ∀ j ≤ s, row p ((a+1+j)+1) 0 = 1 := by
  have cap := strip_ceiling old fresh
  have future : ∀ j, 0 < j → j ≤ s → b (a+j) ≤ bits.length+1 := by
    intro j hj hs
    cases j with
    | zero => omega
    | succ j => exact fresh j (by omega)
  obtain ⟨prof, edges⟩ := checked_jump p b first half bits ok input old future incoming
  exact ⟨prof, fun r => cap s (by omega) r (by omega), edges⟩

#print axioms chain_bounds_gaps
#print axioms checked_local_jump
#print axioms seed_ceiling
end Sauts
