#!/usr/bin/env python3
"""Compare the structure of the language versions, and of successive versions.

  python3 -I tools/compare.py

German, French and Italian are equally binding (Art. 14 Publikationsgesetz).
For each act, the article and subdivision designations of the French and
Italian XML (fetched with `tools/fetch.py --lang FRA|ITA`) are compared with
the German ones. Every difference is either an error in one version or a
difference in how the versions are tagged.

Successive versions (fetched with `tools/fetch.py --history N`) are compared
article by article: added, repealed, removed, moved (an article whose words reappear
under a new number, `moves.article_moves`), and changed in their subdivisions or wording. The amended provisions are matched against the
provisions the formal models cite, so that the diff page can show which
theorems a change concerns.

Outputs: results/languages.csv, docs/data/languages.json, docs/data/diffs.json.
"""
import csv, json, re, sys
from collections import defaultdict

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import moves  # noqa: E402

ROOT, CACHE = g.ROOT, g.CACHE


def structure(path):
    arts = g.parse_act(path)
    return {a.id: a for a in arts}


def text_of(a):
    return " ".join(w for _, w, _ in a.texts)


def compare_languages(acts, version=None):
    """With `version` (act → date), the cached later versions <abbrev>[.LANG]@<date>.xml."""
    rows, summary = [], {}
    for act in acts:
        ab = act["abbrev"]
        at = f"@{version[ab]}" if version else ""
        de = structure(CACHE / f"{ab}{at}.xml")
        summary[ab] = {}
        for lang in ("FRA", "ITA"):
            p = CACHE / f"{ab}.{lang}{at}.xml"
            if not p.exists():
                continue
            other = structure(p)
            diffs = 0
            for aid in sorted(set(de) | set(other), key=lambda x: (len(x), x)):
                # Repealed articles are listed one by one in one version and as a range
                # («Art. 29a–29f») in another: that is presentation, not a difference.
                if (de.get(aid) or other[aid]).status == "repealed" and (aid not in de or aid not in other):
                    continue
                if aid not in other:
                    rows.append((ab, lang, aid, "", "article missing in " + lang)); diffs += 1
                    continue
                if aid not in de:
                    rows.append((ab, lang, aid, "", "article only in " + lang)); diffs += 1
                    continue
                if de[aid].status != other[aid].status:
                    rows.append((ab, lang, aid, "", f"status {de[aid].status} in DEU, {other[aid].status} in {lang}"))
                    diffs += 1
                ps, po = [p for p, _ in de[aid].subs], [p for p, _ in other[aid].subs]
                for p in ps:
                    if p not in po:
                        rows.append((ab, lang, aid, p, "subdivision missing in " + lang)); diffs += 1
                for p in po:
                    if p not in ps:
                        rows.append((ab, lang, aid, p, "subdivision only in " + lang)); diffs += 1
            summary[ab][lang] = {"articles": len(other), "differences": diffs}
    return rows, summary


def cited_by_models():
    """(act, article) pairs the hand-written modules cite in their in-force theorems,
    with the module that cites them."""
    out = defaultdict(set)
    for p in (ROOT / "SwissLaw").rglob("*.lean"):
        if "Gen" in p.parts:
            continue
        text = p.read_text(encoding="utf-8")
        mod = ".".join(p.relative_to(ROOT).with_suffix("").parts)
        for m in re.finditer(r"Gen\.(\w+)\.act\.allInForce\s*\[([^\]]*)\]\s*=\s*true", text, re.S):
            ab = m.group(1).replace("_", "-")
            for art in re.findall(r'\(\s*"([^"]+)"\s*,', m.group(2)):
                out[(ab, art)].add(mod)
    return out


def article_changes(a, b, ab, cited, limit=1500, added_text=False):
    """The articles that differ between two versions of an act (dicts id → Article): kind,
    heading, the hand-written modules that cite the article, and for a reworded or
    restructured one the text before and after (each up to `limit` characters). With
    `added_text`, the text of added, reinstated, repealed and removed articles too."""
    changes = []
    moved = moves.article_moves(a, b)       # new id → old id: renumbered, not added
    for aid in sorted(set(a) | set(b), key=lambda x: (int(re.match(r"\d*", x).group() or 0), x)):
        x, y = a.get(aid), b.get(aid)
        kind = None
        if x is None:
            kind = "added"
        elif y is None:
            kind = "removed"
        elif x.status == "inForce" and y.status == "repealed":
            kind = "repealed"
        elif x.status == "repealed" and y.status == "inForce":
            kind = "reinstated"
        elif [s for s, _ in x.subs] != [s for s, _ in y.subs] or x.subs != y.subs:
            kind = "restructured"
        elif text_of(x) != text_of(y):
            kind = "reworded"
        if kind in ("added", "reinstated") and aid in moved:
            kind = "moved"
        if kind:
            ch = {"art": aid, "kind": kind, "heading": (y or x).heading,
                  "models": sorted(cited.get((ab, aid), []))}
            if kind == "moved":
                ch["from"] = moved[aid]
            if aid in moved.values():
                ch["to"] = next(k for k, v in moved.items() if v == aid)
            if kind in ("reworded", "restructured") and x and y:
                ch["before"] = text_of(x)[:limit]
                ch["after"] = text_of(y)[:limit]
            elif added_text and kind in ("added", "reinstated") and y:
                ch["before"] = text_of(x)[:limit] if x else ""
                ch["after"] = text_of(y)[:limit]
            elif added_text and kind == "removed" and x:
                ch["before"], ch["after"] = text_of(x)[:limit], ""
            elif added_text and kind == "repealed" and x:
                ch["before"], ch["after"] = text_of(x)[:limit], text_of(y)[:limit]
            changes.append(ch)
    return changes


def compare_versions(acts):
    cited = cited_by_models()
    diffs = {}
    for act in acts:
        ab = act["abbrev"]
        chain = g.earlier_versions(act) + [(act["version"], CACHE / f"{ab}.xml")]
        steps = []
        for (d0, p0), (d1, p1) in zip(chain, chain[1:]):
            changes = article_changes(structure(p0), structure(p1), ab, cited)
            steps.append({"from": d0, "to": d1, "changes": changes})
        if steps:
            diffs[ab] = steps
    return diffs


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    rows, summary = compare_languages(acts)
    with open(ROOT / "results" / "languages.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "language", "article", "subdivision", "difference"])
        w.writerows(rows)
    (ROOT / "docs" / "data" / "languages.json").write_text(
        json.dumps({"summary": summary, "differences": [dict(zip(["act", "lang", "art", "path", "what"], r))
                                                       for r in rows]}, ensure_ascii=False) + "\n")
    diffs = compare_versions(acts)
    (ROOT / "docs" / "data" / "diffs.json").write_text(json.dumps(diffs, ensure_ascii=False) + "\n")
    for ab, s in summary.items():
        print(f"{ab:10} " + "  ".join(f"{l}: {v['differences']} differences" for l, v in s.items()))
    print(f"version steps: {sum(len(v) for v in diffs.values())}, changed articles: "
          f"{sum(len(st['changes']) for v in diffs.values() for st in v)}, "
          f"touching formalized provisions: "
          f"{sum(1 for v in diffs.values() for st in v for c in st['changes'] if c['models'])}")


if __name__ == "__main__":
    main()
