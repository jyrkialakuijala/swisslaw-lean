#!/usr/bin/env python3
"""Citations of earlier versions and of repealed acts, checked against those texts.

  python3 -I tools/historical.py

Transitional provisions cite the law as it was: «Artikel 24 KAG in der Fassung vom
1. Januar 2014», «Artikel 3 Absatz 2 Buchstabe c KAG in der Fassung vom 28. September 2012»,
«Artikel 2a der Bankenverordnung vom 17. Mai 1972». tools/enrich.py records them (fault
`historical` or `earlierAct`) without checking them, since the act in force is the wrong
text to check them against.

Here each is checked against the text it names. «in der Fassung vom D» names the version
that applies from D, or, when D is the day an amendment was adopted (the KAG revision of
28 September 2012), the version from the day that amendment took effect for the cited
article. A repealed act is found by its title and date in Fedlex and taken in its last
consolidated version. Fedlex publishes XML only for recent versions; older ones are read
from the PDF/A (tools/pdf_structure.py). Each text becomes a structure
(SwissLaw/Gen/Historical/), and SwissLaw/Gen/Historical.lean proves which of the citations
resolve there. Writes results/historical.csv.
"""
import csv, json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402
import fetch as f  # noqa: E402
import pdf_structure as ps  # noqa: E402

ROOT = g.ROOT
OUTDIR = ROOT / "SwissLaw" / "Gen" / "Historical"
OUT = ROOT / "SwissLaw" / "Gen" / "Historical.lean"
FASSUNG = re.compile(r"^\s*(?:\([^)]*\))?[\s;,]*(?:in der (?:bis \S+ \S+ \S+ geltenden )?Fassung vom\s+(" + en.DATE.pattern + "))")

