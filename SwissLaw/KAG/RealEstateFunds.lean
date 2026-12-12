import SwissLaw.Money
import SwissLaw.Gen.KKV

/-!
# Risk spreading of real-estate funds and other funds — KKV Art. 86–89, 96, 100

ROADMAP 53. `SwissLaw.KAG.Diversification` covers securities funds (KKV Art.
78–83). This module covers:

* real-estate funds: what kind of property a building is by its commercial
  income (Art. 86 Abs. 2), at least ten properties, none above 25 %, the caps
  by asset class (Art. 87), and the average encumbrance of a third, half for a
  time (Art. 96 Abs. 1–1bis), with committed credit lines counted against it
  (Art. 89 Abs. 3);
* other funds for traditional and for alternative investments: borrowing,
  pledging and total exposure (Art. 100).

Amounts are in francs; shares in basis points where the text gives percent.
-/

namespace SwissLaw.KAG.RealEstateFunds

open SwissLaw

/-! ## Kinds of building (Art. 86 Abs. 2) -/

inductive Use where
  | residential
  | commercial
  | mixed
  deriving Repr, DecidableEq

/-- **KKV Art. 86 Abs. 2 Bst. b–c.** Commercial «wenn der Ertrag daraus
mindestens 60 Prozent des Liegenschaftsertrages ausmacht»; mixed «wenn der
Ertrag aus dem kommerziellen Anteil mehr als 20 Prozent, aber weniger als 60
Prozent des Liegenschaftsertrages ausmacht». Reading adopted [KKV Art. 86 Abs. 2 Bst. a]: a building with
at most 20 % commercial income is residential (Bst. a), the text gives no
figure for it. -/
def classify (commercialIncome totalIncome : CHF) : Use :=
  if 100 * commercialIncome ≥ 60 * totalIncome then .commercial
  else if 100 * commercialIncome > 20 * totalIncome then .mixed
  else .residential

theorem classify_edges :
    classify 60 100 = .commercial ∧ classify 59 100 = .mixed ∧
    classify 21 100 = .mixed ∧ classify 20 100 = .residential := by decide

/-! ## Spreading and caps (Art. 87) -/

/-- The fund's assets by class, in francs. -/
structure Assets where
  /-- Market value of each property (Art. 87 Abs. 1 counts estates built on
  the same principles and adjoining plots as one; the caller aggregates). -/
  properties : List CHF
  /-- Abs. 3 Bst. a: building land, demolition objects, buildings under
  construction (included in `properties`). -/
  buildingLand : CHF
  /-- Bst. b: building-right properties (included in `properties`). -/
  buildingRights : CHF
  /-- Bst. c: mortgage notes and other contractual liens. -/
  mortgages : CHF
  /-- Bst. d: units of other real-estate funds and companies. -/
  fundUnits : CHF
  /-- Everything else (cash, short-term securities). -/
  other : CHF
  deriving Repr

def Assets.total (a : Assets) : CHF :=
  a.properties.foldr (· + ·) 0 + a.mortgages + a.fundUnits + a.other

/-- `x` is at most `p` percent of `t`. -/
def atMost (p x t : Nat) : Bool := decide (100 * x ≤ p * t)

/-- **KKV Art. 87 Abs. 1–4.** -/
def Assets.compliant (a : Assets) : Bool :=
  let t := a.total
  decide (10 ≤ a.properties.length) &&
    a.properties.all (atMost 25 · t) &&
    atMost 30 a.buildingLand t && atMost 30 a.buildingRights t &&
    atMost 10 a.mortgages t && atMost 25 a.fundUnits t &&
    atMost 40 (a.buildingLand + a.buildingRights) t

/-- Ten equal properties comply; nine never do, however spread. -/
theorem ten_needed :
    ({ properties := List.replicate 10 10, buildingLand := 0, buildingRights := 0,
       mortgages := 0, fundUnits := 0, other := 0 } : Assets).compliant = true ∧
    ({ properties := List.replicate 9 10, buildingLand := 0, buildingRights := 0,
       mortgages := 0, fundUnits := 0, other := 10 } : Assets).compliant = false := by decide

