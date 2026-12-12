import SwissLaw.ERV.Capital

/-!
# Systemrelevante Banken — Art. 124–133 und 148d ERV

Source: Verordnung über die Eigenmittel und Risikoverteilung für Banken und
Wertpapierhäuser (Eigenmittelverordnung, ERV) vom 1. Juni 2012, SR 952.03,
version of 24 January 2025.

The special capital requirements of the 5th title: the going-concern
requirement (Art. 128–131b), as a leverage ratio and as a share of the
risk-weighted positions (*RWA-Quote*), and the gone-concern requirement for
additional loss-absorbing funds (Art. 132–133), with its rebates and floors.

**Units.** Art. 129 Abs. 2 states 12,86 %, and Art. 132 takes 62 % of it, so
basis points are too coarse. Rates here are in **parts per million** of the
measure (1 % = 10 000 ppm, 1 bp = 100 ppm): 4,5 % is 45 000, 12,86 % is
128 600, and 62 % of 12,86 % is exactly 79 732. Amounts derived from rates are
rounded up to the franc; reductions are rounded down.

**Anhang 9.** The surcharges of Art. 129 Abs. 3 («Die dafür massgeblichen Werte
und die Zuschläge sind in Anhang 9 festgelegt») are a table of buckets by
market share and by total exposure (sources/, at the end of the ERV text). The
model takes the table as an input (`Annex9`), so every theorem holds for any
such table; the published figures are not yet encoded.
-/

namespace SwissLaw.ERV.Systemic

open SwissLaw.ERV

/-- A rate in parts per million: `10000 = 1 %`, `1000000 = 100 %`. -/
local notation "Ppm" => Nat

/-- `rate` of `whole`, rounded up to the franc. -/
def ppmOfCeil (rate : Ppm) (whole : Nat) : CHF := (rate * whole + 999999) / 1000000

/-- `p` percent of a rate, rounded up. -/
def pctOf (p : Nat) (rate : Ppm) : Ppm := (p * rate + 99) / 100

/-- Rounded up, as the module says: never below the exact amount, less than a franc above. -/
theorem ppmOfCeil_cautious (rate : Ppm) (whole : Nat) :
    rate * whole ≤ 1000000 * ppmOfCeil rate whole ∧ 1000000 * ppmOfCeil rate whole < rate * whole + 1000000 := by
  unfold ppmOfCeil; omega

/-- A share of a rate, rounded up: never below the exact share. -/
theorem pctOf_cautious (p : Nat) (rate : Ppm) : p * rate ≤ 100 * pctOf p rate := by
  unfold pctOf; omega

/-- A requirement in both dimensions of Art. 128 Abs. 2. -/
structure Pair where
  /-- Leverage Ratio: in ppm of the Gesamtengagement (Art. 42a). -/
  lr : Ppm
  /-- RWA-Quote: in ppm of the risk-weighted positions (Art. 42b). -/
  rwa : Ppm
  deriving DecidableEq, Repr

instance : Add Pair := ⟨fun a b => ⟨a.lr + b.lr, a.rwa + b.rwa⟩⟩
instance : Sub Pair := ⟨fun a b => ⟨a.lr - b.lr, a.rwa - b.rwa⟩⟩

@[simp] theorem Pair.add_lr (a b : Pair) : (a + b).lr = a.lr + b.lr := rfl
@[simp] theorem Pair.add_rwa (a b : Pair) : (a + b).rwa = a.rwa + b.rwa := rfl
@[simp] theorem Pair.sub_lr (a b : Pair) : (a - b).lr = a.lr - b.lr := rfl
@[simp] theorem Pair.sub_rwa (a b : Pair) : (a - b).rwa = a.rwa - b.rwa := rfl
theorem Pair.ext' {a b : Pair} (h1 : a.lr = b.lr) (h2 : a.rwa = b.rwa) : a = b := by
  cases a; cases b; simp_all

/-- Componentwise order. -/
def Pair.le (a b : Pair) : Prop := a.lr ≤ b.lr ∧ a.rwa ≤ b.rwa

/-! ## Scope (Art. 124, 124a) -/

/-- An entity of a systemically important bank, as Art. 124 Abs. 3 and
Art. 124a classify it. -/
structure Entity where
  /-- **Art. 124a ERV**: «international tätig» (Abs. 1–2) or not (Abs. 3). -/
  international : Bool
  /-- **Art. 124 Abs. 3 Bst. a ERV**: «Einheiten, die systemrelevante
  Funktionen ausüben». -/
  systemicFunctions : Bool
  /-- **Art. 124 Abs. 3 Bst. b–d ERV**: the top entity of the financial group,
  heads of significant subgroups, or entities significant «aufgrund ihrer
  zentralen Funktion oder ihrer relativen Grösse». -/
  topOrSignificant : Bool
  deriving DecidableEq, Repr

/-! ## Going concern: total requirement (Art. 128, 129) -/

