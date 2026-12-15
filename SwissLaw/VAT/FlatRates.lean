import SwissLaw.VAT.Basics
import SwissLaw.Gen.FlatRates
import SwissLaw.Gen.SaldoV_ESTV
import SwissLaw.Gen.MWSTV

/-!
# The flat tax rates by industry — SaldoV-ESTV; MWSTG Art. 37; MWSTV Art. 86, 88

Under the flat-rate method the tax is a flat rate times the consideration including tax
(Art. 37 Abs. 2 MWSTG). The ESTV sets the rates «nach Branchen und Tätigkeiten»; its ordinance
of 5 September 2024 (SR 641.202.62, cited here as SaldoV-ESTV; Fedlex gives no abbreviation)
lists 440 activities in its annex (`SwissLaw.Gen.FlatRates.table`). This module shows:

* the table uses ten rates, from 0,1 to 6,8 percent, all below the normal rate (`ten_levels`,
  `below_normal_rate`);
* for six of the ten rates the limit of 108 000 francs of tax in Art. 37 Abs. 1 MWSTG binds
  before the turnover limit of 5 024 000 francs: at 6,2 percent («Finanzdienstleistungen»,
  «Treuhandbüro») the method ends at 1 741 935 francs (`tax_limit_binds`);
* which rates the ESTV approves for an undertaking with several activities (Art. 86 MWSTV:
  each with more than 10 percent of the taxable turnover, activities of the same rate added
  together);
* the rate at which an activity without an approved rate is taxed (Art. 88 Abs. 2 MWSTV: the
  next higher approved rate, or the next lower if none is higher).
-/

namespace SwissLaw.VAT.FlatRates

open SwissLaw SwissLaw.VAT SwissLaw.Gen.FlatRates

/-! ## The table (Art. 1 and Anhang SaldoV-ESTV) -/

/-- The rates the annex uses, in basis points. -/
def levels : List BasisPoints := [10, 60, 130, 210, 300, 370, 450, 530, 620, 680]

/-- **Art. 1 Abs. 1.** «Die Saldosteuersätze (SSS) nach Branchen und Tätigkeiten richten sich nach
der Tabelle im Anhang.» The flat rate of an activity, by its words in the annex. -/
def rateOf (activity : String) : Option BasisPoints :=
  (table.find? (·.activity == activity)).map (·.rate)

/-- Financial services, fiduciary offices and debt collection agencies: 6,2 percent. -/
example : rateOf "Finanzdienstleistungen" = some 620 ∧ rateOf "Treuhandbüro" = some 620 ∧
    rateOf "Inkassobüro" = some 620 ∧ rateOf "Anwaltsbüro" = some 620 ∧
    rateOf "Bäckerei / Konditorei / Confiserie: Herstellung" = some 10 := by decide +kernel

/-- **The annex uses ten rates**, each at least once, in 440 rows. -/
theorem ten_levels :
    table.length = 440 ∧ table.all (fun r => levels.contains r.rate) = true ∧
    levels.all (fun l => table.any (·.rate == l)) = true := by decide +kernel

/-- **Every flat rate is below the normal rate** of Art. 25 Abs. 1 MWSTG. -/
theorem below_normal_rate : table.all (·.rate < Rate.normal.bp) = true := by decide +kernel

/-! ## The limits of the method (Art. 37 Abs. 1 MWSTG) -/

/-- **Art. 37 Abs. 1 MWSTG**, with the tax computed at the flat rate: at most 5 024 000 francs of
turnover and «nicht mehr als 108 000 Franken Steuern». The tax is compared exactly, without
rounding.

Reading adopted [MWSTG Art. 37 Abs. 1]: the tax of the year is the flat rate times the same
turnover the turnover limit counts. -/
def eligible (turnover : CHF) (rate : BasisPoints) : Bool :=
  decide (turnover ≤ 5024000) && decide (turnover * rate ≤ 108000 * 10000)

/-- Whether the tax limit binds before the turnover limit at a rate. -/
def taxLimitBinds (rate : BasisPoints) : Bool := decide (108000 * 10000 < 5024000 * rate)

/-- At 2,1 percent, 5 024 000 francs bear 105 504 francs of tax: the turnover limit binds. At 3,0
percent they would bear 150 720 francs: the tax limit binds. -/
example : taxLimitBinds 210 = false ∧ taxLimitBinds 300 = true := by decide

/-- **The tax limit binds for six of the ten rates**, from 3,0 percent up. -/
theorem tax_limit_binds : levels.filter taxLimitBinds = [300, 370, 450, 530, 620, 680] := by decide

/-- At 6,2 percent the method is open up to 1 741 935 francs; at 2,1 percent up to the turnover
limit. -/
example : eligible 1741935 620 = true ∧ eligible 1741936 620 = false ∧
    eligible 5024000 210 = true ∧ eligible 5024001 210 = false := by decide

/-! ## Approval and taxation of several activities (Art. 86, 88 MWSTV) -/

/-- The taxable turnover of the activities with flat rate `r`. **Art. 86 Abs. 3 MWSTV**: «Die
Umsätze von Tätigkeiten mit gleichem Saldosteuersatz sind bei der Abklärung, ob die
10-Prozent-Grenze überschritten wird, zusammenzuzählen.» -/
def turnoverAt (activities : List (BasisPoints × CHF)) (r : BasisPoints) : CHF :=
  (activities.filter (·.1 == r)).foldr (fun a acc => a.2 + acc) 0

