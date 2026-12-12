import SwissLaw.Money
import SwissLaw.FINIG.Capital
import SwissLaw.Gen.FINIG
import SwissLaw.Gen.FINIV
import SwissLaw.Gen.FINIV_FINMA

/-!
# Portfolio managers and trustees — FINIG Art. 17–23, FINIV Art. 19–31, FINIV-FINMA Art. 1–4

ROADMAP 50. `SwissLaw.FINIG.Capital` has the 100 000-franc capital and the
quarter-of-fixed-costs own funds. This module adds the rest of the
ordinance's numbers and conditions:

* when the activity is commercial (FINIV Art. 19);
* the managers: two qualified persons, or one with continuity assured
  (FINIG Art. 20, FINIV Art. 25);
* organisation: joint signature, a supervisory body on request above ten
  full-time posts or 5 million of gross income, and the relief from
  independent risk control below five posts or 2 million (FINIV Art. 23, 26);
* eligible own funds: subordinated loans amortised by a fifth a year over
  their last five years (FINIV Art. 29–30);
* professional liability insurance counting for up to half of the own funds,
  net of the deductible, if the policy meets FINIV-FINMA Art. 1.
-/

namespace SwissLaw.FINIG.PortfolioManagers

open SwissLaw SwissLaw.FINIG.Capital

/-! ## Commercial activity (FINIV Art. 19) -/

/-- One calendar year of activity, excluding work for the persons of Art. 2
Abs. 2 Bst. a, b, d and e FINIG (FINIV Art. 19 Abs. 2). -/
structure Year where
  grossIncome : CHF
  /-- Lasting relationships taken up during the year. -/
  relationshipsStarted : Nat
  /-- Lasting relationships maintained during the year. -/
  relationshipsMaintained : Nat
  /-- The largest amount of third-party assets under unlimited power of
  disposal at any time. -/
  peakAssets : CHF
  deriving Repr

/-- **FINIV Art. 19 Abs. 1.** «a. damit pro Kalenderjahr einen Bruttoertrag von
mehr als 50 000 Franken erzielen; b. pro Kalenderjahr mit mehr als 20
Vertragsparteien Geschäftsbeziehungen aufnehmen, die sich nicht auf eine
einmalige Tätigkeit beschränken, oder pro Kalenderjahr mindestens 20 solche
Beziehungen unterhalten; oder c. unbefristete Verfügungsmacht über fremde
Vermögenswerte haben, die zu einem beliebigen Zeitpunkt 5 Millionen Franken
überschreiten.» -/
def Year.commercial (y : Year) : Bool :=
  decide (50000 < y.grossIncome) || decide (20 < y.relationshipsStarted) ||
    decide (20 ≤ y.relationshipsMaintained) || decide (5000000 < y.peakAssets)

/-- The two counts of Bst. b differ by one: twenty new relationships do not
make the activity commercial, twenty maintained ones do. -/
theorem twenty_edge :
    Year.commercial ⟨50000, 20, 19, 5000000⟩ = false ∧
    Year.commercial ⟨50000, 0, 20, 5000000⟩ = true := by decide

/-- Relationships taken up and still held at the end of the year are
maintained; the first count only matters for relationships ended within the
year. -/
theorem started_subsumed (y : Year) (h : y.relationshipsStarted ≤ y.relationshipsMaintained)
    (hs : 20 < y.relationshipsStarted) : decide (20 ≤ y.relationshipsMaintained) = true := by
  simp; omega

/-! ## Managers (FINIG Art. 20, FINIV Art. 25) -/

/-- A manager when taking up the position. -/
structure Manager where
  yearsExperience : Nat
  trainingHours : Nat
  /-- **FINIV Art. 25 Abs. 2.** «In begründeten Fällen kann die FINMA Ausnahmen
  von diesen Anforderungen gewähren.» -/
  exemption : Bool := false
  deriving Repr

/-- **FINIV Art. 25 Abs. 1.** «a. eine Berufserfahrung von fünf Jahren … und b.
eine Ausbildung von mindestens 40 Stunden». -/
def Manager.qualified (m : Manager) : Bool :=
  (decide (5 ≤ m.yearsExperience) && decide (40 ≤ m.trainingHours)) || m.exemption

/-- **FINIG Art. 20 Abs. 1–2.** «mindestens zwei qualifizierten Personen», or one
«wenn nachgewiesen wird, dass die ordnungsgemässe Fortführung des
Geschäftsbetriebs gewährleistet ist». -/
def managementOk (ms : List Manager) (continuityShown : Bool) : Bool :=
  let q := (ms.filter (·.qualified)).length
  decide (2 ≤ q) || (decide (q = 1) && continuityShown)

