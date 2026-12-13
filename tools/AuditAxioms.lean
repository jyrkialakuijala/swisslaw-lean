import Lean
import SwissLaw
import SwissLaw.Gen.Findings
open Lean Elab Command

/-- Every theorem under `SwissLaw` may depend only on Lean's standard axioms
(`propext`, `Quot.sound`, `Classical.choice`); none on `sorryAx` or on the
axiom that `native_decide` introduces (`Lean.ofReduceBool`). -/
elab "#audit_axioms" : command => do
  let env ← getEnv
  let allowed : List Name := [``propext, ``Quot.sound, ``Classical.choice]
  let mut checked := 0
  let mut bad : Array (Name × Array Name) := #[]
  for (n, ci) in env.constants.toList do
    unless (`SwissLaw).isPrefixOf n do continue
    unless ci matches .thmInfo _ | .defnInfo _ do continue
    if n.isInternal then continue
    checked := checked + 1
    let axs ← liftCoreM <| Lean.collectAxioms n
    let extra := axs.filter (fun a => !allowed.contains a)
    unless extra.isEmpty do bad := bad.push (n, extra)
  if bad.isEmpty then
    logInfo m!"audit: {checked} theorems, standard axioms only"
  else
    for (n, axs) in bad do
      logError m!"{n} depends on {axs}"

#audit_axioms
