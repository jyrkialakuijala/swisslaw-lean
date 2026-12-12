#!/usr/bin/env python3
"""The lag between publication in the AS and the Fedlex consolidation.

  python3 -I tools/as_lag.py --fetch     ask Fedlex (one SPARQL query per act) → data/as-lag.json
  python3 -I tools/as_lag.py             report from data/as-lag.json

An amendment is published in the Amtliche Sammlung (AS); Fedlex then publishes the
consolidated version of the act it amends (SR). Fedlex records, for each amendment, the
consolidated version it went into (`jolux:impactConsolidatedBy`), and the days both were
published (`jolux:publicationDate`; a consolidation republished after a correction has
several). For each pair:

* lag: from the AS publication to the first publication of the consolidated version on or
  after it, in days;
* ahead: from that publication to the day the version applies from (negative: the
  consolidation came out after the amendment had entered into force).

A version Fedlex lists without a publication yet, or that tools/consolidate.py had to build
from the AS (.cache/fedlex/built.json), is pending: its lag is at least the days since the AS
publication, on the day Fedlex was asked.

Older consolidations carry no publication date; they are left out. Writes
results/as-lag.csv and docs/data/as-lag.json.
"""
import csv, datetime, io, json, pathlib, statistics, sys, urllib.parse, urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import fetch as f  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "as-lag.json"

QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT DISTINCT ?v ?app ?pub ?from ?asPub WHERE {{
 ?v jolux:isMemberOf <https://fedlex.data.admin.ch/eli/cc/{eli}> ; jolux:dateApplicability ?app .
 OPTIONAL {{ ?v jolux:publicationDate ?pub }}
 OPTIONAL {{ ?ct jolux:legalResourceSubdivisionIsPartOf ?v . ?i jolux:impactConsolidatedBy ?ct ;
   jolux:impactFromLegalResource ?ft . ?ft jolux:legalResourceSubdivisionIsPartOf ?from .
   ?from jolux:publicationDate ?asPub . FILTER(CONTAINS(STR(?from), "/eli/oc/")) }}
}} ORDER BY ?app"""


def acts():
    a = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    return a + [{"abbrev": n["abbrev"], "eli": n["eli"]} for s in up["steps"] for n in s["new"]]


def sparql_rows(q):
    url = f.SPARQL + "?" + urllib.parse.urlencode({"query": q})
    req = urllib.request.Request(url, headers={"Accept": "text/csv"})
    with urllib.request.urlopen(req, timeout=300) as r:
        return list(csv.reader(io.StringIO(r.read().decode())))[1:]


def fetch_all():
    out = {}
    for a in acts():
        vs = {}
        for cols in sparql_rows(QUERY.format(eli=a["eli"])):
            v, app, pub, frm, aspub = (cols + [""] * 5)[:5]
            d = vs.setdefault(app[:10], {"applies": app[:10], "published": set(), "as": {}})
            if pub:
                d["published"].add(pub[:10])
            if frm and aspub:
                num = frm.rsplit("/eli/oc/", 1)[1]
                d["as"][num] = min(aspub[:10], d["as"].get(num, "9999"))
        out[a["abbrev"]] = [{"applies": d["applies"], "published": sorted(d["published"]), "as": dict(sorted(d["as"].items()))}
                            for _, d in sorted(vs.items())]
        print(f"as_lag: {a['abbrev']}: {len(out[a['abbrev']])} versions", file=sys.stderr)
    DATA.write_text(json.dumps({"asked": datetime.date.today().isoformat(), "acts": out},
                               ensure_ascii=False, indent=1) + "\n")


def days(a, b):
    return (datetime.date.fromisoformat(b) - datetime.date.fromisoformat(a)).days


def built_sources():
    """(act, applies) → {AS number} for the versions tools/consolidate.py built from the AS."""
    p = ROOT / ".cache" / "fedlex" / "built.json"
    out = {}
    if p.exists():
        for name, b in json.loads(p.read_text()).items():
            if "." in name.split("@")[0]:       # the French and Italian builds
                continue
            ab = name.split("@")[0]
            out[(ab, b["date"])] = {s["as"] for s in b["from"] if s.get("as")}
    return out


def report(data):
    asked = data["asked"]
    built = built_sources()
    rows, pending = [], []
    # Publication dates are recorded from this day on; earlier versions have none.
    recorded = min((p for vs in data["acts"].values() for v in vs for p in v["published"]), default=asked)
    for ab, vs in data["acts"].items():
        seen = set()
        for v in vs:
            new = {k: x for k, x in v["as"].items() if k not in seen}   # first brought by this version
            seen |= set(v["as"])
            for num, aspub in new.items():
                if aspub < recorded:
                    continue
                after = [p for p in v["published"] if p >= aspub]
                if after:
                    first = after[0]
                    rows.append({"act": ab, "applies": v["applies"], "as": num, "asPublished": aspub,
                                 "consolidated": first, "lag": days(aspub, first), "ahead": days(first, v["applies"])})
                elif not v["published"]:
                    pending.append({"act": ab, "applies": v["applies"], "as": num, "asPublished": aspub,
                                    "atLeast": days(aspub, asked)})
    for (ab, d), nums in built.items():   # built from the AS: Fedlex may not link them yet
        known = {p["as"] for p in pending if p["act"] == ab and p["applies"] == d}
        for num in sorted(nums - known):
            pending.append({"act": ab, "applies": d, "as": num, "asPublished": None, "atLeast": None})
    rows.sort(key=lambda r: (r["consolidated"], r["act"]))
    pending.sort(key=lambda r: (r["applies"], r["act"]))
    lags = [r["lag"] for r in rows]
    late = [r for r in rows if r["ahead"] < 0]
    summary = {"asked": asked, "pairs": len(rows), "median": statistics.median(lags) if lags else None,
               "max": max(lags, default=None), "within7": sum(1 for x in lags if x <= 7),
               "lateAfterForce": len(late), "pending": len(pending)}
    byact = {}
    for r in rows:
        byact.setdefault(r["act"], []).append(r["lag"])
    summary["byAct"] = {ab: {"pairs": len(x), "median": statistics.median(x), "max": max(x)} for ab, x in sorted(byact.items())}
    return rows, pending, summary


def main():
    if "--fetch" in sys.argv:
        fetch_all()
    data = json.loads(DATA.read_text())
    rows, pending, summary = report(data)
    with open(ROOT / "results" / "as-lag.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "applies", "as", "asPublished", "consolidated", "lag", "ahead", "atLeast"])
        w.writeheader()
        for r in rows + pending:
            w.writerow(r)
    (ROOT / "docs" / "data" / "as-lag.json").write_text(
        json.dumps({"summary": summary, "pairs": rows, "pending": pending}, ensure_ascii=False, indent=1) + "\n")
    print(f"as_lag: {summary['pairs']} amendments consolidated (asked {summary['asked']}); lag median "
          f"{summary['median']} days, max {summary['max']}, {summary['within7']} within a week; "
          f"{summary['lateAfterForce']} consolidated after entry into force; {summary['pending']} pending")
    for p in pending:
        print(f"as_lag: pending: {p['act']} of {p['applies']} from AS {p['as']}"
              + (f", at least {p['atLeast']} days" if p["atLeast"] is not None else ""))


if __name__ == "__main__":
    main()
