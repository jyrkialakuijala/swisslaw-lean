import SwissLaw.Basic
import SwissLaw.ERV.Concentration
import SwissLaw.Gen.Upcoming2027.RVV_FINMA

/-!
# Die Positionen der Risikoverteilung ab 1. Januar 2027 — RVV-FINMA

Source: Verordnung der FINMA über die Risikoverteilung der Banken und
Wertpapierhäuser (Risikoverteilungsverordnung-FINMA, RVV-FINMA) vom 8. Mai 2026,
SR 952.034.1, in force from 1 January 2027 (`sources/upcoming/`). It replaces
FINMA circular 2019/1.

`SwissLaw.ERV.Concentration` takes the total position towards a counterparty as
an input. This module computes the parts of it that the RVV-FINMA prescribes:
* who is connected (Art. 1 and 2);
* the intragroup limit towards foreign group companies (Art. 4–6);
* netting in the trading book (Art. 11–13);
* positions towards central counterparties (Art. 15);
* covered bonds (Art. 17);
* the look-through into funds and securitisations (Art. 19–21);
* unsettled transactions (Art. 23);
* the exemptions for collateral providers (Art. 25 and 27);
* the reliefs for banks of categories 4 and 5 (Art. 28–30 and 32).
The total position then feeds `Concentration.isLargeExposure` and
`Concentration.withinLimit`.

Throughout, the RVV-FINMA measures thresholds against «des nach den Artikeln
31–40 ERV korrigierten anrechenbaren Kernkapitals», that is `Bank.tier1`.
For a systemically important bank this is wider than `Bank.base` (Art. 136 ERV).
Art. 4–6 use the adjusted CET1 instead («nach den Artikeln 31–33 und 35–40 ERV
korrigierten anrechenbaren harten Kernkapitals»).
-/

namespace SwissLaw.ERV.Positions

open SwissLaw.ERV SwissLaw.ERV.Concentration

/-! ## Connected counterparties (Art. 1 and 2) -/

/-- **Art. 1 Abs. 1 RVV-FINMA.** «Ein Kontrollverhältnis zwischen
Gegenparteien liegt vor, wenn: a. eine Gegenpartei direkt oder indirekt mit mehr
als der Hälfte der Stimmen an der anderen Gegenpartei beteiligt ist; oder b.
eine Gegenpartei die andere Gegenpartei auf andere Weise beherrscht.» `votes`
held directly or indirectly, of `totalVotes`; `dominates` is the finding under
Abs. 2. -/
def controls (votes totalVotes : Nat) (dominates : Bool) : Bool :=
  decide (totalVotes < 2 * votes) || dominates

/-- **Art. 2 Abs. 2 Bst. a RVV-FINMA.** «Mindestens die Hälfte der jährlichen
Bruttoeinnahmen oder -ausgaben der einen Gegenpartei stammen aus Transaktionen
mit der anderen Gegenpartei.» -/
def dependentByFlows (incomeWith income expensesWith expenses : CHF) : Bool :=
  (decide (0 < income) && decide (income ≤ 2 * incomeWith)) ||
    (decide (0 < expenses) && decide (expenses ≤ 2 * expensesWith))

/-- Exactly half the votes is not control under Bst. a; exactly half the income
is dependence. -/
theorem half_votes_not_control : controls 50 100 false = false := by decide
theorem half_income_dependent : dependentByFlows 50 100 0 0 = true := by decide

/-! ## Intragroup positions towards foreign group companies (Art. 4–6) -/

/-- **Art. 4 Abs. 2 RVV-FINMA.** «Überschreiten die Positionen nach Absatz 1 100
Prozent des nach den Artikeln 31–33 und 35–40 ERV korrigierten anrechenbaren
harten Kernkapitals der Bank, so beurteilt die FINMA, ob die Ausnahme von der
Obergrenze nach Artikel 111a Absatz 1 ERV einzuschränken ist.»

**Art. 5 Abs. 1 Bst. a** names the same figure as a mismatch: «Die
Gesamtposition der Bank gegenüber einer oder mehreren ausländischen
Gruppengesellschaften übersteigt das nach den Artikeln 31–33 und 35–40 ERV
korrigierte anrechenbare harte Kernkapital der Bank.» -/
def finmaAssesses (intragroupForeign cet1 : CHF) : Bool := decide (cet1 < intragroupForeign)

/-- **Art. 5 Abs. 2 RVV-FINMA.** «Das freie harte Kernkapital ist die Differenz
zwischen dem nach den Artikeln 31–33 und 35–40 ERV korrigierten anrechenbaren
harten Kernkapital der Bank und dem erforderlichen harten Kernkapital.» -/
def freeCet1 (cet1 requiredCet1 : CHF) : CHF := cet1 - requiredCet1

/-- **Art. 5 Abs. 1 RVV-FINMA.** A mismatch under Bst. a, or under Bst. b: «Die
Positionen der Bank gegenüber einer oder mehreren ausländischen
Gruppengesellschaften, die den Charakter einer Eigenmittelrückzahlung haben,
übersteigen auch nach Risikominderung durch Garantien oder Verrechnung das freie
harte Kernkapital der Bank.» `capitalReturn` is after that risk mitigation. -/
def mismatch (intragroupForeign capitalReturn cet1 requiredCet1 : CHF) : Bool :=
  finmaAssesses intragroupForeign cet1 || decide (freeCet1 cet1 requiredCet1 < capitalReturn)

