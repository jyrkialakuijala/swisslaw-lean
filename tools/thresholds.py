#!/usr/bin/env python3
"""Scales of amounts whose bands do not meet (ROADMAP 126).

  python3 -I tools/thresholds.py            → results/thresholds.csv
  python3 -I tools/thresholds.py --selftest

A scale is a set of sibling items (the letters or numbers under one paragraph)
that each bound the same kind of amount in francs: «von mindestens 50 Millionen
Franken», «zwischen 5 Millionen und 50 Millionen Franken», «von weniger als 5
Millionen Franken». At every amount where a band begins or ends, exactly one
band should apply. The check reads the German articles and annexes, in force and
from 2027 (`textchecks.german_docs`), and reports for each boundary how many
bands contain it:

* `ok`: one;
* `overlap` or `gap`: two or more, or none;
* `zwischen`: one band says «zwischen X und Y», whose ends the text leaves open,
  and the count depends on them. The verdict then names the readings that work.

Not scales: items whose bands nest («höchstens 100 Millionen», «höchstens 500
Millionen» as alternative conditions), and marginal tariffs («für den Teil
zwischen 250 und 625 Millionen Franken»), where the boundary costs the same on
either side. Every scale found is in the CSV; the findings are curated
(FINMA-GebV Art. 20 Abs. 1, `SwissLaw.FINMAG.FeeSchedule.fund_only_halfOpen`).
"""
import csv, re, sys

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import textchecks  # noqa: E402

ROOT = textchecks.ROOT
INF = float("inf")
N = r"(\d+(?:['’ ]\d{3})*(?:,\d+)?)"
U = r"\s*(Milliarden|Milliarde|Millionen|Million)?\s*Franken"
UO = r"\s*(Milliarden|Milliarde|Millionen|Million)?"
FORMS = [
    # A dash range bounds a quantity («Bilanzsumme von 25–50 Millionen»), not a fee («beträgt 500–2500»).
    ("dash", r"von " + N + UO + r"\s*[–-]\s*" + N + U),
    ("zwischen", r"zwischen " + N + UO + r"(?: Franken)? und " + N + U),
    ("range", r"von " + N + UO + r"(?: Franken)? bis " + N + U),
    ("gt", r"(?:über|mehr als|höher als) " + N + U),
    ("ge", r"(?:mindestens|ab) " + N + U),
    ("lt", r"(?:weniger als|unter|bis unter) " + N + U),
    ("le", r"(?:höchstens|bis zu|bis|nicht mehr als) " + N + U),
]
SCALE = {"Milliarden": 10**9, "Milliarde": 10**9, "Millionen": 10**6, "Million": 10**6, None: 1}


