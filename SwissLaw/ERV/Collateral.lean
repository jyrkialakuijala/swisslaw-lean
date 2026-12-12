import SwissLaw.Money
import SwissLaw.Gen.KreV_FINMA

/-!
# Financial collateral — KreV-FINMA Art. 85–101 and Anhang 3

ROADMAP 27. Two ways a bank may take financial collateral into account (Art. 61
ERV):

* the simple approach (Art. 85–91): the secured part takes the risk weight of
  the collateral, at least 20 %, with 0 % and 10 % for named cases;
* the comprehensive approach (Art. 92–101): the exposure is reduced by the
  collateral after haircuts.

Haircuts are in tenths of a percent (0,5 % = 5).
-/

namespace SwissLaw.ERV.Collateral

/-! ## Simple approach (Art. 86–89) -/

/-- **Art. 88 KreV-FINMA.** «Als wesentliche Marktteilnehmer gelten: a.
Zentralregierungen, Zentralbanken, supranationale Organisationen und
öffentlich-rechtliche Körperschaften; b. Banken und kontoführende
Wertpapierhäuser; …» -/
inductive Participant where
  | sovereign
  | bank
  /-- Bst. c: other financial firms with a 20 % weight under the SA-BIZ. -/
  | financial (weight20 : Bool)
  /-- Bst. d: collective investment schemes under capital or leverage limits. -/
  | regulatedFund (limited : Bool)
  | pensionFund
  | qccp
  | other
  deriving Repr, DecidableEq

def Participant.core : Participant → Bool
  | .sovereign | .bank | .pensionFund | .qccp => true
  | .financial w => w
  | .regulatedFund l => l
  | .other => false

/-- **Art. 89 KreV-FINMA.** The eight conditions of a qualified repo, Bst. a–h. -/
structure Repo where
  /-- Bst. a: both legs cash or 0 % government paper. -/
  zeroWeightOrCash : Bool
  /-- Bst. b. -/
  sameCurrency : Bool
  /-- Bst. c: overnight, or daily valuation and margin. -/
  overnightOrDaily : Bool
  /-- Bst. d: liquidation within four business days of a missed margin call. -/
  liquidationWithin : Nat
  /-- Bst. e–h: settlement system, documentation, termination, enforceability. -/
  systemDocumentationEnforceable : Bool
  deriving Repr, DecidableEq

def Repo.qualified (r : Repo) : Bool :=
  r.zeroWeightOrCash && r.sameCurrency && r.overnightOrDaily && r.liquidationWithin ≤ 4 &&
    r.systemDocumentationEnforceable

/-- What secures the position, for Art. 86–87. -/
inductive Secured where
  /-- Art. 87 Abs. 1 Bst. a / Abs. 2 Bst. a: a repo with `counterparty`. -/
  | repo (r : Repo) (counterparty : Participant)
  /-- Art. 87 Abs. 1 Bst. b: cash or own notes at the lending bank. -/
  | ownCash
  /-- Art. 87 Abs. 1 Bst. c: 0 % government paper, after a 20 % discount. -/
  | zeroWeightPaperDiscounted
  /-- Art. 87 Abs. 1 Bst. d / Abs. 2 Bst. b: an OTC derivative, daily valued,
  with cash (`cash = true`) or 0 % government paper. -/
  | otcDaily (cash : Bool)
  /-- Anything else: the weight of the collateral instrument, in percent. -/
  | instrument (weightPct : Nat)
  deriving Repr, DecidableEq

/-- **Art. 86–87 KreV-FINMA.** The weight of the secured part, in percent.
Art. 86 Abs. 1: «mindestens 20 Prozent, ausser wenn ein spezifisches
Risikogewicht nach Artikel 87 zur Anwendung kommt»; Abs. 2: the weight of the
collateral. Art. 87 applies only if the secured part and the collateral «auf die
gleiche Währung lauten». -/
def simpleWeight (sameCurrency : Bool) : Secured → Nat
  | .repo r p =>
    if sameCurrency && r.qualified then (if p.core then 0 else 10) else 20
  | .ownCash => if sameCurrency then 0 else 20
  | .zeroWeightPaperDiscounted => if sameCurrency then 0 else 20
  | .otcDaily cash => if sameCurrency then (if cash then 0 else 10) else 20
  | .instrument w => max 20 w

