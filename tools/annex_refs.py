#!/usr/bin/env python3
"""Citations into annexes: «Anhang 3 Ziffer 3.1», «Anhang 1 Ziffer 7 ERV».

  python3 -I tools/annex_refs.py

Reads the words of every article and every annex of the acts in force (the Fedlex XML,
notes left out) and finds the citations of an annex point: «Anhang 3 Ziff. 3.1»,
«Ziffer 2 des Anhangs 1», «Anhang Ziff. 15». The act cited is the one named right after
(«… ERV», «… der Finanzdienstleistungsverordnung»), or after a later citation of the same
annex in the same sentence («Anhang 1 Ziffern 1.1–1.8 …, sowie … Anhang 1 Ziffern 2.1–2.8
BankV»), otherwise the act itself. A citation
of an act outside the project, or of an amending ordinance («Anhang Ziff. 4 der V vom …»),
is counted, not checked.

Each citation into an act of the project is checked against its annexes
(`Act.annexes`, tools/generate.py). Writes SwissLaw/Gen/AnnexRefs.lean, where the kernel
proves, per act cited, exactly which citations fail, and results/annex-refs.csv.
"""
import csv, json, pathlib, re, sys
from collections import defaultdict
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402

ROOT = g.ROOT
A = g.A
OUT = ROOT / "SwissLaw" / "Gen" / "AnnexRefs.lean"
POINT = r"(\d{1,3}(?:\.\d{1,3})*)"
FORWARD = re.compile(r"(?<![\wÄÖÜäöü])Anhangs?(?:\s+(\d{1,2}[a-z]?))?\s*,?\s*(?:Ziffern?|Ziff\.)\s*" + POINT)
BACKWARD = re.compile(r"(?<![\wÄÖÜäöü])(?:Ziffern?|Ziff\.)\s*" + POINT + r"\s+(?:des\s+|von\s+)?Anhangs?(?:\s+(\d{1,2}[a-z]?))?(?![\wÄÖÜäöü])")
# «… der V vom 4. Nov. 2020», «… der V der FINMA vom …»: an amending ordinance.
AMENDING = re.compile(r"^\s*,?\s*(?:der|des)\s+(?:V|Verordnung|BG|Bundesgesetzes)(?:\s+der\s+\w+)?\s+vom\b")
LEAD = re.compile(r"^\s*,?\s*(?:(?:des|der|dem|zur|zum|im|nach|gemäss)\s+)?")


BLOCK = {A + t for t in ("p", "td", "th", "tr", "num", "heading", "subheading", "paragraph", "item", "point",
                          "level", "blockList", "listIntroduction", "content", "table", "blockContainer")}


def block_text(elem):
    """The words of elem without footnotes, with a space after each block (a table cell, a
    point, a paragraph), so that «… Absätze 1–4» and the next point «3.1 …» stay apart."""
    if elem.text:
        yield elem.text
    for c in elem:
        if c.tag != A + "authorialNote":
            yield from block_text(c)
            if c.tag in BLOCK:
                yield " "
        if c.tail:
            yield c.tail


def annex_texts(path):
    """(annex id, words) of each annex of the act."""
    root = ET.parse(path).getroot()
    for doc in root.iter(A + "doc"):
        head = doc.find(f"{A}preface/{A}container[@name='headerOfAnnex']")
        main = doc.find(A + "mainBody")
        if head is None or main is None:
            continue
        num = head.find(f"{A}block[@name='num']")
        m = g.ANNEX_NUM.match(g.norm_space("".join(g.text_without_notes(num if num is not None else head))))
        if m:
            yield "Anhang" + (f" {m.group(1)}" if m.group(1) else ""), g.norm_space("".join(block_text(main)))


# «Ziffern 2.3 und 2.7», «Ziffern 5, 6, 7 und 8.1», «Ziffern 1.1 bis 1.3»: the further points.
# A point of a list may carry a letter («Ziffern 5.1, 5.1a und 5.3 LiqV»).
MORE = re.compile(r"\s*(?:,|und|sowie|oder|bis|–|-)\s*" + POINT[:-1] + r"[a-z]?)(?![\d.]*\d)(?![a-zäöü])")
# «Anhang 4 Ziff. 6.5 und Anhang 5 Ziff. 6.1 LiqV», «Anhang 2, Ziff. 4.1; Anhang 3, Ziff. 1.1 LiqV»:
# the act named after the last citation of a chain is the act of each.
CHAIN = re.compile(r"\s*(?:,|;|und|sowie|oder)\s*$")


def citations(words):
    """(text, annex number or "", point, the words after) of each annex citation; a list
    of points («Ziffern 2.3 und 2.7 BankV») gives one citation per point, each with the
    words after the whole list."""
    out = []
    for m in FORWARD.finditer(words):
        end, points = m.end(), [m.group(2)]
        while (n := MORE.match(words, end)):
            points.append(n.group(1))
            end = n.end()
        text = words[m.start():end]
        for k, pt in enumerate(points):
            out.append((text, m.group(1) or "", pt, words[end:end + 160], m.start() + k / 100))
    for m in BACKWARD.finditer(words):
        if not any(s <= m.start() < s + len(t) for t, _, _, _, s in out):
            out.append((m.group(0), m.group(2) or "", m.group(1), words[m.end():m.end() + 160], m.start()))
    out = sorted(out, key=lambda x: x[4])
    for k in range(len(out) - 2, -1, -1):
        text, annex, pt, rest, start = out[k]
        nxt = next((o for o in out[k + 1:] if int(o[4]) != int(start)), None)
        if nxt is not None and CHAIN.fullmatch(words[int(start) + len(text):int(nxt[4])]):
            out[k] = (text, annex, pt, nxt[3], start)
    return out


