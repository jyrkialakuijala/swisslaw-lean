import SwissLaw.Money
import SwissLaw.LiqV.Ratios
import SwissLaw.LiqV.StableDeposits
import SwissLaw.Gen.Upcoming2027.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# Die LCR als Rechner ab 1. Januar 2027 — Anhang 2 und 3 LiqV, Art. 54–80 LiqV-FINMA

Sources: Liquiditätsverordnung (LiqV) vom 30. November 2012, SR 952.06, version
of 1 January 2027, Art. 16 and Anhänge 2 and 3; Verordnung der FINMA vom
24. Juni 2026 über die Liquidität der Banken und Wertpapierhäuser (LiqV-FINMA),
SR 952.061, in force from 1 January 2027 (`sources/upcoming/`).

`SwissLaw.LiqV.Ratios` takes the weighted outflows and inflows as inputs. This
module computes them. Each balance-sheet or off-balance-sheet line is assigned
an outflow class of Anhang 2 or an inflow class of Anhang 3 LiqV. The class
gives the rate, and the weighted lines add up to the flows of Art. 16. The
classification rules of the LiqV-FINMA come with it, for the cases where its
articles turn a description into a figure:
* small businesses (Art. 54);
* the non-operative share of deposits at banks of categories 4 and 5 (Art. 56
  Abs. 6);
* the look-through for deposits of other legal persons (Art. 60 Abs. 2);
* collateral valuation (Art. 68);
* facilities (Art. 69 and 71);
* market-based triggers (Art. 73 Abs. 4);
* the conditions and reductions of inflows (Art. 74, 76 and 80).

Not covered:
* the internal models (Art. 56 Abs. 3–5, Art. 66);
* the 31–90 day horizon of systemically important banks (Art. 23 LiqV, Anhänge
  6 and 7);
* the LCR per currency.
The lines that rest on a history of 24 months (Anhang 2 Ziff. 5.6, 9.1 and 9.2)
take that figure as their amount.
-/

namespace SwissLaw.LiqV.Lcr

open SwissLaw.LiqV

/-! ## Outflow classes and rates (Anhang 2 LiqV) -/

/-- Secured funding and collateral swaps maturing within 30 days whose
collateral does not cover short positions (Anhang 2 Ziff. 3). The secured
funding operations of Ziff. 3.2 and 3.4 are backed by category 2b assets or
non-HQLA (Ziff. 3.2) or by category 2b assets (Ziff. 3.4). Secured funding backed
by assets of category 1 or 2a has no line: Art. 15e LiqV unwinds it
(`securedTreatment`, `secured_unwound_or_covered`). -/
inductive Secured where
  /-- 3.1: with the SNB, not backed by category 1 or 2a; swaps of assets of
  the same category that are not unwound. -/
  | snbOrSameCategory
  /-- 3.2: with the own central government, multilateral development banks,
  or domestic public bodies with a risk weight of at most 20 %. -/
  | publicCounterparty
  /-- 3.3: swaps of 2b against 2a. -/
  | swap2bFor2a
  /-- 3.4: backed by 2b, with any other counterparty. -/
  | level2bOther
  /-- 3.5: swaps of 2b against category 1, or non-HQLA against 2b. -/
  | swap2bFor1OrNonHqlaFor2b
  /-- 3.6: swaps of non-HQLA against 2a. -/
  | swapNonHqlaFor2a
  /-- 3.7: all other secured funding backed by non-HQLA; swaps of non-HQLA
  against category 1. -/
  | nonHqla
  deriving DecidableEq, Repr

/-- Collateral swaps whose collateral covers short positions (Anhang 2 Ziff. 4). -/
inductive ShortSwap where
  /-- 4.1: same category. -/
  | sameCategory
  /-- 4.2: 2a against 1. -/
  | swap2aFor1
  /-- 4.3: 2b against 2a. -/
  | swap2bFor2a
  /-- 4.4: 2b against 1, or non-HQLA against 2b. -/
  | swap2bFor1OrNonHqlaFor2b
  /-- 4.5: non-HQLA against 2a. -/
  | swapNonHqlaFor2a
  /-- 4.6: non-HQLA against 1. -/
  | swapNonHqlaFor1
  deriving DecidableEq, Repr

/-- The counterparty of an undrawn committed facility (Anhang 2 Ziff. 8.1). -/
inductive FacilityParty where
  /-- 8.1.1: retail clients and small businesses. -/
  | retailOrSmall
  /-- 8.1.2: non-financial institutions, central governments, central banks,
  public bodies, multilateral development banks. -/
  | nonFinancial
  /-- 8.1.3: banks supervised by FINMA or under a foreign LCR regulation. -/
  | lcrBank
  /-- 8.1.4: all other financial institutions under Anhang 1. -/
  | otherFinancial
  /-- 8.1.5: the deposit insurer, as an irrevocable payment commitment. -/
  | depositInsurer
  /-- 8.1.6: all other legal persons and business clients. -/
  | otherLegal
  deriving DecidableEq, Repr

