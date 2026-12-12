#!/usr/bin/env python3
"""Proposed law: consultation drafts as a step that is not law, kept apart from adopted law.

  python3 -I tools/proposed.py            # read sources/proposed/, write the outputs
  python3 -I tools/proposed.py --fetch    # download the drafts (PDF) and extract their text first

data/proposed.json lists the drafts: the stage they are at (`consultation`, `message`), the
dates, and for each act the official PDF. `--fetch` downloads them into .cache/proposed/ and
extracts the text with `pdftotext` (poppler) into sources/proposed/, with a manifest.

A draft amends an act provision by provision, each under a line of its own such as
«Art. 10 Abs. 2, 2bis, 3 sowie 4 Bst. b und c». Each is read as one proposed change and
compared with the act in force: an article the act does not have is `inserted`, one whose
new text is only «Aufgehoben» is `repealed`, any other is `amended`; structure headings
(«Gliederungstitel vor Art. 17»), transitional provisions and annexes are recorded as
such. Acts amended in a draft's annex are read too.

Nothing of a draft enters the generated acts (SwissLaw/Gen/<Act>.lean), the checks of the
law in force or the law ahead. Writes:

* SwissLaw/Gen/Proposed.lean: the steps and changes, with kernel-checked theorems that no
  step is adopted law, that each article a draft inserts is absent from the act in force
  and that each it amends or repeals is present; and the provisions the hand-written
  modules formalize that a draft would change;
* results/proposed.json and results/proposed.csv.
"""
import csv, hashlib, json, pathlib, re, subprocess, sys, urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT
SRC = ROOT / "sources" / "proposed"
CACHE = ROOT / ".cache" / "proposed"
LATIN = "bis|ter|quater|quinquies|sexies|septies|octies|novies|decies"
ART_ID = rf"\d+[a-z]{{0,2}}(?:{LATIN})?(?:[a-z](?!\w))?"
# «Art. 10 Abs. 2 …», «Art. 3bis–3quater», «Art. 42b Privilegierter Betrag», «Art. 33b SchlT»
HEAD = re.compile(rf"^Art\.\s*({ART_ID})(?:\s*[–-]\s*({ART_ID}))?(?:,?\s+(.*))?$")
PART_WORDS = re.compile(r"^(?:Abs\.|Bst\.|Ziff\.|Sachüberschrift|Einleitungssatz|SchlT|[A-ZÄÖÜ][a-zäöüß]+(?:\s|$))")
STRUCT = re.compile(r"^Gliederungstitel\s+(?:vor|nach)\s+Art\.\s*(" + ART_ID + r")$")
TRANS = re.compile(r"^Übergangsbestimmung(?:en)?\s+zur\s+Änderung\s+vom")
ANNEX = re.compile(r"^(?:Anh\.\s*(\d+)\s+(.*)|Anhang\s+(\d+))$")
OTHER_ACT = re.compile(r"^(\d+)\.\s+([A-ZÄÖÜ][\wäöüß]*(?:gesetz|buch|verordnung))\b")
JUNK = re.compile(r"«%ASFF|^\d+\s*/\s*\d+$|^\f")
# Acts outside the project that drafts amend: their abbreviation, for the record.
OUTSIDE = {"Zivilgesetzbuch": "ZGB", "Revisionsaufsichtsgesetz": "RAG",
           "Verrechnungssteuergesetz": "VStG", "Nationalbankgesetz": "NBG",
           "Versicherungsaufsichtsgesetz": "VAG"}
OURS_BY_TITLE = {"Pfandbriefgesetz": "PfG", "Finanzmarktaufsichtsgesetz": "FINMAG",
                 "Finanzmarktinfrastrukturgesetz": "FinfraG", "Bankengesetz": "BankG",
                 "Bankenverordnung": "BankV", "Liquiditätsverordnung": "LiqV",
                 "Eigenmittelverordnung": "ERV", "Geldwäschereigesetz": "GwG"}


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def text_name(step, doc):
    return f"{step['id']}-{doc['act']}-de.txt"


