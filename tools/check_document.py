#!/usr/bin/env python3
"""Check the legal citations in a document: a policy, a procedure, a contract, a memo.

  python3 -I tools/check_document.py DOCUMENT... [--all] [--ocr] [--csv FILE] [--json FILE] [--html FILE] [--annotate DIR]
  python3 -I tools/check_document.py --selftest       the invented example in data/document-example

Reads PDF (with pdftotext; pages without a text layer are named, and read by OCR with --ocr
when tesseract is installed), Word (.docx, body and footnotes), PowerPoint (.pptx, slides and
speaker notes), Excel (.xlsx, every text cell), HTML (.html, .htm: one unit per
block element) and text (.txt; .md with link targets, code marks, emphasis and table pipes
removed).
Every citation «Art. 42b Abs. 1 BankV», «Artikel 3 des Geldwäschereigesetzes»,
«GwG Art. 6» and every FINMA circular «FINMA-RS 2015/2» is read with the parser
and the SR index of the acts (tools/generate.py, tools/enrich.py) and checked against:

  - the law in force (tools/acts.json): does the provision exist and is it in force?
  - the law on each date of tools/upcoming.json (1 January 2027, 1 January 2029): does it
    still exist then, and is its wording changed?
  - FINMA's circulars in force (data/circulars.json), and those repealed on those dates.

Reported for each citation that needs a look:

  fails now        the article or subdivision does not exist or is repealed today
                   (with the last version, of those cached, in which it resolved)
  fails <date>     it resolves today but not on a date ahead (the first is given)
  reworded <date>  it resolves throughout but its wording changes (the first date is given)
  paragraph omitted «Art. 2 Bst. e» where the letter sits in a paragraph (Art. 2 Abs. 1 Bst. e):
                   imprecise, not failing
  not yet in force it cites an act adopted but not yet in force
  earlier act      it names an earlier act of the same name («Bankenverordnung vom 17. Mai 1972»)
  unknown act      it names, by abbreviation, an act not in force (BEHG, VSB)
  quote differs    a quotation next to the citation («Art. 6 GwG: «…»», «„…“ (Art. 6 GwG)») is not in
                   the provision's text in force; where it is the text of another version, which
  circular         a FINMA circular that is not in force, or that is repealed on a date ahead;
                   for a margin number («FINMA-RS 2015/2 Rz 104–110») of one the FINMA
                   ordinances replace, the provisions that take it over (tools/concordance.py)

Citations of acts outside this project's set are counted, not checked. With --all,
every citation found is listed, including those that resolve and the articles no act
could be assigned to.

The parser reads German citations («Art./Artikel, Abs., Bst., Ziff.»). French and Italian ones
(«art. 5 al. 2 let. a LBA», «art. 3 cpv. 1 lett. b LBCR») are rewritten in German form first,
with the French and Italian abbreviations the Fedlex titles give, and reported in that form;
long names («de la loi sur les banques») are not read. English citations («Art. 5 para. 2 let. a
AMLA») likewise, with the short titles of Fedlex's English translations
(data/english-abbreviations.json).

The documents and the results stay on this machine: nothing is sent anywhere, and
--csv and --json refuse a path inside the repository (except .cache/), so that no
document's citations end up in a commit. Exit status 1 when a citation needs a look.
"""
import argparse, csv, json, pathlib, re, subprocess, sys, zipfile
from collections import Counter
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402
import upcoming as up_  # noqa: E402

ROOT = g.ROOT
W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
CIRCULAR = re.compile(r"(?<![\w-])(?:FINMA-RS|FINMA-Rundschreiben|Rundschreiben(?:\s+der\s+FINMA)?|RS(?:\s+FINMA)?)"
                      r"\s+(?:FINMA\s+)?(\d{2}|\d{4})\s*/\s*(\d{1,2})\b")
# «vormals FINMA-RS 08/23», «ersetzt das Rundschreiben 2008/7»: history, not a citation to check.
CIRCULAR_HISTORY = re.compile(r"\b(?:vormals|ehemals|ersetzt|ersetzte|aufgehoben|früher|Konkordanz|Verweise auf)\b[^.;]{0,200}$", re.I)
# «… wird das FINMA-Rundschreiben 2008/11 „Meldepflicht“ aufgehoben»: the repeal, after the number.
CIRCULAR_REPEAL = re.compile(r"^[^.;]{0,120}\b(?:aufgehoben|ersetzt)\b")
# An abbreviation right before the article: «GwG Art. 6», «BankV, Art. 42b».
PREFIX_ACT = re.compile(r"(?<![\wÄÖÜäöü-])([A-ZÄÖÜ][A-Za-zÄÖÜäöü]*[A-Z][A-Za-z]*(?:-[A-Z]+)?|BVV 2)\s*,?\s*$")
ABBREV_AFTER = re.compile(r"^\s*,?\s*(?:(?:des|der|dem|im|gemäss)\s+)?([A-ZÄÖÜ][A-Za-zÄÖÜäöü]*[A-Z](?:-[A-Z]+)?)(?![\wÄÖÜäöü-])")
# «FINMAG Art. 7 Abs. 1 Bst. b BankG Art. 24»: in a list of this form the abbreviation after a
# citation begins the next one.
NEXT_PREFIX = re.compile(r"^\s*[,;]?\s*(?:und\s+|sowie\s+)?([A-ZÄÖÜ][A-Za-zÄÖÜäöü]*[A-Z](?:-[A-Z]+)?|BVV 2)\s+(?:Art\.|Artikel)")


# ---------------------------------------------------------------------------
# Reading documents: [(location, text)]

def dehyphen(lines):
    s = ""
    for ln in lines:
        ln = ln.strip()
        if not ln:
            continue
        if s.endswith("-") and ln[:1].islower():
            s = s[:-1] + ln
        else:
            s = (s + " " + ln) if s else ln
    return g.norm_space(s)


OCR = {"on": False}      # --ocr: read pages without a text layer with tesseract (optional)
NO_TEXT = []             # (document, page) of the pages read neither from text nor by OCR


def ocr_page(path, no):
    """The text of one page by OCR: pdftoppm at 300 dpi, then tesseract in German."""
    import shutil
    import tempfile
    if not shutil.which("tesseract"):
        return None
    with tempfile.TemporaryDirectory() as d:
        subprocess.run(["pdftoppm", "-r", "300", "-f", str(no), "-l", str(no), "-png", str(path), f"{d}/p"],
                       check=True, capture_output=True)
        img = next(pathlib.Path(d).glob("p*.png"))
        r = subprocess.run(["tesseract", str(img), "-", "-l", "deu"], capture_output=True, text=True)
        return r.stdout if r.returncode == 0 else None


