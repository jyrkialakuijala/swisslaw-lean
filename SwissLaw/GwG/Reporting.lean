import SwissLaw.Basic
import SwissLaw.Gen.GwG
import SwissLaw.Gen.GwV

/-!
# Pflichten bei Geldwäschereiverdacht — Art. 9–10a GwG, Art. 12a–12b GwV

Sources:
* Geldwäschereigesetz (GwG) vom 10. Oktober 1997, SR 955.0, version of
  1 October 2026.
* Verordnung über die Bekämpfung der Geldwäscherei und der
  Terrorismusfinanzierung (Geldwäschereiverordnung, GwV) vom 11. November 2015,
  SR 955.01, version of 1 October 2026.

When a financial intermediary must report to the Money Laundering Reporting
Office (Meldestelle, MROS), when it must freeze the assets and for how long,
when it may end the business relationship, and whom it may tell.

Days are numbered as by `Date.toDays`. Public holidays are an input
(`Calendar.holidays`): they differ between cantons. Whether a suspicion is
«begründet», whether it has been «ausgeräumt», and whether information is
«erforderlich» are assessments the caller supplies.
-/

namespace SwissLaw.GwG

/-! ## The duty to report (Art. 9 GwG) -/

/-- What the intermediary knows. All fields are *assessments* by the caller. -/
structure Knowledge where
  /-- The assets are connected with one of Art. 9 Abs. 1 Bst. a Ziff. 1–4
  (an offence under Art. 260ter or 305bis StGB, proceeds of a felony or of a
  qualified tax offence, assets under the control of a criminal or terrorist
  organisation, terrorist financing) — known for certain. -/
  knows : Bool := false
  /-- Abs. 1quinquies: «einen konkreten Hinweis». -/
  concreteIndication : Bool := false
  /-- Abs. 1quinquies: «mehrere Anhaltspunkte». -/
  severalIndications : Bool := false
  /-- Abs. 1quinquies: the suspicion has been dispelled by clarifications under
  Art. 6. -/
  dispelled : Bool := false
  /-- Bst. b: negotiations were broken off because of such a suspicion. -/
  brokeOffNegotiations : Bool := false
  /-- Bst. c: the data forwarded under Art. 22a Abs. 2 or 3 match. -/
  listMatch : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 9 Abs. 1quinquies GwG.** «In den Fällen nach Absatz 1 liegt ein
begründeter Verdacht vor, wenn der Finanzintermediär einen konkreten Hinweis
oder mehrere Anhaltspunkte hat, dass für die in die Geschäftsbeziehung
involvierten Vermögenswerte Absatz 1 Buchstabe a erfüllt sein könnte, und
dieser Verdacht aufgrund zusätzlicher Abklärungen gemäss Artikel 6 nicht
ausgeräumt werden kann.» -/
def Knowledge.foundedSuspicion (k : Knowledge) : Bool :=
  (k.concreteIndication || k.severalIndications) && !k.dispelled

/-- The letter of Art. 9 Abs. 1 GwG under which a report is due. -/
inductive Ground where
  /-- Bst. a: «weiss oder den begründeten Verdacht hat». -/
  | assets
  /-- Bst. b: broken-off negotiations. -/
  | negotiations
  /-- Bst. c: list match. -/
  | listMatch
  deriving DecidableEq, Repr

/-- **Art. 9 Abs. 1 GwG.** «Ein Finanzintermediär muss der Meldestelle für
Geldwäscherei nach Artikel 23 (Meldestelle) unverzüglich Meldung erstatten,
wenn er: a. weiss oder den begründeten Verdacht hat, dass die in die
Geschäftsbeziehung involvierten Vermögenswerte: … b. Verhandlungen zur Aufnahme
einer Geschäftsbeziehung wegen eines begründeten Verdachts nach Buchstabe a
abbricht; c. aufgrund der nach Artikel 6 Absatz 2 Buchstabe d durchgeführten
Abklärungen weiss oder Grund zur Annahme hat, dass die … weitergeleiteten Daten
… entsprechen.»

