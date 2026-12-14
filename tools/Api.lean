import Lean

/-!
# `lake exe api`: the public surface as JSON

Lists every theorem and definition of the hand-written modules (not the
generated `SwissLaw.Gen.*` data) with its module, kind and docstring, and the
theorem's statement. Writes JSON to standard output; docs/api.html reads it
from docs/data/api.json. This takes the place of doc-gen4, which would need
a large toolchain dependency for a library of this size.
-/

open Lean Meta

unsafe def main : IO Unit := do
  enableInitializersExecution
  initSearchPath (← findSysroot) ["./.lake/build/lib/lean"]
  let env ← importModules #[{ module := `SwissLaw }] {} (loadExts := true)
  let mut out : Array Json := #[]
  for (n, ci) in env.constants.map₁.toList do
    unless (`SwissLaw).isPrefixOf n do continue
    if n.isInternal || n.isInternalDetail then continue
    -- lemmas the compiler derives for structures and inductives
    if [`sizeOf_spec, `inj, `injEq, `ext, `ext_iff, `eq_def, `eq_1, `eq_2, `noConfusion,
        `mk.injEq, `mk.inj, `toCtorIdx, `ofNat_toCtorIdx].any (fun s => s.isSuffixOf n) then continue
    if n.toString.endsWith "_def" || (n.toString.splitOn ".eq_").length > 1 then continue
    let some mod := env.getModuleIdxFor? n | continue
    let modName := env.header.moduleNames[mod.toNat]!
    if (`SwissLaw.Gen).isPrefixOf modName then continue
    let kind := match ci with
      | .thmInfo _ => "theorem" | .defnInfo _ => "def" | .inductInfo _ => "type"
      | .ctorInfo _ => "ctor" | _ => "other"
    if kind == "ctor" || kind == "other" then continue
    let doc ← findDocString? env n
    if kind != "theorem" && doc.isNone then continue
    let stmt ← if kind == "theorem" then
        (do
          let r ← ((ppExpr ci.type).run' {} |>.run' { fileName := "", fileMap := default } { env }).toBaseIO
          -- `CHF` and `BasisPoints` are notations for `Nat` (SwissLaw/Money.lean); the printer would
          -- write the one declared last for every `Nat`, a year or a count included.
          pure (match r with | .ok f => (toString f).replace "BasisPoints" "Nat" | .error _ => ""))
      else pure ""
    out := out.push <| Json.mkObj [("name", toJson n.toString), ("module", toJson modName.toString),
      ("kind", toJson kind), ("doc", toJson (doc.getD "")), ("statement", toJson stmt)]
  let sorted := out.qsort (fun a b => (a.getObjValD "name").compress < (b.getObjValD "name").compress)
  IO.println (Json.arr sorted).compress
