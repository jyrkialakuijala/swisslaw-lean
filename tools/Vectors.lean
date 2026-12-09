import SwissLaw
import Lean.Data.Json

/-!
# Test vectors for the web calculators

`lake exe vectors > docs/data/vectors.json` writes cases computed by the Lean
definitions. `tools/check_vectors.mjs` runs the JavaScript calculators of
`docs/calc.js` on the same inputs and compares. Random inputs come from Lean's
standard generator (`StdGen`) with a fixed seed, so the file is reproducible.
-/

open Lean (Json toJson)
open SwissLaw

namespace Vectors

/-- Draw a number in `[lo, hi]`. -/
def draw (lo hi : Nat) : StateM StdGen Nat := do
  let (n, g) := randNat (← get) lo hi
  set g
  return n

/-- A number spread over several orders of magnitude up to `10^maxExp`. -/
def drawAmount (maxExp : Nat) : StateM StdGen Nat := do
  let e ← draw 0 maxExp
  draw 0 (10 ^ e)

def jnat (n : Nat) : Json := toJson n
def jbool (b : Bool) : Json := toJson b
def jstr (s : String) : Json := toJson s

/-! ## Art. 142 BV -/

def majorities : StateM StdGen (Array Json) := do
  let mut out := #[]
  for i in [0:400] do
    let mut yes : Array Nat := #[]
    let mut no : Array Nat := #[]
    for _ in BV.Canton.all do
      let y ← draw 0 200000
      -- every tenth case: close votes, ties included
      let n ← if i % 10 == 0 then draw (y - min y 2) (y + 2) else draw 0 200000
      yes := yes.push y
      no := no.push n
    let ys := yes
    let ns := no
    let r : BV.Returns := fun c =>
      let k := (BV.Canton.all.idxOf c)
      ⟨ys.getD k 0, ns.getD k 0⟩
    out := out.push <| Json.mkObj [
      ("yes", toJson ys), ("no", toJson ns),
      ("people", jbool (decide r.peopleAccept)),
      ("cantons", jbool (decide r.cantonsAccept)),
      ("standesYesHalves", jnat r.standesYes)]
  return out

/-! ## FIDLEG Art. 4–5 and 8–20 -/

open FIDLEG in
def kinds : List (Json × ClientKind) :=
  let figs := Id.run do
    let mut acc := []
    for b in [20000000, 20000001] do
      for r in [40000000, 40000001] do
        for e in [2000000, 2000001] do
          acc := acc ++ [(b, r, e)]
    return acc
  [(Json.mkObj [("kind", jstr "financialIntermediary")], .financialIntermediary),
   (Json.mkObj [("kind", jstr "insurer")], .insurer),
   (Json.mkObj [("kind", jstr "foreignSupervised")], .foreignSupervised),
   (Json.mkObj [("kind", jstr "centralBank")], .centralBank),
   (Json.mkObj [("kind", jstr "collectiveInvestmentScheme")], .collectiveInvestmentScheme),
   (Json.mkObj [("kind", jstr "naturalPerson")], .naturalPerson)] ++
  ([true, false].flatMap fun n => [true, false].map fun t =>
    (Json.mkObj [("kind", jstr "publicBody"), ("nationalOrSupranational", jbool n),
      ("professionalTreasury", jbool t)], .publicBody n t)) ++
  ([true, false].map fun t =>
    (Json.mkObj [("kind", jstr "pensionFund"), ("professionalTreasury", jbool t)], .pensionFund t)) ++
  ([true, false].map fun t =>
    (Json.mkObj [("kind", jstr "privateInvestmentStructure"), ("professionalTreasury", jbool t)],
      .privateInvestmentStructure t)) ++
  ([true, false].flatMap fun t => figs.map fun (b, r, e) =>
    (Json.mkObj [("kind", jstr "company"), ("professionalTreasury", jbool t),
      ("balanceSheetTotal", jnat b), ("revenue", jnat r), ("equity", jnat e)],
      .company t ⟨b, r, e⟩))

open FIDLEG in
def declarations : List (Json × Option Declaration) :=
  [(Json.null, none),
   (Json.mkObj [("declaration", jstr "toInstitutional")], some .toInstitutional),
   (Json.mkObj [("declaration", jstr "optIn")], some .optIn),
   (Json.mkObj [("declaration", jstr "onlyProfessional")], some .onlyProfessional)] ++
  ([true, false].flatMap fun k => [0, 499999, 500000, 1999999, 2000000, 5000000].map fun a =>
    (Json.mkObj [("declaration", jstr "optOut"), ("knowledge", jbool k), ("assets", jnat a)],
      some (.optOut k a)))

def segName : FIDLEG.Segment → String
  | .retail => "retail" | .professional => "professional" | .institutional => "institutional"

def segments : Array Json := Id.run do
  let mut out := #[]
  for (kj, k) in kinds do
    for (dj, d) in declarations do
      out := out.push <| Json.mkObj [("client", kj), ("declaration", dj),
        ("statutory", jstr (segName k.statutorySegment)), ("segment", jstr (segName (FIDLEG.segment k d)))]
  return out

def serviceName : FIDLEG.Service → String
  | .purchaseOrSale => "purchaseOrSale" | .receptionAndTransmission => "receptionAndTransmission"
  | .portfolioManagement => "portfolioManagement" | .transactionAdvice => "transactionAdvice"
  | .portfolioAdvice => "portfolioAdvice" | .lending => "lending"

