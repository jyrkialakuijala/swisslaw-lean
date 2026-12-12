import SwissLaw.ERV.Capital
import SwissLaw.ERV.Software

/-!
# Software and the capital ratios — ERV Art. 32, 42, Anhang 3 Ziff. 6.6

ROADMAP 21. `SwissLaw.ERV.Software` computes, asset by asset, what a bank
deducts from CET1 for capitalised software and what it risk-weights instead
(from 2029, for systemically important banks). This module carries the result
into `SwissLaw.ERV.Capital`: CET1 after the deduction, and the risk-weighted
positions with the software that is weighted at 100 %. It proves that the rule
of 2029 can never make a bank fail a minimum it met under the full deduction.

The capital and exposure given are those *before* any deduction for software
and without software in the risk-weighted positions.

Reading adopted [LROV-FINMA Art. 5 Bst. a]: the Gesamtengagement is left unchanged. LROV-FINMA Art. 5 Bst.
a lets a bank leave core-capital deductions out of it; whether a bank does so
is an input to `ERV.LeverageExposure`, not decided here.
-/

namespace SwissLaw.ERV.SoftwareCapital

open SwissLaw.ERV Software

/-- A software asset with its prudential period. -/
abbrev Holding := Asset × Nat

def deducted (systemic : Bool) (hs : List Holding) : CHF :=
  (hs.map fun h => deductionFor systemic h.1 h.2).foldl (· + ·) 0

def weightedAll (systemic : Bool) (hs : List Holding) : CHF :=
  (hs.map fun h => weightedFor systemic h.1 h.2).foldl (· + ·) 0

/-- **Art. 32 Abs. 1 Bst. c and Abs. 2bis ERV.** CET1 after the deduction. -/
def capital (systemic : Bool) (c : Capital) (hs : List Holding) : Capital :=
  { c with cet1 := c.cet1 - deducted systemic hs }

/-- **Anhang 3 Ziff. 6.6 ERV.** The software not deducted is weighted at 100 %. -/
def exposure (systemic : Bool) (e : Exposure) (hs : List Holding) : Exposure :=
  { e with rwa := e.rwa + weightedAll systemic hs }

private theorem foldl_add_start (l : List Nat) (a : Nat) :
    l.foldl (· + ·) a = a + l.foldl (· + ·) 0 := by
  induction l generalizing a with
  | nil => simp
  | cons x xs ih => simp only [List.foldl]; rw [ih (a + x), ih (0 + x)]; omega

/-- Over a whole holding: the full deduction is the deduction of 2029 plus what is
weighted instead. -/
theorem deducted_split (hs : List Holding) (h : ∀ x ∈ hs, x.1.accounting ≤ x.1.cost) :
    deducted false hs = deducted true hs + weightedAll true hs := by
  induction hs with
  | nil => simp [deducted, weightedAll]
  | cons x xs ih =>
    simp only [deducted, weightedAll, List.map, List.foldl, Nat.zero_add] at *
    rw [foldl_add_start _ (deductionFor false x.1 x.2), foldl_add_start _ (deductionFor true x.1 x.2),
      foldl_add_start _ (weightedFor true x.1 x.2)]
    have hx := relief_eq_weighted x.1 x.2 (h x (by simp))
    have hle : deductionFor true x.1 x.2 ≤ deductionFor false x.1 x.2 := by
      simp only [deductionFor, Bool.false_eq_true, ↓reduceIte]
      exact deduction_le_book _ _ (h x (by simp))
    have := ih (fun y hy => h y (by simp [hy]))
    omega

/-- Adding the same amount to capital and to the positions keeps any rate of at
most 100 %. -/
theorem atLeastRate_add (p w g : Nat) (r : BasisPoints) (hr : r ≤ 10000)
    (h : atLeastRate p w r) : atLeastRate (p + g) (w + g) r := by
  unfold atLeastRate at *
  have : r * g ≤ 10000 * g := Nat.mul_le_mul_right _ hr
  rw [Nat.mul_add, Nat.mul_add]; omega

theorem weightedAll_false (hs : List Holding) : weightedAll false hs = 0 := by
  unfold weightedAll
  induction hs with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.map, List.foldl, weightedFor, Bool.false_eq_true, ↓reduceIte, Nat.add_zero]
    exact ih

