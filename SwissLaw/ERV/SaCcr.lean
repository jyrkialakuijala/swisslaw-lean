import SwissLaw.Money
import SwissLaw.Gen.ERV
import SwissLaw.Gen.KreV_FINMA

/-!
# SA-CCR — ERV Art. 57, KreV-FINMA Art. 3–27 and Anhang 1

ROADMAP 26. The standardised approach for the credit equivalent of derivatives.
ERV Art. 57 Abs. 1: «wird die Summe aus den aufsichtsrechtlich festgelegten
Wiederbeschaffungskosten und dem Betrag des potenziellen künftigen Wertanstiegs
mit dem Faktor 1,4 multipliziert».

What the text states is modelled: the netting conditions (Art. 4), the cases in
which the credit equivalent may be zero or capped (Art. 5), the parameters of
Anhang 1 Ziff. 15 with the adjustments of Art. 18, the adjusted notional (Art.
13), the floors of the margin period of risk (Art. 15), the delta of linear
derivatives (Art. 16 Abs. 5), the scaled effective notional (Art. 11), and the
aggregation by risk-factor category (Art. 20–27) as far as it consists of full
netting and of adding absolute amounts.

Not modelled: the formulas of Anhang 1 Ziff. 2–14 and 16–19 (replacement cost,
multiplier, supervisory duration, maturity factors, option deltas and partial
netting). In the source text they are images and do not appear. Their results
are *inputs*; where the text offers an alternative to a formula (Art. 22 Abs. 2:
the sum of absolute amounts), that alternative is computed.

Amounts are signed (`Int`), in francs. Rates are in hundredths of a basis point
(1 % = 10 000), so that 0,38 % is exact.
-/

namespace SwissLaw.ERV.SaCcr

/-! ## Netting sets (Art. 3–4) -/

/-- **Art. 4 Abs. 1 KreV-FINMA.** Bilateral netting is allowed only with a
written netting agreement (Bst. a), a legal opinion (Bst. b) and the means to
keep the contract up to date (Bst. c); **Abs. 2**: «Forderungen und
Verbindlichkeiten aus Verträgen mit Ausstiegsklauseln (Walkaway-Klauseln) können
nicht verrechnet werden.» -/
structure Agreement where
  writtenContract : Bool
  legalOpinion : Bool
  keptUpToDate : Bool
  walkaway : Bool
  deriving Repr, DecidableEq

def Agreement.nettable (a : Agreement) : Bool :=
  a.writtenContract && a.legalOpinion && a.keptUpToDate && !a.walkaway

/-- **Art. 3 Abs. 3.** «Findet keine Verrechnung statt, so ist das
Kreditäquivalent für jeden einzelnen Kontrakt zu berechnen.» The netting sets of
a list of contracts under one agreement. -/
def nettingSets {α : Type} (a : Agreement) (contracts : List α) : List (List α) :=
  if a.nettable then [contracts] else contracts.map ([·])

theorem walkaway_no_netting {α : Type} (a : Agreement) (h : a.walkaway = true) (cs : List α) :
    nettingSets a cs = cs.map ([·]) := by
  simp [nettingSets, Agreement.nettable, h]

/-! ## Credit equivalent (ERV Art. 57, KreV-FINMA Art. 5) -/

/-- **ERV Art. 57 Abs. 1**: 1.4 × (RC + PFE), rounded up. -/
def ead (rc pfe : Nat) : Nat := (14 * (rc + pfe) + 9) / 10

/-- **Art. 5 Abs. 2 KreV-FINMA.** For margined transactions the credit equivalent
«darf … nach oben begrenzt werden durch das entsprechende Kreditäquivalent für
Derivatgeschäfte ohne Margenausgleich». -/
def eadMargined (margined unmargined : Nat) : Nat := min margined unmargined

/-- **Art. 5 Abs. 3–4 KreV-FINMA.** Cases with a credit equivalent of zero, or
capped at the outstanding premiums. -/
inductive Special where
  /-- Abs. 3 Bst. a: a replacement value that cannot become positive, outside any
  netting set or margin agreement. -/
  | cannotBePositive
  /-- Abs. 3 Bst. b: calls on shares sold by a client to the bank, the shares
  pledged in the client's custody account at the bank. -/
  | clientCallCovered
  /-- Abs. 4: sold credit protection outside a netting set or margin
  agreement. -/
  | soldProtection (outstandingPremiums : Nat)
  | none
  deriving Repr, DecidableEq

