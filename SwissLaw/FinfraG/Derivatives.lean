import SwissLaw.Money
import SwissLaw.Gen.FinfraG
import SwissLaw.Gen.FinfraV

/-!
# Handel mit Derivaten — Art. 93–110 FinfraG, Art. 88, 92 und 100a FinfraV

Sources: Bundesgesetz über die Finanzmarktinfrastrukturen und das
Marktverhalten im Effekten- und Derivatehandel (Finanzmarktinfrastrukturgesetz,
FinfraG) vom 19. Juni 2015, SR 958.1, version of 1 February 2024; Verordnung
über die Finanzmarktinfrastrukturen und das Marktverhalten im Effekten- und
Derivatehandel (Finanzmarktinfrastrukturverordnung, FinfraV) vom 25. November
2015, SR 958.11, version of 1 January 2025.

The counterparty categories (financial or non-financial, small or not, by the
thresholds of Art. 88 FinfraV), and the duties to clear (Art. 97), to report
(Art. 104) and to mitigate risk (Art. 107–110) by category.

Inputs supplied by the caller: whether FINMA has made a class of derivatives
subject to clearing (Art. 101), whether the conditions of the intragroup
exemptions are met (Art. 103 and 111, which rest on assessments such as
«geeigneten zentralisierten Risikobewertungs-, -mess- und -kontrollverfahren»),
and which transactions reduce risk and are left out of the average gross
positions (Art. 98 Abs. 3 FinfraG, Art. 87 FinfraV).

Every counterparty is treated as if it had its seat in Switzerland: Art. 102
FinfraG applies the clearing duty to a foreign counterparty «wenn sie ihren Sitz
in der Schweiz hätte».
-/

namespace SwissLaw.FinfraG.Derivatives

/-! ## Counterparty categories -/

/-- **Art. 93 Abs. 2–4 and Art. 94 Abs. 1 FinfraG.**

Abs. 3: «Als Nichtfinanzielle Gegenparteien gelten Unternehmen, die nicht
Finanzielle Gegenparteien sind.» -/
inductive Counterparty where
  /-- Abs. 2 Bst. a–g (banks, securities firms, insurers, …); `small` under
  Art. 99. -/
  | financial (small : Bool)
  /-- Abs. 3; `small` under Art. 98. -/
  | nonFinancial (small : Bool)
  /-- Abs. 4: «Folgende Einrichtungen unterstehen nur der Meldepflicht gemäss
  Artikel 104: a. multilaterale Entwicklungsbanken; b. Organisationen … , die
  sich im Besitz von Bund, Kantonen oder Gemeinden befinden …». -/
  | reportingOnly
  /-- Art. 94 Abs. 1: «Dieses Kapitel gilt nicht für: a. Bund, Kantone und
  Gemeinden; …» (Bst. b and c name the national central bank and one
  international institution). -/
  | excluded
  deriving DecidableEq, Repr

namespace Counterparty

def isSmall : Counterparty → Bool
  | .financial s | .nonFinancial s => s
  | _ => false

def isSmallNfc : Counterparty → Bool
  | .nonFinancial s => s
  | _ => false

/-- Subject to the whole chapter (not only Art. 104, and not excluded). -/
def fullScope : Counterparty → Bool
  | .financial _ | .nonFinancial _ => true
  | _ => false

end Counterparty

/-- Average gross positions of a non-financial counterparty in outstanding OTC
derivatives, over 30 working days, by derivative category, in francs, without
the risk-reducing transactions of Art. 98 Abs. 3 FinfraG. -/
structure NfcPositions where
  credit : CHF
  equity : CHF
  interestRate : CHF
  foreignExchange : CHF
  commodityAndOther : CHF
  deriving Repr

