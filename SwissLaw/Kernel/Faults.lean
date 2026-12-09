/-!
# Findings: a typed record of what is wrong or doubtful in the text

Every finding belongs to one of five families and has one basis. The basis
says how far to trust it:

* `proved`: a theorem of this library states it, and the finding carries that
  theorem (`evidence`). The kernel has checked it against the model.
* `mechanical`: a deterministic tool found it in the official text (a pattern,
  a count). Exact, but only as good as the pattern.
* `reading`: a judgment about what the text means. Never counted as proved;
  a second reading is recorded under `data/verify/`.

The three are never added into one headline number.
-/

namespace SwissLaw.Faults

inductive Family where
  /-- A citation that does not lead where it should. -/
  | reference
  /-- Numbering: gaps, duplicates, designations out of sequence. -/
  | numbering
  /-- Wording: terms the law itself has replaced, inconsistent terms. -/
  | wording
  /-- Logic: gaps, overlaps, cases the rules do not decide. -/
  | logic
  /-- Outdated: deadlines passed, bodies that no longer exist, spent rules. -/
  | outdated
  deriving DecidableEq, Repr

inductive Basis where
  | proved
  | mechanical
  | reading
  deriving DecidableEq, Repr

/-- A statement together with its proof. -/
structure Evidence where
  claim : Prop
  proof : claim

/-- Package a theorem as evidence: `proved Gen.FINMAG.ref_faults`. -/
def proved {p : Prop} (h : p) : Evidence := ⟨p, h⟩

structure Finding where
  /-- Stable identifier, for example `FINMAG-59-1-ref`. -/
  id : String
  family : Family
  basis : Basis
  /-- The act and provision concerned. -/
  act : String
  site : String
  summary : String
  /-- Present exactly for proved findings. -/
  evidence : Option Evidence := none

/-- The invariant of the record: a finding is marked proved exactly when it
carries a proof. -/
def Finding.wellFormed (f : Finding) : Bool :=
  (f.basis == .proved) == f.evidence.isSome

def count (fs : List Finding) (fam : Family) (b : Basis) : Nat :=
  (fs.filter fun f => f.family == fam && f.basis == b).length

end SwissLaw.Faults
