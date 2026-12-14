#!/usr/bin/env python3
"""Mutation test: change a statutory constant or comparison in the formal
models, one at a time, and check that some theorem or test in the same file
then fails. A mutation that still compiles means the theorems do not pin that
part of the rule down.

  python3 -I tools/mutate.py          (needs a built library: lake build)
"""
import os, pathlib, shutil, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LEAN = pathlib.Path(shutil.which("lean") or (pathlib.Path.home() / ".elan" / "bin" / "lean"))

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
    # ROADMAP 176: the modules added since. Nine of these survived at first; each now has a
    # worked example from the statute (or, for a constant no rule uses yet, its figure pinned).

 ("SwissLaw/LiqV/Ratios.lean", "75 * f.outflows / 100", "70 * f.outflows / 100", "inflows count up to 70 % (Art. 16 Abs. 2 LiqV)"),
 ("SwissLaw/LiqV/Ratios.lean", "let cap40 := 2 * h.level1 / 3", "let cap40 := 3 * h.level1 / 4", "category 2 up to 3/4 of category 1 (Art. 15c LiqV)"),
 ("SwissLaw/LiqV/Ratios.lean", "atLeastRate s.asf s.rsf 8000", "atLeastRate s.asf s.rsf 7900", "stand-alone NSFR of 0,79 (Art. 17h Abs. 4 LiqV)"),
 ("SwissLaw/LiqV/Ratios.lean", "⟨h.level1, h.level2a * 85 / 100, h.level2b * 50 / 100⟩", "⟨h.level1, h.level2a * 85 / 100, h.level2b * 60 / 100⟩", "haircut of 40 % on category 2b (Art. 15b Abs. 6 LiqV)"),
 ("SwissLaw/LiqV/Outflows.lean", "| .retailStable => 500", "| .retailStable => 300", "stable retail deposits at 3 % (Anhang 2 Ziff. 1.1.1 LiqV)"),
 ("SwissLaw/LiqV/Outflows.lean", "| .otherFinancial, true => 10000", "| .otherFinancial, true => 4000", "liquidity facility to a financial institution at 40 % (Ziff. 8.1.4)"),
 ("SwissLaw/LiqV/Outflows.lean", "| .collateralValuation => 2000", "| .collateralValuation => 1500", "valuation changes of collateral at 15 % (Ziff. 5.7)"),
 ("SwissLaw/ERV/Software.lean", "def maxPeriod : Nat := 36", "def maxPeriod : Nat := 48", "software amortised over four years (Art. 32 Abs. 2bis ERV)"),
 ("SwissLaw/ERV/Software.lean", "def otherPositionsWeight : BasisPoints := 10000", "def otherPositionsWeight : BasisPoints := 8000", "software weighted at 80 % (Anhang 3 Ziff. 6.6 ERV)"),
 ("SwissLaw/ERV/LargeExposurePositions.lean", "if qualifies then rateOfCeil 2000 nominal", "if qualifies then rateOfCeil 2500 nominal", "covered bonds at 25 % (Art. 17 RVV-FINMA)"),
 ("SwissLaw/ERV/LargeExposurePositions.lean", "| .margin true _ => 0", "| .margin true b => b", "a bankruptcy-remote margin counted (Art. 15 Bst. b RVV-FINMA)"),
 ("SwissLaw/ERV/LargeExposurePositions.lean", "| .c3 => if immaterialCat3 then 200 else 25", "| .c3 => if immaterialCat3 then 25 else 25", "no 2 % threshold for category 3 (Art. 19 Abs. 5 RVV-FINMA)"),
 ("SwissLaw/ERV/Capital.lean", "def minimumLayers : Layered := ⟨450, 150, 200⟩", "def minimumLayers : Layered := ⟨450, 150, 250⟩", "minimum of 8,5 % (Art. 42 ERV)"),
 ("SwissLaw/ERV/Countercyclical.lean", "def cap : BasisPoints := 250", "def cap : BasisPoints := 300", "countercyclical buffer up to 3 % (Art. 44 ERV)"),
 ("SwissLaw/ERV/OperationalRisk.lean", "def lower : CHF := 1250000000", "def lower : CHF := 1000000000", "first bucket ends at 1 billion (Art. 89 ERV)"),
 ("SwissLaw/BankG/LicenceConditions.lean", "def minimumCapital : CHF := 10000000", "def minimumCapital : CHF := 5000000", "minimum capital of 5 million (Art. 15 BankV)"),
 ("SwissLaw/GwG/DueDiligence.lean", "def cashThreshold : CHF := 15000", "def cashThreshold : CHF := 25000", "cash transactions from 25 000 francs (Art. 51 GwV-FINMA)"),
 ("SwissLaw/FinfraG/Derivatives.lean", "def fcThreshold : CHF := 8000000000", "def fcThreshold : CHF := 8000000001", "financial counterparty threshold 8 billion + 1 (Art. 99 FinfraV)"),
 ("SwissLaw/FinfraG/Holdings.lean", "def maxOptingUp : Nat := 14700", "def maxOptingUp : Nat := 15000", "opting-up to 50 % (Art. 135 FinfraG)"),
 ("SwissLaw/Penal/MoneyLaundering.lean", "def corporateFineCap : CHF := 5000000", "def corporateFineCap : CHF := 10000000", "corporate fine up to 10 million (Art. 102 StGB)"),
 ("SwissLaw/DelegationBounds.lean", "def sandboxCap : CHF := 1000000", "def sandboxCap : CHF := 2000000", "sandbox up to 2 million (Art. 6 BankV)"),
 ("SwissLaw/FINMAG/FeeSchedule.lean", "def flatBase : CHF := 3000", "def flatBase : CHF := 2000", "flat fee base 2000 (FINMA-GebV)"),
 ("SwissLaw/BankG/DepositProtection.lean", "def insurerDays : Nat := 7", "def insurerDays : Nat := 10", "the insurer pays within 10 days (Art. 37j BankG)"),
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
