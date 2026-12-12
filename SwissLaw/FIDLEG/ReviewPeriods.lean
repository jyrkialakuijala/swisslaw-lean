import SwissLaw.Time
import SwissLaw.Gen.FIDLEG
import SwissLaw.Gen.FIDLEV

/-!
# Prospectus review periods — FIDLEG Art. 53, FIDLEV Art. 68–69

ROADMAP 49. The review body must report deficiencies «innerhalb von 10
Kalendertagen ab dessen Eingang» (Art. 53 Abs. 3), decide «innert 10
Kalendertagen ab Eingang des gegebenenfalls nachgebesserten Prospekts» (Abs. 4),
and, for new issuers, within 20 (Abs. 5). Silence is not approval (Abs. 6).

Art. 53 Abs. 1 subjects the procedure to the VwVG, whose Art. 20 moves a last
day that is a weekend day or holiday to the next working day and whose Art. 22a
suspends periods fixed in days over Easter, summer and Christmas. Whether those
rules reach the review body's own periods, which the act fixes in
«Kalendertage», is a reading. The module computes both (`deadline`,
`deadlineVwVG`); they agree in most of the year and differ by up to about two
weeks around the holidays.
-/

namespace SwissLaw.FIDLEG.ReviewPeriods

open SwissLaw

/-- **FIDLEV Art. 69 Abs. 1–3.** Not a new issuer if it «a. innerhalb der letzten
drei Jahre für von ihm ausgegebene oder von ihm sichergestellte Effekten bei der
um Genehmigung ersuchten Prüfstelle einen Prospekt zur Prüfung eingereicht hat;
oder b. zum Zeitpunkt der Gesuchstellung von ihm ausgegebene oder von ihm
sichergestellte Effekten an einem Schweizer Handelsplatz oder Schweizer
DLT-Handelssystem zum Handel zugelassen sind», the three years measured from
the first submission of the complete prospectus (Abs. 3). A guarantor may meet
the conditions (Abs. 2). -/
structure Issuer where
  /-- The last earlier submission to the same review body, if any. -/
  lastSubmission : Option Date
  /-- Securities admitted to a Swiss trading venue or DLT trading system. -/
  admitted : Bool
  /-- A third-party guarantor that meets Bst. a or b itself. -/
  guarantorQualifies : Bool := false
  deriving Repr

def Issuer.isNew (i : Issuer) (firstSubmission : Date) : Bool :=
  let recent := match i.lastSubmission with
    | some d => decide (d ≤ firstSubmission) && decide (firstSubmission ≤ d.addYears 3)
    | none => false
  !(recent || i.admitted || i.guarantorQualifies)

/-- **Art. 53 Abs. 4–5 FIDLEG.** The length of the decision period. -/
def decisionDays (isNew : Bool) : Nat := if isNew then 20 else 10

/-- **Art. 53 Abs. 3–5 FIDLEG, FIDLEV Art. 68** («Die Frist beginnt mit Eingang
des Gesuchs um Prüfung des vollständigen Prospekts»), read as calendar days:
the last day of a period of `n` days from `receipt`. -/
def deadline (receipt : Date) (n : Nat) : Date := receipt.addDays n

/-- The reading under which VwVG Art. 20 and 22a apply. -/
def deadlineVwVG (holiday : Date → Bool) (receipt : Date) (n : Nat) : Date :=
  periodEndSuspended holiday receipt n

/-- In June the two readings agree: received Friday 5 June 2026, deadline Monday
15 June. -/
theorem june_agree :
    deadline ⟨2026, 6, 5⟩ 10 = ⟨2026, 6, 15⟩ ∧
    periodEnd commonHolidays ⟨2026, 6, 5⟩ 10 = ⟨2026, 6, 15⟩ := by
  decide +kernel

/-- Before Christmas they part: a prospectus received on 17 December 2026 must
be dealt with by 27 December under the calendar-day reading, by 12 January 2027
if the VwVG suspension applies. -/
theorem december_differ :
    deadline ⟨2026, 12, 17⟩ 10 = ⟨2026, 12, 27⟩ ∧
    deadlineVwVG commonHolidays ⟨2026, 12, 17⟩ 10 = ⟨2027, 1, 12⟩ := by
  decide +kernel

/-! ## The procedure -/

/-- What the review body did with one submission. -/
inductive Act where
  /-- Abs. 3: deficiencies reported, amendment requested, on the given day. -/
  | deficient (on : Date)
  /-- Abs. 4: approved on the given day. -/
  | approved (on : Date)
  /-- Refused on the given day. -/
  | refused (on : Date)
  /-- Nothing yet. -/
  | silent
  deriving Repr, DecidableEq

/-- Whether an act on a submission received on `receipt` met its period. -/
def timely (isNew : Bool) (receipt : Date) : Act → Bool
  | .deficient on => decide (on ≤ deadline receipt 10)
  | .approved on | .refused on => decide (on ≤ deadline receipt (decisionDays isNew))
  | .silent => true

/-- **Art. 53 Abs. 6 FIDLEG.** «Ergeht innert der in den Absätzen 4 und 5
genannten Fristen kein Entscheid der Prüfstelle, so gilt dies nicht als
Genehmigung des Prospekts.» Only an express approval approves. -/
def approvedProspectus (history : List Act) : Bool :=
  history.any fun a => match a with
    | .approved _ => true
    | _ => false

theorem silence_not_approval (n : Nat) : approvedProspectus (List.replicate n .silent) = false := by
  simp [approvedProspectus]

/-- Each amendment restarts the decision period (Abs. 4: «ab Eingang des
gegebenenfalls nachgebesserten Prospekts»): a review body can stay within every
period and still take 30 days over two rounds for an established issuer. -/
theorem rounds_add_up :
    timely false ⟨2026, 3, 2⟩ (.deficient ⟨2026, 3, 12⟩) = true ∧
    timely false ⟨2026, 3, 22⟩ (.approved ⟨2026, 4, 1⟩) = true := by
  decide +kernel

/-- An issuer that submitted to the same body three years ago to the day is
not new; one day later it is. -/
theorem three_year_edge :
    Issuer.isNew ⟨some ⟨2023, 5, 10⟩, false, false⟩ ⟨2026, 5, 10⟩ = false ∧
    Issuer.isNew ⟨some ⟨2023, 5, 10⟩, false, false⟩ ⟨2026, 5, 11⟩ = true := by
  decide +kernel

/-- Every provision cited in this module is in force. -/
theorem review_periods_provisions_in_force :
    SwissLaw.Gen.FIDLEG.act.allInForce [("53", "1"), ("53", "3"), ("53", "4"), ("53", "5"),
      ("53", "6")] = true ∧
    SwissLaw.Gen.FIDLEV.act.allInForce [("68", ""), ("69", "1"), ("69", "2"), ("69", "3")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FIDLEG.ReviewPeriods