/-- Without a specific weight of Art. 87, never below 20 %. -/
theorem floor_twenty (w : Nat) (cur : Bool) : 20 ≤ simpleWeight cur (.instrument w) :=
  Nat.le_max_left _ _

/-- A currency mismatch always loses the specific weights. -/
theorem mismatch_twenty (s : Secured) (h : ∀ w, s ≠ .instrument w) : simpleWeight false s = 20 := by
  cases s with
  | instrument w => exact absurd rfl (h w)
  | _ => simp [simpleWeight]

/-! ## Comprehensive approach: haircuts (Art. 94, Anhang 3 Ziff. 4) -/

/-- The issuer columns of Ziff. 4. -/
inductive Issuer where
  | sovereign
  | other
  | securitisation
  deriving Repr, DecidableEq

/-- Residual-maturity bands of Ziff. 4.1–4.2: «≤ 1 Jahr», «> 1 Jahr, ≤ 3 Jahre»,
«> 3 Jahre, ≤ 5 Jahre», «> 5 Jahre, ≤ 10 Jahre», «> 10 Jahre». -/
def maturityBand (days : Nat) : Nat :=
  if days ≤ 365 then 0 else if days ≤ 3 * 365 then 1 else if days ≤ 5 * 365 then 2
  else if days ≤ 10 * 365 then 3 else 4

/-- The collateral rows of Ziff. 4. -/
inductive Kind where
  /-- 4.1: rating classes 1 and 2. -/
  | debtHigh
  /-- 4.2: rating classes 3 and 4, and unrated bank bonds. -/
  | debtMedium
  /-- 4.3: rating class 5. -/
  | debtLow
  /-- 4.4: equities in a main index, convertibles, gold. -/
  | mainIndexEquityOrGold
  /-- 4.5: other listed equities and other collateral. -/
  | otherListed
  /-- 4.7: cash in the same currency, own notes, fiduciary deposits. -/
  | cash
  deriving Repr, DecidableEq

/-- **Anhang 3 Ziff. 4 KreV-FINMA.** Standard haircut, in tenths of a percent;
`none` where the table says «Nicht anerkannt».

Reading adopted [KreV-FINMA Anhang 3 Ziff. 4]: the published table merges cells. For sovereigns and
securitisations it gives three values over the five maturity bands (4.1: «0,5 %
2 % 4 %»; 4.2: «1 % 3 % 6 %»; 4.1 securitisations «2 % 8 % 16 %», 4.2 «4 %
12 % 24 %»), read as up to one year, over one and up to five years, and over five
years, the bands of the Basel table it follows. The column of other issuers
gives five values («1 % 3 % 4 % 6 % 12 %» and «2 % 4 % 6 % 12 % 20 %»). -/
def byBand (k : Kind) (i : Issuer) (b : Nat) : Option Nat :=
  let three (x y z : Nat) := if b = 0 then x else if b ≤ 2 then y else z
  match k, i with
  | .debtHigh, .sovereign => some (three 5 20 40)
  | .debtHigh, .other => some ([10, 30, 40, 60, 120].getD b 120)
  | .debtHigh, .securitisation => some (three 20 80 160)
  | .debtMedium, .sovereign => some (three 10 30 60)
  | .debtMedium, .other => some ([20, 40, 60, 120, 200].getD b 200)
  | .debtMedium, .securitisation => some (three 40 120 240)
  | .debtLow, .sovereign => some 150
  | .debtLow, _ => none
  | .mainIndexEquityOrGold, _ => some 200
  | .otherListed, _ => some 300
  | .cash, _ => some 0

def haircut (k : Kind) (i : Issuer) (days : Nat) : Option Nat := byBand k i (maturityBand days)

theorem band_cases (d : Nat) :
    maturityBand d = 0 ∨ maturityBand d = 1 ∨ maturityBand d = 2 ∨ maturityBand d = 3 ∨
      maturityBand d = 4 := by
  unfold maturityBand; repeat' split
  all_goals omega

theorem band_mono {d e : Nat} (h : d ≤ e) : maturityBand d ≤ maturityBand e := by
  unfold maturityBand; repeat' split
  all_goals omega