Returns the grounds that apply; the duty exists if the list is not empty.
Reading adopted [GwG Art. 9 Abs. 1 Bst. b]: Bst. b presupposes a founded suspicion; `brokeOffNegotiations`
alone does not suffice. -/
def grounds (k : Knowledge) : List Ground :=
  (if k.knows || k.foundedSuspicion then [.assets] else []) ++
  (if k.brokeOffNegotiations && (k.knows || k.foundedSuspicion) then [.negotiations] else []) ++
  (if k.listMatch then [.listMatch] else [])

/-- The professional context of Art. 9 Abs. 2 GwG. -/
structure Lawyer where
  /-- Bst. a: «sie oder er führt eine Finanztransaktion im Namen oder für
  Rechnung einer Kundin oder eines Kunden aus». -/
  executesFinancialTransaction : Bool
  /-- Bst. b: the information is protected «durch das Berufsgeheimnis nach
  Artikel 321 StGB». -/
  professionalSecret : Bool
  deriving DecidableEq, Repr

/-- **Art. 9 Abs. 1 and 2 GwG.** Abs. 2: «Wer als Anwältin oder Anwalt oder
Notarin oder Notar handelt, ist nur dann zur Verdachtsmeldung verpflichtet,
wenn die folgenden Voraussetzungen erfüllt sind: a. sie oder er führt eine
Finanztransaktion im Namen oder für Rechnung einer Kundin oder eines Kunden aus;
b. die Informationen, über die sie oder er verfügt, sind nicht durch das
Berufsgeheimnis nach Artikel 321 StGB geschützt.» `lawyer = none`: the
intermediary does not act as a lawyer or notary. -/
def mustReport (k : Knowledge) (lawyer : Option Lawyer := none) : Bool :=
  !(grounds k).isEmpty &&
  match lawyer with
  | none => true
  | some l => l.executesFinancialTransaction && !l.professionalSecret

/-- A dispelled suspicion triggers no report under Bst. a. -/
theorem dispelled_no_report (k : Knowledge) (h1 : k.knows = false) (h2 : k.dispelled = true)
    (h3 : k.listMatch = false) : mustReport k = false := by
  simp [mustReport, grounds, Knowledge.foundedSuspicion, h1, h2, h3]

/-- Knowledge always triggers a report, outside the lawyers' privilege. -/
theorem knows_report (k : Knowledge) (h : k.knows = true) : mustReport k = true := by
  simp [mustReport, grounds, h]

/-- A list match must be reported even without any suspicion. -/
theorem listMatch_report (k : Knowledge) (h : k.listMatch = true) : mustReport k = true := by
  simp [mustReport, grounds, h]

/-- Information protected by professional secrecy never has to be reported. -/
theorem secret_no_report (k : Knowledge) (t : Bool) :
    mustReport k (some ⟨t, true⟩) = false := by
  simp [mustReport]

/-- Bank A has a concrete indication that Client X's deposit derives from a
felony and its clarifications do not dispel it. -/
example : grounds { concreteIndication := true } = [.assets] := by decide
example : mustReport { severalIndications := true, dispelled := true } = false := by decide

/-! ## Days -/

/-- A day, numbered as by `Date.toDays`. A notation, so that `omega` sees a
plain `Nat`. -/
local notation "Day" => Nat

/-- Day of the week, 0 = Monday … 6 = Sunday. -/
def weekday (d : Day) : Nat := (d + 2) % 7

-- 9 December 2026 is a Wednesday.
#guard weekday (Date.mk 2026 12 9).toDays == 2

/-- The public holidays that apply to the intermediary. -/
structure Calendar where
  holidays : List Day := []
  deriving DecidableEq, Repr

/-- How «Werktage» in Art. 10 Abs. 2 GwG are read. -/
inductive WerktagReading where
  /-- Monday to Saturday, as in ordinary usage. -/
  | monToSat
  /-- Monday to Friday, the same as the «Arbeitstage» of the GwV. -/
  | monToFri
  deriving DecidableEq, Repr

/-- A «Werktag» (Art. 10 Abs. 2 GwG). -/
def isWerktag (r : WerktagReading) (cal : Calendar) (d : Day) : Bool :=
  !(cal.holidays.contains d) &&
  match r with
  | .monToSat => decide (weekday d < 6)
  | .monToFri => decide (weekday d < 5)

