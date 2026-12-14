#!/usr/bin/env python3
"""FINMA circulars: their legal bases and the provisions they cite, checked.

FINMA's circulars (Rundschreiben) are not in the federal collection. They are
published as PDF on finma.ch. This tool keeps no text of them in the
repository: only each circular's number, title, dates, its stated legal bases
and the citations of provisions it contains, each with its margin number (Rz).

Two stages:

  python3 -I tools/circulars.py --extract
      reads .cache/finma/index.json and the PDFs beside it (fetched from the
      document search of finma.ch; see REPRODUCE.md) with pdftotext, and writes
      data/circulars.json.

  python3 -I tools/circulars.py
      reads data/circulars.json, resolves every citation against the acts of
      this project (.cache/fedlex) and writes docs/data/circulars.json,
      results/circular-refs.csv and SwissLaw/Gen/Circulars.lean, where the
      kernel checks which citations fail.

The citations are read by the same parser as the acts (tools/generate.py) and
their act is identified by the same index (tools/enrich.py).
"""
import csv, json, pathlib, re, subprocess, sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402

ROOT = g.ROOT
CACHE = ROOT / ".cache" / "finma"
DATA = ROOT / "data" / "circulars.json"
# Second readings of citations the parser cannot settle, keyed «circular|at|act|article|path».
NOTES = ROOT / "data" / "circulars-notes.json"

LABELS = {"Referenz": "reference", "Erlass": "issued", "Inkraftsetzung": "inForceFrom",
          "Letzte Änderung": "lastChange", "Konkordanz": "concordance",
          "Rechtliche Grundlagen": "bases", "Rechtliche Grundlage": "bases"}
LABEL_RE = re.compile(r"^\s*(" + "|".join(sorted(map(re.escape, LABELS), key=len, reverse=True)) + r"):?\s+(.*)$")
# A margin number at the end of a line: «… Geschäftsstrategie fest und erlässt Leitsätze zur    10 *».
RZ_END = re.compile(r"^(.*\S)\s{3,}(\d{1,4}(?:\.\d{1,2})?[a-z]?)\s*\*?\s*$")
RZ_ONLY = re.compile(r"^\s{20,}(\d{1,4}(?:\.\d{1,2})?[a-z]?)\s*\*?\s*$")
PAGE = re.compile(r"^\s*\d+/\d+\s*$")
DATE_DE = re.compile(r"(\d{1,2})\.\s*(Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)\s+(\d{4})")
MONTHS = {m: k + 1 for k, m in enumerate(["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August",
                                           "September", "Oktober", "November", "Dezember"])}


def iso_de(s):
    m = DATE_DE.search(s or "")
    return f"{int(m.group(3)):04d}-{MONTHS[m.group(2)]:02d}-{int(m.group(1)):02d}" if m else ""


def rz_value(s):
    m = re.match(r"(\d+)(?:\.(\d+))?", s)
    return int(m.group(1)) + (int(m.group(2)) / 100 if m.group(2) else 0)


def pdf_text(path, *args):
    return subprocess.run(["pdftotext", *args, str(path), "-"], capture_output=True, text=True, check=True).stdout


def header(path):
    """The fields of the title page, up to «Adressaten». The title pages of some circulars
    are set sideways; the raw reading order of pdftotext keeps their fields in order."""
    fields, cur = defaultdict(list), None
    for ln in pdf_text(path, "-raw", "-f", "1", "-l", "2").splitlines():
        if ln.strip().startswith("Adressaten"):
            break
        m = LABEL_RE.match(ln)
        if m:
            cur = LABELS[m.group(1)]
            if m.group(2).strip():
                fields[cur].append(m.group(2).strip())
        elif cur and ln.strip():
            fields[cur].append(ln.strip())
    return fields


def body(path):
    """[(location, text)]: the text under each margin number («Rz 12»), joined and
    de-hyphenated. In circulars whose margin numbers are not in the PDF's text layer,
    the location is the page («S. 5»)."""
    pages = pdf_text(path, "-layout").split("\f")
    with_rz = sum(1 for pg in pages for ln in pg.splitlines() if RZ_END.match(ln)) >= 15
    paras, cur, last = [], None, 0.0
    for no, pg in enumerate(pages, 1):
        if no == 1:
            continue
        if not with_rz:
            cur = [f"S. {no}", []]
            paras.append(cur)
        for ln in pg.splitlines():
            # A line of the table of contents ends in «Rz 12» or «Rz   2–5»; a line of text that
            # ends in «gemäss Rz» stands far from its margin number («Rz             198»).
            if PAGE.match(ln) or re.search(r"\bRz {1,9}\d+(?:\s*[-–]\s*\d+)?\s*$", ln):
                continue
            text = ln
            if with_rz:
                m = RZ_END.match(ln)
                if m and last < rz_value(m.group(2)) <= last + 60:
                    last = rz_value(m.group(2))
                    cur = [f"Rz {m.group(2)}", []]
                    paras.append(cur)
                    text = m.group(1)
            if cur is not None and text.strip():
                cur[1].append(text.strip())
    out = []
    for loc, ls in paras:
        s = ""
        for ln in ls:
            if s.endswith("-") and ln[:1].islower():
                s = s[:-1] + ln
            else:
                s = (s + " " + ln) if s else ln
        out.append((loc, g.norm_space(s)))
    return out


