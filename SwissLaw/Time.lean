import SwissLaw.Basic
import SwissLaw.Gen.BV

/-!
# Time limits: working days, holidays, suspension

The computation of procedural time limits under the Federal Supreme Court Act
(Bundesgerichtsgesetz, BGG, SR 173.110), Art. 44–46, which the Administrative
Procedure Act (VwVG, SR 172.021, Art. 20–22a) follows closely:

* Art. 44 Abs. 1 BGG: a period triggered by a notice or an event begins to run
  on the following day;
* Art. 45 Abs. 1 BGG: if its last day is a Saturday, a Sunday or a holiday
  recognised by federal or cantonal law, it ends on the next working day;
* Art. 46 Abs. 1 BGG: periods fixed in days by statute or by the court stand
  still from the seventh day before Easter to the seventh day after Easter,
  from 15 July to 15 August, and from 18 December to 2 January.

The BGG is not among the acts whose text is in `sources/`, so these rules are
paraphrased, not quoted. Holidays other than the federal one are cantonal law:
the caller supplies them as a predicate. `commonHolidays` is a convenience
covering the days most cantons recognise; it is not a statement of any
canton's law.
-/

namespace SwissLaw

namespace Date

/-- Inverse of `toDays` (the civil-from-days algorithm on the same epoch). -/
def ofDays (n : Nat) : Date :=
  let era := n / 146097
  let doe := n % 146097
  let yoe := (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let y := yoe + era * 400
  let doy := doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp := (5 * doy + 2) / 153
  let d := doy - (153 * mp + 2) / 5 + 1
  let m := if mp < 10 then mp + 3 else mp - 9
  ⟨if m ≤ 2 then y + 1 else y, m, d⟩

/-- The date `n` days later. -/
def addDays (d : Date) (n : Nat) : Date := ofDays (d.toDays + n)

/-- Day of the week: 0 = Monday, …, 5 = Saturday, 6 = Sunday. -/
def weekday (d : Date) : Nat := (d.toDays + 2) % 7

def isWeekend (d : Date) : Bool := d.weekday ≥ 5

end Date

/-- Easter Sunday of year `y` (Gregorian computus, the anonymous algorithm). -/
def easter (y : Nat) : Date :=
  let a := y % 19
  let b := y / 100
  let c := y % 100
  let d := b / 4
  let e := b % 4
  let f := (b + 8) / 25
  let g := (b - f + 1) / 3
  let h := (19 * a + b - d - g + 15) % 30
  let i := c / 4
  let k := c % 4
  let l := (32 + 2 * e + 2 * i - h - k) % 7
  let m := (a + 11 * h + 22 * l) / 451
  ⟨y, (h + l - 7 * m + 114) / 31, (h + l - 7 * m + 114) % 31 + 1⟩

/-- **Art. 110 Abs. 3 BV.** «Der 1. August ist Bundesfeiertag.» The only
holiday federal law fixes for the whole country. -/
def isFederalHoliday (d : Date) : Bool := d.month == 8 && d.day == 1

/-- Holidays recognised in most cantons (New Year, Good Friday, Easter Monday,
Ascension, Whit Monday, Christmas, St Stephen's Day), plus 1 August. A
convenience for examples; cantonal law decides. -/
def commonHolidays (d : Date) : Bool :=
  let e := (easter d.year).toDays
  let t := d.toDays
  isFederalHoliday d || (d.month == 1 && d.day == 1) || (d.month == 12 && (d.day == 25 || d.day == 26)) ||
    t + 2 == e || t == e + 1 || t == e + 39 || t == e + 50

/-- A working day: not a weekend day and not a holiday (Art. 45 Abs. 1 BGG). -/
def isWorkingDay (holiday : Date → Bool) (d : Date) : Bool := !d.isWeekend && !holiday d

/-- The first working day on or after day number `t`, looking at most `fuel`
days ahead. Working on day numbers keeps the arithmetic plain. -/
def nextWorkingDayN (holiday : Date → Bool) (t : Nat) : (fuel : Nat) → Nat
  | 0 => t
  | fuel + 1 => if isWorkingDay holiday (Date.ofDays t) then t else nextWorkingDayN holiday (t + 1) fuel

def nextWorkingDay (holiday : Date → Bool) (d : Date) : Date :=
  Date.ofDays (nextWorkingDayN holiday d.toDays 31)

/-- **Art. 44 Abs. 1 and 45 Abs. 1 BGG.** The last day of a period of `n` days
triggered on `event`: counting starts the next day, and a last day that is not
a working day moves to the next working day. -/
def periodEnd (holiday : Date → Bool) (event : Date) (n : Nat) : Date :=
  Date.ofDays (nextWorkingDayN holiday (event.toDays + n) 31)

/-- **Art. 46 Abs. 1 BGG.** The days on which periods fixed in days stand
still. -/
def suspended (d : Date) : Bool :=
  let e := (easter d.year).toDays
  let t := d.toDays
  (e ≤ t + 7 && t ≤ e + 7) ||
    (d.month == 7 && d.day ≥ 15) || (d.month == 8 && d.day ≤ 15) ||
    (d.month == 12 && d.day ≥ 18) || (d.month == 1 && d.day ≤ 2)

/-- From day number `t`, count `n` days that are not suspended (the `fuel`
bounds the search). -/
def countSuspendedN (t : Nat) : (n fuel : Nat) → Nat
  | 0, _ => t
  | _, 0 => t
  | n + 1, fuel + 1 =>
    if suspended (Date.ofDays (t + 1)) then countSuspendedN (t + 1) (n + 1) fuel
    else countSuspendedN (t + 1) n fuel

/-- **Art. 44–46 BGG** together: a period of `n` days fixed by statute or by
the court, triggered on `event`. -/
def periodEndSuspended (holiday : Date → Bool) (event : Date) (n : Nat) : Date :=
  Date.ofDays (nextWorkingDayN holiday (countSuspendedN event.toDays n (n * 2 + 100)) 31)

/-! ## Properties -/

/-- The search never goes back in time. -/
theorem nextWorkingDayN_ge (holiday : Date → Bool) (t fuel : Nat) :
    t ≤ nextWorkingDayN holiday t fuel := by
  induction fuel generalizing t with
  | zero => simp [nextWorkingDayN]
  | succ k ih =>
    simp only [nextWorkingDayN]
    split
    · exact Nat.le_refl _
    · exact Nat.le_trans (Nat.le_succ t) (ih (t + 1))

/-- Suspension only lengthens a period: the end lies at least as many days
after the event as were to be counted (within the search bound). -/
theorem countSuspendedN_ge (t n fuel : Nat) : t + min n fuel ≤ countSuspendedN t n fuel := by
  induction fuel generalizing t n with
  | zero => cases n <;> simp [countSuspendedN]
  | succ k ih =>
    cases n with
    | zero => simp [countSuspendedN]
    | succ m =>
      simp only [countSuspendedN]
      split
      · have := ih (t + 1) (m + 1); omega
      · have := ih (t + 1) m; omega

theorem countSuspendedN_ge' (t n fuel : Nat) (h : n ≤ fuel) : t + n ≤ countSuspendedN t n fuel := by
  have := countSuspendedN_ge t n fuel
  rw [Nat.min_eq_left h] at this
  exact this

/-- `ofDays` inverts `toDays` on every day from 1 January 1950 to 31 December
2099 (checked by the kernel, day by day; the random tests of
`tools/check_dates.py` cover other years). -/
theorem ofDays_toDays_range :
    (List.range 54787).all (fun k =>
      (Date.ofDays ((Date.mk 1950 1 1).toDays + k)).toDays == (Date.mk 1950 1 1).toDays + k) = true := by
  decide +kernel

/-- Easter falls between 22 March and 25 April in every year from 1583 to 2299. -/
theorem easter_window :
    (List.range 717).all (fun k =>
      let e := easter (1583 + k)
      (e.month == 3 && 22 ≤ e.day) || (e.month == 4 && e.day ≤ 25)) = true := by
  decide +kernel

-- Weekdays: 1 January 1970 was a Thursday, 1 August 2026 is a Saturday.
#guard (Date.mk 1970 1 1).weekday == 3
#guard (Date.mk 2026 8 1).weekday == 5
-- Easter 2024: 31 March; 2025: 20 April; 2026: 5 April.
#guard easter 2024 == ⟨2024, 3, 31⟩
#guard easter 2025 == ⟨2025, 4, 20⟩
#guard easter 2026 == ⟨2026, 4, 5⟩
-- A 30-day period notified on Friday 17 July 2026: without suspension it would
-- end on Sunday 16 August and move to Monday 17 August; with the summer
-- suspension (15 July – 15 August) counting starts on 16 August and ends on
-- 14 September 2026, a Monday.
#guard periodEnd commonHolidays ⟨2026, 7, 17⟩ 30 == ⟨2026, 8, 17⟩
#guard periodEndSuspended commonHolidays ⟨2026, 7, 17⟩ 30 == ⟨2026, 9, 14⟩
-- A period ending on Good Friday 2026 (3 April) moves past Easter Monday to
-- Tuesday 7 April under the common holidays.
#guard periodEnd commonHolidays ⟨2026, 3, 4⟩ 30 == ⟨2026, 4, 7⟩

-- Every edge of the suspension periods of Art. 46 Abs. 1 BGG (Easter 2026: 5 April).
#guard !suspended ⟨2026, 3, 28⟩ && suspended ⟨2026, 3, 29⟩ && suspended ⟨2026, 4, 12⟩ && !suspended ⟨2026, 4, 13⟩
#guard !suspended ⟨2026, 7, 14⟩ && suspended ⟨2026, 7, 15⟩ && suspended ⟨2026, 8, 15⟩ && !suspended ⟨2026, 8, 16⟩
#guard !suspended ⟨2026, 12, 17⟩ && suspended ⟨2026, 12, 18⟩ && suspended ⟨2027, 1, 2⟩ && !suspended ⟨2027, 1, 3⟩

/-- Art. 110 Abs. 3 BV is in force. -/
theorem time_provisions_in_force : Gen.BV.act.allInForce [("110", "3")] = true := by decide +kernel

end SwissLaw
