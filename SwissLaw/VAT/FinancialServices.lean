import SwissLaw.VAT.Basics
import SwissLaw.Gen.MWSTV

/-!
# Value added tax on financial services — MWSTG Art. 21 Abs. 2 Ziff. 19, 22, 30, 45a; MWSTV Art. 65, 66

Most turnover «im Bereich des Geld- und Kapitalverkehrs» is excluded from the tax (Art. 21 Abs. 2
Ziff. 19 MWSTG), with exceptions that are taxable. This module gives:

* the services of Ziff. 19 Bst. a–g with the exceptions in the same letters, and two neighbours: the
  rental of safe deposit boxes (Ziff. 21 Bst. e) and portfolio management, both taxable;
* no option for the excluded ones (Art. 22 Abs. 2 Bst. a: `no_option_in_finance`);
* the tax on services bought from abroad: due on the taxable ones only (Art. 45a,
  `reverse_charge_iff_taxable`);
* the correction of input tax for mixed use (Art. 30 MWSTG). It may be computed with the ESTV's flat
  rates, «namentlich … für: a. Tätigkeiten von Banken» (Art. 66 MWSTV).
-/

namespace SwissLaw.VAT.FinancialServices

open SwissLaw SwissLaw.VAT

/-! ## The services (Art. 21 Abs. 2 Ziff. 19) -/

/-- A service in the area of money and capital transactions. -/
inductive Service where
  /-- **Bst. a.** «die Gewährung und die Vermittlung von Krediten». -/
  | credit
  /-- **Bst. a.** «die Verwaltung von Krediten durch die Kreditgeber und Kreditgeberinnen». -/
  | creditAdministrationByLender
  /-- The administration of credits for a lender by someone else. Reading adopted [MWSTG Art. 21
  Abs. 2]: Bst. a excludes it only «durch die Kreditgeber», so it is taxable. -/
  | creditAdministrationForLender
  /-- **Bst. b.** «die Vermittlung und die Übernahme von Verbindlichkeiten, Bürgschaften und anderen
  Sicherheiten und Garantien». -/
  | guarantee
  /-- **Bst. c.** «im Einlagengeschäft und Kontokorrentverkehr». -/
  | deposits
  /-- **Bst. c.** «im Zahlungs- und Überweisungsverkehr». -/
  | payments
  /-- **Bst. c.** «steuerbar ist jedoch die Einziehung von Forderungen im Auftrag des Gläubigers
  (Inkassogeschäft)». -/
  | debtCollection
  /-- **Bst. d.** «gesetzliche Zahlungsmittel (in- und ausländische Valuten wie Devisen, Banknoten,
  Münzen)». -/
  | currency
  /-- **Bst. d.** «steuerbar sind jedoch Sammlerstücke (Banknoten und Münzen), die normalerweise
  nicht als gesetzliches Zahlungsmittel verwendet werden». -/
  | collectorsPieces
  /-- **Bst. e.** «die Umsätze (Kassa- und Termingeschäfte), einschliesslich Vermittlung, von
  Wertpapieren, Wertrechten und Derivaten sowie von Anteilen an Gesellschaften». -/
  | securitiesTrading
  /-- **Bst. e.** «steuerbar sind jedoch die Verwahrung und die Verwaltung von Wertpapieren,
  Wertrechten und Derivaten sowie von Anteilen (namentlich Depotgeschäft)». -/
  | custody
  /-- **Bst. e.** «… einschliesslich Treuhandanlagen»: taxable. -/
  | fiduciaryInvestment
  /-- The management of an individual client's portfolio: «die Verwaltung von Wertpapieren» of
  Bst. e, taxable. Collective investment schemes are `fundManagement`. -/
  | portfolioManagement
  /-- **Bst. f.** «dem Anbieten von Anteilen an kollektiven Kapitalanlagen». -/
  | fundDistribution
  /-- **Bst. f.** «die Verwaltung von kollektiven Kapitalanlagen nach dem KAG durch Personen, die
  diese verwalten oder aufbewahren, die Fondsleitungen, die Depotbanken und deren Beauftragte». -/
  | fundManagement
  /-- **Bst. g.** «das Anbieten von Anlagegruppen von Anlagestiftungen» and their administration. -/
  | investmentFoundationGroups
  /-- **Ziff. 21 Bst. e.** «die Vermietung von Schliessfächern»: taxable. -/
  | safeDepositBox
  deriving Repr, DecidableEq

/-- All services, for the checks below. -/
def services : List Service :=
  [.credit, .creditAdministrationByLender, .creditAdministrationForLender, .guarantee, .deposits,
   .payments, .debtCollection, .currency, .collectorsPieces, .securitiesTrading, .custody,
   .fiduciaryInvestment, .portfolioManagement, .fundDistribution, .fundManagement,
   .investmentFoundationGroups, .safeDepositBox]

