#!/usr/bin/env python3
"""Download the official Akoma Ntoso XML of every act in tools/acts.json.

Files go to .cache/fedlex/<abbrev>.xml (not committed). Existing files are kept
unless --force is given.

  python3 -I tools/fetch.py [--force] [ABBREV ...]
  python3 -I tools/fetch.py --lang FRA|ITA [ABBREV ...]     → <abbrev>.FRA.xml
  python3 -I tools/fetch.py --history N [ABBREV ...]        → the N previous versions,
                                                              <abbrev>@<date>.xml
"""
import json, pathlib, sys, urllib.parse, urllib.request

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
        raise RuntimeError(f"{act['abbrev']}: Fedlex lists no XML for {act['version']}")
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
    skip = {argv[i + 1] for i, a in enumerate(argv) if a in ("--lang", "--history")}
    wanted = [a for a in argv if not a.startswith("--") and a not in skip]
    CACHE.mkdir(parents=True, exist_ok=True)
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    for act in acts:
        if wanted and act["abbrev"] not in wanted:
            continue
        if history:
            older = [v for v in versions(act) if v < act["version"]][-history:]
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
