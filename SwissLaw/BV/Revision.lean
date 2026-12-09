import SwissLaw.Gen.BV
import SwissLaw.BV.Referendum

/-!
# Revision der Bundesverfassung — Art. 139 Abs. 3–5, 139b, 192–195 BV
-/

namespace SwissLaw.BV

/-! ## Limits of revision (Art. 139 Abs. 3, 193 Abs. 4, 194 Abs. 2 and 3) -/

/-- The properties of a proposed revision on which its validity depends. These
are legal assessments; the model takes them as given. -/
structure RevisionProposal where
  /-- «Einheit der Form» (Art. 139 Abs. 3, 194 Abs. 3). -/
  unityOfForm : Bool
  /-- «Einheit der Materie» (Art. 139 Abs. 3, 194 Abs. 2). -/
  unityOfSubjectMatter : Bool
  /-- Does not violate «zwingende Bestimmungen des Völkerrechts»
  (Art. 139 Abs. 3, 193 Abs. 4, 194 Abs. 2). -/
  respectsPeremptoryInternationalLaw : Bool
deriving DecidableEq, Repr

/-- Who is behind a revision. -/
inductive Origin where
  /-- A popular initiative. -/
  | people
  /-- The Federal Assembly. -/
  | federalAssembly
deriving DecidableEq, Repr

/-- **Art. 193 Abs. 4 BV** (total revision). «Die zwingenden Bestimmungen des
Völkerrechts dürfen nicht verletzt werden.» -/
def RevisionProposal.admissibleTotal (p : RevisionProposal) : Prop :=
  p.respectsPeremptoryInternationalLaw = true

/-- **Art. 194 Abs. 2 and 3 BV** (partial revision). «Die Teilrevision muss die
Einheit der Materie wahren und darf die zwingenden Bestimmungen des Völkerrechts
nicht verletzen.» «Die Volksinitiative auf Teilrevision muss zudem die Einheit
der Form wahren.» -/
def RevisionProposal.admissiblePartial (p : RevisionProposal) (o : Origin) : Prop :=
  p.unityOfSubjectMatter = true ∧ p.respectsPeremptoryInternationalLaw = true ∧
    (o = .people → p.unityOfForm = true)

instance (p : RevisionProposal) : Decidable p.admissibleTotal := by
  unfold RevisionProposal.admissibleTotal; infer_instance
instance (p : RevisionProposal) (o : Origin) : Decidable (p.admissiblePartial o) := by
  unfold RevisionProposal.admissiblePartial; infer_instance

/-- **Art. 139 Abs. 3 BV.** «Verletzt die Initiative die Einheit der Form, die
Einheit der Materie oder zwingende Bestimmungen des Völkerrechts, so erklärt die
Bundesversammlung sie für ganz oder teilweise ungültig.» Whether the invalidity
is total or partial is not modelled. -/
def RevisionProposal.assemblyMustDeclareInvalid (p : RevisionProposal) : Prop :=
  p.unityOfForm = false ∨ p.unityOfSubjectMatter = false ∨
    p.respectsPeremptoryInternationalLaw = false

/-- Art. 139 Abs. 3 and Art. 194 Abs. 2–3 state the same test from two sides:
a popular initiative for partial revision must be declared invalid exactly when
it is not an admissible partial revision. -/
theorem RevisionProposal.invalid_iff_not_admissible (p : RevisionProposal) :
    p.assemblyMustDeclareInvalid ↔ ¬ p.admissiblePartial .people := by
  cases p with
  | mk f m i =>
    cases f <;> cases m <;> cases i <;>
      simp [assemblyMustDeclareInvalid, admissiblePartial]

/-- A partial revision adopted by the Federal Assembly is not bound to unity of
form. -/
theorem RevisionProposal.assembly_not_bound_by_form (p : RevisionProposal)
    (h : p.admissiblePartial .people) : p.admissiblePartial .federalAssembly :=
  ⟨h.1, h.2.1, fun h' => by cases h'⟩

/-! ## Total revision (Art. 193) -/

/-- **Art. 193 Abs. 1 BV.** «Eine Totalrevision der Bundesverfassung kann vom
Volk oder von einem der beiden Räte vorgeschlagen oder von der Bundesversammlung
beschlossen werden.» -/
inductive TotalRevisionOrigin where
  /-- Popular initiative under Art. 138. -/
  | people
  /-- Proposed by one council, the other disagreeing. -/
  | oneCouncilOnly
  /-- Resolved by both councils. -/
  | federalAssembly
deriving DecidableEq, Repr

/-- **Art. 193 Abs. 2 BV.** «Geht die Initiative vom Volk aus oder sind sich die
beiden Räte uneinig, so entscheidet das Volk über die Durchführung der
Totalrevision.» -/
def TotalRevisionOrigin.preliminaryVote : TotalRevisionOrigin → Option BallotQuestion
  | .people => some .initiativeForTotalRevision
  | .oneCouncilOnly => some .totalRevisionOnDisagreement
  | .federalAssembly => none

/-- The preliminary question on a total revision is decided by the people
alone (Art. 140 Abs. 2 Bst. a and c). -/
theorem TotalRevisionOrigin.preliminaryVote_people_only (o : TotalRevisionOrigin)
    (q : BallotQuestion) (h : o.preliminaryVote = some q) :
    q.requiredMajority = some .people := by
  cases o <;> simp [preliminaryVote] at h <;> subst h <;> rfl

