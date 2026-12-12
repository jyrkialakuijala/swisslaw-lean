import SwissLaw.FIDLEG.Clients

/-!
# Verhaltensregeln — Art. 8, 10–16, 19 Abs. 3 und 20 FIDLEG

Which test a financial service calls for (appropriateness or suitability),
what the provider must find out about the client, and which information and
documentation duties apply, by client segment.

Source: FIDLEG (SR 950.1), version of 1 October 2026.
-/

namespace SwissLaw.FIDLEG

/-- **Art. 3 Bst. c FIDLEG**: «Finanzdienstleistungen: die folgenden für
Kundinnen und Kunden erbrachten Tätigkeiten: 1. der Erwerb oder die
Veräusserung von Finanzinstrumenten, 2. die Annahme und Übermittlung von
Aufträgen, die Finanzinstrumente zum Gegenstand haben, 3. die Verwaltung von
Finanzinstrumenten (Vermögensverwaltung), 4. die Erteilung von persönlichen
Empfehlungen, die sich auf Geschäfte mit Finanzinstrumenten beziehen
(Anlageberatung), 5. die Gewährung von Krediten für die Durchführung von
Geschäften mit Finanzinstrumenten».

Investment advice (Ziff. 4) is split as Art. 11 and 12 split it: advice on
single transactions, or advice that takes the whole portfolio into account. -/
inductive Service where
  /-- Ziff. 1, carried out on the client's order. -/
  | purchaseOrSale
  /-- Ziff. 2. -/
  | receptionAndTransmission
  /-- Ziff. 3 (*Vermögensverwaltung*). -/
  | portfolioManagement
  /-- Ziff. 4, «für einzelne Transaktionen …, ohne dafür das gesamte
  Kundenportfolio zu berücksichtigen» (Art. 11). -/
  | transactionAdvice
  /-- Ziff. 4, «unter Berücksichtigung des Kundenportfolios» (Art. 12). -/
  | portfolioAdvice
  /-- Ziff. 5. -/
  | lending
  deriving DecidableEq, Repr

/-- Art. 13 Abs. 1: «blosser Ausführung oder Übermittlung von Kundenaufträgen». -/
def Service.isExecutionOnly : Service → Bool
  | .purchaseOrSale | .receptionAndTransmission => true
  | _ => false

/-- Art. 3 Bst. c Ziff. 4: investment advice. -/
def Service.isAdvice : Service → Bool
  | .transactionAdvice | .portfolioAdvice => true
  | _ => false

/-- The tests of Art. 10–12. -/
inductive Test where
  | none
  /-- Art. 11, *Angemessenheitsprüfung*. -/
  | appropriateness
  /-- Art. 12, *Eignungsprüfung*. -/
  | suitability
  deriving DecidableEq, Repr

/-- What the provider must find out about the client. -/
structure Inquiry where
  /-- «Kenntnisse und Erfahrungen» (Art. 11, 12). -/
  knowledgeAndExperience : Bool
  /-- «finanzielle Verhältnisse» (Art. 12). -/
  financialCircumstances : Bool
  /-- «Anlageziele» (Art. 12). -/
  investmentObjectives : Bool
  deriving DecidableEq, Repr

/-- Everything chapter 2 of title 2 asks of the provider for one service to one
client, as far as modelled. -/
structure Duties where
  test : Test
  inquiry : Inquiry
  /-- Art. 8 Abs. 1–2: inform about the provider, the service, risks and costs. -/
  inform : Bool
  /-- Art. 13 Abs. 2: inform that no test is carried out. -/
  informNoTest : Bool
  /-- Art. 8 Abs. 3 and Art. 9 Abs. 2: hand over the key information document. -/
  keyInformationDocument : Bool
  /-- Art. 15 Abs. 1: document the services and the information collected. -/
  document : Bool
  /-- Art. 15 Abs. 2: for advice, document the client's needs and the reasons
  for each recommendation. -/
  documentAdviceReasons : Bool
  /-- Art. 16: account to the client on request. -/
  account : Bool
  deriving DecidableEq, Repr

