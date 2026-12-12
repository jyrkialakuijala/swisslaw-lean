import SwissLaw.Money
import SwissLaw.Time
import SwissLaw.Gen.InsV_FINMA

/-!
# Insolvency of banks and other institutions — InsV-FINMA

ROADMAP 69 («BIV-FINMA»). The FINMA insolvency ordinance of 2025 (InsV-FINMA,
SR 952.05) replaced the bank insolvency ordinance BIV-FINMA and its
counterparts for other institutions. This module gives:

* its scope and where restructuring is excluded (Art. 2);
* the period for creditors to reject a restructuring plan (Art. 14 Abs. 1);
* the claims admitted without filing (Art. 16);
* the order of the estate's own obligations before any creditor (Art. 39);
* the claims not paid out at distribution (Art. 40 Abs. 4);
* the ten-year periods for reopening and destroying files (Art. 44, 46);
* the SchKG avoidance periods lengthened by a prior restructuring (Art. 27
  Abs. 3);
* the contracts whose termination must be stayed by agreement (Art. 47).
-/

namespace SwissLaw.BankG.Insolvency

open SwissLaw

/-! ## Scope (Art. 2) -/

/-- **Art. 2 Abs. 1 InsV-FINMA**, the institutions by letter. -/
inductive Institution where
  /-- Bst. a: banks, fintech persons, group companies, branches of foreign banks. -/
  | bank
  /-- Bst. b: Pfandbrief centrals. -/
  | pfandbriefCentral
  /-- Bst. c: securities firms, fund management companies and their branches. -/
  | securitiesFirm
  /-- Bst. d: financial market infrastructures. -/
  | infrastructure
  /-- Bst. e–g: SICAV, KmGK, SICAF; `lqif` for a Limited Qualified Investor
  Fund. -/
  | sicav (lqif : Bool)
  | kmgk (lqif : Bool)
  | sicaf
  /-- Bst. h: insurers. -/
  | insurer
  deriving Repr, DecidableEq

/-- Covered by the ordinance: an L-QIF as SICAV or KmGK is not («mit Ausnahme
von Limited Qualified Investor Funds nach Artikel 118a KAG»). -/
def covered : Institution → Bool
  | .sicav lqif | .kmgk lqif => !lqif
  | _ => true

/-- **Art. 2 Abs. 2.** «Auf Finanzmarktinstitute nach Absatz 1 Buchstaben e–g
sind die Bestimmungen zur Sanierung nicht anwendbar.» -/
def restructuringAvailable (i : Institution) : Bool :=
  covered i && match i with
    | .sicav _ | .kmgk _ | .sicaf => false
    | _ => true

/-- **Art. 16 Abs. 1 Bst. b.** Claims evident from the books are admitted ex
officio only against institutions of Bst. a–d and h, and only where the books
are properly kept (Abs. 2). -/
def booksClaimsExOfficio (i : Institution) (booksProper : Bool) : Bool :=
  booksProper && match i with
    | .sicav _ | .kmgk _ | .sicaf => false
    | _ => true

/-! ## Restructuring (Art. 14) -/

/-- **Art. 14 Abs. 1.** «Die Frist zur Ablehnung des Sanierungsplans nach
Artikel 31a BankG oder Artikel 52k VAG beträgt mindestens zehn Tage.» -/
def rejectionPeriodOk (days : Nat) : Bool := decide (10 ≤ days)

/-! ## The estate's obligations (Art. 39) -/

/-- **Art. 39 Abs. 1.** «Aus der Konkursmasse werden vorab und in folgender
Reihenfolge gedeckt: a. Verbindlichkeiten nach Artikel 37 BankG …; b.
Verbindlichkeiten, welche die Konkursmasse während des Konkursverfahrens
eingegangen ist; c. sämtliche Kosten für die Eröffnung und die Durchführung des
Konkursverfahrens …; d. Verbindlichkeiten gegenüber einer
Drittverwahrungsstelle nach Artikel 17 Absatz 3 BEG.» -/
structure EstateObligations where
  art37BankG : CHF
  incurredByEstate : CHF
  procedureCosts : CHF
  subCustodian : CHF
  deriving Repr

def EstateObligations.ordered (o : EstateObligations) : List CHF :=
  [o.art37BankG, o.incurredByEstate, o.procedureCosts, o.subCustodian]

/-- Pay claims in order from `available`; returns what each receives and what is
left. -/
def waterfall : CHF → List CHF → List CHF × CHF
  | a, [] => ([], a)
  | a, c :: cs =>
    let paid := min a c
    let (rest, left) := waterfall (a - paid) cs
    (paid :: rest, left)

/-- What remains for the creditors after Art. 39. -/
def forCreditors (proceeds : CHF) (o : EstateObligations) : CHF := (waterfall proceeds o.ordered).2

/-- The waterfall never pays out more than there is. -/
theorem waterfall_conserves (a : CHF) (cs : List CHF) :
    (waterfall a cs).1.foldr (· + ·) 0 + (waterfall a cs).2 = a := by
  induction cs generalizing a with
  | nil => simp [waterfall]
  | cons c cs ih =>
    simp only [waterfall]
    have := ih (a - min a c)
    simp only [List.foldr_cons]
    omega

/-- Creditors receive something only once every estate obligation is paid in
full. -/
theorem creditors_last (p : CHF) (o : EstateObligations)
    (h : 0 < forCreditors p o) :
    o.art37BankG + o.incurredByEstate + o.procedureCosts + o.subCustodian < p := by
  simp only [forCreditors, EstateObligations.ordered, waterfall] at h
  simp only [Nat.min_def] at h
  repeat (first | split at h | omega)

