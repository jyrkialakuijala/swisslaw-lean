import SwissLaw.Money
import SwissLaw.Gen.OffV_FINMA

/-!
# Disclosure: which tables, how often — OffV-FINMA

ROADMAP 30. Full or partial disclosure (Art. 5–6), the special cases (Art. 7),
the mandatory tables (Art. 4 Abs. 4), and the table of Anhang 1 Ziff. 3 with
its frequency per column, generated row by row from the source text. The
deadlines of Art. 14.

Finding: for the table CCA, Art. 7 Abs. 4 requires banks of categories 1 and 2
to publish «mindestens halbjährlich», while Anhang 1 gives non-systemic banks of
categories 1–3 the frequency «J» (annual). See `cca_conflict`.
-/

namespace SwissLaw.OffV

/-- A bank, as far as the OffV-FINMA asks. -/
structure Bank where
  /-- Category under Anhang 3 BankV (1–5). -/
  category : Nat
  systemic : Bool
  /-- International systemically important (Art. 124a ERV). -/
  international : Bool
  /-- Art. 5 Bst. b: securitisation of foreign positions, or model approaches
  under Art. 59, 77 or 88 ERV. -/
  foreignSecuritisationOrModels : Bool
  /-- Art. 7 Abs. 1: small-bank regime (Art. 47a ERV). -/
  smallBankRegime : Bool := false
  /-- Art. 2 Abs. 1 Bst. b: a securities firm keeping accounts. -/
  securitiesFirm : Bool := false
  /-- Publishes its financial information quarterly (the legend of «Q(H)»). -/
  quarterlyFinancials : Bool := true
  deriving Repr, DecidableEq

inductive Regime where
  | full
  | partialDisclosure
  deriving Repr, DecidableEq

/-- **Art. 5–6.** «Für die folgenden Banken gilt die volle Offenlegung: a. Banken
der Kategorien 1–3; b. Banken der Kategorien 4 und 5, die
Verbriefungstransaktionen bezüglich ausländischer Positionen eingehen oder
Modellansätze … anwenden.» Otherwise partial. -/
def regime (b : Bank) : Regime :=
  if b.category ≤ 3 || b.foreignSecuritisationOrModels then .full else .partialDisclosure

/-- The four frequency columns of Anhang 1 Ziff. 3. -/
inductive Column where
  | international
  | systemicDomestic
  | full
  | partialDisclosure
  deriving Repr, DecidableEq

def column (b : Bank) : Column :=
  if b.systemic then (if b.international then .international else .systemicDomestic)
  else match regime b with
    | .full => .full
    | .partialDisclosure => .partialDisclosure

/-- **Anhang 1 Ziff. 2.4.** «Q: Quartalsweise», «Q(H)», «H: Halbjährlich», «J:
Jährlich», «n.a.: Keine Publikationspflicht». -/
inductive Freq where
  | q
  | qh
  | h
  | j
  | na
  deriving Repr, DecidableEq

/-- **Anhang 1 Ziff. 2.3.** «UA», «SA», «MOD». -/
inductive Approach where
  | ua
  | sa
  | mod
  deriving Repr, DecidableEq

structure Row where
  ref : String
  approach : Approach
  international : Freq
  systemicDomestic : Freq
  full : Freq
  partialDisclosure : Freq
  deriving Repr, DecidableEq

def Row.at (r : Row) : Column → Freq
  | .international => r.international
  | .systemicDomestic => r.systemicDomestic
  | .full => r.full
  | .partialDisclosure => r.partialDisclosure

