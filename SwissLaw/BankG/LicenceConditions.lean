import SwissLaw.Money
import SwissLaw.Gen.BankG
import SwissLaw.Gen.BankV

/-!
# Bewilligungsvoraussetzungen — Art. 3 BankG, Art. 10–17 BankV

The conditions for the banking licence (ROADMAP 8) as a checklist: each
condition of Art. 3 Abs. 2 BankG, with the provisions of the BankV that give
it content, and a function that names the conditions an application fails.
And the notification duties for qualified participations, with their
thresholds of 10, 20, 33 and 50 percent (ROADMAP 9).

Whether persons «einen guten Ruf geniessen», whether an organisation is
appropriate and whether the business requires a separate board are judgments,
inputs marked *assessment*.
-/

namespace SwissLaw.BankG.Conditions

/-- How the bank comes into being: Art. 15 and 16 BankV differ. -/
inductive Formation
  /-- A new bank (Art. 15 BankV). -/
  | founded
  /-- An existing undertaking converted into a bank (Art. 16 BankV), with its
  common equity tier 1 after the corrections of Art. 31–40 ERV. -/
  | converted (cet1 : CHF)
  deriving DecidableEq, Repr

/-- What an application for a banking licence shows. -/
structure Application where
  /-- *Assessment* (Art. 3 Abs. 2 Bst. a): the articles «den Geschäftskreis
  genau umschreibt und die ihrer Geschäftstätigkeit entsprechende
  Verwaltungsorganisation vorsieht». -/
  scopeAndOrganisation : Bool
  /-- *Assessment*: «wo der Geschäftszweck oder der Geschäftsumfang es
  erfordert», a separate body for «Oberleitung, Aufsicht und Kontrolle». -/
  boardRequired : Bool
  /-- Members of the board of directors (0: no separate board). -/
  boardMembers : Nat
  /-- Board members who also belong to the executive management. -/
  boardInManagement : Nat
  /-- Art. 12 Abs. 1 and 4 BankV: separation of functions, internal control
  system and internal audit in place, or exempted by the FINMA. -/
  internalOrganisation : Bool
  formation : Formation
  /-- Fully paid-up capital. -/
  paidUpCapital : CHF
  /-- The FINMA grants an exception under Art. 17 BankV (central
  organisation). -/
  capitalException : Bool := false
  /-- *Assessment* (Bst. c): the persons entrusted with administration and
  management «einen guten Ruf geniessen und Gewähr für eine einwandfreie
  Geschäftstätigkeit bieten». -/
  fitAndProper : Bool
  /-- *Assessment* (Bst. cbis): the qualified participants ensure «dass sich ihr
  Einfluss nicht zum Schaden einer umsichtigen und soliden Geschäftstätigkeit
  auswirkt». -/
  participantsSound : Bool
  /-- Bst. d and Art. 10 BankV: the managers reside where they can manage
  «tatsächlich und verantwortlich», and «Die Bank muss tatsächlich von der
  Schweiz aus geleitet werden». -/
  managedFromSwitzerland : Bool
  deriving DecidableEq, Repr

/-- **Art. 15 Abs. 1 BankV.** «Das Mindestkapital beträgt 10 Millionen Franken.
Es muss voll einbezahlt sein.» -/
def minimumCapital : CHF := 10000000

namespace Application

/-- **Art. 3 Abs. 2 Bst. b BankG** with Art. 15–17 BankV: the minimum capital.
A converted undertaking may show less paid-up capital if its CET1 reaches the
minimum (Art. 16 Abs. 1 BankV). -/
def capitalMet (a : Application) : Bool :=
  a.capitalException ||
  match a.formation with
  | .founded => decide (minimumCapital ≤ a.paidUpCapital)
  | .converted cet1 => decide (minimumCapital ≤ a.paidUpCapital) || decide (minimumCapital ≤ cet1)

