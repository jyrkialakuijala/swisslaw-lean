import SwissLaw.Money
import SwissLaw.LiqV.Outflows
import SwissLaw.Gen.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV

/-!
# The 90-day horizon of systemically important banks — LiqV Art. 23–24, Anhänge 6–8

ROADMAP 32 and 33. Systemically important banks must also cover the net
outflows of calendar days 31–90 (Art. 23). These come from two sources: the
deposits of up to 30 days that do not run in the first 30 days, at 5 % or 17 %
of the LCR volume (Abs. 2); and the positions of 31 to 90 days, weighted by
Anhänge 6 and 7 (Abs. 3). Securities of Anhang 8 count after a haircut, up to
30 % of these outflows (Art. 24).

Art. 23, 24 and Anhänge 6–8 read the same in the versions of 1 January 2025
and 1 January 2027; the outflow categories that Art. 23 Abs. 2 names
(Anhang 2 Ziff. 1.1, 1.2, 2.1, 2.2, 2.4) keep their numbers and subjects in the
new Anhang 2, which `SwissLaw.LiqV.Lcr` models.

Rates in basis points.
-/

namespace SwissLaw.LiqV.Horizon90

open SwissLaw.LiqV.Lcr

/-! ## Deposits of up to 30 days (Art. 23 Abs. 2) -/

/-- **Art. 23 Abs. 2.** «a. Für die Abflusskategorien 1.1, 1.2 und 2.1 nach
Anhang 2 ist ein zusätzlicher Abfluss in Höhe von 5 Prozent des für die LCR
berechneten Volumens zu berechnen. b. Für die Abflusskategorien 2.2 und 2.4 …
17 Prozent». Other categories: none. -/
def additionalRate : Outflow → BasisPoints
  | .retailStable | .retailLessStable | .retailLarge | .smallStable | .smallLessStable => 500
  | .operativeInsured | .operativeUninsured | .nonFinancialInsured | .nonFinancialUninsured
  | .pensionFoundations => 1700
  | _ => 0

/-- The additional outflow of Abs. 2, on the LCR volumes (unweighted amounts)
of the deposits not withdrawn in the first 30 days. Rounded up per line. -/
def additional (lines : List (Outflow × CHF)) : CHF :=
  (lines.map fun l => rateOfCeil (additionalRate l.1) l.2).foldl (· + ·) 0

/-- For stable retail deposits the additional 5 % equals the LCR rate; for
insured operative deposits the additional 17 % exceeds the LCR rate of 5 %. -/
example : additionalRate .retailStable = rate .retailStable := by decide
example : additionalRate .operativeInsured > rate .operativeInsured := by decide

/-! ## Positions of 31 to 90 days (Art. 23 Abs. 3, Anhänge 6 and 7) -/

/-- The two bands of Anhänge 6 and 7: «von 31 bis 60 Kalendertagen» and «von 61
bis 90 Kalendertagen». -/
inductive Band where
  | early
  | late
  deriving Repr, DecidableEq

def band (days : Nat) : Option Band :=
  if 31 ≤ days ∧ days ≤ 60 then some .early
  else if 61 ≤ days ∧ days ≤ 90 then some .late
  else none

/-- Every day from 31 to 90 is in exactly one band. -/
theorem band_total (d : Nat) (h1 : 31 ≤ d) (h2 : d ≤ 90) : (band d).isSome = true := by
  unfold band; split
  · rfl
  · split
    · rfl
    · omega

/-- **Anhang 6**, outflow categories. -/
inductive Out where
  /-- 1: retail and small-business deposits. -/
  | retail
  /-- 2: non-financial institutions, governments, central banks, public bodies,
  development banks. -/
  | nonFinancial
  /-- 3: financial institutions, other legal persons, business clients. -/
  | financial
  /-- 4: unsecured debt securities. -/
  | unsecuredDebt
  /-- 5: secured funding backed by non-HQLA, and swaps of non-HQLA against
  category 1, except with the SNB. -/
  | securedNonHqla
  deriving Repr, DecidableEq

/-- **Anhang 6**, in basis points: «5», «2,5»; «20», «10»; «75», «50»; «100»,
«50»; «100», «50». -/
def outRate : Out → Band → BasisPoints
  | .retail, .early => 500
  | .retail, .late => 250
  | .nonFinancial, .early => 2000
  | .nonFinancial, .late => 1000
  | .financial, .early => 7500
  | .financial, .late => 5000
  | .unsecuredDebt, .early => 10000
  | .unsecuredDebt, .late => 5000
  | .securedNonHqla, .early => 10000
  | .securedNonHqla, .late => 5000

/-- **Anhang 7**, inflow categories. -/
inductive In where
  /-- 1: secured lending backed by non-HQLA, swaps of category 1 against
  non-HQLA. -/
  | securedNonHqla
  /-- 2: claims on financial institutions and central banks. -/
  | financial
  /-- 3: re-hypothecated category 1 assets excluded from the HQLA. -/
  | rehypothecated
  deriving Repr, DecidableEq

/-- **Anhang 7**: «100», «50»; «75», «50»; «100», «50». -/
def inRate : In → Band → BasisPoints
  | .securedNonHqla, .early => 10000
  | .securedNonHqla, .late => 5000
  | .financial, .early => 7500
  | .financial, .late => 5000
  | .rehypothecated, .early => 10000
  | .rehypothecated, .late => 5000

