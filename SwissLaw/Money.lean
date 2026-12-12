import SwissLaw.Basic

/-!
# Money and proportions

Shared vocabulary for financial market law: amounts in Swiss francs and the
percentage thresholds that statutes and ordinances state ("mindestens 4,5
Prozent", "höchstens 25 Prozent", …).

Amounts are natural numbers of whole francs: the provisions formalized here
state their thresholds in whole francs, and natural numbers keep every rule
decidable. Where an ordinance works in another currency or in fractions of a
franc, the module concerned says so.

Percentages are given in **basis points** (1 % = 100 bp), so that thresholds
such as 4,5 % or 2,5 % are exact natural numbers (450, 250). A proportion
`part / whole ≥ p %` is decided by cross-multiplication, without division or
rounding.

Nothing here is taken from a statute.
-/

namespace SwissLaw

/-- An amount in whole Swiss francs. A notation rather than a definition, so
that arithmetic tactics see a plain `Nat`. -/
notation "CHF" => Nat

/-- A rate in basis points: `100 = 1 %`, `10000 = 100 %`. -/
notation "BasisPoints" => Nat

/-- `p` percent, as basis points. `pct 8 = 800`. -/
def pct (p : Nat) : BasisPoints := 100 * p

/-- `part` amounts to at least `r` of `whole`: `part / whole ≥ r / 10000`.
For `whole = 0` this holds trivially. -/
def atLeastRate (part whole : Nat) (r : BasisPoints) : Prop :=
  r * whole ≤ 10000 * part

/-- `part` amounts to at most `r` of `whole`. -/
def atMostRate (part whole : Nat) (r : BasisPoints) : Prop :=
  10000 * part ≤ r * whole

/-- `part` exceeds `r` of `whole` («mehr als … Prozent»). -/
def exceedsRate (part whole : Nat) (r : BasisPoints) : Prop :=
  r * whole < 10000 * part

instance (a b : Nat) (r : BasisPoints) : Decidable (atLeastRate a b r) :=
  inferInstanceAs (Decidable (_ ≤ _))
instance (a b : Nat) (r : BasisPoints) : Decidable (atMostRate a b r) :=
  inferInstanceAs (Decidable (_ ≤ _))
instance (a b : Nat) (r : BasisPoints) : Decidable (exceedsRate a b r) :=
  inferInstanceAs (Decidable (_ < _))

/-- The amount `r` of `whole`, rounded up to the next franc: the smallest
`part` with `atLeastRate part whole r`. Use it to state a requirement as an
amount ("Eigenmittel in Höhe von 8 Prozent der … risikogewichteten Positionen"). -/
def rateOfCeil (r : BasisPoints) (whole : Nat) : Nat := (r * whole + 9999) / 10000

private theorem le_mul_iff_ceil (part t : Nat) : t ≤ 10000 * part ↔ (t + 9999) / 10000 ≤ part := by
  rw [Nat.div_le_iff_le_mul_add_pred (by decide)]
  omega

theorem atLeastRate_iff_rateOfCeil_le (part whole : Nat) (r : BasisPoints) :
    atLeastRate part whole r ↔ rateOfCeil r whole ≤ part := by
  exact le_mul_iff_ceil part (r * whole)

/-- **`rateOfCeil` rounds in the cautious direction** (ROADMAP 181): never below the exact amount,
and less than a franc above it. -/
theorem rateOfCeil_cautious (r : BasisPoints) (whole : Nat) :
    r * whole ≤ 10000 * rateOfCeil r whole ∧ 10000 * rateOfCeil r whole < r * whole + 10000 := by
  unfold rateOfCeil; omega

/-- A higher rate is harder to meet. -/
theorem atLeastRate_anti {part whole : Nat} {r s : BasisPoints} (hrs : r ≤ s)
    (h : atLeastRate part whole s) : atLeastRate part whole r := by
  unfold atLeastRate at *
  exact Nat.le_trans (Nat.mul_le_mul_right whole hrs) h

/-- More of the numerator never hurts. -/
theorem atLeastRate_mono {part part' whole : Nat} {r : BasisPoints} (hp : part ≤ part')
    (h : atLeastRate part whole r) : atLeastRate part' whole r := by
  unfold atLeastRate at *
  exact Nat.le_trans h (Nat.mul_le_mul_left 10000 hp)

#guard pct 8 == 800
#guard decide (atLeastRate 45 1000 450)
#guard !decide (atLeastRate 44 1000 450)
#guard rateOfCeil 450 1001 == 46

end SwissLaw
