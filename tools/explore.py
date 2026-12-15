#!/usr/bin/env python3
"""Data for the findings explorer (docs/findings.html).

  python3 -I tools/explore.py

For every finding in docs/data/findings.json this adds what a reader needs to
check it without leaving the page:

* the article from sources/ (the text pushed with the project), each line
  marked when it lies inside the cited subdivision;
* the official Fedlex page of the article;
* for a proved finding, the Lean declaration as written (docstring and
  statement, not the proof) and its file and line;
* for a curated finding, its second reading (data/verify/<id>.json);
* for a mechanical finding, the detector that raised it;
* a severity for triage (ROADMAP 129), from the rules in `SEVERITY`, with the
  rule that decided it. The page lists findings by severity.

Writes docs/data/explore.json. Fails if a cited article or theorem cannot be
found, so the page never shows a finding without its evidence.
"""
import csv, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from generate import SUFFIXES  # noqa: E402
import generate as g  # noqa: E402

REPO = "https://github.com/jyrkialakuijala/swisslaw-lean/blob/main/"

SUFFIX = r"(?:" + "|".join(SUFFIXES) + r")?"
ART = re.compile(r"^Art\. (\d+[a-z]?" + SUFFIX + r")(?:\s|$)")
PARA = re.compile(r"^(\d+[a-z]?" + SUFFIX + r") ")
LETTER = re.compile(r"^([a-z]" + SUFFIX + r")\. ")
NUMBER = re.compile(r"^(\d+[a-z]?" + SUFFIX + r")\. ")

DETECTORS = {
    "term": "Outdated term: the wording matches a list of names of bodies and legal terms that were "
            "replaced (tools/findings.py, OUTDATED_TERMS).",
    "deadline": "Spent deadline: a date in a transitional provision lies before the version date of the act "
                "(tools/findings.py, DEADLINE).",
    "earlier-act": "Earlier act: the citation names an act by a date that is not the date of the act in force "
                   "under that name, so it cites a predecessor (tools/enrich.py, Names.dated_other).",
    "numbering": "Numbering gap: the designations of paragraphs or letters skip one "
                 "(tools/findings.py, numbering check).",
    "structure": "Language versions differ: the German, French and Italian texts of the article do not have "
                 "the same subdivisions (tools/compare.py).",
    "doubled": "Doubled word: the same word stands twice in a row, where the language does not repeat it "
               "(tools/textchecks.py).",
    "citation": "Citations differ across languages: the German version cites one article and the other "
                "version another, in the same subdivision (tools/textchecks.py).",
    "bound": "Bounds differ across languages: the same amount is a maximum in one version and a minimum in "
             "the other («höchstens» against «almeno») (tools/textchecks.py).",
    "hyphen": "Hyphen left from a line break: a German word keeps a hyphen before a lowercase tail, and the "
              "joined word is written elsewhere in the texts; the official PDF tells whether the print has it "
              "(tools/textchecks.py).",
    "split": "Split participle: a space divides a participle («fällig werden den Beträge»); the official PDF "
             "tells whether the print has it (tools/textchecks.py).",
    "abbreviation": "Abbreviation before its introduction: the act writes an abbreviation («BankV») in a "
                    "provision before the one that introduces it with the long form («Bankenverordnung vom "
                    "30. April 2014 (BankV)»), mostly because the earlier provision was inserted later "
                    "(tools/textchecks.py).",
    "adopted": "Reading adopted: a module that formalizes the provision says that its wording admits more than "
               "one reading and which one it takes, in a doc comment «Reading adopted [provision]» "
               "(tools/readings.py).",
    "quantity": "Amounts differ across languages: a percentage or a sum in francs in one version is another "
                "in the other version, in the same subdivision (tools/textchecks.py).",
}


