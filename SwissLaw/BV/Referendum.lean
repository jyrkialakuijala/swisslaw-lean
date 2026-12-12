import SwissLaw.Gen.BV
import SwissLaw.BV.Majorities

/-!
# Initiative und Referendum — Art. 138–141, 165 BV
-/

namespace SwissLaw.BV

/-! ## Popular initiatives (Art. 138, 139) -/

/-- **Art. 139 Abs. 2 BV.** «Die Volksinitiative auf Teilrevision der
Bundesverfassung kann die Form der allgemeinen Anregung oder des ausgearbeiteten
Entwurfs haben.» -/
inductive InitiativeForm where
  | generalProposal
  | elaboratedDraft
deriving DecidableEq, Repr

/-- What a popular initiative asks for. -/
inductive InitiativeKind where
  /-- Art. 138: total revision of the Constitution. -/
  | totalRevision
  /-- Art. 139: partial revision, in one of two forms. -/
  | partialRevision (form : InitiativeForm)
deriving DecidableEq, Repr

/-- The collection of signatures for a popular initiative. -/
structure InitiativeSubmission where
  /-- «amtlichen Veröffentlichung ihrer Initiative». -/
  published : Date
  /-- Day on which the signatures are handed in. -/
  submitted : Date
  /-- Valid signatures of persons entitled to vote. -/
  signatures : Nat
deriving Repr

/-- **Art. 138 Abs. 1 and Art. 139 Abs. 1 BV.** «100 000 Stimmberechtigte können
innert 18 Monaten seit der amtlichen Veröffentlichung ihrer Initiative eine
Totalrevision der Bundesverfassung vorschlagen» / «eine Teilrevision der
Bundesverfassung verlangen.» The same threshold applies to both kinds. -/
def InitiativeSubmission.succeeds (s : InitiativeSubmission) : Prop :=
  100000 ≤ s.signatures ∧ Date.withinMonths s.published s.submitted 18

instance (s : InitiativeSubmission) : Decidable s.succeeds := by
  unfold InitiativeSubmission.succeeds; infer_instance

/-! ## Which enactments go to a vote (Art. 140, 141) -/

/-- A federal act (*Bundesgesetz*), with the properties Art. 140, 141 and 165
turn on. -/
structure FederalAct where
  /-- Declared urgent under Art. 165 Abs. 1. -/
  urgent : Bool := false
  /-- Whether the act has a basis in the Constitution. -/
  hasConstitutionalBasis : Bool := true
  /-- «deren Geltungsdauer ein Jahr übersteigt». -/
  validityExceedsOneYear : Bool := true
deriving DecidableEq, Repr

/-- An international treaty, with the properties Art. 140 Abs. 1 Bst. b and
Art. 141 Abs. 1 Bst. d turn on. -/
structure Treaty where
  /-- Art. 140 Abs. 1 Bst. b: «Beitritt zu Organisationen für kollektive
  Sicherheit oder zu supranationalen Gemeinschaften». -/
  accessionToCollectiveSecurityOrSupranational : Bool := false
  /-- Art. 141 Abs. 1 Bst. d Ziff. 1: «unbefristet und unkündbar». -/
  unlimitedAndNotTerminable : Bool := false
  /-- Ziff. 2: «den Beitritt zu einer internationalen Organisation vorsehen». -/
  accessionToInternationalOrganisation : Bool := false
  /-- Ziff. 3: «wichtige rechtsetzende Bestimmungen enthalten oder deren
  Umsetzung den Erlass von Bundesgesetzen erfordert». -/
  importantLegislativeProvisions : Bool := false
deriving DecidableEq, Repr

/-- Enactments of the Federal Assembly (cf. Art. 163 BV) and treaties it
approves, as far as the referendum provisions distinguish them. -/
inductive Enactment where
  /-- Art. 140 Abs. 1 Bst. a: «die Änderungen der Bundesverfassung». -/
  | constitutionalAmendment
  | federalAct (a : FederalAct)
  /-- A federal decree; `referendumProvided` says whether «Verfassung oder
  Gesetz dies vorsehen» (Art. 141 Abs. 1 Bst. c). A decree for which it is
  false is an *einfacher Bundesbeschluss* (Art. 163 Abs. 2). -/
  | federalDecree (referendumProvided : Bool)
  | treaty (t : Treaty)
  /-- Ordinance of the Federal Assembly (Art. 163 Abs. 1). -/
  | ordinance
