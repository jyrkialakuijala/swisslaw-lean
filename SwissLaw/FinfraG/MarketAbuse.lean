import SwissLaw.Money
import SwissLaw.Gen.FinfraG

/-!
# Insiderhandel und Marktmanipulation — Art. 142, 143, 154 und 155 FinfraG

Source: Bundesgesetz über die Finanzmarktinfrastrukturen und das Marktverhalten
im Effekten- und Derivatehandel (Finanzmarktinfrastrukturgesetz, FinfraG) vom
19. Juni 2015, SR 958.1, version of 1 February 2024.

The supervisory prohibitions (Art. 142 and 143), which apply to everyone and
require only that the person «weiss oder wissen muss», and the criminal
offences (Art. 154 and 155), which distinguish the offender's position and
grade the penalty by the pecuniary advantage. The model is modest: the elements
are typed fields, and the penalties are data.

Assessments supplied by the caller: whether information is apt to influence
the price «erheblich», whether a signal is one of «falsche oder irreführende Signale», whether
the person knew or ought to have known, and intent. The criminal penalties
(«Freiheitsstrafe», «Geldstrafe», «Busse») are defined in the Swiss Criminal
Code, which is not formalized here.
-/

namespace SwissLaw.FinfraG.MarketAbuse

/-! ## Insider information -/

/-- **Art. 2 Bst. j FinfraG.** «Insiderinformation: vertrauliche Information,
deren Bekanntwerden geeignet ist, den Kurs von Effekten, die an einem
Handelsplatz oder einem DLT-Handelssystem mit Sitz in der Schweiz zum Handel
zugelassen sind, erheblich zu beeinflussen.» -/
structure Information where
  confidential : Bool
  /-- *Assessment*: apt to influence the price of securities traded on a Swiss venue
  significantly. -/
  priceSensitive : Bool
  deriving Repr

def Information.isInsider (i : Information) : Bool := i.confidential && i.priceSensitive

/-- What the person holds: the insider information itself, or only «eine
Empfehlung, von der er weiss oder wissen muss, dass sie auf einer
Insiderinformation beruht» (Art. 142 Abs. 1). -/
inductive Source where
  | information
  | recommendation
  deriving DecidableEq, Repr

/-- The three acts of Art. 142 Abs. 1 and Art. 154 Abs. 1. -/
inductive InsiderAct where
  /-- Bst. a: «dazu ausnützt, Effekten, die an einem Handelsplatz oder
  DLT-Handelssystem mit Sitz in der Schweiz zum Handel zugelassen sind, zu
  erwerben, zu veräussern oder daraus abgeleitete Derivate einzusetzen». -/
  | trade
  /-- Bst. b: «einem anderen mitteilt». -/
  | disclose
  /-- Bst. c: «dazu ausnützt, einem anderen eine Empfehlung zum Erwerb oder zur
  Veräusserung von Effekten … abzugeben». -/
  | recommend
  deriving DecidableEq, Repr

/-- A course of conduct involving insider information. -/
structure InsiderConduct where
  info : Information
  source : Source
  /-- *Assessment*: «von der er weiss oder wissen muss». -/
  knowsOrShouldKnow : Bool
  act : InsiderAct
  /-- The securities traded or recommended are «zum Handel zugelassen» on a trading
  venue or DLT trading system with its seat in Switzerland. -/
  onSwissVenue : Bool
  deriving Repr

/-- The act concerns securities traded on a Swiss venue, where the provision requires it
(Bst. a and c; Bst. b does not). -/
def InsiderConduct.actCovered (c : InsiderConduct) : Bool :=
  c.act == .disclose || c.onSwissVenue

/-- **Art. 142 Abs. 1 FinfraG.** «Unzulässig handelt, wer eine
Insiderinformation, von der er weiss oder wissen muss, dass es eine
Insiderinformation ist, oder eine Empfehlung, von der er weiss oder wissen muss,
dass sie auf einer Insiderinformation beruht: a. … b. einem anderen mitteilt;
c. …»

The exceptions of Abs. 2 (Art. 122–128 FinfraV) are not modelled. -/
def prohibited142 (c : InsiderConduct) : Bool :=
  c.info.isInsider && c.knowsOrShouldKnow && c.actCovered

/-! ## Market manipulation -/

