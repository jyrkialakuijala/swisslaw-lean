import SwissLaw.Money
import SwissLaw.Gen.ERV

/-!
# Abzüge nach Schwellenwerten — ERV Art. 35–40

The threshold deductions from common equity tier 1 as a calculator
(ROADMAP 14):

- threshold 1, 10 % of CET1, for holdings of at most 10 % in financial-sector
  undertakings (Art. 35 Abs. 2, Art. 37);
- threshold 2, 10 % of CET1 after the threshold-1 deduction, for significant
  holdings, mortgage servicing rights and deferred tax assets from temporary
  differences, each separately (Art. 35 Abs. 3, Art. 38–39);
- threshold 3, which caps what is left of those three items at 15 % of the
  final CET1 (Art. 35 Abs. 4, Art. 40); the rest is weighted at 250 %.

Amounts in francs. The deductions are rounded up and the thresholds down: the
cautious direction for a bank's capital.
-/

namespace SwissLaw.ERV.Thresholds

/-- What enters the calculation. -/
structure Inputs where
  /-- CET1 «nach allen Korrekturen gemäss den Artikeln 31 Absatz 3 und 32
  Absätze 1 und 3». -/
  cet1 : CHF
  /-- The further deduction of Art. 32 Abs. 4 (part of the base of threshold 2). -/
  deduction32_4 : CHF := 0
  /-- Holdings of at most 10 % (Art. 37): all capital instruments, and of them
  those that are CET1. -/
  smallHoldings : CHF
  smallHoldingsCet1 : CHF
  /-- Holdings of more than 10 %: their CET1 instruments (Art. 38 Abs. 2). -/
  significantCet1 : CHF
  /-- «Bedienungsrechte von Hypotheken» (Art. 39 Abs. 1 Bst. a). -/
  msr : CHF
  /-- «latente Steueransprüche … aufgrund zeitlicher Diskrepanzen» (Bst. b). -/
  dta : CHF
  deriving DecidableEq, Repr

/-- `a` above `t`. -/
def excess (a t : CHF) : CHF := a - t

/-- Ten percent, rounded down. -/
def tenPct (x : CHF) : CHF := x / 10

namespace Inputs
variable (i : Inputs)

/-- **Art. 35 Abs. 2 ERV.** «Der Schwellenwert 1 entspricht 10 Prozent des
harten Kernkapitals nach allen Korrekturen gemäss den Artikeln 31 Absatz 3 und
32 Absätze 1 und 3.» -/
def threshold1 : CHF := tenPct i.cet1

/-- **Art. 37 Abs. 1–2 ERV.** The part of the small holdings above threshold 1
is deducted, «aufgeteilt nach dem Verhältnis unter den … gehaltenen
Eigenkapitalinstrumenten vor dem Abzug». The part falling on CET1. -/
def deduction1Cet1 : CHF :=
  if i.smallHoldings = 0 then 0
  else (excess i.smallHoldings i.threshold1 * i.smallHoldingsCet1 + i.smallHoldings - 1)
    / i.smallHoldings

/-- **Art. 35 Abs. 3 ERV.** Threshold 2: 10 % of CET1 after Art. 32 Abs. 4 and
the deduction at threshold 1. -/
def threshold2 : CHF := tenPct (i.cet1 - i.deduction32_4 - i.deduction1Cet1)

/-- **Art. 38 Abs. 2, Art. 39 Abs. 1 ERV.** Each of the three items above
threshold 2, deducted separately. -/
def deduction2 : CHF :=
  excess i.significantCet1 i.threshold2 + excess i.msr i.threshold2 + excess i.dta i.threshold2

/-- What is left of the three items under threshold 2 (Art. 40 Abs. 1). -/
def below2 : CHF := min i.significantCet1 i.threshold2 + min i.msr i.threshold2 + min i.dta i.threshold2

/-- CET1 before the deduction at threshold 3. -/
def cet1Before3 : CHF := i.cet1 - i.deduction32_4 - i.deduction1Cet1 - i.deduction2

/-- **Art. 35 Abs. 4 and Art. 40 Abs. 1 ERV.** Threshold 3 «ist so zu bestimmen,
dass nach Berücksichtigung aller regulatorischen Korrekturen, einschliesslich des
Abzugs nach diesem Schwellenwert …, der Restbetrag der drei Positionen … 15
Prozent des harten Kernkapitals nicht überschreitet». With `B` the items under
threshold 2 and `C` the CET1 before this deduction, the smallest deduction `D`
with `B − D ≤ 15 % · (C − D)` is `(100·B − 15·C) / 85`, rounded up. -/
def deduction3 : CHF := min i.below2 ((100 * i.below2 - 15 * i.cet1Before3 + 84) / 85)

