import SwissLaw.Money
import SwissLaw.Gen.BankG
import SwissLaw.Gen.BankV

/-!
# Bewilligungspflicht — Art. 1–2 BankG, Art. 3–6 BankV

Sources: Bundesgesetz über die Banken und Sparkassen (Bankengesetz, BankG) vom
8. November 1934, SR 952.0, version of 1 October 2026; Verordnung über die
Banken und Sparkassen (Bankenverordnung, BankV) vom 30. April 2014, SR 952.02,
version of 1 January 2025.

Who needs a banking licence (Art. 1a BankG), who needs the licence for the
promotion of innovation (Art. 1b BankG), and who needs none. The ordinance
defines the terms the statute uses: «Publikumseinlagen» (Art. 5 BankV),
«gewerbsmässig» (Art. 6 BankV) and «Finanzbereich» (Art. 4 BankV).

Whether a person is «hauptsächlich im Finanzbereich tätig», whether it
«anlegt oder verzinst», and the other judgments the texts leave to an
assessment are inputs supplied by the caller. Crypto-based assets designated by
the Federal Council (Art. 1a Bst. b, Art. 1b Abs. 1 BankG, Art. 5a BankV) are
not modelled: only deposits in money are.
-/

namespace SwissLaw.BankG

/-! ## Public deposits (Art. 5 BankV) -/

/-- Who holds a settlement balance under **Art. 5 Abs. 3 Bst. c BankV**. -/
inductive SettlementHolder where
  /-- Ziff. 1: «von Edelmetallhändlern, Vermögensverwaltern oder ähnlichen
  Unternehmen, sofern die Abwicklung innert 60 Tagen erfolgt». `days`: the
  time within which settlement takes place. -/
  | assetManagerLike (days : Nat)
  /-- Ziff. 2: «von Wertpapierhäusern oder von Handelssystemen für Distributed
  Ledger Technology-Effekten (DLT-Handelssystemen)». -/
  | securitiesFirmOrDlt
  deriving Repr

/-- What a liability towards a customer is, as far as Art. 5 Abs. 2 and 3 BankV
distinguish. -/
inductive Source where
  /-- An ordinary liability towards a customer: Art. 5 Abs. 1 BankV «Als
  Publikumseinlagen gelten die Verbindlichkeiten gegenüber Kundinnen und
  Kunden mit Ausnahme derjenigen nach den Absätzen 2 und 3.» -/
  | customer
  /-- Abs. 2 Bst. a: «von in- und ausländischen Banken oder anderen staatlich
  beaufsichtigten Unternehmen». -/
  | supervisedEntity
  /-- Abs. 2 Bst. b: «von Aktionärinnen und Aktionären oder Gesellschafterinnen
  und Gesellschaftern mit einer qualifizierten Beteiligung am betreffenden
  Schuldner». -/
  | qualifiedShareholder
  /-- Abs. 2 Bst. c: «von Personen, die mit denjenigen nach Buchstabe b
  wirtschaftlich oder familiär verbunden sind». -/
  | relatedToShareholder
  /-- Abs. 2 Bst. d: «von institutionellen Anlegern mit professioneller
  Tresorerie». -/
  | institutionalWithTreasury
  /-- Abs. 2 Bst. e: «von aktiven und pensionierten Arbeitnehmerinnen und
  Arbeitnehmern bei ihrem Arbeitgeber». -/
  | employee
  /-- Abs. 3 Bst. a: «Gelder, die eine Gegenleistung aus einem Vertrag auf
  Übertragung des Eigentums oder aus einem Dienstleistungsvertrag darstellen
  oder als Sicherheitsleistung übertragen werden». -/
  | considerationOrCollateral
  /-- Abs. 3 Bst. b: bonds and similar mass-issued debt, excluded only if the
  creditors receive the information of Ziff. 1–5 at the time of the offer.
  `disclosed`: that information was given (an input). -/
  | bond (disclosed : Bool)
  /-- Abs. 3 Bst. c: «nicht verzinste und einzig der Abwicklung von
  Kundengeschäften dienende Habensaldi auf Kundenkonti». `interestPaid` and
  `solelySettlement` are facts supplied by the caller. -/
  | settlementBalance (interestPaid : Bool) (solelySettlement : Bool) (holder : SettlementHolder)
  /-- Abs. 3 Bst. d: money received «in einem untrennbaren Zusammenhang mit
  einem Lebensversicherungsvertrag, der beruflichen Vorsorge oder anderen
  anerkannten Vorsorgeformen». -/
  | pensionLinked
  /-- Abs. 3 Bst. e: «Gelder, die in geringem Umfang einem Zahlungsmittel oder
  Zahlungssystem zugeführt werden und einzig dem künftigen Bezug von Waren oder
  Dienstleistungen dienen und für die kein Zins bezahlt wird». `smallScale`
  («in geringem Umfang») is an *assessment*. -/
  | storedValue (smallScale : Bool) (interestPaid : Bool)
  /-- Abs. 3 Bst. f: «Gelder, deren Rückzahlung und Verzinsung durch eine Bank
  garantiert werden (Ausfallgarantie)». -/
  | bankGuaranteed
  deriving Repr