/-- The outflow classes of Anhang 2 LiqV (2027). -/
inductive Outflow where
  /-- 1.1.1 -/ | retailStable
  /-- 1.1.2 -/ | retailLessStable
  /-- 1.2 -/ | retailLarge
  /-- 2.1.1 -/ | smallStable
  /-- 2.1.2 -/ | smallLessStable
  /-- 2.2.1 -/ | operativeInsured
  /-- 2.2.2 -/ | operativeUninsured
  /-- 2.3 -/ | networkCentralInstitution
  /-- 2.4.1 -/ | nonFinancialInsured
  /-- 2.4.2 -/ | nonFinancialUninsured
  /-- 2.4.3 -/ | pensionFoundations
  /-- 2.5 -/ | financial
  /-- 2.6 -/ | unsecuredDebt
  /-- 2.7 -/ | centralBankReserves
  /-- 3 -/ | secured (k : Secured)
  /-- 4 -/ | shortSwap (k : ShortSwap)
  /-- 5.1 -/ | derivativesNet
  /-- 5.2 -/ | ratingTrigger
  /-- 5.3 -/ | excessCollateral
  /-- 5.4 -/ | collateralOwed
  /-- 5.5 -/ | collateralSubstitution
  /-- 5.6: the amount is the largest absolute net collateral flow within 30
  days over the last 24 months (or the internal model's figure). -/
  | marketValueChanges
  /-- 5.7 -/ | collateralValuation
  /-- 6 -/ | structuredFinancing
  /-- 7.1 -/ | abcpMaturing
  /-- 7.2 -/ | abcpOtherLoss
  /-- 7.3 -/ | abcpEmbeddedOptions
  /-- 8.1 -/ | facility (p : FacilityParty) (liquidity : Bool)
  /-- 8.2 -/ | facilityUnconditionallyRevocable
  /-- 9.1 and 9.2: trade finance, and guarantees and letters of credit
  unrelated to trade finance. `historical` is the 24-month average net outflow
  taken at 100 %; otherwise the amount is the outstanding nominal, at 5 %. -/
  | contingent (historical : Bool)
  /-- 9.3.1 -/ | jointVentures
  /-- 9.3.2 -/ | ownDebtBuyback
  /-- 9.3.3: the amount is the funding maturing after 30 days. -/
  | vehicleDebtBuyback
  /-- 9.3.4: the amount is the issue volume. -/
  | structuredProducts
  /-- 9.3.5: the amount is the issue volume. -/
  | stableValueFunds
  /-- 9.3.6 -/ | otherNonContractual
  /-- 10 -/ | dealerDebtBuyback
  /-- 11 -/ | clientShortsNonHqla
  /-- 12 -/ | bankShortsSecured
  /-- 13 -/ | otherContractual
  /-- 14.1: commitments to roll over loans to retail clients, small businesses,
  non-financial companies and other legal persons; rate in `rolloverOutflow`. -/
  | rolloverNonFinancial
  /-- 14.2 -/ | rolloverFinancial
  /-- 15: intragroup outflows (single entity only). -/
  | intragroup
  deriving DecidableEq, Repr

def securedRate : Secured → BasisPoints
  | .snbOrSameCategory => 0
  | .publicCounterparty => 2500
  | .swap2bFor2a => 3500
  | .level2bOther => 5000
  | .swap2bFor1OrNonHqlaFor2b => 5000
  | .swapNonHqlaFor2a => 8500
  | .nonHqla => 10000

def shortSwapRate : ShortSwap → BasisPoints
  | .sameCategory => 0
  | .swap2aFor1 => 1500
  | .swap2bFor2a => 3500
  | .swap2bFor1OrNonHqlaFor2b => 5000
  | .swapNonHqlaFor2a => 8500
  | .swapNonHqlaFor1 => 10000

/-- **Anhang 2 Ziff. 8.1 LiqV.** Kredit- and Liquiditätsfazilitäten differ only
towards non-financial institutions (10 and 30 %) and other financial institutions
(40 and 100 %). -/
def facilityRate : FacilityParty → Bool → BasisPoints
  | .retailOrSmall, _ => 500
  | .nonFinancial, false => 1000
  | .nonFinancial, true => 3000
  | .lcrBank, _ => 4000
  | .otherFinancial, false => 4000
  | .otherFinancial, true => 10000
  | .depositInsurer, _ => 1000
  | .otherLegal, _ => 10000

/-- **Art. 16 Abs. 3 LiqV (2027).** «Die Mittelabflüsse berechnen sich, indem
die Bilanz- und die Ausserbilanzpositionen entsprechend ihrer Abflusskategorie
mit den massgeblichen Abflussraten nach Anhang 2 gewichtet werden.»

The rates of Anhang 2, in basis points. Ziff. 14.1 is weighted by
`rolloverOutflow`, not by this table; it is given 100 % here. -/
def rate : Outflow → BasisPoints
  | .retailStable => 500
  | .retailLessStable => 1000
  | .retailLarge => 2000
  | .smallStable => 500
  | .smallLessStable => 1000
  | .operativeInsured => 500
  | .operativeUninsured => 2500
  | .networkCentralInstitution => 2500
  | .nonFinancialInsured => 2000
  | .nonFinancialUninsured => 4000
  | .pensionFoundations => 4000
  | .financial => 10000
  | .unsecuredDebt => 10000
  | .centralBankReserves => 10000
  | .secured k => securedRate k
  | .shortSwap k => shortSwapRate k
  | .derivativesNet => 10000
  | .ratingTrigger => 10000
  | .excessCollateral => 10000
  | .collateralOwed => 10000
  | .collateralSubstitution => 10000
  | .marketValueChanges => 10000
  | .collateralValuation => 2000
  | .structuredFinancing => 10000
  | .abcpMaturing => 10000
  | .abcpOtherLoss => 10000
  | .abcpEmbeddedOptions => 10000
  | .facility p l => facilityRate p l
  | .facilityUnconditionallyRevocable => 0
  | .contingent true => 10000
  | .contingent false => 500
  | .jointVentures => 0
  | .ownDebtBuyback => 0
  | .vehicleDebtBuyback => 2000
  | .structuredProducts => 500
  | .stableValueFunds => 500
  | .otherNonContractual => 0
  | .dealerDebtBuyback => 0
  | .clientShortsNonHqla => 5000
  | .bankShortsSecured => 0
  | .otherContractual => 10000
  | .rolloverNonFinancial => 10000
  | .rolloverFinancial => 10000
  | .intragroup => 10000

/-! ## Inflow classes and rates (Anhang 3 LiqV) -/

/-- The inflow classes of Anhang 3 LiqV (2027). -/
inductive Inflow where
  /-- 1.1: swaps of the same category, not unwound. -/ | swapSameCategory
  /-- 1.2: swaps of 2a against 2b. -/ | swap2aFor2b
  /-- 1.3: secured by 2b; swaps of 1 against 2b or 2b against non-HQLA. -/ | level2b
  /-- 1.4: margin loans secured by non-HQLA. -/ | marginLoans
  /-- 1.5: swaps of 2a against non-HQLA. -/ | swap2aForNonHqla
  /-- 1.6: all other secured by non-HQLA; swaps of 1 against non-HQLA. -/ | nonHqla
  /-- 2: collateral covers short positions. -/ | shortCover
  /-- 3: facilities granted to the reporting bank. -/ | facilitiesReceived
  /-- 4: operative deposits at other financial institutions. -/ | operativeDeposits
  /-- 5.1: claims on retail clients and small businesses. -/ | retailClaims
  /-- 5.2: claims on non-financial institutions and other legal persons. -/ | nonFinancialClaims
  /-- 5.3: claims on financial institutions and central banks. -/ | financialClaims
  /-- 6.1 -/ | derivativesNet
  /-- 6.2: maturing securities that are not HQLA. -/ | securities
  /-- 6.3 -/ | otherContractual
  /-- 7: intragroup inflows (single entity only). -/ | intragroup
  deriving DecidableEq, Repr

/-- **Art. 16 Abs. 5 LiqV (2027).** «Die Mittelzuflüsse berechnen sich, indem
die Bilanzpositionen entsprechend ihrer Zuflusskategorie mit den massgeblichen
Zuflussraten nach Anhang 3 gewichtet werden.» -/
def inflowRate : Inflow → BasisPoints
  | .swapSameCategory => 0
  | .swap2aFor2b => 3500
  | .level2b => 5000
  | .marginLoans => 5000
  | .swap2aForNonHqla => 8500
  | .nonHqla => 10000
  | .shortCover => 0
  | .facilitiesReceived => 0
  | .operativeDeposits => 0
  | .retailClaims => 5000
  | .nonFinancialClaims => 5000
  | .financialClaims => 10000
  | .derivativesNet => 10000
  | .securities => 10000
  | .otherContractual => 10000
  | .intragroup => 10000

/-! ## A position in several classes (Art. 16 Abs. 4 and 6 LiqV) -/

/-- The candidate with the largest `f`, the first one on ties. -/
def highestBy {α : Type} (f : α → Nat) : α → List α → α
  | a, [] => a
  | a, b :: bs => highestBy f (if f a < f b then b else a) bs

theorem highestBy_spec {α : Type} (f : α → Nat) (a : α) (l : List α) :
    f a ≤ f (highestBy f a l) ∧ ∀ b ∈ l, f b ≤ f (highestBy f a l) := by
  induction l generalizing a with
  | nil => simp [highestBy]
  | cons b bs ih =>
    have h := ih (if f a < f b then b else a)
    have h1 : f a ≤ f (if f a < f b then b else a) := by split <;> omega
    have h2 : f b ≤ f (if f a < f b then b else a) := by split <;> omega
    simp only [highestBy]
    refine ⟨Nat.le_trans h1 h.1, fun c hc => ?_⟩
    rcases List.mem_cons.mp hc with rfl | hc
    · exact Nat.le_trans h2 h.1
    · exact h.2 c hc

theorem highestBy_mem {α : Type} (f : α → Nat) (a : α) (l : List α) :
    highestBy f a l ∈ a :: l := by
  induction l generalizing a with
  | nil => simp [highestBy]
  | cons b bs ih =>
    simp only [highestBy]
    have h := ih (if f a < f b then b else a)
    rcases List.mem_cons.mp h with h | h
    · rw [h]; split <;> simp
    · exact List.mem_cons_of_mem _ (List.mem_cons_of_mem _ h)

/-- The value `highestBy` reaches does not depend on the order of the candidates: listed in any
order, the candidates give the same largest `f`. (On a tie the candidate itself may differ.) -/
theorem highestBy_perm {α : Type} (f : α → Nat) (a b : α) (l m : List α)
    (hp : List.Perm (a :: l) (b :: m)) : f (highestBy f a l) = f (highestBy f b m) := by
  have ha := highestBy_spec f a l
  have hb := highestBy_spec f b m
  have all_a : ∀ x ∈ a :: l, f x ≤ f (highestBy f a l) := fun x hx => by
    rcases List.mem_cons.mp hx with rfl | hx
    · exact ha.1
    · exact ha.2 x hx
  have all_b : ∀ x ∈ b :: m, f x ≤ f (highestBy f b m) := fun x hx => by
    rcases List.mem_cons.mp hx with rfl | hx
    · exact hb.1
    · exact hb.2 x hx
  have m1 := hp.mem_iff.mp (highestBy_mem f a l)
  have m2 := hp.mem_iff.mpr (highestBy_mem f b m)
  exact Nat.le_antisymm (all_b _ m1) (all_a _ m2)

/-- **Art. 16 Abs. 4 LiqV.** «Kann eine Position mehreren Abflusskategorien
zugeordnet werden, so ist diejenige mit der höchsten Abflussrate massgebend.» -/
def outflowClass (first : Outflow) (others : List Outflow) : Outflow :=
  highestBy rate first others

/-- **Art. 16 Abs. 6 LiqV.** «Kann eine Position mehreren Zuflusskategorien
zugeordnet werden, so ist diejenige mit der tiefsten Zuflussrate massgeblich.»
The lowest rate is the highest of `10000 - rate`, all rates being at most 100 %. -/
def inflowClass (first : Inflow) (others : List Inflow) : Inflow :=
  highestBy (fun c => 10000 - inflowRate c) first others

/-- The class chosen has a rate at least that of every candidate. -/
theorem outflowClass_highest (c : Outflow) (cs : List Outflow) :
    ∀ d ∈ c :: cs, rate d ≤ rate (outflowClass c cs) := by
  intro d hd
  have h := highestBy_spec rate c cs
  rcases List.mem_cons.mp hd with rfl | hd
  · exact h.1
  · exact h.2 d hd

theorem inflowRate_le (c : Inflow) : inflowRate c ≤ 10000 := by cases c <;> decide

theorem rate_le (c : Outflow) : rate c ≤ 10000 := by
  cases c with
  | secured k => cases k <;> decide
  | shortSwap k => cases k <;> decide
  | facility p l => cases p <;> cases l <;> decide
  | contingent h => cases h <;> decide
  | _ => decide

/-- **The order of the candidates does not matter** (Abs. 4): the outflow rate of a position in
several classes is the same whichever order the classes are listed in. On a tie of rates the
class named may differ, but not the rate, which is all the LCR uses. -/
theorem outflowClass_rate_perm (c d : Outflow) (cs ds : List Outflow)
    (hp : List.Perm (c :: cs) (d :: ds)) : rate (outflowClass c cs) = rate (outflowClass d ds) :=
  highestBy_perm rate c d cs ds hp

/-- The same for inflows (Abs. 6): the lowest inflow rate does not depend on the order. -/
theorem inflowClass_rate_perm (c d : Inflow) (cs ds : List Inflow)
    (hp : List.Perm (c :: cs) (d :: ds)) : inflowRate (inflowClass c cs) = inflowRate (inflowClass d ds) := by
  have h := highestBy_perm (fun c => 10000 - inflowRate c) c d cs ds hp
  have h1 := inflowRate_le (inflowClass c cs)
  have h2 := inflowRate_le (inflowClass d ds)
  simp only [inflowClass] at *
  omega

/-- The class chosen has a rate at most that of every candidate. -/
theorem inflowClass_lowest (c : Inflow) (cs : List Inflow) :
    ∀ d ∈ c :: cs, inflowRate (inflowClass c cs) ≤ inflowRate d := by
  intro d hd
  have h := highestBy_spec (fun c => 10000 - inflowRate c) c cs
  have hx := inflowRate_le (inflowClass c cs)
  have hd' := inflowRate_le d
  rcases List.mem_cons.mp hd with rfl | hd
  · have := h.1; simp only [inflowClass] at hx ⊢; omega
  · have := h.2 d hd; simp only [inflowClass] at hx ⊢; omega

/-! ## Classification by the LiqV-FINMA -/

/-- **Art. 54 Abs. 1 LiqV-FINMA.** «Als Kleinunternehmen nach Anhang 2 Ziffer
2.1 LiqV gelten juristische Personen oder Personengesellschaften schweizerischen
oder ausländischen Rechts des Nicht-Finanzsektors: a. mit einem Kreditvolumen,
gegebenenfalls auf konsolidierter Ebene, von weniger als 1,5 Millionen Franken;
und b. mit einer Gesamthöhe der Einlagen, gegebenenfalls auf konsolidierter
Ebene, von weniger als 1,5 Millionen Franken.» -/
def isSmallBusiness (nonFinancialSector : Bool) (credit deposits : CHF) : Bool :=
  nonFinancialSector && decide (credit < 1500000) && decide (deposits < 1500000)

/-- Retail deposits of one client, by Anhang 2 Ziff. 1 and Art. 50 LiqV-FINMA.

* Up to 1,5 million francs, and deposits from vested-benefits accounts and
  tied pillar 3a «unabhängig von ihrer Höhe» (Anhang 2 Ziff. 1.1), the whole
  deposit is stable or less stable.
* Above 1,5 million francs, Art. 50 LiqV-FINMA splits the deposit
  (`StableDeposits.split`). The first 100 000 francs count as stable only if
  the deposit meets the conditions of stability and the cap of Art. 46 still
  has room.

`stable` is `StableDeposits.Deposit.stable` of the client's deposit. -/
def retailLines (stable withinCap pillar : Bool) (d : CHF) : List (Outflow × CHF) :=
  if pillar || decide (d ≤ 1500000) then
    [(if stable then .retailStable else .retailLessStable, d)]
  else
    let s := StableDeposits.split (stable && withinCap) d
    [(.retailStable, s.1), (.retailLessStable, s.2.1), (.retailLarge, s.2.2)]

/-- The counterparties of Art. 56 Abs. 6 LiqV-FINMA. -/
inductive OperativeParty where
  /-- Bst. a: non-financial institutions, central governments, central banks,
  public bodies, multilateral development banks, and the deposits assigned to
  them under Art. 60 Abs. 2. -/
  | nonFinancial
  /-- Bst. b: financial institutions that are not banks, and all other legal
  persons and business clients. -/
  | nonBankFinancialOrOther
  /-- Bst. c: financial institutions providing the services of Anhang 1a Ziff. 2
  LiqV; `bothOperative` if both banks agreed under Abs. 2 that the deposits are
  operative. -/
  | serviceProvider (bothOperative : Bool)
  deriving DecidableEq, Repr

/-- **Art. 56 Abs. 6 LiqV-FINMA.** «Banken der Kategorien 4 und 5 nach Anhang
3 BankV müssen, je nach Gegenpartei, folgende Anteile der Einlagen als
nicht-operativ erfassen: a. 80 Prozent der Einlagen bei Nicht-Finanzinstituten
…; b. 90 Prozent der Einlagen bei Finanzinstituten, die Nicht-Banken sind, und
der Einlagen bei allen anderen juristischen Personen und Geschäftskunden; c. 100
Prozent der Einlagen bei Finanzinstituten, die Dienstleistungen nach Anhang 1a
Ziffer 2 LiqV erbringen, ausgenommen die Einlagen, bei denen nach Absatz 2
vertraglich vereinbart wurde, dass diese beidseitig als operativ gelten.»

Reading adopted [LiqV-FINMA Art. 56 Abs. 6 Bst. c]: the excepted deposits of Bst. c are operative in full, as
Abs. 2 says («gelten als operativ»). -/
def nonOperativeShare : OperativeParty → BasisPoints
  | .nonFinancial => 8000
  | .nonBankFinancialOrOther => 9000
  | .serviceProvider false => 10000
  | .serviceProvider true => 0

theorem rateOfCeil_le_self (r a : Nat) (h : r ≤ 10000) : rateOfCeil r a ≤ a := by
  unfold rateOfCeil
  have hm : r * a ≤ 10000 * a := Nat.mul_le_mul_right a h
  have : (r * a + 9999) / 10000 < a + 1 := by
    rw [Nat.div_lt_iff_lt_mul (by decide)]
    generalize r * a = t at hm
    omega
  omega

/-- The deposits of such a counterparty at a bank of category 4 or 5: the
operative and the non-operative part. The non-operative part is rounded up to
the franc. -/
def operativeSplit (p : OperativeParty) (amount : CHF) : CHF × CHF :=
  let non := rateOfCeil (nonOperativeShare p) amount
  (amount - non, non)

theorem operativeSplit_total (p : OperativeParty) (amount : CHF) :
    (operativeSplit p amount).1 + (operativeSplit p amount).2 = amount := by
  have : nonOperativeShare p ≤ 10000 := by
    cases p with
    | serviceProvider b => cases b <;> decide
    | _ => decide
  have h := rateOfCeil_le_self _ amount this
  simp only [operativeSplit]
  omega

/-- What Art. 60 Abs. 2 LiqV-FINMA asks of a legal person whose deposits are to
be treated as those of a non-financial institution. -/
structure LegalPerson where
  /-- Bst. a: one individualisable natural person, or several related natural
  persons, are the beneficial owners. -/
  individualOwners : Bool
  /-- Bst. b: the beneficial owner owns the deposit. -/
  ownerOfDeposit : Bool
  /-- Bst. c Ziff. 1: its purpose is collective investment. -/
  collectiveInvestment : Bool
  /-- Bst. c Ziff. 2: a special-purpose vehicle of a bank. -/
  bankVehicle : Bool
  /-- Bst. c Ziff. 3: a company affiliated with a bank. -/
  bankAffiliate : Bool
  deriving Repr

/-- **Art. 60 Abs. 2 LiqV-FINMA.** «Die Einlagen können als Einlagen von
Nicht-Finanzinstituten nach Anhang 2 Ziffern 2.4.1 oder 2.4.2 LiqV erfasst
werden, wenn: a. eine genau individualisierbare natürliche Person oder mehrere
in verwandtschaftlicher Beziehung zueinanderstehende natürliche Personen
wirtschaftlich berechtigt sind; b. die wirtschaftlich berechtigte Person
Eigentümerin der Einlage ist; c. die juristische Person: 1. nicht den Zweck der
kollektiven Kapitalanlage hat, 2. keine Zweckgesellschaft einer Bank ist, und 3.
keine mit einer Bank verbundene Gesellschaft ist.» Otherwise they fall in
Anhang 2 Ziff. 2.5 (Abs. 1). `insured` is whether all the deposits are fully
covered by the deposit insurance (Ziff. 2.4.1 or 2.4.2). -/
def otherLegalClass (lp : LegalPerson) (insured : Bool) : Outflow :=
  if lp.individualOwners && lp.ownerOfDeposit && !lp.collectiveInvestment && !lp.bankVehicle &&
      !lp.bankAffiliate then
    if insured then .nonFinancialInsured else .nonFinancialUninsured
  else .financial

/-- **Art. 68 Abs. 1 and 2 Bst. a LiqV-FINMA.** «so müssen 20 Prozent des Werts
der gestellten Sicherheiten abzüglich der erhaltenen Sicherheiten auf
Gegenparteibasis als Abfluss erfasst werden» and «Die erhaltenen Sicherheiten
dürfen nur dann abgezogen werden, wenn sie keinen Einschränkungen in Bezug auf
die Weiterverwendung unterliegen.» The amount of the line of class 5.7, per
counterparty; `posted` after the haircuts of Abs. 2 Bst. b. -/
def collateralValuationAmount (posted receivedUnrestricted : CHF) : CHF :=
  posted - receivedUnrestricted

/-- **Art. 69 Abs. 2 LiqV-FINMA.** «Der nicht beanspruchte Teil von Kredit- und
Liquiditätsfazilitäten kann abzüglich der um Wertabschläge korrigierten HQLA
berechnet werden, die von der Gegenpartei bereits als Sicherheiten für die
Kredit- oder Liquiditätsfazilität gestellt wurden …» -/
def facilityAmount (undrawn hqlaAfterHaircuts : CHF) : CHF := undrawn - hqlaAfterHaircuts

/-- **Art. 71 Abs. 2 LiqV-FINMA.** «Bei einer Anschlussfinanzierungsfazilität
ist nur derjenige Betrag als Liquiditätsfazilität anzusetzen, welcher der Höhe
der ausstehenden Schuldtitel der Kundin oder des Kunden entspricht, die
innerhalb der nächsten 30 Kalendertage fällig werden, und der durch die
Anschlussfinanzierungsfazilität gedeckt ist.» -/
def backupLiquidityAmount (undrawn maturingCovered : CHF) : CHF := min undrawn maturingCovered

/-- **Art. 71 Abs. 3 LiqV-FINMA.** «Jede Fazilität an Hedge Funds,
Geldmarktfonds und Zweckgesellschaften ist ungeachtet der Absätze 1 und 2 und
von Artikel 70 Absätze 1 und 3 vollständig als Liquiditätsfazilität zu
erfassen.» -/
def isLiquidityFacility (fundOrVehicle backup : Bool) : Bool := fundOrVehicle || backup

/-- **Art. 73 Abs. 4 LiqV-FINMA.** «Tritt der marktbasierte Auslöser mit einer
Wahrscheinlichkeit von weniger als 1 Prozent ein, so muss kein Mittelabfluss
erfasst werden. Ansonsten gilt die Abflussrate für ‹sonstige vertragliche
Mittelabflüsse›.» The probability in basis points. -/
def marketTriggerClass (probability : BasisPoints) : Option Outflow :=
  if probability < 100 then none else some .otherContractual

/-- **Art. 74 Abs. 1 LiqV-FINMA.** A contractual inflow may be counted «wenn: a.
im Zusammenhang mit ihr weder ein Zahlungsverzug noch eine Wertberichtigung
besteht; b. für sie innerhalb der nächsten 30 Kalendertage weder ein
Zahlungsausfall noch eine Wertberichtigung für Ausfallrisiken auf gefährdeten
Forderungen nach Artikel 24 RelV-FINMA zu erwarten ist; und c. es sich nicht um
einen an eine Nebenbedingung geknüpften Mittelzufluss handelt.»

**Art. 80 LiqV-FINMA.** «Mittelzuflüsse aus Krediten ohne bestimmte Fälligkeit
dürfen nicht erfasst werden.» (Their minimum repayments, interest and fees due
in 30 days may be, as a separate line.) -/
def inflowEligible (arrearsOrProvision defaultExpected conditional noFixedMaturity : Bool) :
    Bool :=
  !arrearsOrProvision && !defaultExpected && !conditional && !noFixedMaturity

/-- **Art. 76 LiqV-FINMA.** «Besteht für ein Kreditportfolio eine
Wertberichtigung für Ausfallrisiken auf nicht gefährdeten Forderungen in Höhe
von X Prozent, so dürfen von den innerhalb der nächsten 30 Kalendertage
vertraglich fälligen Zuflüssen aus diesem Kreditportfolio lediglich 100 minus X
Prozent als Zufluss erfasst werden.» Rounded down to the franc. -/
def afterProvision (inflow : CHF) (provision : BasisPoints) : CHF :=
  inflow * (10000 - provision) / 10000

theorem afterProvision_le (inflow : CHF) (x : BasisPoints) : afterProvision inflow x ≤ inflow := by
  unfold afterProvision
  apply Nat.div_le_of_le_mul
  have : inflow * (10000 - x) ≤ inflow * 10000 := Nat.mul_le_mul_left _ (Nat.sub_le _ _)
  rw [Nat.mul_comm 10000]; exact this

/-! ## The calculator (Art. 16 LiqV) -/

/-- A line of the report: its class and its amount before weighting. -/
structure Line (κ : Type) where
  cls : κ
  amount : CHF
  deriving Repr

def sumBy {α : Type} (f : α → Nat) : List α → Nat
  | [] => 0
  | x :: xs => f x + sumBy f xs

/-- A weighted outflow, rounded up to the franc. -/
def weightedOutflow (l : Line Outflow) : CHF := rateOfCeil (rate l.cls) l.amount

/-- Anhang 2 Ziff. 8.1.4 and 5.7 applied to a million francs: a liquidity facility to another
financial institution at 100 %, a credit facility to it at 40 %, valuation changes of collateral
at 20 %. -/
example : weightedOutflow ⟨.facility .otherFinancial true, 1000000⟩ = 1000000 ∧
    weightedOutflow ⟨.facility .otherFinancial false, 1000000⟩ = 400000 ∧
    weightedOutflow ⟨.collateralValuation, 1000000⟩ = 200000 := by decide

/-- A weighted inflow, rounded down to the franc. -/
def weightedInflow (l : Line Inflow) : CHF := l.amount * inflowRate l.cls / 10000

/-- **Anhang 2 Ziff. 14.1 LiqV.** «100 Prozent, wenn die Differenz zwischen den
Abflüssen nach 14.1 und der Hälfte der Zuflüsse gemäss Anhang 3, Ziffer 5.1 und
5.2. positiv ist. 0 Prozent, wenn die Differenz zwischen den Abflüssen nach 14.1
und der Hälfte der Zuflüsse gemäss Anhang 3, Ziffer 5.1 und 5.2. negativ ist.»

Reading adopted [LiqV Anhang 2 Ziff. 14.1]: the rate applies to the commitments of Ziff. 14.1, so that
they count in full when they exceed half the contractual inflows of Anhang 3
Ziff. 5.1 and 5.2. A difference of exactly zero is not positive and gives 0 %.
The Basel standard counts only the difference; `rolloverOutflow_ge_difference`
shows that this reading is never lower, and `rollover_gap` that past the threshold
it is higher by exactly half the inflows. The French and Italian texts say the
same. Only the Italian names the contractual inflows; in German and French the
«Zuflüsse» could be the weighted ones of Art. 16 Abs. 5, which would put the
threshold at a quarter of the contractual amount. Reading adopted [LiqV Anhang 2 Ziff. 14.1]: the
contractual amount, as in Basel para. 133. Half of it is also the weighted
amount of Ziff. 5.1 and 5.2, both rates being 50 %. -/
def rolloverOutflow (commitments contractualInflows : CHF) : CHF :=
  if contractualInflows / 2 < commitments then commitments else 0

theorem rolloverOutflow_ge_difference (c i : CHF) :
    c - i / 2 ≤ rolloverOutflow c i := by
  unfold rolloverOutflow; split <;> omega

/-- The Basel reading of Ziff. 14.1 (LCR standard of January 2013, para. 133): only the excess
of the commitments over half the contractual inflows counts, at 100 %. -/
def rolloverOutflowDifference (commitments contractualInflows : CHF) : CHF :=
  commitments - contractualInflows / 2

/-- The two readings agree exactly when the commitments do not exceed half the
inflows (both give 0) or there are no inflows to halve. -/
theorem rollover_readings_agree (c i : CHF) :
    rolloverOutflow c i = rolloverOutflowDifference c i ↔ c ≤ i / 2 ∨ i / 2 = 0 := by
  unfold rolloverOutflow rolloverOutflowDifference; split <;> omega

/-- The cliff of the literal reading: one franc of commitments above half the
inflows brings the whole commitment in, where the Basel reading counts one franc. -/
theorem rollover_cliff (i : CHF) :
    rolloverOutflow (i / 2 + 1) i = i / 2 + 1 ∧
    rolloverOutflowDifference (i / 2 + 1) i = 1 ∧
    rolloverOutflow (i / 2) i = 0 := by
  unfold rolloverOutflow rolloverOutflowDifference; refine ⟨?_, ?_, ?_⟩ <;> (try split) <;> omega

/-- The two readings differ by exactly half the inflows once the threshold is
passed: the gap does not shrink as the commitments grow. -/
theorem rollover_gap (c i : CHF) (h : i / 2 < c) :
    rolloverOutflow c i - rolloverOutflowDifference c i = i / 2 := by
  unfold rolloverOutflow rolloverOutflowDifference; split <;> omega

/-- The text names 100 % for a positive and 0 % for a negative difference; a
difference of exactly zero gets neither. Both readings give 0 there. -/
theorem rollover_zero_difference (i : CHF) :
    rolloverOutflow (i / 2) i = 0 ∧ rolloverOutflowDifference (i / 2) i = 0 := by
  unfold rolloverOutflow rolloverOutflowDifference; constructor <;> (try split) <;> omega

/-- What a bank reports for the LCR. `consolidated` excludes the intragroup lines
of Anhang 2 Ziff. 15 and Anhang 3 Ziff. 7 («nur für Einzelinstitut»). -/
structure Report where
  consolidated : Bool
  hqla : HqlaStock
  outflows : List (Line Outflow)
  inflows : List (Line Inflow)
  deriving Repr

def Report.outLines (r : Report) : List (Line Outflow) :=
  r.outflows.filter fun l => !(r.consolidated && l.cls == .intragroup)

def Report.inLines (r : Report) : List (Line Inflow) :=
  r.inflows.filter fun l => !(r.consolidated && l.cls == .intragroup)

/-- The commitments of Anhang 2 Ziff. 14.1. -/
def Report.rolloverCommitments (r : Report) : CHF :=
  sumBy Line.amount (r.outLines.filter fun l => l.cls == .rolloverNonFinancial)

/-- The contractual inflows of Anhang 3 Ziff. 5.1 and 5.2, before weighting. -/
def Report.counterpartyInflows (r : Report) : CHF :=
  sumBy Line.amount
    (r.inLines.filter fun l => l.cls == .retailClaims || l.cls == .nonFinancialClaims)

/-- **Art. 16 Abs. 3 LiqV.** The total outflows. -/
def Report.totalOutflows (r : Report) : CHF :=
  sumBy weightedOutflow (r.outLines.filter fun l => l.cls != .rolloverNonFinancial) +
    rolloverOutflow r.rolloverCommitments r.counterpartyInflows

/-- **Art. 16 Abs. 5 LiqV.** The total inflows, before the cap of Abs. 2. -/
def Report.totalInflows (r : Report) : CHF := sumBy weightedInflow r.inLines

def Report.flows (r : Report) : Flows := ⟨r.totalOutflows, r.totalInflows⟩

/-- The net outflow of Art. 16 Abs. 1 and 2, with the cap on inflows. -/
def Report.netOutflow (r : Report) : CHF := LiqV.netOutflow r.flows

/-- **Art. 14 Abs. 1 LiqV**: the LCR is met. -/
def Report.meets (r : Report) : Prop := meetsLcr r.hqla r.flows

instance (r : Report) : Decidable r.meets := by unfold Report.meets; infer_instance

/-- The LCR in percent, rounded down; `none` if there is no net outflow. -/
def Report.ratioPercent (r : Report) : Option Nat :=
  if r.netOutflow = 0 then none else some (100 * eligibleHqla r.hqla / r.netOutflow)

/-! ## Properties -/

theorem sumBy_le {α : Type} (f g : α → Nat) (h : ∀ x, f x ≤ g x) :
    ∀ l : List α, sumBy f l ≤ sumBy g l
  | [] => Nat.le_refl 0
  | x :: xs => Nat.add_le_add (h x) (sumBy_le f g h xs)

/-- No weighted line exceeds its amount. -/
theorem weightedOutflow_le (l : Line Outflow) : weightedOutflow l ≤ l.amount :=
  rateOfCeil_le_self _ _ (rate_le l.cls)

theorem weightedInflow_le (l : Line Inflow) : weightedInflow l ≤ l.amount := by
  unfold weightedInflow
  apply Nat.div_le_of_le_mul
  rw [Nat.mul_comm 10000]
  exact Nat.mul_le_mul_left _ (inflowRate_le l.cls)

/-- The net outflow is at least a quarter of the outflows, whatever the inflows
(Art. 16 Abs. 2). -/
theorem report_netOutflow_ge_quarter (r : Report) : r.totalOutflows / 4 ≤ r.netOutflow :=
  netOutflow_ge_quarter r.flows

/-- Retail lines keep the whole deposit. -/
theorem retailLines_total (stable withinCap pillar : Bool) (d : CHF) :
    sumBy Prod.snd (retailLines stable withinCap pillar d) = d := by
  unfold retailLines
  split
  · simp [sumBy]
  · have := StableDeposits.split_total (stable && withinCap) d
    simp only [sumBy]; omega

/-- A legal person whose deposits fail one condition of Art. 60 Abs. 2 is in
Ziff. 2.5, at 100 %. -/
theorem otherLegal_affiliate (lp : LegalPerson) (ins : Bool) (h : lp.bankAffiliate = true) :
    rate (otherLegalClass lp ins) = 10000 := by
  simp [otherLegalClass, h, rate]

/-! ## Examples (invented figures) -/

-- A small business with 1,2 million of loans and 1,4 million of deposits.
#guard isSmallBusiness true 1200000 1400000
#guard !isSmallBusiness true 1200000 1500000

-- 2 million of a stable client: 100 000 stable, 1,4 million less stable, 500 000
-- large-volume.
#guard (retailLines true true false 2000000).map Prod.snd == [100000, 1400000, 500000]
#guard retailLines true true true 2000000 == [(.retailStable, 2000000)]

-- 1 million of corporate deposits at a category-4 bank: 800 000 non-operative.
#guard operativeSplit .nonFinancial 1000000 == (200000, 800000)

-- A retail deposit that could also be a structured product (2.6) is at 100 %.
#guard outflowClass .retailStable [.unsecuredDebt, .retailLarge] == .unsecuredDebt
-- A margin loan that also qualifies as a 2b-secured transaction: 50 % either way;
-- a claim on a bank that is also a derivative inflow: 100 %. Lowest wins.
#guard inflowClass .financialClaims [.retailClaims] == .retailClaims

#guard marketTriggerClass 50 == none
#guard marketTriggerClass 100 == some .otherContractual
#guard afterProvision 1000000 200 == 980000

/-- A small bank, single entity. -/
def exampleBank : Report where
  consolidated := false
  hqla := ⟨900000000, 100000000, 0⟩
  outflows :=
    [⟨.retailStable, 2000000000⟩, ⟨.retailLessStable, 1500000000⟩, ⟨.retailLarge, 800000000⟩,
     ⟨.operativeUninsured, 400000000⟩, ⟨.nonFinancialUninsured, 600000000⟩,
     ⟨.financial, 150000000⟩, ⟨.facility .nonFinancial false, 500000000⟩,
     ⟨.rolloverNonFinancial, 200000000⟩, ⟨.intragroup, 50000000⟩]
  inflows :=
    [⟨.retailClaims, 200000000⟩, ⟨.nonFinancialClaims, 100000000⟩,
     ⟨.financialClaims, 80000000⟩]

-- Outflows: 100 + 150 + 160 + 100 + 240 + 150 + 50 + 50 = 1000 million, plus
-- the rollover commitments of 200 million, which exceed half of the 300 million
-- of claims: 1200 million. Inflows: 100 + 50 + 80 = 230 million. The net outflow
-- is 970 million; HQLA 900 + 85 = 985 million, an LCR of 101 %.
#guard exampleBank.totalOutflows == 1200000000
#guard exampleBank.totalInflows == 230000000
#guard exampleBank.netOutflow == 970000000
#guard decide exampleBank.meets
#guard exampleBank.ratioPercent == some 101
-- With commitments of 150 million, no more than half the claims, they count 0.
#guard ({ exampleBank with outflows := exampleBank.outflows.map fun (l : Line Outflow) =>
    if l.cls == Outflow.rolloverNonFinancial then { l with amount := 150000000 } else l }).totalOutflows ==
  1000000000