/-- The total taxable turnover. -/
def total (activities : List (BasisPoints × CHF)) : CHF := activities.foldr (fun a acc => a.2 + acc) 0

/-- **Art. 86 Abs. 1 MWSTV.** «Für jede Tätigkeit, deren Anteil am Gesamtumsatz aus steuerbaren
Leistungen mehr als 10 Prozent beträgt, wird der dafür festgelegte Saldosteuersatz bewilligt.»
The approved rates, ascending, for one period's turnover (the three periods of Abs. 2 Bst. b and
the lapse of Abs. 4 are not modelled). -/
def approved (activities : List (BasisPoints × CHF)) : List BasisPoints :=
  levels.filter (fun r => decide (total activities < 10 * turnoverAt activities r))

/-- 88 percent fiduciary work at 6,2 percent, 7 percent courses at 3,7 percent and 5 percent
sales at 3,7 percent: the two activities at 3,7 percent are added together and reach 12 percent,
so both rates are approved. Alone, either would not be. -/
example : approved [(620, 88), (370, 7), (370, 5)] = [370, 620] ∧
    approved [(620, 88), (370, 7), (210, 5)] = [620] := by decide

/-- **Art. 88 MWSTV.** The rate at which an activity with flat rate `r` is taxed. **Abs. 1**: at
its own rate if approved. **Abs. 2**: «Wurde für eine Tätigkeit der dafür festgelegte
Saldosteuersatz nicht bewilligt, so sind die damit erzielten Umsätze wie folgt zu versteuern:
a. zum nächsttieferen bewilligten Saldosteuersatz, wenn kein höherer Satz bewilligt ist;
b. zum nächsthöheren bewilligten Saldosteuersatz in den übrigen Fällen.» -/
def taxedAt (approvedRates : List BasisPoints) (r : BasisPoints) : BasisPoints :=
  if approvedRates.contains r then r
  else match approvedRates.filter (r < ·) with
    | h :: _ => h                                                  -- Bst. b: the next higher
    | [] => (approvedRates.filter (· < r)).getLast?.getD r         -- Bst. a: the next lower

/-- With 2,1 and 6,2 percent approved: an activity at 3,7 percent is taxed at 6,2; one at
6,8 at 6,2; one at 0,6 at 2,1. -/
example : taxedAt [210, 620] 370 = 620 ∧ taxedAt [210, 620] 680 = 620 ∧
    taxedAt [210, 620] 60 = 210 ∧ taxedAt [210, 620] 210 = 210 := by decide

/-- **An unapproved activity is taxed at an approved rate.** Checked for every pair of approved
rates among the ten levels and every activity rate. -/
theorem taxed_at_approved :
    levels.all (fun a => levels.all (fun b => levels.all (fun r =>
      [a, b].contains (taxedAt (if a ≤ b then [a, b] else [b, a]) r)))) = true := by decide

/-- **Art. 88 Abs. 2 rounds up unless nothing higher is approved.** Taxed below its own rate
only when no higher rate is approved. -/
theorem lower_only_without_higher :
    levels.all (fun a => levels.all (fun b => levels.all (fun r =>
      let ap := if a ≤ b then [a, b] else [b, a]
      !(decide (taxedAt ap r < r)) || !(ap.any (r < ·))))) = true := by decide

/-- **Art. 37 Abs. 2 MWSTG with Art. 88 MWSTV.** The tax of the period: each activity's
consideration including tax times the rate it is taxed at. -/
def periodTax (activities : List (BasisPoints × CHF)) : CHF :=
  let ap := approved activities
  activities.foldr (fun a acc => flatRateTax a.2 (taxedAt ap a.1) + acc) 0

/-- **Art. 88 Abs. 6 MWSTV.** «Die steuerpflichtige Person kann den gesamten Umsatz aus steuerbaren
Leistungen freiwillig zum höchsten bewilligten Saldosteuersatz abrechnen.» -/
def periodTaxAtHighest (activities : List (BasisPoints × CHF)) : CHF :=
  flatRateTax (total activities) (((approved activities).getLast?).getD 0)

/-- 880 000 francs at 6,2 percent and 120 000 francs at 3,7 percent: 59 000 francs of tax, or
62 000 francs if all is taxed at the highest rate. -/
example : periodTax [(620, 880000), (370, 120000)] = 59000 ∧
    periodTaxAtHighest [(620, 880000), (370, 120000)] = 62000 := by decide

/-- Every provision cited in this module is in force. -/
theorem flat_rate_provisions_in_force :
    SwissLaw.Gen.SaldoV_ESTV.act.allInForce [("1", "1"), ("Anhang", "")] = true ∧
    SwissLaw.Gen.MWSTV.act.allInForce
      [("86", "1"), ("86", "2/b"), ("86", "3"), ("86", "4"), ("88", "1"), ("88", "2/a"), ("88", "2/b"),
       ("88", "6")] = true ∧
    SwissLaw.Gen.MWSTG.act.allInForce [("37", "1"), ("37", "2"), ("37", "3")] = true := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.VAT.FlatRates