/-- An «Arbeitstag» (Art. 9b Abs. 1 GwG, Art. 12b Abs. 1 GwV): Monday to
Friday, not a holiday. -/
def isArbeitstag (cal : Calendar) (d : Day) : Bool :=
  !(cal.holidays.contains d) && decide (weekday d < 5)

/-- The number of days with property `p` among `s + 1, …, s + k`. -/
def countDays (p : Day → Bool) (s : Day) : Nat → Nat
  | 0 => 0
  | k + 1 => countDays p s k + if p (s + k + 1) then 1 else 0

/-- The number of days with property `p` strictly after `s` and strictly
before `d`: how many such days have fully elapsed when day `d` begins. -/
def elapsed (p : Day → Bool) (s d : Day) : Nat := countDays p s (d - s - 1)

theorem countDays_le_of_imp (p q : Day → Bool) (h : ∀ d, p d = true → q d = true) (s k : Nat) :
    countDays p s k ≤ countDays q s k := by
  induction k with
  | zero => simp [countDays]
  | succ k ih =>
    simp only [countDays]
    by_cases hp : p (s + k + 1) = true
    · simp [hp, h _ hp]; omega
    · simp [hp]; split <;> omega

theorem countDays_mono (p : Day → Bool) (s : Nat) {k k' : Nat} (h : k ≤ k') :
    countDays p s k ≤ countDays p s k' := by
  induction k' with
  | zero => simp_all
  | succ k' ih =>
    rcases Nat.lt_or_ge k (k' + 1) with hk | hk
    · have := ih (by omega); simp only [countDays]; omega
    · have : k = k' + 1 := by omega
      subst this; exact Nat.le_refl _

theorem elapsed_mono (p : Day → Bool) (s d d' : Day) (h : d ≤ d') :
    elapsed p s d ≤ elapsed p s d' := by
  unfold elapsed
  apply countDays_mono
  omega

/-- Every «Arbeitstag» is a «Werktag», on either reading. -/
theorem arbeitstag_werktag (r : WerktagReading) (cal : Calendar) (d : Day)
    (h : isArbeitstag cal d = true) : isWerktag r cal d = true := by
  cases r <;> simp only [isArbeitstag, isWerktag, Bool.and_eq_true, decide_eq_true_eq] at * <;>
    exact ⟨h.1, by omega⟩

/-- Hence fewer «Arbeitstage» than «Werktage» elapse in any period. -/
theorem elapsed_arbeit_le (r : WerktagReading) (cal : Calendar) (s d : Day) :
    elapsed (isArbeitstag cal) s d ≤ elapsed (isWerktag r cal) s d :=
  countDays_le_of_imp _ _ (arbeitstag_werktag r cal) _ _

/-! ## Freezing and ending the relationship (Art. 9a, 9b, 10 GwG, Art. 12a–12b GwV) -/

/-- The basis of a report, as far as Art. 10 distinguishes. -/
inductive Basis where
  /-- A report under Art. 9 Abs. 1 Bst. a GwG (or Art. 305ter Abs. 2 StGB). -/
  | suspicion
  /-- A report under Art. 9 Abs. 1 Bst. c GwG. -/
  | listMatch
  deriving DecidableEq, Repr

/-- The course of one reported case. -/
structure Case where
  basis : Basis
  /-- The day the report is made. -/
  reportDay : Day
  /-- The day MROS informs the intermediary «dass sie die gemeldeten
  Informationen einer Strafverfolgungsbehörde übermittelt», if it does. -/
  transmission : Option Day := none
  /-- The day an order of the prosecution authority reaches the intermediary,
  if one does. -/
  order : Option Day := none
  deriving DecidableEq, Repr

/-- **Art. 10 Abs. 1 and 1bis GwG**: the day the freeze starts.

* Abs. 1: «Der Finanzintermediär sperrt die ihm anvertrauten Vermögenswerte,
  die mit der Meldung nach Artikel 9 Absatz 1 Buchstabe a dieses Gesetzes oder
  nach Artikel 305ter Absatz 2 StGB im Zusammenhang stehen, sobald ihm die
  Meldestelle mitteilt, dass sie die gemeldeten Informationen einer
  Strafverfolgungsbehörde übermittelt.»
* Abs. 1bis: «Er sperrt unverzüglich die ihm anvertrauten Vermögenswerte, die
  mit der Meldung nach Artikel 9 Absatz 1 Buchstabe c im Zusammenhang stehen.»
  Reading adopted [GwG Art. 10 Abs. 1bis]: «unverzüglich» means on the day of the report. -/
def Case.freezeStart (c : Case) : Option Day :=
  match c.basis with
  | .suspicion => c.transmission
  | .listMatch => some c.reportDay

/-- **Art. 10 Abs. 2 GwG.** «Er erhält die Vermögenssperre aufrecht, bis eine
Verfügung der zuständigen Strafverfolgungsbehörde bei ihm eintrifft, längstens
aber fünf Werktage ab dem Zeitpunkt, in dem ihm die Meldestelle im Falle von
Absatz 1 die Übermittlung der gemeldeten Informationen mitgeteilt hat oder er im
Falle von Absatz 1bis der Meldestelle Meldung erstattet hat.»

Whether the statutory freeze is in effect on day `d`. Reading adopted [GwG Art. 10 Abs. 2]: the
five days are counted from the day after the starting day, and the freeze
lasts to the end of the fifth «Werktag»; from the day an order arrives the
assets are held under that order instead. -/
def frozen (r : WerktagReading) (cal : Calendar) (c : Case) (d : Day) : Bool :=
  match c.freezeStart with
  | none => false
  | some s =>
    decide (s ≤ d) && decide (elapsed (isWerktag r cal) s d < 5) &&
    match c.order with
    | some o => decide (d < o)
    | none => true

/-- **Art. 9b Abs. 1 GwG**: MROS informed the intermediary of a transmission
«innert 40 Arbeitstagen». -/
def Case.timelyTransmission (cal : Calendar) (c : Case) : Option Day :=
  match c.transmission with
  | some t => if elapsed (isArbeitstag cal) c.reportDay t < 40 then some t else none
  | none => none

/-- **When the intermediary may end the relationship of its own accord.**

* Art. 12a Abs. 1 GwV: «Ein Finanzintermediär darf eine Geschäftsbeziehung nicht
  von sich aus abbrechen, wenn die Voraussetzungen für eine Meldung nach Artikel
  9 GwG erfüllt sind …»
* Art. 9b Abs. 1 GwG: «Teilt die Meldestelle nach einer Meldung nach Artikel 9
  Absatz 1 Buchstabe a dieses Gesetzes oder nach Artikel 305ter Absatz 2 StGB
  dem Finanzintermediär nicht innert 40 Arbeitstagen mit, dass sie die
  gemeldeten Informationen einer Strafverfolgungsbehörde übermittelt, so kann
  der Finanzintermediär die Geschäftsbeziehung abbrechen.»
* Art. 12b Abs. 1 Bst. a GwV: if MROS does so inform it «innert 40
  Arbeitstagen …, und er nach dieser Mitteilung innert fünf Arbeitstagen keine
  Verfügung der Strafverfolgungsbehörde erhält»;
* Bst. b: «er nach einer Meldung nach Artikel 9 Absatz 1 Buchstabe c GwG nicht
  innert fünf Arbeitstagen eine Verfügung von der Strafverfolgungsbehörde
  erhält».

Once an order has arrived the intermediary waits for its lifting (Bst. c),
which is not modelled: the result is then `false`. -/
def mayTerminate (cal : Calendar) (c : Case) (d : Day) : Bool :=
  let orderArrived := match c.order with | some o => decide (o ≤ d) | none => false
  !orderArrived &&
  match c.basis with
  | .suspicion =>
    match c.timelyTransmission cal with
    | some t => decide (t ≤ d) && decide (5 ≤ elapsed (isArbeitstag cal) t d)
    | none => decide (40 ≤ elapsed (isArbeitstag cal) c.reportDay d)
  | .listMatch => decide (5 ≤ elapsed (isArbeitstag cal) c.reportDay d)

/-! ### Consequences -/

/-- **Art. 9a GwG.** After a report on suspicion, nothing is frozen until MROS
announces a transmission: «Während der durch die Meldestelle durchgeführten
Analyse nach Artikel 23 Absatz 2 führt der Finanzintermediär Kundenaufträge, die
nach Artikel 9 Absatz 1 Buchstabe a dieses Gesetzes oder nach Artikel 305ter
Absatz 2 StGB gemeldete Vermögenswerte betreffen, aus.» -/
theorem no_freeze_during_analysis (r : WerktagReading) (cal : Calendar) (c : Case) (d : Day)
    (hb : c.basis = .suspicion) (ht : ∀ t, c.transmission = some t → d < t) :
    frozen r cal c d = false := by
  unfold frozen Case.freezeStart
  rw [hb]
  cases h : c.transmission with
  | none => rfl
  | some t =>
    have : ¬ t ≤ d := Nat.not_le.mpr (ht t h)
    simp [this]

/-- A list match freezes the assets on the day of the report (unless an order
has already arrived). -/
theorem listMatch_frozen_at_once (r : WerktagReading) (cal : Calendar) (c : Case)
    (hb : c.basis = .listMatch) (ho : c.order = none) : frozen r cal c c.reportDay = true := by
  simp [frozen, Case.freezeStart, hb, ho, elapsed, countDays]

/-- The statutory freeze lasts at most five «Werktage». -/
theorem freeze_at_most_five (r : WerktagReading) (cal : Calendar) (c : Case) (s d : Day)
    (hs : c.freezeStart = some s) (h : frozen r cal c d = true) :
    elapsed (isWerktag r cal) s d < 5 := by
  simp only [frozen, hs, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.2

/-- Without holidays, a «Werktag» is a day that is not a Sunday (or, in the
Monday-to-Friday reading, not a Saturday or Sunday). -/
theorem isWerktag_sat_nil (d : Day) :
    isWerktag .monToSat {} d = decide ((d + 2) % 7 < 6) := rfl
theorem isWerktag_fri_nil (d : Day) :
    isWerktag .monToFri {} d = decide ((d + 2) % 7 < 5) := rfl

/-- Six consecutive days without holidays hold at least five «Werktage» in
the Monday-to-Saturday reading, and seven days at least five in either. -/
theorem werktage_in_six (s : Day) : 5 ≤ countDays (isWerktag .monToSat {}) s 6 := by
  simp only [countDays, isWerktag_sat_nil, decide_eq_true_eq]
  repeat' split
  all_goals omega

theorem werktage_in_seven (r : WerktagReading) (s : Day) : 5 ≤ countDays (isWerktag r {}) s 7 := by
  cases r
  · exact Nat.le_trans (werktage_in_six s) (countDays_mono _ _ (by omega))
  · simp only [countDays, isWerktag_fri_nil, decide_eq_true_eq]
    repeat' split
    all_goals omega

/-- **Without holidays the statutory freeze ends within six calendar days of
its start** in the Monday-to-Saturday reading, within seven in the
Monday-to-Friday reading. -/
theorem freeze_within_six_days (c : Case) (s d : Day) (hs : c.freezeStart = some s)
    (h : frozen .monToSat {} c d = true) : d ≤ s + 6 := by
  have h5 := freeze_at_most_five _ _ c s d hs h
  have := werktage_in_six s
  rcases Nat.lt_or_ge (s + 6) d with hd | hd
  · have := countDays_mono (isWerktag .monToSat {}) s (k := 6) (k' := d - s - 1) (by omega)
    unfold elapsed at h5
    omega
  · exact hd

theorem freeze_within_seven_days (r : WerktagReading) (c : Case) (s d : Day)
    (hs : c.freezeStart = some s) (h : frozen r {} c d = true) : d ≤ s + 7 := by
  have h5 := freeze_at_most_five _ _ c s d hs h
  have := werktage_in_seven r s
  rcases Nat.lt_or_ge (s + 7) d with hd | hd
  · have := countDays_mono (isWerktag r {}) s (k := 7) (k' := d - s - 1) (by omega)
    unfold elapsed at h5
    omega
  · exact hd

/-- **The GwV never allows ending the relationship while the statutory freeze
of the GwG runs**, provided MROS, if it transmits at all, does so within the 40
«Arbeitstage» of Art. 9b. Since every «Arbeitstag» is a «Werktag», five
«Arbeitstage» after the start always include five «Werktage». -/
theorem no_termination_while_frozen (r : WerktagReading) (cal : Calendar) (c : Case) (d : Day)
    (ht : c.transmission = c.timelyTransmission cal) (h : mayTerminate cal c d = true) :
    frozen r cal c d = false := by
  unfold mayTerminate at h
  unfold frozen Case.freezeStart
  cases hb : c.basis with
  | listMatch =>
    rw [hb] at h
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    have := elapsed_arbeit_le r cal c.reportDay d
    simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]
    left; right; omega
  | suspicion =>
    rw [hb] at h
    rw [ht]
    cases htt : c.timelyTransmission cal with
    | none => rfl
    | some t =>
      rw [htt] at h
      simp only [Bool.and_eq_true, decide_eq_true_eq] at h
      have := elapsed_arbeit_le r cal t d
      simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]
      left; right; omega

/-- **Finding.** GwG Art. 10 Abs. 2 counts the freeze in «Werktage», GwV
Art. 12b Abs. 1 the wait before ending the relationship in «Arbeitstagen». If
Saturdays count as «Werktage», the freeze can end a day or more before the
intermediary may end the relationship. Case: Bank A reports a list match
(Art. 9 Abs. 1 Bst. c) on Wednesday 9 December 2026, no order follows. The
freeze ends with Tuesday 15 December; on Wednesday 16 December the assets are
free, but the relationship may be ended only from Thursday 17 December. With
the Monday-to-Friday reading both fall on Thursday. -/
def bankACase : Case := { basis := .listMatch, reportDay := (Date.mk 2026 12 9).toDays }

#guard frozen .monToSat {} bankACase (Date.mk 2026 12 15).toDays
#guard !(frozen .monToSat {} bankACase (Date.mk 2026 12 16).toDays)
#guard !(mayTerminate {} bankACase (Date.mk 2026 12 16).toDays)
#guard mayTerminate {} bankACase (Date.mk 2026 12 17).toDays
#guard frozen .monToFri {} bankACase (Date.mk 2026 12 16).toDays
#guard !(frozen .monToFri {} bankACase (Date.mk 2026 12 17).toDays)

/-- **Finding.** Art. 10 Abs. 1 GwG sets no time limit on MROS's announcement.
If it comes after the 40 «Arbeitstage» of Art. 9b, the intermediary may already
end the relationship (Art. 9b Abs. 1) while the assets are frozen (Art. 10
Abs. 1); Art. 9b Abs. 2 then lets significant assets leave only in a traceable
form. Case: Bank A reports Client X on 1 March 2027 and MROS announces a
transmission only on 10 May 2027. -/
def lateCase : Case :=
  { basis := .suspicion, reportDay := (Date.mk 2027 3 1).toDays,
    transmission := some (Date.mk 2027 5 10).toDays }

#guard mayTerminate {} lateCase (Date.mk 2027 5 10).toDays &&
    frozen .monToSat {} lateCase (Date.mk 2027 5 10).toDays

-- On 26 April 2027 (the 40th «Arbeitstag») the intermediary may not yet end
-- it; on 27 April it may.
#guard !(mayTerminate {} lateCase (Date.mk 2027 4 26).toDays)
#guard mayTerminate {} lateCase (Date.mk 2027 4 27).toDays

/-! ## The prohibition of information (Art. 10a GwG) -/

/-- Whom the intermediary might tell about a report. -/
inductive Recipient where
  /-- The client or other persons concerned («Betroffene»). -/
  | concerned
  /-- Any other third party. -/
  | thirdParty
  /-- Abs. 1 Satz 2: the supervisory authorities and organisations under
  Art. 12 GwG or Art. 43a FINMAG, and the persons auditing on their behalf. -/
  | supervisor
  /-- Abs. 2: another intermediary subject to the GwG that can freeze the
  assets. -/
  | intermediaryAbleToFreeze
  /-- Abs. 3 Bst. a: another intermediary subject to the GwG providing joint
  asset-management services to the client under a contract. -/
  | cooperatingIntermediary
  /-- Abs. 3 Bst. b: another intermediary subject to the GwG in the same
  group. -/
  | groupIntermediary
  /-- Abs. 3bis: the parent company abroad. -/
  | foreignParent
  /-- Abs. 3bis Satz 2: the parent company's supervisor. -/
  | parentSupervisor
  deriving DecidableEq, Repr

/-- The circumstances that open an exception. Fields marked *assessment* are
the caller's. -/
structure InfoContext where
  /-- Abs. 2: «Wenn der Finanzintermediär selber keine Vermögenssperre verhängen
  kann». -/
  cannotFreezeItself : Bool := false
  /-- Abs. 3: *assessment*, «soweit dies zur Einhaltung der Pflichten gemäss
  diesem Gesetz erforderlich ist». -/
  necessary : Bool := false
  /-- Abs. 3bis: the conditions of Art. 4quinquies BankG are met and the parent
  «sich zur Einhaltung des Informationsverbots verpflichtet». -/
  parentConditionsMet : Bool := false
  /-- Abs. 6: «die Wahrung eigener Interessen im Rahmen eines Zivilprozesses
  oder eines Straf- oder Verwaltungsverfahrens». -/
  ownInterestsInProceedings : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 10a GwG.** Abs. 1: «Der Finanzintermediär darf weder Betroffene noch
Dritte darüber informieren, dass er eine Meldung nach Artikel 9 dieses Gesetzes
oder nach Artikel 305ter Absatz 2 StGB erstattet hat.» Exceptions in Abs. 1
Satz 2, 2, 3, 3bis and 6. Abs. 4 binds the intermediary informed. Art. 9b
Abs. 4: «Nach dem Abbruch der Geschäftsbeziehung ist das Informationsverbot nach
Artikel 10a Absatz 1 weiterhin einzuhalten.» — the rule therefore does not
depend on whether the relationship continues. -/
def mayInform (ctx : InfoContext) : Recipient → Bool
  | .supervisor | .parentSupervisor => true
  | .intermediaryAbleToFreeze => ctx.cannotFreezeItself || ctx.ownInterestsInProceedings
  | .cooperatingIntermediary | .groupIntermediary =>
    ctx.necessary || ctx.ownInterestsInProceedings
  | .foreignParent => ctx.parentConditionsMet || ctx.ownInterestsInProceedings
  | .concerned | .thirdParty => ctx.ownInterestsInProceedings

/-- The client learns of the report only where the intermediary defends its own
interests in proceedings. -/
theorem client_never_told (ctx : InfoContext) (h : ctx.ownInterestsInProceedings = false) :
    mayInform ctx .concerned = false := by simp [mayInform, h]

/-- Every exception widens the circle: more circumstances never forbid what
fewer allowed. -/
theorem mayInform_mono (a b : InfoContext) (rcp : Recipient)
    (h1 : a.cannotFreezeItself = true → b.cannotFreezeItself = true)
    (h2 : a.necessary = true → b.necessary = true)
    (h3 : a.parentConditionsMet = true → b.parentConditionsMet = true)
    (h4 : a.ownInterestsInProceedings = true → b.ownInterestsInProceedings = true)
    (h : mayInform a rcp = true) : mayInform b rcp = true := by
  cases rcp <;> simp_all [mayInform] <;> (try rcases h with h | h) <;> simp_all

/-- Every provision of the GwG cited in this module is in force. -/
theorem reporting_provisions_in_force :
    Gen.GwG.act.allInForce
      [("9", "1"), ("9", "1/a"), ("9", "1/a/1"), ("9", "1/a/2"), ("9", "1/a/3"), ("9", "1/a/4"),
       ("9", "1/b"), ("9", "1/c"), ("9", "1quinquies"), ("9", "2"), ("9", "2/a"), ("9", "2/b"),
       ("9a", "1"), ("9b", "1"), ("9b", "2"), ("9b", "4"), ("10", "1"), ("10", "1bis"),
       ("10", "2"), ("10a", "1"), ("10a", "2"), ("10a", "3"), ("10a", "3/a"), ("10a", "3/b"),
       ("10a", "3bis"), ("10a", "4"), ("10a", "6")] = true := by decide +kernel

/-- Every provision of the GwV cited in this module is in force. -/
theorem reporting_gwv_provisions_in_force :
    Gen.GwV.act.allInForce
      [("12a", "1"), ("12b", "1/a"), ("12b", "1/b"), ("12b", "1/c")] = true := by decide +kernel

end SwissLaw.GwG
