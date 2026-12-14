import SwissLaw.Money
import SwissLaw.LiqV.Outflows
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# Collateral on a rating downgrade — LiqV-FINMA Art. 65

ROADMAP 40 (LiqV-FINMA, in force from 1 January 2027). Contractual obligations
to post collateral, repay early or honour a contingent liability on a downgrade
of the bank's rating count in full as an outflow of Anhang 2 Ziff. 5.2 LiqV if
they are triggered by a downgrade of «bis einschliesslich drei Ratingstufen».

Ratings are positions on the notch scale of the concordance table published
under Art. 6 Abs. 2 ERV: 0 is the best rating, each step down adds one.
-/

namespace SwissLaw.LiqV.RatingTriggers

open SwissLaw.LiqV.Lcr

/-- A contractual trigger. `notch`: the long-term rating at which it fires.
For a trigger tied to the short-term rating (Abs. 2), `notch` is the long-term
rating at which the counterparty can call on it. -/
structure Trigger where
  notch : Nat
  amount : CHF
  deriving Repr, DecidableEq

/-- **Art. 65 Abs. 1–2 LiqV-FINMA.** A trigger counts if a downgrade of the
long-term rating «bis einschliesslich drei Ratingstufen» reaches it.
Reading adopted [LiqV-FINMA Art. 65 Abs. 1]: a trigger the current rating already reaches is no longer contingent
(the collateral is due now) and is reported elsewhere. -/
def counts (current : Nat) (t : Trigger) : Bool :=
  decide (current < t.notch) && decide (t.notch ≤ current + 3)

/-- «… so muss sie den Gesamtbetrag dieser Sicherheiten vollständig als
Liquiditätsabfluss erfassen»: one line of Anhang 2 Ziff. 5.2 at 100 %. -/
def line (current : Nat) (ts : List Trigger) : Outflow × CHF :=
  (.ratingTrigger, ((ts.filter (counts current)).map (·.amount)).foldr (· + ·) 0)

theorem rate_full : rate .ratingTrigger = 10000 := by decide

/-- A fourth notch is outside. -/
theorem fourth_notch_out (c a : Nat) : counts c ⟨c + 4, a⟩ = false := by
  simp [counts]

theorem third_notch_in (c a : Nat) : counts c ⟨c + 3, a⟩ = true := by
  simp [counts]

/-- A bank rated at notch 4 (AA− on a scale from AAA), with triggers at A+ (5),
A− (7) and BBB+ (8): the first two count, the third is four notches away. -/
example : line 4 [⟨5, 100⟩, ⟨7, 200⟩, ⟨8, 400⟩] = (.ratingTrigger, 300) := by decide

/-- Every provision cited in this module is in force from 2027. -/
theorem triggers_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.LiqV_FINMA.act.allInForce [("65", "1"), ("65", "2")] = true := by
  decide +kernel

end SwissLaw.LiqV.RatingTriggers
