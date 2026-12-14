#!/usr/bin/env python3
"""Circulars 2013/7, 2015/2 and 2019/1: each margin number and the provision that replaces it.

  python3 -I tools/concordance.py

On 1 January 2027 the RVV-FINMA replaces FINMA circulars 2013/7 and 2019/1, and the
LiqV-FINMA circular 2015/2. FINMA's explanatory reports give, for each article of the
ordinance, the margin numbers (Rz) of the circulars it takes over. data/concordance.json
records those tables. This reads the margin numbers of each circular (.cache/finma, by
tools/fetch_finma.py; from the table of contents where the PDF's text layer has none),
expands the ranges of the tables over them and reports, for every margin number:

  mapped       the articles of the ordinance that take it over
  repealed     repealed in the circular already («Aufgehoben»)
  not carried  in no row of the table

A range end that is not a margin number of the circular is an error (a slip in the
transcription), unless recorded under `absent`: margin numbers the report itself names that the
circular does not have, checked to stay absent. Writes results/concordance.csv, docs/data/concordance.json and
SwissLaw/Gen/Concordance.lean, whose theorem checks that every article the tables name
is in the ordinance of 1 January 2027.

`margins(circular)` gives each margin number's provisions (used by tools/check_document.py).

The ordinances must not lean on what they replace (ROADMAP 128). `cited_circulars()`
reads every text in .cache/fedlex (in force, from 2027 and earlier versions, in German,
French and Italian) for a citation of a circular by its number («Rundschreiben 2015/2»,
«FINMA-RS 15/2», circulaire or circolare FINMA) or by margin number («Rz 12»). None
cites one; a citation of a replaced circular in a text from 2027 would be an error.
The converse, the citations of the circulars that stay, read against the texts of 2027,
is in tools/upcoming.py.

Margin numbers the tables do not carry (ROADMAP 132). For each, `closest()` finds the
provision of 2027 (the replacing ordinance and the Federal Council's ordinance it implements,
annexes included) that contains the largest share of its content words:

  carried       at least 60 % of at least eight words: taken over, though the table omits it
  partly        40 to 60 %
  dropped       less: no provision of 2027 says the same
  short         fewer than eight content words (a list introduction, «Aufgehoben»)
  noText        the circular's text layer has no text for it

Only the margin number, the provision and the share are recorded, never the circular's text.
"""
import csv, json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import steps  # noqa: E402

ROOT = g.ROOT
DATA = ROOT / "data" / "concordance.json"
FINMA = ROOT / ".cache" / "finma"
DOCS = ROOT / "docs" / "data" / "concordance.json"
ERRORS, ABSENT = [], []
TOC = re.compile(r"\s{2}Rz\s+(\d+(?:\.\d+)?)(?:\s*[-–]\s*(\d+(?:\.\d+)?))?\s*$")


def rz_key(s):
    a, _, b = s.partition(".")
    return (int(a), int(b or 0))


def margin_numbers(cid):
    """[(rz, repealed)] of the circular, in order."""
    import circulars as c   # needs pdftotext; imported only here
    path = FINMA / f"rs-{cid.replace('/', '-')}.pdf"
    body = c.body(path)
    if body and body[0][0].startswith("Rz "):
        return [(loc[3:], text.lower().startswith("aufgehoben")) for loc, text in body]
    # No margin numbers in the text layer: those of the table of contents, 1 to the last.
    last, seen = 0, False
    for page in c.pdf_text(path, "-layout").split("\f"):
        hits = [m for m in map(TOC.search, page.splitlines()) if m and m.start() > 0
                and page.splitlines()]
        if seen and not hits:
            break                   # the pages of the table of contents are over
        seen = seen or bool(hits)
        for m in hits:
            last = max(last, int(float(m.group(2) or m.group(1))))
    return [(str(k), False) for k in range(1, last + 1)]


def expand(spec, rzs, where):
    """The margin numbers of «2–5, 7, 115–118.1» among rzs."""
    out = []
    keys = {r: rz_key(r) for r in rzs}
    for part in spec.split(","):
        part = part.strip()
        lo, _, hi = part.replace("-", "–").partition("–")
        lo, hi = lo.strip(), (hi.strip() or lo.strip())
        missing = [end for end in dict.fromkeys((lo, hi)) if end not in keys]
        if missing:
            ERRORS.append(f"{where}: Rz {', '.join(missing)} is not a margin number of the circular")
            continue
        out += [r for r in rzs if rz_key(lo) <= keys[r] <= rz_key(hi)]
    return out


