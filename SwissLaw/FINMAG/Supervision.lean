import SwissLaw.Money
import SwissLaw.Gen.FINMAG

/-!
# Beaufsichtigte und Aufsichtsinstrumente — Art. 1, 3, 24–25 und 29–37 FINMAG

Source: Bundesgesetz über die Eidgenössische Finanzmarktaufsicht
(Finanzmarktaufsichtsgesetz, FINMAG) vom 22. Juni 2007, SR 956.1, version of
1 April 2025.

Who is supervised (Art. 1 and 3), who owes the FINMA information (Art. 29),
the audit and investigation agents (Art. 24, 24a, 36), and the supervisory
measures of Art. 31–37 with their legal conditions. The requirement of proper
business conduct («Gewähr für eine einwandfreie Geschäftstätigkeit») appears in
this act only for the supervisory organisations of Art. 43a ff.; it is
modelled at the end.

Whether a breach is «schwer», whether «sonstige Missstände» exist, whether the
rights of clients «erscheinen … gefährdet», whether a person is «verantwortlich»,
and whether a matter is «aufsichtsrechtlich relevant» are assessments the
caller supplies.
-/

namespace SwissLaw.FINMAG

/-! ## Financial market acts and supervised persons -/

/-- **Art. 1 Abs. 1 FINMAG.** «Der Bund schafft eine Behörde für die Aufsicht
über den Finanzmarkt nach folgenden Gesetzen (Finanzmarktgesetze): a.
Pfandbriefgesetz vom 25. Juni 1930; b. Versicherungsvertragsgesetz vom 2. April
1908; c. Kollektivanlagengesetz vom 23. Juni 2006; d. Bankengesetz vom
8. November 1934; e. Finanzinstitutsgesetz vom 15. Juni 2018; f.
Geldwäschereigesetz vom 10. Oktober 1997; g. Versicherungsaufsichtsgesetz vom
17. Dezember 2004; h. Finanzmarktinfrastrukturgesetz vom 19. Juni 2015; i.
Finanzdienstleistungsgesetz vom 15. Juni 2018.» -/
inductive MarketAct where
  | pfandbriefG | vvg | kag | bankG | finig | gwg | vag | finfraG | fidleg
  deriving DecidableEq, Repr

/-- The letter of Art. 1 Abs. 1 under which the act is listed. -/
def MarketAct.letter : MarketAct → Char
  | .pfandbriefG => 'a' | .vvg => 'b' | .kag => 'c' | .bankG => 'd' | .finig => 'e'
  | .gwg => 'f' | .vag => 'g' | .finfraG => 'h' | .fidleg => 'i'

/-- All financial market acts, in the order of Art. 1 Abs. 1. -/
def MarketAct.all : List MarketAct :=
  [.pfandbriefG, .vvg, .kag, .bankG, .finig, .gwg, .vag, .finfraG, .fidleg]

/-- The list is complete and in the order of the letters a–i. -/
theorem MarketAct.all_complete (a : MarketAct) : a ∈ MarketAct.all := by
  cases a <;> decide

theorem MarketAct.all_letters : MarketAct.all.map MarketAct.letter = "abcdefghi".toList := by
  decide

/-- **Art. 3 FINMAG**, the kinds of authorisation named in Bst. a (and in the
heading of Art. 37): «eine Bewilligung, eine Anerkennung, eine Zulassung oder
eine Registrierung». -/
inductive Authorization where
  | licence
  | recognition
  | admission
  | registration
  deriving DecidableEq, Repr

/-- Someone who may fall under Art. 3. -/
inductive Subject where
  /-- Art. 3 Bst. a: a person. `needs`: the financial market acts require it to
  hold an authorisation of the FINMA (`some kind`) or not (`none`). `holds`:
  it holds one. -/
  | person (needs : Option Authorization) (holds : Bool)
  /-- Art. 3 Bst. b: a collective investment scheme under the KAG. -/
  | collectiveScheme (holdsApproval needsApproval : Bool)
  deriving Repr

/-- **Art. 3 FINMAG.** «Der Finanzmarktaufsicht unterstehen: a. die Personen,
die nach den Finanzmarktgesetzen eine Bewilligung, eine Anerkennung, eine
Zulassung oder eine Registrierung der Finanzmarktaufsichtsbehörde benötigen;
und b. die kollektiven Kapitalanlagen nach dem Kollektivanlagengesetz vom
23. Juni 2006, die über eine Bewilligung oder Genehmigung verfügen oder über
eine solche verfügen müssen;» Bst. c is repealed.

