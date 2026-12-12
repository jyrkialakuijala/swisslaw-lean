#!/usr/bin/env python3
"""The structure of an act from Fedlex's PDF/A, for versions published without XML.

  python3 -I tools/pdf_structure.py FILE.pdf     print the articles and subdivisions found

Fedlex publishes XML only for recent consolidations. Older ones, and repealed acts, exist as
PDF/A. Their layout is regular: «Art. 3a» starts an article; a paragraph number is a small
raised figure at the start of a line («¹ Wem es …»); letters «a.» and items «1.» are indented
under it; footnote markers are small raised figures glued to the word before them («Art. 3a¹¹»);
the footnotes themselves, the running heads and the page numbers are set in a smaller size.

`pdftotext -bbox` gives every word with its box. Words about as high as the body text are
text; smaller ones are paragraph numbers (first on their line), footnote markers (digits
glued to the word before: dropped) or Latin suffixes («a^bis»: kept). Lines made only of small
words are footnotes or running heads and are dropped. The result has the shape of
`generate.parse_act`: articles with their subdivisions and words.
"""
import html, pathlib, re, subprocess, sys
from collections import Counter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

WORD = re.compile(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</word>')
SUFFIX = "|".join(g.SUFFIXES)


def words(pdf):
    out = subprocess.run(["pdftotext", "-bbox", str(pdf), "-"], capture_output=True, text=True, check=True).stdout
    pages = []
    for page in out.split("<page ")[1:]:
        pages.append([(float(a), float(b), float(c), float(d), html.unescape(t)) for a, b, c, d, t in WORD.findall(page)])
    return pages


def lines(pdf):
    """Text lines of the body: [(x of the first word, [(word, small)])]."""
    pages = words(pdf)
    heights = Counter(round(w[3] - w[1], 1) for p in pages for w in p)
    body = heights.most_common(1)[0][0]
    out = []
    for p in pages:
        rows = {}
        for w in p:
            # Raised figures share the top of the line, not its baseline.
            key = next((k for k in rows if abs(k - w[1]) < 2.0), w[1])
            rows.setdefault(key, []).append(w)
        for y in sorted(rows):
            ws = sorted(rows[y])
            small = [(w[3] - w[1]) < 0.8 * body for w in ws]
            if all((w[3] - w[1]) < 0.95 * body for w in ws):
                continue                     # footnotes (set smaller), running heads, page numbers
            toks = []
            for k, (w, s) in enumerate(zip(ws, small)):
                glued = k > 0 and w[0] - ws[k - 1][2] < 0.6
                if s and glued and re.fullmatch(r"\d+", w[4]):
                    continue                 # a footnote marker
                if s and glued and re.fullmatch(SUFFIX, w[4]) and toks:
                    toks[-1] = (toks[-1][0] + w[4], toks[-1][1])   # «a» + «bis»
                    continue
                toks.append((w[4], s and k == 0))
            if toks:
                out.append((ws[0][0], toks))
    return out


ART = re.compile(r"^Art\.\s*(\d+[a-z]*(?:" + SUFFIX + r")?)$")
LETTER = re.compile(r"^([a-z](?:" + SUFFIX + r")?)\.$")
MONTH = r"(?:Jan|Feb|März|Apr|Mai|Juni|Juli|Aug|Sept|Okt|Nov|Dez)"
ITEM = re.compile(r"^(\d+(?:" + SUFFIX + r")?)\.$")


def dehyphenate(text):
    """«Ban- ken» → «Banken»: a word split at a line end. «Ein- und Ausfuhr» keeps its hyphen."""
    return re.sub(r"(?<=[a-zäöüß])- (?!(?:und|oder|bis|sowie|noch|als)\b)(?=[a-zäöüß])", "", text)


def parse(pdf):
    """Articles (generate.Article) with subdivisions and words, from a Fedlex PDF."""
    arts, cur, para, letter, x_letter = [], None, "", "", None
    text = []

    def flush():
        if cur is not None and text:
            cur.texts.append(((para + ("/" + letter if letter else "")).strip("/"), dehyphenate(g.norm_space(" ".join(text))), ""))
        text.clear()

    def add(path):
        if path and path not in [p for p, _ in cur.subs]:
            cur.subs.append((path, "inForce"))

    for x, toks in lines(pdf):
        first = toks[0][0]
        rng = re.fullmatch(r"(\d+)([a-z]?)[–-](\d+)([a-z]?)", toks[1][0]) if first == "Art." and len(toks) >= 2 else None
        if rng:
            # «Art. 127–129», «Art. 158a–158e»: a repealed range, one article each.
            flush()
            lo, la, hi, ha = int(rng.group(1)), rng.group(2), int(rng.group(3)), rng.group(4)
            ids = ([f"{lo}{chr(c)}" for c in range(ord(la), ord(ha) + 1)] if la and ha and lo == hi
                   else [str(n) for n in range(lo, hi + 1)])
            for i in ids:
                art = g.Article(i)
                art.status = "repealed"
                arts.append(art)
            cur, para, letter, x_letter = None, "", "", None
            continue
        if first == "Art." and len(toks) >= 2 and ART.match("Art. " + toks[1][0]):
            flush()
            cur = g.Article(ART.match("Art. " + toks[1][0]).group(1))
            arts.append(cur)
            para, letter, x_letter = "", "", None
            rest = toks[2:]
            if rest:
                text.append(" ".join(t for t, _ in rest))
            continue
        if cur is None:
            continue
        if toks[0][1] and re.fullmatch(r"\d+(?:" + SUFFIX + r")?", first):
            flush()
            para, letter, x_letter = first, "", None
            add(para)
            toks = toks[1:]
        elif LETTER.match(first):
            flush()
            letter, x_letter = LETTER.match(first).group(1), x
            add((para + "/" + letter).strip("/"))
            toks = toks[1:]
        elif ITEM.match(first) and letter and x_letter is not None and x > x_letter + 3 \
                and not (len(toks) > 1 and re.match(MONTH, toks[1][0])):   # «25. Juni 1982» is a date
            flush()
            add(f"{para}/{letter}/{ITEM.match(first).group(1)}".strip("/"))
            toks = toks[1:]
        text.append(" ".join(t for t, _ in toks))
    flush()
    for a in arts:
        body = " ".join(w for _, w, _ in a.texts).strip()
        if body in ("", "…", "Aufgehoben") or re.fullmatch(r"(?:Aufgehoben|…)\s*", body):
            a.status = "repealed"
        for k, (p, w, _) in enumerate(a.texts):
            if re.fullmatch(r"(?:…|Aufgehoben)\.?", w.strip()):
                a.subs = [(q, "repealed" if q == p else s) for q, s in a.subs]
    # An article printed twice (a table of contents, a repealed range) keeps its first.
    seen, out = set(), []
    for a in arts:
        if a.id not in seen:
            seen.add(a.id)
            out.append(a)
    return out


if __name__ == "__main__":
    for a in parse(sys.argv[1]):
        print(a.id, a.status, [p for p, _ in a.subs])