/-- One liability of the person examined, towards one creditor. -/
structure Liability where
  amount : CHF
  source : Source
  /-- The agreed term in months (relevant only under Art. 5 Abs. 2 Bst. f). -/
  termMonths : Nat := 0
  deriving Repr

/-- The person taking the money and the way it does business. Fields marked
*assessment* are judgments supplied by the caller. -/
structure Profile where
  /-- *Assessment*, Art. 4 Abs. 1 BankV: «Im Finanzbereich tätig ist, wer: a.
  Dienstleistungen für Finanzgeschäfte erbringt oder vermittelt, … b.
  qualifizierte Beteiligungen überwiegend an im Finanzbereich tätigen
  Unternehmen hält (Holdinggesellschaft); oder c. eine wesentliche
  Gruppengesellschaft nach Artikel 3a ist.» Here: *mainly* so active, as
  Art. 1a and 1b BankG require («hauptsächlich»). -/
  mainlyFinancial : Bool
  /-- Art. 3 BankV: «Körperschaften und Anstalten des öffentlichen Rechts
  sowie Kassen, für die eine solche Körperschaft oder Anstalt vollumfänglich
  haftet». -/
  publicLawBody : Bool := false
  /-- Art. 5 Abs. 2 Bst. f Ziff. 1 and 2 BankV: an association, foundation or
  cooperative that is not active in the financial sector, pursues a non-profit
  purpose or mutual self-help and uses the deposits only for it. -/
  nonProfitTaker : Bool := false
  /-- «dauernd» in Art. 6 Abs. 1 Bst. a BankV. -/
  permanent : Bool := true
  /-- «sich öffentlich … empfiehlt» (Art. 1a, 1b BankG; Art. 6 Abs. 1 Bst. b
  BankV). -/
  publicOffer : Bool := false
  /-- «anlegt oder verzinst» (Art. 1a Bst. b, Art. 1b Abs. 1 Bst. b BankG). -/
  investsOrPaysInterest : Bool
  /-- «Zinsdifferenzgeschäft» (Art. 6 Abs. 2 Bst. b BankV). -/
  interestMargin : Bool := false
  /-- Art. 6 Abs. 2 Bst. c BankV: the depositors were told in text form,
  before depositing, that the taker is not supervised by FINMA and that the
  deposit is not covered by deposit protection. -/
  depositorsInformed : Bool := false
  /-- *Assessment*, Art. 1a Bst. c BankG: «sich in erheblichem Umfang bei
  mehreren nicht massgebend an ihm beteiligten Banken refinanziert, um damit auf
  eigene Rechnung eine unbestimmte Zahl von Personen oder Unternehmen, mit denen
  er keine wirtschaftliche Einheit bildet, auf irgendeine Art zu finanzieren». -/
  bankRefinanced : Bool := false
  /-- Art. 1b Abs. 5 BankG: FINMA has declared Abs. 1–4 applicable to a person
  above 100 million francs that neither invests nor pays interest and «den
  Schutz der Kunden durch besondere Vorkehrungen gewährleisten». -/
  finmaSpecialCase : Bool := false
  liabilities : List Liability
  deriving Repr

