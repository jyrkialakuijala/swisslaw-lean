#!/usr/bin/env python3
"""Mechanical detectors, and the record of all findings.

  python3 -I tools/findings.py

Mechanical detectors over the official XML:
* outdated bodies and terms: names of authorities replaced in 2009 by FINMA,
  and the guardianship terms replaced by the adult protection law of 2013;
* spent deadlines: a date in a transitional provision that lies before the
  version date of the act;
* numbering: paragraphs or letters that skip a designation.

Then the record: data/findings.json (curated: proved and reading findings,
each proved one naming its theorem) is merged with the mechanical ones, the
citation faults (results/ref-faults.csv) and the cross-act faults
(docs/data/links.json). Outputs: SwissLaw/Gen/Findings.lean (every finding,
proved ones with their theorem as evidence), results/findings.csv and
docs/data/findings.json. Each finding carries its status: «closed» with the
version that fixes it, by tools/closed.py, or «open».
"""
import csv, json, re, sys, xml.etree.ElementTree as ET

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import textchecks  # noqa: E402
import closed  # noqa: E402
import readings  # noqa: E402
from enrich import DATE, iso  # noqa: E402

ROOT, A = g.ROOT, g.A

# Term, what replaced it, since when.
OUTDATED_TERMS = [
    (r"Eidgenössische[n]? Bankenkommission|\bBankenkommission\b|\bEBK\b",
     "Federal Banking Commission, replaced by FINMA on 1 January 2009 (FINMAG)"),
    (r"Kontrollstelle für die Bekämpfung der Geldwäscherei",
     "Anti-Money Laundering Control Authority, merged into FINMA on 1 January 2009"),
    (r"Bundesamt für Privatversicherungen",
     "Federal Office of Private Insurance, merged into FINMA on 1 January 2009"),
    (r"\bentmündigt|Entmündigung|Vormundschaftsbehörde|\bbevormundet",
     "guardianship terms, replaced by the adult protection law in force since 1 January 2013"),
]
def cite_path(path):
    """«2/a» → « Abs. 2 Bst. a»; a number is an Absatz first (or after a point Z of BV Art. 196
    and 197: «Z15/2/g» is Ziff. 15 Abs. 2 Bst. g), else a Ziffer: «1/11» is Abs. 1 Ziff. 11."""
    out, prev = [], None
    for p in path.split("/") if path else []:
        if re.fullmatch(r"Z\d+\w*", p):
            out.append("Ziff. " + p[1:])
        elif re.fullmatch(r"K\d", p):     # SchKG Art. 219 Abs. 4: «4/K2/f» is Abs. 4 zweite Klasse Bst. f
            out.append(["erste", "zweite", "dritte", "vierte", "fünfte"][int(p[1]) - 1] + " Klasse")
        elif p[0].isdigit():
            out.append(("Abs. " if prev is None or prev.startswith("Z") else "Ziff. ") + p)
        else:
            out.append("Bst. " + p)
        prev = p
    return "".join(" " + x for x in out)


# The fault codes of `Ref.check`, in words.
FAULT_WORDS = {"repealed": "the provision cited is repealed", "noArticle": "no such article",
               "noSubdivision": "the article has no such subdivision",
               "notYetInForce": "the provision cited is not yet in force"}
TRANSITIONAL = re.compile(r"Übergangsbestimmung|Übergangsrecht|Übergangsfrist")
DEADLINE = re.compile(r"(?:bis (?:zum|spätestens)?|spätestens (?:am|bis)?|innert[^.;]{0,40}?bis)\s*" + DATE.pattern)

BASE_LETTER = re.compile(r"^([a-z])(?:" + "|".join(g.SUFFIXES) + r")?$")
BASE_NUM = re.compile(r"^(\d+)(?:" + "|".join(g.SUFFIXES) + r"|[a-z])?$")


