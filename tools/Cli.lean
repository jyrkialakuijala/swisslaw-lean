import SwissLaw
import Lean.Data.Json

/-!
# `lake exe swisslaw`: the executable rules from the command line

Reads one JSON request per line on standard input and writes one JSON answer
per line. The answers are computed by the same definitions the theorems are
about. Requests:

    {"rule":"capital","category":"3","cet1":…,"at1":…,"t2":…,"rwa":…,"leverageExposure":…,"ccyb":…}
    {"rule":"liquidity","level1":…,"level2a":…,"level2b":…,"outflows":…,"inflows":…}
    {"rule":"majority","yes":[26 numbers],"no":[26 numbers]}       -- cantons in BV Art. 1 order
    {"rule":"period","date":"2026-7-17","days":30,"suspension":true}  -- Art. 44–46 BGG, common holidays

Example: echo '{"rule":"period","date":"2026-7-17","days":30,"suspension":true}' | lake exe swisslaw
-/

open Lean SwissLaw

namespace Cli

def nat (j : Json) (k : String) : Except String Nat := do
  let v ← j.getObjVal? k
  v.getNat?

def natArr (j : Json) (k : String) : Except String (Array Nat) := do
  let v ← (← j.getObjVal? k).getArr?
  v.mapM (·.getNat?)

def parseDate (s : String) : Except String Date :=
  match (s.splitOn "-").map String.toNat? with
  | [some y, some m, some d] =>
    let x : Date := ⟨y, m, d⟩
    if x.valid then .ok x else .error s!"no such date: {s}"
  | _ => .error s!"date must be Y-M-D: {s}"

def showDate (d : Date) : String := s!"{d.year}-{d.month}-{d.day}"

def category : String → Except String ERV.Category
  | "1" => .ok .c1 | "2" => .ok .c2 | "3" => .ok .c3 | "4" => .ok .c4 | "5" => .ok .c5
  | c => .error s!"category must be 1–5, not {c}"

def answer (j : Json) : Except String Json := do
  match ← (← j.getObjVal? "rule").getStr? with
  | "capital" =>
    let cat ← category (← (← j.getObjVal? "category").getStr?)
    let c : ERV.Capital := ⟨← nat j "cet1", ← nat j "at1", ← nat j "t2"⟩
    let e : ERV.Exposure := ⟨← nat j "rwa", ← nat j "leverageExposure"⟩
    let s := match ERV.status cat c e (← nat j "ccyb") with
      | .compliant => "compliant" | .bufferShortfall => "bufferShortfall" | .belowMinimum => "belowMinimum"
    return Json.mkObj [("status", toJson s)]
  | "liquidity" =>
    let h : LiqV.HqlaStock := ⟨← nat j "level1", ← nat j "level2a", ← nat j "level2b"⟩
    let f : LiqV.Flows := ⟨← nat j "outflows", ← nat j "inflows"⟩
    return Json.mkObj [("eligibleHqla", toJson (LiqV.eligibleHqla h)),
      ("netOutflow", toJson (LiqV.netOutflow f)), ("meetsLcr", toJson (decide (LiqV.meetsLcr h f)))]
  | "majority" =>
    let ys ← natArr j "yes"
    let ns ← natArr j "no"
    unless ys.size == 26 && ns.size == 26 do throw "yes and no need 26 numbers each"
    let r : BV.Returns := fun c => let k := BV.Canton.all.idxOf c; ⟨ys.getD k 0, ns.getD k 0⟩
    return Json.mkObj [("people", toJson (decide r.peopleAccept)),
      ("cantons", toJson (decide r.cantonsAccept)), ("standesYesHalves", toJson r.standesYes)]
  | "period" =>
    let d ← parseDate (← (← j.getObjVal? "date").getStr?)
    let n ← nat j "days"
    let susp := (j.getObjValAs? Bool "suspension").toOption.getD false
    let e := if susp then periodEndSuspended commonHolidays d n else periodEnd commonHolidays d n
    return Json.mkObj [("lastDay", toJson (showDate e))]
  | r => throw s!"unknown rule {r}"

end Cli

partial def loop (stdin : IO.FS.Stream) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then return
  let line := line.trimAscii.toString
  unless line.isEmpty do
    let out := match Json.parse line >>= Cli.answer with
      | .ok j => j
      | .error e => Json.mkObj [("error", toJson e)]
    IO.println out.compress
  loop stdin

def main : IO Unit := do loop (← IO.getStdin)