/-- **Art. 129 Abs. 2 ERV.** «Die Sockelanforderung beträgt: a. 4,5 Prozent
Leverage Ratio; b. 12,86 Prozent RWA-Quote.» -/
def baseRequirement : Pair := ⟨45000, 128600⟩

/-- One row of a bucket table: a bank whose value reaches `threshold` gets the
increments `lr` and `rwa` on top of those of the rows below.

Reading adopted [ERV Art. 129 Abs. 3]: Art. 129 Abs. 3 assigns banks to steps (buckets) «die deren
Marktanteil und Gesamtengagement entsprechen», with surcharges. A table whose surcharges rise from bucket to bucket is encoded as
its increments; this encoding makes the surcharge a sum of the increments of
all buckets reached. -/
structure BucketRow where
  threshold : Nat
  lr : Ppm
  rwa : Ppm
  deriving DecidableEq, Repr

/-- The sum of the increments `f` of all rows whose threshold `x` reaches. -/
def stepSum (f : BucketRow → Ppm) : List BucketRow → Nat → Ppm
  | [], _ => 0
  | r :: rs, x => (if r.threshold ≤ x then f r else 0) + stepSum f rs x

def surcharge (rows : List BucketRow) (x : Nat) : Pair :=
  ⟨stepSum (·.lr) rows x, stepSum (·.rwa) rows x⟩

/-- Anhang 9, supplied by the caller: the buckets by market share (thresholds
in basis points of the market) and by Gesamtengagement (thresholds in
francs). -/
structure Annex9 where
  marketShare : List BucketRow
  size : List BucketRow
  deriving Repr

/-- What a systemically important bank's surcharges depend on. -/
structure Profile where
  /-- Average share of the domestic lending business, in basis points. -/
  creditShare : BasisPoints
  /-- Average share of the domestic deposit business, in basis points. -/
  depositShare : BasisPoints
  /-- Gesamtengagement (Art. 42a). -/
  leverageExposure : CHF
  deriving Repr

/-- **Art. 129 Abs. 4 ERV.** «Der Marktanteil bestimmt sich nach dem höheren der
durchschnittlichen Marktanteile des inländischen Kreditgeschäfts und des
inländischen Einlagengeschäfts …» -/
def Profile.marketShare (p : Profile) : BasisPoints := max p.creditShare p.depositShare

def marketShareSurcharge (t : Annex9) (p : Profile) : Pair := surcharge t.marketShare p.marketShare

def sizeSurcharge (t : Annex9) (p : Profile) : Pair := surcharge t.size p.leverageExposure

/-- **Art. 129 Abs. 1 ERV.** «Die Gesamtanforderung an die Eigenmittel ergibt
sich aus einer Sockelanforderung zuzüglich Zuschlägen je für den Marktanteil und
für die dem Gesamtengagement entsprechende Grösse der Bank.» -/
def totalRequirement (t : Annex9) (p : Profile) : Pair :=
  baseRequirement + marketShareSurcharge t p + sizeSurcharge t p

/-- **Art. 130 Abs. 1 ERV.** «Systemrelevante Banken haben dauernd
Mindesteigenmittel zu halten in der Höhe von: a. 3 Prozent Leverage Ratio; b. 8
Prozent RWA-Quote.» -/
def minimum : Pair := ⟨30000, 80000⟩

/-- **Art. 130 Abs. 2 ERV.** «Sie haben darüber hinaus bis zur Höhe der
Gesamtanforderung einen Eigenmittelpuffer zu halten.» -/
def buffer (t : Annex9) (p : Profile) : Pair := totalRequirement t p - minimum

/-! ## Going concern: capital quality (Art. 131, 131a) -/

/-- The capital a systemically important bank uses for the going-concern
requirement (after Art. 132 Abs. 6 has set aside what serves the gone-concern
requirement). -/
structure GoingConcernCapital where
  cet1 : CHF
  /-- Zusätzliches Kernkapital in the form of «Wandlungskapital mit hohem
  Trigger» (Art. 131 Bst. a Ziff. 1). -/
  highTriggerAt1 : CHF
  deriving Repr

/-- The requirement `req` on the measure `whole` is met with CET1 plus
high-trigger capital counted up to `cap`: `cet1 + min(ht, cap · whole) ≥
req · whole`, in exact arithmetic. -/
def covers (k : GoingConcernCapital) (whole : CHF) (cap req : Ppm) : Prop :=
  req * whole ≤ 1000000 * k.cet1 + min (1000000 * k.highTriggerAt1) (cap * whole)

instance (k : GoingConcernCapital) (w : CHF) (c r : Ppm) : Decidable (covers k w c r) := by
  unfold covers; infer_instance

