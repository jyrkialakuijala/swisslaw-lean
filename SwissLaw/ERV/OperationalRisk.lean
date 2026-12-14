import SwissLaw.Money
import SwissLaw.Gen.ERV

/-!
# Operational risk — ERV Art. 90–94

The standardised approach for operational risk (ROADMAP 16): the business
indicator component in three brackets (Art. 92c), the internal loss multiplier
of one for smaller banks and for banks whose loss data fall short (Art. 92d), the
loss component (Art. 93a Abs. 1), and the minimum capital as their product
(Art. 91).

Not modelled: the formulas of Anhang 5a for the three parts of the business
indicator and for the multiplier computed from loss data. In the source text
they are images and do not appear. The business indicator, and a multiplier
computed from loss data, are therefore *inputs*.
-/

namespace SwissLaw.ERV.OperationalRisk

/-- The thresholds of Art. 92c, in francs: «1,25 Milliarden Franken» and «37,5
Milliarden Franken». -/
def lower : CHF := 1250000000
def upper : CHF := 37500000000

/-- **Art. 92c ERV.** The business indicator component is the sum of «12 Prozent
multipliziert mit dem Betrag des Geschäftsindikators bis maximal 1,25 Milliarden
Franken», 15 % of the part above that up to 37.5 billion, and 18 % of the part
above 37.5 billion. In francs, rounded down at the end. -/
def bic (bi : CHF) : CHF :=
  (12 * min bi lower + 15 * (min bi upper - lower) + 18 * (bi - upper)) / 100

/-- The component never falls when the indicator rises. -/
theorem bic_mono {a b : CHF} (h : a ≤ b) : bic a ≤ bic b := by
  unfold bic lower upper
  apply Nat.div_le_div_right
  have h1 := Nat.min_le_left a 1250000000
  have h2 := Nat.min_le_right a 1250000000
  have h3 := Nat.min_le_left b 1250000000
  have h4 := Nat.min_le_right b 1250000000
  have h5 := Nat.min_le_left a 37500000000
  have h6 := Nat.min_le_right a 37500000000
  have h7 := Nat.min_le_left b 37500000000
  have h8 := Nat.min_le_right b 37500000000
  have e1 : min a 1250000000 = a ∨ min a 1250000000 = 1250000000 := by omega
  have e2 : min b 1250000000 = b ∨ min b 1250000000 = 1250000000 := by omega
  have e3 : min a 37500000000 = a ∨ min a 37500000000 = 37500000000 := by omega
  have e4 : min b 37500000000 = b ∨ min b 37500000000 = 37500000000 := by omega
  omega

/-- At the thresholds: 150 million at 1.25 billion; 150 million plus 15 % of
36.25 billion (5.4375 billion) at 37.5 billion. -/
example : bic 1250000000 = 150000000 := by decide
example : bic 37500000000 = 5587500000 := by decide
example : bic 40000000000 = 6037500000 := by decide

/-- How the multiplier is obtained (Art. 92d). -/
inductive Multiplier where
  /-- From internal loss data, by the formula of Anhang 5a: an *assessment*
  input, in thousandths. -/
  | fromLosses (permille : Nat)
  /-- Equal to one. -/
  | one
  deriving Repr, DecidableEq

/-- **Art. 92d ERV.** Above 1.25 billion the multiplier must come from loss data
(Abs. 1), unless the data fall short of Art. 93–94, in which case it is one (Abs.
5). Up to 1.25 billion it «ist der interne Verlustmultiplikator gleich eins» (Abs. 4), unless the bank computes it
from loss data with FINMA's approval.

Reading adopted [ERV Art. 92d Abs. 5]: Abs. 5 lets FINMA set a higher multiplier «im Einzelfall»; that
discretion is not modelled. -/
def multiplier (bi : CHF) (dataMeetRequirements approvedToUseLosses : Bool)
    (computed : Nat) : Multiplier :=
  if bi > lower then
    if dataMeetRequirements then .fromLosses computed else .one
  else if approvedToUseLosses && dataMeetRequirements then .fromLosses computed
  else .one

def Multiplier.permille : Multiplier → Nat
  | .fromLosses p => p
  | .one => 1000

/-- A bank at or below the first threshold without approval has a multiplier of
one, whatever its losses. -/
theorem small_bank_one (bi : CHF) (h : bi ≤ lower) (d : Bool) (c : Nat) :
    multiplier bi d false c = .one := by
  unfold multiplier; simp [Nat.not_lt.mpr h]

/-- Loss data that fall short give a multiplier of one under the rule as modelled: Art. 92d
Abs. 5 ERV (SR 952.03, version of 24 January 2025), first sentence. The second sentence,
«Die FINMA kann im Einzelfall einen internen Verlustmultiplikator höher als eins verlangen»,
is left out of `multiplier`, so one is the statutory default and not an upper bound. -/
theorem shortfall_one (bi : CHF) (a : Bool) (c : Nat) :
    multiplier bi false a c = .one := by
  unfold multiplier; split <;> simp

/-- **Art. 91 ERV.** «aus der Multiplikation der Geschäftsindikatorkomponente
mit dem internen Verlustmultiplikator»: in francs, rounded up. -/
def minimumCapital (bi : CHF) (m : Multiplier) : CHF :=
  (bic bi * m.permille + 999) / 1000

theorem minimumCapital_one (bi : CHF) : minimumCapital bi .one = bic bi := by
  simp only [minimumCapital, Multiplier.permille]
  generalize bic bi = x
  omega

/-- **Art. 93 Abs. 1 Bst. d ERV.** Only loss events whose net losses
«betragen jeweils mehr als 25 000 Franken» enter the loss data. -/
def eligible (netLoss : CHF) : Bool := netLoss > 25000

/-- **Art. 93a Abs. 1 ERV.** «dem Fünfzehnfachen des durchschnittlichen jährlichen
Verlusts der Bank … der vergangenen zehn Jahre». `years` holds, for each of the
years, the net losses booked in it (Art. 93 Abs. 2–3); events at or below the
threshold are left out. Rounded up.

Reading adopted [ERV Art. 93a Abs. 1]: the average is taken over ten years, or over the years
supplied when fewer are available (the five-year exception of Art. 93 Abs. 1
Bst. b). -/
def lossComponent (years : List (List CHF)) : CHF :=
  let total := (years.map fun y => ((y.filter eligible).foldl (· + ·) 0)).foldl (· + ·) 0
  let n := years.length
  if n = 0 then 0 else (15 * total + n - 1) / n

/-- Ten years with one loss of 2 million each and many small ones: the small
ones are left out, and the component is 30 million. -/
example : lossComponent (List.replicate 10 [2000000, 20000, 25000]) = 30000000 := by decide

/-- A bank with a business indicator of 2 billion and loss data that fall short:
the component is 150 million plus 15 % of 750 million, and that is the minimum. -/
example : minimumCapital 2000000000 (multiplier 2000000000 false false 0) = 262500000 := by decide

/-- The same bank with data and a computed multiplier of 0.9: 236.25 million. -/
example : minimumCapital 2000000000 (multiplier 2000000000 true false 900) = 236250000 := by decide

/-- Every provision cited in this module is in force. -/
theorem operationalRisk_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("90", "1"), ("90", "2"), ("91", ""), ("92c", ""), ("92d", "1"), ("92d", "4"),
       ("92d", "5"), ("93", "1/b"), ("93", "1/d"), ("93", "2"), ("93", "3"), ("93a", "1")]
      = true := by
  decide +kernel

end SwissLaw.ERV.OperationalRisk
