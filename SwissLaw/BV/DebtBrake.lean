import SwissLaw.Gen.BV
import SwissLaw.BV.Assembly

/-!
# Schuldenbremse — Art. 126 BV

The debt brake (ROADMAP 4): the ceiling on total expenditure in the budget,
computed from the estimated receipts and the economic situation; its raising
for extraordinary needs; and the compensation of overruns in later years.

Art. 126 Abs. 5 leaves the details to the law. Reading adopted [BV Art. 126 Abs. 2]: «unter
Berücksichtigung der Wirtschaftslage» is applied as the Federal Act on the
Federal Budget (SR 611.0) applies it, by a cyclical factor: the estimated trend
of real GDP divided by the real GDP expected for the budget year. The factor
is an input given as two numbers; this module does not estimate a trend.
-/

namespace SwissLaw.BV.DebtBrake

/-- The figures of a budget year, in francs (or any common unit). -/
structure Budget where
  /-- Estimated receipts. -/
  receipts : Nat
  /-- Real GDP of the trend, estimated for the budget year. -/
  trendGdp : Nat
  /-- Real GDP expected for the budget year (positive). -/
  expectedGdp : Nat
  deriving DecidableEq, Repr

/-- **Art. 126 Abs. 2 BV.** «Der Höchstbetrag der im Voranschlag zu bewilligenden
Gesamtausgaben richtet sich unter Berücksichtigung der Wirtschaftslage nach den
geschätzten Einnahmen.» Receipts times the cyclical factor, rounded down (the
cautious direction for a ceiling on spending). -/
def ceiling (b : Budget) : Nat := b.receipts * b.trendGdp / b.expectedGdp

/-- In a downturn (expected GDP below the trend) the ceiling is at least the
receipts: the Confederation may spend more than it takes in. -/
theorem downturn_allows_deficit (b : Budget) (h : b.expectedGdp ≤ b.trendGdp)
    (hp : 0 < b.expectedGdp) : b.receipts ≤ ceiling b := by
  unfold ceiling
  apply (Nat.le_div_iff_mul_le hp).2
  exact Nat.mul_le_mul_left _ h

/-- In a boom (expected GDP above the trend) the ceiling is at most the
receipts: the budget must show a surplus. -/
theorem boom_requires_surplus (b : Budget) (h : b.trendGdp ≤ b.expectedGdp) :
    ceiling b ≤ b.receipts := by
  unfold ceiling
  rcases Nat.eq_zero_or_pos b.expectedGdp with h0 | hp
  · simp [h0]
  · apply Nat.div_le_of_le_mul
    rw [Nat.mul_comm b.expectedGdp]
    exact Nat.mul_le_mul_left _ h

/-- At the trend, the ceiling is the receipts. -/
theorem at_trend (b : Budget) (h : b.trendGdp = b.expectedGdp) (hp : 0 < b.expectedGdp) :
    ceiling b = b.receipts := by
  unfold ceiling; rw [h, Nat.mul_div_cancel _ hp]

/-- **Art. 126 Abs. 3 BV.** «Bei ausserordentlichem Zahlungsbedarf kann der
Höchstbetrag nach Absatz 2 angemessen erhöht werden. Über eine Erhöhung
beschliesst die Bundesversammlung nach Artikel 159 Absatz 3 Buchstabe c.» The
ceiling after a raise, if the raise was decided with the majority of the
members of each council. Whether the need is extraordinary and the raise
«angemessen» is an *assessment*. -/
def raisedCeiling (b : Budget) (raise : Nat)
    (nr : Division Chamber.nationalCouncil.size) (sr : Division Chamber.councilOfStates.size)
    [Decidable (assemblyDecides .raisingTotalExpenditure nr sr)] : Nat :=
  if assemblyDecides .raisingTotalExpenditure nr sr then ceiling b + raise else ceiling b

/-- A raise carried only by a simple majority of those present, short of the
majority of members, leaves the ceiling where it was: 90 of 200 National
Councillors are not enough, whatever the others do. -/
example :
    raisedCeiling ⟨80, 100, 100⟩ 10 ⟨150, 90, 60, by decide, by decide⟩ ⟨46, 40, 0, by decide, by decide⟩ = 80 := by decide

/-- With 101 and 24 votes, the raise holds. -/
example :
    raisedCeiling ⟨80, 100, 100⟩ 10 ⟨150, 101, 40, by decide, by decide⟩ ⟨46, 24, 10, by decide, by decide⟩ = 90 := by decide

/-! ## Compensation of overruns — Abs. 4 -/

/-- One year as closed in the federal accounts: the ceiling that applied (after
any raise) and the total expenditure shown in the accounts. -/
structure Year where
  ceiling : Nat
  spent : Nat
  deriving DecidableEq, Repr

/-- **Art. 126 Abs. 4 BV.** «Überschreiten die in der Staatsrechnung
ausgewiesenen Gesamtausgaben den Höchstbetrag nach Absatz 2 oder 3, so sind die
Mehrausgaben in den Folgejahren zu kompensieren.» The overrun of a year. -/
def Year.overrun (y : Year) : Nat := y.spent - y.ceiling

/-- What is left to compensate after a sequence of years. Reading adopted [BV Art. 126 Abs. 4]:
spending below the ceiling in a later year compensates earlier overruns;
spending below the ceiling builds no credit for overruns still to come (the
statute's compensation account, which also carries credits, is not
modelled). -/
def toCompensate (years : List Year) : Nat :=
  years.foldl (fun owed y => owed - (y.ceiling - y.spent) + y.overrun) 0

/-- Years without an overrun leave nothing to compensate. -/
theorem nothing_owed_without_overrun :
    toCompensate [⟨100, 90⟩, ⟨100, 100⟩] = 0 := by decide

/-- An overrun of 10 is compensated by spending 6 and 4 below the ceiling in
the two following years. -/
example : toCompensate [⟨100, 110⟩, ⟨100, 94⟩, ⟨100, 96⟩] = 0 := by decide

/-- A surplus before the overrun does not count. -/
example : toCompensate [⟨100, 80⟩, ⟨100, 110⟩] = 10 := by decide

/-- Every provision of Art. 126 BV cited in this module is in force, with
Art. 159 Abs. 3 Bst. c. -/
theorem debtBrake_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("126", "2"), ("126", "3"), ("126", "4"), ("126", "5"), ("159", "3/c")] = true := by
  decide +kernel

end SwissLaw.BV.DebtBrake
