#!/usr/bin/env python3
"""The register of readings adopted (HazardAnalysis.md, ROADMAP 179).

  python3 -I tools/readings.py

Where a provision allows more than one reading, a module says which it adopts,
in a doc comment paragraph beginning «Reading adopted». This collects every such
paragraph, with its module, the declaration it documents and the provisions
the comment names, so that the readings can be reviewed together and by
someone working from the source text.

Outputs: docs/data/readings.json, results/readings.csv. Each entry has a
`review` field taken from data/readings-review.json (absent: «not reviewed»).

Each note names the provision whose wording it interprets in brackets
(«Reading adopted [ERV Art. 22 Abs. 1 Bst. a]: …», several separated by «; »);
a note without one stops the pipeline. tools/findings.py takes every reading as
a finding of ambiguity (ROADMAP 140): the text leaves the reader a choice, the
module records the one it made. They are collected, not judged again; where a
second reading made a reading into a curated finding (a gap, a contradiction),
that finding is the stronger statement.
"""
import csv, json, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent.parent
# A doc comment (not running into the next one) and what it documents: a
# declaration, or a structure field («name : type»).
DOC = re.compile(r"/--((?:(?!-/).)*)-/\s*(?:@\[[^\]]*\]\s*)?(?:private\s+|protected\s+|noncomputable\s+)*"
                 r"(?:(def|theorem|structure|inductive|abbrev|instance|example)\s+([^\s:(\[{]*)|"
                 r"\|?\s*([\w.]+)[^\n]*?(?::|=>|$))", re.S | re.M)
# Module and section comments carry readings too.
SECTION = re.compile(r"/-!((?:(?!-/).)*)-/", re.S)
NS = re.compile(r"^(namespace|end)\s+(\S+)", re.M)
CITE = re.compile(r"\*\*([^*]+?)\.?\*\*")
TAG = re.compile(r"^Reading adopted \[([^\]]+)\]")
PROVISION = re.compile(r"^(?P<act>[A-Za-z][\w-]*) (?:Art\. (?P<art>\d+[a-z]*)(?: Abs\. (?P<abs>\d+[a-z]*))?"
                       r"(?: Bst\. (?P<bst>[a-z]+))?(?: Ziff\. (?P<ziff>[\d.]+))?"
                       r"|(?P<annex>Anhang(?: \d+)?)(?: Ziff\. (?P<aziff>[\d.]+))?)$")


def parse(provision):
    """«ERV Art. 22 Abs. 1 Bst. a» → ("ERV", "22/1/a"); «LiqV Anhang 2 Ziff. 14.1» → ("LiqV", "Anhang 2")."""
    m = PROVISION.match(provision.strip())
    if not m:
        return None
    if m["annex"]:
        return m["act"], m["annex"]
    return m["act"], "/".join(x for x in (m["art"], m["abs"], m["bst"]) if x)


def entries():
    out = []
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        text = p.read_text(encoding="utf-8")
        mod = ".".join(p.relative_to(ROOT).with_suffix("").parts)
        found = [(m, None) for m in DOC.finditer(text)] + [(m, "section") for m in SECTION.finditer(text)]
        for m, kind in sorted(found, key=lambda x: x[0].start()):
            body = m.group(1)
            starts = [x.start() for x in re.finditer(r"Reading\s+adopted", body)]   # the two words may be wrapped
            if not starts:
                continue
            stack = []
            for n in NS.finditer(text, 0, m.start()):
                if n.group(1) == "namespace":
                    stack.append(n.group(2))
                elif stack and stack[-1] == n.group(2):
                    stack.pop()
            if kind == "section":
                head = body.strip().split("\n")[0].lstrip("# ").strip()
                name = f"(section: {head[:60]})" if body.lstrip().startswith("#") else "(module)"
            else:
                name = m.group(3) or m.group(4) or m.group(2)
            for i, k in enumerate(starts):   # one comment may state several readings
                end = starts[i + 1] if i + 1 < len(starts) else len(body)
                reading = re.split(r"\n\s*\n|\n\s*\* ", body[k:end])[0]   # to the end of its paragraph or list item
                out.append({
                    "module": mod,
                    "declaration": ".".join(stack + [name]),
                    "line": text[:m.start() + len(m.group(0)[:3]) + k].count("\n") + 1,
                    "provisions": [re.sub(r"\s+", " ", c).strip() for c in CITE.findall(body)],
                    "reading": re.sub(r"\s+", " ", reading).strip().rstrip("*").strip(),
                })
    return out


