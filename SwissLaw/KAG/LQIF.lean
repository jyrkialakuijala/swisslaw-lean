import SwissLaw.Time
import SwissLaw.Money
import SwissLaw.KAG.RealEstateFunds
import SwissLaw.Gen.KAG
import SwissLaw.Gen.KKV

/-!
# The Limited Qualified Investor Fund — KAG Art. 118a–118p, KKV Art. 126c–126q

ROADMAP 55. Who may invest in an L-QIF is in `SwissLaw.KAG.FundTypes`. This
module covers the rest:

* the definition (Art. 118a Abs. 1) and the legal forms (Art. 118c);
* who manages it (Art. 118g–118h);
* the change of status from a supervised fund (Art. 118b, KKV Art. 126c–126d);
* the deadlines: 14 days to report to the Federal Department of Finance (Art.
  118f, KKV Art. 126g), 5 million of net assets within a year, extendable twice
  by six months (KKV Art. 126l), the investment limits within two years,
  extendable once by six months (KKV Art. 126q Abs. 3);
* the limits (KKV Art. 126p), which are those of other funds for alternative
  investments.
-/

namespace SwissLaw.KAG.LQIF

open SwissLaw

/-! ## Definition and form -/

/-- **Art. 118c KAG.** «Der L-QIF kann die Rechtsform des vertraglichen
Anlagefonds, der SICAV oder der KmGK haben.» The SICAF is not among them. -/
inductive Form where
  | contractual
  | sicav
  | kmgk
  | sicaf
  deriving Repr, DecidableEq

def Form.allowed : Form → Bool
  | .sicaf => false
  | _ => true

/-- **Art. 118a Abs. 1 KAG.** Bst. a–b (investors) as decided elsewhere; Bst. c
(managed under Art. 118g–118h); Bst. d: «weder über eine Bewilligung noch eine
Genehmigung der FINMA verfügt und auch nicht von der FINMA beaufsichtigt
wird». -/
def isLqif (f : Form) (investorsOk managedOk : Bool) (finmaStatus : Bool) : Bool :=
  f.allowed && investorsOk && managedOk && !finmaStatus

/-! ## Management (Art. 118g–118h) -/

/-- The institutions that may run an L-QIF. -/
inductive Institution where
  | fundManagement
  | managerOfCollectiveAssets
  | bank
  | insurer
  | securitiesFirm
  | other
  deriving Repr, DecidableEq

/-- **Art. 118g Abs. 1, 118h Abs. 1, 2 and 4 KAG.** A contractual fund is run by a
fund management company; a SICAV delegates administration and investment
decisions to one fund management company; a KmGK delegates management to a
manager of collective assets, unless the general partners are themselves a
bank, insurer, securities firm, fund management company or manager of
collective assets. -/
def managedOk : Form → Institution → Bool
  | .contractual, i | .sicav, i => i == .fundManagement
  | .kmgk, i => i != .other
  | .sicaf, _ => false

/-- A KmGK whose general partner is a bank need not delegate; a contractual fund
can never be run by a bank. -/
theorem bank_cases : managedOk .kmgk .bank = true ∧ managedOk .contractual .bank = false := by decide

/-! ## Change of status (Art. 118b KAG, KKV Art. 126c) -/

/-- **KKV Art. 126c Abs. 2.** The conditions for FINMA to approve the change from
a supervised fund to an L-QIF. -/
structure StatusChange where
  form : Form
  /-- Bst. a: the conditions of Art. 118a Abs. 1 Bst. a–c. -/
  conditionsMet : Bool
  /-- Bst. b: the fund documents provide for it. -/
  documentsProvide : Bool
  /-- Bst. c: no costs to the fund or the investors. -/
  costFree : Bool
  custodianAgrees : Bool
  /-- For a SICAV: share of the entrepreneur shares that agreed, in percent. -/
  entrepreneurSharesAgreeing : Nat
  /-- Only investors who expressly agreed remain. -/
  onlyConsentingRemain : Bool
  /-- For a KmGK: all investors agreed. -/
  allAgree : Bool
  deriving Repr

def StatusChange.approvable (s : StatusChange) : Bool :=
  s.conditionsMet && s.documentsProvide && s.costFree &&
    match s.form with
    | .contractual => s.custodianAgrees && s.onlyConsentingRemain
    | .sicav => s.custodianAgrees && decide (3 * s.entrepreneurSharesAgreeing ≥ 200) &&
        s.onlyConsentingRemain
    | .kmgk => s.allAgree
    | .sicaf => false

