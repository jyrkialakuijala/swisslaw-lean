import SwissLaw.Gen.BV
import SwissLaw.BV.Revision

/-!
# Can the revision rules revise themselves? — Art. 192–195 BV

The Constitution contains no eternity clause: Art. 192 Abs. 1 «Die
Bundesverfassung kann jederzeit ganz oder teilweise revidiert werden», so the
revision articles themselves can be amended under the procedure they lay down.
This module models a sequence of revisions, each judged by the rules in force
when it is voted on, and asks which constraints survive every route. The
question is old (Alf Ross's puzzle on amending the amending clause); here the
answer is a theorem about the model.

Reading adopted [BV Art. 193 Abs. 4; BV Art. 194 Abs. 2]: the limit of peremptory international law («zwingende
Bestimmungen des Völkerrechts», Art. 139 Abs. 3, 193 Abs. 4, 194 Abs. 2)
binds as international law whether or not the Constitution repeats it. A
revision deleting those clauses therefore does not lift the limit. The model
keeps this assumption visible as a parameter (`external`) and proves what
changes without it.
-/

namespace SwissLaw.BV.Routes

/-- The parts of the revision rules a revision could change. -/
structure Rules where
  /-- Art. 195 with Art. 140 Abs. 1 Bst. a and Art. 142 Abs. 2: an amendment
  needs the people and the cantons. -/
  needsCantons : Bool
  /-- Art. 194 Abs. 2: «Die Teilrevision muss die Einheit der Materie wahren». -/
  needsUnity : Bool
  /-- Art. 193 Abs. 4 and 194 Abs. 2 state the limit of peremptory
  international law. -/
  statesPeremptoryLimit : Bool
  deriving DecidableEq, Repr

/-- The rules of the Constitution as in force. -/
def current : Rules := ⟨true, true, true⟩

/-- One revision put to the vote: the rules it would put in force, its
qualities, and the result. -/
structure Step where
  newRules : Rules
  unityOfSubjectMatter : Bool
  respectsPeremptoryLaw : Bool
  peopleAccept : Bool
  cantonsAccept : Bool
  deriving DecidableEq, Repr

/-- Whether a step validly amends the Constitution under rules `r`. The people
always vote (Art. 140 Abs. 1 Bst. a, 195). If `external`, peremptory
international law binds whatever the text says; otherwise only while the text
states it. -/
def Step.valid (external : Bool) (r : Rules) (s : Step) : Prop :=
  s.peopleAccept = true ∧
  (r.needsCantons = true → s.cantonsAccept = true) ∧
  (r.needsUnity = true → s.unityOfSubjectMatter = true) ∧
  ((external || r.statesPeremptoryLimit) = true → s.respectsPeremptoryLaw = true)

instance (e : Bool) (r : Rules) (s : Step) : Decidable (s.valid e r) := by
  unfold Step.valid; infer_instance

/-- A route: steps taken in order, each judged by the rules the previous one
left in force. Returns the final rules, or `none` if some step is invalid. -/
def run (external : Bool) : Rules → List Step → Option Rules
  | r, [] => some r
  | r, s :: rest => if s.valid external r then run external s.newRules rest else none

/-- **No entrenchment.** From any rules, any other rules are reachable in one
valid step: there is no eternity clause, and the revision articles can revise
themselves. -/
theorem any_rules_reachable (external : Bool) (r r' : Rules) :
    ∃ s : Step, s.valid external r ∧ s.newRules = r' :=
  ⟨⟨r', true, true, true, true⟩, by simp [Step.valid], rfl⟩

/-- **The people cannot be bypassed.** Every step of every valid route was
accepted by the people. -/
theorem people_on_every_step (e : Bool) (r : Rules) (steps : List Step) (r' : Rules)
    (h : run e r steps = some r') : ∀ s ∈ steps, s.peopleAccept = true := by
  induction steps generalizing r with
  | nil => simp
  | cons s rest ih =>
    simp only [run] at h
    split at h
    · rename_i hv
      intro t ht
      cases ht with
      | head => exact hv.1
      | tail _ hm => exact ih _ h t hm
    · cases h

/-- **The last double majority.** Starting from the current rules, a route
that ends with rules no longer requiring the cantons contains a step that the
cantons accepted: abolishing the cantonal majority needs a cantonal majority
once. -/
theorem abolishing_cantons_needs_cantons (e : Bool) (steps : List Step) (r' : Rules)
    (h : run e current steps = some r') (hr : r'.needsCantons = false) :
    ∃ s ∈ steps, s.cantonsAccept = true := by
  suffices ∀ r, r.needsCantons = true → run e r steps = some r' → ∃ s ∈ steps, s.cantonsAccept = true from
    this current rfl h
  intro r hr0 hrun
  induction steps generalizing r with
  | nil => simp [run] at hrun; subst hrun; simp_all
  | cons s rest ih =>
    simp only [run] at hrun
    split at hrun
    · rename_i hv
      exact ⟨s, List.mem_cons_self, hv.2.1 hr0⟩
    · cases hrun

/-- **What survives.** Under the reading that peremptory international law
binds as such, every step of every valid route respects it, including the
steps after the Constitution has stopped saying so. -/
theorem peremptory_survives (r : Rules) (steps : List Step) (r' : Rules)
    (h : run true r steps = some r') : ∀ s ∈ steps, s.respectsPeremptoryLaw = true := by
  induction steps generalizing r with
  | nil => simp
  | cons s rest ih =>
    simp only [run] at h
    split at h
    · rename_i hv
      intro t ht
      cases ht with
      | head => exact hv.2.2.2 (by simp)
      | tail _ hm => exact ih _ h t hm
    · cases h

/-- **Without that reading the limit is removable.** If the limit bound only
as long as the text states it, a two-step route would escape it: first delete
the clauses (a revision that itself respects peremptory law), then adopt a
text that does not. -/
theorem textual_limit_removable :
    ∃ steps : List Step, run false current steps = some ⟨true, true, false⟩ ∧
      ∃ s ∈ steps, s.respectsPeremptoryLaw = false := by
  refine ⟨[⟨⟨true, true, false⟩, true, true, true, true⟩, ⟨⟨true, true, false⟩, true, false, true, true⟩],
    by decide, _, List.mem_cons_of_mem _ List.mem_cons_self, rfl⟩

/-- The two readings differ exactly on such routes: with the external reading,
the same two steps are invalid. -/
theorem external_blocks_route :
    run true current [⟨⟨true, true, false⟩, true, true, true, true⟩,
      ⟨⟨true, true, false⟩, true, false, true, true⟩] = none := by decide


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem revisionRoutes_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("192", "1"), ("193", "4"), ("194", "2"), ("195", "")] = true := by
  decide +kernel

end SwissLaw.BV.Routes
