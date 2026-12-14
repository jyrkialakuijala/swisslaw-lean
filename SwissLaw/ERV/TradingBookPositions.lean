import SwissLaw.ERV.LargeExposurePositions
import SwissLaw.Gen.Upcoming2027.RVV_FINMA

/-!
# Trading-book positions for risk diversification — RVV-FINMA Art. 7–10

ROADMAP 23. From 1 January 2027 the RVV-FINMA says how a bank turns its trading
book into positions towards counterparties, depending on its market-risk
approach:

* the simplified standard approach (Art. 7–8), which also governs banks in the
  simplified regime of Art. 47a–47e ERV (Art. 9);
* the standard approach and the model approach (Art. 10), which value debt,
  equity and derivatives by the Basel large-exposure standard (LEX 30.17–30.18)
  and everything else as under Art. 7 Bst. c–e.

Values that come from other calculations are inputs: market values under LEX,
the positions a linear derivative is mapped to under the market-risk rules,
credit equivalents under Art. 57–58 ERV, SFT exposures under the KreV-FINMA, and
the results of Art. 17–22 for covered bonds and look-through positions.
-/

namespace SwissLaw.ERV.Positions.Trading

open SwissLaw.ERV

/-- The market-risk approach of the bank (Art. 82 Abs. 1 ERV). -/
inductive Approach where
  | simplified
  | standard
  | model
  deriving DecidableEq, Repr

/-- **Art. 9 RVV-FINMA.** A bank in the simplified regime of Art. 47a–47e ERV
calculates «alle Positionen des Handelsbuchs nach den Artikeln 7 und 8», whatever
approach it would otherwise use. -/
def effectiveApproach (simplifiedRegime : Bool) (a : Approach) : Approach :=
  if simplifiedRegime then .simplified else a

/-- A position towards a counterparty: its identifier and its value. -/
abbrev Exposure := String × CHF

/-- A trading-book holding, as the bank records it. -/
inductive Holding where
  /-- Art. 7 Bst. a: a bond or an equity of `issuer`, at book value and at market
  value under LEX 30.17. -/
  | security (issuer : String) (bookValue lexValue : CHF)
  /-- Art. 8 Abs. 2: a linear derivative, mapped to positions under the
  market-risk rules (an input). Mapped government bonds are flagged and left
  out. -/
  | linear (mapped : List (String × CHF × Bool))
  /-- Art. 8 Abs. 3: sold credit protection on `reference`. -/
  | soldProtection (reference : String) (payout absValue : CHF)
  /-- Art. 8 Abs. 4: a purchased credit-linked note. -/
  | creditLinkedNote (issuer underlying : String) (nominal : CHF)
  /-- Art. 8 Abs. 5: a non-linear derivative; the change in the option price if
  the underlying jumps to zero. -/
  | nonLinear (underlying : String) (jumpToZero : CHF)
  /-- Art. 8 Abs. 6 Bst. a: the counterparty credit risk of a derivative, at its
  credit equivalent under Art. 57 or 58 ERV. -/
  | derivativeCcr (counterparty : String) (creditEquivalent : CHF)
  /-- Art. 8 Abs. 6 Bst. b: an SFT, at its position after financial collateral. -/
  | sft (counterparty : String) (afterCollateral : CHF)
  /-- Art. 7 Bst. c–e: covered bonds (Art. 17), positions with investment
  character (Art. 18–22), and the rest (as in the banking book): computed
  elsewhere. -/
  | computed (counterparty : String) (value : CHF)
  deriving Repr

/-- **Art. 7–8 and 10 RVV-FINMA.** The positions towards counterparties that one
holding gives.

* Art. 7 Bst. a: «Für Schuldverschreibungen und für Instrumente mit
  Beteiligungscharakter ist der Buchwert massgebend»; under Art. 10 Abs. 2 the
  LEX value instead.
* Art. 8 Abs. 2: «Eine bei der Abbildung erzeugte Staatsanleihe muss nicht in die
  Gesamtposition gegenüber dem betreffenden Staat eingerechnet werden.»
