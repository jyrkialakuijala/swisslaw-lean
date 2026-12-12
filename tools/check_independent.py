"""Lean's test vectors (docs/data/vectors.json) recomputed by other methods.

The web calculators of docs/calc.js transcribe the Lean definitions, so they can share a misreading
with them. This tool recomputes four sections a different way:

* liquidity (LiqV Art. 15c, 16): the Basel formula, see below;
* netting (RVV-FINMA Art. 11–12): the largest offset by the min-cut formula
  min over k of (longs of ranks 1..k + shorts of ranks k+1..n), where Lean offsets rank by rank;
* software (ERV Art. 32 Abs. 2bis, 66 Abs. 6): in exact fractions; Lean rounds the prudential
  amortisation up to the franc;
* outflowRates (LiqV Anhang 2, 2027): against data/liqv-anhang2-2027.json, a transcription of the
  annex an agent made from the statute text without seeing the Lean.

The liquidity section:

Lean caps category 2a first and then fits category 2b into what the caps leave, in whole francs.
This tool computes the same quantities in exact fractions by the formula of the Basel standard
(LCR30.46), which states the caps as two adjustments:

  adj15 = max(L2B − 15/85·(L1 + L2A), L2B − 15/60·L1, 0)
  adj40 = max(L2A + L2B − adj15 − 2/3·L1, 0)
  HQLA  = L1 + L2A + L2B − adj15 − adj40          (all after the haircuts of Art. 15b Abs. 4, 6)

and the net outflow of Art. 16 Abs. 1–2 LiqV as outflows − min(inflows, 75 % of outflows). It
reads the random cases Lean wrote (docs/data/vectors.json, «liquidity»). Each Lean figure
must lie within its rounding of the exact one. Lean rounds down at each division, so its HQLA
is at most the exact one and at most 4 francs below it, and its net outflow is at least the
exact one and less than 1 franc above it. The verdict must agree wherever the margin exceeds
the rounding.

  python3 -I tools/check_independent.py
"""
import json, pathlib, sys
from fractions import Fraction as F

ROOT = pathlib.Path(__file__).resolve().parent.parent
HQLA_SLACK, NET_SLACK = 4, 1


def exact_hqla(l1, l2a, l2b):
    l2a, l2b = F(l2a) * F(85, 100), F(l2b) * F(50, 100)
    adj15 = max(l2b - F(15, 85) * (l1 + l2a), l2b - F(15, 60) * l1, F(0))
    adj40 = max(l2a + l2b - adj15 - F(2, 3) * l1, F(0))
    return l1 + l2a + l2b - adj15 - adj40


def exact_net(o, i):
    return o - min(F(i), F(75, 100) * o)


def check_netting(cases):
    bad = []
    for k, c in enumerate(cases):
        L, Sh = c["longs"], c["shorts"]
        best = min(sum(L[:j]) + sum(Sh[j:]) for j in range(len(L) + 1))
        if c["offset"] != best or c["net"] != sum(L) - best:
            bad.append(f"netting[{k}]: Lean offset {c['offset']}, min cut {best}")
    return bad, f"{len(cases)} nettings equal to the min cut"


def check_software(cases):
    bad = []
    for k, c in enumerate(cases):
        cost, acc, m, p = c["cost"], c["accounting"], c["months"], c["period"]
        prud = min(F(cost), F(cost * m, p))
        book = cost - acc
        ded = max(prud - acc, F(0))
        wtd = min(F(book), cost - prud)
        if c["deductionOther"] != book:
            bad.append(f"software[{k}]: other banks deduct {c['deductionOther']}, book value {book}")
        if not (ded <= c["deductionSystemic"] < ded + 1):
            bad.append(f"software[{k}]: deduction Lean {c['deductionSystemic']}, exact {float(ded):.2f}")
        if not (wtd - 1 < c["weightedSystemic"] <= wtd):
            bad.append(f"software[{k}]: weighted Lean {c['weightedSystemic']}, exact {float(wtd):.2f}")
        if c["deductionSystemic"] + c["weightedSystemic"] != book:
            bad.append(f"software[{k}]: deducted + weighted ≠ book value")
    return bad, f"{len(cases)} software assets within a franc of the exact amounts"


# Lean's (item, variant) → the transcription's (item, variant word).
RENAME = {("8.1.2", "credit"): ("8.1.2.1", ""), ("8.1.2", "liquidity"): ("8.1.2.2", ""),
          ("8.1.4", "credit"): ("8.1.4.1", ""), ("8.1.4", "liquidity"): ("8.1.4.2", ""),
          ("9.1-9.2", "historical"): ("9.1", "durchschnittlich"), ("9.1-9.2", "nominal"): ("9.1", "Nominal")}


def check_rates(rows):
    annex = json.loads((ROOT / "data" / "liqv-anhang2-2027.json").read_text())
    bad, used = [], set()
    for r in rows:
        z, v = RENAME.get((r["ziff"], r["variant"]), (r["ziff"], ""))
        cand = [a for a in annex if a["ziff"] == z and (not v or v in a["variant"])]
        rates = {a["rate"] for a in cand}
        used.update(id(a) for a in cand)
        if len(rates) != 1 or rates.pop() * 100 != r["rate"]:
            bad.append(f"outflowRates: Ziff. {r['ziff']} {r['variant']}: Lean {r['rate'] / 100:g} %, "
                       f"annex {sorted(a['rate'] for a in cand)}")
    unused = [a["ziff"] for a in annex if id(a) not in used]
    return bad, (f"{len(rows)} outflow rates equal to Anhang 2" +
                 (f" (not a class of their own in Lean: Ziff. {', '.join(sorted(set(unused)))})" if unused else ""))


def main():
    v = json.loads((ROOT / "docs" / "data" / "vectors.json").read_text())
    others = [check_netting(v["netting"]), check_software(v["software"]), check_rates(v["outflowRates"])]
    cases = v["liquidity"]
    bad, worst_h, worst_n, close = [], F(0), F(0), 0
    for k, c in enumerate(cases):
        h = exact_hqla(c["level1"], c["level2a"], c["level2b"])
        n = exact_net(c["outflows"], c["inflows"])
        dh, dn = h - c["eligibleHqla"], c["netOutflow"] - n
        worst_h, worst_n = max(worst_h, dh), max(worst_n, dn)
        if not (0 <= dh <= HQLA_SLACK):
            bad.append(f"liquidity[{k}]: HQLA Lean {c['eligibleHqla']}, exact {float(h):.2f}")
        if not (0 <= dn < NET_SLACK):
            bad.append(f"liquidity[{k}]: net outflow Lean {c['netOutflow']}, exact {float(n):.2f}")
        if abs(h - n) <= HQLA_SLACK + NET_SLACK:
            close += 1
        elif (n <= h) != c["meetsLcr"]:
            bad.append(f"liquidity[{k}]: Lean says meets={c['meetsLcr']}, exact {float(h):.2f} vs {float(n):.2f}")
    lines = []
    for b2, line in others:
        bad += b2
        lines.append(line)
    for b in bad[:20]:
        print(b)
    print("check_independent: " + "; ".join(lines))
    print(f"check_independent: {len(cases)} random LCR cases; HQLA within {float(worst_h):.2f} francs of the exact "
          f"Basel formula, net outflow within {float(worst_n):.2f}; verdicts agree"
          + (f" ({close} within the rounding not compared)" if close else "")
          + (f"; {len(bad)} DISAGREE" if bad else ""))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