def tagged(rows):
    """Each reading with the provisions of its tag: `tag` (the text) and `sites` [(act, site)]."""
    acts = {a["abbrev"] for a in json.loads((ROOT / "tools" / "acts.json").read_text())} | \
        {n["abbrev"] for s in json.loads((ROOT / "tools" / "upcoming.json").read_text())["steps"] for n in s["new"]}
    bad = []
    for r in rows:
        m = TAG.match(r["reading"])
        sites = [parse(x) for x in m.group(1).split(";")] if m else [None]
        if None in sites or any(a not in acts for a, _ in sites):
            bad.append(f"{r['module']}:{r['line']}: «Reading adopted» names no valid [provision]")
            continue
        r["tag"], r["sites"] = m.group(1), sites
    if bad:
        raise SystemExit("readings:\n  " + "\n  ".join(bad))
    return rows


def findings():
    """The readings as findings of the wording family (tools/findings.py)."""
    import sys
    sys.path.insert(0, str(ROOT / "tools"))
    import generate as g
    import steps
    subs = {}

    def known(act, site, version=""):
        """Whether the subdivision is in the act's text (in force, or of `version`)."""
        k = (act, version)
        if k not in subs:
            p = g.CACHE / f"{act}{version}.xml"
            subs[k] = ({a.id + ("/" + q if q else "") for a in g.parse_act(p) for q, _, _ in a.texts} | 
                       {a.id for a in g.parse_act(p)}) if p.exists() else set()
        return site.startswith("Anhang") or site in subs[k]

    out, n = [], {}
    for r in tagged(entries()):
        act, site = r["sites"][0]
        when = ""
        if not known(act, site):                                          # a provision of a text ahead
            day = next((s["date"] for s, p in steps.ahead(act) if known(act, site, "@" + p.stem.partition("@")[2])), "")
            when = f" (from {day})" if day else ""
        if when:
            if (g.CACHE / f"{act}.xml").exists():
                site = site.split("/")[0]      # new in an act in force: the article, which exists today
        key = f"{act}-{site.replace(' ', '')}-adopted-{r['module'].removeprefix('SwissLaw.')}"
        n[key] = n.get(key, 0) + 1
        body = r["reading"][len("Reading adopted [" + r["tag"] + "]"):].lstrip(" :,").strip()
        who = r["module"] if "(section" in r["declaration"] or "(module)" in r["declaration"] else r["declaration"]
        out.append({"id": key, "family": "wording", "basis": "mechanical", "act": act, "site": site,
                    "summary": f"The text of {r['tag']}{when} admits more than one reading; `{who}` "
                               f"adopts this one{' ' if body.startswith(('(', 'as ')) else ': '}{body}"})
    seen = {}
    for f in out:                       # two readings of one provision in one module
        if n[f["id"]] > 1:
            seen[f["id"]] = seen.get(f["id"], 0) + 1
            f["id"] += f"-{seen[f['id']]}"
    return out


def selftest():
    assert parse("ERV Art. 22 Abs. 1 Bst. a") == ("ERV", "22/1/a")
    assert parse("LiqV Anhang 2 Ziff. 14.1") == ("LiqV", "Anhang 2")
    assert parse("FINMA-GebV Anhang") == ("FINMA-GebV", "Anhang")
    assert parse("LiqV Art. 16 Abs. 3ter") == ("LiqV", "16/3ter")
    assert parse("Art. 22") is None and parse("ERV Abs. 2") is None
    r = tagged([{"module": "M", "line": 1, "reading": "Reading adopted [ERV Art. 5; LiqV Anhang 2]: x"}])[0]
    assert r["sites"] == [("ERV", "5"), ("LiqV", "Anhang 2")], r
    print("readings: selftest ok")


def main():
    import sys
    if "--selftest" in sys.argv:
        return selftest()
    rows = tagged(entries())
    rp = ROOT / "data" / "readings-review.json"
    review = json.loads(rp.read_text()) if rp.exists() else {}
    for r in rows:
        r["review"] = review.get(r["declaration"], "not reviewed")
    (ROOT / "docs" / "data" / "readings.json").write_text(
        json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    with open(ROOT / "results" / "readings.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["module", "declaration", "line", "tag", "provisions", "reading", "review"])
        for r in rows:
            w.writerow([r["module"], r["declaration"], r["line"], r["tag"], "; ".join(r["provisions"]), r["reading"],
                        r["review"]])
    print(f"readings: {len(rows)} readings adopted in {len({r['module'] for r in rows})} modules, "
          f"{sum(r['review'] != 'not reviewed' for r in rows)} reviewed")


if __name__ == "__main__":
    main()
