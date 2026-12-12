import SwissLaw.Money
import SwissLaw.Gen.BankG

/-!
# Massnahmen bei Insolvenzgefahr — Art. 25–33 BankG

The protective measures, the restructuring and the bankruptcy of a bank as an
ordered procedure with the conditions of each step (ROADMAP 10):

1. the triggers of Art. 25 and what the FINMA may then order;
2. the restructuring plan: its requirements (Art. 30c), its approval
   (Art. 31), its rejection by creditors (Art. 31a), when it takes effect
   (Art. 31d), and the bankruptcy that follows a failed restructuring
   (Art. 33);
3. the order of the bail-in (Art. 30b Abs. 5, 7 and 8): which claims are
   converted or reduced, in which order, and before which nothing may be
   touched.

What the FINMA judges («begründete Besorgnis», «begründete Aussicht») is an
input, marked *assessment*.
-/

namespace SwissLaw.BankG.Resolution

/-! ## Triggers and measures — Art. 25, 26, 28, 33 -/

/-- The situation of a bank, as the FINMA judges it. -/
structure Situation where
  /-- *Assessment*: «begründete Besorgnis, dass eine Bank überschuldet ist». -/
  overindebted : Bool
  /-- *Assessment*: «ernsthafte Liquiditätsprobleme». -/
  liquidityProblems : Bool
  /-- The bank misses the capital requirements «nach Ablauf einer von der
  FINMA festgesetzten Frist». -/
  capitalBreachAfterDeadline : Bool
  /-- *Assessment* (Art. 28 Abs. 1): «begründeter Aussicht auf Sanierung der
  Bank oder auf Weiterführung einzelner Bankdienstleistungen». -/
  prospectOfRestructuring : Bool
  /-- A restructuring was tried and failed (Art. 33 Abs. 1). -/
  restructuringFailed : Bool := false
  deriving DecidableEq, Repr

/-- The measures of Art. 25 Abs. 1. -/
inductive Measure
  /-- Bst. a: «Schutzmassnahmen nach Artikel 26». -/
  | protective
  /-- Bst. b: «ein Sanierungsverfahren nach den Artikeln 28–32». -/
  | restructuring
  /-- Bst. c: «die Konkursliquidation der Bank (Bankenkonkurs)». -/
  | bankruptcy
  deriving DecidableEq, Repr

/-- **Art. 25 Abs. 1 BankG.** One of the three triggers. -/
def Situation.triggered (s : Situation) : Bool :=
  s.overindebted || s.liquidityProblems || s.capitalBreachAfterDeadline

/-- The measures the FINMA may order.

- **Art. 25 Abs. 1**: none without a trigger.
- **Art. 25 Abs. 2**: «Die Schutzmassnahmen können selbständig oder in
  Verbindung mit einer Sanierung oder Konkursliquidation angeordnet werden.»
- **Art. 28 Abs. 1**: restructuring only with a prospect of it.
- **Art. 33 Abs. 1**: «Besteht keine Aussicht auf Sanierung oder ist diese
  gescheitert», bankruptcy.

Reading adopted [BankG Art. 28 Abs. 1; BankG Art. 33 Abs. 1]: restructuring and bankruptcy exclude each other at one time:
the prospect of Art. 28 is exactly what Art. 33 requires to be absent. -/
def available (s : Situation) : List Measure :=
  if !s.triggered then []
  else if s.prospectOfRestructuring && !s.restructuringFailed then [.protective, .restructuring]
  else [.protective, .bankruptcy]

theorem nothing_without_trigger (s : Situation) (h : s.triggered = false) :
    available s = [] := by simp [available, h]

theorem protective_always_available (s : Situation) (h : s.triggered = true) :
    Measure.protective ∈ available s := by
  unfold available; simp [h]; split <;> simp

theorem not_both (s : Situation) :
    ¬ (Measure.restructuring ∈ available s ∧ Measure.bankruptcy ∈ available s) := by
  unfold available; split
  · simp
  · split <;> simp

/-! ## The restructuring plan — Art. 30c, 31, 31a, 31d -/

/-- A restructuring plan, as far as its approval turns on it. -/
structure Plan where
  /-- *Assessment* (Art. 30c Abs. 1 Bst. a): prudent valuation and estimate. -/
  prudentValuation : Bool
  /-- *Assessment* (Bst. b): «stellt Gläubiger voraussichtlich wirtschaftlich
  nicht schlechter als die sofortige Eröffnung des Bankenkonkurses». -/
  noCreditorWorseOff : Bool
  /-- *Assessment* (Bst. c): creditors before owners, and the ranking of creditors. -/
  respectsRanking : Bool
  /-- *Assessment* (Bst. d): the connections among assets, liabilities and contracts. -/
  respectsConnections : Bool
  /-- *Assessment* (Art. 31 Abs. 3): the creditors worse off are «angemessen
  entschädigt». -/
  adequatelyCompensated : Bool := false
  /-- The plan interferes with creditors' rights (Art. 31a Abs. 1). -/
  touchesCreditors : Bool
  deriving DecidableEq, Repr

