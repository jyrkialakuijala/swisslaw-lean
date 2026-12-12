import SwissLaw.KAG.QualifiedInvestors
import SwissLaw.Gen.KAG
import SwissLaw.Gen.KKV

/-!
# Fund types and who may invest in each — KAG Art. 7–10, 40, 98, 110, 118a, 120–123

ROADMAP 52. `SwissLaw.KAG.qualified` decides whether an investor is qualified
(Art. 10 Abs. 3 and 3ter). This module says, for each legal form, which
investors it may take:

* contractual funds, SICAV and SICAF: open to all unless restricted (Art. 10
  Abs. 2); a SICAV may restrict only if its shares are not listed (Art. 40
  Abs. 3);
* limited partnerships (KmGK): limited partners must be qualified (Art. 98
  Abs. 3);
* single-investor funds: one insurer, public body with professional treasury
  or pension scheme (Art. 7 Abs. 3, KKV Art. 5 Abs. 4);
* the L-QIF: qualified investors only, and only statutory professionals of Art.
  4 Abs. 3 Bst. a–h FIDLEG if it invests directly in real estate (Art. 118a
  Abs. 1);
* foreign funds: FINMA approval before an offer to non-qualified investors
  (Art. 120 Abs. 1), a representative also for an offer to opted-out clients
  (Art. 123 Abs. 1).
-/

namespace SwissLaw.KAG.FundTypes

open SwissLaw.FIDLEG SwissLaw.KAG

/-- An investor as the fund sees it. -/
structure Investor where
  kind : ClientKind
  declaration : Option Declaration := none
  relationship : Option Relationship := none
  declined : Bool := false

def Investor.qualified (i : Investor) : Bool :=
  KAG.qualified i.kind i.declaration i.relationship i.declined

/-- The legal forms of Art. 8–9 and 118a KAG, with what bears on access. -/
inductive Form where
  /-- Art. 25 ff.: contractual fund. `restricted`: the fund contract limits
  investors to qualified ones. -/
  | contractual (restricted : Bool)
  /-- Art. 36 ff.: SICAV. -/
  | sicav (restricted listed : Bool)
  /-- Art. 98 ff.: KmGK. -/
  | kmgk
  /-- Art. 110 ff.: SICAF. -/
  | sicaf (restricted : Bool)
  /-- Art. 7 Abs. 3: single-investor fund. -/
  | singleInvestor
  /-- Art. 118a ff.: L-QIF. -/
  | lqif (directRealEstate : Bool)

/-- **Art. 40 Abs. 3 KAG.** «Die Statuten können den Anlegerkreis auf
qualifizierte Anlegerinnen und Anleger einschränken, wenn die Aktien der SICAV
nicht an einer Börse kotiert sind.» -/
def Form.valid : Form → Bool
  | .sicav restricted listed => !(restricted && listed)
  | _ => true

/-- **Art. 7 Abs. 3 KAG, KKV Art. 5 Abs. 4.** «… wenn es sich um einen Anleger im
Sinne von Artikel 4 Absatz 3 Buchstabe b, e oder f des
Finanzdienstleistungsgesetzes … handelt.» -/
def singleInvestorEligible (k : ClientKind) : Bool :=
  match k.professionalLetter with
  | some 'b' | some 'e' | some 'f' => true
  | _ => false

/-- **Art. 118a Abs. 1 Bst. b KAG.** «… ausschliesslich Anlegerinnen und Anlegern
offensteht, die professionelle Kundinnen und Kunden nach Artikel 4 Absatz 3
Buchstaben a–h FIDLEG sind». -/
def letterAtoH (k : ClientKind) : Bool :=
  match k.professionalLetter with
  | some c => c != 'i'
  | none => false

/-- Whether the investor may hold units of a fund of the given form. For the
KmGK, **Art. 98 Abs. 3**: «Kommanditärinnen und Kommanditäre müssen
qualifizierte Anlegerinnen und Anleger nach Artikel 10 Absatz 3 oder 3ter
sein.» -/
def mayInvest : Form → Investor → Bool
  | .contractual r, i | .sicav r _, i | .sicaf r, i => KAG.mayInvest r i.qualified
  -- Art. 98 Abs. 3: limited partners must be qualified.
  | .kmgk, i => i.qualified
  | .singleInvestor, i => singleInvestorEligible i.kind
  | .lqif false, i => i.qualified
  | .lqif true, i => letterAtoH i.kind

/-- Whether every investor of a fund may hold units: for a single-investor fund
also that there is exactly one. -/
def admissible (f : Form) (is : List Investor) : Bool :=
  f.valid && is.all (mayInvest f) &&
    match f with
    | .singleInvestor => is.length == 1
    | _ => true

