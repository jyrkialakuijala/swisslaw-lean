import SwissLaw.Money
import SwissLaw.Gen.Upcoming2027.ERV
import SwissLaw.Gen.Upcoming2029.ERV

/-!
# Software in the capital of systemically important banks from 1 January 2029 — Art. 32 Abs. 1 Bst. c, Abs. 2bis und Art. 66 Abs. 6 ERV

Source: Verordnung über die Eigenmittel und Risikoverteilung der Banken und
Wertpapierhäuser (Eigenmittelverordnung, ERV) vom 1. Juni 2012, SR 952.03,
as amended on 22 April 2026 (AS 2026 207). Ziff. IV Abs. 2 of that amendment
puts these three provisions into force on 1 January 2029, two years after the
rest of it. Fedlex lists the ERV of 1 January 2029 but has not published its
text yet; the structure checked here (`Gen.Upcoming2029.ERV`) and the text
quoted (`sources/upcoming/`) are built from the ERV of 1 January 2027 and the
amendment by `tools/consolidate.py`.

Until then, and for every other bank afterwards, software a bank capitalises
counts as an intangible asset and is deducted from common equity tier 1 in
full (Art. 32 Abs. 1 Bst. c). From 2029 a systemically important bank deducts
only the amount by which a prudential amortisation, over at most three years,
runs ahead of its accounting amortisation; the rest of the book value is
risk-weighted at 100 % (Anhang 3 Ziff. 6.6). The rule follows Commission
Delegated Regulation (EU) 2020/2176.

Readings adopted:

* The prudential amortisation is straight-line over the prudential period,
  counted in whole months from the month the software is ready for use, and
  rounded up to the whole franc (the larger deduction). FINMA's technical rules
  (Abs. 2bis, third sentence) may refine this; the period is an input, at most
  36 months.
* «Buchwert gemäss Rechnungslegung» is cost less accounting amortisation; «der nach Artikel 32
  Absatz 2bis aufsichtsrechtlich begrenzte Buchwert» is cost less prudential amortisation.
* Each software asset is treated on its own; a bank's total is the sum.

Whether a bank is systemically important (Art. 8 BankG) is an input. Abs. 2bis applies from
1 January 2029: for a day before that, `deductionFor`, `weightedFor` and what builds on them
take `systemic := false` for every bank, systemically important or not.
-/

namespace SwissLaw.ERV.Software

/-- A software asset on the balance sheet. -/
structure Asset where
  /-- Acquisition or production cost. -/
  cost : CHF
  /-- Kumulierte Abschreibungen gemäss Rechnungslegung. -/
  accounting : CHF
  /-- Whole months since the software was ready for use. -/
  months : Nat
  deriving Repr, DecidableEq

/-- «Die aufsichtsrechtliche Abschreibungsdauer beträgt dabei maximal drei Jahre.» -/
def maxPeriod : Nat := 36

/-- A prudential period the ordinance allows: at least a month, at most three years. -/
def validPeriod (p : Nat) : Prop := 0 < p ∧ p ≤ maxPeriod

instance (p : Nat) : Decidable (validPeriod p) := by unfold validPeriod; infer_instance

/-- Anhang 3 Ziff. 6.6: «Übrige Positionen | 100 %». -/
def otherPositionsWeight : BasisPoints := 10000

/-! ## The two book values -/

/-- «Buchwert gemäss Rechnungslegung». -/
def bookValue (a : Asset) : CHF := a.cost - a.accounting

/-- The prudential amortisation after `a.months` months over a period of `p` months:
straight-line, rounded up, never more than the cost. -/
def prudential (a : Asset) (p : Nat) : CHF :=
  if p = 0 then a.cost else min a.cost ((a.cost * a.months + p - 1) / p)

/-- «der nach Artikel 32 Absatz 2bis aufsichtsrechtlich begrenzte Buchwert». -/
def limitedBookValue (a : Asset) (p : Nat) : CHF := a.cost - prudential a p