/-- Unqualified managers never make up for a missing qualified one. -/
theorem unqualified_irrelevant (ms : List Manager) (c : Bool) (m : Manager)
    (h : m.qualified = false) : managementOk (m :: ms) c = managementOk ms c := by
  simp [managementOk, h]

/-! ## Organisation (FINIV Art. 23, 26) -/

/-- Size of the firm. `fte`: full-time posts. -/
structure Size where
  fte : Nat
  grossIncome : CHF
  deriving Repr

/-- **FINIV Art. 23 Abs. 3 Bst. a.** «zehn oder mehr Vollzeitstellen oder einen
jährlichen Bruttoertrag von mehr als 5 Millionen Franken»: FINMA may require a
supervisory body (if also Bst. b, the kind and extent of activity). -/
def boardMayBeRequired (s : Size) (activityRequires : Bool) : Bool :=
  (decide (10 ≤ s.fte) || decide (5000000 < s.grossIncome)) && activityRequires

/-- **FINIV Art. 26 Abs. 2–3.** Risk management and internal control need not
be independent of income-generating activities with «fünf oder weniger
Vollzeitstellen oder einen jährlichen Bruttoertrag von weniger als 2 Millionen
Franken» and «ein Geschäftsmodell ohne erhöhte Risiken», the size reached «in
zwei von drei vergangenen Geschäftsjahren» or planned. -/
def Size.small (s : Size) : Bool := decide (s.fte ≤ 5) || decide (s.grossIncome < 2000000)

def independenceWaived (past : List Size) (planned : Option Size) (elevatedRisk : Bool) : Bool :=
  let years := past.take 3
  let smallYears := (years.filter (·.small)).length
  (decide (2 ≤ smallYears) || (planned.map (·.small)).getD false) && !elevatedRisk

/-- **FINIV Art. 26 Abs. 4.** An independent internal audit may be required if
there is a supervisory body and gross income exceeds 10 million. -/
def internalAuditMayBeRequired (hasBoard : Bool) (grossIncome : CHF) (activityRequires : Bool) : Bool :=
  hasBoard && decide (10000000 < grossIncome) && activityRequires

/-- A firm of eight posts and 3 million of income is in neither band: no relief
from independence, and no supervisory body may be required. -/
theorem middle_band :
    Size.small ⟨8, 3000000⟩ = false ∧ boardMayBeRequired ⟨8, 3000000⟩ true = false := by decide

/-- A firm with few posts but large income is small for the relief and large
enough for a supervisory body: the two tests use «oder». -/
theorem both_at_once :
    Size.small ⟨4, 6000000⟩ = true ∧ boardMayBeRequired ⟨4, 6000000⟩ true = true := by decide

/-- **FINIV Art. 37 Abs. 5** (managers of collective assets). FINMA may grant
exceptions «insbesondere wenn das Unternehmen zehn oder weniger Vollzeitstellen
oder einen jährlichen Bruttoertrag von weniger als 5 Millionen Franken aufweist». -/
def Size.smallCollective (s : Size) : Bool := decide (s.fte ≤ 10) || decide (s.grossIncome < 5000000)

/-- The size line of ten posts and 5 million is drawn twice in the FINIV, with
the ends the other way round (ROADMAP 126). Art. 23 Abs. 3 Bst. a counts ten posts
as large («zehn oder mehr»), Art. 37 Abs. 5 as small («zehn oder weniger»). On
income, Art. 23 needs «mehr als», Art. 37 «weniger als» 5 million. This is a
difference of style, not a conflict: the articles govern different licence
holders, Art. 37 Abs. 5 gives examples («insbesondere») of a discretionary
exception, and both tests use «oder», so they are no partition even away from
the edges (`both_at_once`). The small-firm tests of Art. 26 Abs. 2 Bst. a and
GwV-FINMA Art. 75 Abs. 1 Bst. a use the style of Art. 37 (posts inclusive,
income exclusive). -/
theorem ten_posts_both_sides :
    Size.smallCollective ⟨10, 0⟩ = true ∧ boardMayBeRequired ⟨10, 0⟩ true = true := by decide

/-- On income alone, exactly 5 million is the one amount that neither article's
test reaches. -/
theorem five_million_neither_side (x : CHF) :
    (decide (5000000 < x) || decide (x < 5000000)) = false ↔ x = 5000000 := by
  simp; omega

/-! ## Own funds (FINIV Art. 29–31, FINIV-FINMA Art. 1, 3) -/

