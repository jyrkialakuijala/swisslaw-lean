import SwissLaw.Money
import SwissLaw.Gen.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV

/-!
# HQLA categories as predicates — LiqV Art. 15a–15b

ROADMAP 35. Which assets are high-quality liquid assets of category 1, 2a or 2b,
from a description of the asset. `SwissLaw.LiqV.Ratios` takes the amounts per
category as inputs; this module decides the category.

The version of 1 January 2027 adds Art. 15a Abs. 1 Bst. dbis (cantonal bonds in
francs) and Abs. 2bis (bonds of sub-sovereign and other public bodies whose
central government has a risk weight of 0 %). `v2027` switches them on.
Proved: the 2027 text only widens category 1 (`widening_2027`).

Not modelled: what the FINMA designates as category 2b (Art. 15b Abs. 5; an
input), the further requirements of Art. 15d (FINMA rules), and the quantity cap
of Art. 15a Abs. 1 Bst. e (Confederation and SNB paper in foreign currency counts
up to the net outflow in that currency).
-/

namespace SwissLaw.LiqV.Hqla

/-- Obligors and guarantors named in Art. 15a Abs. 1 Bst. c and Art. 15b Abs. 1
Bst. a. -/
inductive Obligor where
  | centralGovernment
  | centralBank
  /-- «einer untergeordneten Gebietskörperschaft … oder einer sonstigen
  öffentlich-rechtlichen Körperschaft». -/
  | publicBody
  | bis
  | imf
  | ecb
  | eu
  | mdb
  /-- A Swiss canton. -/
  | canton
  /-- Anyone else: a company, a financial institution. -/
  | other
  deriving Repr, DecidableEq

/-- **Art. 15a Abs. 1 Bst. c Ziff. 1–8.** -/
def level1Obligor : Obligor → Bool
  | .centralGovernment | .centralBank | .publicBody | .bis | .imf | .ecb | .eu | .mdb
  | .canton => true
  | .other => false

/-- **Art. 15b Abs. 1 Bst. a Ziff. 1–3, 6** (Ziff. 4 and 5 are repealed). -/
def level2Obligor : Obligor → Bool
  | .centralGovernment | .centralBank | .publicBody | .mdb | .canton => true
  | _ => false

/-- Sub-sovereign and other public bodies (Art. 15a Abs. 2bis). Cantons count
among them. -/
def subSovereign : Obligor → Bool
  | .publicBody | .canton => true
  | _ => false

inductive Kind where
  | coinsAndNotes
  /-- Central bank reserves; `withdrawable`: «soweit die Regelung der
  betreffenden Zentralbank ihren Abzug im Liquiditätsstress erlaubt». -/
  | centralBankReserves (withdrawable : Bool)
  | security
  deriving Repr, DecidableEq

/-- What a security is beyond its obligor. -/
inductive Security where
  /-- Debt of, or guaranteed by, the obligor. -/
  | publicDebt
  /-- Art. 15b Abs. 1 Bst. b. -/
  | corporateBond
  /-- Art. 15b Abs. 1 Bst. c. `ownOrAffiliate`: issued by the bank itself or an
  affiliated financial institution; `pfandbriefCentral`: a bond of a
  Pfandbriefzentrale. -/
  | coveredBond (ownOrAffiliate pfandbriefCentral : Bool)
  /-- Anything else (equities, …). -/
  | other
  deriving Repr, DecidableEq

