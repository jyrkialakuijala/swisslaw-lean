import SwissLaw.Basic
import SwissLaw.Gen.GwV_FINMA
import SwissLaw.Gen.Upcoming2027.GwV_FINMA

/-!
# The GwV-FINMA of 1 January 2027 beyond Art. 56

ROADMAP 84. `GwG.DueDiligence` formalizes Art. 56 Abs. 2 in both versions. The
other changes of 2027:

* **Art. 9b** (new): «Der Finanzintermediär muss die Eigentümer- und
  Kontrollstruktur der Vertragspartei verstehen.»
* **Art. 10 Abs. 3** (repealed): the relief for domestic payments for goods and
  services when Abs. 1 cannot be met for technical reasons.
* **Art. 30** (reinstated): measures against breaches of the embargo law, with
  the payment and monitoring provisions applying «sinngemäss».
* **Art. 37 Abs. 3 and 5**: the inquiry into a foreign correspondent bank's
  controls is no longer «je nach Umständen»; payments for its clients with
  direct access to the accounts need its due diligence and documents on
  request.
* **Art. 65 Abs. 2 Bst. d** (new): a supervised intermediary that keeps
  sub-accounts for individual clients must always declare the beneficial owner.
* **Art. 35, 40, 41, 42**: the self-regulation they incorporate is the new
  edition (VSB 27; the SVV regulation of 23 October 2026).
-/

namespace SwissLaw.GwG.FinmaChanges2027

open SwissLaw

/-! ## Art. 65 Abs. 2: when a supervised intermediary must still declare -/

structure Art65Facts where
  /-- Bst. a: «Verdachtsmomente für eine mögliche Geldwäscherei oder
  Terrorismusfinanzierung». -/
  suspicion : Bool := false
  /-- Bst. b: FINMA warns of general abuses or of this party. -/
  finmaWarnsParty : Bool := false
  /-- Bst. c: «… vor dessen Instituten die FINMA generell warnt». -/
  countryWarned : Bool := false
  /-- Bst. d (2027): «die Vertragspartei Unterkonten für einzelne Kundinnen
  oder Kunden führt». -/
  subAccounts : Bool := false
  deriving DecidableEq, Repr

/-- **Art. 65 Abs. 2 GwV-FINMA (in force).** Bst. a–c. -/
def declarationRequired2026 (f : Art65Facts) : Bool :=
  f.suspicion || f.finmaWarnsParty || f.countryWarned

/-- **Art. 65 Abs. 2 GwV-FINMA (2027).** Bst. a–d. -/
def declarationRequired2027 (f : Art65Facts) : Bool :=
  declarationRequired2026 f || f.subAccounts

/-- Whatever required a declaration still does; sub-accounts alone now do too. -/
theorem art65_grows (f : Art65Facts) (h : declarationRequired2026 f = true) :
    declarationRequired2027 f = true := by
  simp [declarationRequired2027, h]

example : declarationRequired2026 { subAccounts := true } = false ∧
    declarationRequired2027 { subAccounts := true } = true := by decide

/-! ## Art. 10: payment orders within Switzerland -/

/-- A payment order. -/
structure Payment where
  domestic : Bool
  /-- Abs. 2: the other data can be passed on request within three working days. -/
  canTransmitInThreeDays : Bool
  /-- Abs. 3 (in force): it pays for goods or services. -/
  goodsOrServices : Bool
  /-- Abs. 3 (in force): Abs. 1 cannot be met for technical reasons. -/
  technicallyImpossible : Bool
  deriving DecidableEq, Repr

/-- **Art. 10 Abs. 2–3 GwV-FINMA (in force).** May the intermediary give only the
account or a reference number? Abs. 2 within Switzerland if it can pass the rest
on in three working days; Abs. 3 «Bei Zahlungsaufträgen im Inland, die dem
Bezahlen von Waren und Dienstleistungen dienen, darf er gemäss Absatz 2
vorgehen, wenn die Einhaltung von Absatz 1 aus technischen Gründen nicht
möglich ist.» Reading adopted [GwV-FINMA Art. 10 Abs. 3]: Abs. 3 lets such a payment use Abs. 2 even when
its condition cannot be met. -/
def reducedData2026 (p : Payment) : Bool :=
  p.domestic && (p.canTransmitInThreeDays || (p.goodsOrServices && p.technicallyImpossible))

/-- **Art. 10 Abs. 2 GwV-FINMA (2027).** Abs. 3 is repealed. -/
def reducedData2027 (p : Payment) : Bool :=
  p.domestic && p.canTransmitInThreeDays

