import SwissLaw.Basic
import SwissLaw.Gen.FinfraV
import SwissLaw.Gen.Upcoming2027.FinfraV

/-!
# Access of authorities to a trade repository — FinfraV Art. 62–63, in force and 2027

ROADMAP 85. The one change the FinfraV of 1 January 2027 makes: the Electricity
Commission's access, Art. 62 Abs. 1 Bst. f, covers derivatives on gas as well as
on power. In force: «der Elektrizitätskommission: zu Transaktionsdaten über
Derivatgeschäfte, deren Basiswert Strom ist»; 2027: «… deren Basiswert Strom
oder Gas ist».

`grants` decides a request: which authority asks, about what. Art. 62 Abs. 2
and Art. 63 Abs. 2: «Das Transaktionsregister lehnt Anfragen ab, die auf
Transaktionen und Positionen von Zentralbanken ausgerichtet sind.»
-/

namespace SwissLaw.FinfraG.RepositoryAccess

open SwissLaw

/-- Who asks. -/
inductive Authority
  | finma | snb | takeoverBoard | auditOversight | competitionCommission | electricityCommission
  /-- Art. 63: a foreign financial market supervisor. -/
  | foreignSupervisor
  | other
  deriving DecidableEq, Repr

inductive Underlying | power | gas | other
  deriving DecidableEq, Repr

/-- What the request is about. -/
structure Request where
  derivative : Bool := true
  underlying : Underlying := .other
  /-- Bst. c: «die einen Zusammenhang zu einem Verfahren in Übernahmesachen haben». -/
  takeoverProceeding : Bool := false
  /-- Bst. d: «die sie in einem konkreten Aufsichtsverfahren über
  Revisionsunternehmen benötigt». -/
  auditProceeding : Bool := false
  /-- Bst. e: «die einen Zusammenhang zu einem Verfahren in Wettbewerbssachen haben». -/
  competitionProceeding : Bool := false
  /-- Art. 63 Abs. 1: «ausschliesslich zum Zweck des in ihre Zuständigkeit
  fallenden Vollzugs des Finanzmarktrechts». -/
  enforcingFinancialMarketLaw : Bool := false
  /-- Abs. 2: aimed at transactions and positions of central banks. -/
  aimsAtCentralBanks : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 62 Abs. 1 Bst. f FinfraV**, in force and from 2027. -/
def electricityScope (year2027 : Bool) : Underlying → Bool
  | .power => true
  | .gas => year2027
  | .other => false

/-- **Art. 62–63 FinfraV.** Does the trade repository grant access? -/
def grants (year2027 : Bool) (a : Authority) (r : Request) : Bool :=
  !r.aimsAtCentralBanks &&
  match a with
  | .finma | .snb => true
  | .takeoverBoard => r.derivative && r.takeoverProceeding
  | .auditOversight => r.derivative && r.auditProceeding
  | .competitionCommission => r.derivative && r.competitionProceeding
  | .electricityCommission => r.derivative && electricityScope year2027 r.underlying
  | .foreignSupervisor => r.enforcingFinancialMarketLaw
  | .other => false

/-- What was granted stays granted in 2027. -/
theorem widens (a : Authority) (r : Request) (h : grants false a r = true) : grants true a r = true := by
  cases a <;> cases hu : r.underlying <;> simp_all [grants, electricityScope]

/-- The one difference: the Electricity Commission and gas derivatives. -/
theorem only_gas (a : Authority) (r : Request) (h : grants true a r ≠ grants false a r) :
    a = .electricityCommission ∧ r.underlying = .gas := by
  cases a <;> cases hu : r.underlying <;> simp_all [grants, electricityScope]

example : grants false .electricityCommission { underlying := .gas } = false ∧
    grants true .electricityCommission { underlying := .gas } = true := by decide

/-- Requests aimed at central banks are refused, whoever asks. -/
theorem central_banks_refused (y : Bool) (a : Authority) (r : Request) (h : r.aimsAtCentralBanks = true) :
    grants y a r = false := by
  simp [grants, h]

/-- FINMA and the SNB see all data apart from that on central banks. -/
theorem finma_snb_all (y : Bool) (r : Request) (h : r.aimsAtCentralBanks = false) :
    grants y .finma r = true ∧ grants y .snb r = true := by
  simp [grants, h]

theorem provisions :
    Gen.FinfraV.act.allInForce [("62", "1/a"), ("62", "1/b"), ("62", "1/c"), ("62", "1/d"), ("62", "1/e"),
      ("62", "1/f"), ("62", "2"), ("63", "1"), ("63", "2")] = true ∧
    Gen.Upcoming2027.FinfraV.act.allInForce [("62", "1/f"), ("62", "2"), ("63", "1"), ("63", "2")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FinfraG.RepositoryAccess