/-- **Art. 6 Abs. 1 RVV-FINMA.** The higher limit, in percent of the adjusted
CET1, for the part above FINMA's limit that consists only of guarantees: «a. 50
Prozent für Banken der Kategorie 3 nach Anhang 3 der Bankenverordnung vom 30.
April 2014 (BankV); b. 100 Prozent für Banken der Kategorien 4 und 5 nach
Anhang 3 BankV.» -/
def guaranteeLimit : Category → Option BasisPoints
  | .c3 => some 5000
  | .c4 | .c5 => some 10000
  | _ => none

/-- **Art. 6 RVV-FINMA.** The intragroup position towards foreign group
companies respects the limit FINMA set under Art. 4 Abs. 2, or the excess
qualifies under Art. 6. For the excess, all of the following must hold:
* it consists only of guarantees `guarantees` (one amount per third party
  whose position they mitigate);
* it is within the rate of Abs. 1;
* each guarantee is within 10 % of the adjusted CET1 (Abs. 2: «Die Garantien,
  die der Risikominderung in Bezug auf eine einzelne Drittpartei dienen, dürfen
  dabei höchstens 10 Prozent des nach den Artikeln 31–33 und 35–40 ERV
  korrigierten anrechenbaren harten Kernkapitals der Bank betragen.»).

Reading adopted [RVV-FINMA Art. 6 Abs. 1]: the rate of Abs. 1 limits the excess, the «darüber liegende
Teil», measured against the adjusted CET1 as in Art. 4 Abs. 2. -/
def intragroupWithin (cat : Category) (cet1 finmaLimit total : CHF) (guarantees : List CHF) :
    Bool :=
  decide (total ≤ finmaLimit) ||
    match guaranteeLimit cat with
    | none => false
    | some r =>
      let excess := total - finmaLimit
      decide (excess ≤ guarantees.foldr (· + ·) 0) && decide (atMostRate excess cet1 r) &&
        guarantees.all fun g => decide (atMostRate g cet1 1000)

/-! ## Netting in the trading book (Art. 11–13) -/

/-- Long and short positions in debt and equity instruments of one issuer, by
rank category, the most senior first (Art. 12 Abs. 2: «mindestens drei
Rangkategorien»). -/
abbrev Ranks := List (CHF × CHF)

/-- How much of the long positions the short positions may offset. **Art. 12
Abs. 1 RVV-FINMA**: «Long- und Short-Positionen in Schuldverschreibungen und in
Instrumenten mit Beteiligungscharakter derselben Emittentin oder desselben
Emittenten können untereinander verrechnet werden, wenn die Short-Position
gleich- oder nachrangig zur Long-Position ist.»

A short position may offset any long position of its own rank or a more senior
one. Going from the most senior rank down, each rank's shorts take what is
left of the longs seen so far. Since the longs available to a rank are also
available to every more junior rank, this offsets as much as any assignment
can (`offsetFrom_maximal`, `greedy_admissible`). -/
def offsetFrom : CHF → Ranks → CHF
  | _, [] => 0
  | pool, (l, s) :: rest =>
    let p := pool + l
    let u := min p s
    u + offsetFrom (p - u) rest

def totalLong (rs : Ranks) : CHF := rs.foldr (fun x acc => x.1 + acc) 0

/-- **Art. 11 RVV-FINMA.** The position towards the issuer after netting.
Abs. 2: «Erzeugt diese Verrechnung eine Netto-Short-Position gegenüber einer
Gegenpartei, so entspricht diese Position dem Wert Null.» -/
def netPosition (rs : Ranks) : CHF := totalLong rs - offsetFrom 0 rs

theorem offsetFrom_le (pool : CHF) (rs : Ranks) : offsetFrom pool rs ≤ pool + totalLong rs := by
  induction rs generalizing pool with
  | nil => simp [offsetFrom, totalLong]
  | cons x rest ih =>
    obtain ⟨l, s⟩ := x
    have h := ih (pool + l - min (pool + l) s)
    show min (pool + l) s + offsetFrom (pool + l - min (pool + l) s) rest ≤
      pool + (l + totalLong rest)
    omega

/-- Netting never offsets more than the longs: the net position plus the offset
is the long total. -/
theorem net_add_offset (rs : Ranks) : netPosition rs + offsetFrom 0 rs = totalLong rs := by
  have := offsetFrom_le 0 rs
  unfold netPosition; omega

/-! ### Netting by rank is maximal (ROADMAP 169)

An admissible netting says, rank by rank from the most senior, how much of that rank's shorts
offsets longs: at most the rank's shorts, and at most the longs of its own and more senior ranks
not used yet (`pool` carries what is left). The longs open to a rank are a prefix of the list, so
by Hall's condition an amount per rank meeting these bounds is the same as an assignment of
shorts to individual longs of equal or more senior rank. `offsetFrom` offsets at least as much as
any of them, and is one of them. -/