/-- **Art. 88 Abs. 1 FinfraV.** «Für die Durchschnittsbruttopositionen
ausstehender OTC-Derivatgeschäfte von Nichtfinanziellen Gegenparteien gelten die
folgenden Schwellenwerte: a. Kreditderivate: 1,1 Milliarden Franken;
b. Aktienderivate: 1,1 Milliarden Franken; c. Zinsderivate: 3,3 Milliarden
Franken; d. Devisenderivate: 3,3 Milliarden Franken; e. Rohwarenderivate und
sonstige Derivate: 3,3 Milliarden Franken.» -/
def nfcThresholds : NfcPositions :=
  ⟨1100000000, 1100000000, 3300000000, 3300000000, 3300000000⟩

/-- **Art. 88 Abs. 2 FinfraV.** «Für die Durchschnittsbruttoposition aller
ausstehenden OTC-Derivatgeschäfte von Finanziellen Gegenparteien gilt ein
Schwellenwert von 8 Milliarden Franken auf Stufe Finanz- oder
Versicherungsgruppe.» -/
def fcThreshold : CHF := 8000000000

/-- Every category is below its threshold. -/
def NfcPositions.allBelow (p : NfcPositions) : Bool :=
  decide (p.credit < nfcThresholds.credit) && decide (p.equity < nfcThresholds.equity) &&
  decide (p.interestRate < nfcThresholds.interestRate) &&
  decide (p.foreignExchange < nfcThresholds.foreignExchange) &&
  decide (p.commodityAndOther < nfcThresholds.commodityAndOther)

/-- Some category exceeds its threshold. -/
def NfcPositions.someExceeds (p : NfcPositions) : Bool :=
  decide (nfcThresholds.credit < p.credit) || decide (nfcThresholds.equity < p.equity) ||
  decide (nfcThresholds.interestRate < p.interestRate) ||
  decide (nfcThresholds.foreignExchange < p.foreignExchange) ||
  decide (nfcThresholds.commodityAndOther < p.commodityAndOther)

/-- The sum of the positions over all categories. -/
def NfcPositions.total (p : NfcPositions) : CHF :=
  p.credit + p.equity + p.interestRate + p.foreignExchange + p.commodityAndOther

/-- The history that the four-month rule needs: whether the counterparty was
small, and the whole months since a position first exceeded its threshold. -/
structure History where
  wasSmall : Bool
  monthsSinceExceeding : Nat
  deriving Repr

/-- **Art. 98 FinfraG.** Abs. 1: «Eine Nichtfinanzielle Gegenpartei gilt als
klein, wenn alle ihre über 30 Arbeitstage berechneten gleitenden
Durchschnittsbruttopositionen in den massgebenden ausstehenden
OTC-Derivatgeschäften unter den Schwellenwerten liegen.» Abs. 2: «Übersteigt
eine der nach Absatz 1 berechneten Durchschnittsbruttopositionen einer
bestehenden kleinen Nichtfinanziellen Gegenpartei den massgebenden
Schwellenwert, so gilt diese Gegenpartei nach vier Monaten ab dem Zeitpunkt des
Übersteigens nicht mehr als klein.»

Reading adopted [FinfraG Art. 98]: literal. «unter» is strictly below; «übersteigt» is strictly
above. A counterparty is small if all positions are below, or if it was small,
some position exceeds and fewer than four months have passed. See
`exact_threshold_anomaly`. -/
def smallNfc (p : NfcPositions) (h : History) : Bool :=
  p.allBelow || (h.wasSmall && p.someExceeds && decide (h.monthsSinceExceeding < 4))

/-- **Art. 99 FinfraG.** Abs. 1: «Eine Finanzielle Gegenpartei gilt als klein,
wenn ihre über 30 Arbeitstage berechnete gleitende Durchschnittsbruttoposition
aller ausstehender OTC-Derivatgeschäfte unter dem Schwellenwert liegt.» Abs. 2:
the same four-month rule as Art. 98 Abs. 2. `gross` is taken at the level of the
group (Art. 88 Abs. 2 FinfraV). -/
def smallFc (gross : CHF) (h : History) : Bool :=
  decide (gross < fcThreshold) ||
    (h.wasSmall && decide (fcThreshold < gross) && decide (h.monthsSinceExceeding < 4))

