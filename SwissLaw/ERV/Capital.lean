import SwissLaw.Money
import SwissLaw.Gen.ERV

/-!
# Eigenmittelanforderungen — Art. 41–44a und Anhang 8 ERV

Source: Verordnung über die Eigenmittel und Risikoverteilung für Banken und
Wertpapierhäuser (Eigenmittelverordnung, ERV) vom 1. Juni 2012, SR 952.03,
version of 24 January 2025.

How much capital, and of which quality, a bank must hold relative to its
risk-weighted positions and to its total exposure. The risk-weighted positions
(Art. 42b) and the total exposure (Art. 42a) are inputs: computing them is the
subject of most of the rest of the ordinance.

The higher requirements for systemically important banks (5th title,
Art. 124 ff.) are not modelled here; Art. 41 Abs. 2 reserves them.
-/

namespace SwissLaw.ERV

/-- Supervisory category of a bank under Anhang 3 BankV (1 = largest). -/
inductive Category where
  | c1 | c2 | c3 | c4 | c5
  deriving DecidableEq, Repr

/-- The capital a bank holds after the deductions of Art. 31–40, by quality. -/
structure Capital where
  /-- Hartes Kernkapital (CET1). -/
  cet1 : CHF
  /-- Zusätzliches Kernkapital (AT1). -/
  at1 : CHF
  /-- Ergänzungskapital (T2). -/
  t2 : CHF
  deriving Repr

namespace Capital

/-- Kernkapital: CET1 and AT1. -/
def tier1 (c : Capital) : CHF := c.cet1 + c.at1

/-- Eigenmittel: all three. -/
def total (c : Capital) : CHF := c.cet1 + c.at1 + c.t2

end Capital

/-- The figures the requirements are measured against. -/
structure Exposure where
  /-- Gesamtheit der nach Risiko gewichteten Positionen (Art. 42b). -/
  rwa : CHF
  /-- Gesamtengagement, the denominator of the leverage ratio (Art. 42a). -/
  leverageExposure : CHF
  deriving Repr

/-! ## Minimum capital (Art. 42, 42c) -/

/-- **Art. 42 Abs. 1 ERV.** «Banken müssen nach den Abzügen gemäss den Artikeln
31–40 gesamthaft die folgenden Mindesteigenmittel halten: a. Kernkapital in
Höhe von 3 Prozent des Gesamtengagements (Art. 42a); b. Eigenmittel in Höhe von
8 Prozent der Gesamtheit der nach Risiko gewichteten Positionen (Art. 42b).»

**Art. 42c ERV.** «Mindestens 4,5 Prozent der Gesamtheit der nach Risiko
gewichteten Positionen müssen in Form von hartem Kernkapital und mindestens 6
Prozent in Form von Kernkapital unterlegt werden.» -/
def meetsMinimum (c : Capital) (e : Exposure) : Prop :=
  atLeastRate c.tier1 e.leverageExposure 300 ∧
  atLeastRate c.total e.rwa 800 ∧
  atLeastRate c.cet1 e.rwa 450 ∧
  atLeastRate c.tier1 e.rwa 600

instance (c : Capital) (e : Exposure) : Decidable (meetsMinimum c e) := by
  unfold meetsMinimum; infer_instance

/-! ## Capital buffer (Art. 43, Anhang 8) -/

/-- A row of Anhang 8: a requirement split by quality, in basis points of the
risk-weighted positions. «oder besser» means the AT1 part may also be met with
CET1, and the T2 part with AT1 or CET1. -/
structure Layered where
  cet1 : BasisPoints
  at1OrBetter : BasisPoints
  t2OrBetter : BasisPoints
  deriving DecidableEq, Repr

def Layered.sum (l : Layered) : BasisPoints := l.cet1 + l.at1OrBetter + l.t2OrBetter