# Severity for triage: the first rule that matches decides. Each says why, in the words
# shown on the page. «high»: the finding can change a legal result. «medium»: the text
# misleads but a careful reader gets the result right. «low»: editorial.
SEVERITY = [
    (lambda f, k: f["family"] == "logic", "high",
     "the rules as written leave a case open, contradict each other or give an odd result"),
    (lambda f, k: f["family"] == "reference" and f["basis"] != "mechanical", "high",
     "a citation leads to the wrong provision or to none"),
    (lambda f, k: k in ("citation", "quantity", "bound"), "high",
     "the language versions, equally binding, differ on a number or a cited article"),
    (lambda f, k: f["family"] == "reference", "medium", "a citation is imprecise or names an earlier act"),
    (lambda f, k: k == "adopted", "medium",
     "the wording admits more than one reading; a module had to choose one"),
    (lambda f, k: f["family"] == "wording" and f["basis"] != "mechanical", "medium",
     "the wording admits a reading the rest of the act does not support"),
    (lambda f, k: f["family"] == "numbering", "medium",
     "the designations skip one or differ between the languages, so citations may miss"),
    (lambda f, k: k in ("term", "earlier-act"), "medium", "the text names a body, term or act that no longer exists"),
    (lambda f, k: k == "deadline", "low", "a transitional deadline that has passed: spent, not wrong"),
    (lambda f, k: True, "low", "editorial: spelling, a doubled word or a hyphen; the meaning is clear"),
]
LEVELS = ["high", "medium", "low"]


def severity(f):
    """(level, reason) of a finding."""
    kind = next((k for k in DETECTORS if f["id"].endswith(f"-{k}") or f"-{k}-" in f["id"]), None) \
        if f["basis"] == "mechanical" else None
    return next((lvl, why) for test, lvl, why in SEVERITY if test(f, kind))


def articles(path):
    """Article number → (heading line, body lines), from a rendered source text."""
    out, cur = {}, None
    lines = path.read_text(encoding="utf-8").splitlines()
    for line, aid in zip(lines, g.text_article_ids(lines, ART)):
        if aid is not None:
            cur = out.setdefault(aid, [line, []])
            continue
        if cur is None:
            continue
        if not line.strip():
            cur = None if cur[1] else cur
            continue
        cur[1].append(line)
    return out


def mark(lines, art, path):
    """Pair each line with whether it lies inside the subdivision `path`."""
    want = path.split("/") if path else []
    out, para, letter, z, zi = [], None, None, None, 0
    transitional = art in ("196", "197")
    for line in lines:
        # A transitional item opens with «Übergangsbestimmung…»; the rendered
        # text drops the number of the first items, so count them.
        if transitional and (m := re.match(r"(?:(\d+)\. )?(?:Übergangsbestimmung|…)", line)):
            zi = int(m.group(1)) if m.group(1) else zi + 1
            z, para, letter, num = f"Z{zi}", None, None, None
        elif (m := PARA.match(line)):
            para, letter, num = m.group(1), None, None
        elif (m := LETTER.match(line)):
            letter, num = m.group(1), None
        elif (m := NUMBER.match(line)) and (letter or para is None):  # also items directly under the article
            num = m.group(1)
        else:
            num = None if not line[:1].isdigit() else num
        here = [x for x in (z, para, letter, num) if x]
        out.append([line, bool(want) and here[:len(want)] == want])
    return out


def ingress(path):
    """The ingress of an act: from the enacting authority to «verordnet:» or «beschliesst:»."""
    lines = path.read_text(encoding="utf-8").splitlines()
    for i, x in enumerate(lines):
        if x.startswith("gestützt auf"):
            j = i
            while j < len(lines) and not re.match(r"(verordnet|beschliesst|beschliessen):", lines[j]):
                j += 1
            k = i - 1 if i and lines[i - 1].strip() else i
            return [x for x in lines[k:j + 1] if x.strip() and not x.startswith("SR ")]
    return []


def fedlex(eli, art):
    page = eli.replace("fedlex.data.admin.ch", "www.fedlex.admin.ch")
    if art is None:
        return f"{page}/de"
    m = re.match(r"(\d+)([a-z]*)", art)
    return f"{page}/de#art_{m.group(1)}{'_' + m.group(2) if m.group(2) else ''}"


