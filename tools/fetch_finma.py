#!/usr/bin/env python3
"""Fetch FINMA's circulars in force (German PDFs) into .cache/finma/.

The list comes from the document search behind https://www.finma.ch/de/dokumente/
(document type «Rundschreiben»), queried as that page queries it. Annexes, drafts and
consultation papers in the same list are skipped. The PDFs stay in the untracked cache:
tools/circulars.py --extract keeps only their numbers, titles, dates, legal bases and
citations.

Usage: python3 -I tools/fetch_finma.py [--force]
"""
import json, pathlib, re, sys, time, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "finma"
SITE = "https://www.finma.ch"
SEARCH = SITE + "/de/api/search/getresult"
# The data source of the documents page and the value of «Rundschreiben» in its
# «Dokumentenart» filter (both from the page's HTML).
SOURCE = "{E02680B6-2600-4C66-BD5B-57BF955A97A8}"
RUNDSCHREIBEN = "{8731FDCF-A8B5-4D01-B7A6-450AE9C3C452}"
UA = {"User-Agent": "swisslaw-lean (research; fetches public documents)"}
TITLE = re.compile(r'(\d{4})/(\d{2}) FINMA-Rundschreiben "([^"]+)" \((\d+\.\d+\.\d{4})\)')


def page(skip):
    data = urllib.parse.urlencode({"ds": SOURCE, "Order": "4", "Dokumentenart": RUNDSCHREIBEN}).encode()
    req = urllib.request.Request(f"{SEARCH}?Skip={skip}", data=data, method="POST",
                                 headers={**UA, "X-Requested-With": "XMLHttpRequest",
                                          "Referer": SITE + "/de/dokumente/"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.load(r)


def main():
    force = "--force" in sys.argv
    CACHE.mkdir(parents=True, exist_ok=True)
    first = page(0)
    items, skip = list(first["Items"]), first["ResultsPerPage"]
    while skip < first["Count"]:
        time.sleep(1)
        items += page(skip)["Items"]
        skip += first["ResultsPerPage"]
    out = []
    for i in {i["Link"]: i for i in items}.values():
        m = TITLE.match(" ".join(i["Title"].split()))
        if not m:
            continue
        y, n, title, issued = m.groups()
        pdf = CACHE / f"rs-{y}-{n}.pdf"
        if force or not pdf.exists():
            req = urllib.request.Request(SITE + i["Link"], headers=UA)
            with urllib.request.urlopen(req, timeout=120) as r:
                pdf.write_bytes(r.read())
            time.sleep(1)
        out.append({"id": f"{y}/{n}", "title": title, "issued": issued, "updated": i["Date"],
                    "url": SITE + i["Link"].split("?")[0], "pdf": str(pdf.relative_to(ROOT))})
    out.sort(key=lambda c: c["id"])
    (CACHE / "index.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    print(f"finma: {len(out)} circulars of {first['Count']} documents listed")


if __name__ == "__main__":
    main()
