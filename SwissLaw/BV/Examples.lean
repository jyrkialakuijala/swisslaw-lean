import SwissLaw.BV.PoliticalRights
import SwissLaw.BV.Assembly
import SwissLaw.BV.Revision

/-!
# Worked cases

All figures are **hypothetical**, chosen to exercise the rules; they are not the
returns of any actual vote.
-/

namespace SwissLaw.BV.Examples

open Canton

/-! ## Political rights (Art. 136) -/

def anna : Person := { swissCitizen := true, born := ⟨2008, 6, 15⟩, incapacitated := false }

-- Not yet 18 on the day before her birthday, entitled from the birthday on.
example : ¬ anna.hasPoliticalRights ⟨2026, 6, 14⟩ := by decide
example : anna.hasPoliticalRights ⟨2026, 6, 15⟩ := by decide

-- Residents without Swiss citizenship have no political rights in federal matters.
example : ¬ ({ anna with swissCitizen := false }).hasPoliticalRights ⟨2030, 1, 1⟩ := by decide

/-! ## Popular and cantonal majority (Art. 142) -/

/-- Five populous cantons strongly in favour, all others narrowly against. -/
def populousYes : Returns := fun c =>
  match c with
  | ZH | BE | VD | AG | GE => ⟨300000, 100000⟩
  | _ => ⟨40000, 60000⟩

#guard populousYes.national == ⟨2340000, 1760000⟩
#guard populousYes.standesYes == 10  -- 5 of 23 cantonal votes

-- As a referendum on a federal act it passes; as a constitutional amendment it fails.
example : accepted .people populousYes := by decide
example : ¬ accepted .peopleAndCantons populousYes := by decide

#guard (BallotQuestion.enactment (.federalAct {})).outcome populousYes == some true
#guard (BallotQuestion.enactment .constitutionalAmendment).outcome populousYes == some false
-- A simple federal decree cannot be put to the vote at all.
#guard (BallotQuestion.enactment (.federalDecree false)).outcome populousYes == none

/-- The mirror image: the cantonal majority without the popular one. -/
def populousNo : Returns := fun c =>
  match c with
  | ZH | BE | VD | AG | GE => ⟨100000, 300000⟩
  | _ => ⟨60000, 40000⟩

example : populousNo.cantonsAccept ∧ ¬ populousNo.peopleAccept := by decide
example : ¬ accepted .peopleAndCantons populousNo := by decide

/-- Exactly 11½ cantonal votes on each side: ten full cantons (ZH, BE, LU,
UR, SZ, GL, ZG, FR, SO, SH) and three half cantons (OW, NW, BS) in favour. -/
def standesTie : Returns := fun c =>
  match c with
  | ZH | BE | LU | UR | SZ | GL | ZG | FR | SO | SH | OW | NW | BS => ⟨70000, 30000⟩
  | _ => ⟨45000, 55000⟩

#guard standesTie.standesYes == 23
example : standesTie.peopleAccept ∧ ¬ standesTie.cantonsAccept := by decide

/-! ## Referendum and initiative thresholds (Art. 138, 139, 141) -/

-- 50 000 signatures on the 100th day suffice; on the 101st they do not.
example : ({ published := ⟨2026, 1, 6⟩, submitted := ⟨2026, 4, 16⟩,
             signatures := 50000 } : ReferendumDemand).succeeds := by decide
example : ¬ ({ published := ⟨2026, 1, 6⟩, submitted := ⟨2026, 4, 17⟩,
               signatures := 80000 } : ReferendumDemand).succeeds := by decide

-- Eight cantons can demand a referendum without a single signature
-- (*Kantonsreferendum*); seven cannot.
example : ({ published := ⟨2026, 1, 6⟩, submitted := ⟨2026, 3, 1⟩,
             cantons := [BE, ZH, ZG, GL, SG, VS, JU, SH] } : ReferendumDemand).succeeds := by
  decide
example : ¬ ({ published := ⟨2026, 1, 6⟩, submitted := ⟨2026, 3, 1⟩,
               cantons := [BE, ZH, ZG, GL, SG, VS, JU, JU] } : ReferendumDemand).succeeds := by
  decide

