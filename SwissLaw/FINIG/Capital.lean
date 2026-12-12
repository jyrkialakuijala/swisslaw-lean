import SwissLaw.Money
import SwissLaw.Gen.FINIG

/-!
# Gewähr, qualifizierte Beteiligungen, Mindestkapital und Eigenmittel — Art. 11, 22, 23, 28, 36 und 45 FINIG

Source: Bundesgesetz über die Finanzinstitute (Finanzinstitutsgesetz, FINIG)
vom 15. Juni 2018, SR 954.1, version of 1 October 2026.

The requirement of proper business conduct (*Gewähr*) and the reporting of
qualified participations (Art. 11), and the capital the act itself fixes.
The act states a franc amount only for portfolio managers and trustees
(Art. 22 Abs. 1) and their own funds (Art. 23 Abs. 2); for the manager of
collective assets, the fund management company and the securities firm it
leaves the amount to the Federal Council (Art. 28 Abs. 3, 36 Abs. 2, 45 Abs. 3),
whose ordinance is not formalized here.

Whether a person offers «Gewähr», enjoys «einen guten Ruf», has the
«erforderlichen fachlichen Qualifikationen», or can influence the business «auf
andere Weise massgebend» are assessments the caller supplies.
-/

namespace SwissLaw.FINIG.Capital

/-- The financial institutions of Art. 2 Abs. 1 FINIG. -/
inductive Institution where
  | portfolioManager
  | trustee
  | collectiveAssetsManager
  | fundManagement
  | securitiesFirm
  deriving DecidableEq, Repr

/-! ## Gewähr (Art. 11) -/

/-- **Art. 11 Abs. 4 FINIG.** «Als an einem Finanzinstitut qualifiziert
beteiligt gilt, wer an ihm direkt oder indirekt mit mindestens 10 Prozent des
Kapitals oder der Stimmen beteiligt ist oder seine Geschäftstätigkeit auf andere
Weise massgebend beeinflussen kann.»

Shares of capital and votes are in basis points; `influence` is an
*assessment*. -/
structure Holder where
  capital : BasisPoints
  votes : BasisPoints
  influence : Bool := false
  /-- Abs. 3: «einen guten Ruf geniessen» (*assessment*). -/
  goodReputation : Bool := true
  /-- Abs. 3: ensures «dass sich ihr Einfluss nicht zum Schaden einer
  umsichtigen und soliden Geschäftstätigkeit auswirkt» (*assessment*). -/
  soundInfluence : Bool := true
  deriving Repr

def Holder.qualified (h : Holder) : Bool :=
  decide (pct 10 ≤ h.capital) || decide (pct 10 ≤ h.votes) || h.influence

/-- A member of the board or of the management. All fields are *assessments*. -/
structure Manager where
  /-- Abs. 1: «Gewähr für eine einwandfreie Geschäftstätigkeit». -/
  gewaehr : Bool
  /-- Abs. 2: «einen guten Ruf geniessen». -/
  goodReputation : Bool
  /-- Abs. 2: «die für die Funktion erforderlichen fachlichen Qualifikationen». -/
  qualified : Bool
  deriving Repr

/-- **Art. 11 Abs. 1–3 FINIG.**

Abs. 1: «Das Finanzinstitut und die mit der Verwaltung und Geschäftsführung des
Finanz-instituts betrauten Personen müssen Gewähr für eine einwandfreie
Geschäftstätigkeit bieten.»

Abs. 2: «Die mit der Verwaltung und Geschäftsführung des Finanzinstituts
betrauten Personen müssen zudem einen guten Ruf geniessen und die für die
Funktion erforderlichen fachlichen Qualifikationen aufweisen.»

Abs. 3: «Die an einem Finanzinstitut qualifiziert Beteiligten müssen ebenfalls
einen guten Ruf geniessen und gewährleisten, dass sich ihr Einfluss nicht zum
Schaden einer umsichtigen und soliden Geschäftstätigkeit auswirkt.»

