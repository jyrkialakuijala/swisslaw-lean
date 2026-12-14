import SwissLaw.Money
import SwissLaw.Gen.GwG
import SwissLaw.Gen.GwV_FINMA
import SwissLaw.Gen.Upcoming2027.GwV_FINMA

/-!
# Sorgfaltspflichten — Art. 3, 4, 6, 7 und 7a GwG mit der GwV-FINMA

Sources:
* Bundesgesetz über die Bekämpfung der Geldwäscherei und der
  Terrorismusfinanzierung (Geldwäschereigesetz, GwG) vom 10. Oktober 1997,
  SR 955.0, version of 1 October 2026.
* Verordnung der Eidgenössischen Finanzmarktaufsicht über die Bekämpfung von
  Geldwäscherei und Terrorismusfinanzierung im Finanzsektor
  (Geldwäschereiverordnung-FINMA, GwV-FINMA) vom 3. Juni 2015, SR 955.033.0,
  version of 1 January 2023.

When a financial intermediary must identify the contracting party, whose
declaration on the beneficial owner it must obtain, when it must clarify the
background of a transaction, and how long it must keep its records.

The GwG leaves the cash thresholds («erheblichen Wert») to the supervisors
(Art. 3 Abs. 5 GwG); the figures below are those FINMA set in the GwV-FINMA.
Whether a transaction is «ungewöhnlich», whether there are «Verdachtsmomente»
or «Zweifel», and whether linked transactions «miteinander verbunden
erscheinen» are assessments the caller supplies; amounts are the sum of the
transactions the caller regards as linked.
-/

namespace SwissLaw.GwG

/-! ## Identification of the contracting party (Art. 3 GwG, Art. 51–52 GwV-FINMA) -/

/-- The kinds of business the identification rules distinguish. -/
inductive Business where
  /-- **Art. 3 Abs. 1 GwG.** «Der Finanzintermediär muss bei der Aufnahme von
  Geschäftsbeziehungen die Vertragspartei aufgrund eines beweiskräftigen
  Dokumentes identifizieren.» Art. 2 Bst. d GwV-FINMA: «dauernde
  Geschäftsbeziehung: Kundenbeziehung, die bei einem schweizerischen
  Finanzintermediär gebucht oder überwiegend von der Schweiz aus betreut wird
  und die sich nicht in der Vornahme einmaliger unterstellungspflichtiger
  Tätigkeiten erschöpft». -/
  | permanent
  /-- Kassageschäft, money exchange (Art. 51 Abs. 1 Bst. a GwV-FINMA). -/
  | moneyExchange (amount : CHF)
  /-- Any other Kassageschäft (Art. 51 Abs. 1 Bst. b GwV-FINMA). -/
  | otherCash (amount : CHF)
  /-- A transaction in a virtual currency outside a permanent relationship
  (Art. 51a Abs. 1 GwV-FINMA). -/
  | virtualCurrency (amount : CHF)
  /-- Geld- und Wertübertragung from Switzerland abroad (Art. 52 Abs. 1). -/
  | transferAbroad (amount : CHF)
  /-- Geld- und Wertübertragung from abroad into Switzerland: the recipient is
  identified (Art. 52 Abs. 2). -/
  | transferInbound (amount : CHF)
  deriving DecidableEq, Repr

/-- The amount of a one-off transaction (zero for a permanent relationship). -/
def Business.amount : Business → CHF
  | .permanent => 0
  | .moneyExchange a | .otherCash a | .virtualCurrency a | .transferAbroad a
  | .transferInbound a => a

/-- **Art. 51 Abs. 1 GwV-FINMA.** «Der Finanzintermediär muss die
Vertragspartei identifizieren, wenn eine oder mehrere Transaktionen, die
miteinander verbunden erscheinen, folgenden Betrag erreichen oder übersteigen:
a. 5000 Franken bei Geldwechselgeschäften; b. 15 000 Franken bei allen anderen
Kassageschäften.» -/
def moneyExchangeThreshold : CHF := 5000

/-- See `moneyExchangeThreshold`. -/
def cashThreshold : CHF := 15000

/-- **Art. 51a Abs. 1 GwV-FINMA.** «… wenn eine Transaktion mit einer
virtuellen Währung oder mehrere solche Transaktionen, die miteinander verbunden
erscheinen, den Betrag von 1000 Franken erreichen oder übersteigen …» -/
def virtualCurrencyThreshold : CHF := 1000