def read_pdf(path):
    # The reading order, not the layout: a page set in columns or sideways stays in order.
    out = subprocess.run(["pdftotext", str(path), "-"], capture_output=True, text=True, check=True).stdout
    pages = out.split("\f")
    if pages and not pages[-1].strip():
        pages = pages[:-1]                       # the form feed after the last page
    units = []
    for no, pg in enumerate(pages, 1):
        if len(pg.strip()) < 20:                 # a scanned page: no text layer
            text = ocr_page(path, no) if OCR["on"] else None
            if not text:
                NO_TEXT.append((path.name, no))
                continue
            pg = text
        # pdftotext joins a hyphen at the end of a line: «AVO-⏎FINMA» comes out «AVOFINMA».
        units.append((f"S. {no}", re.sub(r"(?<=[a-zäöüA-Z])FINMA\b", "-FINMA", dehyphen(pg.splitlines()))))
    return units


def docx_paragraphs(xml, label):
    root = ET.fromstring(xml)
    out, n = [], 0
    if label == "Fn.":
        # Each footnote: its id, then its paragraphs joined.
        for fn in root.iter(W + "footnote"):
            fid = fn.get(W + "id")
            if fid is None or int(fid) < 1:
                continue
            out.append((f"Fn. {fid}", g.norm_space(" ".join(_ptext(p) for p in fn.iter(W + "p")))))
        return out
    for p in root.iter(W + "p"):
        n += 1
        t = _ptext(p)
        if t.strip():
            out.append((f"{label} {n}", g.norm_space(t)))
    return out


def _ptext(p):
    parts = []
    for e in p.iter():
        if e.tag == W + "t" and e.text:
            parts.append(e.text)
        elif e.tag in (W + "tab", W + "br"):
            parts.append(" ")
        elif e.tag == W + "noBreakHyphen":
            parts.append("-")
    return "".join(parts)


def read_docx(path):
    out = []
    with zipfile.ZipFile(path) as z:
        names = set(z.namelist())
        out += docx_paragraphs(z.read("word/document.xml"), "Abs.")
        if "word/footnotes.xml" in names:
            out += docx_paragraphs(z.read("word/footnotes.xml"), "Fn.")
    return out


def read_text(path):
    out, start, buf = [], 1, []
    for no, ln in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if ln.strip():
            if not buf:
                start = no
            buf.append(ln)
        elif buf:
            out.append((f"Z. {start}", dehyphen(buf)))
            buf = []
    if buf:
        out.append((f"Z. {start}", dehyphen(buf)))
    return out


BLOCKS = {"p", "li", "td", "th", "dd", "dt", "blockquote", "pre", "caption", "figcaption",
          "h1", "h2", "h3", "h4", "h5", "h6", "div", "section", "article", "br", "tr"}


def read_html(path):
    """One unit per block element, numbered «Abs. n»; script and style left out."""
    from html.parser import HTMLParser

    class P(HTMLParser):
        def __init__(self):
            super().__init__(convert_charrefs=True)
            self.units, self.buf, self.skip = [], [], 0

        def flush(self):
            t = g.norm_space("".join(self.buf))
            if t:
                self.units.append(t)
            self.buf = []

        def handle_starttag(self, tag, attrs):
            if tag in ("script", "style", "head"):
                self.skip += 1
            elif tag in BLOCKS:
                self.flush()

        def handle_endtag(self, tag):
            if tag in ("script", "style", "head"):
                self.skip = max(0, self.skip - 1)
            elif tag in BLOCKS:
                self.flush()

        def handle_data(self, data):
            if not self.skip:
                self.buf.append(data)

    p = P()
    p.feed(path.read_text(encoding="utf-8", errors="replace"))
    p.close()
    p.flush()
    return [(f"Abs. {i}", t) for i, t in enumerate(p.units, 1)]


def markdown_plain(line):
    """«[Art. 5 BankV](https://…)» → «Art. 5 BankV»; `code`, **bold**, _italic_, table pipes and
    heading and list marks removed."""
    line = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", line)      # links and images: their text
    line = re.sub(r"<[^>]+>", " ", line)                             # inline HTML
    line = re.sub(r"`([^`]*)`", r"\1", line)
    line = re.sub(r"(\*\*|__|\*|(?<!\w)_(?=\S)|(?<=\S)_(?!\w))", "", line)
    line = re.sub(r"^\s{0,3}(?:#{1,6}\s+|>\s?|[-+]\s+|\d+\.\s+)", "", line)
    if re.match(r"^\s*\|?\s*:?-{3,}", line):                       # a table's separator row
        return ""
    return re.sub(r"\s*\|\s*", " ", line).strip()


def read_markdown(path):
    tmp = [markdown_plain(x) for x in path.read_text(encoding="utf-8", errors="replace").splitlines()]
    out, start, buf = [], 1, []
    for no, ln in enumerate(tmp, 1):
        if ln.strip():
            if not buf:
                start = no
            buf.append(ln)
        elif buf:
            out.append((f"Z. {start}", dehyphen(buf)))
            buf = []
    if buf:
        out.append((f"Z. {start}", dehyphen(buf)))
    return out


A_NS = "{http://schemas.openxmlformats.org/drawingml/2006/main}"
S_NS = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
R_NS = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"


def read_pptx(path):
    """One unit per slide («Folie n») and per speaker-notes page («Notiz n»), in slide order."""
    def text(xml):
        paras = ["".join(t.text or "" for t in p.iter(f"{A_NS}t")) for p in ET.fromstring(xml).iter(f"{A_NS}p")]
        return g.norm_space(" ".join(x for x in paras if x.strip()))

    num = lambda n: int(re.search(r"(\d+)\.xml$", n).group(1))
    out = []
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        for kind, pat in (("Folie", r"ppt/slides/slide\d+\.xml$"), ("Notiz", r"ppt/notesSlides/notesSlide\d+\.xml$")):
            for n in sorted((x for x in names if re.match(pat, x)), key=num):
                t = text(z.read(n))
                if t:
                    out.append((f"{kind} {num(n)}", t))
    return out


def read_xlsx(path):
    """One unit per non-empty text cell, labelled «sheet!A1»; numbers are left out."""
    out = []
    with zipfile.ZipFile(path) as z:
        names = set(z.namelist())
        shared = []
        if "xl/sharedStrings.xml" in names:
            shared = ["".join(t.text or "" for t in si.iter(f"{S_NS}t"))
                      for si in ET.fromstring(z.read("xl/sharedStrings.xml")).iter(f"{S_NS}si")]
        rels = {r.get("Id"): r.get("Target") for r in ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))}
        for sh in ET.fromstring(z.read("xl/workbook.xml")).iter(f"{S_NS}sheet"):
            target = rels.get(sh.get(f"{R_NS}id"), "")
            target = target.lstrip("/") if target.startswith("/") else "xl/" + target
            if target not in names:
                continue
            for c in ET.fromstring(z.read(target)).iter(f"{S_NS}c"):
                t = c.get("t")
                if t == "s":
                    v = c.find(f"{S_NS}v")
                    val = shared[int(v.text)] if v is not None and v.text else ""
                elif t == "inlineStr":
                    val = "".join(x.text or "" for x in c.iter(f"{S_NS}t"))
                elif t == "str":
                    v = c.find(f"{S_NS}v")
                    val = v.text if v is not None and v.text else ""
                else:
                    continue
                val = g.norm_space(val)
                if val:
                    out.append((f"{sh.get('name')}!{c.get('r')}", val))
    return out