This is a licence condition (Art. 7 Abs. 1); once it is no longer met, the
FINMA withdraws the licence under Art. 37 Abs. 1 FINMAG. -/
def gewaehrMet (institution : Bool) (managers : List Manager) (holders : List Holder) : Bool :=
  institution &&
  managers.all (fun m => m.gewaehr && m.goodReputation && m.qualified) &&
  (holders.filter Holder.qualified).all (fun h => h.goodReputation && h.soundInfluence)

/-- A holder below 10 % of capital and votes and without significant influence
is irrelevant to Gewähr, whatever their reputation. -/
theorem small_holder_irrelevant (inst : Bool) (ms : List Manager) (hs : List Holder) (h : Holder)
    (hc : h.capital < pct 10) (hv : h.votes < pct 10) (hi : h.influence = false) :
    gewaehrMet inst ms (h :: hs) = gewaehrMet inst ms hs := by
  have h1 : decide (pct 10 ≤ h.capital) = false := by
    rw [decide_eq_false_iff_not]; simp only [pct] at *; omega
  have h2 : decide (pct 10 ≤ h.votes) = false := by
    rw [decide_eq_false_iff_not]; simp only [pct] at *; omega
  have : h.qualified = false := by simp only [Holder.qualified, h1, h2, hi]; rfl
  simp [gewaehrMet, this]

/-- The requirements on managers are cumulative: one manager lacking
qualifications breaks Gewähr even if all have proper conduct and good repute. -/
theorem one_unqualified_manager (inst : Bool) (ms : List Manager) (hs : List Holder) :
    gewaehrMet inst (⟨true, true, false⟩ :: ms) hs = false := by
  simp [gewaehrMet]

/-- The thresholds of Art. 11 Abs. 5 (in basis points). -/
def reportThresholds : List BasisPoints := [pct 10, pct 20, pct 33, pct 50]

/-- The threshold `t` is «erreicht, über- oder unterschritten» by a holding moving
from `old` to `new`: it reaches or exceeds it from below, or falls below it. -/
def crosses (old new t : BasisPoints) : Bool :=
  decide (old < t ∧ t ≤ new) || decide (new < t ∧ t ≤ old)

/-- **Art. 11 Abs. 5–7 FINIG.**

Abs. 5: «Jede Person hat der FINMA Meldung zu erstatten, bevor sie direkt oder
indirekt eine qualifizierte Beteiligung nach Absatz 4 an einem Finanzinstitut
erwirbt oder veräussert. Diese Meldepflicht besteht auch, wenn eine
qualifizierte Beteiligung so vergrössert oder verkleinert wird, dass die
Schwellen von 20, 33 oder 50 Prozent des Kapitals oder der Stimmen erreicht,
über- oder unterschritten werden.»

Abs. 7: «Ausgenommen von den Absätzen 5 und 6 sind Vermögensverwalter und
Trustees.»

Reading adopted [FINIG Art. 11 Abs. 5]: acquiring or disposing of a qualified participation by
holding is crossing 10 % of capital or votes (Abs. 4); a change in significant
influence alone is also caught (`influenceChanged`, *assessment*). -/
def mustReport (i : Institution) (oldCap newCap oldVotes newVotes : BasisPoints)
    (influenceChanged : Bool := false) : Bool :=
  i != .portfolioManager && i != .trustee &&
  (influenceChanged ||
   reportThresholds.any fun t => crosses oldCap newCap t || crosses oldVotes newVotes t)

/-- Abs. 7: no reporting duty at portfolio managers and trustees. -/
theorem pm_trustee_exempt (oc nc ov nv : BasisPoints) (ic : Bool) :
    mustReport .portfolioManager oc nc ov nv ic = false ∧
    mustReport .trustee oc nc ov nv ic = false := by
  simp [mustReport]

