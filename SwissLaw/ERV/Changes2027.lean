import SwissLaw.Money
import SwissLaw.Gen.ERV
import SwissLaw.Gen.Upcoming2027.ERV
import SwissLaw.ERV.Mortgages
import SwissLaw.ERV.Concentration
import SwissLaw.ERV.LargeExposurePositions

/-!
# The ERV changes of 1 January 2027 and the formalized rules they move

ROADMAP 83. AS 2026 207 amends the ERV and its Anhänge 3 and 9. Three provisions enter into force
on 1 January 2029 (Art. 32 Abs. 1 Bst. c and 2bis, Art. 66 Abs. 6: see
`Gen.FinmaProjects`). The others, from 1 January 2027, are listed in
`changes` with the formalized rule each moves and what in it changes; the
theorems below state the effect of each change on its parameter.

* **Art. 72a Abs. 1**, the loan-to-value ratio: the numerator counts «den noch
  nicht als Kredit ausgezahlten Teilen aller Kreditzusagen» instead of «allen
  Kreditzusagen». `Mortgages.ltv` formalizes the 2027 wording; the ratio can
  only fall (`ltv_2027_le`).
* **Art. 100 Abs. 5**, the twenty largest positions reported each year: the
  exemptions grow from «Zentralbanken und Zentralregierungen» to «Zentralbanken,
  Zentralregierungen, supranationalen Organisationen und von der FINMA
  bezeichneten weiteren Gegenparteien» (`top20_exempt_grows`).
* **Art. 100 Abs. 5bis–5quater and 6**, positions towards banks: formalized
  ahead in `Concentration.interbankReport2027` (10 million francs or 4 %, ten or
  twenty foreign counterparties).
* **Art. 71b Abs. 2**, foreign covered bonds that do not meet Abs. 1: «wie
  Forderungen gegenüber ihren Emittenten zu behandeln» (`coveredBondWeight`).
* **Anhang 3 Ziff. 5.2–5.3**, defaulted positions: the weights (100 %, 150 %)
  and the 20 % threshold stay; «die grundpfandgesicherten Positionen nach den
  Ziffern 3.2–3.4 gelten für diesen Zweck als unbesichert», so the part of a
  defaulted mortgage loan weighted at 100 % or 150 % grows to the whole
  (`defaulted_mortgage_part_grows`).
* **Anhang 9 Ziff. 2**, the size buckets of the surcharge for systemically
  important banks: replaced (G1 «< 826 Mrd. CHF» … «bis zu 1591 Milliarden
  Franken»), formalized in `SystemicTable.sizeRows2027`.
* **Art. 5b Abs. 4, Art. 109 Abs. 6, Art. 115 Abs. 3**: FINMA's technical rules
  and the standards they follow; no parameter of a formalized rule.
-/

namespace SwissLaw.ERV.Changes2027

open SwissLaw

/-- What a change does to a formalized rule. -/
inductive Effect
  /-- A parameter or formula of a formalized rule changes. -/
  | parameter
  /-- A rule the project had not formalized, formalized here. -/
  | newRule
  /-- No parameter of a formalized rule: a delegation, a standard named. -/
  | none
  deriving DecidableEq, Repr

structure Change where
  /-- The provision of AS 2026 207 Ziff. I. -/
  provision : String
  effect : Effect
  /-- The Lean definitions it moves. -/
  rules : List String
  deriving Repr

def changes : List Change := [
  ⟨"Art. 5b Abs. 4", .none, []⟩,
  ⟨"Art. 71b Abs. 2", .newRule, ["Changes2027.coveredBondWeight"]⟩,
  ⟨"Art. 72a Abs. 1", .parameter, ["Mortgages.ltv"]⟩,
  ⟨"Art. 100 Abs. 5", .newRule, ["Changes2027.top20Exempt2027"]⟩,
  ⟨"Art. 100 Abs. 5bis, 5ter, 5quater und 6", .parameter, ["Concentration.interbankReport2027"]⟩,
  ⟨"Art. 109 Abs. 6", .none, []⟩,
  ⟨"Art. 115 Abs. 3 dritter Satz", .none, []⟩,
  ⟨"Anhang 3 Ziff. 5.2 und 5.3", .parameter, ["Changes2027.defaultedWeightedPart"]⟩,
  -- AS 2026 207 Ziff. II also replaces Anhang 9 Ziff. 2, the size buckets of the surcharge
  -- for systemically important banks (missing at first; found by the independent review of
  -- data/verify/modules/).
  ⟨"Anhang 9 Ziff. 2", .parameter, ["SystemicTable.sizeRows2027"]⟩]

/-- Six provisions of 2027 move a formalized rule or add one; three move none. -/
theorem effects :
    (changes.filter (·.effect != .none)).length = 6 ∧
    (changes.filter (·.effect == .none)).length = 3 := by decide

/-! ## Art. 72a Abs. 1: the loan-to-value ratio -/

/-- The ratio of the wording in force until 2026 read literally: the outstanding
loan and the whole of all credit commitments, drawn or not. -/
def ltv2026 (outstanding commitments priorOrEqual lendingValue : CHF) : BasisPoints :=
  Mortgages.ltv outstanding commitments priorOrEqual lendingValue

/-- The 2027 ratio counts only the undrawn parts of the commitments, which are at
most the commitments: the ratio can only fall, so the band of Anhang 3 Ziff. 3
can only stay or improve. -/
theorem ltv_2027_le (o undrawn commitments p lv : CHF) (h : undrawn ≤ commitments) :
    Mortgages.ltv o undrawn p lv ≤ ltv2026 o commitments p lv := by
  unfold ltv2026 Mortgages.ltv
  apply Nat.div_le_div_right
  have : (o + undrawn + p) * 10000 ≤ (o + commitments + p) * 10000 :=
    Nat.mul_le_mul_right _ (by omega)
  omega

