import SwissLaw.Gen.BV
import SwissLaw.BV.Cantons

/-!
# Bundesversammlung — Art. 148–151, 156, 157, 159 BV

Composition of the two chambers, quorum and the majorities required for
decisions of the Federal Assembly.
-/

namespace SwissLaw.BV

/-- **Art. 148 Abs. 2 BV.** «Die Bundesversammlung besteht aus zwei Kammern, dem
Nationalrat und dem Ständerat; beide Kammern sind einander gleichgestellt.» -/
inductive Chamber where
  | nationalCouncil
  | councilOfStates
deriving DecidableEq, Repr

/-- **Art. 149 Abs. 1 BV:** «Der Nationalrat besteht aus 200 Abgeordneten des
Volkes.» **Art. 150 Abs. 1 BV:** «Der Ständerat besteht aus 46 Abgeordneten der
Kantone.» -/
def Chamber.size : Chamber → Nat
  | .nationalCouncil => 200
  | .councilOfStates => 46

/-- The size of the Council of States agrees with the per-canton rule of
Art. 150 Abs. 2. -/
theorem councilOfStates_size_consistent :
    Chamber.councilOfStates.size = Canton.sum Canton.councilOfStatesSeats :=
  Canton.councilOfStates_total.symm

/-- **Art. 157 BV:** the two councils sitting together as the *Vereinigte
Bundesversammlung* number 246. -/
def unitedAssemblySize : Nat :=
  Chamber.nationalCouncil.size + Chamber.councilOfStates.size

example : unitedAssemblySize = 246 := rfl

/-- **Art. 149 Abs. 3 and 4 BV.** «Jeder Kanton bildet einen Wahlkreis.» «Die
Sitze werden nach der Bevölkerungszahl auf die Kantone verteilt. Jeder Kanton
hat mindestens einen Sitz.»

Only the hard constraints are captured: 200 seats in all, at least one per
canton. The method of apportionment by population is statutory (Art. 16 f. BPR)
and not modelled here. -/
structure NationalCouncilSeats where
  seats : Canton → Nat
  total : Canton.sum seats = Chamber.nationalCouncil.size
  atLeastOne : ∀ c, 1 ≤ seats c

/-- Whatever the population figures, no canton can hold more than 175 seats in
the National Council. -/
theorem NationalCouncilSeats.le_175 (a : NationalCouncilSeats) (c : Canton) :
    a.seats c ≤ 175 := by
  have h := Canton.add_25_le_sum a.atLeastOne c
  have ht := a.total
  simp only [Chamber.size] at ht
  omega

/-- **Art. 151 Abs. 2 BV.** «Ein Viertel der Mitglieder eines Rates oder der
Bundesrat können die Einberufung der Räte zu einer ausserordentlichen Session
verlangen.» `members` is the number of members of chamber `ch` making the
request. -/
def mayDemandExtraordinarySession (ch : Chamber) (members : Nat) (federalCouncil : Bool) : Prop :=
  federalCouncil = true ∨ ch.size ≤ 4 * members

instance (ch : Chamber) (n : Nat) (b : Bool) :
    Decidable (mayDemandExtraordinarySession ch n b) := by
  unfold mayDemandExtraordinarySession; infer_instance

/-- A quarter means 50 National Councillors … -/
theorem quarter_nationalCouncil (n : Nat) :
    mayDemandExtraordinarySession .nationalCouncil n false ↔ 50 ≤ n := by
  simp [mayDemandExtraordinarySession, Chamber.size]; omega

/-- … or 12 members of the Council of States (11 fall short of 11½). -/
theorem quarter_councilOfStates (n : Nat) :
    mayDemandExtraordinarySession .councilOfStates n false ↔ 12 ≤ n := by
  simp [mayDemandExtraordinarySession, Chamber.size]; omega

/-! ## Quorum and majorities (Art. 159) -/

/-- A vote taken in a body of `size` members: who was present, and how those
voting voted. Abstentions are `present - yes - no`. -/
structure Division (size : Nat) where
  present : Nat
  yes : Nat
  no : Nat
  present_le : present ≤ size
  votes_le : yes + no ≤ present

namespace Division
variable {size : Nat} (d : Division size)

/-- **Art. 159 Abs. 1 BV.** «Die Räte können gültig verhandeln, wenn die Mehrheit
ihrer Mitglieder anwesend ist.» -/
def quorate : Prop := size < 2 * d.present