/-- Acquiring and disposing are treated alike: the duty is symmetric in the
direction of the change. -/
theorem report_symmetric (i : Institution) (oc nc ov nv : BasisPoints) (ic : Bool) :
    mustReport i oc nc ov nv ic = mustReport i nc oc nv ov ic := by
  have hc : ∀ a b t, crosses a b t = crosses b a t := by
    intro a b t; simp only [crosses]; rw [Bool.or_comm]
  simp only [mustReport, hc oc nc, hc ov nv]

/-- Without any threshold crossed, there is nothing to report. -/
theorem no_crossing_no_report (i : Institution) (cap votes : BasisPoints) :
    mustReport i cap cap votes votes = false := by
  have : ∀ a t, crosses a a t = false := by intro a t; simp [crosses]
  simp [mustReport, this, reportThresholds]

/-- Holder X at Securities Firm A: 9 % → 15 % must be reported (qualified
participation acquired), 15 % → 19 % need not, 19 % → 20 % must, 33 % → 32,99 %
must (threshold fallen below). At Portfolio Manager B nothing is reported. -/
example :
    mustReport .securitiesFirm 900 1500 0 0 = true ∧
    mustReport .securitiesFirm 1500 1900 0 0 = false ∧
    mustReport .securitiesFirm 1900 2000 0 0 = true ∧
    mustReport .securitiesFirm 3300 3299 0 0 = true ∧
    mustReport .portfolioManager 900 6000 0 0 = false := by decide

/-! ## Minimum capital and own funds -/

/-- **Minimum capital stated in the act.**

* **Art. 22 Abs. 1** «Das Mindestkapital von Vermögensverwaltern und Trustees
  muss 100 000 Franken betragen und bar einbezahlt sein. Es ist dauernd
  einzuhalten.»
* **Art. 28 Abs. 1 and 3** (manager of collective assets): «Verwalter von
  Kollektivvermögen müssen über das verlangte Mindestkapital verfügen.» «Der
  Bundesrat regelt die Höhe des Mindestkapitals und der Sicherheiten.»
* **Art. 36** (fund management company): «Die Fondsleitung muss über das
  verlangte Mindestkapital verfügen.» «Der Bundesrat regelt die Höhe des
  Mindestkapitals.»
* **Art. 45 Abs. 1 and 3** (securities firm): «Wertpapierhäuser müssen über das
  verlangte Mindestkapital verfügen.» «Der Bundesrat regelt die Höhe des
  Mindestkapitals und der Sicherheiten.»

`none`: the act delegates the amount to the Federal Council. -/
def statutoryMinimumCapital : Institution → Option CHF
  | .portfolioManager | .trustee => some 100000
  | _ => none

/-- How the capital must be paid in. Art. 22 Abs. 1: «bar einbezahlt»;
Art. 28 Abs. 1, 36 Abs. 1, 45 Abs. 1: «vollständig einbezahlt». -/
inductive PaidIn where
  | inCash
  | inFull
  deriving DecidableEq, Repr

def paidIn : Institution → PaidIn
  | .portfolioManager | .trustee => .inCash
  | _ => .inFull

/-- **Art. 28 Abs. 2 and 45 Abs. 2 FINIG.** «Die FINMA kann Verwaltern von
Kollektivvermögen in Form von Personengesellschaften erlauben, anstelle des
Mindestkapitals angemessene Sicherheiten zu leisten.» The same for
«Wertpapierhäusern in Form von Personengesellschaften». Art. 36 has no such
rule (and Art. 33 Abs. 1 requires the fund management company to be «eine
Aktiengesellschaft»); Art. 22 Abs. 2 requires securities or insurance *in
addition* («überdies») to the capital, not instead of it. -/
def securitiesMayReplaceCapital (i : Institution) (partnership : Bool) : Bool :=
  partnership && (i == .collectiveAssetsManager || i == .securitiesFirm)

/-- The act fixes an amount only for portfolio managers and trustees. -/
theorem amount_only_for_pm_trustee (i : Institution) (a : CHF)
    (h : statutoryMinimumCapital i = some a) :
    (i = .portfolioManager ∨ i = .trustee) ∧ a = 100000 := by
  cases i <;> simp_all [statutoryMinimumCapital]

