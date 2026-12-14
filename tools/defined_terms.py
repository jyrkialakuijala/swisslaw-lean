#!/usr/bin/env python3
"""Defined terms of the acts: where each is defined, how often it is used, and whether
it is used before its definition.

Four kinds of definition:

  article    an item of a «Begriffe» article: «a. Banken: …» (as tools/enrich.py reads them);
  inline     a short form in parentheses right after what it stands for: «… nach Artikel 47a
             ERV anwenden dürfen (Banken des Kleinbankenregimes)», «Standardansatz (SA‑CCR)»;
             parentheses that name an act («(DSG)», «(KAG)») are citations, not definitions;
  als        «Als Publikumseinlagen gelten …», «Als Kantonalbank gilt …»;
  following  «(im Folgenden Banken)», «(nachfolgend: …)».

For each term: its uses elsewhere in the act and in the ordinances that belong to it, and,
for the short forms (inline, following), whether the act uses the short form in an article
before the one that introduces it. Writes results/defined-terms.csv and
SwissLaw/Gen/DefinedTerms.lean, where the kernel checks the counts and exactly which short
forms are used before they are defined.
"""
import csv, json, pathlib, re, sys
from collections import Counter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "DefinedTerms.lean"
INLINE = re.compile(r"(?<=[\wäöü»])\s\(([A-ZÄÖÜ][\w‑\-–/ äöüÄÖÜ]{1,60})\)")
ALS = re.compile(r"\bAls\s+([^.;:,]{2,70}?)\s+(?:gilt|gelten)\b")
FOLLOWING = re.compile(r"\((?:im Folgenden|nachfolgend|nachstehend|hiernach)[:\s]+«?([^)»]{1,60})»?\)")
SKIP = re.compile(r"^(?:Art|Artikel|Absatz|Abs|Ziff|Ziffer|SR|AS|BBl|Stand|Bst|Anhang|Fassung|Kapitel|Abschnitt)\b")