/-- **Art. 131 ERV.** «a. Anforderung an die Leverage Ratio: 1.
Mindesteigenmittel: hartes Kernkapital; im Umfang von maximal 1,5 Prozent kann
als zusätzliches Kernkapital in Form von Wandlungskapital zur Erfüllung der
Mindesteigenmittel verwendet werden, dessen auslösendes Ereignis eintritt, wenn
das anrechenbare harte Kernkapital 7 Prozent bei der RWA-Quote unterschreitet
(Wandlungskapital mit hohem Trigger), 2. Eigenmittelpuffer: hartes Kernkapital;
b. Anforderung an die RWA-Quote: 1. Mindesteigenmittel: hartes Kernkapital; im
Umfang von maximal 3,5 Prozent kann als zusätzliches Kernkapital in Form von
Wandlungskapital mit hohem Trigger zur Erfüllung der Mindesteigenmittel
verwendet werden, 2. Eigenmittelpuffer: hartes Kernkapital; im Umfang von
maximal 0,8 Prozent kann als zusätzliches Kernkapital in Form von
Wandlungskapital mit hohem Trigger zur Erfüllung des Eigenmittelpuffers
verwendet werden.»

The minimum alone: CET1 plus high-trigger capital up to 1,5 % (leverage) and
3,5 % (RWA). -/
def meetsMinimum (k : GoingConcernCapital) (e : Exposure) : Prop :=
  covers k e.leverageExposure 15000 minimum.lr ∧ covers k e.rwa 35000 minimum.rwa

/-- Minimum and buffer together, plus the countercyclical buffers (in basis
points, CET1).

**Art. 131a ERV.** «Die antizyklischen Puffer nach den Artikeln 44 und 44a sind
zusätzlich zu den Eigenmittelanforderungen gemessen an den nach Risiko
gewichteten Positionen dieses Titels zu erfüllen.»

Because CET1 may stand in for high-trigger capital anywhere, the layers can be
met together exactly when CET1 plus high-trigger capital counted up to the sum
of the caps (1,5 % for the leverage ratio; 3,5 % + 0,8 % = 4,3 % for the RWA
ratio) covers the total. Each layer's cap is below the layer itself (the
buffer is at least 1,5 % and 4,86 %), so no cap is lost. Art. 131b (further
capital in a single case) is left to the caller, who may raise `req`. -/
def meetsTotal (req : Pair) (k : GoingConcernCapital) (e : Exposure) (ccyb : BasisPoints := 0) :
    Prop :=
  covers k e.leverageExposure 15000 req.lr ∧ covers k e.rwa 43000 (req.rwa + 100 * ccyb)

instance (k : GoingConcernCapital) (e : Exposure) : Decidable (meetsMinimum k e) := by
  unfold meetsMinimum; infer_instance
instance (r : Pair) (k : GoingConcernCapital) (e : Exposure) (c : BasisPoints) :
    Decidable (meetsTotal r k e c) := by
  unfold meetsTotal; infer_instance

/-- **Art. 130 Abs. 3 ERV.** «Der Eigenmittelpuffer soll dauernd erfüllt werden.
Er kann bei Verlusten der Bank vorübergehend unterschritten werden.» Below the
buffer, Abs. 4 requires a plan and a FINMA-approved period. -/
def status (req : Pair) (k : GoingConcernCapital) (e : Exposure) (ccyb : BasisPoints := 0) :
    Status :=
  if ¬ meetsMinimum k e then .belowMinimum
  else if meetsTotal req k e ccyb then .compliant
  else .bufferShortfall

/-! ## Gone concern (Art. 132–133, 148d) -/

/-- **Art. 132 Abs. 2 ERV.** «Die Anforderung an diese zusätzlichen Mittel
bemisst sich nach der Gesamtanforderung, bestehend aus den Sockelanforderungen
und den Zuschlägen nach Artikel 129. Sie beträgt bei einer: a. international
tätigen systemrelevanten Bank: 1. für Einheiten, die systemrelevante Funktionen
ausüben (Art. 124 Abs. 3 Bst. a): 62 Prozent der Gesamtanforderung auf Stufe
Finanzgruppe und auf Stufe Einzelinstitut, 2. auf den Stufen oberste Einheit
einer Finanzgruppe (Art. 124 Abs. 3 Bst. b) sowie bedeutende untergeordnete
Finanzgruppen (Art. 124 Abs. 3 Bst. c), sofern nicht die Anforderung von Ziffer
1 zur Anwendung kommt: 75 Prozent der Gesamtanforderung, … b. nicht
international tätigen systemrelevanten Bank: 40 Prozent der
Gesamtanforderung.»

Ziff. 3 (single institution of an entity under Bst. c or d) is the sum
`soloRequirement`. -/
def gonePercent (en : Entity) : Nat :=
  if !en.international then 40 else if en.systemicFunctions then 62 else 75

def goneConcernRate (en : Entity) (total : Pair) : Pair :=
  ⟨pctOf (gonePercent en) total.lr, pctOf (gonePercent en) total.rwa⟩

