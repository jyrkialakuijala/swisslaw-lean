import SwissLaw.FIDLEG.Clients

/-!
# Prospektpflicht und Basisinformationsblatt — Art. 35–38, 47, 58 und 59 FIDLEG

Source: Bundesgesetz über die Finanzdienstleistungen (Finanzdienstleistungsgesetz,
FIDLEG) vom 15. Juni 2019, SR 950.1, version of 1 October 2026.

When a public offer of securities, or their admission to trading, calls for a
prospectus (Art. 35), and the exemptions by type of offer (Art. 36), by type of
security (Art. 37) and for admission to trading (Art. 38). The size criteria of
Art. 47 only empower the Federal Council to grant relief; they are modelled as
eligibility. Finally, when a key information document must be produced
(Art. 58–59).

Whether an offer is «an das Publikum gerichtet», whether information is
«gleichwertig» to a prospectus, and whether a debt security has «derivativen
Charakter» are assessments the caller supplies.
-/

namespace SwissLaw.FIDLEG.Prospectus

/-! ## Art. 36 Abs. 1: exemptions by type of offer -/

/-- The figures of **Art. 36 Abs. 1 Bst. b–e FIDLEG**. **Art. 36 Abs. 5:** «Der
Bundesrat kann die Anzahl der Anlegerinnen und Anleger sowie die Beträge nach
Absatz 1 Buchstaben b–e unter Berücksichtigung anerkannter internationaler
Standards und der ausländischen Rechtsentwicklung anpassen.» Hence parameters,
with the statutory values as defaults. -/
structure Thresholds where
  /-- Bst. b: «weniger als 500 Anlegerinnen und Anleger». -/
  investors : Nat := 500
  /-- Bst. c: «Effekten im Wert von mindestens 100 000 Franken». -/
  minPurchase : CHF := 100000
  /-- Bst. d: «Mindeststückelung von 100 000 Franken». -/
  minDenomination : CHF := 100000
  /-- Bst. e: «Gesamtwert von 8 Millionen Franken». -/
  totalValue : CHF := 8000000
  deriving Repr

/-- The thresholds as enacted. -/
def Thresholds.statutory : Thresholds := {}

/-- An offer of securities (**Art. 3 Bst. g FIDLEG**: «jede Einladung zum Erwerb
eines Finanzinstruments, die ausreichende Informationen über die
Angebotsbedingungen und das Finanzinstrument selber enthält»). -/
structure Offer where
  /-- Art. 3 Bst. h: «an das Publikum gerichtetes Angebot». *Assessment.* -/
  isPublic : Bool
  /-- Art. 35 Abs. 1: «in der Schweiz». -/
  inSwitzerland : Bool
  /-- Art. 36 Abs. 1 Bst. a: addressed only to investors «die als professionelle
  Kunden gelten». See `onlyProfessional` for computing it. -/
  onlyProfessional : Bool
  /-- Bst. b: the number of investors addressed. -/
  addressees : Nat
  /-- Bst. c: the smallest amount each investor must acquire (0 if none). -/
  minPurchase : CHF
  /-- Bst. d: the minimum denomination. -/
  minDenomination : CHF
  /-- Bst. e: the total value of the offer, «über einen Zeitraum von 12 Monaten
  berechnet». -/
  totalValue12Months : CHF
  /-- Art. 36 Abs. 4 Bst. a: «solange ein gültiger Prospekt vorliegt». -/
  validProspectus : Bool := false
  /-- Art. 36 Abs. 4 Bst. b: «wenn der Emittent oder die Personen, die die
  Verantwortung für den Prospekt übernommen haben, in dessen Verwendung
  eingewilligt haben». -/
  consentToUse : Bool := false
  deriving Repr

/-- **Art. 36 Abs. 1 Bst. a FIDLEG.** «sich nur an Anlegerinnen und Anleger
richtet, die als professionelle Kunden gelten». -/
def letterA (o : Offer) : Bool := o.onlyProfessional

/-- **Art. 36 Abs. 1 Bst. b FIDLEG.** «sich an weniger als 500 Anlegerinnen und
Anleger richtet».

Reading adopted [FIDLEG Art. 36 Abs. 1 Bst. b]: every investor addressed counts, professional or not; the Act
does not say otherwise. -/
def letterB (t : Thresholds) (o : Offer) : Bool := decide (o.addressees < t.investors)

/-- **Art. 36 Abs. 1 Bst. c FIDLEG.** «sich an Anlegerinnen und Anleger richtet,
die Effekten im Wert von mindestens 100 000 Franken erwerben».