/-- **Art. 10–12 FIDLEG.**

Art. 10: «Finanzdienstleister, die eine Anlageberatung oder eine
Vermögensverwaltung erbringen, führen eine Angemessenheits- oder
Eignungsprüfung durch.»

Art. 11: advice on single transactions → appropriateness.

Art. 12: «Anlageberatung unter Berücksichtigung des Kundenportfolios oder die
Vermögensverwaltung» → suitability.

Art. 13 Abs. 1: «Bei blosser Ausführung oder Übermittlung von Kundenaufträgen
müssen die Finanzdienstleister weder eine Angemessenheits- noch eine
Eignungsprüfung durchführen.» Lending (Ziff. 5) is not named in Art. 10. -/
def Service.test : Service → Test
  | .transactionAdvice => .appropriateness
  | .portfolioAdvice | .portfolioManagement => .suitability
  | _ => .none

/-- **Art. 11 and 12** (what to inquire), with **Art. 13 Abs. 3**: «Bei
professionellen Kunden können sie davon ausgehen, dass diese über die
erforderlichen Kenntnisse und Erfahrungen verfügen und die mit der
Finanzdienstleistung einhergehenden Anlagerisiken finanziell tragbar sind.»

Reading adopted [FIDLEG Art. 13 Abs. 3]: the presumption replaces the inquiry into knowledge and
experience and into financial circumstances (which serves to judge whether
the risks are bearable); the investment objectives must still be asked for
a suitability test. -/
def inquiry (seg : Segment) (t : Test) : Inquiry :=
  let presumed := seg != .retail
  match t with
  | .none => ⟨false, false, false⟩
  | .appropriateness => ⟨!presumed, false, false⟩
  | .suitability => ⟨!presumed, !presumed, true⟩

/-- Whether a key information document has to be produced for the instrument
(Art. 58–59); an input. -/
abbrev KidRequired := Bool

/-- **The conduct duties of Art. 8–16 FIDLEG** for one service.

* **Art. 20 Abs. 1:** «Bei Geschäften mit institutionellen Kunden finden die
  Bestimmungen dieses Kapitels keine Anwendung.»
* **Art. 20 Abs. 2:** «Professionelle Kunden können ausdrücklich darauf
  verzichten, dass Finanzdienstleister die Verhaltensregeln nach den Artikeln
  8, 9, 15 und 16 anwenden.» (`waived`)
* **Art. 8 Abs. 3–4:** the key information document goes to retail clients on
  a personal recommendation, if one has to be produced; not for pure execution
  or transmission (Abs. 4). The exception in Abs. 4 for a document that
  already exists is not modelled. -/
def duties (seg : Segment) (s : Service) (kid : KidRequired) (waived : Bool := false) : Duties :=
  if seg = .institutional then
    ⟨.none, ⟨false, false, false⟩, false, false, false, false, false, false⟩
  else
    let infoRules := !(seg = .professional && waived)
    { test := s.test
      inquiry := inquiry seg s.test
      inform := infoRules
      informNoTest := s.isExecutionOnly
      keyInformationDocument := infoRules && seg = .retail && s.isAdvice && kid
      document := infoRules
      documentAdviceReasons := infoRules && s.isAdvice
      account := infoRules }

/-- **Art. 19 Abs. 3 FIDLEG.** «Ungedeckte Geschäfte mit Finanzinstrumenten von
Privatkundinnen und ‑kunden sind nicht zulässig.» -/
def uncoveredLendingAllowed (seg : Segment) : Bool := seg != .retail

/-! ## Consequences -/

/-- Pure execution or transmission never requires a test, for any client. -/
theorem executionOnly_no_test (seg : Segment) (s : Service) (kid w : Bool)
    (h : s.isExecutionOnly = true) : (duties seg s kid w).test = .none := by
  cases s <;> simp_all [Service.isExecutionOnly, duties, Service.test] <;> split <;> rfl

