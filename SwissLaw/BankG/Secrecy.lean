import SwissLaw.Money
import SwissLaw.Gen.BankG

/-!
# Bankkundengeheimnis — Art. 47 BankG

Source: Bundesgesetz über die Banken und Sparkassen (Bankengesetz, BankG) vom
8. November 1934, SR 952.0, version of 1 October 2026.

The professional secrecy of banks as a criminal prohibition: who is bound,
which acts are punishable, and the range of penalties. The amount of a
monetary penalty («Geldstrafe») and the general rules on guilt and attempt are
those of the Swiss Criminal Code (Abs. 6), not modelled here.
-/

namespace SwissLaw.BankG

/-- The capacity in which a person learned a secret. **Art. 47 Abs. 1 Bst. a
BankG**: «in seiner Eigenschaft als Organ, Angestellter, Beauftragter oder
Liquidator einer Bank oder einer Person nach Artikel 1b oder als Organ oder
Angestellter einer Prüfgesellschaft». -/
inductive Capacity where
  /-- Organ, employee, agent or liquidator of a bank or a person under Art. 1b. -/
  | bankInsider
  /-- Organ or employee of an audit firm. -/
  | auditor
  /-- Anyone else. -/
  | outsider
  deriving DecidableEq, Repr

/-- The acts of **Art. 47 Abs. 1 BankG**. -/
inductive SecrecyAct where
  /-- Bst. a: «ein Geheimnis offenbart, das ihm in seiner Eigenschaft als … anvertraut
  worden ist oder das er in dieser Eigenschaft wahrgenommen hat». -/
  | disclose
  /-- Bst. b: «zu einer solchen Verletzung des Berufsgeheimnisses zu verleiten
  sucht». -/
  | induce
  /-- Bst. c: «ein ihm nach Buchstabe a offenbartes Geheimnis weiteren Personen
  offenbart oder für sich oder einen anderen ausnützt». -/
  | passOnOrExploit
  deriving DecidableEq, Repr

/-- A case to be assessed. -/
structure SecrecyCase where
  act : SecrecyAct
  capacity : Capacity
  /-- Intent (`true`) or negligence (`false`). -/
  intentional : Bool
  /-- Abs. 1bis: the perpetrator obtained «sich oder einem anderen … einen
  Vermögensvorteil». -/
  pecuniaryAdvantage : Bool := false
  /-- Abs. 4: the employment or mandate has ended. -/
  relationshipEnded : Bool := false
  /-- Abs. 5: «Vorbehalten bleiben die eidgenössischen und kantonalen
  Bestimmungen über die Zeugnispflicht und über die Auskunftspflicht gegenüber
  einer Behörde.» The disclosure was made under such a duty. -/
  dutyToTestifyOrInform : Bool := false
  deriving Repr

/-- The range of penalties the provision threatens. -/
structure Penalty where
  /-- Maximum custodial sentence in years (0: none). -/
  custodialYears : Nat
  /-- A monetary penalty («Geldstrafe») is available. -/
  monetaryPenalty : Bool
  /-- Maximum fine («Busse») in francs (0: none). -/
  fineMax : CHF
  deriving DecidableEq, Repr

def Penalty.none : Penalty := ⟨0, false, 0⟩

/-- **Art. 47 BankG** as a table.

Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder Geldstrafe wird bestraft,
wer vorsätzlich: …»

Abs. 1bis: «Mit Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe wird
bestraft, wer sich oder einem anderen durch eine Handlung nach Absatz 1
Buchstabe a oder c einen Vermögensvorteil verschafft.»

Abs. 2: «Wer fahrlässig handelt, wird mit Busse bis zu 250 000 Franken
bestraft.»

Abs. 4: «Die Verletzung des Berufsgeheimnisses ist auch nach Beendigung des
amtlichen oder dienstlichen Verhältnisses oder der Berufsausübung strafbar.»

Bst. a binds only bank insiders and auditors; Bst. b and c bind anyone.

