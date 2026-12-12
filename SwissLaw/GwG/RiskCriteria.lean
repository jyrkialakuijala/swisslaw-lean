import SwissLaw.Basic
import SwissLaw.Money
import SwissLaw.GwG.DueDiligence
import SwissLaw.Gen.GwG
import SwissLaw.Gen.GwV_FINMA

/-!
# Politically exposed persons and higher-risk criteria — GwG Art. 2a, 6; GwV-FINMA Art. 13–14

ROADMAP 42 and 43.

* GwG Art. 2a Abs. 1, 2, 4: who is a PEP, on a given day; domestic PEPs cease
  to be PEPs 18 months after leaving office, foreign PEPs and those at
  international organisations never do («betraut sind oder waren»).
* GwV-FINMA Art. 13: higher-risk business relationships: the cases «in jedem
  Fall» (Abs. 3), the PEPs that count together with a further criterion (Abs.
  4), the list of criteria from which the intermediary picks its relevant ones
  (Abs. 2, 2bis), and the roles in which a person counts (Abs. 5).
* GwV-FINMA Art. 14: higher-risk transactions.

Art. 13 and 14 read the same in the GwV-FINMA of 1 January 2027. The
assessments (FATF lists, relevance, whether a criterion is met) are inputs.
`SwissLaw.GwG.Profile` takes the PEP class as an input; `pepClass`
computes it.
-/

namespace SwissLaw.GwG.RiskCriteria

/-! ## Politically exposed persons (Art. 2a GwG) -/

/-- **Art. 2a Abs. 1 Bst. a–c GwG.** -/
inductive PepKind where
  /-- Bst. a: «ausländische politisch exponierte Personen». -/
  | foreign
  /-- Bst. b: «inländische politisch exponierte Personen». -/
  | domestic
  /-- Bst. c: «in zwischenstaatlichen Organisationen». -/
  | intergovernmental
  /-- Bst. c: «in internationalen Sportverbänden» (Abs. 5). -/
  | sports
  deriving Repr, DecidableEq

/-- A public function: its kind and the day it ended, if it has. -/
structure Function where
  kind : PepKind
  ended : Option Date := none
  deriving Repr, DecidableEq

/-- **Art. 2a Abs. 1 and 4 GwG.** Persons who «betraut sind oder waren» are
PEPs; but «Inländische politisch exponierte Personen gelten 18 Monate nach
Aufgabe der Funktion nicht mehr als politisch exponiert». -/
def Function.pepOn (f : Function) (today : Date) : Bool :=
  match f.kind, f.ended with
  | .domestic, some e => decide (today < e.addMonths 18)
  | _, _ => true

/-- A foreign PEP remains one for good. -/
theorem foreign_forever (e today : Date) : Function.pepOn ⟨.foreign, some e⟩ today = true := rfl

theorem intergovernmental_forever (e today : Date) :
    Function.pepOn ⟨.intergovernmental, some e⟩ today = true := rfl

/-- A domestic PEP is no longer one from 18 months after leaving office. -/
theorem domestic_expires (e today : Date) (h : e.addMonths 18 ≤ today) :
    Function.pepOn ⟨.domestic, some e⟩ today = false := by
  simp only [Function.pepOn, decide_eq_false_iff_not]
  intro hl; exact absurd (Nat.lt_of_lt_of_le hl h) (Nat.lt_irrefl _)

/-- A federal councillor who left office on 31 August 2025 is a PEP until
28 February 2027 and not from that day. -/
example : Function.pepOn ⟨.domestic, some ⟨2025, 8, 31⟩⟩ ⟨2027, 2, 27⟩ = true ∧
    Function.pepOn ⟨.domestic, some ⟨2025, 8, 31⟩⟩ ⟨2027, 2, 28⟩ = false := by decide +kernel

/-- A person involved in a relationship: own functions, and those of the PEPs
the person is close to (Art. 2a Abs. 2: «aus familiären, persönlichen oder
geschäftlichen Gründen erkennbar nahestehen»). -/
structure Person where
  functions : List Function := []
  closeTo : List Function := []
  deriving Repr, DecidableEq

/-- The PEP class that counts for Art. 6 Abs. 3–4 GwG and Art. 13 Abs. 3–4
GwV-FINMA on a given day: foreign if any current status is foreign, otherwise
domestic or international if any is. A close person takes the status of the
PEP (Art. 6 Abs. 3–4 GwG «sowie zu ihnen nahestehenden Personen»). -/
def Person.pepClass (p : Person) (today : Date) : Pep :=
  let current := (p.functions ++ p.closeTo).filter (·.pepOn today)
  if current.any (·.kind == .foreign) then .foreign
  else if current.isEmpty then .none
  else .domesticOrInternational

/-! ## Higher-risk relationships (Art. 13 GwV-FINMA) -/

/-- **Art. 13 Abs. 5 GwV-FINMA.** The roles in which a person counts:
«a. Vertragspartei; b. Kontrollinhaberin oder Kontrollinhaber; c. an
Vermögenswerten wirtschaftlich berechtigte Person; d. bevollmächtigte Person.» -/
inductive Role where
  | contractingParty
  | controller
  | beneficialOwner
  | authorised
  deriving Repr, DecidableEq