/-- **Art. 159 Abs. 2 BV.** «In beiden Räten und in der Vereinigten
Bundesversammlung entscheidet die Mehrheit der Stimmenden.» A tie is not a
majority (the president's casting vote is statutory, Art. 80 ParlG). -/
def simpleMajority : Prop := d.no < d.yes

/-- The majority of **Art. 159 Abs. 3 BV:** «Zustimmung der Mehrheit der
Mitglieder» — more than half of all members, present or not. -/
def majorityOfMembers : Prop := size < 2 * d.yes

instance : Decidable d.quorate := inferInstanceAs (Decidable (size < 2 * d.present))
instance : Decidable d.simpleMajority := inferInstanceAs (Decidable (d.no < d.yes))
instance : Decidable d.majorityOfMembers := inferInstanceAs (Decidable (size < 2 * d.yes))

/-- The division carries, under the ordinary rule (`qualified = false`,
Abs. 2) or the rule of Abs. 3 (`qualified = true`). -/
def carries (qualified : Bool) : Prop :=
  d.quorate ∧ if qualified then d.majorityOfMembers else d.simpleMajority

instance (q : Bool) : Decidable (d.carries q) := by
  unfold carries; infer_instance

/-- The majority of members is the stricter requirement: it implies both the
quorum and the majority of those voting. -/
theorem majorityOfMembers_imp (h : d.majorityOfMembers) : d.quorate ∧ d.simpleMajority := by
  have h1 := d.present_le
  have h2 := d.votes_le
  unfold majorityOfMembers at h
  unfold quorate simpleMajority
  omega

/-- Hence whatever carries under Abs. 3 would also carry under Abs. 2. -/
theorem carries_true_imp_false (h : d.carries true) : d.carries false :=
  ⟨h.1, (d.majorityOfMembers_imp h.2).2⟩

end Division

/-- In the National Council the majority of members is 101. -/
theorem majorityOfMembers_nationalCouncil (d : Division Chamber.nationalCouncil.size) :
    d.majorityOfMembers ↔ 101 ≤ d.yes := by
  simp [Division.majorityOfMembers, Chamber.size]; omega

/-- In the Council of States the majority of members is 24. -/
theorem majorityOfMembers_councilOfStates (d : Division Chamber.councilOfStates.size) :
    d.majorityOfMembers ↔ 24 ≤ d.yes := by
  simp [Division.majorityOfMembers, Chamber.size]; omega

/-- A new expenditure as addressed by Art. 159 Abs. 3 Bst. b, in francs. -/
structure NewExpenditure where
  oneOff : Nat := 0
  recurring : Nat := 0
deriving Repr

/-- The amounts of Art. 159 Abs. 3 Bst. b. They are parameters because of
**Abs. 4:** «Die Bundesversammlung kann die Beträge nach Absatz 3 Buchstabe b
mit einer Verordnung der Teuerung anpassen.» -/
structure ExpenditureThresholds where
  oneOff : Nat := 20000000
  recurring : Nat := 2000000

/-- Matters before the chambers, as far as Art. 159 distinguishes them. -/
inductive Business where
  /-- Bst. a: «die Dringlicherklärung von Bundesgesetzen». -/
  | declarationOfUrgency
  /-- Bst. b: «Subventionsbestimmungen sowie Verpflichtungskredite und
  Zahlungsrahmen» entailing new expenditure. -/
  | spending (e : NewExpenditure)
  /-- Bst. c: «die Erhöhung der Gesamtausgaben bei ausserordentlichem
  Zahlungsbedarf nach Artikel 126 Absatz 3». -/
  | raisingTotalExpenditure
  /-- Anything else. -/
  | other

/-- **Art. 159 Abs. 3 BV** (*Ausgabenbremse* in Bst. b): whether the business
needs «der Zustimmung der Mehrheit der Mitglieder jedes der beiden Räte». Bst. b
applies to «neue einmalige Ausgaben von mehr als 20 Millionen Franken oder neue
wiederkehrende Ausgaben von mehr als 2 Millionen Franken». -/
def Business.needsMajorityOfMembers (b : Business) (t : ExpenditureThresholds := {}) : Bool :=
  match b with
  | .declarationOfUrgency => true
  | .spending e => decide (t.oneOff < e.oneOff) || decide (t.recurring < e.recurring)
  | .raisingTotalExpenditure => true
  | .other => false

/-- **Art. 156 Abs. 2 BV.** «Für Beschlüsse der Bundesversammlung ist die
Übereinstimmung beider Räte erforderlich.» Together with Art. 159: a decision of
the Federal Assembly exists when the same business carries in each council.
(The statutory procedures for resolving disagreement, Art. 156 Abs. 3, are not
modelled.) -/
def assemblyDecides (b : Business)
    (nr : Division Chamber.nationalCouncil.size)
    (sr : Division Chamber.councilOfStates.size)
    (t : ExpenditureThresholds := {}) : Prop :=
  nr.carries (b.needsMajorityOfMembers t) ∧ sr.carries (b.needsMajorityOfMembers t)

instance (b : Business) (nr : Division Chamber.nationalCouncil.size)
    (sr : Division Chamber.councilOfStates.size) (t : ExpenditureThresholds) :
    Decidable (assemblyDecides b nr sr t) := by
  unfold assemblyDecides; infer_instance

/-- An urgency declaration needs at least 101 votes in the National Council and
24 in the Council of States, however few members are present. -/
theorem urgency_needs_101_and_24
    (nr : Division Chamber.nationalCouncil.size)
    (sr : Division Chamber.councilOfStates.size)
    (h : assemblyDecides .declarationOfUrgency nr sr) : 101 ≤ nr.yes ∧ 24 ≤ sr.yes :=
  ⟨(majorityOfMembers_nationalCouncil nr).mp h.1.2,
   (majorityOfMembers_councilOfStates sr).mp h.2.2⟩


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem assembly_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("148", "2"), ("149", "1"), ("149", "3"), ("150", "1"), ("150", "2"), ("151", "2"), ("156", "2"), ("157", ""), ("159", "1"), ("159", "2"), ("159", "3"), ("159", "3/a"), ("159", "3/b"), ("175", "3")] = true := by
  decide +kernel

end SwissLaw.BV
