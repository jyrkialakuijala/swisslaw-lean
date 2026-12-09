import SwissLaw.Gen.BV
import SwissLaw.Basic

/-!
# Politische Rechte, Wählbarkeit, Unvereinbarkeiten, Amtsdauer
Art. 136, 143, 144 Abs. 1, 145, 175 Abs. 3 BV
-/

namespace SwissLaw.BV

/-- The facts about a natural person that the provisions below depend on. -/
structure Person where
  /-- Swiss citizenship («Schweizerinnen und Schweizer»). -/
  swissCitizen : Bool
  /-- Date of birth. -/
  born : Date
  /-- «wegen Geisteskrankheit oder Geistesschwäche entmündigt» (Art. 136 Abs. 1).
  Since the 2013 adult-protection law this is read as being under a
  comprehensive deputyship (Art. 2 BPR, SR 161.1); that reading lies outside
  the constitutional text and is left to the caller. -/
  incapacitated : Bool
deriving Repr

/-- **Art. 136 Abs. 1 BV.** «Die politischen Rechte in Bundessachen stehen allen
Schweizerinnen und Schweizern zu, die das 18. Altersjahr zurückgelegt haben und
die nicht wegen Geisteskrankheit oder Geistesschwäche entmündigt sind.»

`on` is the day for which the question is asked. The 18th year is completed on
the 18th birthday. -/
def Person.hasPoliticalRights (p : Person) (on : Date) : Prop :=
  p.swissCitizen = true ∧ p.born.addYears 18 ≤ on ∧ p.incapacitated = false

instance (p : Person) (on : Date) : Decidable (p.hasPoliticalRights on) := by
  unfold Person.hasPoliticalRights; infer_instance

/-- The political rights of **Art. 136 Abs. 2 BV**: «Sie können an den
Nationalratswahlen und an den Abstimmungen des Bundes teilnehmen sowie
Volksinitiativen und Referenden in Bundesangelegenheiten ergreifen und
unterzeichnen.» -/
inductive PoliticalRight where
  | voteInNationalCouncilElections
  | voteInFederalBallots
  | launchOrSignInitiative
  | launchOrSignReferendum
deriving DecidableEq, Repr

/-- Art. 136 Abs. 1 Satz 2 and Abs. 2: everyone entitled has all of these rights
alike («Alle haben die gleichen politischen Rechte und Pflichten»). -/
def Person.mayExercise (p : Person) (_ : PoliticalRight) (on : Date) : Prop :=
  p.hasPoliticalRights on

/-- Federal offices addressed by Art. 143–145 BV. -/
inductive Office where
  | nationalCouncil
  | councilOfStates
  | federalCouncil
  | federalChancellor
  | federalSupremeCourt
deriving DecidableEq, Repr

/-- **Art. 143 BV.** «In den Nationalrat, in den Bundesrat und in das
Bundesgericht sind alle Stimmberechtigten wählbar.» For the Federal Council see
also **Art. 175 Abs. 3**. Eligibility for the Council of States is a cantonal
matter (Art. 150 Abs. 3) and for the Chancellor is not fixed by the
Constitution; for those offices the result is `none`. -/
def Person.eligible (p : Person) (o : Office) (on : Date) : Option Prop :=
  match o with
  | .nationalCouncil | .federalCouncil | .federalSupremeCourt => some (p.hasPoliticalRights on)
  | .councilOfStates | .federalChancellor => none

/-- The four authorities of Art. 144 Abs. 1. -/
def Office.isArt144Authority : Office → Bool
  | .federalChancellor => false
  | _ => true

/-- **Art. 144 Abs. 1 BV.** «Die Mitglieder des Nationalrates, des Ständerates,
des Bundesrates sowie die Richterinnen und Richter des Bundesgerichts können
nicht gleichzeitig einer anderen dieser Behörden angehören.»

`held` lists the offices one person holds at the same time. Further
incompatibilities (Abs. 2 and, by statute, Abs. 3) are not modelled. -/
def compatible (held : List Office) : Prop :=
  ((held.filter Office.isArt144Authority).eraseDups).length ≤ 1

instance (held : List Office) : Decidable (compatible held) := by
  unfold compatible; infer_instance

/-- **Art. 145 BV.** «Die Mitglieder des Nationalrates und des Bundesrates sowie
die Bundeskanzlerin oder der Bundeskanzler werden auf die Dauer von vier Jahren
gewählt. Für die Richterinnen und Richter des Bundesgerichts beträgt die
Amtsdauer sechs Jahre.» The term in the Council of States is cantonal
(Art. 150 Abs. 3), hence `none`. -/
def Office.termYears : Office → Option Nat
  | .nationalCouncil | .federalCouncil | .federalChancellor => some 4
  | .federalSupremeCourt => some 6
  | .councilOfStates => none

/-- Nobody may sit in both chambers at once. -/
example : ¬ compatible [.nationalCouncil, .councilOfStates] := by decide

/-- A Federal Councillor may not also be a federal judge. -/
example : ¬ compatible [.federalCouncil, .federalSupremeCourt] := by decide

/-- Anyone eligible for the National Council is eligible for the Federal Council
(Art. 175 Abs. 3: «aus allen Schweizerbürgerinnen und Schweizerbürgern, welche
als Mitglieder des Nationalrates wählbar sind»). -/
theorem eligible_federalCouncil_eq_nationalCouncil (p : Person) (on : Date) :
    p.eligible .federalCouncil on = p.eligible .nationalCouncil on := rfl

/-- Political rights, once acquired by age, are not lost by the passage of time
alone. -/
theorem Person.hasPoliticalRights_mono (p : Person) {d₁ d₂ : Date}
    (h : d₁ ≤ d₂) (h₁ : p.hasPoliticalRights d₁) : p.hasPoliticalRights d₂ :=
  ⟨h₁.1, Nat.le_trans h₁.2.1 h, h₁.2.2⟩


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem politicalRights_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("136", "1"), ("136", "2"), ("143", ""), ("144", "1"), ("145", "")] = true := by
  decide +kernel

end SwissLaw.BV