Reading adopted [FIDLEG Art. 36 Abs. 1 Bst. c]: each investor must acquire at least that amount, that is, the
offer sets a minimum subscription of CHF 100 000. -/
def letterC (t : Thresholds) (o : Offer) : Bool := decide (t.minPurchase ≤ o.minPurchase)

/-- **Art. 36 Abs. 1 Bst. d FIDLEG.** «eine Mindeststückelung von 100 000 Franken
aufweist». -/
def letterD (t : Thresholds) (o : Offer) : Bool := decide (t.minDenomination ≤ o.minDenomination)

/-- **Art. 36 Abs. 1 Bst. e FIDLEG.** «über einen Zeitraum von 12 Monaten
berechnet einen Gesamtwert von 8 Millionen Franken nicht übersteigt».
«nicht übersteigt»: exactly CHF 8 million is still exempt. -/
def letterE (t : Thresholds) (o : Offer) : Bool := decide (o.totalValue12Months ≤ t.totalValue)

/-- **Art. 36 Abs. 1 FIDLEG.** «Kein Prospekt muss veröffentlicht werden, wenn
das öffentliche Angebot: …». The letters are alternatives: one suffices. -/
def exemptByOffer (o : Offer) (t : Thresholds := .statutory) : Bool :=
  letterA o || letterB t o || letterC t o || letterD t o || letterE t o

/-- The letters of Art. 36 Abs. 1 that the offer meets, for reporting. -/
def offerExemptions (o : Offer) (t : Thresholds := .statutory) : List Char :=
  [('a', letterA o), ('b', letterB t o), ('c', letterC t o), ('d', letterD t o),
   ('e', letterE t o)].filterMap fun (c, b) => if b then some c else none

/-! ## Art. 36 Abs. 3: the presumption about declarations -/

/-- An investor addressed: the kind of client and the declaration under Art. 5
made, if any. `optInKnown`: whether the offeror has «Anhaltspunkte» that an
opting-in was made. -/
structure Investor where
  kind : ClientKind
  declaration : Option Declaration := none
  optInKnown : Bool := false

/-- Whether a declaration is an opting-in (Art. 5 Abs. 5). -/
def isOptIn : Declaration → Bool
  | .optIn => true
  | _ => false

/-- **Art. 36 Abs. 3 FIDLEG.** «Der Anbieter kann ohne gegenteilige
Anhaltspunkte für die Zwecke dieser Bestimmung davon ausgehen, dass
professionelle und institutionelle Kundinnen und Kunden keine Erklärung
abgegeben haben, wonach sie als Privatkundinnen oder ‑kunden gelten wollen.»

For Bst. a an investor counts as professional (institutional included: Art. 4
Abs. 4 defines institutional clients as professional clients) if its segment
is not retail, where an opting-in without contrary indications is disregarded. -/
def Investor.countsAsProfessional (i : Investor) : Bool :=
  let d := match i.declaration with
    | some dd => if isOptIn dd && !i.optInKnown then none else some dd
    | none => none
  segment i.kind d != .retail

/-- Bst. a computed from the list of investors addressed. -/
def onlyProfessional (l : List Investor) : Bool := l.all (·.countsAsProfessional)

/-! ## Art. 37: exemptions by type of security -/

/-- The cases of **Art. 37 Abs. 1 FIDLEG** other than Bst. k, which is decided
from the term of the security (`Security.isMoneyMarket`). -/
inductive Art37Case where
  /-- Bst. a: «Beteiligungspapiere, die ausserhalb einer Kapitalerhöhung im Tausch
  gegen bereits ausgegebene Beteiligungspapiere derselben Gattung ausgegeben
  werden». -/
  | exchangeSameClass
  /-- Bst. b: «Beteiligungspapiere, die bei der Umwandlung oder beim Tausch von
  Finanzinstrumenten desselben Emittenten oder derselben Unternehmensgruppe
  ausgegeben oder geliefert werden». -/
  | conversion
  /-- Bst. c: «infolge der Ausübung eines mit Finanzinstrumenten desselben
  Emittenten oder derselben Unternehmensgruppe verbundenen Rechts». -/
  | exerciseOfRight
  /-- Bst. d: exchange offer in a takeover, «sofern Angaben vorliegen, die
  inhaltlich einem Prospekt gleichwertig sind» (*assessment*). -/
  | takeover (equivalentInformation : Bool)
  /-- Bst. e: «anlässlich einer Fusion, Spaltung, Umwandlung oder
  Vermögensübertragung», with the same proviso (*assessment*). -/
  | restructuring (equivalentInformation : Bool)
  /-- Bst. f: stock dividend, «sofern Angaben über die Anzahl und die Art der
  Beteiligungspapiere sowie die Gründe und Einzelheiten zu dem Angebot
  vorliegen». -/
  | stockDividend (informationAvailable : Bool)
  /-- Bst. g: offered or allotted by employers to board members, management or
  employees. -/
  | employees
  /-- Bst. h: issued or «uneingeschränkt und unwiderruflich garantiert» by the
  Confederation, cantons, inter- or supranational bodies, the national bank or
  foreign central banks. -/
  | publicIssuer
  /-- Bst. i: «Einrichtungen mit ideellem Zweck zur Mittelbeschaffung für nicht
  gewerbliche Ziele». -/
  | nonProfit
  /-- Bst. j: «Kassenobligationen». -/
  | cashBond
  /-- Bst. l: «Derivate, die nicht in Form einer Emission angeboten werden». -/
  | derivativeNotIssued
  deriving DecidableEq, Repr