/-- **Art. 94 Abs. 2.** «Bei Währungsinkongruenz zwischen Forderung und Sicherheit
gilt ein zusätzlicher Sicherheitsabschlag von 8 Prozent.» -/
def fxHaircut (mismatch : Bool) : Nat := if mismatch then 80 else 0

/-- Longer maturities never get a lower haircut, for every row and column. -/
theorem haircut_mono (k : Kind) (i : Issuer) {d e : Nat} (h : d ≤ e) :
    (haircut k i d).getD 0 ≤ (haircut k i e).getD 0 := by
  have hb := band_mono h
  unfold haircut
  rcases band_cases d with hd | hd | hd | hd | hd <;>
  rcases band_cases e with he | he | he | he | he <;>
  (rw [hd] at hb; rw [he] at hb; rw [hd, he]) <;>
  first | (exfalso; omega) | (cases k <;> cases i <;> decide)

/-- Lower credit quality never gets a lower haircut. -/
theorem haircut_quality (i : Issuer) (d : Nat) :
    (haircut .debtHigh i d).getD 0 ≤ (haircut .debtMedium i d).getD 0 := by
  unfold haircut
  rcases band_cases d with hd | hd | hd | hd | hd <;> rw [hd] <;> cases i <;> decide

/-! ## Holding periods (Art. 96) -/

/-- The transaction, for Art. 96 Abs. 1. -/
inductive Transaction where
  | repo
  | capitalMarketOrDerivative
  /-- Abs. 1 Bst. c: more than 5000 trades in the last quarter, or illiquid
  collateral or hard-to-replace derivatives. -/
  | largeOrIlliquid
  /-- Abs. 3: secured loans, revalued daily. -/
  | securedLoan
  deriving Repr, DecidableEq

/-- **Art. 96 KreV-FINMA.** «a. 5 Geschäftstage für Repo- und repoähnliche
Geschäfte; b. 10 Geschäftstage für andere Kapitalmarkttransaktionen …; c. 20
Geschäftstage für …»; Abs. 3: 20 days for secured loans; Abs. 2: doubled after
more than two margin disputes in the last two quarters. -/
def holdingPeriod (t : Transaction) (disputes : Nat) : Nat :=
  let base := match t with
    | .repo => 5
    | .capitalMarketOrDerivative => 10
    | .largeOrIlliquid | .securedLoan => 20
  if disputes > 2 then 2 * base else base

/-! ## Exposure after mitigation (Anhang 3 Ziff. 2) -/

/-- **Anhang 3 Ziff. 2 KreV-FINMA.** The legend names «E* | Position nach
Risikominderung durch finanzielle Sicherheiten», «E», «He», «C», «Hc» and «Hfx».

Reading adopted [KreV-FINMA Anhang 3 Ziff. 2]: the formula itself is an image in the source; it is read as the
Basel formula E* = max(0, E·(1 + He) − C·(1 − Hc − Hfx)). Haircuts in tenths of
a percent; rounded up. -/
def adjustedExposure (e he c hc hfx : Nat) : Nat :=
  let gross := e * (1000 + he)
  let cover := c * (1000 - min 1000 (hc + hfx))
  (gross - cover + 999) / 1000

theorem adjusted_ge_uncovered (e he c hc hfx : Nat) : e - c ≤ adjustedExposure e he c hc hfx := by
  dsimp only [adjustedExposure]
  have : c * (1000 - min 1000 (hc + hfx)) ≤ c * 1000 := Nat.mul_le_mul_left _ (by omega)
  have : e * 1000 ≤ e * (1000 + he) := Nat.mul_le_mul_left _ (by omega)
  omega

/-- A loan of 1 million secured by 1 million of a AA government bond of three
years in another currency: 2 % and 8 % haircuts leave 100 000 uncovered. -/
example : adjustedExposure 1000000 0 1000000 ((haircut .debtHigh .sovereign (3 * 365)).getD 0)
    (fxHaircut true) = 100000 := by decide

/-- Every provision cited in this module is in force. -/
theorem collateral_provisions_in_force :
    SwissLaw.Gen.KreV_FINMA.act.allInForce
      [("86", "1"), ("86", "2"), ("87", "1"), ("87", "2"), ("88", ""), ("89", ""),
       ("94", "1"), ("94", "2"), ("96", "1"), ("96", "2"), ("96", "3")]
      = true := by
  decide +kernel

end SwissLaw.ERV.Collateral