Bst. a turns on what a person needs («benötigen»), Bst. b on what a scheme
holds or must hold. -/
def Subject.supervised : Subject → Bool
  | .person needs _ => needs.isSome
  | .collectiveScheme holds needs => holds || needs

/-- A person who needs an authorisation is supervised even if it operates
without one; this is what lets Art. 37 Abs. 3 reach unauthorised activity. -/
theorem unauthorised_person_supervised (k : Authorization) :
    (Subject.person (some k) false).supervised = true := rfl

/-- **Finding.** Art. 3 is asymmetric. A collective investment scheme is
supervised merely because it holds an approval; a person that holds an
authorisation it does not need (e.g. one requested voluntarily) is not
supervised under the wording of Bst. a. -/
theorem art3_asymmetry :
    (Subject.collectiveScheme true false).supervised = true ∧
    (Subject.person none true).supervised = false := ⟨rfl, rfl⟩

/-! ## Duty to provide information (Art. 29) -/

/-- The persons named in Art. 29. -/
inductive Party where
  /-- «die Beaufsichtigten». -/
  | supervised
  /-- «ihre Prüfgesellschaften» (Abs. 1), «die Prüfgesellschaften, die bei
  ihnen Prüfungen durchführen» (Abs. 2). -/
  | auditFirm
  /-- «Revisionsstellen». -/
  | statutoryAuditor
  /-- «qualifiziert oder massgebend an den Beaufsichtigten beteiligte Personen
  und Unternehmen». -/
  | qualifiedHolder
  /-- Anyone else. -/
  | other
  deriving DecidableEq, Repr

/-- **Art. 29 Abs. 1 FINMAG.** «Die Beaufsichtigten, ihre Prüfgesellschaften
und Revisionsstellen sowie qualifiziert oder massgebend an den Beaufsichtigten
beteiligte Personen und Unternehmen müssen der FINMA alle Auskünfte erteilen und
Unterlagen herausgeben, die sie zur Erfüllung ihrer Aufgaben benötigt.» -/
def Party.mustInform : Party → Bool
  | .other => false
  | _ => true

/-- **Art. 29 Abs. 2 FINMAG.** «Die Beaufsichtigten und die Prüfgesellschaften,
die bei ihnen Prüfungen durchführen, müssen der FINMA zudem unverzüglich
Vorkommnisse melden, die für die Aufsicht von wesentlicher Bedeutung sind.» -/
def Party.mustReport : Party → Bool
  | .supervised | .auditFirm => true
  | _ => false

/-- The spontaneous reporting duty is narrower than the duty to answer: whoever
must report must also answer. -/
theorem report_implies_inform (p : Party) (h : p.mustReport = true) : p.mustInform = true := by
  cases p <;> simp_all [Party.mustReport, Party.mustInform]

/-- Qualified holders and the statutory auditor must answer the FINMA's
questions but need not report events of their own motion. -/
theorem holders_answer_but_need_not_report :
    Party.qualifiedHolder.mustInform = true ∧ Party.qualifiedHolder.mustReport = false ∧
    Party.statutoryAuditor.mustInform = true ∧ Party.statutoryAuditor.mustReport = false :=
  ⟨rfl, rfl, rfl, rfl⟩

/-! ## Audit agents and investigating agents (Art. 24, 24a, 25, 36) -/

/-- Who examines a supervised person for the FINMA. -/
inductive Examiner where
  /-- Art. 24 Abs. 1: the FINMA «selbst». -/
  | finma
  /-- Art. 24 Abs. 1 Bst. a: an audit firm instructed by the supervised person. -/
  | auditFirm
  /-- Art. 24a: «Prüfbeauftragte». -/
  | auditAgent
  /-- Art. 36: «Untersuchungsbeauftragte oder Untersuchungsbeauftragter». -/
  | investigatingAgent
  deriving DecidableEq, Repr