/-- The description of an asset. -/
structure Asset where
  kind : Kind
  marketable : Bool := true
  security : Security := .publicDebt
  obligor : Obligor := .other
  /-- Guaranteed by `obligor` rather than owed by it (Bst. cbis, abis). -/
  guaranteed : Bool := false
  /-- The guarantee is explicit, irrevocable and unconditional, or joint
  liability of several public bodies (Art. 15a Abs. 2 Bst. b). -/
  firmGuarantee : Bool := true
  /-- Risk weight of the security under Anhang 2 (or 3.2) ERV, percent. -/
  riskWeight : Nat := 0
  /-- Risk weight of the central government concerned (Bst. d, Abs. 2bis Bst. a). -/
  sovereignWeight : Nat := 0
  /-- Bst. d: in the local currency, issued in the country where the liquidity
  risk arises or in the bank's home country. -/
  localCurrencyAtRisk : Bool := false
  /-- Bst. dbis: a claim on a canton in francs. -/
  inChf : Bool := true
  /-- Bst. e: a claim on the Confederation or the SNB in foreign currency. -/
  swissInForeignCurrency : Bool := false
  /-- A liability of a financial institution (Anhang 1a) or an affiliate. -/
  financialInstitution : Bool := false
  /-- The exception for promotional lenders set up by a government. -/
  promotionalLender : Bool := false
  /-- Abs. 2bis Bst. b: budget autonomy, power to tax, a government guarantee,
  or institutional arrangements. -/
  autonomy : Bool := true
  /-- Abs. 2bis Bst. c: for a foreign body, foreign law also looks to the
  central government's risk weight. -/
  foreignLawAgrees : Bool := true
  /-- Art. 15b Abs. 3 Bst. a–d: rating class 1 or 2, short-term class 1, an
  equivalent foreign rating, or an equivalent internal assessment. -/
  ratingOk : Bool := false
  /-- Art. 15b Abs. 5: designated by the FINMA as category 2b. -/
  finma2b : Bool := false
  deriving Repr, DecidableEq

inductive Level where
  | one
  | twoA
  | twoB
  deriving Repr, DecidableEq

/-- **Art. 15a Abs. 2 Bst. c and Art. 15b Abs. 2 Bst. b.** «Es handelt sich nicht
um eine Verbindlichkeit eines Finanzinstituts …» except promotional lenders. -/
def notFinancial (a : Asset) : Bool := !a.financialInstitution || a.promotionalLender

/-- **Art. 15a Abs. 1 Bst. c–cbis with Abs. 2.** -/
def publicLevel1 (a : Asset) : Bool :=
  level1Obligor a.obligor && a.riskWeight == 0 && (!a.guaranteed || a.firmGuarantee) &&
    notFinancial a

/-- **Art. 15a Abs. 2bis** (from 2027). «… wenn sie die Voraussetzungen nach
Absatz 2 Buchstaben b und c und zusätzlich die folgenden Voraussetzungen
erfüllen: a. Die übergeordnete Zentralregierung weist ein Risikogewicht von 0
Prozent … auf.» -/
def subSovereignLevel1 (a : Asset) : Bool :=
  subSovereign a.obligor && (!a.guaranteed || a.firmGuarantee) && notFinancial a &&
    a.sovereignWeight == 0 && a.autonomy && a.foreignLawAgrees

/-- **Art. 15a Abs. 1 LiqV.** -/
def isLevel1 (v2027 : Bool) (a : Asset) : Bool :=
  match a.kind with
  | .coinsAndNotes => true
  | .centralBankReserves w => w
  | .security =>
    a.marketable && a.security == .publicDebt &&
      (publicLevel1 a ||
       (v2027 && subSovereignLevel1 a) ||
       -- Bst. d
       ((a.obligor == .centralGovernment || a.obligor == .centralBank) && !a.guaranteed &&
          a.localCurrencyAtRisk && a.sovereignWeight > 0) ||
       -- Bst. dbis
       (v2027 && a.obligor == .canton && !a.guaranteed && a.inChf) ||
       -- Bst. e
       a.swissInForeignCurrency)

/-- **Art. 15b Abs. 1–3 LiqV.** -/
def isLevel2a (a : Asset) : Bool :=
  a.kind == .security && a.marketable &&
    match a.security with
    | .publicDebt => level2Obligor a.obligor && a.riskWeight ≤ 20 && notFinancial a
    | .corporateBond => !a.financialInstitution && a.ratingOk
    | .coveredBond own central => (!own || central) && a.ratingOk
    | .other => false

/-- **Art. 15b Abs. 5 Bst. b.** Designated by the FINMA and «nicht von einem
Finanzinstitut … emittiert». -/
def isLevel2b (a : Asset) : Bool := a.kind == .security && a.finma2b && !a.financialInstitution

