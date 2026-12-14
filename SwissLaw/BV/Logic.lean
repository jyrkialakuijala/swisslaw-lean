import SwissLaw.Gen.BV
import SwissLaw.BV.Revision

/-!
# Logic findings in the Constitution

Gaps and overlaps that the formal models of the BV make visible. Each is stated
as a theorem about the model; the reading adopted where the text is silent is
in the module the finding is about.
-/

namespace SwissLaw.BV.Logic

/-- **Art. 139b Abs. 3 BV leaves a tie open.** «… so tritt die Vorlage in Kraft,
bei welcher der prozentuale Anteil der Volksstimmen und der prozentuale Anteil
der Standesstimmen in der Stichfrage die grössere Summe ergeben.» In the split
case (the initiative leads among the people, the counter-proposal among the
cantons) the two sums can be equal, and the text names no winner: 60 % of the
people and 8 of 20 cantonal votes against 40 % and 12 of 20. -/
theorem tieBreak_can_tie :
    ∃ t : TieBreak, t.peopleCounter < t.peopleInitiative ∧ t.cantonsInitiative < t.cantonsCounter ∧
      t.bySumOfShares = none :=
  ⟨⟨60, 40, 8, 12⟩, by decide, by decide, by decide⟩

/-- **Art. 141 Abs. 1 BV with Bst. a read as written.** «a. Bundesgesetze» names no
exception, so on its words alone every federal act is subject to the optional referendum,
an urgent one included, whatever Bst. b adds. Art. 140 Abs. 1 Bst. c still comes first.
This is the counter-reading, kept apart from the model (`Enactment.referendum`), which
reads Bst. a as the non-urgent acts and Bst. b as the complete rule for urgent ones. -/
def literalReferendum : Enactment → ReferendumKind
  | .federalAct a =>
    if a.urgent && a.validityExceedsOneYear && !a.hasConstitutionalBasis then .mandatory else .optional
  | e => e.referendum

/-- **Art. 141 Abs. 1 Bst. a and b BV overlap.** The two readings of Bst. a give a federal
act different answers in exactly one case: an urgent act («dringlich erklärte Bundesgesetze»,
Art. 165 Abs. 1) whose validity does not exceed one year. Read as written it is subject to
the optional referendum; under the reading adopted, the usual one, to none. This is an
overlap in the drafting, not an open question of the law in force. -/
theorem urgent_short_act_readings_differ (a : FederalAct) :
    literalReferendum (.federalAct a) ≠ (Enactment.federalAct a).referendum ↔
      (a.urgent = true ∧ a.validityExceedsOneYear = false) := by
  cases hu : a.urgent <;> cases hv : a.validityExceedsOneYear <;> cases hc : a.hasConstitutionalBasis <;>
    simp [literalReferendum, Enactment.referendum, hu, hv, hc]

/-- Read as written, Bst. a leaves Bst. b nothing to do: whether an act that has a
constitutional basis is urgent, and for how long it is valid, does not change the answer. -/
theorem bst_b_adds_nothing_read_literally (a : FederalAct) (h : a.hasConstitutionalBasis = true) :
    literalReferendum (.federalAct a) = .optional := by
  simp [literalReferendum, h]

example : literalReferendum (.federalAct { urgent := true, validityExceedsOneYear := false }) = .optional := by decide
example : (Enactment.federalAct { urgent := true, validityExceedsOneYear := false }).referendum = .none := by decide


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem logic_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("139b", "3"), ("141", "1/a"), ("141", "1/b")] = true := by
  decide +kernel

end SwissLaw.BV.Logic