def testName : FIDLEG.Test → String
  | .none => "none" | .appropriateness => "appropriateness" | .suitability => "suitability"

def duties : Array Json := Id.run do
  let mut out := #[]
  for seg in [FIDLEG.Segment.retail, .professional, .institutional] do
    for s in [FIDLEG.Service.purchaseOrSale, .receptionAndTransmission, .portfolioManagement,
              .transactionAdvice, .portfolioAdvice, .lending] do
      for kid in [true, false] do
        for w in [true, false] do
          let d := FIDLEG.duties seg s kid w
          out := out.push <| Json.mkObj [
            ("segment", jstr (segName seg)), ("service", jstr (serviceName s)),
            ("kidRequired", jbool kid), ("waived", jbool w),
            ("test", jstr (testName d.test)),
            ("inquiry", toJson [d.inquiry.knowledgeAndExperience, d.inquiry.financialCircumstances,
              d.inquiry.investmentObjectives]),
            ("inform", jbool d.inform), ("informNoTest", jbool d.informNoTest),
            ("keyInformationDocument", jbool d.keyInformationDocument),
            ("document", jbool d.document), ("documentAdviceReasons", jbool d.documentAdviceReasons),
            ("account", jbool d.account)]
  return out

/-! ## ERV -/

def catName : ERV.Category → String
  | .c1 => "1" | .c2 => "2" | .c3 => "3" | .c4 => "4" | .c5 => "5"

def statusName : ERV.Status → String
  | .compliant => "compliant" | .bufferShortfall => "bufferShortfall" | .belowMinimum => "belowMinimum"

def capital : StateM StdGen (Array Json) := do
  let mut out := #[]
  for _ in [0:600] do
    let cat := [ERV.Category.c1, .c2, .c3, .c4, .c5].getD (← draw 0 4) .c1
    let rwa ← draw 1000000000 20000000000
    -- capital ratios drawn around the thresholds, in basis points of RWA
    let cet1 := rwa * (← draw 300 1300) / 10000
    let at1 := rwa * (← draw 0 300) / 10000
    let t2 := rwa * (← draw 0 400) / 10000
    let lev := (cet1 + at1) * 10000 / (← draw 150 600)
    let ccyb := [0, 100, 250].getD (← draw 0 2) 0
    let c : ERV.Capital := ⟨cet1, at1, t2⟩
    let e : ERV.Exposure := ⟨rwa, lev⟩
    out := out.push <| Json.mkObj [
      ("category", jstr (catName cat)), ("cet1", jnat cet1), ("at1", jnat at1), ("t2", jnat t2),
      ("rwa", jnat rwa), ("leverageExposure", jnat lev), ("ccyb", jnat ccyb),
      ("status", jstr (statusName (ERV.status cat c e ccyb)))]
  return out

/-! ## LiqV -/

def liquidity : StateM StdGen (Array Json) := do
  let mut out := #[]
  for _ in [0:600] do
    let l1 ← drawAmount 9
    let l2a ← drawAmount 9
    let l2b ← drawAmount 9
    let outf ← drawAmount 9
    let inf ← drawAmount 9
    let h : LiqV.HqlaStock := ⟨l1, l2a, l2b⟩
    let f : LiqV.Flows := ⟨outf, inf⟩
    out := out.push <| Json.mkObj [
      ("level1", jnat l1), ("level2a", jnat l2a), ("level2b", jnat l2b),
      ("outflows", jnat outf), ("inflows", jnat inf),
      ("eligibleHqla", jnat (LiqV.eligibleHqla h)), ("netOutflow", jnat (LiqV.netOutflow f)),
      ("meetsLcr", jbool (decide (LiqV.meetsLcr h f)))]
  return out

def jdate (d : Date) : Json := jstr s!"{d.year}-{d.month}-{d.day}"

/-- Random dates from 1600 to 2399 with the calendar functions applied, for
tools/check_dates.py to compare with Python's `datetime` and `dateutil`. -/
def dates : StateM StdGen (Array Json) := do
  let mut out := #[]
  for _ in [0:600] do
    let y ← draw 1600 2399
    let m ← draw 1 12
    let d ← draw 1 (daysInMonth y m)
    let n ← draw 0 1000
    let k ← draw 0 40
    let x : Date := ⟨y, m, d⟩
    out := out.push <| Json.mkObj [
      ("date", jdate x), ("days", jnat n), ("months", jnat k),
      ("toDays", jnat x.toDays), ("weekday", jnat x.weekday),
      ("addDays", jdate (x.addDays n)), ("addMonths", jdate (x.addMonths k)),
      ("easter", jdate (easter y)),
      ("periodEnd", jdate (periodEnd commonHolidays x n)),
      ("periodEndSuspended", jdate (periodEndSuspended commonHolidays x (n % 120)))]
  return out

def all : StateM StdGen Json := do
  let m ← majorities
  let c ← capital
  let l ← liquidity
  let d ← dates
  return Json.mkObj [
    ("generator", jstr "lake exe vectors (tools/Vectors.lean), StdGen seed 2026"),
    ("majorities", toJson m), ("segments", toJson segments), ("duties", toJson duties),
    ("capital", toJson c), ("liquidity", toJson l), ("dates", toJson d)]

end Vectors

def main : IO Unit := do
  let (j, _) := (Vectors.all).run (mkStdGen 2026)
  IO.println j.compress
