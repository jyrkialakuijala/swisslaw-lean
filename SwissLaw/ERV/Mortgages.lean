import SwissLaw.Money
import SwissLaw.Gen.Upcoming2027.ERV

/-!
# Grundpfandgesicherte Positionen — ERV Art. 72a–72e, Anhang 3 Ziff. 3 (2027)

The risk weights of positions secured by real estate by loan-to-value band
(ROADMAP 13), in the version of the ERV in force from 1 January 2027: the
loan-to-value ratio (Art. 72a), the bands of Anhang 3 Ziff. 3, the weights when
the conditions are not met (Art. 72c Abs. 5), subordinated claims (Abs. 6) and
construction loans (Art. 72e).

The bands of Ziff. 3 are the same in the version of 2025; Ziff. 5.2 changes.
Whether the conditions of Art. 72c Abs. 1–3 hold (enforceability, prudent
lending value, affordability, own funds, amortisation) is an input.
Weights and ratios are in basis points.
-/

namespace SwissLaw.ERV.Mortgages

/-- The four kinds of property of Ziff. 3.1–3.4. -/
inductive Use
  /-- 3.1 «Selbstgenutzte Wohnliegenschaften». -/
  | ownResidential
  /-- 3.2 «Übrige Wohnliegenschaften». -/
  | otherResidential
  /-- 3.3 «Selbstgenutzte Gewerbeliegenschaften». -/
  | ownCommercial
  /-- 3.4 «Übrige Gewerbeliegenschaften». -/
  | otherCommercial
  deriving DecidableEq, Repr

/-- **Art. 72a ERV.** «Der Belehnungsgrad des Grundpfandes ist das Verhältnis
zwischen dem ausstehenden Kredit und den noch nicht als Kredit ausgezahlten
Teilen aller Kreditzusagen einerseits und dem ursprünglichen Belehnungswert des
Grundpfandes andererseits» (Abs. 1); «Allfällige gleich- oder vorrangige
Forderungen sind bei der Berechnung des Belehnungsgrads einzurechnen» (Abs. 4).
In basis points, rounded up (the cautious direction: a higher ratio never
lowers a weight). -/
def ltv (outstanding undrawn priorOrEqual lendingValue : CHF) : BasisPoints :=
  ((outstanding + undrawn + priorOrEqual) * 10000 + lendingValue - 1) / lendingValue

/-- **Anhang 3 Ziff. 3 ERV.** The weight of the band, in percent; for 3.3 the
counterparty's weight caps or replaces it («60 % oder Risikogewicht der
Gegenpartei, falls dieses tiefer ist»; above 60 %: «Risikogewicht der
Gegenpartei»). «bis 50 Prozent» includes 50 %; «über 50 Prozent bis 60 Prozent»
starts above it. -/
def bandPct (u : Use) (l : BasisPoints) (counterpartyPct : Nat) : Nat :=
  match u with
  | .ownResidential =>
    if l ≤ pct 50 then 20 else if l ≤ pct 60 then 25 else if l ≤ pct 80 then 35
    else if l ≤ pct 90 then 45 else if l ≤ pct 100 then 55 else 75
  | .otherResidential =>
    if l ≤ pct 50 then 30 else if l ≤ pct 60 then 35 else if l ≤ pct 70 then 55
    else if l ≤ pct 80 then 60 else if l ≤ pct 90 then 75 else if l ≤ pct 100 then 85 else 110
  | .ownCommercial => if l ≤ pct 60 then min 60 counterpartyPct else counterpartyPct
  | .otherCommercial => if l ≤ pct 60 then 70 else if l ≤ pct 80 then 100 else 115

/-- The counterparty of Art. 72c Abs. 5 Bst. a. -/
inductive Borrower
  | naturalPerson
  | sme
  /-- Any other counterparty, with its own weight in percent. -/
  | other (weightPct : Nat)
  deriving DecidableEq, Repr

/-- **Art. 72c Abs. 5 ERV.** The weight when the conditions of Abs. 1–3 are not
met: for own-occupied property «1. natürliche Personen: 75 Prozent, 2. KMU: 85
Prozent, … 3. alle anderen Gegenparteien: das Risikogewicht der Gegenpartei»;
for property not occupied by the owner, 150 %. (The reservation of Art. 70
Abs. 4 for SMEs is not modelled.) -/
def fallbackPct (u : Use) (b : Borrower) : Nat :=
  match u with
  | .ownResidential | .ownCommercial =>
    match b with | .naturalPerson => 75 | .sme => 85 | .other w => w
  | .otherResidential | .otherCommercial => 150

