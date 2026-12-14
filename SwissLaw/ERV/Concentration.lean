import SwissLaw.ERV.Capital
import SwissLaw.Gen.Upcoming2027.ERV

/-!
# Risikoverteilung — Klumpenrisiken (Art. 95–103, 109, 111a, 113, 136 ERV)

Source: Verordnung über die Eigenmittel und Risikoverteilung für Banken und
Wertpapierhäuser (Eigenmittelverordnung, ERV) vom 1. Juni 2012, SR 952.03,
version of 24 January 2025.

When a position towards one counterparty (or a group of connected
counterparties) is a *Klumpenrisiko* (large exposure), the upper limits such a
position must respect, the exceedances the ordinance tolerates, and the
reporting thresholds. The capital measure throughout is the **Kernkapital**
(Tier 1) after the deductions of Art. 31–40, not the total capital
(*Eigenmittel*): the ordinance says «des nach den Artikeln 31–40 korrigierten
anrechenbaren Kernkapitals». For systemically important banks Art. 136 narrows
it further, to the Tier 1 not used for the gone-concern requirements.

The aggregated position (*Gesamtposition*, Art. 96, 113–119, after the risk
mitigation of Art. 119) is an input, as are the classifications of
counterparties.

Not modelled: FINMA's powers in the individual case under Art. 112 Abs. 2 (lower upper limits,
Bst. a; withdrawing the exception for positions within the group, Bst. d; other weights, Bst. g;
declaring counterparties connected or not, Bst. i and j). Only the period of Bst. h is a
parameter (`periodMonths`). A lowered limit or a changed weight enters through the inputs; the
outcomes computed here are those of the ordinance's own limits.
-/

namespace SwissLaw.ERV.Concentration

open SwissLaw.ERV

/-! ## The capital measure (Art. 95 Abs. 1, Art. 136 Abs. 1) -/

/-- The bank whose positions are measured. -/
structure Bank where
  category : Category
  /-- Systemically important under Art. 8 Abs. 3 BankG, so that the 5th title
  (Art. 124 ff.) applies. -/
  systemic : Bool
  /-- Kernkapital after the deductions of Art. 31–40. -/
  tier1 : CHF
  /-- The part of that Kernkapital used to meet the requirements for
  additional loss-absorbing funds (Art. 132 ff.); relevant only for a
  systemically important bank. -/
  tier1UsedGoneConcern : CHF
  deriving Repr

/-- **Art. 95 Abs. 1 ERV**: the measure is «des nach den Artikeln 31–40
korrigierten anrechenbaren Kernkapitals der Bank».

**Art. 136 Abs. 1 ERV** for systemically important banks: «10 Prozent des nach
den Artikeln 31–40 korrigierten anrechenbaren Kernkapitals der Bank, das nicht
zur Erfüllung der Anforderungen an die zusätzlichen verlustabsorbierenden
Mittel verwendet wird». -/
def Bank.base (b : Bank) : CHF :=
  if b.systemic then b.tier1 - b.tier1UsedGoneConcern else b.tier1

/-- **Art. 95 Abs. 1 ERV.** «Ein Klumpenrisiko liegt vor, wenn die
Gesamtposition gegenüber einer Gegenpartei oder einer Gruppe verbundener
Gegenparteien 10 Prozent des nach den Artikeln 31–40 korrigierten anrechenbaren
Kernkapitals der Bank erreicht oder überschreitet.» -/
def isLargeExposure (b : Bank) (position : CHF) : Prop :=
  atLeastRate position b.base 1000

instance (b : Bank) (p : CHF) : Decidable (isLargeExposure b p) := by
  unfold isLargeExposure; infer_instance

/-! ## Counterparties and limits (Art. 97, 98, 136) -/

/-- Kinds of bank counterparty, as Art. 98 and 136 Abs. 2 distinguish them. -/
inductive BankKind where
  /-- A bank that is not systemically important, or a securities firm that
  Art. 68 Abs. 1 assigns to the position class *Banken* (Art. 98). -/
  | nonSystemic
  /-- «Positionen gegenüber anderen nach Artikel 8 Absatz 3 BankG
  systemrelevanten Banken» (Art. 136 Abs. 2 Bst. a). -/
  | domesticSystemic
  /-- A foreign bank designated as globally systemically important
  (Art. 136 Abs. 2 Bst. b). -/
  | foreignGlobalSystemic
  deriving DecidableEq, Repr