/-- **Art. 3 Abs. 2 Bst. a BankG** with Art. 11 BankV: a required board has
«mindestens drei Mitglieder» (Abs. 1), and «Kein Mitglied des für die
Oberleitung, Aufsicht und Kontrolle verantwortlichen Organs einer Bank darf dem
Organ angehören, das mit der Geschäftsführung betraut ist» (Abs. 2). The
exceptions of Abs. 3 are not modelled. -/
def bodiesMet (a : Application) : Bool :=
  !a.boardRequired || (decide (3 ≤ a.boardMembers) && a.boardInManagement == 0)

/-- The conditions the application fails, each with its provision. -/
def failures (a : Application) : List String :=
  (if a.scopeAndOrganisation then [] else ["Art. 3 Abs. 2 Bst. a BankG"]) ++
  (if a.bodiesMet then [] else ["Art. 3 Abs. 2 Bst. a BankG, Art. 11 BankV"]) ++
  (if a.internalOrganisation then [] else ["Art. 3 Abs. 2 Bst. a BankG, Art. 12 BankV"]) ++
  (if a.capitalMet then [] else ["Art. 3 Abs. 2 Bst. b BankG, Art. 15–16 BankV"]) ++
  (if a.fitAndProper then [] else ["Art. 3 Abs. 2 Bst. c BankG"]) ++
  (if a.participantsSound then [] else ["Art. 3 Abs. 2 Bst. cbis BankG"]) ++
  (if a.managedFromSwitzerland then [] else ["Art. 3 Abs. 2 Bst. d BankG, Art. 10 BankV"])

/-- **Art. 3 Abs. 2 BankG.** «Die Bewilligung wird erteilt, wenn: …» all the
conditions hold. (Further conditions the FINMA *may* set for foreign-controlled
banks, Art. 3bis, and groups, Art. 3b, are not modelled.) -/
def licensable (a : Application) : Bool := a.failures.isEmpty

theorem licensable_iff (a : Application) :
    a.licensable = true ↔
      a.scopeAndOrganisation = true ∧ a.bodiesMet = true ∧ a.internalOrganisation = true ∧
      a.capitalMet = true ∧ a.fitAndProper = true ∧ a.participantsSound = true ∧
      a.managedFromSwitzerland = true := by
  unfold licensable failures
  cases a.scopeAndOrganisation <;> cases a.bodiesMet <;> cases a.internalOrganisation <;>
    cases a.capitalMet <;> cases a.fitAndProper <;> cases a.participantsSound <;>
    cases a.managedFromSwitzerland <;> decide

/-- A new bank with less than CHF 10 million paid up and no exception is not
licensed, whatever else it shows. -/
theorem founded_needs_ten_million (a : Application) (hf : a.formation = .founded)
    (hc : a.paidUpCapital < minimumCapital) (he : a.capitalException = false) :
    a.licensable = false := by
  cases h : a.licensable
  · rfl
  · have := ((licensable_iff a).1 h).2.2.2.1
    simp [capitalMet, hf, he] at this
    omega

/-- A board member who also manages makes a required board fail Art. 11 Abs. 2
BankV. -/
theorem no_dual_role (a : Application) (hr : a.boardRequired = true)
    (hd : 0 < a.boardInManagement) : a.bodiesMet = false := by
  simp [bodiesMet, hr]
  intro _
  omega

end Application

/-- A founding with all conditions met. -/
def newBank : Application :=
  { scopeAndOrganisation := true, boardRequired := true, boardMembers := 5,
    boardInManagement := 0, internalOrganisation := true, formation := .founded,
    paidUpCapital := 12000000, fitAndProper := true, participantsSound := true,
    managedFromSwitzerland := true }

example : newBank.licensable = true := by decide
/-- The same with a board of two and CHF 8 million fails two conditions. -/
example : { newBank with boardMembers := 2, paidUpCapital := 8000000 }.failures =
    ["Art. 3 Abs. 2 Bst. a BankG, Art. 11 BankV", "Art. 3 Abs. 2 Bst. b BankG, Art. 15–16 BankV"] := by
  decide