/-- The best category an asset reaches. -/
def level (v2027 : Bool) (a : Asset) : Option Level :=
  if isLevel1 v2027 a then some .one
  else if isLevel2a a then some .twoA
  else if isLevel2b a then some .twoB
  else none

private theorem widen (m x s d c e : Bool)
    (h : (m && (x || (false && s) || d || (false && c) || e)) = true) :
    (m && (x || (true && s) || d || (true && c) || e)) = true := by
  revert h; cases m <;> cases x <;> cases s <;> cases d <;> cases c <;> cases e <;> decide

/-- **The 2027 text only widens category 1.** -/
theorem widening_2027 (a : Asset) (h : isLevel1 false a = true) : isLevel1 true a = true := by
  cases a with
  | mk k =>
    cases k with
    | coinsAndNotes => rfl
    | centralBankReserves w => simpa [isLevel1] using h
    | security => exact widen _ _ _ _ _ _ h

/-- A canton's franc bond with a risk weight of 20 %: category 2a under the text of
2025, category 1 under that of 2027 (Bst. dbis). -/
example : level false ⟨.security, true, .publicDebt, .canton, false, true, 20, 0, false, true,
    false, false, false, true, true, false, false⟩ = some .twoA := by decide
example : level true ⟨.security, true, .publicDebt, .canton, false, true, 20, 0, false, true,
    false, false, false, true, true, false, false⟩ = some .one := by decide

/-- A bank's own debt is never HQLA, however it is rated, unless a promotional
lender issued it or it is a covered bond. -/
theorem bank_debt_not_level1 (v : Bool) (a : Asset) (hk : a.kind = .security)
    (hf : a.financialInstitution = true) (hp : a.promotionalLender = false)
    (hs : a.swissInForeignCurrency = false) (hc : a.obligor ≠ .canton)
    (hl : a.localCurrencyAtRisk = false) : isLevel1 v a = false := by
  have h1 : publicLevel1 a = false := by simp [publicLevel1, notFinancial, hf, hp]
  have h2 : subSovereignLevel1 a = false := by simp [subSovereignLevel1, notFinancial, hf, hp]
  simp [isLevel1, hk, h1, h2, hs, hc, hl]

theorem bank_debt_not_level2 (a : Asset) (hf : a.financialInstitution = true)
    (hp : a.promotionalLender = false) (hs : a.security = .publicDebt ∨ a.security = .corporateBond) :
    isLevel2a a = false ∧ isLevel2b a = false := by
  constructor
  · unfold isLevel2a
    rcases hs with hs | hs <;> simp [hs, notFinancial, hf, hp]
  · simp [isLevel2b, hf]

/-- **Art. 15b Abs. 4 and 6.** Valuation: category 2a at market value less 15 %,
category 2b less at least 50 % (`extra` is a higher haircut set by the FINMA,
percentage points above 50). -/
def value (l : Level) (marketValue : CHF) (extra : Nat := 0) : CHF :=
  match l with
  | .one => marketValue
  | .twoA => marketValue * 85 / 100
  | .twoB => marketValue * (50 - min extra 50) / 100

theorem value_le (l : Level) (m : CHF) (e : Nat) : value l m e ≤ m := by
  cases l <;> simp only [value]
  · exact Nat.le_refl _
  · exact Nat.div_le_of_le_mul (by omega)
  · apply Nat.div_le_of_le_mul
    have := Nat.mul_le_mul_left m (show 50 - min e 50 ≤ 100 by omega)
    omega

/-- Every provision cited in this module is in force (the 2027 additions from
1 January 2027). -/
theorem hqla_provisions_in_force :
    SwissLaw.Gen.LiqV.act.allInForce
      [("15a", "1"), ("15a", "2"), ("15b", "1"), ("15b", "2"), ("15b", "3"), ("15b", "4"),
       ("15b", "5"), ("15b", "6")] = true ∧
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce [("15a", "1"), ("15a", "2"), ("15a", "2bis")]
      = true := by
  constructor <;> decide +kernel

end SwissLaw.LiqV.Hqla