/-- The counterparty's own weight, for Ziff. 3.3. -/
def Borrower.weightPct : Borrower → Nat
  | .naturalPerson => 75
  | .sme => 85
  | .other w => w

/-- The lowest weight of the table of a use (Ziff. 3.1–3.4 «jeweils tiefsten»). -/
def lowestPct (u : Use) (b : Borrower) : Nat := bandPct u 0 b.weightPct

/-- A position secured by real estate. -/
structure Position where
  use : Use
  borrower : Borrower
  ltv : BasisPoints
  /-- Art. 72c Abs. 1–3 are met (and Abs. 2 for property abroad). -/
  conditionsMet : Bool
  /-- A subordinated claim (Abs. 6). -/
  subordinated : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 72c ERV.** The risk weight in basis points.

- Abs. 1: the weight of the band, if the conditions are met;
- Abs. 5: otherwise the fallback weight;
- Abs. 6: for a subordinated claim «mit dem Faktor 1,25 multipliziert …, ausser
  es entspricht dem nach Anhang 3 Ziffern 3.1–3.4 jeweils tiefsten
  Risikogewicht», and «höchstens dem Risikogewicht nach Absatz 5». -/
def weight (p : Position) : BasisPoints :=
  if !p.conditionsMet then pct (fallbackPct p.use p.borrower)
  else
    let w := bandPct p.use p.ltv p.borrower.weightPct
    if p.subordinated && w != lowestPct p.use p.borrower then
      min (pct w * 5 / 4) (pct (fallbackPct p.use p.borrower))
    else pct w

/-- A weight built from a base and increments above thresholds: the form used
to prove that the tables rise. -/
def steps (base : Nat) (incs : List (Nat × Nat)) (l : Nat) : Nat :=
  base + (incs.map fun ti => if l ≤ ti.1 then 0 else ti.2).sum

