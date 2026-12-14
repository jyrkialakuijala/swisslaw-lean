import SwissLaw.Money
import SwissLaw.LiqV.Ratios
import SwissLaw.Gen.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV

/-!
# The NSFR as a calculator — LiqV Art. 17g–17p, Anhänge 4 and 5

ROADMAP 31. `SwissLaw.LiqV.Ratios` takes the ASF and the RSF as inputs. This
module computes them from book values (Art. 17k, 17m), each assigned a category
of Anhang 4 (ASF) or Anhang 5 (RSF). The factor tables are generated from the
source text row by row. With them:

* residual maturity under the options rules (Art. 17l, 17n);
* the choice of category where several apply (Art. 17l Abs. 5, 17n Abs. 6);
* liabilities by counterparty and maturity, as Anhang 4 sorts them;
* the split of residential mortgages over 60 % loan-to-value (RSF 5.1a, 6.1b);
* derivatives (Art. 17j; ASF 6.3, RSF 7.2, 7.3);
* off-balance-sheet lines (RSF 8, 9.1, 9.2), whose factors are written in words;
* the conditions for interdependent positions (Art. 17p Abs. 2).

The text of Anhänge 4 and 5 differs in the version of 1 January 2027 only in
the wording of ASF 6.6 and RSF 1.5 (interdependent positions); the factors are
the same. The 2027 changes of Art. 17l Abs. 1 and 17p are formalized at the end.

Finding: an equity instrument outside ASF 1.1 with a residual maturity of at
least six months and under one year falls in no ASF category. See
`equity_six_to_twelve_unassigned`.
-/

namespace SwissLaw.LiqV.Nsfr

/-! ## The factor tables -/

/-- **Anhang 4 LiqV**, the ASF categories with their factor in percent, in
order, generated from the source text. -/
def asfTable : List (String × Nat × Nat) :=
  [("1.1", 1, 100), ("1.2", 1, 100), ("1.3", 1, 100), ("1.4", 1, 100), ("1.5", 1, 100), ("2", 2, 95), ("3", 3, 90),
   ("4", 4, 85), ("5.1", 5, 50), ("5.2", 5, 50), ("5.3", 5, 50), ("5.4", 5, 50), ("5.5", 5, 50), ("6.1", 6, 0),
   ("6.2", 6, 0), ("6.3", 6, 0), ("6.4", 6, 0), ("6.5", 6, 0), ("6.6", 6, 0)]

/-- **Anhang 5 LiqV**, the RSF categories with a factor in percent, in order,
generated from the source text. Ziff. 8, 9.1 and 9.2 state their factors in
words and are handled by `offBalanceRsf`. -/
def rsfTable : List (String × Nat × Nat) :=
  [("1.1", 1, 0), ("1.2", 1, 0), ("1.3", 1, 0), ("1.4", 1, 0), ("1.5", 1, 0), ("1.6", 1, 0), ("1.7", 1, 0),
   ("1.8", 1, 0), ("1.9", 1, 0), ("2", 2, 10), ("3.1", 3, 15), ("3.2", 3, 15), ("3.3", 3, 15), ("3.4", 3, 15),
   ("4.1", 4, 50), ("4.2", 4, 50), ("4.3", 4, 50), ("4.4", 4, 50), ("4.5", 4, 50), ("5.1", 5, 65), ("5.1a", 5, 65),
   ("5.2", 5, 65), ("5.3", 5, 65), ("6.1", 6, 85), ("6.1a", 6, 85), ("6.1b", 6, 85), ("6.2", 6, 85), ("6.3", 6, 85),
   ("6.4", 6, 85), ("6.5", 6, 85), ("6.6", 6, 85), ("7.1", 7, 100), ("7.2", 7, 100), ("7.3", 7, 100), ("7.4", 7, 100),
   ("7.5", 7, 100)]

def lookup (t : List (String × Nat × Nat)) (code : String) : Option Nat :=
  (t.find? (·.1 == code)).map (·.2.2)

def asfFactor (code : String) : Option Nat := lookup asfTable code
def rsfFactor (code : String) : Option Nat := lookup rsfTable code

/-- **The tables are ordered by group**: within a table, the factor never rises
from one ASF group to the next, and never falls from one RSF group to the next;
categories of one group share a factor. -/
def sortedBy (le : Nat → Nat → Bool) : List (String × Nat × Nat) → Bool
  | a :: b :: rest => (if a.2.1 == b.2.1 then a.2.2 == b.2.2 else le a.2.2 b.2.2) &&
      sortedBy le (b :: rest)
  | _ => true