/-- **Art. 132 Abs. 2 Bst. a Ziff. 3 ERV**: on the level of the single
institution of a bank under Art. 124 Abs. 3 Bst. c or d, «die Summe aus: – den
Nominalbeträgen von zusätzlichen verlustabsorbierenden Mitteln, die an
Tochtergesellschaften weitergegeben werden – 75 Prozent der Gesamtanforderung,
mit Ausnahme von zu konsolidierenden Beteiligungen, einschliesslich des in
gleicher Weise erfassten regulatorischen Kapitals und von Risiken aus
gruppeninternen Beziehungen und – 30 Prozent der für diese Einheit konsolidiert
geltenden Anforderungen». As amounts in francs; the second and third parts are
supplied as the amounts of the respective requirements. -/
def soloRequirement (passedOn totalExcl consolidated : CHF) : CHF :=
  passedOn + (75 * totalExcl + 99) / 100 + (30 * consolidated + 99) / 100

/-- **Art. 148d ERV.** «Die Anforderung nach Artikel 132 Absatz 2 Buchstabe b
beträgt im Jahr 2025 1,5 Prozent für die Leverage Ratio und 4,5 Prozent für die
der RWA-Quote und zusätzlich je die Hälfte der Zuschläge für den Marktanteil und
das Gesamtengagement.» `s` are the surcharges of Art. 129. -/
def domesticTransitional (s : Pair) : Pair :=
  ⟨15000 + (s.lr + 1) / 2, 45000 + (s.rwa + 1) / 2⟩

/-- The gone-concern rate for an entity, with Art. 148d in 2025. -/
def goneConcernRateIn (year : Nat) (en : Entity) (t : Annex9) (p : Profile) : Pair :=
  if !en.international && year == 2025 then
    domesticTransitional (marketShareSurcharge t p + sizeSurcharge t p)
  else goneConcernRate en (totalRequirement t p)

/-- The capital held that earns the reduction: all of it, or up to the cap of
Art. 132a Abs. 1. -/
def countedForRebate (held : CHF) : Option CHF → CHF
  | none => held
  | some c => min held c

theorem countedForRebate_mono (held x : CHF) (cap : Option CHF) :
    countedForRebate held cap ≤ countedForRebate (held + x) cap := by
  cases cap <;> simp only [countedForRebate] <;> omega

/-- **Art. 132 Abs. 4 ERV.** «Hält eine systemrelevante Bank die zusätzlichen
Mittel in Form von hartem Kernkapital oder von Wandlungskapital, das die
Anforderungen an zusätzliches Kernkapital erfüllt, so werden die Anforderungen
nach Absatz 2 im Ausmass der so gehaltenen zusätzlichen Mittel um den Faktor 0.5
reduziert. Die maximale Reduktion der Anforderungen beträgt ein Drittel.»

**Art. 132a Abs. 1 ERV.** «Hält eine international tätige systemrelevante Bank
die zusätzlichen Mittel in Form von hartem Kernkapital oder von
Wandlungskapital, das die Anforderungen an zusätzliches Kernkapital erfüllt, so
wird ihr dieses Kapitel bis zu einer maximalen Höhe von 2 Prozent bei der
Leverage Ratio und bis zu einer maximalen Höhe von 5,8 Prozent bei der
RWA-Quote im Sinne von Artikel 132 Absatz 4 bevorzugt angerechnet.»

**Art. 132a Abs. 2 ERV.** «Für Einheiten nach Artikel 124 Absatz 3 Buchstaben
b–d darf die Höhe der Anforderungen an die zusätzlichen Mittel unter
Berücksichtigung der Anforderungsreduktion nach Absatz 1 weder 3,75 Prozent bei
der Leverage Ratio noch 10 Prozent bei der RWA-Quote unterschreiten.»

`required` is the amount of Art. 132 Abs. 2 in one dimension, `held` the
amount of CET1 or AT1 conversion capital used for it, `rebateCap` the
amount of Art. 132a Abs. 1 (none for a bank that is not international) and
`floor` that of Art. 132a Abs. 2 (0 where it does not apply).

Readings adopted: the capital held counts towards the (reduced) requirement in
full, and only the part up to the cap of Art. 132a Abs. 1 earns the reduction;
«ein Drittel» is a third of the unreduced requirement. Art. 132a Abs. 2 is a
floor that holds even where it exceeds the unreduced requirement. -/
def reducedRequirement (required held : CHF) (rebateCap : Option CHF) (floor : CHF) : CHF :=
  max (required - min (countedForRebate held rebateCap / 2) (required / 3)) floor

/-- **Art. 132b ERV.** For a bank that is not international which «über eine
ausdrückliche kantonale Staatsgarantie oder über einen ähnlichen Mechanismus»
disposes,
the requirement of Art. 132 Abs. 2 Bst. b counts, «im Umfang des garantierten
Betrags: a. bis auf maximal die Hälfte der erforderlichen 40 Prozent als
erfüllt; b. als vollumfänglich erfüllt, wenn der FINMA im Krisenfall die
entsprechenden Mittel unwiderruflich innert kurzer Frist unbelastet zur
Verfügung stehen …». FINMA's decision under Bst. b is the input `full`. -/
def guaranteeCredit (required guaranteed : CHF) (full : Bool) : CHF :=
  if full then guaranteed else min guaranteed (required / 2)

