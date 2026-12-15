import Certificat
namespace Sauts

theorem row_add (f : Nat → Nat) (a d i : Nat) :
    row f (a+d) i = row (row f a) d i := by
  induction d generalizing i with
  | zero => rfl
  | succ d ih => change gap (row f (a+d) i) (row f (a+d) (i+1)) = _; rw [ih i, ih (i+1)]; rfl

theorem dyadic (f : Nat → Nat) (h i : Nat) :
    row f (2^h) i % 2 = (f i + f (i+2^h)) % 2 := by
  induction h generalizing f i with
  | zero => change gap (f i) (f (i+1)) % 2 = (f i + f (i+1)) % 2
            unfold gap; split <;> omega
  | succ h ih =>
    rw [show 2^(h+1) = 2^h+2^h by rw [Nat.pow_succ]; omega, row_add, ih]
    have left := ih f i
    have right := ih f (i+2^h)
    rw [← Nat.add_assoc]
    omega

-- Anchor reuse in right-endpoint coordinates (paper, Section 5).
theorem anchor_xor (b : Nat → Nat) (a r h : Nat) (valid : r ≤ a) :
    cell b (r+2^h) (a+2^h) % 2 =
      (cell b r a + cell b r (a+2^h)) % 2 := by
  obtain ⟨i,rfl⟩ := Nat.exists_eq_add_of_le valid
  rw [Nat.add_comm r i, Nat.add_assoc, aligned, row_add, dyadic, aligned]
  rw [show i + (r + 2^h) = i + 2^h + r by omega, aligned]

-- A Boolean digit list, least significant digit first. Each set bit
-- selects both offsets, so expansion enumerates the submasks exactly.
def depth : List Bool → Nat → Nat
  | [], _ => 0
  | bit :: more, s => (if bit then s else 0) + depth more (s+s)

def foldBits (f : Nat → Nat) : List Bool → Nat → Nat → Nat
  | [], _, i => f i % 2
  | bit :: more, s, i =>
      if bit then (foldBits f more (s+s) i + foldBits f more (s+s) (i+s)) % 2
      else foldBits f more (s+s) i

theorem submasks (f : Nat → Nat) (bits : List Bool) (h i : Nat) :
    foldBits f bits (2^h) i = row f (depth bits (2^h)) i % 2 := by
  induction bits generalizing h i with
  | nil => rfl
  | cons bit more ih =>
    have dbl : 2^h+2^h = 2^(h+1) := by rw [Nat.pow_succ]; omega
    cases bit with
    | false => simpa [depth, foldBits, dbl] using ih (h+1) i
    | true =>
      simp only [foldBits, depth, ite_true, dbl]
      rw [ih (h+1) i, ih (h+1) (i+2^h)]
      rw [Nat.add_comm (2^h) (depth more _), row_add, dyadic]
      omega

theorem reversed_window (b : Nat → Nat) (k r i : Nat) (valid : r+i ≤ k) :
    row (fun v => b (k-v)) r i = cell b r (k-i) := by
  induction r generalizing i with
  | zero => rfl
  | succ r ih =>
    change gap _ _ = _
    have eq : k-i = (k-(i+1))+1 := by omega
    rw [ih i (by omega), ih (i+1) (by omega), eq, cell]
    simp only [show r ≤ k-(i+1) by omega, ite_true]
    exact gap_symm _ _

theorem bit_witness (b : Nat → Nat) (k : Nat) (bits : List Bool)
    (valid : depth bits 1 ≤ k) :
    foldBits (fun v => b (k-v)) bits 1 0 = cell b (depth bits 1) k % 2 := by
  rw [show 1 = 2^(0:Nat) by decide, submasks, reversed_window _ _ _ _ (by simpa using valid)]
  simp

