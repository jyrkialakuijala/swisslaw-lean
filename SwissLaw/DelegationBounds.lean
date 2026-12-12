import SwissLaw.Money
import SwissLaw.FINIG.Capital
import SwissLaw.FINIG.PortfolioManagers
import SwissLaw.KAG.RealEstateFunds
import SwissLaw.Gen.BankG
import SwissLaw.Gen.BankV
import SwissLaw.Gen.KAG
import SwissLaw.Gen.KKV
import SwissLaw.Gen.FINIG
import SwissLaw.Gen.FINIV

/-!
# Delegation bounds: ordinance figures within what the act allows

ROADMAP 64 (open item 62 in IMPROVEMENTS.md). An ordinance may fill in what an
act leaves open, but not go beyond a figure the act fixes. Where an act and
its ordinance both state a figure, this module proves that the ordinance stays
within the act, or shows where it does not.

* BankV Art. 6 Abs. 2 Bst. a (the sandbox, at most 1 million of deposits) stays
  under BankG Art. 1b Abs. 1 Bst. a (the fintech licence, up to 100 million).
* KKV Art. 87 Abs. 3 Bst. d (units of other real-estate funds at most 25 %)
  stays within KAG Art. 59 Abs. 1 Bst. c («bis höchstens 25 Prozent»).
* FINIV Art. 27 Abs. 5 (a security in place of the minimum capital) equals FINIG
  Art. 22 Abs. 1 (100 000 francs).
* **Not within:** FINIV Art. 31 Abs. 2 lets professional liability insurance
  count towards half of the own funds, while FINIG Art. 23 Abs. 2 requires the
  own funds themselves to be at least a quarter of fixed costs
  (`insurance_below_statutory_floor`).
-/

namespace SwissLaw.DelegationBounds

open SwissLaw

/-! ## Within -/

/-- **BankV Art. 6 Abs. 2 Bst. a** («von gesamthaft höchstens 1 Million Franken»)
against **BankG Art. 1b Abs. 1 Bst. a** («von bis zu 100 Millionen Franken»):
whatever the sandbox allows, the fintech threshold allows too. -/
def sandboxCap : CHF := 1000000
def fintechCap : CHF := 100000000

/-- «höchstens 1 Million Franken» and «bis zu 100 Millionen Franken», pinned: the theorem below
holds for any sandbox cap up to the fintech cap. -/
example : sandboxCap = 1000000 ∧ fintechCap = 100000000 := ⟨rfl, rfl⟩

theorem sandbox_within_fintech (deposits : CHF) (h : deposits ≤ sandboxCap) :
    deposits ≤ fintechCap := by
  unfold sandboxCap at h; unfold fintechCap; omega

/-- **KKV Art. 87 Abs. 3 Bst. d** against **KAG Art. 59 Abs. 1 Bst. c**: every fund
compliant with the ordinance holds at most 25 % in units of other real-estate
funds, as the act requires. -/
theorem fund_units_within_kag (a : KAG.RealEstateFunds.Assets) (h : a.compliant = true) :
    100 * a.fundUnits ≤ 25 * a.total := by
  simp only [KAG.RealEstateFunds.Assets.compliant, Bool.and_eq_true] at h
  have hf := h.1.2
  unfold KAG.RealEstateFunds.atMost at hf
  exact of_decide_eq_true hf

/-- **FINIV Art. 27 Abs. 5**: the security «die dem Mindestkapital nach Artikel 22
Absatz 1 FINIG entspricht» is the statutory 100 000 francs. -/
def securityInPlaceOfCapital : CHF := 100000

theorem security_equals_statutory :
    FINIG.Capital.statutoryMinimumCapital .portfolioManager = some securityInPlaceOfCapital := rfl

/-! ## Not within -/

/-- **Finding.** FINIG Art. 23 Abs. 2: «Die Eigenmittel müssen stets mindestens
einen Viertel der Fixkosten der letzten Jahresrechnung, bis höchstens 10
Millionen Franken betragen.» FINIV Art. 31 Abs. 2: «An die Hälfte der
Eigenmittel angerechnet werden können Berufshaftpflichtversicherungen». A
portfolio manager with 1 million of fixed costs, 125 000 francs of own funds
and an eligible policy of 125 000 meets the ordinance, though its own funds
are half of what the act requires. -/
theorem insurance_below_statutory_floor :
    let p : FINIG.PortfolioManagers.Policy := ⟨true, 365, 90, false, 0, true, 125000, 0⟩
    FINIG.PortfolioManagers.ownFundsMet 125000 1000000 (some p) = true ∧
    FINIG.Capital.ownFundsOk 125000 1000000 = false := by
  decide

/-- How far below: never below half the statutory requirement (proved in
`FINIG.PortfolioManagers.half_needed`), always at least half of it in own
funds. -/
theorem floor_halved (o f : CHF) (p : Option FINIG.PortfolioManagers.Policy)
    (h : FINIG.PortfolioManagers.ownFundsMet o f p = true) :
    FINIG.Capital.requiredOwnFunds f ≤ 2 * o + 1 := by
  apply Nat.le_of_not_lt
  intro hc
  have := FINIG.PortfolioManagers.half_needed o f p hc
  simp_all

/-- Every provision cited in this module is in force. -/
theorem delegation_provisions_in_force :
    SwissLaw.Gen.BankG.act.allInForce [("1b", "1")] = true ∧
    SwissLaw.Gen.BankV.act.allInForce [("6", "2")] = true ∧
    SwissLaw.Gen.KAG.act.allInForce [("59", "1")] = true ∧
    SwissLaw.Gen.KKV.act.allInForce [("87", "3")] = true ∧
    SwissLaw.Gen.FINIG.act.allInForce [("22", "1"), ("23", "2")] = true ∧
    SwissLaw.Gen.FINIV.act.allInForce [("27", "5"), ("28", "4"), ("31", "2")] = true := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.DelegationBounds