def build():
    data = json.loads(DATA.read_text())
    circ = {}
    for o in data["ordinances"]:
        for cid in o["circulars"]:
            circ[cid] = {"by": o["act"], "rz": margin_numbers(cid), "map": {}}
    targets = {}
    for o in data["ordinances"]:
        for row in o["rows"]:
            if row["rz"]:
                targets.setdefault(o["act"], set()).add(row["art"])
            for cid, xs in row.get("absent", {}).items():
                rzs = {r for r, _ in circ[cid]["rz"]}
                for x in xs:
                    if x in rzs:
                        ERRORS.append(f"{o['act']} Art. {row['art']}: Rz {x} of FINMA-RS {cid} recorded as absent "
                                      "is a margin number of the circular")
                    ABSENT.append({"act": o["act"], "art": row["art"], "circular": cid, "rz": x})
            for cid, spec in row["rz"].items():
                rzs = [r for r, _ in circ[cid]["rz"]]
                for r in expand(spec, rzs, f"{o['act']} Art. {row['art']}, FINMA-RS {cid}"):
                    circ[cid]["map"].setdefault(r, []).append(f"Art. {row['art']} {o['act']}")
    return data, circ, targets


_CACHE = None


CITE = re.compile(r"(?:Rundschreiben(?: der FINMA)?|FINMA-RS|EBK-RS|[Cc]irculaire(?:-FINMA| FINMA| de la FINMA)?|"
                  r"[Cc]ircolare(?: FINMA| della FINMA)?)\s+(?:Nr\.\s*)?(\d{2,4})/(\d{1,2})\b|\bRz\.?\s+\d+|\bRandziffer")


def cited_circulars():
    """[(file, circular id or None, words)] of every citation of a circular in the cached texts."""
    out = []
    for f in sorted(g.CACHE.glob("*.xml")):
        text = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", f.read_text(encoding="utf-8")))
        for m in CITE.finditer(text):
            cid = None
            if m.group(1):
                year = m.group(1) if len(m.group(1)) == 4 else "20" + m.group(1)
                cid = f"{year}/{int(m.group(2)):02d}"
            out.append((f.name, cid, m.group(0)))
    return out


STOP = set("der die das des dem den ein eine einer eines einem einen und oder von mit für auf bei nach über als "
           "im in zu zur zum nicht sind ist wird werden kann muss gilt sowie diese dieser dieses sie es auch durch "
           "an aus wenn so dass bzw".split())
# The ordinances of 2027 a circular's content may have moved to.
TARGETS = {"LiqV-FINMA": ["LiqV-FINMA", "LiqV"], "RVV-FINMA": ["RVV-FINMA", "ERV"]}


def words(t):
    return {w.lower() for w in re.findall(r"[A-Za-zÄÖÜäöüß]{4,}", t) if w.lower() not in STOP}


def closest(by, rzs, cid):
    """{rz: (class, act, site, share)} for the margin numbers `rzs` of circular `cid`."""
    import circulars as c
    import annex_refs
    texts = dict(c.body(FINMA / f"rs-{cid.replace('/', '-')}.pdf"))
    sites = []
    for ab in TARGETS[by]:
        _, p = steps.at(ab, steps.first(by)[0])      # the text beside the ordinance when it enters into force
        for a in g.parse_act(p):
            if a.status == "inForce":
                sites += [(ab, a.id + ("/" + path if path else ""), words(w)) for path, w, _ in a.texts]
        # An annex is long enough to contain most words of anything: compare windows of 80 words.
        for k, t in annex_refs.annex_texts(p):
            ws = t.split()
            sites += [(ab, k, words(" ".join(ws[i:i + 80]))) for i in range(0, max(1, len(ws) - 40), 40)]
    out = {}
    for rz in rzs:
        ws = words(texts.get("Rz " + rz, ""))
        if not ws:
            out[rz] = ("noText", "", "", 0.0)
            continue
        share, ab, site = max((len(ws & x[2]) / len(ws), x[0], x[1]) for x in sites)
        kind = ("short" if len(ws) < 8 else "carried" if share >= 0.6 else "partly" if share >= 0.4 else "dropped")
        out[rz] = (kind, ab, site, round(share, 2))
    return out


def margins(cid):
    """{rz: [provisions]} of circular cid in order (docs/data/concordance.json), or None if
    no concordance is recorded for it."""
    global _CACHE
    if _CACHE is None:
        try:
            _CACHE = {c["id"]: {r["rz"]: r["provisions"] for r in c["margins"]}
                      for c in json.loads(DOCS.read_text())["circulars"]}
        except FileNotFoundError:
            _CACHE = {}
    return _CACHE.get(cid)