def extract():
    index = json.loads((CACHE / "index.json").read_text())
    names = en.Names(json.loads((ROOT / ".cache" / "sr-index.json").read_text()))
    out = []
    for c in sorted(index, key=lambda c: c["id"]):
        pdf = ROOT / c["pdf"]
        h = header(pdf)
        bases = []
        for b in h.get("bases", []):
            # «BankG Art. 3 Abs. 2 Bst. a und c, 3b–3f» or a continuation «BankV Art. 11 Abs. 2, 12».
            # «RelV-FINMA in ihrer Gesamtheit»: the whole act. Anything else ends the list.
            m = re.match(r"^([A-ZÄÖÜ][\w-]*(?:-[A-Z]+)?|BVV ?2)\s+(Art\.?\s.*)$", b)
            whole = re.match(r"^([A-ZÄÖÜ][\w-]*(?:-[A-Z]+)?)(?:\s+in ihrer Gesamtheit)?$", b)
            if m:
                bases.append({"act": m.group(1), "text": re.sub(r"^Art\s", "Art. ", m.group(2))})
            elif bases and re.match(r"^[\d,–\s]|^und\b|^Abs\.|^Bst\.|^let\.|^ff\.", b):
                bases[-1]["text"] += " " + b
            elif whole:
                bases.append({"act": whole.group(1), "text": ""})
            else:
                break
        cites = []
        for loc, words in body(pdf):
            ext = []
            g.citations("RS", {}, words, "", ext)
            for text, targets, rest, before, intro, *_ in ext:
                named = names.after(rest)
                if named:
                    cites.append({"at": loc, "text": g.norm_space(text), "act": named["abbrev"] or named["short"],
                                  "sr": named["sr"]})
        out.append({"id": c["id"], "title": c["title"], "url": c["url"],
                    "issued": iso_de(" ".join(h.get("issued", []))) or "",
                    "inForceFrom": iso_de(" ".join(h.get("inForceFrom", []))),
                    "lastChange": iso_de(" ".join(h.get("lastChange", []))),
                    "concordance": g.norm_space(" ".join(h.get("concordance", []))),
                    "bases": bases, "citations": cites})
    DATA.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    n = sum(len(c["citations"]) for c in out)
    print(f"circulars: {len(out)} extracted, {sum(len(c['bases']) for c in out)} basis lines, {n} citations")