/-- What the supervised person owes the examiner, and what the examiner may do. -/
structure Powers where
  /-- Art. 25 Abs. 1, Art. 36 Abs. 3: information and documents. -/
  information : Bool
  /-- Art. 36 Abs. 3: «Zutritt zu ihren Räumlichkeiten». -/
  premisesAccess : Bool
  /-- Art. 36 Abs. 2: may act «an Stelle der Organe der Beaufsichtigten». -/
  actInPlaceOfOrgans : Bool
  /-- Art. 24 Abs. 5, Art. 24a Abs. 3, Art. 36 Abs. 4: the supervised person
  bears the costs. -/
  costsOnSupervised : Bool
  /-- Art. 36 Abs. 4: «Sie haben auf Anordnung der FINMA einen Kostenvorschuss
  zu leisten.» -/
  advance : Bool
  deriving DecidableEq, Repr

/-- **Art. 24 Abs. 5** «Die Beaufsichtigten tragen die Kosten der Prüfung.»
**Art. 24a Abs. 1 and 3** «Die FINMA kann eine unabhängige und fachkundige
Person beauftragen, Prüfungen bei Beaufsichtigten durchzuführen.» «Die Kosten
der oder des Prüfbeauftragten tragen die Beaufsichtigten.»
**Art. 25 Abs. 1** «… so haben die Beaufsichtigten dieser oder diesem alle
Auskünfte zu erteilen und Unterlagen herauszugeben, die sie oder er zur
Erfüllung ihrer oder seiner Aufgaben benötigen.»
**Art. 36 Abs. 1–4**: the investigating agent may «einen aufsichtsrechtlich
relevanten Sachverhalt abzuklären oder von ihr angeordnete aufsichtsrechtliche
Massnahmen umzusetzen»; «Sie legt fest, in welchem Umfang die oder der
Untersuchungsbeauftragte an Stelle der Organe der Beaufsichtigten handeln
darf.»; «Die Beaufsichtigten haben der oder dem Untersuchungsbeauftragten
Zutritt zu ihren Räumlichkeiten zu gewähren sowie alle Auskünfte zu erteilen und
Unterlagen offenzulegen, …».

Reading adopted [FINMAG Art. 24 Abs. 5]: for the FINMA's own audit the information duty is that of
Art. 29 Abs. 1, and Art. 24 Abs. 5 puts the costs on the supervised person in
every variant of Abs. 1. `actInPlaceOfOrgans` records that the FINMA *may*
confer this power (to the extent set in the appointing ruling). -/
def Examiner.powers : Examiner → Powers
  | .finma => ⟨true, false, false, true, false⟩
  | .auditFirm => ⟨true, false, false, true, false⟩
  | .auditAgent => ⟨true, false, false, true, false⟩
  | .investigatingAgent => ⟨true, true, true, true, true⟩

/-- Pointwise comparison of powers. -/
def Powers.le (a b : Powers) : Prop :=
  (a.information → b.information) ∧ (a.premisesAccess → b.premisesAccess) ∧
  (a.actInPlaceOfOrgans → b.actInPlaceOfOrgans) ∧
  (a.costsOnSupervised → b.costsOnSupervised) ∧ (a.advance → b.advance)

/-- The investigating agent has every power of any other examiner, and some
that none of them has (premises, acting for the organs, advance on costs). -/
theorem investigatingAgent_strongest (e : Examiner) :
    e.powers.le Examiner.investigatingAgent.powers := by
  cases e <;> simp [Examiner.powers, Powers.le]

theorem only_investigatingAgent_enters_premises (e : Examiner)
    (h : e.powers.premisesAccess = true) : e = .investigatingAgent := by
  cases e <;> simp_all [Examiner.powers]

/-- The supervised person pays for every kind of examination. -/
theorem supervised_always_pays (e : Examiner) : e.powers.costsOnSupervised = true := by
  cases e <;> rfl

/-! ## The supervisory measures (Art. 31–37) -/

/-- How badly a body of rules has been breached. -/
inductive Severity where
  | none
  | minor
  /-- «schwer»: an *assessment*. -/
  | serious
  deriving DecidableEq, Repr

def Severity.any : Severity → Bool
  | .none => false
  | _ => true

def Severity.isSerious : Severity → Bool
  | .serious => true
  | _ => false

