import SwissLaw
import Lean

/-!
# Unused hypotheses and unreferenced definitions (ROADMAP 184)

`lake env lean --run tools/Lint.lean` prints, for the hand-written modules (not `SwissLaw.Gen`):

* `hyp <theorem> <binder>`: a hypothesis (a binder whose type is a proposition) that the proof
  term never mentions. The theorem then holds without it, so its statement is weaker than it
  could be, or the hypothesis is there only to mirror the statute. Lean's own linter is
  syntactic: it does not see a hypothesis that `omega` or `simp` had at hand but did not need,
  nor one named `_h`.
* `def <definition>`: a definition no other declaration of the environment refers to.
  `tools/lint.py` drops those a worked example or a tool names.

Each line also gives the module.
-/

open Lean Meta

def handWritten (env : Environment) (n : Name) : Option Name := do
  let idx ← env.getModuleIdxFor? n
  let m := env.header.moduleNames[idx.toNat]!
  if (`SwissLaw).isPrefixOf m && !(`SwissLaw.Gen).isPrefixOf m then some m else none

/-- The names of the Prop binders of a theorem that its proof does not mention. -/
def unusedHyps (type value : Expr) : MetaM (List Name) := do
  let n := type.getForallArity
  lambdaBoundedTelescope value n fun xs body => do
    let mut out := []
    for i in [0:xs.size] do
      let x := xs[i]!
      let t ← inferType x
      if !(← isProp t) then continue
      let id := x.fvarId!
      let later ← xs[i+1:].toArray.anyM fun y => return (← inferType y).containsFVar id
      if !body.containsFVar id && !later then
        out := (← x.fvarId!.getUserName) :: out
    return out.reverse

unsafe def main : IO Unit := do
  enableInitializersExecution
  initSearchPath (← findSysroot) ["./.lake/build/lib/lean"]
  let env ← importModules #[{ module := `SwissLaw }] {} (loadExts := true)
  let mut referenced : NameSet := {}
  for (_, c) in env.constants.toList do
    for r in c.type.getUsedConstants ++ (c.value?.map (·.getUsedConstants)).getD #[] do
      referenced := referenced.insert r
  let ctx : Core.Context := { fileName := "<lint>", fileMap := default, maxHeartbeats := 0 }
  for (n, c) in env.constants.toList do
    if n.isInternalDetail then continue
    let some m := handWritten env n | continue
    match c with
    | .thmInfo t =>
      if n matches .str _ "sizeOf_spec" then continue
      let (hs, _) ← (MetaM.run' (unusedHyps t.type t.value)).toIO ctx { env }
      for h in hs do
        IO.println s!"hyp {n} {h.eraseMacroScopes} {m}"
    | .defnInfo _ =>
      let derived := isInstanceCore env n || env.isProjectionFn n || isAuxRecursor env n ||
        isNoConfusion env n || n.isInternal ||
        (match n with | .str _ s => s.startsWith "inst" || s == "ctorIdx" || s == "toCtorIdx" ||
                          s.startsWith "match_" || s.startsWith "proof_" | _ => false)
      if !referenced.contains n && !derived then
        IO.println s!"def {n} {m}"
    | _ => pure ()
