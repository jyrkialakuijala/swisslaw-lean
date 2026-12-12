import SwissLaw.Money
import SwissLaw.Gen.KKV
import SwissLaw.Gen.KKV_FINMA

/-!
# The numeric rules of the KKV-FINMA

ROADMAP 54. The KKV-FINMA rules that are numbers rather than descriptions:

* securities lending and repos: at most half of a holding if recall needs
  notice, all of it if recall is same or next banking day (Art. 6, 15);
  collateral at least 100 % (Art. 7 Abs. 4);
* total exposure of securities funds under the commitment approach II: net
  assets plus the absolute amounts, against 100 % for derivatives, 200 %
  overall, 210 % with temporary borrowing (KKV Art. 72 Abs. 3, KKV-FINMA Art.
  35);
* the model approach: VaR at 99 %, 20 trading days, 250 days of history,
  at most twice the reference portfolio's VaR, more than six outliers in 250
  backtests to be reported (Art. 38–41);
* cover of payment obligations, with a haircut of at least 15 % on shares
  (Art. 45);
* collateral: at most 20 % of net asset value per issuer, stress tests above
  30 % (Art. 52);
* how often prices are published (Art. 106).
-/

namespace SwissLaw.KAG.FundRisk

open SwissLaw

/-- `x` is at most `p` percent of `t`. -/
def atMost (p x t : Nat) : Bool := decide (100 * x ≤ p * t)

/-! ## Lending and repos (Art. 6, 7, 15) -/

/-- **KKV-FINMA Art. 6 Abs. 1–2 and Art. 15 Abs. 1.** With a notice period «nicht
mehr als 50 Prozent» of the lendable holding of one kind; with recall «noch am
gleichen oder am nächsten Bankwerktag», all of it. -/
def maxLendable (holding : Nat) (recallNextDay : Bool) : Nat :=
  if recallNextDay then holding else holding / 2

/-- **Art. 7 Abs. 4 Bst. a.** Collateral «jederzeit jedoch mindestens 100 Prozent
des Verkehrswerts der ausgeliehenen Effekten». -/
def collateralOk (collateral lentValue : CHF) : Bool := decide (lentValue ≤ collateral)

/-! ## Total exposure (KKV Art. 72 Abs. 3, KKV-FINMA Art. 35) -/

/-- **KKV-FINMA Art. 35 Abs. 3.** The total exposure is «dem Grundengagement aus
dem Nettofondsvermögen» plus the absolute amounts of derivatives (not netted,
or after netting under Art. 36) and of investment techniques. Amounts signed. -/
def totalExposure (nav : CHF) (amounts : List Int) : Nat :=
  nav + (amounts.map Int.natAbs).foldr (· + ·) 0

/-- The derivative part alone. -/
def derivativeExposure (amounts : List Int) : Nat := (amounts.map Int.natAbs).foldr (· + ·) 0

/-- **KKV Art. 72 Abs. 3.** Derivatives at most 100 % of net assets, total
exposure at most 200 %, or 210 % with temporary borrowing of up to 10 %. -/
def exposureOk (nav : CHF) (amounts : List Int) (borrowing : CHF) : Bool :=
  atMost 100 (derivativeExposure amounts) nav && atMost 10 borrowing nav &&
    atMost (if borrowing > 0 then 210 else 200) (totalExposure nav amounts + borrowing) nav

/-- A short future does not offset a long one in the gross figure: two
opposite futures of 60 each on a fund of 100 use 120 % of derivatives. -/
theorem opposite_not_netted :
    derivativeExposure [60, -60] = 120 ∧ exposureOk 100 [60, -60] 0 = false := by decide

/-- Net assets plus at most 100 % of derivatives never exceed 200 %: the
overall ceiling of Art. 72 Abs. 3 adds nothing to the derivative one unless
investment techniques or borrowing are counted too. -/
theorem total_follows (nav : CHF) (as : List Int)
    (h : atMost 100 (derivativeExposure as) nav = true) :
    atMost 200 (totalExposure nav as) nav = true := by
  have h := of_decide_eq_true h
  unfold derivativeExposure at h
  exact decide_eq_true (by unfold totalExposure; omega)

/-! ## Model approach (Art. 38–41) -/

/-- **Art. 39 Abs. 2.** The fixed parameters. -/
structure VarParams where
  confidencePercent : Nat := 99
  holdingDays : Nat := 20
  historyDays : Nat := 250
  deriving Repr, DecidableEq

/-- **Art. 39 Abs. 5.** A different setting needs FINMA's prior consent. -/
def VarParams.standard (p : VarParams) : Bool :=
  p.confidencePercent == 99 && p.holdingDays == 20 && decide (250 ≤ p.historyDays)