/-- 10 million of proceeds, 3 million of Art. 37 BankG liabilities, 2 million
incurred by the estate, 6 million of costs: the costs are paid 5 million,
nothing reaches the sub-custodian or the creditors. -/
example : waterfall 10000000 [3000000, 2000000, 6000000, 1000000] =
    ([3000000, 2000000, 5000000, 0], 0) := by decide

/-! ## Distribution (Art. 40 Abs. 4) -/

/-- **Art. 40 Abs. 4.** «Keine Auszahlung erfolgt für Forderungen: a. deren
Bestand oder Höhe nicht abschliessend feststeht; b. deren Berechtigte nicht
definitiv bekannt sind; c. die teilweise durch nicht verwertete Sicherheiten
im Ausland oder durch Sicherheiten nach Artikel 24 Absatz 2 gedeckt sind; oder
d. die voraussichtlich durch eine ausstehende Befriedigung in einem
ausländischen Zwangsvollstreckungsverfahren … Deckung erhalten werden.» -/
structure Claim where
  settled : Bool
  holderKnown : Bool
  unrealisedForeignSecurity : Bool
  pendingForeignRecovery : Bool
  deriving Repr, DecidableEq

def Claim.paidOut (c : Claim) : Bool :=
  c.settled && c.holderKnown && !c.unrealisedForeignSecurity && !c.pendingForeignRecovery

/-! ## Periods (Art. 27, 44, 46) -/

/-- **Art. 44 Abs. 1.** Assets discovered «innerhalb von zehn Jahren nach
Abschluss des Konkursverfahrens» reopen it. -/
def reopens (closed discovered : Date) : Bool := decide (discovered ≤ closed.addYears 10)

/-- **Art. 46 Abs. 2.** Files are destroyed «nach Ablauf von zehn Jahren nach
Abschluss oder Einstellung des Insolvenzverfahrens». -/
def destructionFrom (closed : Date) : Date := closed.addYears 10

/-- **Art. 27 Abs. 3.** «Die Dauer eines vorausgegangenen Sanierungsverfahrens
sowie einer vorgängig angeordneten Schutzmassnahme … werden bei den Fristen der
Artikel 286–288 SchKG nicht mitberechnet.» The avoidance look-back, in days
before the opening of bankruptcy: the SchKG period plus the days of
restructuring and protective measures. -/
def lookbackDays (schkgPeriodDays restructuringDays protectiveDays : Nat) : Nat :=
  schkgPeriodDays + restructuringDays + protectiveDays

/-- A transaction lies within reach of avoidance when it took place no earlier
than the look-back before the opening. -/
def avoidable (opening transaction : Date) (schkgPeriodDays restructuringDays protectiveDays : Nat) :
    Bool :=
  decide (opening.toDays ≤ transaction.toDays + lookbackDays schkgPeriodDays restructuringDays protectiveDays) &&
    decide (transaction.toDays ≤ opening.toDays)

/-- A year of restructuring keeps within reach a transaction that the one-year
period alone would have let go. -/
example :
    avoidable ⟨2026, 12, 1⟩ ⟨2025, 6, 1⟩ 365 0 0 = false ∧
    avoidable ⟨2026, 12, 1⟩ ⟨2025, 6, 1⟩ 365 200 0 = true := by decide +kernel

/-! ## Stay of termination rights (Art. 47) -/

/-- **Art. 47 Abs. 1 Bst. a–h**, the contracts the BankV obligation covers. -/
inductive ContractKind where
  | securities
  | commodities
  | forward
  | swap
  | interbankCredit
  | sameEffect
  | masterAgreement
  /-- Bst. h: of a foreign group company, guaranteed by a Swiss bank or
  securities firm. -/
  | foreignGroupGuaranteed
  /-- Anything else. -/
  | other
  deriving Repr, DecidableEq

/-- **Art. 47 Abs. 2**, the exclusions. -/
structure Exclusions where
  /-- Bst. a: no termination right triggered by a FINMA measure. -/
  noTriggerByMeasure : Bool := false
  /-- Bst. b: concluded or cleared through an FMI or organised trading facility. -/
  viaInfrastructure : Bool := false
  /-- Bst. c: a central bank is counterparty. -/
  centralBank : Bool := false
  /-- Bst. d: group company outside the financial sector. -/
  nonFinancialGroupCompany : Bool := false
  /-- Bst. e: counterparty is no undertaking under Art. 77 FinfraV. -/
  counterpartyNoUndertaking : Bool := false
  /-- Bst. f: placement of financial instruments. -/
  placement : Bool := false
  /-- Bst. g: changes that follow from the terms without action of the
  parties. -/
  automaticChange : Bool := false
  deriving Repr

def Exclusions.any (e : Exclusions) : Bool :=
  e.noTriggerByMeasure || e.viaInfrastructure || e.centralBank || e.nonFinancialGroupCompany ||
    e.counterpartyNoUndertaking || e.placement || e.automaticChange

/-- The contract must contain the stay clause of Art. 12 Abs. 2bis BankV. -/
def stayClauseRequired (k : ContractKind) (e : Exclusions) : Bool :=
  k != .other && !e.any

theorem cleared_swaps_exempt :
    stayClauseRequired .swap { viaInfrastructure := true } = false ∧
    stayClauseRequired .swap {} = true := by decide

/-- Every provision cited in this module is in force. -/
theorem insolvency_provisions_in_force :
    SwissLaw.Gen.InsV_FINMA.act.allInForce
      [("2", "1"), ("2", "2"), ("14", "1"), ("16", "1"), ("16", "2"), ("27", "3"), ("39", "1"),
       ("40", "4"), ("44", "1"), ("46", "2"), ("47", "1"), ("47", "2")] = true := by
  decide +kernel

end SwissLaw.BankG.Insolvency