/-- Whether a liability is a public deposit under **Art. 5 BankV**.

Art. 5 Abs. 2 Bst. f: deposits «bei Vereinen, Stiftungen oder Genossenschaften»
are excluded if the taker meets Ziff. 1 and 2 and «die Laufzeit der Einlagen
mindestens sechs Monate beträgt» (Ziff. 3).

Abs. 3 Bst. b, Ziff. 1–5: a bond is excluded only with the disclosures.
Abs. 3 Bst. c: a settlement balance is excluded only if unremunerated, solely
for settlement, and (Ziff. 1) settled «innert 60 Tagen» or (Ziff. 2) held by a
securities firm or DLT trading system. Reading adopted [BankV Art. 5 Abs. 3 Bst. c Ziff. 1]: «innert 60 Tagen»
includes day 60. -/
def Liability.isPublicDeposit (p : Profile) (l : Liability) : Bool :=
  if p.nonProfitTaker && decide (6 ≤ l.termMonths) then false else
  match l.source with
  | .customer => true
  | .supervisedEntity | .qualifiedShareholder | .relatedToShareholder
  | .institutionalWithTreasury | .employee => false
  | .considerationOrCollateral => false
  | .bond disclosed => !disclosed
  | .settlementBalance interest solely holder =>
    let holderOk := match holder with
      | .assetManagerLike days => decide (days ≤ 60)
      | .securitiesFirmOrDlt => true
    !(!interest && solely && holderOk)
  | .pensionLinked => false
  | .storedValue small interest => !(small && !interest)
  | .bankGuaranteed => false

/-- The number of public deposits taken. -/
def Profile.depositCount (p : Profile) : Nat :=
  (p.liabilities.filter (·.isPublicDeposit p)).length

/-- The total amount of public deposits taken. -/
def Profile.depositTotal (p : Profile) : CHF :=
  ((p.liabilities.filter (·.isPublicDeposit p)).map (·.amount)).foldr (· + ·) 0

/-! ## «Gewerbsmässig» (Art. 6 BankV) -/

/-- **Art. 6 BankV**, on the number `n` and total `t` of public deposits.

Abs. 1: «Gewerbsmässig im Sinne des BankG handelt, wer: a. dauernd mehr als 20
Publikumseinlagen oder sammelverwahrte kryptobasierte Vermögenswerte
entgegennimmt; oder b. sich öffentlich zur Entgegennahme von Publikumseinlagen
oder sammelverwahrten kryptobasierten Vermögenswerten empfiehlt, selbst wenn in
der Folge weniger als 20 Publikumseinlagen oder kryptobasierte Vermögenswerte
entgegengenommen werden.»

Abs. 2: not professional, even so, whoever «a. Publikumseinlagen oder
sammelverwahrte kryptobasierte Vermögenswerte von gesamthaft höchstens 1
Million Franken entgegennimmt; b. kein Zinsdifferenzgeschäft betreibt; und c.
die Einlegerinnen und Einleger … informiert».

Reading adopted [BankV Art. 6 Abs. 1 Bst. a]: the text counts deposits («mehr als 20 Publikumseinlagen»),
not depositors; `n` is the number of deposit relationships, and a caller who
counts per depositor aggregates the liabilities per creditor first. -/
def professionalOn (p : Profile) (n : Nat) (t : CHF) : Bool :=
  let abs1 := (p.permanent && decide (20 < n)) || p.publicOffer
  let abs2 := decide (t ≤ 1000000) && !p.interestMargin && p.depositorsInformed
  abs1 && !abs2

