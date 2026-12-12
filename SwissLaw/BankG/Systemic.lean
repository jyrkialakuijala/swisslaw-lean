import SwissLaw.Money
import SwissLaw.Gen.BankG
import SwissLaw.Gen.BankV
import SwissLaw.BankG.DepositProtection

/-!
# Systemrelevante Banken — Art. 7–10a BankG

Sources: Bundesgesetz über die Banken und Sparkassen (Bankengesetz, BankG) vom
8. November 1934, SR 952.0, version of 1 October 2026; Verordnung über die
Banken und Sparkassen (Bankenverordnung, BankV) vom 30. April 2014, SR 952.02,
version of 1 January 2025.

Which banks are systemically important, who decides, and what follows: the
special requirements of Art. 9, who sets them (Art. 10), and the measures on
remuneration (Art. 10a). The amounts of the capital requirements (ERV,
Art. 124 ff.) are not modelled here.

The statute names criteria but no thresholds, and lists them only
«insbesondere»; the designation itself is a ruling of the National Bank
(Art. 8 Abs. 3). It is therefore an input, not a computed result.
-/

namespace SwissLaw.BankG

/-- **Art. 7 Abs. 1 BankG.** «Systemrelevante Banken sind Banken, Finanzgruppen
und bankdominierte Finanzkonglomerate, deren Ausfall die Schweizer
Volkswirtschaft und das schweizerische Finanzsystem erheblich schädigen
würde.» -/
inductive SystemicEntity where
  | bank
  | financialGroup
  | bankDominatedConglomerate
  deriving DecidableEq, Repr

/-- **Art. 8 Abs. 1 BankG.** «Funktionen sind systemrelevant, wenn sie für die
schweizerische Volkswirtschaft unverzichtbar und nicht kurzfristig
substituierbar sind. Systemrelevante Funktionen sind namentlich das inländische
Einlagen- und Kreditgeschäft sowie der Zahlungsverkehr.» -/
inductive SystemicFunction where
  | domesticDeposits
  | domesticLending
  | payments
  /-- Another function found indispensable and not substitutable in the short
  term («namentlich»: the list is open). -/
  | other
  deriving DecidableEq, Repr

/-- The criteria of **Art. 8 Abs. 2 BankG**: «Die Systemrelevanz einer Bank
beurteilt sich nach deren Grösse, deren Vernetzung mit dem Finanzsystem und der
Volkswirtschaft sowie der kurzfristigen Substituierbarkeit der von der Bank
erbrachten Dienstleistungen.» -/
structure SystemicIndicators where
  /-- Bst. a: «der Marktanteil an den systemrelevanten Funktionen nach
  Absatz 1», in basis points. -/
  marketShare : BasisPoints
  /-- For Bst. b: the bank's secured deposits (Art. 37h Abs. 1). -/
  securedDeposits : CHF
  /-- For Bst. b: the secured deposits of all banks, which fix the system
  commitment of Art. 37h Abs. 3 Bst. b. -/
  systemSecuredDeposits : CHF
  /-- For Bst. c: the balance-sheet total. -/
  balanceSheet : CHF
  /-- For Bst. c: the annual gross domestic product of Switzerland. -/
  gdp : CHF
  /-- *Assessment*, Bst. d: «das Risikoprofil der Bank, welches sich anhand des
  Geschäftsmodells, der Bilanzstruktur, der Qualität der Aktiven, der
  Liquidität und des Verschuldungsgrades bestimmt», as high (`true`) or not. -/
  highRiskProfile : Bool
  deriving Repr

/-- **Art. 8 Abs. 2 Bst. b BankG**: «der Betrag der gesicherten Einlagen nach
Artikel 37h Absatz 1, welcher den Maximalbetrag nach Artikel 37h Absatz 3
Buchstabe b überschreitet».

Finding: Art. 37h Abs. 3 Bst. b no longer states a maximum. It now requires
contributions of «1,6 Prozent der Gesamtsumme der gesicherten Einlagen,
mindestens aber 6 Milliarden Franken»: a floor, not a cap. The cross-reference
dates from the earlier version, in which the system commitment was capped.
Reading adopted [BankG Art. 8 Abs. 2 Bst. b]: the reference amount is the system commitment as it now
stands (`systemContribution`), that is the amount the deposit insurance can
pay out at most; the criterion measures how far the bank's secured deposits
exceed it. -/
def SystemicIndicators.excessSecured (i : SystemicIndicators) : CHF :=
  i.securedDeposits - systemContribution i.systemSecuredDeposits

