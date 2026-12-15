#!/usr/bin/env python3
"""Render the plain German text of an act from its Fedlex Akoma Ntoso XML.

Headings, articles, paragraphs, letters and numbers are kept, with their
designations (superscript suffixes such as «bis» included). Footnotes are left
out. Annexes follow the body, tables one row per line. Writes sources/SR-<sr>-<abbrev>-de-<version>.txt for each act named.

Usage: python3 -I tools/totext.py ABBREV [ABBREV ...]
"""
import json, pathlib, sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from generate import A, CACHE, ROOT, norm_space, stranded_suffix, text_without_notes  # noqa: E402

BLOCK = {"title", "chapter", "subchapter", "section", "subsection", "part", "level", "article", "paragraph",
         "item", "subdivision", "listIntroduction", "p", "heading", "num", "subheading", "tr"}


def render(elem, out, prefix=""):
    tag = elem.tag.replace(A, "")
    if tag == "authorialNote":
        return
    # «proviso» and «transitional»: the final and transitional provisions of an amendment
    # («Schlussbestimmungen der Änderung vom 11. März 1971»); «unknown»: a title Fedlex inserted
    # later («4a. Titel», KKV-FINMA). Without their headings their paragraphs ran on from the
    # article before (found by tools/second_rendering.py against Fedlex's HTML).
    # «subchapter»: «Erster Unterabschnitt: Allgemeine Bestimmungen» (VStrR, between Abschnitt and the
    # marginal levels).
    if tag in ("title", "chapter", "subchapter", "section", "subsection", "part", "level", "book",
               "proviso", "transitional", "unknown"):
        num = elem.find(A + "num")
        head = elem.find(A + "heading")
        line = " ".join(norm_space("".join(text_without_notes(x)))
                        for x in (num, head) if x is not None)
        if line:
            out.append("")
            out.append(line)
        for c in elem:
            if c.tag not in (A + "num", A + "heading"):
                render(c, out)
        return
    if tag == "article":
        num = elem.find(A + "num")
        head = elem.find(A + "heading")
        parts = [norm_space("".join(text_without_notes(x))) for x in (num, head) if x is not None]
        stranded = stranded_suffix(elem)
        if stranded and num is not None and head is not None:
            # «Art. 126z» + «tredeciesWesentliche Mängel» → «Art. 126ztredecies Wesentliche Mängel»
            parts = [parts[0] + stranded, norm_space(parts[1].removeprefix(stranded))]
        line = " ".join(parts)
        out.append("")
        out.append(line)
        for c in elem:
            if c.tag not in (A + "num", A + "heading"):
                render(c, out)
        return
    if tag in ("paragraph", "item", "subdivision"):
        num = elem.find(A + "num")
        label = norm_space("".join(text_without_notes(num))) if num is not None else ""
        words = []
        nested = []
        for c in elem:
            if c.tag == A + "num":
                continue
            if c.tag == A + "heading":
                out.append(norm_space("".join(text_without_notes(c))))
                continue
            nested.append(c)
        first = True
        for c in nested:
            if c.tag in (A + "content",) or c.tag == A + "p":
                kids = list(c) if c.tag == A + "content" else [c]
                for k in kids:
                    if k.tag == A + "table":
                        # A table in an article (APV-FINMA Art. 30): one row per line, «a | b».
                        for tr in k.iter(A + "tr"):
                            cells = [norm_space("".join(text_without_notes(c))) for c in tr
                                     if c.tag in (A + "td", A + "th")]
                            if any(cells):
                                out.append(" | ".join(cells))
                        continue
                    if k.tag == A + "blockList":
                        at = len(out)
                        render(k, out)
                        if first and label and len(out) > at:
                            out[at] = label + " " + out[at]
                            first = False
                    else:
                        t = norm_space("".join(text_without_notes(k)))
                        if t:
                            out.append((label + " " if first and label else "") + t)
                            first = False
            else:
                at = len(out)
                render(c, out)
                if first and label and len(out) > at:
                    out[at] = label + " " + out[at]
                    first = False
        if first and label:
            out.append(label)
        return
    if tag == "listIntroduction":
        t = norm_space("".join(text_without_notes(elem)))
        if t:
            out.append(t)
        return
    if tag == "subheading":
        t = norm_space("".join(text_without_notes(elem)))
        if t:
            out.append(t)
        return
    for c in elem:
        render(c, out)


def render_annex(elem, out):
    """An annex: headings, paragraphs and tables (one row per line, cells «a | b»)."""
    tag = elem.tag.replace(A, "")
    if tag == "authorialNote":
        return
    if tag == "tr":
        cells = [norm_space("".join(text_without_notes(c))) for c in elem
                 if c.tag in (A + "td", A + "th")]
        if any(cells):
            out.append(" | ".join(cells))
        return
    if tag in ("paragraph", "item", "subdivision", "article", "blockList"):
        render(elem, out)
        return
    if tag in ("p", "heading", "num", "subheading", "docTitle", "docNumber", "listIntroduction"):
        if not any(c.tag in (A + "table", A + "blockList", A + "p") for c in elem):
            t = norm_space("".join(text_without_notes(elem)))
            if t:
                out.append(t)
            return
    for c in elem:
        render_annex(c, out)


def render_text(act, xml):
    """The plain text of an act's version, as kept under sources/."""
    root = ET.parse(xml).getroot()
    ab = act["abbrev"]
    out = [f"{act['title']} ({ab}), SR {act['sr']}",
           f"Consolidated version of {act['version']}, rendered from the Fedlex Akoma Ntoso XML",
           f"(https://fedlex.data.admin.ch/eli/cc/{act['eli']}). Footnotes omitted."]
    preface = root.find(f".//{A}preface")
    if preface is not None:
        out.append("")
        for p in preface.iter(A + "p"):
            t = norm_space("".join(text_without_notes(p)))
            if t:
                out.append(t)
    pre = root.find(f".//{A}preamble")
    if pre is not None:
        out.append("")
        for p in pre.iter(A + "p"):
            t = norm_space("".join(text_without_notes(p)))
            if t:
                out.append(t)
    render(root.find(f".//{A}body"), out)
    comps = root.find(f".//{A}components")
    if comps is not None:
        for comp in comps:
            out.append("")
            render_annex(comp, out)
    return "\n".join(out).strip() + "\n"


def main(abbrevs):
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    for ab in abbrevs:
        act = acts[ab]
        text = render_text(act, CACHE / f"{ab}.xml")
        dest = ROOT / "sources" / f"SR-{act['sr']}-{ab}-de-{act['version'].replace('-', '')}.txt"
        dest.write_text(text, encoding="utf-8")
        print(f"{dest.relative_to(ROOT)}: {len(text)} bytes")

if __name__ == "__main__":
    main(sys.argv[1:])
