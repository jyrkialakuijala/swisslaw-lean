import SwissLaw.Money
import SwissLaw.LiqV.Ratios
import SwissLaw.Gen.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# The LCR in foreign currencies — LiqV Art. 17, 17a; LiqV-FINMA Art. 32, 34

ROADMAP 34. Which foreign currencies are significant (LiqV-FINMA Art. 34 Abs.
3, from 1 January 2027), the LCR per significant currency with the caps of Art.
15c but without the 75 % inflow cap (LiqV Art. 17a Abs. 2), the bar on counting
the same HQLA twice (Abs. 6), and the use of foreign-currency HQLA for the LCR
in francs (LiqV-FINMA Art. 32 Abs. 1–4).

Finding: LiqV-FINMA Art. 32 Abs. 4 excludes a currency's assets from the LCR in
francs when its LCR «negativ» is. As the inflow cap does not apply per currency
and HQLA are never negative, the LCR in a currency is negative only when its
inflows exceed its outflows: the currency that least needs its HQLA. See
`negative_iff_net_inflow`.
-/

namespace SwissLaw.LiqV.Fx

open SwissLaw.LiqV

/-! ## Significant currencies (LiqV-FINMA Art. 34 Abs. 3) -/

/-- **LiqV-FINMA Art. 34 Abs. 3.** «Bedeutende Liquiditätsrisiken in einer
einzelnen Währung bestehen dann, wenn die Verbindlichkeiten in allen
Fälligkeiten in der jeweiligen Währung mehr als 5 Prozent der
Gesamtverbindlichkeiten ausmachen.» -/
def significant (inCurrency total : CHF) : Bool := 100 * inCurrency > 5 * total

/-- At most nineteen currencies can be significant at once. -/
theorem at_most_nineteen (ls : List CHF) (total : CHF) (hsum : ls.foldl (· + ·) 0 ≤ total)
    (hall : ls.all (significant · total) = true) : ls.length ≤ 19 := by
  have key : ∀ (l : List CHF) (acc : CHF), l.all (significant · total) = true →
      100 * acc + (5 * total + 1) * l.length ≤ 100 * l.foldl (· + ·) acc := by
    intro l
    induction l with
    | nil => intro acc _; simp
    | cons x xs ih =>
      intro acc h
      simp only [List.all_cons, Bool.and_eq_true, significant, decide_eq_true_eq] at h
      have := ih (acc + x) h.2
      simp only [List.foldl_cons, List.length_cons, Nat.mul_succ]
      omega
  have h1 := key ls 0 hall
  apply Nat.le_of_not_lt
  intro hc
  have h2 : (5 * total + 1) * 20 ≤ (5 * total + 1) * ls.length := Nat.mul_le_mul_left _ hc
  omega

/-! ## The LCR in one significant currency (LiqV Art. 17a) -/

/-- **Art. 17a Abs. 2 LiqV.** The caps of 15 and 40 % apply; «Die Obergrenze von
75 Prozent für die Mittelzuflüsse nach Artikel 16 Absatz 2 ist nicht zu
berücksichtigen.» The net outflow is therefore signed. -/
def netOutflow (f : Flows) : Int := (f.outflows : Int) - f.inflows

/-- **Art. 17a Abs. 6 LiqV.** HQLA in the currency already counted for the LCR in
francs under Art. 17 «dürfen nicht zur Deckung des Nettomittelabflusses in der
betreffenden Fremdwährung angerechnet werden.» -/
def available (stock : HqlaStock) (usedForChf : HqlaStock) : HqlaStock :=
  ⟨stock.level1 - usedForChf.level1, stock.level2a - usedForChf.level2a,
   stock.level2b - usedForChf.level2b⟩

/-- The LCR in the currency is negative: HQLA over a negative net outflow. -/
def negative (stock : HqlaStock) (f : Flows) : Bool :=
  decide (netOutflow f < 0) && decide (0 < eligibleHqla stock)

/-- **The finding.** The LCR in a currency is negative exactly when there are
HQLA in the currency and its inflows exceed its outflows. -/
theorem negative_iff_net_inflow (stock : HqlaStock) (f : Flows) :
    negative stock f = true ↔ f.outflows < f.inflows ∧ 0 < eligibleHqla stock := by
  have e : netOutflow f < 0 ↔ f.outflows < f.inflows := by
    unfold netOutflow; constructor <;> intro h <;> omega
  simp [negative, e]

/-- A currency whose outflows exceed its inflows never has a negative LCR, however
little HQLA it holds. -/
theorem shortfall_not_negative (stock : HqlaStock) (f : Flows) (h : f.inflows ≤ f.outflows) :
    negative stock f = false := by
  cases hn : negative stock f
  · rfl
  · have := (negative_iff_net_inflow stock f).1 hn; omega