/-- The 2027 relief is narrower: it never allows what the rule in force forbids. -/
theorem art10_narrows (p : Payment) (h : reducedData2027 p = true) : reducedData2026 p = true := by
  simp [reducedData2027, reducedData2026] at *; exact ⟨h.1, Or.inl h.2⟩

example : reducedData2026 ⟨true, false, true, true⟩ = true ∧ reducedData2027 ⟨true, false, true, true⟩ = false := by
  decide

/-! ## Art. 37: correspondent banking -/

/-- **Art. 37 Abs. 3 GwV-FINMA.** In force: «muss er je nach Umständen auch
abklären, welche Kontrollen …»; 2027: «muss er auch abklären, welche Kontrollen
zur Bekämpfung der Geldwäscherei und der Terrorismusfinanzierung die
Vertragspartei vornimmt». -/
def controlsInquiry (year2027 circumstancesCall : Bool) : Bool := year2027 || circumstancesCall

/-- **Art. 37 Abs. 5 GwV-FINMA (2027).** «Er darf Zahlungen für Kundinnen und
Kunden der Vertragspartei, die einen direkten Zugriff auf Konten der
Korrespondenzbank haben, nur ausführen, wenn er sicherstellt, dass die
Vertragspartei die Sorgfaltspflichten erfüllt hat und ihm auf Anfrage die für
die Erfüllung der Sorgfaltspflichten relevanten Belege zustellt.» -/
def mayExecute (year2027 directAccess dueDiligenceEnsured documentsOnRequest : Bool) : Bool :=
  !year2027 || !directAccess || (dueDiligenceEnsured && documentsOnRequest)

theorem art37_2027 :
    (∀ c, controlsInquiry true c = true) ∧
    mayExecute true true true false = false ∧ mayExecute false true true false = true ∧
    (∀ d e, mayExecute true false d e = true) := by
  refine ⟨fun _ => rfl, rfl, rfl, fun _ _ => rfl⟩

/-! ## Art. 30: embargo measures -/

/-- **Art. 30 GwV-FINMA (2027).** «Der Finanzintermediär muss Massnahmen zur
Verhinderung von Verstössen gegen Zwangsmassnahmen nach dem EmbG vorsehen. Die
Artikel 10, 20, 23, 24, 25 Absätze 1 Buchstaben a–c, 2 und 3, 26 Absatz 1 sowie
27–29 finden sinngemäss Anwendung.» The provisions applied, as (article, path). -/
def embargoApplies : List (String × String) :=
  [("10", ""), ("20", ""), ("23", ""), ("24", ""), ("25", "1/a"), ("25", "1/b"), ("25", "1/c"),
   ("25", "2"), ("25", "3"), ("26", "1"), ("27", ""), ("28", ""), ("29", "")]

/-- Every provision Art. 30 applies is in force in the GwV-FINMA of 2027. -/
theorem embargo_targets : Gen.Upcoming2027.GwV_FINMA.act.allInForce embargoApplies = true := by decide +kernel

/-! ## Art. 35, 40, 41, 42: the self-regulation incorporated -/

/-- The edition each article incorporates: in force, the VSB 20 and the SVV
regulation of 25 October 2022; from 2027 the VSB 27 («Vereinbarung vom 30.
Oktober 2026 über die Standesregeln zur Sorgfaltspflicht der Banken (VSB 27)»)
and the regulation of 23 October 2026. -/
def incorporated (year2027 : Bool) : String → String
  | "35" | "40" | "41" => if year2027 then "VSB 27" else "VSB 20"
  | "42" => if year2027 then "SVV 2026-10-23" else "SVV 2022-10-25"
  | _ => ""

/-- Art. 35, 40 and 41 name the same edition of the VSB in each version. -/
theorem vsb_consistent (y : Bool) :
    incorporated y "35" = incorporated y "40" ∧ incorporated y "40" = incorporated y "41" := by
  cases y <;> decide

/-! ## The provisions -/

theorem provisions :
    Gen.GwV_FINMA.act.allInForce [("10", "3"), ("37", "3"), ("65", "2/c"), ("35", ""), ("42", "1")] = true ∧
    Gen.Upcoming2027.GwV_FINMA.act.allInForce
      [("9b", ""), ("30", ""), ("37", "3"), ("37", "5"), ("65", "2/c"), ("65", "2/d"), ("35", ""),
       ("40", "4"), ("41", "3"), ("42", "1")] = true ∧
    Gen.GwV_FINMA.act.allInForce [("9b", "")] = false ∧
    Gen.GwV_FINMA.act.allInForce [("65", "2/d")] = false ∧
    Gen.Upcoming2027.GwV_FINMA.act.allInForce [("10", "3")] = false := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.GwG.FinmaChanges2027