theorem asf_groups_descend : sortedBy (fun a b => b < a) asfTable = true := by decide +kernel
theorem rsf_groups_ascend : sortedBy (fun a b => a < b) rsfTable = true := by decide +kernel

/-! ## Weighting (Art. 17k, 17m) -/

/-- A book value assigned to a category. -/
structure Line where
  code : String
  amount : CHF
  deriving Repr, DecidableEq

/-- **Art. 17k Abs. 1, 17m Abs. 1.** Book values «durch Multiplikation mit dem
jeweiligen … Faktor gewichtet» and «über alle … Kategorien addiert». An unknown
code counts as nothing. Rounded down. -/
def weighted (factor : String → Option Nat) (ls : List Line) : CHF :=
  (ls.map fun l => (factor l.code).getD 0 * l.amount / 100).foldl (· + ·) 0

def asf (ls : List Line) : CHF := weighted asfFactor ls

/-- **Anhang 5 Ziff. 8, 9.1, 9.2.** Off-balance-sheet lines: facilities «5 % des
jeweils nicht in Anspruch genommenen Teils»; trade-finance contingent
liabilities «0 % des ausstehenden Nominalbetrags»; other guarantees and letters
of credit «5 % des ausstehenden Nominalbetrags». Rounded up. -/
inductive OffBalance where
  | facility (undrawn : CHF)
  | tradeFinance (nominal : CHF)
  | guarantee (nominal : CHF)
  deriving Repr, DecidableEq

def offBalanceRsf : OffBalance → CHF
  | .facility u => (5 * u + 99) / 100
  | .tradeFinance _ => 0
  | .guarantee n => (5 * n + 99) / 100

/-- The RSF: weighted assets, rounded up per line, plus off-balance-sheet
lines. -/
def rsf (ls : List Line) (ob : List OffBalance) : CHF :=
  (ls.map fun l => ((rsfFactor l.code).getD 0 * l.amount + 99) / 100).foldl (· + ·) 0 +
    (ob.map offBalanceRsf).foldl (· + ·) 0

/-! ## Several categories (Art. 17l Abs. 5, 17n Abs. 6) -/

/-- **Art. 17l Abs. 5.** «… so ist die Kategorie mit dem niedrigsten ASF-Faktor
massgebend.» -/
def pickAsf : String → List String → String
  | c, [] => c
  | c, d :: ds => pickAsf (if (asfFactor d).getD 0 < (asfFactor c).getD 0 then d else c) ds

/-- **Art. 17n Abs. 6.** «… so ist die Kategorie mit dem höchsten RSF-Faktor
massgebend.» -/
def pickRsf : String → List String → String
  | c, [] => c
  | c, d :: ds => pickRsf (if (rsfFactor c).getD 0 < (rsfFactor d).getD 0 then d else c) ds

theorem pickAsf_le (c : String) (cs : List String) :
    (asfFactor (pickAsf c cs)).getD 0 ≤ (asfFactor c).getD 0 := by
  induction cs generalizing c with
  | nil => exact Nat.le_refl _
  | cons d ds ih =>
    simp only [pickAsf]
    split
    · next h => exact Nat.le_trans (ih d) (Nat.le_of_lt h)
    · exact ih c

theorem pickRsf_ge (c : String) (cs : List String) :
    (rsfFactor c).getD 0 ≤ (rsfFactor (pickRsf c cs)).getD 0 := by
  induction cs generalizing c with
  | nil => exact Nat.le_refl _
  | cons d ds ih =>
    simp only [pickRsf]
    split
    · next h => exact Nat.le_trans (Nat.le_of_lt h) (ih d)
    · exact ih c

/-! ## Residual maturity (Art. 17l, 17n) -/

/-- Options on a liability or asset, in months from the reporting date. -/
structure Options where
  contractual : Nat
  /-- Earliest date on which a holder or creditor may terminate, redeem or
  dissolve. -/
  earliestPut : Option Nat := none
  /-- The latest date to which a counterparty may extend. -/
  latestExtension : Option Nat := none
  deriving Repr, DecidableEq

/-- **Art. 17l Abs. 1 and 3.** For a liability: holder options «zum
frühestmöglichen Zeitpunkt ausgeübt»; extension options not exercised. -/
def liabilityMaturity (o : Options) : Nat :=
  match o.earliestPut with
  | some p => min p o.contractual
  | none => o.contractual