def lean_index():
    """Short theorem name → list of (file, line, source of docstring and statement)."""
    idx = {}
    for f in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        lines = f.read_text(encoding="utf-8").splitlines()
        ns = []
        for i, line in enumerate(lines):
            if (m := re.match(r"namespace (\S+)", line)):
                ns.append(m.group(1))
            elif re.match(r"end \S+", line) and ns:
                ns.pop()
            m = re.match(r"(?:private |protected )?theorem (\S+)", line)
            if not m:
                continue
            j = i  # back over the docstring
            if i and lines[i - 1].rstrip().endswith("-/"):
                j = i - 1
                while j and not lines[j].lstrip().startswith("/--"):
                    j -= 1
            k = i  # forward to the end of the statement
            while k < len(lines) - 1 and ":=" not in lines[k]:
                k += 1
            stmt = "\n".join(lines[j:k + 1])
            stmt = stmt[:stmt.rfind(":=")].rstrip() + " := …" if ":=" in stmt else stmt
            full = ".".join(ns + [m.group(1)])
            idx.setdefault(full.removeprefix("SwissLaw."), []).append(
                {"file": str(f.relative_to(ROOT)), "line": i + 1, "source": stmt})
    return idx


def amendment_dates():
    """{(act, article, subdivision): the latest day an amendment set its wording}."""
    out = {}
    p = ROOT / "results" / "amendment-notes.csv"
    for r in csv.DictReader(p.open(encoding="utf-8")):
        day = r["inForce"] or (r["adopted"] if r["kind"] == "vote" else "")   # a vote takes effect when adopted (Art. 195 BV)
        if r["kind"] in ("inserted", "amended", "vote") and day:
            k = (r["act"], r["art"], r["path"])
            out[k] = max(out.get(k, ""), day)
    return out


ENTRY_INTO_FORCE = ROOT / "data" / "entry-into-force.json"


def entry_into_force(ab, _cache={}):
    """The day the act entered into force (jolux:dateEntryInForce in the Fedlex XML of the
    cache). Without the cache (CI) the days are read from data/entry-into-force.json, which
    main() writes whenever the cache is there."""
    if ab not in _cache:
        d = ROOT / ".cache" / "fedlex"
        if not d.is_dir():
            _cache.update(json.loads(ENTRY_INTO_FORCE.read_text(encoding="utf-8")))
            return _cache.get(ab)
        p = d / f"{ab}.xml"
        if not p.exists():                       # an act that enters into force later (LiqV-FINMA)
            p = min(d.glob(f"{ab}@*.xml"), default=None)
        x = p.read_text(encoding="utf-8") if p else ""
        m = re.search(r'<FRBRdate date="(\d{4}-\d{2}-\d{2})" name="jolux:dateEntryInForce"', x)
        _cache[ab] = m.group(1) if m else None
    return _cache[ab]


def save_entry_into_force(acts):
    """Record the days for CI, which has no cache; only when the cache is there."""
    if (ROOT / ".cache" / "fedlex").is_dir():
        days = {ab: entry_into_force(ab) for ab in sorted(acts)}
        ENTRY_INTO_FORCE.write_text(json.dumps(days, indent=1, ensure_ascii=False) + "\n",
                                    encoding="utf-8")


def text_since(f, notes):
    """The day the cited provision got its present wording, as far as the amendment notes tell:
    the latest amendment of the subdivision or of one containing it, else the act's entry into
    force; the day of the step for a finding only of a text ahead (tools/readings.py marks it)."""
    ahead = re.search(r"\(from (\d{4}-\d\d-\d\d)\)", f["summary"])
    if ahead:
        return ahead.group(1)
    art, _, path = f["site"].partition("/")
    parts = path.split("/") if path else []
    days = [notes.get((f["act"], art, "/".join(parts[:i]))) for i in range(len(parts) + 1)]
    days = [d for d in days + [entry_into_force(f["act"])] if d]
    return max(days) if days else None


