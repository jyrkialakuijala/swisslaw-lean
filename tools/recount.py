#!/usr/bin/env python3
"""An independent recount of the structural layer.

The generator (tools/generate.py) walks the Akoma Ntoso tree with ElementTree.
This script does not share any of its code: it scans the raw XML text with
regular expressions for the eId attributes of <article> and <paragraph>
elements, and the plain-text sources/ for article headings, and compares
the counts with docs/data/structure.json. Every disagreement must be
explained in VERIFICATION.md.

  python3 -I tools/recount.py
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex"


def span(label):
    """How many articles a heading like «Art. 19–22», «Art. 46 und 47» or
    «Art. 158a–158e» stands for; counted here without the generator's code."""
    label = " ".join(label.split())
    m = re.match(r"Art\.?\s*(\d+)([a-z]?)\s*(?:–|-|und)\s*(\d+)([a-z]?)\b", label)
    if not m:
        return 1
    a, sa, b, sb = int(m.group(1)), m.group(2), int(m.group(3)), m.group(4)
    if " und " in label:
        return 2
    if a == b:  # 18–18c, 158a–158e
        return ord(sb) - (ord(sa) if sa else ord("a") - 1) + 1
    return b - a + 1


def main():
    structure = json.loads((ROOT / "docs" / "data" / "structure.json").read_text())["acts"]
    rows, bad = [], 0
    for act in structure:
        ab = act["abbrev"]
        xml = (CACHE / f"{ab}.xml").read_text(encoding="utf-8")
        body = xml.split("<body", 1)[1].split("</body>", 1)[0]
        art_xml = len(set(re.findall(r'<article\b[^>]*\beId="(art_[^"]+)"', body)))
        labels = [re.sub(r"<[^>]+>", "", n) for n in re.findall(r"<article\b[^>]*>\s*<num>(.*?)</num>", body, re.S)]
        expanded = sum(span(n.split("\n")[0]) for n in labels)
        # numbered paragraphs: a <paragraph> whose <num> starts with a digit
        par_xml = len(re.findall(r"<paragraph\b[^>]*>\s*<num>\s*(?:<[^>]+>\s*)*\d", body))
        txt = next((ROOT / "sources").glob(f"SR-*-{ab}-de-*.txt")).read_text(encoding="utf-8")
        txt = txt.split("\nAnhang", 1)[0]
        art_txt = len(re.findall(r"(?m)^Art\.\s*\S+", txt))
        gen_elems = len({a["id"].split("-")[0] for a in act["articles"]})
        gen_arts = len(act["articles"])
        gen_pars = sum(1 for a in act["articles"] for p, _ in a["subs"] if "/" not in p and p[:1].isdigit())
        rows.append((ab, art_xml, art_txt, expanded, gen_arts, par_xml, gen_pars))
    print(f"{'act':10} {'<article>':>9} {'text Art.':>9} {'expanded':>9} {'generated':>9}   {'<paragraph>':>11} {'generated Abs.':>14}")
    for ab, ax, at, ex, ga, px, gp in rows:
        flag = ("" if ax == at else "  text≠xml") + ("" if ex == ga else "  ARTICLES DIFFER") + ("" if px == gp else "  Abs. differ")
        print(f"{ab:10} {ax:9} {at:9} {ex:9} {ga:9}   {px:11} {gp:14}{flag}")
        bad += ex != ga
    out = {r[0]: dict(zip(["articleElements", "articleHeadingsInText", "expandedArticles", "generatedArticles",
                           "paragraphElements", "generatedParagraphs"], r[1:])) for r in rows}
    (ROOT / "results" / "recount.json").write_text(json.dumps(out, indent=1) + "\n")
    print(f"recount: {len(rows)} acts; independently expanded article count differs from the generator in {bad}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