/-- The counterparty of a position, as far as the limits depend on it. -/
inductive Counterparty where
  /-- **Art. 97 Abs. 2 Bst. a**: «Positionen gegenüber Zentralbanken,
  Zentralregierungen und supranationalen Organisationen». -/
  | sovereign
  /-- **Bst. b**: «Positionen mit einer ausdrücklichen Garantie von
  Gegenparteien nach Buchstabe a». -/
  | sovereignGuaranteed
  /-- **Bst. c**: «Positionen, die durch finanzielle Sicherheiten von
  Gegenparteien nach Buchstabe a gedeckt sind». -/
  | sovereignCollateralised
  /-- **Bst. d**: «Positionen gegenüber qualifizierten zentralen Gegenparteien
  aus Dienstleistungen im Zusammenhang mit Abrechnungen
  (Clearing-Dienstleistungen)». -/
  | qccpClearing
  | bank (k : BankKind)
  | other
  deriving DecidableEq, Repr

/-- The positions of Art. 97 Abs. 2, for which «Diese Obergrenze gilt nicht». -/
def Counterparty.exempt : Counterparty → Bool
  | .sovereign | .sovereignGuaranteed | .sovereignCollateralised | .qccpClearing => true
  | _ => false

/-- The upper limit for a single large exposure, in basis points of the
capital measure; `none` where no limit applies.

* **Art. 97 Abs. 1 ERV.** «Ein Klumpenrisiko darf höchstens 25 Prozent des nach
  den Artikeln 31–40 korrigierten anrechenbaren Kernkapitals ausmachen.»
* **Art. 98 ERV.** «Für Banken der Kategorien 4 und 5 nach Anhang 3 BankV
  beträgt die Obergrenze für einzelne Klumpenrisiken gegenüber nicht
  systemrelevanten Banken und gegenüber Wertpapierhäusern, die nach Artikel 68
  Absatz 1 der Positionsklasse Banken zugeordnet sind, 100 Prozent des nach den
  Artikeln 31–40 korrigierten anrechenbaren Kernkapitals.»
* **Art. 136 Abs. 1bis ERV.** «Ein Klumpenrisiko darf höchstens 25 Prozent des
  Kernkapitals nach Absatz 1 betragen.»
* **Art. 136 Abs. 2 ERV.** «Ein Klumpenrisiko darf höchstens 15 Prozent des
  Kernkapitals nach Absatz 1 betragen bei: a. Positionen gegenüber anderen nach
  Artikel 8 Absatz 3 BankG systemrelevanten Banken; b. Positionen gegenüber
  ausländischen systemrelevanten Banken, die … bezeichnet werden.»

Art. 136 Abs. 4 («Im Übrigen gelten die Vorschriften zur Risikoverteilung nach
dem 4. Titel») keeps the exemptions of Art. 97 Abs. 2 for systemically
important banks.

Reading adopted [ERV Art. 98]: Art. 98 speaks of «nicht systemrelevanten Banken» without
saying under which law. A foreign bank designated as globally systemically
important is treated as systemically important, so that Art. 98 does not
apply to it; other foreign banks count as not systemically important.

The transition of Art. 136 Abs. 3 (twelve months after a designation) is not
modelled: the caller classifies a newly designated counterparty as
`nonSystemic` during that period. -/
def limit (b : Bank) : Counterparty → Option BasisPoints
  | .bank k =>
    if b.systemic && k != .nonSystemic then some 1500
    else if (b.category == .c4 || b.category == .c5) && k == .nonSystemic then some 10000
    else some 2500
  | c => if c.exempt then none else some 2500

/-- The position respects its upper limit. -/
def withinLimit (b : Bank) (c : Counterparty) (position : CHF) : Prop :=
  match limit b c with
  | none => True
  | some r => atMostRate position b.base r

instance (b : Bank) (c : Counterparty) (p : CHF) : Decidable (withinLimit b c p) := by
  unfold withinLimit; cases limit b c <;> infer_instance

/-! ## Groups of connected counterparties (Art. 96 Abs. 5, 109, 111a) -/

/-- **Art. 96 Abs. 5 ERV.** «Die Gesamtposition gegenüber einer Gruppe
verbundener Gegenparteien ergibt sich aus der Summe der Gesamtpositionen
gegenüber den einzelnen Gegenparteien.» -/
def groupPosition : List CHF → CHF
  | [] => 0
  | p :: ps => p + groupPosition ps

