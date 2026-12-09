import SwissLaw.Gen.BV
import SwissLaw.BV.Cantons

/-!
# Erforderliche Mehrheiten — Art. 142 BV

Popular majority (*Volksmehr*) and majority of the cantons (*Ständemehr*).
-/

namespace SwissLaw.BV

/-- Votes for and against a proposal. Blank and invalid ballots are not part of
a tally: «Mehrheit der Stimmenden» is read as the majority of valid votes cast
for or against (so also Art. 13 BPR, SR 161.1). -/
structure Tally where
  yes : Nat
  no : Nat
deriving DecidableEq, Repr

/-- «… wenn die Mehrheit der Stimmenden sich dafür ausspricht»: strictly more
yes than no. A tie is not a majority in favour. -/
def Tally.accepts (t : Tally) : Prop := t.no < t.yes

instance (t : Tally) : Decidable t.accepts := inferInstanceAs (Decidable (t.no < t.yes))

/-- The result of a federal popular vote, canton by canton. -/
abbrev Returns := Canton → Tally

namespace Returns

/-- The national tally: the sum of the cantonal results. -/
def national (r : Returns) : Tally :=
  ⟨Canton.sum fun c => (r c).yes, Canton.sum fun c => (r c).no⟩

/-- **Art. 142 Abs. 1 BV** (*Volksmehr*). «Die Vorlagen, die dem Volk zur
Abstimmung unterbreitet werden, sind angenommen, wenn die Mehrheit der
Stimmenden sich dafür ausspricht.» -/
def peopleAccept (r : Returns) : Prop := r.national.accepts

instance (r : Returns) : Decidable r.peopleAccept := by
  unfold peopleAccept; infer_instance

/-- **Art. 142 Abs. 3 BV.** «Das Ergebnis der Volksabstimmung im Kanton gilt als
dessen Standesstimme.» The weight (in half votes) that canton `c` contributes
to the yes side. -/
def standesYesOf (r : Returns) (c : Canton) : Nat :=
  if (r c).accepts then c.standesHalves else 0

/-- Cantonal votes in favour, in half votes (Art. 142 Abs. 3 and 4). -/
def standesYes (r : Returns) : Nat := Canton.sum r.standesYesOf

/-- *Ständemehr*: «die Mehrheit der Stände», i.e. more than half of the 23
cantonal votes. -/
def cantonsAccept (r : Returns) : Prop := Canton.totalStandesHalves < 2 * r.standesYes

instance (r : Returns) : Decidable r.cantonsAccept := by
  unfold cantonsAccept; infer_instance

end Returns

/-- Which majority a ballot question needs. -/
inductive RequiredMajority where
  /-- Art. 142 Abs. 1: the people alone. -/
  | people
  /-- Art. 142 Abs. 2: people and cantons (*doppeltes Mehr*). -/
  | peopleAndCantons
deriving DecidableEq, Repr

/-- **Art. 142 Abs. 1 and 2 BV.** Abs. 2: «Die Vorlagen, die Volk und Ständen zur
Abstimmung unterbreitet werden, sind angenommen, wenn die Mehrheit der
Stimmenden und die Mehrheit der Stände sich dafür aussprechen.» -/
def accepted (m : RequiredMajority) (r : Returns) : Prop :=
  match m with
  | .people => r.peopleAccept
  | .peopleAndCantons => r.peopleAccept ∧ r.cantonsAccept

instance (m : RequiredMajority) (r : Returns) : Decidable (accepted m r) := by
  cases m <;> (simp only [accepted]; infer_instance)

/-! ## Consequences -/

/-- No more than the 23 cantonal votes can be cast in favour. -/
theorem Returns.standesYes_le (r : Returns) : r.standesYes ≤ 46 := by
  have h : Canton.sum r.standesYesOf ≤ Canton.sum Canton.standesHalves :=
    Canton.sum_le_sum fun c => by unfold Returns.standesYesOf; split <;> omega
  have := Canton.totalStandesHalves_eq
  unfold Canton.totalStandesHalves at this
  unfold Returns.standesYes; omega

/-- The *Ständemehr* is reached with exactly 12 of 23 cantonal votes
(24 half votes) or more. -/
theorem Returns.cantonsAccept_iff (r : Returns) : r.cantonsAccept ↔ 24 ≤ r.standesYes := by
  unfold Returns.cantonsAccept; rw [Canton.totalStandesHalves_eq]; omega

/-- A split of 11½ to 11½ cantonal votes is a rejection: the tie that the half
votes make possible does not amount to «die Mehrheit der Stände». -/
theorem Returns.tie_of_cantons_rejects (r : Returns) (h : r.standesYes = 23) :
    ¬ r.cantonsAccept := by
  rw [Returns.cantonsAccept_iff]; omega

/-- A proposal needing the double majority is never accepted without the
popular majority. -/
theorem accepted_peopleAndCantons_imp_people (r : Returns)
    (h : accepted .peopleAndCantons r) : accepted .people r := h.1

/-- If every canton accepts, people and cantons accept. -/
theorem accepted_of_all_cantons (r : Returns) (h : ∀ c, (r c).accepts) :
    accepted .peopleAndCantons r := by
  refine ⟨?_, ?_⟩
  · show Canton.sum (fun c => (r c).no) < Canton.sum (fun c => (r c).yes)
    have hle : Canton.sum (fun c => (r c).no + 1) ≤ Canton.sum (fun c => (r c).yes) :=
      Canton.sum_le_sum fun c => h c
    have hlt : Canton.sum (fun c => (r c).no) < Canton.sum (fun c => (r c).no + 1) := by
      have h1 := Canton.sum_eq fun c => (r c).no
      have h2 := Canton.sum_eq fun c => (r c).no + 1
      omega
    omega
  · have : r.standesYesOf = Canton.standesHalves := by
      funext c; simp [Returns.standesYesOf, h c]
    rw [Returns.cantonsAccept_iff, Returns.standesYes, this]
    have := Canton.totalStandesHalves_eq
    unfold Canton.totalStandesHalves at this
    omega


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem majorities_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("142", "1"), ("142", "2"), ("142", "3"), ("142", "4")] = true := by
  decide +kernel

end SwissLaw.BV
