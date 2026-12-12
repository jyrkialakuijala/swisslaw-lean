import SwissLaw.ERV.LargeExposurePositions

/-!
# The large-exposure check of a whole book — ERV Art. 95–101, RVV-FINMA

ROADMAP 22. One function from a list of counterparties (or groups of connected
counterparties), each with the parts of its total position under the
RVV-FINMA (`Positions.Parts`), to the check of each against the ERV
(`Concentration`): the total position, whether it is a large exposure (Art. 95
Abs. 1), the limit outcome (Art. 97–99), and whether it must be reported at once
(Art. 101).
-/

namespace SwissLaw.ERV.LargeExposureCheck

open SwissLaw.ERV Concentration Positions

/-- One counterparty, or group of connected counterparties (RVV-FINMA Art. 1–2),
as the bank books it. -/
structure Entry where
  name : String
  counterparty : Counterparty
  parts : Parts
  /-- What explains an exceedance, if any (Art. 99 Abs. 2–3). -/
  cause : Cause := .other
  deriving Repr

/-- The check of one entry. -/
structure Result where
  name : String
  total : CHF
  large : Bool
  outcome : Outcome
  deriving Repr, DecidableEq

def checkOne (b : Bank) (e : Entry) : Result :=
  let t := e.parts.total
  { name := e.name, total := t, large := decide (isLargeExposure b t),
    outcome := outcome b e.counterparty t e.cause }

/-- **The check of the whole book.** -/
def check (b : Bank) (es : List Entry) : List Result := es.map (checkOne b)

/-- The entries over their limit without a permitted exception (Art. 101). -/
def violations (b : Bank) (es : List Entry) : List Result :=
  (check b es).filter (·.outcome == .violation)

/-- The large exposures (Art. 95 Abs. 1), which are reportable (Art. 100 Abs. 4
Bst. a). -/
def largeExposures (b : Bank) (es : List Entry) : List Result :=
  (check b es).filter (·.large)

theorem check_length (b : Bank) (es : List Entry) : (check b es).length = es.length := by
  simp [check]

/-- An entry that is not within its limit is always a large exposure. -/
theorem checkOne_violation_large (b : Bank) (e : Entry)
    (h : (checkOne b e).outcome ≠ .withinLimit) : (checkOne b e).large = true := by
  simp only [checkOne, outcome] at *
  by_cases hw : withinLimit b e.counterparty e.parts.total
  · simp [hw] at h
  · simpa using over_limit_is_large b e.counterparty _ hw

/-- **Every violation appears among the large exposures.** -/
theorem violation_in_large (b : Bank) (es : List Entry) (r : Result)
    (h : r ∈ violations b es) : r ∈ largeExposures b es := by
  simp only [violations, largeExposures, check, List.mem_filter, List.mem_map] at *
  obtain ⟨⟨e, he, rfl⟩, hv⟩ := h
  refine ⟨⟨e, he, rfl⟩, ?_⟩
  apply checkOne_violation_large
  intro hw; rw [hw] at hv; simp at hv

/-- A book of `bankK` (300 million of adjusted Kernkapital): the group of
`LargeExposurePositions` (38 million, 12.7 %: large, within the 25 % limit), a
position of 5 million (1.7 %: neither), and one of 90 million (30 %: over the
limit, with no exception). -/
def book : List Entry :=
  [{ name := "group X", counterparty := .other, parts := groupX },
   { name := "small", counterparty := .other, parts := ⟨5000000, [], 0, 0, []⟩ },
   { name := "big", counterparty := .other, parts := ⟨90000000, [], 0, 0, []⟩ }]

example : (check bankK book).map (·.outcome) = [.withinLimit, .withinLimit, .violation] := by
  decide
example : (largeExposures bankK book).map (·.name) = ["group X", "big"] := by decide
example : (violations bankK book).map (·.name) = ["big"] := by decide

end SwissLaw.ERV.LargeExposureCheck
