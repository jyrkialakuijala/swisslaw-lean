import SwissLaw.Basic
import SwissLaw.Money
import SwissLaw.FinfraG.Derivatives
import SwissLaw.Gen.FinfraG
import SwissLaw.Gen.FinfraV

/-!
# Small financial counterparties over time — FinfraG Art. 99, FinfraV Art. 88 Abs. 2

ROADMAP 57. `SwissLaw.FinfraG.Derivatives.smallFc` decides smallness at one moment from the
average and a history summary. This module computes both from the daily
record:

* the gross position averaged over the last 30 working days (Art. 99 Abs. 1:
  «über 30 Arbeitstage berechnete gleitende Durchschnittsbruttoposition»);
* the status day by day: a small counterparty whose average exceeds 8 billion
  stays small «nach vier Monaten ab dem Zeitpunkt des Übersteigens» (Abs. 2),
  one that is not small becomes small as soon as the average is below.

Reading adopted [FinfraG Art. 99 Abs. 2], as in `smallFc`: an average back below the threshold makes the
counterparty small under Abs. 1 again, and a later excess starts a new four
months. `dip_restarts_clock` shows the consequence.
-/

namespace SwissLaw.FinfraG.RollingThreshold

open SwissLaw SwissLaw.FinfraG.Derivatives

/-- One working day: its date and the gross position of all outstanding OTC
derivatives at group level (FinfraV Art. 88 Abs. 2, 89). -/
structure Day where
  date : Date
  gross : CHF
  deriving Repr

/-- The rolling average over the last 30 working days of `past` (most recent
first), rounded down. Fewer than 30 days: over those there are. -/
def average (past : List Day) : CHF :=
  let w := past.take 30
  if w.length = 0 then 0 else (w.map (·.gross)).foldr (· + ·) 0 / w.length

/-- The status carried from day to day. -/
structure Status where
  small : Bool
  /-- The day the average first exceeded the threshold while small. -/
  exceededOn : Option Date := none
  deriving Repr, DecidableEq

/-- **FinfraG Art. 99 Abs. 1–2** for one day with average `avg`. -/
def step (threshold : CHF) (s : Status) (today : Date) (avg : CHF) : Status :=
  if avg < threshold then ⟨true, none⟩
  else if threshold < avg && s.small then
    let since := s.exceededOn.getD today
    if since.addMonths 4 ≤ today then ⟨false, none⟩ else ⟨true, some since⟩
  else ⟨false, none⟩

/-- Run the record (oldest first) from an initial status. -/
def run (threshold : CHF) (init : Status) (days : List Day) : Status :=
  (days.foldl (fun (acc : Status × List Day) d =>
      let past := d :: acc.2
      (step threshold acc.1 d.date (average past), past)) (init, [])).1

/-- The financial-counterparty threshold of FinfraV Art. 88 Abs. 2. -/
def fc : CHF := fcThreshold

/-! ## Consequences -/

/-- One day's spike does not move a 30-day average much: 29 days at 7 billion
and one at 30 billion average 7.766… billion, still small. -/
theorem spike_absorbed :
    average (⟨⟨2026, 2, 2⟩, 30000000000⟩ :: List.replicate 29 ⟨⟨2026, 1, 1⟩, 7000000000⟩) <
      fc := by decide +kernel

/-- Exceeding, then four months later: no longer small. -/
theorem four_months :
    step fc ⟨true, some ⟨2026, 1, 15⟩⟩ ⟨2026, 5, 14⟩ 9000000000 = ⟨true, some ⟨2026, 1, 15⟩⟩ ∧
    step fc ⟨true, some ⟨2026, 1, 15⟩⟩ ⟨2026, 5, 15⟩ 9000000000 = ⟨false, none⟩ := by
  decide +kernel

/-- A counterparty that is not small does not get four months: it stays not
small while the average exceeds. -/
theorem no_grace_without_status :
    step fc ⟨false, none⟩ ⟨2026, 5, 15⟩ 9000000000 = ⟨false, none⟩ := by decide +kernel

/-- **Finding.** A single day with the average back below the threshold
restarts the clock: exceeding on 15 January, a dip on 10 May, exceeding again
on 11 May — still small on 14 September, eight months after first exceeding. -/
theorem dip_restarts_clock :
    let s1 := step fc ⟨true, none⟩ ⟨2026, 1, 15⟩ 9000000000
    let s2 := step fc s1 ⟨2026, 5, 10⟩ 7000000000
    let s3 := step fc s2 ⟨2026, 5, 11⟩ 9000000000
    let s4 := step fc s3 ⟨2026, 9, 10⟩ 9000000000
    s1.small = true ∧ s2 = ⟨true, none⟩ ∧ s4 = ⟨true, some ⟨2026, 5, 11⟩⟩ := by
  decide +kernel

/-- An average exactly at the threshold is neither «unter» nor «übersteigt»:
under the reading of `smallFc`, the counterparty is not small that day, and its
four-month clock is lost. -/
theorem exact_threshold_ends :
    step fc ⟨true, some ⟨2026, 1, 15⟩⟩ ⟨2026, 2, 1⟩ fc = ⟨false, none⟩ := by decide +kernel

/-- Every provision cited in this module is in force. -/
theorem rolling_provisions_in_force :
    SwissLaw.Gen.FinfraG.act.allInForce [("99", "1"), ("99", "2")] = true ∧
    SwissLaw.Gen.FinfraV.act.allInForce [("88", "2"), ("89", "")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FinfraG.RollingThreshold