def read_document(path):
    ext = path.suffix.lower()
    if ext == ".pdf":
        return read_pdf(path)
    if ext == ".docx":
        return read_docx(path)
    if ext == ".pptx":
        return read_pptx(path)
    if ext == ".xlsx":
        return read_xlsx(path)
    if ext in (".html", ".htm"):
        return read_html(path)
    if ext in (".md", ".markdown"):
        return read_markdown(path)
    if ext in (".txt", ".text"):
        return read_text(path)
    sys.exit(f"check_document: {path.name}: not a PDF, .docx, .pptx, .xlsx, HTML, Markdown or text file")


# ---------------------------------------------------------------------------
# Finding citations: [(location, text, act or None, how)]

def find_citations(units, names):
    """The citation groups in each unit, with the act each names: after it («Art. 6 GwG»,
    «Artikel 3 des Bankengesetzes»), before it («GwG Art. 6») or, for «Art. 3 und Art. 5
    GwG», through the chain."""
    found = []
    for loc, words in units:
        groups, pos = [], 0
        while True:
            m = g.ART_START.search(words, pos)
            if not m:
                break
            p = g.Parser(words, m.start(), lambda aid: None)
            if not p.group():
                pos = m.end()
                continue
            pos = p.end
            text = g.norm_space(words[m.start():p.end])
            rest = words[p.end:p.end + 80]
            if g.TITLE_FOLLOWS.match(rest):
                t = re.match(r"[^()]{0,300}\([^()]{1,60}\)", words[p.end:])
                if t and len(t.group(0)) > len(rest):
                    rest = t.group(0)
            before = words[max(0, m.start() - 40):m.start()]
            if en.HISTORICAL.match(rest):
                groups.append([loc, text, None, "historical"])
                continue
            dated = names.dated_other(rest)
            if dated:
                groups.append([loc, text, dated, "earlierAct"])
                continue
            pm = PREFIX_ACT.search(before)
            prefix = pm and (names.by_abbrev.get(pm.group(1)) or names.by_name.get(pm.group(1)))
            # An abbreviation right after the citation decides; an act named further on
            # («Art. 15 BEHG …, gemäss Art. 9 GwG») is not the one cited.
            am = ABBREV_AFTER.match(rest)
            if prefix and NEXT_PREFIX.match(rest):
                named = prefix
            elif am:
                named = names.by_abbrev.get(am.group(1)) or am.group(1)
            else:
                named = names.after(rest) if g.OTHER_ACT.match(rest) else None
            if isinstance(named, str) and prefix:
                # «FINMAG Art. 7 Abs. 1 Bst. b, 29 SRO …»: a heading after a list item.
                groups.append([loc, text, prefix, "before"])
            elif isinstance(named, str):
                groups.append([loc, text, named, "unknownAct"])
            elif named and prefix and prefix["sr"] != named["sr"]:
                # «GwG Art. 4 sowie Art. 56 Abs. 2 GwV-FINMA»: the first article is the GwG's,
                # the rest the GwV-FINMA's.
                k = g.ART_START.search(text, 1)
                if k:
                    groups.append([loc, text[:k.start()].rstrip(" ,;").rsplit(" ", 1)[0]
                                   if re.search(r"\s(?:und|sowie|oder|bzw\.)$", text[:k.start()].rstrip())
                                   else text[:k.start()].rstrip(" ,;"), prefix, "before"])
                    groups.append([loc, text[k.start():], named, "after"])
                else:
                    groups.append([loc, text, named, "after"])
            elif named:
                groups.append([loc, text, named, "after"])
            elif g.CHAIN.match(rest):
                groups.append([loc, text, None, "chain"])
            elif prefix:
                groups.append([loc, text, prefix, "before"])
            else:
                groups.append([loc, text, None, "none"])
        # A chained citation takes the act of the one it is joined to.
        nxt = None
        for grp in reversed(groups):
            if grp[3] == "chain":
                if nxt is not None:
                    grp[2], grp[3] = nxt[2], nxt[3]
                else:
                    grp[3] = "none"
            nxt = grp
        found += [tuple(x) for x in groups]
    return found


# ---------------------------------------------------------------------------
# French and Italian citations, rewritten in the German form the parser reads:
# «art. 5 al. 2 let. a LBA» → «Art. 5 Abs. 2 Bst. a GwG», «art. 3 cpv. 1 LBCR» → «Art. 3 Abs. 1 BankG».

# What the Fedlex texts do not state with the title.
FOREIGN_FIXED = {"Cst.": "BV", "Cost.": "BV", "CP": "StGB"}
_FOREIGN = {}


def foreign_abbreviations():
    """{French or Italian abbreviation: the German one}, from the titles of the French and Italian XML:
    «(Loi sur les banques, LB)», «Ordonnance … (OCré-FINMA) du …»."""
    if _FOREIGN:
        return _FOREIGN
    short = re.compile(r"^[A-ZÀ-Ý][\wÀ-ÿ]*(?:-[\wÀ-ÿ]+)*$")
    for a in json.loads((ROOT / "tools" / "acts.json").read_text()):
        for lang, until in (("FRA", " du "), ("ITA", " del ")):
            p = g.CACHE / f"{a['abbrev']}.{lang}.xml"
            if not p.exists():
                continue
            x = p.read_text(encoding="utf-8")
            i, j = x.find("<preface"), x.find("</preface>")
            t = re.sub(r"<authorialNote.*?</authorialNote>", "", x[i:j], flags=re.S)
            t = g.norm_space(re.sub(r"<[^>]+>", " ", t)).replace("\u2011", "-")
            for par in re.findall(r"\(([^()]*)\)", re.split(until + r"\d", t)[0]):
                cand = par.split(",")[-1].strip()
                if short.match(cand) and len(cand) <= 14:
                    _FOREIGN.setdefault(cand, a["abbrev"])
    for k, v in FOREIGN_FIXED.items():
        _FOREIGN.setdefault(k, v)
    # English: Fedlex's short titles of the English translations (data/english-abbreviations.json).
    e = json.loads((ROOT / "data" / "english-abbreviations.json").read_text())
    for k, v in {**e["fedlex"], **e["byHand"]}.items():
        _FOREIGN.setdefault(k, v)
    return _FOREIGN


F_NUM = r"\d+[a-z]?(?:bis|ter|quater|quinquies|sexies|septies|octies|novies|decies)?"
F_UNIT = {"al.": "Abs.", "alinéa": "Abs.", "alinéas": "Abs.", "cpv.": "Abs.", "capoverso": "Abs.", "capoversi": "Abs.",
          "let.": "Bst.", "lettre": "Bst.", "lettres": "Bst.", "lett.": "Bst.", "lettera": "Bst.", "lettere": "Bst.",
          "ch.": "Ziff.", "chiffre": "Ziff.", "chiffres": "Ziff.", "n.": "Ziff.", "numero": "Ziff.", "numeri": "Ziff.",
          "para.": "Abs.", "paras.": "Abs.", "paragraph": "Abs.", "paragraphs": "Abs.", "letter": "Bst.",
          "letters": "Bst.", "no.": "Ziff.", "number": "Ziff."}