/-- **The rule of 2029 never makes a bank fail a minimum it met under the full
deduction**, provided that CET1 covered the full deduction. -/
theorem minimum_kept (c : Capital) (e : Exposure) (hs : List Holding)
    (h : ∀ x ∈ hs, x.1.accounting ≤ x.1.cost) (hc : deducted false hs ≤ c.cet1)
    (old : meetsMinimum (capital false c hs) (exposure false e hs)) :
    meetsMinimum (capital true c hs) (exposure true e hs) := by
  have hsplit := deducted_split hs h
  obtain ⟨l, t, ce, t1⟩ := old
  simp only [capital, exposure, Capital.tier1, Capital.total, weightedAll_false, Nat.add_zero]
    at l t ce t1 ⊢
  rw [hsplit] at l t ce t1 hc
  generalize deducted true hs = d at *
  generalize weightedAll true hs = g at *
  refine ⟨?_, ?_, ?_, ?_⟩
  · show atLeastRate (c.cet1 - d + c.at1) e.leverageExposure 300
    unfold atLeastRate at *
    have := Nat.mul_le_mul_left 10000 (show c.cet1 - (d + g) + c.at1 ≤ c.cet1 - d + c.at1 by omega)
    omega
  · show atLeastRate (c.cet1 - d + c.at1 + c.t2) (e.rwa + g) 800
    have := atLeastRate_add _ _ g _ (by decide) t
    rwa [show c.cet1 - (d + g) + c.at1 + c.t2 + g = c.cet1 - d + c.at1 + c.t2 by omega] at this
  · show atLeastRate (c.cet1 - d) (e.rwa + g) 450
    have := atLeastRate_add _ _ g _ (by decide) ce
    rwa [show c.cet1 - (d + g) + g = c.cet1 - d by omega] at this
  · show atLeastRate (c.cet1 - d + c.at1) (e.rwa + g) 600
    have := atLeastRate_add _ _ g _ (by decide) t1
    rwa [show c.cet1 - (d + g) + c.at1 + g = c.cet1 - d + c.at1 by omega] at this

/-! ## The deduction and the ratios agree (ROADMAP 175) -/

/-- The software's book value over a whole holding. -/
def bookAll (hs : List Holding) : CHF := (hs.map fun h => bookValue h.1).foldl (· + ·) 0

theorem deducted_false (hs : List Holding) : deducted false hs = bookAll hs := by
  unfold deducted bookAll
  induction hs with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.map, List.foldl, deductionFor, Bool.false_eq_true, ↓reduceIte, Nat.zero_add]

/-- **Each franc of software is counted once**: under either rule, what is deducted from CET1 and
what is risk-weighted add up to the book value, never more, never less. -/
theorem counted_once (systemic : Bool) (hs : List Holding) (h : ∀ x ∈ hs, x.1.accounting ≤ x.1.cost) :
    deducted systemic hs + weightedAll systemic hs = bookAll hs := by
  cases systemic
  · rw [weightedAll_false, deducted_false]; rfl
  · rw [← deducted_false, deducted_split hs h]

/-- **Any CET1 ratio of at most 100 % that a bank meets under the full deduction it meets under
the rule of 2029** (Art. 32 Abs. 2bis with Anhang 3 Ziff. 6.6): not only the minimum of
Art. 42c, but every buffer and every target stated as a share of the risk-weighted positions.
Moving a franc from the deduction to the risk-weighted positions adds the same franc to the
numerator and the denominator. -/
theorem cet1_rate_kept (c : Capital) (e : Exposure) (hs : List Holding) (r : BasisPoints)
    (hr : r ≤ 10000) (h : ∀ x ∈ hs, x.1.accounting ≤ x.1.cost) (hc : deducted false hs ≤ c.cet1)
    (old : atLeastRate (capital false c hs).cet1 (exposure false e hs).rwa r) :
    atLeastRate (capital true c hs).cet1 (exposure true e hs).rwa r := by
  have hsplit := deducted_split hs h
  simp only [capital, exposure, weightedAll_false, Nat.add_zero] at old ⊢
  rw [hsplit] at old hc
  have := atLeastRate_add _ _ (weightedAll true hs) r hr old
  rwa [show c.cet1 - (deducted true hs + weightedAll true hs) + weightedAll true hs =
    c.cet1 - deducted true hs by omega] at this

/-- The rule of 2029 never deducts more than the full deduction, so CET1 is never lower. -/
theorem cet1_not_lower (c : Capital) (hs : List Holding) (h : ∀ x ∈ hs, x.1.accounting ≤ x.1.cost) :
    (capital false c hs).cet1 ≤ (capital true c hs).cet1 := by
  have := deducted_split hs h
  simp only [capital]; omega

/-- The example asset of `ERV.Software` (cost 3.6 million, a year old): a
systemically important bank deducts 480 000 instead of 2 880 000, and adds 2.4
million to its risk-weighted positions. -/
example : (capital true ⟨10000000, 0, 0⟩ [(example1, maxPeriod)]).cet1 = 9520000 := by decide
example : (capital false ⟨10000000, 0, 0⟩ [(example1, maxPeriod)]).cet1 = 7120000 := by decide
example : (exposure true ⟨100000000, 200000000⟩ [(example1, maxPeriod)]).rwa = 102400000 := by decide

end SwissLaw.ERV.SoftwareCapital
