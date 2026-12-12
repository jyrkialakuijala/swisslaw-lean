import SwissLaw.Money
import SwissLaw.Gen.ERV
import SwissLaw.Gen.MarV_FINMA

/-!
# The simplified standard approach for market risk — ERV Art. 83–86a, MarV-FINMA

ROADMAP 28. Who may use the simplified approach (ERV Art. 83), the scaling and
summing of the risk categories (Art. 83a), and the charges the text states
itself: specific interest-rate risk with the rates of Anhang 5 (Art. 84 Abs. 1),
equity (Art. 85, MarV-FINMA Art. 26–27), currencies and gold (Art. 86), and
commodities under the simplified procedure (MarV-FINMA Art. 36), plus the
«geschlossene Position» of MarV-FINMA Art. 17.

Not modelled: general interest-rate risk under the maturity and duration
methods (MarV-FINMA Art. 16 and 18) and the maturity-ladder procedure for
commodities (Art. 35), whose weights and formulas are in the annexes of the
MarV-FINMA as images. Their results are *inputs*.

Amounts are signed (`Int`) where positions can be short. Rates in hundredths
of a percent.
-/

namespace SwissLaw.ERV.MarketRiskSimple

/-! ## Eligibility (Art. 83) -/

/-- **Art. 83 Abs. 1 ERV.** «a. Sie ist keine international tätige
systemrelevante Bank …; b. Sie betreibt keinen Korrelationshandel. c. Sie wendet
nicht den Marktrisiko-Standardansatz … oder den Marktrisiko-Modellansatz … an.
d. Sie weist keine komplexen Handelsaktivitäten auf.» **Abs. 2**: FINMA may order
the standard approach all the same. -/
structure Bank where
  internationalSystemic : Bool
  correlationTrading : Bool
  usesOtherApproach : Bool
  complexTrading : Bool
  finmaOrdersStandard : Bool := false
  deriving Repr, DecidableEq

def mayUseSimplified (b : Bank) : Bool :=
  !b.internationalSystemic && !b.correlationTrading && !b.usesOtherApproach && !b.complexTrading &&
    !b.finmaOrdersStandard

/-! ## Scaling (Art. 83a) -/

/-- The charges before scaling, per risk category (Art. 83a Abs. 1 Bst. a). -/
structure Charges where
  interest : Nat
  equity : Nat
  fxGold : Nat
  commodity : Nat
  deriving Repr, DecidableEq

/-- **Art. 83a Abs. 1 Bst. b–c and Abs. 3 ERV.** «a. das Zinsrisiko: 1,3; b. das
Aktienpreisrisiko: 3,5; c. das Währungs- und das Goldpreisrisiko: 1,2; d. das
Rohstoffrisiko: 1,9», each category scaled and the results added. Rounded up. -/
def total (c : Charges) : Nat :=
  (13 * c.interest + 35 * c.equity + 12 * c.fxGold + 19 * c.commodity + 9) / 10

theorem total_mono {c d : Charges} (h1 : c.interest ≤ d.interest) (h2 : c.equity ≤ d.equity)
    (h3 : c.fxGold ≤ d.fxGold) (h4 : c.commodity ≤ d.commodity) : total c ≤ total d := by
  unfold total; omega

/-! ## Specific interest-rate risk (Art. 84 Abs. 1, Anhang 5) -/

/-- The categories of Anhang 5. -/
inductive Issue where
  /-- «Zentralregierungen und Zentralbanken», with the rating class (0 for
  «Ohne Rating»). -/
  | government (ratingClass : Nat)
  /-- «Qualifizierte Zinsinstrumente». -/
  | qualified
  /-- «Übrige», with the rating class (0 for unrated). -/
  | other (ratingClass : Nat)
  deriving Repr, DecidableEq

/-- The maturity rows of Anhang 5, as written: «< 6 Monate», «> 6 Monate und < 24
Monate», «> 24 Monate». `none` if no row applies. -/
def maturityRow (months : Nat) : Option Nat :=
  if months < 6 then some 25 else if 6 < months ∧ months < 24 then some 100
  else if months > 24 then some 160 else none