/-- **Art. 31 Abs. 1 and 3 BankG.** «Die FINMA genehmigt den Sanierungsplan,
wenn er die Anforderungen nach Artikel 30c erfüllt.» For a systemically
important bank, Bst. b may be departed from if the creditors are adequately
compensated. «Die Zustimmung der Eigner ist nicht notwendig» (Abs. 2): owners
have no input here. -/
def Plan.approvable (p : Plan) (systemic : Bool) : Bool :=
  p.prudentValuation && p.respectsRanking && p.respectsConnections &&
    (p.noCreditorWorseOff || (systemic && p.adequatelyCompensated))

/-- The outcome of a restructuring plan. -/
inductive Outcome
  | notApproved
  /-- Approved; the creditors may reject within the period the FINMA sets. -/
  | awaitingCreditors
  /-- In effect (Art. 31d Abs. 1). -/
  | inEffect
  /-- Rejected by creditors; bankruptcy follows (Art. 31a Abs. 2). -/
  | bankruptcy
  deriving DecidableEq, Repr

/-- **Art. 31a and 31d BankG.** `rejecting` and `classThree` are the claims of
the third class (Art. 219 Abs. 4 SchKG) of the rejecting creditors and of all
creditors, from the books; `periodOver` says the rejection period has run.

- Art. 31a Abs. 2: rejection by creditors holding «betragsmässig mehr als die
  Hälfte» of those claims leads to bankruptcy;
- Abs. 3: not for systemically important banks;
- Art. 31d Abs. 1: a plan takes effect on approval (systemic) or when the
  period runs out unused (others). -/
def outcome (p : Plan) (systemic : Bool) (rejecting classThree : CHF) (periodOver : Bool) :
    Outcome :=
  if !p.approvable systemic then .notApproved
  else if systemic || !p.touchesCreditors then .inEffect
  else if classThree < 2 * rejecting then .bankruptcy
  else if periodOver then .inEffect
  else .awaitingCreditors

/-- Creditors cannot stop the restructuring of a systemically important bank. -/
theorem systemic_no_veto (p : Plan) (h : p.approvable true = true) (r c : CHF) (o : Bool) :
    outcome p true r c o = .inEffect := by
  simp [outcome, h]

/-- Exactly half is not «mehr als die Hälfte». -/
example : outcome ⟨true, true, true, true, false, true⟩ false 50 100 true = .inEffect := by decide
example : outcome ⟨true, true, true, true, false, true⟩ false 51 100 true = .bankruptcy := by decide
/-- A plan that leaves creditors worse off is approvable only for a systemic
bank, and only with compensation. -/
example : (⟨true, false, true, true, true, true⟩ : Plan).approvable false = false := by decide
example : (⟨true, false, true, true, true, true⟩ : Plan).approvable true = true := by decide

/-! ## The bail-in — Art. 30b -/

/-- The ranks of Art. 30b Abs. 7, in their order. -/
inductive Rank
  /-- «nachrangige Forderungen». -/
  | subordinated
  /-- «Forderungen, die auf Schuldinstrumenten zur Verlusttragung bei
  Insolvenzmassnahmen (Bail-in-Bonds) basieren». -/
  | bailInBonds
  /-- «übrige Forderungen, mit Ausnahme der Einlagen». -/
  | other
  /-- «Einlagen». -/
  | deposits
  deriving DecidableEq, Repr

/-- Claims of one rank: their amount after the exclusions of Abs. 3 (privileged
claims of the first and second class, secured and set-off claims to that
extent, claims the bank was allowed to incur during the measures) and Abs. 4. -/
structure Tranche where
  rank : Rank
  amount : CHF
  deriving DecidableEq, Repr

/-- **Art. 30b Abs. 5 BankG.** Conversion and reduction of claims are possible
only once the contingent convertible capital is fully converted, the bonds
with write-off fully written off (Bst. a), and «das Gesellschaftskapital
vollständig herabgesetzt wird» (Bst. b). -/
structure Preconditions where
  contingentCapitalConverted : Bool
  writeOffBondsReduced : Bool
  shareCapitalWrittenDown : Bool
  deriving DecidableEq, Repr

def Preconditions.met (p : Preconditions) : Bool :=
  p.contingentCapitalConverted && p.writeOffBondsReduced && p.shareCapitalWrittenDown