-- On a consolidated basis the intragroup line drops out.
#guard ({ exampleBank with consolidated := true }).totalOutflows == 1150000000

/-- Every provision formalized here is in force in the generated structures of
the LiqV and the LiqV-FINMA of 1 January 2027. -/
theorem lcr_provisions_in_force :
    Gen.Upcoming2027.LiqV.act.allInForce
      [("16", "1"), ("16", "2"), ("16", "3"), ("16", "4"), ("16", "5"), ("16", "6")] = true ∧
    Gen.Upcoming2027.LiqV_FINMA.act.allInForce
      [("54", "1/a"), ("54", "1/b"), ("56", "6/a"), ("56", "6/b"), ("56", "6/c"),
       ("60", "1"), ("60", "2/a"), ("60", "2/b"), ("60", "2/c/1"), ("60", "2/c/2"),
       ("60", "2/c/3"), ("68", "1"), ("68", "2/a"), ("68", "2/b"), ("69", "2"), ("71", "2"),
       ("71", "3"), ("73", "4"), ("74", "1/a"), ("74", "1/b"), ("74", "1/c"), ("76", ""),
       ("80", "")] = true := by
  constructor <;> decide +kernel

/-- The points of Anhänge 2 and 3 LiqV cited in this module are in the text of 2027. -/
theorem lcr_annex_points :
    Gen.Upcoming2027.LiqV.act.allInForce
      [("Anhang 2", "2.5"), ("Anhang 2", "5.6"), ("Anhang 2", "8.1"), ("Anhang 2", "14.1"),
       ("Anhang 2", "15"), ("Anhang 3", "5.1")] = true := by
  decide +kernel

