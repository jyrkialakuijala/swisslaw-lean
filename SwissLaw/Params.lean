import SwissLaw.ERV.OperationalRisk
import SwissLaw.BankG.LicenceConditions
import SwissLaw.FinfraG.Derivatives
import SwissLaw.FinfraG.FinmaNumbers
import SwissLaw.FINIG.PortfolioManagers
import SwissLaw.FINIG.SecuritiesFirms
import SwissLaw.KAG.RealEstateFunds
import SwissLaw.KAG.LQIF
import SwissLaw.KAG.FundRisk
import SwissLaw.FINMAG.FeeSchedule
import SwissLaw.FINMAG.Levy
import SwissLaw.GwG.DueDiligence
import SwissLaw.FIDLEG.Fidlev

/-!
# Ordinance figures as named parameters

ROADMAP 63 (open item 60 in IMPROVEMENTS.md). The figures the ordinances set
are spread over the modules that use them, sometimes as named constants,
sometimes inline in a comparison. This register names each one, records the
ordinance and the site, quotes the text that sets it, and proves that the
module using it applies exactly that figure: either the constant equals the
value, or the function changes its answer at the value (`Param.bound`).

When an ordinance changes a figure, the entry here and the theorem that ties it
to its module fail together, and the quote check fails if the source text was
updated.

The GwV-FINMA thresholds have their own register (`SwissLaw.GwG.Thresholds`);
the ERV risk weights, LiqV factors and OffV templates are tables generated from
the sources.
-/

namespace SwissLaw.Params

open SwissLaw

inductive Unit where
  | francs
  | percent
  | count
  | hours
  | days
  deriving Repr, DecidableEq

/-- One figure: a name, the ordinance and site, the value, its unit, and the
text of the ordinance that sets it. -/
structure Param where
  name : String
  act : String
  site : String
  value : Nat
  unit : Unit
  quote : String
  deriving Repr

/-- The register. -/
def register : List Param := [
  ⟨"opRiskLower", "ERV", "92c", 1250000000, .francs, "«1,25 Milliarden Franken»"⟩,
  ⟨"opRiskUpper", "ERV", "92c", 37500000000, .francs, "«37,5 Milliarden Franken»"⟩,
  ⟨"bankMinimumCapital", "BankV", "15/1", 10000000, .francs,
    "«Das Mindestkapital beträgt 10 Millionen Franken.»"⟩,
  ⟨"fcThreshold", "FinfraV", "88/2", 8000000000, .francs, "«Schwellenwert von 8 Milliarden Franken»"⟩,
  ⟨"nfcCredit", "FinfraV", "88/1/a", 1100000000, .francs,
    "«a. Kreditderivate: 1,1 Milliarden Franken;»"⟩,
  ⟨"nfcInterestRate", "FinfraV", "88/1/c", 3300000000, .francs,
    "«c. Zinsderivate: 3,3 Milliarden Franken;»"⟩,
  ⟨"pmGrossIncome", "FINIV", "19/1/a", 50000, .francs,
    "«damit pro Kalenderjahr einen Bruttoertrag von mehr als 50 000 Franken erzielen;»"⟩,
  ⟨"pmAssets", "FINIV", "19/1/c", 5000000, .francs,
    "«Vermögenswerte haben, die zu einem beliebigen Zeitpunkt 5 Millionen Franken überschreiten.»"⟩,
  ⟨"pmTrainingHours", "FINIV", "25/1/b", 40, .hours, "«eine Ausbildung von mindestens 40 Stunden»"⟩,
  ⟨"sfMinimumCapital", "FINIV", "69/1", 1500000, .francs,
    "«Das Mindestkapital von Wertpapierhäusern muss mindestens 1,5 Millionen Franken betragen»"⟩,
  ⟨"sfOwnFundsCap", "FINIV", "70/1", 20000000, .francs, "«höchstens aber 20 Millionen Franken zu halten»"⟩,
  ⟨"sfClients", "FINIV", "65/1", 20, .count,
    "«wenn sie direkt oder indirekt für mehr als 20 Kundinnen und Kunden Konten führen»"⟩,
  ⟨"reProperties", "KKV", "87/1", 10, .count,
    "«Immobilienfonds müssen ihre Anlagen auf mindestens zehn Grundstücke verteilen.»"⟩,
  ⟨"reSingleProperty", "KKV", "87/2", 25, .percent,
    "«Der Verkehrswert eines Grundstückes darf nicht mehr als 25 Prozent des Fondsvermögens betragen.»"⟩,
  ⟨"lqifMinimumAssets", "KKV", "126l/1", 5000000, .francs,
    "«muss spätestens ein Jahr nach Lancierung über ein Nettovermögen von mindestens 5 Millionen Franken verfügen»"⟩,
  ⟨"shareHaircut", "KKV-FINMA", "45/4", 15, .percent, "«muss mindestens 15 Prozent betragen»"⟩,
  ⟨"hourlyRateMin", "FINMA-GebV", "8/4", 100, .francs, "«100–500 Franken»"⟩,
  ⟨"hourlyRateMax", "FINMA-GebV", "8/4", 500, .francs, "«100–500 Franken»"⟩,
  ⟨"refundMinimum", "FINMA-GebV", "13/3", 1000, .francs, "«erst ab einem Betrag von 1 000 Franken»"⟩,
  ⟨"disclosureDays", "FinfraV-FINMA", "24/1", 4, .days,
    "«innert vier Börsentagen nach Entstehen der Meldepflicht»"⟩,
  ⟨"cashThreshold", "GwV-FINMA", "51/1/b", 15000, .francs, "«15 000 Franken»"⟩,
  ⟨"accountsDays", "FIDLEV", "18", 10, .days, "«innert zehn Arbeitstagen»"⟩
  ]