/-- The subdivision of Art. 21 Abs. 2 MWSTG that decides the service. -/
def Service.provision : Service → String
  | .credit | .creditAdministrationByLender | .creditAdministrationForLender => "2/19/a"
  | .guarantee => "2/19/b"
  | .deposits | .payments | .debtCollection => "2/19/c"
  | .currency | .collectorsPieces => "2/19/d"
  | .securitiesTrading | .custody | .fiduciaryInvestment | .portfolioManagement => "2/19/e"
  | .fundDistribution | .fundManagement => "2/19/f"
  | .investmentFoundationGroups => "2/19/g"
  | .safeDepositBox => "2/21/e"

/-- The Ziffer of Art. 21 Abs. 2 MWSTG: 19, or 21 for the safe deposit box. -/
def Service.ziffer : Service → Nat
  | .safeDepositBox => 21
  | _ => 19

/-- **Art. 21 Abs. 2 MWSTG.** Excluded from the tax. -/
def Service.excluded : Service → Bool
  | .credit | .creditAdministrationByLender | .guarantee | .deposits | .payments | .currency
  | .securitiesTrading | .fundDistribution | .fundManagement | .investmentFoundationGroups => true
  | _ => false

/-- Ten of the seventeen services are excluded; the other seven are taxable. -/
theorem excluded_count :
    (services.filter (·.excluded)).length = 10 ∧ (services.filter (!·.excluded)).length = 7 := by
  decide

/-- **Art. 21 Abs. 1.** «Eine Leistung, die von der Steuer ausgenommen ist und für deren
Versteuerung nicht nach Artikel 22 optiert wird, ist nicht steuerbar.» The rate on the others is
the normal rate: none is among the supplies of Art. 25 Abs. 2. -/
def Service.rate (s : Service) : Option Rate := if s.excluded then none else some .normal

/-- The custody fee of 1 000 francs bears 81 francs of tax; the credit has no rate. -/
example : Service.custody.rate.map (taxOn · 1000) = some 81 ∧ Service.credit.rate = none := by
  decide

/-- **Art. 22 Abs. 2 Bst. a.** «Die Option ist ausgeschlossen für: a. Leistungen nach Artikel 21
Absatz 2 Ziffern 18, 19 und 23». Every service here under Ziff. 19 that is excluded stays
excluded. -/
def Service.optionPossible (s : Service) : Bool := s.excluded && s.ziffer != 19

/-- Granting a credit is excluded under Ziff. 19, without option; custody is taxable anyway. -/
example : Service.credit.ziffer = 19 ∧ Service.credit.optionPossible = false ∧
    Service.custody.optionPossible = false ∧ Service.safeDepositBox.ziffer = 21 := by decide

/-- **No option in finance.** -/
theorem no_option_in_finance : services.all (!·.optionPossible) = true := by decide

/-- **Art. 45a.** «Nicht der Bezugsteuer unterliegen Leistungen, die nach Artikel 21» are excluded
from the domestic tax «oder nach Artikel 23 von der Inlandsteuer befreit sind». A service bought from
an undertaking abroad is subject to the tax on services from abroad if it is not excluded. -/
def Service.subjectToReverseCharge (s : Service) : Bool := !s.excluded

/-- A credit from a foreign lender bears no tax; custody by a foreign custodian does. -/
theorem reverse_charge_iff_taxable :
    Service.credit.subjectToReverseCharge = false ∧ Service.custody.subjectToReverseCharge = true ∧
    services.all (fun s => s.subjectToReverseCharge == s.rate.isSome) = true := by decide

/-- Only the taxable services bought from abroad count towards the 10 000 francs of Art. 45 Abs. 2
Bst. b. -/
def reverseChargeBase (bought : List (Service × CHF)) : CHF :=
  (bought.filter (·.1.subjectToReverseCharge)).foldr (fun x acc => x.2 + acc) 0

/-- 50 000 francs of foreign credit and 8 000 francs of foreign custody: the base is 8 000 francs,
below the threshold. -/
example : reverseChargeBase [(.credit, 50000), (.custody, 8000)] = 8000 ∧
    reverseChargeLiable false (reverseChargeBase [(.credit, 50000), (.custody, 8000)]) = false := by
  decide

/-! ## Input tax for mixed use (Art. 30 MWSTG; Art. 65, 66 MWSTV) -/

/-- **Art. 30 Abs. 1 MWSTG.** Input tax on goods or services used both for supplies that give a
right to deduct and for those that do not is corrected «nach dem Verhältnis der Verwendung». The
deductible part of `input`, for `deductibleUse` of `totalUse` (any common unit), rounded down. -/
def deductible (input deductibleUse totalUse : Nat) : CHF :=
  if totalUse = 0 then 0 else input * min deductibleUse totalUse / totalUse