-- Each list entry gives the digits of a witness offset. This checker
-- permits the final outgoing cut to extend past the incoming bottom.
def checkCuts (b : Nat → Nat) (a s : Nat) (A C : Nat → Nat) (last : Nat) :
    Nat → List (List Bool) → Bool
  | d, [] => decide (d = last)
  | d, bits :: rest =>
    let t := depth bits 1
    let k := rest.length + 1
    decide (A k ≤ t ∧ d ≤ t ∧ t ≤ a ∧ C k = t+s ∧
            foldBits (fun v => b (a-v)) bits 1 0 = 1) &&
      checkCuts b a s A C last (t+s) rest

theorem checkCuts_sound {b a s A C last d bits}
    (ok : checkCuts b a s A C last d bits = true) :
    Schedule b a s A C (bits.length+1) d last := by
  induction bits generalizing d with
  | nil =>
    simp only [checkCuts, decide_eq_true_eq] at ok
    subst last; exact Schedule.done d
  | cons word rest ih =>
    simp only [checkCuts, Bool.and_eq_true, decide_eq_true_eq] at ok
    obtain ⟨⟨ha,hd,room,hc,parity⟩,tail⟩ := ok
    rw [bit_witness _ _ _ (by omega)] at parity
    exact Schedule.lower ha hd room hc (by omega) (ih tail)

theorem checked_jump (p b : Nat → Nat) {a s last : Nat} {A C : Nat → Nat}
    (first : gap (p 0) (p 1) = 1) (half : ∀ i, gap (p (i+1)) (p (i+2)) = 2*b i)
    (bits : List (List Bool)) (ok : checkCuts b a s A C last 0 bits = true)
    (input : Profile b a (bits.length+1) A)
    (start : ∀ r, cell b r a ≤ bits.length+1)
    (future : ∀ j, 0 < j → j ≤ s → b (a+j) ≤ bits.length+1)
    (incoming : edge b (a+1) = 1) :
    Profile b (a+s) (bits.length+1) C ∧ ∀ j ≤ s, row p ((a+1+j)+1) 0 = 1 :=
  certified_jump first half (checkCuts_sound ok) input start future incoming

theorem normalized_gap (x y : Nat) (oddx : x % 2 = 1) (oddy : y % 2 = 1) :
    gap x y = 2 * (gap x y / 2) := by unfold gap; split <;> omega

def Reads : List Bool → Nat → Nat → Nat → Prop
  | [], _, i, x => x = i
  | false :: bs, s, i, x => Reads bs (s+s) i x
  | true :: bs, s, i, x => Reads bs (s+s) i x ∨ Reads bs (s+s) (i+s) x

theorem fold_local (f g : Nat → Nat) (bits : List Bool) (s i : Nat)
    (agree : ∀ x, Reads bits s i x → f x % 2 = g x % 2) :
    foldBits f bits s i = foldBits g bits s i := by
  induction bits generalizing s i with
  | nil => exact agree i rfl
  | cons bit bs ih =>
    cases bit with
    | false => exact ih (s+s) i agree
    | true =>
      simp only [foldBits, ite_true]
      rw [ih (s+s) i (fun x h => agree x (Or.inl h)),
          ih (s+s) (i+s) (fun x h => agree x (Or.inr h))]

theorem cuts_local (b e : Nat → Nat) (a s : Nat) (A C : Nat → Nat) (last d : Nat)
    (words : List (List Bool))
    (agree : ∀ w ∈ words, ∀ v, Reads w 1 0 v → b (a-v) % 2 = e (a-v) % 2) :
    checkCuts b a s A C last d words = checkCuts e a s A C last d words := by
  induction words generalizing d with
  | nil => rfl
  | cons w ws ih =>
    have cur := fold_local (fun v => b (a-v)) (fun v => e (a-v)) w 1 0 (agree w (by simp))
    simp only [checkCuts, cur]
    rw [ih _ (fun u hu => agree u (by simp [hu]))]

#print axioms anchor_xor
#print axioms cuts_local
#print axioms checked_jump
#print axioms bit_witness
end Sauts