/-- Whether the profile acts «gewerbsmässig». -/
def Profile.professional (p : Profile) : Bool :=
  professionalOn p p.depositCount p.depositTotal

/-! ## Classification (Art. 1, 1a, 1b BankG) -/

/-- The outcome of the classification. -/
inductive Licence where
  /-- No licence is needed. -/
  | none
  /-- The licence of **Art. 1b BankG** (promotion of innovation). -/
  | fintech
  /-- A banking licence: the person is a bank under **Art. 1a BankG**. -/
  | bank
  /-- **Art. 1 Abs. 2 BankG**: «Natürliche und juristische Personen, die nicht
  diesem Gesetz unterstehen, dürfen keine Publikumseinlagen gewerbsmässig
  entgegennehmen.» A person not mainly active in the financial sector is no
  bank and no person under Art. 1b, yet may not take public deposits
  professionally either: the activity is prohibited. -/
  | prohibited
  deriving DecidableEq, Repr

/-- The strictness of an outcome: whether some licence is needed, or the
activity is barred, and how much regulation follows. -/
def Licence.rank : Licence → Nat
  | .none => 0
  | .fintech => 1
  | .bank => 2
  | .prohibited => 2

/-- **Art. 1a BankG.** «Als Bank gilt, wer hauptsächlich im Finanzbereich tätig
ist und: a. gewerbsmässig Publikumseinlagen von mehr als 100 Millionen Franken
entgegennimmt oder sich öffentlich dafür empfiehlt; b. gewerbsmässig
Publikumseinlagen bis zu 100 Millionen Franken oder vom Bundesrat bezeichnete
kryptobasierte Vermögenswerte entgegennimmt oder sich öffentlich dafür empfiehlt
und diese Publikumseinlagen oder Vermögenswerte anlegt oder verzinst; oder c.
sich in erheblichem Umfang bei mehreren nicht massgebend an ihm beteiligten
Banken refinanziert, …»

**Art. 1b Abs. 1 BankG.** «Die Bestimmungen dieses Gesetzes finden sinngemäss
Anwendung auf Personen, die hauptsächlich im Finanzbereich tätig sind und: a.
gewerbsmässig Publikumseinlagen von bis zu 100 Millionen Franken oder vom
Bundesrat bezeichnete kryptobasierte Vermögenswerte entgegennehmen oder sich
öffentlich dafür empfehlen; und b. diese Publikumseinlagen oder Vermögenswerte
weder anlegen noch verzinsen.»

**Art. 1b Abs. 5 BankG.** «Die FINMA kann in besonderen Fällen die Absätze 1–4
auch für Personen anwendbar erklären, die gewerbsmässig Publikumseinlagen von
mehr als 100 Millionen Franken entgegennehmen oder sich öffentlich dafür
empfehlen, diese weder anlegen noch verzinsen und den Schutz der Kunden durch
besondere Vorkehrungen gewährleisten.»

**Art. 3 BankV.** Public-law bodies «gelten nicht als Banken oder Personen nach
Artikel 1b BankG, auch wenn sie gewerbsmässig Publikumseinlagen
entgegennehmen».

Computed on the number `n` and total `t` of public deposits. «mehr als 100
Millionen» is strict; «bis zu 100 Millionen» includes the amount. -/
def classifyOn (p : Profile) (n : Nat) (t : CHF) : Licence :=
  if p.publicLawBody then .none
  else if p.mainlyFinancial && p.bankRefinanced then .bank
  else if !professionalOn p n t then .none
  else if !p.mainlyFinancial then .prohibited
  else if 100000000 < t then
    if !p.investsOrPaysInterest && p.finmaSpecialCase then .fintech else .bank
  else if p.investsOrPaysInterest then .bank
  else .fintech

/-- The classification of an activity profile. -/
def classify (p : Profile) : Licence := classifyOn p p.depositCount p.depositTotal

