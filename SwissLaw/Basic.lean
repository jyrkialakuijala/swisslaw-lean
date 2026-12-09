/-!
# Shared foundations

Calendar dates, as needed for the time limits found throughout federal law
(18 months, 100 days, one year, the 18th birthday, ...).

Nothing here is taken from a statute; it is the proleptic Gregorian calendar.
-/

namespace SwissLaw

/-- Gregorian leap-year rule. -/
def isLeapYear (y : Nat) : Bool :=
  (y % 4 == 0 && y % 100 != 0) || y % 400 == 0

/-- Number of days in month `m` (1–12) of year `y`. -/
def daysInMonth (y m : Nat) : Nat :=
  match m with
  | 2 => if isLeapYear y then 29 else 28
  | 4 | 6 | 9 | 11 => 30
  | _ => 31

/-- A calendar date (Gregorian). Use `Date.valid` to check well-formedness. -/
structure Date where
  year : Nat
  month : Nat
  day : Nat
deriving DecidableEq, Repr

namespace Date

/-- The date exists in the calendar. -/
def valid (d : Date) : Bool :=
  1 ≤ d.year && 1 ≤ d.month && d.month ≤ 12 && 1 ≤ d.day && d.day ≤ daysInMonth d.year d.month

/-- Running day number (days since 0000-03-01), so that differences of
`toDays` are differences in calendar days. -/
def toDays (d : Date) : Nat :=
  let y := if d.month ≤ 2 then d.year - 1 else d.year
  let mp := if d.month > 2 then d.month - 3 else d.month + 9
  let doy := (153 * mp + 2) / 5 + d.day - 1
  y * 365 + y / 4 - y / 100 + y / 400 + doy

instance : LE Date := ⟨fun a b => a.toDays ≤ b.toDays⟩
instance : LT Date := ⟨fun a b => a.toDays < b.toDays⟩
instance (a b : Date) : Decidable (a ≤ b) := inferInstanceAs (Decidable (a.toDays ≤ b.toDays))
instance (a b : Date) : Decidable (a < b) := inferInstanceAs (Decidable (a.toDays < b.toDays))

/-- The date `n` months later. Where the target month is shorter, the last day
of that month is taken (the rule of Art. 77 Abs. 1 Ziff. 3 OR). -/
def addMonths (d : Date) (n : Nat) : Date :=
  let t := d.year * 12 + (d.month - 1) + n
  let y := t / 12
  let m := t % 12 + 1
  ⟨y, m, min d.day (daysInMonth y m)⟩

/-- The date `n` years later. -/
def addYears (d : Date) (n : Nat) : Date := d.addMonths (12 * n)

/-- `d` lies no more than `n` days after `start` (and not before it). -/
def withinDays (start d : Date) (n : Nat) : Prop :=
  start ≤ d ∧ d.toDays ≤ start.toDays + n

instance (start d : Date) (n : Nat) : Decidable (withinDays start d n) := by
  unfold withinDays; infer_instance

/-- `d` lies no more than `n` months after `start` (and not before it). -/
def withinMonths (start d : Date) (n : Nat) : Prop :=
  start ≤ d ∧ d ≤ start.addMonths n

instance (start d : Date) (n : Nat) : Decidable (withinMonths start d n) := by
  unfold withinMonths; infer_instance

end Date

-- Sanity checks of the calendar arithmetic.
#guard (Date.mk 2000 3 1).toDays - (Date.mk 1970 1 1).toDays == 11017
#guard (Date.mk 2024 3 1).toDays - (Date.mk 2024 2 28).toDays == 2
#guard (Date.mk 2023 3 1).toDays - (Date.mk 2023 2 28).toDays == 1
#guard (Date.mk 2023 8 31).addMonths 18 == Date.mk 2025 2 28
#guard (Date.mk 2004 2 29).addYears 18 == Date.mk 2022 2 28
#guard (Date.mk 2023 11 15).addMonths 2 == Date.mk 2024 1 15

end SwissLaw
