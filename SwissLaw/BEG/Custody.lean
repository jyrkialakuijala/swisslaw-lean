import SwissLaw.Money
import SwissLaw.Gen.BEG

/-!
# Custody of intermediated securities — BEG Art. 9, 11, 11a, 14, 15, 17, 19, 22

ROADMAP 68. The Bucheffektengesetz governs what a custodian (Verwahrungsstelle)
owes its account holders:

* it holds at least as many securities of each class as it credits to its
  account holders (Art. 11), counting delivery claims only for the settlement
  period and at most eight days;
* it keeps its own and its clients' holdings apart (Art. 11a);
* foreign sub-custody without adequate supervision needs the client's express
  consent (Art. 9 Abs. 2);
* it may use clients' securities only with their consent, written for a
  client who is not a qualified investor, and not in the general terms
  (Art. 22);
* in its liquidation the clients' securities are set apart (Art. 17); a
  shortfall is filled first from the custodian's own holdings of the class,
  then borne by the clients in proportion to their holdings, each with a claim
  for the rest (Art. 19).
-/

namespace SwissLaw.BEG

open SwissLaw

/-! ## Availability (Art. 11) -/

/-- What a custodian holds of one class of security (Art. 11 Abs. 3). -/
structure Available where
  /-- Bst. a: credited to its account at a sub-custodian. -/
  atSubCustodian : Nat
  /-- Bst. b: held in collective custody or entered in its main register. -/
  inHouse : Nat
  /-- Bst. c: freely available delivery claims, with the days since the
  trade. -/
  claims : List (Nat × Nat)
  deriving Repr

/-- **Art. 11 Abs. 3 Bst. c.** A delivery claim counts «während der Frist, die
auf dem betreffenden Markt für eine ordentliche Abwicklung vorgeschrieben oder
üblich ist, längstens jedoch während acht Tagen». -/
def claimCounts (settlementDays age : Nat) : Bool := decide (age ≤ min settlementDays 8)

def Available.total (a : Available) (settlementDays : Nat) : Nat :=
  a.atSubCustodian + a.inHouse +
    ((a.claims.filter (fun c => claimCounts settlementDays c.2)).map (·.1)).foldr (· + ·) 0

/-- **Art. 11 Abs. 1 and 2.** «… Bucheffekten verfügbar, deren Zahl und Gattung
mindestens der Summe der … (Effektenguthaben) entspricht.» The shortfall it must
buy in «ohne Verzug». -/
def shortfall (a : Available) (settlementDays : Nat) (credited : List Nat) : Nat :=
  credited.foldr (· + ·) 0 - a.total settlementDays

/-- A claim nine days old no longer counts, even where the market's settlement
period is longer. -/
theorem eight_day_cap : claimCounts 10 8 = true ∧ claimCounts 10 9 = false := by decide

/-! ## Segregation and sub-custody (Art. 9, 11a) -/

/-- Where the client securities are held. -/
inductive Location where
  | domestic
  /-- Abroad; `adequateSupervision`: the foreign custodian is under
  supervision adequate to its activity (Art. 9 Abs. 2). -/
  | foreign (adequateSupervision : Bool)
  deriving Repr, DecidableEq

/-- **Art. 9 Abs. 2.** «Die Drittverwahrung im Ausland bedarf jedoch der
ausdrücklichen Zustimmung der Kontoinhaberin oder des Kontoinhabers, wenn die
ausländische Verwahrungsstelle nicht einer Aufsicht untersteht, welche ihrer
Tätigkeit angemessen ist.» -/
def subCustodyAllowed (l : Location) (expressConsent : Bool) : Bool :=
  match l with
  | .domestic => true
  | .foreign true => true
  | .foreign false => expressConsent

/-- How own and client holdings are kept at a sub-custodian. -/
structure Segregation where
  separateAccounts : Bool
  /-- Abs. 4: other measures giving comparable protection. -/
  comparableMeasures : Bool := false
  /-- Abs. 5 Bst. a: custody is possible only in that state. -/
  onlyThere : Bool := false
  /-- Abs. 5 Bst. b: the client instructed custody in that state, in a form
  provable by text. -/
  clientInstructed : Bool := false
  deriving Repr