/-- The gone-concern funds held. -/
structure GoneConcernFunds where
  /-- Bail-in-Bonds meeting Art. 126a (Art. 132 Abs. 3), with at least one
  year to run (Art. 127a Abs. 1). -/
  bailIn : CHF
  /-- CET1 and AT1 conversion capital used under Art. 132 Abs. 4; by Art. 132
  Abs. 6 not also used for the going-concern requirement. -/
  heldCapital : CHF
  /-- Guaranteed amount under Art. 132b (domestic banks only). -/
  guaranteed : CHF := 0
  guaranteeFull : Bool := false
  deriving Repr

/-- The requirement in francs in one dimension, after rebate and floor.
`whole` is the measure (Gesamtengagement or risk-weighted positions),
`capRate` and `floorRate` the rates of Art. 132a for that dimension. -/
def dimRequirement (en : Entity) (rate capRate floorRate : Ppm) (whole : CHF) (held : CHF) :
    CHF :=
  reducedRequirement (ppmOfCeil rate whole) held
    (if en.international then some (capRate * whole / 1000000) else none)
    (if en.international && en.topOrSignificant then ppmOfCeil floorRate whole else 0)

/-- **Art. 132 Abs. 1 and 3 ERV.** «Systemrelevante Banken müssen dauernd
zusätzliche Mittel halten, um eine allfällige Sanierung und Liquidation nach dem
elften und zwölften Abschnitt BankG sicherzustellen.» «Die zusätzlichen Mittel
sind in Form von Bail-in-Bonds zu halten, welche die Anforderungen nach Artikel
126a erfüllen.» -/
def meetsGoneConcern (en : Entity) (rate : Pair) (f : GoneConcernFunds) (e : Exposure) : Prop :=
  let credit (whole : CHF) (r : Ppm) :=
    if en.international then 0 else guaranteeCredit (ppmOfCeil r whole) f.guaranteed f.guaranteeFull
  dimRequirement en rate.lr 20000 37500 e.leverageExposure f.heldCapital ≤
      f.bailIn + f.heldCapital + credit e.leverageExposure rate.lr ∧
    dimRequirement en rate.rwa 58000 100000 e.rwa f.heldCapital ≤
      f.bailIn + f.heldCapital + credit e.rwa rate.rwa

instance (en : Entity) (r : Pair) (f : GoneConcernFunds) (e : Exposure) :
    Decidable (meetsGoneConcern en r f e) := by
  unfold meetsGoneConcern; infer_instance

/-- **Art. 133 ERV.** Supplementary funds FINMA may require for entities under
Art. 124 Abs. 3 Bst. b–d of international banks: «Deren Höhe ist auf 25 Prozent
der Gesamtanforderung begrenzt.» -/
def supplementaryAllowed (demand total : Ppm) : Prop := 100 * demand ≤ 25 * total

/-! ## Consequences: totals and components -/

/-- Art. 129 Abs. 1 and Art. 130: the total is base plus the two surcharges,
and equally minimum plus buffer. -/
theorem total_eq_components (t : Annex9) (p : Profile) :
    totalRequirement t p = baseRequirement + marketShareSurcharge t p + sizeSurcharge t p ∧
    totalRequirement t p = minimum + buffer t p := by
  refine ⟨rfl, Pair.ext' ?_ ?_⟩ <;>
    simp only [buffer, totalRequirement, baseRequirement, minimum, Pair.add_lr, Pair.add_rwa,
      Pair.sub_lr, Pair.sub_rwa] <;> omega

/-- The buffer is at least 1,5 % (leverage) and 4,86 % (RWA): the base
requirement alone exceeds the minimum by that much. -/
theorem buffer_ge (t : Annex9) (p : Profile) :
    15000 ≤ (buffer t p).lr ∧ 48600 ≤ (buffer t p).rwa := by
  simp only [buffer, totalRequirement, baseRequirement, minimum, Pair.add_lr, Pair.add_rwa,
    Pair.sub_lr, Pair.sub_rwa]
  omega

/-- The going-concern requirement for systemically important banks is never
below the general requirements: 4,5 % against the 3 % of Art. 42 Abs. 1 Bst. a,
and 12,86 % against the 12,8 % of Anhang 8 for category 1. -/
theorem total_ge_general (t : Annex9) (p : Profile) :
    100 * 300 < (totalRequirement t p).lr ∧
    100 * (thresholds .c1).total < (totalRequirement t p).rwa := by
  have : (thresholds .c1).total = 1280 := by decide
  rw [this]
  simp only [totalRequirement, baseRequirement, Pair.add_lr, Pair.add_rwa]
  omega

