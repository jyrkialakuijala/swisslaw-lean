"""Lean's test vectors (docs/data/vectors.json) recomputed by other methods.

The web calculators of docs/calc.js transcribe the Lean definitions, so they can share a misreading
with them. This tool recomputes four sections a different way:

* liquidity (LiqV Art. 15c, 16): the Basel formula, see below;
* netting (RVV-FINMA Art. 11–12): the largest offset by the min-cut formula
  min over k of (longs of ranks 1..k + shorts of ranks k+1..n), where Lean offsets rank by rank;
* software (ERV Art. 32 Abs. 2bis, 66 Abs. 6): in exact fractions; Lean rounds the prudential
  amortisation up to the franc;
* outflowRates (LiqV Anhang 2, 2027): against data/liqv-anhang2-2027.json, a transcription of the
  annex an agent made from the statute text without seeing the Lean;
* majorities (Art. 142 BV): the cantons and the half cantons read from the text of Art. 1 and
  Art. 142 Abs. 4 BV in sources/, the majorities counted in exact fractions of a Standesstimme;
* capital (ERV Art. 42, 42c, 44, Anhang 8): the minimum and the buffer of the bank's category as
  layers (CET1, Tier 1, total), each a share of the RWA compared in exact fractions; the
  countercyclical buffer in CET1, so on every layer; Tier 1 of 3 % of the Gesamtengagement.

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


def statute(abbrev):
    """The text in force of an act, from sources/."""
    return sorted((ROOT / "sources").glob(f"SR-*-{abbrev}-de-*.txt"))[-1].read_text(encoding="utf-8")


def cantons_from_bv():
    """[(canton, Standesstimme)] in the order of Art. 1 BV; ½ for those of Art. 142 Abs. 4."""
    bv = statute("BV")
    art1 = bv[bv.index("\nArt. 1 "):]
    names = art1[art1.index("die Kantone ") + 12:art1.index(" bilden die")]
    names = [n.strip() for n in names.replace(" und ", ", ").split(",")]
    art142 = bv[bv.index("\nArt. 142 "):]
    half = art142[art142.index("4 Die Kantone ") + 14:art142.index(" haben je eine halbe")]
    half = {n.strip() for n in half.replace(" und ", ", ").split(",")}
    assert len(names) == 26 and len(half) == 6 and half <= set(names), (names, half)
    return [(n, F(1, 2) if n in half else F(1)) for n in names]


def check_majorities(cases):
    cantons, bad = cantons_from_bv(), []
    total = sum(w for _, w in cantons)
    for k, c in enumerate(cases):
        ys, ns = c["yes"], c["no"]
        people = sum(ys) > sum(ns)                                   # Art. 142 Abs. 1: «die Mehrheit der Stimmenden»
        standes = sum(w for (_, w), y, n in zip(cantons, ys, ns) if y > n)   # Abs. 3: the canton's result
        if people != c["people"]:
            bad.append(f"majorities[{k}]: people Lean {c['people']}, count {people}")
        if standes * 2 != c["standesYesHalves"] or (standes > total / 2) != c["cantons"]:
            bad.append(f"majorities[{k}]: Standesstimmen Lean {c['standesYesHalves']}/2 {c['cantons']}, "
                       f"count {standes} of {total}")
    return bad, f"{len(cases)} votes counted from Art. 1 and 142 BV"


# ERV Anhang 8: per category of Anhang 3 BankV, the buffer in % of the RWA by layer
# (CET1, AT1 or better, T2 or better); the minimum is the same for every category (Art. 42, 42c).
MINIMUM = (F(45, 10), F(15, 10), F(2))
BUFFER = {"1": (F(37, 10), F(5, 10), F(6, 10)), "2": (F(37, 10), F(5, 10), F(6, 10)),
          "3": (F(33, 10), F(3, 10), F(4, 10)), "4": (F(29, 10), F(1, 10), F(2, 10)),
          "5": (F(25, 10), F(0), F(0))}


def check_annex8():
    """The figures above against the annex's text in the cache, when there is one (the annex is not
    in sources/): the row «Eigenmittelpuffer» and its parts, and the totals."""
    import html, re
    p = ROOT / ".cache" / "fedlex" / "ERV.xml"
    if not p.exists():
        return
    t = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", p.read_text(encoding="utf-8"))))
    start = t.index("Mindesteigenmittel und Eigenmittelpuffer in %")
    a8 = t[start:t.index("Anhang 9", start)]
    four = lambda m: [F(x.replace(",", ".")) for x in re.findall(r"([\d,]+) %", m.group(1))]
    buf = re.search(r"Eigenmittelpuffer ((?:[\d,]+ % ?){4})", a8)
    hard = re.search(r"davon hartes Kernkapital ((?:[\d,]+ % ?){4})", a8[buf.end():])
    tot = re.search(r"Mindesteigenmittel \+ Eigenmittelpuffer ((?:[\d,]+ % ?){4})", a8)
    for i, c in enumerate(["2", "3", "4", "5"]):          # the columns «1 und 2», 3, 4, 5
        b = BUFFER[c]
        assert four(buf)[i] == sum(b) and four(hard)[i] == b[0], (c, buf.group(0), hard.group(0))
        assert four(tot)[i] == sum(b) + sum(MINIMUM), (c, tot.group(0))


def check_capital(cases, name="capital"):
    check_annex8()
    bad = []
    for k, c in enumerate(cases):
        rwa, cet1, at1, t2 = c["rwa"], c["cet1"], c["at1"], c["t2"]
        have = (cet1, cet1 + at1, cet1 + at1 + t2)               # each layer counts the better ones
        need = lambda shares: [rwa * sum(shares[:i + 1]) / 100 for i in range(3)]
        ccyb = F(rwa * c["ccyb"], 10000)                          # basis points of the RWA, in CET1 (Art. 44)
        minimum = need(MINIMUM)
        full = [m + b + ccyb for m, b in zip(minimum, need(BUFFER[c["category"]]))]
        below = any(h < m for h, m in zip(have, minimum)) or cet1 + at1 < F(3, 100) * c["leverageExposure"]
        status = "belowMinimum" if below else "bufferShortfall" if any(h < f for h, f in zip(have, full)) \
            else "compliant"
        if status != c["status"]:
            bad.append(f"{name}[{k}]: category {c['category']}, Lean {c['status']}, ERV {status}")
    return bad, f"{len(cases)} {name} positions classified from ERV Art. 42, 42c, 44 and Anhang 8"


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
    others = [check_netting(v["netting"]), check_software(v["software"]), check_rates(v["outflowRates"]),
              check_majorities(v["majorities"]), check_capital(v["capital"]),
              check_capital(v["capitalEdges"], "capitalEdges")]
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
