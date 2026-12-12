import SwissLaw.Basic
import SwissLaw.Gen.FinfraG
import SwissLaw.Gen.FinfraV_FINMA

/-!
# The minimum price of a mandatory offer — FinfraG Art. 135 Abs. 2, FinfraV-FINMA Art. 42–43

ROADMAP 56. The threshold of the mandatory offer is in `SwissLaw.FinfraG.Holdings`.
Its price: «mindestens gleich hoch … wie der höhere der folgenden Beträge: a.
der Börsenkurs; b. der höchste Preis, den der Anbieter in den zwölf letzten
Monaten für Beteiligungspapiere der Zielgesellschaft bezahlt hat.»

* The stock-exchange price is the volume-weighted average of on-exchange trades
  over the last 60 trading days before publication (FinfraV-FINMA Art. 42 Abs.
  2), or a valuation if the securities are illiquid (Abs. 4).
* The prior price is the highest the offeror paid in the twelve months before
  publication, adjusted for other material consideration (Art. 43 Abs. 1, 4).

Prices are in rappen per security; one class of security at a time (Art. 43
Abs. 2: «für jede Art von Beteiligungspapieren getrennt»).
-/

namespace SwissLaw.FinfraG.MinimumPrice

open SwissLaw

/-- One trading day's on-exchange trades in the security: the day's turnover in
rappen and the number of securities traded. -/
structure TradingDay where
  turnover : Nat
  volume : Nat
  deriving Repr, DecidableEq

/-- The last 60 trading days, most recent first. -/
def window (days : List TradingDay) : List TradingDay := days.take 60

def turnover (ds : List TradingDay) : Nat := (ds.map (·.turnover)).foldr (· + ·) 0
def volume (ds : List TradingDay) : Nat := (ds.map (·.volume)).foldr (· + ·) 0

/-- **FinfraV-FINMA Art. 42 Abs. 2.** «… dem volumengewichteten Durchschnittskurs
der börslichen Abschlüsse der letzten 60 Börsentage vor Veröffentlichung des
Angebots beziehungsweise der Voranmeldung.» Rounded up to the rappen, so that
an offer at this price is never below the average. -/
def vwap (days : List TradingDay) : Nat :=
  let w := window days
  if volume w = 0 then 0 else (turnover w + volume w - 1) / volume w

/-- The stock-exchange price: the average, or the valuation of a review body
where the securities are not liquid (Abs. 4). -/
def stockPrice (days : List TradingDay) (illiquidValuation : Option Nat) : Nat :=
  illiquidValuation.getD (vwap days)

/-- A purchase by the offeror. -/
structure Purchase where
  date : Date
  price : Nat
  /-- **Art. 43 Abs. 4.** Other material consideration given (+) or received
  (−) by the offeror, per security. -/
  adjustment : Int := 0
  deriving Repr

def Purchase.effective (p : Purchase) : Nat := (p.price + p.adjustment).toNat

/-- **FinfraV-FINMA Art. 43 Abs. 1.** «… im Laufe der letzten zwölf Monate vor
Veröffentlichung des Angebots oder der Voranmeldung». -/
def withinTwelveMonths (publication : Date) (p : Purchase) : Bool :=
  decide (p.date < publication) && decide (publication ≤ p.date.addMonths 12)

def priorPrice (publication : Date) (ps : List Purchase) : Nat :=
  ((ps.filter (withinTwelveMonths publication)).map (·.effective)).foldr max 0

/-- **Art. 135 Abs. 2 FinfraG.** The minimum price: the higher of the two. -/
def minimumPrice (publication : Date) (days : List TradingDay) (illiquid : Option Nat)
    (ps : List Purchase) : Nat :=
  max (stockPrice days illiquid) (priorPrice publication ps)

/-! ## Consequences -/

theorem above_stock (pub : Date) (ds : List TradingDay) (i : Option Nat) (ps : List Purchase) :
    stockPrice ds i ≤ minimumPrice pub ds i ps := Nat.le_max_left _ _

theorem above_prior (pub : Date) (ds : List TradingDay) (i : Option Nat) (ps : List Purchase) :
    priorPrice pub ps ≤ minimumPrice pub ds i ps := Nat.le_max_right _ _

/-- The rounded-up average is never below the exact one: price × volume covers
the turnover. -/
theorem vwap_covers (ds : List TradingDay) (h : volume (window ds) ≠ 0) :
    turnover (window ds) ≤ vwap ds * volume (window ds) := by
  simp only [vwap, h, ite_false]
  have hv : 0 < volume (window ds) := Nat.pos_of_ne_zero h
  have := Nat.div_add_mod (turnover (window ds) + volume (window ds) - 1) (volume (window ds))
  have := Nat.mod_lt (turnover (window ds) + volume (window ds) - 1) hv
  rw [Nat.mul_comm]
  omega

/-- Trading older than 60 days does not move the price. -/
theorem old_days_ignored (ds extra : List TradingDay) (h : ds.length = 60) :
    vwap (ds ++ extra) = vwap ds := by
  have e2 : ds.take 60 = ds := List.take_of_length_le (by omega)
  have e : (ds ++ extra).take 60 = ds := by
    rw [List.take_append_of_le_length (by omega)]; exact e2
  simp only [vwap, window, e, e2]

/-- A purchase at a premium falls out exactly twelve months after it was made:
bought 15 March 2025 at 120, it counts for an offer published 15 March 2026 and
not for one published a day later. -/
theorem twelve_month_edge :
    priorPrice ⟨2026, 3, 15⟩ [{ date := ⟨2025, 3, 15⟩, price := 12000 }] = 12000 ∧
    priorPrice ⟨2026, 3, 16⟩ [{ date := ⟨2025, 3, 15⟩, price := 12000 }] = 0 := by
  decide +kernel

/-- A worked case: a 60-day average of 100.00 francs, an illiquidity valuation
absent, and a block bought eight months earlier at 95.00 plus a guarantee worth
8.00 per share give a minimum of 103.00. -/
example :
    minimumPrice ⟨2026, 6, 1⟩ (List.replicate 60 ⟨1000000, 100⟩) none
      [{ date := ⟨2025, 10, 1⟩, price := 9500, adjustment := 800 }] = 10300 := by
  decide +kernel

/-- Every provision cited in this module is in force. -/
theorem minimum_price_provisions_in_force :
    SwissLaw.Gen.FinfraG.act.allInForce [("135", "2")] = true ∧
    SwissLaw.Gen.FinfraV_FINMA.act.allInForce [("42", "2"), ("42", "4"), ("43", "1"), ("43", "2"),
      ("43", "4")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FinfraG.MinimumPrice
