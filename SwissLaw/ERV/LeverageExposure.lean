import SwissLaw.Money
import SwissLaw.Gen.LROV_FINMA
import SwissLaw.Gen.ERV

/-!
# Gesamtengagement — ERV Art. 42a, LROV-FINMA Art. 3–22

The denominator of the leverage ratio, built from its four components (ROADMAP
17). ERV Art. 42a Abs. 1: «Das Gesamtengagement entspricht dem Nenner der
Leverage Ratio. Es setzt sich aus den ungewichteten Positionen zusammen.» The
FINMA ordinance on the leverage ratio and operational risks (LROV-FINMA) states
the components, Art. 3: the balance-sheet positions, the derivatives, the
securities financing transactions and the off-balance-sheet positions.

The result is `Capital.Exposure.leverageExposure` in `SwissLaw.ERV.Capital`.
Inputs that come from accounting, or from the SA-CCR, are inputs here: book
values, replacement costs, add-ons and credit conversion factors.
-/

namespace SwissLaw.ERV.LeverageExposure

/-- **Art. 6 LROV-FINMA.** Balance-sheet positions: «alle bilanzierten Aktiven zu
Buchwerten», apart from the derivative and SFT receivables, which are counted
under their own sections, plus the use of objects under operating leases that
were not capitalised (Bst. b); less the core-capital deductions that Art. 5 Bst.
a lets the bank leave out. -/
structure BalanceSheet where
  /-- Book value of all assets, without derivative and SFT receivables. -/
  assets : CHF
  /-- Unrecognised operating-lease obligations (Art. 6 Bst. b). -/
  operatingLeases : CHF := 0
  /-- Core-capital deductions not linked to liabilities (Art. 5 Bst. a). -/
  excluded : CHF := 0
  deriving Repr

def BalanceSheet.exposure (b : BalanceSheet) : CHF :=
  b.assets + b.operatingLeases - b.excluded

/-- One netting set of derivatives (Art. 9–12). -/
structure DerivativeSet where
  /-- Replacement cost under Anhang 1 (Art. 10): an input. -/
  replacementCost : CHF
  /-- Add-on under the SA-CCR or another approach (Art. 11): an input. -/
  addOn : CHF
  /-- Cash variation margin received that meets Art. 12 Abs. 3 (Abs. 2 Bst. a). -/
  cashMarginReceived : CHF := 0
  /-- Cash variation margin paid, recognised as an asset (Abs. 2 Bst. b). -/
  cashMarginPaid : CHF := 0
  deriving Repr

/-- **Art. 9 Abs. 2 LROV-FINMA.** «in der Höhe der 1,4-fachen Summe von: a. den
aufsichtsrechtlichen Wiederbeschaffungskosten …; und b. dem Sicherheitszuschlag»,
with the cash margin received set off against the replacement cost (Art. 12
Abs. 2 Bst. a). Rounded up.

Reading adopted [LROV-FINMA Art. 12 Abs. 2 Bst. a]: the replacement cost after the set-off is not below zero. -/
def DerivativeSet.exposure (d : DerivativeSet) : CHF :=
  (14 * (d.replacementCost - d.cashMarginReceived + d.addOn) + 9) / 10

/-- **Art. 15–16 LROV-FINMA.** A written credit derivative adds its effective
notional, less what Art. 16 allows to be deducted, not below zero. -/
structure WrittenCredit where
  effectiveNotional : CHF
  /-- Negative replacement value that reduced core capital (Art. 16 Abs. 1
  Bst. a). -/
  negativeValue : CHF := 0
  /-- Effective notional of eligible purchased protection (Art. 16 Abs. 1
  Bst. b): whether it is eligible is an *assessment* input. -/
  offsetting : CHF := 0
  deriving Repr

def WrittenCredit.exposure (w : WrittenCredit) : CHF :=
  w.effectiveNotional - w.negativeValue - w.offsetting

/-- One securities financing transaction: cash and securities lent to the
counterparty and received from it, at market value (Art. 19). -/
structure Sft where
  lent : CHF
  received : CHF
  deriving Repr

/-- **Art. 19 Abs. 2 LROV-FINMA.** Without a netting agreement, each transaction:
lent less received, «mindestens null». -/
def counterpartyGross (ts : List Sft) : CHF :=
  (ts.map fun t => t.lent - t.received).foldl (· + ·) 0

/-- **Art. 19 Abs. 1 LROV-FINMA.** With contractual netting: all lent less all
received, for all transactions in the netting set. -/
def counterpartyNetted (ts : List Sft) : CHF :=
  (ts.map (·.lent)).foldl (· + ·) 0 - (ts.map (·.received)).foldl (· + ·) 0

private theorem foldl_add_start (l : List Nat) (a : Nat) :
    l.foldl (· + ·) a = a + l.foldl (· + ·) 0 := by
  induction l generalizing a with
  | nil => simp
  | cons x xs ih => simp only [List.foldl]; rw [ih (a + x), ih (0 + x)]; omega