/-! ## Trades -/

/-- A derivative transaction between counterparties `a` and `b`. -/
structure Trade where
  a : Counterparty
  b : Counterparty
  /-- Traded on a trading venue; otherwise an OTC transaction (Art. 97 Abs. 1). -/
  onTradingVenue : Bool
  /-- FINMA has made this class subject to clearing (Art. 101 Abs. 1). -/
  clearingClass : Bool
  /-- A foreign-exchange swap or forward settled payment versus payment
  (Art. 101 Abs. 3 Bst. b, Art. 107 Abs. 2 Bst. b). -/
  pvpFx : Bool
  /-- The conditions of Art. 103 are met (*assessment*). -/
  intragroupClearing : Bool
  /-- The conditions of Art. 111 are met (*assessment*). -/
  intragroupCollateral : Bool
  /-- Actually cleared through an authorised or recognised central
  counterparty. -/
  centrallyCleared : Bool
  /-- `a` is the selling counterparty (Art. 104 Abs. 2 Bst. b Ziff. 2;
  Art. 92 Abs. 3 FinfraV). -/
  aIsSeller : Bool
  deriving Repr

/-- The same trade seen from the other side. -/
def Trade.swap (t : Trade) : Trade := { t with a := t.b, b := t.a, aIsSeller := !t.aIsSeller }

/-- Neither excluded nor only subject to reporting, and not small. -/
def Counterparty.clearingEligible (c : Counterparty) : Bool := c.fullScope && !c.isSmall

/-- **Art. 97 FinfraG.** Abs. 1: «Gegenparteien haben Geschäfte mit Derivaten
nach Artikel 101, die sie nicht über einen Handelsplatz handeln
(OTC-Derivatgeschäfte), über eine durch die FINMA bewilligte oder anerkannte
zentrale Gegenpartei abzurechnen.» Abs. 2: «Diese Pflicht gilt nicht bei
Geschäften mit kleinen Gegenparteien oder bei Geschäften solcher Gegenparteien
untereinander.»

Counterparties of Art. 93 Abs. 4 are subject only to reporting; those of
Art. 94 Abs. 1 are outside the chapter (and Art. 86 Abs. 2 FinfraV: «Derivatgeschäfte
mit Gegenparteien mit Sitz oder Wohnsitz in der Schweiz, für welche die
Bestimmungen über den Handel mit Derivaten nicht gelten, müssen nicht über eine
zentrale Gegenpartei abgerechnet werden.»).

**Art. 101 Abs. 3 Bst. b FinfraG**: no clearing duty for «Währungsswaps und
-termingeschäfte, soweit sie Zug um Zug (payment versus payment) abgewickelt
werden». **Art. 103**: intragroup transactions. -/
def clearingDuty (t : Trade) : Bool :=
  !t.onTradingVenue && t.clearingClass && !t.pvpFx && !t.intragroupClearing &&
    t.a.clearingEligible && t.b.clearingEligible

/-- Who reports a transaction. -/
inductive Reporter where
  | partyA
  | partyB
  | centralCounterparty
  | nobody
  deriving DecidableEq, Repr

def Reporter.swap : Reporter → Reporter
  | .partyA => .partyB
  | .partyB => .partyA
  | r => r

/-- For the allocation of Art. 104: (financial?, small?), or `none` for a
counterparty outside the chapter.

Reading adopted [FinfraG Art. 93 Abs. 4]: an institution of Art. 93 Abs. 4 is treated as a non-small
non-financial counterparty. Abs. 4 Bst. b covers organisations only «soweit es
sich nicht um eine Finanzielle Gegenpartei handelt», and the threshold rules of
Art. 98 do not apply to institutions subject to Art. 104 alone. -/
def Counterparty.reportClass : Counterparty → Option (Bool × Bool)
  | .financial s => some (true, s)
  | .nonFinancial s => some (false, s)
  | .reportingOnly => some (false, false)
  | .excluded => none