/-- **Rounded up, the larger deduction**: the prudential amortisation is never below the exact
straight-line amount (capped at the cost). -/
theorem prudential_cautious (a : Asset) (p : Nat) (hp : 0 < p) :
    min (p * a.cost) (a.cost * a.months) ≤ p * prudential a p := by
  unfold prudential
  rw [ite_eq_right (by omega)]
  have h1 := Nat.div_add_mod (a.cost * a.months + p - 1) p
  have h2 := Nat.mod_lt (a.cost * a.months + p - 1) hp
  have h3 : p * min a.cost ((a.cost * a.months + p - 1) / p) =
      min (p * a.cost) (p * ((a.cost * a.months + p - 1) / p)) := (Nat.mul_min_mul_left _ _ _).symm
  rw [h3]
  omega

/-! ## Deduction and risk weight for a systemically important bank (from 2029) -/

/-- **Art. 32 Abs. 2bis ERV (2029).** «Verbuchen systemrelevante Banken Software in der
Bilanz, so müssen sie die Differenz zwischen den aufsichtsrechtlich kumulierten
Abschreibungen und den kumulierten Abschreibungen gemäss Rechnungslegung abziehen,
sofern diese Differenz positiv ist.» Truncated subtraction is the «sofern … positiv». -/
def deduction (a : Asset) (p : Nat) : CHF := prudential a p - a.accounting

/-- **Art. 66 Abs. 6 ERV (2029).** «Verbuchen systemrelevante Banken Software in der
Bilanz, so müssen sie den Buchwert gemäss Rechnungslegung oder, sofern der nach Artikel 32
Absatz 2bis aufsichtsrechtlich begrenzte Buchwert tiefer ist, diesen Buchwert nach
Anhang 3 Ziffer 6.6 nach Risiko gewichten.» The amount weighted. -/
def weighted (a : Asset) (p : Nat) : CHF := min (bookValue a) (limitedBookValue a p)

/-- Its risk-weighted amount, at the weight of Anhang 3 Ziff. 6.6. -/
def riskWeighted (a : Asset) (p : Nat) : CHF := weighted a p * otherPositionsWeight / 10000

/-! ## Every other bank, and every bank before 2029 -/

/-- **Art. 32 Abs. 1 Bst. c ERV.** «Vom harten Kernkapital sind vollständig abzuziehen:
… c. der Goodwill, … und immaterielle Werte mit Ausnahme von Rechten zur Bedienung von
Hypotheken (Mortgage Servicing Rights, MSR); verbuchen systemrelevante Banken Software als
immaterielle Werte, so gilt dafür abweichend von diesem Buchstaben Absatz 2bis;» -/
def deductionFor (systemic : Bool) (a : Asset) (p : Nat) : CHF :=
  if systemic then deduction a p else bookValue a

/-- What is risk-weighted instead of deducted: nothing, unless the bank is systemically important. -/
def weightedFor (systemic : Bool) (a : Asset) (p : Nat) : CHF :=
  if systemic then weighted a p else 0

/-! ## Properties -/

theorem prudential_le_cost (a : Asset) (p : Nat) : prudential a p ≤ a.cost := by
  unfold prudential; split
  · exact Nat.le_refl _
  · exact Nat.min_le_left _ _

/-- Nothing is lost and nothing is counted twice: what is not deducted is weighted, and
the two together are the book value. -/
theorem deduction_add_weighted (a : Asset) (p : Nat) (h : a.accounting ≤ a.cost) :
    deduction a p + weighted a p = bookValue a := by
  have hp := prudential_le_cost a p
  unfold deduction weighted bookValue limitedBookValue
  rw [Nat.min_def]; split <;> omega

/-- A systemically important bank deducts no more than every other bank. -/
theorem deduction_le_book (a : Asset) (p : Nat) (h : a.accounting ≤ a.cost) :
    deduction a p ≤ bookValue a := by
  have := deduction_add_weighted a p h; omega

/-- The common equity tier 1 a systemically important bank keeps, compared with the
full deduction, is exactly the amount it must risk-weight. -/
theorem relief_eq_weighted (a : Asset) (p : Nat) (h : a.accounting ≤ a.cost) :
    deductionFor false a p - deductionFor true a p = weightedFor true a p := by
  have := deduction_add_weighted a p h
  simp only [deductionFor, weightedFor, Bool.false_eq_true, ↓reduceIte]; omega