/-- The two base figures stand in the ratio 35 %: 4,5 / 12,86 = 34,99 %. The
12,86 % is 4,5 % / 0,35 = 12,857… rounded up. -/
theorem base_ratio : 45000 * 10000 / 128600 = 3499 ∧ 45000 * 100 / 35 = 128571 := by decide

/-! ## Consequences: monotonicity -/

theorem stepSum_mono (f : BucketRow → Ppm) (rows : List BucketRow) {x y : Nat} (h : x ≤ y) :
    stepSum f rows x ≤ stepSum f rows y := by
  induction rows with
  | nil => simp [stepSum]
  | cons r rs ih => simp only [stepSum]; split <;> split <;> omega

/-- The progressive surcharges never fall when market share or size grows,
whatever Anhang 9 says, as long as it is a table of non-negative increments. -/
theorem total_mono (t : Annex9) (p q : Profile) (hc : p.creditShare ≤ q.creditShare)
    (hd : p.depositShare ≤ q.depositShare) (he : p.leverageExposure ≤ q.leverageExposure) :
    (totalRequirement t p).le (totalRequirement t q) := by
  have hm : p.marketShare ≤ q.marketShare := by
    simp only [Profile.marketShare]; omega
  have a1 := stepSum_mono (·.lr) t.marketShare hm
  have a2 := stepSum_mono (·.rwa) t.marketShare hm
  have b1 := stepSum_mono (·.lr) t.size he
  have b2 := stepSum_mono (·.rwa) t.size he
  simp only [Pair.le, totalRequirement, marketShareSurcharge, sizeSurcharge, surcharge,
    Pair.add_lr, Pair.add_rwa] at *
  omega

/-- The gone-concern rate grows with the total requirement. -/
theorem goneConcernRate_mono (en : Entity) (a b : Pair) (h : a.le b) :
    (goneConcernRate en a).le (goneConcernRate en b) := by
  simp only [Pair.le, goneConcernRate, pctOf] at *
  constructor <;> apply Nat.div_le_div_right <;> apply Nat.add_le_add_right <;>
    apply Nat.mul_le_mul_left <;> omega

/-- Meeting the total implies meeting the minimum (at least without a cap
loss: the total requirement is at least the minimum plus 0,8 %). -/
theorem total_imp_minimum (req : Pair) (k : GoingConcernCapital) (e : Exposure) (c : BasisPoints)
    (hl : 30000 ≤ req.lr) (hr : 88000 ≤ req.rwa) (h : meetsTotal req k e c) :
    meetsMinimum k e := by
  obtain ⟨h1, h2⟩ := h
  unfold meetsMinimum covers at *
  have m1 : 30000 * e.leverageExposure ≤ req.lr * e.leverageExposure :=
    Nat.mul_le_mul_right _ hl
  have m2 : 88000 * e.rwa ≤ (req.rwa + 100 * c) * e.rwa := Nat.mul_le_mul_right _ (by omega)
  refine ⟨by simp only [minimum]; omega, ?_⟩
  simp only [minimum]
  have : min (1000000 * k.highTriggerAt1) (43000 * e.rwa) ≤
      min (1000000 * k.highTriggerAt1) (35000 * e.rwa) + 8000 * e.rwa := by omega
  omega