/-- A converted securities firm with CHF 6 million paid up but CHF 11 million
of CET1 meets the capital condition (Art. 16 Abs. 1 BankV). -/
example : { newBank with formation := .converted 11000000, paidUpCapital := 6000000 }.licensable
    = true := by decide

/-! ## Qualified participations — Art. 3 Abs. 2 Bst. cbis, Abs. 5–6 BankG (ROADMAP 9) -/

/-- A holding in capital or votes, in basis points (1 % = 100). -/
abbrev Share := BasisPoints

/-- **Art. 3 Abs. 2 Bst. cbis BankG.** A participation is qualified at
«mindestens 10 Prozent des Kapitals oder der Stimmen», or where the holder can
otherwise influence the business decisively (*assessment*, `influence`). -/
def qualified (capital votes : Share) (influence : Bool := false) : Bool :=
  influence || decide (pct 10 ≤ capital) || decide (pct 10 ≤ votes)

/-- The thresholds of Abs. 5: the qualified participation itself (10 %), and
«die Schwellen von 20, 33 oder 50 Prozent des Kapitals oder der Stimmen». -/
def thresholds : List Share := [pct 10, pct 20, pct 33, pct 50]

/-- How many thresholds a share reaches. -/
def level (s : Share) : Nat := (thresholds.filter (· ≤ s)).length

/-- **Art. 3 Abs. 5 BankG.** A change of a holding from `before` to `after`
must be notified to the FINMA beforehand when it acquires or disposes of a
qualified participation, or when the thresholds of 20, 33 or 50 % «erreicht
oder über- beziehungsweise unterschritten werden»: exactly when the change
crosses a threshold, in either direction. Applied to capital and votes
separately. -/
def mustNotify (before after : Share) : Bool := level before != level after

/-- Notification is symmetric: disposing of what was acquired is notified the
same way. -/
theorem mustNotify_symm (a b : Share) : mustNotify a b = mustNotify b a := by
  unfold mustNotify; cases h : level a == level b <;> simp_all [bne, BEq.comm]

/-- A change within a band is never notified. -/
example : mustNotify (pct 21) (pct 32) = false := by decide
/-- Reaching 20 % exactly is notified. -/
example : mustNotify (pct 19) (pct 20) = true := by decide
/-- Falling below 33 % is notified. -/
example : mustNotify (pct 33) 3299 = true := by decide
/-- Acquiring 9.99 % is not; 10 % is. -/
example : mustNotify 0 999 = false ∧ mustNotify 0 (pct 10) = true := by decide
/-- One step from 5 % to 60 % crosses all four thresholds and is notified. -/
example : level (pct 60) - level (pct 5) = 4 := by decide

/-- **Art. 13 Abs. 1 BankV.** «Die Bank hat der FINMA innert 60 Tagen nach
Abschluss des Geschäftsjahres eine Aufstellung der an ihr qualifiziert
Beteiligten einzureichen.» The annual list of Art. 3 Abs. 6 BankG: the last
day, as days after the end of the financial year. -/
def annualListDays : Nat := 60

/-- Every provision cited in this module is in force. -/
theorem conditions_provisions_in_force :
    SwissLaw.Gen.BankG.act.allInForce
      [("3", "2"), ("3", "2/a"), ("3", "2/b"), ("3", "2/c"), ("3", "2/cbis"), ("3", "2/d"),
       ("3", "5"), ("3", "6")] = true ∧
    SwissLaw.Gen.BankV.act.allInForce
      [("10", ""), ("11", "1"), ("11", "2"), ("12", "1"), ("12", "4"), ("13", "1"),
       ("15", "1"), ("16", "1"), ("17", "")] = true := by
  decide +kernel

end SwissLaw.BankG.Conditions