/-! ## Secured funding: unwound, or a line of Anhang 2 Ziff. 3 (ROADMAP 122)

Anhang 2 Ziff. 3 has lines for secured funding backed by category 2b assets or non-HQLA,
none for funding backed by category 1 or 2a assets. That is no gap. Art. 15e Abs. 1 LiqV:
«Besicherte Finanzierungsgeschäfte werden glattgestellt, wenn sie den Austausch von HQLA
beinhalten und innert 30 Kalendertagen fällig werden». Abs. 4: «Nicht glattgestellt wird der
Austausch von Aktiva der Kategorie 2b». Art. 16 Abs. 7: «Für Positionen, die nach Artikel 15e
glattzustellen sind, werden keine Mittelzu- oder -abflüsse berücksichtigt».

The lines below transcribe the conditions of Ziff. 3.1, 3.2, 3.4 and 3.7 for secured funding
(the swaps of 3.3, 3.5 and 3.6 are not funding). Every transaction is unwound or meets a line.
Two lines meet in one case: 3.4 covers funding backed by 2b «die nicht mit der eigenen
Zentralregierung, multilateralen Entwicklungsbanken oder inländischen, öffentlich-rechtlichen
Körperschaften mit einem Risikogewicht von höchstens 20 Prozent als Gegenpartei abgeschlossen
wurden», which does not exclude the SNB, so funding from the SNB backed by 2b meets 3.1 (0 %)
and 3.4 (50 %). The LiqV settles that itself, Art. 16 Abs. 4: «Kann eine Position mehreren
Abflusskategorien zugeordnet werden, so ist diejenige mit der höchsten Abflussrate
massgebend»: 50 %. LiqV-FINMA Anhang 1 (Art. 30 Abs. 3, from 2027) gives «Transaktionen, die mit
der SNB oder einer anderen Zentralbank durchgeführt wurden» 0 % for 2b and non-HQLA collateral,
as the Basel standard does (LCR 40.84). For three cases the two ordinances disagree
(`secured_levels_disagree`). -/

