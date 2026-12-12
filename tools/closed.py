#!/usr/bin/env python3
"""Findings that a later version fixes, closed automatically (ROADMAP 130).

  python3 -I tools/closed.py     (report; tools/findings.py imports it)

tools/upcoming.json lists the versions Fedlex already has for dates ahead. For
every finding in an act with such a version, this reads the place the finding
cites in today's text and in the later one:

* the evidence is what the summary quotes («…») and today's text contains, at
  the site or in the annex the summary names (an annex finding is filed under
  the article that refers to the annex);
* the finding is closed by the later version when none of that evidence is
  left there, or when the provision is repealed;
* a finding that the French and Italian versions are structured differently
  is closed when the later versions have the same subdivisions.

A finding without quoted evidence (most findings of logic argue from the
structure of the rules) stays open: whether a new wording cures it needs a
reading. A finding partly changed stays open too. The status goes into the
record (results/findings.csv, docs/data/findings.json) and the findings
explorer; the finding itself stays, since it is true of the text in force.
"""
import collections, json, re, sys

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import annex_refs  # noqa: E402

ROOT = g.ROOT
_P = {}
ANNEX = re.compile(r"\b(?:Anhang|Annexe|Allegato) (\d+[a-z]?)\b")


def parsed(path):
    if path not in _P:
        arts = {a.id: a for a in g.parse_act(path)}
        annex = {}
        for k, s in annex_refs.annex_texts(path):
            annex[k] = s
        _P[path] = (arts, annex)
    return _P[path]


def site_text(path, site, summary):
    """The words of a site and of the annexes the summary names: '' if the site is gone."""
    if not path.exists():
        return None
    arts, annex = parsed(path)
    site = site.removesuffix(":basis")
    extra = [annex.get(f"Anhang {n}", "") for n in ANNEX.findall(summary)]
    if site.startswith("Anhang"):
        return g.norm_space(" ".join([annex.get(site.split("/")[0], "")] + extra))
    art, _, sub = site.partition("/")
    a = arts.get(art)
    if a is None or a.status != "inForce":
        return ""
    parts = [w for p, w, _ in a.texts if not sub or p == sub or p.startswith(sub + "/")]
    return g.norm_space(" ".join(parts + extra))


QUOTE = re.compile(r"«([^«»]{3,})»")


def evidence(summary, text):
    out = []
    for q in QUOTE.findall(summary):
        pieces = [g.norm_space(x).strip(" ,;.") for x in q.split("…") if len(x.strip(" ,;.")) >= 3]
        if pieces and all(p in text for p in pieces):
            out.append(pieces)
    return out


def later_versions():
    out = {}
    for st in json.load(open(ROOT / "tools" / "upcoming.json"))["steps"]:
        for ab, v in st.get("versions", {}).items():
            out.setdefault(ab, (st["date"], v))
    return out


def lang_of(f):
    m = re.search(r"-(FRA|ITA)-", f["id"])
    return m.group(1) if m else None


def paths(path, art):
    a = parsed(path)[0].get(art)
    return None if a is None else {p for p, _, _ in a.texts}


def status(f, later):
    """(state, version, why): «closed» when the later version no longer has what the finding shows."""
    if f["act"] not in later:
        return "open", None, "no later version"
    date, v = later[f["act"]]
    lang = lang_of(f)
    name = f["act"] + (f".{lang}" if lang else "")
    now_p, then_p = g.CACHE / f"{name}.xml", g.CACHE / f"{name}@{v}.xml"
    if f["id"].endswith("-structure") and lang:
        de_then, lg_then = paths(g.CACHE / f"{f['act']}@{v}.xml", f["site"]), paths(then_p, f["site"]) if then_p.exists() else None
        if de_then is None:
            return "closed", date, "article repealed"
        if lg_then is not None and de_then == lg_then:
            return "closed", date, "the language versions now have the same subdivisions"
        return "open", None, "still differs" if lg_then is not None else "later text missing"
    now = site_text(now_p, f["site"], f["summary"])
    if not now:
        return "open", None, "site not read"
    ev = evidence(f["summary"], now)
    if not ev:
        return "open", None, "no quoted evidence"
    then = site_text(then_p, f["site"], f["summary"])
    if then is None:
        return "open", None, "later text missing"
    if then == "":
        return "closed", date, "provision repealed"
    kept = [e for e in ev if all(p in then for p in e)]
    if not kept:
        return "closed", date, "the words quoted are gone"
    if len(kept) < len(ev):
        return "open", None, "partly changed"
    return "open", None, "still there"


def main():
    rows = json.loads((ROOT / "docs" / "data" / "findings.json").read_text())
    later = later_versions()
    c = collections.Counter()
    for f in rows:
        s, d, why = status(f, later)
        c[(s, why)] += 1
        if s == "closed":
            print(f"closed {d}: {f['id']} ({why})")
    print("closed:", dict(c))


if __name__ == "__main__":
    main()
