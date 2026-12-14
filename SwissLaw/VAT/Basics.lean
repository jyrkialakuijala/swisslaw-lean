import SwissLaw.Money
import SwissLaw.Basic
import SwissLaw.Gen.MWSTG
import SwissLaw.Gen.BV

/-!
# Value added tax: liability, rates, methods, limitation — MWSTG Art. 10–12, 25, 34–37, 42, 45; BV Art. 130

The federal value added tax (Mehrwertsteuergesetz, SR 641.20). This module gives:

* who is liable, and the exemptions by turnover (Art. 10 Abs. 2, Art. 12 Abs. 3). Only turnover from
  supplies not excluded under Art. 21 Abs. 2 counts, so an undertaking may have any amount of
  excluded turnover and stay exempt (`excluded_turnover_not_counted`);
* the recipient's liability for the tax on services bought from abroad (Art. 45 Abs. 2). It also
  reaches an undertaking that is itself exempt (`exempt_yet_reverse_charge`);
* the three rates (Art. 25), checked against the Constitution. The normal rate of 8,1 percent is exactly
  the ceiling of Art. 130 BV with every increase the Constitution allows; one of those increases
  ends on 31 December 2030 (Art. 196 Ziff. 14 Abs. 4 BV), after which the ceiling is 8,0 percent
  (`normal_rate_rests_on_2030_increase`);
* the end of the special rate for accommodation on 31 December 2027 (Art. 25 Abs. 4);
* the reporting periods (Art. 35) and the flat-rate method (Art. 37). The two turnover limits
  differ by 19 000 francs (`flat_rate_band_wider`);
* the limitation of the right to assess the tax (Art. 42).
-/

namespace SwissLaw.VAT

open SwissLaw

/-! ## Liability (Art. 10–12) -/

/-- An undertaking's turnover of one year, by kind of supply. **Art. 10 Abs. 2bis**: «Der Umsatz
berechnet sich nach den vereinbarten Entgelten ohne die Steuer.» -/
structure Turnover where
  /-- Taxable supplies. -/
  taxable : CHF := 0
  /-- Supplies exempt from the tax (with input tax deduction, Art. 23). -/
  zeroRated : CHF := 0
  /-- Supplies excluded from the tax (Art. 21 Abs. 2). -/
  excluded : CHF := 0
  deriving Repr, DecidableEq

/-- **Art. 10 Abs. 2 Bst. a.** What counts towards the threshold: «Umsatz aus Leistungen …, die
nicht nach Artikel 21 Absatz 2 von der Steuer ausgenommen sind». Exempt supplies (Art. 23) count;
excluded ones do not. -/
def Turnover.counted (t : Turnover) : CHF := t.taxable + t.zeroRated

/-- An undertaking (Art. 10 Abs. 1 and 1bis are taken as met), as far as its liability turns on
it. -/
structure Undertaking where
  turnover : Turnover
  /-- «Sitz, Wohnsitz oder Betriebsstätte im Inland» (Art. 10 Abs. 1 Bst. b). -/
  domestic : Bool
  /-- «als nicht gewinnstrebiger, ehrenamtlich geführter Sport- oder Kulturverein oder als
  gemeinnützige Organisation» (Art. 10 Abs. 2 Bst. c). -/
  nonProfit : Bool := false
  /-- A domestic undertaking that «im Inland ausschliesslich von der Steuer ausgenommene
  Leistungen erbringt» (Bst. d); a foreign one that supplies in Switzerland only the kinds of
  Bst. b. -/
  onlyExemptKindsInSwitzerland : Bool := false
  /-- It has waived the exemption (Art. 11 Abs. 1). -/
  waived : Bool := false
  deriving Repr, DecidableEq

/-- The turnover threshold of Art. 10 Abs. 2: «weniger als 100 000 Franken» (Bst. a), for a
non-profit club or charitable organisation «weniger als 250 000 Franken» (Bst. c). -/
def Undertaking.threshold (u : Undertaking) : CHF := if u.nonProfit then 250000 else 100000

/-- **Art. 10 Abs. 2.** «Von der Steuerpflicht ist befreit, wer: …» -/
def Undertaking.exempt (u : Undertaking) : Bool :=
  decide (u.turnover.counted < u.threshold) || u.onlyExemptKindsInSwitzerland