/-- **Art. 13 Abs. 2 Bst. a–i GwV-FINMA**, each as (met, relevant to the
intermediary's business under Abs. 2bis). -/
structure Criteria where
  domicileOrNationality : Bool × Bool := (false, false)
  businessActivity : Bool × Bool := (false, false)
  noPersonalContact : Bool × Bool := (false, false)
  servicesOrProducts : Bool × Bool := (false, false)
  assetsBroughtIn : Bool × Bool := (false, false)
  flows : Bool × Bool := (false, false)
  paymentCountries : Bool × Bool := (false, false)
  complexStructures : Bool × Bool := (false, false)
  frequentRiskyTransactions : Bool × Bool := (false, false)
  deriving Repr, DecidableEq

/-- **Abs. 2bis.** «… hält aufgrund seiner Risikoanalyse für diese Kriterien je
einzeln fest, ob sie für seine Geschäftsaktivitäten relevant sind.» A criterion
counts if met and relevant. -/
def Criteria.any (c : Criteria) : Bool :=
  [c.domicileOrNationality, c.businessActivity, c.noPersonalContact, c.servicesOrProducts,
   c.assetsBroughtIn, c.flows, c.paymentCountries, c.complexStructures,
   c.frequentRiskyTransactions].any fun x => x.1 && x.2

/-- A business relationship. -/
structure Relationship where
  people : List (Person × Role)
  criteria : Criteria := {}
  /-- Abs. 3 Bst. c: a foreign bank for which correspondent banking is done. -/
  correspondentForeignBank : Bool := false
  /-- Abs. 3 Bst. d: a person resident in a country the FATF lists as «High
  Risk» or non-cooperative and for which it calls for enhanced diligence. -/
  fatfCallForAction : Bool := false
  deriving Repr, DecidableEq

/-- The strongest PEP class among the people involved, in any role (Abs. 5). -/
def Relationship.pepClass (r : Relationship) (today : Date) : Pep :=
  let cs := r.people.map (·.1.pepClass today)
  if cs.contains .foreign then .foreign
  else if cs.contains .domesticOrInternational then .domesticOrInternational
  else .none

/-- **Art. 13 Abs. 3–4 GwV-FINMA.** -/
def Relationship.higherRisk (r : Relationship) (today : Date) : Bool :=
  r.pepClass today == .foreign || r.correspondentForeignBank || r.fatfCallForAction ||
    (r.pepClass today == .domesticOrInternational && r.criteria.any) || r.criteria.any

/-- A criterion the intermediary judged irrelevant never counts. -/
example : ({ complexStructures := (true, false) } : Criteria).any = false := by decide +kernel
example : ({ complexStructures := (true, true) } : Criteria).any = true := by decide +kernel

/-- A foreign PEP as authorised signatory is enough (Abs. 5 Bst. d). -/
example : ({ people := [(⟨[], []⟩, .contractingParty), (⟨[⟨.foreign, none⟩], []⟩, .authorised)] } :
    Relationship).higherRisk ⟨2026, 12, 12⟩ = true := by decide +kernel

/-- A domestic PEP still in office, with no relevant criterion met, is not. -/
example : ({ people := [(⟨[⟨.domestic, none⟩], []⟩, .contractingParty)] } : Relationship).higherRisk
    ⟨2026, 12, 12⟩ = false := by decide +kernel

/-- Agreement with `Profile.higherRisk` on the PEP rule. -/
theorem agrees_with_profile (r : Relationship) (today : Date) (h : r.criteria.any = false)
    (h2 : r.correspondentForeignBank = false) (h3 : r.fatfCallForAction = false) :
    r.higherRisk today =
      ({ pep := r.pepClass today, otherRiskCriteria := r.criteria.any } :
        Profile).higherRisk := by
  simp [Relationship.higherRisk, Profile.higherRisk, h, h2, h3]

/-! ## Higher-risk transactions (Art. 14 GwV-FINMA) -/

/-- **Art. 14 GwV-FINMA.** -/
structure Transaction where
  /-- Abs. 3 Bst. a: assets brought in physically at the start of the
  relationship, at once or staggered, in CHF. -/
  physicalAtStart : CHF := 0
  /-- Abs. 3 Bst. b: a payment from or to a country the FATF lists and for
  which it calls for enhanced diligence. -/
  fatfCallForAction : Bool := false
  /-- Abs. 2 Bst. a–d, each (met, relevant). -/
  flows : Bool × Bool := (false, false)
  unusualForRelationship : Bool × Bool := (false, false)
  unusualForPeers : Bool × Bool := (false, false)
  paymentCountry : Bool × Bool := (false, false)
  deriving Repr, DecidableEq

/-- «Als Transaktionen mit erhöhten Risiken gelten in jedem Fall: a.
Transaktionen, bei denen am Anfang der Geschäftsbeziehung auf einmal oder
gestaffelt Vermögenswerte im Gegenwert von mehr als 100 000 Franken physisch
eingebracht werden; b. Zahlungen aus einem oder in ein Land, das von der FATF
als «High Risk» oder nicht kooperativ betrachtet wird und bei dem die FATF zu
erhöhter Sorgfalt aufruft.» -/
def Transaction.higherRisk (t : Transaction) : Bool :=
  decide (100000 < t.physicalAtStart) || t.fatfCallForAction ||
    [t.flows, t.unusualForRelationship, t.unusualForPeers, t.paymentCountry].any
      (fun x => x.1 && x.2)

example : ({ physicalAtStart := 100000 } : Transaction).higherRisk = false := by decide +kernel
example : ({ physicalAtStart := 100001 } : Transaction).higherRisk = true := by decide +kernel

/-- Every provision cited in this module is in force. -/
theorem risk_provisions_in_force :
    SwissLaw.Gen.GwG.act.allInForce [("2a", "1"), ("2a", "2"), ("2a", "4"), ("6", "3"), ("6", "4")]
      = true ∧
    SwissLaw.Gen.GwV_FINMA.act.allInForce
      [("13", "2"), ("13", "2bis"), ("13", "3"), ("13", "4"), ("13", "5"), ("14", "2"), ("14", "3")]
      = true := by
  constructor <;> decide +kernel

end SwissLaw.GwG.RiskCriteria