/-- The final CET1. -/
def finalCet1 : CHF := i.cet1Before3 - i.deduction3

/-- **Art. 40 Abs. 2 ERV.** What remains of the three items is weighted «mit 250
Prozent»: the risk-weighted amount. -/
def rwa250 : CHF := (i.below2 - i.deduction3) * 5 / 2

end Inputs

/-! ### The cautious direction (ROADMAP 181)

The module rounds the thresholds down and the deductions up. Each lemma compares a rounded
figure with the exact one: a threshold is never above 10 % of its base, and the deduction at
threshold 1 is never below the exact share. -/

theorem threshold1_cautious (i : Inputs) : 10 * i.threshold1 ≤ i.cet1 := by
  unfold Inputs.threshold1 tenPct; omega

theorem threshold2_cautious (i : Inputs) :
    10 * i.threshold2 ≤ i.cet1 - i.deduction32_4 - i.deduction1Cet1 := by
  unfold Inputs.threshold2 tenPct; omega

theorem deduction1_cautious (i : Inputs) (h : 0 < i.smallHoldings) :
    excess i.smallHoldings i.threshold1 * i.smallHoldingsCet1 ≤ i.smallHoldings * i.deduction1Cet1 := by
  unfold Inputs.deduction1Cet1
  rw [ite_eq_right (by omega)]
  have := Nat.div_add_mod (excess i.smallHoldings i.threshold1 * i.smallHoldingsCet1 + i.smallHoldings - 1)
    i.smallHoldings
  have := Nat.mod_lt (excess i.smallHoldings i.threshold1 * i.smallHoldingsCet1 + i.smallHoldings - 1) h
  omega

/-- The deduction at threshold 3 achieves what Art. 35 Abs. 4 requires: what is
left of the three items is at most 15 % of the final CET1 — provided the CET1
before the deduction covers the items. -/
theorem threshold3_achieved (i : Inputs) (h : i.below2 ≤ i.cet1Before3) :
    100 * (i.below2 - i.deduction3) ≤ 15 * i.finalCet1 := by
  unfold Inputs.finalCet1 Inputs.deduction3
  generalize i.below2 = b at *
  generalize i.cet1Before3 = c at *
  omega

/-- And it is the smallest such deduction: one franc less would leave too much. -/
theorem threshold3_minimal (i : Inputs) (h : i.below2 ≤ i.cet1Before3) (hd : 0 < i.deduction3) :
    15 * (i.cet1Before3 - (i.deduction3 - 1)) < 100 * (i.below2 - (i.deduction3 - 1)) := by
  unfold Inputs.deduction3 at *
  generalize i.below2 = b at *
  generalize i.cet1Before3 = c at *
  omega

/-- No deduction at threshold 3 when the three items are within 15 % of CET1. -/
theorem threshold3_zero (i : Inputs) (h : 100 * i.below2 ≤ 15 * i.cet1Before3) :
    i.deduction3 = 0 := by
  unfold Inputs.deduction3
  generalize i.below2 = b at *
  generalize i.cet1Before3 = c at *
  omega

/-- A bank with CET1 of 1 000 (million): small holdings of 150, of which 60 CET1;
significant holdings 120, MSR 30, DTA 110. -/
def bankT : Inputs :=
  { cet1 := 1000, smallHoldings := 150, smallHoldingsCet1 := 60,
    significantCet1 := 120, msr := 30, dta := 110 }

/-- Threshold 1 is 100; 50 above it, of which 2/5 falls on CET1: 20. -/
example : bankT.threshold1 = 100 ∧ bankT.deduction1Cet1 = 20 := by decide
/-- Threshold 2 is 98; 22 of the holdings and 12 of the DTA go. -/
example : bankT.threshold2 = 98 ∧ bankT.deduction2 = 34 := by decide
/-- 226 remain under threshold 2; with CET1 of 946 before it, 99 is deducted at
threshold 3, leaving 127, within 15 % of the final 847 (127.05). -/
example : bankT.below2 = 226 ∧ bankT.cet1Before3 = 946 ∧ bankT.deduction3 = 99 ∧
    bankT.finalCet1 = 847 := by decide

/-- Every provision cited in this module is in force. -/
theorem thresholds_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("35", "1"), ("35", "2"), ("35", "3"), ("35", "4"), ("37", "1"), ("37", "2"),
       ("38", "2"), ("39", "1"), ("40", "1"), ("40", "2")] = true := by
  decide +kernel

end SwissLaw.ERV.Thresholds
