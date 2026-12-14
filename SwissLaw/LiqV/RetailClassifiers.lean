import SwissLaw.Money
import SwissLaw.LiqV.Outflows
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# Special retail funding as classifiers — LiqV-FINMA Art. 44, 45, 48, 49, 51

ROADMAP 37. Five rules of the LiqV-FINMA (in force from 1 January 2027) that
move a funding item into another outflow class of Anhang 2 LiqV, or change the
maturity it is reported with: deposits under notice (Art. 44), structured
products (Art. 45), early withdrawal (Art. 48), precious-metal accounts (Art.
49), medium-term notes (Art. 51).

The class for an ordinary retail deposit of the same client is an input (`as`
in the text, «der gleichen Kategorie»): `SwissLaw.LiqV.Lcr.retailLines` gives it.
-/

namespace SwissLaw.LiqV.RetailClassifiers

open SwissLaw.LiqV.Lcr

/-- The retail outflow classes of Anhang 2 Ziff. 1. -/
def isRetail : Outflow → Bool
  | .retailStable | .retailLessStable | .retailLarge => true
  | _ => false

/-! ## Deposits under notice (Art. 44) -/

/-- **Art. 44 Abs. 1–2 LiqV-FINMA.** Retail deposits under notice falling due
within 30 days are «sonstige vertragliche Mittelabflüsse nach Anhang 2 Ziffer
13 LiqV», unless the bank shows its audit firm «dass in der Vergangenheit die
Kundinnen und Kunden gekündigte Einlagen nur zu einem geringen Teil abgezogen
haben und mit den Kundinnen und Kunden keine Auszahlung an eine andere Bank
vereinbart ist»; then they go into the class of a term deposit due within 30
days (`termClass`). -/
def noticed (lowWithdrawalShown noPayoutElsewhere : Bool) (termClass : Outflow) : Outflow :=
  if lowWithdrawalShown && noPayoutElsewhere then termClass else .otherContractual

theorem noticed_le (a b : Bool) (t : Outflow) (ht : isRetail t = true) :
    rate (noticed a b t) ≤ rate .otherContractual := by
  unfold noticed; split
  · cases t <;> simp [isRetail] at ht <;> decide
  · exact Nat.le_refl _

/-! ## Structured products (Art. 45) -/

/-- **Art. 45 LiqV-FINMA.** Structured products may be treated as retail
deposits, «in Abweichung von Anhang 2 Ziffer 2.6 LiqV», if «a. sie
ausschliesslich Privatkundinnen und Privatkunden zum Verkauf angeboten werden
und in Depots von Privatkundinnen und Privatkunden gehalten werden; und b. der
beizulegende Zeitwert (Fair Value) des strukturierten Produktes zur Berechnung
des Abflusses herangezogen wird.» Otherwise unsecured debt (Ziff. 2.6). -/
def structured (retailOnly fairValueUsed : Bool) (retailClass : Outflow) : Outflow :=
  if retailOnly && fairValueUsed then retailClass else .unsecuredDebt

/-! ## Early withdrawal (Art. 48) -/

/-- **Art. 48 LiqV-FINMA.** If a bank lets depositors withdraw early against the
contract, «so ist die gesamte Kategorie dieser Einlagen als Sichteinlage und
nicht entsprechend der vereinbarten Laufzeit zu betrachten»; not if it does so
«nur in Härtefällen». Returns the residual days to report. -/
def reportedDays (allowsEarly hardshipOnly : Bool) (contractualDays : Nat) : Nat :=
  if allowsEarly && !hardshipOnly then 0 else contractualDays

/-- A practice of early withdrawal pulls every deposit of the category into the
30-day horizon. -/
theorem early_within_30 (d : Nat) : reportedDays true false d ≤ 30 := by
  simp [reportedDays]

/-! ## Precious-metal accounts (Art. 49) -/

/-- **Art. 49 LiqV-FINMA.** Precious-metal accounts «sind wie Spar- oder
Sichteinlagen zu behandeln. Sie können von den innert 30 Kalendertagen fälligen
Einlagen ausgeschlossen werden, wenn: a. die Abwicklung physisch erfolgt; oder
b. die Kundin oder der Kunde: 1. eine Barauszahlung … erst erhält, nachdem die
Bank die Edelmetallposition … verkauft hat, und 2. keinen vertraglichen Anspruch
auf Barauszahlung zum festgelegten Edelmetallkurs hat.» -/
def metalExcluded (physical cashAfterSale noFixedPriceClaim : Bool) : Bool :=
  physical || (cashAfterSale && noFixedPriceClaim)

/-- The outflow line of a precious-metal account: none if excluded, otherwise
the class of a savings or demand deposit of the same client. -/
def metalLine (physical cashAfterSale noFixedPriceClaim : Bool) (depositClass : Outflow)
    (amount : CHF) : List (Outflow × CHF) :=
  if metalExcluded physical cashAfterSale noFixedPriceClaim then [] else [(depositClass, amount)]

/-! ## Medium-term notes (Art. 51) -/

/-- **Art. 51 LiqV-FINMA.** «Kassenobligationen und andere Schuldverschreibungen
mit einer Restlaufzeit von bis zu 30 Kalendertagen können als Einlagen von
Privatkundinnen und Privatkunden nach Anhang 2 Ziffer 1.1.2 oder 1.2 LiqV
erfasst werden, wenn: a. diese ausschliesslich an Privatkundinnen und
Privatkunden verkauft wurden und in Depots von Privatkundinnen und Privatkunden
gehalten werden; und b. sichergestellt ist, dass diese nicht von anderen Parteien
als Privatkundinnen und Privatkunden gekauft und gehalten werden können.»
Otherwise unsecured debt (Ziff. 2.6). `large`: the holder's deposits exceed
1,5 million francs (Ziff. 1.2). -/
def note (days : Nat) (retailOnly ensured large : Bool) : Option Outflow :=
  if days > 30 then none
  else if retailOnly && ensured then some (if large then .retailLarge else .retailLessStable)
  else some .unsecuredDebt

/-- **A note is never a stable deposit**: Art. 51 names Ziff. 1.1.2 and 1.2, not
Ziff. 1.1.1. Its rate is at least 10 %. -/
theorem note_not_stable (d : Nat) (r e l : Bool) (o : Outflow) (h : note d r e l = some o) :
    o ≠ .retailStable ∧ 1000 ≤ rate o := by
  unfold note at h
  split at h
  · simp at h
  · split at h
    · cases l <;> simp at h <;> subst h <;> decide
    · simp at h; subst h; decide

/-- Every provision cited in this module is in force from 2027. -/
theorem classifiers_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.LiqV_FINMA.act.allInForce
      [("44", "1"), ("44", "2"), ("45", ""), ("48", "1"), ("48", "2"), ("49", ""), ("51", "")]
      = true := by
  decide +kernel

end SwissLaw.LiqV.RetailClassifiers