def fetch(spec):
    CACHE.mkdir(parents=True, exist_ok=True)
    SRC.mkdir(parents=True, exist_ok=True)
    manifest = []
    for step in spec["steps"]:
        for doc in step["documents"]:
            pdf = CACHE / doc["url"].rsplit("/", 1)[1]
            if not pdf.exists():
                req = urllib.request.Request(doc["url"], headers={"User-Agent": "swisslaw-lean"})
                pdf.write_bytes(urllib.request.urlopen(req, timeout=60).read())
            if doc.get("pdfSha256") and sha(pdf) != doc["pdfSha256"]:
                sys.exit(f"proposed: {pdf.name} is not the PDF recorded in data/proposed.json")
            out = SRC / text_name(step, doc)
            subprocess.run(["pdftotext", "-enc", "UTF-8", str(pdf), str(out)], check=True)
            manifest.append({"step": step["id"], "act": doc["act"], "language": "de",
                             "file": out.name, "url": doc["url"], "pdfSha256": sha(pdf),
                             "sha256": sha(out)})
    (SRC / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n")


def lines_of(path):
    out = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        s = raw.strip()
        if s and not JUNK.search(raw):
            out.append(s)
    return out


def is_head(s, nxt):
    """A heading line of a draft, not a sentence of its text that begins with «Art.»."""
    if STRUCT.match(s) or TRANS.match(s) or (ANNEX.match(s) and (s.startswith("Anh.") or nxt.startswith("(Art."))):
        return True
    m = HEAD.match(s)
    if not m or s.endswith((".", ";", ":", ",")) and not s.endswith(("Abs.", "Bst.", "Ziff.")):
        return False
    rest = m.group(3) or ""
    return not rest or bool(PART_WORDS.match(rest)) and len(s) < 90


def changes_of(step, doc, ours):
    """The changes one draft text proposes, act by act."""
    act = doc["act"]
    ls = lines_of(SRC / text_name(step, doc))
    heads, annex = [], False
    for i, s in enumerate(ls):
        if s.startswith("Die nachstehenden Erlasse werden wie folgt geändert"):
            annex = True
            continue
        m = OTHER_ACT.match(s)
        if annex and m:
            word = m.group(2)
            act = OURS_BY_TITLE.get(word) or OUTSIDE.get(word) or word
            heads.append((act, i, None))
            continue
        if is_head(s, ls[i + 1] if i + 1 < len(ls) else ""):
            heads.append((act, i, s))
    out = []
    for k, (ab, i, s) in enumerate(heads):
        if s is None:
            continue
        end = heads[k + 1][1] if k + 1 < len(heads) else len(ls)
        body = ls[i + 1:end]
        c = classify(step, ab, s, body, ours)
        if c["kind"] == "renumbered":
            renumbered.setdefault(ab, set()).add(c["art"])
        out.append(c)
    return out


def paths(parts):
    """The subdivisions a heading names, as paths: «Abs. 3 Bst. a, c Ziff. 1 und d» →
    3/a, 3/c/1, 3/d. None when a range («Abs. 1–3bis») leaves them open; [] when the
    heading names none (the whole article, or only its heading)."""
    parts = re.sub(r"^Sachüberschrift\s*(?:und|sowie)?\s*", "", parts)
    parts = re.sub(r"\s*(?:erster|zweiter|dritter|vierter|letzter)\s+Satz|\s*Einleitungssatz", "", parts)
    if not re.match(r"(?:Abs\.|Bst\.|Ziff\.)", parts):
        return []
    if "–" in parts or "-" in parts:
        return None
    out, cur, level = [], [], 0
    keys = {"Abs.": 0, "Bst.": 1, "Ziff.": 2}
    for chunk in re.split(r",\s*|\s+(?:und|sowie)\s+", parts):
        words = chunk.split()
        i = 0
        while i < len(words):
            w = words[i]
            if w in keys:
                level = keys[w]
                i += 1
                w = words[i] if i < len(words) else ""
            elif re.match(r"[a-z]", w):
                level = 1
            elif level == 1:          # a bare number after letters is a paragraph («3 Bst. d, 4»)
                level = 0
            if not re.fullmatch(rf"\d+(?:{LATIN})?|[a-z](?:{LATIN})?", w) or len(cur) < level:
                return None
            cur = cur[:level] + [w]
            i += 1
        out.append("/".join(cur))
    return list(dict.fromkeys(out))


renumbered = {}      # act → articles a draft gives a new number to, which exist after it


def classify(step, ab, head, body, ours):
    arts = ours.get(ab)
    base = {"step": step["id"], "act": ab, "heading": head, "art": "", "to": "", "parts": "",
            "source": "", "paths": [], "ours": arts is not None}
    words = " ".join(body)
    if body and (m := re.match(rf"Bisheriger Art\.\s*({ART_ID})$", body[0])):
        h = HEAD.match(head)
        return {**base, "kind": "renumbered", "art": h.group(1), "source": m.group(1), "paths": [],
                "inForceNow": False}
    only_repeal = bool(body) and all(re.fullmatch(r"(?:\d+\w*\s+)?Aufgehoben", x) for x in body[:3]
                                     if not re.fullmatch(r"\d+", x)) and len(words) < 80
    if (m := STRUCT.match(head)):
        return {**base, "kind": "heading", "art": m.group(1)}
    if TRANS.match(head):
        return {**base, "kind": "transitional"}
    if (m := ANNEX.match(head)):
        return {**base, "kind": "annex", "art": m.group(1) or m.group(3), "parts": m.group(2) or ""}
    m = HEAD.match(head)
    art, to, parts = m.group(1), m.group(2) or "", m.group(3) or ""
    exists = arts is not None and (art in {a.id for a in arts} or art in renumbered.get(ab, ()))
    kind = "repealed" if only_repeal else ("amended" if exists or arts is None else "inserted")
    if kind == "amended" and arts is not None and not parts.startswith(("Abs.", "Bst.", "Ziff.", "Sachüberschrift",
                                                                       "Einleitungssatz")) and not exists:
        kind = "inserted"
    return {**base, "kind": kind, "art": art, "to": to, "parts": parts, "paths": paths(parts),
            "inForceNow": exists if arts is not None else None}


LIST = re.compile(r"Gen\.(\w+)\.act\.allInForce\s*\[([^\]]*)\]\s*=\s*true", re.S)
PAIR = re.compile(r'\("([^"]*)",\s*"([^"]*)"\)')


def formalized(acts):
    ident = {g.lean_ident(a["abbrev"]): a["abbrev"] for a in acts}
    out = []
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        for m in LIST.finditer(p.read_text(encoding="utf-8")):
            ab = ident.get(m.group(1))
            if ab:
                out += [(ab, x, y, str(p.relative_to(ROOT))) for x, y in PAIR.findall(m.group(2))]
    return list(dict.fromkeys(out))


def touched(changes, formal):
    """The formalized provisions a draft would change: the article is amended or repealed,
    and the draft names the provision, a part of it or a provision that contains it, or
    names no subdivisions (or a range of them)."""
    out = []
    for ab, art, path, mod in formal:
        for c in changes:
            if c["act"] != ab or c["art"] != art and not (c["to"] and in_range(art, c["art"], c["to"])) \
                    or c["kind"] not in ("amended", "repealed"):
                continue
            ps = c["paths"]
            if not ps or not path or any(path == q or path.startswith(q + "/") or q.startswith(path + "/")
                                         for q in ps):
                out.append({"step": c["step"], "act": ab, "art": art, "path": path, "module": mod,
                            "heading": c["heading"], "kind": c["kind"]})
                break
    return out


def art_key(a):
    m = re.match(rf"(\d+)([a-z]?)({LATIN})?([a-z]?)$", a)
    if not m:
        return (0,)
    latin = LATIN.split("|")
    return (int(m.group(1)), m.group(2), latin.index(m.group(3)) + 1 if m.group(3) else 0, m.group(4))


def in_range(a, lo, hi):
    return art_key(lo) <= art_key(a) <= art_key(hi)


def lstr(s):
    return json.dumps(s, ensure_ascii=False)


def date(s):
    y, m, d = s.split("-")
    return f"⟨{int(y)}, {int(m)}, {int(d)}⟩"


def lean(spec, changes, touch, ours_used):
    L = ["-- Generated by tools/proposed.py. Do not edit by hand.", "import SwissLaw.Basic"]
    L += [f"import SwissLaw.Gen.{g.lean_ident(a)}" for a in sorted(ours_used)]
    L += ["", "/-!", "# Proposed law: consultation drafts, not adopted",
          "",
          "Each step is a draft at a stage before adoption; its changes are recorded",
          "here and nowhere else: the generated acts and the checks of the law in force",
          "and ahead do not see them. See tools/proposed.py.", "-/", "",
          "namespace SwissLaw.Gen.Proposed", "", "open SwissLaw", "",
          "/-- How far a draft has come. Only `adopted` would be law, and no step here is. -/",
          "inductive Stage | consultation | message | adopted", "  deriving DecidableEq, Repr", "",
          "inductive Kind | amended | inserted | repealed | renumbered | heading | transitional | annex",
          "  deriving DecidableEq, Repr", "",
          "structure Step where", "  id : String", "  title : String", "  stage : Stage",
          "  opened : Date", "  closes : Date", "  deriving Repr", "",
          "/-- One proposed change: the act, the article and the parts named in the draft's heading. -/",
          "structure Change where", "  step : String", "  act : String", "  art : String",
          "  parts : String", "  kind : Kind",
          "  /-- For `renumbered`: the article's number in force. -/", "  source : String := \"\"",
          "  deriving Repr", "",
          "def steps : List Step := ["]
    L.append(",\n".join(f"  {{ id := {lstr(s['id'])}, title := {lstr(s['title'])}, stage := .{s['stage']}, "
                        f"opened := {date(s['opened'])}, closes := {date(s['closes'])} }}" for s in spec["steps"]))
    L += ["]", "", "def changes : List Change := ["]
    L.append(",\n".join(f"  ⟨{lstr(c['step'])}, {lstr(c['act'])}, {lstr(c['art'])}, {lstr(c['parts'])}, .{c['kind']}, {lstr(c['source'])}⟩"
                        for c in changes))
    L += ["]", "", "/-- The acts in force, for the acts of the project a draft amends. -/",
          "def inForceAct : String → Option Fedlex.Act"]
    L += [f"  | {lstr(a)} => some SwissLaw.Gen.{g.lean_ident(a)}.act" for a in sorted(ours_used)]
    L += ["  | _ => none", "",
          "/-- No step is adopted law. -/",
          "theorem none_adopted : steps.all (fun s => s.stage != .adopted) = true := by decide", "",
          "/-- Every change belongs to a step. -/",
          "theorem changes_have_steps : changes.all (fun c => steps.any (·.id == c.step)) = true := by decide",
          "",
          "/-- The articles of an act after a step's renumberings. -/",
          "def renumberedTo (act : String) : List String :=",
          "  (changes.filter (fun c => c.act == act && c.kind == .renumbered)).map (·.art)", "",
          "/-- What a draft inserts is not in the act in force; what it amends or repeals is (or",
          "is an article the draft renumbers to); what it renumbers exists under its old number",
          "and not yet under its new one. -/",
          "theorem against_law_in_force :",
          "    changes.all (fun c => match inForceAct c.act with",
          "      | none => true",
          "      | some a => match c.kind with",
          "        | .inserted => !a.ids.contains c.art",
          "        | .amended | .repealed => a.ids.contains c.art || (renumberedTo c.act).contains c.art",
          "        | .renumbered => a.ids.contains c.source && !a.ids.contains c.art",
          "        | _ => true) = true := by decide +kernel", "",
          "/-- The provisions the hand-written modules formalize that a draft would change:",
          "step, act, article, path, module. -/",
          "def formalizedTouched : List (String × String × String × String × String) := ["]
    L.append(",\n".join(f"  ({lstr(t['step'])}, {lstr(t['act'])}, {lstr(t['art'])}, {lstr(t['path'])}, {lstr(t['module'])})"
                        for t in touch))
    L += ["]", "", "/-- Each of them is in force now: the drafts would change law that applies. -/",
          "theorem touched_in_force :",
          "    formalizedTouched.all (fun t => match inForceAct t.2.1 with",
          "      | none => false",
          "      | some a => a.inForce t.2.2.1 t.2.2.2.1) = true := by decide +kernel", "",
          "end SwissLaw.Gen.Proposed", ""]
    (ROOT / "SwissLaw" / "Gen" / "Proposed.lean").write_text("\n".join(L), encoding="utf-8")


def main():
    spec = json.loads((ROOT / "data" / "proposed.json").read_text())
    if "--fetch" in sys.argv:
        fetch(spec)
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    ours = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts}
    changes = []
    for step in spec["steps"]:
        for doc in step["documents"]:
            changes += changes_of(step, doc, ours)
    touch = touched(changes, formalized(acts))
    used = {c["act"] for c in changes if c["ours"]}
    lean(spec, changes, touch, used)
    res = {"steps": spec["steps"], "changes": changes, "formalizedTouched": touch,
           "counts": {k: sum(c["kind"] == k for c in changes)
                      for k in ("amended", "inserted", "repealed", "renumbered", "heading", "transitional", "annex")}}
    (ROOT / "results" / "proposed.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n")
    with open(ROOT / "results" / "proposed.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["step", "act", "kind", "art", "to", "source", "parts", "paths", "heading"])
        for c in changes:
            w.writerow([c["step"], c["act"], c["kind"], c["art"], c["to"], c["source"], c["parts"],
                        "" if c["paths"] is None else " ".join(c["paths"]), c["heading"]])
    per = {}
    for c in changes:
        per.setdefault(c["act"], 0)
        per[c["act"]] += 1
    print(f"proposed: {len(spec['steps'])} step(s), {len(changes)} changes "
          f"({', '.join(f'{k} {v}' for k, v in res['counts'].items())}); "
          f"by act: {', '.join(f'{k} {v}' for k, v in per.items())}; "
          f"{len(touch)} formalized provisions touched")


if __name__ == "__main__":
    main()