/-- **Art. 10, Art. 11 Abs. 1.** Liable unless exempt; an exempt undertaking «hat das Recht, auf
die Befreiung von der Steuerpflicht zu verzichten». -/
def Undertaking.liable (u : Undertaking) : Bool := !u.exempt || u.waived

/-- The threshold is strict: 99 999 francs exempt, 100 000 francs liable. -/
theorem threshold_boundary :
    (Undertaking.mk ⟨99999, 0, 0⟩ true false false false).liable = false ∧
    (Undertaking.mk ⟨100000, 0, 0⟩ true false false false).liable = true := by decide

/-- Exempt supplies count towards the threshold: 60 000 francs taxable and 40 000 francs exported
make the undertaking liable. -/
example : (Undertaking.mk ⟨60000, 40000, 0⟩ true false false false).liable = true := by decide

/-- **Excluded turnover does not count.** Whatever an undertaking earns from excluded supplies, it
stays exempt while its other turnover is below the threshold. -/
theorem excluded_turnover_not_counted (t z x : CHF) (h : t + z < 100000) :
    (Undertaking.mk ⟨t, z, x⟩ true false false false).liable = false := by
  simp [Undertaking.liable, Undertaking.exempt, Undertaking.threshold, Turnover.counted, h]

/-- A non-profit club with 200 000 francs of taxable turnover is exempt; an ordinary undertaking
with the same turnover is not. -/
example : (Undertaking.mk ⟨200000, 0, 0⟩ true true false false).liable = false ∧
    (Undertaking.mk ⟨200000, 0, 0⟩ true false false false).liable = true := by decide

/-- **Art. 11.** Whoever waives the exemption is liable. -/
theorem waiver_liable (u : Undertaking) (h : u.waived = true) : u.liable = true := by
  simp [Undertaking.liable, h]

/-- **Art. 12 Abs. 3.** «Ein Steuersubjekt eines Gemeinwesens ist von der Steuerpflicht befreit,
solange weniger als 100 000 Franken Umsatz pro Jahr aus steuerbaren Leistungen an
Nichtgemeinwesen stammen.» -/
def publicBodyExempt (taxableToNonPublic : CHF) : Bool := decide (taxableToNonPublic < 100000)

example : publicBodyExempt 99999 = true ∧ publicBodyExempt 100000 = false := by decide

/-! ## The tax on services bought from abroad (Art. 45, 45a) -/

/-- **Art. 45 Abs. 2.** «Steuerpflichtig für Leistungen nach Absatz 1 ist deren Empfänger oder
Empfängerin, sofern er oder sie: a. nach Artikel 10 steuerpflichtig ist; oder b. im Kalenderjahr
solche Leistungen für mehr als 10 000 Franken bezieht.» `bought`: the services of Abs. 1 bought in
the calendar year; by Art. 45a those excluded or exempt in Switzerland do not count. -/
def reverseChargeLiable (liable : Bool) (bought : CHF) : Bool := liable || decide (10000 < bought)

/-- 10 000 francs of services from abroad are not «mehr als 10 000 Franken». -/
example : reverseChargeLiable false 10000 = false ∧ reverseChargeLiable false 10001 = true := by
  decide

/-- **Exempt, yet liable for the tax on services from abroad.** A domestic undertaking that supplies
only excluded services in Switzerland is exempt (Art. 10 Abs. 2 Bst. d), whatever its turnover.
If it buys more than 10 000 francs of services from abroad in a calendar year, it owes the tax on
them (Art. 45 Abs. 2 Bst. b). -/
theorem exempt_yet_reverse_charge (x bought : CHF) (h : 10000 < bought) :
    (Undertaking.mk ⟨0, 0, x⟩ true false true false).liable = false ∧
    reverseChargeLiable (Undertaking.mk ⟨0, 0, x⟩ true false true false).liable bought = true := by
  simp [Undertaking.liable, Undertaking.exempt, reverseChargeLiable, h]

/-! ## Rates (Art. 25) and the Constitution (Art. 130, 196 Ziff. 14 BV) -/