/-- A SICAV needs two thirds of the entrepreneur shares: 66 % is not enough,
67 % is. -/
theorem two_thirds :
    ({ form := .sicav, conditionsMet := true, documentsProvide := true, costFree := true,
       custodianAgrees := true, entrepreneurSharesAgreeing := 66, onlyConsentingRemain := true,
       allAgree := false } : StatusChange).approvable = false ∧
    ({ form := .sicav, conditionsMet := true, documentsProvide := true, costFree := true,
       custodianAgrees := true, entrepreneurSharesAgreeing := 67, onlyConsentingRemain := true,
       allAgree := false } : StatusChange).approvable = true := by decide

/-! ## Deadlines (Art. 118f KAG, KKV Art. 126d, 126g, 126l, 126q) -/

/-- **Art. 118f Abs. 1 KAG, KKV Art. 126g.** Report the taking up or giving up
of management to the Federal Department of Finance «innert 14 Tagen». -/
def reportBy (event : Date) : Date := event.addDays 14

/-- **KKV Art. 126d Abs. 2 Bst. b–c.** Investors choose within 30 days of
publication; those who do not choose are treated as having given notice on
the 30th day. -/
def choiceEnds (publication : Date) : Date := publication.addDays 30

/-- **KKV Art. 126l Abs. 1–2.** Net assets of at least 5 million «spätestens ein
Jahr nach Lancierung»; the fund management company «kann die Frist zwei Mal um
sechs Monate verlängern». -/
def minimumAssetsBy (launch : Date) (extensions : Nat) : Date :=
  launch.addMonths (12 + 6 * min extensions 2)

def minimumAssetsMet (nav : CHF) : Bool := decide (5000000 ≤ nav)

/-- **KKV Art. 126q Abs. 3.** The investment limits «innert zwei Jahren nach der
Lancierung»; once extendable by six months. -/
def limitsBy (launch : Date) (extended : Bool) : Date :=
  launch.addMonths (24 + if extended then 6 else 0)

/-- The two start-up periods end together at the latest: two years for both. -/
theorem startup_periods :
    minimumAssetsBy ⟨2026, 3, 31⟩ 2 = ⟨2028, 3, 31⟩ ∧ limitsBy ⟨2026, 3, 31⟩ false = ⟨2028, 3, 31⟩ ∧
    limitsBy ⟨2026, 3, 31⟩ true = ⟨2028, 9, 30⟩ ∧ minimumAssetsBy ⟨2026, 3, 31⟩ 5 = ⟨2028, 3, 31⟩ := by
  decide +kernel

/-- **KKV Art. 126m Abs. 1.** With difficult valuation or limited marketability,
redemption may be restricted to fixed dates, «jedoch mindestens alle fünf
Jahre». `intervalMonths` between redemption dates. -/
def redemptionIntervalOk (intervalMonths : Nat) : Bool := decide (intervalMonths ≤ 60)

/-! ## Limits (KKV Art. 126p) -/

/-- **KKV Art. 126p Abs. 1.** «a. Kredite in der Höhe von höchstens 50 Prozent
des Nettofondsvermögens aufnehmen; b. höchstens 100 Prozent des
Nettofondsvermögens verpfänden oder zur Sicherung übereignen; c. ein
Gesamtengagement von höchstens 600 Prozent des Nettofondsvermögens
eingehen.» -/
def limits : RealEstateFunds.Limits := ⟨50, 100, 600⟩

/-- The same limits as other funds for alternative investments (KKV Art. 100
Abs. 2). -/
theorem limits_alternative : limits = RealEstateFunds.limits .alternative := rfl

/-- Every provision cited in this module is in force. -/
theorem lqif_provisions_in_force :
    SwissLaw.Gen.KAG.act.allInForce
      [("118a", "1"), ("118b", "1"), ("118c", ""), ("118f", "1"), ("118g", "1"), ("118h", "1"),
       ("118h", "2"), ("118h", "4")] = true ∧
    SwissLaw.Gen.KKV.act.allInForce
      [("126c", "2"), ("126d", "2"), ("126g", ""), ("126l", "1"), ("126l", "2"), ("126m", "1"),
       ("126p", "1"), ("126q", "3")] = true := by
  constructor <;> decide +kernel

end SwissLaw.KAG.LQIF
