#!/usr/bin/env python3
"""Download the official Akoma Ntoso XML of every act in tools/acts.json.

Files go to .cache/fedlex/<abbrev>.xml (not committed). Existing files are kept
unless --force is given.

  python3 -I tools/fetch.py [--force] [ABBREV ...]
  python3 -I tools/fetch.py --lang FRA|ITA [ABBREV ...]     → <abbrev>.FRA.xml
  python3 -I tools/fetch.py --history N [ABBREV ...]        → the N previous versions,
                                                              <abbrev>@<date>.xml
  python3 -I tools/fetch.py --since 2020-01-01 [ABBREV ...] → every previous version in force
                                                              on or after that day (the one
                                                              in force then included)
  python3 -I tools/fetch.py --upcoming                      → the versions and new acts of each
                                                              step of tools/upcoming.json, <abbrev>@<date>.xml;
                                                              those Fedlex has no text of yet are built
                                                              (tools/consolidate.py)
"""
import datetime, json, pathlib, sys, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex"
SPARQL = "https://fedlex.data.admin.ch/sparqlendpoint"
QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <https://fedlex.data.admin.ch/eli/cc/{eli}/{d}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/{lang}> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(STRENDS(STR(?url), ".xml")) }}"""


VERSIONS = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT DISTINCT ?d WHERE {{ ?v jolux:isMemberOf <https://fedlex.data.admin.ch/eli/cc/{eli}> ;
  jolux:dateApplicability ?d }} ORDER BY ?d"""


def sparql(q):
    url = SPARQL + "?" + urllib.parse.urlencode({"query": q})
    req = urllib.request.Request(url, headers={"Accept": "text/csv"})
    with urllib.request.urlopen(req, timeout=300) as r:
        lines = r.read().decode().splitlines()[1:]
    return [l.strip('"') for l in lines if l.strip()]


def xml_urls(act, version=None, lang="DEU"):
    """The XML file addresses Fedlex lists for this version and language."""
    return sparql(QUERY.format(eli=act["eli"], d=(version or act["version"]).replace("-", ""), lang=lang))


PDF = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <https://fedlex.data.admin.ch/eli/cc/{eli}/{d}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/DEU> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(CONTAINS(STR(?url), "pdf-a")) }}"""


def fetch_pdf(act, version):
    """The PDF/A of a version (older versions and repealed acts have no XML):
    .cache/fedlex/pdf/<abbrev>@<date>.pdf."""
    out = CACHE / "pdf" / f"{act['abbrev']}@{version}.pdf"
    if out.exists():
        return out
    urls = sparql(PDF.format(eli=act["eli"], d=version.replace("-", "")))
    if not urls:
        raise RuntimeError(f"{act['abbrev']}: Fedlex lists no PDF for {version}")
    out.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(sorted(urls)[-1], timeout=900) as r:
        out.write_bytes(r.read())
    return out


def versions(act):
    """Dates of applicability of every consolidated version, oldest first."""
    return sparql(VERSIONS.format(eli=act["eli"]))


def fetch(act, force=False, version=None, lang="DEU"):
    name = act["abbrev"] + (f".{lang}" if lang != "DEU" else "") + (f"@{version}" if version else "")
    out = CACHE / f"{name}.xml"
    if out.exists() and not force:
        return out, "cached"
    urls = xml_urls(act, version, lang)
    if not urls:
        raise RuntimeError(f"{act['abbrev']}: Fedlex lists no XML for {version or act['version']}")
    with urllib.request.urlopen(sorted(urls)[-1], timeout=900) as r:
        data = r.read()
    if not data.lstrip().startswith(b"<?xml"):
        raise RuntimeError(f"{act['abbrev']}: not XML")
    out.write_bytes(data)
    return out, f"{len(data)} bytes"


def main(argv):
    force = "--force" in argv
    lang = argv[argv.index("--lang") + 1] if "--lang" in argv else "DEU"
    history = int(argv[argv.index("--history") + 1]) if "--history" in argv else 0
    since = argv[argv.index("--since") + 1] if "--since" in argv else ""
    skip = {argv[i + 1] for i, a in enumerate(argv) if a in ("--lang", "--history", "--since")}
    wanted = [a for a in argv if not a.startswith("--") and a not in skip]
    CACHE.mkdir(parents=True, exist_ok=True)
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    if "--upcoming" in argv:
        up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
        # Versions Fedlex lists that the project does not use: newer ones already in force
        # (the act is out of date) and ones up to the date of upcoming.json it does not name.
        today = datetime.date.today().isoformat()
        steps = up["steps"]
        last = steps[-1]["date"]
        named = {}     # act → the versions the steps name
        for st in steps:
            for ab, v in st["versions"].items():
                named.setdefault(ab, set()).add(v)
        stale = []
        for act in acts + [n for st in steps for n in st["new"]]:
            vs = versions(act)
            now = [v for v in vs if act["version"] < v <= today]
            if now and act in acts:
                stale.append(f"{act['abbrev']}: version {now[-1]} is in force, the project uses {act['version']}")
            for v in (v for v in vs if today < v <= last):
                if v not in named.get(act["abbrev"], set()) and not any(
                        n["abbrev"] == act["abbrev"] and n["version"] == v for st in steps for n in st["new"]):
                    stale.append(f"{act['abbrev']}: Fedlex lists {v}, tools/upcoming.json does not")
        for x in stale:
            print("fetch:", x, file=sys.stderr)
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import consolidate
        to_build = set()
        for st in steps:
            todo = [(a, st["versions"][a["abbrev"]]) for a in acts if a["abbrev"] in st["versions"]]
            todo += [(a, a["version"]) for a in st["new"]]
            built = st.get("built", {})
            for act, v in todo:
                if act["abbrev"] in built:
                    # Built until Fedlex publishes it: ask again each time.
                    if xml_urls(act, v):
                        print(f"fetch: {act['abbrev']} {v}: Fedlex now publishes this version; add its build to "
                              f"data/builder-tests.json (tools/builder_test.py compares the two), then remove it "
                              f"from `built` in tools/upcoming.json and fetch it (--force)", file=sys.stderr)
                        stale.append(act["abbrev"])
                    to_build.add((act["abbrev"], v))
                    continue
                for lang in ("DEU", "FRA", "ITA"):
                    path, msg = fetch(act, force, version=v, lang=lang)
                    print(f"{act['abbrev']:10} {v} {lang} {msg}", flush=True)
        if to_build:
            consolidate.main(to_build)
        sys.exit(1 if stale else 0)
    for act in acts:
        if wanted and act["abbrev"] not in wanted:
            continue
        if history or since:
            older = [v for v in versions(act) if v < act["version"]]
            if since:
                # From the version in force on that day: the last one starting on or before it.
                first = max([v for v in older if v <= since] or [""])
                older = [v for v in older if v >= first]
            else:
                older = older[-history:]
            for v in older:
                try:
                    path, msg = fetch(act, force, version=v)
                except Exception as e:   # some old versions have no XML, only PDF
                    msg = f"skipped ({e})"
                print(f"{act['abbrev']:10} {v} {msg}", flush=True)
            continue
        path, msg = fetch(act, force, lang=lang)
        print(f"{act['abbrev']:10} {lang} {msg}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
