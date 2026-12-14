import SwissLaw.ERV.Changes2027
import SwissLaw.ERV.SystemicTable
import SwissLaw.GwG.FinmaChanges2027
import SwissLaw.GwG.DueDiligence
import SwissLaw.FinfraG.RepositoryAccess
import SwissLaw.FinfraG.ForeignVenues
import SwissLaw.LiqV.Hqla
import SwissLaw.BankG.DepositProtection
import SwissLaw.FINMAG.Levy

/-!
# Worked examples under the law of each step

ROADMAP 87. The steps are the law in force, the law of 1 January 2027 and that
of 1 January 2029 (tools/upcoming.json). Each worked example below fixes its
inputs and runs the rule as it stands at each step; `differences` lists those
whose result changes, and from which step. The rules formalized in one version
only give the same result at every step and are not repeated here; the figures
of `Params.register` are checked against the text of every step by
tools/step_params.py.
-/

namespace SwissLaw.StepExamples

open SwissLaw

inductive Step | now | y2027 | y2029
  deriving DecidableEq, Repr

def Step.all : List Step := [.now, .y2027, .y2029]

/-- The day a step's law applies from; for the law in force, the day before 2027. -/
def Step.date : Step → Date
  | .now => ⟨2026, 12, 31⟩
  | .y2027 => ⟨2027, 1, 1⟩
  | .y2029 => ⟨2029, 1, 1⟩

/-- The text of 2027 applies (and is unchanged in 2029 for these rules). -/
def Step.from2027 (s : Step) : Bool := s != .now

/-- A worked example: its name, the rule, and its result at a step (a number; a
yes/no is 1/0). -/
structure Example where
  name : String
  rule : String
  run : Step → Nat

def b (x : Bool) : Nat := if x then 1 else 0

open ERV.Changes2027 in
open GwG.FinmaChanges2027 in
def examples : List Example := [
  ⟨"LTV of a loan of 800 000 drawn in full, lending value 1 000 000", "ERV Art. 72a Abs. 1",
    fun s => if s.from2027 then ERV.Mortgages.ltv 800000 0 0 1000000 else ltv2026 800000 800000 0 1000000⟩,
  ⟨"Defaulted mortgage loan 1 000 000, provisions 100 000, 700 000 in the bands: part at 150 %",
    "ERV Anhang 3 Ziff. 5.2–5.3", fun s => defaultedWeightedPart s.from2027 1000000 100000 700000⟩,
  ⟨"Position towards a supranational organisation exempt from the top-20 report", "ERV Art. 100 Abs. 5",
    fun s => b (if s.from2027 then top20Exempt2027 .supranational else top20Exempt2026 .supranational)⟩,
  ⟨"Supervised intermediary with sub-accounts must declare the beneficial owner", "GwV-FINMA Art. 65 Abs. 2",
    fun s => b ((if s.from2027 then declarationRequired2027 else declarationRequired2026) { subAccounts := true })⟩,
  ⟨"Domestic payment for goods, data not transmissible, technical reasons: reduced data allowed",
    "GwV-FINMA Art. 10 Abs. 2–3",
    fun s => b ((if s.from2027 then reducedData2027 else reducedData2026) ⟨true, false, true, true⟩)⟩,
  ⟨"Payment for a correspondent's client with direct access, no documents on request",
    "GwV-FINMA Art. 37 Abs. 5", fun s => b (mayExecute s.from2027 true true false)⟩,
  ⟨"Controlling persons named: a 30 % holder, doubts, a declared controller",
    "GwV-FINMA Art. 56 Abs. 2",
    fun s => let st := [⟨"H", pct 30, pct 30⟩]
             if s.from2027 then (GwG.controllingPersons2027 st true ["C"] "M").length +
               (if GwG.controllingPersons2027 st true ["C"] "M" = ["C"] then 10 else 0)
             else (GwG.controllingPersons st ["C"] "M").length +
               (if GwG.controllingPersons st ["C"] "M" = ["C"] then 10 else 0)⟩,
  ⟨"Electricity Commission asks for data on gas derivatives", "FinfraV Art. 62 Abs. 1 Bst. f",
    fun s => b (FinfraG.RepositoryAccess.grants s.from2027 .electricityCommission { underlying := .gas })⟩,
  ⟨"Canton's franc bond, 20 % weight: HQLA category (1, 2 = 2a, 3 = 2b)", "LiqV Art. 15a Abs. 1 Bst. dbis",
    fun s => match LiqV.Hqla.level s.from2027 ⟨.security, true, .publicDebt, .canton, false, true, 20, 0, false,
        true, false, false, false, true, true, false, false⟩ with
      | some .one => 1 | some .twoA => 2 | some .twoB => 3 | none => 0⟩,
  ⟨"Privileged deposit: booked 90 000, credit interest 2 000, fees 500, withholding tax 700",
    "BankV Art. 42b",
    fun s => if s.from2027 then
        BankG.privilegedSwiss2027 .licensedBank .ordinary [⟨90000, 2000, 0, 500, 700⟩]
      else BankG.Creditor.privilegedSwiss .licensedBank { kind := .ordinary, swissBalances := [92000] }⟩,
  ⟨"Systemic bank with a Gesamtengagement of exactly 1341 billion covered by a row of Anhang 9 Ziff. 2",
    "ERV Anhang 9 Ziff. 2",
    fun s => b (if s.from2027 then ERV.Systemic.Table.coveredBy2027 (1341 * ERV.Systemic.Table.bn)
                else ERV.Systemic.Table.coveredBy2025 (1341 * ERV.Systemic.Table.bn))⟩,
  ⟨"Supervisory areas of the GebV pointing to a FINMAG letter not in force", "FINMA-GebV Art. 3 Abs. 1",
    fun s => (if s.from2027 then FINMAG.Levy.unresolved Gen.Upcoming2027.FINMAG.act true
              else FINMAG.Levy.unresolved Gen.FINMAG.act false).length⟩,
  ⟨"Foreign venue trading Swiss shares, not grandfathered: recognitions needed", "FinfraG Art. 41–41c",
    fun s => (FinfraG.ForeignVenues.recognitionsNeeded s.date ⟨false, true, false, false, false, true⟩).length⟩,
  ⟨"Electricity Commission asks for data on power derivatives", "FinfraV Art. 62 Abs. 1 Bst. f",
    fun s => b (FinfraG.RepositoryAccess.grants s.from2027 .electricityCommission { underlying := .power })⟩]

