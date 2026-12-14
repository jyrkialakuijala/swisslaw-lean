import SwissLaw.Money
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA
import SwissLaw.Gen.Upcoming2027.LiqV

/-!
# Operative deposits and derivative netting — LiqV-FINMA Art. 56 Abs. 1–3, Art. 64

ROADMAP 38 and 39 (LiqV-FINMA, in force from 1 January 2027).

* Art. 56 Abs. 1: the five conditions for operative deposits of business and
  wholesale clients; Abs. 2: deposits of other Swiss banks by agreement; Abs. 3
  sentence 2: demand deposits of other banks are non-operative. The shares of
  Abs. 6 for banks of categories 4 and 5 are in `SwissLaw.LiqV.Lcr`.
* Art. 64: the net outflow from derivatives (Anhang 2 Ziff. 5.1 LiqV), netted
  per counterparty where Abs. 2 Bst. a allows.

Finding: Abs. 2 makes the deposits of another Swiss bank operative if both banks
agree so by contract; Abs. 3 sentence 2 requires every institution providing
the services of Anhang 1a Bst. A Ziff. 2 LiqV (which includes «Annahme von
Einlagen», so every bank) to record the demand deposits of other Swiss banks as
non-operative. For a demand deposit under such an agreement the two disagree.
Abs. 6 Bst. c, for banks of categories 4 and 5, excepts Abs. 2 agreements
expressly; Abs. 3 does not. See `abs2_abs3_conflict`.
-/

namespace SwissLaw.LiqV.Operative

/-! ## Operative deposits (Art. 56 Abs. 1) -/

/-- A deposit of a business or wholesale client. -/
structure Deposit where
  /-- «aus Clearing-Beziehungen, Depotbank- oder Cash-Management-Dienstleistungen». -/
  fromServices : Bool
  /-- Bst. a: an established relationship on which the depositor depends to a
  material degree. -/
  establishedDependent : Bool
  /-- Bst. b: prime brokerage or correspondent banking. -/
  primeOrCorrespondent : Bool
  /-- Bst. c: the depositor cannot withdraw within 30 days without harm to its
  operations. -/
  cannotWithdraw : Bool
  /-- Bst. d: a legally binding agreement. -/
  bindingAgreement : Bool
  /-- Bst. e: designated accounts, priced to give no incentive to hold excess. -/
  designatedNoIncentive : Bool
  deriving Repr, DecidableEq

/-- **Art. 56 Abs. 1 LiqV-FINMA.** -/
def operativeAbs1 (d : Deposit) : Bool :=
  d.fromServices && d.establishedDependent && !d.primeOrCorrespondent && d.cannotWithdraw &&
    d.bindingAgreement && d.designatedNoIncentive

/-- Correspondent banking is never operative. -/
theorem correspondent_not_operative (d : Deposit) (h : d.primeOrCorrespondent = true) :
    operativeAbs1 d = false := by
  simp [operativeAbs1, h]

/-! ## Deposits of other banks (Art. 56 Abs. 2 and Abs. 3 sentence 2) -/

/-- A deposit placed by another bank. -/
structure BankDeposit where
  /-- The depositor is a Swiss bank. -/
  swiss : Bool
  /-- A foreign bank from a state that has introduced the LCR under the Basel
  standard. -/
  foreignWithLcr : Bool
  /-- A demand deposit («Sichteinlage»). -/
  demand : Bool
  /-- Abs. 2: «beide Banken vertraglich vereinbart haben, dass die Einlagen als
  operativ zu kategorisieren sind». -/
  agreedOperative : Bool
  deriving Repr, DecidableEq

/-- **Art. 56 Abs. 2.** «Einlagen anderer Schweizer Banken gelten als operativ,
wenn beide Banken vertraglich vereinbart haben …» -/
def operativeAbs2 (d : BankDeposit) : Bool := d.swiss && d.agreedOperative

/-- **Art. 56 Abs. 3 Satz 2.** Institutions providing the services of Anhang 1a
Bst. A Ziff. 2 LiqV «müssen Sichteinlagen von anderen inländischen Banken oder
von ausländischen Banken aus Staaten, die die LCR … eingeführt haben, bei der
Ermittlung der operativen Einlagen als nicht-operativ erfassen». `providesBanking`:
the reporting bank provides such services (every bank accepts deposits). -/
def nonOperativeAbs3 (providesBanking : Bool) (d : BankDeposit) : Bool :=
  providesBanking && d.demand && (d.swiss || d.foreignWithLcr)

/-- **The conflict.** A demand deposit of a Swiss bank under an Abs. 2 agreement
is operative by Abs. 2 and non-operative by Abs. 3. -/
theorem abs2_abs3_conflict :
    let d : BankDeposit := ⟨true, false, true, true⟩
    operativeAbs2 d = true ∧ nonOperativeAbs3 true d = true := by decide

/-- Reading adopted [LiqV-FINMA Art. 56 Abs. 2; LiqV-FINMA Art. 56 Abs. 3]: Abs. 3 sentence 2, the narrower rule (demand deposits),
prevails; Abs. 2 then governs the other deposits of Swiss banks. -/
def bankDepositOperative (providesBanking : Bool) (d : BankDeposit) : Bool :=
  operativeAbs2 d && !nonOperativeAbs3 providesBanking d

/-- Under the reading, an agreement makes only term deposits operative. -/
theorem agreement_only_term (d : BankDeposit) (h : bankDepositOperative true d = true) :
    d.demand = false := by
  cases hd : d.demand
  · rfl
  · simp [bankDepositOperative, operativeAbs2, nonOperativeAbs3, hd] at h
    rw [h.1.1] at h; simp at h

/-! ## Derivative flows (Art. 64) -/