/-- **FINIV Art. 29 Abs. 3 and Art. 30 Bst. c.** A subordinated loan counts if
its term is at least five years; «pro Jahr 20 Prozent des ursprünglichen
Nominalbetrags für die letzten fünf Jahre vor der Rückzahlung» is deducted.
Reading adopted [FINIV Art. 30 Bst. c]: with `yearsLeft` whole years to repayment, a fifth counts for
each, up to five. -/
def loanCounts (nominal : CHF) (originalTermYears yearsLeft : Nat) : CHF :=
  if originalTermYears < 5 then 0 else nominal * min yearsLeft 5 / 5

theorem loan_full_then_falling :
    loanCounts 1000000 10 7 = 1000000 ∧ loanCounts 1000000 10 3 = 600000 ∧
    loanCounts 1000000 10 0 = 0 ∧ loanCounts 1000000 4 4 = 0 := by decide

/-- **FINIV-FINMA Art. 1 Abs. 1.** The policy conditions for the insurance to
count. -/
structure Policy where
  /-- Bst. a: with an insurer supervised under the VAG. -/
  supervisedInsurer : Bool
  /-- Bst. b: «Die Laufzeit beträgt mindestens ein Jahr.» In days. -/
  termDays : Nat
  /-- Bst. c: «Die Kündigungsfrist beträgt mindestens 90 Tage.» -/
  noticeDays : Nat
  /-- Bst. d: run-off cover in years, for claims-made or occurrence policies. -/
  claimsOrOccurrence : Bool
  runOffYears : Nat
  /-- Bst. e with Abs. 2: covers every business area in the organisational
  documents. -/
  coversBusinessModel : Bool
  sumInsured : CHF
  /-- **Art. 3.** «Ein allfälliger Selbstbehalt ist … in Abzug zu bringen.» -/
  deductible : CHF
  deriving Repr

def Policy.eligible (p : Policy) : Bool :=
  p.supervisedInsurer && decide (365 ≤ p.termDays) && decide (90 ≤ p.noticeDays) &&
    (!p.claimsOrOccurrence || decide (5 ≤ p.runOffYears)) && p.coversBusinessModel

/-- **FINIV Art. 31 Abs. 2.** «An die Hälfte der Eigenmittel angerechnet werden
können Berufshaftpflichtversicherungen». Reading adopted [FINIV Art. 31 Abs. 2]: the insurance, net
of the deductible, covers at most half of the requirement. -/
def ownFundsMet (ownFunds fixedCosts : CHF) (p : Option Policy) : Bool :=
  let req := requiredOwnFunds fixedCosts
  let ins := match p with
    | some p => if p.eligible then min (p.sumInsured - p.deductible) (req / 2) else 0
    | none => 0
  decide (req ≤ ownFunds + ins)

/-- Insurance never replaces more than half: own funds below half the
requirement always fail. -/
theorem half_needed (o f : CHF) (p : Option Policy)
    (h : 2 * o + 1 < requiredOwnFunds f) : ownFundsMet o f p = false := by
  simp only [ownFundsMet]
  cases p with
  | none => simp; omega
  | some q =>
    by_cases he : q.eligible = true
    · simp only [he, ite_true, decide_eq_false_iff_not]; have := Nat.min_le_right (q.sumInsured - q.deductible) (requiredOwnFunds f / 2); omega
    · simp only [he]; simp; omega

/-- A deductible reduces the cover: with 1 million of fixed costs (requirement
250 000), 125 000 own funds and a 200 000 policy pass; with a 100 000
deductible they fail. -/
example :
    let p : Policy := ⟨true, 365, 90, false, 0, true, 200000, 0⟩
    ownFundsMet 125000 1000000 (some p) = true ∧
    ownFundsMet 125000 1000000 (some { p with deductible := 100000 }) = false := by decide

/-- A policy with 60 days' notice does not count at all. -/
example : ownFundsMet 125000 1000000 (some ⟨true, 365, 60, false, 0, true, 200000, 0⟩) = false := by
  decide

/-- Every provision cited in this module is in force. -/
theorem portfolio_managers_provisions_in_force :
    SwissLaw.Gen.FINIG.act.allInForce [("20", "1"), ("20", "2"), ("22", "2"), ("23", "")] = true ∧
    SwissLaw.Gen.FINIV.act.allInForce
      [("19", "1"), ("19", "2"), ("23", "3"), ("25", "1"), ("25", "2"), ("26", "2"), ("26", "3"),
       ("26", "4"), ("29", "3"), ("30", ""), ("31", "2")] = true ∧
    SwissLaw.Gen.FINIV_FINMA.act.allInForce [("1", "1"), ("1", "2"), ("3", "")] = true := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.FINIG.PortfolioManagers
