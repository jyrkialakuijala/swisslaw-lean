import SwissLaw.Gen.BV

/-!
# Der Bundesrat — Art. 175–176 BV

The composition of the Federal Council and the rotation of its presidency
(ROADMAP 5). Art. 175 Abs. 3, eligibility, is in `BV.PoliticalRights`.

Abs. 1 of Art. 175 is a rule of validity: seven members. Abs. 4 is not: it asks
the Federal Assembly to take something into account. The model keeps the two
apart, and a theorem shows that an election can meet Abs. 1 while one language
region has no member.
-/

namespace SwissLaw.BV.FederalCouncil

/-- The four language regions of Art. 4 BV («Die Landessprachen sind Deutsch,
Französisch, Italienisch und Rätoromanisch»). -/
inductive Language
  | german
  | french
  | italian
  | romansh
  deriving DecidableEq, Repr

/-- A member of the Federal Council: a name, and the language region the
member is counted to (a fact about the person, not about the canton). -/
structure Member where
  name : String
  language : Language
  deriving DecidableEq, Repr

/-- A Federal Council as elected. -/
abbrev Council := List Member

/-- **Art. 175 Abs. 1 BV.** «Der Bundesrat besteht aus sieben Mitgliedern.»
Seven distinct persons. -/
def wellComposed (c : Council) : Bool := c.length == 7 && (c.map (·.name)).Nodup

/-- **Art. 175 Abs. 4 BV.** «Dabei ist darauf Rücksicht zu nehmen, dass die
Landesgegenden und Sprachregionen angemessen vertreten sind.» The language
regions that have a member. Reading adopted [BV Art. 175 Abs. 4]: «Rücksicht zu nehmen» is a duty to
take into account, not a condition of the election's validity; what is
«angemessen» is for the Federal Assembly. The model reports, it does not
judge. -/
def languagesRepresented (c : Council) : List Language :=
  [Language.german, .french, .italian, .romansh].filter fun l => c.any (·.language == l)

/-- A Council of seven German-speaking members. -/
def allGerman : Council :=
  ["A", "B", "C", "D", "E", "F", "G"].map fun n => ⟨n, .german⟩

/-- Abs. 1 and Abs. 4 are independent: a Council can be validly composed while
only one language region is represented. -/
theorem abs4_is_not_a_validity_condition :
    wellComposed allGerman = true ∧ languagesRepresented allGerman = [.german] := by
  decide

/-! ## The presidency — Art. 176 -/

/-- The presidency of one year: indices into the Council. -/
structure Presidency where
  president : Nat
  vice : Nat
  deriving DecidableEq, Repr

/-- **Art. 176 Abs. 2 BV.** «Die Bundespräsidentin oder der Bundespräsident und
die Vizepräsidentin oder der Vizepräsident des Bundesrates werden von der
Bundesversammlung aus den Mitgliedern des Bundesrates auf die Dauer eines
Jahres gewählt.» Both are members (of a Council of `n`). Reading adopted [BV Art. 176 Abs. 2]: they
are two different members. -/
def Presidency.valid (n : Nat) (p : Presidency) : Bool :=
  p.president < n && p.vice < n && p.president != p.vice

/-- **Art. 176 Abs. 3 BV.** «Die Wiederwahl für das folgende Jahr ist
ausgeschlossen. Die Bundespräsidentin oder der Bundespräsident kann nicht zur
Vizepräsidentin oder zum Vizepräsidenten des folgenden Jahres gewählt werden.» -/
def mayFollow (this next : Presidency) : Bool :=
  next.president != this.president && next.vice != this.president

/-- A sequence of presidencies, year by year, meets Art. 176 Abs. 2–3. -/
def validSequence (n : Nat) : List Presidency → Bool
  | [] => true
  | [p] => p.valid n
  | p :: q :: rest => p.valid n && mayFollow p q && validSequence n (q :: rest)

/-- The customary rotation: in year `y`, member `y mod 7` presides and the
next one is vice-president. -/
def rotation (y : Nat) : Presidency := ⟨y % 7, (y + 1) % 7⟩

/-- The rotation meets Art. 176 Abs. 2–3 in every year and from every year to
the next, for ever: the vice-president of one year presides the next, and the
president is neither re-elected nor made vice-president. -/
theorem rotation_valid (y : Nat) :
    (rotation y).valid 7 = true ∧ mayFollow (rotation y) (rotation (y + 1)) = true := by
  have h1 : y % 7 < 7 := Nat.mod_lt _ (by decide)
  have h2 : (y + 1) % 7 < 7 := Nat.mod_lt _ (by decide)
  have h3 : y % 7 ≠ (y + 1) % 7 := by omega
  have h5 : y % 7 ≠ (y + 1 + 1) % 7 := by omega
  simp [rotation, Presidency.valid, mayFollow, h1, h2, h3, Ne.symm h3, Ne.symm h5]

/-- Re-electing the president for the following year is excluded. -/
example : validSequence 7 [⟨0, 1⟩, ⟨0, 2⟩] = false := by decide

/-- So is making the president the next year's vice-president. -/
example : validSequence 7 [⟨0, 1⟩, ⟨1, 0⟩] = false := by decide

/-- The president may return after a year's pause. -/
example : validSequence 7 [⟨0, 1⟩, ⟨1, 2⟩, ⟨0, 3⟩] = true := by decide

/-- Every provision of Art. 175–176 BV cited in this module is in force. -/
theorem federalCouncil_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("4", ""), ("175", "1"), ("175", "4"), ("176", "2"), ("176", "3")] = true := by
  decide +kernel

end SwissLaw.BV.FederalCouncil