/-- **Art. 104 FinfraG.** Abs. 2: «Zur Meldung verpflichtet sind: a. bei
Geschäften zwischen einer Finanziellen und einer Nichtfinanziellen
Gegenpartei: die Finanzielle Gegenpartei; b. bei Geschäften zwischen zwei
Finanziellen Gegenparteien: 1. die Finanzielle Gegenpartei, die nicht klein ist
nach Artikel 99, 2. die verkaufende Gegenpartei bei einem Geschäft zwischen
zwei kleinen oder zwei nicht kleinen Finanziellen Gegenparteien; …»

Abs. 3: «Handelt es sich um ein Geschäft zwischen Nichtfinanziellen
Gegenparteien, gilt Absatz 2 Buchstaben b und c sinngemäss. Ein Geschäft
zwischen kleinen Nichtfinanziellen Gegenparteien muss nicht gemeldet werden.»

Abs. 4: «Wird das Geschäft zentral abgerechnet, so erfolgt die Meldung durch die
zentrale Gegenpartei.» (The fallback for a recognised foreign central
counterparty that does not report is not modelled.)

**Art. 92 Abs. 1 FinfraV**: «Derivatgeschäfte mit Parteien, die von den
Bestimmungen über den Handel mit Derivaten ausgenommen sind, sind von der dem
Gesetz unterstellten Gegenpartei zu melden.» -/
def reportingParty (a b : Counterparty) (centrallyCleared aIsSeller : Bool) : Reporter :=
  if centrallyCleared then .centralCounterparty else
  match a.reportClass, b.reportClass with
  | none, none => .nobody
  | some _, none => .partyA
  | none, some _ => .partyB
  | some (fa, sa), some (fb, sb) =>
    if fa && !fb then .partyA
    else if fb && !fa then .partyB
    else if !fa && sa && sb then .nobody
    else if !sa && sb then .partyA
    else if sa && !sb then .partyB
    else if aIsSeller then .partyA else .partyB

def Trade.reporter (t : Trade) : Reporter := reportingParty t.a t.b t.centrallyCleared t.aIsSeller

/-- **Art. 107 FinfraG.** Abs. 1: «Für OTC-Derivatgeschäfte, die nicht über eine
durch die FINMA bewilligte oder anerkannte zentrale Gegenpartei abgerechnet
werden müssen, sind die Pflichten dieses Abschnitts einzuhalten.» Abs. 2: «Diese
Pflichten gelten nicht bei: a. Derivatgeschäften mit Gegenparteien nach den
Artikeln 93 Absatz 4 und 94 Absatz 1; b. Währungsswaps und -termingeschäften,
soweit sie Zug um Zug (payment versus payment) abgewickelt werden;
c. freiwillig über eine durch die FINMA bewilligte oder anerkannte zentrale
Gegenpartei abgerechneten Derivatgeschäften.» -/
def riskMitigationApplies (t : Trade) : Bool :=
  !t.onTradingVenue && !clearingDuty t && !t.centrallyCleared && !t.pvpFx &&
    t.a.fullScope && t.b.fullScope

