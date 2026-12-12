import SwissLaw.FIDLEG.Clients
import SwissLaw.Gen.FIDLEG

/-!
# Ombuds offices — FIDLEG Art. 74–79

ROADMAP 48. The duty to join an ombuds office (Art. 77), to take part (Art. 78)
and to inform (Art. 79), and when a client's request for mediation is
admissible (Art. 75 Abs. 4).

Art. 77 ties the duty to join to the client's statutory class («nach Artikel 4
Absätze 3 und 4»), not to the segment after a declaration under Art. 5. Two
consequences follow, both proved below: a provider whose clients have all opted
out of retail status must still join; a provider whose professional clients
have all opted in to retail treatment need not.
-/

namespace SwissLaw.FIDLEG.Ombuds

open SwissLaw.FIDLEG

/-- A client as the provider has classified it: its kind and its declaration. -/
abbrev Client := ClientKind × Option Declaration

/-- **Art. 77 FIDLEG.** «Finanzdienstleister, die nicht ausschliesslich gegenüber
institutionellen oder professionellen Kunden nach Artikel 4 Absätze 3 und 4
Finanzdienstleistungen erbringen, müssen sich spätestens mit Aufnahme ihrer
Tätigkeit einer Ombudsstelle anschliessen.» Read by the statutory class. -/
def mustJoin (clients : List Client) : Bool :=
  clients.any fun c => c.1.statutorySegment == .retail

/-- The alternative reading: by the segment after declarations. -/
def mustJoinBySegment (clients : List Client) : Bool :=
  clients.any fun c => segment c.1 c.2 == .retail

/-- A natural person who has validly opted out is a professional client, yet
the provider serving only such clients must join. -/
theorem optOut_still_joins :
    segment .naturalPerson (some (.optOut false 3000000)) = .professional ∧
    mustJoin [(.naturalPerson, some (.optOut false 3000000))] = true ∧
    mustJoinBySegment [(.naturalPerson, some (.optOut false 3000000))] = false := by
  decide

/-- A pension fund with a professional treasury that has opted in to retail
treatment is treated as a retail client, yet a provider serving only such
clients need not join. -/
theorem optIn_need_not_join :
    segment (.pensionFund true) (some .optIn) = .retail ∧
    mustJoin [(.pensionFund true, some .optIn)] = false ∧
    mustJoinBySegment [(.pensionFund true, some .optIn)] = true := by
  decide

/-- A provider with one statutory retail client must join, whatever its other
clients are. -/
theorem one_retail_joins (cs : List Client) (d : Option Declaration) :
    mustJoin ((.naturalPerson, d) :: cs) = true := by
  simp [mustJoin, ClientKind.statutorySegment, ClientKind.professionalLetter]

/-- **Art. 77.** «spätestens mit Aufnahme ihrer Tätigkeit»: day numbers. -/
def joinedInTime (joined : Option Nat) (start : Nat) : Bool :=
  match joined with
  | some j => decide (j ≤ start)
  | none => false

/-! ## Admissibility of a request (Art. 75 Abs. 4) -/

/-- **Art. 75 Abs. 4 FIDLEG.** «Ein Vermittlungsgesuch ist jederzeit zulässig,
wenn: a. es nach den im Verfahrensreglement der Ombudsstelle festgelegten
Vorgaben oder mit dem von der Ombudsstelle zur Verfügung gestellten Formular
eingereicht wurde; b. die Kundin oder der Kunde glaubhaft macht, dass sie oder
er zuvor den Finanzdienstleister über ihren oder seinen Standpunkt informiert
und versucht hat, sich mit ihm zu einigen; c. es nicht offensichtlich
missbräuchlich ist oder in der gleichen Sache bereits ein Vermittlungsverfahren
durchgeführt wurde; und d. weder eine Schlichtungsbehörde noch ein Gericht, ein
Schiedsgericht oder eine Verwaltungsbehörde mit der Sache befasst ist oder
war.» -/
structure Request where
  properForm : Bool
  triedProvider : Bool
  abusive : Bool
  alreadyMediated : Bool
  /-- A conciliation authority, court, arbitral tribunal or administrative
  authority is or was seised. -/
  otherForum : Bool
  deriving Repr, DecidableEq

def Request.admissible (r : Request) : Bool :=
  r.properForm && r.triedProvider && !r.abusive && !r.alreadyMediated && !r.otherForum

/-- **Art. 76 Abs. 3.** «Die Ombudsstelle beendet das Verfahren, sobald eine
Schlichtungsbehörde, ein Gericht, ein Schiedsgericht oder eine
Verwaltungsbehörde mit der Sache befasst ist.» A request is never admissible,
and a pending one never survives, once another forum is seised. -/
def continues (r : Request) (forumSeisedSince : Bool) : Bool :=
  r.admissible && !forumSeisedSince

/-- **Art. 76 Abs. 1** with Art. 75 Abs. 4 Bst. d: filing a request does not
bar a civil action, but a civil action bars a request. The order matters. -/
theorem order_matters (r : Request) (h : r.admissible = true) :
    continues r true = false ∧ continues r false = true ∧
    ({ r with otherForum := true } : Request).admissible = false := by
  refine ⟨by simp [continues], by simp [continues, h], by simp [Request.admissible]⟩

/-! ## Information (Art. 79) -/

/-- **Art. 79 Abs. 1 FIDLEG.** When the provider informs about mediation. -/
inductive Occasion where
  /-- Bst. a: when entering the business relationship. -/
  | onboarding
  /-- Bst. b: when rejecting a legal claim of the client. -/
  | claimRejected
  /-- Bst. c: on request. -/
  | onRequest
  /-- Anything else (e.g. a routine statement). -/
  | other
  deriving Repr, DecidableEq

def mustInform : Occasion → Bool
  | .other => false
  | _ => true

/-- Every provision cited in this module is in force. -/
theorem ombuds_provisions_in_force :
    SwissLaw.Gen.FIDLEG.act.allInForce
      [("74", ""), ("75", "4"), ("76", "1"), ("76", "3"), ("77", ""), ("78", "1"),
       ("79", "1")] = true := by
  decide +kernel

end SwissLaw.FIDLEG.Ombuds