/-- **Anhang 8 ERV**, «Mindesteigenmittel»: 8,0 %, of which hartes Kernkapital
4,5 %, zusätzliches Kernkapital oder besser 1,5 %, Ergänzungskapital oder
besser 2,0 %; the same for all categories. -/
def minimumLayers : Layered := ⟨450, 150, 200⟩

/-- **Anhang 8 ERV**, «Eigenmittelpuffer» by category (Art. 43 Abs. 1: «Banken
müssen über die Mindesteigenmittel hinaus dauernd einen Eigenmittelpuffer nach
den Vorgaben von Anhang 8 halten»).

| Kategorie | 1 und 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- |
| Eigenmittelpuffer | 4,8 % | 4,0 % | 3,2 % | 2,5 % |
| davon hartes Kernkapital | 3,7 % | 3,3 % | 2,9 % | 2,5 % |
| davon zusätzliches Kernkapital oder besser | 0,5 % | 0,3 % | 0,1 % | – |
| davon Ergänzungskapital oder besser | 0,6 % | 0,4 % | 0,2 % | – | -/
def bufferLayers : Category → Layered
  | .c1 | .c2 => ⟨370, 50, 60⟩
  | .c3 => ⟨330, 30, 40⟩
  | .c4 => ⟨290, 10, 20⟩
  | .c5 => ⟨250, 0, 0⟩

/-- The total row of Anhang 8, «Mindesteigenmittel + Eigenmittelpuffer», as
printed: 12,8 %, 12,0 %, 11,2 %, 10,5 %. -/
def statedTotal : Category → BasisPoints
  | .c1 | .c2 => 1280
  | .c3 => 1200
  | .c4 => 1120
  | .c5 => 1050

/-- The stated buffer totals of Anhang 8: 4,8 %, 4,0 %, 3,2 %, 2,5 %. -/
def statedBuffer : Category → BasisPoints
  | .c1 | .c2 => 480
  | .c3 => 400
  | .c4 => 320
  | .c5 => 250

/-- Requirement for one category, cumulative by quality: CET1 alone; CET1 and
AT1 together; all capital. -/
structure Thresholds where
  cet1 : BasisPoints
  tier1 : BasisPoints
  total : BasisPoints
  deriving DecidableEq, Repr

/-- Minimum plus buffer, cumulated by quality, plus a countercyclical buffer
held in CET1 (Art. 44, 44a; `ccyb`, at most 2,5 %). -/
def thresholds (cat : Category) (ccyb : BasisPoints := 0) : Thresholds :=
  let m := minimumLayers
  let b := bufferLayers cat
  { cet1 := m.cet1 + b.cet1 + ccyb
    tier1 := m.cet1 + m.at1OrBetter + b.cet1 + b.at1OrBetter + ccyb
    total := m.sum + b.sum + ccyb }

/-- The capital meets minimum and buffer, and any countercyclical buffer. -/
def meetsTarget (cat : Category) (c : Capital) (e : Exposure) (ccyb : BasisPoints := 0) : Prop :=
  atLeastRate c.tier1 e.leverageExposure 300 ∧
  atLeastRate c.cet1 e.rwa (thresholds cat ccyb).cet1 ∧
  atLeastRate c.tier1 e.rwa (thresholds cat ccyb).tier1 ∧
  atLeastRate c.total e.rwa (thresholds cat ccyb).total

instance (cat : Category) (c : Capital) (e : Exposure) (k : BasisPoints) :
    Decidable (meetsTarget cat c e k) := by
  unfold meetsTarget; infer_instance

/-- The state of a bank's capital, as Art. 42 Abs. 3 and Art. 43 Abs. 2
distinguish it. -/
inductive Status where
  /-- Minimum and buffer met. -/
  | compliant
  /-- Minimum met, buffer not. Under Art. 43 Abs. 2 this is no violation if it
  results «aufgrund besonderer unplanbarer Umstände wie einer Krise»; FINMA
  then sets a time limit to rebuild the buffer (Abs. 3). -/
  | bufferShortfall
  /-- **Art. 42 Abs. 3 ERV.** «Hält eine Bank weniger als die Mindesteigenmittel
  nach Absatz 1, so gilt dies als Nichterfüllung der Eigenmittelvorschriften im
  Sinne von Artikel 25 Absatz 1 BankG.» Art. 42 Abs. 2: the bank must inform
  FINMA and the audit firm. -/
  | belowMinimum
  deriving DecidableEq, Repr

