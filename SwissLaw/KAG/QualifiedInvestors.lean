import SwissLaw.FIDLEG.Conduct
import SwissLaw.Gen.KAG

/-!
# Qualifizierte Anlegerinnen und Anleger — Art. 10 KAG

Source: Bundesgesetz über die kollektiven Kapitalanlagen (Kollektivanlagengesetz,
KAG) vom 23. Juni 2006, SR 951.31, version of 1 October 2026; and for the client
segments the Finanzdienstleistungsgesetz (FIDLEG), SR 950.1, version of
1 October 2026.

Who is a qualified investor (Art. 10 Abs. 3 and 3ter KAG), expressed through
the client segments of `SwissLaw.FIDLEG.Clients`, and the inclusion
institutional ⊆ professional ⊆ qualified. Art. 10 Abs. 3bis is repealed.

Whether an asset management or advisory relationship is «auf Dauer angelegt»
is an assessment the caller supplies.
-/

namespace SwissLaw.KAG

open SwissLaw.FIDLEG

/-- Whether a client is professional in the wide sense of **Art. 4 Abs. 4
FIDLEG** («Als institutionelle Kunden gelten professionelle Kunden nach Absatz
3 Buchstaben a–d sowie nationale und supranationale öffentlich-rechtliche
Körperschaften mit professioneller Tresorerie.»): institutional clients are a
kind of professional client. -/
def isProfessional (s : Segment) : Bool := s != .retail

/-- Whether a declaration under Art. 5 FIDLEG was made and took effect. -/
def declared (k : ClientKind) (d : Option Declaration) (p : Declaration → Bool) : Bool :=
  match d with
  | some dd => p dd && (dd.result k).isSome
  | none => false

/-- **Art. 10 Abs. 3 KAG.** «Als qualifizierte Anlegerinnen und Anleger im Sinne
dieses Gesetzes gelten professionelle Kundinnen und Kunden nach Artikel 4
Absätze 3–5 oder nach Artikel 5 Absätze 1 und 4 FIDLEG.»

* Art. 4 Abs. 3–5 FIDLEG: the client has a letter of Art. 4 Abs. 3.
* Art. 5 Abs. 1 FIDLEG: an effective opting-out.
* Art. 5 Abs. 4 FIDLEG: a collective investment scheme or its management
  company that declared itself institutional.

Reading adopted [KAG Art. 10 Abs. 3]: a professional client that has opted in to retail status
(Art. 5 Abs. 5 FIDLEG) is no longer a «professionelle Kundin» and so not a
qualified investor under Abs. 3; the text does not mention opting-in. See
`optIn_gap`. -/
def abs3 (k : ClientKind) (d : Option Declaration) : Bool :=
  let optedIn := declared k d fun | .optIn => true | _ => false
  let optedOut := declared k d fun | .optOut _ _ => true | _ => false
  let art5abs4 := match k with
    | .collectiveInvestmentScheme => declared k d fun | .toInstitutional => true | _ => false
    | _ => false
  (k.professionalLetter.isSome && !optedIn) || optedOut || art5abs4

/-- Who provides the service under **Art. 10 Abs. 3ter Bst. a KAG**. -/
inductive Manager where
  /-- Ziff. 1: «ein Finanzintermediär nach Artikel 4 Absatz 3 Buchstabe a
  FIDLEG». -/
  | financialIntermediary
  /-- Ziff. 2: «ein ausländischer Finanzintermediär, der einer prudenziellen
  Aufsicht untersteht wie der Finanzintermediär nach Ziffer 1». -/
  | foreignSupervisedIntermediary
  /-- Ziff. 3: «ein Versicherungsunternehmen nach dem
  Versicherungsaufsichtsgesetz vom 17. Dezember 2004 (VAG)». -/
  | insurer
  /-- Anyone else, for example a foreign insurer. -/
  | other
  deriving DecidableEq, Repr

def Manager.eligible : Manager → Bool
  | .other => false
  | _ => true

/-- A relationship with a manager or adviser. -/
structure Relationship where
  manager : Manager
  service : Service
  /-- «im Rahmen eines auf Dauer angelegten Vermögensverwaltungs- oder
  Anlageberatungsverhältnisses». *Assessment.* -/
  longTerm : Bool
  deriving DecidableEq, Repr

/-- «Vermögensverwaltung oder Anlageberatung im Sinne von Artikel 3 Buchstabe c
Ziffern 3 und 4 FIDLEG». Both kinds of advice count, including advice on single
transactions (Art. 11 FIDLEG). -/
def Relationship.coveredService (r : Relationship) : Bool :=
  r.service == .portfolioManagement || r.service.isAdvice

