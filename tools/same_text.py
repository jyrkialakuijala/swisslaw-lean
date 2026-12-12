#!/usr/bin/env python3
"""Paragraphs whose wording recurs, word for word, in more than one act.

  python3 -I tools/same_text.py

Every paragraph (or list item) of the acts in force, of at least 60 characters, is
normalized: spacing, typographic dashes and apostrophes, footnote markers. Paragraphs with
the same wording in two or more acts form a group: provisions copied between parallel acts
(FINIG and KAG on organisation, FinfraG and BankG on resolution, the FINMA ordinances on
audit), which an amendment to one may leave behind in the other. Paragraphs that are at least 90 % alike without being equal (they
share their first or last eight words) are listed apart, with their differences: copies
that have drifted apart, or were adapted on purpose.

Where two near copies differ in a number (ROADMAP 131), the number is classified by the
words around it: `citation` after «Artikel», «Absatz», «Buchstabe», «Ziffer» and the like
(a copy adapted to its act), `quantity` before «Prozent», «Franken», «Tage», «Jahre» and
the like (the same rule with another value), `number` otherwise. In the acts in force all
such differences are citations: no copied wording states another value.

Writes results/same-text.csv, results/near-text.csv, docs/data/same-text.json and SwissLaw/Gen/SameText.lean
(the groups, with the kernel checking their count and that no site appears twice).
"""
import csv, difflib, hashlib, json, pathlib, re, sys
from collections import Counter, defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "SameText.lean"
MIN = 60


def norm(w):
    w = w.replace("‑", "-").replace("–", "-").replace("’", "'").replace(" ", " ")
    w = re.sub(r"\s+", " ", w).strip()
    w = re.sub(r"\s([,.;:])", r"\1", w)
    # A list item ends with «;», «,», «.», «:» or «; und» depending on its place in the list.
    return re.sub(r"[,.;:]?(?:\s+(?:und|oder|sowie))?\s*$", "", w)


CITING = {"Artikel", "Artikeln", "Art.", "Absatz", "Absätze", "Absätzen", "Abs.", "Buchstabe", "Buchstaben",
          "Bst.", "Ziffer", "Ziffern", "Ziff.", "Anhang", "und", "bis", "sowie", "oder"}
UNITS = {"Prozent", "%", "Franken", "Millionen", "Milliarden", "Tage", "Tagen", "Monate", "Monaten", "Jahre",
         "Jahren", "Wochen", "Stunden", "Personen", "Vollzeitstellen", "Promille"}


def numbers(a, b):
    """The numbers in which two near copies differ, each classified: [(kind, from, to)]."""
    wa, wb = a.split(), b.split()
    out = []
    sm = difflib.SequenceMatcher(None, wa, wb, autojunk=False)
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        x, y = " ".join(wa[i1:i2]), " ".join(wb[j1:j2])
        if op == "equal" or not (re.search(r"\d", x) or re.search(r"\d", y)):
            continue
        before = wa[i1 - 1] if i1 else ""
        after = wa[i2] if i2 < len(wa) else ""
        kind = ("citation" if before in CITING or re.search(r"\b(Art\.|Artikel|Abs\.|Absatz|Absätze|Buchstabe|Bst\.|Ziff)",
                                                         x + " " + y) else
                "quantity" if after.strip(",;.") in UNITS or re.search(r"Prozent|Franken|%", x + " " + y) else "number")
        out.append((kind, x, y))
    return out