/-! ## Consequences -/

/-- More deposits, or a larger total, never make a person non-professional. -/
theorem professionalOn_mono (p : Profile) {n n' : Nat} {t t' : CHF} (hn : n ≤ n') (ht : t ≤ t')
    (h : professionalOn p n t = true) : professionalOn p n' t' = true := by
  unfold professionalOn at *
  cases hpe : p.permanent <;> cases hpo : p.publicOffer <;> cases him : p.interestMargin <;>
    cases hdi : p.depositorsInformed <;> simp_all <;> omega

/-- **Monotonicity.** More public deposits, or larger ones, never remove a
requirement: the outcome only becomes stricter (none → Art. 1b licence → bank
licence, or none → prohibited). -/
theorem classifyOn_mono (p : Profile) {n n' : Nat} {t t' : CHF} (hn : n ≤ n') (ht : t ≤ t') :
    (classifyOn p n t).rank ≤ (classifyOn p n' t').rank := by
  have hm := professionalOn_mono p hn ht
  unfold classifyOn
  cases hpl : p.publicLawBody <;> cases hmf : p.mainlyFinancial <;>
    cases hbr : p.bankRefinanced <;> cases hi : p.investsOrPaysInterest <;>
    cases hs : p.finmaSpecialCase <;> cases hp : professionalOn p n t <;>
    cases hp' : professionalOn p n' t' <;>
    by_cases h1 : 100000000 < t <;> by_cases h2 : 100000000 < t' <;>
    simp only [h1, h2, ite_true, ite_false] <;> simp_all [Licence.rank] <;> omega

/-- The number of public deposits never decreases when liabilities are added. -/
theorem depositCount_append (p : Profile) (extra : List Liability) :
    p.depositCount ≤ ({ p with liabilities := p.liabilities ++ extra } : Profile).depositCount := by
  simp [Profile.depositCount, Liability.isPublicDeposit, List.filter_append]

private theorem foldr_add_append (a b : List Nat) :
    (a ++ b).foldr (· + ·) 0 = a.foldr (· + ·) 0 + b.foldr (· + ·) 0 := by
  induction a with
  | nil => simp
  | cons x xs ih => simp [ih]; omega

/-- The total of public deposits never decreases when liabilities are added. -/
theorem depositTotal_append (p : Profile) (extra : List Liability) :
    p.depositTotal ≤ ({ p with liabilities := p.liabilities ++ extra } : Profile).depositTotal := by
  simp only [Profile.depositTotal, Liability.isPublicDeposit, List.filter_append, List.map_append,
    foldr_add_append]
  omega

/-- Taking on further liabilities never removes the licence requirement. -/
theorem classify_mono_append (p : Profile) (extra : List Liability) :
    (classify p).rank ≤ (classify { p with liabilities := p.liabilities ++ extra }).rank := by
  have h := classifyOn_mono p (depositCount_append p extra) (depositTotal_append p extra)
  exact h

/-- The Art. 1b licence is open only to those who neither invest nor pay
interest on the deposits. -/
theorem fintech_no_interest (p : Profile) (n : Nat) (t : CHF) (h : classifyOn p n t = .fintech) :
    p.investsOrPaysInterest = false := by
  unfold classifyOn at h
  cases h1 : p.publicLawBody <;> cases h2 : p.mainlyFinancial <;> cases h3 : p.bankRefinanced <;>
    cases h4 : p.investsOrPaysInterest <;> cases h5 : p.finmaSpecialCase <;>
    cases h6 : professionalOn p n t <;> simp_all <;> (try split at h) <;> simp_all <;> omega