/-- **Art. 30b Abs. 7 BankG.** The amount converted or reduced in each tranche
to cover `need`, taken tranche by tranche in the order of the list. Zero
everywhere if the preconditions of Abs. 5 are not met. -/
def bailIn (pre : Preconditions) (need : CHF) (tranches : List Tranche) : List CHF :=
  if !pre.met then tranches.map fun _ => 0 else go need tranches
where
  go : CHF → List Tranche → List CHF
    | _, [] => []
    | n, t :: ts => min n t.amount :: go (n - min n t.amount) ts

/-- The order of Abs. 7 as a rank number. -/
def Rank.order : Rank → Nat
  | .subordinated => 0 | .bailInBonds => 1 | .other => 2 | .deposits => 3

/-- The tranches are in the order of Abs. 7. -/
def ordered (ts : List Tranche) : Bool :=
  (ts.zip ts.tail).all fun (a, b) => a.rank.order ≤ b.rank.order

/-- **Art. 30b Abs. 8 BankG.** Bail-in bonds issued to third parties by a group
parent fall into the rank of Bst. c (other claims) «soweit die übrigen
Forderungen, die in denselben Rang fallen, 5 Prozent des Nominalwerts der
gesamthaft anrechenbaren Bail-in-Bonds nicht übersteigen»; the other claims are
then excluded. The tranches of a group parent's bail-in. -/
def parentTranches (subordinated bailInBonds other deposits : CHF) : List Tranche :=
  if 100 * other ≤ 5 * bailInBonds then
    [⟨.subordinated, subordinated⟩, ⟨.other, bailInBonds⟩, ⟨.deposits, deposits⟩]
  else
    [⟨.subordinated, subordinated⟩, ⟨.bailInBonds, bailInBonds⟩, ⟨.other, other⟩,
     ⟨.deposits, deposits⟩]

/-- Nothing is taken beyond the need. -/
theorem go_sum_le (n : CHF) (ts : List Tranche) : (bailIn.go n ts).sum ≤ n := by
  induction ts generalizing n with
  | nil => simp [bailIn.go]
  | cons t ts ih =>
    simp only [bailIn.go, List.sum_cons]
    have := ih (n - min n t.amount)
    omega

/-- No tranche loses more than it holds. -/
theorem go_le_amount (n : CHF) (ts : List Tranche) :
    ∀ p ∈ (bailIn.go n ts).zip ts, p.1 ≤ p.2.amount := by
  induction ts generalizing n with
  | nil => simp [bailIn.go]
  | cons t ts ih =>
    intro p hp
    simp only [bailIn.go, List.zip_cons_cons, List.mem_cons] at hp
    rcases hp with h | h
    · subst h; exact Nat.min_le_right _ _
    · exact ih _ p h

/-- A later tranche is touched only once the earlier one is exhausted. -/
theorem go_next_untouched (n : CHF) (t u : Tranche) (ts : List Tranche) (h : n ≤ t.amount) :
    (bailIn.go n (t :: u :: ts)).tail.head? = some 0 := by
  simp [bailIn.go, Nat.min_eq_left h]

/-- A bank needing CHF 900 million: subordinated claims of 200, bail-in bonds of
500, other claims of 1 000, deposits of 5 000. The deposits are untouched. -/
example :
    bailIn ⟨true, true, true⟩ 900
      [⟨.subordinated, 200⟩, ⟨.bailInBonds, 500⟩, ⟨.other, 1000⟩, ⟨.deposits, 5000⟩]
      = [200, 500, 200, 0] := by decide

/-- Without the full write-down of the share capital, nothing is converted. -/
example :
    bailIn ⟨true, true, false⟩ 900
      [⟨.subordinated, 200⟩, ⟨.bailInBonds, 500⟩] = [0, 0] := by decide

/-- A group parent with other claims of 20 against bail-in bonds of 1 000
(2 %, within 5 %): the bonds move into the rank of other claims, and those
other claims drop out. -/
example : (parentTranches 100 1000 20 0).map (·.rank) = [.subordinated, .other, .deposits] := by
  decide
example : ordered (parentTranches 100 1000 60 0) = true := by decide

/-- Every provision cited in this module is in force. -/
theorem resolution_provisions_in_force :
    SwissLaw.Gen.BankG.act.allInForce
      [("25", "1"), ("25", "2"), ("26", "1"), ("28", "1"), ("30b", "3"), ("30b", "4"),
       ("30b", "5"), ("30b", "7"), ("30b", "8"), ("30c", "1"), ("31", "1"), ("31", "2"),
       ("31", "3"), ("31a", "1"), ("31a", "2"), ("31a", "3"), ("31d", "1"), ("33", "1")] = true := by
  decide +kernel

end SwissLaw.BankG.Resolution