def status (cat : Category) (c : Capital) (e : Exposure) (ccyb : BasisPoints := 0) : Status :=
  if ¬ meetsMinimum c e then .belowMinimum
  else if meetsTarget cat c e ccyb then .compliant
  else .bufferShortfall

/-! ## Extended countercyclical buffer (Art. 44a) -/

/-- **Art. 44a Abs. 1 ERV.** «Banken mit einer Bilanzsumme von mindestens 250
Milliarden Franken, deren gesamtes Auslandengagement mindestens 10 Milliarden
Franken beträgt, oder mit einem gesamten Auslandengagement von mindestens 25
Milliarden Franken sind verpflichtet, … einen erweiterten antizyklischen Puffer
zu halten.» -/
def extendedCcybApplies (balanceSheetTotal foreignExposure : CHF) : Bool :=
  (decide (250000000000 ≤ balanceSheetTotal) && decide (10000000000 ≤ foreignExposure)) ||
    decide (25000000000 ≤ foreignExposure)

/-- **Art. 44 Abs. 1** and **Art. 44a Abs. 2**: at most 2,5 %. -/
def ccybCap : BasisPoints := 250

/-- «maximal 2,5 Prozent»: no rule uses the cap yet, so it is pinned to the statute's figure. -/
example : ccybCap = 250 := rfl

/-! ## Consequences -/

/-- Anhang 8 adds up: in every category, the buffer components sum to the
stated buffer, and minimum plus buffer equals the stated total. -/
theorem annex8_consistent (cat : Category) :
    minimumLayers.sum = 800 ∧ (bufferLayers cat).sum = statedBuffer cat ∧
    minimumLayers.sum + (bufferLayers cat).sum = statedTotal cat := by
  cases cat <;> decide

/-- The cumulative thresholds per category, without countercyclical buffer. -/
theorem thresholds_table :
    thresholds .c1 = ⟨820, 1020, 1280⟩ ∧ thresholds .c2 = ⟨820, 1020, 1280⟩ ∧
    thresholds .c3 = ⟨780, 960, 1200⟩ ∧ thresholds .c4 = ⟨740, 900, 1120⟩ ∧
    thresholds .c5 = ⟨700, 850, 1050⟩ := by decide

/-- Larger banks face requirements at least as high, at every quality level. -/
def Category.rank : Category → Nat
  | .c1 | .c2 => 0
  | .c3 => 1
  | .c4 => 2
  | .c5 => 3

theorem thresholds_anti (a b : Category) (h : a.rank ≤ b.rank) (k : BasisPoints) :
    (thresholds b k).cet1 ≤ (thresholds a k).cet1 ∧
    (thresholds b k).tier1 ≤ (thresholds a k).tier1 ∧
    (thresholds b k).total ≤ (thresholds a k).total := by
  cases a <;> cases b <;> simp_all [Category.rank, thresholds, bufferLayers, minimumLayers,
    Layered.sum] <;> (try omega)

/-- Every category's thresholds are at least those of category 5. -/
theorem thresholds_ge (cat : Category) (k : BasisPoints) :
    700 + k ≤ (thresholds cat k).cet1 ∧ 850 + k ≤ (thresholds cat k).tier1 ∧
    1050 + k ≤ (thresholds cat k).total := by
  cases cat <;> simp [thresholds, bufferLayers, minimumLayers, Layered.sum] <;> omega