deriving DecidableEq, Repr

/-- Whether and how an enactment is put to the vote. -/
inductive ReferendumKind where
  /-- Art. 140 Abs. 1: vote of people and cantons without anyone asking. -/
  | mandatory
  /-- Art. 141: vote of the people if validly demanded. -/
  | optional
  /-- Not subject to a referendum. -/
  | none
deriving DecidableEq, Repr

/-- **Art. 140 Abs. 1 and Art. 141 Abs. 1 BV.**

Art. 140 Abs. 1: «Volk und Ständen werden zur Abstimmung unterbreitet: a. die
Änderungen der Bundesverfassung; b. der Beitritt zu Organisationen für kollektive
Sicherheit oder zu supranationalen Gemeinschaften; c. die dringlich erklärten
Bundesgesetze, die keine Verfassungsgrundlage haben und deren Geltungsdauer ein
Jahr übersteigt …»

Art. 141 Abs. 1: «… so werden dem Volk zur Abstimmung vorgelegt: a. Bundesgesetze;
b. dringlich erklärte Bundesgesetze, deren Geltungsdauer ein Jahr übersteigt;
c. Bundesbeschlüsse, soweit Verfassung oder Gesetz dies vorsehen;
d. völkerrechtliche Verträge, die: 1. unbefristet und unkündbar sind, 2. den
Beitritt zu einer internationalen Organisation vorsehen, 3. wichtige
rechtsetzende Bestimmungen enthalten oder deren Umsetzung den Erlass von
Bundesgesetzen erfordert.»

Reading adopted [BV Art. 140 Abs. 1; BV Art. 141 Abs. 1]: Art. 140 takes precedence over Art. 141 where both would apply
(an urgent act without constitutional basis, a treaty of accession to a
supranational community). Art. 141 Abs. 1 Bst. a is read as covering the
non-urgent acts, Bst. b as the complete rule for urgent ones, so that an urgent
act valid for no more than a year is subject to no referendum. -/
def Enactment.referendum : Enactment → ReferendumKind
  | .constitutionalAmendment => .mandatory
  | .federalAct a =>
    if !a.urgent then .optional
    else if !a.validityExceedsOneYear then .none
    else if !a.hasConstitutionalBasis then .mandatory
    else .optional
  | .federalDecree provided => if provided then .optional else .none
  | .treaty t =>
    if t.accessionToCollectiveSecurityOrSupranational then .mandatory
    else if t.unlimitedAndNotTerminable || t.accessionToInternationalOrganisation
      || t.importantLegislativeProvisions then .optional
    else .none
  | .ordinance => .none

/-- A demand for an optional referendum. -/
structure ReferendumDemand where
  /-- «amtlichen Veröffentlichung des Erlasses». -/
  published : Date
  /-- Day on which the demand is filed. -/
  submitted : Date
  /-- Valid signatures of persons entitled to vote. -/
  signatures : Nat := 0
  /-- Cantons demanding the referendum. -/
  cantons : List Canton := []
deriving Repr

/-- **Art. 141 Abs. 1 BV**, opening words. «Verlangen es 50 000 Stimmberechtigte
oder acht Kantone innerhalb von 100 Tagen seit der amtlichen Veröffentlichung
des Erlasses …» A canton listed twice counts once. -/
def ReferendumDemand.succeeds (d : ReferendumDemand) : Prop :=
  (50000 ≤ d.signatures ∨ 8 ≤ d.cantons.eraseDups.length) ∧
    Date.withinDays d.published d.submitted 100

instance (d : ReferendumDemand) : Decidable d.succeeds := by
  unfold ReferendumDemand.succeeds; infer_instance

/-- Whether a vote is held on the enactment; for the optional referendum this
depends on the demand, if any. -/
def Enactment.voteHeld (e : Enactment) (demand : Option ReferendumDemand) : Prop :=
  match e.referendum with
  | .mandatory => True
  | .optional => ∃ d, demand = some d ∧ d.succeeds
  | .none => False

