#!/usr/bin/env python3
"""Index of the federal collection in force (SR), from Fedlex SPARQL.

Writes .cache/sr-index.json: one entry per consolidated act in force, with its
SR number, ELI, official abbreviation, short title and title. The citation
resolver (tools/enrich.py) uses it to identify the act a citation names. It
stays in the untracked cache: the titles of the whole collection are not this
project's to republish. The entries the project's results refer to are published
in docs/data/sr-index.json (tools/sr_cited.py).

Usage: python3 -I tools/srindex.py
"""
import csv, datetime, io, json, pathlib, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SPARQL = "https://fedlex.data.admin.ch/sparqlendpoint"
IN_FORCE = "https://fedlex.data.admin.ch/vocabulary/enforcement-status/0"
# In force: status «in force», or (newer entries carry no status) entered into force by
# today and not ended. The SR number is the historical legal id or, for entries from
# 2024 on that lack it, the notation of the act's place in the systematic collection.
QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
PREFIX skos: <http://www.w3.org/2004/02/skos/core#>
SELECT DISTINCT ?cc ?status ?from ?until ?sr ?srTax ?short ?alt ?title WHERE {
  ?cc a jolux:ConsolidationAbstract ; jolux:isRealizedBy ?e .
  OPTIONAL { ?cc jolux:inForceStatus ?status }
  OPTIONAL { ?cc jolux:dateEntryInForce ?from }
  OPTIONAL { ?cc jolux:dateNoLongerInForce ?until }
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/DEU> ; jolux:title ?title .
  OPTIONAL { ?e jolux:historicalLegalId ?sr }
  OPTIONAL { ?cc jolux:classifiedByTaxonomyEntry ?t . ?t skos:notation ?srTax }
  FILTER(BOUND(?sr) || BOUND(?srTax))
  OPTIONAL { ?e jolux:titleShort ?short } OPTIONAL { ?e jolux:titleAlternative ?alt } }"""


def in_force(row, today):
    """Status «in force», or no status and entered into force by `today`, not ended."""
    if row["status"]:
        return row["status"] == IN_FORCE
    return bool(row["from"]) and row["from"][:10] <= today and not row["until"]


def sr_key(sr):
    """Sort key: SR numbers compare part by part, numerically where possible."""
    return [(0, int(p), "") if p.isdigit() else (1, 0, p) for p in sr.replace(" ", ".").split(".")]


def main():
    url = SPARQL + "?" + urllib.parse.urlencode({"query": QUERY})
    req = urllib.request.Request(url, headers={"Accept": "text/csv"})
    with urllib.request.urlopen(req, timeout=600) as r:
        rows = list(csv.DictReader(io.StringIO(r.read().decode())))
    acts = {}
    today = datetime.date.today().isoformat()
    for row in rows:
        if not in_force(row, today):
            continue
        eli = row["cc"].removeprefix("https://fedlex.data.admin.ch/eli/cc/")
        acts.setdefault(eli, {"sr": row["sr"] or row["srTax"], "eli": eli, "abbrev": row["short"] or "",
                              "short": row["alt"] or "", "title": " ".join(row["title"].split())})
    out = sorted(acts.values(), key=lambda a: sr_key(a["sr"]))
    path = ROOT / ".cache" / "sr-index.json"
    path.write_text("[\n" + ",\n".join(json.dumps(a, ensure_ascii=False) for a in out) + "\n]\n",
                    encoding="utf-8")
    national = sum(not a["sr"].startswith("0.") for a in out)
    print(f"sr-index: {len(out)} acts in force ({national} national, {len(out) - national} international)")


if __name__ == "__main__":
    main()