/-- **Art. 38 Abs. 4.** «Der VaR eines Effektenfonds darf das Doppelte des VaR des
zu diesem Effektenfonds gehörenden Vergleichsportefeuilles zu keiner Zeit
überschreiten». Art. 40 Abs. 6: an absolute limit agreed with FINMA instead. -/
def varOk (fundVar : Nat) : (Option Nat ⊕ Nat) → Bool
  | .inl (some refVar) => decide (fundVar ≤ 2 * refVar)
  | .inl none => false
  | .inr absolute => decide (fundVar ≤ absolute)

/-- **Art. 41 Abs. 3 and 5.** Over the last 250 observations, «mehr als sechs
Ausreisser» call for further clarification and notice to the audit firm and
FINMA. `losses` and `var1d` pair each day's loss with that day's 1-day VaR. -/
def outliers (days : List (Nat × Nat)) : Nat :=
  ((days.take 250).filter fun d => d.1 > d.2).length

def mustNotify (days : List (Nat × Nat)) : Bool := decide (6 < outliers days)

theorem six_tolerated :
    mustNotify (List.replicate 6 (2, 1) ++ List.replicate 244 (0, 1)) = false ∧
    mustNotify (List.replicate 7 (2, 1) ++ List.replicate 243 (0, 1)) = true := by decide

/-- Outliers older than 250 observations do not count. -/
theorem old_outliers_drop :
    mustNotify (List.replicate 250 (0, 1) ++ List.replicate 10 (2, 1)) = false := by decide

/-! ## Cover of payment obligations (Art. 45) -/

/-- Assets offered as cover. -/
inductive CoverAsset where
  /-- Art. 34 Abs. 5: cash-like means. -/
  | cashLike (value : CHF)
  /-- Art. 45 Abs. 2 Bst. a: bonds above twelve months, high credit quality. -/
  | longBond (value : CHF)
  /-- Bst. b: listed shares, with the haircut chosen in percent. -/
  | share (value : CHF) (haircutPercent : Nat)
  deriving Repr

inductive Approach where
  | commitmentI
  | commitmentII
  | model
  deriving Repr, DecidableEq

/-- **Art. 45 Abs. 1–4.** What a cover asset counts for. Under the commitment
approach I only cash-like means count; shares count with a haircut that «muss
mindestens 15 Prozent betragen»; a lower haircut chosen is raised to 15. -/
def CoverAsset.counts (a : Approach) : CoverAsset → CHF
  | .cashLike v => v
  | .longBond v => if a == .commitmentI then 0 else v
  | .share v h => if a == .commitmentI then 0 else v * (100 - max h 15) / 100

def covered (a : Approach) (obligation : CHF) (assets : List CoverAsset) : Bool :=
  decide (obligation ≤ (assets.map (·.counts a)).foldr (· + ·) 0)

theorem share_haircut :
    CoverAsset.counts .model (.share 1000 5) = 850 ∧ CoverAsset.counts .model (.share 1000 30) = 700 ∧
    CoverAsset.counts .commitmentI (.share 1000 30) = 0 := by decide

/-! ## Collateral management (Art. 52) -/

/-- **Art. 52 Bst. a.** Issuer diversification «erreicht, wenn die von einem
einzelnen Emittenten gehaltenen Sicherheiten nicht mehr als 20 Prozent des
Nettoinventarwerts entsprechen». -/
def collateralDiversified (byIssuer : List CHF) (nav : CHF) : Bool := byIssuer.all (atMost 20 · nav)

/-- **Art. 52 Bst. d.** Liquidity stress tests «für mehr als 30 Prozent des
Fondsvermögens». -/
def stressTestsRequired (collateral fundAssets : CHF) : Bool := !atMost 30 collateral fundAssets

/-! ## Publication of prices (Art. 106) -/

inductive Fund where
  | securities
  | other
  | realEstate
  /-- KKV Art. 109 Abs. 3: redemption at any time restricted. -/
  | restrictedRedemption
  deriving Repr, DecidableEq

/-- **Art. 106 Abs. 2–3.** Publications per month at the least, besides each
issue and redemption. -/
def minPublicationsPerMonth : Fund → Nat
  | .securities | .other => 2
  | .realEstate | .restrictedRedemption => 1

/-- Every provision cited in this module is in force. -/
theorem fund_risk_provisions_in_force :
    SwissLaw.Gen.KKV_FINMA.act.allInForce
      [("6", "1"), ("6", "2"), ("7", "4"), ("15", "1"), ("35", "3"), ("38", "4"), ("39", "2"),
       ("39", "5"), ("40", "6"), ("41", "3"), ("41", "5"), ("45", "1"), ("45", "2"), ("45", "4"),
       ("52", ""), ("106", "2"), ("106", "3")] = true ∧
    SwissLaw.Gen.KKV.act.allInForce [("72", "3")] = true := by
  constructor <;> decide +kernel

end SwissLaw.KAG.FundRisk
