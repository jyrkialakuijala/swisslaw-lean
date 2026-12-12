#!/usr/bin/env python3
"""Citations of EU and foreign law, international treaties and standards, as a class of their own.

The acts refer to law that is not Swiss federal law in five ways:

  euAct      a numbered EU instrument: «Verordnung (EU) Nr. 1286/2014», «Richtlinie 2009/65/EG»;
  euLaw      EU or EEA law as a whole: «den massgebenden Richtlinien der Europäischen Union»,
             «in einem Mitgliedstaat der Europäischen Union»;
  treaty     an international agreement: «Übereinkommens vom 1. Juli 1985 über das auf Trusts
             anzuwendende Recht», «in einem Staatsvertrag»; a dated one is resolved to its SR
             number in the international part of the classified compilation (SR 0.x);
  foreign    the law of another state: «nach ausländischem Recht», «das Recht des Staates»;
  standard   an international standard setter: the Basel Committee («Basler
             Mindeststandard»), the FATF, IOSCO, the FSB.

None of them is an act of the project or of the federal compilation's domestic part, and
none may be taken for one: the tool checks that the Swiss-act resolver (tools/enrich.py,
Names) finds no domestic act inside any of these citations. Writes results/foreign-refs.csv,
docs/data/foreign-refs.json and SwissLaw/Gen/ForeignRefs.lean (the counts per class and
act, and the treaties resolved, proved by the kernel).
"""
import csv, json, pathlib, re, sys
from collections import Counter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402
import basel_refs as br  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "ForeignRefs.lean"
DATE = r"\d{1,2}\.\s+(?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)\s+\d{4}"
CLASSES = [
    ("euAct", re.compile(r"(?:(?:Delegierte[nrs]?\s+|Durchführungs)?(?:Verordnung|Richtlinie|Beschluss|Beschlusses|Richtlinie)\s+)?"
                         r"(?:\((?:EU|EG|EWG)\)\s*(?:Nr\.\s*)?\d{1,4}/\d{2,4}|\d{2,4}/\d{1,4}/(?:EU|EG|EWG))\b")),
    ("treaty", re.compile(r"\b(?:\w+\s+)?(?:Übereinkommen|Abkommen|Konvention|Vertrag|Vertrages|Vertrags)(?:s)?\s+vom\s+" + DATE
                          + r"(?:\s+(?:über|zum|zur|zwischen|betreffend)[^.;()]{0,140})?"
                          r"|\bStaatsvertr(?:ag|ägen|äge|ages|ags)\b|\bvölkerrechtliche[nrs]?\s+(?:Vertr\w+|Verpflichtung\w*|Vereinbarung\w*)")),
    ("euLaw", re.compile(r"\b(?:Richtlinien?|Recht|Rechts|Vorschriften|Verordnungen)\s+der\s+Europäischen\s+(?:Union|Gemeinschaft)\b"
                         r"|\bMitgliedstaat(?:es|s|en)?\s+der\s+Europäischen\s+Union\b|\bEuropäischen\s+(?:Union|Wirtschaftsraum\w*)\b"
                         r"|\bEU-(?:Recht|Richtlinie\w*|Verordnung\w*|Mitgliedstaat\w*)|\b(?:EU|EWR)\b")),
    ("foreign", re.compile(r"\bausländische[mnrs]?\s+(?:Recht|Rechts|Rechtsordnung\w*|Gesetzgebung|Vorschriften|Aufsichtsrecht\w*)\b"
                           r"|\b(?:nach\s+dem\s+)?Recht\s+(?:des|eines)\s+(?:anderen\s+|ausländischen\s+)?Staate?s\b"
                           r"|\bRecht\s+des\s+Sitzstaate?s\b")),
    ("standard", re.compile(r"\bBasler\s+(?:Mindeststandard\w*|Ausschuss\w*|Rahmenwerk\w*)|\b(?:FATF|GAFI|IOSCO|Financial Stability Board|"
                            r"Finanzstabilitätsrat\w*|Groupe d'action financière)\b|\bBasel Committee\b")),
]


def treaty_index(index):
    """(date, title) of the international agreements (SR 0.x)."""
    out = {}
    for a in index:
        if not str(a.get("sr", "")).startswith("0."):
            continue
        d = re.search(DATE, a["title"])
        if d:
            out.setdefault(re.sub(r"\s+", " ", d.group(0)), []).append(a)
    return out


def words(text):
    return re.findall(r"[a-zäöüéè]+", text.lower())