/-- The counterparty of a secured funding transaction. -/
inductive FundingParty where
  | snb
  /-- A central bank other than the SNB: «einer anderen Zentralbank» (LiqV-FINMA Anhang 1). -/
  | otherCentralBank
  /-- The own central government, a multilateral development bank, or a domestic public
  body with a risk weight of at most 20 % (Ziff. 3.2). -/
  | publicBody
  | other
  deriving DecidableEq, Repr

/-- The collateral: HQLA of category 1, 2a or 2b (Art. 15a, 15b LiqV), or non-HQLA. -/
inductive Collateral where
  | cat1 | cat2a | cat2b | nonHqla
  deriving DecidableEq, Repr

/-- Art. 15e Abs. 1 and 4: unwound when HQLA other than category 2b are exchanged. -/
def unwound : Collateral → Bool
  | .cat1 | .cat2a => true
  | _ => false

/-- Ziff. 3.1: «mit der SNB», backed by 2b or non-HQLA. -/
def line31 (c : FundingParty) (k : Collateral) : Bool := c == .snb && (k == .cat2b || k == .nonHqla)
/-- Ziff. 3.2: backed by 2b or non-HQLA, with a public counterparty. -/
def line32 (c : FundingParty) (k : Collateral) : Bool := c == .publicBody && (k == .cat2b || k == .nonHqla)
/-- Ziff. 3.4: backed by 2b, the counterparty not a public one. -/
def line34 (c : FundingParty) (k : Collateral) : Bool := c != .publicBody && k == .cat2b
/-- Ziff. 3.7: «alle übrigen» backed by non-HQLA. -/
def line37 (c : FundingParty) (k : Collateral) : Bool := k == .nonHqla && !line31 c k && !line32 c k

