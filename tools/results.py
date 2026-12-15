#!/usr/bin/env python3
"""Package the results in several formats, and record the sources.

  python3 -I tools/results.py

Writes:
* sources/manifest.json: for each source text, its act, SR number, ELI,
  version date and SHA-256 (and that of the XML it was rendered from, when the
  cache is present);
* results/counts.json: the headline figures, kept apart by basis;
* results/findings.jsonl and results/citations.jsonl;
* results/swisslaw.sqlite: acts, articles, subdivisions, citations, findings,
  terms and amendment events as tables (see results/SCHEMA.md).

`--check` only verifies sources/manifest.json against the files (for CI).
"""
import csv, hashlib, json, pathlib, sqlite3, sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs" / "data"
RES = ROOT / "results"


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def manifest(acts):
    out = []
    for a in acts:
        files = sorted((ROOT / "sources").glob(f"SR-{a['sr']}-{a['abbrev']}-de-*.txt"))
        if not files:
            continue
        xml = ROOT / ".cache" / "fedlex" / f"{a['abbrev']}.xml"
        out.append({"abbrev": a["abbrev"], "sr": a["sr"], "eli": f"https://fedlex.data.admin.ch/eli/cc/{a['eli']}",
                    "version": a["version"], "language": "de", "file": files[-1].name,
                    "sha256": sha(files[-1]), "xmlSha256": sha(xml) if xml.exists() else None})
    return out


def check():
    failed = False
    for d, what in ((ROOT / "sources", "source texts"), (ROOT / "sources" / "upcoming", "texts of later versions"),
                      (ROOT / "sources" / "proposed", "texts of drafts")):
        if not (d / "manifest.json").exists():
            continue
        m = json.loads((d / "manifest.json").read_text())
        bad = [e["file"] for e in m if sha(d / e["file"]) != e["sha256"]]
        listed = {e["file"] for e in m}
        extra = [p.name for p in d.glob("*.txt") if p.name not in listed]
        for b in bad:
            print(f"manifest: {b} does not match its SHA-256")
        for x in extra:
            print(f"manifest: {x} is not listed")
        print(f"manifest: {len(m) - len(bad)} of {len(m)} {what} match")
        failed |= bool(bad or extra)
    sys.exit(1 if failed else 0)


def circulars_counts():
    p = DOCS / "circulars.json"
    if not p.exists():
        return {}
    cs = json.loads(p.read_text())["circulars"]
    return {"circulars": len(cs), "bases": sum(len(c["bases"]) for c in cs),
            "faults": sum(len(c["faults"]) for c in cs), "imprecise": sum(len(c["imprecise"]) for c in cs)}


def upcoming_steps():
    p = DOCS / "upcoming.json"
    return json.loads(p.read_text())["steps"] if p.exists() else []


def upcoming_counts(name):
    p = DOCS / name
    if not p.exists():
        return {}
    u = json.loads(p.read_text())
    return {"date": u["date"], "acts": len(u["changes"]), "built": [c["act"] for c in u["changes"] if c.get("built")],
            "crossNew": len(u["crossNew"]), "circularsNew": len(u["circularsNew"]),
            "formalizedGone": len(u["formalizedGone"]), "formalizedChanged": len(u["formalizedChanged"]),
            "formalizedChangedAhead": sum(x["formalizedAhead"] for x in u["formalizedChanged"]),
            "tasks": u["tasks"]["then"]}


def finma_counts():
    d = json.loads((DOCS / "finma.json").read_text())
    cl = d["clauses"]
    return {"clauses": len(cl), "namedByOrdinance": sum(bool(c["by"]) for c in cl),
            "circularOnly": sum(bool(c.get("circulars")) and not c["by"] for c in cl),
            "neither": sum(not c.get("circulars") and not c["by"] for c in cl)}


def scrutiny():
    norms = json.loads((ROOT / "docs" / "data" / "norms.json").read_text())["acts"]
    curated = json.loads((ROOT / "data" / "findings.json").read_text())
    read = {}
    for f in curated:
        read.setdefault(f["act"], []).append(f["site"])
    out = {}
    for ab, a in norms.items():
        sites = read.get(ab, [])
        formalized = readf = 0
        for n in a["norms"]:
            s = n["art"] + ("/" + n["path"] if n["path"] else "")
            if n["models"]:
                formalized += 1
            elif any(s == x or s.startswith(x + "/") or x.startswith(s + "/") for x in sites):
                readf += 1
        out[ab] = {"formalized": formalized, "readForFinding": readf,
                   "mechanicalOnly": a["subdivisions"] - formalized - readf}
    return out