/-- **The gap of Anhang 5.** A residual maturity of exactly 6 months, or of
exactly 24 months, meets none of the rows. The French ("< 6 mois", "> 6 mois et
< 24 mois", "> 24 mois") and Italian versions read the same, and so does the
version of 1 January 2027. -/
theorem gap_at_6_and_24 : maturityRow 6 = none ∧ maturityRow 24 = none := by decide

theorem only_gaps (m : Nat) (h6 : m ≠ 6) (h24 : m ≠ 24) : (maturityRow m).isSome = true := by
  unfold maturityRow; repeat' split
  all_goals first | rfl | omega

/-- **Anhang 5 ERV**, in hundredths of a percent.

Reading adopted [ERV Anhang 5]: the maturity bounds are read as in the Basel standard the
annex follows: up to and including 6 months, over 6 and up to and including 24
months, over 24 months. An issue of the categories «Übrige» with a rating class
not listed (1–4) is treated as unrated. -/
def specificRate (i : Issue) (months : Nat) : Nat :=
  let band := if months ≤ 6 then 25 else if months ≤ 24 then 100 else 160
  match i with
  | .government r =>
    if r = 1 ∨ r = 2 then 0 else if r = 3 ∨ r = 4 then band
    else if r = 7 then 1200 else 800
  | .qualified => band
  | .other r => if r = 6 ∨ r = 7 then 1200 else 800

/-- Where Anhang 5 has a row, the reading gives its rate. -/
theorem specificRate_agrees (m r : Nat) (hr : r = 3 ∨ r = 4) (x : Nat) (h : maturityRow m = some x) :
    specificRate (.government r) m = x := by
  have hr' : ¬ (r = 1 ∨ r = 2) := by omega
  have e : specificRate (.government r) m = if m ≤ 6 then 25 else if m ≤ 24 then 100 else 160 := by
    simp [specificRate, hr', hr]
  rw [e]
  unfold maturityRow at h
  by_cases h1 : m < 6
  · simp [h1] at h; subst h; simp; omega
  · by_cases h2 : 6 < m ∧ m < 24
    · simp [h1, h2] at h; subst h
      have : ¬ m ≤ 6 := by omega
      have : m ≤ 24 := by omega
      simp [*]
    · by_cases h3 : m > 24
      · simp [h1, h2, h3] at h; subst h
        have : ¬ m ≤ 6 := by omega
        have : ¬ m ≤ 24 := by omega
        simp [*]
      · simp [h1, h2, h3] at h

/-- **Art. 84 Abs. 1 ERV.** The absolute net position per issue times its rate. -/
def specificCharge (issues : List (Issue × Nat × Int)) : Nat :=
  (issues.map fun x => (x.2.2.natAbs * specificRate x.1 x.2.1 + 9999) / 10000).foldl (· + ·) 0

/-! ## Equity (Art. 85, MarV-FINMA Art. 26–27) -/

private def absSum (l : List Int) : Nat := (l.map Int.natAbs).foldl (· + ·) 0

/-- **Art. 85 Abs. 1–2 ERV.** «8 Prozent der Summe des absoluten Betrags der
Nettopositionen … pro Emission» (specific) and «pro nationalen Markt» (general).
MarV-FINMA Art. 27 Abs. 2: 2 % for a broadly diversified index with a traded
future. Rounded up. -/
def equityCharge (perIssue perDiversifiedIndex perMarket : List Int) : Nat :=
  (8 * absSum perIssue + 2 * absSum perDiversifiedIndex + 8 * absSum perMarket + 99) / 100

/-! ## Currencies and gold (Art. 86) -/

/-- **Art. 86 Abs. 1 ERV.** «8 Prozent der pro Fremdwährung berechneten und in
Franken umgerechneten Summe der Netto-Longpositionen … oder der Summe der analog
berechneten Netto-Shortpositionen. Massgebend ist der höhere Wert.» **Abs. 2**:
gold, «8 Prozent des absoluten Betrags der … Nettoposition». Rounded up. -/
def fxGoldCharge (netPerCurrency : List Int) (gold : Int) : Nat :=
  let longs := ((netPerCurrency.filter (· > 0)).map Int.natAbs).foldl (· + ·) 0
  let shorts := ((netPerCurrency.filter (· < 0)).map Int.natAbs).foldl (· + ·) 0
  (8 * max longs shorts + 8 * gold.natAbs + 99) / 100

/-- Offsetting long and short currencies are charged only on the larger side. -/
example : fxGoldCharge [100, -60, 30, -80] 0 = 12 := by decide

/-! ## Commodities (MarV-FINMA Art. 36) -/

/-- **MarV-FINMA Art. 36 Abs. 1.** Per commodity category: «a. 15 Prozent des
absoluten Betrags der Nettoposition; und b. 3 Prozent der Summe der absoluten
Beträge der Long- und der Shortpositionen». Rounded up. -/
def commoditySimplified (long short : Nat) : Nat :=
  (15 * ((long : Int) - short).natAbs + 3 * (long + short) + 99) / 100

/-- A fully hedged commodity still carries 3 % of both sides. -/
example : commoditySimplified 1000 1000 = 60 := by decide

/-- **MarV-FINMA Art. 17.** «Als geschlossene Position aus der Verrechnung einer
Long- mit einer Shortposition gilt der kleinere der absoluten Beträge dieser
Positionen.» -/
def closedPosition (long short : Int) : Nat := min long.natAbs short.natAbs

theorem closed_le (l s : Int) : closedPosition l s ≤ l.natAbs ∧ closedPosition l s ≤ s.natAbs :=
  ⟨Nat.min_le_left _ _, Nat.min_le_right _ _⟩

/-- A small trading book: specific interest charge on a qualified bond of 10
million at 18 months (1 %), equity of 2 million in one issue and one market,
currency nets of +3 and −1 million: before scaling 100 000, 320 000, 240 000;
after scaling 1 538 000. -/
example : specificCharge [(.qualified, 18, 10000000)] = 100000 := by decide
example : equityCharge [2000000] [] [2000000] = 320000 := by decide
example : fxGoldCharge [3000000, -1000000] 0 = 240000 := by decide
example : total ⟨100000, 320000, 240000, 0⟩ = 1538000 := by decide

/-- Every provision cited in this module is in force. -/
theorem market_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("83", "1"), ("83", "2"), ("83a", "1"), ("83a", "3"), ("84", "1"), ("85", "1"),
       ("85", "2"), ("86", "1"), ("86", "2")] = true ∧
    SwissLaw.Gen.MarV_FINMA.act.allInForce [("17", ""), ("26", "1"), ("27", "2"), ("36", "1")]
      = true := by
  constructor <;> decide +kernel

end SwissLaw.ERV.MarketRiskSimple