def eadSpecial (s : Special) (computed : Nat) : Nat :=
  match s with
  | .cannotBePositive => 0
  | .clientCallCovered => 0
  | .soldProtection p => min computed p
  | .none => computed

theorem eadSpecial_le (s : Special) (c : Nat) : eadSpecial s c ≤ c := by
  cases s <;> simp [eadSpecial] <;> omega

theorem ead_mono {r r' p p' : Nat} (h1 : r ≤ r') (h2 : p ≤ p') : ead r p ≤ ead r' p' := by
  unfold ead; omega

/-! ## Parameters (Art. 17–18, Anhang 1 Ziff. 15) -/

/-- Credit quality buckets of Ziff. 15. -/
inductive CreditGrade where
  | aaaAa | a | bbb | bb | b | ccc | unrated
  deriving Repr, DecidableEq

/-- What a derivative is assigned to (Art. 12, and the rows of Ziff. 15). -/
inductive Category where
  | interest
  | currency
  | creditSingle (g : CreditGrade)
  /-- An index: `investmentGrade` for AAA–BBB. -/
  | creditIndex (investmentGrade : Bool)
  | equitySingle
  | equityIndex
  | electricity
  | otherCommodity
  deriving Repr, DecidableEq

/-- **Anhang 1 Ziff. 15.** «Skalierungs-faktor, in Prozent», in hundredths of a
basis point: «Zinsen | 0,50», «Währungen | 4,00», single names 0,38 to 6,00,
indices 0,38 and 1,06, equities 32 and 20, electricity 40, other commodities
18. -/
def supervisoryFactor : Category → Nat
  | .interest => 50
  | .currency => 400
  | .creditSingle .aaaAa => 38
  | .creditSingle .a => 42
  | .creditSingle .bbb => 54
  | .creditSingle .bb => 106
  | .creditSingle .b => 160
  | .creditSingle .ccc => 600
  | .creditSingle .unrated => 106
  | .creditIndex true => 38
  | .creditIndex false => 106
  | .equitySingle => 3200
  | .equityIndex => 2000
  | .electricity => 4000
  | .otherCommodity => 1800

/-- **Ziff. 15**, correlation in percent: 50 for single credit names and single
equities, 80 for indices, 40 for commodities; none for interest and currency. -/
def correlation : Category → Option Nat
  | .interest | .currency => none
  | .creditSingle _ | .equitySingle => some 50
  | .creditIndex _ | .equityIndex => some 80
  | .electricity | .otherCommodity => some 40

/-- **Ziff. 15**, volatility in percent (for option deltas). -/
def volatility : Category → Nat
  | .interest => 50
  | .currency => 15
  | .creditSingle _ => 100
  | .creditIndex _ => 80
  | .equitySingle => 120
  | .equityIndex => 75
  | .electricity => 150
  | .otherCommodity => 70

/-- The kind of transaction, for Art. 18 Abs. 2. -/
inductive Kind where
  | plain
  /-- «Basistransaktionen»: the difference of two related risk factors. -/
  | basis
  /-- «Volatilitätstransaktionen». -/
  | volatility
  deriving Repr, DecidableEq

/-- **Art. 18 Abs. 2 KreV-FINMA.** The factor is «halbiert» for basis transactions
(Bst. a) and «mit dem Faktor fünf multipliziert: für Volatilitätstransaktionen»
(Bst. b). In
thousandths of a hundredth of a basis point, so that halving 0,38 % stays exact. -/
def scaledFactor (c : Category) : Kind → Nat
  | .plain => 1000 * supervisoryFactor c
  | .basis => 500 * supervisoryFactor c
  | .volatility => 5000 * supervisoryFactor c