def main():
    data, circ, targets = build()
    if ERRORS:
        sys.exit("concordance: " + "\n  ".join(ERRORS))
    rows, out = [], []
    for cid, c in sorted(circ.items()):
        margins = []
        for r, rep in c["rz"]:
            prov = c["map"].get(r, [])
            status = "mapped" if prov else ("repealed" if rep else "notCarried")
            margins.append({"rz": r, "status": status, "provisions": prov})
            rows.append({"circular": cid, "rz": r, "status": status, "provisions": "; ".join(prov), "by": c["by"]})
        near = closest(c["by"], [m["rz"] for m in margins if m["status"] == "notCarried"], cid)
        for m, row in zip(margins, rows[-len(margins):]):
            if m["rz"] in near:
                kind, ab, site, share = near[m["rz"]]
                m["closest"] = {"class": kind, "act": ab, "site": site, "share": share}
                row.update({"closest": kind, "closestProvision": f"{ab} {site}".strip(), "share": share})
        n = {s: sum(1 for m in margins if m["status"] == s) for s in ("mapped", "repealed", "notCarried")}
        out.append({"id": cid, "by": c["by"], "margins": margins, "counts": n,
                    "notCarried": [m["rz"] for m in margins if m["status"] == "notCarried"]})
        print(f"concordance: FINMA-RS {cid} → {c['by']}: {len(margins)} margin numbers, {n['mapped']} mapped, "
              f"{n['repealed']} repealed, {n['notCarried']} not carried: "
              + ", ".join(m["rz"] for m in margins if m["status"] == "notCarried"))
        kinds = {}
        for m in margins:
            if "closest" in m:
                kinds[m["closest"]["class"]] = kinds.get(m["closest"]["class"], 0) + 1
        print(f"concordance: FINMA-RS {cid}, not carried by the table: {kinds}; carried all the same: "
              + ", ".join(f"Rz {m['rz']} → {m['closest']['act']} {m['closest']['site']}" for m in margins
                          if m.get("closest", {}).get("class") == "carried"))
    replaced = {x for o in data["ordinances"] for x in o["circulars"]}
    cites = cited_circulars()
    # The texts from the replacement on: the versions of the ordinances' step and later; once
    # the ordinances are in force, the texts in force and every version ahead.
    entry = min((s["date"] for s in (steps.first(o["act"])[0] for o in data["ordinances"]) if s), default="")
    ahead = min((s["date"] for s in steps.load()), default="9999")

    def from_then(name):
        version = name.removesuffix(".xml").partition("@")[2]
        return version >= (entry or ahead) if version else not entry
    bad = [c for c in cites if from_then(c[0]) and (c[1] in replaced or c[1] is None)]
    print(f"concordance: {len(list(g.CACHE.glob('*.xml')))} texts read for citations of circulars: {len(cites)} found")
    if bad:
        sys.exit("concordance: texts from the replacement on cite replaced circulars: " + "; ".join(f"{a} «{c}»" for a, _, c in bad))
    for a in ABSENT:
        print(f"concordance: the table assigns Rz {a['rz']} of FINMA-RS {a['circular']} to {a['act']} Art. {a['art']}; "
              "the circular has no such margin number")
    with open(ROOT / "results" / "concordance.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["circular", "rz", "status", "provisions", "by", "closest", "closestProvision", "share"])
        w.writeheader()
        w.writerows(rows)
    DOCS.write_text(json.dumps({"sources": [{k: o[k] for k in ("act", "circulars", "source", "sourceTitle", "sha256")}
                                            for o in data["ordinances"]], "circulars": out, "absent": ABSENT},
                               ensure_ascii=False, indent=1) + "\n")
    # Lean: every article the tables name is in the ordinance of 2027.
    L = ["-- Generated by tools/concordance.py. Do not edit by hand.", *sorted({f"import {steps.module(a, steps.first(a)[0])}" for a in targets}), "",
         "/-!", "# The concordance of circulars 2013/7, 2015/2 and 2019/1", "",
         "FINMA's explanatory reports assign the margin numbers of the circulars to the articles",
         "of the RVV-FINMA and the LiqV-FINMA (data/concordance.json). Every article they name is",
         "in the ordinance of 1 January 2027.", "-/", "", "namespace SwissLaw.Gen.Concordance", ""]
    for act, arts in sorted(targets.items()):
        ident = g.lean_ident(act)
        lst = ", ".join(f'("{a}", "")' for a in sorted(arts, key=lambda x: (len(x), x)))
        L += [f"theorem {ident}_targets :", f"    {steps.module(act, steps.first(act)[0])}.act.allInForce", f"      [{lst}] = true := by",
              "  decide +kernel", ""]
    L += ["end SwissLaw.Gen.Concordance", ""]
    (ROOT / "SwissLaw" / "Gen" / "Concordance.lean").write_text("\n".join(L), encoding="utf-8")


if __name__ == "__main__":
    main()
