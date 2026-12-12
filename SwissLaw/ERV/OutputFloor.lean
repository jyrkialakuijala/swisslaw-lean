import SwissLaw.Money
import SwissLaw.Basic
import SwissLaw.Gen.ERV

/-!
# Output Floor — ERV Art. 45a Abs. 3, Art. 77 Abs. 2, Art. 148e

The floor on the risk-weighted positions of a bank using models, and its
phase-in (ROADMAP 15): the larger of the modelled amount and a share of the
amount computed by the standardised approaches alone; the share rises from 60 %
in 2025 to 72.5 % from 2028. The same phase-in applies to the floor of Art. 77
Abs. 2 on mortgages in Switzerland weighted under the IRB.
-/

namespace SwissLaw.ERV.OutputFloor

open SwissLaw

/-- **Art. 148e ERV.** «Die Untergrenzen nach den Artikeln 45a Absatz 3
Buchstabe b und 77 Absatz 2 … betragen: a. ab 1. Januar 2025: 60 Prozent; b. ab
1. Januar 2026: 65 Prozent; c. ab 1. Januar 2027 bis 31. Dezember 2027: 70
Prozent.» After that, the 72.5 % of Art. 45a Abs. 3 Bst. b («Wert, der 72,5
Prozent der ausschliesslich nach den Standardansätzen berechneten nach Risiko
gewichteten Positionen entspricht»). In tenths of a percent.

Before 2025 the article was not in force; the function returns 0 for those
dates (no floor under these provisions). -/
def floorPermille (on : Date) : Nat :=
  -- day numbers of 1 January 2025, 2026, 2027, 2028 (checked below)
  if on.toDays < 739557 then 0
  else if on.toDays < 739922 then 600
  else if on.toDays < 740287 then 650
  else if on.toDays < 740652 then 700
  else 725

/-- The day numbers used are those of 1 January of each year. -/
theorem floor_dates :
    [(Date.mk 2025 1 1).toDays, (Date.mk 2026 1 1).toDays, (Date.mk 2027 1 1).toDays,
      (Date.mk 2028 1 1).toDays] = [739557, 739922, 740287, 740652] := by decide

/-- **Art. 45a Abs. 3 ERV.** «den grösseren der beiden folgenden Werte»: the
modelled amount, or the floor share of the standardised amount (rounded up, the
cautious direction). -/
def rwa (on : Date) (modelled standardised : CHF) : CHF :=
  max modelled ((standardised * floorPermille on + 999) / 1000)

/-- The floor never falls as time passes. -/
theorem floor_mono {d e : Date} (h : d ≤ e) : floorPermille d ≤ floorPermille e := by
  have h' : d.toDays ≤ e.toDays := h
  unfold floorPermille
  generalize d.toDays = x at *
  generalize e.toDays = y at *
  repeat' split
  all_goals omega

/-- The result is never below the modelled amount. -/
theorem rwa_ge_modelled (on : Date) (m s : CHF) : m ≤ rwa on m s := Nat.le_max_left _ _

/-- **Rounded up, the cautious direction**: the result is never below the exact floor share of
the standardised amount, on any date. -/
theorem rwa_cautious (on : Date) (m s : CHF) : s * floorPermille on ≤ 1000 * rwa on m s := by
  unfold rwa
  have := Nat.le_max_right m ((s * floorPermille on + 999) / 1000)
  omega

/-- From 2028, at least 72.5 % of the standardised amount. -/
theorem rwa_ge_floor (on : Date) (h : ¬ on < ⟨2028, 1, 1⟩) (m s : CHF) :
    s * 725 ≤ rwa on m s * 1000 := by
  have h' : ¬ on.toDays < 740652 := h
  have hf : floorPermille on = 725 := by
    unfold floorPermille
    generalize on.toDays = x at *
    repeat' split
    all_goals omega
  unfold rwa; rw [hf]
  have := Nat.le_max_right m ((s * 725 + 999) / 1000)
  omega

/-- A bank with modelled positions of 50 000 and standardised ones of 80 000:
in 2025 the floor (48 000) does not bite; in 2027 it does (56 000); from 2028,
58 000. -/
example : rwa ⟨2025, 6, 30⟩ 50000 80000 = 50000 := by decide
example : rwa ⟨2027, 6, 30⟩ 50000 80000 = 56000 := by decide
example : rwa ⟨2028, 1, 1⟩ 50000 80000 = 58000 := by decide

/-- **Art. 77 Abs. 2 ERV.** Positions secured by real estate in Switzerland
weighted under the IRB must reach «mindestens 72,5 Prozent» of their weight
under the SA-BIZ, phased in by Art. 148e like the output floor. -/
def mortgageRwa (on : Date) (irb sa : CHF) : CHF := rwa on irb sa

/-- Every provision cited in this module is in force. -/
theorem outputFloor_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("45a", "3"), ("45a", "3/a"), ("45a", "3/b"), ("45a", "4"), ("77", "2"), ("148e", "")]
      = true := by
  decide +kernel

end SwissLaw.ERV.OutputFloor