/-- The duties of counterparty `a` in a trade. -/
structure Duties where
  /-- Art. 97. -/
  clearing : Bool
  /-- Art. 104. -/
  reporting : Bool
  /-- Art. 108 Bst. a: «die Vertragsbedingungen der Derivatgeschäfte rechtzeitig
  zu bestätigen». -/
  confirmation : Bool
  /-- Art. 108 Bst. b: «über Verfahren zu verfügen, um die Portfolios
  aufeinander abzustimmen und die damit verbundenen Risiken zu beherrschen,
  ausser die Gegenpartei ist eine kleine Nichtfinanzielle Gegenpartei». -/
  reconciliation : Bool
  /-- Art. 108 Bst. c: «über Verfahren zu verfügen, um Meinungsverschiedenheiten
  zwischen Parteien frühzeitig zu erkennen und auszuräumen». -/
  disputeResolution : Bool
  /-- Art. 109 Abs. 1: «Gegenparteien haben Derivate auf der Basis der aktuellen
  Kurse täglich zu bewerten.» -/
  dailyValuation : Bool
  /-- Art. 110 Abs. 1: «Gegenparteien mit Ausnahme der kleinen
  Nichtfinanziellen Gegenparteien haben angemessene Sicherheiten
  auszutauschen.» -/
  collateral : Bool
  deriving DecidableEq, Repr

/-- The duties of counterparty `a`.

Art. 108 Bst. b: «ausser die Gegenpartei ist eine kleine Nichtfinanzielle
Gegenpartei» is read as exempting the counterparty that is itself small and
non-financial, as Art. 110 Abs. 1 does.

**Art. 109 Abs. 2 FinfraG**: «Diese Pflicht gilt nicht bei Geschäften mit kleinen
Gegenparteien.» Reading adopted [FinfraG Art. 109 Abs. 2]: no daily valuation for any trade to which a
small counterparty is a party, on either side. Read literally from the side of
the small counterparty, its trade with a non-small one is not a trade «mit
kleinen Gegenparteien», and the small counterparty would have to value daily
while the larger one need not.

**Art. 111**: no collateral for intragroup trades meeting its conditions. -/
def dutiesOfA (t : Trade) : Duties :=
  let rm := riskMitigationApplies t
  { clearing := clearingDuty t
    reporting := t.reporter == .partyA
    confirmation := rm
    reconciliation := rm && !t.a.isSmallNfc
    disputeResolution := rm
    dailyValuation := rm && !t.a.isSmall && !t.b.isSmall
    collateral := rm && !t.a.isSmallNfc && !t.intragroupCollateral }

/-- **Art. 108 Bst. d FinfraG**: «regelmässig, aber mindestens zweimal jährlich
eine Portfoliokompression durchzuführen, soweit dies zur Verringerung ihres
Gegenparteirisikos angezeigt ist und soweit sie 500 oder mehr nicht zentral
abgerechnete OTC-Derivatgeschäfte offenstehen haben.» `indicated` is an
*assessment*. -/
def compressionDue (riskMitigation : Bool) (openNonCleared : Nat) (indicated : Bool) : Bool :=
  riskMitigation && indicated && decide (500 ≤ openNonCleared)

/-- **Art. 100a Abs. 1 FinfraV.** «Auf einen Austausch von Ersteinschuss- und
Nachschusszahlungen kann verzichtet werden, wenn: a. die auszutauschende
Sicherheit kleiner als 500 000 Franken wäre; b. am Geschäft kleine
Nichtfinanzielle Gegenparteien beteiligt sind.» -/
def collateralWaivable (t : Trade) (amount : CHF) : Bool :=
  decide (amount < 500000) || t.a.isSmallNfc || t.b.isSmallNfc

/-! ## Decision table

A standard trade: OTC, of a class subject to clearing, not a PvP FX
transaction, not intragroup, cleared exactly when clearing is mandatory, `a`
selling. -/

def standard (a b : Counterparty) : Trade :=
  { a, b, onTradingVenue := false, clearingClass := true, pvpFx := false,
    intragroupClearing := false, intragroupCollateral := false,
    centrallyCleared := a.clearingEligible && b.clearingEligible, aIsSeller := true }

abbrev FC := Counterparty.financial false
abbrev smallFC := Counterparty.financial true
abbrev NFC := Counterparty.nonFinancial false
abbrev smallNFC := Counterparty.nonFinancial true

