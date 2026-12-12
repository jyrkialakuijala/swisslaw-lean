#!/usr/bin/env python3
"""Editorial corrections (Berichtigungen) of the acts in force.

  python3 -I tools/corrections.py

A published text with an obvious error is corrected without a new enactment: by the
Drafting Committee of the Federal Assembly for acts of Parliament (Art. 58 ParlG, before
2003 Art. 33 GVG), by the Federal Chancellery for ordinances (Art. 10 PublV). The
consolidated text records each correction in a footnote: «Berichtigt von der
Redaktionskommission der BVers (Art. 58 Abs. 1 ParlG; SR 171.10)», «Die Berichtigung vom
24. Jan. 2025 betrifft nur den französischen Text (AS 2025 61)», «Eingefügt durch
Berichtigung der RedK der BVers vom 24. Sept. 2019 (AS 2019 5065)».

For every such footnote: the act and the subdivision it stands in, the day of the
correction and of its publication, the AS reference, who corrected (the Drafting
Committee, or not stated), the legal basis named, the languages it concerns (all, or only
the French, Italian or German text), and whether it inserted words. Writes
results/corrections.csv, docs/data/corrections.json and SwissLaw/Gen/Corrections.lean
(each correction's site exists in the act; the counts).
"""
import csv, json, pathlib, re, sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402

ROOT, A = g.ROOT, g.A
OUT = ROOT / "SwissLaw" / "Gen" / "Corrections.lean"
LANG = {"französischen": "fr", "italienischen": "it", "deutschen": "de", "rätoromanischen": "rm"}
STRUCT = (A + "paragraph", A + "item", A + "point", A + "level", A + "subdivision", A + "blockList")


def notes(elem, path):
    for c in elem:
        if c.tag == A + "authorialNote":
            yield path, c
            continue
        seg = g.segment(c) if c.tag in STRUCT else None
        yield from notes(c, f"{path}/{seg}".lstrip("/") if seg else path)


def day(text, pattern):
    m = re.search(pattern + r"\s+" + en.DATE.pattern, text)
    return en.iso(re.search(en.DATE, m.group(0))) if m else ""


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    rows = []
    for a in acts:
        ab = a["abbrev"]
        root = ET.parse(g.CACHE / f"{ab}.xml").getroot()
        sites = [(g.article_ids(e)[0], e) for e in root.find(f".//{A}body").iter(A + "article")]
        for doc in root.iter(A + "doc"):   # the annexes: a correction there stands at the annex
            head = doc.find(f"{A}preface/{A}container[@name='headerOfAnnex']")
            m = g.ANNEX_NUM.match(g.norm_space("".join(g.text_without_notes(head)))) if head is not None else None
            if m:
                sites.append(("Anhang" + (f" {m.group(1)}" if m.group(1) else ""), doc))
        for aid, e in sites:
            for path, n in notes(e, ""):
                if aid.startswith("Anhang"):
                    path = ""
                t = g.norm_space("".join(n.itertext()))
                if not re.search(r"[Bb]erichtig", t):
                    continue
                only = re.search(r"betrifft nur den (\w+) Text", t)
                basis = re.search(r"Art\.\s*\d+[a-z]*(?:\s+Abs\.\s*\d+)?\s+(?:ParlG|GVG|PublV)", t)
                # «(Art. 33 GVG – AS 1974 1051)» cites where the GVG stands, not the correction.
                asref = re.search(r"(?<!GVG – )(?<!GVG - )AS\s+(\d{4})\s+(\d+)", t)
                # «Bereinigt durch Berichtigungen vom 14. Okt. 2025 (AS 2025 616), vom 19. Jan.
                # 2026 (AS 2026 19)»: one correction each.
                pairs = re.findall(r"vom\s+(" + en.DATE.pattern + r")\s*\(AS\s+(\d{4})\s+(\d+)\)", t)
                if len(pairs) > 1:
                    for p in pairs:
                        rows.append({"act": ab, "art": aid, "path": path,
                                     "corrected": en.iso(re.search(en.DATE, p[0])), "published": "",
                                     "as": f"AS {p[-2]} {p[-1]}", "by": "", "basis": "", "languages": "all",
                                     "inserted": False, "note": t})
                    continue
                rows.append({
                    "act": ab, "art": aid, "path": path,
                    "corrected": day(t, r"(?:Berichtigung(?:\s+der\s+RedK\s+der\s+BVers)?|Berichtigt)\s+vom") or day(t, r"vom"),
                    "published": day(t, r"(?:publiziert|veröffentlicht)\s+am"),
                    "as": f"AS {asref.group(1)} {asref.group(2)}" if asref else "",
                    "by": "RedK BVers" if re.search(r"RedK|Redaktionskommission", t) else "",
                    "basis": g.norm_space(basis.group(0)) if basis else "",
                    "languages": LANG.get(only.group(1), only.group(1)) if only else "all",
                    "inserted": t.startswith("Eingefügt"),
                    "note": t})
    with open(ROOT / "results" / "corrections.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    (ROOT / "docs" / "data" / "corrections.json").write_text(json.dumps(rows, ensure_ascii=False, indent=0) + "\n")
    idents = sorted({g.lean_ident(r["act"]) for r in rows})
    L = ["-- Generated by tools/corrections.py. Do not edit by hand.", "import SwissLaw.Kernel.Structure"]
    L += [f"import SwissLaw.Gen.{i}" for i in idents]
    L += ["", "/-!", "# Editorial corrections", "",
          "Every footnote of the acts in force that records a correction (Berichtigung): the act, the",
          "subdivision, the day, the AS reference, who corrected, and the languages it concerns.", "-/", "",
          "namespace SwissLaw.Gen.Corrections", "open SwissLaw.Fedlex", "",
          "/-- `all` when the correction concerns every language version, else `fr`, `it` or `de`. -/",
          "structure Correction where", "  act : String", "  art : String", "  path : String", "  corrected : String",
          "  as_ : String", "  byDraftingCommittee : Bool", "  languages : String", "  deriving Repr, DecidableEq", "",
          "def all : List Correction := ["]
    L.append(",\n".join(f"  ⟨{g.lstr(r['act'])}, {g.lstr(r['art'])}, {g.lstr(r['path'])}, {g.lstr(r['corrected'])}, "
                        f"{g.lstr(r['as'])}, {str(bool(r['by'])).lower()}, {g.lstr(r['languages'])}⟩" for r in rows))
    L += ["]", "", "/-- The act a correction belongs to. -/", "def actOf : String → Option Act"]
    L += [f"  | {g.lstr(r)} => some SwissLaw.Gen.{g.lean_ident(r)}.act" for r in sorted({r['act'] for r in rows})]
    L += ["  | _ => none", "",
          "/-- Every correction stands at an article and subdivision, or an annex, of its act. -/",
          "theorem sites_exist : all.all (fun c => match actOf c.act with",
          "    | some x => (x.articles ++ x.annexes).any (fun a => a.id == c.art && a.has c.path)",
          "    | none => false) = true := by decide +kernel", "",
          f"theorem count : all.length = {len(rows)} ∧ (all.filter (·.languages == \"all\")).length = "
          f"{sum(r['languages'] == 'all' for r in rows)} := by decide +kernel", "",
          "end SwissLaw.Gen.Corrections", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    from collections import Counter
    print(f"corrections: {len(rows)} in {len({r['act'] for r in rows})} acts; languages {dict(Counter(r['languages'] for r in rows))}; "
          f"by the Drafting Committee {sum(bool(r['by']) for r in rows)}; dated {sum(bool(r['corrected']) for r in rows)}")


if __name__ == "__main__":
    main()