/-- **Anhang 1 Ziff. 3.1 and 3.2**, the 77 rows in order, generated from the
source text. -/
def table : List Row := [
  ⟨"KM1", .ua, .q, .q, .qh, .j⟩,
  ⟨"KM2", .ua, .q, .na, .na, .na⟩,
  ⟨"OVA", .ua, .j, .j, .j, .na⟩,
  ⟨"OV1", .ua, .q, .qh, .qh, .j⟩,
  ⟨"CMS1", .mod, .q, .qh, .h, .na⟩,
  ⟨"CMS2", .mod, .h, .h, .h, .na⟩,
  ⟨"CCA", .ua, .h, .h, .j, .na⟩,
  ⟨"CC1", .ua, .h, .h, .j, .na⟩,
  ⟨"CC2", .ua, .h, .h, .j, .na⟩,
  ⟨"TLAC1", .ua, .h, .na, .na, .na⟩,
  ⟨"TLAC2", .ua, .h, .na, .na, .na⟩,
  ⟨"TLAC3", .ua, .h, .na, .na, .na⟩,
  ⟨"LIA", .ua, .j, .j, .j, .na⟩,
  ⟨"LI1", .ua, .j, .j, .j, .na⟩,
  ⟨"LI2", .ua, .j, .j, .j, .na⟩,
  ⟨"PV1", .ua, .j, .j, .j, .na⟩,
  ⟨"ENC", .ua, .h, .h, .h, .na⟩,
  ⟨"REMA", .ua, .j, .j, .j, .na⟩,
  ⟨"REM1", .ua, .j, .j, .j, .na⟩,
  ⟨"REM2", .ua, .j, .j, .j, .na⟩,
  ⟨"REM3", .ua, .j, .j, .j, .na⟩,
  ⟨"CRA", .ua, .j, .j, .j, .na⟩,
  ⟨"CR1", .ua, .h, .h, .j, .j⟩,
  ⟨"CR2", .ua, .h, .h, .j, .j⟩,
  ⟨"CRB", .ua, .j, .j, .j, .j⟩,
  ⟨"CRC", .ua, .j, .j, .j, .na⟩,
  ⟨"CR3", .ua, .h, .h, .j, .j⟩,
  ⟨"CRD", .sa, .j, .j, .j, .na⟩,
  ⟨"CR4", .sa, .h, .h, .j, .j⟩,
  ⟨"CR5", .sa, .h, .h, .j, .j⟩,
  ⟨"CRE", .mod, .j, .j, .j, .na⟩,
  ⟨"CR6", .mod, .h, .h, .h, .na⟩,
  ⟨"CR7", .mod, .h, .h, .h, .na⟩,
  ⟨"CR8", .mod, .q, .qh, .qh, .na⟩,
  ⟨"CR9", .mod, .j, .j, .j, .na⟩,
  ⟨"CR10", .mod, .h, .h, .h, .na⟩,
  ⟨"CCRA", .ua, .j, .j, .j, .na⟩,
  ⟨"CCR1", .ua, .h, .h, .na, .na⟩,
  ⟨"CCR3", .sa, .h, .h, .j, .j⟩,
  ⟨"CCR4", .mod, .h, .h, .h, .na⟩,
  ⟨"CCR5", .ua, .h, .h, .j, .j⟩,
  ⟨"CCR6", .ua, .h, .h, .j, .na⟩,
  ⟨"CCR7", .mod, .q, .qh, .qh, .na⟩,
  ⟨"CCR8", .ua, .h, .h, .j, .j⟩,
  ⟨"SECA", .ua, .j, .j, .j, .na⟩,
  ⟨"SEC1", .ua, .h, .h, .j, .na⟩,
  ⟨"SEC2", .ua, .h, .h, .j, .na⟩,
  ⟨"SEC3", .ua, .h, .h, .j, .na⟩,
  ⟨"SEC4", .ua, .h, .h, .j, .na⟩,
  ⟨"MRA", .ua, .j, .j, .j, .j⟩,
  ⟨"MR1", .sa, .h, .h, .j, .na⟩,
  ⟨"MRB", .mod, .j, .j, .j, .na⟩,
  ⟨"MR2", .mod, .q, .qh, .qh, .na⟩,
  ⟨"MR3", .sa, .h, .h, .j, .na⟩,
  ⟨"CVAA", .ua, .j, .j, .j, .na⟩,
  ⟨"CVA1", .sa, .h, .h, .j, .na⟩,
  ⟨"CVA2", .sa, .h, .h, .j, .na⟩,
  ⟨"CVAB", .sa, .j, .j, .j, .na⟩,
  ⟨"CVA3", .sa, .h, .h, .j, .na⟩,
  ⟨"CVA4", .sa, .q, .qh, .na, .na⟩,
  ⟨"ORA", .ua, .j, .j, .j, .j⟩,
  ⟨"OR1", .ua, .j, .j, .j, .j⟩,
  ⟨"OR2", .ua, .j, .j, .j, .j⟩,
  ⟨"OR3", .ua, .j, .j, .j, .j⟩,
  ⟨"IRRBBA", .ua, .j, .j, .j, .j⟩,
  ⟨"IRRBBA1", .ua, .j, .j, .j, .j⟩,
  ⟨"IRRBB1", .ua, .j, .j, .j, .j⟩,
  ⟨"GSIB1", .ua, .j, .na, .na, .na⟩,
  ⟨"CCyB1", .ua, .h, .h, .j, .na⟩,
  ⟨"LR1", .ua, .q, .qh, .j, .na⟩,
  ⟨"LR2", .ua, .q, .qh, .j, .na⟩,
  ⟨"LIQA", .ua, .j, .j, .j, .j⟩,
  ⟨"LIQ1", .ua, .q, .qh, .qh, .na⟩,
  ⟨"LIQ2", .ua, .h, .h, .h, .na⟩,
  ⟨"Anhang 3", .ua, .q, .q, .na, .na⟩,
  ⟨"Anhang 4", .ua, .j, .j, .j, .j⟩,
  ⟨"Anhang 5", .ua, .j, .j, .na, .na⟩]