/-- A loan of 800 000 drawn in full under a commitment of 800 000, on a property
lent against at 1 000 000: 160 % read literally, 80 % in 2027. -/
example : ltv2026 800000 800000 0 1000000 = pct 160 ∧ Mortgages.ltv 800000 0 0 1000000 = pct 80 := by
  decide

/-! ## Art. 100 Abs. 5: the twenty largest positions -/

inductive Counterparty
  | centralBank | centralGovernment | supranational | designatedByFinma | other
  deriving DecidableEq, Repr

/-- **Art. 100 Abs. 5 ERV (in force).** «ausgenommen Gesamtpositionen gegenüber
Zentralbanken und Zentralregierungen» -/
def top20Exempt2026 : Counterparty → Bool
  | .centralBank | .centralGovernment => true
  | _ => false

/-- **Art. 100 Abs. 5 ERV (2027).** «ausgenommen Gesamtpositionen gegenüber
Zentralbanken, Zentralregierungen, supranationalen Organisationen und von der
FINMA bezeichneten weiteren Gegenparteien» -/
def top20Exempt2027 : Counterparty → Bool
  | .other => false
  | _ => true

/-- Every counterparty exempt before is exempt in 2027; two kinds are added. -/
theorem top20_exempt_grows :
    (∀ c, top20Exempt2026 c = true → top20Exempt2027 c = true) ∧
    top20Exempt2026 .supranational = false ∧ top20Exempt2027 .supranational = true ∧
    top20Exempt2026 .designatedByFinma = false ∧ top20Exempt2027 .designatedByFinma = true := by
  refine ⟨?_, rfl, rfl, rfl, rfl⟩
  intro c; cases c <;> simp [top20Exempt2026, top20Exempt2027]

/-! ## Art. 71b Abs. 2: covered bonds that do not qualify -/

/-- **Art. 71b ERV (2027).** A foreign covered bond meeting Abs. 1 takes the
weight of Anhang 2 Ziff. 8; otherwise «Sind die Voraussetzungen nach Absatz 1
nicht erfüllt, so sind die Schuldverschreibungen wie Forderungen gegenüber ihren
Emittenten zu behandeln» (Abs. 2). -/
def coveredBondWeight (qualifies : Bool) (annex2Ziff8 issuer : BasisPoints) : BasisPoints :=
  if qualifies then annex2Ziff8 else issuer

/-- The covered-bond weight is the issuer's weight exactly when the bond does not
qualify, unless the two weights coincide. -/
theorem coveredBond_issuer (a i : BasisPoints) (h : a ≠ i) (q : Bool) :
    coveredBondWeight q a i = i ↔ q = false := by
  cases q <;> simp [coveredBondWeight, h]

/-! ## Anhang 3 Ziff. 5.2–5.3: defaulted positions -/

/-- **Anhang 3 Ziff. 5.2–5.3 ERV.** 100 % if the specific provisions are at least
20 % of the amount outstanding, else 150 % (unchanged in 2027). -/
def defaultedWeight (provisions outstanding : CHF) : BasisPoints :=
  if 5 * provisions ≥ outstanding then pct 100 else pct 150

/-- The part of a defaulted position weighted under Ziff. 5.2–5.3: the unsecured
part, net of specific provisions. In 2026 the part covered by a mortgage under
Ziff. 3.2–3.4 is secured; from 2027 «die grundpfandgesicherten Positionen nach
den Ziffern 3.2–3.4 gelten für diesen Zweck als unbesichert». -/
def defaultedWeightedPart (year2027 : Bool) (outstanding provisions mortgageCovered : CHF) : CHF :=
  if year2027 then outstanding - provisions else outstanding - provisions - mortgageCovered

theorem defaulted_mortgage_part_grows (o p m : CHF) :
    defaultedWeightedPart false o p m ≤ defaultedWeightedPart true o p m := by
  simp [defaultedWeightedPart]

/-- A defaulted mortgage loan of 1 000 000 with provisions of 100 000 (10 %, so
150 %), 700 000 of it within the mortgage bands: 200 000 weighted at 150 % until
2026, 900 000 from 2027. -/
example : defaultedWeight 100000 1000000 = pct 150 ∧
    defaultedWeightedPart false 1000000 100000 700000 = 200000 ∧
    defaultedWeightedPart true 1000000 100000 700000 = 900000 := by decide

/-! ## The provisions, in force now and in 2027 -/

/-- The paragraphs of 2026 that change are in force now; the 2027 ones
(Art. 71b Abs. 2, Art. 100 Abs. 5bis–5quater, Art. 109 Abs. 6) only in 2027. -/
theorem provisions :
    Gen.ERV.act.allInForce [("72a", "1"), ("100", "5"), ("100", "6"), ("115", "3")] = true ∧
    Gen.Upcoming2027.ERV.act.allInForce
      [("71b", "1"), ("71b", "2"), ("72a", "1"), ("100", "5"), ("100", "5bis"), ("100", "5ter"),
       ("100", "5quater"), ("100", "6"), ("109", "6"), ("115", "3")] = true ∧
    Gen.ERV.act.allInForce [("71b", "2")] = false ∧
    Gen.ERV.act.allInForce [("100", "5bis")] = false ∧
    Gen.ERV.act.allInForce [("109", "6")] = false := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.ERV.Changes2027