/-- Rows: `a`'s duties, in the order clearing, reporting, confirmation,
reconciliation, dispute resolution, daily valuation, collateral. -/
def row (a b : Counterparty) : List Bool :=
  let d := dutiesOfA (standard a b)
  [d.clearing, d.reporting, d.confirmation, d.reconciliation, d.disputeResolution,
   d.dailyValuation, d.collateral]

-- Non-small counterparties clear; the central counterparty reports.
#guard row FC FC == [true, false, false, false, false, false, false]
#guard row FC NFC == [true, false, false, false, false, false, false]
#guard row NFC NFC == [true, false, false, false, false, false, false]
-- A small party on either side: no clearing; risk mitigation instead.
#guard row FC smallFC == [false, true, true, true, true, false, true]
#guard row smallFC FC == [false, false, true, true, true, false, true]
#guard row FC smallNFC == [false, true, true, true, true, false, true]
#guard row smallNFC FC == [false, false, true, false, true, false, false]
#guard row NFC smallNFC == [false, true, true, true, true, false, true]
#guard row smallNFC NFC == [false, false, true, false, true, false, false]
#guard row smallFC smallNFC == [false, true, true, true, true, false, true]
-- Two small non-financial counterparties: no clearing, no reporting.
#guard row smallNFC smallNFC == [false, false, true, false, true, false, false]
-- Two small financial counterparties: the seller reports.
#guard row smallFC smallFC == [false, true, true, true, true, false, true]
-- With the Confederation (Art. 94 Abs. 1): only reporting, by the subject party.
#guard row FC .excluded == [false, true, false, false, false, false, false]
#guard row smallNFC .excluded == [false, true, false, false, false, false, false]
-- With a multilateral development bank (Art. 93 Abs. 4).
#guard row FC .reportingOnly == [false, true, false, false, false, false, false]
#guard row smallNFC .reportingOnly == [false, false, false, false, false, false, false]

/-! ## Consequences -/

/-- Small non-financial counterparties are exempt from clearing, on either
side of the trade. -/
theorem smallNfc_exempt_clearing (t : Trade) (h : t.a = smallNFC ∨ t.b = smallNFC) :
    clearingDuty t = false := by
  rcases h with h | h <;>
    simp [clearingDuty, h, Counterparty.clearingEligible, Counterparty.isSmall]

/-- More generally, a small counterparty of either kind is never subject to the
clearing duty (Art. 97 Abs. 2). -/
theorem small_exempt_clearing (t : Trade) (h : t.a.isSmall = true ∨ t.b.isSmall = true) :
    clearingDuty t = false := by
  rcases h with h | h <;> simp [clearingDuty, Counterparty.clearingEligible, h]

/-- The clearing duty binds both counterparties alike. -/
theorem clearing_symm (t : Trade) : clearingDuty t.swap = clearingDuty t := by
  simp only [clearingDuty, Trade.swap]
  cases t.a.clearingEligible <;> cases t.b.clearingEligible <;> simp

/-- Clearing and the risk-mitigation duties exclude each other (Art. 107
Abs. 1). -/
theorem clearing_excludes_riskMitigation (t : Trade) (h : clearingDuty t = true) :
    riskMitigationApplies t = false := by
  simp [riskMitigationApplies, h]

/-- Two non-small counterparties in full scope must clear an OTC trade of a
class subject to clearing, unless an exemption for PvP FX or intragroup trades
applies. -/
theorem nonSmall_must_clear (t : Trade) (ha : t.a.clearingEligible = true)
    (hb : t.b.clearingEligible = true) (hv : t.onTradingVenue = false)
    (hc : t.clearingClass = true) (hp : t.pvpFx = false) (hi : t.intragroupClearing = false) :
    clearingDuty t = true := by
  simp [clearingDuty, ha, hb, hv, hc, hp, hi]

/-- A small non-financial counterparty never has to reconcile portfolios nor
exchange collateral. -/
theorem smallNfc_no_reconciliation_no_collateral (t : Trade) (h : t.a = smallNFC) :
    (dutiesOfA t).reconciliation = false ∧ (dutiesOfA t).collateral = false := by
  simp [dutiesOfA, h, Counterparty.isSmallNfc]