/-- More capital never makes a compliant bank non-compliant (going concern). -/
theorem meetsTotal_mono (req : Pair) (k k' : GoingConcernCapital) (e : Exposure) (c : BasisPoints)
    (h1 : k.cet1 ≤ k'.cet1) (h2 : k.highTriggerAt1 ≤ k'.highTriggerAt1)
    (h : meetsTotal req k e c) : meetsTotal req k' e c := by
  unfold meetsTotal covers at *
  omega

/-- A higher requirement is never easier to meet. -/
theorem meetsTotal_anti (req req' : Pair) (k : GoingConcernCapital) (e : Exposure) (c c' : BasisPoints)
    (hr : req.le req') (hc : c ≤ c') (h : meetsTotal req' k e c') : meetsTotal req k e c := by
  obtain ⟨r1, r2⟩ := hr
  unfold meetsTotal covers at *
  have := Nat.mul_le_mul_right e.leverageExposure r1
  have := Nat.mul_le_mul_right e.rwa (show req.rwa + 100 * c ≤ req'.rwa + 100 * c' by omega)
  constructor <;> omega

/-- The rebate never exceeds a third of the requirement (absent a floor). -/
theorem rebate_le_third (required held : CHF) (cap : Option CHF) :
    required - required / 3 ≤ reducedRequirement required held cap 0 := by
  unfold reducedRequirement; omega

/-- Holding more capital for the gone-concern requirement never raises it. -/
theorem reduced_anti_held (required held x : CHF) (cap : Option CHF) (floor : CHF) :
    reducedRequirement required (held + x) cap floor ≤ reducedRequirement required held cap floor := by
  unfold reducedRequirement
  have := countedForRebate_mono held x cap
  omega

/-- A higher unreduced requirement is never easier to meet. -/
theorem reduced_mono_required (r r' held : CHF) (cap : Option CHF) (floor : CHF) (h : r ≤ r') :
    reducedRequirement r held cap floor ≤ reducedRequirement r' held cap floor := by
  unfold reducedRequirement
  omega

/-- More funds never make a compliant bank non-compliant (gone concern): more
bail-in bonds, or more capital held under Art. 132 Abs. 4. -/
theorem meetsGoneConcern_mono (en : Entity) (rate : Pair) (f : GoneConcernFunds) (e : Exposure)
    (x y : CHF) (h : meetsGoneConcern en rate f e) :
    meetsGoneConcern en rate { f with bailIn := f.bailIn + x, heldCapital := f.heldCapital + y } e := by
  obtain ⟨h1, h2⟩ := h
  have a1 := reduced_anti_held (ppmOfCeil rate.lr e.leverageExposure) f.heldCapital y
    (if en.international then some (20000 * e.leverageExposure / 1000000) else none)
    (if en.international && en.topOrSignificant then ppmOfCeil 37500 e.leverageExposure else 0)
  have a2 := reduced_anti_held (ppmOfCeil rate.rwa e.rwa) f.heldCapital y
    (if en.international then some (58000 * e.rwa / 1000000) else none)
    (if en.international && en.topOrSignificant then ppmOfCeil 100000 e.rwa else 0)
  simp only [meetsGoneConcern, dimRequirement] at *
  constructor <;> omega

/-- The guarantee of Art. 132b Bst. a covers at most half the requirement. -/
theorem guarantee_le_half (r g : CHF) : guaranteeCredit r g false ≤ r / 2 := by
  simp only [guaranteeCredit]; simp; omega

/-! ## Consequences: how the gone-concern figures interact -/

/-- For international entities at 75 % (Art. 132 Abs. 2 Bst. a Ziff. 2), the
cap of Art. 132a Abs. 1 always binds before the one-third cap of Art. 132
Abs. 4: half of 2 % (5,8 %) is below a third of 75 % of any total of at least
4,5 % (12,86 %). -/
theorem cap_binds_before_third_at75 (s : Pair) :
    20000 / 2 ≤ pctOf 75 (45000 + s.lr) / 3 ∧ 58000 / 2 ≤ pctOf 75 (128600 + s.rwa) / 3 := by
  simp only [pctOf]; omega

/-- For entities performing systemic functions (62 %), without surcharges the
one-third cap binds first: a third of 62 % of 4,5 % is 0,93 %, below the 1 %
that the 2 % cap of Art. 132a would allow; likewise 2,66 % against 2,9 %. -/
theorem third_binds_at62 :
    pctOf 62 45000 / 3 < 20000 / 2 ∧ pctOf 62 128600 / 3 < 58000 / 2 := by decide

/-- The floor of Art. 132a Abs. 2 (3,75 %, 10 %) is at least the *unreduced*
75 % requirement as long as the surcharges stay below 0,5 % (leverage) and
about 0,47 % (RWA): for such banks the rebate of Art. 132 Abs. 4 brings
nothing. -/
theorem floor_dominates_at75 (s : Pair) :
    (s.lr < 5000 → pctOf 75 (45000 + s.lr) ≤ 37500) ∧
    (s.rwa ≤ 4733 → pctOf 75 (128600 + s.rwa) ≤ 100000) := by
  simp only [pctOf]; constructor <;> intro h <;> omega

/-- Art. 148d gives domestic systemically important banks a lighter
requirement in 2025 than the 40 % of Art. 132 Abs. 2 Bst. b, as long as the
surcharges stay at or below 3 % (leverage) and 6,44 % (RWA); above that, the
half-surcharge rule is the stricter one. -/
theorem transitional_le_regular (s : Pair) (h1 : s.lr ≤ 30000) (h2 : s.rwa ≤ 64400) :
    (domesticTransitional s).le (goneConcernRate ⟨false, false, false⟩ (baseRequirement + s)) := by
  simp only [Pair.le, domesticTransitional, goneConcernRate, gonePercent, pctOf,
    baseRequirement, Pair.add_lr, Pair.add_rwa]
  simp
  omega

example : (domesticTransitional ⟨40000, 0⟩).lr > (goneConcernRate ⟨false, false, false⟩
    (baseRequirement + ⟨40000, 0⟩)).lr := by decide

/-- The gone-concern rates without surcharges, as the percentages give them:
62 % → 2,79 % and 7,9732 %; 75 % → 3,375 % and 9,645 %; 40 % → 1,8 % and
5,144 %. -/
theorem gone_rates_at_base :
    goneConcernRate ⟨true, true, false⟩ baseRequirement = ⟨27900, 79732⟩ ∧
    goneConcernRate ⟨true, false, true⟩ baseRequirement = ⟨33750, 96450⟩ ∧
    goneConcernRate ⟨false, false, false⟩ baseRequirement = ⟨18000, 51440⟩ := by decide

/-! ## Worked cases (invented figures)

An illustrative bucket table, **not** the figures of Anhang 9: each bucket
adds 0,25 % to the leverage ratio and 0,72 % to the RWA ratio; buckets begin
at market shares of 10 % and 20 % and at a Gesamtengagement of CHF 200 and
400 billion. -/
def demoTable : Annex9 :=
  { marketShare := [⟨1000, 2500, 7200⟩, ⟨2000, 2500, 7200⟩]
    size := [⟨200000000000, 2500, 7200⟩, ⟨400000000000, 2500, 7200⟩] }

/-- Bank J: 12 % of domestic lending, 15 % of deposits, Gesamtengagement CHF
250 billion: one market-share bucket and one size bucket. -/
def bankJ : Profile := ⟨1200, 1500, 250000000000⟩

#guard totalRequirement demoTable bankJ == ⟨50000, 143000⟩
#guard buffer demoTable bankJ == ⟨20000, 63000⟩

/-- Bank J's risk-weighted positions are CHF 80 billion. -/
def bankJExposure : Exposure := ⟨80000000000, 250000000000⟩

-- Going concern: 5 % of 250 billion = CHF 12.5 billion; 14.3 % of 80 billion
-- = CHF 11.44 billion. With CHF 9 billion CET1 and CHF 3.5 billion high-trigger
-- AT1: leverage needs CET1 + min(3.5, 3.75) = 12.5, met; RWA counts AT1 up to
-- 4.3 % = 3.44 billion, total 12.44, met.
#guard status (totalRequirement demoTable bankJ) ⟨9000000000, 3500000000⟩ bankJExposure ==
  .compliant
-- With only CHF 8.9 billion CET1 the leverage buffer falls short.
#guard status (totalRequirement demoTable bankJ) ⟨8900000000, 3500000000⟩ bankJExposure ==
  .bufferShortfall
-- With CHF 3 billion CET1 even the minimum (3 % = CHF 7.5 billion, at most
-- CHF 3.75 billion from AT1) is missed.
#guard status (totalRequirement demoTable bankJ) ⟨3000000000, 3500000000⟩ bankJExposure ==
  .belowMinimum

/-- Gone concern, Bank J as the top entity of an international group (75 %):
3,75 % and 10,725 %, i.e. CHF 9.375 billion and CHF 8.58 billion. -/
def topJ : Entity := ⟨true, false, true⟩
#guard goneConcernRate topJ (totalRequirement demoTable bankJ) == ⟨37500, 107250⟩
-- CHF 9 billion of bail-in bonds alone: the leverage dimension needs 9.375.
#guard !decide (meetsGoneConcern topJ ⟨37500, 107250⟩ ⟨9000000000, 0, 0, false⟩ bankJExposure)
-- Adding CHF 1 billion CET1 under Art. 132 Abs. 4: the requirement falls by
-- CHF 0.5 billion, but the floor of 3,75 % (CHF 9.375 billion) holds it, so
-- 9 + 1 = 10 covers it.
#guard decide (meetsGoneConcern topJ ⟨37500, 107250⟩ ⟨9000000000, 1000000000, 0, false⟩
  bankJExposure)