-- An initiative published on 31 August 2026 may be handed in until 29 February 2028.
example : ({ published := ⟨2026, 8, 31⟩, submitted := ⟨2028, 2, 29⟩,
             signatures := 100000 } : InitiativeSubmission).succeeds := by decide
example : ¬ ({ published := ⟨2026, 8, 31⟩, submitted := ⟨2028, 3, 1⟩,
               signatures := 120000 } : InitiativeSubmission).succeeds := by decide

/-! ## Classification of enactments (Art. 140, 141) -/

#guard (Enactment.federalAct {}).referendum == .optional
#guard (Enactment.federalAct { urgent := true, hasConstitutionalBasis := false }).referendum
  == .mandatory
#guard (Enactment.federalAct { urgent := true, validityExceedsOneYear := false }).referendum
  == .none
#guard (Enactment.treaty { accessionToInternationalOrganisation := true }).referendum
  == .optional
#guard (Enactment.treaty { accessionToCollectiveSecurityOrSupranational := true,
                           accessionToInternationalOrganisation := true }).referendum
  == .mandatory
#guard (Enactment.treaty {}).referendum == .none

/-! ## Votes in the councils (Art. 159) -/

/-- 120 of 200 present; 70 yes, 40 no, 10 abstentions. -/
def nrVote : Division Chamber.nationalCouncil.size :=
  { present := 120, yes := 70, no := 40, present_le := by decide, votes_le := by decide }

/-- 40 of 46 present; 25 yes, 15 no. -/
def srVote : Division Chamber.councilOfStates.size :=
  { present := 40, yes := 25, no := 15, present_le := by decide, votes_le := by decide }

-- Enough for ordinary business …
example : assemblyDecides .other nrVote srVote := by decide
-- … and for a one-off subsidy of 15 million francs,
example : assemblyDecides (.spending { oneOff := 15000000 }) nrVote srVote := by decide
-- but not for one of 25 million, nor to declare an act urgent: 70 < 101.
example : ¬ assemblyDecides (.spending { oneOff := 25000000 }) nrVote srVote := by decide
example : ¬ assemblyDecides .declarationOfUrgency nrVote srVote := by decide

-- With only 100 of 200 present the National Council cannot validly deliberate.
example : ¬ ({ present := 100, yes := 100, no := 0, present_le := by decide,
               votes_le := by decide } : Division Chamber.nationalCouncil.size).quorate := by
  decide

/-! ## Urgent legislation (Art. 165) -/

/-- Urgent act without constitutional basis, adopted 20 March 2026, never voted on. -/
def urgentNoBasis : UrgentAct :=
  { adopted := ⟨2026, 3, 20⟩, hasConstitutionalBasis := false, voteDemanded := false,
    acceptedOn := none }

example : urgentNoBasis.lapsesAfterOneYear := by decide
-- Accepted by people and cantons in time, it stays in force.
example : ¬ ({ urgentNoBasis with acceptedOn := some ⟨2026, 11, 29⟩ }).lapsesAfterOneYear := by
  decide
-- A vote after the year has run comes too late.
example : ({ urgentNoBasis with acceptedOn := some ⟨2027, 6, 13⟩ }).lapsesAfterOneYear := by
  decide

/-! ## Initiative and counter-proposal (Art. 139b) -/

/-- The initiative leads among the people (52 %), the counter-proposal among
the cantons (13 of 23 cantonal votes ≈ 56.5 %): 48 + 56.5 > 52 + 43.5. -/
def splitTieBreak : TieBreak :=
  { peopleInitiative := 1040000, peopleCounter := 960000,
    cantonsInitiative := 20, cantonsCounter := 26 }

#guard splitTieBreak.bySumOfShares == some .counterProposal

/-- Returns under which every canton accepts. -/
def allYes : Returns := fun _ => ⟨60000, 40000⟩

#guard initiativeAndCounterProposal allYes allYes splitTieBreak == some .counterProposal
#guard initiativeAndCounterProposal allYes populousYes splitTieBreak == some .initiative
#guard initiativeAndCounterProposal populousYes populousNo splitTieBreak == none

end SwissLaw.BV.Examples