/-- A small *financial* counterparty is not exempt from collateral: only small
non-financial counterparties are (Art. 110 Abs. 1). -/
theorem smallFc_collateral : (dutiesOfA (standard smallFC FC)).collateral = true := by decide

/-- Reporting is allocated the same way from either side: swapping the
parties and the role of seller swaps the reporter. -/
theorem reporter_swap (a b : Counterparty) (c s : Bool) :
    reportingParty b a c (!s) = (reportingParty a b c s).swap := by
  rcases a with s1 | s1 | _ | _ <;> rcases b with s2 | s2 | _ | _ <;> cases c <;> cases s <;>
    (try cases s1) <;> (try cases s2) <;> rfl

/-- Nobody reports an uncleared trade exactly when both counterparties are
outside the chapter or both are small non-financial counterparties. -/
theorem reporter_nobody_iff (a b : Counterparty) (s : Bool) :
    reportingParty a b false s = .nobody ↔
      (a = .excluded ∧ b = .excluded) ∨ (a = smallNFC ∧ b = smallNFC) := by
  rcases a with s1 | s1 | _ | _ <;> rcases b with s2 | s2 | _ | _ <;> cases s <;>
    (try cases s1) <;> (try cases s2) <;> decide

/-- Finding: a small non-financial counterparty need not report a trade with
another small non-financial counterparty (Art. 104 Abs. 3), but must report
the same trade with the Confederation or a canton, since Art. 92 Abs. 1 FinfraV
places the report on «der dem Gesetz unterstellten Gegenpartei». -/
theorem smallNfc_reports_against_excluded :
    reportingParty smallNFC smallNFC false true = .nobody ∧
    reportingParty smallNFC .excluded false true = .partyA := by decide

/-- Finding: Art. 110 Abs. 1 obliges a financial counterparty to «austauschen»
collateral with a small non-financial counterparty, which itself is not
obliged. Art. 100a Abs. 1 Bst. b FinfraV resolves this by allowing a waiver. -/
theorem collateral_one_sided :
    (dutiesOfA (standard FC smallNFC)).collateral = true ∧
    (dutiesOfA (standard smallNFC FC)).collateral = false ∧
    collateralWaivable (standard FC smallNFC) 10000000 = true := by decide

/-- A non-financial counterparty whose positions sum to less than 1,1 billion
francs is small: no category can reach its threshold. -/
theorem nfc_small_of_total (p : NfcPositions) (h : History) (ht : p.total < 1100000000) :
    smallNfc p h = true := by
  have : p.allBelow = true := by
    simp only [NfcPositions.total] at ht
    simp only [NfcPositions.allBelow, nfcThresholds, Bool.and_eq_true]
    and_intros <;> apply decide_eq_true <;> omega
  simp [smallNfc, this]

/-- Lower positions never make a counterparty non-small (if it was small by
Art. 98 Abs. 1). -/
theorem allBelow_mono (p q : NfcPositions) (hq : q.allBelow = true)
    (h1 : p.credit ≤ q.credit) (h2 : p.equity ≤ q.equity) (h3 : p.interestRate ≤ q.interestRate)
    (h4 : p.foreignExchange ≤ q.foreignExchange)
    (h5 : p.commodityAndOther ≤ q.commodityAndOther) : p.allBelow = true := by
  simp only [NfcPositions.allBelow, nfcThresholds, Bool.and_eq_true] at *
  obtain ⟨⟨⟨⟨g1, g2⟩, g3⟩, g4⟩, g5⟩ := hq
  have g1 := of_decide_eq_true g1
  have g2 := of_decide_eq_true g2
  have g3 := of_decide_eq_true g3
  have g4 := of_decide_eq_true g4
  have g5 := of_decide_eq_true g5
  and_intros <;> apply decide_eq_true <;> omega

