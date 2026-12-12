#!/usr/bin/env python3
"""Citations of the Basel standards, resolved against a registry of their sections.

  python3 -I tools/basel_refs.py --fetch   download the Basel Framework (one PDF from bis.org)
                                           and rebuild data/basel-registry.json
  python3 -I tools/basel_refs.py           check the citations

The ordinances cite the Basel Committee's standards by section: «Ziffern 30.21, 30.26
und 30.30 des Basler Mindeststandards zur Kapitaldefinition (CAP)», «Ziffer 53 CRE»,
«Ziffer 30.28 LEX». The registry lists, per standard (CAP, CRE, LEX, …), its chapters and
how many paragraphs each has, read from the table of contents and the paragraph numbers
of the consolidated Basel Framework PDF; within every chapter they run from 1 without a
gap, which the tool checks.

Each citation in the articles and annexes of the acts in force and of the law ahead
(tools/upcoming.json) is checked: a paragraph «30.28» must be in its chapter, a chapter
«53» in its standard. The acts cite the standards «in der Fassung nach Anhang 1 ERV»; the
registry is the framework as published on the day it was fetched, and a section
renumbered since would show as a fault to look into. Writes SwissLaw/Gen/BaselRefs.lean
(the kernel checks exactly which citations fail) and results/basel-refs.csv.
"""
import csv, datetime, hashlib, json, pathlib, re, subprocess, sys, urllib.request
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT
A = g.A
DATA = ROOT / "data" / "basel-registry.json"
PDF_URL = "https://www.bis.org/committees/bcbs/basel-framework/basel-framework.pdf"
CACHE = ROOT / ".cache" / "bis" / "basel-framework.pdf"
OUT = ROOT / "SwissLaw" / "Gen" / "BaselRefs.lean"
STD = r"(CAP|CRE|LEX|LEV|MAR|SCO|LCR|NSF|DIS|SRP|RBC|OPE|MGN|BCP)"
SEC = r"\d{2,3}(?:\.\d{1,3})?"
# «Ziffern 30.21, 30.26 und 30.30 des Basler Mindeststandards zur Kapitaldefinition (CAP)»,
# «Ziffer 53 CRE», «Ziffern 10–12, 30–33, 90 und 99 MAR», «nach der Ziffer 30.28 LEX».
CITE = re.compile(r"(?<![\wÄÖÜäöü])(?:Ziffern?|Ziff\.|Kapitel)\s+(" + SEC + r"(?:\s*(?:,|und|sowie|oder|bis|–|-)\s*"
                  + SEC + r")*)(?:\s+Absatz\s+\d+)?\s+(?:des\s+Basler\s+Mindeststandards?\b[^()]{0,160}?\(" + STD + r"\)|" + STD + r"\b)")
GLUED = re.compile(r"(?<![\w])" + STD + r"\s?(\d{2,3}\.\d{1,3})\b")


def fetch():
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(PDF_URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=600) as r:
        CACHE.write_bytes(r.read())
    text = subprocess.run(["pdftotext", "-layout", str(CACHE), "-"], capture_output=True, text=True, check=True).stdout
    pages = text.split("\f")
    toc, std, titles = [], None, {}
    for pg in pages[1:15]:
        for ln in pg.splitlines():
            m = re.match(r"^([A-Z]{3}) (.+?) \.{3,}\s*(\d+)\s*$", ln)
            if m:
                std = m.group(1)
                titles[std] = m.group(2).strip()
                continue
            m = re.match(r"^\s+(\d{2,3}) (.+?) \.{3,}\s*(\d+)\s*$", ln)
            if m and std:
                toc.append((std, m.group(1), m.group(2).strip(), int(m.group(3))))
    reg = {}
    for k, (s, c, title, p) in enumerate(toc):
        end = toc[k + 1][3] if k + 1 < len(toc) else len(pages) + 1
        nums = sorted({int(m.group(2)) for pg in pages[p - 1:end - 1] for ln in pg.splitlines()
                       if (m := re.match(r"^\s{0,4}(\d{2,3})\.(\d{1,3})\s*$", ln)) and m.group(1) == c})
        if nums and nums != list(range(1, nums[-1] + 1)):
            raise SystemExit(f"basel_refs: {s}{c}: paragraphs not contiguous: missing "
                             f"{sorted(set(range(1, nums[-1] + 1)) - set(nums))[:10]}")
        reg.setdefault(s, {"title": titles[s], "chapters": {}})["chapters"][c] = {"title": title,
                                                                                  "paragraphs": nums[-1] if nums else 0}
    DATA.write_text(json.dumps({"source": PDF_URL, "retrieved": datetime.date.today().isoformat(),
                                "sha256": hashlib.sha256(CACHE.read_bytes()).hexdigest(), "standards": reg},
                               ensure_ascii=False, indent=1) + "\n")
    print(f"basel_refs: registry of {len(reg)} standards, {len(toc)} chapters, "
          f"{sum(c['paragraphs'] for s in reg.values() for c in s['chapters'].values())} paragraphs")


def units(path):
    """(site, words) of the articles and annexes of an act."""
    for a in g.parse_act(path):
        for p, words, _ in a.texts:
            yield a.id + ("/" + p if p else ""), words
    root = ET.parse(path).getroot()
    for doc in root.iter(A + "doc"):
        head = doc.find(f"{A}preface/{A}container[@name='headerOfAnnex']")
        main = doc.find(A + "mainBody")
        if head is None or main is None:
            continue
        m = g.ANNEX_NUM.match(g.norm_space("".join(g.text_without_notes(head))))
        if m:
            yield "Anhang" + (f" {m.group(1)}" if m.group(1) else ""), g.norm_space(" ".join("".join(g.text_without_notes(e)) for e in main.iter()
                                                                                       if e.tag in (A + "p", A + "num", A + "heading")))