/-- The facts on which the FINMA decides. Most are *assessments* supplied by
the caller. -/
structure Case where
  /-- Breach of «aufsichtsrechtliche Bestimmungen»: this act, the financial
  market acts and their implementing provisions. -/
  regulatory : Severity := .none
  /-- Breach of «betriebsinternen Vorschriften» (Art. 33a Abs. 1). -/
  internalRules : Severity := .none
  /-- «sonstige Missstände» (Art. 31 Abs. 1). -/
  otherGrievance : Bool := false
  /-- Measures to restore compliance still have to be ordered (Art. 32 Abs. 1). -/
  restorationOutstanding : Bool := false
  /-- «Erscheinen die Rechte der Kundinnen und Kunden gefährdet» (Art. 31 Abs. 2). -/
  clientRightsAtRisk : Bool := false
  /-- An enforceable ruling was not obeyed within the time limit after a
  warning (Art. 32 Abs. 2). -/
  rulingIgnoredAfterWarning : Bool := false
  /-- The person concerned is the responsible person (Art. 33 Abs. 1: «der
  verantwortlichen Person»). -/
  personResponsible : Bool := false
  /-- The serious breach is repeated (Art. 33a Abs. 1). -/
  repetition : Bool := false
  /-- The final ruling has become «rechtskräftig» (Art. 34 Abs. 1). -/
  rulingFinal : Bool := false
  /-- Publication was ordered in the ruling itself (Art. 34 Abs. 2). -/
  publicationOrderedInRuling : Bool := false
  /-- Gain made or loss avoided through the breach (Art. 35 Abs. 1–2). -/
  gainOrAvoidedLoss : CHF := 0
  /-- When the gain was made or the loss avoided (Art. 35 Abs. 4). -/
  gainDate : Date := ⟨2026, 1, 1⟩
  /-- When the FINMA orders the confiscation. -/
  decisionDate : Date := ⟨2026, 1, 1⟩
  /-- A criminal confiscation under Art. 70–72 StGB takes place (Art. 35 Abs. 5). -/
  criminalConfiscation : Bool := false
  /-- There is a matter to clarify (Art. 36 Abs. 1: «einen aufsichtsrechtlich
  relevanten Sachverhalt abzuklären»), or
  ordered measures to implement (Art. 36 Abs. 1). -/
  relevantMatter : Bool := false
  /-- The supervised person «die Voraussetzungen für die Tätigkeit nicht mehr
  erfüllt» (Art. 37 Abs. 1); for instance it no longer offers the
  «Gewähr für eine einwandfreie Geschäftstätigkeit» required by the act that
  governs its licence. -/
  conditionsLapsed : Bool := false

/-- Art. 33a Abs. 1 Bst. a–b: the employees an activity ban may reach. -/
inductive EmployeeRole where
  /-- Bst. a: «den für den Handel mit Finanzinstrumenten verantwortlichen
  Mitarbeiterinnen und Mitarbeitern einer oder eines Beaufsichtigten». -/
  | trader
  /-- Bst. b: «den als Kundenberaterinnen oder Kundenberater tätigen
  Mitarbeiterinnen und Mitarbeitern einer oder eines Beaufsichtigten». -/
  | clientAdviser
  | otherEmployee
  deriving DecidableEq, Repr

/-- Art. 33a Abs. 1: «befristet oder im Falle einer Wiederholung dauernd». -/
inductive BanTerm where
  | limited (years : Nat)
  | permanent
  deriving DecidableEq, Repr

/-- Art. 35 Abs. 1: «eine Beaufsichtigte, ein Beaufsichtigter oder eine
verantwortliche Person in leitender Stellung». -/
inductive ConfiscationTarget where
  | supervised
  | responsibleManager
  | otherPerson
  deriving DecidableEq, Repr

/-- The measures of Art. 31–37. -/
inductive Measure where
  /-- Art. 31 Abs. 1. -/
  | restoreCompliance
  /-- Art. 31 Abs. 2: «Sicherheitsleistungen». -/
  | requireSecurity
  /-- Art. 32 Abs. 1: «Feststellungsverfügung». -/
  | declaratoryRuling
  /-- Art. 32 Abs. 2: «Ersatzvornahme». -/
  | substitutePerformance
  /-- Art. 33: «Berufsverbot» for a number of years. -/
  | professionalBan (years : Nat)
  /-- Art. 33a: «Tätigkeitsverbot». -/
  | activityBan (role : EmployeeRole) (term : BanTerm)
  /-- Art. 34: publication of the ruling. -/
  | publication
  /-- Art. 35: «Einziehung». -/
  | confiscation (target : ConfiscationTarget)
  /-- Art. 36: appointment of an investigating agent. -/
  | investigatingAgent
  /-- Art. 37: «Entzug der Bewilligung, der Anerkennung, der Zulassung oder der
  Registrierung». -/
  | withdrawal
  deriving DecidableEq, Repr