/-- Whether the case's own proviso is met. -/
def Art37Case.applies : Art37Case → Bool
  | .takeover e | .restructuring e | .stockDividend e => e
  | _ => true

/-- The financial instruments of **Art. 3 Bst. a FIDLEG**, as far as Art. 59
distinguishes them. -/
inductive InstrumentKind where
  /-- Ziff. 1 first indent: «Effekten in Form von Aktien einschliesslich Aktien
  gleichzustellender Effekten, die Beteiligungs- oder Stimmrechte verleihen, wie
  Partizipations- oder Genussscheine». -/
  | share
  /-- Ziff. 1 second indent: convertibles «sobald sie zur Umwandlung angemeldet
  wurden». -/
  | convertibleTendered
  /-- Ziff. 2 and 7: debt securities. `derivative`: whether they have
  «derivativen Charakter» (*assessment*). -/
  | debt (derivative : Bool)
  /-- Ziff. 3: units of collective investment schemes. -/
  | fundUnit
  /-- Ziff. 4: structured products. -/
  | structuredProduct
  /-- Ziff. 5: derivatives. -/
  | derivative
  /-- Ziff. 6: deposits with risk- or price-dependent repayment or interest. -/
  | structuredDeposit
  deriving DecidableEq, Repr

/-- A security offered. -/
structure Security where
  kind : InstrumentKind
  /-- The case of Art. 37 Abs. 1 (except Bst. k) it falls under, if any. -/
  case37 : Option Art37Case := none
  issueDate : Date
  /-- `none`: no maturity (shares, perpetual bonds). -/
  maturity : Option Date := none
  deriving Repr

/-- **Art. 37 Abs. 1 Bst. k FIDLEG.** «Effekten mit einer Laufzeit von weniger als
einem Jahr (Geldmarktinstrumente)»: maturity before the same calendar day one
year after issue. -/
def Security.isMoneyMarket (s : Security) : Bool :=
  match s.maturity with
  | some m => decide (m < s.issueDate.addYears 1)
  | none => false

/-- **Art. 37 Abs. 1 FIDLEG.** «Kein Prospekt muss veröffentlicht werden, wenn
folgende Arten von Effekten öffentlich angeboten werden: …». -/
def exemptByType (s : Security) : Bool :=
  (match s.case37 with
   | some c => c.applies
   | none => false) || s.isMoneyMarket

/-! ## Art. 35: the duty -/

/-- **Art. 35 Abs. 1 FIDLEG** (offer branch), with Art. 36 and 37. «Wer in der
Schweiz ein öffentliches Angebot zum Erwerb von Effekten unterbreitet … hat
vorgängig einen Prospekt zu veröffentlichen.»

**Art. 36 Abs. 4:** no prospectus for a later offer while a valid prospectus
exists and its use has been consented to (both conditions, «und»).

**Art. 36 Abs. 2:** «Jedes öffentliche Angebot zur Weiterveräusserung von
Effekten, die zuvor Gegenstand eines Angebots nach Absatz 1 waren, gilt als
gesondertes Angebot.» A resale is therefore assessed as an `Offer` of its own;
the earlier exemption is not carried over. -/
def prospectusRequired (o : Offer) (s : Security) (t : Thresholds := .statutory) : Bool :=
  o.isPublic && o.inSwitzerland && !exemptByOffer o t && !exemptByType s &&
    !(o.validProspectus && o.consentToUse)

