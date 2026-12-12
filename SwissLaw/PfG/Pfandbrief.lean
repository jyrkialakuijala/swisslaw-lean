import SwissLaw.Money
import SwissLaw.ERV.Concentration
import SwissLaw.Gen.PfG
import SwissLaw.Gen.PfV

/-!
# Pfandbriefe — PfG Art. 2, 4, 5, 10, 25, 26, 34 and PfV Art. 14b, 15, 18

ROADMAP 67. The two Pfandbrief centrals issue Pfandbriefe and lend the
proceeds to their members against mortgage claims. The ERV weights domestic
Pfandbriefe at 10 % in the large-exposure rules (Art. 113 Abs. 2 Bst. b,
`ERV.Concentration.weight .pfandbrief`) and the LiqV counts them as HQLA; this
module gives what makes a Pfandbrief one:

* the authorisation of a central and the membership right (Art. 2, 4);
* the leverage limit: liabilities at most fifty times equity (Art. 10 with
  PfV Art. 18 Abs. 2);
* the lending limits on the pledged land (Art. 34) and the deductions for
  prior and same-rank claims (PfV Art. 15);
* the cover of members' loans (PfV Art. 14b), of loans to non-members
  (Art. 26), and the valuation of supplementary cover (Art. 25).
-/

namespace SwissLaw.PfG

open SwissLaw

/-! ## Authorisation and membership (Art. 2, 4) -/

/-- **Art. 2 Abs. 2 PfG.** «… muss die Zentrale als Aktiengesellschaft oder
Genossenschaft errichtet sein, mindestens fünf Mitglieder zählen, über ein
einbezahltes Grund- oder Stammkapital von mindestens 5 Millionen Franken
verfügen und ihre Statuten vom Bundesrate genehmigen lassen.» -/
structure Central where
  corporationOrCooperative : Bool
  members : Nat
  paidInCapital : CHF
  statutesApproved : Bool
  deriving Repr, DecidableEq

def Central.mayBeAuthorised (c : Central) : Bool :=
  c.corporationOrCooperative && decide (5 ≤ c.members) && decide (5000000 ≤ c.paidInCapital) &&
    c.statutesApproved

/-- **Art. 4 Abs. 1 PfG.** The right to join the central of the other banks:
head office in Switzerland and assets «zu mehr als 60 vom Hundert der
Bilanzsumme aus Forderungen …, die im inländischen Bodenkreditgeschäft erworben
worden sind». Abs. 3: the central may admit others. -/
def memberByRight (swissHeadOffice : Bool) (domesticMortgage balanceSheet : CHF) : Bool :=
  swissHeadOffice && decide (exceedsRate domesticMortgage balanceSheet 6000)

/-- Exactly 60 % is not enough. -/
theorem sixty_not_enough : memberByRight true 60 100 = false ∧ memberByRight true 61 100 = true := by
  decide

/-! ## The leverage limit (Art. 10, PfV Art. 18 Abs. 2) -/

/-- **PfV Art. 18 Abs. 2.** «Zum Eigenkapital im Sinne von Artikel 10 des
Gesetzes gehören, ausser dem einbezahlten Aktien- oder
Genossenschaftskapital, den ausgewiesenen Reserven und dem Aktivsaldo, 75
Prozent des nicht einbezahlten Aktien- oder Genossenschaftskapitals, für das
Verpflichtungsscheine vorhanden sind.» -/
structure Equity where
  paidIn : CHF
  reserves : CHF
  profitBalance : CHF
  /-- Unpaid capital backed by Verpflichtungsscheine. -/
  unpaidBacked : CHF
  deriving Repr

def Equity.amount (e : Equity) : CHF :=
  e.paidIn + e.reserves + e.profitBalance + 75 * e.unpaidBacked / 100

/-- **Art. 10 PfG.** «… dass der Betrag aller bilanzmässigen
Schuldverpflichtungen, einschliesslich der Pfandbriefe, das Fünfzigfache des
Eigenkapitals nicht übersteigt.» -/
def withinLeverage (liabilities : CHF) (e : Equity) : Bool := decide (liabilities ≤ 50 * e.amount)

/-- The most Pfandbriefe a central may have outstanding, given its other
liabilities. -/
def issuingCapacity (otherLiabilities : CHF) (e : Equity) : CHF := 50 * e.amount - otherLiabilities

theorem capacity_exact (other : CHF) (e : Equity) (h : other ≤ 50 * e.amount) :
    withinLeverage (other + issuingCapacity other e) e = true ∧
      withinLeverage (other + issuingCapacity other e + 1) e = false := by
  unfold withinLeverage issuingCapacity; constructor <;> simp <;> omega

/-! ## Lending limits (Art. 34, PfV Art. 15) -/

/-- The use of the pledged land (Art. 34 Ziff. 1 and 2). -/
inductive Land where
  /-- Predominantly agricultural or forestry, with the yield value where
  one was estimated. -/
  | agricultural (yieldValue : Option CHF)
  | other
  deriving Repr, DecidableEq