/-- The two acts of Art. 143 Abs. 1. -/
inductive ManipulationAct where
  /-- Bst. a: «Informationen öffentlich verbreitet …». -/
  | publicInformation
  /-- Bst. b: «Geschäfte oder Kauf- oder Verkaufsaufträge tätigt …». -/
  | transactionsOrOrders
  deriving DecidableEq, Repr

structure ManipulationConduct where
  act : ManipulationAct
  /-- *Assessment*: gives «falsche oder irreführende Signale für das Angebot, die
  Nachfrage oder den Kurs von Effekten». -/
  falseOrMisleadingSignal : Bool
  /-- *Assessment*: «von denen er weiss oder wissen muss». -/
  knowsOrShouldKnow : Bool
  onSwissVenue : Bool
  deriving Repr

/-- **Art. 143 Abs. 1 FinfraG.** «Unzulässig handelt, wer: a. Informationen
öffentlich verbreitet, von denen er weiss oder wissen muss, dass sie falsche
oder irreführende Signale für das Angebot, die Nachfrage oder den Kurs von
Effekten geben, die an einem Handelsplatz oder DLT-Handelssystem mit Sitz in der
Schweiz zum Handel zugelassen sind; b. Geschäfte oder Kauf- oder
Verkaufsaufträge tätigt, von denen er weiss oder wissen muss, dass sie falsche
oder irreführende Signale … geben …»

The safe harbours of Abs. 2 (price stabilisation, buy-backs) are not
modelled. -/
def prohibited143 (c : ManipulationConduct) : Bool :=
  c.falseOrMisleadingSignal && c.knowsOrShouldKnow && c.onSwissVenue

/-! ## Penalties as data -/

/-- A criminal penalty of the FinfraG. -/
inductive Penalty where
  /-- Custodial sentence of up to `maxYears` years or a monetary penalty
  («Freiheitsstrafe», «Geldstrafe»). -/
  | prisonOrMonetary (maxYears : Nat)
  /-- «Busse» (a contravention). -/
  | fine
  deriving DecidableEq, Repr

/-- An order of severity: a fine below every custodial penalty, and custodial
penalties by their maximum. `0` for no penalty. -/
def severity : Option Penalty → Nat
  | none => 0
  | some .fine => 1
  | some (.prisonOrMonetary y) => 1 + y

/-- The paragraph of Art. 154 that applies. -/
inductive InsiderParagraph where
  | abs1
  | abs3
  | abs4
  deriving DecidableEq, Repr

/-- The offender and the outcome, for Art. 154. -/
structure InsiderOffence where
  conduct : InsiderConduct
  /-- Abs. 1: «als Organ oder Mitglied eines Leitungs- oder Aufsichtsorgans
  eines Emittenten oder einer den Emittenten beherrschenden oder von ihm
  beherrschten Gesellschaft oder als eine Person, die aufgrund ihrer Beteiligung
  oder aufgrund ihrer Tätigkeit bestimmungsgemäss Zugang zu Insiderinformationen
  hat». -/
  primary : Bool
  /-- Abs. 3: the information or recommendation «die ihm von einer Person nach
  Absatz 1 mitgeteilt oder abgegeben wurde oder die er sich durch ein Verbrechen
  oder Vergehen verschafft hat». -/
  fromPrimaryOrCrime : Bool
  /-- *Assessment*: intent. -/
  intent : Bool
  /-- The pecuniary advantage obtained for oneself or another, in francs. -/
  advantage : CHF
  deriving Repr

/-- **Art. 154 FinfraG**: which paragraph applies, if any.

Abs. 1 (primary insiders): «… sich oder einem anderen einen Vermögensvorteil
verschafft, indem er eine Insiderinformation: a. dazu ausnützt, Effekten … zu
erwerben, zu veräussern oder daraus abgeleitete Derivate einzusetzen; b. einem
anderen mitteilt; c. dazu ausnützt, einem anderen eine Empfehlung … abzugeben.»

Abs. 3 (secondary insiders): «… indem er eine Insiderinformation oder eine
darauf beruhende Empfehlung, die ihm von einer Person nach Absatz 1 mitgeteilt
oder abgegeben wurde oder die er sich durch ein Verbrechen oder Vergehen
verschafft hat, dazu ausnützt, Effekten … zu erwerben oder zu veräussern oder
daraus abgeleitete Derivate einzusetzen.»