def get (n : String) : Nat := ((register.find? (·.name == n)).map (·.value)).getD 0

theorem names_distinct : (register.map (·.name)).Nodup := by decide

/-- **The ties.** Each figure is the one its module applies: a constant equal to
it, or a function whose answer changes exactly at it. -/
theorem ties :
    ERV.OperationalRisk.lower = get "opRiskLower" ∧
    ERV.OperationalRisk.upper = get "opRiskUpper" ∧
    BankG.Conditions.minimumCapital = get "bankMinimumCapital" ∧
    FinfraG.Derivatives.fcThreshold = get "fcThreshold" ∧
    FinfraG.Derivatives.nfcThresholds.credit = get "nfcCredit" ∧
    FinfraG.Derivatives.nfcThresholds.interestRate = get "nfcInterestRate" ∧
    GwG.cashThreshold = get "cashThreshold" := by
  decide +kernel

open FINIG.PortfolioManagers in
theorem portfolio_manager_bounds :
    Year.commercial ⟨get "pmGrossIncome", 0, 0, 0⟩ = false ∧
    Year.commercial ⟨get "pmGrossIncome" + 1, 0, 0, 0⟩ = true ∧
    Year.commercial ⟨0, 0, 0, get "pmAssets"⟩ = false ∧
    Year.commercial ⟨0, 0, 0, get "pmAssets" + 1⟩ = true ∧
    Manager.qualified ⟨5, get "pmTrainingHours", false⟩ = true ∧
    Manager.qualified ⟨5, get "pmTrainingHours" - 1, false⟩ = false := by
  decide +kernel

open FINIG.SecuritiesFirms in
theorem securities_firm_bounds :
    capitalOk (get "sfMinimumCapital") 0 false false = true ∧
    capitalOk (get "sfMinimumCapital" - 1) 0 false false = false ∧
    requiredOwnFunds false 1000000000 = some (get "sfOwnFundsCap") ∧
    clientDealerCommercial (List.replicate (get "sfClients") .other) = false ∧
    clientDealerCommercial (List.replicate (get "sfClients" + 1) .other) = true := by
  decide +kernel

theorem fund_bounds :
    KAG.RealEstateFunds.atMost (get "reSingleProperty") 25 100 = true ∧
    KAG.RealEstateFunds.atMost (get "reSingleProperty") 26 100 = false ∧
    KAG.LQIF.minimumAssetsMet (get "lqifMinimumAssets") = true ∧
    KAG.LQIF.minimumAssetsMet (get "lqifMinimumAssets" - 1) = false ∧
    KAG.FundRisk.CoverAsset.counts .model (.share 100 0) = 100 - get "shareHaircut" := by
  decide +kernel

/-- Ten equal properties are the fewest a compliant real-estate fund can have. -/
theorem property_count :
    ({ properties := List.replicate (get "reProperties") 10, buildingLand := 0, buildingRights := 0,
       mortgages := 0, fundUnits := 0, other := 0 } : KAG.RealEstateFunds.Assets).compliant = true ∧
    ({ properties := List.replicate (get "reProperties" - 1) 10, buildingLand := 0,
       buildingRights := 0, mortgages := 0, fundUnits := 0, other := 10 } :
       KAG.RealEstateFunds.Assets).compliant = false := by
  decide +kernel

theorem fee_bounds :
    FINMAG.FeeSchedule.lawful (.time 1 (get "hourlyRateMin")) 100 0 = true ∧
    FINMAG.FeeSchedule.lawful (.time 1 (get "hourlyRateMin" - 1)) 99 0 = false ∧
    FINMAG.FeeSchedule.lawful (.time 1 (get "hourlyRateMax")) 500 0 = true ∧
    FINMAG.FeeSchedule.lawful (.time 1 (get "hourlyRateMax" + 1)) 501 0 = false ∧
    FINMAG.Levy.refund (get "refundMinimum") = get "refundMinimum" ∧
    FINMAG.Levy.refund (get "refundMinimum" - 1) = 0 := by
  decide +kernel

theorem period_bounds :
    FIDLEG.Fidlev.accountsTimely (get "accountsDays") = true ∧
    FIDLEG.Fidlev.accountsTimely (get "accountsDays" + 1) = false ∧
    FinfraG.FinmaNumbers.reportBy FinfraG.FinmaNumbers.weekdays ⟨2026, 3, 9⟩ false =
      FinfraG.FinmaNumbers.tradingDaysEnd FinfraG.FinmaNumbers.weekdays ⟨2026, 3, 9⟩
        (get "disclosureDays") := by
  decide +kernel

end SwissLaw.Params
