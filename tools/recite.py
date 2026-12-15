#!/usr/bin/env python3
"""A second, independent reading of the citations within each act
(HazardAnalysis.md: an independent witness).

  python3 -I tools/recite.py [--verbose]

The generator (tools/generate.py) resolves citations from the tokens of the
Fedlex XML. This reads the rendered texts in sources/ instead, with its own
patterns and no code shared with the generator, and compares, article by
article, which articles of the same act each article cites. A citation counts
as internal when no act follows it: no abbreviation («BankG», «GwV-FINMA»), no
«des …gesetzes», «der …verordnung» or similar.

Every disagreement is listed in results/recite.csv. This witness is cruder
than the generator; a disagreement is a place to look, not a verdict. Ranges
(«Artikeln 31–40») are compared by their ends.
"""
import csv, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LATIN = r"(?:bis|ter|quater|quinquies|sexies|septies|octies|novies|decies)"
NUM = r"\d+(?:[a-z]?" + LATIN + r"|[a-z])?(?![a-z])"
CITE = re.compile(r"\b(?:Art\.|Artikel[ns]?)\s+(" + NUM + r"(?:\s*(?:,|–|-|und|oder|bis|sowie)\s*" + NUM + r")*)")
# What may follow the numbers before the act would be named.
DETAIL = re.compile(r"\s*(?:(?:Abs\.|Absatz|Absätze|Abs|Bst\.|Buchstaben?|Ziff\.|Ziffern?|Satz|Sätze)\s*"
                    r"\w+(?:\s*(?:,|–|-|bis|und|oder)\s*(?:\d{1,2}(?:bis|ter|quater)?|[a-z]{1,2}|[a-z]{1,2}\d)(?![\w]))*"
                    r"\s*)*(?:ff\.\s*)?")
# A list that goes on after the details: «Artikel 24 Absätze 2–5 und 24a–28a».
MORE = re.compile(r"\s*(?:,|und|oder|sowie)\s*(" + NUM + r"(?:\s*(?:–|-|bis)\s*" + NUM + r")?)(?=[\s,;.)])")
EXTERNAL = re.compile(r"^\s*(?:"
                      r"[A-ZÄÖÜ][\w-]*[A-ZÄÖÜ][\w-]*"      # an abbreviation: BankG, OR, GwV-FINMA
                      r"|(?:des|der|eines|einer)\s+(?!vorliegenden|gleichen|dies)[A-ZÄÖÜ]\w*"  # des Bankengesetzes
                      r"|(?:des|der)\s+(?!vorliegenden|gleichen|dies)\w+en\s+[A-ZÄÖÜ]"   # der Eidgenössischen …
                      r"|(?:des|der)\s+(?:Bundesgesetzes|Verordnung|Gesetzes)\b(?!\s*\))"
                      r")")
ARTICLE = re.compile(r"^Art\.\s+(" + NUM + r")\b")
MONTHS = {m: i for i, m in enumerate("Januar Februar März April Mai Juni Juli August September Oktober November "
                                     "Dezember".split(), 1)}


def text_file(ab):
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    files = sorted((ROOT / "sources").glob(f"SR-{acts[ab]['sr']}-{ab}-de-*.txt"))
    return files[-1] if files else None


def witness(path):
    """{citing article: set of cited article numbers}, internal only."""
    out, art, block, seen = {}, None, "", set()
    for line in path.read_text(encoding="utf-8").splitlines():
        # The OR's blocks of final provisions number their articles afresh: an article under
        # «Schlussbestimmungen der Änderung vom 23. März 1962» is «3 SchlB 23.3.1962», under
        # «Schlussbestimmungen zum XXVI. Titel» «2 SchlB XXVI» (read here on its own, not with the
        # generator's code). Only once a number repeats: elsewhere the numbers run on.
        h = re.match(r"(?:Schluss- und Übergangs|Schluss|Übergangs)bestimmungen? (?:des|der|zur|zum|zu)\b(.*)", line)
        if h and not line.endswith((".", ":", ";")) and len(line) < 160:
            d = re.search(r"(\d+)\. (\w+) (\d{4})", h.group(1))
            t = re.search(r"\b([IVXL]+)\b", h.group(1))
            month = MONTHS.get(d.group(2)) if d else None
            block = f"SchlB {int(d.group(1))}.{month}.{d.group(3)}" if month else f"SchlB {t.group(1)}" if t else block
            continue
        m = ARTICLE.match(line)
        if m:
            art = m.group(1)
            if block and (art in seen or any(" SchlB " in a for a in out)):
                art = f"{art} {block}"
            seen.add(m.group(1))
            continue
        if art is None:
            continue
        for c in CITE.finditer(line):
            nums = re.findall(NUM, c.group(1))
            rest = line[c.end():]
            while True:
                d = DETAIL.match(rest)
                had_detail = d.end() > 0 and bool(d.group(0).strip())
                rest = rest[d.end():]
                m2 = MORE.match(rest)
                if not m2:
                    break
                more = re.findall(NUM, m2.group(1))
                # After «Absatz 1», «und 3» is a paragraph; an article must look like one.
                if had_detail and not any(re.match(r"\d+[a-z]", n) or int(re.match(r"\d+", n).group(0)) > 15
                                          for n in more) and not re.match(r"\s*(?:Abs\.|Absatz)", rest[m2.end():]):
                    break
                nums += more
                rest = rest[m2.end():]
            if EXTERNAL.match(rest):
                continue
            for n in nums:
                out.setdefault(art, set()).add(n)
    return out


def generator(structure, ab):
    out = {}
    for a in structure:
        if a["abbrev"] == ab:
            for c in a["citations"]:
                out.setdefault(c["site"].split("/")[0], set()).add(c["art"])
    return out


def main():
    verbose = "--verbose" in sys.argv
    structure = json.loads((ROOT / "docs" / "data" / "structure.json").read_text())["acts"]
    rows, agree, total = [], 0, 0
    for a in structure:
        ab = a["abbrev"]
        p = text_file(ab)
        if not p:
            continue
        w, g = witness(p), generator(structure, ab)
        order = [x["id"] for x in a["articles"]]
        for art in sorted(w.keys() | g.keys(), key=lambda x: order.index(x) if x in order else 10 ** 6):
            ws, gs = w.get(art, set()), g.get(art, set())
            total += 1
            # A generator citation inside a range the witness saw by its ends is no disagreement.
            ends = sorted((order.index(n) for n in ws if n in order))
            inside = {n for n in gs - ws if n in order and ends and ends[0] <= order.index(n) <= ends[-1]}
            only_w, only_g = sorted(ws - gs), sorted(gs - ws - inside)
            if only_w or only_g:
                rows.append({"act": ab, "article": art, "witnessOnly": " ".join(only_w),
                             "generatorOnly": " ".join(only_g)})
            else:
                agree += 1
    with open(ROOT / "results" / "recite.csv", "w", newline="", encoding="utf-8") as f:
        wr = csv.DictWriter(f, ["act", "article", "witnessOnly", "generatorOnly"])
        wr.writeheader()
        wr.writerows(rows)
    if verbose:
        for r in rows:
            print(r)
    print(f"recite: {total} citing articles; the independent reading agrees with the generator on {agree}, "
          f"differs on {len(rows)} (results/recite.csv)")


if __name__ == "__main__":
    main()