Abs. 4: «Mit Busse wird bestraft, wer nicht zu den Personen nach den Absätzen
1–3 gehört und sich oder einem anderen einen Vermögensvorteil verschafft, indem
er eine Insiderinformation oder eine darauf beruhende Empfehlung dazu ausnützt,
Effekten … zu erwerben, zu veräussern oder daraus abgeleitete Derivate
einzusetzen.»

All three require that a pecuniary advantage was obtained («verschafft»):
`advantage > 0`.

Reading adopted [FinfraG Art. 154]: a primary insider who trades on a recommendation (Abs. 1 needs
«eine Insiderinformation» itself) falls under Abs. 3 if it came from another
person under Abs. 1 or from an offence, and otherwise under none: Abs. 4
excludes «Personen nach den Absätzen 1–3». -/
def insiderParagraph (o : InsiderOffence) : Option InsiderParagraph :=
  let c := o.conduct
  if !(o.intent && c.info.isInsider && decide (0 < o.advantage)) then none
  else if o.primary && c.source == .information && c.actCovered then some .abs1
  else if c.act == .trade && c.onSwissVenue then
    if o.fromPrimaryOrCrime then some .abs3
    else if o.primary then none
    else some .abs4
  else none

/-- The penalties of Art. 154.

Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder Geldstrafe wird bestraft».
Abs. 2: «Mit Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe wird bestraft,
wer durch eine Handlung nach Absatz 1 einen Vermögensvorteil von mehr als einer
Million Franken erzielt.» Abs. 3: «Mit Freiheitsstrafe bis zu einem Jahr oder
Geldstrafe wird bestraft». Abs. 4: «Mit Busse wird bestraft». -/
def InsiderParagraph.penalty (p : InsiderParagraph) (advantage : CHF) : Penalty :=
  match p with
  | .abs1 => if 1000000 < advantage then .prisonOrMonetary 5 else .prisonOrMonetary 3
  | .abs3 => .prisonOrMonetary 1
  | .abs4 => .fine

def insiderPenalty (o : InsiderOffence) : Option Penalty :=
  (insiderParagraph o).map (·.penalty o.advantage)

/-- The two acts of Art. 155 Abs. 1. -/
inductive PriceManipulationAct where
  /-- Bst. a: «wider besseren Wissens falsche oder irreführende Informationen
  verbreitet». -/
  | falseInformation
  /-- Bst. b: «Käufe und Verkäufe von solchen Effekten tätigt, die beidseitig
  direkt oder indirekt auf Rechnung derselben Person oder zu diesem Zweck
  verbundener Personen erfolgen». -/
  | matchedTrades
  deriving DecidableEq, Repr

structure PriceManipulation where
  act : PriceManipulationAct
  /-- Bst. a: the information is false or misleading and the person knows it. -/
  againstBetterKnowledge : Bool
  /-- Bst. b: both sides are for the account of the same or connected persons. -/
  sameBeneficiary : Bool
  /-- «in der Absicht, den Kurs von Effekten … erheblich zu beeinflussen, um
  daraus für sich oder für einen anderen einen Vermögensvorteil zu erzielen». -/
  intentToMoveAndGain : Bool
  onSwissVenue : Bool
  /-- The advantage actually obtained, in francs. -/
  advantage : CHF
  deriving Repr

/-- The elements of Art. 155 Abs. 1, apart from the advantage. -/
def PriceManipulation.elementsMet (m : PriceManipulation) : Bool :=
  let element := match m.act with
    | .falseInformation => m.againstBetterKnowledge
    | .matchedTrades => m.sameBeneficiary
  m.intentToMoveAndGain && m.onSwissVenue && element

/-- **Art. 155 FinfraG.** Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder
Geldstrafe wird bestraft, wer in der Absicht, den Kurs von Effekten, die an
einem Handelsplatz oder DLT-Handelssystem mit Sitz in der Schweiz zum Handel
zugelassen sind, erheblich zu beeinflussen, um daraus für sich oder für einen
anderen einen Vermögensvorteil zu erzielen: a. … b. …» Abs. 2: «Mit
Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe wird bestraft, wer durch eine
Handlung nach Absatz 1 einen Vermögensvorteil von mehr als einer Million Franken
erzielt.» -/
def manipulationPenalty (m : PriceManipulation) : Option Penalty :=
  if m.elementsMet then
    some (if 1000000 < m.advantage then .prisonOrMonetary 5 else .prisonOrMonetary 3)
  else none

