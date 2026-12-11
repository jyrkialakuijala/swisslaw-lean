#!/usr/bin/env python3
"""Mutation test: change a statutory constant or comparison in the formal
models, one at a time, and check that some theorem or test in the same file
then fails. A mutation that still compiles means the theorems do not pin that
part of the rule down.

  python3 -I tools/mutate.py          (needs a built library: lake build)
"""
import os, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LEAN = pathlib.Path.home() / ".elan" / "bin" / "lean"

# (file, original text, mutated text, what the mutation means)
MUTATIONS = [
    ("SwissLaw/BV/Majorities.lean", "Canton.totalStandesHalves < 2 * r.standesYes",
     "Canton.totalStandesHalves ≤ 2 * r.standesYes", "a tie of the cantons accepts (Art. 142 Abs. 2 BV)"),
    ("SwissLaw/BankG/DepositProtection.lean", "def privilegeCap : CHF := 100000",
     "def privilegeCap : CHF := 100001", "privilege of 100 001 francs (Art. 37a BankG)"),
    ("SwissLaw/ERV/Systemic.lean", "def baseRequirement : Pair := ⟨45000, 128600⟩",
     "def baseRequirement : Pair := ⟨45000, 128000⟩", "base requirement 12,80 % (Art. 129 ERV)"),
    ("SwissLaw/LiqV/Ratios.lean", "def meetsLcr (h : HqlaStock) (f : Flows) : Prop := netOutflow f ≤ eligibleHqla h",
     "def meetsLcr (h : HqlaStock) (f : Flows) : Prop := netOutflow f < eligibleHqla h", "LCR of exactly 100 % fails"),
    ("SwissLaw/GwG/DueDiligence.lean", "decide (pct 25 ≤ s.votes)",
     "decide (pct 24 ≤ s.votes)", "24 % of votes suffices (Art. 56 GwV-FINMA)"),
    ("SwissLaw/ERV/Concentration.lean", "atLeastRate position b.base 1000",
     "atLeastRate position b.base 999", "large exposure from 9,99 % (Art. 95 ERV)"),
    ("SwissLaw/Time.lean", "(d.month == 7 && d.day ≥ 15)",
     "(d.month == 7 && d.day ≥ 16)", "summer suspension from 16 July (Art. 46 BGG)"),
    ("SwissLaw/Time.lean", "t + 2 == e || t == e + 1",
     "t + 3 == e || t == e + 1", "Good Friday on Thursday"),
    ("SwissLaw/KAG/Diversification.lean", "def art78abs1 (h : Holdings) : Bool := h.all (· ≤ pct 10)",
     "def art78abs1 (h : Holdings) : Bool := h.all (· ≤ pct 11)", "11 % per issuer (Art. 78 KKV)"),
    ("SwissLaw/FINMAG/Levy.lean", "if banks + firms > 10 then 150000",
     "if banks + firms ≥ 10 then 150000", "lump sum from ten institutions (Art. 16 FINMA-GebV)"),
]


def main():
    env = dict(os.environ, LEAN_PATH=str(ROOT / ".lake" / "build" / "lib" / "lean"))
    survived = 0
    for path, old, new, what in MUTATIONS:
        p = ROOT / path
        text = p.read_text(encoding="utf-8")
        if text.count(old) != 1:
            print(f"SKIP {path}: mutation site not found exactly once: {old}")
            survived += 1
            continue
        try:
            p.write_text(text.replace(old, new), encoding="utf-8")
            r = subprocess.run([str(LEAN), str(p)], cwd=ROOT, env=env, capture_output=True, text=True)
        finally:
            p.write_text(text, encoding="utf-8")
        killed = r.returncode != 0
        survived += not killed
        print(f"{'killed  ' if killed else 'SURVIVED'} {path}: {what}")
    print(f"mutate: {len(MUTATIONS) - survived} of {len(MUTATIONS)} mutations caught")
    sys.exit(1 if survived else 0)


if __name__ == "__main__":
    main()