/-- **Art. 193 Abs. 3 BV.** «Stimmt das Volk der Totalrevision zu, so werden die
beiden Räte neu gewählt.» Whether both councils must be newly elected, given the
origin and the returns of the preliminary vote (ignored where none is held). -/
def TotalRevisionOrigin.councilsNewlyElected (o : TotalRevisionOrigin) (r : Returns) : Prop :=
  o.preliminaryVote.isSome = true ∧ accepted .people r

/-- Whether the total revision is carried out at all. -/
def TotalRevisionOrigin.proceeds (o : TotalRevisionOrigin) (r : Returns) : Prop :=
  o = .federalAssembly ∨ accepted .people r

/-! ## Entry into force (Art. 195) -/

/-- **Art. 195 BV.** «Die ganz oder teilweise revidierte Bundesverfassung tritt
in Kraft, wenn sie von Volk und Ständen angenommen ist.» -/
def revisionEntersIntoForce (r : Returns) : Prop := accepted .peopleAndCantons r

/-- Art. 195 and Art. 140 Abs. 1 Bst. a in conjunction with Art. 142 Abs. 2 give
the same condition. -/
theorem revisionEntersIntoForce_iff (r : Returns) :
    revisionEntersIntoForce r ↔
      (BallotQuestion.enactment .constitutionalAmendment).outcome r = some true := by
  simp [revisionEntersIntoForce, BallotQuestion.outcome, BallotQuestion.requiredMajority,
    Enactment.referendum]

/-! ## Initiative and counter-proposal (Art. 139b) -/

/-- The two texts of **Art. 139b BV.** -/
inductive Proposal where
  | initiative
  | counterProposal
deriving DecidableEq, Repr

/-- Result of the tie-break question (*Stichfrage*, Art. 139b Abs. 2): votes of
the people and cantonal votes (in half votes) preferring each text. -/
structure TieBreak where
  peopleInitiative : Nat
  peopleCounter : Nat
  cantonsInitiative : Nat
  cantonsCounter : Nat
deriving Repr

namespace TieBreak

/-- The comparison of **Art. 139b Abs. 3 BV:** «… so tritt die Vorlage in Kraft,
bei welcher der prozentuale Anteil der Volksstimmen und der prozentuale Anteil
der Standesstimmen in der Stichfrage die grössere Summe ergeben.»

Shares are taken of the votes expressing a preference in the tie-break
question (`P` votes of the people, `S` cantonal votes). `pᵢ/P + sᵢ/S` is
compared with `p_c/P + s_c/S` after multiplying through by `P·S`. Returns the
score of the initiative and of the counter-proposal. -/
def scores (t : TieBreak) : Nat × Nat :=
  let P := t.peopleInitiative + t.peopleCounter
  let S := t.cantonsInitiative + t.cantonsCounter
  (t.peopleInitiative * S + t.cantonsInitiative * P,
   t.peopleCounter * S + t.cantonsCounter * P)

/-- The winner under the percentage-sum rule; `none` if the sums are equal,
a case the Constitution does not resolve. -/
def bySumOfShares (t : TieBreak) : Option Proposal :=
  if t.scores.2 < t.scores.1 then some .initiative
  else if t.scores.1 < t.scores.2 then some .counterProposal
  else none

end TieBreak

/-- **Art. 139b BV.** Which text enters into force when initiative and
counter-proposal are voted on together (Abs. 1), given the returns on each
(Abs. 2: «Sie können beiden Vorlagen zustimmen») and on the tie-break question.

Each text needs the double majority. If only one is accepted, it prevails; if
both are, the tie-break question decides under Abs. 3. -/
def initiativeAndCounterProposal (initiative counter : Returns) (t : TieBreak) :
    Option Proposal :=
  match decide (accepted .peopleAndCantons initiative),
        decide (accepted .peopleAndCantons counter) with
  | true, false => some .initiative
  | false, true => some .counterProposal
  | false, false => none
  | true, true => t.bySumOfShares

/-- Abs. 3 speaks only of the split case («die eine Vorlage mehr Volks- und die
andere mehr Standesstimmen»). The percentage-sum rule nevertheless gives the
obvious answer when one text leads on both counts, so it can serve as the single
rule. -/
theorem TieBreak.bySumOfShares_of_both (t : TieBreak)
    (hp : t.peopleCounter < t.peopleInitiative)
    (hc : t.cantonsCounter < t.cantonsInitiative) :
    t.bySumOfShares = some .initiative := by
  have hS : 0 < t.cantonsInitiative + t.cantonsCounter := by omega
  have hP : 0 < t.peopleInitiative + t.peopleCounter := by omega
  have h1 := Nat.mul_lt_mul_of_pos_right hp hS
  have h2 := Nat.mul_lt_mul_of_pos_right hc hP
  have : t.scores.2 < t.scores.1 := by
    simp only [TieBreak.scores]; omega
  simp [TieBreak.bySumOfShares, this]


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem revision_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("139", "3"), ("139b", "1"), ("139b", "2"), ("139b", "3"), ("193", "1"), ("193", "2"), ("193", "3"), ("193", "4"), ("194", "2"), ("194", "3"), ("195", "")] = true := by
  decide +kernel

end SwissLaw.BV
