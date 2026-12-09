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

/-- **Art. 141 Abs. 1 Bst. a and b BV overlap.** Read literally, Bst. a
(«Bundesgesetze») covers every federal act, urgent ones included, so Bst. b
(«dringlich erklärte Bundesgesetze, deren Geltungsdauer ein Jahr übersteigt»)
would add nothing, and an urgent act valid for less than a year would be
subject to the optional referendum. The model reads Bst. b as the complete rule
for urgent acts (see `Enactment.referendum`), under which such an act is
subject to no referendum: the two readings give different answers. -/
theorem urgent_short_act_readings_differ :
    (Enactment.federalAct { urgent := true, validityExceedsOneYear := false }).referendum = .none ∧
    (Enactment.federalAct { urgent := false }).referendum = .optional := by decide


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem logic_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("139b", "3"), ("141", "1/a"), ("141", "1/b")] = true := by
  decide +kernel

end SwissLaw.BV.Logic
