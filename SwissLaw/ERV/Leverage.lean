import SwissLaw.ERV.Capital

/-!
# Vereinfachte Leverage Ratio — Art. 47a–47e ERV

Source: Verordnung über die Eigenmittel und Risikoverteilung für Banken und
Wertpapierhäuser (Eigenmittelverordnung, ERV) vom 1. Juni 2012, SR 952.03,
version of 24 January 2025.

Besides the 3 % of Art. 42 Abs. 1 Bst. a (in `SwissLaw.ERV.Capital`) and the
requirements for systemically important banks (Art. 129–132a, in
`SwissLaw.ERV.Systemic`), the ERV states one more leverage requirement: the
simplified regime of Art. 47a–47e for particularly liquid and well-capitalised
banks of categories 4 and 5. A bank in that regime is released from the
risk-weighted requirements of Art. 41–45a, including the leverage ratio of
Art. 42, and must instead hold a *simplified* leverage ratio of 8 %, with a
denominator taken from the balance sheet rather than from the Basel leverage
standard.
-/

namespace SwissLaw.ERV.Leverage

open SwissLaw.ERV

/-- The figures the conditions of Art. 47b are computed from. -/
structure Figures where
  /-- Kernkapital (Art. 47b Abs. 2 Bst. a). -/
  tier1 : CHF
  balanceSheetTotal : CHF
  goodwill : CHF
  participations : CHF
  offBalanceSheet : CHF
  /-- The last twelve month-end stocks of HQLA under Art. 15 LiqV. -/
  hqla : List CHF
  /-- The month-end net cash outflows under Art. 16 LiqV for the same
  months. -/
  netOutflows : List CHF
  /-- Numerator of the funding ratio (Art. 47b Abs. 4 Bst. a). -/
  stableFunding : CHF
  /-- Denominator of the funding ratio (Art. 47b Abs. 4 Bst. b). -/
  customerLoans : CHF
  deriving Repr

/-- **Art. 47b Abs. 2 ERV.** «Die vereinfachte Leverage Ratio entspricht dem
Quotienten aus: a. Kernkapital; und b. Summe aller Bilanzaktiven, abzüglich
Goodwill und Beteiligungen, sowie aller Ausserbilanzpositionen.»

The denominator; off-balance-sheet items count at their full nominal amount
(the text applies no conversion factors). -/
def simplifiedExposure (f : Figures) : CHF :=
  f.balanceSheetTotal - f.goodwill - f.participations + f.offBalanceSheet

/-- **Art. 47b Abs. 1 Bst. a ERV.** «Die erforderlichen Eigenmittel entsprechen
einer vereinfachten Leverage Ratio von mindestens 8 Prozent.» -/
def meetsSimplifiedLeverage (f : Figures) : Prop :=
  atLeastRate f.tier1 (simplifiedExposure f) 800

def listSum : List CHF → CHF
  | [] => 0
  | x :: xs => x + listSum xs

/-- **Art. 47b Abs. 3 ERV.** «Die durchschnittliche Liquiditätsquote entspricht
dem Quotienten aus: a. Durchschnitt der letzten zwölf Monatsendbestände an
qualitativ hochwertigen, liquiden Aktiva (High Quality Liquid Assets, HQLA) nach
Artikel 15 der Liquiditätsverordnung vom 30. November 2012 (LiqV); und b.
durchschnittlichem Wert des Nettomittelabflusses zum Monatsende nach Artikel 16
LiqV, … der letzten zwölf Monate.» Abs. 1 Bst. b: «Die durchschnittliche
Liquiditätsquote beträgt mindestens 110 Prozent.»

Reading adopted [ERV Art. 47b Abs. 3]: the ratio is a quotient of two averages over the same twelve
months, not an average of twelve monthly ratios; with the same number of
months on both sides it equals the quotient of the two sums. The two lists
must have twelve entries each. -/
def meetsAverageLiquidity (f : Figures) : Prop :=
  f.hqla.length = 12 ∧ f.netOutflows.length = 12 ∧
    atLeastRate (listSum f.hqla) (listSum f.netOutflows) 11000

/-- **Art. 47b Abs. 4 ERV** (the *Refinanzierungsgrad*) and Abs. 1 Bst. c:
«Der Refinanzierungsgrad beträgt mindestens 100 Prozent.» -/
def meetsFunding (f : Figures) : Prop := atLeastRate f.stableFunding f.customerLoans 10000

instance (f : Figures) : Decidable (meetsSimplifiedLeverage f) := by
  unfold meetsSimplifiedLeverage; infer_instance
instance (f : Figures) : Decidable (meetsAverageLiquidity f) := by
  unfold meetsAverageLiquidity; infer_instance
instance (f : Figures) : Decidable (meetsFunding f) := by
  unfold meetsFunding; infer_instance