/-- The three rates of Art. 25. -/
inductive Rate where
  /-- **Abs. 1.** «Die Steuer beträgt 8,1 Prozent (Normalsatz)». -/
  | normal
  /-- **Abs. 2.** «Der reduzierte Steuersatz von 2,6 Prozent». -/
  | reduced
  /-- **Abs. 4.** «Die Steuer auf Beherbergungsleistungen beträgt 3,8 Prozent (Sondersatz).» -/
  | accommodation
  deriving Repr, DecidableEq

/-- The rate in basis points. -/
def Rate.bp : Rate → BasisPoints
  | .normal => 810
  | .reduced => 260
  | .accommodation => 380

/-- The tax on a consideration net of tax, rounded down to the franc. -/
def taxOn (r : Rate) (net : CHF) : CHF := net * r.bp / 10000

/-- 1 000 francs at the normal rate bear 81 francs of tax. -/
example : taxOn .normal 1000 = 81 ∧ taxOn .reduced 1000 = 26 ∧ taxOn .accommodation 1000 = 38 := by
  decide

/-- **Art. 25 Abs. 4.** «Der Sondersatz gilt bis zum 31. Dezember 2020 oder, sofern die Frist nach
Artikel 196 Ziffer 14 Absatz 1 Bundesverfassung verlängert wird, bis längstens zum 31. Dezember
2027.» The period was extended (Art. 196 Ziff. 14 Abs. 1 BV: «bis Ende 2035»), so the special rate
ends on 31 December 2027. -/
def accommodationRateEnds : Date := ⟨2027, 12, 31⟩

/-- The rate for accommodation on day `d`. Reading adopted [MWSTG Art. 25 Abs. 1; MWSTG Art. 25 Abs. 4]: after the
special rate ends, the normal rate applies, since Abs. 1 reserves only Abs. 2 and 3
(«vorbehalten bleiben die Absätze 2 und 3»). -/
def accommodationRate (d : Date) : Rate := if d ≤ accommodationRateEnds then .accommodation else .normal

example : accommodationRate ⟨2027, 12, 31⟩ = .accommodation ∧ accommodationRate ⟨2028, 1, 1⟩ = .normal := by
  decide

/-- **Art. 130 Abs. 2 BV.** «Das Gesetz kann für die Besteuerung der Beherbergungsleistungen einen
Satz zwischen dem reduzierten Satz und dem Normalsatz festlegen.» -/
theorem accommodation_between :
    Rate.reduced.bp < Rate.accommodation.bp ∧ Rate.accommodation.bp < Rate.normal.bp := by decide

/-- The ceiling of the normal rate under the Constitution on day `d`, in basis points:
* **Art. 130 Abs. 1 BV**: «einem Normalsatz von höchstens 6,5 Prozent»;
* **Abs. 3**: «um höchstens 1 Prozentpunkt»;
* **Abs. 3bis**: «um 0,1 Prozentpunkte»;
* **Abs. 3ter**: «den Normalsatz um 0,4 Prozentpunkte»;
* **Art. 196 Ziff. 14 Abs. 4**: «um 0,1 Prozentpunkt …, im Fall einer Verlängerung der Frist gemäss
  Absatz 1 bis längstens 31. Dezember 2030».

Reading adopted [BV Art. 130 Abs. 3; BV Art. 130 Abs. 3bis; BV Art. 130 Abs. 3ter;
BV Art. 196]: the increases add up,
and the one of Art. 196 Ziff. 14 Abs. 4 is in addition to that of Art. 130 Abs. 3bis. -/
def normalCeiling (d : Date) : BasisPoints :=
  650 + 100 + 10 + 40 + (if d ≤ ⟨2030, 12, 31⟩ then 10 else 0)

/-- 8,1 percent until 31 December 2030, 8,0 percent from 1 January 2031. -/
example : normalCeiling ⟨2030, 12, 31⟩ = 810 ∧ normalCeiling ⟨2031, 1, 1⟩ = 800 := by decide

/-- The normal rate is exactly the constitutional ceiling with every increase. -/
theorem normal_rate_at_ceiling : Rate.normal.bp = normalCeiling ⟨2026, 12, 14⟩ := by decide