/-- `us` (one amount per rank) is an admissible netting of `rs` with `pool` longs left over from
more senior ranks. -/
def admissible : CHF → Ranks → List CHF → Prop
  | _, [], [] => True
  | pool, (l, s) :: rest, u :: us => u ≤ s ∧ u ≤ pool + l ∧ admissible (pool + l - u) rest us
  | _, _, _ => False

def sumList : List CHF → CHF
  | [] => 0
  | x :: xs => x + sumList xs

/-- What the rule of `offsetFrom` takes at each rank. -/
def greedyUse : CHF → Ranks → List CHF
  | _, [] => []
  | pool, (l, s) :: rest => min (pool + l) s :: greedyUse (pool + l - min (pool + l) s) rest

/-- A larger pool helps by at most its excess. -/
theorem offsetFrom_pool_add (p d : CHF) (rs : Ranks) : offsetFrom (p + d) rs ≤ offsetFrom p rs + d := by
  induction rs generalizing p d with
  | nil => simp [offsetFrom]
  | cons x rest ih =>
    obtain ⟨l, s⟩ := x
    show min (p + d + l) s + offsetFrom (p + d + l - min (p + d + l) s) rest ≤
      min (p + l) s + offsetFrom (p + l - min (p + l) s) rest + d
    have h := ih (p + l - min (p + l) s) (d - (min (p + d + l) s - min (p + l) s))
    rw [show p + l - min (p + l) s + (d - (min (p + d + l) s - min (p + l) s)) =
      p + d + l - min (p + d + l) s by omega] at h
    omega

/-- **`offsetFrom` offsets at least as much as any admissible netting.** -/
theorem offsetFrom_maximal (pool : CHF) (rs : Ranks) (us : List CHF) (h : admissible pool rs us) :
    sumList us ≤ offsetFrom pool rs := by
  induction rs generalizing pool us with
  | nil =>
    cases us with
    | nil => simp [sumList, offsetFrom]
    | cons _ _ => exact h.elim
  | cons x rest ih =>
    obtain ⟨l, s⟩ := x
    cases us with
    | nil => exact h.elim
    | cons u us =>
      obtain ⟨hs, hp, hr⟩ := h
      have h1 := ih (pool + l - u) us hr
      have h2 := offsetFrom_pool_add (pool + l - min (pool + l) s) (min (pool + l) s - u) rest
      rw [show pool + l - min (pool + l) s + (min (pool + l) s - u) = pool + l - u by omega] at h2
      show u + sumList us ≤ min (pool + l) s + offsetFrom (pool + l - min (pool + l) s) rest
      omega

/-- **`offsetFrom` is itself admissible**: it never offsets a short against a more junior long. -/
theorem greedy_admissible (pool : CHF) (rs : Ranks) :
    admissible pool rs (greedyUse pool rs) ∧ sumList (greedyUse pool rs) = offsetFrom pool rs := by
  induction rs generalizing pool with
  | nil => exact ⟨trivial, rfl⟩
  | cons x rest ih =>
    obtain ⟨l, s⟩ := x
    have h := ih (pool + l - min (pool + l) s)
    refine ⟨⟨Nat.min_le_right _ _, Nat.min_le_left _ _, h.1⟩, ?_⟩
    show min (pool + l) s + sumList (greedyUse (pool + l - min (pool + l) s) rest) = _
    rw [h.2]; rfl

/-- So the net position of Art. 11 is the least any admissible netting leaves. -/
theorem netPosition_least (rs : Ranks) (us : List CHF) (h : admissible 0 rs us) :
    netPosition rs ≤ totalLong rs - sumList us := by
  have := offsetFrom_maximal 0 rs us h
  unfold netPosition; omega

/-- A short position cannot offset a more junior long, and a net short counts as
zero (Art. 11 Abs. 2). -/
example : netPosition [(0, 100), (100, 0)] = 100 := by decide
/-- The short of 120 in the second rank offsets the 100 above it and 20 of its own
rank; the short of 10 in the third rank offsets 10 of what remains. -/
example : netPosition [(100, 0), (50, 120), (30, 10)] = 50 := by decide

/-- **Art. 13 Abs. 1 and 2 RVV-FINMA.** A position hedged by a credit
derivative, when it may be netted against it («wenn: a. die Short-Position im
Basiswert gegenüber der abgesicherten Long-Position gleich- oder nachrangig ist;
und b. der Basiswert des Kreditderivats und die abgesicherte Position dieselbe
Emittentin oder denselben Emittenten haben»): «Bei einer Verrechnung ist eine
neue Position gegenüber der Sicherungsgeberin oder dem Sicherungsgeber im
Umfang der Verrechnung zu erfassen.»

**Abs. 3**: if the protection seller or the reference entity is not a financial
institution under LEX 30.28 and the hedge is a credit default swap, the credit
equivalent of the swap (`creditEquivalent`, by SA-CCR or the simpler methods of
Abs. 4) is recorded instead.