/-- **Art. 52 Abs. 2 GwV-FINMA.** «Bei Geld- und Wertübertragungen vom Ausland
in die Schweiz ist die Zahlungsempfängerin oder der Zahlungsempfänger zu
identifizieren, wenn eine oder mehrere Transaktionen, die miteinander verbunden
erscheinen, den Betrag von 1000 Franken übersteigen.» -/
def inboundTransferThreshold : CHF := 1000

/-- Whether the amount of a one-off transaction reaches the level at which
identification is required, ignoring suspicion and earlier identification.

* Art. 51 and 51a: «erreichen oder übersteigen» (`≤`).
* Art. 52 Abs. 1: «Bei Geld- und Wertübertragungen von der Schweiz ins Ausland
  ist die Vertragspartei in jedem Fall zu identifizieren.»
* Art. 52 Abs. 2: «übersteigen» (`<`). -/
def Business.reachesThreshold : Business → Bool
  | .permanent => true
  | .moneyExchange a => decide (moneyExchangeThreshold ≤ a)
  | .otherCash a => decide (cashThreshold ≤ a)
  | .virtualCurrency a => decide (virtualCurrencyThreshold ≤ a)
  | .transferAbroad _ => true
  | .transferInbound a => decide (inboundTransferThreshold < a)

/-- What the caller knows about the party and the transaction. -/
structure Circumstances where
  /-- *Assessment*: «Verdachtsmomente für mögliche Geldwäscherei oder
  Terrorismusfinanzierung». -/
  suspicion : Bool := false
  /-- The party was identified at an earlier transaction and the intermediary
  «sich versichert hat, dass die Vertragspartei diejenige Person ist, die
  bereits bei der ersten Transaktion identifiziert wurde» (Art. 51 Abs. 2,
  Art. 51a Abs. 2 GwV-FINMA). -/
  alreadyIdentified : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 3 GwG with Art. 51–52 GwV-FINMA**: must the contracting party (for
inbound transfers, the recipient) be identified?

* Art. 3 Abs. 2 GwG: «Bei Kassageschäften mit einer nicht bereits
  identifizierten Vertragspartei besteht die Pflicht zur Identifizierung nur,
  wenn eine oder mehrere Transaktionen, die miteinander verbunden erscheinen,
  einen erheblichen Wert erreichen.»
* Art. 3 Abs. 4 GwG: «Liegen in Fällen nach den Absätzen 2 und 3
  Verdachtsmomente für mögliche Geldwäscherei oder Terrorismusfinanzierung vor,
  so ist die Identifizierung auch dann vorzunehmen, wenn die massgeblichen
  Beträge nicht erreicht werden.» Likewise Art. 51 Abs. 3, Art. 51a Abs. 3 and
  Art. 52 Abs. 2 Satz 2 GwV-FINMA.

Reading adopted [GwV-FINMA Art. 51 Abs. 2; GwV-FINMA Art. 51a Abs. 2]: earlier identification (Art. 51 Abs. 2 and 51a Abs. 2,
«kann … verzichten») is a waiver open only for cash and virtual-currency
business, and only without suspicion: Abs. 3 says «in jedem Fall». A permanent
relationship always requires identification; for it the waiver is not
modelled. -/
def mustIdentify (b : Business) (c : Circumstances) : Bool :=
  match b with
  | .moneyExchange _ | .otherCash _ | .virtualCurrency _ =>
    c.suspicion || (!c.alreadyIdentified && b.reachesThreshold)
  | _ => c.suspicion || b.reachesThreshold

/-! ### Consequences -/

/-- A permanent relationship always requires identification. -/
theorem permanent_identify (c : Circumstances) : mustIdentify .permanent c = true := by
  simp [mustIdentify, Business.reachesThreshold]

/-- Suspicion always requires identification, whatever the amount. -/
theorem suspicion_identify (b : Business) (c : Circumstances) (h : c.suspicion = true) :
    mustIdentify b c = true := by
  cases b <;> simp [mustIdentify, h]

/-- A transfer abroad always requires identification, even of one franc. -/
theorem transferAbroad_identify (a : CHF) (c : Circumstances) :
    mustIdentify (.transferAbroad a) c = true := by
  simp [mustIdentify, Business.reachesThreshold]

/-- The cash rule, exactly: without suspicion and for a party not yet
identified, identification is required from 15 000 francs on. -/
theorem otherCash_iff (a : CHF) :
    mustIdentify (.otherCash a) {} = true ↔ 15000 ≤ a := by
  simp [mustIdentify, Business.reachesThreshold]
  rfl