/-- **Art. 10 Abs. 3ter KAG.** «Als qualifizierte Anlegerinnen und Anleger gelten
auch Privatkundinnen und -kunden: a. für die eine der folgenden Personen im
Rahmen eines auf Dauer angelegten Vermögensverwaltungs- oder
Anlageberatungsverhältnisses Vermögensverwaltung oder Anlageberatung im Sinne
von Artikel 3 Buchstabe c Ziffern 3 und 4 FIDLEG erbringt: … und b. die nicht
schriftlich oder in anderer durch Text nachweisbarer Form erklärt haben, nicht
als solche gelten zu wollen.»

`declined`: the declaration of Bst. b. -/
def abs3ter (rel : Option Relationship) (declined : Bool) : Bool :=
  match rel with
  | some r => r.manager.eligible && r.coveredService && r.longTerm && !declined
  | none => false

/-- A qualified investor under Art. 10 Abs. 3 or 3ter KAG. Abs. 3ter applies to
retail clients only. -/
def qualified (k : ClientKind) (d : Option Declaration) (rel : Option Relationship)
    (declined : Bool := false) : Bool :=
  abs3 k d || (segment k d == .retail && abs3ter rel declined)

/-- **Art. 10 Abs. 2 KAG.** «Kollektive Kapitalanlagen stehen sämtlichen
Anlegerinnen und Anlegern offen, es sei denn, dieses Gesetz, das Fondsreglement
oder die Statuten schränken den Anlegerkreis auf qualifizierte Anlegerinnen und
Anleger ein.» -/
def mayInvest (restrictedToQualified isQualified : Bool) : Bool :=
  !restrictedToQualified || isQualified

/-! ## Consequences -/