/-- The results of every example at every step. -/
def table : List (String × List Nat) := examples.map (fun e => (e.name, Step.all.map e.run))

/-- The examples whose result changes, with the first step at which it does. -/
def differences : List (String × Step) :=
  examples.filterMap (fun e =>
    if e.run .now != e.run .y2027 then some (e.rule, .y2027)
    else if e.run .y2027 != e.run .y2029 then some (e.rule, .y2029) else none)

theorem results : table.map (·.2) =
    [[16000, 8000, 8000], [200000, 900000, 900000], [0, 1, 1], [0, 1, 1], [1, 0, 0], [1, 0, 0],
     [1, 11, 11], [0, 1, 1], [2, 1, 1], [92000, 90800, 90800], [0, 1, 1], [2, 0, 0], [1, 1, 0], [1, 1, 1]] := by
  decide +kernel

/-- Thirteen of the fourteen examples change: twelve in 2027, the foreign venue in
2029; the Electricity Commission's power derivatives stay. -/
theorem changes :
    differences.map (·.1) =
      ["ERV Art. 72a Abs. 1", "ERV Anhang 3 Ziff. 5.2–5.3", "ERV Art. 100 Abs. 5", "GwV-FINMA Art. 65 Abs. 2",
       "GwV-FINMA Art. 10 Abs. 2–3", "GwV-FINMA Art. 37 Abs. 5", "GwV-FINMA Art. 56 Abs. 2",
       "FinfraV Art. 62 Abs. 1 Bst. f", "LiqV Art. 15a Abs. 1 Bst. dbis", "BankV Art. 42b",
       "ERV Anhang 9 Ziff. 2", "FINMA-GebV Art. 3 Abs. 1", "FinfraG Art. 41–41c"] ∧
    (differences.filter (·.2 == .y2029)).map (·.1) = ["FinfraG Art. 41–41c"] := by
  constructor <;> decide +kernel

end SwissLaw.StepExamples