def main():
    if "--check" in sys.argv:
        check()
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    old = {}
    mp = ROOT / "sources" / "manifest.json"
    if mp.exists():   # keep the XML hashes when the cache is absent
        old = {e["file"]: e for e in json.loads(mp.read_text())}
    man = manifest(acts)
    for e in man:
        if e["xmlSha256"] is None and e["file"] in old:
            e["xmlSha256"] = old[e["file"]].get("xmlSha256")
    mp.write_text(json.dumps(man, indent=1, ensure_ascii=False) + "\n")

    structure = json.loads((DOCS / "structure.json").read_text())["acts"]
    findings = json.loads((DOCS / "findings.json").read_text())
    links = json.loads((DOCS / "links.json").read_text())
    history = json.loads((DOCS / "history.json").read_text())

    fam = Counter((f["family"], f["basis"]) for f in findings)
    counts = {
        "acts": len(structure),
        "articles": sum(len(a["articles"]) for a in structure),
        "subdivisions": sum(len(x["subs"]) for a in structure for x in a["articles"]),
        "internalCitations": sum(len(a["citations"]) for a in structure),
        "externalCitations": sum(v["external"] for v in links["acts"].values()),
        "externalCitationsActIdentified": sum(v["resolved"] for v in links["acts"].values()),
        "citationsIntoFormalizedActs": sum(v["intoFormalized"] for v in links["acts"].values()),
        "delegations": len(links["delegations"]),
        "definedTerms": len(links["terms"]),
        "amendmentEvents": sum(len(v) for v in history.values()),
        # Rules layer: subdivisions in force read by a formal model, per act.
        "coverage": {ab: {"modelled": sum(1 for n in a["norms"] if n["models"]), "inForce": a["subdivisions"]}
                     for ab, a in json.loads((ROOT / "docs" / "data" / "norms.json").read_text())["acts"].items()},
        # How closely each subdivision in force was read (HazardAnalysis.md):
        # formalized by a model; read for a curated finding; only checked
        # mechanically. «Covered» is not «read».
        "scrutiny": scrutiny(),
        "circulars": circulars_counts(),
        "finmaTasks": finma_counts(),
        **{"upcoming" + s["file"].removeprefix("upcoming-"): upcoming_counts(s["file"] + ".json")
           for s in upcoming_steps()},
        # Kept apart on purpose: never add these into one number.
        "findings": {b: {f: fam[(f, b)] for f in ["reference", "numbering", "wording", "logic", "outdated"]}
                     for b in ["proved", "mechanical", "reading"]},
    }
    (RES / "counts.json").write_text(json.dumps(counts, indent=2) + "\n")

    with open(RES / "findings.jsonl", "w", encoding="utf-8") as f:
        for x in findings:
            f.write(json.dumps(x, ensure_ascii=False) + "\n")
    with open(RES / "citations.jsonl", "w", encoding="utf-8") as f:
        for a in structure:
            for c in a["citations"]:
                f.write(json.dumps({"act": a["abbrev"], **c}, ensure_ascii=False) + "\n")

    db = RES / "swisslaw.sqlite"
    if db.exists():
        db.unlink()
    con = sqlite3.connect(db)
    cur = con.cursor()
    cur.executescript(SCHEMA_SQL)
    for a in structure:
        cur.execute("insert into acts values (?,?,?,?,?)", (a["abbrev"], a["sr"], a["title"], a["version"], a["eli"]))
        for k, x in enumerate(a["articles"]):
            cur.execute("insert into articles values (?,?,?,?,?)", (a["abbrev"], x["id"], k, x["heading"], x["status"]))
            for p, st in x["subs"]:
                cur.execute("insert into subdivisions values (?,?,?,?)", (a["abbrev"], x["id"], p, st))
        for c in a["citations"]:
            cur.execute("insert into citations values (?,?,?,?,?,?,?)",
                        (a["abbrev"], c["site"], c["text"], a["abbrev"], c["art"], c["path"], c["fault"]))
    with open(RES / "external-refs.csv", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if r["formalized act"]:
                cur.execute("insert into citations values (?,?,?,?,?,?,?)",
                            (r["act"], r["site"], r["citation"], r["formalized act"], r["article"], r["path"],
                             r["fault"] or None))
    for x in findings:
        cur.execute("insert into findings values (?,?,?,?,?,?,?)",
                    (x["id"], x["family"], x["basis"], x["act"], x["site"], x["summary"], x.get("theorem")))
    for t in links["terms"]:
        cur.execute("insert into terms values (?,?,?,?,?)",
                    (t["act"], t["art"], t["path"], t["term"], json.dumps(t["uses"])))
    for ab, evs in history.items():
        for e in evs:
            cur.execute("insert into amendments values (?,?,?,?,?,?,?)",
                        (ab, e["art"], e.get("path", ""), e["kind"], e["adopted"], e["inForce"], e["as"]))
    con.commit()
    con.close()
    (RES / "SCHEMA.md").write_text(SCHEMA_MD)
    print(f"results: {counts['articles']} articles, {counts['subdivisions']} subdivisions, "
          f"{len(findings)} findings; manifest of {len(man)} sources")


SCHEMA_SQL = """
create table acts (abbrev text primary key, sr text, title text, version text, eli text);
create table articles (act text, id text, position integer, heading text, status text);
create table subdivisions (act text, article text, path text, status text);
create table citations (act text, site text, text text, target_act text, article text, path text, fault text);
create table findings (id text primary key, family text, basis text, act text, site text, summary text, theorem text);
create table terms (act text, article text, path text, term text, uses_json text);
create table amendments (act text, article text, path text, kind text, adopted text, in_force text, official_compilation text);
"""

SCHEMA_MD = """# Results: files and schema

Generated by `tools/generate.py`, `tools/enrich.py`, `tools/findings.py`,
`tools/consolidate.py`, `tools/builder_test.py`, `tools/proposed.py`,
`tools/finma_projects.py`, `tools/timeline.py`, `tools/step_params.py`, `tools/as_lag.py`, `tools/as_dates.py`, `tools/second_rendering.py`, `tools/concordance.py`, `tools/annex_refs.py`, `tools/basel_refs.py`, `tools/foreign_refs.py`, `tools/defined_terms.py`, `tools/term_pairs.py`, `tools/council_tasks.py`, `tools/same_text.py`, `tools/corrections.py`, `tools/historical.py`, `tools/amendments.py`, `tools/headings.py`, `tools/annex_articles.py`, `tools/moves.py`, `tools/thresholds.py`, `tools/proposals.py`, `tools/readings.py`, `tools/doc_score.py` and
`tools/results.py`. Do not edit by hand.

| File | Content |
| --- | --- |
| `structure.json` | per act: articles, subdivisions, citations, faults (counts) |
| `counts.json` | headline figures; findings kept apart by basis (proved, mechanical, reading) |
| `ref-faults.csv` | internal citations that do not resolve (each proved by `Gen.<Act>.ref_faults`) |
| `external-refs.csv` | citations of other acts, with the act identified and, for the formalized acts, the fault |
| `implicit-act-refs.csv` | citations whose act is named only in the article's basis line |
| `delegations.csv` | delegation norms named in ordinance preambles and basis lines |
| `terms.csv` | defined terms and how often each is used in its act and the act's ordinances |
| `findings.csv`, `findings.jsonl` | every finding: family, basis, site, summary, the theorem for proved ones, and its status: `closed` with the version that fixes it (`tools/closed.py`), or `open` |
| `citations.jsonl` | every internal citation, one JSON object per line |
| `built-changes.json` | per built version (`ERV@2029-01-01`), the articles, paragraphs and items each language's build changes against its base; `tools/consolidate.py` fails if the French or Italian build changes others than the German |
| `builder-tests.json` | per test case (`ERV@2027-01-01 AS 2026/207`) and language: the provisions the build changes, how many agree with the version Fedlex published, and each difference (built and published text, without footnotes and spaces); written by `tools/builder_test.py --update` |
| `proposed.json`, `proposed.csv` | the drafts of `data/proposed.json` (stage, dates) and each change they propose: act, kind (`amended`, `inserted`, `repealed`, `renumbered`, `heading`, `transitional`, `annex`), article (and range end, or former number), the parts the heading names and their paths (empty: the whole article; null: a range); and the formalized provisions a draft would change; written by `tools/proposed.py` |
| `finma-projects.json` | FINMA's announced projects (overview of `asOf`): instrument, circulars, ordinance, quarters, the dated steps (first day of the planned entry quarter), the circulars' citation faults today, the steps of the law ahead that repeal them, and the projects planned to enter before a delegation norm they carry out; written by `tools/finma_projects.py` |
| `timeline.csv` | per formalized provision, its events oldest first: date, kind (an amendment of its article from the footnotes; `text`, its status in a cached version or a version ahead and whether its wording changed; `proposed`, a draft), AS reference or draft, and for a `text` row which version it is (`earlier`, `inForce`, or `ahead` for law not yet in force: `status` is the provision's status in that version, not today); `path` is the subdivision as elsewhere, `2/c` for Abs. 2 Bst. c and `Z14/1` for Ziff. 14 Abs. 1; written by `tools/timeline.py` with `docs/data/timeline.json` |
| `headings.csv` | one row per article with a marginal note (Sachüberschrift): act, article, the note in German, French and Italian; written by `tools/headings.py` |
| `historical.csv` | one row per provision cited in an earlier version («in der Fassung vom …») or in a repealed act: citing act and site, the citation, the act and version cited (the version in force from that day, or from the entry into force of the amendment adopted that day; the last consolidated version of a repealed act), whether that text came from the XML or the PDF/A, article, subdivision, and whether it names a provision in force there; written by `tools/historical.py` |
| `corrections.csv` | one row per editorial correction (Berichtigung) recorded in a footnote of an act in force: act, article or annex, subdivision, day of the correction and of its publication, AS reference, `RedK BVers` when the Drafting Committee of the Federal Assembly corrected, the legal basis named, the languages it concerns (`all`, `fr`, `it`, `de`), whether it inserted words, and the footnote; written by `tools/corrections.py` |
| `same-text.csv` | one row per site of a wording (at least 60 characters, normalized) that recurs word for word in two or more acts in force: group, site, text; written by `tools/same_text.py` |
| `moves.csv` | one row per paragraph of a replaced act the project cites that its successor took over: old act and version, article and paragraph, new act, article and paragraph, and the similarity of their words (at least 0.7); written by `tools/moves.py` |
| `proposals.md` | the open findings of the wording, reference and numbering families as corrections to propose, grouped by the body that can make them (Fedlex where the official PDF is right and only the XML is wrong; otherwise the Federal Assembly, the Federal Council or FINMA as issuer), each with SR number, version, provision and finding id; written by `tools/proposals.py` |
| `readings.csv` | one row per reading a module adopts («Reading adopted [provision]: …»): module, declaration, line, the provision in brackets, the provisions the comment cites in bold, the reading and its review status; each is also a finding of the wording family (`-adopted-`); written by `tools/readings.py` |
| `doc-score.csv` | one row per labelled citation of the invented documents in `data/document-labelled/`: document, line, citation, article, the label and its date, the document checker's verdict and its date, and whether they agree; written by `tools/doc_score.py` |
| `thresholds.csv` | one row per boundary of a scale of amounts in francs (sibling items that each bound the same amount): act, version, the parent subdivision, the boundary, the verdict (`ok`, `overlap`, `gap`, or for «zwischen» the readings under which exactly one band applies) and the bands; written by `tools/thresholds.py` |
| `near-text.csv` | pairs of paragraphs in different acts that are at least 90 % alike without being equal, with their differences and the numbers they differ in, each classified as `citation`, `quantity` or `number`; written by `tools/same_text.py` |
| `council-tasks.csv` | one row per clause of a federal act that gives the Federal Council rules to make (task, or power with «kann»): act, site, the Federal Council ordinances of the project naming the article as their basis, those resting on the whole act, and the sentence; written by `tools/council_tasks.py` |
| `term-pairs.csv` | one row per defined term of a «Begriffe» article or short form in parentheses (from `defined-terms.csv`), with its French and Italian equivalents read from the same site of the other language versions; written by `tools/term_pairs.py` |
| `defined-terms.csv` | one row per term an act defines (kind: article for an item of a «Begriffe» article, inline for a short form in parentheses, als for «Als … gilt», following for «im Folgenden»): where, uses elsewhere in the act and in its ordinances, how often the definition is repeated, and the earlier articles that use a short form before it is introduced; written by `tools/defined_terms.py` |
| `foreign-refs.csv` | one row per citation of law that is not Swiss federal law in the acts in force: act, site, class (euAct for a numbered EU instrument, euLaw for EU or EEA law as a whole, treaty, foreign for the law of another state, standard for an international standard setter), the words, the SR 0.x number of a dated treaty where its name, date and subject identify one, and any domestic act the resolver would wrongly find inside it; written by `tools/foreign_refs.py` |
| `basel-refs.csv` | one row per citation of a section of the Basel standards («Ziffer 30.28 LEX», «Ziffern 30.21, 30.26 und 30.30 … (CAP)») in the acts in force and the law ahead: act, version, site, standard, section, and whether it is in the registry `data/basel-registry.json`; written by `tools/basel_refs.py` |
| `annex-article-refs.csv` | one row per article cited in the words of an annex: citing act and annex, the citation, the act cited (the act itself when none is named), article, subdivision, and the fault when it names no provision in force; written by `tools/annex_articles.py` |
| `amendment-notes.csv` | one row per change an amendment footnote records (a footnote may record several): act, article or annex, subdivision, kind (`inserted`, `amended`, `repealed`, `term` for a term replaced throughout, `penalty`, `renumbered`, `cleaned`, `vote`), the part concerned («Zweiter Satz»), the provision of the amending instrument («Anhang Ziff. 4»), the instrument (BG, V, BB, V der FINMA or a named act), its adoption day and short title, entry into force, every AS and BBl reference, and the footnote; sorted by AS reference; written by `tools/amendments.py` |
| `annex-refs.csv` | one row per citation of an annex point («Anhang 3 Ziffer 3.1 ERV») in the articles and annexes of the acts in force: the act and site, the act cited, annex and point, and whether it resolves (ok, annexOnly where Fedlex publishes the annex without points, noPoint, noAnnex, repealed, notChecked for acts outside the project); written by `tools/annex_refs.py` |
| `concordance.csv` | one row per margin number of FINMA circulars 2013/7, 2015/2 and 2019/1: its status (mapped, repealed, not carried) and the articles of the RVV-FINMA or LiqV-FINMA that take it over, from FINMA's concordance tables (`data/concordance.json`); for those not carried, the closest provision of 2027 and the share of the margin number's content words it contains, classified `carried` (≥ 60 %), `partly`, `dropped`, `short` or `noText`; written by `tools/concordance.py` |
| `finma-bases.csv` | one row per provision the ingress of a FINMA ordinance names as its basis: ordinance, act, article, paragraph, and its class (`delegation`, `sameArticle`, `byReference`, `caseByCase`, `otherPower`, `fault`, `outside`, `wholeAct`) with the text where it is not a delegation; written by `tools/finma_tasks.py` |
| `as-dates.csv` | one row per amendment footnote with an AS reference: act, article, subdivision, the AS reference, the adoption day and entry into force the footnote gives, the Fedlex act (eli/oc/…), the verdict (`agree`; `later`: the footnote's entry into force is after Fedlex's, a staged entry into force; `differs`; `unknown`) and what differs; written by `tools/as_dates.py` from `data/as-dates.json` |
| `second-rendering.csv` | one row per difference between a generated text of `sources/` and Fedlex's HTML of the same version: act, kind (`article`: the words differ; `heading`: a heading is not a line of the text), where, and the first place the two differ; written by `tools/second_rendering.py` |
| `as-lag.csv` | one row per amendment: the act, the version it went into, its AS number and publication day, the first publication of the consolidated version after it, the lag and how many days before entry into force that was; pending amendments with the days since their AS publication; written by `tools/as_lag.py` from `data/as-lag.json` |
| `step-params.json` | each figure of `SwissLaw/Params.lean` and whether its quotation is in the act's text at each step (law in force, 2027, 2029); written by `tools/step_params.py` |
| `swisslaw.sqlite` | all of the above as tables |

## SQLite tables

| Table | Columns |
| --- | --- |
| `acts` | `abbrev`, `sr`, `title`, `version`, `eli` |
| `articles` | `act`, `id`, `position` (order in the act), `heading`, `status` (`inForce` or `repealed`) |
| `subdivisions` | `act`, `article`, `path` (`1/a/2`; `Z3` for a Ziffer), `status` |
| `citations` | `act` (citing), `site` (`article/path`), `text`, `target_act`, `article`, `path`, `fault` (null if it resolves; `noArticle`, `noSubdivision`, `repealed`, `historical`) |
| `findings` | `id`, `family` (`reference`, `numbering`, `wording`, `logic`, `outdated`), `basis` (`proved`, `mechanical`, `reading`), `act`, `site`, `summary`, `theorem` |
| `terms` | `act`, `article`, `path`, `term`, `uses_json` (uses per act of the family) |
| `amendments` | `act`, `article`, `path` (the subdivision the footnote stands in, «2/c»; empty for the article as a whole), `kind` (`inserted`, `amended`, `repealed`, `vote`, `corrected`), `adopted`, `in_force`, `official_compilation` (AS reference) |

Example: the most amended articles of the ERV.

```sql
select article, count(distinct official_compilation) from amendments where act = 'ERV' group by article order by 2 desc limit 10;
```
"""


if __name__ == "__main__":
    main()