/-- The defining equations, for case analysis below. -/
local macro "unfold_all" : tactic =>
  `(tactic| simp only [abs3, declared, segment, Option.bind, Declaration.result,
      ClientKind.statutorySegment, ClientKind.professionalLetter, Option.isSome] at *)

/-- **Art. 10 Abs. 3 KAG matches the FIDLEG segments exactly** (under the reading
adopted for opting-in): a client is a qualified investor under Abs. 3 if and only
if, after any declaration, it is not a retail client. -/
theorem abs3_iff_not_retail (k : ClientKind) (d : Option Declaration) :
    abs3 k d = true ↔ segment k d ≠ .retail := by
  rcases d with _ | ⟨kn, a⟩ | _ | _ | _
  case some.optOut =>
    cases k with
    | publicBody n t => cases n <;> cases t <;> unfold_all <;> simp
    | pensionFund t => cases t <;> unfold_all <;> simp
    | company t f => cases t <;> cases hl : f.isLarge <;> unfold_all <;> simp [hl]
    | privateInvestmentStructure t =>
      cases t <;> cases hw : isWealthy kn a <;> unfold_all <;> simp [hw]
    | naturalPerson => cases hw : isWealthy kn a <;> unfold_all <;> simp [hw]
    | _ => unfold_all <;> simp
  all_goals
    cases k with
    | publicBody n t => cases n <;> cases t <;> unfold_all <;> simp
    | pensionFund t => cases t <;> unfold_all <;> simp
    | company t f => cases t <;> cases hl : f.isLarge <;> unfold_all <;> simp [hl]
    | privateInvestmentStructure t => cases t <;> unfold_all <;> simp
    | _ => unfold_all <;> simp

/-- **The inclusion, step 1** (Art. 4 Abs. 4 FIDLEG): institutional clients are
professional clients. -/
theorem institutional_professional (s : Segment) (h : s = .institutional) :
    isProfessional s = true := by
  subst h; rfl

/-- **The inclusion, step 2** (Art. 10 Abs. 3 KAG): professional clients, and so
institutional clients, are qualified investors, whatever their relationships. -/
theorem professional_qualified (k : ClientKind) (d : Option Declaration)
    (rel : Option Relationship) (dec : Bool) (h : isProfessional (segment k d) = true) :
    qualified k d rel dec = true := by
  have : segment k d ≠ .retail := by simpa [isProfessional] using h
  simp [qualified, (abs3_iff_not_retail k d).2 this]

/-- **The inclusion, step 3** (Art. 10 Abs. 3ter KAG): the qualified investors are
exactly the professional clients plus the retail clients in a long-term
management or advisory relationship with an eligible manager who have not
declined. -/
theorem qualified_iff (k : ClientKind) (d : Option Declaration) (rel : Option Relationship)
    (dec : Bool) :
    qualified k d rel dec = true ↔
      isProfessional (segment k d) = true ∨ abs3ter rel dec = true := by
  have h := abs3_iff_not_retail k d
  cases hs : segment k d <;> cases ha : abs3 k d <;> simp_all [qualified, isProfessional]

/-- A retail client without such a relationship is not a qualified investor. -/
theorem retail_alone_not_qualified (k : ClientKind) (d : Option Declaration) (dec : Bool)
    (h : segment k d = .retail) : qualified k d none dec = false := by
  have : abs3 k d = false := by
    cases ha : abs3 k d
    · rfl
    · exact absurd ((abs3_iff_not_retail k d).1 ha) (by simp [h])
  simp [qualified, abs3ter, this]

/-- The declaration of Abs. 3ter Bst. b ends the status. -/
theorem declined_not_qualified (k : ClientKind) (d : Option Declaration)
    (rel : Option Relationship) (h : segment k d = .retail) :
    qualified k d rel true = false := by
  have h0 := retail_alone_not_qualified k d true h
  cases rel <;> simp_all [qualified, abs3ter]

/-- Execution-only services never make a retail client qualified. -/
theorem executionOnly_no_3ter (m : Manager) (s : Service) (l dec : Bool)
    (h : s.isExecutionOnly = true) : abs3ter (some ⟨m, s, l⟩) dec = false := by
  cases s <;> simp_all [abs3ter, Relationship.coveredService, Service.isExecutionOnly,
    Service.isAdvice]

/-- A qualified investor may invest in every scheme; a non-qualified one only in
schemes not restricted to qualified investors. -/
theorem qualified_may_invest (r : Bool) : mayInvest r true = true := by
  cases r <;> rfl

/-- **Finding (non-literal inclusion).** Under Art. 5 Abs. 4 FIDLEG a collective
investment scheme that is not under Art. 4 Abs. 3 becomes *institutional* by
declaration, without ever being a professional client under Art. 4 Abs. 3. So
the inclusion institutional ⊆ professional does not follow from Art. 4 Abs. 4 for it;
Art. 10 Abs. 3 KAG closes the gap by naming Art. 5 Abs. 4 expressly (and calls
such schemes «professionelle Kundinnen und Kunden»). -/
theorem abs4_scheme_qualified :
    ClientKind.collectiveInvestmentScheme.professionalLetter = none ∧
    segment .collectiveInvestmentScheme (some .toInstitutional) = .institutional ∧
    qualified .collectiveInvestmentScheme (some .toInstitutional) none = true := by
  decide

/-- **Finding (opting-in).** Read literally, Abs. 3 includes every client «nach
Artikel 4 Absätze 3–5», which a company with professional treasury remains after
opting in to retail status. Under the reading adopted it is not a qualified
investor. -/
theorem optIn_gap :
    (ClientKind.company true ⟨0, 0, 0⟩).professionalLetter.isSome = true ∧
    segment (.company true ⟨0, 0, 0⟩) (some .optIn) = .retail ∧
    qualified (.company true ⟨0, 0, 0⟩) (some .optIn) none = false := by
  decide

/-! ## Worked cases (invented parties) -/

-- Client X, a natural person, has a long-term portfolio management mandate with
-- Bank A (a bank, hence Art. 4 Abs. 3 Bst. a FIDLEG): a qualified investor.
#guard qualified .naturalPerson none (some ⟨.financialIntermediary, .portfolioManagement, true⟩)
-- The same with a long-term advisory relationship on single transactions.
#guard qualified .naturalPerson none (some ⟨.financialIntermediary, .transactionAdvice, true⟩)
-- With an unsupervised adviser, or a relationship not meant to last: not qualified.
#guard !qualified .naturalPerson none (some ⟨.other, .portfolioAdvice, true⟩)
#guard !qualified .naturalPerson none (some ⟨.insurer, .portfolioAdvice, false⟩)
-- Client X declined in writing.
#guard !qualified .naturalPerson none
  (some ⟨.financialIntermediary, .portfolioManagement, true⟩) (declined := true)
-- Client Y opted out with CHF 2.5 million: qualified under Abs. 3.
#guard qualified .naturalPerson (some (.optOut false 2500000)) none
-- Client Z tried to opt out with CHF 800 000 and no relevant knowledge: not.
#guard !qualified .naturalPerson (some (.optOut false 800000)) none
-- Company B (large, no professional treasury): qualified.
#guard qualified (.company false ⟨25000000, 50000000, 1000000⟩) none none
-- A scheme restricted to qualified investors is closed to Client Z.
#guard !mayInvest true (qualified .naturalPerson none none)

/-- Every provision of the KAG formalized in this module is in force. -/
theorem qualifiedInvestors_provisions_in_force :
    Gen.KAG.act.allInForce
      [("10", "2"), ("10", "3"), ("10", "3ter/a/1"), ("10", "3ter/a/2"), ("10", "3ter/a/3"),
       ("10", "3ter/b")] = true := by
  decide +kernel

/-- The provisions of the FIDLEG cited here are in force too. -/
theorem qualifiedInvestors_fidleg_provisions_in_force :
    Gen.FIDLEG.act.allInForce
      [("3", "c/3"), ("3", "c/4"), ("4", "3"), ("4", "3/a"), ("4", "4"), ("4", "5"),
       ("5", "1"), ("5", "4"), ("5", "5"), ("11", "")] = true := by
  decide +kernel

end SwissLaw.KAG