Returns the position left towards the issuer and the position towards the
protection seller. -/
def creditHedge (position protection : CHF) (nettable cds bothFinancial : Bool)
    (creditEquivalent : CHF) : CHF × CHF :=
  if nettable then
    let offset := min position protection
    (position - offset, if cds && !bothFinancial then creditEquivalent else offset)
  else (position, 0)

/-- Without Abs. 3, the hedge moves the position to the protection seller, and
none of it is lost. -/
theorem creditHedge_moves (p q : CHF) (cds : Bool) (ce : CHF) :
    (creditHedge p q true cds true ce).1 + (creditHedge p q true cds true ce).2 = p := by
  cases cds <;> simp [creditHedge] <;> omega

/-- **Art. 8 Abs. 3 RVV-FINMA.** «Der Wert der Position entspricht dem Betrag,
der bei Auslösen des Kreditschutzes fällig wird, abzüglich des absoluten Werts
des Kreditschutzes.» Sold protection, as a position towards the reference
entity. -/
def soldProtection (payout absValue : CHF) : CHF := payout - absValue

/-! ## Central counterparties (Art. 15) -/

/-- What a bank has at a central counterparty from clearing services. -/
inductive ClearingItem where
  /-- Bst. a: trades under Art. 77b Abs. 2 Bst. a–c ERV, at the value of their
  own approach. -/
  | trade (value : CHF)
  /-- Bst. b and c: a margin and its book value. -/
  | margin (bankruptcyRemote : Bool) (bookValue : CHF)
  /-- Bst. d and e: a default fund contribution. -/
  | defaultFund (prefunded : Bool) (bookValue : CHF)
  /-- Bst. f -/
  | equity (bookValue : CHF)
  deriving DecidableEq, Repr

/-- **Art. 15 Abs. 1 RVV-FINMA.** «b. eine Marge, die gegenüber der Gegenpartei
keinem Insolvenzrisiko ausgesetzt ist: zum Wert Null; c. eine Marge, die
gegenüber der Gegenpartei einem Insolvenzrisiko ausgesetzt ist: zum Buchwert der
geleisteten Margenzahlung; d. ein vorfinanzierter Beitrag zum Ausfallfonds: zum
Buchwert dieses Beitrags; e. ein nicht vorfinanzierter Beitrag zum
Ausfallfonds: zum Wert Null; f. eine Beteiligung am Eigenkapital: zum Buchwert
der Beteiligung.» -/
def ClearingItem.value : ClearingItem → CHF
  | .trade v => v
  | .margin true _ => 0
  | .margin false b => b
  | .defaultFund true b => b
  | .defaultFund false _ => 0
  | .equity b => b

/-! ## Covered bonds (Art. 17) -/

/-- **Art. 17 RVV-FINMA.** «Einer gedeckten Schuldverschreibung wird ein
Forderungswert von 20 Prozent ihres Nominalwerts zugewiesen, wenn bei ihrer
Ausgabe und während ihrer gesamten Laufzeit die Voraussetzungen nach Artikel
71b Absatz 1 Buchstaben a–e ERV erfüllt sind.» Otherwise (Abs. 2) «ein
Forderungswert von 100 Prozent ihres Nominalwerts». Rounded up to the franc. -/
def coveredBondValue (qualifies : Bool) (nominal : CHF) : CHF :=
  if qualifies then rateOfCeil 2000 nominal else nominal

/-- Art. 15 Bst. b and c: a margin of 500 counts at zero when bankruptcy-remote, at 500 otherwise. -/
example : (ClearingItem.margin true 500).value = 0 ∧ (ClearingItem.margin false 500).value = 500 := by decide

/-- The amount an item at a central counterparty stands for: the trade's value, or the book value. -/
def ClearingItem.book : ClearingItem → CHF
  | .trade v => v
  | .margin _ b => b
  | .defaultFund _ b => b
  | .equity b => b

/-- **A position at a central counterparty never exceeds its book value** (Art. 15 Abs. 1): each
letter takes the book value or zero. -/
theorem ClearingItem.value_le_book (i : ClearingItem) : i.value ≤ i.book := by
  cases i with
  | margin r b => cases r <;> simp [ClearingItem.value, ClearingItem.book]
  | defaultFund p b => cases p <;> simp [ClearingItem.value, ClearingItem.book]
  | _ => simp [ClearingItem.value, ClearingItem.book]

/-- **A covered bond's exposure value never exceeds its nominal value** (Art. 17), and a qualifying
one is at most a fifth of it, rounded up to the franc. -/
theorem coveredBondValue_le (q : Bool) (n : CHF) : coveredBondValue q n ≤ n := by
  unfold coveredBondValue rateOfCeil
  cases q <;> simp <;> omega

theorem coveredBondValue_qualifies (n : CHF) : coveredBondValue true n ≤ n / 5 + 1 := by
  unfold coveredBondValue rateOfCeil
  simp; omega

/-! ## Look-through (Art. 19–21) -/