/-- Investment-grade single names never carry a higher factor than the unrated
ones, and CCC the highest. -/
theorem credit_factor_order :
    supervisoryFactor (.creditSingle .aaaAa) ≤ supervisoryFactor (.creditSingle .a) ∧
    supervisoryFactor (.creditSingle .a) ≤ supervisoryFactor (.creditSingle .bbb) ∧
    supervisoryFactor (.creditSingle .bbb) ≤ supervisoryFactor (.creditSingle .bb) ∧
    supervisoryFactor (.creditSingle .bb) ≤ supervisoryFactor (.creditSingle .b) ∧
    supervisoryFactor (.creditSingle .b) ≤ supervisoryFactor (.creditSingle .ccc) ∧
    supervisoryFactor (.creditSingle .unrated) = supervisoryFactor (.creditSingle .bb) := by
  decide

/-! ## Notional, delta, margin period of risk (Art. 13, 15, 16) -/

/-- **Art. 13 Abs. 2.** Between two foreign currencies, «der grössere der beiden
Beträge nach Umrechnung in Franken». -/
def fxNotional (leg1Chf leg2Chf : Nat) : Nat := max leg1Chf leg2Chf

/-- **Art. 13 Abs. 1 Bst. e.** A notional exchanged several times counts «multipliziert
mit der Anzahl der im Rahmen des Kontrakts noch zu leistenden Zahlungen». -/
def repeatedNotional (notional paymentsLeft : Nat) : Nat := notional * paymentsLeft

/-- **Art. 16 Abs. 5.** Linear derivatives: «+ 1, wenn der Marktwert mit einem
Anstieg des primären Risikotreibers … steigt», «– 1» if it falls. -/
def linearDelta (rises : Bool) : Int := if rises then 1 else -1

/-- How a netting set is margined, for the floor of Art. 15 Abs. 2. -/
inductive Margining where
  /-- Bst. a: bilateral, daily margin. -/
  | bilateralDaily
  /-- Bst. b: a clearing member towards its clients, cleared through a CCP. -/
  | clearingClient
  deriving Repr, DecidableEq

/-- **Art. 15 Abs. 2.** The bank's estimate, but at least «10 Geschäftstage» (Bst.
a) or «5 Geschäftstage» (Bst. b). The higher floors of Art. 96 (Abs. 3) are
passed in `otherFloor`. -/
def mpor (m : Margining) (estimate : Nat) (otherFloor : Nat := 0) : Nat :=
  max estimate (max otherFloor (match m with | .bilateralDaily => 10 | .clearingClient => 5))

theorem mpor_ge_five (m : Margining) (e o : Nat) : 5 ≤ mpor m e o := by
  unfold mpor; cases m <;> simp <;> omega

/-! ## Scaled effective notional (Art. 11) -/

/-- One derivative after Art. 12–18: its category, kind, adjusted notional
(Art. 13), maturity factor and delta in millionths (Ziff. 10–12, inputs), and,
for the aggregation, its hedging set key (currency, currency pair, reference
entity, commodity type) and maturity band (Art. 22). -/
structure Trade where
  category : Category
  kind : Kind := .plain
  adjustedNotional : Nat
  maturityFactorMicro : Nat
  deltaMicro : Int
  hedgingSet : String
  band : Nat := 0
  deriving Repr

/-- **Art. 11 Abs. 2.** «Er entspricht dem Produkt von: a. angepasstem
Nominalwert …; b. Maturitätsfaktor …; c. aufsichtsrechtlichem Delta …; d.
Skalierungsfaktor». In francs, truncated towards zero. -/
def sen (t : Trade) : Int :=
  (t.adjustedNotional : Int) * t.maturityFactorMicro * t.deltaMicro * (scaledFactor t.category t.kind)
    / (1000000 * 1000000 * 1000 * 10000)

/-! ## Aggregation (Art. 20–27) -/

/-- **Art. 22 Abs. 1 Bst. a.** Maturity bands: «Endzeit kürzer als 1 Jahr», «zwischen
1 und 5 Jahren», «über 5 Jahre». `endDays` the end time in days, 365 to the year.

Reading adopted [KreV-FINMA Art. 22 Abs. 1 Bst. a]: an end time of exactly 1 year or exactly 5 years is in band 2
(«zwischen 1 und 5 Jahren» includes both ends). -/
def band (endDays : Nat) : Nat :=
  if endDays < 365 then 1 else if endDays ≤ 5 * 365 then 2 else 3

private def isum (l : List Int) : Int := l.foldl (· + ·) 0