def sections(listed):
    """«30.21, 30.26 und 30.30» → each; «10–12» → its ends."""
    return re.findall(SEC, listed)


def check(reg, std, sec):
    s = reg.get(std)
    if s is None:
        return "noStandard"
    c, _, para = sec.partition(".")
    ch = s["chapters"].get(c)
    if ch is None:
        return "noChapter"
    if para and not 1 <= int(para) <= ch["paragraphs"]:
        return "noParagraph"
    return "ok"


def main():
    if "--fetch" in sys.argv:
        fetch()
    reg = json.loads(DATA.read_text())["standards"]
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    texts = [(a["abbrev"], "", g.CACHE / f"{a['abbrev']}.xml") for a in acts]
    for s in up["steps"]:
        texts += [(ab, s["date"], g.CACHE / f"{ab}@{v}.xml") for ab, v in s["versions"].items()]
        texts += [(n["abbrev"], s["date"], g.CACHE / f"{n['abbrev']}@{n['version']}.xml") for n in s["new"]]
    rows, seen = [], set()
    for ab, date, path in texts:
        for site, words in units(path):
            found = []
            for m in CITE.finditer(words):
                std = m.group(2) or m.group(3)
                found += [(m.group(0), std, x) for x in sections(m.group(1))]
            for m in GLUED.finditer(words):
                found.append((m.group(0), m.group(1), m.group(2)))
            for text, std, sec in found:
                key = (ab, site, std, sec)
                if key in seen:       # the same citation in a later version: once, from its first
                    continue
                seen.add(key)
                rows.append({"act": ab, "version": date or "inForce", "site": site, "text": g.norm_space(text)[:160],
                             "standard": std, "section": sec, "status": check(reg, std, sec)})
    with open(ROOT / "results" / "basel-refs.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "version", "site", "text", "standard", "section", "status"])
        w.writeheader()
        w.writerows(rows)
    # Lean: the registry of the chapters cited, and the citations.
    cited = sorted({(r["standard"], r["section"].partition(".")[0]) for r in rows})
    L = ["-- Generated by tools/basel_refs.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "/-!", "# Citations of the Basel standards", "",
         "The chapters of the Basel Framework the acts cite, with their number of paragraphs",
         f"(data/basel-registry.json, from {json.loads(DATA.read_text())['source']}), and every",
         "citation of a section in the articles and annexes of the acts in force and of the law ahead.",
         "-/", "", "namespace SwissLaw.Gen.BaselRefs", "",
         "/-- (standard, chapter, paragraphs) of the chapters cited. -/",
         "def chapters : List (String × String × Nat) := ["]
    present = [(s, c) for s, c in cited if s in reg and c in reg[s]["chapters"]]
    for k, (s, c) in enumerate(present):
        L.append(f"  ({g.lstr(s)}, {g.lstr(c)}, {reg[s]['chapters'][c]['paragraphs']})" + ("," if k < len(present) - 1 else ""))
    L += ["]", "",
          "/-- A citation: where it stands, as written, the standard, the chapter and the",
          "paragraph (`0` when it cites the whole chapter). -/",
          "structure Cite where", "  site : String", "  text : String", "  std : String", "  chapter : String",
          "  para : Nat", "  deriving Repr, DecidableEq", "",
          "/-- The paragraph (or the chapter) is in the registry. -/",
          "def Cite.resolves (c : Cite) : Bool :=",
          "  chapters.any (fun x => x.1 == c.std && x.2.1 == c.chapter && c.para ≤ x.2.2)", "",
          "def cites : List Cite := ["]
    for k, r in enumerate(rows):
        site = f"{r['act']}{'@' + r['version'] if r['version'] != 'inForce' else ''} {r['site']}"
        c, _, p = r["section"].partition(".")
        L.append(f"  ⟨{g.lstr(site)}, {g.lstr(r['text'])}, {g.lstr(r['standard'])}, {g.lstr(c)}, {int(p or 0)}⟩"
                 + ("," if k < len(rows) - 1 else ""))
    bad = [r for r in rows if r["status"] != "ok"]
    L += ["]", "", "/-- The citations that do not resolve: exactly these. -/",
          "theorem faults : (cites.filter (fun c => !c.resolves)).map (·.site) = ["
          + ", ".join(g.lstr(r['act'] + ('@' + r['version'] if r['version'] != 'inForce' else '') + ' ' + r['site'])
                      for r in bad) + "] := by", "  decide +kernel", "",
          "/-- A paragraph past the end of its chapter, or a chapter not cited, does not resolve. -/",
          "example : (⟨\"\", \"\", \"LEX\", \"30\", 999⟩ : Cite).resolves = false ∧",
          "    (⟨\"\", \"\", \"LEX\", \"99\", 1⟩ : Cite).resolves = false := by decide +kernel", "",
          "end SwissLaw.Gen.BaselRefs", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    by = {}
    for r in rows:
        by[r["standard"]] = by.get(r["standard"], 0) + 1
    print(f"basel_refs: {len(rows)} citations of Basel sections ({by}); {len(bad)} do not resolve")
    for r in bad:
        print(f"basel_refs: {r['act']} ({r['version']}) {r['site']}: «{r['text'][:90]}» → {r['standard']} {r['section']}: {r['status']}")


if __name__ == "__main__":
    main()