F_UNITS = "|".join(re.escape(k) for k in sorted(F_UNIT, key=len, reverse=True))
F_SPAN = re.compile(
    r"(?<![\wÀ-ÿ])(?:art\.|artt\.|articles?|articol[oi]|Arts?\.|Articles?)\s*" + F_NUM +
    r"(?:(?:\s*,\s*|\s+(?:et|e|and)\s+|\s+)(?:(?:" + F_UNITS + r")\s*)?(?:" + F_NUM + r"|[a-z](?:bis|ter|quater)?)(?![\wÀ-ÿ]))*"
    r"(?P<tail>\s*,?\s*(?:(?:de la|du|des|de l’|della|del|dello|dell’|of the|of)\s*)?(?P<abbr>[A-ZÀ-Ý][\wÀ-ÿ.-]*))?")


def from_french_italian(words):
    """The French and Italian citations of a text in German form; the rest unchanged. A citation
    whose act is not one of the project's (by its French or Italian abbreviation) is left as it is."""
    names = foreign_abbreviations()

    def de(m):
        ab = m.group("abbr")
        ab = ab.rstrip(".") if ab and ab not in names and ab.rstrip(".") in names else ab
        if not ab or ab not in names:
            return m.group(0)
        body = m.group(0)[:m.start("tail") - m.start()] if m.group("tail") else m.group(0)
        out = re.sub(r"^(?:art\.|artt\.|articles?|articol[oi]|Arts?\.|Articles?)\s*", "Art. ", body)
        out = re.sub(r"(?<![\wÀ-ÿ])(" + F_UNITS + r")(?=\s|\d|$)", lambda u: F_UNIT[u.group(1)], out)
        out = re.sub(r"\s+(?:et|e|and)\s+", " und ", out)
        return out + " " + names[ab]
    return F_SPAN.sub(de, words)


EXAMPLE = ROOT / "data" / "document-example"
HEAD = ["document", "at", "text", "act", "article", "path", "finding", "detail"]


def check(documents):
    """([(document, at, text, act, article, path, finding, detail)], tally, dates)."""
    acts, up = up_.load()
    steps = up_.worlds(acts, up)     # [(step, ns, world before, world after, acts changed)]
    dates = [st["date"] for st, *_ in steps]
    last = steps[-1][3]
    ours = {a["sr"]: a["abbrev"] for a in last.acts}
    new_on = {n["abbrev"]: st["date"] for st, *_ in steps for n in st["new"]}
    parsed = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts}
    history = {a["abbrev"]: None for a in acts}
    names = en.Names(last.index)
    circs = {c["id"]: c for c in json.loads((ROOT / "data" / "circulars.json").read_text())}
    repealed = {c["id"]: {**c, "date": st["date"]} for st, *_ in steps for c in st.get("repealedCirculars", [])}

    def last_resolved(ab, target, sub):
        if history[ab] is None:
            a = next(x for x in acts if x["abbrev"] == ab)
            history[ab] = [(v, g.parse_act(f)) for v, f in g.earlier_versions(a)]
        found = ""
        for ver, arts in history[ab]:
            if not en.check_into(arts, target, sub)[2]:
                found = ver
        return found

    def paragraph_omitted(arts, target, sub):
        """«Art. 2 Bst. e» where the letters sit in paragraphs: the paragraphs that have the letter."""
        a = next((x for x in arts if x.id == target), None)
        if a is None or not re.fullmatch(r"[a-z]\w*", sub or ""):
            return []
        return [p.split("/")[0] for p, st in a.subs if p.count("/") == 1 and p.split("/")[1] == sub]

    def wording(arts, art, path):
        a = next((x for x in arts if x.id == art), None)
        if a is None:
            return None
        return " ".join(w for q, w, _ in a.texts if not path or q == path or q.startswith(path + "/"))

    def suggestion(old_words, candidates):
        """The subdivision of the acts `candidates` [(act, arts)] whose wording (with what it contains)
        is closest to `old_words`, by the matcher of tools/moves.py (at least 0.7), as «Art. 71b
        Abs. 1 Bst. d ERV (0.98)»; None below that or for a wording under 40 characters."""
        import moves as mv
        from textchecks import cite
        if not old_words or len(old_words) < 40:
            return None
        x = mv.norm(old_words)
        best = (0.0, "", "", "")
        for ab_, arts in candidates:
            for a in arts:
                if a.status != "inForce":
                    continue
                for q in [""] + [q for q, _, _ in a.texts if q]:
                    w = wording([a], a.id, q)
                    if w and abs(len(w) - len(old_words)) < max(len(w), len(old_words)) * 0.5:
                        r = mv.ratio(x, mv.norm(w))
                        if r > best[0]:
                            best = (r, ab_, a.id, q)
        if best[0] < mv.THRESHOLD:
            return None
        return f"{cite(best[2], best[3])} {best[1]} ({best[0]:.2f})"

    def quote_check(words, text, ab, cur, later, target, sub):
        """A quotation next to the citation, against the cited provision: None when there is none,
        "" when it is in the text in force, else where it stands (an earlier or a later version)."""
        q = quotation(words, text)
        if q is None:
            return None
        frags = [qnorm(x) for x in re.split(r"\[?(?:…|\.\.\.)\]?", q) if len(x.split()) >= 3]
        if not frags:
            return None
        def holds(arts):
            w = wording(arts, target, sub) if arts is not None else None
            return w is not None and all(f in qnorm(w) for f in frags)
        if holds(cur):
            return ""
        for d, arts in later:
            if holds(arts):
                return f"the quotation is the text of {d}, not the text in force"
        if history[ab] is None:
            last_resolved(ab, target, sub)
        for ver, arts in reversed(history[ab] or []):
            if holds(arts):
                return f"the quotation is the text of the version of {ver}, not the text in force"
        return "the quotation is not in the cited provision, in force or in a cached version"

    rows = []    # document, at, text, act, article, path, finding, detail
    tally = Counter()
    for doc in documents:
        units = [(loc, from_french_italian(t)) for loc, t in read_document(doc)]
        unit_words = dict(units)
        for loc, text, act, how in find_citations(units, names):
            if how in ("none", "historical"):
                tally[how] += 1
                rows.append((doc.name, loc, text, "", "", "", how, ""))
                continue
            if how == "unknownAct":
                tally["unknownAct"] += 1
                rows.append((doc.name, loc, text, act, "", "", "unknownAct",
                             f"«{act}» names no Swiss federal act in force"))
                continue
            if how == "earlierAct":
                named, current = act
                tally["earlierAct"] += 1
                rows.append((doc.name, loc, text, current["abbrev"] or current["short"], "", "", "earlierAct",
                             f"names «{named}», not the act in force ({current['title']})"))
                continue
            label = act["abbrev"] or act["short"] or act["sr"]
            ab = ours.get(act["sr"])
            if not ab:
                tally["notChecked"] += 1
                rows.append((doc.name, loc, text, label, "", "", "notChecked", f"SR {act['sr']}"))
                continue
            cur = parsed.get(ab)
            later = [(st["date"], w.parsed(ab)) for st, _, _, w, _ in steps if ab in w.xml]
            for target, sub in en.parse_targets(text, cur if cur is not None else later[0][1]):
                f_now = "notYetInForce" if ab in new_on else en.check_into(cur, target, sub)[2]
                # The first date ahead on which it fails, and the first on which its wording changes.
                f_then = next(((d, f) for d, arts in later if (f := en.check_into(arts, target, sub)[2])), None)
                words_before = wording(cur, target, sub) if cur is not None else None
                reworded = None
                for d, arts in later:
                    w = wording(arts, target, sub)
                    if words_before is not None and w != words_before:
                        reworded = d
                        break
                    words_before = w
                paras = paragraph_omitted(cur, target, sub) if f_now == "noSubdivision" else []
                if paras:
                    tally["paragraphOmitted"] += 1
                    rows.append((doc.name, loc, text, ab, target, sub, "paragraphOmitted",
                                 f"letter {sub} is in Abs. {', '.join(paras)}"))
                    continue
                if f_now and ab not in new_on:
                    lr = last_resolved(ab, target, sub)
                    ok_on = next((d for d, arts in later if not en.check_into(arts, target, sub)[2]), None)
                    finding = "failsNow"
                    detail = f"{f_now}" + (f"; resolved in the version of {lr}" if lr else "") \
                        + (f"; resolves on {ok_on}" if ok_on else "")
                    if lr:      # where the words it cited stand now
                        then_arts = next(arts for v, arts in history[ab] if v == lr)
                        sug = suggestion(wording(then_arts, target, sub), [(ab, cur)])
                        if sug:
                            detail += f"; its wording of {lr} is now in {sug}"
                elif f_now:
                    finding = "notYetInForce"
                    detail = f"in force from {new_on[ab]}" + (f"; {f_then[1]} on {f_then[0]}" if f_then else "")
                elif f_then:
                    finding, detail = "failsThen", f"{f_then[1]} on {f_then[0]}"
                    on = next(w for st, _, _, w, _ in steps if st["date"] == f_then[0])
                    sug = suggestion(wording(cur, target, sub),
                                     [(ab, next(arts for d, arts in later if d == f_then[0]))] +
                                     [(n, on.parsed(n)) for n, d in new_on.items() if d == f_then[0]])
                    if sug:
                        detail += f"; its wording is then in {sug}"
                elif reworded:
                    finding, detail = "rewordedThen", f"wording changes on {reworded}"
                else:
                    finding, detail = "ok", ""
                tally[finding] += 1
                rows.append((doc.name, loc, text, ab, target, sub, finding, detail))
                if not f_now and cur is not None and len(en.parse_targets(text, cur)) == 1:
                    qc = quote_check(unit_words.get(loc, ""), text, ab, cur, later, target, sub)
                    if qc is not None:
                        tally["quoteOk" if not qc else "quoteDiffers"] += 1
                        if qc:
                            rows.append((doc.name, loc, text, ab, target, sub, "quoteDiffers", qc))
        for loc, words in units:
            for m in CIRCULAR.finditer(words):
                y, n = m.group(1), int(m.group(2))
                y = y if len(y) == 4 else ("20" + y if int(y) < 50 else "19" + y)
                cid = f"{y}/{n:02d}"
                if CIRCULAR_HISTORY.search(words[max(0, m.start() - 200):m.start()]) \
                        or CIRCULAR_REPEAL.match(words[m.end():m.end() + 160]):
                    finding, detail = "historical", ""
                elif cid in repealed:
                    finding, detail = "circularRepealedThen", \
                        f"repealed on {repealed[cid]['date']} by the {repealed[cid]['by']}"
                    rz = margin(words, m)
                    if rz:
                        detail += "; " + replacement(cid, rz)
                elif cid not in circs:
                    finding, detail = "circularNotInForce", "not among FINMA's circulars in force (data/circulars.json)"
                else:
                    finding, detail = "ok", circs[cid]["title"]
                tally["circular:" + finding] += 1
                rows.append((doc.name, loc, g.norm_space(m.group(0)), "FINMA-RS", cid, "", finding, detail))

    return rows, tally, dates