/-- The later band never weighs more than the earlier one. -/
theorem out_late_le (c : Out) : outRate c .late ≤ outRate c .early := by cases c <;> decide
theorem in_late_le (c : In) : inRate c .late ≤ inRate c .early := by cases c <;> decide

/-- A position of 31 to 90 days: its category, days to maturity or notice, amount. -/
def weightOut (ps : List (Out × Nat × CHF)) : CHF :=
  (ps.map fun p => match band p.2.1 with
    | some b => rateOfCeil (outRate p.1 b) p.2.2
    | none => 0).foldl (· + ·) 0

/-- Inflows are weighted rounding down, outflows rounding up. -/
def weightIn (ps : List (In × Nat × CHF)) : CHF :=
  (ps.map fun p => match band p.2.1 with
    | some b => p.2.2 * inRate p.1 b / 10000
    | none => 0).foldl (· + ·) 0

/-- **Art. 23 Abs. 3.** «… ist für die Kalendertage 31–90 der Nettomittelabfluss
zu berechnen.» Reading adopted [LiqV Art. 23 Abs. 3]: unlike Art. 16 for the LCR, Art. 23 sets no cap
on inflows; the net outflow does not go below zero. -/
def netOutflow (outs : List (Out × Nat × CHF)) (ins : List (In × Nat × CHF)) : CHF :=
  weightOut outs - weightIn ins

/-! ## Eligible securities (Art. 24, Anhang 8) -/

/-- **Anhang 8.** «1. Wertpapiere, die Forderungen sind gegenüber einer
Zentralregierung …», «2. Unternehmensanleihen …», «3. Gedeckte
Schuldverschreibungen …», «4. Aktien». -/
inductive Security where
  | publicSector
  | corporate
  | covered
  | equity
  deriving Repr, DecidableEq

/-- **Anhang 8**, haircut in percent, by whether the security misses the HQLA
«aufgrund von Artikel 15d» or «aus anderen Gründen». -/
def haircut : Security → Bool → Nat
  | .equity, true => 60
  | .equity, false => 70
  | _, true => 25
  | _, false => 60

/-- A security under Art. 24: market value, kind, why it is not HQLA. -/
structure Holding where
  kind : Security
  dueToArt15d : Bool
  marketValue : CHF
  /-- «sofern sie marktgängig und frei verfügbar sind». -/
  marketableAndFree : Bool
  deriving Repr, DecidableEq

def Holding.value (h : Holding) : CHF :=
  if h.marketableAndFree then h.marketValue * (100 - haircut h.kind h.dueToArt15d) / 100 else 0

/-- **Art. 24.** «… zum aktuellen Marktwert, reduziert um den jeweiligen
Wertabschlag, … Eine Anrechnung ist möglich bis zu einer Obergrenze von 30 Prozent
der Summe der Nettomittelabflüsse nach Artikel 23 Absätze 2 und 3.» -/
def securitiesCredit (hs : List Holding) (net : CHF) : CHF :=
  min ((hs.map Holding.value).foldl (· + ·) 0) (30 * net / 100)

theorem credit_le_cap (hs : List Holding) (net : CHF) : securitiesCredit hs net ≤ 30 * net / 100 :=
  Nat.min_le_right _ _

/-! ## The requirement (Art. 23 Abs. 1) -/

/-- **Art. 23 Abs. 1.** «Systemrelevante Banken müssen genügend anrechenbare
Vermögenswerte halten, um die Nettomittelabflüsse zu decken …». `assets` are
the eligible assets (an input: which assets count, and whether those already
held against the LCR count again, the article leaves open). -/
def required (deposits : List (Outflow × CHF)) (outs : List (Out × Nat × CHF))
    (ins : List (In × Nat × CHF)) : CHF :=
  additional deposits + netOutflow outs ins

def meets (assets : CHF) (hs : List Holding) (deposits : List (Outflow × CHF))
    (outs : List (Out × Nat × CHF)) (ins : List (In × Nat × CHF)) : Bool :=
  let n := required deposits outs ins
  n ≤ assets + securitiesCredit hs n

/-- **Securities alone never suffice**: with no other eligible assets, a positive
requirement is never met. -/
theorem securities_not_enough (hs : List Holding) (d : List (Outflow × CHF))
    (o : List (Out × Nat × CHF)) (i : List (In × Nat × CHF)) (h : 0 < required d o i) :
    meets 0 hs d o i = false := by
  unfold meets
  have := credit_le_cap hs (required d o i)
  simp only [Nat.zero_add, decide_eq_false_iff_not, Nat.not_le]
  omega

/-- Retail deposits of 1 000 at 5 %, interbank funding of 400 at 45 days (75 %),
claims on banks of 200 at 70 days (50 %): 50 + 300 − 100 = 250. Equities of 500
whose only flaw is Art. 15d count at 40 %, 200, but only up to 30 % of 250, 75. -/
example : required [(.retailStable, 1000)] [(.financial, 45, 400)] [(.financial, 70, 200)] = 250 := by
  decide
example : securitiesCredit [⟨.equity, true, 500, true⟩] 250 = 75 := by decide

/-- Every provision cited in this module is in force, now and from 2027. -/
theorem horizon_provisions_in_force :
    SwissLaw.Gen.LiqV.act.allInForce [("23", "1"), ("23", "2"), ("23", "3"), ("24", "")] = true ∧
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce
      [("23", "1"), ("23", "2"), ("23", "3"), ("24", "")] = true := by
  constructor <;> decide +kernel

end SwissLaw.LiqV.Horizon90
