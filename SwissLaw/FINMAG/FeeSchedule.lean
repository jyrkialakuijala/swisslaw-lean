import SwissLaw.Money
import SwissLaw.Gen.FINMA_GebV

/-!
# The FINMA fee and levy schedule — FINMA-GebV Art. 8–9, 16, 19a, 19e, 20, 24, 28, 31a, Anhang

ROADMAP 62. `SwissLaw.FINMAG.Levy` has the hourly rate, the surcharge, the
refund threshold and the base levy of bank groups. This module adds:

* the Anhang: all 45 fee ranges, generated from the source text, each
  with its item number;
* the fee for a matter: inside the range of its item (Art. 8 Abs. 2), or by
  time spent where no item applies or the matter is exceptional (Abs. 3, 5),
  with the urgency surcharge of up to half (Art. 9);
* the yearly base levies of every supervisory area (Art. 16, 19a, 19e, 20, 24,
  28, 31a).
-/

namespace SwissLaw.FINMAG.FeeSchedule

open SwissLaw

/-! ## The Anhang -/

/-- One item of the Anhang: its number and its range in francs. -/
structure Item where
  code : String
  lo : CHF
  hi : CHF
  deriving Repr, DecidableEq

/-- **Anhang FINMA-GebV**, «Rahmentarife und Auslagen», every item with a
range, in the order of the text (generated from the source). -/
def anhang : List Item := [
    ⟨"1.1", 10000, 100000⟩,
    ⟨"1.1a", 5000, 30000⟩,
    ⟨"1.2", 1000, 30000⟩,
    ⟨"1.3", 5000, 30000⟩,
    ⟨"1.6", 500, 10000⟩,
    ⟨"1.6a", 200, 4000⟩,
    ⟨"1.7", 3000, 30000⟩,
    ⟨"1.8", 500, 1000⟩,
    ⟨"1.9", 3000, 30000⟩,
    ⟨"1.10", 1000, 30000⟩,
    ⟨"2.1", 4000, 50000⟩,
    ⟨"2.1a", 4000, 30000⟩,
    ⟨"2.2", 2000, 20000⟩,
    ⟨"2.3", 500, 10000⟩,
    ⟨"2.4", 1000, 10000⟩,
    ⟨"2.5", 500, 5000⟩,
    ⟨"2.6", 1000, 10000⟩,
    ⟨"2.7", 300, 5000⟩,
    ⟨"2.9", 1000, 5000⟩,
    ⟨"2.11", 1000, 5000⟩,
    ⟨"3.1", 5000, 50000⟩,
    ⟨"3.2", 2000, 10000⟩,
    ⟨"3.3", 1000, 12000⟩,
    ⟨"3.4", 500, 5000⟩,
    ⟨"3.5", 1000, 12000⟩,
    ⟨"3.6", 5000, 50000⟩,
    ⟨"3.7", 500, 12500⟩,
    ⟨"3.8", 500, 12500⟩,
    ⟨"3.9", 5000, 50000⟩,
    ⟨"3.10", 1000, 10000⟩,
    ⟨"3.11", 500, 10000⟩,
    ⟨"3.12", 300, 1000⟩,
    ⟨"3.14", 1000, 10000⟩,
    ⟨"4.1", 300, 3000⟩,
    ⟨"4.2", 300, 3000⟩,
    ⟨"4.3", 500, 10000⟩,
    ⟨"4.4", 2000, 30000⟩,
    ⟨"5.1", 9000, 20000⟩,
    ⟨"5.2", 200, 10000⟩,
    ⟨"5.4", 500, 5000⟩,
    ⟨"6.1", 2000, 20000⟩,
    ⟨"6.2", 200, 4000⟩,
    ⟨"6.3", 500, 5000⟩,
    ⟨"8.1", 3000, 15000⟩,
    ⟨"8.2", 3000, 10000⟩
  ]

def lookup (code : String) : Option Item := anhang.find? (·.code == code)

/-- Every range is a range: its lower end is below its upper end. -/
theorem ranges_proper : anhang.all (fun i => decide (i.lo < i.hi)) = true := by decide

/-- The highest fee of the Anhang is 100 000 francs, for a banking licence
(item 1.1); the lowest lower end is 200 francs. -/
theorem extremes :
    (anhang.map (·.hi)).foldr max 0 = 100000 ∧ (anhang.map (·.lo)).foldr min 100000 = 200 ∧
    (lookup "1.1").map (·.hi) = some 100000 := by decide

/-- The item numbers are distinct. -/
theorem codes_distinct : (anhang.map (·.code)).Nodup := by decide

/-! ## The fee for a matter (Art. 8–9) -/

/-- How a fee is set. -/
inductive Basis where
  /-- Art. 8 Abs. 2: within the range of an item. -/
  | item (code : String)
  /-- Art. 8 Abs. 3 and 5: by hours spent at an hourly rate. -/
  | time (hours rate : Nat)
  deriving Repr

