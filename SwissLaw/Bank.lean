import SwissLaw.BankG.Category
import SwissLaw.ERV.Capital
import SwissLaw.ERV.Concentration
import SwissLaw.ERV.Leverage
import SwissLaw.ERV.MarketRiskSimple
import SwissLaw.LiqV.Ratios

/-!
# One bank record for the BankV, ERV and LiqV modules

ROADMAP 65. Each module takes the part of a bank it needs: `BankG.Category`
the four criteria of Art. 2 BankV, `ERV.Concentration` the category and Tier 1,
`ERV.Leverage` the figures of the small-bank regime, `LiqV` the HQLA, flows and
stable funding. Given separately, the parts can disagree: a Tier 1 in one
record and another in the next, a category typed in by hand that the BankV
criteria would not give.

`Bank` holds every figure once. The records of the modules are projections of
it, so they agree by construction, and the category is always the one Art. 2
BankV gives from the bank's own figures. `Bank.assess` runs the requirements
on one bank.
-/

namespace SwissLaw.Bank

open SwissLaw SwissLaw.ERV

/-- A bank, every figure once. -/
structure Bank where
  /-- The four criteria of Art. 2 Abs. 2 BankV. -/
  figures : BankG.Category.Figures
  /-- Designated systemically important (Art. 8 Abs. 3 BankG). -/
  systemic : Bool
  /-- Capital after the deductions of Art. 31–40 ERV. -/
  capital : Capital
  /-- Risk-weighted positions and leverage exposure. -/
  exposure : Exposure
  /-- Countercyclical buffer in basis points (Art. 44). -/
  ccyb : BasisPoints := 0
  /-- Tier 1 used for gone-concern requirements (Art. 136 ERV). -/
  tier1UsedGoneConcern : CHF := 0
  goodwill : CHF := 0
  participations : CHF := 0
  offBalanceSheet : CHF := 0
  /-- LiqV Art. 15: the stock of HQLA. -/
  hqla : LiqV.HqlaStock
  /-- LiqV Art. 16: the weighted flows. -/
  flows : LiqV.Flows
  /-- LiqV Art. 17g: available and required stable funding. -/
  funding : LiqV.StableFunding
  /-- The last twelve month-end stocks of HQLA and net outflows (Art. 47b
  Abs. 3 ERV). -/
  hqlaHistory : List CHF := []
  outflowHistory : List CHF := []
  /-- Art. 47b Abs. 4 ERV, the Refinanzierungsgrad. -/
  stableFunding : CHF := 0
  customerLoans : CHF := 0
  /-- Art. 83 ERV, the conditions of the simplified market-risk approach. -/
  correlationTrading : Bool := false
  usesOtherMarketApproach : Bool := false
  complexTrading : Bool := false
  deriving Repr

namespace Bank

/-- **Art. 2 BankV**: the category from the bank's own figures. -/
def category (b : Bank) : Category := BankG.Category.category b.figures

/-! ## The projections -/

def toConcentration (b : Bank) : Concentration.Bank :=
  ⟨b.category, b.systemic, b.capital.tier1, b.tier1UsedGoneConcern⟩

def toLeverage (b : Bank) : Leverage.Figures :=
  ⟨b.capital.tier1, b.figures.totalAssets, b.goodwill, b.participations, b.offBalanceSheet,
    b.hqlaHistory, b.outflowHistory, b.stableFunding, b.customerLoans⟩

def toMarketRisk (b : Bank) : MarketRiskSimple.Bank :=
  ⟨b.systemic && b.category == .c1, b.correlationTrading, b.usesOtherMarketApproach,
    b.complexTrading, false⟩

/-! ## Agreement -/

/-- The Tier 1 the large-exposure limits measure against and the Tier 1 of the
small-bank leverage ratio are one figure. -/
theorem tier1_agrees (b : Bank) : b.toConcentration.tier1 = b.toLeverage.tier1 := rfl

/-- The balance sheet of the small-bank regime is the BankV criterion. -/
theorem balance_sheet_agrees (b : Bank) :
    b.toLeverage.balanceSheetTotal = b.figures.totalAssets := rfl

/-- The category in the large-exposure record is the one Art. 2 BankV gives. -/
theorem category_agrees (b : Bank) :
    b.toConcentration.category = BankG.Category.category b.figures := by
  simp only [toConcentration, category]

/-! ## The requirements on one bank -/

/-- What the modules say about one bank. -/
structure Assessment where
  category : Category
  capital : ERV.Status
  lcr : Bool
  nsfr : Bool
  smallBankRegime : Bool
  simplifiedMarketRisk : Bool
  deriving Repr, DecidableEq

def assess (b : Bank) : Assessment where
  category := b.category
  capital := ERV.status b.category b.capital b.exposure b.ccyb
  lcr := decide (LiqV.meetsLcr b.hqla b.flows)
  nsfr := decide (LiqV.meetsNsfr b.funding)
  smallBankRegime := decide (Leverage.conditionsMet b.category b.toLeverage b.toLeverage)
  simplifiedMarketRisk := MarketRiskSimple.mayUseSimplified b.toMarketRisk

/-- **Art. 47b Abs. 1 ERV with Art. 2 BankV.** The small-bank regime is open only
to a bank whose own figures put it in category 4 or 5: one that reaches three
thresholds of category 3 never qualifies, whatever its ratios. -/
theorem small_regime_needs_small_figures (b : Bank)
    (h : 3 ≤ BankG.Category.reached 3 b.figures) : b.assess.smallBankRegime = false := by
  have hr : BankG.Category.rank b.figures ≤ 3 := by
    unfold BankG.Category.rank; split <;> (try split) <;> (try split) <;> omega
  have hr1 : 1 ≤ BankG.Category.rank b.figures := by
    unfold BankG.Category.rank; split <;> (try split) <;> (try split) <;> (try split) <;> omega
  have hc : b.category ≠ .c4 ∧ b.category ≠ .c5 := by
    unfold category BankG.Category.category
    split <;> simp_all <;> omega
  simp only [assess, decide_eq_false_iff_not]
  intro hm; rcases hm.1 with h4 | h5
  · exact hc.1 h4
  · exact hc.2 h5

/-- A small regional bank, every figure given once. -/
def example₁ : Bank where
  figures := ⟨900000000, 1500000000, 80000000, 40000000⟩
  systemic := false
  capital := ⟨90000000, 0, 10000000⟩
  exposure := ⟨600000000, 950000000⟩
  hqla := ⟨120000000, 0, 0⟩
  flows := ⟨100000000, 20000000⟩
  funding := ⟨800000000, 700000000⟩
  hqlaHistory := List.replicate 12 120000000
  outflowHistory := List.replicate 12 80000000
  stableFunding := 800000000
  customerLoans := 650000000

theorem example₁_assessed :
    example₁.assess =
      { category := .c5, capital := .compliant, lcr := true, nsfr := true,
        smallBankRegime := true, simplifiedMarketRisk := true } := by
  decide +kernel

end Bank

end SwissLaw.Bank