theorem table_length : table.length = 77 := by decide +kernel

def row? (ref : String) : Option Row := table.find? (·.ref == ref)

/-- How often a frequency requires publication each year, at the least.
**Legend of «Q(H)»**: «Banken, die ihre Finanzinformationen nicht quartalsweise
publizieren, können sich auf eine halbjährliche Offenlegung beschränken. Banken
der Kategorie 3 sowie Banken der Kategorien 4 und 5 mit voller Offenlegung können
sich auf eine halbjährliche Offenlegung beschränken …» -/
def perYear (b : Bank) : Freq → Nat
  | .q => 4
  | .qh => if !b.quarterlyFinancials || (!b.systemic && b.category ≥ 3) then 2 else 4
  | .h => 2
  | .j => 1
  | .na => 0

/-! ## The mandatory tables (Art. 4 Abs. 4) -/

/-- **Art. 4 Abs. 4 Bst. a.** «von allen Banken: die Informationen nach Anhang 2
Tabellen KM1, OV1, CR1, CR4, ORA, IRRBBA, IRRBBA1, IRRBB1 und LIQA …» -/
def mandatoryAll : List String :=
  ["KM1", "OV1", "CR1", "CR4", "ORA", "IRRBBA", "IRRBBA1", "IRRBB1", "LIQA", "Anhang 4"]

/-- **Bst. b** (systemically important) and **Bst. c** (international). -/
def mandatorySystemic : List String := ["Anhang 3", "Anhang 5"]
def mandatoryInternational : List String := ["KM2", "TLAC1", "TLAC2", "TLAC3", "GSIB1"]

/-- **The table agrees with Art. 4 Abs. 4 Bst. a**: every table required of all
banks has a frequency in every column. -/
theorem mandatory_all_columns :
    mandatoryAll.all (fun t => match row? t with
      | some r => [Column.international, .systemicDomestic, .full, .partialDisclosure].all (r.at · != .na)
      | none => false) = true := by decide +kernel

theorem mandatory_systemic_columns :
    mandatorySystemic.all (fun t => match row? t with
      | some r => r.international != .na && r.systemicDomestic != .na
      | none => false) = true := by decide +kernel

theorem mandatory_international_column :
    mandatoryInternational.all (fun t => match row? t with
      | some r => r.international != .na
      | none => false) = true := by decide +kernel

/-- **The table agrees with Art. 5 Bst. b**: a bank using a model approach is
always under full disclosure, and no table for model approaches is required in
the partial column. -/
theorem models_never_partial :
    (table.filter (·.approach == .mod)).all (·.partialDisclosure == .na) = true := by decide +kernel