/-- An opted-out natural person may invest in an L-QIF that does not invest
directly in real estate, but not in one that does. -/
theorem lqif_real_estate_narrower :
    let i : Investor := ⟨.naturalPerson, some (.optOut false 3000000), none, false⟩
    mayInvest (.lqif false) i = true ∧ mayInvest (.lqif true) i = false := by
  decide +kernel

/-- A retail client under a long-term mandate with a bank is a qualified
investor (Art. 10 Abs. 3ter) and may join a KmGK, but not a direct real-estate
L-QIF. -/
theorem mandate_client :
    let i : Investor := ⟨.naturalPerson, none,
      some ⟨.financialIntermediary, .portfolioManagement, true⟩, false⟩
    mayInvest .kmgk i = true ∧ mayInvest (.lqif true) i = false := by
  decide +kernel

/-- A pension scheme with a professional treasury may be the single investor; a
bank may not. -/
theorem single_investor_kinds :
    singleInvestorEligible (.pensionFund true) = true ∧
    singleInvestorEligible .financialIntermediary = false := by decide +kernel

/-- Two eligible investors are too many for a single-investor fund. -/
theorem single_means_one :
    admissible .singleInvestor [⟨.insurer, none, none, false⟩, ⟨.insurer, none, none, false⟩] =
      false := by decide +kernel

/-- A listed SICAV cannot restrict its investors. -/
theorem listed_sicav_open : (Form.sicav true true).valid = false := rfl

/-! ## Foreign funds (Art. 120–123 KAG, KKV Art. 129a) -/

/-- Whether the investor is qualified only by opting out (Art. 5 Abs. 1
FIDLEG), the group named in Art. 120 Abs. 4 and 123 Abs. 1. -/
def Investor.optedOut (i : Investor) : Bool :=
  match i.declaration with
  | some (.optOut _ _) => (i.declaration.bind (·.result i.kind)).isSome
  | _ => false

/-- **Art. 120 Abs. 1 KAG.** «Ausländische kollektive Kapitalanlagen müssen von
der FINMA genehmigt werden, bevor sie in der Schweiz nicht qualifizierten
Anlegerinnen und Anlegern angeboten werden.» -/
def approvalRequired (offerees : List Investor) : Bool := offerees.any (!·.qualified)

/-- **Art. 123 Abs. 1 KAG.** A representative for an offer «nicht qualifizierten
Anlegerinnen und Anlegern und in der Schweiz qualifizierten Anlegerinnen und
Anlegern nach Artikel 5 Absatz 1 FIDLEG». -/
def representativeRequired (offerees : List Investor) : Bool :=
  offerees.any fun i => !i.qualified || i.optedOut

/-- **KKV Art. 129a.** Funds offered to opted-out investors «im Rahmen eines auf
Dauer angelegten Anlageberatungsverhältnisses» «müssen die Voraussetzungen von
Artikel 120 Absatz 2 Buchstabe d KAG nicht erfüllen» (a representative and a
paying agent). -/
def kkv129aRelief (offerees : List Investor) (longTermAdvice : Bool) : Bool :=
  longTermAdvice && offerees.all (·.optedOut)

/-- **Finding.** The ordinance relieves an offer to opted-out investors under
long-term advice of the representative condition; the act still requires a
representative for exactly that offer, reserving only treaties (Art. 122). -/
theorem kkv129a_against_kag123 :
    let i : Investor := ⟨.naturalPerson, some (.optOut false 3000000), none, false⟩
    approvalRequired [i] = false ∧ kkv129aRelief [i] true = true ∧
    representativeRequired [i] = true := by
  decide +kernel

/-- An offer to statutory professional clients alone needs neither approval
nor representative. -/
theorem professionals_free (is : List Investor)
    (h : is.all (fun i => i.qualified && !i.optedOut) = true) :
    approvalRequired is = false ∧ representativeRequired is = false := by
  simp only [List.all_eq_true] at h
  refine ⟨?_, ?_⟩
  · rw [approvalRequired, List.any_eq_false]
    intro x hx
    have := h x hx
    cases hq : x.qualified <;> cases ho : x.optedOut <;> simp_all
  · rw [representativeRequired, List.any_eq_false]
    intro x hx
    have := h x hx
    cases hq : x.qualified <;> cases ho : x.optedOut <;> simp_all

/-- Every provision cited in this module is in force. -/
theorem fund_types_provisions_in_force :
    SwissLaw.Gen.KAG.act.allInForce
      [("7", "3"), ("10", "2"), ("10", "3"), ("40", "3"), ("98", "3"), ("110", "1"),
       ("118a", "1"), ("120", "1"), ("120", "4"), ("123", "1")] = true ∧
    SwissLaw.Gen.KKV.act.allInForce [("5", "4"), ("129a", "")] = true := by
  constructor <;> decide +kernel

end SwissLaw.KAG.FundTypes