/-- The joint cap of Abs. 4 binds before the single ones: 30 % building land and
30 % building rights each pass Abs. 3 but together fail Abs. 4. -/
theorem joint_cap_binds :
    atMost 30 30 100 = true ∧ atMost 40 (30 + 30) 100 = false := by decide

/-- With ten properties, the 25 % cap never binds for an equal split; it binds
when one property dominates. -/
theorem one_dominant :
    ({ properties := 30 :: List.replicate 9 8, buildingLand := 0, buildingRights := 0,
       mortgages := 0, fundUnits := 0, other := 0 } : Assets).compliant = false := by decide

/-! ## Encumbrance (Art. 89 Abs. 3, Art. 96 Abs. 1–1bis) -/

/-- **KKV Art. 96 Abs. 1.** «… darf die Belastung aller Grundstücke im
Durchschnitt nicht mehr als ein Drittel des Verkehrswertes betragen.» Abs.
1bis: temporarily up to half if the fund regulations provide for it and the
investors' interests are safeguarded. **Art. 89 Abs. 3**: committed credit
lines «sind der Höchstgrenze der zulässigen Verpfändung … anzurechnen». -/
def encumbranceOk (marketValue pledged creditLines : CHF) (temporaryRaise : Bool) : Bool :=
  let used := pledged + creditLines
  if temporaryRaise then decide (2 * used ≤ marketValue) else decide (3 * used ≤ marketValue)

/-- **KKV Art. 89 Abs. 3.** Credit lines count as liquid means only «bis zu 10
Prozent des Nettofondsvermögens». -/
def liquidCreditLines (lines nav : CHF) : CHF := min lines (nav / 10)

/-- A committed credit line can tip a fund over the third. -/
theorem credit_line_counts :
    encumbranceOk 300 100 0 false = true ∧ encumbranceOk 300 100 1 false = false ∧
    encumbranceOk 300 100 1 true = true := by decide

/-! ## Other funds (Art. 100) -/

inductive OtherFund where
  | traditional
  | alternative
  deriving Repr, DecidableEq

/-- **KKV Art. 100 Abs. 1–2.** Borrowing, pledging and total exposure, in percent
of the net fund assets. -/
structure Limits where
  borrowing : Nat
  pledging : Nat
  exposure : Nat
  deriving Repr, DecidableEq

def limits : OtherFund → Limits
  | .traditional => ⟨25, 60, 225⟩
  | .alternative => ⟨50, 100, 600⟩

/-- A fund's position, in francs. -/
structure Position where
  nav : CHF
  borrowed : CHF
  pledged : CHF
  exposure : CHF
  deriving Repr

def Position.within (k : OtherFund) (p : Position) : Bool :=
  let l := limits k
  atMost l.borrowing p.borrowed p.nav && atMost l.pledging p.pledged p.nav &&
    atMost l.exposure p.exposure p.nav

/-- Every traditional fund's position is also allowed to an alternative fund. -/
theorem alternative_wider (p : Position) (h : p.within .traditional = true) :
    p.within .alternative = true := by
  simp [Position.within, limits, atMost] at h ⊢
  obtain ⟨⟨a, b⟩, c⟩ := h
  have a := of_decide_eq_true a; have b := of_decide_eq_true b; have c := of_decide_eq_true c
  exact ⟨⟨decide_eq_true (by omega), decide_eq_true (by omega)⟩, decide_eq_true (by omega)⟩

/-- Every provision cited in this module is in force. -/
theorem real_estate_provisions_in_force :
    SwissLaw.Gen.KKV.act.allInForce
      [("86", "2"), ("87", "1"), ("87", "2"), ("87", "3"), ("87", "4"), ("89", "3"),
       ("96", "1"), ("96", "1bis"), ("100", "1"), ("100", "2")] = true := by
  decide +kernel

end SwissLaw.KAG.RealEstateFunds