/-! ## Art. 38: admission to trading -/

/-- An application for admission to trading on a trading venue (**Art. 35 Abs. 1
FIDLEG**: «wer um Zulassung von Effekten zum Handel auf einem Handelsplatz nach
Artikel 26 Buchstabe a FinfraG ersucht»). -/
structure Admission where
  /-- Whether the securities are «Beteiligungspapiere». -/
  equity : Bool
  /-- Bst. a: the number to be admitted over twelve months. -/
  newOver12Months : Nat
  /-- Bst. a: the number of the same class already admitted on the same venue. -/
  alreadyAdmitted : Nat
  /-- Bst. b: issued on conversion, exchange or exercise, of the same class as
  equity securities already admitted. -/
  conversionSameClass : Bool := false
  /-- Bst. c: admitted on a foreign venue recognised as adequate, or
  transparency ensured otherwise (*assessment*). -/
  foreignRecognised : Bool := false
  /-- Bst. d: «ein Handelssegment …, das ausschliesslich professionellen Kunden
  offensteht». -/
  professionalSegment : Bool := false
  deriving Repr

/-- **Art. 38 Abs. 1 Bst. a FIDLEG.** «Beteiligungspapiere, die über einen
Zeitraum von zwölf Monaten insgesamt weniger als 20 Prozent der Zahl der
Beteiligungspapiere derselben Gattung ausmachen, die bereits an demselben
Handelsplatz zum Handel zugelassen sind». Strictly less than 20 %. -/
def Admission.belowTwentyPercent (a : Admission) : Bool :=
  a.equity && !decide (atLeastRate a.newOver12Months a.alreadyAdmitted 2000)

/-- **Art. 38 FIDLEG.** The exemptions of Abs. 1, and **Abs. 2**: «Die Ausnahmen
von der Pflicht zur Veröffentlichung eines Prospekts nach den Artikeln 36 und 37
gelten sinngemäss auch bei der Zulassung zum Handel.»

Reading adopted [FIDLEG Art. 38 Abs. 2]: the distribution that accompanies the admission is
described as an `Offer` and Art. 36 Abs. 1 applied to it; the Act does not say
how the letters of Art. 36 translate to an admission. -/
def admissionExempt (a : Admission) (o : Offer) (s : Security)
    (t : Thresholds := .statutory) : Bool :=
  a.belowTwentyPercent || (a.equity && a.conversionSameClass) || a.foreignRecognised ||
    a.professionalSegment || exemptByOffer o t || exemptByType s

/-- **Art. 35 Abs. 1 FIDLEG** (admission branch). -/
def admissionProspectusRequired (a : Admission) (o : Offer) (s : Security)
    (t : Thresholds := .statutory) : Bool :=
  !admissionExempt a o s t

/-! ## Art. 47: issuers eligible for relief -/

/-- The figures of **Art. 47 Abs. 1 FIDLEG** for the last financial year. -/
structure IssuerFigures where
  balanceSheetTotal : CHF
  revenue : CHF
  fullTimeEquivalents : Nat
  deriving Repr

/-- **Art. 47 Abs. 1 FIDLEG.** «Der Bundesrat kann Erleichterungen von der
Prospektpflicht sowie von der Nachtragspflicht für Emittenten festlegen, die
zwei der nachstehenden Grössen im letzten Geschäftsjahr nicht überschreiten:
a. Bilanzsumme von 20 Millionen Franken; b. Umsatzerlös von 40 Millionen
Franken; c. 250 Vollzeitstellen im Jahresdurchschnitt.»

This is eligibility only: the relief itself is for the Federal Council to lay
down («kann»), and the Act grants none. -/
def IssuerFigures.eligibleForRelief (f : IssuerFigures) : Bool :=
  let a := decide (f.balanceSheetTotal ≤ 20000000)
  let b := decide (f.revenue ≤ 40000000)
  let c := decide (f.fullTimeEquivalents ≤ 250)
  (a && b) || (a && c) || (b && c)

/-! ## Art. 58–59: key information document -/

/-- What Art. 58 requires of the producer. -/
inductive KidDuty where
  | none
  /-- Abs. 1: «vorgängig ein Basisinformationsblatt». -/
  | full
  /-- Abs. 4: «zumindest eine vorläufige Fassung des Basisinformationsblatts». -/
  | preliminary
  deriving DecidableEq, Repr