/-- **Art. 19 Abs. 2–5 RVV-FINMA.** The threshold, in basis points of the
adjusted Kernkapital: 0,25 %, or «ein Grenzwert von 2 Prozent statt 0,25
Prozent» for banks of categories 4 and 5, and for banks of category 3 with
immaterial positions in investment structures. -/
def lookThroughThreshold (cat : Category) (immaterialCat3 : Bool) : BasisPoints :=
  match cat with
  | .c4 | .c5 => 200
  | .c3 => if immaterialCat3 then 200 else 25
  | _ => 25

/-- Art. 19 Abs. 5: a bank of category 3 with immaterial positions uses 2 %, otherwise 0,25 %. -/
example : lookThroughThreshold .c3 true = 200 ∧ lookThroughThreshold .c3 false = 25 := by decide

/-- To whom a position from an investment structure is assigned. -/
inductive Assignee where
  /-- The counterparty underlying the asset. -/
  | underlying
  /-- The investment structure itself. -/
  | structure
  /-- The counterparty «unbekannter Kunde», aggregated without netting. -/
  | unknownClient
  deriving DecidableEq, Repr

/-- **Art. 19 RVV-FINMA.** Where the bank's position in one asset of the
structure may go. `stake` is the bank's monetary interest in the structure,
`inAsset` its position in the asset (Art. 20 or 21). `identified` is whether
the bank can identify the assets and their counterparties (Abs. 4).

* Abs. 2 Bst. b: stake and position at or above the threshold: the
  underlying counterparty.
* Abs. 2 Bst. c and Abs. 3: below the threshold: the bank may choose.
* Abs. 4: unidentified: the structure below the threshold, «unbekannter Kunde»
  at or above it.

The first choice is the one the bank must take or, where it may choose, the
look-through. -/
def assignees (b : Bank) (thr : BasisPoints) (identified : Bool) (stake inAsset : CHF) :
    List Assignee :=
  let atThr (x : CHF) := decide (atLeastRate x b.tier1 thr)
  if !identified then
    if atThr stake then [.unknownClient] else [.structure]
  else if atThr stake && atThr inAsset then [.underlying]
  else [.underlying, .structure]

/-- **Each asset goes to exactly one counterparty** (Art. 19): the list of where it may go is never
empty and names no assignee twice, so whichever the bank picks, the position is counted once. -/
theorem assignees_ne_nil (b : Bank) (thr : BasisPoints) (i : Bool) (s a : CHF) :
    assignees b thr i s a ≠ [] := by
  cases i <;> by_cases h1 : atLeastRate s b.tier1 thr <;> by_cases h2 : atLeastRate a b.tier1 thr <;>
    simp [assignees, h1, h2]

theorem assignees_nodup (b : Bank) (thr : BasisPoints) (i : Bool) (s a : CHF) :
    (assignees b thr i s a).Nodup := by
  cases i <;> by_cases h1 : atLeastRate s b.tier1 thr <;> by_cases h2 : atLeastRate a b.tier1 thr <;>
    simp [assignees, h1, h2]

/-- Where the bank has no choice, it has exactly one: an unidentified asset (Abs. 4), or an
identified one at or above the threshold (Abs. 2 Bst. b). -/
theorem assignees_forced (b : Bank) (thr : BasisPoints) (i : Bool) (s a : CHF)
    (h : i = false ∨ (atLeastRate s b.tier1 thr ∧ atLeastRate a b.tier1 thr)) :
    (assignees b thr i s a).length = 1 := by
  rcases h with rfl | ⟨h1, h2⟩
  · by_cases h1 : atLeastRate s b.tier1 thr <;> simp [assignees, h1]
  · cases i <;> simp [assignees, h1, h2]

/-- An asset the bank can identify is never put on «unbekannter Kunde». -/
theorem identified_not_unknown (b : Bank) (thr : BasisPoints) (s a : CHF) :
    Assignee.unknownClient ∉ assignees b thr true s a := by
  by_cases h1 : atLeastRate s b.tier1 thr <;> by_cases h2 : atLeastRate a b.tier1 thr <;>
    simp [assignees, h1, h2]

/-! ### Art. 19 Abs. 4: one base for both letters (ROADMAP 124)

Abs. 4 Bst. a applies where the stakes are «kleiner als 0,25 Prozent des nach den Artikeln
31–40 ERV korrigierten anrechenbaren Kernkapitals», Bst. b where they are «mindestens 0,25
Prozent des nach den Artikeln 31–40 ERV korrigierten Kernkapitals». Bst. b drops
«anrechenbaren», in German and in French (whose letter b likewise drops the word for anrechenbar);
the Italian keeps it. It is the one place in the ERV and the RVV-FINMA that says «korrigierten
Kernkapitals» without «anrechenbaren», which the RVV-FINMA writes eight times, the ERV everywhere. Read as one base,
the two letters divide the case at the threshold; read as two, a stake between the two
thresholds falls under neither. `assignees` uses one base. -/

/-- Abs. 4 Bst. a: below the threshold of `base`. -/
def abs4a (base stake : CHF) (thr : BasisPoints) : Bool := !decide (atLeastRate stake base thr)
/-- Abs. 4 Bst. b: at or above the threshold of `base`. -/
def abs4b (base stake : CHF) (thr : BasisPoints) : Bool := decide (atLeastRate stake base thr)