/-- **Art. 11a Abs. 2–5.** Domestically, separate accounts. Abroad, an agreement
for separate accounts (Abs. 3), or else comparable measures (Abs. 4), unless
Abs. 5 releases the custodian. -/
def segregated (l : Location) (s : Segregation) : Bool :=
  match l with
  | .domestic => s.separateAccounts
  | .foreign _ => s.separateAccounts || s.comparableMeasures || s.onlyThere || s.clientInstructed

/-- A domestic sub-custody admits no substitute for separate accounts. -/
theorem domestic_needs_accounts :
    segregated .domestic ⟨false, true, true, true⟩ = false := by decide

/-! ## Use of client securities (Art. 22) -/

/-- **Art. 22 Abs. 2.** «Ist die Kontoinhaberin oder der Kontoinhaber keine
qualifizierte Anlegerin …, so ist die Ermächtigung schriftlich zu erteilen. Die
Ermächtigung darf nicht in den allgemeinen Geschäftsbedingungen enthalten
sein.» -/
def useAuthorised (granted qualified written inGeneralTerms : Bool) : Bool :=
  granted && (qualified || (written && !inGeneralTerms))

/-! ## Attachment and instructions (Art. 14, 15) -/

/-- **Art. 14 Abs. 2.** Attachment against an account holder executed at a
sub-custodian «sind nichtig»; only the account-keeping custodian is the place
(Abs. 1). -/
def attachmentValid (atAccountKeeper : Bool) : Bool := atAccountKeeper

/-- **Art. 15 Abs. 3.** An instruction can be revoked until the contractual
cut-off; «Sobald die Verwahrungsstelle das Effektenkonto belastet hat, ist die
Weisung in jedem Fall unwiderruflich.» -/
def revocable (beforeCutoff debited : Bool) : Bool := beforeCutoff && !debited

/-! ## Liquidation of the custodian (Art. 17, 19) -/

def sum (xs : List Nat) : Nat := xs.foldr (· + ·) 0

/-- **Art. 19 Abs. 1.** The pool for the clients: the securities set apart
under Art. 17, topped up from the custodian's own holdings of the class up to
the shortfall. -/
def pool (setApart own : Nat) (holdings : List Nat) : Nat :=
  setApart + min own (sum holdings - setApart)

/-- **Art. 19 Abs. 2.** «… so tragen die Kontoinhaberinnen und Kontoinhaber den
Unterbestand im Verhältnis ihrer Effektenguthaben der betreffenden Gattung.»
Each holder receives the pool in proportion to its holding (rounded down), at
most its holding. -/
def share (p total h : Nat) : Nat := if total ≤ p then h else p * h / total

def distribute (setApart own : Nat) (holdings : List Nat) : List Nat :=
  holdings.map (share (pool setApart own holdings) (sum holdings))

/-- The replacement claim against the custodian («Ersatzforderung»). -/
def replacementClaims (setApart own : Nat) (holdings : List Nat) : List Nat :=
  List.zipWith (· - ·) holdings (distribute setApart own holdings)

/-- No client receives more than its holding. -/
theorem share_le (p t h : Nat) : share p t h ≤ h := by
  unfold share; split
  · exact Nat.le_refl _
  · apply Nat.div_le_of_le_mul
    exact Nat.mul_le_mul_right h (by omega)

/-- If the custodian's own holdings cover the gap, every client is made whole
and no replacement claim arises. -/
theorem own_holdings_fill_gap (setApart own : Nat) (holdings : List Nat)
    (h : sum holdings ≤ setApart + own) :
    distribute setApart own holdings = holdings := by
  unfold distribute
  have hp : sum holdings ≤ pool setApart own holdings := by unfold pool; omega
  conv => rhs; rw [← List.map_id holdings]
  apply List.map_congr_left
  intro x _
  simp [share, hp]

/-- Two clients with 600 and 400, 700 set apart, 100 of the custodian's own:
the pool is 800, and each bears a fifth of its holding. -/
example : distribute 700 100 [600, 400] = [480, 320] ∧
    replacementClaims 700 100 [600, 400] = [120, 80] := by decide

/-- Every provision cited in this module is in force. -/
theorem custody_provisions_in_force :
    SwissLaw.Gen.BEG.act.allInForce
      [("9", "2"), ("11", "1"), ("11", "2"), ("11", "3"), ("11a", "2"), ("11a", "3"), ("11a", "4"),
       ("11a", "5"), ("14", "2"), ("15", "3"), ("17", "1"), ("19", "1"), ("19", "2"), ("22", "2")] = true := by
  decide +kernel

end SwissLaw.BEG