def target(names, rest, own, ours):
    """The act a citation names after it: (abbrev in the project, or None, and a note)."""
    if AMENDING.match(rest):
        return None, "amending"
    lead = LEAD.match(rest).end()
    hits = names._hits(rest[:lead + 120])
    if hits and hits[0][0] <= lead + 1 and hits[0][1]:
        a = hits[0][1]
        return (ours.get(a["sr"]), "") if a["sr"] in ours else (None, f"outside:{a.get('abbrev') or a['title'][:40]}")
    return own, ""


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    names = en.Names(json.loads((ROOT / ".cache" / "sr-index.json").read_text()))
    ours = {a["sr"]: a["abbrev"] for a in acts}
    annexes = {a["abbrev"]: {x.id: x for x in g.parse_annexes(g.CACHE / f"{a['abbrev']}.xml")} for a in acts}
    into, rows, other = defaultdict(list), [], defaultdict(int)
    for act in acts:
        ab = act["abbrev"]
        path = g.CACHE / f"{ab}.xml"
        units = [(a.id + ("/" + p if p else ""), words) for a in g.parse_act(path) for p, words, _ in a.texts]
        units += [(aid, words) for aid, words in annex_texts(path)]
        for site, words in units:
            found = citations(words)
            resolved = [target(names, rest, ab, ours) for _, _, _, rest, _ in found]
            named = [bool(LEAD.match(rest) and (h := names._hits(rest[:LEAD.match(rest).end() + 120]))
                          and h[0][0] <= LEAD.match(rest).end() + 1) for _, _, _, rest, _ in found]
            # «Aktiven nach Anhang 1 Ziffern 1.1–1.8 …, sowie Passiven nach Anhang 1 Ziffern
            # 2.1–2.8 BankV»: in one sentence, a citation of the same annex that names no act
            # takes the act named by a later one.
            for i in range(len(found)):
                if named[i]:
                    continue
                for j in range(i + 1, len(found)):
                    between = words[int(found[i][4]):int(found[j][4])]
                    if re.search(r"[.;]\s", between) or found[j][1] != found[i][1]:
                        break
                    if named[j]:
                        resolved[i] = resolved[j]
                        break
            for (text, num, point, rest, _), (tgt, note) in zip(found, resolved):
                if tgt is None:
                    other[note.split(":")[0]] += 1
                    rows.append({"act": ab, "site": site, "text": text, "target": note, "annex": "", "point": point,
                                 "status": "notChecked"})
                    continue
                ids = annexes[tgt]
                aid = "Anhang" + (f" {num}" if num else "")
                if not num and "Anhang" not in ids and len(ids) == 1:
                    aid = next(iter(ids))
                x = ids.get(aid)
                status = ("noAnnex" if x is None else "repealed" if x.status != "inForce" else
                          "ok" if not x.subs or any(p == point and s == "inForce" for p, s in x.subs) else
                          "repealed" if any(p == point for p, _ in x.subs) else "noPoint")
                # An annex Fedlex publishes without points in its XML cannot be checked point by point.
                pt = point if x is None or x.subs else ""
                into[tgt].append((f"{ab} {site}", text, aid, pt, status))
                rows.append({"act": ab, "site": site, "text": text, "target": tgt, "annex": aid, "point": point,
                             "status": status if x is None or x.subs else "annexOnly"})
    L = ["-- Generated by tools/annex_refs.py from the Fedlex Akoma Ntoso XML. Do not edit by hand.",
         "import SwissLaw.Gen", "", "/-!", "# Citations into annexes", "",
         "Every citation of an annex point («Anhang 3 Ziffer 3.1», «Anhang 1 Ziffer 7 ERV») in the",
         "articles and annexes of the acts in force, by the act it cites, checked against that act's",
         "annexes. A point of an annex that Fedlex publishes without its points in the XML is",
         "checked as the annex alone.", "-/", "", "namespace SwissLaw.Gen.AnnexRefs", "open SwissLaw.Fedlex", ""]
    for tgt in sorted(into):
        ident = g.lean_ident(tgt)
        rs = into[tgt]
        L.append(f"def into{ident} : List AnnexRef := [")
        for k, (site, text, aid, pt, _) in enumerate(rs):
            L.append(f"  ⟨{g.lstr(site)}, {g.lstr(text)}, {g.lstr(aid)}, {g.lstr(pt)}⟩" + ("," if k < len(rs) - 1 else ""))
        L.append("]")
        bad = [(site, text) for site, text, _, _, st in rs if st != "ok"]
        L += [f"theorem into{ident}_faults : annexFaults SwissLaw.Gen.{ident}.act into{ident} = "
              f"[{', '.join(f'({g.lstr(s)}, {g.lstr(t)})' for s, t in bad)}] := by", "  decide +kernel", ""]
    L += ["end SwissLaw.Gen.AnnexRefs", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    with open(ROOT / "results" / "annex-refs.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "site", "text", "target", "annex", "point", "status"])
        w.writeheader()
        w.writerows(rows)
    checked = [r for r in rows if r["status"] != "notChecked"]
    faults = [r for r in checked if r["status"] not in ("ok", "annexOnly")]
    print(f"annex_refs: {len(rows)} annex citations; {len(checked)} into the project's acts checked "
          f"({sum(1 for r in checked if r['status'] == 'annexOnly')} by the annex alone), {len(faults)} fail; "
          f"not checked: {dict(other)}")
    for r in faults:
        print(f"annex_refs: {r['act']} {r['site']}: «{r['text']}» → {r['target']} {r['annex']} Ziff. {r['point']}: {r['status']}")


if __name__ == "__main__":
    main()