/-- **The legal conditions of Art. 31–37 FINMAG.** `permitted c m`: the
statutory conditions for measure `m` are met in case `c`.

* **Art. 31 Abs. 1** «Verletzt eine Beaufsichtigte oder ein Beaufsichtigter die
  Bestimmungen dieses Gesetzes oder eines Finanzmarktgesetzes oder bestehen
  sonstige Missstände, so sorgt die FINMA für die Wiederherstellung des
  ordnungsgemässen Zustandes.» Reading adopted [FINMAG Art. 31 Abs. 1]: a breach of an implementing
  ordinance counts (it is at least one of the «sonstige Missstände»), and once the lawful
  state is restored there is nothing left to restore; Art. 32 Abs. 1 presupposes
  this.
* **Art. 31 Abs. 2** «Erscheinen die Rechte der Kundinnen und Kunden gefährdet,
  so kann die FINMA die Beaufsichtigten zu Sicherheitsleistungen verpflichten.»
  Reading adopted [FINMAG Art. 31 Abs. 2]: no breach is required.
* **Art. 32 Abs. 1** «Ergibt das Verfahren, dass die oder der Beaufsichtigte
  aufsichtsrechtliche Bestimmungen schwer verletzt hat, und müssen keine
  Massnahmen zur Wiederherstellung des ordnungsgemässen Zustandes mehr
  angeordnet werden, so kann die FINMA eine Feststellungsverfügung erlassen.»
* **Art. 32 Abs. 2** «Wird eine vollstreckbare Verfügung der FINMA nach
  vorgängiger Mahnung innert der angesetzten Frist nicht befolgt, so kann die
  FINMA auf Kosten der säumigen Partei die angeordnete Handlung selber vornehmen
  oder vornehmen lassen.»
* **Art. 33** «Stellt die FINMA eine schwere Verletzung aufsichtsrechtlicher
  Bestimmungen fest, so kann sie der verantwortlichen Person die Tätigkeit in
  leitender Stellung bei einer oder einem von ihr Beaufsichtigten untersagen.»
  «Das Berufsverbot kann für eine Dauer von bis zu fünf Jahren ausgesprochen
  werden.»
* **Art. 33a Abs. 1** «Die FINMA kann folgenden Personen die Tätigkeit im
  Handel mit Finanzinstrumenten oder als Kundenberaterin oder Kundenberater
  befristet oder im Falle einer Wiederholung dauernd verbieten, wenn sie die
  Bestimmungen der Finanzmarktgesetze, die Ausführungsbestimmungen oder die
  betriebsinternen Vorschriften schwer verletzen:»
* **Art. 34** «Liegt eine schwere Verletzung aufsichtsrechtlicher Bestimmungen
  vor, so kann die FINMA ihre Endverfügung nach Eintritt der Rechtskraft unter
  Angabe von Personendaten in elektronischer oder gedruckter Form
  veröffentlichen.» «Die Veröffentlichung ist in der Verfügung selber
  anzuordnen.»
* **Art. 35** «Die FINMA kann den Gewinn einziehen, den eine Beaufsichtigte, ein
  Beaufsichtigter oder eine verantwortliche Person in leitender Stellung durch
  schwere Verletzung aufsichtsrechtlicher Bestimmungen erzielt hat.» Abs. 2
  extends this to a loss avoided. «Das Recht zur Einziehung verjährt nach
  sieben Jahren.» «Die strafrechtliche Einziehung nach den Artikeln 70–72 des
  Strafgesetzbuches geht der Einziehung nach dieser Bestimmung vor.»
  Reading adopted [FINMAG Art. 35 Abs. 4; FINMAG Art. 35 Abs. 5]: the seven years run from the
  day the gain was made (the act does not say), and a criminal confiscation excludes the FINMA's.
* **Art. 36 Abs. 1**: see `Examiner.powers`.
* **Art. 37 Abs. 1** «Die FINMA entzieht einer oder einem Beaufsichtigten die
  Bewilligung, die Anerkennung, die Zulassung oder die Registrierung, wenn die
  oder der Beaufsichtigte die Voraussetzungen für die Tätigkeit nicht mehr
  erfüllt oder aufsichtsrechtliche Bestimmungen schwer verletzt.» -/
