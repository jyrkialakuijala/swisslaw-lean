import SwissLaw.Money
import SwissLaw.FIDLEG.Clients
import SwissLaw.FIDLEG.Conduct
import SwissLaw.Gen.FIDLEG
import SwissLaw.Gen.FIDLEV

/-!
# Appropriateness and suitability — FIDLEG Art. 10–14, FIDLEV Art. 16–17

ROADMAP 47. `SwissLaw.FIDLEG.Service.test` says which test a service needs.
This module carries the tests out.

* Appropriateness (Art. 11): the client's knowledge and experience, instrument
  by instrument.
* Suitability (Art. 12): at the level of the portfolio, against a risk profile
  and, for mandates and continuing advice, an agreed strategy (FIDLEV Art. 17
  Abs. 3). «Diese Kenntnisse und Erfahrungen beziehen sich auf die
  Finanzdienstleistung und nicht auf die einzelnen Transaktionen.»
* The outcomes of Art. 13–14: no test for execution only; the presumption for
  professional clients; a warning where the information does not suffice;
  advice against where the instrument is unsuitable; knowledge made up by
  explanation.

Reading adopted [FIDLEG Art. 12]: neither act sets a measure of portfolio risk. The module uses
a common one: risk classes 1–7 for instruments, a strategy that caps the
value-weighted average class and the share of classes 6–7. Any other measure
can replace `Strategy.allows`; the outcome logic does not depend on it.
-/

namespace SwissLaw.FIDLEG.Suitability

open SwissLaw.FIDLEG

/-! ## Appropriateness (Art. 11) -/

/-- **Art. 11 FIDLEG with FIDLEV Art. 16.** Knowledge and experience of the
client, or of the representative through whom the client acts. -/
structure Knowledge where
  client : Bool
  representative : Option Bool := none
  deriving Repr, DecidableEq

/-- **FIDLEV Art. 16.** «… berücksichtigt der Finanzdienstleister für die
Angemessenheits- und die Eignungsprüfung die Kenntnisse und Erfahrungen dieser
Person.» -/
def Knowledge.relevant (k : Knowledge) : Bool := k.representative.getD k.client

/-! ## Suitability (Art. 12, FIDLEV Art. 17) -/

/-- An agreed strategy (FIDLEV Art. 17 Abs. 3): average risk class in tenths
(e.g. 35 = 3.5), and the largest share of classes 6–7 in percent. -/
structure Strategy where
  maxAverageTenths : Nat
  maxHighRiskPercent : Nat
  deriving Repr, DecidableEq

/-- Holdings: (risk class 1–7, value). -/
abbrev Portfolio := List (Nat × CHF)

def Portfolio.value (p : Portfolio) : CHF := (p.map (·.2)).foldr (· + ·) 0
def Portfolio.weighted (p : Portfolio) : Nat := (p.map fun h => h.1 * h.2).foldr (· + ·) 0
def Portfolio.highRisk (p : Portfolio) : CHF := ((p.filter (·.1 ≥ 6)).map (·.2)).foldr (· + ·) 0

/-- The portfolio fits the strategy: average class and high-risk share within
the caps (compared without division). An empty portfolio fits. -/
def Strategy.allows (s : Strategy) (p : Portfolio) : Bool :=
  decide (10 * p.weighted ≤ s.maxAverageTenths * p.value) &&
    decide (100 * p.highRisk ≤ s.maxHighRiskPercent * p.value)

/-- **Portfolio level.** An instrument riskier than the strategy's average can
still be suitable as part of a portfolio: a class-7 product of 50 000 added to
900 000 in class 3 keeps the average at 3.2 and the high-risk share at 5.3 %. -/
example : let s : Strategy := ⟨35, 10⟩
    s.allows [(7, 50000)] = false ∧ s.allows [(3, 900000), (7, 50000)] = true := by decide

/-! ## Outcomes (Art. 13–14) -/

inductive Outcome where
  /-- Proceed: the test is passed or none is required. -/
  | proceed
  /-- **Art. 13 Abs. 2.** Inform the client, before the service, that no test is
  carried out. -/
  | informNoTest
  /-- **Art. 14 Abs. 1.** Tell the client the assessment cannot be made. -/
  | warnCannotAssess
  /-- **Art. 14 Abs. 2.** Advise against, before the service. -/
  | adviseAgainst
  deriving Repr, DecidableEq

