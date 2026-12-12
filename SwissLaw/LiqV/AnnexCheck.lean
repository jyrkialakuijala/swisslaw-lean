import SwissLaw.LiqV.Outflows
import SwissLaw.LiqV.Nsfr
import SwissLaw.Gen.AnnexTables

/-!
# The hand-written rates checked against the annex tables

ROADMAP 98. `LiqV.Lcr.rate` and `inflowRate` give the rates of Anhang 2 and 3
LiqV class by class, typed by hand; `SwissLaw.Gen.AnnexTables` reads the same
tables row by row from the Fedlex XML. Each class is given its Ziffer here, and
the kernel checks, for the text of 2027 and the text in force:

* the rate of every class is the rate of its row, or one of the percentages its
  row states in words (Ziff. 5.6, 9.1–9.3.5, 14.1);
* every row that states a rate is the row of some class: no rate of the annex
  is left out.

`LiqV.Nsfr`'s factor tables are checked the same way against Anhänge 4 and 5.
-/

namespace SwissLaw.LiqV.AnnexCheck

open SwissLaw.LiqV.Lcr
open SwissLaw.Gen.AnnexTables (Row rateOf)

def Secured.all : List Secured :=
  [.snbOrSameCategory, .publicCounterparty, .swap2bFor2a, .level2bOther, .swap2bFor1OrNonHqlaFor2b,
   .swapNonHqlaFor2a, .nonHqla]

def ShortSwap.all : List ShortSwap :=
  [.sameCategory, .swap2aFor1, .swap2bFor2a, .swap2bFor1OrNonHqlaFor2b, .swapNonHqlaFor2a, .swapNonHqlaFor1]

def FacilityParty.all : List FacilityParty :=
  [.retailOrSmall, .nonFinancial, .lcrBank, .otherFinancial, .depositInsurer, .otherLegal]

/-- Every outflow class. -/
def Outflow.all : List Outflow :=
  [.retailStable, .retailLessStable, .retailLarge, .smallStable, .smallLessStable, .operativeInsured,
   .operativeUninsured, .networkCentralInstitution, .nonFinancialInsured, .nonFinancialUninsured,
   .pensionFoundations, .financial, .unsecuredDebt, .centralBankReserves] ++
  Secured.all.map .secured ++ ShortSwap.all.map .shortSwap ++
  [.derivativesNet, .ratingTrigger, .excessCollateral, .collateralOwed, .collateralSubstitution,
   .marketValueChanges, .collateralValuation, .structuredFinancing, .abcpMaturing, .abcpOtherLoss,
   .abcpEmbeddedOptions] ++
  FacilityParty.all.flatMap (fun p => [Outflow.facility p false, .facility p true]) ++
  [.facilityUnconditionallyRevocable, .contingent true, .contingent false, .jointVentures, .ownDebtBuyback,
   .vehicleDebtBuyback, .structuredProducts, .stableValueFunds, .otherNonContractual, .dealerDebtBuyback,
   .clientShortsNonHqla, .bankShortsSecured, .otherContractual, .rolloverNonFinancial, .rolloverFinancial,
   .intragroup]

def Secured.ziff : Secured → String
  | .snbOrSameCategory => "3.1" | .publicCounterparty => "3.2" | .swap2bFor2a => "3.3"
  | .level2bOther => "3.4" | .swap2bFor1OrNonHqlaFor2b => "3.5" | .swapNonHqlaFor2a => "3.6"
  | .nonHqla => "3.7"

def ShortSwap.ziff : ShortSwap → String
  | .sameCategory => "4.1" | .swap2aFor1 => "4.2" | .swap2bFor2a => "4.3"
  | .swap2bFor1OrNonHqlaFor2b => "4.4" | .swapNonHqlaFor2a => "4.5" | .swapNonHqlaFor1 => "4.6"

/-- Ziff. 8.1: credit facilities (`false`) and liquidity facilities (`true`) have
rows of their own only towards non-financial and other financial institutions. -/
def facilityZiff : FacilityParty → Bool → String
  | .retailOrSmall, _ => "8.1.1"
  | .nonFinancial, false => "8.1.2.1"
  | .nonFinancial, true => "8.1.2.2"
  | .lcrBank, _ => "8.1.3"
  | .otherFinancial, false => "8.1.4.1"
  | .otherFinancial, true => "8.1.4.2"
  | .depositInsurer, _ => "8.1.5"
  | .otherLegal, _ => "8.1.6"

/-- The row of Anhang 2 of each class, as the documentation of `Outflow` gives it.
`contingent` stands for Ziff. 9.1 and 9.2, which state the same rate. -/
def Outflow.ziff : Outflow → String
  | .retailStable => "1.1.1" | .retailLessStable => "1.1.2" | .retailLarge => "1.2"
  | .smallStable => "2.1.1" | .smallLessStable => "2.1.2" | .operativeInsured => "2.2.1"
  | .operativeUninsured => "2.2.2" | .networkCentralInstitution => "2.3"
  | .nonFinancialInsured => "2.4.1" | .nonFinancialUninsured => "2.4.2"
  | .pensionFoundations => "2.4.3" | .financial => "2.5" | .unsecuredDebt => "2.6"
  | .centralBankReserves => "2.7" | .secured k => Secured.ziff k | .shortSwap k => ShortSwap.ziff k
  | .derivativesNet => "5.1" | .ratingTrigger => "5.2" | .excessCollateral => "5.3"
  | .collateralOwed => "5.4" | .collateralSubstitution => "5.5" | .marketValueChanges => "5.6"
  | .collateralValuation => "5.7" | .structuredFinancing => "6" | .abcpMaturing => "7.1"
  | .abcpOtherLoss => "7.2" | .abcpEmbeddedOptions => "7.3" | .facility p l => facilityZiff p l
  | .facilityUnconditionallyRevocable => "8.2" | .contingent _ => "9.1"
  | .jointVentures => "9.3.1" | .ownDebtBuyback => "9.3.2" | .vehicleDebtBuyback => "9.3.3"
  | .structuredProducts => "9.3.4" | .stableValueFunds => "9.3.5" | .otherNonContractual => "9.3.6"
  | .dealerDebtBuyback => "10" | .clientShortsNonHqla => "11" | .bankShortsSecured => "12"
  | .otherContractual => "13" | .rolloverNonFinancial => "14.1" | .rolloverFinancial => "14.2"
  | .intragroup => "15"