/-- **Art. 8 Abs. 2 Bst. c BankG**: «das Verhältnis zwischen der Bilanzsumme der
Bank und dem jährlichen Bruttoinlandprodukt der Schweiz», in basis points,
rounded down. -/
def SystemicIndicators.sizeToGdp (i : SystemicIndicators) : BasisPoints :=
  10000 * i.balanceSheet / i.gdp

/-- **Art. 8 Abs. 3 BankG.** «Die Nationalbank bezeichnet nach Anhörung der
FINMA durch Verfügung die systemrelevanten Banken und deren systemrelevante
Funktionen.» The ruling, an input: `none` if the bank is not designated. -/
structure Designation where
  entity : SystemicEntity
  functions : List SystemicFunction
  deriving Repr

/-- The special requirements of **Art. 9 Abs. 2 BankG**. -/
inductive Requirement where
  /-- Bst. a: «über Eigenmittel verfügen, die namentlich: …» (higher
  loss-absorbing capacity, going- and gone-concern, incentives, measured both
  risk-weighted and unweighted). -/
  | capital
  /-- Bst. b: liquidity «die gewährleistet, dass sie Liquiditätsschocks besser
  absorbieren als nicht systemrelevante Banken». -/
  | liquidity
  /-- Bst. c: «die Risiken so verteilen, dass Gegenpartei- und Klumpenrisiken
  limitiert werden». -/
  | riskDiversification
  /-- Bst. d: an emergency plan, so that «im Fall drohender Insolvenz die
  Weiterführung ihrer systemrelevanten Funktionen gewährleistet ist». -/
  | emergencyPlan
  deriving DecidableEq, Repr

/-- **Art. 9 Abs. 1 BankG.** «Systemrelevante Banken müssen besondere
Anforderungen erfüllen.» Only they: a bank not designated has none of the
requirements of Abs. 2. Their extent depends on «dem Grad der
Systemrelevanz», which is not modelled. -/
def specialRequirements (d : Option Designation) : List Requirement :=
  match d with
  | some _ => [.capital, .liquidity, .riskDiversification, .emergencyPlan]
  | none => []

/-- How a requirement is made binding on the individual bank. -/
inductive Mechanism where
  /-- **Art. 10 Abs. 1 BankG.** «Die FINMA legt nach Anhörung der Nationalbank
  durch Verfügung die besonderen Anforderungen nach Artikel 9 Absatz 2
  Buchstaben a–c fest, welche die systemrelevante Bank erfüllen muss.» -/
  | finmaRuling
  /-- **Art. 10 Abs. 2 BankG.** «Die systemrelevante Bank muss nachweisen, dass
  sie die besonderen Anforderungen nach Artikel 9 Absatz 2 Buchstabe d erfüllt
  …»; if not, «so ordnet die FINMA die notwendigen Massnahmen an». -/
  | bankMustProve
  deriving DecidableEq, Repr

def Requirement.mechanism : Requirement → Mechanism
  | .emergencyPlan => .bankMustProve
  | _ => .finmaRuling

/-- **Art. 10 Abs. 3 BankG.** «Bei der Festlegung der Anforderungen an die
Eigenmittel nach Artikel 9 Absatz 2 Buchstabe a gewährt die FINMA
Erleichterungen, soweit die Bank ihre Sanier- und Liquidierbarkeit im In- und
Ausland über die Anforderungen von Artikel 9 Absatz 2 Buchstabe d hinaus
verbessert.» `beyondPlan`: such an improvement (an assessment). -/
def reliefDue (r : Requirement) (beyondPlan : Bool) : Bool := r == .capital && beyondPlan

/-- **Art. 10a Abs. 1 BankG.** «Wird einer systemrelevanten Bank oder ihrer
Konzernobergesellschaft trotz Umsetzung der besonderen Anforderungen direkt oder
indirekt staatliche Beihilfe aus Bundesmitteln gewährt, so ordnet der Bundesrat
für die Dauer der beanspruchten Unterstützung gleichzeitig Massnahmen im Bereich
der Vergütungen an.» Mandatory: «ordnet … an», not «kann». -/
def remunerationMeasuresRequired (d : Option Designation) (stateAid : Bool) : Bool :=
  d.isSome && stateAid

/-- **Art. 10a Abs. 3 BankG**: systemically important banks and their parent
companies must reserve in their remuneration systems that «im Fall staatlicher
Unterstützung nach diesem Artikel der Rechtsanspruch auf variable Vergütung
beschränkt werden kann». Required whether or not aid is ever granted. -/
def remunerationReservationRequired (d : Option Designation) : Bool := d.isSome