/-- What the provider knows about the client for a test. -/
structure Facts where
  segment : Segment
  knowledge : Knowledge
  /-- **Art. 14 Abs. 3.** «Mangelnde Kenntnisse und Erfahrungen können durch
  Aufklärung der Kundinnen und Kunden kompensiert werden.» -/
  explained : Bool := false
  /-- The information received suffices to assess (Art. 14 Abs. 1). -/
  sufficient : Bool := true
  /-- For suitability: the strategy agreed, if any. -/
  strategy : Option Strategy := none
  /-- **Art. 13 Abs. 3**: for professional clients the risks are presumed
  financially bearable; for others, whether they are (an assessment of the
  financial circumstances, FIDLEV Art. 17 Abs. 1). -/
  bearable : Bool := true
  deriving Repr, DecidableEq

/-- Knowledge counts as present: presumed for professional clients (Art. 13
Abs. 3), otherwise that of the client or representative, or made up by
explanation. -/
def Facts.knows (f : Facts) : Bool :=
  f.segment != .retail || f.knowledge.relevant || f.explained

/-- **Art. 10–14 FIDLEG.** The outcome of the test a service needs, for a
recommendation or a portfolio after the trade. -/
def outcome (s : Service) (f : Facts) (after : Portfolio) : Outcome :=
  match s.test with
  | .none => if s.isExecutionOnly then .informNoTest else .proceed
  | .appropriateness =>
    if !f.sufficient && f.segment == .retail then .warnCannotAssess
    else if f.knows then .proceed else .adviseAgainst
  | .suitability =>
    if !f.sufficient && f.segment == .retail then .warnCannotAssess
    else
      let fits := match f.strategy with
        | some st => st.allows after
        | none => true
      let bearable := f.segment != .retail || f.bearable
      if f.knows && fits && bearable then .proceed else .adviseAgainst

/-- Execution only always ends in the notice of Art. 13 Abs. 2, whatever the
client knows. -/
theorem execution_notice (s : Service) (f : Facts) (p : Portfolio)
    (h : s = .purchaseOrSale ∨ s = .receptionAndTransmission) :
    outcome s f p = .informNoTest := by
  rcases h with rfl | rfl <;> simp [outcome, Service.test, Service.isExecutionOnly]

/-- **Art. 14 Abs. 3.** Explanation turns a missing-knowledge refusal into a
recommendation for appropriateness. -/
theorem explanation_compensates (f : Facts) (p : Portfolio)
    (hs : f.sufficient = true) (he : f.explained = true) :
    outcome .transactionAdvice f p = .proceed := by
  simp [outcome, Service.test, Facts.knows, hs, he]

/-- **Art. 13 Abs. 3.** For a professional client nothing about knowledge or
bearability can stop a recommendation that fits the strategy. -/
theorem professional_presumed (f : Facts) (p : Portfolio) (h : f.segment = .professional)
    (hfit : (f.strategy.map (·.allows p)).getD true = true) :
    outcome .portfolioAdvice f p = .proceed := by
  cases hst : f.strategy <;>
    simp_all [outcome, Service.test, Facts.knows]

/-- A retail portfolio pushed outside the strategy is advised against, however
knowledgeable the client. -/
theorem outside_strategy_against (f : Facts) (p : Portfolio) (st : Strategy)
    (hseg : f.segment = .retail) (hs : f.sufficient = true) (hst : f.strategy = some st)
    (h : st.allows p = false) : outcome .portfolioManagement f p = .adviseAgainst := by
  simp [outcome, Service.test, hseg, hs, hst, h]

/-- Every provision cited in this module is in force. -/
theorem suitability_provisions_in_force :
    SwissLaw.Gen.FIDLEG.act.allInForce
      [("10", ""), ("11", ""), ("12", ""), ("13", "1"), ("13", "2"), ("13", "3"), ("14", "1"),
       ("14", "2"), ("14", "3")] = true ∧
    SwissLaw.Gen.FIDLEV.act.allInForce [("16", ""), ("17", "1"), ("17", "3")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FIDLEG.Suitability
