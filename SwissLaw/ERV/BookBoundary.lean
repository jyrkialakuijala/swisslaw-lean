import SwissLaw.Money
import SwissLaw.Gen.ERV
import SwissLaw.Gen.HBEV_FINMA

/-!
# Trading book or banking book — ERV Art. 4b–5a, HBEV-FINMA Art. 3–6

ROADMAP 29. The boundary as a classifier. Art. 4b ERV lists what must be in the
banking book; Art. 5 what must, or may, be in the trading book; Art. 5 Abs. 4 and
HBEV-FINMA Art. 3 the deviations a bank may choose; Art. 5a ERV and HBEV-FINMA
Art. 4–6 reclassification and its capital surcharge.

Facts about a position are inputs; several are *assessment* inputs (the
purpose for which it is held, whether a legal reason prevents trading it).
-/

namespace SwissLaw.ERV.Books

/-- **Art. 5 Abs. 3 Bst. c ERV.** A fund unit is transparent if «1. die Bank hat
vollständige Kenntnis der dem Vermögen zugrunde liegenden Positionen …» or «2.
die Bank erhält tägliche Preise für das Vermögen …». -/
structure Fund where
  fullKnowledge : Bool
  dailyPrices : Bool
  deriving Repr, DecidableEq

def Fund.transparent (f : Fund) : Bool := f.fullKnowledge || f.dailyPrices