/-- With one base, exactly one of Bst. a and b applies. -/
theorem abs4_one_base (base stake : CHF) (thr : BasisPoints) :
    (abs4a base stake thr != abs4b base stake thr) = true := by
  unfold abs4a abs4b; cases decide (atLeastRate stake base thr) <;> rfl

/-- With two bases, a stake can fall under neither: 3 is 0,3 % of a base of 1000 and
0,15 % of one of 2000, so it is not below 0,25 % of the first (Bst. a) nor at least
0,25 % of the second (Bst. b). -/
theorem abs4_two_bases : abs4a 1000 3 25 = false ∧ abs4b 2000 3 25 = false := by decide

/-- **Art. 20 RVV-FINMA.** «Bei Investmentstrukturen mit gleichem Rang der
Investorinnen oder Investoren entspricht die Position in einem Vermögenswert dem
Pro-Rata-Anteil der Bank an einer Investmentstruktur multipliziert mit dem Wert
des Vermögenswerts der Investmentstruktur.» The share is `held` of `total`
units; rounded up to the franc. -/
def equalRankPosition (held total assetValue : Nat) : CHF :=
  if total = 0 then 0 else (assetValue * held + total - 1) / total

/-- **Art. 21 RVV-FINMA.** For structures with tranches: «Der niedrigere der
beiden nach Buchstabe a ermittelten Werte ist mit dem Pro‑Rata-Anteil der
Beteiligung der Bank an der Tranche zu multiplizieren.» The two values are the
value of the bank's tranche and the nominal of the asset. -/
def trancheRankPosition (held total trancheValue assetNominal : Nat) : CHF :=
  equalRankPosition held total (min trancheValue assetNominal)

/-- The bank's position in one asset never exceeds its share of the tranche. -/
theorem tranche_le_share (h t v n : Nat) :
    trancheRankPosition h t v n ≤ equalRankPosition h t v := by
  unfold trancheRankPosition equalRankPosition
  split
  · exact Nat.le_refl 0
  · apply Nat.div_le_div_right
    have : min v n * h ≤ v * h := Nat.mul_le_mul_right h (Nat.min_le_left v n)
    omega

/-! ## Unsettled transactions (Art. 23) -/

/-- **Art. 23 RVV-FINMA.** «Der Forderungswert von Positionen aus nicht
abgewickelten Transaktionen (Art. 106 ERV) entspricht dem
Wiederbeschaffungswert abzüglich allfälliger Wertanpassungen.» -/
def unsettledValue (replacementValue adjustments : CHF) : CHF := replacementValue - adjustments

/-! ## Collateral providers (Art. 25 and 27) -/

/-- **Art. 25 Abs. 1 and 3 RVV-FINMA.** Under the comprehensive approach,
collateral need not be recorded towards its provider if the positions it
secures, without the collateral, are smaller than «a. 0,25 Prozent des nach den
Artikeln 31–40 ERV korrigierten anrechenbaren Kernkapitals der Bank; und b. 100
Millionen Franken.» Abs. 3: «Stellt die Bank fest, dass eine deutliche
Überdeckung vorliegt und die Sicherheiten breit genug diversifiziert sind, so
kann sie anstelle des Grenzwertes nach Absatz 1 Buchstabe a einen Grenzwert von
2 Prozent anwenden.» -/
def collateralExempt (b : Bank) (overcollateralisedDiversified : Bool) (secured : CHF) : Bool :=
  let r : BasisPoints := if overcollateralisedDiversified then 200 else 25
  decide (10000 * secured < r * b.tier1) && decide (secured < 100000000)

/-- The franc limit binds whatever the capital. -/
theorem collateral_franc_cap (b : Bank) (o : Bool) (s : CHF) (h : 100000000 ≤ s) :
    collateralExempt b o s = false := by
  simp [collateralExempt]; omega

/-- **Art. 27 RVV-FINMA.** «Führt die Erfassung von finanziellen Sicherheiten
nach den Artikeln 24 und 25 zu einer Überschreitung der Obergrenze gegenüber der
Sicherungsgeberin, so ist dies unter dem umfassenden Ansatz für längstens drei
Monate zulässig.» -/
def collateralExceedanceAllowed (since today : Date) : Prop := Date.withinMonths since today 3

instance (s t : Date) : Decidable (collateralExceedanceAllowed s t) := by
  unfold collateralExceedanceAllowed; infer_instance

/-! ## Reliefs for banks of categories 4 and 5 (Art. 28–30, 32) -/

def smallBank (cat : Category) : Bool := cat == .c4 || cat == .c5

/-- **Art. 28 Abs. 1 RVV-FINMA.** «Banken der Kategorien 4 und 5 nach Anhang 3
BankV können zusätzlich zum nach den Artikeln 31–40 ERV korrigierten
anrechenbaren Kernkapital stille Reserven berücksichtigen» for identifying
large exposures, for the limits and for the reporting thresholds. Only the
hidden reserves in «übrige Rückstellungen», set apart and marked as own funds,
after deferred taxes (Abs. 2). -/
def withHiddenReserves (b : Bank) (reserves : CHF) : Bank :=
  if smallBank b.category then { b with tier1 := b.tier1 + reserves } else b

