#!/usr/bin/env python3
"""Defined terms in German, French and Italian, and whether each is rendered the same way
across the acts.

German, French and Italian are equally binding (Art. 14 Publikationsgesetz). For every term
of results/defined-terms.csv (tools/defined_terms.py) the French and Italian equivalents are
read from the same site of the other language versions: for an item of a «Begriffe»
article, the words before the colon («a. banques: …», «a. banche: …»); for a short form in
parentheses, the parenthetical at the same position in the site, when the site has as many
of them in each language. Definitions by «Als … gilt» and «im Folgenden» have no fixed
place in the sentence and are left out.

A German term defined in several acts should have the same equivalent in each; so should a
French or Italian one. Writes results/term-pairs.csv, docs/data/term-pairs.json and
SwissLaw/Gen/TermPairs.lean, where the kernel checks exactly which terms are rendered in
more than one way.
"""
import csv, json, pathlib, re, sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import defined_terms as dt  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "TermPairs.lean"
HEAD = re.compile(r"^«?([^:;«»]{1,80}?)»?\s*:\s")
PAREN = re.compile(r"(?<=[\wàâçéèêëîïôûùüÿæœäöü»])\s\(([^()]{1,60})\)")


def sites(path):
    return {a.id + ("/" + p if p else ""): w for a in g.parse_act(path) for p, w, _ in a.texts}


def parens(words):
    return [m.group(1).strip() for m in PAREN.finditer(words)
            if not dt.SKIP.match(m.group(1)) and not re.match(r"^(?:art|al|let|ch|RS|RU|FF|cpv|cfr)\b", m.group(1))]


def key(t):
    return re.sub(r"[\s‑–-]+", " ", t.strip().strip("«»\"").replace("«", "").replace("»", "").lower()).strip()


def same(a, b):
    """Two renderings that differ only in an ending («OTC-Geschäfte», «OTC-Geschäften»), or
    of which one contains the other as words («CRE», «calculation of RWA for credit risk,
    CRE»), are the same rendering."""
    a, b = key(a), key(b)
    if a == b or re.search(r"(?<!\w)" + re.escape(a) + r"(?!\w)", b) or re.search(r"(?<!\w)" + re.escape(b) + r"(?!\w)", a):
        return True
    n = 0
    while n < min(len(a), len(b)) and a[n] == b[n]:
        n += 1
    return n >= 4 and max(len(a), len(b)) - n <= 2


def classes(renderings):
    """Group renderings into classes of the same rendering; each class named by its shortest."""
    out = []
    for r in sorted(renderings, key=lambda x: (len(key(x)), x)):
        for c in out:
            if any(same(r, x) for x in c):
                c.append(r)
                break
        else:
            out.append([r])
    return {r: key(c[0]) for c in out for r in c}


def main():
    with open(ROOT / "results" / "defined-terms.csv", encoding="utf-8") as f:
        terms = [r for r in csv.DictReader(f) if r["kind"] in ("article", "inline")]
    acts = {r["act"] for r in terms}
    text = {(ab, lang): sites(g.CACHE / f"{ab}{suffix}.xml")
            for ab in acts for lang, suffix in (("de", ""), ("fr", ".FRA"), ("it", ".ITA"))
            if (g.CACHE / f"{ab}{suffix}.xml").exists()}
    rows = []
    for r in terms:
        ab, site, de = r["act"], r["site"], r["term"]
        pair = {"act": ab, "site": site, "kind": r["kind"], "de": de, "fr": "", "it": ""}
        for lang in ("fr", "it"):
            w = text.get((ab, lang), {}).get(site, "")
            if not w:
                continue
            if r["kind"] == "article":
                m = HEAD.match(w)
                pair[lang] = m.group(1).strip() if m else ""
            else:
                ours = parens(text[(ab, "de")].get(site, ""))
                theirs = parens(w)
                if len(ours) == len(theirs) and de in ours:
                    pair[lang] = theirs[ours.index(de)]
        rows.append(pair)
    # A term rendered in more than one way across the acts (or within one).
    variants = []
    for src, dst in (("de", "fr"), ("de", "it"), ("fr", "de"), ("it", "de")):
        seen = defaultdict(set)
        for p in rows:
            if p[src] and p[dst]:
                seen[key(p[src])].add(p[dst])
        for t, renderings in sorted(seen.items()):
            cls = classes(renderings)
            for p in rows:
                if src == "de" and p[dst] and key(p["de"]) == t:
                    p[dst + "Class"] = cls[p[dst]]
            if len(set(cls.values())) > 1:
                where = sorted({p["act"] for p in rows if key(p[src]) == t and p[dst]})
                variants.append({"from": src, "to": dst, "term": t, "renderings": sorted(renderings), "acts": where})
    with open(ROOT / "results" / "term-pairs.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "site", "kind", "de", "fr", "it"], extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)
    (ROOT / "docs" / "data" / "term-pairs.json").write_text(
        json.dumps({"pairs": rows, "variants": variants}, ensure_ascii=False, indent=1) + "\n")
    paired = [p for p in rows if p["fr"] and p["it"]]
    L = ["-- Generated by tools/term_pairs.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "/-!", "# Defined terms in German, French and Italian", "",
         "Each term defined in a «Begriffe» article or as a short form in parentheses, with its",
         "French and Italian equivalents read from the same site of the other language versions.",
         "-/", "", "namespace SwissLaw.Gen.TermPairs", "",
         "/-- A term in the three languages. `deKey` is the German term in lower case without",
         "hyphens; `frClass` and `itClass` name the rendering class (renderings that differ only",
         "in an ending or quotation marks, or of which one contains the other, are one class). -/",
         "structure Pair where", "  act : String", "  site : String", "  de : String", "  deKey : String",
         "  fr : String", "  frClass : String", "  it : String", "  itClass : String",
         "  deriving Repr, DecidableEq", "",
         "/-- The terms found in all three languages. -/",
         "def pairs : List Pair := ["]
    for k, p in enumerate(paired):
        L.append(f"  ⟨{g.lstr(p['act'])}, {g.lstr(p['site'])}, {g.lstr(p['de'])}, {g.lstr(key(p['de']))}, "
                 f"{g.lstr(p['fr'])}, {g.lstr(p['frClass'])}, {g.lstr(p['it'])}, {g.lstr(p['itClass'])}⟩"
                 + ("," if k < len(paired) - 1 else ""))
    L += ["]", "",
          "/-- The rendering classes of a German term in one language, without repeats. -/",
          "def renderings (d : String) (lang : Pair → String) : List String :=",
          "  ((pairs.filter (·.deKey == d)).map lang).eraseDups", ""]
    for lang in ("fr", "it"):
        many = []
        for p in paired:
            k = key(p["de"])
            if k not in many and len({q[lang + "Class"] for q in paired if key(q["de"]) == k}) > 1:
                many.append(k)
        L += [f"/-- German terms rendered in more than one way in {'French' if lang == 'fr' else 'Italian'}: exactly these. -/",
              f"theorem {lang}_variants : (pairs.map (·.deKey)).eraseDups.filter (fun d => (renderings d (·.{lang}Class)).length > 1) = ["
              + ", ".join(g.lstr(d) for d in many) + "] := by",
              "  decide +kernel", ""]
    L += ["end SwissLaw.Gen.TermPairs", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    print(f"term_pairs: {len(rows)} terms; {len(paired)} found in all three languages; "
          f"{len(variants)} rendered in more than one way")
    for v in variants:
        print(f"term_pairs: {v['from']}→{v['to']} «{v['term']}»: {v['renderings']} in {v['acts']}")


if __name__ == "__main__":
    main()