/-- **Art. 59 Abs. 1 FIDLEG.** «Kein Basisinformationsblatt muss erstellen, wer
Effekten in Form von Aktien einschliesslich Aktien gleichzustellender Effekten,
die Beteiligungsrechte verleihen, wie Partizipations- oder Genussscheine, sowie
Forderungspapiere ohne derivativen Charakter anbietet.» -/
def InstrumentKind.kidExempt : InstrumentKind → Bool
  | .share | .debt false => true
  | _ => false

/-- **Art. 58 FIDLEG.**

Abs. 1: «Wird ein Finanzinstrument Privatkundinnen und -kunden angeboten, so
hat der Ersteller vorgängig ein Basisinformationsblatt zu erstellen.»

Abs. 2: «Für Finanzinstrumente, die für Privatkundinnen oder -kunden
ausschliesslich im Rahmen eines Vermögensverwaltungsvertrags erworben werden
dürfen, ist kein Basisinformationsblatt zu erstellen.»

Abs. 4: «Werden Finanzinstrumente Privatkunden auf der Basis von indikativen
Angaben angeboten, so ist zumindest eine vorläufige Fassung des
Basisinformationsblatts mit den entsprechenden indikativen Angaben zu
erstellen.»

Unlike Art. 35, Art. 58 speaks of any offer («angeboten»), public or not. -/
def kidDuty (offeredToRetail onlyUnderMandate indicative : Bool) (k : InstrumentKind) : KidDuty :=
  if offeredToRetail && !onlyUnderMandate && !k.kidExempt then
    if indicative then .preliminary else .full
  else .none

/-- **Art. 59 Abs. 2 FIDLEG.** «Dokumente nach ausländischem Recht, die dem
Basisinformationsblatt gleichwertig sind, können anstelle eines
Basisinformationsblatts verwendet werden.» A substitute, not an exemption. -/
def kidSatisfied (d : KidDuty) (hasKid foreignEquivalent : Bool) : Bool :=
  d == .none || hasKid || foreignEquivalent

/-! ## Consequences: Art. 36 -/