/-- The lines a transaction meets, with their rates. -/
def securedLines (c : FundingParty) (k : Collateral) : List Secured :=
  (if line31 c k then [.snbOrSameCategory] else []) ++ (if line32 c k then [.publicCounterparty] else []) ++
  (if line34 c k then [.level2bOther] else []) ++ (if line37 c k then [.nonHqla] else [])

/-- The outflow rate under the LiqV: none when unwound (Art. 16 Abs. 7), otherwise the highest
rate of the lines it meets (Art. 16 Abs. 4). -/
def liqvSecuredRate (c : FundingParty) (k : Collateral) : Option BasisPoints :=
  if unwound k then none else some ((securedLines c k).map securedRate |>.foldl max 0)

/-- The outflow rate under LiqV-FINMA Anhang 1 Ziff. 1 (from 2027): unwound for category 1 or
2a; 0 % with the SNB or another central bank; otherwise 25 % (public counterparties, 2b or
non-HQLA), 50 % (2b) or 100 % (non-HQLA). -/
def finmaSecuredRate (c : FundingParty) (k : Collateral) : Option BasisPoints :=
  if unwound k then none
  else if c == .snb || c == .otherCentralBank then some 0
  else if c == .publicBody then some 2500
  else if k == .cat2b then some 5000 else some 10000

