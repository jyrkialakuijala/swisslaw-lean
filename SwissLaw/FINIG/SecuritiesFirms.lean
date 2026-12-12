import SwissLaw.Money
import SwissLaw.Gen.FINIG
import SwissLaw.Gen.FINIV

/-!
# Securities firms — FINIG Art. 41–46, FINIV Art. 65–71

ROADMAP 51. The three kinds of securities firm (Art. 41 FINIG), when each is
commercial (FINIV Art. 65), the organisational rules that differ by kind
(FINIV Art. 66–68), the capital of 1.5 million (Art. 69) and the own funds of
firms that keep no client accounts (Art. 70–70a).

Art. 70a Abs. 5 lets subordinated bonds count above 1.5 million of core own
funds. The French text ("à raison de 40 % du montant excédentaire") caps them
at 40 % of the excess; the German («für den darüber liegenden Betrag … zu 40
Prozent») and the Italian ("per l'importo eccedente … in ragione del 40 per
cento") also read as a 40 % weight on the bonds. Both readings are computed.
-/

namespace SwissLaw.FINIG.SecuritiesFirms

open SwissLaw

/-! ## Kinds and commercial activity (Art. 41 FINIG, FINIV Art. 65) -/

/-- **Art. 41 FINIG.** -/
inductive Kind where
  /-- Bst. a: «in eigenem Namen für Rechnung der Kundinnen und Kunden Effekten
  handelt» (client dealer). -/
  | clientDealer
  /-- Bst. b: short-term own-account dealer, mainly in the financial market,
  that endangers its functioning (Ziff. 1), is a trading-venue member (Ziff.
  2) or runs an organised trading facility (Ziff. 3). -/
  | ownAccountDealer
  /-- Bst. c: market maker. -/
  | marketMaker
  deriving Repr, DecidableEq

/-- A client for the count of FINIV Art. 65 Abs. 1–2. -/
inductive Client where
  /-- Abs. 2 Bst. a: banks, securities firms, other supervised entities. -/
  | supervised
  /-- Abs. 2 Bst. b: qualified shareholders and persons linked to them. -/
  | qualifiedShareholder
  /-- Abs. 2 Bst. c: institutional investors with professional treasury. -/
  | institutionalTreasury
  | other
  deriving Repr, DecidableEq

def Client.counts : Client → Bool
  | .other => true
  | _ => false

/-- **FINIV Art. 65 Abs. 1.** A client dealer is commercial «wenn sie direkt oder
indirekt für mehr als 20 Kundinnen und Kunden Konten führen oder Effekten
aufbewahren». -/
def clientDealerCommercial (clients : List Client) : Bool :=
  decide (20 < (clients.filter (·.counts)).length)

/-- **FINIV Art. 65 Abs. 4.** Endangering the functioning of the market (Art. 41
Bst. b Ziff. 1): trades «deren Gesamtvolumen 5 Milliarden Franken pro
Kalenderjahr in der Schweiz überschreiten». -/
def endangersMarket (annualVolumeCH : CHF) : Bool := decide (5000000000 < annualVolumeCH)

/-- **Art. 41 Bst. b FINIG** with FINIV Art. 65 Abs. 4–5. -/
def ownAccountDealer (shortTerm mainlyFinancial : Bool) (annualVolumeCH : CHF)
    (venueMember runsOtf : Bool) : Bool :=
  shortTerm && mainlyFinancial && (endangersMarket annualVolumeCH || venueMember || runsOtf)

/-- Banks and qualified shareholders never make a firm a client dealer, however
many there are. -/
theorem excluded_clients (n : Nat) (cs : List Client) :
    clientDealerCommercial (List.replicate n .supervised ++ cs) = clientDealerCommercial cs := by
  have : (List.replicate n Client.supervised).filter (·.counts) = [] := by
    induction n with
    | zero => rfl
    | succ k ih => simp [List.replicate_succ, Client.counts]
  simp only [clientDealerCommercial, List.filter_append, this, List.nil_append]

/-! ## Organisation (FINIV Art. 66–68) -/

structure Organisation where
  /-- **Art. 66 Abs. 2.** «mindestens zwei Personen». -/
  managers : Nat
  /-- **Art. 66 Abs. 1.** A Swiss-resident representative on one of the organs. -/
  swissRepresentative : Bool
  /-- **Art. 66 Abs. 3.** A separate supervisory body, no member of it on the
  management. -/
  separateBoard : Bool
  /-- **Art. 68 Abs. 4.** An internal audit independent of management. -/
  internalAudit : Bool
  deriving Repr

/-- **FINIV Art. 66 and 68 Abs. 4.** Client dealers and market makers (Art. 41
Bst. a and c) need the separate board and the internal audit; own-account
dealers do not. FINMA relief (Art. 66 Abs. 4, 68 Abs. 5) is not modelled. -/
def Organisation.ok (k : Kind) (o : Organisation) : Bool :=
  decide (2 ≤ o.managers) && o.swissRepresentative &&
    (k == .ownAccountDealer || (o.separateBoard && o.internalAudit))

theorem own_account_lighter :
    Organisation.ok .ownAccountDealer ⟨2, true, false, false⟩ = true ∧
    Organisation.ok .marketMaker ⟨2, true, false, false⟩ = false := by decide

/-! ## Capital and own funds (FINIV Art. 69–70a) -/

/-- **FINIV Art. 69 Abs. 1.** «mindestens 1,5 Millionen Franken … voll
einbezahlt»; Abs. 6: a partnership may instead deposit a security «von
mindestens 1,5 Millionen Franken». -/
def capitalOk (paidIn security : CHF) (partnership finmaAllows : Bool) : Bool :=
  decide (1500000 ≤ paidIn) || (partnership && finmaAllows && decide (1500000 ≤ security))

/-- **FINIV Art. 70 Abs. 1 and 4.** Without own client accounts: «mindestens
einem Viertel der Fixkosten der letzten Jahresrechnung, höchstens aber 20
Millionen Franken»; with them, the ERV applies (`none`). The quarter is rounded
up, as for portfolio managers. -/
def requiredOwnFunds (keepsAccounts : Bool) (fixedCosts : CHF) : Option CHF :=
  if keepsAccounts then none else some (min ((fixedCosts + 3) / 4) 20000000)

/-- The cap is twice that of portfolio managers (Art. 23 Abs. 2 FINIG). -/
theorem cap_twenty_million :
    requiredOwnFunds false 100000000 = some 20000000 ∧
    requiredOwnFunds false 60000000 = some 15000000 := by decide

/-- The components of FINIV Art. 70a. -/
structure OwnFunds where
  /-- Abs. 1 Bst. a–c: capital, open reserves, profit carried forward. -/
  core : CHF
  /-- Bst. d: quarterly profit after the estimated distribution. -/
  quarterProfit : CHF
  /-- Whether a full income statement exists (Abs. 3). -/
  fullIncomeStatement : Bool
  /-- Abs. 4: losses, participations, goodwill and intangibles, DTA. -/
  deductions : CHF
  /-- Bst. e: subordinated bonds repayable only with FINMA's consent. -/
  subordinated : CHF
  deriving Repr

/-- **Abs. 2–4.** Core own funds after deductions; the quarterly profit at 70 %
if a full income statement exists. -/
def OwnFunds.coreNet (o : OwnFunds) : CHF :=
  o.core + (if o.fullIncomeStatement then o.quarterProfit * 7 / 10 else 0) - o.deductions

/-- **Abs. 5**, French reading: bonds count up to 40 % of the excess over
1.5 million. -/
def OwnFunds.eligibleFr (o : OwnFunds) : CHF :=
  let c := o.coreNet
  c + min o.subordinated ((c - 1500000) * 4 / 10)

/-- **Abs. 5**, the other reading of the German and Italian: above 1.5 million
the bonds count at 40 % of their amount, limited to the excess. -/
def OwnFunds.eligibleWeighted (o : OwnFunds) : CHF :=
  let c := o.coreNet
  c + min (o.subordinated * 4 / 10) (c - 1500000)

/-- Below 1.5 million of core own funds no bonds count on either reading. -/
theorem no_bonds_below (o : OwnFunds) (h : o.coreNet ≤ 1500000) :
    o.eligibleFr = o.coreNet ∧ o.eligibleWeighted = o.coreNet := by
  simp only [OwnFunds.eligibleFr, OwnFunds.eligibleWeighted]
  have : o.coreNet - 1500000 = 0 := by omega
  simp [this]

/-- **Finding.** The readings part: 2.5 million of core own funds and 3
million of bonds give 2.9 million under the French text and 3.5 million under
the weighted reading. -/
theorem readings_differ :
    let o : OwnFunds := ⟨2500000, 0, false, 0, 3000000⟩
    o.eligibleFr = 2900000 ∧ o.eligibleWeighted = 3500000 := by decide

/-- Every provision cited in this module is in force. -/
theorem securities_firms_provisions_in_force :
    SwissLaw.Gen.FINIG.act.allInForce [("41", ""), ("44", "1"), ("45", "1"), ("45", "2")] = true ∧
    SwissLaw.Gen.FINIV.act.allInForce
      [("65", "1"), ("65", "2"), ("65", "4"), ("65", "5"), ("66", "1"), ("66", "2"), ("66", "3"),
       ("68", "4"), ("69", "1"), ("69", "6"), ("70", "1"), ("70", "4"), ("70a", "1"), ("70a", "3"),
       ("70a", "4"), ("70a", "5")] = true := by
  constructor <;> decide +kernel

end SwissLaw.FINIG.SecuritiesFirms
