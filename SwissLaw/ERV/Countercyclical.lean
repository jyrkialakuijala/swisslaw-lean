import SwissLaw.Money
import SwissLaw.ERV.OutputFloor
import SwissLaw.Gen.ERV

/-!
# Countercyclical buffers — ERV Art. 44, 44a, Anhang 7

ROADMAP 18. Two buffers held in CET1:

* the Swiss buffer of Art. 44, ordered by the Federal Council and set out in
  Anhang 7; at present it is restricted to residential mortgages in Switzerland
  (Art. 44 Abs. 3) at 2.5 % of their risk-weighted amount;
* the extended buffer of Art. 44a for banks with large foreign exposures: the
  average of the buffer rates of the Basel member states, weighted by where the
  bank's private-sector credit exposures lie, at most 2.5 %.

`SwissLaw.ERV.Capital.thresholds` takes a buffer as a rate on all risk-weighted
positions. The Swiss buffer is a share of one class of positions only, so it is
computed here as an amount; `asRate` turns it into basis points of the total.
-/

namespace SwissLaw.ERV.Countercyclical

open SwissLaw

/-- **Anhang 7 Ziff. 2 ERV.** «Der Puffer beträgt 2,5 Prozent der nach Risiko
gewichteten Kreditpositionen nach Ziffer 1», the residential mortgages in
Switzerland of Ziff. 1. For a bank on the IRB those positions are the IRB amount,
«mindestens aber 72,5 Prozent der entsprechend nach dem SA-BIZ gewichteten
Kreditpositionen», a floor phased in by Art. 148e (`OutputFloor.floorPermille`).
Rounded up. -/
def swissBuffer (on : Date) (irb : Bool) (rwaResidential saResidential : CHF) : CHF :=
  let base := if irb then OutputFloor.rwa on rwaResidential saResidential else rwaResidential
  (base * 25 + 999) / 1000

/-- The buffer as basis points of all risk-weighted positions, rounded up, for
use with `Capital.thresholds`. -/
def asRate (buffer totalRwa : CHF) : BasisPoints :=
  if totalRwa = 0 then 0 else (buffer * 10000 + totalRwa - 1) / totalRwa

/-- A bank with residential mortgages weighted at 20 billion holds 500 million;
if those are 20 % of its positions, the buffer is 50 basis points overall. -/
example : swissBuffer ⟨2026, 1, 1⟩ false 20000000000 0 = 500000000 := by decide
example : asRate 500000000 100000000000 = 50 := by decide

/-- On the IRB, the floor of 2028 (72.5 %) can set the base: modelled 10 billion
against 20 billion under the SA-BIZ gives a base of 14.5 billion. -/
example : swissBuffer ⟨2028, 1, 1⟩ true 10000000000 20000000000 = 362500000 := by decide

/-- **Art. 44a Abs. 1 ERV.** The extended buffer applies to banks «mit einer
Bilanzsumme von mindestens 250 Milliarden Franken, deren gesamtes
Auslandengagement mindestens 10 Milliarden Franken beträgt, oder mit einem
gesamten Auslandengagement von mindestens 25 Milliarden Franken». In francs. -/
def extendedApplies (balanceSheet foreign : CHF) : Bool :=
  (balanceSheet ≥ 250000000000 && foreign ≥ 10000000000) || foreign ≥ 25000000000

theorem large_foreign_applies (b f : CHF) (h : f ≥ 25000000000) : extendedApplies b f = true := by
  unfold extendedApplies; simp [h]

/-- The three thresholds, each at its boundary: «mindestens» includes the amount itself. -/
example : extendedApplies 250000000000 10000000000 = true := by decide
example : extendedApplies 249999999999 10000000000 = false := by decide
example : extendedApplies 250000000000 9999999999 = false := by decide
example : extendedApplies 1000000000 25000000000 = true := by decide
example : extendedApplies 1000000000 24999999999 = false := by decide

/-- One member state: the bank's capital requirement for private-sector credit
exposures located there (Abs. 3), and the buffer rate there in basis points (Abs.
2; for Switzerland, Abs. 4). Exposures to banks and the public sector are not
private-sector exposures and are left out by whoever supplies the figures. -/
structure Jurisdiction where
  requirement : CHF
  rateBp : BasisPoints
  deriving Repr

private def sum (l : List Nat) : Nat := l.foldl (· + ·) 0