/-- Above 100 million francs, the Art. 1b licence requires the FINMA decision of
Art. 1b Abs. 5. -/
theorem fintech_above_threshold (p : Profile) (n : Nat) (t : CHF) (ht : 100000000 < t)
    (h : classifyOn p n t = .fintech) : p.finmaSpecialCase = true := by
  unfold classifyOn at h
  cases h1 : p.publicLawBody <;> cases h2 : p.mainlyFinancial <;> cases h3 : p.bankRefinanced <;>
    cases h4 : p.investsOrPaysInterest <;> cases h5 : p.finmaSpecialCase <;>
    cases h6 : professionalOn p n t <;> simp_all

/-- **Threshold of Art. 6 Abs. 1 Bst. a BankV**: without public advertising,
exactly 20 deposits are not professional; the 21st makes it so (here with a
total above the 1-million exception). -/
theorem twenty_deposits_threshold (p : Profile) (hp : p.permanent = true)
    (ho : p.publicOffer = false) (t : CHF) (ht : 1000000 < t) :
    professionalOn p 20 t = false ∧ professionalOn p 21 t = true := by
  simp [professionalOn, hp, ho]; omega

/-- **Threshold of Art. 1a Bst. a / Art. 1b Abs. 1 BankG**: a professional,
mainly financial person that neither invests nor pays interest needs the Art. 1b
licence at exactly 100 million francs and a banking licence one franc above. -/
theorem hundred_million_threshold (p : Profile) (n : Nat) (hpl : p.publicLawBody = false)
    (hmf : p.mainlyFinancial = true) (hbr : p.bankRefinanced = false)
    (hi : p.investsOrPaysInterest = false) (hs : p.finmaSpecialCase = false)
    (hpr : professionalOn p n 100000000 = true) :
    classifyOn p n 100000000 = .fintech ∧ classifyOn p n 100000001 = .bank := by
  have hpr' := professionalOn_mono p (Nat.le_refl n) (by decide : 100000000 ≤ 100000001) hpr
  simp [classifyOn, hpl, hmf, hbr, hi, hs, hpr, hpr']

/-- **Art. 6 Abs. 2 BankV**: up to 1 million francs, with no interest-margin
business and with the warning given, even public advertising and many deposits
are not professional. -/
theorem small_exception (p : Profile) (n : Nat) (t : CHF) (ht : t ≤ 1000000)
    (hm : p.interestMargin = false) (hinf : p.depositorsInformed = true) :
    classifyOn p n t = .none ∨ (p.mainlyFinancial && p.bankRefinanced) = true := by
  unfold classifyOn professionalOn
  cases p.publicLawBody <;> cases p.mainlyFinancial <;> cases p.bankRefinanced <;> simp_all

/-! ## Worked cases (invented parties) -/

/-- Company B runs a payment app: 5000 customers, 40 million francs in total,
held but neither invested nor remunerated. -/
def companyB : Profile :=
  { mainlyFinancial := true, investsOrPaysInterest := false, publicOffer := true,
    liabilities := List.replicate 5000 { amount := 8000, source := .customer } }

#guard companyB.depositTotal == 40000000
#guard classify companyB == .fintech

-- Company B starts paying interest: a banking licence is needed.
#guard classify { companyB with investsOrPaysInterest := true } == .bank

/-- Asset Manager C holds 30 client settlement balances, unremunerated, settled
within 5 days: no public deposits, no licence. -/
def assetManagerC : Profile :=
  { mainlyFinancial := true, investsOrPaysInterest := false,
    liabilities := List.replicate 30
      { amount := 50000, source := .settlementBalance false true (.assetManagerLike 5) } }

#guard assetManagerC.depositCount == 0
#guard classify assetManagerC == .none

-- The same balances left for 90 days count as public deposits: 30 deposits,
-- 1.5 million francs, so professional and an Art. 1b licence is needed.
def assetManagerCLate : Profile :=
  let late : Liability :=
    { amount := 50000, source := .settlementBalance false true (.assetManagerLike 90) }
  { assetManagerC with liabilities := List.replicate 30 late }

#guard classify assetManagerCLate == .fintech

-- Company D, an industrial firm, takes 25 loans of 100 000 francs from the
-- public: not a bank, but barred by Art. 1 Abs. 2 BankG.
def companyD : Profile :=
  { mainlyFinancial := false, investsOrPaysInterest := true,
    liabilities := List.replicate 25 { amount := 100000, source := .customer } }

#guard classify companyD == .prohibited

-- Loans of employees to Company D do not count (Art. 5 Abs. 2 Bst. e BankV).
#guard classify { companyD with
    liabilities := List.replicate 25 { amount := 100000, source := .employee } } == .none