/-- **The normal rate rests on an increase that ends in 2030.** From 1 January 2031 the ceiling is
8,0 percent; Art. 25 Abs. 1 states 8,1 percent without an end date. -/
theorem normal_rate_rests_on_2030_increase :
    Rate.normal.bp ≤ normalCeiling ⟨2030, 12, 31⟩ ∧ normalCeiling ⟨2031, 1, 1⟩ < Rate.normal.bp := by
  decide

/-- **Art. 130 Abs. 1 BV**: «einem reduzierten Satz von mindestens 2,0 Prozent». The reduced rate is
that minimum with the increases of Abs. 3 (0,3), 3bis (0,1), 3ter (0,1) and Art. 196 Ziff. 14
Abs. 4 (0,1). -/
theorem reduced_rate_from_minimum : Rate.reduced.bp = 200 + 30 + 10 + 10 + 10 := by decide

/-- **Art. 196 Ziff. 14 Abs. 1 BV.** «Die Befugnis zur Erhebung der Mehrwertsteuer ist bis Ende 2035
befristet.» -/
def levyAuthorized (d : Date) : Bool := decide (d ≤ ⟨2035, 12, 31⟩)

example : levyAuthorized ⟨2035, 12, 31⟩ = true ∧ levyAuthorized ⟨2036, 1, 1⟩ = false := by decide

/-! ## Reporting periods and the flat-rate method (Art. 34–37) -/

/-- The reporting periods of Art. 35. -/
inductive Period where
  | monthly
  | quarterly
  | halfYearly
  | yearly
  deriving Repr, DecidableEq

/-- **Art. 35 Abs. 1.** «Innerhalb der Steuerperiode erfolgt die Abrechnung der Steuer
vierteljährlich. Bei der Abrechnung nach Saldosteuersätzen (Art. 37 Abs. 1 und 2) erfolgt die
Abrechnung halbjährlich.» -/
def defaultPeriod (flatRate : Bool) : Period := if flatRate then .halfYearly else .quarterly

example : defaultPeriod false = .quarterly ∧ defaultPeriod true = .halfYearly := by decide

/-- **Art. 35 Abs. 1bis Bst. b.** Yearly on request «bei einem Umsatz von nicht mehr als 5 005 000
Franken pro Jahr aus steuerbaren Leistungen». -/
def yearlyAllowed (taxable : CHF) : Bool := decide (taxable ≤ 5005000)

/-- **Art. 37 Abs. 1.** The flat-rate method for whoever «jährlich nicht mehr als 5 024 000 Franken
Umsatz aus steuerbaren Leistungen erzielt und im gleichen Zeitraum nicht mehr als 108 000 Franken
Steuern, berechnet nach dem für sie massgebenden Saldosteuersatz, zu bezahlen hat». -/
def flatRateAllowed (taxable taxAtFlatRate : CHF) : Bool :=
  decide (taxable ≤ 5024000) && decide (taxAtFlatRate ≤ 108000)

/-- **Art. 37 Abs. 2.** The tax claim is the flat rate (in basis points) times «des Totals aller in
einer Abrechnungsperiode erzielten steuerbaren Entgelte, einschliesslich Steuer». -/
def flatRateTax (grossConsideration : CHF) (flatRate : BasisPoints) : CHF :=
  grossConsideration * flatRate / 10000

/-- 500 000 francs of consideration including tax at a flat rate of 5,3 percent. -/
example : flatRateTax 500000 530 = 26500 := by decide

/-- 5 005 000 francs of taxable turnover allow yearly reporting; 5 005 001 do not. At 5 024 000
francs the flat-rate method is open unless the tax exceeds 108 000 francs. -/
example : yearlyAllowed 5005000 = true ∧ yearlyAllowed 5005001 = false ∧
    flatRateAllowed 5024000 108000 = true ∧ flatRateAllowed 5024000 108001 = false ∧
    flatRateAllowed 5024001 0 = false := by decide

/-- **The two turnover limits differ.** Every undertaking that may report yearly by turnover is
also below the flat-rate limit, but between 5 005 001 and 5 024 000 francs the flat-rate method
is open and yearly reporting is not. -/
theorem flat_rate_band_wider :
    (∀ t, yearlyAllowed t = true → t ≤ 5024000) ∧
    flatRateAllowed 5010000 100000 = true ∧ yearlyAllowed 5010000 = false := by
  refine ⟨fun t h => ?_, by decide, by decide⟩
  simp [yearlyAllowed] at h
  omega