/-! ## Foreign-currency HQLA for the LCR in francs (LiqV-FINMA Art. 32) -/

/-- **LiqV-FINMA Art. 32 Abs. 1.** «… in den vier Hauptfremdwährungen britische
Pfund, Euro, japanischer Yen und US-Dollar und in den Nebenfremdwährungen
dänische Kronen, norwegische Kronen, schwedische Kronen und Singapur-Dollar». -/
def mainCurrencies : List String := ["GBP", "EUR", "JPY", "USD"]
def minorCurrencies : List String := ["DKK", "NOK", "SEK", "SGD"]

/-- **Art. 32 Abs. 3 Bst. a Ziff. 1–2.** Haircut for currency risk, percent: 8
for the main, 10 for the minor currencies. -/
def fxHaircut (main : Bool) : Nat := if main then 8 else 10

/-- The total haircuts the text states for category 2a: «einen
Gesamtwertabschlag von 21,8 Prozent» and «von 23,5 Prozent», in tenths of a
percent: 1000 − 85 % × 92 % and 1000 − 85 % × 90 %. -/
theorem totals_stated : 1000 - 85 * (100 - fxHaircut true) / 10 = 218 ∧
    1000 - 85 * (100 - fxHaircut false) / 10 = 235 := by decide

/-- Foreign-currency HQLA offered for the LCR in francs, in the order of Art. 32
Abs. 3 Bst. a: «zuerst Aktiva der Kategorie 1 denominiert in den
Hauptfremdwährungen und danach denominiert in allen Nebenfremdwährungen und im
Anschluss Aktiva der Kategorie 2a in gleicher Reihenfolge». Only categories 1
and 2a may count (Bst. c). -/
structure FxHqla where
  level1Main : CHF
  level1Minor : CHF
  level2aMain : CHF
  level2aMinor : CHF
  deriving Repr, DecidableEq

/-- The four buckets in order: value after the category haircut (15 % for 2a,
LiqV Art. 15b), and whether main currency. -/
def FxHqla.buckets (h : FxHqla) : List (CHF × Bool) :=
  [(h.level1Main, true), (h.level1Minor, false), (h.level2aMain * 85 / 100, true),
   (h.level2aMinor * 85 / 100, false)]

/-- Walk the buckets: the part within the remaining 25 % threshold counts in
full, the part above it after the currency haircut. -/
def countBuckets : List (CHF × Bool) → CHF → CHF
  | [], _ => 0
  | (v, main) :: rest, room =>
    let below := min v room
    below + (v - below) * (100 - fxHaircut main) / 100 + countBuckets rest (room - below)

/-- **LiqV-FINMA Art. 32 Abs. 3 Bst. a–b.** Above «einen Schwellenwert von 25
Prozent gemessen am Nettomittelabfluss in Franken» the haircut for currency risk
applies; in all «bis zu einer Obergrenze von 40 Prozent des Nettomittelabflusses
in Franken». **Abs. 4**: nothing counts from a currency whose LCR is negative
(the flag `excluded` removes such holdings before the call).

Reading adopted [LiqV-FINMA Art. 32 Abs. 3 Bst. a]: the threshold is measured on values after the category
haircut. -/
def creditForChf (h : FxHqla) (chfNetOutflow : CHF) : CHF :=
  min (countBuckets h.buckets (25 * chfNetOutflow / 100)) (40 * chfNetOutflow / 100)

theorem credit_le_forty (h : FxHqla) (n : CHF) : creditForChf h n ≤ 40 * n / 100 :=
  Nat.min_le_right _ _

/-- Within the threshold no currency haircut applies. -/
example : creditForChf ⟨20, 0, 0, 0⟩ 100 = 20 := by decide
/-- 35 in euro against a net outflow of 100: 25 in full, 10 at 92 %: 34. -/
example : creditForChf ⟨35, 0, 0, 0⟩ 100 = 34 := by decide
/-- 100 in euro: capped at 40. -/
example : creditForChf ⟨100, 0, 0, 0⟩ 100 = 40 := by decide

/-- Every provision cited in this module is in force (LiqV now and from 2027;
LiqV-FINMA from 2027). -/
theorem fx_provisions_in_force :
    SwissLaw.Gen.LiqV.act.allInForce [("17", "1"), ("17a", "1"), ("17a", "2"), ("17a", "6")]
      = true ∧
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce [("17", "1"), ("17a", "1"), ("17a", "2"), ("17a", "6")]
      = true ∧
    SwissLaw.Gen.Upcoming2027.LiqV_FINMA.act.allInForce
      [("32", "1"), ("32", "3"), ("32", "4"), ("34", "3")] = true := by
  refine ⟨?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.LiqV.Fx