/-- Meeting the target implies meeting the minimum: the buffer is on top. -/
theorem target_imp_minimum (cat : Category) (c : Capital) (e : Exposure) (k : BasisPoints)
    (h : meetsTarget cat c e k) : meetsMinimum c e := by
  obtain ⟨hl, hc, ht, hT⟩ := h
  obtain ⟨g1, g2, g3⟩ := thresholds_ge cat k
  have e1 : (800 : BasisPoints) ≤ (thresholds cat k).total := by omega
  have e2 : (450 : BasisPoints) ≤ (thresholds cat k).cet1 := by omega
  have e3 : (600 : BasisPoints) ≤ (thresholds cat k).tier1 := by omega
  exact ⟨hl, atLeastRate_anti e1 hT, atLeastRate_anti e2 hc, atLeastRate_anti e3 ht⟩

/-- Turning supplementary capital into CET1 (for example by retaining
earnings in place of issuing T2) never hurts. -/
theorem upgrade_t2_to_cet1 (cat : Category) (c : Capital) (e : Exposure) (k : BasisPoints)
    (x : CHF) (hx : x ≤ c.t2) (h : meetsTarget cat c e k) :
    meetsTarget cat ⟨c.cet1 + x, c.at1, c.t2 - x⟩ e k := by
  obtain ⟨hl, hc, ht, hT⟩ := h
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact atLeastRate_mono (by dsimp only [Capital.tier1]; omega) hl
  · exact atLeastRate_mono (by dsimp only; omega) hc
  · exact atLeastRate_mono (by dsimp only [Capital.tier1]; omega) ht
  · exact atLeastRate_mono (by dsimp only [Capital.total]; omega) hT

/-- A bank with a balance-sheet total of CHF 300 billion and foreign exposure
of CHF 12 billion must hold the extended buffer; with CHF 9 billion abroad it
need not; any bank with CHF 25 billion abroad must. -/
example : extendedCcybApplies 300000000000 12000000000 = true := by decide
example : extendedCcybApplies 300000000000 9000000000 = false := by decide
example : extendedCcybApplies 1000000000 25000000000 = true := by decide

/-! ## Worked cases (invented figures)

Bank A, category 3: risk-weighted positions CHF 10 billion, total exposure
CHF 40 billion; CET1 CHF 800 million, AT1 CHF 150 million, T2 CHF 250 million.
CET1 ratio 8.0 % (needs 7.8 %), Tier 1 9.5 % (needs 9.6 %), total 12.0 %
(needs 12.0 %), leverage 2.4 % (needs 3 %). -/
def bankA : Capital := ⟨800000000, 150000000, 250000000⟩
def bankAExposure : Exposure := ⟨10000000000, 40000000000⟩

-- The leverage ratio of 2.4 % is below the 3 % minimum of Art. 42 Abs. 1 Bst. a.
#guard status .c3 bankA bankAExposure == .belowMinimum
-- With total exposure of CHF 30 billion (leverage 3.2 %), the minimum is met but
-- Tier 1 falls short of the buffer level of 9.6 %.
#guard status .c3 bankA ⟨10000000000, 30000000000⟩ == .bufferShortfall
-- Converting CHF 20 million of T2 into CET1 closes the gap.
#guard status .c3 ⟨820000000, 150000000, 230000000⟩ ⟨10000000000, 30000000000⟩ == .compliant
-- As a category-5 bank, Bank A would comply without the conversion.
#guard status .c5 bankA ⟨10000000000, 30000000000⟩ == .compliant

/-- Every provision formalized here is in force in the generated structure of
the ERV. -/
theorem capital_provisions_in_force :
    Gen.ERV.act.allInForce
      [("41", "1/a"), ("41", "1/b"), ("41", "1/c"), ("41", "1/cbis"), ("41", "1/d"), ("41", "2"),
       ("42", "1/a"), ("42", "1/b"), ("42", "2"), ("42", "3"), ("42a", "1"), ("42b", "a"),
       ("42b", "b"), ("42b", "c"), ("42c", ""), ("43", "1"), ("43", "2"), ("43", "3"),
       ("44", "1"), ("44a", "1"), ("44a", "2")] = true := by
  decide +kernel

end SwissLaw.ERV