/-! ## Limitation of the right to assess (Art. 42) -/

/-- The last day of the tax period of year `y` («Als Steuerperiode gilt das Kalenderjahr», Art. 34
Abs. 2). -/
def periodEnd (y : Nat) : Date := ⟨y, 12, 31⟩

/-- Running the interruptions in order: **Art. 42 Abs. 3**: «Wird die Verjährung durch die ESTV
oder eine Rechtsmittelinstanz unterbrochen, so beginnt die Verjährungsfrist neu zu laufen. Sie
beträgt neu zwei Jahre.» An act after the running period has ended interrupts nothing. -/
def runInterruptions (current : Date) : List Date → Date
  | [] => current
  | d :: ds => if d ≤ current then runInterruptions (d.addYears 2) ds else current

/-- The last day on which the tax of the period of year `y` can be assessed, given the
interruptions by the ESTV or an appeal body. **Abs. 1**: «fünf Jahre nach Ablauf der
Steuerperiode»; **Abs. 6**: «in jedem Fall zehn Jahre nach Ablauf der Steuerperiode».
Interruptions by the taxable person and the suspension of Abs. 4 are not modelled.

Reading adopted [MWSTG Art. 42 Abs. 3]: read as written, an interruption with more than two years
left shortens the period (`early_interruption_shortens`). -/
def assessmentExpiry (y : Nat) (interruptions : List Date) : Date :=
  let run := runInterruptions (periodEnd (y + 5)) interruptions
  if run ≤ periodEnd (y + 10) then run else periodEnd (y + 10)

/-- Without interruption, the tax of 2026 can be assessed until 31 December 2031. -/
example : assessmentExpiry 2026 [] = ⟨2031, 12, 31⟩ := by decide

/-- Interruptions on 1 June 2031 and 1 June 2033 carry the period to 1 June 2035. -/
example : assessmentExpiry 2026 [⟨2031, 6, 1⟩, ⟨2033, 6, 1⟩] = ⟨2035, 6, 1⟩ := by decide

/-- **Abs. 6 binds.** Further interruptions cannot carry the period past ten years. -/
example : assessmentExpiry 2026 [⟨2031, 6, 1⟩, ⟨2033, 6, 1⟩, ⟨2035, 5, 1⟩] = ⟨2036, 12, 31⟩ := by
  decide

/-- Never later than ten years after the period (Abs. 6). -/
theorem expiry_within_ten_years (y : Nat) (is : List Date) :
    assessmentExpiry y is ≤ periodEnd (y + 10) := by
  unfold assessmentExpiry
  simp only []
  split
  · assumption
  · exact Nat.le_refl _

/-- An interruption on 1 March 2028, with almost four years left, ends the period on 1 March 2030. -/
theorem early_interruption_shortens :
    assessmentExpiry 2026 [⟨2028, 3, 1⟩] = ⟨2030, 3, 1⟩ ∧
    assessmentExpiry 2026 [⟨2028, 3, 1⟩] < assessmentExpiry 2026 [] := by decide

/-- Every provision cited in this module is in force. -/
theorem vat_provisions_in_force :
    SwissLaw.Gen.MWSTG.act.allInForce
      [("10", "2/a"), ("10", "2/b"), ("10", "2/c"), ("10", "2/d"), ("10", "2bis"), ("11", "1"),
       ("12", "3"), ("21", "2"), ("23", ""), ("25", "1"), ("25", "2"), ("25", "4"), ("34", "2"),
       ("35", "1"), ("35", "1bis/b"), ("37", "1"), ("37", "2"), ("42", "1"), ("42", "3"),
       ("42", "6"), ("45", "2/a"), ("45", "2/b"), ("45a", "")] = true := by
  decide +kernel

/-- The provisions of the Constitution cited are in force. -/
theorem bv_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("130", "1"), ("130", "2"), ("130", "3"), ("130", "3bis"), ("130", "3ter"),
       ("196", "Z14/1"), ("196", "Z14/4")] = true := by
  decide +kernel

end SwissLaw.VAT