/-- One offer is at least as favourable for the exemptions as another: no more
investors, no smaller minimum purchase or denomination, no larger total, and
professional-only whenever the other is. -/
structure Offer.atMostAsExposedAs (o' o : Offer) : Prop where
  onlyProfessional : o.onlyProfessional = true → o'.onlyProfessional = true
  addressees : o'.addressees ≤ o.addressees
  minPurchase : o.minPurchase ≤ o'.minPurchase
  minDenomination : o.minDenomination ≤ o'.minDenomination
  totalValue : o'.totalValue12Months ≤ o.totalValue12Months

/-- **Monotonicity.** Narrowing an exempt offer keeps it exempt. -/
theorem exemptByOffer_mono (o o' : Offer) (t : Thresholds) (h : o'.atMostAsExposedAs o)
    (he : exemptByOffer o t = true) : exemptByOffer o' t = true := by
  obtain ⟨h1, h2, h3, h4, h5⟩ := h
  simp only [exemptByOffer, letterA, letterB, letterC, letterD, letterE, Bool.or_eq_true,
    decide_eq_true_eq] at *
  rcases he with (((ha | hb) | hc) | hd) | he
  · exact Or.inl (Or.inl (Or.inl (Or.inl (h1 ha))))
  · exact Or.inl (Or.inl (Or.inl (Or.inr (by omega))))
  · exact Or.inl (Or.inl (Or.inr (by omega)))
  · exact Or.inl (Or.inr (by omega))
  · exact Or.inr (by omega)

/-- **Monotonicity in the thresholds** (Art. 36 Abs. 5): fewer investors
allowed, higher minimum amounts or a lower ceiling never create an exemption. -/
theorem exemptByOffer_thresholds_mono (o : Offer) (t t' : Thresholds)
    (hi : t'.investors ≤ t.investors) (hp : t.minPurchase ≤ t'.minPurchase)
    (hd : t.minDenomination ≤ t'.minDenomination) (hv : t'.totalValue ≤ t.totalValue)
    (he : exemptByOffer o t' = true) : exemptByOffer o t = true := by
  simp only [exemptByOffer, letterA, letterB, letterC, letterD, letterE, Bool.or_eq_true,
    decide_eq_true_eq] at *
  rcases he with (((ha | hb) | hc) | hd) | he
  · exact Or.inl (Or.inl (Or.inl (Or.inl ha)))
  · exact Or.inl (Or.inl (Or.inl (Or.inr (by omega))))
  · exact Or.inl (Or.inl (Or.inr (by omega)))
  · exact Or.inl (Or.inr (by omega))
  · exact Or.inr (by omega)

/-- **The letters are alternatives.** A prospectus is needed for a public offer
in Switzerland only if it fails every letter of Art. 36 Abs. 1 at once (and no
other exemption applies). -/
theorem not_exemptByOffer_iff (o : Offer) :
    exemptByOffer o = false ↔
      o.onlyProfessional = false ∧ 500 ≤ o.addressees ∧ o.minPurchase < 100000 ∧
        o.minDenomination < 100000 ∧ 8000000 < o.totalValue12Months := by
  simp only [exemptByOffer, letterA, letterB, letterC, letterD, letterE, Thresholds.statutory,
    Bool.or_eq_false_iff, and_assoc]
  by_cases h1 : o.addressees < 500 <;> by_cases h2 : 100000 ≤ o.minPurchase <;>
    by_cases h3 : 100000 ≤ o.minDenomination <;> by_cases h4 : o.totalValue12Months ≤ 8000000 <;>
    simp [h1, h2, h3, h4] <;> omega

/-- A minimum denomination of CHF 100 000 exempts the offer whatever the
number of retail investors and whatever the total. -/
theorem denomination_suffices (o : Offer) (h : 100000 ≤ o.minDenomination) :
    exemptByOffer o = true := by
  simp [exemptByOffer, letterD, Thresholds.statutory, h]

/-- The edges of Bst. b: «weniger als 500» excludes 500. -/
theorem letterB_edge (o : Offer) : letterB .statutory { o with addressees := 499 } = true ∧
    letterB .statutory { o with addressees := 500 } = false := by
  simp [letterB, Thresholds.statutory]

/-- The edges of Bst. e: «nicht übersteigt» includes CHF 8 million. -/
theorem letterE_edge (o : Offer) :
    letterE .statutory { o with totalValue12Months := 8000000 } = true ∧
    letterE .statutory { o with totalValue12Months := 8000001 } = false := by
  simp [letterE, Thresholds.statutory]

/-- `offerExemptions` lists a letter exactly when the offer is exempt. -/
theorem offerExemptions_ne_nil_iff (o : Offer) (t : Thresholds) :
    offerExemptions o t ≠ [] ↔ exemptByOffer o t = true := by
  cases a : letterA o <;> cases b : letterB t o <;> cases c : letterC t o <;>
    cases d : letterD t o <;> cases e : letterE t o <;>
    simp [offerExemptions, exemptByOffer, a, b, c, d, e]

/-- The prospectus duty is antitone in the offer: narrowing never creates it. -/
theorem prospectusRequired_mono (o o' : Offer) (s : Security) (t : Thresholds)
    (h : o'.atMostAsExposedAs o) (hp : o'.isPublic = o.isPublic)
    (hs : o'.inSwitzerland = o.inSwitzerland) (hv : o'.validProspectus = o.validProspectus)
    (hc : o'.consentToUse = o.consentToUse)
    (hr : prospectusRequired o' s t = true) : prospectusRequired o s t = true := by
  have hm := exemptByOffer_mono o o' t h
  cases he : exemptByOffer o t
  · simp_all [prospectusRequired]
  · simp_all [prospectusRequired]

/-! ## Consequences: Art. 36 Abs. 3 and the client segments -/

/-- The presumption only widens Bst. a: every investor whose actual segment is
not retail counts as professional. -/
theorem countsAsProfessional_of_segment (i : Investor)
    (h : segment i.kind i.declaration ≠ .retail) : i.countsAsProfessional = true := by
  obtain ⟨k, d, kn⟩ := i
  cases d with
  | none => simpa [Investor.countsAsProfessional] using h
  | some dd =>
    cases dd with
    | optIn =>
      cases kn <;> cases hs : k.statutorySegment <;>
        simp_all [Investor.countsAsProfessional, isOptIn, segment, Option.bind,
          Declaration.result]
    | _ => simpa [Investor.countsAsProfessional, isOptIn] using h

/-- Where the opting-in is known, the presumption has no effect. -/
theorem countsAsProfessional_known (k : ClientKind) (d : Option Declaration) :
    ({ kind := k, declaration := d, optInKnown := true } : Investor).countsAsProfessional =
      (segment k d != .retail) := by
  cases d with
  | none => rfl
  | some dd => cases dd <;> rfl

/-- **Finding.** Under Art. 36 Abs. 3 a company with professional treasury that
has opted in to retail status still counts as professional for Bst. a, unless
the offeror has indications of the opting-in. -/
theorem optIn_disregarded :
    segment (.company true ⟨0, 0, 0⟩) (some .optIn) = .retail ∧
    Investor.countsAsProfessional
      { kind := .company true ⟨0, 0, 0⟩, declaration := some .optIn } = true := by
  decide

/-! ## Consequences: Art. 37, 38 and 47 -/

/-- A shorter term keeps a money market instrument exempt. -/
theorem moneyMarket_mono (s : Security) (m m' : Date) (hm : m' ≤ m)
    (h : ({ s with maturity := some m } : Security).isMoneyMarket = true) :
    ({ s with maturity := some m' } : Security).isMoneyMarket = true := by
  simp only [Security.isMoneyMarket, decide_eq_true_eq] at *
  exact Nat.lt_of_le_of_lt hm h

/-- An exempt type of security needs no prospectus, whatever the offer. -/
theorem exemptByType_no_prospectus (o : Offer) (s : Security) (t : Thresholds)
    (h : exemptByType s = true) : prospectusRequired o s t = false := by
  simp [prospectusRequired, h]

/-- Every exemption for an offer carries over to the admission to trading
(Art. 38 Abs. 2). -/
theorem admission_inherits (a : Admission) (o : Offer) (s : Security) (t : Thresholds)
    (h : exemptByOffer o t = true ∨ exemptByType s = true) : admissionExempt a o s t = true := by
  rcases h with h | h <;> simp [admissionExempt, h]

/-- Bst. a of Art. 38: with nothing admitted yet, no new admission is «weniger als
20 Prozent». -/
theorem belowTwenty_needs_existing (a : Admission) (h : a.alreadyAdmitted = 0) :
    a.belowTwentyPercent = false := by
  simp [Admission.belowTwentyPercent, atLeastRate, h]

/-- An issuer not exceeding both the balance-sheet and the revenue threshold of
Art. 47 Abs. 1 is eligible for relief and, with the same figures, is not a
«grosses Unternehmen» under Art. 4 Abs. 5 (which needs two of three exceeded). -/
theorem relief_of_small (f : IssuerFigures) (e : CHF) (ha : f.balanceSheetTotal ≤ 20000000)
    (hb : f.revenue ≤ 40000000) :
    f.eligibleForRelief = true ∧
      (CompanyFigures.isLarge ⟨f.balanceSheetTotal, f.revenue, e⟩) = false := by
  have h1 : ¬ 20000000 < f.balanceSheetTotal := by omega
  have h2 : ¬ 40000000 < f.revenue := by omega
  simp [IssuerFigures.eligibleForRelief, CompanyFigures.isLarge, ha, hb, h1, h2]

/-- **Finding.** The two size tests differ in their third criterion (250 full-time
positions in Art. 47, CHF 2 million equity in Art. 4 Abs. 5), so an issuer can be
a large company under Art. 4 Abs. 5 and still be eligible for relief as a small
issuer under Art. 47 Abs. 1. -/
theorem large_and_eligible :
    CompanyFigures.isLarge ⟨10000000, 50000000, 5000000⟩ = true ∧
    IssuerFigures.eligibleForRelief ⟨10000000, 50000000, 100⟩ = true := by
  decide

/-! ## Consequences: Art. 58–59 -/

/-- No retail client, no key information document. In particular, an offer
exempt under Art. 36 Abs. 1 Bst. a needs neither a prospectus nor a KID. -/
theorem no_kid_without_retail (m i : Bool) (k : InstrumentKind) :
    kidDuty false m i k = .none := by
  simp [kidDuty]

/-- Shares and plain debt never need a KID. -/
theorem kid_exempt_kinds (r m i : Bool) :
    kidDuty r m i .share = .none ∧ kidDuty r m i (.debt false) = .none := by
  simp [kidDuty, InstrumentKind.kidExempt]

/-- **Finding.** The exemptions of Art. 36 have no counterpart in Art. 58–59: a
public offer in Switzerland of a structured product with a minimum denomination
of CHF 100 000 to 10 000 retail investors needs no prospectus, but a KID. -/
theorem prospectus_exempt_kid_required :
    prospectusRequired
        { isPublic := true, inSwitzerland := true, onlyProfessional := false,
          addressees := 10000, minPurchase := 100000, minDenomination := 100000,
          totalValue12Months := 1000000000 }
        { kind := .structuredProduct, issueDate := ⟨2026, 3, 1⟩,
          maturity := some ⟨2029, 3, 1⟩ } = false ∧
      kidDuty true false false .structuredProduct = .full := by
  decide

/-- Kassenobligationen (Art. 37 Abs. 1 Bst. j) are plain debt: exempt from both
duties. -/
theorem cashBond_exempt_both (o : Offer) (d : Date) (r m i : Bool) :
    prospectusRequired o ⟨.debt false, some .cashBond, d, none⟩ = false ∧
      kidDuty r m i (.debt false) = .none := by
  simp [prospectusRequired, exemptByType, Art37Case.applies, kidDuty, InstrumentKind.kidExempt]

/-! ## Worked cases (invented parties) -/

/-- Company B offers bonds to the public in Switzerland: 2 000 investors,
denomination CHF 5 000, CHF 30 million in total. No exemption applies. -/
def offerB : Offer :=
  { isPublic := true, inSwitzerland := true, onlyProfessional := false, addressees := 2000,
    minPurchase := 5000, minDenomination := 5000, totalValue12Months := 30000000 }

/-- Company B's five-year bond. -/
def bondB : Security :=
  { kind := .debt false, issueDate := ⟨2026, 6, 1⟩, maturity := some ⟨2031, 6, 1⟩ }

#guard prospectusRequired offerB bondB
#guard offerExemptions offerB == []
-- The same bonds for CHF 7.5 million: Bst. e.
#guard offerExemptions { offerB with totalValue12Months := 7500000 } == ['e']
#guard !prospectusRequired { offerB with totalValue12Months := 7500000 } bondB
-- A note maturing the day before the anniversary is a money market instrument;
-- a note maturing on the anniversary is not.
#guard ({ bondB with maturity := some ⟨2027, 5, 31⟩ } : Security).isMoneyMarket
#guard !({ bondB with maturity := some ⟨2027, 6, 1⟩ } : Security).isMoneyMarket
-- Bank A later offers the bonds under Company B's valid prospectus, with
-- Company B's consent (Art. 36 Abs. 4); without consent, a prospectus is needed.
#guard !prospectusRequired { offerB with validProspectus := true, consentToUse := true } bondB
#guard prospectusRequired { offerB with validProspectus := true } bondB
-- An offer to Bank A (a financial intermediary) and Client X (a natural person
-- who opted out with CHF 3 million) is professional-only.
#guard onlyProfessional
  [{ kind := .financialIntermediary },
   { kind := .naturalPerson, declaration := some (.optOut false 3000000) }]
#guard !onlyProfessional [{ kind := .financialIntermediary }, { kind := .naturalPerson }]
-- Admission of 150 new shares where 1 000 are admitted: 15 %, exempt; 200 is
-- 20 %, not «weniger als 20 Prozent».
#guard ({ equity := true, newOver12Months := 150, alreadyAdmitted := 1000 } :
  Admission).belowTwentyPercent
#guard !({ equity := true, newOver12Months := 200, alreadyAdmitted := 1000 } :
  Admission).belowTwentyPercent
-- A structured product offered to retail clients on indicative terms.
#guard kidDuty true false true .structuredProduct == .preliminary
#guard kidDuty true true false .structuredProduct == .none
#guard kidSatisfied .full false true

/-- Every provision formalized in this module is in force in the generated
structure of FIDLEG. -/
theorem prospectus_provisions_in_force :
    Gen.FIDLEG.act.allInForce
      [("3", "a"), ("3", "a/1"), ("3", "a/2"), ("3", "a/3"), ("3", "a/4"), ("3", "a/5"),
       ("3", "a/6"), ("3", "a/7"), ("3", "g"), ("3", "h"), ("4", "4"), ("4", "5"),
       ("5", "5"), ("35", "1"), ("36", "1/a"), ("36", "1/b"), ("36", "1/c"), ("36", "1/d"),
       ("36", "1/e"), ("36", "2"), ("36", "3"), ("36", "4/a"), ("36", "4/b"), ("36", "5"),
       ("37", "1/a"), ("37", "1/b"), ("37", "1/c"), ("37", "1/d"), ("37", "1/e"),
       ("37", "1/f"), ("37", "1/g"), ("37", "1/h"), ("37", "1/i"), ("37", "1/j"),
       ("37", "1/k"), ("37", "1/l"), ("38", "1/a"), ("38", "1/b"), ("38", "1/c"),
       ("38", "1/d"), ("38", "2"), ("47", "1"), ("47", "1/a"), ("47", "1/b"), ("47", "1/c"),
       ("58", "1"), ("58", "2"), ("58", "4"), ("59", "1"), ("59", "2")] = true := by
  decide +kernel

end SwissLaw.FIDLEG.Prospectus