/-! ## Branches of foreign banks (Art. 2 BankG) -/

/-- **Art. 2 Abs. 1 BankG.** «Die Bestimmungen dieses Gesetzes finden
sinngemäss Anwendung auf die von ausländischen Banken in der Schweiz: a.
errichteten Zweigniederlassungen; b. bestellten Vertreter.» -/
inductive ForeignPresence where
  | branch
  | representative
  deriving DecidableEq, Repr

/-- **Art. 2 Abs. 3 BankG**: a treaty based on mutual recognition may provide
«dass Banken aus den Vertragsstaaten ohne Bewilligung der FINMA eine
Zweigniederlassung oder eine Vertretung eröffnen können». `treaty`: such a
treaty covers the home state. -/
def foreignPresenceNeedsLicence (_ : ForeignPresence) (treaty : Bool) : Bool := !treaty

/-! ## Notification deadlines on crossing a threshold -/

/-- **Art. 1b Abs. 6 BankG.** «Wird der Schwellenwert von 100 Millionen Franken
überschritten, so muss dies innerhalb von 10 Tagen der FINMA gemeldet und ihr
innerhalb von 90 Tagen ein Bewilligungsgesuch nach Artikel 1a eingereicht
werden.» Days to notify, days to apply. -/
def fintechCrossingDeadlines : Nat × Nat := (10, 90)

/-- **Art. 6 Abs. 4 BankV.** «Wird der Schwellenwert nach Absatz 2 Buchstabe a
überschritten, so muss dies innerhalb von 10 Tagen der FINMA gemeldet und ihr
innerhalb von 30 Tagen ein Bewilligungsgesuch nach den Vorschriften des BankG
eingereicht werden.» -/
def smallExceptionCrossingDeadlines : Nat × Nat := (10, 30)

/-- A finding: crossing the 1-million threshold of the ordinance leaves 30
days to apply, crossing the 100-million threshold of the statute three times as
long; the notice period is the same. -/
theorem crossing_deadlines :
    fintechCrossingDeadlines.1 = smallExceptionCrossingDeadlines.1 ∧
    fintechCrossingDeadlines.2 = 3 * smallExceptionCrossingDeadlines.2 := by decide

/-- Every provision formalized in this module is in force in the generated
structures of the BankG and the BankV. -/
theorem licence_provisions_in_force :
    Gen.BankG.act.allInForce
      [("1", "2"), ("1a", "a"), ("1a", "b"), ("1a", "c"), ("1b", "1/a"), ("1b", "1/b"),
       ("1b", "5"), ("1b", "6"), ("2", "1/a"), ("2", "1/b"), ("2", "3")] = true ∧
    Gen.BankV.act.allInForce
      [("3", ""), ("4", "1/a"), ("4", "1/b"), ("4", "1/c"), ("5", "1"), ("5", "2/a"),
       ("5", "2/b"), ("5", "2/c"), ("5", "2/d"), ("5", "2/e"), ("5", "2/f/1"), ("5", "2/f/2"),
       ("5", "2/f/3"), ("5", "3/a"), ("5", "3/b"), ("5", "3/c/1"), ("5", "3/c/2"), ("5", "3/d"),
       ("5", "3/e"), ("5", "3/f"), ("6", "1/a"), ("6", "1/b"), ("6", "2/a"), ("6", "2/b"),
       ("6", "2/c"), ("6", "4")] = true := by
  constructor <;> decide +kernel

end SwissLaw.BankG