theorem steps_mono (base : Nat) (incs : List (Nat × Nat)) {l l' : Nat} (h : l ≤ l') :
    steps base incs l ≤ steps base incs l' := by
  induction incs with
  | nil => simp [steps]
  | cons ti rest ih =>
    simp only [steps, List.map_cons, List.sum_cons] at *
    have : (if l ≤ ti.1 then 0 else ti.2) ≤ (if l' ≤ ti.1 then 0 else ti.2) := by
      by_cases h1 : l ≤ ti.1
      · simp [h1]
      · have : ¬ l' ≤ ti.1 := by omega
        simp [h1, this]
    omega

/-- Each table, as increments. -/
def stepsOf (u : Use) (c : Nat) : Nat × List (Nat × Nat) :=
  match u with
  | .ownResidential => (20, [(5000, 5), (6000, 10), (8000, 10), (9000, 10), (10000, 20)])
  | .otherResidential => (30, [(5000, 5), (6000, 20), (7000, 5), (8000, 15), (9000, 10), (10000, 25)])
  | .ownCommercial => (min 60 c, [(6000, c - min 60 c)])
  | .otherCommercial => (70, [(6000, 30), (8000, 15)])

theorem band_eq_steps (u : Use) (l : BasisPoints) (c : Nat) :
    bandPct u l c = steps (stepsOf u c).1 (stepsOf u c).2 l := by
  cases u
  · simp only [bandPct, stepsOf, steps, pct, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil]
    by_cases a : l ≤ 5000 <;> by_cases b : l ≤ 6000 <;> by_cases d : l ≤ 8000 <;>
      by_cases e : l ≤ 9000 <;> by_cases f : l ≤ 10000 <;> simp [a, b, d, e, f] <;> omega
  · simp only [bandPct, stepsOf, steps, pct, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil]
    by_cases a : l ≤ 5000 <;> by_cases b : l ≤ 6000 <;> by_cases d : l ≤ 7000 <;>
      by_cases e : l ≤ 8000 <;> by_cases f : l ≤ 9000 <;> by_cases g : l ≤ 10000 <;>
      simp [a, b, d, e, f, g] <;> omega
  · simp only [bandPct, stepsOf, steps, pct, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil]
    by_cases a : l ≤ 6000 <;> simp [a] <;> omega
  · simp only [bandPct, stepsOf, steps, pct, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil]
    by_cases a : l ≤ 6000 <;> by_cases b : l ≤ 8000 <;> simp [a, b] <;> omega

/-- The weight of each table never falls as the loan-to-value ratio rises. -/
theorem band_mono (u : Use) (c : Nat) {l l' : BasisPoints} (h : l ≤ l') :
    bandPct u l c ≤ bandPct u l' c := by
  rw [band_eq_steps, band_eq_steps]
  exact steps_mono _ _ h

/-- A subordinated claim never weighs less than the same claim unsubordinated. -/
theorem subordinated_not_lighter (p : Position) (hm : p.conditionsMet = true)
    (hc : bandPct p.use p.ltv p.borrower.weightPct ≤ fallbackPct p.use p.borrower) :
    weight { p with subordinated := false } ≤ weight { p with subordinated := true } := by
  simp only [weight, hm, Bool.not_true, Bool.false_eq_true, ite_false, Bool.false_and,
    Bool.true_and]
  split
  · simp only [pct] at *; omega
  · exact Nat.le_refl _

example : weight ⟨.ownResidential, .naturalPerson, pct 50, true, false⟩ = pct 20 := by decide
example : weight ⟨.ownResidential, .naturalPerson, 5001, true, false⟩ = pct 25 := by decide
example : weight ⟨.otherResidential, .naturalPerson, pct 75, true, false⟩ = pct 60 := by decide
/-- Subordinated, 60 % × 1.25 = 75 %. -/
example : weight ⟨.otherResidential, .naturalPerson, pct 75, true, true⟩ = pct 75 := by decide
/-- Subordinated at the lowest band: no surcharge. -/
example : weight ⟨.otherResidential, .naturalPerson, pct 40, true, true⟩ = pct 30 := by decide
/-- Subordinated, own-occupied above 100 %: 75 % × 1.25, capped at the 75 % of Abs. 5. -/
example : weight ⟨.ownResidential, .naturalPerson, pct 110, true, true⟩ = pct 75 := by decide
/-- Own-occupied commercial with a counterparty of 50 %: the lower one. -/
example : weight ⟨.ownCommercial, .other 50, pct 55, true, false⟩ = pct 50 := by decide
/-- Conditions not met, rented flats: 150 %. -/
example : weight ⟨.otherResidential, .naturalPerson, pct 40, false, false⟩ = pct 150 := by decide

/-- A loan of 800 000 with 50 000 undrawn on a property valued at 1 000 000: 85 %. -/
example : ltv 800000 50000 0 1000000 = pct 85 := by decide

/-! ## Construction loans — Art. 72e -/

/-- **Art. 72e ERV.** Construction loans and loans for building land.

- Abs. 2: for own-occupied homes, Ziff. 3.1 if the conditions of Art. 72c
  Abs. 1 Bst. b–f are met, otherwise Art. 72c Abs. 5 Bst. a;
- Abs. 3: for homes not occupied by the owner, «mit 100 Prozent zu gewichten,
  sofern die Anforderungen nach Artikel 72c Absatz 1 Buchstaben b−f erfüllt sind
  und der Belehnungsgrad maximal 70 Prozent beträgt. In allen anderen Fällen
  sind sie mit 150 Prozent zu gewichten»;
- Abs. 4: own-occupied commercial property: Art. 72c Abs. 5 Bst. a.

Reading adopted [ERV Art. 72e]: construction loans for commercial property not occupied by
the owner fall under none of these paragraphs and are weighted 150 % as under
Art. 72c Abs. 5 Bst. b. -/
def constructionWeight (u : Use) (b : Borrower) (l : BasisPoints) (conditionsBtoF : Bool) :
    BasisPoints :=
  match u with
  | .ownResidential =>
    if conditionsBtoF then pct (bandPct .ownResidential l 0) else pct (fallbackPct u b)
  | .otherResidential => if conditionsBtoF && l ≤ pct 70 then pct 100 else pct 150
  | .ownCommercial => pct (fallbackPct u b)
  | .otherCommercial => pct 150

example : constructionWeight .otherResidential .naturalPerson (pct 70) true = pct 100 := by decide
example : constructionWeight .otherResidential .naturalPerson 7001 true = pct 150 := by decide

/-- Every provision cited in this module is in force on 1 January 2027. -/
theorem mortgages_provisions_in_force :
    Gen.Upcoming2027.ERV.act.allInForce
      [("72a", "1"), ("72a", "4"), ("72c", "1"), ("72c", "5"), ("72c", "6"), ("72e", "2"),
       ("72e", "3"), ("72e", "4")] = true := by
  decide +kernel

end SwissLaw.ERV.Mortgages