def permitted (c : Case) : Measure → Bool
  | .restoreCompliance => (c.regulatory.any || c.otherGrievance) && c.restorationOutstanding
  | .requireSecurity => c.clientRightsAtRisk
  | .declaratoryRuling => c.regulatory.isSerious && !c.restorationOutstanding
  | .substitutePerformance => c.rulingIgnoredAfterWarning
  | .professionalBan years =>
    c.regulatory.isSerious && c.personResponsible && 0 < years && years ≤ 5
  | .activityBan role term =>
    role != .otherEmployee &&
    (c.regulatory.isSerious || c.internalRules.isSerious) &&
    (match term with
     | .limited years => 0 < years
     | .permanent => c.repetition)
  | .publication => c.regulatory.isSerious && c.rulingFinal && c.publicationOrderedInRuling
  | .confiscation target =>
    target != .otherPerson && c.regulatory.isSerious && 0 < c.gainOrAvoidedLoss &&
    !c.criminalConfiscation && decide (c.decisionDate < c.gainDate.addYears 7)
  | .investigatingAgent => c.relevantMatter
  | .withdrawal => c.conditionsLapsed || c.regulatory.isSerious

/-- The measures the FINMA *must* take: Art. 31 Abs. 1 («so sorgt die FINMA»)
and Art. 37 Abs. 1 («Die FINMA entzieht»). All others are introduced by
«kann». -/
def mandatory (c : Case) : Measure → Bool
  | .restoreCompliance => permitted c .restoreCompliance
  | .withdrawal => permitted c .withdrawal
  | _ => false

/-- The measures whose conditions include a serious breach. -/
def Measure.requiresSeriousBreach : Measure → Bool
  | .declaratoryRuling | .professionalBan _ | .activityBan _ _ | .publication
  | .confiscation _ => true
  | _ => false

/-- A mandatory measure is a permitted one. -/
theorem mandatory_permitted (c : Case) (m : Measure) (h : mandatory c m = true) :
    permitted c m = true := by
  cases m <;> simp_all [mandatory]

/-- **Serious breach required.** The declaratory ruling (Art. 32 Abs. 1), the
professional ban (Art. 33), publication (Art. 34) and confiscation (Art. 35)
all require a *serious* breach of supervisory provisions. -/
theorem serious_required (c : Case) (m : Measure)
    (hm : m.requiresSeriousBreach = true) (hn : ∀ r t, m ≠ .activityBan r t)
    (h : permitted c m = true) : c.regulatory = .serious := by
  cases m with
  | activityBan r t => exact absurd rfl (hn r t)
  | _ =>
    simp_all [Measure.requiresSeriousBreach, permitted, Severity.isSerious] <;>
      (cases hr : c.regulatory <;> simp_all)

/-- The activity ban (Art. 33a) also requires a serious breach, but a serious
breach of internal rules alone is enough. -/
theorem activityBan_requires_serious (c : Case) (r : EmployeeRole) (t : BanTerm)
    (h : permitted c (.activityBan r t) = true) :
    c.regulatory = .serious ∨ c.internalRules = .serious := by
  simp only [permitted, Bool.and_eq_true, Bool.or_eq_true] at h
  rcases h with ⟨⟨_, h | h⟩, _⟩
  · left; cases hr : c.regulatory <;> simp_all [Severity.isSerious]
  · right; cases hr : c.internalRules <;> simp_all [Severity.isSerious]

/-- The classification is tight: every measure not listed in
`requiresSeriousBreach` can be taken without any breach at all. -/
theorem others_need_no_breach (m : Measure) (hm : m.requiresSeriousBreach = false) :
    ∃ c : Case, c.regulatory = .none ∧ c.internalRules = .none ∧ permitted c m = true := by
  cases m with
  | restoreCompliance => exact ⟨{ otherGrievance := true, restorationOutstanding := true }, rfl, rfl, rfl⟩
  | requireSecurity => exact ⟨{ clientRightsAtRisk := true }, rfl, rfl, rfl⟩
  | substitutePerformance => exact ⟨{ rulingIgnoredAfterWarning := true }, rfl, rfl, rfl⟩
  | investigatingAgent => exact ⟨{ relevantMatter := true }, rfl, rfl, rfl⟩
  | withdrawal => exact ⟨{ conditionsLapsed := true }, rfl, rfl, rfl⟩
  | _ => simp [Measure.requiresSeriousBreach] at hm