/-- Never more than the input tax. -/
theorem deductible_le (input d t : Nat) : deductible input d t ≤ input := by
  unfold deductible
  split
  · exact Nat.zero_le _
  · rename_i h
    have : input * min d t ≤ input * t := Nat.mul_le_mul_left _ (Nat.min_le_right _ _)
    exact Nat.div_le_of_le_mul (by rw [Nat.mul_comm t]; exact this)

/-- Wholly deductible use deducts the whole input tax. -/
theorem deductible_full (input t : Nat) (h : 0 < t) : deductible input t t = input := by
  unfold deductible
  simp [Nat.ne_of_gt h, Nat.mul_div_cancel _ h]

/-- **Art. 30 Abs. 2.** «Wird eine solche Vorleistung zu einem überwiegenden Teil im Rahmen der
unternehmerischen Tätigkeit verwendet für Leistungen, die zum Vorsteuerabzug berechtigen, so kann
die Vorsteuer ungekürzt abgezogen und am Ende der Steuerperiode korrigiert werden». The deduction
first claimed. -/
def provisional (input deductibleUse totalUse : Nat) : CHF :=
  if totalUse < 2 * deductibleUse then input else deductible input deductibleUse totalUse

/-- The correction at the end of the tax period: what was deducted beyond the share of use. -/
def yearEndCorrection (input deductibleUse totalUse : Nat) : CHF :=
  provisional input deductibleUse totalUse - deductible input deductibleUse totalUse

/-- After the correction, the deduction is the share of use. -/
theorem corrected_is_share (input d t : Nat) :
    provisional input d t - yearEndCorrection input d t = deductible input d t := by
  unfold yearEndCorrection provisional
  have := deductible_le input d t
  split <;> omega

/-- Used 70 percent for taxable supplies: 10 000 francs are deducted at once and 3 000 francs are
returned at the end of the period. -/
example : provisional 10000 70 100 = 10000 ∧ yearEndCorrection 10000 70 100 = 3000 := by decide

/-- **Art. 65 MWSTV.** «Die Korrektur des Vorsteuerabzugs kann berechnet werden: a. nach dem
effektiven Verwendungszweck; b. anhand von Pauschalmethoden mit von der ESTV festgelegten
Pauschalen; c. gestützt auf eigene Berechnungen.» -/
inductive CorrectionMethod where
  | actualUse
  | flatRate
  | ownCalculation
  deriving Repr, DecidableEq

/-- **Art. 66 MWSTV.** «Die ESTV legt namentlich Pauschalen fest für: a. Tätigkeiten von Banken;
… d. die Gewährung von Krediten sowie für Zinseinnahmen und Einnahmen aus dem Handel mit
Wertpapieren». With a flat rate the ESTV sets, the deductible share is that rate (in basis points)
of the input tax. -/
def deductibleAt (method : CorrectionMethod) (input deductibleUse totalUse : Nat)
    (flatShare : BasisPoints) : CHF :=
  match method with
  | .flatRate => input * min flatShare 10000 / 10000
  | _ => deductible input deductibleUse totalUse

/-- A bank with 2 million francs of input tax: by actual use, 15 of 100 parts deductible gives
300 000 francs; with a flat share of 12 percent, 240 000 francs. -/
example : deductibleAt .actualUse 2000000 15 100 0 = 300000 ∧
    deductibleAt .flatRate 2000000 0 0 1200 = 240000 := by decide

/-! ## A bank (invented figures) -/

/-- A bank with 900 million francs of excluded turnover (interest, securities trading) and 120
million francs of taxable turnover (custody, portfolio management, safe deposit boxes) is liable,
whatever the share of excluded turnover. -/
example : (Undertaking.mk ⟨120000000, 0, 900000000⟩ true false false false).liable = true := by
  decide

/-- Every provision of the MWSTG cited in this module is in force. -/
theorem financial_provisions_in_force :
    SwissLaw.Gen.MWSTG.act.allInForce
      ([("21", "1"), ("22", "2/a"), ("25", "2"), ("30", "1"), ("30", "2"), ("45", "2/b"), ("45a", "")]
        ++ services.map (fun s => ("21", s.provision))) = true := by
  decide +kernel

/-- The provisions of the MWSTV cited are in force. -/
theorem mwstv_provisions_in_force :
    SwissLaw.Gen.MWSTV.act.allInForce
      [("65", "a"), ("65", "b"), ("65", "c"), ("66", "a"), ("66", "d")] = true := by
  decide +kernel

end SwissLaw.VAT.FinancialServices