/-- What the position is (the cases of Art. 4b and Art. 5 Abs. 3). -/
inductive Kind where
  /-- 4b Bst. a. -/
  | unlistedEquity
  /-- 4b Bst. b. -/
  | forSecuritisation
  /-- 4b Bst. c. -/
  | realEstate
  /-- 4b Bst. d. -/
  | smeOrRetailLoan
  /-- 4b Bst. e and 5 Abs. 3 Bst. c. -/
  | fundUnit (f : Fund)
  /-- 4b Bst. f. -/
  | hedgeFund
  /-- 4b Bst. g: a derivative or fund on positions of Bst. a–f (`f` describes the
  fund, or the derivative's underlying fund, for the exception). -/
  | onBankingUnderlying (f : Fund)
  /-- 4b Bst. h: a hedge of positions of Bst. a–g. -/
  | hedgeOfBanking
  /-- 5 Abs. 3 Bst. a: assigned to trading under the accounting rules. -/
  | accountingTrading
  /-- Bst. b. -/
  | marketMaking
  /-- Bst. d. -/
  | listedEquity
  /-- Bst. e. -/
  | tradingRepo
  /-- Bst. f: derivatives with credit or equity risk on own issues. -/
  | ownIssueDerivative
  /-- Bst. g: leads to a net short credit or equity position in the banking book. -/
  | netShortBanking
  /-- Bst. h. -/
  | correlationTrading
  /-- Bst. i. -/
  | underwriting
  /-- Anything else. -/
  | other
  deriving Repr, DecidableEq

/-- **Art. 4b Bst. a–h ERV.** «Die folgenden Positionen müssen dem Bankenbuch
zugeordnet werden». -/
def mustBeBanking : Kind → Bool
  | .unlistedEquity | .forSecuritisation | .realEstate | .smeOrRetailLoan | .hedgeFund
  | .hedgeOfBanking => true
  | .fundUnit f => !f.transparent
  | .onBankingUnderlying f => !f.transparent
  | _ => false

/-- **Art. 5 Abs. 3 ERV**, the positions that must be in the trading book (unless
Art. 4b Bst. a–h). The letter, for Abs. 4: Bst. a–g may deviate. -/
def tradingLetter : Kind → Option Char
  | .accountingTrading => some 'a'
  | .marketMaking => some 'b'
  | .fundUnit f => if f.transparent then some 'c' else none
  | .listedEquity => some 'd'
  | .tradingRepo => some 'e'
  | .ownIssueDerivative => some 'f'
  | .netShortBanking => some 'g'
  | .correlationTrading => some 'h'
  | .underwriting => some 'i'
  | _ => none

/-- A position, as the bank assesses it. -/
structure Position where
  kind : Kind
  /-- **Art. 5 Abs. 2.** Held, when booked, for resale after a short holding
  period, short-term price changes, arbitrage, or to hedge such positions. -/
  tradingPurpose : Bool
  /-- **Art. 5 Abs. 1.** A legal reason prevents trading or fully hedging it. -/
  legalBarrier : Bool
  /-- The bank chooses the deviation of Art. 5 Abs. 4 / HBEV-FINMA Art. 3. -/
  deviation : Bool := false
  deriving Repr, DecidableEq

inductive Book where
  | banking
  | trading
  deriving Repr, DecidableEq

/-- **Art. 4b, 5 ERV; HBEV-FINMA Art. 3.**

* Art. 4b Bst. a–h: banking book.
* Art. 5 Abs. 1: «Positionen können nur dann dem Handelsbuch zugeordnet werden,
  wenn keine rechtlichen Gründe den Handel oder eine vollständige Absicherung der
  Position verhindern.»
* Art. 5 Abs. 2: held for a trading purpose: trading book.
* Art. 5 Abs. 3: the listed positions: trading book, except that those of Bst.
  a–g may be booked in the banking book (Abs. 4); HBEV-FINMA Art. 3 Abs. 1 allows
  this for Bst. a–f «sofern diese Positionen nicht zu einem der Zwecke nach
  Artikel 5 Absatz 2 ERV gehalten werden», Abs. 2 for the net short positions of
  Bst. g.
* Art. 4b Bst. i: everything else, banking book.

Reading adopted [ERV Art. 5 Abs. 1; ERV Art. 5 Abs. 3]: where Art. 5 Abs. 3 requires the trading book but Abs. 1
forbids it, Abs. 1 prevails. -/
def classify (p : Position) : Book :=
  if mustBeBanking p.kind then .banking
  else if p.legalBarrier then .banking
  else if p.tradingPurpose then .trading
  else match tradingLetter p.kind with
    | some l => if p.deviation && l ≤ 'g' then .banking else .trading
    | none => .banking

/-- Nothing of Art. 4b Bst. a–h ever reaches the trading book. -/
theorem banking_list_stays (p : Position) (h : mustBeBanking p.kind = true) :
    classify p = .banking := by
  simp [classify, h]

/-- A legal barrier keeps every position out of the trading book. -/
theorem barrier_banking (p : Position) (h : p.legalBarrier = true) : classify p = .banking := by
  unfold classify; split <;> simp_all

/-- Correlation trading and underwriting (Bst. h, i) cannot deviate. -/
theorem no_deviation_h_i (p : Position) (hk : p.kind = .correlationTrading ∨ p.kind = .underwriting)
    (hb : p.legalBarrier = false) : classify p = .trading := by
  rcases hk with hk | hk <;> simp [classify, hk, hb, mustBeBanking, tradingLetter] <;>
    split <;> simp

/-- A position held for a trading purpose cannot deviate (HBEV-FINMA Art. 3 Abs. 1). -/
theorem purpose_trading (p : Position) (h1 : mustBeBanking p.kind = false)
    (h2 : p.legalBarrier = false) (h3 : p.tradingPurpose = true) : classify p = .trading := by
  simp [classify, h1, h2, h3]

/-! ## Reclassification (Art. 5a ERV, HBEV-FINMA Art. 4–6) -/

/-- Why a bank wants to move a position between the books. -/
inductive Reason where
  /-- HBEV-FINMA Art. 4 Abs. 3: «bei einer Änderung der Rechnungslegungsstandards». -/
  | accountingStandardChange
  /-- «bei Aufgabe einer Geschäftstätigkeit im Handelsbereich». -/
  | tradingExit
  /-- Another extraordinary circumstance, as assessed. -/
  | otherExtraordinary
  /-- «Nicht als ausserordentliche Umstände gelten Marktereignisse, Veränderungen
  der Liquidität von Instrumenten oder Änderungen des Haltezwecks einer Position.» -/
  | marketEvent
  | liquidityChange
  | purposeChange
  deriving Repr, DecidableEq

/-- **HBEV-FINMA Art. 4 Abs. 1 and 3, Art. 5 Abs. 1.** Reclassification is
forbidden, except in extraordinary circumstances and with the approval of
senior management. -/
def reclassificationAllowed (r : Reason) (approved : Bool) : Bool :=
  approved && match r with
    | .accountingStandardChange | .tradingExit | .otherExtraordinary => true
    | _ => false

/-- **Art. 5a Abs. 1 ERV.** «Führt eine Umbuchung … dazu, dass die … Mindesteigenmittel
sinken, so ist die Differenz als Zuschlag auf die Mindesteigenmittel zu
behandeln.» -/
def surcharge (before after : CHF) : CHF := before - after

/-- **A reclassification never lowers the capital requirement.** -/
theorem no_relief (before after : CHF) : before ≤ after + surcharge before after := by
  unfold surcharge; omega

theorem market_event_forbidden (a : Bool) : reclassificationAllowed .marketEvent a = false := by
  simp [reclassificationAllowed]

example : classify ⟨.listedEquity, false, false, false⟩ = .trading := by decide
example : classify ⟨.listedEquity, false, false, true⟩ = .banking := by decide
example : classify ⟨.fundUnit ⟨false, false⟩, true, false, false⟩ = .banking := by decide
example : classify ⟨.fundUnit ⟨false, true⟩, false, false, false⟩ = .trading := by decide
example : classify ⟨.other, true, false, false⟩ = .trading := by decide
example : classify ⟨.other, false, false, false⟩ = .banking := by decide

/-- Every provision cited in this module is in force. -/
theorem books_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("4b", ""), ("5", "1"), ("5", "2"), ("5", "3"), ("5", "4"), ("5a", "1")] = true ∧
    SwissLaw.Gen.HBEV_FINMA.act.allInForce
      [("3", "1"), ("3", "2"), ("4", "1"), ("4", "3"), ("5", "1")] = true := by
  constructor <;> decide +kernel

end SwissLaw.ERV.Books