/-- Every transaction is unwound or meets a line of Ziff. 3, and is unwound exactly when
backed by category 1 or 2a assets. -/
theorem secured_unwound_or_covered :
    ∀ c : FundingParty, ∀ k : Collateral,
      (unwound k = true ↔ liqvSecuredRate c k = none) ∧
      (unwound k = false → securedLines c k ≠ []) := by
  intro c k; cases c <;> cases k <;> decide

/-- The one case two lines meet: funding from the SNB backed by 2b, under 3.1 and 3.4. -/
theorem secured_overlap :
    ∀ c : FundingParty, ∀ k : Collateral,
      (securedLines c k).length ≥ 2 ↔ (c = .snb ∧ k = .cat2b) := by
  intro c k; cases c <;> cases k <;> decide

/-- Art. 16 Abs. 4 decides the overlap for the higher rate: 50 %. -/
theorem secured_snb_2b_liqv : liqvSecuredRate .snb .cat2b = some 5000 := by decide

/-- The LiqV and LiqV-FINMA Anhang 1 give the same rate except in exactly three cases:
funding from the SNB backed by 2b (LiqV 50 %, FINMA 0 %), and funding from another central
bank backed by 2b (50 % against 0 %) or by non-HQLA (100 % against 0 %). -/
theorem secured_levels_disagree :
    ∀ c : FundingParty, ∀ k : Collateral,
      liqvSecuredRate c k ≠ finmaSecuredRate c k ↔
        (c = .snb ∧ k = .cat2b) ∨ (c = .otherCentralBank ∧ (k = .cat2b ∨ k = .nonHqla)) := by
  intro c k; cases c <;> cases k <;> decide

end SwissLaw.LiqV.Lcr
