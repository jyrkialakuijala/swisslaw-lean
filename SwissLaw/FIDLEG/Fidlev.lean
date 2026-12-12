import SwissLaw.Basic
import SwissLaw.Money
import SwissLaw.FIDLEG.Clients
import SwissLaw.FIDLEG.Prospectus
import SwissLaw.Gen.FIDLEV

/-!
# The FIDLEV on clients, information and the key information document

ROADMAP 46. The ordinance details of the FIDLEG that are rules rather than
descriptions:

* client segmentation (FIDLEV Art. 4–5): joint clients, representatives, the
  assets that count for an opting-out;
* information duties (Art. 6–11, 15): what a provider must state, what counts as
  an own instrument, when the key information document may follow the trade;
* documentation (Art. 18): accounts within ten working days;
* the key information document (Art. 80–91): when it is due, how many, the
  asset-management mandate that removes the duty, instruments treated as
  shares, languages, yearly review.
-/

namespace SwissLaw.FIDLEG.Fidlev

open SwissLaw.FIDLEG

/-! ## Client segmentation (Art. 4–5 FIDLEV) -/

/-- **Art. 4 Abs. 1 FIDLEV.** «Sind an einem Vermögen mehrere Kundinnen und Kunden
berechtigt, so sind sie für dieses gemeinsam demjenigen Kundensegment
zuzuweisen, das jeweils den grössten Kundenschutz gewährt.» -/
def jointSegment : List Segment → Segment
  | [] => .institutional
  | s :: ss => let t := jointSegment ss; if s.rank ≤ t.rank then s else t

theorem jointSegment_le (ss : List Segment) : ∀ s ∈ ss, (jointSegment ss).rank ≤ s.rank := by
  induction ss with
  | nil => intro s h; cases h
  | cons x xs ih =>
    intro s hs
    simp only [jointSegment]
    rcases List.mem_cons.mp hs with rfl | hs
    · split <;> omega
    · have := ih s hs; split <;> omega

/-- One retail client among the holders makes the whole asset retail. -/
theorem retail_dominates (ss : List Segment) (h : Segment.retail ∈ ss) :
    jointSegment ss = .retail := by
  have := jointSegment_le ss .retail h
  cases hj : jointSegment ss <;> simp_all [Segment.rank]

/-- **Art. 5 Abs. 1–2 FIDLEV.** Kinds of assets. -/
inductive Asset where
  /-- Bst. a: deposits with banks and securities firms. -/
  | deposit
  /-- Bst. b: securities, collective investments, structured products. -/
  | security
  /-- Bst. c. -/
  | derivative
  /-- Bst. d. -/
  | preciousMetal
  /-- Bst. e: life insurance with a surrender value. -/
  | lifeInsurance
  /-- Bst. f: claims on assets of Bst. a–e held in trust. -/
  | fiduciaryClaim
  /-- Abs. 2: «direkte Anlagen in Immobilien». -/
  | realEstate
  /-- Abs. 2: «Ansprüche aus Sozialversicherungen sowie Guthaben der beruflichen
  Vorsorge». -/
  | socialOrPension
  /-- Anything else (a car, a business). -/
  | other
  deriving Repr, DecidableEq

def Asset.counts : Asset → Bool
  | .deposit | .security | .derivative | .preciousMetal | .lifeInsurance | .fiduciaryClaim => true
  | _ => false

/-- The assets that count towards the thresholds of Art. 5 Abs. 2 FIDLEG. -/
def eligible (holdings : List (Asset × CHF)) : CHF :=
  ((holdings.filter (·.1.counts)).map (·.2)).foldr (· + ·) 0

/-- **Art. 5 Abs. 3–4 FIDLEV** with Art. 5 Abs. 2 FIDLEG. Joint holders «können
nur gemeinsam ein Opting-out erklären»; the knowledge «müssen bei mindestens einer
am gemeinsamen Vermögen beteiligten Person vorhanden sein». -/
def jointOptOut (holders : List (Bool × Bool)) (holdings : List (Asset × CHF)) : Bool :=
  holders.all (·.1) && isWealthy (holders.any (·.2)) (eligible holdings)

/-- A house does not count towards the thresholds of Art. 5 Abs. 2 FIDLEG. -/
example : jointOptOut [(true, true)] [(.realEstate, 5000000), (.deposit, 400000)] = false := by
  decide
example : jointOptOut [(true, true)] [(.realEstate, 5000000), (.deposit, 600000)] = true := by
  decide