# ---------------------------------------------------------------------------
# Annotated copies (--annotate DIR): a comment per paragraph in Word, a note per page in PDF.

FLAGGED_NOT = ("ok", "none", "historical", "notChecked")


def notes_by_unit(rows, doc_name):
    """{location: [note text]} of the citations of one document that need a look."""
    out = {}
    for r in rows:
        if r[0] == doc_name and r[6] not in FLAGGED_NOT:
            out.setdefault(r[1], []).append(f"{r[2]}: {r[6]}" + (f" – {r[7]}" if r[7] else ""))
    return out


def xml_escape(t):
    return t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")


def annotate_docx(src, dst, notes):
    """A copy of src with a Word comment on each paragraph that has notes («Abs. n» is the n-th
    w:p of the body, as read_docx counts; «Fn. k» goes on the paragraph with footnote k's mark)."""
    with zipfile.ZipFile(src) as z:
        files = {n: z.read(n) for n in z.namelist()}
    doc = files["word/document.xml"].decode("utf-8")
    starts = [m.start() for m in re.finditer(r"<w:p[ >/]", doc)]
    target = {}
    for loc, ns in notes.items():
        kind, _, k = loc.partition(" ")
        if kind == "Abs.":
            i = int(k) - 1
        else:
            m = re.search(r'<w:footnoteReference [^>]*w:id="' + re.escape(k) + '"', doc)
            if not m:
                continue
            i = max(j for j, st in enumerate(starts) if st < m.start())
        target.setdefault(i, []).extend(ns)
    comments = files.get("word/comments.xml", b"").decode("utf-8")
    first = max([int(x) for x in re.findall(r'<w:comment [^>]*w:id="(\d+)"', comments)] + [-1]) + 1
    new_comments, edits = [], []
    for n, (i, ns) in enumerate(sorted(target.items())):
        cid = first + n
        st = starts[i]
        end_open = doc.index(">", st) + 1
        if doc[end_open - 2] == "/":          # an empty paragraph: nothing to anchor to
            continue
        close = doc.index("</w:p>", end_open)
        ppr = re.match(r"\s*<w:pPr>.*?</w:pPr>", doc[end_open:close], re.S)
        at = end_open + (ppr.end() if ppr else 0)
        edits.append((at, f'<w:commentRangeStart w:id="{cid}"/>'))
        edits.append((close, f'<w:commentRangeEnd w:id="{cid}"/><w:r><w:commentReference w:id="{cid}"/></w:r>'))
        body = "".join(f'<w:p><w:r><w:t xml:space="preserve">{xml_escape(x)}</w:t></w:r></w:p>' for x in ns)
        new_comments.append(f'<w:comment w:id="{cid}" w:author="check_document" w:initials="CD">{body}</w:comment>')
    for at, ins in sorted(edits, reverse=True):
        doc = doc[:at] + ins + doc[at:]
    files["word/document.xml"] = doc.encode("utf-8")
    wns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
    if comments:
        files["word/comments.xml"] = comments.replace("</w:comments>", "".join(new_comments) + "</w:comments>").encode()
    else:
        files["word/comments.xml"] = (f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
                                      f'<w:comments {wns}>{"".join(new_comments)}</w:comments>').encode()
        rels = files["word/_rels/document.xml.rels"].decode("utf-8")
        files["word/_rels/document.xml.rels"] = rels.replace("</Relationships>", (
            '<Relationship Id="rIdCheckDocument1" Type="http://schemas.openxmlformats.org/officeDocument/'
            '2006/relationships/comments" Target="comments.xml"/></Relationships>')).encode()
        ct = files["[Content_Types].xml"].decode("utf-8")
        files["[Content_Types].xml"] = ct.replace("</Types>", (
            '<Override PartName="/word/comments.xml" ContentType="application/vnd.openxmlformats-'
            'officedocument.wordprocessingml.comments+xml"/></Types>')).encode()
    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as z:
        for n, data in files.items():
            z.writestr(n, data)
    return len(new_comments)