/-- Questions that can appear on a federal ballot. -/
inductive BallotQuestion where
  /-- An enactment under mandatory or optional referendum. -/
  | enactment (e : Enactment)
  /-- Art. 140 Abs. 2 Bst. a: «die Volksinitiativen auf Totalrevision der
  Bundesverfassung». -/
  | initiativeForTotalRevision
  /-- Art. 140 Abs. 2 Bst. b: «die Volksinitiativen auf Teilrevision der
  Bundesverfassung in der Form der allgemeinen Anregung, die von der
  Bundesversammlung abgelehnt worden sind». -/
  | rejectedGeneralProposal
  /-- Art. 140 Abs. 2 Bst. c: «die Frage, ob eine Totalrevision der
  Bundesverfassung durchzuführen ist, bei Uneinigkeit der beiden Räte». -/
  | totalRevisionOnDisagreement
  /-- Art. 139 Abs. 5: an initiative in the form of an elaborated draft
  «wird Volk und Ständen zur Abstimmung unterbreitet». -/
  | elaboratedDraftInitiative
deriving DecidableEq, Repr

/-- The majority a ballot question needs under **Art. 140–142 BV**, or `none`
if the question cannot be put to the vote at all. -/
def BallotQuestion.requiredMajority : BallotQuestion → Option RequiredMajority
  | .enactment e =>
    match e.referendum with
    | .mandatory => some .peopleAndCantons
    | .optional => some .people
    | .none => Option.none
  | .initiativeForTotalRevision => some .people
  | .rejectedGeneralProposal => some .people
  | .totalRevisionOnDisagreement => some .people
  | .elaboratedDraftInitiative => some .peopleAndCantons

/-- The outcome of a ballot: accepted, rejected, or not a possible ballot. -/
def BallotQuestion.outcome (q : BallotQuestion) (r : Returns) : Option Bool :=
  q.requiredMajority.map fun m => decide (accepted m r)

/-! ### Consequences -/

/-- Every ordinary (non-urgent) federal act is subject to the optional
referendum, whatever else is true of it. -/
theorem ordinary_act_optional (a : FederalAct) (h : a.urgent = false) :
    (Enactment.federalAct a).referendum = .optional := by
  simp [Enactment.referendum, h]

/-- A federal act is subject to the mandatory referendum exactly in the case of
Art. 140 Abs. 1 Bst. c. -/
theorem act_mandatory_iff (a : FederalAct) :
    (Enactment.federalAct a).referendum = .mandatory ↔
      a.urgent = true ∧ a.hasConstitutionalBasis = false ∧ a.validityExceedsOneYear = true := by
  cases a with
  | mk u b v => cases u <;> cases b <;> cases v <;> simp [Enactment.referendum]

/-! ### The classification in closed form (100-item plan, item 69; ROADMAP 7)

Each kind of referendum, characterized by the enactments that fall under it.
Together the three theorems are the whole table of Art. 140 Abs. 1 and 141
Abs. 1, as read above. -/

/-- **Mandatory referendum**: a constitutional amendment; an urgent act without
constitutional basis valid for more than a year; accession to a collective
security organisation or a supranational community. -/
theorem referendum_mandatory_iff (e : Enactment) :
    e.referendum = .mandatory ↔
      e = .constitutionalAmendment ∨
      (∃ a : FederalAct, e = .federalAct a ∧ a.urgent = true ∧ a.hasConstitutionalBasis = false ∧
        a.validityExceedsOneYear = true) ∨
      (∃ t : Treaty, e = .treaty t ∧ t.accessionToCollectiveSecurityOrSupranational = true) := by
  cases e with
  | constitutionalAmendment => simp [Enactment.referendum]
  | federalAct a =>
    cases a with | mk u b v => cases u <;> cases b <;> cases v <;> simp [Enactment.referendum]
  | federalDecree p => cases p <;> simp [Enactment.referendum]
  | treaty t =>
    cases t with
    | mk c u i l => cases c <;> cases u <;> cases i <;> cases l <;> simp [Enactment.referendum]
  | ordinance => simp [Enactment.referendum]

