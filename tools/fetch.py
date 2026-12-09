#!/usr/bin/env python3
"""Download the official Akoma Ntoso XML of every act in tools/acts.json.

Files go to .cache/fedlex/<abbrev>.xml (not committed). Existing files are kept
unless --force is given. Usage: python3 -I tools/fetch.py [--force] [ABBREV ...]
"""
import json, pathlib, sys, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex"
SPARQL = "https://fedlex.data.admin.ch/sparqlendpoint"
QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <https://fedlex.data.admin.ch/eli/cc/{eli}/{d}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/DEU> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(STRENDS(STR(?url), ".xml")) }}"""


def xml_urls(act):
    """The XML file addresses Fedlex lists for this version, in German."""
    q = QUERY.format(eli=act["eli"], d=act["version"].replace("-", ""))
    url = SPARQL + "?" + urllib.parse.urlencode({"query": q})
    req = urllib.request.Request(url, headers={"Accept": "text/csv"})
    with urllib.request.urlopen(req, timeout=300) as r:
        lines = r.read().decode().splitlines()[1:]
    return [l.strip('"') for l in lines if l.strip()]


def fetch(act, force=False):
    out = CACHE / f"{act['abbrev']}.xml"
    if out.exists() and not force:
        return out, "cached"
    urls = xml_urls(act)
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
    wanted = [a for a in argv if not a.startswith("--")]
    CACHE.mkdir(parents=True, exist_ok=True)
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    for act in acts:
        if wanted and act["abbrev"] not in wanted:
            continue
        path, msg = fetch(act, force)
        print(f"{act['abbrev']:10} {msg}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