def annotate_pdf(src, dst, notes):
    """A copy of src with a sticky note in the left margin of each page that has notes («S. n»)."""
    from pypdf import PdfWriter
    from pypdf.annotations import Text
    w = PdfWriter(clone_from=str(src))
    n = 0
    for loc, ns in sorted(notes.items(), key=lambda x: int(x[0].split()[1])):
        page = int(loc.split()[1]) - 1
        if page >= len(w.pages):
            continue
        box = w.pages[page].mediabox
        for k, x in enumerate(ns):
            top = float(box.top) - 30 - 24 * k
            w.add_annotation(page_number=page, annotation=Text(rect=(8, top - 18, 26, top), text=x, open=False))
            n += 1
    with open(dst, "wb") as f:
        w.write(f)
    return n


def annotate(documents, rows, outdir):
    outdir.mkdir(parents=True, exist_ok=True)
    for doc in documents:
        notes = notes_by_unit(rows, doc.name)
        ext = doc.suffix.lower()
        dst = outdir / f"{doc.stem}.annotated{doc.suffix}"
        if ext == ".docx":
            n = annotate_docx(doc, dst, notes)
        elif ext == ".pdf":
            n = annotate_pdf(doc, dst, notes)
        else:
            print(f"check_document: {doc.name}: annotated copies are made of Word and PDF files only")
            continue
        print(f"check_document: {dst} with {n} " + ("comments" if ext == ".docx" else "notes"))


# ---------------------------------------------------------------------------
# The report as one HTML page (--html FILE), each provision linked to its article on Fedlex.

LABEL = {"failsNow": "fails now", "failsThen": "fails ahead", "rewordedThen": "reworded ahead",
         "notYetInForce": "not yet in force", "paragraphOmitted": "paragraph omitted", "earlierAct": "earlier act",
         "unknownAct": "unknown act", "quoteDiffers": "quote differs", "circularRepealedThen": "circular repealed ahead",
         "circularNotInForce": "circular not in force", "ok": "ok", "none": "no act", "historical": "history",
         "notChecked": "not checked"}


def fedlex_url(eli, art):
    page = f"https://www.fedlex.admin.ch/eli/cc/{eli}/de"
    m = re.match(r"(\d+)([a-z]*)", art or "")
    return page + (f"#art_{m.group(1)}{'_' + m.group(2) if m.group(2) else ''}" if m else "")