/-- Portfolio management always requires the suitability test, except for
institutional clients. -/
theorem portfolioManagement_suitability (seg : Segment) (kid w : Bool)
    (h : seg ≠ .institutional) : (duties seg .portfolioManagement kid w).test = .suitability := by
  simp [duties, h, Service.test]

/-- The suitability test asks for everything the appropriateness test asks for. -/
theorem suitability_covers_appropriateness (seg : Segment) :
    ((inquiry seg .appropriateness).knowledgeAndExperience →
      (inquiry seg .suitability).knowledgeAndExperience) := by
  cases seg <;> simp [inquiry]

/-- A retail client receiving portfolio advice is asked about everything. -/
theorem retail_portfolioAdvice_full_inquiry (kid w : Bool) :
    (duties .retail .portfolioAdvice kid w).inquiry = ⟨true, true, true⟩ := by
  simp [duties, inquiry, Service.test]

/-- For a professional client, the provider never has to ask about knowledge
and experience (Art. 13 Abs. 3). -/
theorem professional_no_knowledge_inquiry (s : Service) (kid w : Bool) :
    (duties .professional s kid w).inquiry.knowledgeAndExperience = false := by
  cases s <;> simp [duties, inquiry, Service.test]

/-- The key information document only ever goes to retail clients. -/
theorem kid_only_retail (seg : Segment) (s : Service) (kid w : Bool)
    (h : (duties seg s kid w).keyInformationDocument = true) : seg = .retail := by
  cases seg <;> simp_all [duties]

/-- Protection decreases with the segment: every duty owed to a professional
client is owed to a retail client too, and every duty owed to an institutional
client is owed to a professional one. Stated for the Boolean duties and the
inquiry; the test itself is the same for retail and professional clients. -/
def Duties.le (a b : Duties) : Prop :=
  (a.inquiry.knowledgeAndExperience → b.inquiry.knowledgeAndExperience) ∧
  (a.inquiry.financialCircumstances → b.inquiry.financialCircumstances) ∧
  (a.inquiry.investmentObjectives → b.inquiry.investmentObjectives) ∧
  (a.inform → b.inform) ∧ (a.informNoTest → b.informNoTest) ∧
  (a.keyInformationDocument → b.keyInformationDocument) ∧ (a.document → b.document) ∧
  (a.documentAdviceReasons → b.documentAdviceReasons) ∧ (a.account → b.account)

theorem professional_le_retail (s : Service) (kid w : Bool) :
    (duties .professional s kid w).le (duties .retail s kid false) := by
  cases s <;> cases kid <;> cases w <;>
    simp [Duties.le, duties, inquiry, Service.test, Service.isExecutionOnly, Service.isAdvice]

theorem institutional_le_professional (s : Service) (kid w : Bool) :
    (duties .institutional s kid w).le (duties .professional s kid false) := by
  cases s <;> cases kid <;> cases w <;>
    simp [Duties.le, duties, inquiry, Service.test, Service.isExecutionOnly, Service.isAdvice]

/-- Every provision formalized in this module is in force in the generated
structure of FIDLEG. -/
theorem conduct_provisions_in_force :
    Gen.FIDLEG.act.allInForce
      [("3", "c"), ("3", "c/1"), ("3", "c/2"), ("3", "c/3"), ("3", "c/4"), ("3", "c/5"),
       ("8", "1"), ("8", "2"), ("8", "3"), ("8", "4"), ("9", "2"), ("10", ""), ("11", ""),
       ("12", ""), ("13", "1"), ("13", "2"), ("13", "3"), ("15", "1"), ("15", "2"),
       ("16", "1"), ("16", "2"), ("19", "3"), ("20", "1"), ("20", "2")] = true := by
  decide +kernel

end SwissLaw.FIDLEG