def Inflow.all : List Inflow :=
  [.swapSameCategory, .swap2aFor2b, .level2b, .marginLoans, .swap2aForNonHqla, .nonHqla, .shortCover,
   .facilitiesReceived, .operativeDeposits, .retailClaims, .nonFinancialClaims, .financialClaims,
   .derivativesNet, .securities, .otherContractual, .intragroup]

def Inflow.ziff : Inflow → String
  | .swapSameCategory => "1.1" | .swap2aFor2b => "1.2" | .level2b => "1.3" | .marginLoans => "1.4"
  | .swap2aForNonHqla => "1.5" | .nonHqla => "1.6" | .shortCover => "2" | .facilitiesReceived => "3"
  | .operativeDeposits => "4" | .retailClaims => "5.1" | .nonFinancialClaims => "5.2"
  | .financialClaims => "5.3" | .derivativesNet => "6.1" | .securities => "6.2"
  | .otherContractual => "6.3" | .intragroup => "7"

/-- The rate `r` is the rate of row `z`, or one of the percentages it states in words. -/
def agrees (t : List Row) (z : String) (r : Nat) : Bool :=
  match t.find? (·.ziff == z) with
  | some row => row.rate == some r || (row.rate.isNone && row.stated.contains r)
  | none => false

/-- The rows that state a rate, in figures or in words. -/
def rated (t : List Row) : List String :=
  (t.filter (fun r => r.rate.isSome || !r.stated.isEmpty)).map (·.ziff)

/-- **Every outflow rate is the rate of its row of Anhang 2** (2027 and in force). -/
theorem outflow_rates_agree :
    Outflow.all.all (fun o => agrees Gen.AnnexTables.outflows2027 (Outflow.ziff o) (rate o)) = true ∧
    Outflow.all.all (fun o => agrees Gen.AnnexTables.outflows (Outflow.ziff o) (rate o)) = true := by
  constructor <;> decide +kernel

/-- **Every rated row of Anhang 2 is the row of some class**, except Ziff. 9.2:
`contingent` covers 9.1 and 9.2 at once, and the two rows state the same rates. -/
theorem outflow_rows_covered :
    (rated Gen.AnnexTables.outflows2027).filter (fun z => !(Outflow.all.any (fun o => Outflow.ziff o == z))) = ["9.2"] ∧
    (Gen.AnnexTables.outflows2027.find? (·.ziff == "9.2")).map (·.stated) =
      (Gen.AnnexTables.outflows2027.find? (·.ziff == "9.1")).map (·.stated) := by
  constructor <;> decide +kernel

/-- **Every inflow rate is the rate of its row of Anhang 3, and every rated row is
the row of some class.** -/
theorem inflow_rates_agree :
    Inflow.all.all (fun i => agrees Gen.AnnexTables.inflows2027 (Inflow.ziff i) (inflowRate i)) = true ∧
    Inflow.all.all (fun i => agrees Gen.AnnexTables.inflows (Inflow.ziff i) (inflowRate i)) = true ∧
    (rated Gen.AnnexTables.inflows2027).filter (fun z => !(Inflow.all.any (fun i => Inflow.ziff i == z))) = [] := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

/-! ## The NSFR factor tables (Anhänge 4 and 5) -/

/-- **`Nsfr.asfTable` is Anhang 4**, row for row: the same Ziffern in the same
order, each with the factor of its row. -/
theorem asf_table_agrees :
    Nsfr.asfTable.map (fun r => (r.1, some (r.2.2 * 100))) =
      Gen.AnnexTables.asf2027.map (fun r => (r.ziff, r.rate)) := by
  decide +kernel

/-- **`Nsfr.rsfTable` is Anhang 5**, but for the module's own split of Ziff. 5.1
and 6.1 by loan-to-value (5.1a, 6.1a, 6.1b), which take the factor of their
row, and Ziff. 8, 9.1 and 9.2, whose factors are stated in words. -/
theorem rsf_table_agrees :
    Nsfr.rsfTable.all (fun r =>
      agrees Gen.AnnexTables.rsf2027 (String.ofList (r.1.toList.filter (fun c => c.isDigit || c == '.')))
        (r.2.2 * 100)) = true ∧
    (rated Gen.AnnexTables.rsf2027).filter (fun z => !(Nsfr.rsfTable.any (·.1 == z))) = ["8", "9.1", "9.2"] := by
  constructor <;> decide +kernel

end SwissLaw.LiqV.AnnexCheck