#guard dimRequirement topJ 37500 20000 37500 250000000000 1000000000 == 9375000000

/-- Bank K, domestic, guarantee from its canton of CHF 2 billion (not
qualifying under Art. 132b Bst. b), 40 % of the total. -/
def domK : Entity := ⟨false, false, false⟩
#guard guaranteeCredit 4000000000 2000000000 false == 2000000000
#guard guaranteeCredit 3000000000 2000000000 false == 1500000000

/-- Every provision formalized here is in force in the generated structure of
the ERV. -/
theorem systemic_provisions_in_force :
    Gen.ERV.act.allInForce
      [("124", "3/a"), ("124", "3/b"), ("124", "3/c"), ("124", "3/d"), ("124a", "1"),
       ("124a", "2"), ("124a", "3"), ("126a", "1"), ("127a", "1"), ("128", "2/a"), ("128", "2/b"),
       ("129", "1"), ("129", "2/a"), ("129", "2/b"), ("129", "3"), ("129", "4"), ("130", "1/a"),
       ("130", "1/b"), ("130", "2"), ("130", "3"), ("130", "4"), ("131", "a/1"), ("131", "a/2"),
       ("131", "b/1"), ("131", "b/2"), ("131a", ""), ("131b", ""), ("132", "1"), ("132", "2/a/1"),
       ("132", "2/a/2"), ("132", "2/a/3"), ("132", "2/b"), ("132", "3"), ("132", "4"),
       ("132", "6"), ("132a", "1"), ("132a", "2"), ("132b", "a"), ("132b", "b"), ("133", ""),
       ("148d", "")] = true := by
  decide +kernel

end SwissLaw.ERV.Systemic