/-- Money exchange: from 5000 francs on. -/
theorem moneyExchange_iff (a : CHF) :
    mustIdentify (.moneyExchange a) {} = true ↔ 5000 ≤ a := by
  simp [mustIdentify, Business.reachesThreshold]
  rfl

/-- Raising the amount never removes the duty to identify. -/
theorem mustIdentify_mono (c : Circumstances) (a a' : CHF) (h : a ≤ a') :
    (mustIdentify (.moneyExchange a) c = true → mustIdentify (.moneyExchange a') c = true) ∧
    (mustIdentify (.otherCash a) c = true → mustIdentify (.otherCash a') c = true) ∧
    (mustIdentify (.virtualCurrency a) c = true → mustIdentify (.virtualCurrency a') c = true) ∧
    (mustIdentify (.transferInbound a) c = true → mustIdentify (.transferInbound a') c = true) := by
  rcases c with ⟨s, i⟩
  cases s <;> cases i <;>
    simp only [mustIdentify, Business.reachesThreshold, Bool.false_or, Bool.true_or, Bool.not_true,
      Bool.not_false, Bool.false_and, Bool.true_and, decide_eq_true_eq] <;>
    refine ⟨?_, ?_, ?_, ?_⟩ <;> intro h1 <;> first | rfl | omega

/-- The thresholds in order: virtual currency and inbound transfers (1000),
money exchange (5000), other cash business (15 000). -/
theorem thresholds_ordered :
    virtualCurrencyThreshold = inboundTransferThreshold ∧
    inboundTransferThreshold < moneyExchangeThreshold ∧
    moneyExchangeThreshold < cashThreshold := by decide

/-- **Finding.** At exactly 1000 francs, a virtual-currency purchase requires
identification («erreichen oder übersteigen», Art. 51a Abs. 1), but the
recipient of an inbound transfer of the same amount need not be identified
(«übersteigen», Art. 52 Abs. 2). -/
theorem thousand_francs_boundary :
    mustIdentify (.virtualCurrency 1000) {} = true ∧
    mustIdentify (.transferInbound 1000) {} = false := by decide

/-! ## Beneficial owner (Art. 4 GwG, Art. 2 Bst. f and 56–63 GwV-FINMA) -/

/-- A natural person's stake in an operating company, in basis points of all
votes and of all capital, counted «direkt oder indirekt, allein oder in
gemeinsamer Absprache mit Dritten»: the caller aggregates. -/
structure Stake where
  name : String
  votes : BasisPoints
  capital : BasisPoints
  deriving DecidableEq, Repr

/-- **Art. 2 Bst. f GwV-FINMA.** «Kontrollinhaberin oder -inhaber: natürliche
Personen, die über Stimmen oder Kapital mit mindestens 25 Prozent direkt oder
indirekt, allein oder in gemeinsamer Absprache mit Dritten oder auf andere
Weise die Kontrolle über eine operativ tätige juristische Person oder
Personengesellschaft ausüben …»; Art. 56 Abs. 1: «mindestens 25 Prozent der
Stimm- oder Kapitalbeteiligung». -/
def Stake.qualifies (s : Stake) : Bool :=
  decide (pct 25 ≤ s.votes) || decide (pct 25 ≤ s.capital)

/-- **Art. 56 Abs. 1–3 GwV-FINMA**: whom the declaration on the controlling
persons must name.

* Abs. 1: those holding at least 25 % of votes or capital;
* Abs. 2: «Wird die Gesellschaft nicht von den Personen nach Absatz 1
  kontrolliert, so muss der Finanzintermediär von der Vertragspartei eine
  schriftliche Erklärung darüber einholen, wer die Gesellschaft auf andere
  Weise als Kontrollinhaberin oder als Kontrollinhaber kontrolliert.»
* Abs. 3: «Lassen sich keine Kontrollinhaberinnen oder Kontrollinhaber nach den
  Absätzen 1 und 2 feststellen, so muss der Finanzintermediär … ersatzweise
  eine schriftliche Erklärung darüber einholen, wer die geschäftsführende Person
  ist.»

Reading adopted [GwV-FINMA Art. 56 Abs. 2]: Abs. 2 applies when nobody reaches 25 %. The text also
allows a reading in which a 25 % holder who in fact does not control the
company is passed over for the person who does; that judgment would be an
input and is not modelled. `otherControl` lists those controlling «auf andere
Weise» (*assessment*), `manager` the managing person. -/
def controllingPersons (stakes : List Stake) (otherControl : List String) (manager : String) :
    List String :=
  match (stakes.filter Stake.qualifies).map Stake.name with
  | [] => if otherControl.isEmpty then [manager] else otherControl
  | q => q

/-- The cascade of Art. 56 always yields somebody. -/
theorem controllingPersons_nonempty (st : List Stake) (o : List String) (m : String) :
    controllingPersons st o m ≠ [] := by
  unfold controllingPersons
  split
  · split <;> simp_all
  · assumption

/-- Holding more never loses the status of a 25 % holder. -/
theorem qualifies_mono (s : Stake) (v c : BasisPoints) (hv : s.votes ≤ v) (hc : s.capital ≤ c)
    (h : s.qualifies = true) : ({ s with votes := v, capital := c } : Stake).qualifies = true := by
  unfold Stake.qualifies pct at *
  simp only [Bool.or_eq_true, decide_eq_true_eq] at *
  omega

-- Exactly 25 % suffices; 24,99 % does not.
#guard (Stake.mk "Person P" 2500 0).qualifies
#guard !(Stake.mk "Person P" 2499 2499).qualifies

private theorem count_capital (l : List Stake) :
    2500 * (l.filter (fun s => decide (2500 ≤ s.capital))).length ≤ (l.map Stake.capital).sum := by
  induction l with
  | nil => simp
  | cons s t ih =>
    by_cases hc : 2500 ≤ s.capital <;> simp [hc] <;> omega

private theorem count_votes (l : List Stake) :
    2500 * (l.filter (fun s => decide (2500 ≤ s.votes))).length ≤ (l.map Stake.votes).sum := by
  induction l with
  | nil => simp
  | cons s t ih =>
    by_cases hc : 2500 ≤ s.votes <;> simp [hc] <;> omega

private theorem count_or (l : List Stake) :
    (l.filter Stake.qualifies).length ≤
      (l.filter (fun s => decide (2500 ≤ s.votes))).length +
      (l.filter (fun s => decide (2500 ≤ s.capital))).length := by
  induction l with
  | nil => simp
  | cons s t ih =>
    by_cases hv : 2500 ≤ s.votes <;> by_cases hc : 2500 ≤ s.capital <;>
      simp [Stake.qualifies, pct, hv, hc] <;> omega

/-- **Finding.** Because the threshold applies to votes *or* capital, as many
as eight persons can be 25 % holders of one company: four by votes and four
others by capital (where voting and capital rights diverge, as with voting
shares). The bound is sharp, see the example below. -/
theorem at_most_eight_holders (l : List Stake) (hv : (l.map Stake.votes).sum ≤ 10000)
    (hc : (l.map Stake.capital).sum ≤ 10000) : (l.filter Stake.qualifies).length ≤ 8 := by
  have := count_or l
  have := count_votes l
  have := count_capital l
  omega

/-- Company B: four voting-share holders with 25 % of the votes and 1 % of the
capital each, four others with 24 % of the capital and no votes. -/
def companyB : List Stake :=
  [⟨"Person A1", 2500, 100⟩, ⟨"Person A2", 2500, 100⟩, ⟨"Person A3", 2500, 100⟩,
   ⟨"Person A4", 2500, 100⟩, ⟨"Person B1", 0, 2400⟩, ⟨"Person B2", 0, 2400⟩,
   ⟨"Person B3", 0, 2400⟩, ⟨"Person B4", 0, 2400⟩]

/-- In company B as given nobody reaches 25 % of the capital, so only four
qualify; with the capital stakes at 25 % and the voting holders' capital
nil, all eight do. -/
example : (companyB.filter Stake.qualifies).length = 4 := by decide +kernel
example : ((companyB.map fun s => if s.votes = 0 then { s with capital := 2500 }
    else { s with capital := 0 }).filter Stake.qualifies).length = 8 := by decide +kernel

/-- Company C has no holder of 25 % and nobody controls it otherwise: the
managing person is named. -/
example : controllingPersons [⟨"Person P", 2000, 2000⟩, ⟨"Person Q", 1000, 1000⟩] []
    "Manager M" = ["Manager M"] := by decide +kernel

/-- The contracting party, as Art. 4 GwG and Art. 56–63 GwV-FINMA distinguish
it. -/
inductive Party where
  | naturalPerson
  /-- An operating legal person or partnership; `listed`: listed on a stock
  exchange, or a subsidiary majority-controlled by a listed company. -/
  | operatingCompany (listed : Bool)
  /-- A Sitzgesellschaft (Art. 2 Bst. a, Art. 63 GwV-FINMA). -/
  | domiciliaryCompany (listed : Bool)
  /-- Art. 58 Bst. b–e: authorities, supervised intermediaries, tax-exempt
  pension schemes, foreign supervised intermediaries. -/
  | exemptEntity
  /-- Art. 58 Bst. f: «einfache Gesellschaften». -/
  | simplePartnership
  deriving DecidableEq, Repr

/-- **Art. 56 Abs. 1 and 58 GwV-FINMA**: must the intermediary obtain a
declaration on the controlling persons? Only for unlisted operating companies,
and only for permanent relationships, transfers abroad and cash business above
15 000 francs (Abs. 4 and 5).

Art. 56 Abs. 5: «Bei Kassageschäften gelten die Absätze 1–3, wenn eine oder
mehrere Transaktionen, die miteinander verbunden erscheinen, den Betrag von
15 000 Franken übersteigen.» -/
def needsControllerDeclaration (p : Party) (b : Business) : Bool :=
  let applies := match b with
    | .permanent | .transferAbroad _ => true
    | .moneyExchange a | .otherCash a => decide (15000 < a)
    | _ => false
  applies && p == .operatingCompany false

/-- What the intermediary knows about who owns the assets. -/
structure OwnerFacts where
  /-- *Assessment* (Art. 4 Abs. 2 Bst. a GwG): «die Vertragspartei nicht mit
  der wirtschaftlich berechtigten Person identisch ist oder daran Zweifel
  bestehen». -/
  notIdenticalOrDoubt : Bool := false
  /-- Art. 59 Abs. 2 GwV-FINMA: for an operating company, «wenn bekannt ist
  oder konkrete Anhaltspunkte dafür bestehen, dass die operativ tätige
  juristische Person oder Personengesellschaft die Vermögenswerte für eine
  Drittperson hält». -/
  holdsForThirdParty : Bool := false
  /-- *Assessment*: «Verdachtsmomente» (Art. 59 Abs. 3, 61 Abs. 2 Bst. b). -/
  suspicion : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 4 Abs. 2 GwG with Art. 59, 61, 62 and 63 GwV-FINMA**: must the
intermediary obtain a declaration on the beneficial owner of the assets?

* Art. 4 Abs. 2 GwG: «Der Finanzintermediär muss von der Vertragspartei eine
  schriftliche oder eine in anderer Form durch Text nachweisbare Erklärung
  darüber einholen, wer die wirtschaftlich berechtigte natürliche Person ist,
  wenn: a. die Vertragspartei nicht mit der wirtschaftlich berechtigten Person
  identisch ist oder daran Zweifel bestehen; b. die Vertragspartei eine
  Sitzgesellschaft oder eine operativ tätige juristische Person ist; oder c. ein
  Kassageschäft von erheblichem Wert nach Artikel 3 Absatz 2 getätigt wird.»
* Art. 61 Abs. 1 GwV-FINMA (cash): «… den Betrag von 15 000 Franken erreichen
  oder übersteigen.»
* Art. 62 GwV-FINMA: transfers abroad «auf jeden Fall».
* Art. 63 Abs. 4: «Börsenkotierte Sitzgesellschaften und von solchen
  Gesellschaften mehrheitlich kontrollierte Tochtergesellschaften haben keine
  Erklärung über die wirtschaftlich berechtigte Person abzugeben.»

Reading adopted [GwG Art. 4 Abs. 2 Bst. b]: for operating companies Bst. b of Art. 4 Abs. 2 GwG is met by
the declaration on the controlling persons, who «als wirtschaftlich Berechtigte
an diesen von ihnen kontrollierten operativ tätigen Unternehmen gelten» (Art. 2
Bst. f GwV-FINMA); a separate declaration on the assets is due only under
Art. 59 Abs. 2 and 3. -/
def needsOwnerDeclaration (p : Party) (b : Business) (f : OwnerFacts) : Bool :=
  let byBusiness := match b with
    | .transferAbroad _ => true
    | .moneyExchange a | .otherCash a => decide (15000 ≤ a)
    | _ => false
  let byParty := match p with
    | .domiciliaryCompany listed => !listed
    | .operatingCompany _ => f.holdsForThirdParty
    | _ => f.notIdenticalOrDoubt
  f.suspicion || byBusiness || byParty

/-- An unlisted domiciliary company must always declare its beneficial owner. -/
theorem domiciliary_declares (b : Business) (f : OwnerFacts) :
    needsOwnerDeclaration (.domiciliaryCompany false) b f = true := by
  simp [needsOwnerDeclaration]

/-- Suspicion always calls for a declaration. -/
theorem suspicion_declares (p : Party) (b : Business) (f : OwnerFacts) (h : f.suspicion = true) :
    needsOwnerDeclaration p b f = true := by
  simp [needsOwnerDeclaration, h]

/-- **Finding.** At exactly 15 000 francs of cash business with an unlisted
operating company, the party must be identified (Art. 51 Abs. 1 Bst. b,
«erreichen oder übersteigen») and must declare the beneficial owner of the
assets (Art. 61 Abs. 1, «erreichen oder übersteigen»), but need not declare its
controlling persons (Art. 56 Abs. 5, «übersteigen»). One franc more and all
three apply. -/
theorem cash_15000_gap :
    mustIdentify (.otherCash 15000) {} = true ∧
    needsOwnerDeclaration (.operatingCompany false) (.otherCash 15000) {} = true ∧
    needsControllerDeclaration (.operatingCompany false) (.otherCash 15000) = false ∧
    needsControllerDeclaration (.operatingCompany false) (.otherCash 15001) = true := by decide

/-- A permanent relationship with Company D, an unlisted operating company
that holds its assets for itself: controllers yes, owner of assets no. -/
example : needsControllerDeclaration (.operatingCompany false) .permanent = true ∧
    needsOwnerDeclaration (.operatingCompany false) .permanent {} = false := by decide

/-! ## Special clarification duties (Art. 6 GwG, Art. 13–14 and 73 GwV-FINMA) -/

/-- Politically exposed persons (Art. 6 Abs. 3–4 GwG, Art. 13 Abs. 3–4
GwV-FINMA), including persons close to them. -/
inductive Pep where
  | none
  /-- «ausländischen politisch exponierten Personen» (Art. 6 Abs. 3). -/
  | foreign
  /-- «inländischen politisch exponierten Personen und politisch exponierten
  Personen bei internationalen Organisationen» (Art. 6 Abs. 4), and those in
  international sports federations (Art. 13 Abs. 4 Bst. d GwV-FINMA). -/
  | domesticOrInternational
  deriving DecidableEq, Repr

/-- What the caller has found about a relationship or transaction. All Boolean
fields are *assessments*. -/
structure Profile where
  pep : Pep := .none
  /-- One or more further risk criteria of the intermediary's own list
  (Art. 13 Abs. 2 GwV-FINMA). -/
  otherRiskCriteria : Bool := false
  /-- Higher risk on the intermediary's own criteria. -/
  assessedHigherRisk : Bool := false
  /-- Art. 14 Abs. 3 Bst. a GwV-FINMA: assets brought in physically at the
  start of the relationship, in CHF. -/
  physicalAssetsAtStart : CHF := 0
  /-- Art. 73 Abs. 2 GwV-FINMA: amount of a money or value transfer, if any. -/
  transferAmount : Option CHF := none
  /-- Art. 6 Abs. 2 Bst. a GwG. -/
  unusual : Bool := false
  /-- «es sei denn, ihre Rechtmässigkeit ist erkennbar». -/
  legitimacyEvident : Bool := false
  /-- Art. 6 Abs. 2 Bst. b GwG. -/
  indicationsOfCrime : Bool := false
  /-- Art. 6 Abs. 2 Bst. d GwG: match with data forwarded under Art. 22a. -/
  listMatch : Bool := false
  deriving DecidableEq, Repr

/-- **Higher risk** (Art. 6 Abs. 2 Bst. c, Abs. 3–4 GwG).

* Abs. 3: «Geschäftsbeziehungen zu ausländischen politisch exponierten Personen
  sowie zu ihnen nahestehenden Personen im Sinne von Artikel 2a Absatz 2 gelten
  in jedem Fall als Geschäftsbeziehung mit erhöhtem Risiko.»
* Abs. 4: domestic and international-organisation PEPs «gelten im Zusammenhang
  mit einem oder mehreren weiteren Risikokriterien als Geschäftsbeziehungen mit
  erhöhtem Risiko».
* Art. 14 Abs. 3 Bst. a GwV-FINMA: «Transaktionen, bei denen am Anfang der
  Geschäftsbeziehung auf einmal oder gestaffelt Vermögenswerte im Gegenwert von
  mehr als 100 000 Franken physisch eingebracht werden».
* Art. 73 Abs. 2 GwV-FINMA: money transfers that «den Betrag von 5000 Franken
  erreichen oder übersteigen». -/
def Profile.higherRisk (p : Profile) : Bool :=
  p.assessedHigherRisk || p.pep == .foreign ||
  (p.pep == .domesticOrInternational && p.otherRiskCriteria) ||
  decide (100000 < p.physicalAssetsAtStart) ||
  (match p.transferAmount with | some a => decide (5000 ≤ a) | none => false)

/-- **Art. 6 Abs. 2 GwG.** «Der Finanzintermediär muss die Hintergründe und den
Zweck einer Transaktion oder einer Geschäftsbeziehung abklären, wenn: a. die
Transaktion oder die Geschäftsbeziehung ungewöhnlich erscheinen, es sei denn,
ihre Rechtmässigkeit ist erkennbar; b. Anhaltspunkte vorliegen, dass
Vermögenswerte aus einem Verbrechen … herrühren …; c. die Transaktion oder die
Geschäftsbeziehung mit einem erhöhten Risiko behaftet ist; d. die Daten …
übereinstimmen …» -/
def mustClarify (p : Profile) : Bool :=
  (p.unusual && !p.legitimacyEvident) || p.indicationsOfCrime || p.higherRisk || p.listMatch

/-- A foreign PEP always calls for clarification. -/
theorem foreignPep_clarify (p : Profile) (h : p.pep = .foreign) : mustClarify p = true := by
  simp [mustClarify, Profile.higherRisk, h]

/-- A domestic PEP alone, with nothing else, does not. -/
example : mustClarify { pep := .domesticOrInternational } = false := by decide
example : mustClarify { pep := .domesticOrInternational, otherRiskCriteria := true } = true := by
  decide

/-- An unusual transaction whose legitimacy is evident needs no clarification
on that ground alone. -/
example : mustClarify { unusual := true, legitimacyEvident := true } = false := by decide

/-- Higher risk is monotone in the physical assets brought in. -/
theorem higherRisk_mono_physical (p : Profile) (x : CHF) (h : p.higherRisk = true) :
    ({ p with physicalAssetsAtStart := p.physicalAssetsAtStart + x } : Profile).higherRisk = true := by
  have key : ∀ (a d : Bool) (x y : Nat), ((a || decide (100000 < x)) || d) = true →
      ((a || decide (100000 < x + y)) || d) = true := by
    intro a d x y; cases a <;> cases d <;> simp <;> omega
  simp only [Profile.higherRisk] at *
  exact key _ _ _ _ h

/-- **Finding.** Two "in any case" thresholds point the other way at their
boundary: a money transfer of exactly 5000 francs is a higher-risk
transaction («erreichen oder übersteigen», Art. 73 Abs. 2), but exactly 100 000
francs brought in physically is not («mehr als», Art. 14 Abs. 3 Bst. a). -/
example : mustClarify { transferAmount := some 5000 } = true ∧
    mustClarify { physicalAssetsAtStart := 100000 } = false := by decide

/-! ## Records (Art. 7 GwG) and assets of small value (Art. 7a GwG) -/

/-- **Art. 7 Abs. 3 GwG.** «Nach Beendigung der Geschäftsbeziehung oder nach
Abschluss der Transaktion bewahrt er die Belege mindestens während zehn Jahren
auf.» The earliest date on which the records may be destroyed. -/
def retentionEnd (ended : Date) : Date := ended.addYears 10

/-- The records may be destroyed on `today`. -/
def mayDestroy (ended today : Date) : Bool := decide (retentionEnd ended ≤ today)

/-- Waiting longer never revives the duty to keep the records. -/
theorem mayDestroy_mono (e t t' : Date) (h : t ≤ t') (hd : mayDestroy e t = true) :
    mayDestroy e t' = true := by
  simp only [mayDestroy, decide_eq_true_eq] at *
  exact Nat.le_trans hd h

/-- A relationship with Client X ended on 31 March 2026: the records must be
kept until 31 March 2036. -/
example : retentionEnd ⟨2026, 3, 31⟩ = ⟨2036, 3, 31⟩ := by decide
example : mayDestroy ⟨2026, 3, 31⟩ ⟨2036, 3, 30⟩ = false := by decide

/-- **Art. 7a GwG.** «Der Finanzintermediär kann auf die Einhaltung der
Sorgfaltspflichten (Art. 3–7) verzichten, wenn die Geschäftsbeziehung nur
Vermögenswerte von geringem Wert betrifft und keine Verdachtsmomente für
mögliche Geldwäscherei oder Terrorismusfinanzierung vorliegen.» Whether the
value is small is an *assessment*. -/
def mayWaiveDiligence (smallValue suspicion : Bool) : Bool := smallValue && !suspicion

/-- Suspicion excludes the waiver of Art. 7a, as it overrides every threshold
of Art. 3. -/
theorem suspicion_no_waiver (s : Bool) : mayWaiveDiligence s true = false := by
  simp [mayWaiveDiligence]

/-- Every provision of the GwG cited in this module is in force. -/
theorem dueDiligence_provisions_in_force :
    Gen.GwG.act.allInForce
      [("3", "1"), ("3", "2"), ("3", "4"), ("3", "5"), ("4", "1"), ("4", "2/a"), ("4", "2/b"),
       ("4", "2/c"), ("6", "2/a"), ("6", "2/b"), ("6", "2/c"), ("6", "2/d"), ("6", "3"), ("6", "4"),
       ("7", "3"), ("7a", "")] = true := by decide +kernel

/-- Every provision of the GwV-FINMA cited in this module is in force. -/
theorem dueDiligence_finma_provisions_in_force :
    Gen.GwV_FINMA.act.allInForce
      [("2", "a"), ("2", "d"), ("2", "f"), ("13", "2"), ("13", "3/a"), ("13", "4"), ("13", "4/d"),
       ("14", "3/a"), ("51", "1/a"), ("51", "1/b"), ("51", "2"), ("51", "3"), ("51a", "1"),
       ("51a", "2"), ("51a", "3"), ("52", "1"), ("52", "2"), ("56", "1"), ("56", "2"), ("56", "3"),
       ("56", "4"), ("56", "5"), ("58", "a"), ("58", "b"), ("58", "f"), ("59", "2"), ("59", "3"),
       ("61", "1"), ("61", "2/b"), ("62", ""), ("63", "4"), ("73", "2")] = true := by
  decide +kernel

/-! ## From 1 January 2027: doubts about control (Art. 56 Abs. 2 GwV-FINMA)

**Art. 56 Abs. 2 GwV-FINMA (version of 1 January 2027).** «Wird die
Gesellschaft nicht von den Personen nach Absatz 1 kontrolliert oder bestehen
Zweifel daran, so muss der Finanzintermediär von der Vertragspartei eine
schriftliche Erklärung darüber einholen, wer die Gesellschaft auf andere Weise
als Kontrollinhaberin oder als Kontrollinhaber kontrolliert.»

The added words make the second step apply even when 25 % holders exist, as
soon as there are doubts that they control the company. `doubts` is that
judgment (*assessment*). Reading adopted [GwV-FINMA Art. 56 Abs. 2]: if the declaration then names
nobody, the 25 % holders of Abs. 1 remain the controlling persons, and only
without them does Abs. 3 lead to the managing person. -/
def controllingPersons2027 (stakes : List Stake) (doubts : Bool) (otherControl : List String)
    (manager : String) : List String :=
  match (stakes.filter Stake.qualifies).map Stake.name with
  | [] => if otherControl.isEmpty then [manager] else otherControl
  | q => if doubts && !otherControl.isEmpty then otherControl else q

/-- Without doubts the version of 2027 names the same persons as the version
in force. -/
theorem controllingPersons2027_no_doubts (st : List Stake) (o : List String) (m : String) :
    controllingPersons2027 st false o m = controllingPersons st o m := by
  unfold controllingPersons2027 controllingPersons
  split <;> simp

/-- The cascade of 2027 also always yields somebody. -/
theorem controllingPersons2027_nonempty (st : List Stake) (d : Bool) (o : List String) (m : String) :
    controllingPersons2027 st d o m ≠ [] := by
  unfold controllingPersons2027
  split
  · split <;> simp_all
  · split
    · simp_all [Bool.and_eq_true]
    · assumption

-- Person P holds 30 % of the votes, but the company is in fact run through a
-- shareholder agreement by Person Q. With doubts, the declaration names Q.
#guard controllingPersons [Stake.mk "Person P" 3000 0] ["Person Q"] "Manager M" == ["Person P"]
#guard controllingPersons2027 [Stake.mk "Person P" 3000 0] true ["Person Q"] "Manager M" == ["Person Q"]

/-- The provisions of 2027 formalized here are in force in the generated
structure of the GwV-FINMA of 1 January 2027. -/
theorem dueDiligence_provisions_2027 :
    Gen.Upcoming2027.GwV_FINMA.act.allInForce [("56", "1"), ("56", "2"), ("56", "3")] = true := by
  decide +kernel

end SwissLaw.GwG