/-- **Art. 34 PfG.** The ceiling on the mortgage claims that may serve as
cover: «1. … bis zu höchstens fünf Sechsteln des Ertragswertes, sofern eine
solche Schätzung vorliegt, keinesfalls aber zu mehr als zwei Dritteln des
Verkehrswertes; 2. die auf andern Grundstücken haftenden Grundpfandforderungen
bis zu höchstens zwei Dritteln des Verkehrswertes.» -/
def ceiling (land : Land) (marketValue : CHF) : CHF :=
  match land with
  | .agricultural (some y) => min (5 * y / 6) (2 * marketValue / 3)
  | .agricultural none | .other => 2 * marketValue / 3

/-- **Art. 34** («Unter Berücksichtigung von vorgehenden Pfandrechten») with
**PfV Art. 15.** «… so kommt die nachgehende Forderung nur mit einem Abzug von
15 Prozent des Vorganges als Deckung in Betracht» (Abs. 1); same-rank claims of
third parties cut the cover value «ebenfalls um 15 Prozent dieser
Drittforderungen» (Abs. 2).

Reading adopted [PfV Art. 15]: the prior liens count first against the ceiling, then the
15 % deductions are taken from what is left. -/
def coverValue (land : Land) (marketValue claim priorLiens sameRankThird : CHF) : CHF :=
  min claim (ceiling land marketValue - priorLiens) - 15 * priorLiens / 100 - 15 * sameRankThird / 100

/-- Agricultural land is never lent on above two thirds of market value, even
with a high yield value. -/
theorem agricultural_capped (y m : CHF) : ceiling (.agricultural (some y)) m ≤ 2 * m / 3 := by
  simp [ceiling]; omega

theorem cover_le_claim (l : Land) (m c p t : CHF) : coverValue l m c p t ≤ c := by
  unfold coverValue; omega

/-- A second mortgage of 200 000 behind a first of 300 000 on a house worth
900 000: the ceiling is 600 000, 300 000 remain, and the 15 % of the prior
lien (45 000) leaves 155 000 of cover. -/
example : coverValue .other 900000 200000 300000 0 = 155000 := by decide

/-! ## Cover (Art. 19, 25, 26, PfV Art. 14b) -/

/-- **PfV Art. 14b.** «Der Nominalwert der Darlehensdeckung der Mitglieder muss
jederzeit mindestens 110 Prozent des Nominalwerts der Darlehen der
Pfandbriefzentralen betragen.» 115 % if the stock holds mortgages granted
against the member's own affordability rules (Abs. 1, second sentence). Abs. 2:
«… mindestens 108 Prozent», or more as FINMA sets. -/
def memberCoverOk (nominalCover eligibleCover loans : CHF) (deviatingAffordability : Bool)
    (finmaRate : BasisPoints := 10800) : Bool :=
  decide (atLeastRate nominalCover loans (if deviatingAffordability then 11500 else 11000)) &&
    decide (atLeastRate eligibleCover loans (max 10800 finmaRate))

/-- **Art. 26 Abs. 1 PfG.** Non-members pledge cover «im Betrage von mindestens
105 vom Hundert der Darlehen». -/
def nonMemberCoverOk (pledged loans : CHF) : Bool := decide (atLeastRate pledged loans 10500)

/-- **Art. 25 Abs. 1 PfG.** Supplementary bonds count «höchstens zu 95 vom
Hundert des Tageskurses». -/
def supplementaryValue (marketPrice : CHF) : CHF := 95 * marketPrice / 100

/-- **Art. 19 PfG** requires members' loans to be covered at all times; the
ordinance's 110 % and 108 % lie above it, as an ordinance may set: whatever
meets PfV Art. 14b meets the act. -/
theorem ordinance_within_act (n e l : CHF) (dev : Bool) (r : BasisPoints)
    (h : memberCoverOk n e l dev r = true) : l ≤ n ∧ l ≤ e := by
  simp only [memberCoverOk, Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨h1, h2⟩ := h
  unfold atLeastRate at h1 h2
  constructor
  · split at h1 <;> omega
  · have : 10800 ≤ max 10800 r := Nat.le_max_left _ _
    have := Nat.mul_le_mul_right l this
    omega

/-- A member's loan needs more cover (110 %) than the act asks of a
non-member (105 %). -/
theorem members_stricter :
    nonMemberCoverOk 107 100 = true ∧ memberCoverOk 107 107 100 false = false := by decide

/-! ## The ERV weight -/

/-- ERV Art. 113 Abs. 2 Bst. b weights Pfandbriefe issued under this act at
10 %, a tenth of the standard weight. -/
theorem erv_weight :
    ERV.Concentration.weight .pfandbrief * 10 = ERV.Concentration.weight .standard := by decide

/-- Every provision cited in this module is in force. -/
theorem pfandbrief_provisions_in_force :
    SwissLaw.Gen.PfG.act.allInForce
      [("2", "2"), ("4", "1"), ("10", ""), ("19", "1"), ("25", "1"), ("26", "1"), ("34", "")] = true ∧
    SwissLaw.Gen.PfV.act.allInForce [("14b", "1"), ("14b", "2"), ("15", "1"), ("15", "2"), ("18", "2")] = true := by
  constructor <;> decide +kernel

end SwissLaw.PfG