/-- Where capital may be replaced by securities, the act leaves its amount to
the ordinance. -/
theorem replaceable_only_where_delegated (i : Institution) (p : Bool)
    (h : securitiesMayReplaceCapital i p = true) : statutoryMinimumCapital i = none := by
  cases i <;> simp_all [securitiesMayReplaceCapital, statutoryMinimumCapital]

/-- Whether the capital of a portfolio manager or trustee meets Art. 22 Abs. 1:
at least 100 000 francs, paid in cash. Reading adopted [FINIG Art. 22 Abs. 1]: «muss 100 000 Franken
betragen» is a floor, not an exact amount. -/
def pmCapitalOk (paidInCash : CHF) : Bool := decide (100000 ≤ paidInCash)

/-- **Art. 23 Abs. 2 FINIG.** «Die Eigenmittel müssen stets mindestens einen
Viertel der Fixkosten der letzten Jahresrechnung, bis höchstens 10 Millionen
Franken betragen.»

Reading adopted [FINIG Art. 23 Abs. 2]: the 10 million cap limits the requirement, not the own funds
held; a quarter is rounded up to the next franc. -/
def requiredOwnFunds (fixedCosts : CHF) : CHF := min (rateOfCeil 2500 fixedCosts) 10000000

def ownFundsOk (ownFunds fixedCosts : CHF) : Bool := decide (requiredOwnFunds fixedCosts ≤ ownFunds)

/-- More fixed costs never lower the requirement. -/
theorem requiredOwnFunds_mono (a b : CHF) (h : a ≤ b) : requiredOwnFunds a ≤ requiredOwnFunds b := by
  simp only [requiredOwnFunds, rateOfCeil]
  have : (2500 * a + 9999) / 10000 ≤ (2500 * b + 9999) / 10000 :=
    Nat.div_le_div_right (by omega)
  omega

/-- The cap binds from 40 million francs of fixed costs; because the quarter is
rounded up, it is in fact reached from 39 999 997 francs. -/
theorem cap_binds_iff (f : CHF) : requiredOwnFunds f = 10000000 ↔ 39999997 ≤ f := by
  simp only [requiredOwnFunds, rateOfCeil]
  omega

/-- Below the cap the requirement is the quarter of the fixed costs. -/
theorem quarter_below_cap (f : CHF) (h : f < 40000000) :
    requiredOwnFunds f = (f + 3) / 4 := by
  simp only [requiredOwnFunds, rateOfCeil]
  omega

/-- **Finding.** Art. 23 Abs. 2 and Art. 22 Abs. 1 are separate floors: a small
portfolio manager with 200 000 francs of fixed costs needs only 50 000 francs
of own funds but must still hold 100 000 francs of cash-paid capital. The text
does not say how the two relate. -/
example : requiredOwnFunds 200000 = 50000 ∧ statutoryMinimumCapital .portfolioManager = some 100000 := by
  decide

/-- Trustee C with 1 000 001 francs of fixed costs needs 250 001 francs (rounded
up); Portfolio Manager D with 60 million needs 10 million. -/
example :
    requiredOwnFunds 1000001 = 250001 ∧ requiredOwnFunds 60000000 = 10000000 ∧
    ownFundsOk 250000 1000001 = false := by decide

/-- Every provision formalized in this module is in force in the generated
structure of FINIG. -/
theorem capital_provisions_in_force :
    Gen.FINIG.act.allInForce
      [("2", "1"), ("7", "1"), ("11", "1"), ("11", "2"), ("11", "3"), ("11", "4"),
       ("11", "5"), ("11", "7"), ("22", "1"), ("22", "2"), ("23", "2"), ("28", "1"),
       ("28", "2"), ("28", "3"), ("33", "1"), ("36", "1"), ("36", "2"), ("45", "1"),
       ("45", "2"), ("45", "3")] = true := by
  decide +kernel

end SwissLaw.FINIG.Capital