/-- The reserves never make a position a large exposure. -/
theorem hiddenReserves_relieve (b : Bank) (r p : CHF) (h : isLargeExposure (withHiddenReserves b r) p) :
    isLargeExposure b p := by
  unfold withHiddenReserves at h
  split at h
  · exact large_anti_capital b r p h
  · exact h

/-- The counterparty of a sight or overnight position towards a bank (Art. 29
Abs. 1). -/
structure InterbankParty where
  systemic : Bool
  /-- The rating class (Anhang 2 ERV) from external ratings not based on an
  implicit state guarantee, if any. -/
  ratingClass : Option Nat
  /-- The rating class from ratings based on an implicit state guarantee. -/
  implicitRatingClass : Option Nat
  stateOwned : Bool
  /-- A cantonal bank whose canton is liable for all non-subordinated debt. -/
  cantonalFullGuarantee : Bool
  /-- Part of a domestic or foreign financial group (Abs. 3) … -/
  inGroup : Bool
  /-- … and its dominant banking entity. -/
  dominant : Bool
  /-- Intragroup, and the conditions of Art. 111a Abs. 1 ERV are met. -/
  intragroup : Bool
  intragroupConditions : Bool
  deriving Repr

/-- **Art. 32 RVV-FINMA.** Ratings based on an implicit state guarantee may be
used for Art. 29 «bis zum 31. Dezember 2027 … sofern kein entsprechendes
externes Rating vorliegt, das sich nicht auf eine implizite Staatsgarantie
abstützt». -/
def usableRating (p : InterbankParty) (on : Date) : Option Nat :=
  match p.ratingClass with
  | some c => some c
  | none =>
    if p.stateOwned || decide (on ≤ ⟨2027, 12, 31⟩) then p.implicitRatingClass else none

/-- **Art. 29 Abs. 1 and 3 RVV-FINMA.** «Banken der Kategorien 4 und 5 nach
Anhang 3 BankV können in Abweichung von Artikel 113 Absatz 1 ERV Positionen auf
Sicht oder Overnight … gegenüber folgenden Gegenparteien mit einem Satz von 50
Prozent gewichten: a. nicht systemrelevante Banken mit einem externen Rating der
Ratingklasse 1 oder 2 nach Anhang 2 ERV, wobei externe Ratings, die sich auf
eine implizite Staatsgarantie abstützen, nicht verwendet werden dürfen,
ausgenommen bei Positionen gegenüber Banken im Staatseigentum; b. nicht
systemrelevante Kantonalbanken, wenn der Kanton für alle nicht nachrangigen
Verbindlichkeiten haftet.» Within a financial group, only towards the dominant
banking entity, and intragroup only if Art. 111a Abs. 1 ERV is met (Abs. 3). -/
def interbankWeight (cat : Category) (p : InterbankParty) (on : Date) : BasisPoints :=
  let rated := match usableRating p on with
    | some c => decide (1 ≤ c ∧ c ≤ 2)
    | none => false
  let eligible := !p.systemic && (rated || p.cantonalFullGuarantee) &&
    (!p.inGroup || p.dominant) && (!p.intragroup || p.intragroupConditions)
  if smallBank cat && eligible then 5000 else 10000

/-- The relief never weights above the 100 % of Art. 113 Abs. 1 ERV, and only a
bank of category 4 or 5 gets it. -/
theorem interbankWeight_le (cat : Category) (p : InterbankParty) (on : Date) :
    interbankWeight cat p on ≤ 10000 ∧ (smallBank cat = false → interbankWeight cat p on = 10000) := by
  refine ⟨?_, fun h => by simp [interbankWeight, h]⟩
  unfold interbankWeight
  dsimp only
  generalize (_ && _ : Bool) = e
  cases e <;> decide

/-- **Art. 30 RVV-FINMA.** «Banken der Kategorien 4 und 5 nach Anhang 3 BankV
können in Abweichung von Artikel 113 Absatz 1 ERV bei Positionen, die durch
Wohnliegenschaften in der Schweiz grundpfandgesichert sind, denjenigen Teil der
Position, der unterhalb eines Belehnungsgrads nach Artikel 72a Absatz 1 ERV von
50 Prozent liegt, mit einem Satz von 0 Prozent gewichten.» The weighted
position: what lies above half the value of the property. -/
def residentialWeighted (cat : Category) (position propertyValue : CHF) : CHF :=
  if smallBank cat then position - min position (propertyValue / 2) else position

theorem residentialWeighted_le (cat : Category) (p v : CHF) : residentialWeighted cat p v ≤ p := by
  unfold residentialWeighted; split <;> omega

/-! ## The total position -/

/-- The parts of a total position towards one counterparty, computed as above. -/
structure Parts where
  /-- Banking-book positions after risk mitigation (Art. 113–119 ERV), weighted. -/
  bankingBook : CHF
  /-- Trading-book positions after netting (Art. 11–13), per issuer. -/
  tradingBook : List Ranks
  /-- Positions received as protection seller or collateral provider. -/
  asProvider : CHF
  /-- From look-through (Art. 19–21). -/
  lookThrough : CHF
  /-- At a central counterparty (Art. 15 and 16). -/
  clearing : List ClearingItem
  deriving Repr