def amount(n, unit):
    v = n.replace("'", "").replace("’", "").replace(" ", "")
    whole, _, frac = v.partition(",")
    return int(whole) * SCALE[unit] + (int(frac) * SCALE[unit] // 10 ** len(frac) if frac else 0)


def band(text):
    """(kind, interval, words) of the first bounded amount in francs, or None.
    An interval is (lo, lo included, hi, hi included); for «zwischen» the ends
    are left to the reading."""
    if re.search(r"für den Teil", text):
        return None
    for kind, p in FORMS:
        m = re.search(p, text)
        if not m:
            continue
        g = m.groups()
        if kind in ("dash", "zwischen", "range"):
            lo, hi = amount(g[0], g[1] or g[3]), amount(g[2], g[3])
            return kind, (lo, True, hi, True), m.group(0)
        x = amount(g[0], g[1])
        return kind, {"gt": (x, False, INF, False), "ge": (x, True, INF, False),
                      "lt": (0, True, x, False), "le": (0, True, x, True)}[kind], m.group(0)
    return None


def contains(iv, x):
    lo, lc, hi, hc = iv
    return (x > lo or (lc and x == lo)) and (x < hi or (hc and x == hi))


def nested(a, b):
    return a != b and a[0] <= b[0] and b[2] <= a[2]


READINGS = {"closed": (True, True), "open": (False, False), "half-open": (True, False)}


def check(items):
    """Rows for one scale: items [(site, kind, interval, words)]."""
    ivs = [iv for _, _, iv, _ in items]
    if len(set(ivs)) < 2 or any(nested(a, b) or nested(b, a) for a in ivs for b in ivs):
        return []
    zw = [i for i, x in enumerate(items) if x[1] == "zwischen"]
    points = sorted({p for iv in ivs for p in (iv[0], iv[2]) if p not in (0, INF)})
    rows = []
    for p in points:
        def count(reading):
            lc, hc = READINGS[reading]
            return sum(contains((iv[0], lc, iv[2], hc) if i in zw else iv, p) for i, iv in enumerate(ivs))
        counts = {r: count(r) for r in READINGS} if zw else {"": count("closed")}
        if zw and len(set(counts.values())) > 1:
            verdict = "zwischen: " + ", ".join(r for r, c in counts.items() if c == 1)
        else:
            c = next(iter(counts.values()))
            verdict = "ok" if c == 1 else "overlap" if c > 1 else "gap"
        rows.append((p, verdict, counts))
    return rows


def run(docs=None):
    docs = textchecks.german_docs() if docs is None else docs
    groups = {}
    for ab, ver, site, words in docs:
        if "/" not in site:
            continue
        b = band(words)
        if b:
            groups.setdefault((ab, ver, site.rsplit("/", 1)[0]), []).append((site, *b))
    out = []
    dated = {a["abbrev"]: a["version"] for a in textchecks.acts()}
    for (ab, ver, parent), items in sorted(groups.items()):
        ver = dated.get(ab, ver) if ver == "now" else ver   # the date of the version in force, not «now»
        for p, verdict, counts in check(items):
            out.append({"act": ab, "version": ver, "scale": parent, "boundary": p, "verdict": verdict,
                        "bands": " | ".join(f"{s}: {w}" for s, _, _, w in items)})
    return out


def selftest():
    fee = [("a/1", *band("mit einem Bruttoertrag von mindestens 50 Millionen Franken")),
           ("a/2", *band("mit einem Bruttoertrag zwischen 5 Millionen und 50 Millionen Franken")),
           ("a/3", *band("mit einem Bruttoertrag von weniger als 5 Millionen Franken"))]
    got = {p: v for p, v, _ in check(fee)}
    assert got == {5 * 10**6: "zwischen: closed, half-open", 50 * 10**6: "zwischen: open, half-open"}, got
    venue = [("a/1", *band("mit einer Bilanzsumme von über 50 Millionen Franken")),
             ("a/2", *band("mit einer Bilanzsumme von 25–50 Millionen Franken")),
             ("a/3", *band("mit einer Bilanzsumme von weniger als 25 Millionen Franken"))]
    assert {v for _, v, _ in check(venue)} == {"ok"}
    gap = [("a", *band("mehr als 2 Millionen Franken")), ("b", *band("weniger als 2 Millionen Franken"))]
    assert [v for _, v, _ in check(gap)] == ["gap"]
    alt = [("1", *band("höchstens 100 Millionen Franken")), ("2", *band("höchstens 500 Millionen Franken"))]
    assert check(alt) == []
    assert band("Die Gebühr beträgt 500–2500 Franken") is None
    assert band("0,2 Promille: für den Teil zwischen 250 und 625 Millionen Franken") is None
    assert amount("1,25", "Milliarden") == 1_250_000_000
    print("thresholds selftest: ok")


def main():
    if "--selftest" in sys.argv:
        return selftest()
    rows = run()
    with open(ROOT / "results" / "thresholds.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, ["act", "version", "scale", "boundary", "verdict", "bands"])
        w.writeheader()
        w.writerows(rows)
    scales = {(r["act"], r["version"], r["scale"]) for r in rows}
    bad = [r for r in rows if r["verdict"] != "ok"]
    print(f"thresholds: {len(scales)} scales, {len(rows)} boundaries, {len(bad)} not met by exactly one band")
    for r in bad:
        print(f"  {r['act']} {r['version']} {r['scale']} at {r['boundary']}: {r['verdict']}")


if __name__ == "__main__":
    main()