/-- **Art. 17n Abs. 1, 2 and 4.** For an asset: extension options of the
counterparty exercised, at the latest date; early termination not exercised. -/
def assetMaturity (o : Options) : Nat :=
  match o.latestExtension with
  | some e => max e o.contractual
  | none => o.contractual

/-- The options rules never lengthen a liability nor shorten an asset. -/
theorem liability_le (o : Options) : liabilityMaturity o ≤ o.contractual := by
  unfold liabilityMaturity; split
  · exact Nat.min_le_right _ _
  · exact Nat.le_refl _

theorem asset_ge (o : Options) : o.contractual ≤ assetMaturity o := by
  unfold assetMaturity; split
  · exact Nat.le_max_right _ _
  · exact Nat.le_refl _

/-! ## Liabilities by kind (Anhang 4) -/

/-- What a liability or equity item is. -/
inductive Funding where
  /-- 1.1: regulatory capital before deductions. -/
  | capital
  /-- 1.2: another equity instrument. -/
  | otherEquity
  /-- 2: stable retail or small-business deposits. -/
  | retailStable
  /-- 3: less stable ones. -/
  | retailLessStable
  /-- 4: deposits of a cooperative bank at its central institution. -/
  | cooperative
  /-- 5.2. -/
  | operative
  /-- 5.1: from central governments, public bodies, development banks,
  non-financial institutions. -/
  | publicOrNonFinancial
  /-- 5.3: from central banks and financial institutions, and all other. -/
  | financialOrOther
  /-- 1.4, 5.4, 6.2. -/
  | deferredTax
  /-- 1.5, 5.5, 6.2. -/
  | minorityInterest
  deriving Repr, DecidableEq

/-- **Anhang 4.** The category of a funding item of residual maturity `m`
months (after `liabilityMaturity`), or `none` if no category applies. -/
def asfCategory (f : Funding) (m : Nat) : Option String :=
  match f with
  | .capital => some "1.1"
  | .otherEquity => if m ≥ 12 then some "1.2" else if m < 6 then some "6.1" else none
  | .retailStable => if m ≥ 12 then some "1.3" else some "2"
  | .retailLessStable => if m ≥ 12 then some "1.3" else some "3"
  | .cooperative => some "4"
  | .operative => some "5.2"
  | .publicOrNonFinancial => if m ≥ 12 then some "1.3" else some "5.1"
  | .financialOrOther => if m ≥ 12 then some "1.3" else if m ≥ 6 then some "5.3" else some "6.1"
  | .deferredTax => if m ≥ 12 then some "1.4" else if m ≥ 6 then some "5.4" else some "6.2"
  | .minorityInterest => if m ≥ 12 then some "1.5" else if m ≥ 6 then some "5.5" else some "6.2"

/-- **The gap.** ASF 1.2 takes equity instruments outside 1.1 with «einer
effektiven Restlaufzeit … von einem Jahr oder mehr»; 6.1 takes «Alle
Verbindlichkeiten und Eigenkapitalinstrumente mit einer Restlaufzeit von weniger
als sechs Monaten»; 5.3 takes only «Einlagen sowie Aufnahmen unbesicherter und
besicherter Mittel». An equity instrument with six to twelve months left is in
none of them. The French and Italian texts read the same, and so does the
version of 1 January 2027. Without a category its book value adds nothing to the
ASF, as under a factor of 0 %. -/
theorem equity_six_to_twelve_unassigned (m : Nat) (h1 : 6 ≤ m) (h2 : m < 12) :
    asfCategory .otherEquity m = none := by
  simp only [asfCategory]
  have : ¬ m ≥ 12 := by omega
  have : ¬ m < 6 := by omega
  simp [*]