/-- **Art. 47b Abs. 1 ERV.** «Banken der Kategorien 4 und 5 können die
Vereinfachungen in Anspruch nehmen, wenn sie die folgenden Voraussetzungen
sowohl auf Stufe Einzelinstitut als auch auf Stufe Finanzgruppe jederzeit
erfüllen: …» `solo` and `group` are the figures on the two levels (for a bank
without a group, the same figures twice). -/
def conditionsMet (cat : Category) (solo group : Figures) : Prop :=
  (cat = .c4 ∨ cat = .c5) ∧
    (meetsSimplifiedLeverage solo ∧ meetsAverageLiquidity solo ∧ meetsFunding solo) ∧
    (meetsSimplifiedLeverage group ∧ meetsAverageLiquidity group ∧ meetsFunding group)

instance (cat : Category) (s g : Figures) : Decidable (conditionsMet cat s g) := by
  unfold conditionsMet; infer_instance

/-- **Art. 47c ERV**: FINMA «kann den Antrag auf Vereinfachungen ablehnen,
wenn: a. die Voraussetzungen nach den Artikeln 47a und 47b nicht erfüllt
sind; b. sie gegen die betreffende Bank aufsichtsrechtliche Massnahmen
ergriffen hat, … ; c. das Zinsrisikomanagement unzureichend ist oder das
Zinsrisiko … unangemessen hoch ist.» Bst. b and c are assessments left to
FINMA and are inputs. -/
structure RejectionGrounds where
  /-- Bst. b: supervisory measures or proceedings in the areas listed. -/
  measures : Bool
  /-- Bst. c: inadequate interest-rate risk management or excessive risk. -/
  interestRateRisk : Bool
  deriving DecidableEq, Repr

/-- FINMA may reject (it need not). -/
def mayReject (cat : Category) (solo group : Figures) (g : RejectionGrounds) : Prop :=
  ¬ conditionsMet cat solo group ∨ g.measures = true ∨ g.interestRateRisk = true

/-- **Art. 47d Abs. 3 ERV.** «Bei Mitteilungen nach den Absätzen 1 und 2
räumt die FINMA der Bank eine Frist zur Wiedererfüllung der Voraussetzungen
ein. Diese beträgt in der Regel ein Jahr, kann jedoch in begründeten
Einzelfällen verkürzt oder verlängert werden. Sind die Voraussetzungen nach
Ablauf dieser Frist nicht erfüllt, so können die Vereinfachungen nach Artikel
47a nicht mehr beansprucht werden.»

`periodMonths` is the period FINMA sets (by default twelve), `elapsed` the
months since the notice. -/
def mayStillUseSimplifications (conditionsNow : Bool) (elapsed : Nat)
    (periodMonths : Nat := 12) : Bool :=
  conditionsNow || decide (elapsed ≤ periodMonths)

/-! ## Consequences -/

/-- Where the simplified denominator is at least the Gesamtengagement of
Art. 42a, the 8 % of Art. 47b implies the 3 % of Art. 42 Abs. 1 Bst. a. -/
theorem simplified_imp_art42 (f : Figures) (leverageExposure : CHF)
    (hd : leverageExposure ≤ simplifiedExposure f) (h : meetsSimplifiedLeverage f) :
    atLeastRate f.tier1 leverageExposure 300 := by
  unfold meetsSimplifiedLeverage atLeastRate at *
  have := Nat.mul_le_mul_left 800 hd
  omega

/-- Even where the Basel exposure is larger, the 8 % covers 3 % of an exposure
up to 8/3 of the simplified one. -/
theorem simplified_covers_up_to (f : Figures) (leverageExposure : CHF)
    (hd : 3 * leverageExposure ≤ 8 * simplifiedExposure f) (h : meetsSimplifiedLeverage f) :
    atLeastRate f.tier1 leverageExposure 300 := by
  unfold meetsSimplifiedLeverage atLeastRate at *
  omega

/-- More Kernkapital never hurts. -/
theorem simplified_mono (f : Figures) (x : CHF) (h : meetsSimplifiedLeverage f) :
    meetsSimplifiedLeverage { f with tier1 := f.tier1 + x } :=
  atLeastRate_mono (by simp) h

/-- A higher rate is never easier to meet: whoever meets 8 % meets any lower
leverage requirement on the same denominator. -/
theorem simplified_anti_rate (f : Figures) (r : BasisPoints) (hr : r ≤ 800)
    (h : meetsSimplifiedLeverage f) : atLeastRate f.tier1 (simplifiedExposure f) r :=
  atLeastRate_anti hr h