/-- **Finding.** A serious breach of internal rules, with no breach of
supervisory law, supports an activity ban (Art. 33a) but none of the other
sanctions: no professional ban, no publication, no confiscation, no
declaratory ruling, no withdrawal. -/
example :
    let c : Case := { internalRules := .serious, personResponsible := true, rulingFinal := true,
                      publicationOrderedInRuling := true, gainOrAvoidedLoss := 50000 }
    permitted c (.activityBan .trader (.limited 2)) = true ∧
    permitted c (.professionalBan 2) = false ∧ permitted c .publication = false ∧
    permitted c (.confiscation .supervised) = false ∧ permitted c .declaratoryRuling = false ∧
    permitted c .withdrawal = false := by decide

/-- A declaratory ruling and a (mandatory) order to restore compliance never
coincide: Art. 32 Abs. 1 applies only once nothing is left to restore. -/
theorem declaratory_excludes_restoration (c : Case) :
    ¬ (permitted c .declaratoryRuling = true ∧ mandatory c .restoreCompliance = true) := by
  simp only [permitted, mandatory, Bool.and_eq_true, Bool.not_eq_true']
  intro ⟨⟨_, h1⟩, ⟨_, h2⟩⟩
  simp_all

/-- Art. 33 Abs. 2: a professional ban lasts at most five years. -/
theorem professionalBan_at_most_five (c : Case) (n : Nat)
    (h : permitted c (.professionalBan n) = true) : n ≤ 5 := by
  simp only [permitted, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.2

/-- **Finding.** Art. 33 has no permanent ban but a five-year ceiling; Art. 33a
has a permanent ban (on repetition) but no ceiling for the limited one: a
ten-year limited activity ban meets the text, a ten-year professional ban does
not. -/
example :
    let c : Case := { regulatory := .serious, personResponsible := true }
    permitted c (.activityBan .clientAdviser (.limited 10)) = true ∧
    permitted c (.professionalBan 10) = false := by decide

/-- A permanent activity ban requires repetition. -/
theorem permanent_ban_needs_repetition (c : Case) (r : EmployeeRole)
    (h : permitted c (.activityBan r .permanent) = true) : c.repetition = true := by
  simp only [permitted, Bool.and_eq_true] at h
  exact h.2

/-- Publication requires a final ruling that itself ordered the publication. -/
theorem publication_needs_final_ruling (c : Case) (h : permitted c .publication = true) :
    c.rulingFinal = true ∧ c.publicationOrderedInRuling = true := by
  simp only [permitted, Bool.and_eq_true] at h
  exact ⟨h.1.2, h.2⟩

/-- Withdrawal does not require any breach: lapse of a licence condition
suffices, and then it is mandatory (Art. 37 Abs. 1). -/
theorem withdrawal_on_lapse (c : Case) (h : c.conditionsLapsed = true) :
    mandatory c .withdrawal = true := by
  simp [mandatory, permitted, h]

/-- **Finding.** Art. 37 Abs. 1 is worded as a duty («entzieht»): on the text,
every serious breach of supervisory provisions compels withdrawal, whereas the
milder measures of Art. 33–35 for the same breach are discretionary («kann»).
The text leaves proportionality unstated. -/
theorem serious_breach_compels_withdrawal (c : Case) (h : c.regulatory = .serious) :
    mandatory c .withdrawal = true ∧ mandatory c (.professionalBan 1) = false := by
  simp [mandatory, permitted, h, Severity.isSerious]

/-- Art. 35 Abs. 4: confiscation is time-barred seven years after the gain. -/
theorem confiscation_time_barred (c : Case) (t : ConfiscationTarget)
    (h : c.gainDate.addYears 7 ≤ c.decisionDate) : permitted c (.confiscation t) = false := by
  have : ¬ c.decisionDate < c.gainDate.addYears 7 := by
    intro hlt
    exact Nat.lt_irrefl _ (Nat.lt_of_lt_of_le hlt h)
  simp [permitted, this]

/-- Art. 35 Abs. 5: criminal confiscation takes precedence. -/
theorem criminal_confiscation_precedes (c : Case) (t : ConfiscationTarget)
    (h : c.criminalConfiscation = true) : permitted c (.confiscation t) = false := by
  simp [permitted, h]

/-- **Art. 37 Abs. 2–3 FINMAG.** «Mit dem Entzug verliert die oder der
Beaufsichtigte das Recht, die Tätigkeit auszuüben.» «Diese Folgen gelten analog,
wenn eine Beaufsichtigte oder ein Beaufsichtigter tätig ist, ohne über eine
Bewilligung, eine Anerkennung, eine Zulassung oder eine Registrierung zu
verfügen.» Whether the person may carry on the activity. -/
def mayCarryOn (holds withdrawn : Bool) : Bool := holds && !withdrawn

theorem withdrawn_may_not_carry_on (holds : Bool) : mayCarryOn holds true = false := by
  simp [mayCarryOn]

theorem unauthorised_like_withdrawn (w : Bool) : mayCarryOn false w = mayCarryOn true true := by
  simp [mayCarryOn]

/-! ## Worked cases (invented parties) -/

/-- Securities Firm A seriously breached supervisory law, gained 2 000 000
francs on 1 March 2020, and the FINMA decides on 1 March 2027 (exactly seven
years later): confiscation is time-barred; a day earlier it is not. -/
example :
    let c : Case := { regulatory := .serious, gainOrAvoidedLoss := 2000000,
                      gainDate := ⟨2020, 3, 1⟩, decisionDate := ⟨2027, 3, 1⟩ }
    permitted c (.confiscation .supervised) = false ∧
    permitted { c with decisionDate := ⟨2027, 2, 28⟩ } (.confiscation .supervised) = true ∧
    permitted c (.confiscation .otherPerson) = false := by decide

/-- Bank B has a minor breach that is not yet cured: the FINMA must order
restoration; no sanction requiring seriousness is available. -/
example :
    let c : Case := { regulatory := .minor, restorationOutstanding := true }
    mandatory c .restoreCompliance = true ∧ permitted c .declaratoryRuling = false ∧
    permitted c .withdrawal = false := by decide

/-! ## Gewähr (Art. 43e, 43i) -/

/-- **Art. 43e Abs. 1 FINMAG.** «Die Aufsichtsorganisation und die mit der
Geschäftsführung betrauten Personen müssen Gewähr für eine einwandfreie
Geschäftstätigkeit bieten.» `organisation` and `managers` are *assessments*. -/
def organisationMeetsGewaehr (organisation : Bool) (managers : List Bool) : Bool :=
  organisation && managers.all id

/-- **Art. 43i Abs. 2 FINMAG.** «Die FINMA kann Personen, welche die Gewähr für
eine einwandfreie Geschäftstätigkeit nicht mehr erfüllen, abberufen.» -/
def mayRemove (gewaehr : Bool) : Bool := !gewaehr

/-- One manager without Gewähr suffices for the organisation to fail Art. 43e
Abs. 1, and that manager may be removed. -/
theorem one_bad_manager (ms : List Bool) :
    organisationMeetsGewaehr true (false :: ms) = false ∧ mayRemove false = true := by
  simp [organisationMeetsGewaehr, mayRemove]

/-- Every provision formalized in this module is in force in the generated
structure of FINMAG. -/
theorem supervision_provisions_in_force :
    Gen.FINMAG.act.allInForce
      [("1", "1"), ("1", "1/a"), ("1", "1/b"), ("1", "1/c"), ("1", "1/d"), ("1", "1/e"),
       ("1", "1/f"), ("1", "1/g"), ("1", "1/h"), ("1", "1/i"), ("3", "a"), ("3", "b"),
       ("24", "1"), ("24", "1/a"), ("24", "5"), ("24a", "1"), ("24a", "3"), ("25", "1"),
       ("29", "1"), ("29", "2"), ("31", "1"), ("31", "2"), ("32", "1"), ("32", "2"),
       ("33", "1"), ("33", "2"), ("33a", "1"), ("33a", "1/a"), ("33a", "1/b"),
       ("34", "1"), ("34", "2"), ("35", "1"), ("35", "2"), ("35", "4"), ("35", "5"),
       ("36", "1"), ("36", "2"), ("36", "3"), ("36", "4"), ("37", "1"), ("37", "2"),
       ("37", "3"), ("43e", "1"), ("43i", "2")] = true := by
  decide +kernel

end SwissLaw.FINMAG
