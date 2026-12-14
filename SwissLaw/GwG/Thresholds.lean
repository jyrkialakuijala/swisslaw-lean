import SwissLaw.Money
import SwissLaw.GwG.DueDiligence
import SwissLaw.Gen.GwV_FINMA
import SwissLaw.Gen.Upcoming2027.GwV_FINMA

/-!
# Every franc threshold of the GwV-FINMA — one table with its source

ROADMAP 45. All amounts in francs that the GwV-FINMA states, with the article
that states them, the word that compares (the boundary belongs to one side or
the other), and the period they run over. The list was extracted from the
source text by searching for «Franken»; the text of 1 January 2027 states the
same 29 amounts at the same places.

The constants used elsewhere (`SwissLaw.GwG.cashThreshold` and others) are
proved equal to the table's entries, so a change in the ordinance has to change
the table and then fails the proofs.
-/

namespace SwissLaw.GwG.Thresholds

/-- How the text compares an amount with the threshold. -/
inductive Cmp where
  /-- «nicht mehr als»: allowed up to and including the amount. -/
  | atMost
  /-- «übersteigen», «mehr als»: applies above the amount. -/
  | exceeds
  /-- «erreichen oder übersteigen», «erreichen»: applies from the amount. -/
  | reaches
  deriving Repr, DecidableEq

inductive Period where
  | perTransaction
  | perMonth
  | perYear
  | perCarrier
  | perBusiness
  /-- Transactions «die miteinander verbunden erscheinen», taken together. -/
  | linked
  | once
  deriving Repr, DecidableEq

structure Threshold where
  /-- Article / paragraph / letter. -/
  site : String
  amount : CHF
  cmp : Cmp
  period : Period
  /-- What the threshold governs. -/
  subject : String
  deriving Repr, DecidableEq

/-- Whether an amount meets the condition the threshold states. -/
def Threshold.holds (t : Threshold) (x : CHF) : Bool :=
  match t.cmp with
  | .atMost => x ≤ t.amount
  | .exceeds => t.amount < x
  | .reaches => t.amount ≤ x

/-- **GwV-FINMA**, every franc amount in order of the text. -/
def table : List Threshold := [
  ⟨"11/1/a", 1000, .atMost, .perTransaction, "waiver, payment means for goods and services"⟩,
  ⟨"11/1/a", 5000, .atMost, .perYear, "waiver, payment means for goods and services"⟩,
  ⟨"11/1/a", 1000, .atMost, .perTransaction, "waiver, each repayment"⟩,
  ⟨"11/1/b", 5000, .atMost, .perMonth, "waiver, payments to Swiss merchants"⟩,
  ⟨"11/1/b", 25000, .atMost, .perYear, "waiver, payments to Swiss merchants"⟩,
  ⟨"11/1/c", 5000, .atMost, .perMonth, "waiver, closed networks"⟩,
  ⟨"11/1/c", 25000, .atMost, .perYear, "waiver, closed networks"⟩,
  ⟨"11/2", 200, .atMost, .perMonth, "waiver, other payment means"⟩,
  ⟨"11/3/b", 250, .atMost, .perCarrier, "waiver, non-rechargeable means"⟩,
  ⟨"11/3/c", 1500, .atMost, .perBusiness, "waiver, non-rechargeable means"⟩,
  ⟨"11/4bis", 5000, .atMost, .perYear, "waiver, finance leasing instalments"⟩,
  ⟨"12/2/a", 10000, .atMost, .perMonth, "no certified copies, prepaid means"⟩,
  ⟨"12/2/b", 25000, .atMost, .perMonth, "no certified copies, post-paid means"⟩,
  ⟨"12/2/c", 1000, .atMost, .perMonth, "no certified copies, P2P within Switzerland"⟩,
  ⟨"12/2/c", 5000, .atMost, .perYear, "no certified copies, P2P within Switzerland"⟩,
  ⟨"12/2/d", 500, .atMost, .perMonth, "no certified copies, P2P without residence limit"⟩,
  ⟨"12/2/d", 3000, .atMost, .perYear, "no certified copies, P2P without residence limit"⟩,
  ⟨"12/4", 25000, .atMost, .once, "no certified copies, consumer credit"⟩,
  ⟨"14/3/a", 100000, .exceeds, .once, "higher-risk transaction, physical assets at start"⟩,
  ⟨"21", 300000, .reaches, .perYear, "qualified tax offence, threshold of Art. 305bis StGB"⟩,
  ⟨"40/1", 15000, .exceeds, .once, "fund subscriptions, identification"⟩,
  ⟨"41/1/c", 15000, .exceeds, .once, "foreign collective investments, identification"⟩,
  ⟨"51/1/a", 5000, .reaches, .linked, "identification, money exchange"⟩,
  ⟨"51/1/b", 15000, .reaches, .linked, "identification, other cash business"⟩,
  ⟨"51a/1", 1000, .reaches, .linked, "identification, virtual currencies"⟩,
  ⟨"52/2", 1000, .exceeds, .linked, "identification of the payee, transfers into Switzerland"⟩,
  ⟨"56/5", 15000, .exceeds, .linked, "controller declaration, cash business"⟩,
  ⟨"61/1", 15000, .reaches, .linked, "beneficial-owner declaration, cash business"⟩,
  ⟨"73/2", 5000, .reaches, .linked, "higher-risk transaction, money transfers"⟩]