def Parts.total (x : Parts) : CHF :=
  x.bankingBook + x.tradingBook.foldr (fun rs acc => netPosition rs + acc) 0 + x.asProvider +
    x.lookThrough + x.clearing.foldr (fun c acc => c.value + acc) 0

/-! ## Examples (invented figures) -/

/-- A category-4 bank with 300 million of adjusted Kernkapital. -/
def bankK : Bank := ⟨.c4, false, 300000000, 0⟩

-- Look-through threshold 2 %: 6 million.
#guard lookThroughThreshold .c4 false == 200
#guard assignees bankK 200 true 6000000 6000000 == [.underlying]
#guard assignees bankK 200 true 6000000 5999999 == [.underlying, .structure]
#guard assignees bankK 200 false 6000000 0 == [.unknownClient]
#guard assignees bankK 200 false 5999999 0 == [.structure]

-- 10 % of a fund holding a 40-million bond; a senior tranche of 25 million in
-- which the bank holds 40 %, against a 30-million loan in the pool.
#guard equalRankPosition 10 100 40000000 == 4000000
#guard trancheRankPosition 40 100 25000000 30000000 == 10000000

-- Collateral exemption: 0,25 % of 300 million is 750 000.
#guard collateralExempt bankK false 749999
#guard !collateralExempt bankK false 750000
#guard collateralExempt bankK true 5000000

-- A rated bank: 50 % for the small bank; a bank rated only on the state guarantee:
-- 50 % until the end of 2027, then 100 %.
#guard interbankWeight .c4 ⟨false, some 2, none, false, false, false, false, false, false⟩
    ⟨2027, 6, 1⟩ == 5000
#guard interbankWeight .c4 ⟨false, none, some 1, false, false, false, false, false, false⟩
    ⟨2027, 12, 31⟩ == 5000
#guard interbankWeight .c4 ⟨false, none, some 1, false, false, false, false, false, false⟩
    ⟨2028, 1, 1⟩ == 10000
#guard interbankWeight .c3 ⟨false, some 1, none, false, false, false, false, false, false⟩
    ⟨2027, 6, 1⟩ == 10000

-- A 900 000 mortgage on a 1,2-million home: 300 000 is weighted.
#guard residentialWeighted .c5 900000 1200000 == 300000

-- Category 3, adjusted CET1 400 million, FINMA's limit 400 million: 150 million of
-- guarantees above it (two third parties of 40 and 110 million). The second
-- guarantee exceeds 10 % of CET1.
#guard !intragroupWithin .c3 400000000 400000000 550000000 [40000000, 110000000]
#guard intragroupWithin .c3 400000000 400000000 480000000 [40000000, 40000000]

/-- The total position of `bankK` towards one group: 20 million of loans, bonds
of 15 million (senior) and 5 million (subordinated) with a 7-million short in
the subordinated debt, 3 million from a fund, and an initial margin of
2 million exposed to the CCP's insolvency. -/
def groupX : Parts :=
  ⟨20000000, [[(15000000, 0), (5000000, 7000000)]], 0, 3000000, [.margin false 2000000]⟩

-- 20 + (20 − 7) + 3 + 2 = 38 million: 12,7 % of 300 million, a large exposure.
#guard groupX.total == 38000000
#guard decide (isLargeExposure bankK groupX.total)
-- With 30 million of hidden reserves (Art. 28) it is 11,5 %, still large.
#guard decide (isLargeExposure (withHiddenReserves bankK 30000000) groupX.total)

/-- Every provision formalized here is in force in the generated structure of
the RVV-FINMA of 1 January 2027. -/
theorem positions_provisions_in_force :
    Gen.Upcoming2027.RVV_FINMA.act.allInForce
      [("1", "1/a"), ("1", "1/b"), ("2", "2/a"), ("4", "2"), ("5", "1/a"), ("5", "1/b"),
       ("5", "2"), ("6", "1/a"), ("6", "1/b"), ("6", "2"), ("8", "3"), ("11", "1"), ("11", "2"),
       ("12", "1"), ("12", "2"), ("13", "1/a"), ("13", "1/b"), ("13", "2"), ("13", "3"),
       ("15", "1/a"), ("15", "1/b"), ("15", "1/c"), ("15", "1/d"), ("15", "1/e"), ("15", "1/f"),
       ("17", "1"), ("17", "2"), ("19", "2/b"), ("19", "2/c"), ("19", "3"), ("19", "4/a"),
       ("19", "4/b"), ("19", "5"), ("20", ""), ("21", "a/1"), ("21", "a/2"), ("21", "b"),
       ("23", ""), ("25", "1/a"), ("25", "1/b"), ("25", "3"), ("27", ""), ("28", "1"),
       ("28", "2"), ("29", "1/a"), ("29", "1/b"), ("29", "3"), ("30", ""), ("32", "")] = true := by
  decide +kernel

end SwissLaw.ERV.Positions