def near(paras):
    """Pairs of paragraphs in different acts that share their first or last eight words and
    are at least 90 % alike without being equal: copies that have drifted apart."""
    buckets = defaultdict(list)
    for i, (_, _, t) in enumerate(paras):
        ws = t.split()
        buckets[("head", " ".join(ws[:8]))].append(i)
        buckets[("tail", " ".join(ws[-8:]))].append(i)
    seen, out = set(), []
    for ix in buckets.values():
        if len(ix) > 40:
            continue
        for x in ix:
            for y in ix:
                if x < y and (x, y) not in seen and paras[x][0] != paras[y][0] and paras[x][2] != paras[y][2]:
                    seen.add((x, y))
                    sm = difflib.SequenceMatcher(None, paras[x][2], paras[y][2], autojunk=False)
                    if sm.ratio() >= 0.9:
                        diff = [(paras[x][2][i1:i2], paras[y][2][j1:j2]) for op, i1, i2, j1, j2 in sm.get_opcodes() if op != "equal"]
                        out.append({"a": f"{paras[x][0]} {paras[x][1]}", "b": f"{paras[y][0]} {paras[y][1]}",
                                    "ratio": round(sm.ratio(), 3), "diff": diff[:6],
                                    "numbers": numbers(paras[x][2], paras[y][2]),
                                    "a_text": paras[x][2], "b_text": paras[y][2]})
    return sorted(out, key=lambda r: (-r["ratio"], r["a"], r["b"]))


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    by = defaultdict(list)
    paras = []
    for a in acts:
        ab = a["abbrev"]
        for art in g.parse_act(g.CACHE / f"{ab}.xml"):
            if art.status != "inForce":
                continue
            for p, w, _ in art.texts:
                t = norm(w)
                if len(t) < MIN or t in ("…", "Aufgehoben"):
                    continue
                by[t].append((ab, art.id + ("/" + p if p else "")))
                if len(t) >= 100:
                    paras.append((ab, art.id + ("/" + p if p else ""), t))
    groups = []
    for t, sites in by.items():
        if len({ab for ab, _ in sites}) >= 2:
            groups.append({"id": hashlib.sha256(t.encode()).hexdigest()[:10], "text": t,
                           "sites": [f"{ab} {s}" for ab, s in sorted(sites)],
                           "acts": sorted({ab for ab, _ in sites})})
    groups.sort(key=lambda x: (-len(x["acts"]), x["acts"], x["sites"]))
    with open(ROOT / "results" / "same-text.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["group", "site", "text"])
        for gr in groups:
            for s in gr["sites"]:
                w.writerow([gr["id"], s, gr["text"]])
    drift = near(paras)
    with open(ROOT / "results" / "near-text.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["site", "other site", "similarity", "differences", "numbers"])
        for r in drift:
            w.writerow([r["a"], r["b"], r["ratio"], " | ".join(f"«{x}» / «{y}»" for x, y in r["diff"]),
                         " | ".join(f"{k}: «{x}» / «{y}»" for k, x, y in r["numbers"])])
    (ROOT / "docs" / "data" / "same-text.json").write_text(
        json.dumps({"same": groups, "near": drift}, ensure_ascii=False, indent=0) + "\n")
    pairs = Counter(" + ".join(gr["acts"]) for gr in groups)
    L = ["-- Generated by tools/same_text.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "set_option maxRecDepth 100000", "",
         "/-!", "# Paragraphs with the same wording in several acts", "",
         f"Each group is a wording of at least {MIN} characters that recurs word for word in two or",
         "more acts in force, with the sites («KAG 14/1/a») where it stands.", "-/", "",
         "namespace SwissLaw.Gen.SameText", "",
         "structure Group where", "  id : String", "  acts : List String", "  sites : List String",
         "  deriving Repr, DecidableEq", "",
         "def groups : List Group := ["]
    L.append(",\n".join(f"  ⟨{g.lstr(gr['id'])}, [{', '.join(g.lstr(x) for x in gr['acts'])}], "
                        f"[{', '.join(g.lstr(x) for x in gr['sites'])}]⟩" for gr in groups))
    nsites = sum(len(gr["sites"]) for gr in groups)
    L += ["]", "",
          f"theorem groups_count : groups.length = {len(groups)} := by decide +kernel", "",
          "/-- Every group spans two or more acts, and no site stands in two groups. -/",
          "theorem well_formed : groups.all (fun gr => gr.acts.length ≥ 2) = true ∧",
          f"    ((groups.map (·.sites)).flatten.eraseDups).length = {nsites} := by decide +kernel", "",
          "end SwissLaw.Gen.SameText", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    print(f"same_text: {len(groups)} wordings recur in two or more acts ({nsites} sites); "
          f"most shared: {pairs.most_common(6)}; {len(drift)} pairs nearly alike")
    kinds = Counter(k for r in drift for k, _, _ in r["numbers"])
    print(f"same_text: {sum(1 for r in drift if r['numbers'])} near pairs differ in a number: {dict(kinds)}")
    for r in drift:
        for k, x, y in r["numbers"]:
            if k != "citation":
                print(f"  {r['a']} / {r['b']}: {k} «{x}» / «{y}»")


if __name__ == "__main__":
    main()