/-- Netting never raises the exposure: the netted amount is at most the sum of
the per-transaction amounts. -/
theorem netted_le_gross (ts : List Sft) : counterpartyNetted ts ≤ counterpartyGross ts := by
  induction ts with
  | nil => simp [counterpartyNetted, counterpartyGross]
  | cons t ts ih =>
    simp only [counterpartyNetted, counterpartyGross, List.map, List.foldl] at *
    rw [foldl_add_start _ (0 + t.lent), foldl_add_start _ (0 + t.received),
      foldl_add_start _ (0 + (t.lent - t.received))]
    omega

/-- **Art. 17 LROV-FINMA.** SFTs count as the sum of «der ihnen zugrunde
liegenden Brutto-Aktiven (Art. 18)» and «der Engagements gegenüber den
Gegenparteien (Art. 19)». `netting` says whether a netting agreement under
Art. 100 KreV-FINMA applies. -/
def sftExposure (grossAssets : CHF) (netting : Bool) (ts : List Sft) : CHF :=
  grossAssets + if netting then counterpartyNetted ts else counterpartyGross ts

/-- One off-balance-sheet position (Art. 22). -/
structure OffBalance where
  notional : CHF
  /-- Credit conversion factor under Art. 53 ERV, in percent: an input. -/
  ccfPct : Nat
  /-- Provisions deducted from core capital (Abs. 3). -/
  provisions : CHF := 0
  deriving Repr

/-- **Art. 22 Abs. 1 and 3 LROV-FINMA.** Converted into a credit equivalent;
provisions may be deducted, but «Das Kreditäquivalent muss jedoch mindestens null
betragen.» Rounded up. -/
def OffBalance.exposure (o : OffBalance) : CHF :=
  (o.notional * o.ccfPct + 99) / 100 - o.provisions

/-- The four components of Art. 3. -/
structure Inputs where
  balanceSheet : BalanceSheet
  derivatives : List DerivativeSet := []
  writtenCredit : List WrittenCredit := []
  sftGrossAssets : CHF := 0
  sftNetting : Bool := false
  sfts : List Sft := []
  offBalance : List OffBalance := []
  deriving Repr

private def sum (l : List CHF) : CHF := l.foldl (· + ·) 0

/-- **Art. 3 LROV-FINMA.** «Das Gesamtengagement setzt sich aus folgenden
Positionen zusammen: a. den Bilanzpositionen …; b. den Derivaten …; c. den
Wertpapierfinanzierungsgeschäften …; d. den Ausserbilanzpositionen». -/
def total (i : Inputs) : CHF :=
  i.balanceSheet.exposure
  + sum (i.derivatives.map (·.exposure)) + sum (i.writtenCredit.map (·.exposure))
  + sftExposure i.sftGrossAssets i.sftNetting i.sfts
  + sum (i.offBalance.map (·.exposure))

/-- **Art. 42 Abs. 1 Bst. a ERV.** «Kernkapital in Höhe von 3 Prozent des
Gesamtengagements». -/
def meetsLeverage (tier1 : CHF) (i : Inputs) : Bool := tier1 * 100 ≥ 3 * total i

/-- A bank with assets of 900, one derivative set (replacement cost 10, of which
4 covered by cash margin, add-on 20), a written credit derivative of 15, SFTs
with gross assets of 30 and two transactions, and a commitment of 100 at 50 %. -/
def example1 (netting : Bool) : Inputs where
  balanceSheet := { assets := 900 }
  derivatives := [{ replacementCost := 10, addOn := 20, cashMarginReceived := 4 }]
  writtenCredit := [{ effectiveNotional := 15 }]
  sftGrossAssets := 30
  sftNetting := netting
  sfts := [{ lent := 50, received := 40 }, { lent := 20, received := 45 }]
  offBalance := [{ notional := 100, ccfPct := 50 }]

/-- Derivatives 1.4 × 26 = 36.4, rounded up to 37; SFTs 30 + 10 without
netting, 30 + 0 with it (70 lent, 85 received). -/
example : total (example1 false) = 900 + 37 + 15 + 40 + 50 := by decide
example : total (example1 true) = 900 + 37 + 15 + 30 + 50 := by decide
/-- Tier 1 of 31 meets 3 % of 1032 (30.96) only with netting; 3 % of 1042 is
31.26. -/
example : meetsLeverage 31 (example1 true) = true := by decide
example : meetsLeverage 31 (example1 false) = false := by decide

/-- Every provision cited in this module is in force. -/
theorem lrov_provisions_in_force :
    SwissLaw.Gen.LROV_FINMA.act.allInForce
      [("3", ""), ("5", "a"), ("6", "a"), ("6", "b"), ("9", "2"), ("10", "1"), ("11", "1"),
       ("12", "2/a"), ("15", "1"), ("16", "1/a"), ("16", "1/b"), ("17", "1"), ("18", "1"),
       ("19", "1"), ("19", "2"), ("22", "1"), ("22", "3")]
      = true := by
  decide +kernel

theorem erv_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce [("42", "1/a"), ("42a", "1"), ("53", "")] = true := by
  decide +kernel

end SwissLaw.ERV.LeverageExposure