/-- **Art. 109 Abs. 3 ERV.** «Übersteigt die Gesamtposition gegenüber einer
einzelnen Gegenpartei 5 Prozent des anrechenbaren Kernkapitals, so ist innert
drei Monaten und fortan in angemessener Frequenz zu prüfen, ob Gegenparteien
voneinander wirtschaftlich abhängig sind.»

Reading adopted [ERV Art. 109 Abs. 3]: «des anrechenbaren Kernkapitals» is the same measure as in
Art. 95 Abs. 1 (for a systemically important bank, that of Art. 136 Abs. 1). -/
def dependenceCheckRequired (b : Bank) (position : CHF) : Prop :=
  exceedsRate position b.base 500

instance (b : Bank) (p : CHF) : Decidable (dependenceCheckRequired b p) := by
  unfold dependenceCheckRequired; infer_instance

/-- **Art. 111a Abs. 3 ERV.** «Gruppeninterne Positionen gegenüber anderen
Gruppengesellschaften unterliegen aggregiert der ordentlichen Obergrenze von 25
Prozent des nach den Artikeln 31–40 korrigierten anrechenbaren
Kernkapitals.» Positions towards group companies exempted under Abs. 1 are
left out by the caller. -/
def intraGroupWithinLimit (b : Bank) (positions : List CHF) : Prop :=
  atMostRate (groupPosition positions) b.base 2500

instance (b : Bank) (ps : List CHF) : Decidable (intraGroupWithinLimit b ps) := by
  unfold intraGroupWithinLimit; infer_instance

/-! ## Exceedances (Art. 99, 101) -/

/-- Why a position exceeds its limit. -/
inductive Cause where
  /-- **Art. 99 Abs. 2 ERV.** «Eine Überschreitung ist zulässig, wenn sie im
  Zusammenhang mit der Abwicklung des Kundenzahlungsverkehrs steht und
  längstens fünf Bankwerktage dauert.» `days` counts the bank working days the
  exceedance has lasted. -/
  | clientPayments (days : Nat)
  /-- **Art. 99 Abs. 3 ERV.** «Eine Überschreitung ist zudem zulässig, wenn sie
  einzig die Folge einer Verbindung bisher voneinander unabhängiger
  Gegenparteien oder einer Verbindung der Bank mit anderen Unternehmen des
  Finanzbereichs ist.» `months` since the legal completion of the
  combination; `increased` whether the bank actively increased the amount. -/
  | combination (months : Nat) (increased : Bool)
  | other
  deriving DecidableEq, Repr

/-- **Art. 99 Abs. 1 ERV.** «Die Obergrenze für ein Klumpenrisiko darf ausser
in den Fällen nach den Absätzen 2 und 3 nicht überschritten werden.»

**Art. 99 Abs. 4 ERV.** «Der Betrag, um den die Obergrenze aufgrund einer
Verbindung nach Absatz 3 überschritten wird, darf aktiv nicht weiter erhöht
werden. Die Überschreitung ist innerhalb von zwei Jahren nach dem rechtlichen
Vollzug der Verbindung zu beseitigen.» FINMA may set another period
(Art. 112 Abs. 2 Bst. h): `periodMonths`, by default 24. -/
def Cause.permits (periodMonths : Nat := 24) : Cause → Bool
  | .clientPayments d => decide (d ≤ 5)
  | .combination m inc => !inc && decide (m ≤ periodMonths)
  | .other => false

/-- The outcome for one position. -/
inductive Outcome where
  | withinLimit
  /-- Over the limit, but permitted by Art. 99 Abs. 2–4. -/
  | permittedExceedance
  /-- Over the limit without exception: Art. 101 applies. -/
  | violation
  deriving DecidableEq, Repr

def outcome (b : Bank) (c : Counterparty) (position : CHF) (cause : Cause)
    (periodMonths : Nat := 24) : Outcome :=
  if withinLimit b c position then .withinLimit
  else if cause.permits periodMonths then .permittedExceedance
  else .violation

/-- **Art. 101 ERV.** «Stellt die Bank fest, dass ein Klumpenrisiko die
Obergrenze überschreitet, ohne dass eine Ausnahme nach Artikel 99 vorliegt, so
muss sie dies unverzüglich ihrer Prüfgesellschaft und der FINMA melden … .
Ausgenommen von der Pflicht zur unverzüglichen Meldung sind Überschreitungen der
Obergrenze infolge des Abschlusstagprinzips, die sich aus Geschäftsvorfällen
zusammensetzen, die valutamässig in den nächsten zwei Bankwerktagen oder infolge
ausländischer Feiertage in den nächsten drei Bankwerktagen erfüllt werden.»