/-- **Optional referendum**: every federal act that is not urgent, and every
urgent one valid for more than a year that has a constitutional basis; a
federal decree where the Constitution or a law provides for it; a treaty of one
of the three kinds of Art. 141 Abs. 1 Bst. d that is not an accession under
Art. 140. -/
theorem referendum_optional_iff (e : Enactment) :
    e.referendum = .optional ↔
      (∃ a : FederalAct, e = .federalAct a ∧
        (a.urgent = false ∨ (a.validityExceedsOneYear = true ∧ a.hasConstitutionalBasis = true))) ∨
      e = .federalDecree true ∨
      (∃ t : Treaty, e = .treaty t ∧ t.accessionToCollectiveSecurityOrSupranational = false ∧
        (t.unlimitedAndNotTerminable = true ∨ t.accessionToInternationalOrganisation = true ∨
          t.importantLegislativeProvisions = true)) := by
  cases e with
  | constitutionalAmendment => simp [Enactment.referendum]
  | federalAct a =>
    cases a with | mk u b v => cases u <;> cases b <;> cases v <;> simp [Enactment.referendum]
  | federalDecree p => cases p <;> simp [Enactment.referendum]
  | treaty t =>
    cases t with
    | mk c u i l => cases c <;> cases u <;> cases i <;> cases l <;> simp [Enactment.referendum]
  | ordinance => simp [Enactment.referendum]

/-- **No referendum**: an urgent act valid for at most a year; a simple federal
decree; a treaty of none of the kinds named; an ordinance of the Federal
Assembly. -/
theorem referendum_none_iff (e : Enactment) :
    e.referendum = .none ↔
      (∃ a : FederalAct, e = .federalAct a ∧ a.urgent = true ∧ a.validityExceedsOneYear = false) ∨
      e = .federalDecree false ∨
      (∃ t : Treaty, e = .treaty t ∧ t.accessionToCollectiveSecurityOrSupranational = false ∧
        t.unlimitedAndNotTerminable = false ∧ t.accessionToInternationalOrganisation = false ∧
        t.importantLegislativeProvisions = false) ∨
      e = .ordinance := by
  cases e with
  | constitutionalAmendment => simp [Enactment.referendum]
  | federalAct a =>
    cases a with | mk u b v => cases u <;> cases b <;> cases v <;> simp [Enactment.referendum]
  | federalDecree p => cases p <;> simp [Enactment.referendum]
  | treaty t =>
    cases t with
    | mk c u i l => cases c <;> cases u <;> cases i <;> cases l <;> simp [Enactment.referendum]
  | ordinance => simp [Enactment.referendum]

/-- The Constitution cannot be amended without the double majority. -/
theorem constitutionalAmendment_needs_double_majority :
    (BallotQuestion.enactment .constitutionalAmendment).requiredMajority
      = some .peopleAndCantons := rfl

/-- The cantons are asked only where the referendum is mandatory or the people
initiate a drafted amendment: no enactment under the *optional* referendum ever
needs the cantonal majority. -/
theorem optional_needs_people_only (e : Enactment) (h : e.referendum = .optional) :
    (BallotQuestion.enactment e).requiredMajority = some .people := by
  simp [BallotQuestion.requiredMajority, h]

/-- Signatures alone suffice for a referendum only from 50 000 upward. -/
theorem ReferendumDemand.signatures_needed (d : ReferendumDemand) (h : d.cantons = [])
    (hs : d.succeeds) : 50000 ≤ d.signatures := by
  rcases hs.1 with h1 | h1
  · exact h1
  · simp [h, List.eraseDups] at h1

/-! ## Urgent legislation (Art. 165) -/