def write_html(rows, path, show_all):
    import html
    acts = {a["abbrev"]: a["eli"] for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    for st in json.loads((ROOT / "tools" / "upcoming.json").read_text())["steps"]:
        acts.update({n["abbrev"]: n["eli"] for n in st.get("new", [])})
    shown = [r for r in rows if show_all or r[6] not in FLAGGED_NOT]
    count = Counter(r[6] for r in shown)
    e = html.escape
    out = ['<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Citations checked</title>',
           "<style>body{font:15px/1.45 system-ui,sans-serif;margin:2rem;color:#1d1d1f}table{border-collapse:collapse;"
           "width:100%}th,td{text-align:left;padding:.35rem .5rem;border-bottom:1px solid #e3e3e6;vertical-align:top}"
           "th{font-weight:600}.f{white-space:nowrap;font-weight:600}.failsNow,.quoteDiffers,.unknownAct{color:#b3261e}"
           ".failsThen,.circularRepealedThen,.circularNotInForce,.earlierAct{color:#9a5b00}.ok{color:#2e7d32}"
           "small{color:#6b6b70}</style></head><body>",
           "<h1>Citations checked</h1>",
           f"<p><small>tools/check_document.py, against the law in force and the versions ahead. "
           f"{len(shown)} citations listed: " + ", ".join(f"{n} {LABEL.get(k, k)}" for k, n in count.most_common()) +
           ". This page stays on this machine.</small></p>",
           "<table><thead><tr><th>Document</th><th>At</th><th>Citation</th><th>Provision</th><th>Finding</th>"
           "<th>Detail</th></tr></thead><tbody>"]
    for d, at, text, act, art, sub, finding, detail in shown:
        if act in acts and art and act != "FINMA-RS":
            prov = f'<a href="{e(fedlex_url(acts[act], art))}">{e(act)} Art. {e(art)}{" (" + e(sub) + ")" if sub else ""}</a>'
        else:
            prov = e(f"{act} {art}".strip())
        out.append(f"<tr><td>{e(d)}</td><td>{e(at)}</td><td>{e(text)}</td><td>{prov}</td>"
                   f'<td class="f {e(finding)}">{e(LABEL.get(finding, finding))}</td><td>{e(detail)}</td></tr>')
    out.append("</tbody></table></body></html>")
    path.write_text("\n".join(out) + "\n", encoding="utf-8")


# A quotation: «…», „…“, “…” or "…".
QUOTE = re.compile(r"[«„“\"]([^«»„“”\"]{12,}?)[»“”\"]")


def quotation(words, text):
    """The quotation right after the citation («Art. 6 GwG: „…“», «Art. 6 GwG lautet: «…»») or right
    before it («„…“ (Art. 6 GwG)»), or None."""
    i = words.find(text)
    if i < 0:
        return None
    end = i + len(text)
    for m in QUOTE.finditer(words):
        if 0 <= m.start() - end <= 60 and not re.search(r"[.;]\s", words[end:m.start()]):
            return m.group(1)
        if 0 <= i - m.end() <= 25 and not re.search(r"[.;]\s", words[m.end():i]):
            return m.group(1)
    return None


def qnorm(s):
    s = s.replace("’", "'").replace("–", "-").replace("\u00ad", "")
    return re.sub(r"\s+", " ", re.sub(r"[«»„“”\"]", "", s)).strip().lower().rstrip(".,;:")


# «FINMA-RS 2015/2 Rz 104–110», «Rz 84 des FINMA-RS 2019/1».
RZ_AFTER = re.compile(r"^\s*,?\s*(?:Rz\.?|Randziffern?)\s*(\d+(?:\.\d+)?)(?:\s*[-–]\s*(\d+(?:\.\d+)?))?")
RZ_BEFORE = re.compile(r"(?:Rz\.?|Randziffern?)\s*(\d+(?:\.\d+)?)(?:\s*[-–]\s*(\d+(?:\.\d+)?))?"
                       r"\s+(?:des\s+|der\s+|im\s+|gemäss\s+)?$")


def margin(words, m):
    """The margin numbers a circular citation names: (first, last) or None."""
    r = RZ_AFTER.match(words[m.end():m.end() + 40]) or RZ_BEFORE.search(words[max(0, m.start() - 40):m.start()])
    return (r.group(1), r.group(2) or r.group(1)) if r else None


def replacement(cid, rz):
    """What FINMA's concordance (tools/concordance.py) gives for margin numbers rz of cid."""
    import concordance as co
    lo, hi = rz
    label = f"Rz {lo}" + (f"–{hi}" if hi != lo else "")
    margins = co.margins(cid)
    if margins is None:
        return f"{label}: no concordance recorded"
    keys = list(margins)
    if lo not in keys or hi not in keys:
        return f"{label}: not a margin number of the circular"
    provs, near = [], []
    closest = closest_provisions(cid)
    for k in keys[keys.index(lo):keys.index(hi) + 1]:
        provs += [p for p in margins[k] if p not in provs]
        if not margins[k] and k in closest:
            near.append(f"Rz {k} {closest[k]}")
    if provs:
        return f"{label} → {', '.join(provs)}" + (f"; not in the table: {'; '.join(near)}" if near else "")
    return f"{label}: in no row of FINMA's concordance" + (f"; {'; '.join(near)}" if near else "")


def closest_provisions(cid, _cache={}):
    """For the margin numbers FINMA's tables leave out: the provision of 2027 with the largest share of
    their content words, where it holds at least 40 % of them (results/concordance.csv, ROADMAP 132)."""
    if cid not in _cache:
        _cache[cid] = {}
        p = ROOT / "results" / "concordance.csv"
        if p.exists():
            for r in csv.DictReader(p.open(encoding="utf-8")):
                if r["circular"].replace("/0", "/") == cid.replace("/0", "/") and r.get("closest") in ("carried", "partly"):
                    word = "taken over by" if r["closest"] == "carried" else "partly in"
                    act, _, site = r["closestProvision"].partition(" ")
                    if not site.startswith("Anhang"):
                        art, *rest = site.split("/")
                        labels = ["Abs.", "Bst.", "Ziff."] if rest and rest[0][:1].isdigit() else ["Bst.", "Ziff."]
                        site = " ".join([f"Art. {art}"] + [f"{lab} {x}" for lab, x in zip(labels, rest)])
                    _cache[cid][r["rz"]] = (f"{word} {site} {act} "
                                            f"({round(100 * float(r['share']))} % of its words)")
    return _cache[cid]


def selftest(update=False):
    """The invented example document against its expected findings, and the readers."""
    for fr_it, de in (("selon l’art. 5 al. 2 let. a LBA, ainsi", "selon l’Art. 5 Abs. 2 Bst. a GwG, ainsi"),
                      ("ai sensi dell’art. 3 cpv. 1 LBCR", "ai sensi dell’Art. 3 Abs. 1 BankG"),
                      ("art. 42b al. 1 et 2 OB", "Art. 42b Abs. 1 und 2 BankV"),
                      ("l’art. 6 de la LIMF", "l’Art. 6 FinfraG"), ("artt. 5 e 6 LRD", "Art. 5 und 6 GwG"),
                      ("art. 197 ch. 2 Cst.", "Art. 197 Ziff. 2 BV"),
                      ("art. 8 LTF", "art. 8 LTF"), ("Art. 5 Abs. 2 GwG", "Art. 5 Abs. 2 GwG"),
                      ("under Art. 5 para. 2 let. a AMLA and", "under Art. 5 Abs. 2 Bst. a GwG and"),
                      ("Articles 3 and 4 of the BankA", "Art. 3 und 4 BankG"), ("Art. 14 LiqO", "Art. 14 LiqV"),
                      ("Art. 10 Abs. 1 GwG and", "Art. 10 Abs. 1 GwG and")):
        assert from_french_italian(fr_it) == de, (fr_it, from_french_italian(fr_it))
    assert markdown_plain("| [Art. 42b Abs. 1 BankV](https://x) | `Art. 14 LiqV` |") == "Art. 42b Abs. 1 BankV Art. 14 LiqV"
    assert markdown_plain("- **Art. 5** _GwG_") == "Art. 5 GwG" and markdown_plain("|---|:--|") == ""
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        h = pathlib.Path(d) / "t.html"
        h.write_text("<head><title>Art. 1 BankG</title></head><p>Gemäss <a href='x'>Art. 5</a> GwG.</p>"
                     "<ul><li>eins</li><li>zwei</li></ul><script>Art. 2</script>", encoding="utf-8")
        assert read_html(h) == [("Abs. 1", "Gemäss Art. 5 GwG."), ("Abs. 2", "eins"), ("Abs. 3", "zwei")], read_html(h)
        a = 'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"'
        with zipfile.ZipFile(pathlib.Path(d) / "t.pptx", "w") as z:
            for i, words in ((2, "Art. 14 LiqV"), (10, "Art. 5 GwG")):
                z.writestr(f"ppt/slides/slide{i}.xml", f"<p:sld {a} xmlns:p='p'><a:p><a:r><a:t>Gemäss </a:t></a:r>"
                                                       f"<a:r><a:t>{words}</a:t></a:r></a:p></p:sld>")
            z.writestr("ppt/notesSlides/notesSlide2.xml", f"<n {a}><a:p><a:r><a:t>Art. 3 BankG</a:t></a:r></a:p></n>")
        assert read_pptx(pathlib.Path(d) / "t.pptx") == [("Folie 2", "Gemäss Art. 14 LiqV"), ("Folie 10", "Gemäss Art. 5 GwG"),
                                                       ("Notiz 2", "Art. 3 BankG")]
        m = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"'
        r = 'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"'
        with zipfile.ZipFile(pathlib.Path(d) / "t.xlsx", "w") as z:
            z.writestr("xl/workbook.xml", f'<workbook {m} {r}><sheets><sheet name="Kontrollen" sheetId="1" r:id="rId1"/>'
                                          '</sheets></workbook>')
            z.writestr("xl/_rels/workbook.xml.rels", '<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/>'
                                                     '</Relationships>')
            z.writestr("xl/sharedStrings.xml", f"<sst {m}><si><t>Art. 42b BankV</t></si></sst>")
            z.writestr("xl/worksheets/sheet1.xml", f'<worksheet {m}><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c>'
                                                   '<c r="B1"><v>5</v></c><c r="C1" t="inlineStr"><is><t>GwG Art. 6</t></is>'
                                                   '</c></row></sheetData></worksheet>')
        assert read_xlsx(pathlib.Path(d) / "t.xlsx") == [("Kontrollen!A1", "Art. 42b BankV"), ("Kontrollen!C1", "GwG Art. 6")]
        w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
        src, dst = pathlib.Path(d) / "t.docx", pathlib.Path(d) / "t.annotated.docx"
        with zipfile.ZipFile(src, "w") as z:
            z.writestr("[Content_Types].xml", "<Types></Types>")
            z.writestr("word/_rels/document.xml.rels", "<Relationships></Relationships>")
            z.writestr("word/document.xml", f"<w:document {w}><w:body><w:p><w:pPr/><w:r><w:t>Eins</w:t></w:r></w:p>"
                                            "<w:p><w:r><w:t>Art. 99 BankG</w:t></w:r></w:p></w:body></w:document>")
        assert annotate_docx(src, dst, {"Abs. 2": ["Art. 99: failsNow"]}) == 1
        assert read_docx(dst) == read_docx(src)
        with zipfile.ZipFile(dst) as z:
            doc, com = z.read("word/document.xml").decode(), z.read("word/comments.xml").decode()
        assert '<w:commentRangeStart w:id="0"/><w:r><w:t>Art. 99' in doc and "Art. 99: failsNow" in com
        from pypdf import PdfReader, PdfWriter
        pw = PdfWriter()
        pw.add_blank_page(595, 842)
        with open(pathlib.Path(d) / "t.pdf", "wb") as f:
            pw.write(f)
        assert annotate_pdf(pathlib.Path(d) / "t.pdf", pathlib.Path(d) / "t.annotated.pdf", {"S. 1": ["x", "y"]}) == 2
        annots = PdfReader(pathlib.Path(d) / "t.annotated.pdf").pages[0]["/Annots"]
        assert [a.get_object()["/Contents"] for a in annots] == ["x", "y"]
        write_html([("w.txt", "Z. 1", "Art. 42b Abs. 1", "BankV", "42b", "1", "failsNow", "<x>")],
                   pathlib.Path(d) / "r.html", False)
        h = (pathlib.Path(d) / "r.html").read_text()
        assert 'href="https://www.fedlex.admin.ch/eli/cc/2014/273/de#art_42_b"' in h and "&lt;x&gt;" in h
    rows, _, _ = check(sorted(EXAMPLE.glob("*.txt")))
    expected = EXAMPLE / "expected.csv"
    got = [HEAD] + [list(r) for r in rows]
    if update:
        with open(expected, "w", newline="") as f:
            csv.writer(f).writerows(got)
        print(f"check_document: {expected.relative_to(ROOT)} written, {len(rows)} citations")
        return
    want = list(csv.reader(open(expected, newline="")))
    if got != want:
        for r in got:
            if r not in want:
                print("  new:    ", r)
        for r in want:
            if r not in got:
                print("  missing:", r)
        sys.exit("check_document: the example's findings changed (--selftest --update to accept)")
    print(f"check_document: example OK, {len(rows)} citations as expected")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("documents", nargs="*", type=pathlib.Path)
    ap.add_argument("--all", action="store_true", help="list every citation, not only those that need a look")
    ap.add_argument("--csv", type=pathlib.Path)
    ap.add_argument("--json", type=pathlib.Path)
    ap.add_argument("--html", type=pathlib.Path, metavar="FILE", help="write the report as an HTML page")
    ap.add_argument("--annotate", type=pathlib.Path, metavar="DIR",
                    help="write a copy of each Word or PDF document with the findings as comments or notes")
    ap.add_argument("--ocr", action="store_true", help="read PDF pages without a text layer by OCR (needs tesseract)")
    ap.add_argument("--selftest", action="store_true", help="check the example in data/document-example")
    ap.add_argument("--update", action="store_true", help="with --selftest: accept the example's findings")
    args = ap.parse_args()
    if args.selftest:
        return selftest(args.update)
    if not args.documents:
        ap.error("no document given")
    for out in (args.csv, args.json, args.annotate, args.html):
        if out is None:
            continue
        r = out.resolve()
        if r.is_relative_to(ROOT) and not r.is_relative_to(ROOT / ".cache"):
            sys.exit(f"check_document: {out}: inside the repository; write the results elsewhere")
    for doc in args.documents:
        if not doc.is_file():
            sys.exit(f"check_document: {doc}: no such file")
    OCR["on"] = args.ocr
    rows, tally, dates = check(args.documents)
    if args.annotate:
        annotate(args.documents, rows, args.annotate)
    if args.html:
        write_html(rows, args.html, args.all)
        print(f"check_document: {args.html} written")
    ahead = " or ".join(dates)
    flagged = [r for r in rows if r[6] not in ("ok", "none", "historical", "notChecked")]
    show = rows if args.all else flagged
    for r in show:
        cite = f"{r[3]} Art. {r[4]}" + (f" ({r[5]})" if r[5] else "") if r[4] and r[3] != "FINMA-RS" else \
            (f"FINMA-RS {r[4]}" if r[3] == "FINMA-RS" else r[3])
        print(f"{r[0]}  {r[1]:<8} {r[6]:<20} {r[2]}" + (f"  → {cite}" if cite else "") + (f"  [{r[7]}]" if r[7] else ""))
    checked = sum(v for k, v in tally.items() if k in ("ok", "failsNow", "failsThen", "rewordedThen", "notYetInForce",
                                                     "paragraphOmitted"))
    circ = sum(v for k, v in tally.items() if k.startswith("circular:"))
    print(f"\ncheck_document: {len(args.documents)} document(s); {checked} provisions checked: "
          f"{tally['failsNow']} fail now, {tally['failsThen']} fail on {ahead}, "
          f"{tally['rewordedThen']} reworded on {ahead}, {tally['notYetInForce']} not yet in force, "
          f"{tally['paragraphOmitted']} omit the paragraph; "
          f"{tally['earlierAct']} name an earlier act, {tally['unknownAct']} an act not in force; "
          f"{circ} circular citations, {tally['circular:circularNotInForce']} not in force, "
          f"{tally['circular:circularRepealedThen']} repealed on {ahead}; "
          f"{tally['notChecked']} into other acts not checked, {tally['none']} without an act; "
          f"{tally['quoteOk'] + tally['quoteDiffers']} quotations next to a citation, {tally['quoteDiffers']} "
          "not the text in force")
    if NO_TEXT:
        where = ", ".join(f"{d} S. {n}" for d, n in NO_TEXT[:10]) + (" …" if len(NO_TEXT) > 10 else "")
        import shutil
        hint = ("tesseract is not installed" if args.ocr and not shutil.which("tesseract") else
                "tesseract could not read them" if args.ocr else
                "they look scanned; --ocr reads them if tesseract (with German) is installed")
        print(f"check_document: {len(NO_TEXT)} PDF pages without text were not read ({where}): {hint}")
    if args.csv:
        with open(args.csv, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(HEAD)
            w.writerows(rows)
    if args.json:
        args.json.write_text(json.dumps({"dates": dates, "tally": dict(tally),
                                         "citations": [dict(zip(HEAD, r)) for r in rows]},
                                        ensure_ascii=False, indent=1) + "\n")
    sys.exit(1 if flagged else 0)


if __name__ == "__main__":
    main()