`tradeDateSettlementDays` is `some n` if the exceedance results only from the
trade-date principle and settles within `n` bank working days;
`foreignHoliday` whether a foreign holiday lengthens the period. -/
def immediateReportRequired (o : Outcome) (tradeDateSettlementDays : Option Nat)
    (foreignHoliday : Bool) : Bool :=
  o == .violation &&
    match tradeDateSettlementDays with
    | none => true
    | some n => !decide (n ≤ if foreignHoliday then 3 else 2)

/-! ## Reporting (Art. 100 Abs. 4) -/

/-- A position for the report: before and after the risk mitigation of
Art. 119 Abs. 1. -/
structure Position where
  counterparty : Counterparty
  /-- Gesamtposition after risk mitigation. -/
  net : CHF
  /-- The same position «ohne Anwendung der Risikominderung nach Artikel 119
  Absatz 1». -/
  gross : CHF
  deriving Repr

/-- **Art. 100 Abs. 4 ERV.** «Zu melden sind namentlich: a. alle
Klumpenrisiken; b. alle Positionen, die ohne Anwendung der Risikominderung nach
Artikel 119 Absatz 1 mindestens 10 Prozent des anrechenbaren Kernkapitals
betragen; c. alle Gesamtpositionen, für die keine Obergrenze gilt und die
mindestens 10 Prozent des anrechenbaren Kernkapitals betragen.»

Reading adopted [ERV Art. 100 Abs. 4]: «anrechenbaren Kernkapitals» is the measure of Art. 95
Abs. 1. -/
def reportable (b : Bank) (p : Position) : Prop :=
  isLargeExposure b p.net ∨ atLeastRate p.gross b.base 1000 ∨
    ((limit b p.counterparty).isNone ∧ atLeastRate p.net b.base 1000)

instance (b : Bank) (p : Position) : Decidable (reportable b p) := by
  unfold reportable; infer_instance

/-! ## Weighting (Art. 113) and underwriting (Art. 103) -/

/-- Kinds of position for the weighting of Art. 113. -/
inductive WeightClass where
  | standard
  /-- Cantons of rating classes 1 and 2 under Anhang 2. -/
  | cantonRated12
  /-- Domestic Pfandbriefe. -/
  | pfandbrief
  /-- Covered bonds under Art. 118 Abs. 1 Bst. c, with the rate FINMA sets. -/
  | coveredBond (rate : BasisPoints)
  deriving DecidableEq, Repr

/-- **Art. 113 ERV.** «1 Positionen gegenüber einer Gegenpartei sind
grundsätzlich mit einem Satz von 100 Prozent zu gewichten. 2 Davon abweichend
zu gewichten sind Positionen: a. gegenüber Kantonen der Ratingklassen 1 und 2
nach Anhang 2: mit einem Satz von 20 Prozent; b. in nach dem Pfandbriefgesetz
vom 25. Juni 1930 ausgegebenen inländischen Pfandbriefen: mit einem Satz von 10
Prozent; c. in gedeckten Schuldverschreibungen nach Artikel 118 Absatz 1
Buchstabe c: mit einem Satz von mindestens 20 Prozent.» The rate for covered
bonds is raised to 20 % if a lower one is supplied. -/
def weight : WeightClass → BasisPoints
  | .standard => 10000
  | .cantonRated12 => 2000
  | .pfandbrief => 1000
  | .coveredBond r => max r 2000

/-- The weighted position, rounded up to the franc. -/
def weighted (w : WeightClass) (amount : CHF) : CHF := rateOfCeil (weight w) amount

/-- **Art. 103 Bst. b ERV.** The credit conversion factor for firm underwriting
commitments: «1. 0,05 ab und mit dem Tag, an dem die feste Übernahmezusage
unwiderruflich eingegangen wird, 2. 0,1 am Tag der Liberierung der Emission, 3.
0,25 am zweiten und dritten Bankwerktag nach der Liberierung der Emission, 4.
0,5 am vierten Bankwerktag nach der Liberierung der Emission, 5. 0,75 am
fünften Bankwerktag nach der Liberierung der Emission, 6. 1 ab und mit dem
sechsten Bankwerktag nach der Liberierung der Emission.»