/-- Goodwill and participations reduce the denominator: more of them never
makes the simplified ratio harder to meet. (They are not deducted from the
numerator either: the text leaves the Kernkapital as it is.) -/
theorem simplified_mono_goodwill (f : Figures) (x : CHF) (h : meetsSimplifiedLeverage f) :
    meetsSimplifiedLeverage { f with goodwill := f.goodwill + x } := by
  unfold meetsSimplifiedLeverage atLeastRate simplifiedExposure at *
  simp only at *
  have : f.balanceSheetTotal - (f.goodwill + x) - f.participations + f.offBalanceSheet ≤
      f.balanceSheetTotal - f.goodwill - f.participations + f.offBalanceSheet := by omega
  have := Nat.mul_le_mul_left 800 this
  omega

theorem listSum_le_of_pointwise : ∀ (a b : List CHF) (r : BasisPoints),
    a.length = b.length → (∀ i (ha : i < a.length) (hb : i < b.length),
      r * b[i] ≤ 10000 * a[i]) → r * listSum b ≤ 10000 * listSum a
  | [], [], _, _, _ => by simp [listSum]
  | x :: xs, y :: ys, r, hl, h => by
    have h0 := h 0 (by simp) (by simp)
    have ih := listSum_le_of_pointwise xs ys r (by simpa using hl)
      (fun i ha hb => by
        have := h (i + 1) (by simp; omega) (by simp; omega)
        simpa only [List.getElem_cons_succ] using this)
    simp only [listSum, Nat.mul_add]
    simp at h0
    omega
  | [], _ :: _, _, hl, _ => by simp at hl
  | _ :: _, [], _, hl, _ => by simp at hl

/-- If every month on its own reaches 110 %, so does the quotient of the
averages; the converse fails (see the worked case below). -/
theorem monthly_imp_average (f : Figures) (h12 : f.hqla.length = 12)
    (h12' : f.netOutflows.length = 12)
    (h : ∀ i (ha : i < f.hqla.length) (hb : i < f.netOutflows.length),
      atLeastRate f.hqla[i] f.netOutflows[i] 11000) :
    meetsAverageLiquidity f :=
  ⟨h12, h12', listSum_le_of_pointwise _ _ _ (by omega) h⟩

/-- The simplified regime is open only to categories 4 and 5. -/
theorem only_small_banks (cat : Category) (s g : Figures) (h : conditionsMet cat s g) :
    cat = .c4 ∨ cat = .c5 := h.1

/-! ## Worked cases (invented figures)

Bank L, category 5: balance sheet CHF 1 billion, goodwill CHF 10 million,
participations CHF 20 million, off-balance-sheet CHF 30 million: denominator
CHF 1 billion. Kernkapital CHF 85 million: 8,5 %. -/
def bankL : Figures :=
  { tier1 := 85000000, balanceSheetTotal := 1000000000, goodwill := 10000000,
    participations := 20000000, offBalanceSheet := 30000000,
    hqla := List.replicate 12 120000000, netOutflows := List.replicate 12 100000000,
    stableFunding := 900000000, customerLoans := 850000000 }

#guard simplifiedExposure bankL == 1000000000
#guard decide (conditionsMet .c5 bankL bankL)
-- The same bank as category 3 cannot use the regime.
#guard !decide (conditionsMet .c3 bankL bankL)
-- With Kernkapital of CHF 75 million (7,5 %) it fails the 8 %.
#guard !decide (conditionsMet .c5 { bankL with tier1 := 75000000 } bankL)

/-- Averages versus monthly ratios: eleven months at 120 % of an outflow of
100 and one month at 100 % of an outflow of 200 give 1520 / 1300 = 117 % on
average, although one month is below 110 %. -/
def bankM : Figures :=
  { bankL with hqla := List.replicate 11 120 ++ [200],
               netOutflows := List.replicate 11 100 ++ [200] }
#guard decide (meetsAverageLiquidity bankM)
#guard !decide (atLeastRate 200 200 11000)

-- Art. 47d: a bank that lost the conditions keeps the regime for the period.
#guard mayStillUseSimplifications false 10
#guard !mayStillUseSimplifications false 13
#guard mayStillUseSimplifications false 13 (periodMonths := 18)

/-- Every provision formalized here is in force in the generated structure of
the ERV. -/
theorem leverage_provisions_in_force :
    Gen.ERV.act.allInForce
      [("42", "1/a"), ("42a", "1"), ("47a", ""), ("47b", "1"), ("47b", "1/a"), ("47b", "1/b"),
       ("47b", "1/c"), ("47b", "2/a"), ("47b", "2/b"), ("47b", "3/a"), ("47b", "3/b"),
       ("47b", "4/a"), ("47b", "4/b"), ("47c", "a"), ("47c", "b"), ("47c", "c"), ("47d", "3")]
      = true := by
  decide +kernel

end SwissLaw.ERV.Leverage