theorem models_full (b : Bank) (h : b.foreignSecuritisationOrModels = true) :
    regime b = .full := by
  simp [regime, h]

/-! ## Frequency of a table for a bank -/

/-- **Art. 4, 7 OffV-FINMA, Anhang 1.** How many times a year `b` must publish
table `t`, at the least.

* Art. 7 Abs. 1: under the small-bank regime, only KM1.
* Art. 7 Abs. 2: a securities firm need not publish the liquidity tables (LIQA,
  LIQ1, LIQ2), nor the interest-rate tables if its banking book carries no
  material interest-rate risk (input `materialIrrbb`).
* Art. 7 Abs. 4, CCA: categories 1 and 2 «mindestens halbjährlich».
  Reading adopted [OffV-FINMA Art. 7 Abs. 4]: the article prevails over the column of Anhang 1.
* Otherwise the column of Anhang 1. -/
def frequency (b : Bank) (materialIrrbb : Bool) (t : String) : Nat :=
  match row? t with
  | none => 0
  | some r =>
    if b.smallBankRegime && t != "KM1" then 0
    else if b.smallBankRegime then 1
    else if b.securitiesFirm && t ∈ ["LIQA", "LIQ1", "LIQ2"] then 0
    else if b.securitiesFirm && !materialIrrbb && t ∈ ["IRRBBA", "IRRBBA1", "IRRBB1"] then 0
    else if t == "CCA" && b.category ≤ 2 then max 2 (perYear b (r.at (column b)))
    else perYear b (r.at (column b))

/-- **The CCA conflict.** For a non-systemic bank of category 2, Anhang 1 asks
for CCA once a year («J» in the column «Kat. 1–3 sowie Kat. 4 und 5 mit voller
Offenlegung»), Art. 7 Abs. 4 at least twice. -/
theorem cca_conflict :
    let b : Bank := ⟨2, false, false, false, false, false, true⟩
    (row? "CCA").map (fun r => perYear b (r.at (column b))) = some 1 ∧
      frequency b true "CCA" = 2 := by decide +kernel

/-- For category 3, Art. 7 Abs. 4 and Anhang 1 agree (once a year). -/
example : frequency ⟨3, false, false, false, false, false, true⟩ true "CCA" = 1 := by decide +kernel

/-- A small bank publishes KM1 once a year and nothing else. -/
theorem small_bank_only_km1 (b : Bank) (m : Bool) (t : String) (h : b.smallBankRegime = true)
    (ht : t ≠ "KM1") : frequency b m t = 0 := by
  unfold frequency
  split
  · rfl
  · simp [h, ht]

example : frequency ⟨5, false, false, false, true, false, true⟩ true "KM1" = 1 := by decide +kernel
example : frequency ⟨1, true, true, false, false, false, true⟩ true "KM1" = 4 := by decide +kernel
example : frequency ⟨3, false, false, false, false, false, true⟩ true "KM1" = 2 := by decide +kernel
example : frequency ⟨4, false, false, false, false, true, true⟩ true "LIQA" = 0 := by decide +kernel

/-! ## Deadlines (Art. 14) -/

/-- **Art. 14 Abs. 1–3.** Months after the period ends: annual data «innerhalb
von vier Monaten», remuneration «um höchstens zwei weitere Monate» if the date
of the general meeting requires it; interim data «innerhalb von zwei Monaten»,
unless the interim period ends with the year. -/
def deadlineMonths (annual remuneration agmLate : Bool) : Nat :=
  if annual then (if remuneration && agmLate then 6 else 4) else 2

theorem deadline_le_six (a r g : Bool) : deadlineMonths a r g ≤ 6 := by
  unfold deadlineMonths; split <;> (try split) <;> omega

/-- Every provision cited in this module is in force. -/
theorem offv_provisions_in_force :
    SwissLaw.Gen.OffV_FINMA.act.allInForce
      [("4", "2"), ("4", "4"), ("5", ""), ("6", ""), ("7", "1"), ("7", "2"), ("7", "4"),
       ("14", "1"), ("14", "2"), ("14", "3")] = true := by
  decide +kernel

end SwissLaw.OffV