def check():
    circs = json.loads(DATA.read_text())
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    index = json.loads((ROOT / ".cache" / "sr-index.json").read_text())
    names = en.Names(index)
    ours = {a["sr"]: a["abbrev"] for a in acts}
    parsed = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts}
    history = {}   # act → [(version, articles)], oldest first, from the cached earlier versions
    for a in acts:
        history[a["abbrev"]] = [(v, g.parse_act(f)) for v, f in g.earlier_versions(a)]
    notes = json.loads(NOTES.read_text()) if NOTES.exists() else {}

    def last_resolved(tgt, target, sub):
        """The latest earlier version (of those cached) in which the citation resolved."""
        found = ""
        for ver, arts in history[tgt]:
            ai, si, f = en.check_into(arts, target, sub)
            if not f:
                found = ver
        return found

    def paragraph_omitted(arts, target, sub):
        """«Art. 2 Bst. e» where the letters sit in paragraphs: the paragraph left out.
        Returns the paragraphs that have the letter."""
        a = next((x for x in arts if x.id == target), None)
        if a is None or not re.fullmatch(r"[a-z]\w*", sub or ""):
            return []
        return [p.split("/")[0] for p, st in a.subs if p.count("/") == 1 and p.split("/")[1] == sub]

    def act_of(abbrev, sr=None):
        """The act in force a circular names, or None."""
        if sr:
            return next((x for x in index if x["sr"] == sr), None)
        ab = {"BVV2": "BVV 2"}.get(abbrev, abbrev)
        return names.by_abbrev.get(ab) or names.by_name.get(ab)

    into = defaultdict(list)     # act → [(site, text, art, path, ai, si)]
    rows, out = [], []
    for c in circs:
        site0 = f"FINMA-RS {c['id']}"
        rec = {k: c[k] for k in ("id", "title", "url", "issued", "inForceFrom", "lastChange", "concordance")}
        rec["bases"], rec["faults"], rec["imprecise"], rec["citedActs"] = [], [], [], defaultdict(int)
        # «Art. 14 Abs. 1 let. c» (2018/3): the French abbreviation in a German list of bases.
        items = [("Rechtliche Grundlagen", b["act"], None, re.sub(r"\blet\.", "Bst.", b["text"])) for b in c["bases"]] + \
                [(x["at"], x["act"], x["sr"], x["text"]) for x in c["citations"]]
        seen = set()
        for at, abbrev, sr, text in items:
            if (at, abbrev, sr, text) in seen:
                continue
            seen.add((at, abbrev, sr, text))
            basis = at == "Rechtliche Grundlagen"
            a = act_of(abbrev, sr)
            if basis:
                rec["bases"].append({"act": abbrev, "text": text, "inForce": a is not None,
                                     "sr": a["sr"] if a else "", "ours": bool(a and a["sr"] in ours)})
            if a is None:
                # Only a basis names an act by abbreviation without the index: an act not in force.
                rec["faults"].append({"at": at, "text": f"{abbrev} {text}".strip(), "act": abbrev, "fault": "noAct"})
                rows.append((c["id"], at, text, abbrev, "", "", "", "noAct"))
                continue
            label = a["abbrev"] or a["short"]
            rec["citedActs"][label] += 1
            tgt = ours.get(a["sr"])
            if not tgt or not text:
                rows.append((c["id"], at, text, label, a["sr"], "", "", ""))
                continue
            cite = text if text.startswith("Art") else "Art. " + text
            for target, sub in en.parse_targets(cite, parsed[tgt]):
                if basis:
                    rec["bases"][-1].setdefault("targets", []).append([target, sub])
                ai, si, f = en.check_into(parsed[tgt], target, sub)
                paras = paragraph_omitted(parsed[tgt], target, sub) if f == "noSubdivision" else []
                if paras:
                    # Imprecise, not failing: recorded, but not a citation the kernel checks.
                    rec["imprecise"].append({"at": at, "text": cite, "act": tgt, "art": target, "path": sub,
                                             "paragraphs": paras})
                    rows.append((c["id"], at, cite, tgt, a["sr"], target, sub, "paragraphOmitted"))
                    continue
                into[tgt].append((f"{site0}:{at}", cite, target, sub, ai, si))
                rows.append((c["id"], at, cite, tgt, a["sr"], target, sub, f or ""))
                if f:
                    key = f"{c['id']}|{at}|{tgt}|{target}|{sub}"
                    rec["faults"].append({"at": at, "text": cite, "act": tgt, "art": target, "path": sub, "fault": f,
                                          "lastResolved": last_resolved(tgt, target, sub),
                                          "note": notes.get(key, "")})
        rec["citedActs"] = dict(sorted(rec["citedActs"].items(), key=lambda kv: -kv[1]))
        out.append(rec)

    (ROOT / "docs" / "data" / "circulars.json").write_text(json.dumps(
        {"note": "FINMA circulars: legal bases and citations only, no text. Source: finma.ch.",
         "circulars": out}, ensure_ascii=False, indent=1) + "\n")
    with open(ROOT / "results" / "circular-refs.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["circular", "at", "text", "act", "sr", "article", "path", "fault"])
        w.writerows(rows)

    L = ["-- Generated by tools/circulars.py from data/circulars.json. Do not edit by hand.",
         "import SwissLaw.Gen", "", "set_option maxRecDepth 100000", "set_option maxHeartbeats 0", "",
         "/-! Citations of the acts in FINMA's circulars: their stated legal bases and the provisions",
         "their text cites. Sites read `FINMA-RS year/no:Rz n` (or `S. n`, the page, where the PDF",
         "has no margin numbers in its text). -/", "", "namespace SwissLaw.Gen.Circulars",
         "open SwissLaw.Fedlex", ""]
    nf = 0
    for act in acts:
        tgt = act["abbrev"]
        rs = list(dict.fromkeys(into.get(tgt, [])))
        if not rs:
            continue
        mod = g.lean_ident(tgt)
        L.append(f"/-- Citations of the {tgt} in FINMA's circulars. -/")
        L.append(f"def into{mod} : List Ref := [")
        for k, (site, text, target, sub, ai, si) in enumerate(rs):
            sis = "none" if si is None else f"some {si}"
            sep = "," if k < len(rs) - 1 else ""
            L.append(f"  {{ site := {g.lstr(site)}, text := {g.lstr(text)}, art := {g.lstr(target)}, "
                     f"path := {g.lstr(sub)}, artIdx := {ai}, subIdx := {sis} }}{sep}")
        L.append("]")
        fl = [(site, text, f) for site, text, target, sub, ai, si in rs
              if (f := g.check(parsed[tgt], ai, si, target, sub))]
        nf += len(fl)
        L.append("")
        L.append(f"/-- The citations of the {tgt} in FINMA's circulars that do not resolve: exactly these. -/")
        L.append(f"theorem into{mod}_faults : faults {mod}.act into{mod} = "
                 f"[{', '.join(f'({g.lstr(s)}, {g.lstr(t)}, .{f})' for s, t, f in fl)}] := by decide +kernel")
        L.append("")
    L.append("end SwissLaw.Gen.Circulars")
    (ROOT / "SwissLaw" / "Gen" / "Circulars.lean").write_text("\n".join(L) + "\n")
    checked = sum(len(v) for v in into.values())
    noact = sum(1 for r in rows if r[-1] == "noAct")
    print(f"circulars: {len(out)}; {checked} citations into the project's acts checked, {nf} fail; "
          f"{noact} name an act not in force")


if __name__ == "__main__":
    if "--extract" in sys.argv:
        extract()
    else:
        check()