/-- Finding: a non-financial counterparty can be small with total positions of
just under 12,1 billion francs (1,1 + 1,1 + 3 × 3,3), while a financial
counterparty with 8 billion is not small. Company B, an industrial firm,
holds 12,09 billion; Fund F holds 8,01 billion. -/
theorem nfc_small_above_fc_threshold :
    let p : NfcPositions := ⟨1099000000, 1099000000, 3299000000, 3299000000, 3299000000⟩
    p.total = 12095000000 ∧ smallNfc p ⟨false, 0⟩ = true ∧
    smallFc 8010000000 ⟨false, 0⟩ = false := by decide

/-- Finding (Art. 98 Abs. 1 and 2): «unter» and «übersteigt» leave a gap at the
threshold itself. Company B was small; one month ago its credit-derivative
position rose. If it rose to exactly 1,1 billion, B is at once no longer small
(not «unter»), but if it rose one franc above, B stays small for four months
(the grace of Abs. 2 applies only to «Übersteigen»). The same holds for
financial counterparties at exactly 8 billion. -/
theorem exact_threshold_anomaly :
    smallNfc ⟨1100000000, 0, 0, 0, 0⟩ ⟨true, 1⟩ = false ∧
    smallNfc ⟨1100000001, 0, 0, 0, 0⟩ ⟨true, 1⟩ = true ∧
    smallFc 8000000000 ⟨true, 1⟩ = false ∧ smallFc 8000000001 ⟨true, 1⟩ = true := by decide

/-- After four months above the threshold, the grace period has run out. -/
example : smallNfc ⟨1200000000, 0, 0, 0, 0⟩ ⟨true, 4⟩ = false := by decide

/-- A newcomer above the threshold gets no grace period. -/
example : smallFc 9000000000 ⟨false, 0⟩ = false := by decide

/-- Bank A and Bank C, both non-small, trade a PvP FX swap OTC: no clearing
(Art. 101 Abs. 3 Bst. b) and no risk-mitigation duties (Art. 107 Abs. 2
Bst. b); Bank A, the seller, reports. -/
example :
    let t : Trade := { standard FC FC with pvpFx := true, centrallyCleared := false }
    clearingDuty t = false ∧ riskMitigationApplies t = false ∧ t.reporter = .partyA := by
  decide

/-- With 600 open uncleared trades and compression indicated, Bank A must
compress; with 499, not. -/
example : compressionDue true 600 true = true ∧ compressionDue true 499 true = false := by decide

/-- Every provision cited in this module is in force in the generated
structures of the FinfraG and the FinfraV. -/
theorem derivatives_provisions_in_force :
    Gen.FinfraG.act.allInForce
      [("93", "2"), ("93", "3"), ("93", "4"), ("93", "4/a"), ("93", "4/b"), ("94", "1"),
       ("94", "1/a"), ("94", "1/b"), ("94", "1/c"), ("97", "1"), ("97", "2"), ("98", "1"),
       ("98", "2"), ("98", "3"), ("99", "1"), ("99", "2"), ("101", "1"), ("101", "3/b"),
       ("102", ""), ("103", ""), ("104", "2/a"), ("104", "2/b/1"), ("104", "2/b/2"),
       ("104", "3"), ("104", "4"), ("107", "1"), ("107", "2/a"), ("107", "2/b"),
       ("107", "2/c"), ("108", "a"), ("108", "b"), ("108", "c"), ("108", "d"), ("109", "1"),
       ("109", "2"), ("110", "1"), ("111", "")] = true ∧
    Gen.FinfraV.act.allInForce
      [("86", "2"), ("87", ""), ("88", "1/a"), ("88", "1/b"), ("88", "1/c"), ("88", "1/d"),
       ("88", "1/e"), ("88", "2"), ("92", "1"), ("92", "3"), ("100a", "1/a"),
       ("100a", "1/b")] = true := by decide +kernel

end SwissLaw.FinfraG.Derivatives
