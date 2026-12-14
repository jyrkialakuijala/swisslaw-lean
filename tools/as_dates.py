#!/usr/bin/env python3
"""Dates of the amendment footnotes against the AS publications (ROADMAP 188).

Each amendment footnote of the consolidated texts names the amending act's adoption day
(«Fassung gemäss Ziff. I des BG vom 18. März 1994») and, mostly, its entry into force
(«in Kraft seit 1. Febr. 1995»), and cites its publication in the Amtliche Sammlung
(«AS 1995 246»). tools/amendments.py reads them into results/amendment-notes.csv. Fedlex
records the same publication as an act of its own (eli/oc/…) with jolux:dateDocument and
jolux:dateEntryInForce, under the identifier «AS 1995 246» (the first page; since 2013 the
number of the publication in the year).

  python3 -I tools/as_dates.py --fetch   ask Fedlex (SPARQL, in batches) → data/as-dates.json
  python3 -I tools/as_dates.py           compare → results/as-dates.csv

A footnote citing «AS 2008 5207 5205» (the page of the part cited, then the first page) is
matched on any of its pages. Verdicts per footnote:

* agree: adoption and entry into force as Fedlex records them;
* later: the footnote's entry into force is after Fedlex's. An act that enters into force in
  stages has one date in Fedlex, its first; the footnote gives the stage of its provision;
* differs: the adoption day differs, or the footnote's entry into force is before Fedlex's.
  These are worth a look;
* unknown: no publication with that identifier in Fedlex.

Exit status 1 on a «differs» not recorded in data/as-dates-reviewed.json (a footnote whose
difference has been looked at, with the reason).
"""
import csv, collections, io, json, pathlib, re, sys, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SPARQL = "https://fedlex.data.admin.ch/sparqlendpoint"
DATA = ROOT / "data" / "as-dates.json"
REVIEWED = ROOT / "data" / "as-dates-reviewed.json"
OUT = ROOT / "results" / "as-dates.csv"
ID_TYPE = "https://fedlex.data.admin.ch/vocabulary/identifier-type/act-reference"
REF = re.compile(r"AS (\d{4})((?: \d+)+)")
QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
PREFIX dct: <http://purl.org/dc/terms/>
SELECT ?id ?work ?adopted ?inForce WHERE {{
  VALUES ?id {{ {ids} }}
  ?e dct:identifier ?id . ?work jolux:isRealizedBy ?e .
  FILTER(CONTAINS(STR(?work), "/eli/oc/"))
  OPTIONAL {{ ?work jolux:dateDocument ?adopted }}
  OPTIONAL {{ ?work jolux:dateEntryInForce ?inForce }}
}}"""


def notes():
    """(row, [identifiers]) of the footnotes with an AS reference."""
    out = []
    for r in csv.DictReader(open(ROOT / "results" / "amendment-notes.csv", newline="", encoding="utf-8")):
        m = REF.match(r["as"])
        if m:
            out.append((r, [f"AS {m.group(1)} {p}" for p in m.group(2).split()]))
    return out


def sparql(q):
    req = urllib.request.Request(SPARQL, data=urllib.parse.urlencode({"query": q}).encode(),
                                 headers={"Accept": "text/csv"})
    with urllib.request.urlopen(req, timeout=300) as r:
        return list(csv.reader(io.StringIO(r.read().decode())))[1:]


def fetch():
    ids = sorted({i for _, ids in notes() for i in ids})
    found = {}
    for k in range(0, len(ids), 150):
        batch = ids[k:k + 150]
        # The identifier is typed («AS 2003 1949»^^…/identifier-type/act-reference): a plain string never matches.
        lits = " ".join(f"{json.dumps(i)}^^<{ID_TYPE}>" for i in batch)
        for id_, work, adopted, in_force in sparql(QUERY.format(ids=lits)):
            d = found.setdefault(id_, {"work": work.rsplit("/eli/", 1)[1], "adopted": [], "inForce": []})
            for key, v in (("adopted", adopted), ("inForce", in_force)):
                if v and v[:10] not in d[key]:
                    d[key].append(v[:10])
        print(f"as_dates: {min(k + 150, len(ids))} of {len(ids)} identifiers asked, {len(found)} found", flush=True)
    for d in found.values():
        d["adopted"].sort()
        d["inForce"].sort()
    DATA.write_text(json.dumps(dict(sorted(found.items())), indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


MONTHS = ["Jan.", "Febr.", "März", "April", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."]


def german_day(iso):
    """2003-10-03 → «3. Okt. 2003», as the footnotes write it."""
    y, m, d = iso.split("-")
    return f"{int(d)}. {MONTHS[int(m) - 1]} {y}"


def verdict(r, recs):
    if not recs:
        return "unknown", ""
    adopted = {a for d in recs for a in d["adopted"]}
    in_force = sorted({a for d in recs for a in d["inForce"]})
    # A constitutional amendment's footnote dates the popular vote and names the decree («BB vom
    # 3. Okt. 2003»), which is Fedlex's dateDocument: the day may stand anywhere in the footnote.
    if r["adopted"] and adopted and r["adopted"] not in adopted \
            and not any(german_day(a) in r["note"] for a in adopted):
        return "differs", f"adopted {r['adopted']}, Fedlex {', '.join(sorted(adopted))}"
    if not r["inForce"] or not in_force or r["inForce"] in in_force:
        return "agree", ""
    if r["inForce"] > in_force[0]:
        return "later", f"in force {r['inForce']}, Fedlex {in_force[0]}"
    return "differs", f"in force {r['inForce']}, Fedlex {', '.join(in_force)}"


def main():
    if "--fetch" in sys.argv:
        fetch()
    data = json.loads(DATA.read_text(encoding="utf-8"))
    reviewed = json.loads(REVIEWED.read_text(encoding="utf-8")) if REVIEWED.exists() else {}
    rows, tally, open_ = [], collections.Counter(), []
    for r, ids in notes():
        recs = [data[i] for i in ids if i in data]
        v, detail = verdict(r, recs)
        tally[v] += 1
        key = f"{r['act']} {r['art']} {r['path']} {r['as']}".replace("  ", " ")
        rows.append([r["act"], r["art"], r["path"], r["as"], r["adopted"], r["inForce"],
                     recs[0]["work"] if recs else "", v, detail])
        if v == "differs" and key not in reviewed:
            open_.append(f"{key}: {detail}")
    with open(OUT, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["act", "art", "path", "as", "adopted", "inForce", "fedlex", "verdict", "detail"])
        w.writerows(rows)
    for o in sorted(set(open_)):
        print(f"  differs: {o}")
    print(f"as_dates: {len(rows)} footnotes with an AS reference: " +
          ", ".join(f"{k} {tally[k]}" for k in ("agree", "later", "differs", "unknown")) +
          (f"; {len(set(open_))} differences not reviewed" if open_ else ""))
    sys.exit(1 if open_ else 0)


if __name__ == "__main__":
    main()