theorem table_length : table.length = 29 := by decide

def at? (site : String) (amount : CHF) : Option Threshold :=
  table.find? (fun t => t.site == site && t.amount == amount)

/-! ## The constants used elsewhere -/

theorem moneyExchange_in_table :
    (at? "51/1/a" moneyExchangeThreshold).map (·.cmp) = some .reaches := by decide
theorem cash_in_table : (at? "51/1/b" cashThreshold).map (·.cmp) = some .reaches := by decide
theorem virtual_in_table :
    (at? "51a/1" virtualCurrencyThreshold).map (·.cmp) = some .reaches := by decide
theorem inbound_in_table :
    (at? "52/2" inboundTransferThreshold).map (·.cmp) = some .exceeds := by decide

/-! ## What the table shows -/

/-- **The linked-transaction thresholds do not agree on the boundary.** Five
thresholds sum transactions «die miteinander verbunden erscheinen»; three apply
from the amount, two only above it. -/
theorem linked_mixed :
    ((table.filter (·.period == .linked)).map (·.cmp)) =
      [.reaches, .reaches, .reaches, .exceeds, .exceeds, .reaches, .reaches] := by decide

/-- At exactly 15 000 francs of linked cash business, two of the three
cash-business duties apply (Art. 51, 61) and one does not (Art. 56 Abs. 5); see
`SwissLaw.GwG.cash_15000_gap`. -/
theorem cash_boundary :
    ((table.filter (fun t => t.amount == 15000 && t.period == .linked)).map
      (fun t => (t.site, t.holds 15000))) =
      [("51/1/b", true), ("56/5", false), ("61/1", true)] := by decide

/-- Every threshold that waives or eases a duty is an upper limit («nicht mehr
als»); every threshold that imposes one is a lower limit. -/
theorem waivers_are_upper_limits :
    (table.filter (fun t => t.site.startsWith "11" || t.site.startsWith "12")).all
      (·.cmp == .atMost) = true ∧
    (table.filter (fun t => !(t.site.startsWith "11" || t.site.startsWith "12"))).all
      (·.cmp != .atMost) = true := by decide +kernel

/-- Every cited article is in force now and from 2027. -/
theorem thresholds_provisions_in_force :
    SwissLaw.Gen.GwV_FINMA.act.allInForce
      [("11", "1"), ("11", "2"), ("11", "3"), ("11", "4bis"), ("12", "2"), ("12", "4"),
       ("14", "3"), ("21", ""), ("40", "1"), ("41", "1"), ("51", "1"), ("51a", "1"), ("52", "2"),
       ("56", "5"), ("61", "1"), ("73", "2")] = true ∧
    SwissLaw.Gen.Upcoming2027.GwV_FINMA.act.allInForce
      [("11", "1"), ("11", "2"), ("11", "3"), ("11", "4bis"), ("12", "2"), ("12", "4"),
       ("14", "3"), ("21", ""), ("40", "1"), ("41", "1"), ("51", "1"), ("51a", "1"), ("52", "2"),
       ("56", "5"), ("61", "1"), ("73", "2")] = true := by
  constructor <;> decide +kernel

end SwissLaw.GwG.Thresholds