def numbering_gaps(art):
    """Paragraph numbers and letters that skip a designation."""
    found = []
    tops = [p for p, _ in art.subs if "/" not in p and BASE_NUM.match(p)]
    nums = list(dict.fromkeys(int(BASE_NUM.match(p).group(1)) for p in tops))
    if nums:
        if nums[0] != 1:
            found.append(f"Abs. {nums[0]} is the first paragraph")
        for a, b in zip(nums, nums[1:]):
            if b != a + 1:
                found.append(f"Abs. {a} is followed by Abs. {b}")
    children = {}
    for p, _ in art.subs:
        parent, _, last = p.rpartition("/")
        m = BASE_LETTER.match(last)
        if m:
            children.setdefault(parent, []).append(m.group(1))
    for parent, letters in children.items():
        ls = list(dict.fromkeys(letters))
        if ls[0] != "a":
            found.append(f"{parent + ' ' if parent else ''}Bst. {ls[0]} is the first letter")
        for a, b in zip(ls, ls[1:]):
            if ord(b) != ord(a) + 1:
                found.append(f"{parent + ' ' if parent else ''}Bst. {a} is followed by Bst. {b}")
    return found


def transitional_articles(nodes, inside=False):
    """Articles under a title, chapter or section about transitional law."""
    out = set()
    for n in nodes:
        if n["kind"] == "article":
            if inside:
                out.add(n["id"])
        else:
            out |= transitional_articles(n["children"],
                                         inside or bool(re.search(r"Übergang", n["label"])))
    return out


def mechanical(acts):
    rows = []
    hierarchy = json.loads((ROOT / "docs" / "data" / "hierarchy.json").read_text())
    for act in acts:
        ab = act["abbrev"]
        arts = g.parse_act(g.CACHE / f"{ab}.xml")
        in_transition = transitional_articles(hierarchy[ab])
        for a in arts:
            transitional = bool(re.search(r"Übergang", a.heading or "")) or a.id in in_transition
            for p, words, _ in a.texts:
                site = a.id + ("/" + p if p else "")
                for pat, why in ([] if transitional else OUTDATED_TERMS):
                    m = re.search(pat, words)
                    if m:
                        rows.append({"id": f"{ab}-{site}-term-{m.group(0)}".replace(" ", "_"),
                                     "family": "wording" if "guardianship" in why else "outdated",
                                     "basis": "mechanical", "act": ab, "site": site,
                                     "summary": f"«{m.group(0)}»: {why}."})
                if transitional or TRANSITIONAL.search(a.heading or "") or (ab == "BV" and a.id in ("196", "197")):
                    seen = set()  # a date named twice in one subdivision is one finding
                    for m in DEADLINE.finditer(words):
                        d = iso(re.search(DATE, m.group(0)))
                        if d < act["version"] and d not in seen:
                            seen.add(d)
                            rows.append({"id": f"{ab}-{site}-deadline-{d}", "family": "outdated",
                                         "basis": "mechanical", "act": ab, "site": site,
                                         "summary": f"Transitional deadline «{g.norm_space(m.group(0))}» "
                                                    f"lies before the version date {act['version']}."})
            if a.status == "inForce":
                for gap in numbering_gaps(a):
                    note = (" Possibly the drafting practice of omitting the letter j; no Bst. j appears, not even as repealed." if gap.endswith("Bst. i is followed by Bst. k")
                            else "")
                    rows.append({"id": f"{ab}-{a.id}-numbering-{gap}".replace(" ", "_"), "family": "numbering",
                                 "basis": "mechanical", "act": ab, "site": a.id,
                                 "summary": f"Art. {a.id}: {gap}.{note}"})
    return rows


