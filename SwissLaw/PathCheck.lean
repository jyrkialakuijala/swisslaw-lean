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

/-- The (act, version, articles) whose paths are not well formed: exactly these, both
defects of the XML of earlier consolidations that Fedlex has since corrected. In LiqV
Art. 15b (2020–2023) Abs. 2 is tagged as a closing «[tab]» item of Abs. 1, so its letters
a and b carry the designations of Abs. 1's. In FINMA-GebV Art. 3 (2020–2024) the letter
printed «a^ter^ter» carries a doubled suffix. -/
theorem path_faults :
    (SwissLaw.Gen.Dated.all.map (fun x => x.versions.filterMap (fun v =>
      if v.2.pathFaults.isEmpty then none else some (x.short, v.2.version, v.2.pathFaults)))).flatten =
    [("LiqV", "2020-01-01", ["15b"]), ("LiqV", "2021-07-01", ["15b"]), ("LiqV", "2022-06-21", ["15b"]),
     ("LiqV", "2022-07-01", ["15b"]), ("LiqV", "2023-01-01", ["15b"]),
     ("FINMA-GebV", "2020-01-01", ["3"]), ("FINMA-GebV", "2021-08-01", ["3"]),
     ("FINMA-GebV", "2023-01-01", ["3"]), ("FINMA-GebV", "2024-01-01", ["3"])] := by
  decide +kernel

/-- In particular every act in force, and every act of the law ahead, is well formed. -/
theorem in_force_wellFormed :
    SwissLaw.Gen.Dated.all.all (fun x => x.versions.all (fun v =>
      decide (v.2.version ≥ "2025-01-01") → v.2.pathFaults.isEmpty)) = true := by
  decide +kernel

end SwissLaw.PathCheck