/-- One holder who does not declare blocks the opting-out. -/
theorem all_must_declare (hs : List (Bool × Bool)) (a : List (Asset × CHF))
    (h : (false, true) ∈ hs ∨ (false, false) ∈ hs) : jointOptOut hs a = false := by
  have : hs.all (·.1) = false := by
    rw [List.all_eq_false]
    rcases h with h | h
    · exact ⟨_, h, by decide⟩
    · exact ⟨_, h, by decide⟩
  simp [jointOptOut, this]

/-! ## Information duties (Art. 6–10 FIDLEV) -/

inductive Provider where
  | unsupervised
  /-- A bank, portfolio manager, manager of collective assets, fund management
  company or securities firm. -/
  | supervised
  /-- A portfolio manager (Art. 6 Abs. 3: also its supervisory organisation). -/
  | portfolioManager
  /-- A branch or representation of a foreign provider. -/
  | foreignBranch
  deriving Repr, DecidableEq

/-- **Art. 6 FIDLEV.** What a provider states about itself. -/
def selfInformation : Provider → List String
  | .unsupervised => ["contact details"]
  | .supervised => ["contact details", "supervisor", "licence"]
  | .portfolioManager => ["contact details", "supervisor", "licence", "supervisory organisation"]
  | .foreignBranch => ["contact details", "Swiss address"]

/-- **Art. 7 Abs. 2 FIDLEV.** The risk information depends on the service: «a.
bei der Anlageberatung für einzelne Transaktionen: Angaben über die zu
erwerbenden oder zu veräussernden Finanzinstrumente; b. bei der
Vermögensverwaltung und der Anlageberatung unter Berücksichtigung des
Kundenportfolios: eine Darstellung der Risiken, die sich aus der Anlagestrategie
für das Kundenvermögen ergeben». -/
inductive RiskInfo where
  | instruments
  | strategy
  deriving Repr, DecidableEq

def riskInfo (portfolioLevel : Bool) : RiskInfo := if portfolioLevel then .strategy else .instruments

/-- **Art. 10 Abs. 2–3 FIDLEV.** An instrument is the provider's own if issued or
offered by a closely linked company: one holds a majority of the shares or votes
of the other, directly or indirectly, or controls it otherwise, in either
direction. Percent of votes or capital. -/
def ownInstrument (providerHoldsInIssuer issuerHoldsInProvider : Nat)
    (controlEitherWay : Bool) : Bool :=
  decide (50 < providerHoldsInIssuer) || decide (50 < issuerHoldsInProvider) || controlEitherWay

/-! ## Execution only and the key information document (Art. 11, 15 FIDLEV) -/

/-- **Art. 11 Abs. 1 FIDLEV.** «Eine Finanzdienstleistung besteht nicht
ausschliesslich in der Ausführung oder Übermittlung eines Kundenauftrags, wenn
vorgängig eine Beratung stattfand.» -/
def executionOnly (orderOnly priorAdvice : Bool) : Bool := orderOnly && !priorAdvice

/-- A general consent of the retail client (Art. 11 Abs. 3, Art. 15 Abs. 2–3):
given separately from the general terms, in text form, not revoked. -/
structure Consent where
  separateFromTerms : Bool
  textForm : Bool
  revoked : Bool := false
  deriving Repr, DecidableEq

def Consent.valid (c : Consent) : Bool := c.separateFromTerms && c.textForm && !c.revoked

/-- **Art. 11 Abs. 3 and Art. 15 FIDLEV.** The key information document may
follow the trade for execution-only business, or for advice at a distance
(«a. sich die Parteien nicht am selben Ort befinden; und b. es aufgrund des
verwendeten Kommunikationsmittels mit angemessenem Aufwand nicht möglich ist
…»), if the client has validly consented. -/
def kidMayFollow (execOnly notSamePlace notFeasible : Bool) (c : Option Consent) : Bool :=
  (execOnly || (notSamePlace && notFeasible)) && (c.map Consent.valid).getD false

/-- Consent given inside the general terms never suffices. -/
theorem terms_consent_insufficient (e n f t r : Bool) :
    kidMayFollow e n f (some ⟨false, t, r⟩) = false := by
  simp [kidMayFollow, Consent.valid]

/-! ## Documentation (Art. 18 FIDLEV) -/