/-- An act declared urgent under **Art. 165 Abs. 1 BV** («Ein Bundesgesetz,
dessen Inkrafttreten keinen Aufschub duldet, kann von der Mehrheit der
Mitglieder jedes Rates dringlich erklärt und sofort in Kraft gesetzt werden. Es
ist zu befristen.») and what has happened to it since. The majority needed for
the declaration is in `Business.needsMajorityOfMembers`. -/
structure UrgentAct where
  /-- «Annahme durch die Bundesversammlung». -/
  adopted : Date
  hasConstitutionalBasis : Bool
  /-- Abs. 2: «Wird … die Volksabstimmung verlangt» (a successful demand under
  Art. 141). Irrelevant where there is no constitutional basis. -/
  voteDemanded : Bool
  /-- Day of the vote in which the act was accepted with the majority it
  needs (people, or people and cantons), if that has happened. -/
  acceptedOn : Option Date
deriving Repr

namespace UrgentAct

/-- Accepted in a vote held within one year of adoption. -/
def acceptedInTime (u : UrgentAct) : Prop :=
  ∃ d, u.acceptedOn = some d ∧ Date.withinMonths u.adopted d 12

instance (u : UrgentAct) : Decidable u.acceptedInTime :=
  match h : u.acceptedOn with
  | some d =>
    if hd : Date.withinMonths u.adopted d 12 then isTrue ⟨d, h, hd⟩
    else isFalse fun ⟨d', h', hd'⟩ => by
      rw [h] at h'; cases h'; exact hd hd'
  | none => isFalse fun ⟨_, h', _⟩ => by rw [h] at h'; cases h'

/-- **Art. 165 Abs. 2 and 3 BV.** Whether the act lapses one year after its
adoption.

Abs. 2: «Wird zu einem dringlich erklärten Bundesgesetz die Volksabstimmung
verlangt, so tritt dieses ein Jahr nach Annahme durch die Bundesversammlung
ausser Kraft, wenn es nicht innerhalb dieser Frist vom Volk angenommen wird.»

Abs. 3: «Ein dringlich erklärtes Bundesgesetz, das keine Verfassungsgrundlage
hat, tritt ein Jahr nach Annahme durch die Bundesversammlung ausser Kraft, wenn
es nicht innerhalb dieser Frist von Volk und Ständen angenommen wird.» -/
def lapsesAfterOneYear (u : UrgentAct) : Prop :=
  (u.hasConstitutionalBasis = false ∨ u.voteDemanded = true) ∧ ¬ u.acceptedInTime

instance (u : UrgentAct) : Decidable u.lapsesAfterOneYear := by
  unfold lapsesAfterOneYear; infer_instance

/-- In force on day `on`, as far as Art. 165 Abs. 2 and 3 are concerned (the
act's own time limit under Abs. 1 is not modelled). -/
def inForce (u : UrgentAct) (on : Date) : Prop :=
  u.adopted ≤ on ∧ (u.lapsesAfterOneYear → on ≤ u.adopted.addMonths 12)

/-- **Art. 165 Abs. 4 BV.** «Ein dringlich erklärtes Bundesgesetz, das in der
Abstimmung nicht angenommen wird, kann nicht erneuert werden.» `rejectedInVote`
says that a vote was held and the act failed in it. -/
def mayBeRenewed (rejectedInVote : Bool) : Prop := rejectedInVote = false

/-- An urgent act without constitutional basis cannot outlive its first year
unless people and cantons have accepted it by then. -/
theorem no_basis_lapses (u : UrgentAct) (h : u.hasConstitutionalBasis = false)
    (hn : ¬ u.acceptedInTime) : u.lapsesAfterOneYear :=
  ⟨Or.inl h, hn⟩

/-- An urgent act that rests on the Constitution and against which no
referendum is demanded does not lapse under Art. 165. -/
theorem basis_unchallenged_stays (u : UrgentAct) (h : u.hasConstitutionalBasis = true)
    (hv : u.voteDemanded = false) : ¬ u.lapsesAfterOneYear := by
  intro ⟨h1, _⟩
  rcases h1 with h1 | h1 <;> simp_all

end UrgentAct


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem referendum_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("138", "1"), ("139", "1"), ("139", "2"), ("140", "1/a"), ("140", "1/b"), ("140", "1/c"), ("140", "2"), ("141", "1/a"), ("141", "1/b"), ("141", "1/c"), ("141", "1/d"), ("165", "1"), ("165", "2"), ("165", "3"), ("165", "4")] = true := by
  decide +kernel

end SwissLaw.BV