* Art. 8 Abs. 4: «als Position in einer Anleihe der Emittentin oder des Emittenten
  der Note sowie als Position im Basiswert der Note zum jeweiligen Nominalwert».

Reading adopted [RVV-FINMA Art. 10 Abs. 2]: under the standard and model approaches the market-risk side
of derivatives (Art. 8 Abs. 2–5) is replaced by LEX 30.18, whose values are
supplied in the same form; the functions therefore differ by approach only for
securities. -/
def positions (a : Approach) : Holding → List Exposure
  | .security i book lex => [(i, if a == .simplified then book else lex)]
  | .linear mapped => (mapped.filter fun m => !m.2.2).map fun m => (m.1, m.2.1)
  | .soldProtection r payout v => [(r, Positions.soldProtection payout v)]
  | .creditLinkedNote i u n => [(i, n), (u, n)]
  | .nonLinear u j => [(u, j)]
  | .derivativeCcr c e => [(c, e)]
  | .sft c e => [(c, e)]
  | .computed c v => [(c, v)]

/-- The total trading-book position towards one counterparty. -/
def towards (a : Approach) (hs : List Holding) (party : String) : CHF :=
  ((hs.flatMap (positions a)).filter (·.1 == party)).foldl (fun acc x => acc + x.2) 0

/-- **Art. 10 Abs. 2 RVV-FINMA**, last sentence: «Alle weiteren Positionen des
Handelsbuchs sind nach Artikel 7 Buchstaben c–e zu berechnen.» Anything other than
a security gives the same positions under every approach. -/
theorem approach_matters_only_for_securities (a b : Approach) (h : Holding)
    (hs : ∀ i x y, h ≠ .security i x y) : positions a h = positions b h := by
  cases h with
  | security i x y => exact absurd rfl (hs i x y)
  | _ => rfl

/-- A credit-linked note counts twice, once towards each party, at its nominal. -/
theorem cln_twice (a : Approach) (i u : String) (n : CHF) :
    ((positions a (.creditLinkedNote i u n)).map (·.2)).foldl (· + ·) 0 = 2 * n := by
  simp [positions]; omega

/-- Sold protection never counts for more than the amount payable. -/
theorem soldProtection_le (a : Approach) (r : String) (p v : CHF) :
    ∀ x ∈ positions a (.soldProtection r p v), x.2 ≤ p := by
  simp [positions, Positions.soldProtection]

/-- A mapped government bond never reaches the position towards its state. -/
theorem mapped_sovereign_left_out (a : Approach) (s : String) (v : CHF)
    (rest : List (String × CHF × Bool)) :
    positions a (.linear ((s, v, true) :: rest)) = positions a (.linear rest) := by
  simp [positions]

/-- A book: a bond of issuer A (book 10, market 12), a CLN issued by B on A
(nominal 5), a swap mapped to a position in A of 3 and a government bond of 7
(left out), and a derivative with C at a credit equivalent of 4. -/
def book : List Holding :=
  [.security "A" 10 12, .creditLinkedNote "B" "A" 5,
   .linear [("A", 3, false), ("CH", 7, true)], .derivativeCcr "C" 4]

example : towards .simplified book "A" = 18 := by decide
example : towards .standard book "A" = 20 := by decide
example : towards .simplified book "B" = 5 := by decide
example : towards .simplified book "CH" = 0 := by decide
example : towards (effectiveApproach true .model) book "A" = 18 := by decide

/-- Every provision cited in this module is in force from 2027. -/
theorem trading_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.RVV_FINMA.act.allInForce
      [("7", "a"), ("7", "b"), ("7", "c"), ("7", "d"), ("7", "e"), ("8", "2"), ("8", "3"),
       ("8", "4"), ("8", "5"), ("8", "6/a"), ("8", "6/b"), ("9", ""), ("10", "1"), ("10", "2")]
      = true := by
  decide +kernel

end SwissLaw.ERV.Positions.Trading