/-- **Art. 18 FIDLEV.** Documentation must allow accounts «in der Regel innert
zehn Arbeitstagen». `elapsed` working days since the request. -/
def accountsTimely (elapsed : Nat) : Bool := decide (elapsed ≤ 10)

/-! ## The key information document (Art. 80–91 FIDLEV) -/

/-- **Art. 83 FIDLEV.** The asset-management contract of Art. 58 Abs. 2 FIDLEG
«muss für eine unbeschränkte Anzahl von Transaktionen und schriftlich oder in
einer anderen Form, die den Nachweis durch Text ermöglicht, abgeschlossen
werden sowie ein Entgelt vorsehen». -/
def qualifyingMandate (unlimited textForm remunerated : Bool) : Bool :=
  unlimited && textForm && remunerated

/-- **Art. 86 Abs. 1 FIDLEV.** Securities treated as shares (and so exempt from
the key information document under Art. 59 Abs. 1 FIDLEG). -/
inductive ShareLike where
  /-- Bst. a: convertibles into equity of the same issuer or group. -/
  | convertibleSameGroup
  /-- Bst. b: tradable subscription rights allotted to shareholders. -/
  | subscriptionRights
  /-- Bst. c: employee options on the employer's equity. -/
  | employeeOptions
  /-- Bst. d: scrip dividends. -/
  | scripDividend
  deriving Repr, DecidableEq

def ShareLike.kind (_ : ShareLike) : Prospectus.InstrumentKind := .share

/-- **Art. 86 Abs. 2–3 FIDLEV.** Debt securities have derivative character if
their payoff is structured like a derivative; floating, inflation-linked,
callable or puttable, and zero-coupon bonds do not. -/
inductive DebtFeature where
  | referenceRate
  | inflationProtection
  | earlyRedemption
  | zeroCoupon
  | derivativePayoff
  deriving Repr, DecidableEq

def debtKind (fs : List DebtFeature) : Prospectus.InstrumentKind :=
  .debt (fs.contains .derivativePayoff)

/-- A floating, callable zero-coupon bond needs no key information document. -/
example : (debtKind [.referenceRate, .earlyRedemption, .zeroCoupon]).kidExempt = true := by decide
example : (debtKind [.derivativePayoff]).kidExempt = false := by decide
example : (ShareLike.employeeOptions.kind).kidExempt = true := by decide

/-- **Art. 80, 81, 82 Abs. 1 FIDLEV.** How many key information documents an
instrument needs when offered to retail clients: none if «für eine einzelne
Gegenpartei besonders geschaffen» (Art. 80 Abs. 2), one per sub-fund (Art. 81),
one per share class unless combined (Art. 82 Abs. 1). -/
def kidCount (bespoke : Bool) (subFunds classesPerSubFund : List Nat) (combined : Bool) : Nat :=
  if bespoke then 0
  else if combined then max 1 subFunds.length
  else max 1 (classesPerSubFund.foldr (fun c acc => max 1 c + acc) 0)

/-- **Art. 89 FIDLEV.** «a. einer Amtssprache; b. Englisch; oder c. der
Korrespondenzsprache …»; for collective investment schemes «mindestens in einer
Amtssprache oder in Englisch». -/
def languageOk (lang : String) (correspondence : String) (fund : Bool) : Bool :=
  lang ∈ ["de", "fr", "it", "rm", "en"] || (!fund && lang == correspondence)

/-- **Art. 91 Abs. 1 FIDLEV.** Reviewed «regelmässig, mindestens aber einmal pro
Jahr», as long as it is offered to retail clients. -/
def reviewDue (lastReview today : Date) : Bool := decide (lastReview.addYears 1 ≤ today)

/-- Every provision cited in this module is in force. -/
theorem fidlev_provisions_in_force :
    SwissLaw.Gen.FIDLEV.act.allInForce
      [("4", "1"), ("5", "1"), ("5", "2"), ("5", "3"), ("5", "4"), ("6", "1"), ("6", "2"),
       ("6", "3"), ("6", "4"), ("7", "2"), ("10", "2"), ("10", "3"), ("11", "1"), ("11", "3"),
       ("15", "1"), ("15", "2"), ("15", "3"), ("18", ""), ("80", "1"), ("80", "2"), ("81", ""),
       ("82", "1"), ("83", ""), ("86", "1"), ("86", "2"), ("86", "3"), ("89", "1"), ("89", "2"),
       ("91", "1")] = true := by
  decide +kernel

end SwissLaw.FIDLEG.Fidlev