def resolve_treaty(text, treaties):
    """The SR 0.x number of a dated treaty, when its name, date and subject name one:
    «Wiener Übereinkommens vom 24. April 1963 über konsularische Beziehungen» is
    SR 0.191.02, not one of the two optional protocols of the same day. «Genfer Abkommen
    vom 12. August 1949» names four and stays unresolved."""
    d = re.search(DATE, text)
    if not d:
        return ""
    cands = treaties.get(re.sub(r"\s+", " ", d.group(0)), [])
    head = [w.rstrip("s") for w in words(text[:d.start()]) if w not in ("des", "der", "dem", "den", "die", "vom")]
    if head:
        cands = [a for a in cands if all(any(t.startswith(h[:8]) for t in words(a["title"][:a["title"].find(d.group(0)[:2])]))
                                         for h in head)]
    subj = [w for w in words(text[d.end():]) if w not in ("über", "zum", "zur", "zwischen", "betreffend", "die", "der", "das", "den")][:3]
    if len(cands) > 1 and subj:
        cands = [a for a in cands if all(w in words(a["title"]) for w in subj)]
    return cands[0]["sr"] if len(cands) == 1 else ""


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    index = json.loads((ROOT / ".cache" / "sr-index.json").read_text())
    names = en.Names(index)
    treaties = treaty_index(index)
    rows = []
    for a in acts:
        ab = a["abbrev"]
        for site, words in br.units(g.CACHE / f"{ab}.xml"):
            taken = []
            for cls, pat in CLASSES:
                for m in pat.finditer(words):
                    if any(s < m.end() and m.start() < e for s, e in taken):
                        continue        # inside a citation of an earlier class («Richtlinie 2009/65/EG der Europäischen Union»)
                    taken.append(m.span())
                    text = g.norm_space(m.group(0))
                    # A domestic act found inside the citation would be a misreading.
                    domestic = sorted({h[1]["abbrev"] or h[1]["sr"] for h in names._hits(text)
                                       if h[1] and not str(h[1].get("sr", "")).startswith("0.")})
                    rows.append({"act": ab, "site": site, "class": cls, "text": text[:180],
                                 "sr": resolve_treaty(text, treaties) if cls == "treaty" else "",
                                 "domestic": " ".join(domestic)})
    rows.sort(key=lambda r: (r["act"], r["site"], r["class"]))
    with open(ROOT / "results" / "foreign-refs.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "site", "class", "text", "sr", "domestic"])
        w.writeheader()
        w.writerows(rows)
    by_class = Counter(r["class"] for r in rows)
    by_act = Counter(r["act"] for r in rows)
    resolved = [r for r in rows if r["sr"]]
    misread = [r for r in rows if r["domestic"]]
    (ROOT / "docs" / "data" / "foreign-refs.json").write_text(json.dumps(
        {"classes": dict(by_class), "acts": dict(by_act), "rows": rows}, ensure_ascii=False, indent=1) + "\n")
    # Lean.
    L = ["-- Generated by tools/foreign_refs.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "/-!", "# Citations of EU and foreign law", "",
         "Every citation of law that is not Swiss federal law in the articles and annexes of the acts",
         "in force, by class: a numbered EU instrument, EU or EEA law as a whole, an international",
         "treaty (resolved to its SR 0.x number when dated), the law of another state, and the",
         "international standard setters. None is taken for a domestic act.", "-/", "",
         "namespace SwissLaw.Gen.ForeignRefs", "",
         "inductive Class where", "  | euAct | euLaw | treaty | foreign | standard", "  deriving Repr, DecidableEq", "",
         "structure Cite where", "  act : String", "  site : String", "  cls : Class", "  text : String",
         "  /-- The SR number of a treaty in the international part of the compilation, or empty. -/",
         "  sr : String", "  /-- Domestic acts the resolver would find inside the citation. -/",
         "  domestic : List String", "  deriving Repr, DecidableEq", "",
         "def cites : List Cite := ["]
    for k, r in enumerate(rows):
        dom = "[" + ", ".join(g.lstr(x) for x in r["domestic"].split()) + "]"
        L.append(f"  ⟨{g.lstr(r['act'])}, {g.lstr(r['site'])}, .{r['class']}, {g.lstr(r['text'])}, {g.lstr(r['sr'])}, {dom}⟩"
                 + ("," if k < len(rows) - 1 else ""))
    L += ["]", "",
          "def count (c : Class) : Nat := (cites.filter (·.cls == c)).length", "",
          "/-- The citations per class. -/",
          "theorem counts : (count .euAct, count .euLaw, count .treaty, count .foreign, count .standard) = ("
          + ", ".join(str(by_class.get(c, 0)) for c in ("euAct", "euLaw", "treaty", "foreign", "standard"))
          + ") := by decide +kernel", "",
          "/-- The treaties resolved to an SR number of the international compilation. -/",
          "theorem treaties_resolved : (cites.filter (·.sr != \"\")).map (fun c => (c.act, c.site, c.sr)) = ["
          + ", ".join(f"({g.lstr(r['act'])}, {g.lstr(r['site'])}, {g.lstr(r['sr'])})" for r in resolved)
          + "] := by decide +kernel", "",
          "/-- No foreign citation is taken for a domestic act: exactly these are. -/",
          "theorem domestic_misreadings : (cites.filter (·.domestic != [])).map (fun c => (c.act, c.site)) = ["
          + ", ".join(f"({g.lstr(r['act'])}, {g.lstr(r['site'])})" for r in misread) + "] := by decide +kernel", "",
          "end SwissLaw.Gen.ForeignRefs", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    print(f"foreign_refs: {len(rows)} citations of law that is not Swiss federal law in {len(by_act)} acts: "
          f"{dict(by_class)}; {len(resolved)} treaties resolved to SR 0.x; {len(misread)} taken for a domestic act")
    for r in misread:
        print(f"foreign_refs: {r['act']} {r['site']}: «{r['text'][:100]}» → resolver finds {r['domestic']}")


if __name__ == "__main__":
    main()
