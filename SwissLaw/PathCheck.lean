import SwissLaw.Kernel.Path
import SwissLaw.Gen.Dated

/-!
# Every generated path is well formed

For every version of every act the project has (the earlier consolidations since 2020,
the one in force, and those of the law ahead), every subdivision's path parses as a typed
`Path`, renders back to the same string, occurs once in its article, and has its parent
in the article as well (`Act.pathFaults`, `SwissLaw.Kernel.Path`).
-/

namespace SwissLaw.PathCheck
open SwissLaw.Fedlex

/-- The (act, version, articles) whose paths are not well formed: exactly these, all
defects of the XML of earlier consolidations that Fedlex has since corrected. In LiqV
Art. 15b (2020–2023) Abs. 2 is tagged as a closing «[tab]» item of Abs. 1, so its letters
a and b carry the designations of Abs. 1's. In FINMA-GebV Art. 3 (2020–2024) the letter
printed «a^ter^ter» carries a doubled suffix. In OR Art. 361 and 362 (2023) the lists of
provisions that may not be departed from are tagged as items numbered «Artikel 323:»; from
2024 they are text. In AVO Art. 216 (2016–2024) the repealed range «7–9» is followed by
paragraphs 8 and 9 again, so they occur twice. -/
theorem path_faults :
    (SwissLaw.Gen.Dated.all.map (fun x => x.versions.filterMap (fun v =>
      if v.2.pathFaults.isEmpty then none else some (x.short, v.2.version, v.2.pathFaults)))).flatten =
    [("LiqV", "2020-01-01", ["15b"]), ("LiqV", "2021-07-01", ["15b"]), ("LiqV", "2022-06-21", ["15b"]),
     ("LiqV", "2022-07-01", ["15b"]), ("LiqV", "2023-01-01", ["15b"]),
     ("FINMA-GebV", "2020-01-01", ["3"]), ("FINMA-GebV", "2021-08-01", ["3"]),
     ("FINMA-GebV", "2023-01-01", ["3"]), ("FINMA-GebV", "2024-01-01", ["3"]),
     ("OR", "2023-01-01", ["361", "362"]), ("OR", "2023-02-09", ["361", "362"]),
     ("OR", "2023-09-01", ["361", "362"]),
     ("AVO", "2016-01-01", ["216"]), ("AVO", "2023-01-23", ["216"]), ("AVO", "2024-01-01", ["216"])] := by
  decide +kernel

/-- In particular every act in force, and every act of the law ahead, is well formed. -/
theorem in_force_wellFormed :
    SwissLaw.Gen.Dated.all.all (fun x => x.versions.all (fun v =>
      decide (v.2.version ≥ "2025-01-01") → v.2.pathFaults.isEmpty)) = true := by
  decide +kernel

/-- Points that continue a list after a sentence are read as points: «2. Erfolgsrechnung»
in KKV-FINMA Anhang 2 is written as a paragraph after the points 1.1 … 1.14, yet points 1,
2 and 3 are there; so are the parts A, B and C of LiqV Anhang 1a, where B and C follow the
points of A as paragraphs. -/
theorem continued_lists :
    ((SwissLaw.Gen.KKV_FINMA.act.annexes.find? (·.id == "Anhang 2")).map fun a =>
        (a.subs.map (·.1)).filter fun p => p == "1" || p == "2" || p == "3") = some ["1", "2", "3"] ∧
    ((SwissLaw.Gen.LiqV.act.annexes.find? (·.id == "Anhang 1a")).map fun a =>
        (a.subs.map (·.1)).filter fun p => p == "A" || p == "B" || p == "C") = some ["A", "B", "C"] := by
  decide +kernel

end SwissLaw.PathCheck