REPEALED_QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT DISTINCT ?cc ?title ?sr WHERE {{
 ?cc a jolux:ConsolidationAbstract ; jolux:isRealizedBy ?e .
 ?e jolux:language <http://publications.europa.eu/resource/authority/language/DEU> ; jolux:title ?title .
 OPTIONAL {{ ?e jolux:historicalLegalId ?sr }}
 FILTER(CONTAINS(?title, "{date}") && CONTAINS(LCASE(?title), "{word}"))
}}"""


MEMO = g.CACHE / "historical.json"   # Fedlex's answers, so that a rerun needs no network


def memo():
    return json.loads(MEMO.read_text()) if MEMO.exists() else {"versions": {}, "repealed": {}}


def versions(act, m):
    if act["eli"] not in m["versions"]:
        m["versions"][act["eli"]] = f.versions(act)
    return m["versions"][act["eli"]]


def repealed_act(named):
    """«Bankenverordnung vom 17. Mai 1972» → the act in Fedlex, in its last version."""
    m = re.match(r"(\S+)\s+vom\s+(.+)$", named)
    word = m.group(1).lower()[:12]
    rows = f.sparql(REPEALED_QUERY.format(date=m.group(2), word=word))
    if len(rows) != 1:
        raise SystemExit(f"historical: {named}: {len(rows)} candidates in Fedlex")
    cc, title, sr = (rows[0].split('","') + ["", ""])[:3]   # fetch.sparql strips only the outer quotes
    eli = cc.split("/eli/cc/")[1]
    abbrev = (re.search(r",\s*([A-Za-z-]+)\)$", title) or re.search(r"\(([^)]+)\)$", title)).group(1)
    d = en.iso(re.search(en.DATE, m.group(2)))
    act = {"abbrev": f"{abbrev}-{d[:4]}", "eli": eli, "sr": sr, "title": title, "version": ""}
    act["version"] = f.versions(act)[-1]
    return act


def structure(act, version, m):
    """The articles of `act` in the version from `version`: XML if Fedlex has it, else PDF."""
    xml = g.CACHE / f"{act['abbrev']}@{version}.xml"
    key = f"{act['eli']}@{version}"
    if not xml.exists() and key not in m.setdefault("noXml", []):
        try:
            f.fetch(act, version=version)
        except RuntimeError:
            m["noXml"].append(key)
    if xml.exists():
        return g.parse_act(xml), "XML"
    try:
        return ps.parse(f.fetch_pdf(act, version)), "PDF"
    except RuntimeError:
        # Fedlex has neither XML nor PDF of the oldest versions (the OR of 1912): the citation
        # cannot be checked and is listed as such.
        return None


def main():
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    history = json.loads((ROOT / "docs" / "data" / "history.json").read_text())
    links = json.loads((ROOT / "docs" / "data" / "links.json").read_text())
    with open(ROOT / "results" / "external-refs.csv", encoding="utf-8") as fh:
        rows = [r for r in csv.DictReader(fh) if r["fault"] in ("historical", "earlierAct")]
    words = {}
    cites, seen = [], set()
    named_of = {(x["act"], x["site"]): x["named"] for x in links.get("earlierActs", [])}
    for r in rows:
        key = (r["act"], r["site"], r["citation"])
        if key in seen:
            continue
        seen.add(key)
        if r["act"] not in words:
            words[r["act"]] = {a.id + ("/" + p if p else ""): w for a in g.parse_act(g.CACHE / f"{r['act']}.xml")
                               for p, w, _ in a.texts}
        w = words[r["act"]][r["site"]]
        rest = w[w.find(r["citation"]) + len(r["citation"]):]
        if r["fault"] == "earlierAct":
            cites.append({**r, "named": named_of.get((r["act"], r["site"]), ""), "day": ""})
        else:
            m = re.search(r"in der Fassung vom\s+(" + en.DATE.pattern + ")", rest[:160]) \
                or re.search(r"in der Fassung vom\s+(" + en.DATE.pattern + r")\s*\($", w[:w.find(r["citation"])])
            cites.append({**r, "named": "", "day": en.iso(re.search(en.DATE, m.group(1))) if m else ""})
    # ABV-FINMA names the 1972 ordinance once and then calls it «BankV»: the same act.
    named_in = {}
    for c in cites:
        if c["named"]:
            named_in[c["act"]] = c["named"]
    for c in cites:
        if c["fault"] == "earlierAct" and not c["named"]:
            c["named"] = named_in.get(c["act"], "")

    texts, out = {}, []
    no_text, unchecked = {}, []      # versions Fedlex has no text of, and the citations of them
    m = memo()
    repealed = m["repealed"]
    for c in cites:
        if c["fault"] == "earlierAct":
            if c["named"] not in repealed:
                repealed[c["named"]] = repealed_act(c["named"])
            act = repealed[c["named"]]
            version = act["version"]
        else:
            act = acts[c["cited act"]]
            vs = versions(act, m)
            d = c["day"]
            if d in vs:
                version = d
            else:
                # The day an amendment was adopted: the version from its entry into force,
                # for the cited article if the amendment reached it there.
                art = c["citation"]
                ev = [e["inForce"] for e in history[act["abbrev"]] if e["adopted"] == d and e["inForce"]]
                version = min(ev) if ev else min(v for v in vs if v > d)
        key = (act["abbrev"], version)
        if key not in texts and key not in no_text:
            st = structure(act, version, m)
            if st is None:
                no_text[key] = act
            else:
                texts[key] = (act,) + st
        if key in no_text:
            unchecked.append(f"{c['act']} {c['site']}: «{c['citation']}» → {act['abbrev']} {version}")
            continue
        arts = texts[key][1]
        targets = en.parse_targets(c["citation"], arts)
        if c["fault"] != "earlierAct" and c["day"] not in versions(act, m):
            # Re-read with the version of the article's own amendment of that day.
            ev = sorted({e["inForce"] for e in history[act["abbrev"]] if e["adopted"] == c["day"]
                         and any(e["art"] == t for t, _ in targets) and e["inForce"]})
            if ev and ev[0] != version:
                version = ev[0]
                key = (act["abbrev"], version)
                if key not in texts:
                    st = structure(act, version, m)
                    if st is None:
                        unchecked.append(f"{c['act']} {c['site']}: «{c['citation']}» → {act['abbrev']} {version}")
                        continue
                    texts[key] = (act,) + st
                arts = texts[key][1]
                targets = en.parse_targets(c["citation"], arts)
        by_id = {a.id: a for a in arts}
        for t, sub in targets:
            a = by_id.get(t)
            ok = a is not None and a.status == "inForce" and (not sub or any(p == sub and s == "inForce" for p, s in a.subs))
            out.append({"act": c["act"], "site": c["site"], "citation": c["citation"], "cited": act["abbrev"],
                        "version": version, "source": texts[key][2], "art": t, "path": sub, "resolves": ok})
    m["noXml"] = sorted(set(m.get("noXml", [])))
    MEMO.write_text(json.dumps(m, ensure_ascii=False, indent=1, sort_keys=True) + "\n")
    # Lean: one module per text, and the check.
    OUTDIR.mkdir(exist_ok=True)
    mods = {}
    for (ab, version), (act, arts, src) in sorted(texts.items()):
        ident = f"{g.lean_ident(ab)}_{version.replace('-', '')}"
        meta = {"abbrev": ab, "sr": act["sr"], "eli": act["eli"], "version": version, "title": act["title"]}
        text = g.lean_act(meta, arts, [], [], [], [], ns=f"SwissLaw.Gen.Historical.{ident}")
        text = text.replace(text.splitlines()[0], f"-- Generated by tools/historical.py from the Fedlex {src}"
                                                  f"{' (tools/pdf_structure.py)' if src == 'PDF' else ''}. Do not edit by hand.", 1)
        (OUTDIR / f"{ident}.lean").write_text(text, encoding="utf-8")
        mods[(ab, version)] = f"SwissLaw.Gen.Historical.{ident}.{g.lean_ident(ab)}.act"
    L = ["-- Generated by tools/historical.py. Do not edit by hand.", "import SwissLaw.Kernel.Structure"]
    L += [f"import SwissLaw.Gen.Historical.{g.lean_ident(ab)}_{v.replace('-', '')}" for ab, v in sorted(texts)]
    L += ["", "/-!", "# Citations of earlier versions and of repealed acts", "",
          "Each citation «in der Fassung vom …» or of a repealed act, with the text it names: the",
          "version of that day, or the repealed act's last consolidated version. -/", "",
          "namespace SwissLaw.Gen.Historical", "open SwissLaw.Fedlex", "",
          "/-- (where it stands, the act and version cited, article, path) -/",
          "def cites : List (String × Act × String × String) := ["]
    L.append(",\n".join(f"  ({g.lstr(o['act'] + ' ' + o['site'])}, {mods[(o['cited'], o['version'])]}, "
                        f"{g.lstr(o['art'])}, {g.lstr(o['path'])})" for o in out))
    bad = [o for o in out if not o["resolves"]]
    L += ["]", "", "/-- The citations that do not name a provision in force in the text they name: exactly these. -/",
          "theorem faults : (cites.filter (fun c => !c.2.1.inForce c.2.2.1 c.2.2.2)).map (fun c => (c.1, c.2.2.1, c.2.2.2)) = ["
          + ", ".join(f"({g.lstr(o['act'] + ' ' + o['site'])}, {g.lstr(o['art'])}, {g.lstr(o['path'])})" for o in bad)
          + "] := by decide +kernel", "", "end SwissLaw.Gen.Historical", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    with open(ROOT / "results" / "historical.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, list(out[0]))
        w.writeheader()
        w.writerows(out)
    print(f"historical: {len(out)} targets of {len(cites)} citations, in {len(texts)} texts "
          f"({', '.join(f'{ab} {v} {s}' for (ab, v), (_, _, s) in sorted(texts.items()))}); {len(bad)} do not resolve")
    for o in bad:
        print(f"historical: {o['act']} {o['site']}: «{o['citation']}» → {o['cited']} {o['version']} Art. {o['art']} {o['path']}")
    for u in unchecked:
        print(f"historical: not checked, Fedlex has no text of the version: {u}")


if __name__ == "__main__":
    main()