/-- Full netting within a key: the SEN of all trades with that key, added. -/
def fullyNetted (key : Trade → String) (ts : List Trade) : List Int :=
  (ts.map key).eraseDups.map fun k => isum ((ts.filter (key · == k)).map sen)

/-- **Art. 23.** Currencies: «a. Die SEN … werden nach Währungspaaren getrennt
durch Addition vollständig verrechnet. b. Die absoluten Beträge der verrechneten
SEN eines jeden Währungspaars werden addiert.» -/
def addOnCurrency (ts : List Trade) : Nat :=
  ((fullyNetted (·.hedgingSet) ts).map Int.natAbs).foldl (· + ·) 0

/-- **Art. 22 Abs. 1 Bst. b and Abs. 2.** Interest: per currency and band, full
netting; then, as the text allows «alternativ zur partiellen Verrechnung», the
absolute amounts of SEN1, SEN2 and SEN3 added; **Abs. 3**: «Die
währungsspezifischen Wertaufschläge werden addiert.» -/
def addOnInterestAlternative (ts : List Trade) : Nat :=
  ((fullyNetted (fun t => t.hedgingSet ++ "/" ++ toString t.band) ts).map Int.natAbs).foldl (· + ·) 0

private theorem natAbs_isum_le (l : List Int) :
    (isum l).natAbs ≤ (l.map Int.natAbs).foldl (· + ·) 0 := by
  unfold isum
  suffices ∀ (a : Int) (b : Nat), a.natAbs ≤ b →
      (l.foldl (· + ·) a).natAbs ≤ (l.map Int.natAbs).foldl (· + ·) b by
    exact this 0 0 (by simp)
  induction l with
  | nil => intro a b h; simpa using h
  | cons x xs ih =>
    intro a b h
    simp only [List.foldl, List.map]
    apply ih
    have := Int.natAbs_add_le a x
    omega

/-- **Netting never raises the add-on**: within one hedging set, the netted
amount is at most the sum of the absolute SEN of its trades. -/
theorem netted_le_gross (key : Trade → String) (ts : List Trade) (k : String) :
    (isum ((ts.filter (key · == k)).map sen)).natAbs ≤
      (((ts.filter (key · == k)).map sen).map Int.natAbs).foldl (· + ·) 0 :=
  natAbs_isum_le _

/-- **Art. 10 Abs. 1.** PFE = multiplier × aggregated add-on, the multiplier of
Ziff. 7 an input in millionths (at most one). Rounded up. -/
def pfe (multiplierMicro addOn : Nat) : Nat := (multiplierMicro * addOn + 999999) / 1000000

/-- A currency forward and an opposite one on the same pair net; a third on
another pair does not. Notional 10 million each, maturity factor 1, delta ±1:
SEN of ±400 000; the add-on is 400 000, not 1.2 million. -/
def fxBook : List Trade :=
  [{ category := .currency, adjustedNotional := 10000000, maturityFactorMicro := 1000000,
     deltaMicro := 1000000, hedgingSet := "EUR/CHF" },
   { category := .currency, adjustedNotional := 10000000, maturityFactorMicro := 1000000,
     deltaMicro := -1000000, hedgingSet := "EUR/CHF" },
   { category := .currency, adjustedNotional := 10000000, maturityFactorMicro := 1000000,
     deltaMicro := 1000000, hedgingSet := "USD/CHF" }]

example : fxBook.map sen = [400000, -400000, 400000] := by decide
example : addOnCurrency fxBook = 400000 := by decide
example : ead 0 (pfe 1000000 (addOnCurrency fxBook)) = 560000 := by decide

/-- Every provision cited in this module is in force. -/
theorem saccr_provisions_in_force :
    SwissLaw.Gen.KreV_FINMA.act.allInForce
      [("3", "1"), ("3", "3"), ("4", "1"), ("4", "2"), ("5", "2"), ("5", "3/a"), ("5", "3/b"),
       ("5", "4"), ("10", "1"), ("11", "2"), ("13", "1/e"), ("13", "2"), ("15", "2"), ("16", "5"),
       ("17", ""), ("18", "2"), ("22", "1"), ("22", "2"), ("22", "3"), ("23", "")]
      = true ∧
    SwissLaw.Gen.ERV.act.allInForce [("57", "1")] = true := by
  constructor <;> decide +kernel

end SwissLaw.ERV.SaCcr