/-- **Art. 44 Abs. 1** and **Art. 44a Abs. 2 ERV**: «maximal 2,5 Prozent». -/
def cap : BasisPoints := 250

/-- **Art. 44a Abs. 2–3 ERV.** «der gewichteten durchschnittlichen Höhe der
antizyklischen Puffer», weighted by «der gesamten Eigenmittelanforderung für
Kreditengagements gegenüber dem Privatsektor in diesem Staat dividiert durch die
gesamte Eigenmittelanforderung der Bank für Kreditengagements gegenüber dem
Privatsektor», «jedoch maximal 2,5 Prozent». In basis points, rounded up.

Reading adopted [ERV Art. 44a Abs. 3]: the weights' denominator is the sum of the requirements in the
list, which must therefore list every state where the bank has private-sector
exposures, including those with a rate of zero. -/
def extendedRate (js : List Jurisdiction) : BasisPoints :=
  let total := sum (js.map (·.requirement))
  if total = 0 then 0
  else min cap ((sum (js.map fun j => j.requirement * j.rateBp) + total - 1) / total)

theorem extendedRate_le_cap (js : List Jurisdiction) : extendedRate js ≤ 250 := by
  unfold extendedRate cap; simp only; split
  · omega
  · exact Nat.min_le_left _ _

private theorem foldl_add_start (l : List Nat) (a : Nat) :
    l.foldl (· + ·) a = a + l.foldl (· + ·) 0 := by
  induction l generalizing a with
  | nil => simp
  | cons x xs ih => simp only [List.foldl]; rw [ih (a + x), ih (0 + x)]; omega

private theorem weighted_le (js : List Jurisdiction) (r : Nat) (h : ∀ j ∈ js, j.rateBp ≤ r) :
    sum (js.map fun j => j.requirement * j.rateBp) ≤ sum (js.map (·.requirement)) * r := by
  induction js with
  | nil => simp [sum]
  | cons j js ih =>
    simp only [sum, List.map, List.foldl, Nat.zero_add] at *
    rw [foldl_add_start _ (j.requirement * j.rateBp), foldl_add_start _ j.requirement]
    have hj : j.requirement * j.rateBp ≤ j.requirement * r :=
      Nat.mul_le_mul_left _ (h j (by simp))
    have := ih (fun k hk => h k (by simp [hk]))
    rw [Nat.add_mul]
    omega

/-- The average is never above the highest rate of any state. -/
theorem extendedRate_le_max (js : List Jurisdiction) (r : Nat) (h : ∀ j ∈ js, j.rateBp ≤ r) :
    extendedRate js ≤ r := by
  unfold extendedRate
  simp only
  split
  · omega
  · rename_i hne
    have hw := weighted_le js r h
    generalize sum (js.map (·.requirement)) = t at *
    generalize sum (js.map fun j => j.requirement * j.rateBp) = w at *
    have : (w + t - 1) / t ≤ r := by
      have ht : 0 < t := Nat.pos_of_ne_zero hne
      have : (w + t - 1) / t < r + 1 := by
        rw [Nat.div_lt_iff_lt_mul ht, Nat.succ_mul]
        have := Nat.mul_comm t r
        omega
      omega
    exact Nat.le_trans (Nat.min_le_right _ _) this

/-- Three states: requirements of 60, 30, 10 at rates 0, 100 and 200 basis
points; the average is 50 basis points. -/
example : extendedRate [⟨60, 0⟩, ⟨30, 100⟩, ⟨10, 200⟩] = 50 := by decide

/-- **Art. 44a Abs. 4–5 ERV.** A Swiss buffer ordered for all positions counts
towards the extended one; one restricted to certain positions (Art. 44 Abs. 3)
«ist für den erweiterten antizyklischen Puffer nicht zu berücksichtigen».

Reading adopted [ERV Art. 44a Abs. 5]: a restricted Swiss buffer is therefore held in addition to the
extended one. The amounts here are in francs; `extended` is the rate of Art. 44a
applied to all risk-weighted positions. -/
def totalBuffer (swissRestricted extendedAmount : CHF) : CHF :=
  swissRestricted + extendedAmount

/-- Every provision cited in this module is in force. -/
theorem countercyclical_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("44", "1"), ("44", "3"), ("44a", "1"), ("44a", "2"), ("44a", "3"), ("44a", "4"),
       ("44a", "5"), ("148e", "")]
      = true := by
  decide +kernel

end SwissLaw.ERV.Countercyclical