/-- **Art. 8 Abs. 2–5, Art. 9.** Whether a fee charged is lawful: within the
item's range or hours times a rate of 100–500 francs, plus a surcharge of at
most half for urgent work or work outside office hours. -/
def lawful (b : Basis) (fee surcharge : CHF) : Bool :=
  decide (2 * surcharge ≤ fee) &&
    match b with
    | .item c => match lookup c with
      | some i => decide (i.lo ≤ fee) && decide (fee ≤ i.hi)
      | none => false
    | .time h r => decide (100 ≤ r) && decide (r ≤ 500) && fee == h * r

/-- The most a banking licence can cost with surcharge: 150 000 francs. -/
theorem licence_maximum : lawful (.item "1.1") 100000 50000 = true ∧
    lawful (.item "1.1") 100000 50001 = false := by decide

/-! ## Base levies (Art. 16, 19a, 19e, 20, 24, 28, 31a) -/

/-- **Art. 19a Abs. 1 Bst. a and f–g.** Exchanges, MTFs and DLT trading systems
by balance sheet: «über 50 Millionen», «25–50 Millionen», «weniger als 25
Millionen». `services`: a DLT system offering custody or settlement (Bst. g). -/
def venueBase (balanceSheet : CHF) (dltServices : Bool) : CHF :=
  if 50000000 < balanceSheet then (if dltServices then 550000 else 300000)
  else if 25000000 ≤ balanceSheet then (if dltServices then 225000 else 100000)
  else (if dltServices then 100000 else 15000)

/-- **Art. 19a Abs. 1 Bst. b.** Central counterparties: «mindestens 50 Millionen»
or «weniger als 50 Millionen». -/
def ccpBase (balanceSheet : CHF) : CHF := if 50000000 ≤ balanceSheet then 250000 else 100000

/-- **Art. 19a Abs. 1 Bst. e.** Payment systems by gross income. -/
def paymentSystemBase (grossIncome : CHF) : CHF := if 20000000 ≤ grossIncome then 100000 else 60000

/-- **Art. 20 Abs. 1 Bst. a, b and g.** Fund management companies, self-managed
SICAVs and managers of collective assets by gross income: «mindestens 50
Millionen», «zwischen 5 Millionen und 50 Millionen», «weniger als 5 Millionen».
Abs. 1bis: 5000 more with an additional trustee licence. -/
def fundManagerBase (grossIncome : CHF) (trustee : Bool := false) : CHF :=
  (if 50000000 ≤ grossIncome then 20000 else if 5000000 ≤ grossIncome then 10000 else 5000) +
    (if trustee then 5000 else 0)

/-- **Art. 20 Abs. 1 Bst. e.** 600 francs per fund or sub-fund. -/
def fundsBase (subFunds : Nat) : CHF := 600 * subFunds

/-- **Art. 24 Abs. 1.** Insurers, health insurers, groups, conglomerates. -/
inductive Insurer where
  | company
  | healthInsurer
  | group
  | conglomerate
  deriving Repr, DecidableEq

def insurerBase : Insurer → CHF
  | .company => 6000
  | .healthInsurer => 3000
  | .group | .conglomerate => 100000

/-- **Art. 19e, 28, 31a.** Persons under Art. 1b BankG, self-regulatory
organisations and supervisory organisations: 3000 francs each. -/
def flatBase : CHF := 3000

/-- **Art. 19a Abs. 1 Bst. a.** The edges: 50 million exactly is in the middle
band («25–50 Millionen»), 25 million exactly too. -/
theorem venue_edges :
    venueBase 50000000 false = 100000 ∧ venueBase 50000001 false = 300000 ∧
    venueBase 25000000 false = 100000 ∧ venueBase 24999999 false = 15000 := by decide

/-- For central counterparties the upper band starts at 50 million exactly,
for exchanges only above it. -/
theorem ccp_vs_exchange_at_fifty :
    ccpBase 50000000 = 250000 ∧ venueBase 50000000 false = 100000 := by decide

/-- A DLT trading system with custody pays more in every band. -/
theorem dlt_services_dearer (b : CHF) : venueBase b false < venueBase b true := by
  unfold venueBase
  by_cases h1 : 50000000 < b <;> by_cases h2 : 25000000 ≤ b <;> simp [h1, h2]

/-- Every provision cited in this module is in force. -/
theorem fee_schedule_provisions_in_force :
    SwissLaw.Gen.FINMA_GebV.act.allInForce
      [("8", "2"), ("8", "3"), ("8", "4"), ("8", "5"), ("9", ""), ("19a", "1"), ("19e", ""),
       ("20", "1"), ("20", "1bis"), ("24", "1"), ("28", ""), ("31a", "")] = true := by
  decide +kernel

end SwissLaw.FINMAG.FeeSchedule