Reading adopted [BankG Art. 47 Abs. 2]: Abs. 2 does not say which acts can be committed negligently.
Bst. b («zu verleiten sucht») presupposes a purpose and is treated as
intentional only; negligent disclosure (Bst. a) and negligent passing-on
(Bst. c) are punishable under Abs. 2. Reading adopted [BankG Art. 47 Abs. 5]: Abs. 5 is treated as a
justification: a disclosure under a duty to testify or inform is not
punishable. -/
def SecrecyCase.penalty (c : SecrecyCase) : Penalty :=
  if c.dutyToTestifyOrInform then .none
  else if c.act = .disclose && c.capacity = .outsider then .none
  else if c.intentional then
    if c.pecuniaryAdvantage && c.act ≠ .induce then ⟨5, true, 0⟩ else ⟨3, true, 0⟩
  else if c.act = .induce then .none
  else ⟨0, false, 250000⟩

/-- Whether the case is punishable at all. -/
def SecrecyCase.punishable (c : SecrecyCase) : Bool := c.penalty != .none

/-! ## Consequences -/

/-- The maximum custodial sentence under Art. 47 is five years. -/
theorem custodial_le_five (c : SecrecyCase) : c.penalty.custodialYears ≤ 5 := by
  obtain ⟨a, k, i, p, r, d⟩ := c
  cases a <;> cases k <;> cases i <;> cases p <;> cases d <;> cases r <;> decide

/-- Negligence never leads to a custodial sentence, only to a fine of at most
250 000 francs. -/
theorem negligence_fine_only (c : SecrecyCase) (h : c.intentional = false) :
    c.penalty.custodialYears = 0 ∧ c.penalty.fineMax ≤ 250000 := by
  obtain ⟨a, k, i, p, r, d⟩ := c
  subst h
  cases a <;> cases k <;> cases p <;> cases d <;> cases r <;> decide

/-- The pecuniary advantage aggravates only Bst. a and c: an attempt to induce
a breach is punished the same with or without it. -/
theorem induce_not_aggravated (c : SecrecyCase) (h : c.act = .induce) :
    ({ c with pecuniaryAdvantage := true } : SecrecyCase).penalty =
    ({ c with pecuniaryAdvantage := false } : SecrecyCase).penalty := by
  simp [SecrecyCase.penalty, h]

/-- Abs. 4: the end of the relationship changes nothing. -/
theorem after_relationship_ended (c : SecrecyCase) :
    ({ c with relationshipEnded := true } : SecrecyCase).penalty = c.penalty := rfl

/-- The aggravated case raises the custodial maximum from three to five years. -/
theorem aggravation_raises (a : SecrecyAct) (k : Capacity) (ha : a ≠ .induce)
    (hk : a = .disclose → k ≠ .outsider) :
    (SecrecyCase.penalty ⟨a, k, true, false, false, false⟩).custodialYears = 3 ∧
    (SecrecyCase.penalty ⟨a, k, true, true, false, false⟩).custodialYears = 5 := by
  cases a <;> cases k <;> simp_all [SecrecyCase.penalty]

/-! ## Worked cases (invented parties) -/

-- Employee E of Bank A sells client data: up to five years.
def employeeSells : SecrecyCase :=
  { act := .disclose, capacity := .bankInsider, intentional := true, pecuniaryAdvantage := true }
#guard employeeSells.penalty.custodialYears == 5

-- Journalist J, who received the data from E, publishes it: Bst. c, three years.
def journalistPublishes : SecrecyCase :=
  { act := .passOnOrExploit, capacity := .outsider, intentional := true }
#guard journalistPublishes.penalty.custodialYears == 3

-- Former auditor F forgets an unlocked file in a train: a fine up to 250 000.
def auditorForgets : SecrecyCase :=
  { act := .disclose, capacity := .auditor, intentional := false, relationshipEnded := true }
#guard auditorForgets.penalty == ⟨0, false, 250000⟩

-- Employee E testifies as required by law: not punishable.
def employeeTestifies : SecrecyCase :=
  { act := .disclose, capacity := .bankInsider, intentional := true, dutyToTestifyOrInform := true }
#guard !employeeTestifies.punishable

/-- Every provision formalized in this module is in force in the generated
structure of the BankG. -/
theorem secrecy_provisions_in_force :
    Gen.BankG.act.allInForce
      [("47", "1/a"), ("47", "1/b"), ("47", "1/c"), ("47", "1bis"), ("47", "2"), ("47", "4"),
       ("47", "5"), ("47", "6")] = true := by decide +kernel

end SwissLaw.BankG