def language_findings():
    """Structural differences between the German, French and Italian XML, one
    finding per article and language. Table markup («tab») and labels that are
    text are tagging artefacts, and a status difference explained by «Betrifft
    nur den französischen Text» is no difference."""
    p = ROOT / "results" / "languages.csv"
    if not p.exists():
        return []
    groups = {}
    with open(p, encoding="utf-8") as f:
        for r in csv.DictReader(f):
            last = r["subdivision"].rsplit("/", 1)[-1]
            if last == "tab" or len(last) > 12 or r["difference"].startswith("status"):
                continue
            groups.setdefault((r["act"], r["language"], r["article"]), []).append(
                f"{r['subdivision']} {r['difference'].split(' in ')[0].replace('subdivision ', '')}")
    names = {"FRA": "French", "ITA": "Italian"}
    out = []
    for (ab, lang, art), what in groups.items():
        out.append({"id": f"{ab}-{art}-{lang}-structure", "family": "numbering", "basis": "mechanical",
                    "act": ab, "site": art,
                    "summary": f"The {names[lang]} version of Art. {art} is structured differently from the "
                               f"German one: " + "; ".join(what[:6]) + ("; …" if len(what) > 6 else "") + "."})
    return out


def lean_finding(f, theorems):
    ev = ""
    if f["basis"] == "proved":
        ev = f", evidence := some (proved {f['theorem']})"
    return (f"  {{ id := {g.lstr(f['id'])}, family := .{f['family']}, basis := .{f['basis']}, "
            f"act := {g.lstr(f['act'])}, site := {g.lstr(f['site'])}, summary := {g.lstr(f['summary'])}{ev} }}")


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    curated = json.loads((ROOT / "data" / "findings.json").read_text())
    rows = list(curated)
    # Internal citation faults: proved by the generated ref_faults theorems.
    # One finding per site: a site with several faulty citations (OR Art. 3 SchlB 23.3.1962) lists
    # each citation once, in the order of the text.
    by_site = {}
    with open(ROOT / "results" / "ref-faults.csv", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            said = by_site.setdefault((r["act"], r["site"]), [])
            words = f"«{r['citation']}»: {FAULT_WORDS.get(r['fault'], r['fault'])}"
            if words not in said:
                said.append(words)
    for (act, site), said in by_site.items():
        rows.append({"id": f"{act}-{site}-ref", "family": "reference", "basis": "proved",
                     "act": act, "site": site, "theorem": f"Gen.{g.lean_ident(act)}.ref_faults",
                     "summary": "; ".join(said) + "."})
    # Cross-act citation faults: proved by the CrossRefs theorems.
    links = json.loads((ROOT / "docs" / "data" / "links.json").read_text())
    for x in links["crossFaults"]:
        mod = g.lean_ident(x["act"])
        notes = {r["id"]: r for r in curated}
        rows.append({"id": f"{x['site'].replace(':', '-')}-to-{x['act']}-{x['art']}-{x['path']}",
                     "family": "reference", "basis": "proved", "act": x["site"].split(":")[0],
                     "site": x["site"].split(":", 1)[1], "theorem": f"Gen.CrossRefs.into{mod}_faults",
                     "summary": f"«{x['text']}» cites Art. {x['art']}{cite_path(x['path'])} "
                                f"{x['act']}: {FAULT_WORDS.get(x['fault'], x['fault'])}."})
    # Citations of annex points that do not exist: proved by the AnnexRefs theorems.
    annex_csv = ROOT / "results" / "annex-refs.csv"
    if annex_csv.exists():
        with open(annex_csv, encoding="utf-8") as f:
            for r in csv.DictReader(f):
                if r["status"] in ("ok", "annexOnly", "notChecked"):
                    continue
                key = f"{r['act']}-{r['site'].replace(' ', '')}-to-{r['target']}-{r['annex'].replace(' ', '')}-{r['point']}"
                if any(x["id"] == key for x in rows):       # the same point cited twice at one place: one finding
                    continue
                rows.append({"id": key,
                             "family": "reference", "basis": "proved", "act": r["act"], "site": r["site"],
                             "theorem": f"Gen.AnnexRefs.into{g.lean_ident(r['target'])}_faults",
                             "summary": f"«{r['text']}» cites {r['annex']} Ziff. {r['point']} {r['target']}: "
                                        + {"noPoint": "the annex has no such point", "noAnnex": "the act has no such annex",
                                           "repealed": "the point is repealed"}.get(r["status"], r["status"]) + "."})
    # Citations of an earlier act of the same name (tools/enrich.py, Names.dated_other).
    for x in links.get("earlierActs", []):
        cur = re.search(r"vom (\d{1,2}\. \w+ \d{4})", x["currentTitle"])
        rows.append({"id": f"{x['act']}-{x['site']}-earlier-act", "family": "outdated", "basis": "mechanical",
                     "act": x["act"], "site": x["site"],
                     "summary": f"«{x['text']}» cites the {x['named']}; the {x['current']} in force is the one of "
                                f"{cur.group(1) if cur else x['currentTitle']}."})
    # Every curated finding has a recorded second reading (data/verify/<id>.json);
    # a reading finding without one, or with a disputed one, is refused.
    for r in curated:
        v = ROOT / "data" / "verify" / f"{r['id']}.json"
        if not v.exists():
            raise SystemExit(f"{r['id']}: no second reading in data/verify/")
        verdict = json.loads(v.read_text())["verdict"]
        if verdict == "disputed":
            raise SystemExit(f"{r['id']}: the second reading disputes it; withdraw it (CORRECTIONS.md)")
        r["secondReading"] = verdict
    rows += mechanical(acts)
    rows += sorted(language_findings(), key=lambda r: r["id"])   # stable from run to run
    rows += textchecks.run()[0]
    rows += readings.findings()      # the readings the modules adopt (ROADMAP 140)
    # Closed by a later version (tools/closed.py): kept, with the version that fixes it.
    later = closed.later_versions()
    for r in rows:
        state, date, why = closed.status(r, later)
        r["status"] = state
        if state == "closed":
            r["closedIn"], r["closedWhy"] = date, why
    ids = [r["id"] for r in rows]
    dups = {i for i in ids if ids.count(i) > 1}
    if dups:
        raise SystemExit(f"duplicate finding ids: {sorted(dups)}")
    L = ["-- Generated by tools/findings.py from data/findings.json and the detectors. Do not edit by hand.",
         "import SwissLaw", "import SwissLaw.Kernel.Faults", "", "set_option maxRecDepth 100000", "",
         "namespace SwissLaw.Gen.Findings", "open SwissLaw SwissLaw.Faults", "",
         "/-- Every finding of the project. -/", "def all : List Finding := ["]
    L.append(",\n".join(lean_finding(f, None) for f in rows))
    L += ["]", "",
          "/-- A finding is marked proved exactly when it carries its theorem. -/",
          "theorem all_wellFormed : all.all Finding.wellFormed = true := by decide", "",
          "end SwissLaw.Gen.Findings"]
    (ROOT / "SwissLaw" / "Gen" / "Findings.lean").write_text("\n".join(L) + "\n")
    with open(ROOT / "results" / "findings.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["id", "family", "basis", "act", "site", "summary", "theorem", "status", "closedIn"])
        for r in rows:
            w.writerow([r["id"], r["family"], r["basis"], r["act"], r["site"], r["summary"], r.get("theorem", ""),
                        r["status"], r.get("closedIn", "")])
    (ROOT / "docs" / "data" / "findings.json").write_text(
        json.dumps(rows, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    from collections import Counter
    c = Counter((r["family"], r["basis"]) for r in rows)
    for k in sorted(c):
        print(f"{k[0]:10} {k[1]:10} {c[k]}")
    shut = [r for r in rows if r["status"] == "closed"]
    print(f"findings: {len(shut)} closed by a later version: " + ", ".join(f"{r['id']} ({r['closedIn']})" for r in shut))


if __name__ == "__main__":
    main()