def uses_pattern(term, exact):
    # Fedlex writes «L‑QIF» with U+2011 in one place and «L-QIF» in another: one term.
    hyphens = lambda pat: re.sub(r"\\-|[‐‑]", "[‐‑-]", pat)
    if exact:
        return re.compile(r"(?<![\wÄÖÜäöü‑-])" + hyphens(re.escape(term)) + r"(?![\wÄÖÜäöü‑-])")
    return re.compile(r"\s+".join(hyphens(re.escape(x[:-1] if len(x) > 5 else x)) + r"[\wäöü]*" for x in term.split()))


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    names = en.Names(json.loads((ROOT / ".cache" / "sr-index.json").read_text()))
    act_words = set(names.by_abbrev) | set(names.by_name)
    parsed = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts}
    order = {ab: {a.id: k for k, a in enumerate(arts)} for ab, arts in parsed.items()}
    texts = {ab: [(a.id, a.id + ("/" + p if p else ""), w) for a in arts for p, w, _ in a.texts]
             for ab, arts in parsed.items()}
    defs = []
    for ab, arts in parsed.items():
        for a in arts:
            begriffe = bool(re.match(r"Begriff", a.heading or ""))
            for p, w, _ in a.texts:
                site = a.id + ("/" + p if p else "")
                if begriffe and ("/" in p or re.match(r"^[a-z]", p)):
                    m = re.match(r"^([A-ZÄÖÜ«][^:;]{1,70}?):\s", w)
                    if m and len(m.group(1).split()) <= 6:
                        defs.append((ab, a.id, site, "article", m.group(1).strip("« »")))
                for m in FOLLOWING.finditer(w):
                    defs.append((ab, a.id, site, "following", m.group(1).strip()))
                for m in INLINE.finditer(w):
                    t = m.group(1).strip()
                    if SKIP.match(t) or t in act_words or len(t.split()) > 6 or t.startswith(("im Folgenden", "nachfolgend")):
                        continue
                    defs.append((ab, a.id, site, "inline", t))
                for m in ALS.finditer(w):
                    t = m.group(1).strip()
                    if len(t.split()) <= 5 and t[0].isupper():
                        defs.append((ab, a.id, site, "als", t))
    # One row per act, term and kind: the first definition, and how often it is repeated.
    first, again = {}, Counter()
    for d in defs:
        key = (d[0], d[4], d[3])
        if key in first:
            again[key] += 1
        else:
            first[key] = d
    rows = []
    for (ab, term, kind), (_, art, site, _, _) in first.items():
        exact = kind in ("inline", "following")
        pat = uses_pattern(term, exact)
        here = [(aid, s) for aid, s, w in texts[ab] if s != site for _ in pat.finditer(w)]
        family = {o: sum(len(pat.findall(w)) for _, _, w in texts.get(o, [])) for o in en.FAMILY.get(ab, []) if o in texts}
        before = sorted({s for aid, s in here if order[ab].get(aid, 1 << 30) < order[ab][art]}) if exact else []
        rows.append({"act": ab, "site": site, "kind": kind, "term": term, "uses": len(here),
                     "usesInOrdinances": sum(family.values()), "repeated": again[(ab, term, kind)],
                     "usedBefore": " ".join(before[:5])})
    rows.sort(key=lambda r: (r["act"], order[r["act"]].get(r["site"].split("/")[0], 0), r["term"]))
    with open(ROOT / "results" / "defined-terms.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    kinds = Counter(r["kind"] for r in rows)
    unused = [r for r in rows if r["uses"] == 0 and r["usesInOrdinances"] == 0]
    early = [r for r in rows if r["usedBefore"]]
    L = ["-- Generated by tools/defined_terms.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "/-!", "# Defined terms", "",
         "The terms the acts define: in «Begriffe» articles, as short forms in parentheses, with",
         "«Als … gilt» and with «im Folgenden». With each, its uses elsewhere in the act and in the",
         "ordinances that belong to it, and the articles that use a short form before it is introduced.",
         "-/", "", "namespace SwissLaw.Gen.DefinedTerms", "",
         "inductive Kind where", "  | article | inline | als | following", "  deriving Repr, DecidableEq", "",
         "structure Term where", "  act : String", "  site : String", "  kind : Kind", "  term : String",
         "  uses : Nat", "  usesInOrdinances : Nat", "  /-- Earlier articles using a short form. -/",
         "  usedBefore : List String", "  deriving Repr, DecidableEq", "",
         "def terms : List Term := ["]
    for k, r in enumerate(rows):
        ub = "[" + ", ".join(g.lstr(x) for x in r["usedBefore"].split()) + "]"
        L.append(f"  ⟨{g.lstr(r['act'])}, {g.lstr(r['site'])}, .{r['kind']}, {g.lstr(r['term'])}, {r['uses']}, "
                 f"{r['usesInOrdinances']}, {ub}⟩" + ("," if k < len(rows) - 1 else ""))
    L += ["]", "",
          "def count (k : Kind) : Nat := (terms.filter (·.kind == k)).length", "",
          "theorem counts : (count .article, count .inline, count .als, count .following) = ("
          + ", ".join(str(kinds.get(k, 0)) for k in ("article", "inline", "als", "following")) + ") := by decide +kernel", "",
          "/-- Terms used nowhere else, in the act or its ordinances: this many. -/",
          f"theorem unused : (terms.filter (fun t => t.uses == 0 && t.usesInOrdinances == 0)).length = {len(unused)} := by",
          "  decide +kernel", "",
          "/-- Short forms an act uses before the article that introduces them: exactly these. -/",
          "theorem used_before_defined : (terms.filter (·.usedBefore != [])).map (fun t => (t.act, t.term)) = ["
          + ", ".join(f"({g.lstr(r['act'])}, {g.lstr(r['term'])})" for r in early) + "] := by decide +kernel", "",
          "end SwissLaw.Gen.DefinedTerms", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    print(f"defined_terms: {len(rows)} terms in {len({r['act'] for r in rows})} acts {dict(kinds)}; "
          f"{len(unused)} used nowhere else; {len(early)} short forms used before they are introduced")
    for r in early:
        print(f"defined_terms: {r['act']} {r['site']} ({r['kind']}) «{r['term']}»: used before in {r['usedBefore']}")


if __name__ == "__main__":
    main()