/-- Everything else has a category, and a longer maturity never lowers its
factor. -/
theorem other_assigned (f : Funding) (m : Nat) (h : f ≠ .otherEquity ∨ m < 6 ∨ 12 ≤ m) :
    (asfCategory f m).isSome = true := by
  cases f <;> simp only [asfCategory] <;> (repeat' split) <;> simp_all <;> omega

def asfOf (f : Funding) (m : Nat) : Nat := ((asfCategory f m).bind asfFactor).getD 0

theorem asf_mono_maturity (f : Funding) (m n : Nat) (h : m ≤ n) : asfOf f m ≤ asfOf f n := by
  cases f <;> simp only [asfOf, asfCategory] <;> (repeat' split) <;>
    first | decide | omega

/-! ## Residential mortgages (RSF 5.1, 5.1a, 6.1a, 6.1b) -/

/-- An unencumbered residential mortgage with a residual maturity of a year or
more. Loan-to-value in percent, risk weight in percent. -/
structure Mortgage where
  amount : CHF
  ltv : Nat
  riskWeight : Nat
  deriving Repr, DecidableEq

/-- **Anhang 5 Ziff. 5.1, 5.1a, 6.1a, 6.1b.** At most 60 % LTV and 35 % risk
weight: 65 %. Over 60 % LTV and at most 35 %: «85 % der … Hypothekarforderungen»
at 65 % (5.1a) and «15 % …» at 85 % (6.1b). Over 35 % risk weight: 85 % (6.1a). -/
def mortgageLines (h : Mortgage) : List Line :=
  if h.riskWeight > 35 then [⟨"6.1a", h.amount⟩]
  else if h.ltv ≤ 60 then [⟨"5.1", h.amount⟩]
  else [⟨"5.1a", 85 * h.amount / 100⟩, ⟨"6.1b", h.amount - 85 * h.amount / 100⟩]

/-- The split keeps the whole amount. -/
theorem mortgage_split_total (h : Mortgage) :
    ((mortgageLines h).map (·.amount)).foldl (· + ·) 0 = h.amount := by
  unfold mortgageLines; split
  · simp
  · split
    · simp
    · simp only [List.map, List.foldl]; have : 85 * h.amount / 100 ≤ h.amount := by omega
      omega

/-- 100 000 at 70 % LTV and 35 % risk weight need 68 000 of stable funding. -/
example : rsf (mortgageLines ⟨100000, 70, 35⟩) [] = 68000 := by decide

/-! ## Derivatives (Art. 17j; ASF 6.3, RSF 7.2, 7.3) -/

/-- **Art. 17j; Anhang 4 Ziff. 6.3, Anhang 5 Ziff. 7.2 and 7.3.** Net
derivative liabilities (after variation margin posted, Art. 17j Abs. 4) carry
ASF 0 %; net receivables (Art. 17j Abs. 2 and 5) carry RSF 100 %; and «20 % des
Bruttobetrages der Verbindlichkeiten aus Derivatgeschäften … vor Abzug der
geleisteten Nachschusszahlungen» carry RSF 100 %. -/
def derivativeRsfLines (receivables liabilitiesNet liabilitiesGross : CHF) : List Line :=
  [⟨"7.2", receivables - liabilitiesNet⟩, ⟨"7.3", (20 * liabilitiesGross + 99) / 100⟩]

/-! ## Interdependent positions (Art. 17p Abs. 2) -/

structure Interdependent where
  identifiable : Bool
  sameMaturityAndPrincipal : Bool
  liabilityMatchesClaim : Bool
  sameCounterparty : Bool
  deriving Repr, DecidableEq

/-- **Art. 17p Abs. 2.** A factor of 0 % is allowed only if «a. die einzelnen …
klar identifizierbar sind; b. die Laufzeit und der Grundbetrag … identisch sind;
c. die … Verbindlichkeit mit der entsprechenden abhängigen Forderung
übereinstimmt; und d. die Gegenpartei einer Forderung nicht mit der Gegenpartei
einer Verbindlichkeit identisch ist.» -/
def zeroFactorAllowed (i : Interdependent) : Bool :=
  i.identifiable && i.sameMaturityAndPrincipal && i.liabilityMatchesClaim && !i.sameCounterparty

/-! ## The ratio -/

def funding (asfLines rsfLines : List Line) (ob : List OffBalance) : StableFunding :=
  ⟨asf asfLines, rsf rsfLines ob⟩

/-- A small balance sheet: capital 10, stable retail 60, one-year bond 20,
interbank 10 at three months; cash 5, HQLA 1 of 15, mortgages of 70 at 50 %
LTV, interbank 10 at three months; an undrawn facility of 20. ASF 87, RSF 48.5
rounded up per line: the NSFR is met. -/
example :
    let a := [⟨"1.1", 10⟩, ⟨"2", 60⟩, ⟨"1.3", 20⟩, ⟨"6.1", 10⟩]
    let r := [⟨"1.1", 5⟩, ⟨"1.6", 15⟩, ⟨"5.1", 70⟩, ⟨"3.4", 10⟩]
    asf a = 87 ∧ rsf r [.facility 20] = 49 ∧ meetsNsfr (funding a r [.facility 20]) := by
  decide

/-- Every provision cited in this module is in force. -/
theorem nsfr_provisions_in_force :
    SwissLaw.Gen.LiqV.act.allInForce
      [("17g", ""), ("17h", "1"), ("17j", "1"), ("17j", "2"), ("17j", "4"), ("17j", "5"),
       ("17k", "1"), ("17l", "1"), ("17l", "3"), ("17l", "5"), ("17m", "1"), ("17n", "1"),
       ("17n", "2"), ("17n", "4"), ("17n", "6"), ("17p", "2")] = true := by
  decide +kernel

/-- The points of Anhänge 4 and 5 cited in this module are in force, and in the text
of 2027. -/
theorem nsfr_annex_points :
    SwissLaw.Gen.LiqV.act.allInForce
      [("Anhang 4", "6.3"), ("Anhang 5", "5.1"), ("Anhang 5", "7.2"), ("Anhang 5", "7.3")] = true ∧
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce
      [("Anhang 4", "6.3"), ("Anhang 5", "5.1"), ("Anhang 5", "7.2"), ("Anhang 5", "7.3")] = true := by
  constructor <;> decide +kernel

/-- A point that is not in the annex is not in force. -/
example : SwissLaw.Gen.LiqV.act.inForce "Anhang 5" "7.9" = false ∧
    SwissLaw.Gen.LiqV.act.inForce "Anhang 9" "" = false := by decide +kernel

/-! ## From 1 January 2027 (Art. 17l Abs. 1, Art. 17p)

**Art. 17l Abs. 1 LiqV (version of 1 January 2027)** adds a sentence: «Bei
durch die SNB gewährten Liquiditätsunterstützungen kann die FINMA auf Antrag der
Bank und mit Einverständnis der SNB eine Restlaufzeit von einem Jahr oder mehr
für anrechenbar erklären.»

**Art. 17p LiqV (version of 1 January 2027)** speaks of «Passiva und Aktiva»
instead of «Verbindlichkeiten und Forderungen», and Abs. 1 extends FINMA's power
to «weiteren Passiva und Aktiva». Abs. 2 keeps its four conditions: «a. die
einzelnen voneinander abhängigen Passiva und Aktiva klar identifizierbar sind;
b. die Laufzeit und der Grundbetrag der voneinander abhängigen Passiva und Aktiva
identisch sind; c. das aus der erhaltenen Finanzierung entstandene Passivum mit
dem entsprechenden abhängigen Aktivum übereinstimmt; und d. die Gegenpartei eines
Aktivums nicht mit der Gegenpartei eines Passivums identisch ist.» -/

/-- SNB liquidity support (Art. 17l Abs. 1, 2027): `declared` when FINMA, on the
bank's request and with the SNB's consent, has declared a residual maturity of
at least a year eligible. -/
structure SnbSupport where
  declared : Bool
  deriving Repr, DecidableEq

/-- **Art. 17l Abs. 1 LiqV (2027).** The residual maturity of a liability, in
months: as before, and at least twelve for SNB liquidity support FINMA has
declared eligible. -/
def liabilityMaturity2027 (o : Options) (snb : Option SnbSupport) : Nat :=
  match snb with
  | some ⟨true⟩ => max (liabilityMaturity o) 12
  | _ => liabilityMaturity o

/-- Without a declaration the rule of 2027 is that in force. -/
theorem maturity2027_otherwise (o : Options) :
    liabilityMaturity2027 o none = liabilityMaturity o ∧
    liabilityMaturity2027 o (some ⟨false⟩) = liabilityMaturity o := ⟨rfl, rfl⟩

/-- With one, the support counts as funding of at least a year (ASF categories
for one year or more), whatever its contractual term. -/
theorem maturity2027_declared (o : Options) : 12 ≤ liabilityMaturity2027 o (some ⟨true⟩) :=
  Nat.le_max_right _ _

example : liabilityMaturity2027 ⟨3, none, none⟩ (some ⟨true⟩) = 12 ∧
    liabilityMaturity ⟨3, none, none⟩ = 3 := by decide

/-- **Art. 17p Abs. 2 LiqV (2027).** The same four conditions, for assets and
liabilities. -/
def zeroFactorAllowed2027 (i : Interdependent) : Bool := zeroFactorAllowed i

theorem zeroFactor_unchanged (i : Interdependent) : zeroFactorAllowed2027 i = zeroFactorAllowed i := rfl

/-- The provisions of 2027 formalized here. -/
theorem nsfr_provisions_2027 :
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce
      [("17l", "1"), ("17p", "1"), ("17p", "2/a"), ("17p", "2/b"), ("17p", "2/c"), ("17p", "2/d")] = true := by
  decide +kernel

end SwissLaw.LiqV.Nsfr