/-! ## Consequences -/

/-- The maximum penalty never falls as the advantage grows. -/
theorem penalty_mono (p : InsiderParagraph) {a b : CHF} (h : a ≤ b) :
    severity (some (p.penalty a)) ≤ severity (some (p.penalty b)) := by
  cases p <;> simp only [InsiderParagraph.penalty] <;> (try split) <;> (try split) <;>
    simp [severity] <;> omega

/-- Which paragraph applies does not depend on the size of the advantage, once
there is one. -/
theorem paragraph_independent_of_amount (o : InsiderOffence) (x : CHF) (hx : 0 < x)
    (ho : 0 < o.advantage) : insiderParagraph { o with advantage := x } = insiderParagraph o := by
  simp [insiderParagraph, hx, ho]

/-- Together: under Art. 154, a larger advantage never means a lighter
penalty. -/
theorem insiderPenalty_mono (o : InsiderOffence) (x : CHF) (h : o.advantage ≤ x) :
    severity (insiderPenalty o) ≤ severity (insiderPenalty { o with advantage := x }) := by
  by_cases ho : 0 < o.advantage
  · have := paragraph_independent_of_amount o x (by omega) ho
    unfold insiderPenalty
    rw [this]
    cases insiderParagraph o with
    | none => simp [severity]
    | some p => exact penalty_mono p h
  · have : insiderParagraph o = none := by simp [insiderParagraph]; omega
    simp [insiderPenalty, this, severity]

/-- The penalties of Art. 154 in order: Abs. 4 < Abs. 3 < Abs. 1 < Abs. 2. -/
theorem insider_penalty_ladder :
    severity (some (InsiderParagraph.abs4.penalty 1)) <
      severity (some (InsiderParagraph.abs3.penalty 1)) ∧
    severity (some (InsiderParagraph.abs3.penalty 1)) <
      severity (some (InsiderParagraph.abs1.penalty 1)) ∧
    severity (some (InsiderParagraph.abs1.penalty 1)) <
      severity (some (InsiderParagraph.abs1.penalty 1000001)) := by decide

/-- No paragraph of Art. 154 applies to trading or recommending securities
that are not traded on a Swiss venue. -/
theorem paragraph_needs_covered (o : InsiderOffence) (h : o.conduct.actCovered = false) :
    insiderParagraph o = none := by
  have h2 : o.conduct.onSwissVenue = false := by
    simp [InsiderConduct.actCovered] at h; exact h.2
  simp [insiderParagraph, h, h2]

/-- Every intentional insider offence under Art. 154 is also a breach of the
supervisory prohibition of Art. 142, if intent includes knowing that the
information is insider information. -/
theorem criminal_imp_prohibited (o : InsiderOffence) (p : Penalty)
    (hk : o.intent = true → o.conduct.knowsOrShouldKnow = true)
    (h : insiderPenalty o = some p) : prohibited142 o.conduct = true := by
  unfold insiderPenalty at h
  cases hp : insiderParagraph o with
  | none => simp [hp] at h
  | some q =>
    have hi : o.intent = true := by
      cases hi : o.intent
      · simp [insiderParagraph, hi] at hp
      · rfl
    have hn : o.conduct.info.isInsider = true := by
      cases hn : o.conduct.info.isInsider
      · simp [insiderParagraph, hn] at hp
      · rfl
    have hc : o.conduct.actCovered = true := by
      cases hc : o.conduct.actCovered
      · rw [paragraph_needs_covered o hc] at hp; cases hp
      · rfl
    simp [prohibited142, hn, hk hi, hc]

/-- An example conduct: Board member X of Company B learns of an unpublished
takeover bid. -/
def bidInfo : Information := ⟨true, true⟩

def conductOf (act : InsiderAct) (source : Source := .information) : InsiderConduct :=
  ⟨bidInfo, source, true, act, true⟩