/-- **Art. 64 Abs. 2 Bst. a.** Flows with one counterparty may be netted if «1.
eine gültige Netting-Rahmenvereinbarung vorhanden ist; 2. es sich um
Fremdwährungsderivate handelt, die den gleichzeitigen Austausch des Nominalwerts
vorsehen; oder 3. im Fall von LCR in Franken die Zu- und Abflüsse am gleichen
Tag abgewickelt werden und der gleichzeitige Austausch des Nominalwerts
vorgesehen ist.» -/
def nettable (masterAgreement fxSimultaneous chfLcr sameDaySimultaneous : Bool) : Bool :=
  masterAgreement || fxSimultaneous || (chfLcr && sameDaySimultaneous)

/-- **Art. 64 Abs. 2 Bst. b.** An option is assumed exercised if it has a
positive replacement value for the buyer and exercise is contractually possible. -/
def exercised (positiveValueForBuyer exercisable : Bool) : Bool :=
  positiveValueForBuyer && exercisable

/-- The derivative flows with one counterparty within 30 days, after Abs. 2 Bst.
b–d (options as exercised; no flows from changes in market value or collateral
valuation; flows on HQLA-collateralised derivatives net of the collateral
inflow). -/
structure Counterparty where
  inflows : CHF
  outflows : CHF
  nettable : Bool
  deriving Repr, DecidableEq

/-- The net outflow with one counterparty: netted if allowed, gross otherwise. -/
def Counterparty.netOut (c : Counterparty) : CHF :=
  if c.nettable then c.outflows - c.inflows else c.outflows

def Counterparty.netIn (c : Counterparty) : CHF :=
  if c.nettable then c.inflows - c.outflows else c.inflows

/-- **Art. 64 Abs. 1–2.** The net outflow from derivatives (Anhang 2 Ziff. 5.1
LiqV): the sum over counterparties. -/
def netOutflow (cs : List Counterparty) : CHF := (cs.map Counterparty.netOut).foldr (· + ·) 0

/-- The matching net inflow (Anhang 3 Ziff. 6.1 LiqV). -/
def netInflow (cs : List Counterparty) : CHF := (cs.map Counterparty.netIn).foldr (· + ·) 0

def grossOutflow (cs : List Counterparty) : CHF := (cs.map (·.outflows)).foldr (· + ·) 0
def grossInflow (cs : List Counterparty) : CHF := (cs.map (·.inflows)).foldr (· + ·) 0

/-- Netting never raises the outflow. -/
theorem net_le_gross (cs : List Counterparty) : netOutflow cs ≤ grossOutflow cs := by
  induction cs with
  | nil => exact Nat.le_refl _
  | cons c cs ih =>
    simp only [netOutflow, grossOutflow, List.map_cons, List.foldr_cons] at *
    have : c.netOut ≤ c.outflows := by unfold Counterparty.netOut; split <;> omega
    omega

/-- **No netting across counterparties**: the outflow is never less than the
overall net. -/
theorem net_ge_overall (cs : List Counterparty) :
    grossOutflow cs - grossInflow cs ≤ netOutflow cs := by
  induction cs with
  | nil => exact Nat.zero_le _
  | cons c cs ih =>
    simp only [netOutflow, grossOutflow, grossInflow, List.map_cons, List.foldr_cons] at *
    have : c.outflows - c.inflows ≤ c.netOut := by unfold Counterparty.netOut; split <;> omega
    omega

/-- Two counterparties under master agreements, one paying 100 and receiving 60,
the other paying 20 and receiving 50: net outflow 40, not 10. -/
example : netOutflow [⟨60, 100, true⟩, ⟨50, 20, true⟩] = 40 := by decide
example : netInflow [⟨60, 100, true⟩, ⟨50, 20, true⟩] = 30 := by decide

/-- Every provision cited in this module is in force from 2027. -/
theorem operative_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.LiqV_FINMA.act.allInForce
      [("56", "1"), ("56", "2"), ("56", "3"), ("56", "6"), ("64", "1"), ("64", "2")] = true := by
  decide +kernel

/-! ## The point Abs. 3 and Abs. 6 Bst. c cite (ROADMAP 121)

Abs. 3 cites the services «nach Anhang 1a Buchstabe A Ziffer 2 LiqV», Abs. 6 Bst. c those
«nach Anhang 1a Ziffer 2 LiqV»; the French and Italian texts differ in the same way. Anhang 1a
of the LiqV of 2027 has three parts: A, with its numbered points, and B and C, which are a
sentence each. Every numbered point stands in part A, so «Ziffer 2» without the letter can
name no other point than «Buchstabe A Ziffer 2»: the two citations are written differently
and mean the same. -/

/-- The points of Anhang 1a LiqV (2027), in order: part A, its points, then parts B and C. -/
theorem annex1a_points :
    ((SwissLaw.Gen.Upcoming2027.LiqV.act.annexes.find? (·.id == "Anhang 1a")).map fun a => a.subs.map (·.1)) =
      some ["A", "1", "1.1", "1.1.1", "1.1.2", "1.2", "2", "2.1", "2.2", "2.3", "2.4", "2.5", "2.6",
        "2.6.1", "2.6.2", "2.6.3", "2.6.4", "2.6.5", "2.6.6", "2.7", "2.8", "2.9", "2.10", "B", "C"] := by
  decide +kernel

/-- Both citations name a point in force in the LiqV of 2027. -/
theorem annex1a_point2_in_force :
    SwissLaw.Gen.Upcoming2027.LiqV.act.allInForce [("Anhang 1a", "A"), ("Anhang 1a", "2")] = true := by
  decide +kernel

end SwissLaw.LiqV.Operative