def main():
    findings = json.loads((ROOT / "docs" / "data" / "findings.json").read_text())
    manifest = {m["abbrev"]: m for m in json.loads((ROOT / "sources" / "manifest.json").read_text())}
    # An act not yet in force (a finding about a text of sources/upcoming/): its
    # earliest upcoming version.
    for m in sorted(json.loads((ROOT / "sources" / "upcoming" / "manifest.json").read_text()),
                    key=lambda m: m["version"]):
        if m["abbrev"] not in manifest:
            manifest[m["abbrev"]] = dict(m, file="upcoming/" + m["file"])
    texts = {ab: articles(ROOT / "sources" / m["file"]) for ab, m in manifest.items()}
    lean = lean_index()
    out, missing = [], []
    notes = amendment_dates()
    for f in findings:
        r = dict(f)
        m = manifest[f["act"]]
        if f["site"] == "Ingress":
            # The citation is in the ingress: «gestützt auf …».
            lines = ingress(ROOT / "sources" / m["file"])
            if not lines:
                missing.append(f"{f['id']}: no ingress in {m['file']}")
                continue
            r["article"] = {"heading": "Ingress", "lines": [[x, x.startswith("gestützt auf")] for x in lines],
                            "fedlex": fedlex(m["eli"], None), "version": m["version"], "sr": m["sr"]}
        elif f["site"].startswith("Anhang"):
            # In an annex: the lines around the words the finding quotes.
            # The first quotation found in the source; else, for a reading adopted, the annex's heading.
            quotes = [q for q in re.findall(r"«([^»]+)»", f["summary"]) if len(q) > 3]
            lines = (ROOT / "sources" / m["file"]).read_text(encoding="utf-8").splitlines()
            hit = next((i for q in quotes for i, x in enumerate(lines) if q in x), None)
            if hit is None and "-adopted-" in f["id"]:
                hit = next((i for i, x in enumerate(lines) if re.match(re.escape(f["site"]) + r"\b", x)),
                           next((i for i, x in enumerate(lines) if re.search(re.escape(f["site"]) + r"\b", x)), None))
            if hit is None:
                missing.append(f"{f['id']}: «{quotes[0] if quotes else ''}» not in {m['file']}")
                continue
            r["article"] = {"heading": f["site"], "lines": [[x, k == hit] for k, x in
                                                            enumerate(lines[max(0, hit - 3):hit + 4], max(0, hit - 3))],
                            "fedlex": fedlex(m["eli"], None), "version": m["version"], "sr": m["sr"]}
        else:
            site, basis = f["site"].removesuffix(":basis"), f["site"].endswith(":basis")
            art, _, path = site.partition("/")
            a = texts[f["act"]].get(art)
            if a is None:
                missing.append(f"{f['id']}: no Art. {art} in {m['file']}")
                continue
            # The basis line «(Art. 26 Abs. 3 Bst. b KAG)» under the heading.
            lines = [[x, x.startswith("(") and i == 0] for i, x in enumerate(a[1])] if basis else mark(a[1], art, path)
            r["article"] = {"heading": a[0], "lines": lines, "fedlex": fedlex(m["eli"], art),
                            "version": m["version"], "sr": m["sr"]}
        if (t := f.get("theorem")):
            hits = lean.get(t, [])
            if len(hits) != 1:
                missing.append(f"{f['id']}: theorem {t} found {len(hits)} times")
                continue
            h = hits[0]
            r["lean"] = {**h, "url": f"{REPO}{h['file']}#L{h['line']}"}
        v = ROOT / "data" / "verify" / f"{f['id']}.json"
        if v.exists():
            r["verify"] = {k: x for k, x in json.loads(v.read_text()).items() if k != "id"}
        if f["basis"] == "mechanical":
            kind = next((k for k in DETECTORS if f["id"].endswith(f"-{k}") or f"-{k}-" in f["id"]), None)
            if kind is None:
                missing.append(f"{f['id']}: no detector known")
                continue
            r["detector"] = DETECTORS[kind]
        r["severity"], r["severityWhy"] = severity(f)
        r["textSince"] = text_since(f, notes)
        out.append(r)
    if missing:
        raise SystemExit("explore.py:\n  " + "\n  ".join(missing))
    unmarked = [r["id"] for r in out if ("/" in r["site"] or ":" in r["site"] or r["site"] == "Ingress")
                and not any(x[1] for x in r["article"]["lines"])]
    if unmarked:
        raise SystemExit(f"explore.py: cited subdivision not found in the text: {unmarked}")
    # Open before closed (tools/closed.py), most severe first; within that, the order of the record.
    out.sort(key=lambda r: (r.get("status") == "closed", LEVELS.index(r["severity"])))
    save_entry_into_force({f["act"] for f in findings})
    (ROOT / "docs" / "data" / "explore.json").write_text(
        json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"explore.json: {len(out)} findings; severity "
          + ", ".join(f"{lv} {sum(r['severity'] == lv for r in out)}" for lv in LEVELS))


if __name__ == "__main__":
    main()