/-- Finding: a secondary insider (Abs. 3) who passes the information on, or
recommends a purchase, breaches Art. 142 Abs. 1 Bst. b and c but commits no
offence: Art. 154 Abs. 3 and 4 cover only trading. -/
theorem secondary_tipping_not_criminal :
    prohibited142 (conductOf .disclose) = true ∧
    insiderPenalty ⟨conductOf .disclose, false, true, true, 50000⟩ = none ∧
    insiderPenalty ⟨conductOf .recommend, false, true, true, 50000⟩ = none ∧
    insiderPenalty ⟨conductOf .trade, false, true, true, 50000⟩ = some (.prisonOrMonetary 1) := by
  decide

/-- Finding: the aggravation of Abs. 2 (more than one million francs) applies
only to acts «nach Absatz 1». A secondary insider who gains five million
francs still faces at most one year; a primary insider, five. -/
theorem aggravation_only_primary :
    insiderPenalty ⟨conductOf .trade, false, true, true, 5000000⟩ = some (.prisonOrMonetary 1) ∧
    insiderPenalty ⟨conductOf .trade, true, false, true, 5000000⟩ = some (.prisonOrMonetary 5) := by
  decide

/-- Finding: Board member X trades on a mere recommendation from Adviser Y, a
person not under Abs. 1, without knowing the underlying information. Abs. 1
needs «eine Insiderinformation» itself, Abs. 3 does not apply, and Abs. 4
excludes persons under Abs. 1–3: X is not punishable, while Outsider Z in the
same position would be fined. Art. 142 prohibits both. -/
theorem primary_recommendation_gap :
    insiderPenalty ⟨conductOf .trade .recommendation, true, false, true, 50000⟩ = none ∧
    insiderPenalty ⟨conductOf .trade .recommendation, false, false, true, 50000⟩ = some .fine ∧
    prohibited142 (conductOf .trade .recommendation) = true := by decide

/-- A trade on insider information that brings no advantage is no offence
under Art. 154, but still breaches Art. 142. -/
example : insiderPenalty ⟨conductOf .trade, true, false, true, 0⟩ = none ∧
    prohibited142 (conductOf .trade) = true := by decide

/-- Information that is not confidential is not insider information. -/
example : prohibited142 ⟨⟨false, true⟩, .information, true, .trade, true⟩ = false := by decide

/-- Finding: Art. 155 requires only the *intent* to obtain an advantage, while
Art. 154 requires the advantage to be obtained («verschafft»). A failed price
manipulation is punishable; a loss-making insider trade is not. -/
theorem manipulation_without_gain :
    manipulationPenalty ⟨.matchedTrades, false, true, true, true, 0⟩ = some (.prisonOrMonetary 3) ∧
    insiderPenalty ⟨conductOf .trade, true, false, true, 0⟩ = none := by decide

/-- Art. 155 Bst. b covers only trades on both sides for the same or connected
persons; other misleading orders fall under Art. 143 Abs. 1 Bst. b alone. -/
theorem matched_trades_only :
    manipulationPenalty ⟨.matchedTrades, false, false, true, true, 2000000⟩ = none ∧
    prohibited143 ⟨.transactionsOrOrders, true, true, true⟩ = true := by decide

/-- The penalty for price manipulation never falls as the advantage grows. -/
theorem manipulationPenalty_mono (m : PriceManipulation) (x : CHF) (h : m.advantage ≤ x) :
    severity (manipulationPenalty m) ≤ severity (manipulationPenalty { m with advantage := x }) := by
  have he : ({ m with advantage := x } : PriceManipulation).elementsMet = m.elementsMet := rfl
  unfold manipulationPenalty
  rw [he]
  cases m.elementsMet
  · simp [severity]
  · simp only [↓reduceIte]
    split <;> split <;> simp [severity] <;> omega

/-- Every provision cited in this module is in force in the generated
structure of the FinfraG. -/
theorem marketAbuse_provisions_in_force :
    Gen.FinfraG.act.allInForce
      [("2", "j"), ("142", "1"), ("142", "1/a"), ("142", "1/b"), ("142", "1/c"), ("142", "2"),
       ("143", "1"), ("143", "1/a"), ("143", "1/b"), ("143", "2"), ("154", "1"), ("154", "1/a"),
       ("154", "1/b"), ("154", "1/c"), ("154", "2"), ("154", "3"), ("154", "4"), ("155", "1"),
       ("155", "1/a"), ("155", "1/b"), ("155", "2")] = true := by decide +kernel

end SwissLaw.FinfraG.MarketAbuse