/-- At 100 % the risk-weighted amount is the amount weighted. -/
theorem riskWeighted_eq (a : Asset) (p : Nat) : riskWeighted a p = weighted a p := by
  simp [riskWeighted, otherPositionsWeight]

/-- Once the prudential period has run, the software is deducted in full, as before. -/
theorem fully_amortised (a : Asset) (p : Nat) (hp : 0 < p) (hm : p ≤ a.months)
    (h : a.accounting ≤ a.cost) : deduction a p = bookValue a ∧ weighted a p = 0 := by
  have hpru : prudential a p = a.cost := by
    unfold prudential
    split
    · rfl
    apply Nat.min_eq_left
    apply (Nat.le_div_iff_mul_le hp).mpr
    have : a.cost * p ≤ a.cost * a.months := Nat.mul_le_mul_left _ hm
    omega
  unfold deduction weighted bookValue limitedBookValue
  rw [hpru]; constructor <;> omega

/-- Software just ready for use is not deducted at all: its whole book value is weighted. -/
theorem new_software (a : Asset) (p : Nat) (hp : 0 < p) (hm : a.months = 0) :
    deduction a p = 0 ∧ weighted a p = bookValue a := by
  have hpru : prudential a p = 0 := by
    unfold prudential
    split
    · omega
    rw [hm, Nat.mul_zero, Nat.zero_add, Nat.div_eq_of_lt (by omega)]; exact Nat.min_zero _
  unfold deduction weighted bookValue limitedBookValue
  rw [hpru]
  exact ⟨by omega, by rw [Nat.sub_zero]; exact Nat.min_eq_left (Nat.sub_le _ _)⟩

/-- The prudential amortisation grows with time, so the deduction does too. -/
theorem deduction_mono (a : Asset) (p m : Nat) (hm : a.months ≤ m) :
    deduction a p ≤ deduction { a with months := m } p := by
  have : prudential a p ≤ prudential { a with months := m } p := by
    unfold prudential; split
    · exact Nat.le_refl _
    · have : a.cost * a.months ≤ a.cost * m := Nat.mul_le_mul_left _ hm
      have hd : (a.cost * a.months + p - 1) / p ≤ (a.cost * m + p - 1) / p :=
        Nat.div_le_div_right (by omega)
      exact Nat.le_min.mpr ⟨Nat.min_le_left _ _, Nat.le_trans (Nat.min_le_right _ _) hd⟩
  unfold deduction; simp only at this ⊢; omega

/-! ## Examples (invented figures) -/

/-- Software costing 3.6 million, amortised over five years in the accounts, after a year. -/
def example1 : Asset := { cost := 3600000, accounting := 720000, months := 12 }

#guard prudential example1 maxPeriod == 1200000
#guard deduction example1 maxPeriod == 480000
#guard weighted example1 maxPeriod == 2400000
#guard bookValue example1 == 2880000
#guard deductionFor false example1 maxPeriod == 2880000
-- After the prudential period has run: deducted in full.
#guard deduction { example1 with accounting := 2400000, months := 40 } maxPeriod == 1200000
#guard weighted { example1 with accounting := 2400000, months := 40 } maxPeriod == 0
-- Amortised faster in the accounts than prudentially: nothing to deduct.
#guard deduction { example1 with accounting := 1800000 } maxPeriod == 0

/-! ## In force -/

/-- The provisions formalized here are in force in the ERV of 1 January 2029, and the two
paragraphs it adds are not yet in force in the ERV of 1 January 2027. -/
theorem software_provisions_in_force :
    Gen.Upcoming2029.ERV.act.allInForce [("32", "1/c"), ("32", "2bis"), ("66", "6")] = true ∧
    Gen.Upcoming2027.ERV.act.inForce "32" "2bis" = false ∧
    Gen.Upcoming2027.ERV.act.inForce "66" "6" = false := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.ERV.Software