/-- **Art. 42h Abs. 1 BankV.** «Systemrelevante Banken müssen die
Vorbereitungshandlungen nach Artikel 42g Buchstaben a und b nicht vornehmen.»
Instead they draw up a concept. Whether the preparations of Art. 42g Bst. a
(infrastructure) and b (processes) are due now. -/
def depositPayoutPreparationsDue (d : Option Designation) : Bool := d.isNone

/-! ## Consequences -/

/-- Without a designation by the National Bank, none of the special
requirements applies; with one, all four do. -/
theorem requirements_iff (d : Option Designation) (r : Requirement) :
    r ∈ specialRequirements d ↔ d.isSome = true := by
  cases d <;> cases r <;> simp [specialRequirements]

/-- FINMA fixes capital, liquidity and risk diversification by ruling; the
emergency plan is the only requirement the bank must itself prove. -/
theorem mechanism_split (r : Requirement) :
    r.mechanism = .bankMustProve ↔ r = .emergencyPlan := by
  cases r <;> simp [Requirement.mechanism]

/-- Relief under Art. 10 Abs. 3 applies only to capital. -/
theorem relief_only_capital (r : Requirement) (b : Bool) (h : reliefDue r b = true) :
    r = .capital := by
  cases r <;> simp_all [reliefDue]

/-- State aid to a systemically important bank always triggers remuneration
measures; the reservation of Abs. 3 is a precondition the bank must already
have in place. -/
theorem aid_triggers_measures (d : Designation) :
    remunerationMeasuresRequired (some d) true = true ∧
    remunerationReservationRequired (some d) = true := ⟨rfl, rfl⟩

/-- Remuneration measures under Art. 10a never apply to a bank that is not
designated. -/
theorem no_measures_without_designation (aid : Bool) :
    remunerationMeasuresRequired none aid = false := rfl

/-- **Criterion b only bites above 6 billion francs**: a bank whose secured
deposits are 6 billion or less never shows an excess, whatever the size of the
system, because the system commitment is never below 6 billion. -/
theorem excess_needs_six_billion (i : SystemicIndicators) (h : 0 < i.excessSecured) :
    6000000000 < i.securedDeposits := by
  have := (systemContribution_bounds i.systemSecuredDeposits).1
  unfold SystemicIndicators.excessSecured at h
  omega

/-- The excess shrinks as the system's secured deposits grow above 375 billion,
since the 1,6 percent commitment grows with them. -/
theorem excess_anti_system (i : SystemicIndicators) (s : CHF) (h : i.systemSecuredDeposits ≤ s) :
    ({ i with systemSecuredDeposits := s } : SystemicIndicators).excessSecured ≤ i.excessSecured := by
  have := systemContribution_mono _ _ h
  unfold SystemicIndicators.excessSecured
  simp only
  omega

/-! ## Worked cases (invented parties) -/

/-- Bank A: 25 billion of secured deposits in a system of 500 billion (system
commitment 8 billion), balance sheet of 160 billion against a GDP of 800
billion. -/
def bankA : SystemicIndicators :=
  { marketShare := 1200, securedDeposits := 25000000000, systemSecuredDeposits := 500000000000,
    balanceSheet := 160000000000, gdp := 800000000000, highRiskProfile := false }

#guard systemContribution bankA.systemSecuredDeposits == 8000000000
#guard bankA.excessSecured == 17000000000
#guard bankA.sizeToGdp == 2000

-- Designated by the National Bank for domestic deposits and payments: all four
-- requirements apply, and the payout preparations of Art. 42g Bst. a and b do not.
def bankADesignation : Designation :=
  { entity := .bank, functions := [.domesticDeposits, .payments] }
#guard (specialRequirements (some bankADesignation)).length == 4
#guard !depositPayoutPreparationsDue (some bankADesignation)

/-- Every provision formalized in this module is in force in the generated
structures of the BankG and the BankV. -/
theorem systemic_provisions_in_force :
    Gen.BankG.act.allInForce
      [("7", "1"), ("8", "1"), ("8", "2"), ("8", "2/a"), ("8", "2/b"), ("8", "2/c"),
       ("8", "2/d"), ("8", "3"), ("9", "1"), ("9", "2/a"), ("9", "2/b"), ("9", "2/c"),
       ("9", "2/d"), ("10", "1"), ("10", "2"), ("10", "3"), ("10a", "1"), ("10a", "3"),
       ("37h", "1"), ("37h", "3/b")] = true ∧
    Gen.BankV.act.allInForce [("42h", "1")] = true := by
  constructor <;> decide +kernel

end SwissLaw.BankG