`daysAfterPayment` is `none` before the payment date (*Liberierung*), else the
number of bank working days since it (0 on the payment date itself).

Reading adopted [ERV Art. 103 Bst. b]: the list skips the **first** bank working day after the
payment date. It is given 0,25, the factor of the following days, so that the
factor never falls as time passes and the gap is closed on the cautious side.
-/
def underwritingFactor : Option Nat → BasisPoints
  | none => 500
  | some d =>
    if d = 0 then 1000 else if d ≤ 3 then 2500 else if d = 4 then 5000
    else if d = 5 then 7500 else 10000

/-! ## Consequences -/

/-- The thresholds in order: dependence check (5 %, strictly exceeded), large
exposure (10 %), the limits (15 %, 25 %, 100 %). -/
theorem threshold_order : (500 : Nat) < 1000 ∧ 1000 < 1500 ∧ 1500 < 2500 ∧ 2500 < 10000 := by
  decide

/-- Every limit that applies is at least the large-exposure threshold of 10 %. -/
theorem limit_ge_threshold (b : Bank) (c : Counterparty) (r : BasisPoints)
    (h : limit b c = some r) : 1000 ≤ r := by
  cases c <;> simp only [limit, Counterparty.exempt] at h <;> (repeat' split at h) <;>
    (simp at h) <;> omega

/-- A limit applies exactly to the positions Art. 97 Abs. 2 does not exempt. -/
theorem limit_none_iff (b : Bank) (c : Counterparty) :
    limit b c = none ↔ c.exempt = true := by
  cases c <;> simp only [limit, Counterparty.exempt] <;> (repeat' split) <;> simp_all

/-- A position over its limit is always a large exposure (and thus reportable
under Art. 100 Abs. 4 Bst. a). -/
theorem over_limit_is_large (b : Bank) (c : Counterparty) (p : CHF)
    (h : ¬ withinLimit b c p) : isLargeExposure b p := by
  unfold withinLimit at h
  cases hl : limit b c with
  | none => simp [hl] at h
  | some r =>
    simp only [hl, atMostRate] at h
    have := limit_ge_threshold b c r hl
    unfold isLargeExposure atLeastRate
    have : 1000 * b.base ≤ r * b.base := Nat.mul_le_mul_right _ this
    omega

/-- Every large exposure is reportable. -/
theorem large_is_reportable (b : Bank) (p : Position) (h : isLargeExposure b p.net) :
    reportable b p := Or.inl h

/-- Where risk mitigation only reduces positions (`net ≤ gross`), a position is
reportable exactly when its gross amount reaches 10 %: Bst. a and c add
nothing to Bst. b. -/
theorem reportable_iff_gross (b : Bank) (p : Position) (h : p.net ≤ p.gross) :
    reportable b p ↔ atLeastRate p.gross b.base 1000 := by
  unfold reportable isLargeExposure atLeastRate
  constructor
  · rintro (h1 | h2 | ⟨_, h3⟩) <;> omega
  · intro h2; exact Or.inr (Or.inl h2)

/-- With a positive capital measure, every large exposure (10 %) already
triggers the dependence check of Art. 109 Abs. 3 (over 5 %). -/
theorem large_triggers_check (b : Bank) (p : CHF) (hb : 0 < b.base)
    (h : isLargeExposure b p) : dependenceCheckRequired b p := by
  unfold isLargeExposure dependenceCheckRequired atLeastRate exceedsRate at *
  omega

/-- A larger position is no less a large exposure. -/
theorem large_mono (b : Bank) {p q : CHF} (hpq : p ≤ q) (h : isLargeExposure b p) :
    isLargeExposure b q := atLeastRate_mono hpq h

/-- More capital never turns a compliant position into a breach: the limits
are monotone in the capital measure. -/
theorem withinLimit_mono_capital (b : Bank) (x : CHF) (c : Counterparty) (p : CHF)
    (h : withinLimit b c p) : withinLimit { b with tier1 := b.tier1 + x } c p := by
  have hl : limit { b with tier1 := b.tier1 + x } c = limit b c := by
    cases c <;> rfl
  unfold withinLimit at *
  rw [hl]
  cases hr : limit b c with
  | none => trivial
  | some r =>
    simp only [hr, atMostRate, Bank.base] at *
    have : r * (if b.systemic then b.tier1 - b.tier1UsedGoneConcern else b.tier1) ≤
        r * (if b.systemic then b.tier1 + x - b.tier1UsedGoneConcern else b.tier1 + x) := by
      apply Nat.mul_le_mul_left; split <;> omega
    omega

/-- More capital never creates a large exposure. -/
theorem large_anti_capital (b : Bank) (x : CHF) (p : CHF)
    (h : isLargeExposure { b with tier1 := b.tier1 + x } p) : isLargeExposure b p := by
  unfold isLargeExposure atLeastRate Bank.base at *
  have : 1000 * (if b.systemic then b.tier1 - b.tier1UsedGoneConcern else b.tier1) ≤
      1000 * (if b.systemic then b.tier1 + x - b.tier1UsedGoneConcern else b.tier1 + x) := by
    apply Nat.mul_le_mul_left; split <;> omega
  simp only at h
  omega

/-- A smaller position stays within its limit. -/
theorem withinLimit_anti_position (b : Bank) (c : Counterparty) {p q : CHF} (hpq : p ≤ q)
    (h : withinLimit b c q) : withinLimit b c p := by
  unfold withinLimit at *
  cases hr : limit b c with
  | none => trivial
  | some r => simp only [hr, atMostRate] at *; omega

theorem groupPosition_ge_mem {ps : List CHF} {p : CHF} (h : p ∈ ps) : p ≤ groupPosition ps := by
  induction ps with
  | nil => cases h
  | cons q qs ih =>
    unfold groupPosition
    cases h with
    | head => omega
    | tail _ h => have := ih h; omega

/-- If a group of connected counterparties respects the limit, so does each
member's position on its own. -/
theorem member_within_limit (b : Bank) (c : Counterparty) (ps : List CHF) (p : CHF)
    (hp : p ∈ ps) (h : withinLimit b c (groupPosition ps)) : withinLimit b c p :=
  withinLimit_anti_position b c (groupPosition_ge_mem hp) h

/-- For a systemically important bank the measure of Art. 136 is never larger
than that of Art. 95: the special rules only tighten. -/
theorem systemic_base_le (b : Bank) : b.base ≤ b.tier1 := by
  unfold Bank.base; split <;> omega

/-- A systemically important bank that respects its 15 % limit towards another
systemically important bank also respects the 25 % limit computed on its full
Kernkapital. -/
theorem systemic_bank_limit_stricter (b : Bank) (hs : b.systemic = true) (k : BankKind)
    (hk : k ≠ .nonSystemic) (p : CHF) (h : withinLimit b (.bank k) p) :
    atMostRate p b.tier1 2500 := by
  have hl : limit b (.bank k) = some 1500 := by
    cases k <;> simp_all [limit]
  have hb := systemic_base_le b
  simp only [withinLimit, hl, atMostRate] at h
  unfold atMostRate
  have : 1500 * b.base ≤ 2500 * b.tier1 :=
    Nat.le_trans (Nat.mul_le_mul_left 1500 hb) (Nat.mul_le_mul_right _ (by decide))
  omega

/-- Art. 113: no weight exceeds 100 % except a covered-bond rate above it that
FINMA may set; the weighted position never exceeds the position otherwise. -/
theorem weight_le_full (w : WeightClass) (hw : ∀ r, w = .coveredBond r → r ≤ 10000) :
    weight w ≤ 10000 := by
  cases w with
  | coveredBond r => have := hw r rfl; simp [weight]; omega
  | _ => decide

/-- Art. 103: the conversion factor never falls as the issue proceeds. -/
theorem underwritingFactor_mono (m n : Nat) (h : m ≤ n) :
    underwritingFactor none ≤ underwritingFactor (some m) ∧
    underwritingFactor (some m) ≤ underwritingFactor (some n) := by
  simp only [underwritingFactor]
  constructor <;> (repeat' split) <;> omega

/-! ## Worked cases (invented figures)

Bank B, category 3, not systemically important, Kernkapital CHF 2 billion:
limit 25 % = CHF 500 million, large-exposure threshold CHF 200 million. -/
def bankB : Bank := ⟨.c3, false, 2000000000, 0⟩

-- Company C owes CHF 450 million: a large exposure, within the limit.
#guard decide (isLargeExposure bankB 450000000)
#guard outcome bankB .other 450000000 .other == .withinLimit
-- CHF 520 million is a violation, to be reported at once …
#guard outcome bankB .other 520000000 .other == .violation
#guard immediateReportRequired (outcome bankB .other 520000000 .other) none false
-- … unless it settles on trade-date terms within two days, or three with a
-- foreign holiday.
#guard !immediateReportRequired .violation (some 2) false
#guard !immediateReportRequired .violation (some 3) true
#guard immediateReportRequired .violation (some 3) false
-- Payment traffic: four days over the limit is permitted, six are not.
#guard outcome bankB .other 520000000 (.clientPayments 4) == .permittedExceedance
#guard outcome bankB .other 520000000 (.clientPayments 6) == .violation
-- A merger 18 months ago: permitted unless increased; after 25 months not.
#guard outcome bankB .other 520000000 (.combination 18 false) == .permittedExceedance
#guard outcome bankB .other 520000000 (.combination 18 true) == .violation
#guard outcome bankB .other 520000000 (.combination 25 false) == .violation
-- Central government bonds of CHF 3 billion: no limit, but reportable (Bst. c).
#guard outcome bankB .sovereign 3000000000 .other == .withinLimit
#guard decide (reportable bankB ⟨.sovereign, 3000000000, 3000000000⟩)

/-- Bank D, category 5, Kernkapital CHF 100 million: towards a non-systemic
Bank E it may go up to 100 %. -/
def bankD : Bank := ⟨.c5, false, 100000000, 0⟩
#guard outcome bankD (.bank .nonSystemic) 90000000 .other == .withinLimit
#guard outcome bankD .other 90000000 .other == .violation

/-- Bank F, systemically important, Kernkapital CHF 40 billion, of which CHF 10
billion used for the gone-concern requirements: the measure is CHF 30 billion.
Towards another systemically important Bank G the limit is 15 % (CHF 4.5
billion), towards Company H 25 % (CHF 7.5 billion). -/
def bankF : Bank := ⟨.c1, true, 40000000000, 10000000000⟩
#guard bankF.base == 30000000000
#guard outcome bankF (.bank .domesticSystemic) 5000000000 .other == .violation
#guard outcome bankF .other 5000000000 .other == .withinLimit
-- On the full CHF 40 billion, CHF 3.5 billion would not be a large exposure;
-- on CHF 30 billion it is.
#guard decide (isLargeExposure bankF 3500000000)

-- Underwriting: CHF 100 million on the fourth day after payment counts 50 %.
#guard rateOfCeil (underwritingFactor (some 4)) 100000000 == 50000000
#guard weighted .pfandbrief 100000000 == 10000000

/-- Every provision formalized here is in force in the generated structure of
the ERV. -/
theorem concentration_provisions_in_force :
    Gen.ERV.act.allInForce
      [("95", "1"), ("96", "5"), ("97", "1"), ("97", "2/a"), ("97", "2/b"), ("97", "2/c"),
       ("97", "2/d"), ("98", ""), ("99", "1"), ("99", "2"), ("99", "3"), ("99", "4"),
       ("100", "4/a"), ("100", "4/b"), ("100", "4/c"), ("101", ""), ("103", "b/1"),
       ("103", "b/2"), ("103", "b/3"), ("103", "b/4"), ("103", "b/5"), ("103", "b/6"),
       ("109", "3"), ("111a", "3"), ("112", "2/h"), ("113", "1"), ("113", "2/a"),
       ("113", "2/b"), ("113", "2/c"), ("136", "1"), ("136", "1bis"), ("136", "2/a"),
       ("136", "2/b"), ("136", "3"), ("136", "4")] = true := by
  decide +kernel

/-! ## From 1 January 2027: large positions towards banks (Art. 100 Abs. 5bis ERV)

**Art. 100 Abs. 5bis ERV (version of 1 January 2027).** «Die Bank hat der FINMA
zusätzlich zu den Meldungen nach den Absätzen 4 und 5 grosse Gesamtpositionen
gegenüber Gegenparteien, die Banken oder Holdinggesellschaften nach Artikel 4
Absatz 1 Buchstabe b BankV sind, zu melden. Zu melden sind die folgenden
Gesamtpositionen, die mindestens 10 Millionen Franken oder mindestens 4 Prozent
des nach den Artikeln 31–40 korrigierten anrechenbaren Kernkapitals der
meldepflichtigen Bank betragen: 1. gegenüber inländischen Gegenparteien: alle;
2. gegenüber ausländischen Gegenparteien: die zehn grössten beziehungsweise,
wenn die meldepflichtige Bank eine systemrelevante Bank ist, die zwanzig
grössten.» -/

/-- A Gesamtposition towards a bank or a financial holding company. Under
Abs. 5quater a bank that belongs to a mixed group counts up to its highest
bank or holding entity; that aggregation is an input. -/
structure InterbankPosition where
  counterparty : String
  domestic : Bool
  amount : CHF
  deriving DecidableEq, Repr

/-- The threshold of Abs. 5bis. Reading adopted [ERV Art. 100 Abs. 5bis]: the Kernkapital is that of
Art. 95 Abs. 1, without the narrowing of Art. 136 Abs. 1, which applies to the
upper limits. -/
def interbankLarge (b : Bank) (x : CHF) : Bool :=
  decide (10000000 ≤ x) || decide (atLeastRate x b.tier1 400)

/-- Ziff. 2: ten foreign positions, twenty for a systemically important bank. -/
def foreignQuota (b : Bank) : Nat := if b.systemic then 20 else 10

/-- What Abs. 5bis asks the bank to report: every large domestic position,
and the largest foreign ones. Among foreign positions of equal size the order
of the input decides (*assessment*). -/
def interbankReport2027 (b : Bank) (ps : List InterbankPosition) : List InterbankPosition :=
  let large := ps.filter (fun p => interbankLarge b p.amount)
  large.filter (·.domestic) ++
    ((large.filter (fun p => !p.domestic)).mergeSort (fun p q => q.amount ≤ p.amount)).take (foreignQuota b)

/-- Ziff. 1: every large domestic position is reported. -/
theorem domestic_reported (b : Bank) (ps : List InterbankPosition) (p : InterbankPosition)
    (hp : p ∈ ps) (hd : p.domestic = true) (hl : interbankLarge b p.amount = true) :
    p ∈ interbankReport2027 b ps := by
  simp [interbankReport2027, List.mem_append, List.mem_filter, hp, hd, hl]

/-- Only large positions are reported. -/
theorem reported_large (b : Bank) (ps : List InterbankPosition) (p : InterbankPosition)
    (h : p ∈ interbankReport2027 b ps) : interbankLarge b p.amount = true := by
  simp only [interbankReport2027, List.mem_append] at h
  rcases h with h | h
  · simp only [List.mem_filter] at h; exact h.1.2
  · have h' := List.mem_of_mem_take h
    rw [(List.mergeSort_perm _ _).mem_iff] at h'
    simp only [List.mem_filter] at h'; exact h'.1.2

/-- Ziff. 2: at most ten foreign positions, twenty for a systemically important
bank. -/
theorem foreign_reported_le (b : Bank) (ps : List InterbankPosition) :
    ((interbankReport2027 b ps).filter (fun p => !p.domestic)).length ≤ foreignQuota b := by
  simp only [interbankReport2027, List.filter_append, List.length_append]
  have h0 : ((ps.filter (fun p => interbankLarge b p.amount)).filter (·.domestic)).filter
      (fun p => !p.domestic) = [] := by
    apply List.filter_eq_nil_iff.mpr
    intro a ha
    simp only [List.mem_filter] at ha
    simp [ha.2]
  rw [h0, List.length_nil, Nat.zero_add]
  exact Nat.le_trans (List.length_filter_le _ _) (List.length_take_le _ _)

-- Bank G, category 3, Kernkapital CHF 200 million: the threshold is 8 million
-- (4 %); a domestic position of 9 million is reported, one of 7 million is not.
private def bankG : Bank := { category := .c3, systemic := false, tier1 := 200000000, tier1UsedGoneConcern := 0 }
#guard (interbankReport2027 bankG [⟨"Bank H", true, 9000000⟩, ⟨"Bank I", true, 7000000⟩]).map
    (·.counterparty) == ["Bank H"]
-- Twelve large foreign positions: the ten largest are reported.
#guard ((interbankReport2027 bankG ((List.range 12).map fun i =>
    ⟨s!"Bank F{i}", false, 20000000 + i⟩)).map (·.amount)).length == 10
#guard (interbankReport2027 bankG ((List.range 12).map fun i =>
    ⟨s!"Bank F{i}", false, 20000000 + i⟩)).all (·.amount ≥ 20000002)

/-- The provisions of 2027 formalized here are in force in the generated
structure of the ERV of 1 January 2027. -/
theorem concentration_provisions_2027 :
    Gen.Upcoming2027.ERV.act.allInForce
      [("100", "5bis"), ("100", "5bis/1"), ("100", "5bis/2"), ("100", "5quater")] = true := by
  decide +kernel

end SwissLaw.ERV.Concentration
