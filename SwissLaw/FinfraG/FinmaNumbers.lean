import SwissLaw.Time
import SwissLaw.Gen.FinfraV_FINMA

/-!
# The numeric rules of the FinfraV-FINMA

ROADMAP 59. The FINMA ordinance adds periods and percentages to the FinfraG:

* how periods are counted in trading days, weeks and months (Art. 9);
* the disclosure deadlines: four trading days, twenty after inheritance, two
  for the company to publish (Art. 24);
* the positions banks and securities firms may leave out of a disclosure
  calculation: trading book and lending each below 5 %, settlement for at most
  two trading days, 10 % overall (Art. 19);
* the mandatory offer within two months of crossing the threshold (Art. 39).

Trading days come from the exchange's calendar (Art. 9 Abs. 4); the caller
supplies it as a predicate. `weekdays` treats every weekday as one.
-/

namespace SwissLaw.FinfraG.FinmaNumbers

open SwissLaw

/-- A trading calendar: whether the exchange is open on a day. -/
abbrev Calendar := Date → Bool

/-- Every weekday is a trading day. -/
def weekdays : Calendar := fun d => !d.isWeekend

/-- The `n`-th trading day strictly after day number `t`, searching at most
`fuel` days. -/
def nthTradingDayN (cal : Calendar) (t : Nat) : (n fuel : Nat) → Nat
  | _, 0 => t
  | n, fuel + 1 =>
    let t' := t + 1
    if cal (Date.ofDays t') then
      if n ≤ 1 then t' else nthTradingDayN cal t' (n - 1) fuel
    else nthTradingDayN cal t' n fuel

/-- **Art. 9 Abs. 1.** «Berechnet sich eine Frist nach Börsentagen, so beginnt sie
am ersten Börsentag nach dem auslösenden Ereignis zu laufen.» The last day of
a period of `n` trading days. -/
def tradingDaysEnd (cal : Calendar) (event : Date) (n : Nat) : Date :=
  Date.ofDays (nthTradingDayN cal event.toDays n (7 * n + 30))

/-- The next trading day on or after a day. -/
def onOrNext (cal : Calendar) (d : Date) : Date :=
  if cal d then d else Date.ofDays (nthTradingDayN cal d.toDays 1 30)

/-- **Art. 9 Abs. 2.** Weeks end on the day of the same name, or the next
trading day. -/
def weeksEnd (cal : Calendar) (event : Date) (n : Nat) : Date :=
  onOrNext cal (event.addDays (7 * n))

/-- **Art. 9 Abs. 3.** Months end on the day of the same number, the last day of
the month if that day is missing, then the next trading day. -/
def monthsEnd (cal : Calendar) (event : Date) (n : Nat) : Date :=
  onOrNext cal (event.addMonths n)

/-! ## Disclosure (Art. 24) -/

/-- **Art. 24 Abs. 1–2.** «innert vier Börsentagen nach Entstehen der
Meldepflicht»; «Im Falle des Erwerbs durch Erbgang … zwanzig Börsentage». -/
def reportBy (cal : Calendar) (arose : Date) (inheritance : Bool) : Date :=
  tradingDaysEnd cal arose (if inheritance then 20 else 4)

/-- **Art. 24 Abs. 3.** The company publishes «innert zwei Börsentagen nach
Eintreffen der Meldung». -/
def publishBy (cal : Calendar) (received : Date) : Date := tradingDaysEnd cal received 2

/-- A duty arising on Thursday 5 March 2026 must be reported by Wednesday 11
March: the weekend does not count. -/
theorem four_trading_days :
    reportBy weekdays ⟨2026, 3, 5⟩ false = ⟨2026, 3, 11⟩ := by decide +kernel

/-- The longest chain without holidays: reported on the last day, published two
trading days later, six trading days after the duty arose. -/
theorem chain :
    publishBy weekdays (reportBy weekdays ⟨2026, 3, 5⟩ false) = ⟨2026, 3, 13⟩ := by decide +kernel

/-- A period of one month from 31 January ends on 28 February 2026, a Saturday,
so on Monday 2 March. -/
theorem month_end_rolls :
    monthsEnd weekdays ⟨2026, 1, 31⟩ 1 = ⟨2026, 3, 2⟩ := by decide +kernel

/-! ## Positions banks may leave out (Art. 19) -/

/-- Voting-rights shares in basis points. -/
structure BankHoldings where
  tradingBook : Nat
  lending : Nat
  /-- Held only for settlement, with the number of trading days held. -/
  settlement : Nat
  settlementDays : Nat
  /-- An intention to exercise the votes or influence management. -/
  intendsInfluence : Bool
  deriving Repr

/-- **Art. 19 Abs. 1–2.** What may be left out: trading book and lending each
only if «5 Prozent der Stimmrechte nicht erreicht», settlement positions held
«während höchstens zwei Börsentagen», and only if there is no intention to
influence and the excluded share «insgesamt 10 Prozent der Stimmrechte nicht
übersteigt». Reading adopted [FinfraV-FINMA Art. 19 Abs. 2]: the 10 % applies to the sum of the excluded
positions. -/
def excluded (h : BankHoldings) : Nat :=
  if h.intendsInfluence then 0
  else
    let tb := if h.tradingBook < 500 then h.tradingBook else 0
    let ln := if h.lending < 500 then h.lending else 0
    let st := if h.settlementDays ≤ 2 then h.settlement else 0
    if tb + ln + st ≤ 1000 then tb + ln + st else 0

/-- Trading book and lending together stay below 10 %, so only settlement
positions can push the total over. -/
theorem book_and_lending_fit (h : BankHoldings) (ht : h.tradingBook < 500) (hl : h.lending < 500) :
    h.tradingBook + h.lending ≤ 1000 := by omega

/-- 4.9 % in the trading book, 4.9 % lent and 0.5 % in settlement: the total
of 10.3 % exceeds 10 %, and nothing may be left out. -/
theorem over_ten_nothing :
    excluded ⟨490, 490, 50, 1, false⟩ = 0 ∧ excluded ⟨490, 490, 20, 1, false⟩ = 1000 := by decide

/-! ## Mandatory offer (Art. 39) -/

/-- **Art. 39 Abs. 1.** «innerhalb von zwei Monaten nach Überschreiten des
Grenzwertes». Abs. 2: the Takeover Board may extend. -/
def offerBy (cal : Calendar) (crossed : Date) (extensionMonths : Nat := 0) : Date :=
  monthsEnd cal crossed (2 + extensionMonths)

/-- Every provision cited in this module is in force. -/
theorem finfrav_finma_provisions_in_force :
    SwissLaw.Gen.FinfraV_FINMA.act.allInForce
      [("9", "1"), ("9", "2"), ("9", "3"), ("9", "4"), ("19", "1"), ("19", "2"), ("24", "1"),
       ("24", "2"), ("24", "3"), ("39", "1"), ("39", "2")] = true := by
  decide +kernel

end SwissLaw.FinfraG.FinmaNumbers
