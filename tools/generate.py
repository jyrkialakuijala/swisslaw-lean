#!/usr/bin/env python3
"""Generate the structural layer (SwissLaw/Gen/*.lean) from Fedlex Akoma Ntoso XML.

For each act in tools/acts.json whose XML is in .cache/fedlex/ (see fetch.py):

* every article, with every paragraph (Absatz), letter (Buchstabe), number
  (Ziffer) and numbered transitional provision below it, and its status;
* every citation of a provision of the same act found in the words, with the
  position of its target, so that Lean's kernel can check it;
* a theorem stating the exact list of citations that fail, and theorems on
  duplicate designations, all proved by `decide`.

Also writes results/structure.json (counts) and results/ref-faults.csv.

Citations are recognized by pattern in the German text (footnotes excluded).
Only citations of the same act are checked here; citations of other acts
(«Artikel 3 des Bankengesetzes», «Art. 3 BankG») are counted, not checked.

Usage: python3 -I tools/generate.py
"""
import csv, json, pathlib, re, sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex"
GEN = ROOT / "SwissLaw" / "Gen"
RESULTS = ROOT / "results"
A = "{http://docs.oasis-open.org/legaldocml/ns/akn/3.0}"

# ---------------------------------------------------------------------------
# Structure

STRUCT_TAGS = {A + "paragraph", A + "item", A + "subdivision"}
REPEALED = {"", "…", "...", "..", "… .", "…."}


def earlier_versions(act):
    """The cached earlier versions of an act, oldest first: [(date, path)]. Files of later
    versions (tools/upcoming.json) share the naming and are left out."""
    out = [(f.stem.split("@")[1], f) for f in CACHE.glob(f"{act['abbrev']}@*.xml")]
    return sorted(x for x in out if x[0] < act["version"])


def lean_ident(abbrev):
    return re.sub(r"[^A-Za-z0-9]", "_", abbrev)


def article_ids(elem):
    """Designations an <article> stands for, from its printed number:
    «Art. 139b» -> ["139b"]; a repealed range «Art. 3–6» -> ["3", "4", "5", "6"];
    «Art. 134 und 135» -> ["134", "135"]. The full stop is sometimes missing («Art 131b»)."""
    num = elem.find(A + "num")
    text = norm_space("".join(text_without_notes(num))) if num is not None else ""
    des = r"(\d+(?:" + "|".join(SUFFIXES) + r"|[a-z](?:" + "|".join(SUFFIXES) + r")?)?)"
    m = re.match(r"Art\.?\s*" + des + r"(?:\s*(?:[–-]|\b(?:und|et|e|à|a)\b)\s*" + des + r")?", text)
    if not m:  # fall back to the element id: art_139_b -> 139b
        return ["".join(elem.get("eId").split("_")[1:])]
    first, last = m.group(1), m.group(2)
    if last is None:
        return [first]
    if re.search(r"\b(?:und|et|e)\s*$", text[:m.start(2)]):
        return [first, last]   # «Art. 134 und 135», «Art. 3a und 3b»
    if first.isdigit() and last.isdigit() and int(first) < int(last):
        return [str(k) for k in range(int(first), int(last) + 1)]
    fa, la = re.fullmatch(r"(\d+)([a-z]?)", first), re.fullmatch(r"(\d+)([a-z]?)", last)
    if fa and la and fa.group(1) == la.group(1) and fa.group(2) < la.group(2):
        # «Art. 18–18c» -> 18, 18a, 18b, 18c; «Art. 148k–148m» -> 148k, 148l, 148m
        base, lo = fa.group(1), fa.group(2)
        start = [base] if not lo else []
        letters = [chr(c) for c in range(ord(lo or "a"), ord(la.group(2)) + 1)]
        return start + [base + c for c in letters]
    return [first, last]


CLASS_ORDINALS = {w: i + 1 for words in (["erste", "zweite", "dritte", "vierte", "fünfte"],
                                         ["première", "deuxième", "troisième", "quatrième", "cinquième"],
                                         ["prima", "seconda", "terza", "quarta", "quinta"]) for i, w in enumerate(words)}
CLASS_HEADING = re.compile(r"(" + "|".join(CLASS_ORDINALS) + r")\s+(?:Klasse|classe)\b", re.I)


def segment(elem):
    """The path segment an element contributes, or None (it adds none)."""
    eid = elem.get("eId", "")
    last = eid.rsplit("/", 1)[-1]
    if elem.tag == A + "subdivision":
        head = elem.find(A + "heading")
        k = CLASS_HEADING.match(norm_space("".join(text_without_notes(head)))) if head is not None else None
        if k:
            # A class of creditors, «Erste Klasse» (SchKG Art. 219 Abs. 4): «K1».
            return "K" + str(CLASS_ORDINALS[k.group(1).lower()])
        if head is None and elem.find(A + "num") is None:
            # A group with neither number nor heading (SchKG Art. 219 Abs. 1–4): no designation.
            return None
        num = own_num(elem)
        m = re.match(r"(\d+)", num or "")
        if m is None:
            head = elem.find(A + "heading")
            m = re.match(r"\s*(\d+)\.", "".join(head.itertext()) if head is not None else "")
        if m is None:
            m = re.match(r"subdiv_u(\d+)", last)
        return "Z" + m.group(1) if m else None
    if last == "para":
        return None  # an article with a single, unnumbered paragraph
    m = re.match(r"(?:para|lbl)_(.+)", last)
    if m and re.fullmatch(r"u\d+|tab", m.group(1)):
        # An unnumbered introductory sentence («para_u1», StGB Art. 323) or the closing
        # sentence after a list («[tab]», PfG Art. 46): words of the paragraph, no designation.
        return None
    if m:
        if last.startswith("lbl_") and re.match(r"\s*\d+\.\d", own_num(elem) or ""):
            # A decimal outline «1.1.2» (PfV Art. 20): keep the dots, it is no «Abs. 112».
            return m.group(1).replace("_", ".")
        return m.group(1).replace("_", "")
    return None


# Latin ordinal suffixes, longest first so that a regular expression does not stop
# at «quater» in «quaterdecies».
SUFFIXES = tuple(sorted(
    ("bis", "ter", "quater", "quinquies", "sexies", "septies", "octies", "novies", "decies",
     "undecies", "duodecies", "terdecies", "tredecies", "quaterdecies", "quindecies", "quinquiesdecies",
     "sexdecies", "sexiesdecies", "septiesdecies", "septdecies", "octiesdecies", "octodecies",
     "noviesdecies", "novodecies", "vicies"), key=len, reverse=True))


def stranded_suffix(elem):
    """A suffix the official XML prints at the start of the heading instead of in the
    number: KKV Art. 126z tredecies has «<num>Art. 126z</num><heading><sup>tredecies</sup>
    Wesentliche Mängel</heading>» (and the eId of Art. 126z). Returns the suffix or None."""
    head = elem.find(A + "heading")
    if head is None or (head.text or "").strip() or not len(head):
        return None
    first = head[0]
    t = (first.text or "").strip()
    return t if first.tag == A + "sup" and t in SUFFIXES else None


def expand_label(elem):
    """A printed label that stands for several repealed designations, expanded:
    «3 und 4» -> ["3", "4"], «c.–e.» -> ["c", "d", "e"], «4. und 5.» -> ["4", "5"].
    None for an ordinary label."""
    num = own_num(elem)
    if not num:
        return None
    t = re.sub(r"[.\s]", "", num)
    m = re.fullmatch(r"([0-9]+|[a-z])(?:[–-]|und|et|e|à|a(?=[0-9]))([0-9]+|[a-z])", t)
    if not m or m.group(0) in [f"{x}{y}" for x in "abcdefghijklmnopqrstuvwxyz" for y in SUFFIXES] \
            or any(t.endswith(x) and t[:-len(x)].isalnum() and len(t[:-len(x)]) <= 3 for x in SUFFIXES):
        return None
    a, b = m.group(1), m.group(2)
    if a.isdigit() and b.isdigit() and int(a) < int(b):
        return [str(k) for k in range(int(a), int(b) + 1)]
    if a.isalpha() and b.isalpha() and a < b:
        return [chr(k) for k in range(ord(a), ord(b) + 1)]
    return None


def own_num(elem):
    n = elem.find(A + "num")
    if n is None:
        return None
    return "".join(t for t in text_without_notes(n)).strip()


def text_without_notes(elem, skip_struct=False):
    """Yield the text of elem, leaving out footnotes (authorialNote) and,
    if skip_struct, nested structural elements (they are read on their own)."""
    if elem.text:
        yield elem.text
    before = elem.text or ""
    for c in elem:
        if c.tag == A + "authorialNote":
            pass
        elif c.tag == A + "br":
            # A line break separates words («kollektiven<br/>Kapitalanlagen», GwV-FINMA Art. 41;
            # found by tools/second_rendering.py against Fedlex's HTML), except after a hyphen,
            # where it continues them («Skalierungs-<br/>faktor», ERV Anhang 4).
            if not before.rstrip(" ").endswith("-"):
                yield " "
        elif skip_struct and c.tag in STRUCT_TAGS:
            pass
        else:
            yield from text_without_notes(c, skip_struct)
        before = c.tail or ("".join(c.itertext()) if c.tag != A + "br" else before)
        if c.tail:
            yield c.tail


def norm_space(s):
    return re.sub(r"\s+", " ", s.replace("\xa0", " ")).strip()


def body_text(elem, skip_struct):
    """Words of the element without its number, heading and footnotes."""
    parts = []
    if elem.text:
        parts.append(elem.text)
    for c in elem:
        if c.tag in (A + "num", A + "heading", A + "authorialNote"):
            pass
        elif skip_struct and c.tag in STRUCT_TAGS:
            pass
        else:
            parts.extend(text_without_notes(c, skip_struct))
        if c.tail:
            parts.append(c.tail)
    return norm_space("".join(parts))


class Article:
    def __init__(self, aid):
        self.id = aid
        self.basis = ""     # the statutory-basis line of an ordinance article, «(Art. 73f FinfraG)»
        self.heading = ""
        self.subs = []      # [(path, status)]
        self.texts = []     # [(path, words, intro)] for citation search
        self.status = "inForce"


def walk(elem, art, path, intro=""):
    for c in elem:
        if c.tag == A + "blockList":
            li = c.find(A + "listIntroduction")
            intro_here = body_text(li, skip_struct=True) if li is not None else ""
            walk(c, art, path, intro_here)
            continue
        if c.tag in STRUCT_TAGS:
            seg = segment(c)
            p = path if seg is None else (f"{path}/{seg}" if path else seg)
            if seg and seg[0] == "K" and seg[1:].isdigit():
                # The classes continue the paragraph before them (SchKG Art. 219 Abs. 4).
                last = next((q for q, _ in reversed(art.subs) if "/" not in q and q[0].isdigit()), "")
                p = f"{last}/{seg}" if last else seg
            elif seg and c.tag == A + "paragraph" and re.search(r"(?:^|/)K\d+$", path):
                p = seg      # a numbered paragraph after the last class (Art. 219 Abs. 5)
            elif seg and seg.isdigit() and int(seg) > 1 and c.tag == A + "item" and art.subs:
                # «2.» of a letter's points marked up in a list of its own after the letter (DBG
                # Art. 22 Abs. 3 Bst. a and c): it continues the letter, not the paragraph.
                prev = str(int(seg) - 1)
                m = re.fullmatch(re.escape(path) + r"/([a-z]+)/" + prev if path else r"([a-z]+)/" + prev,
                                 art.subs[-1][0])
                if m and (f"{path}/{prev}" if path else prev) not in {q for q, _ in art.subs}:
                    p = f"{path}/{m.group(1)}/{seg}" if path else f"{m.group(1)}/{seg}"
            words = body_text(c, skip_struct=True)
            full = body_text(c, skip_struct=False)
            several = expand_label(c) if seg is not None and full in REPEALED else None
            if several:
                # «3 und 4 …», «c.–e. …»: several repealed designations under one label.
                for x in several:
                    art.subs.append((f"{path}/{x}" if path else x, "repealed"))
                continue
            if seg is not None:
                art.subs.append((p, "repealed" if full in REPEALED else "inForce"))
            if words:
                art.texts.append((p, words, intro if c.tag == A + "item" else ""))
            walk(c, art, p)
        elif c.tag not in (A + "authorialNote", A + "num", A + "heading"):
            walk(c, art, path, intro)


# «Abs. 2 Bst. a, c, d und f treten am 1. Jan. 2027 in Kraft» (MWSTV Art. 123): letters printed as
# «…» until then, not yet in force rather than repealed.
LATER_IN_FORCE = re.compile(r"Abs\.\s*(\d+[a-z]*)\s+Bst\.\s*([a-z](?:\s*,\s*[a-z])*(?:\s+und\s+[a-z])?)"
                            r"\s+treten am (\d{1,2})\.\s*([A-Za-zä]+)\.?\s+(\d{4}) in Kraft")
NOTE_MONTHS = {"Jan": 1, "Febr": 2, "Feb": 2, "März": 3, "April": 4, "Mai": 5, "Juni": 6, "Juli": 7, "Aug": 8,
               "Sept": 9, "Okt": 10, "Nov": 11, "Dez": 12}


def mark_later_in_force(e, art, version):
    num = e.find(A + "num")
    if num is None or not version:
        return
    notes = " ".join(norm_space("".join(n.itertext())) for n in num.iter(A + "authorialNote"))
    for m in LATER_IN_FORCE.finditer(notes):
        month = NOTE_MONTHS.get(m.group(4))
        if month is None or f"{int(m.group(5)):04d}-{month:02d}-{int(m.group(3)):02d}" <= version:
            continue
        later = {f"{m.group(1)}/{x}" for x in re.findall(r"[a-z]", re.sub(r"\bund\b", ",", m.group(2)))}
        art.subs = [(p, "notYetInForce" if p in later and st == "repealed" else st) for p, st in art.subs]


MONTHS = {m: i + 1 for i, m in enumerate(
    ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"])}
BLOCK_DATE = re.compile(r"(\d{1,2})\.\s+(" + "|".join(MONTHS) + r")\s+(\d{4})")
BLOCK_TITLE = re.compile(r"\b([IVXL]+)(?:bis)?\b")


def heading_label(text):
    """«SchlB 16.12.2005» or «SchlB XXVI» from the German heading of a block of final provisions."""
    m = BLOCK_DATE.search(text)
    if m:
        return f"SchlB {int(m.group(1))}.{MONTHS[m.group(2)]}.{m.group(3)}"
    m = BLOCK_TITLE.search(text)
    return f"SchlB {m.group(1)}" if m else None


FINAL_BLOCK_LINE = re.compile(r"^(?:Schluss- und Übergangs|Schluss|Übergangs)bestimmung(?:en)?\s+(?:des|der|zur|zum|zu)\b.{0,120}(?<![.:;])$")


def text_article_ids(lines, art_re):
    """For the lines of a rendered German text: the article id each article line opens (`art_re`
    group 1 is the printed number), None for the other lines. In a text whose blocks of final
    provisions number their articles afresh (the OR's) an article after a block heading has the
    block's label: «Art. 3» under «Schlussbestimmungen der Änderung vom 23. März 1962» is
    «3 SchlB 23.3.1962», as `parse_act` names it. The labels apply only if an article after the
    first block heading repeats a number of the body; in any other text the ids are the numbers."""
    nums = [(i, m.group(1)) for i, x in enumerate(lines) if (m := art_re.match(x))]
    heads = [i for i, x in enumerate(lines) if FINAL_BLOCK_LINE.match(x) and heading_label(x)]
    out = [None] * len(lines)
    for i, n in nums:
        out[i] = n
    if not heads:
        return out
    body = {n for i, n in nums if i < heads[0]}
    if not any(n in body for i, n in nums if i > heads[0]):
        return out
    label = None
    for i, x in enumerate(lines):
        if i in heads:
            label = heading_label(x)
        elif out[i] is not None and label:
            out[i] = f"{out[i]} {label}"
    return out


def block_label(block):
    """The label of a block of final provisions whose articles are numbered afresh (only the OR's:
    `disp_u16/art_3`), the same in every language: «SchlB 16.12.2005» for those of an amendment,
    by its date; «SchlB XXVI» for those of a title, by the first title it names (read from
    the German heading). Art. 3 of the
    block has the id «3 SchlB XXVI», as it is cited (Art. 3 SchlB XXVI)."""
    head = block.find(A + "heading")
    text = norm_space("".join(text_without_notes(head))) if head is not None else ""
    label = heading_label(text)
    if label:
        return label
    raise SystemExit(f"generate: no date or title in the heading of {block.get('eId')}: «{text}»")


def parse_act(path):
    root = ET.parse(path).getroot()
    body = root.find(f".//{A}body")
    applies = root.find(f".//{A}FRBRdate[@name='jolux:dateApplicability']")
    version = applies.get("date") if applies is not None else ""
    arts = []
    # The labels come from the German text of the same version (the French and Italian name the
    # titles in words: «titres huitième»), whose blocks have the same eIds.
    german = pathlib.Path(re.sub(r"\.(?:FRA|ITA)(?=[.@])", "", str(path)))
    groot = ET.parse(german).getroot() if german != pathlib.Path(path) and german.exists() else root
    blocks = {b.get("eId"): b for b in groot.iter() if re.fullmatch(r"disp_u\d+", b.get("eId") or "")}
    labels = {}
    for e in body.iter(A + "article"):
        ids = article_ids(e)
        scope = (e.get("eId") or "").split("/")[0]
        if "/" in (e.get("eId") or "") and scope in blocks:
            if scope not in labels:
                labels[scope] = block_label(blocks[scope])
                if list(labels.values()).count(labels[scope]) > 1:
                    raise SystemExit(f"generate: two blocks of final provisions labelled {labels[scope]}")
            ids = [f"{i} {labels[scope]}" for i in ids]
        stranded = stranded_suffix(e)
        if stranded and len(ids) == 1:
            ids = [ids[0] + stranded]
        art = Article(ids[0])
        walk(e, art, "")
        head = e.find(A + "heading")
        if head is not None:
            # A «*» after the heading marks a transitional provision (BV); it is no part of the heading.
            art.heading = norm_space("".join(text_without_notes(head))).rstrip("*").rstrip()
            if stranded:
                art.heading = norm_space(art.heading.removeprefix(stranded))
        sub = e.find(A + "subheading")
        if sub is not None:
            art.basis = norm_space("".join(text_without_notes(sub)))
        mark_later_in_force(e, art, version)
        if body_text(e, skip_struct=False) in REPEALED or len(ids) > 1:
            art.status = "repealed"
            # A bare note «Tritt zu einem späteren Zeitpunkt in Kraft» (MWSTV Art. 76): enacted, never
            # put into force; no repeal.
            num = e.find(A + "num")
            note = "" if num is None else norm_space(" ".join(
                "".join(n.itertext()) for n in num.iter(A + "authorialNote")))
            if len(ids) == 1 and re.fullmatch(r"Tritt zu einem späteren Zeitpunkt in Kraft\.?", note):
                art.status = "notYetInForce"
        arts.append(art)
        for extra in ids[1:]:    # the rest of a repealed range «Art. 3–6»
            more = Article(extra)
            more.status = "repealed"
            arts.append(more)
    supplement(re.split(r"[.@]", pathlib.Path(path).name)[0], arts)
    return arts


ZIFF = re.compile(r"^(?!\d{1,2}\.\d{1,2}\.\d{4})(\d{1,3}(?:\.\d{1,3})*[a-z]?)\.?(?:\s|$)")
ANNEX_NUM = re.compile(r"^Anhang(?:\s+(\d+[a-z]*|[IVX]+))?\b")


def parse_annexes(path):
    """The annexes of the act: one `Article` each, with id «Anhang 2» («Anhang» when
    there is only one), and its numbered points (Ziffern «1», «14.1», «2.6.3») as
    subdivisions: the numbers of its items and levels, the leading numbers of table
    rows («1. Einlagen von …») and of paragraphs («1.1 Flüssige Mittel»). An annex or point whose only text is «Aufgehoben» or an
    ellipsis is repealed. An annex without text in the XML (published as a separate
    document) is listed without points."""
    root = ET.parse(path).getroot()
    out = []
    for doc in root.iter(A + "doc"):
        head = doc.find(f"{A}preface/{A}container[@name='headerOfAnnex']")
        if head is None:
            continue
        num = head.find(f"{A}block[@name='num']")
        label = norm_space("".join(text_without_notes(num if num is not None else head)))
        m = ANNEX_NUM.match(label)
        if not m:
            continue
        art = Article("Anhang" + (f" {m.group(1)}" if m.group(1) else ""))
        main = doc.find(A + "mainBody")
        if main is None:
            continue
        seen = set()

        def add(z, elem):
            if z in seen:
                return
            seen.add(z)
            rest = norm_space("".join(text_without_notes(elem)))
            rest = ZIFF.sub("", rest, count=1).strip()
            # Only «…» or «Aufgehoben» repeals a point: a number in a cell of its own, with
            # its words in the next cell, has no words of its own.
            gone = rest in {"…", "...", "… ."} or rest.lower().startswith("aufgehoben")
            art.subs.append((z, "repealed" if gone else "inForce"))

        in_tables = {id(p) for t in main.iter(A + "table") for p in t.iter(A + "p")}
        PARA = (A + "p", A + "listIntroduction")
        paras = [(e, norm_space("".join(text_without_notes(e)))) for e in main.iter()
                 if e.tag in PARA and id(e) not in in_tables]
        nums = [norm_space("".join(text_without_notes(n))) for n in main.iter(A + "num")]
        # A list that continues after a sentence: «2. Erfolgsrechnung» written as a paragraph
        # after the points 1.1 … of a list (KKV-FINMA Anhang 2) is point 2 when points 2.x
        # follow; «B. Als Finanzinstitut gelten auch …» after the points of part A (LiqV
        # Anhang 1a) is part B when the parts run from A.
        dotted = {z.group(1) for t in [t for _, t in paras] + nums if (z := ZIFF.match(t)) and "." in z.group(1)}
        tops = {z.group(1) for _, t in paras if (z := re.match(r"^(\d{1,2})\.\s+[A-ZÄÖÜ]", t))
                and any(d.startswith(z.group(1) + ".") for d in dotted)}
        letters = [m.group(1) for _, t in paras if (m := re.match(r"^([A-H])\.\s+[A-ZÄÖÜ]", t))]
        parts = set(letters) if letters[:1] == ["A"] and len(letters) >= 2 \
            and letters == [chr(ord("A") + k) for k in range(len(letters))] else set()
        for e in main.iter():
            if e.tag in PARA and id(e) not in in_tables:
                t = norm_space("".join(text_without_notes(e)))
                # «1.1 Flüssige Mittel»: a point written as a paragraph (BankV Anhang 1).
                z = ZIFF.match(t)
                if z and ("." in z.group(1) or z.group(1) in tops):
                    add(z.group(1), e)
                elif (m := re.match(r"^([A-H])\.\s", t)) and m.group(1) in parts:
                    add(m.group(1), e)
            elif e.tag in (A + "item", A + "level", A + "paragraph", A + "point"):
                n = e.find(A + "num")
                z = ZIFF.match(norm_space("".join(text_without_notes(n)))) if n is not None else None
                if z:
                    add(z.group(1), e)
            elif e.tag == A + "tr":
                # The first cell of a row: «1. Einlagen von …», or the number alone, its words
                # in the next cell. The row is the point's text.
                tds = e.findall(A + "td")
                first = tds[0].find(A + "p") if tds else None
                if first is not None:
                    t = norm_space("".join(text_without_notes(first)))
                    z = ZIFF.match(t)
                    if z and ("." in z.group(0).strip() or re.fullmatch(r"\d{1,3}", t)):
                        add(z.group(1), e)
        # Without its heading and the articles it rests on: «(Art. 38) Aufgehoben».
        whole = re.sub(r"^\([^)]*\)\s*", "", norm_space("".join(text_without_notes(main))))
        if whole in {"…", "...", "… ."} or whole.lower().startswith("aufgehoben"):
            art.status = "repealed"
        out.append(art)
    return out


SUPPLEMENTS = json.loads((ROOT / "data" / "markup-supplements.json").read_text(encoding="utf-8"))


def supplement(abbrev, arts):
    """Add the subdivisions data/markup-supplements.json lists, which the statute has
    but the Fedlex markup lacks, after the subdivision named (or first)."""
    for s in SUPPLEMENTS.get(abbrev, []):
        for a in arts:
            if a.id != s["art"] or any(p == s["add"] for p, _ in a.subs):
                continue
            paths = [p for p, _ in a.subs]
            at = paths.index(s["after"]) + 1 if s["after"] in paths else 0
            a.subs.insert(at, (s["add"], "inForce"))


# ---------------------------------------------------------------------------
# Citations

SUFFIX = r"(?:" + "|".join(SUFFIXES) + r")"
NUM = r"\d+(?:" + SUFFIX + r"|[a-z]" + SUFFIX + r"?)?"
LET = r"[a-z]" + SUFFIX + "?"

TOKEN = re.compile(
    r"(?P<art>\bArtikel[ns]?\b|\bArt\.)"
    r"|(?P<abs>\bAbs(?:atz|ätze|ätzen)\b|\bAbs\.)"
    r"|(?P<bst>\bBuchstaben?\b|\bBst\.|\blit\.)"
    r"|(?P<zif>\bZiffern?\b|\bZiff\.)"
    r"|(?P<num>\b" + NUM + r"\b)"
    r"|(?P<let>\b" + LET + r"\b)"
    r"|(?P<ff>\bff\.)"
    r"|(?P<satz>\b(?:erster|zweiter|dritter|vierter|letzter)\s+Satz\b)"
    r"|(?P<sep>,|\bund\b|\boder\b|\bsowie\b|\bbzw\.|\bbeziehungsweise\b|–|−|‒|-|\bbis\b)"
    r"|(?P<ws>\s+)"
    r"|(?P<other>\S)")


def tokens(words, start):
    """Tokens of `words` from `start`, as (kind, text, end)."""
    pos = start
    while pos < len(words):
        m = TOKEN.match(words, pos)
        kind = m.lastgroup
        if kind != "ws":
            yield kind, m.group(kind), m.end()
        pos = m.end()


class Parser:
    """Recursive descent over one citation group starting at «Artikel»/«Art.».

    group   := ART art (SEP ART? art)*
    art     := NUM ff.? (ABS para (SEP ABS? para)* | BST letter … | ZIF num …)? SATZ?
    para    := NUM (BST letter (SEP BST? letter)* | ZIF num (SEP num)*)? SATZ?
    letter  := LET (ZIF NUM (SEP ZIF? NUM)*)?
    SATZ    := «erster|zweiter|dritter|letzter Satz»

    A number after a separator at paragraph level is read as another paragraph
    of the same article when it is not followed by «Absatz» and the article
    (in this act) has such a paragraph; otherwise as another article. This is
    how «Artikel 21 Absatz 2, 28 und 29 Absätze 1 und 2» and «Artikel 118h
    Absatz 1, 2 oder 4» are told apart. A range «a–d» names its two ends.
    """

    def __init__(self, words, start, paths_of, all_paths=None):
        self.toks = list(tokens(words, start))
        self.i = 0
        self.paths_of = paths_of     # article id -> set of paths, or None
        self.all_paths = all_paths or (lambda aid: None)   # article id -> every path, or None
        self.targets = []
        self.end = start

    def peek(self, k=0):
        j = self.i + k
        return self.toks[j] if j < len(self.toks) else ("eof", "", self.end)

    def take(self):
        t = self.toks[self.i]
        self.i += 1
        self.end = t[2]
        return t

    def group(self):
        assert self.peek()[0] == "art"
        self.take()
        if self.peek()[0] != "num":
            return False
        self.article()
        while True:
            k = 0
            if self.peek()[0] != "sep":
                break
            k = 1
            if self.peek(1)[0] == "art":
                k = 2
            if self.peek(k)[0] != "num":
                break
            for _ in range(k):
                self.take()
            self.article()
        return True

    def satz(self):
        if self.peek()[0] == "satz":
            self.take()

    def article(self):
        art = self.take()[1]
        if self.peek()[0] == "ff":
            self.take()
        kind = self.peek()[0]
        if kind == "bst":        # an article without numbered paragraphs
            self.take()
            self.letters(art, "")
            self.satz()
            return
        if kind == "zif":
            self.take()
            self.numbers(art, "")
            self.satz()
            return
        if kind != "abs":
            self.targets.append((art, ""))
            self.satz()
            return
        self.take()
        self.para(art)
        while self.peek()[0] == "sep":
            if self.peek(1)[0] == "abs" and self.peek(2)[0] == "num":
                self.take(); self.take(); self.para(art)
                continue
            if self.peek(1)[0] != "num":
                break
            nxt = self.peek(1)[1]
            followed_by_abs = self.peek(2)[0] == "abs"
            known = self.paths_of(art)
            if followed_by_abs or known is None or nxt not in known:
                break       # another article
            self.take()
            self.para(art)

    def para(self, art):
        if self.peek()[0] != "num":   # «Art. 12 Abs.» at the end of a unit: the article alone
            self.targets.append((art, ""))
            return
        num = self.take()[1]
        kind = self.peek()[0]
        if kind == "bst":
            self.take()
            self.letters(art, num)
        elif kind == "zif":
            self.take()
            self.numbers(art, num)
        else:
            self.targets.append((art, num))
        self.satz()

    def letters(self, art, prefix):
        self.letter(art, prefix)
        while self.peek()[0] == "sep":
            if self.peek(1)[0] == "bst" and self.peek(2)[0] == "let":
                self.take(); self.take(); self.letter(art, prefix)
            elif self.peek(1)[0] == "let":
                self.take(); self.letter(art, prefix)
            else:
                break

    def numbers(self, art, prefix):
        """Ziffern below `prefix` (a paragraph, a letter, or the article)."""
        if self.peek()[0] != "num":
            self.targets.append((art, prefix))
            return
        join = (lambda z: f"{prefix}/{z}") if prefix else (lambda z: z)

        def one():
            n = self.take()[1]
            known = None if prefix else self.paths_of(art)
            if known and n not in known and "Z" + n in known:
                # The numbered points of BV Art. 196 and 197 are «Z14», with paragraphs «Z14/1»:
                # «Artikel 196 Ziffer 14 Absatz 1 Bundesverfassung» (MWSTG Art. 25 Abs. 4).
                z = "Z" + n
                if self.peek()[0] == "abs" and self.peek(1)[0] == "num":
                    self.take()
                    z = f"{z}/{self.take()[1]}"
            elif known and n not in known and len(under := [q for q in self.all_paths(art) or ()
                                                              if re.fullmatch(r"\d+[a-z]*/" + re.escape(n), q)]) == 1:
                # «Vorbehalten bleibt Artikel 1170 Ziffer 7» (OR Art. 1174 Abs. 2): the points are
                # those of the article's one paragraph that has them, «1/7».
                z = under[0]
            else:
                z = join(n)
            if self.peek()[0] == "bst":      # «Ziffer 1bis Buchstabe b»
                self.take()
                self.letters(art, z)
            else:
                self.targets.append((art, z))
        one()
        while (self.peek()[0] == "sep" and self.peek(1)[0] == "num"
               and self.peek(2)[0] not in ("abs", "zif")):
            if not prefix:
                # «Artikel 165 Ziffer 1, 166 und 167»: at article level a number the
                # article has no Ziffer of is the next article, as for paragraphs.
                known = self.paths_of(art)
                if known is None or (self.peek(1)[1] not in known and "Z" + self.peek(1)[1] not in known):
                    break
            else:
                # «Art. 91 Abs. 1 Ziff. 2 und 275» (StGB Art. 323 Abs. 2): below a paragraph too, a
                # number it has no Ziffer of is the next article, if the act is known.
                full = self.all_paths(art)
                if full and f"{prefix}/{self.peek(1)[1]}" not in full:
                    break
            self.take()
            one()

    def letter(self, art, num):
        if self.peek()[0] != "let":
            self.targets.append((art, num))
            return
        let = self.take()[1]
        path = f"{num}/{let}" if num else let
        if self.peek()[0] != "zif":
            self.targets.append((art, path))
            return
        self.take()
        self.numbers(art, path)


# An act named by its abbreviation (two capitals: OR, ZGB, SchKG, BankG, FINMAG,
# GwV-FINMA) or by a name of the usual forms.
# An abbreviation joined to a word names no act: «im Rahmen der SST-Berichterstattung» (AVO-FINMA
# Art. 24 Abs. 3).
ACT_NAME = (r"(?:[A-ZÄÖÜ][A-Za-zÄÖÜäöü]*[A-Z][A-Za-z]*(?:-[A-Z]+)?(?!-[A-Za-zÄÖÜäöü])"
            # «des DNA-Profil-Gesetzes» (StGB Art. 354 Abs. 4 Bst. a): a compound whose last part is the kind.
            r"|(?:[A-ZÄÖÜ][A-Za-zÄÖÜäöüß]*-)+(?:Gesetz|Gesetzes|Verordnung|Abkommens?|Reglements?)"
            # «Arzneimittel-Bewilligungsverordnung» (MWSTV Art. 49 Bst. d): a hyphenated compound.
            r"|[A-ZÄÖÜ][a-zäöüß]*(?:-[A-ZÄÖÜ][a-zäöüß]*)*(?:gesetz|gesetzes|gesetzbuch|gesetzbuches|gesetzbuchs|recht|rechts|rechtes"
            r"|verordnung|ordnung|abkommen|übereinkommen|vertrag|vertrages|beschluss|beschlusses|reglement|reglements"
            r"|verfassung))\b")
# Words that name an act on their own: «des Gesetzes», «der Richtlinie 2014/65/EU».
ACT_WORD = (r"(?:Gesetz|Gesetzes|Rechts|Schlusstitels|Übergangsbestimmungen|Reglement|Reglements|Vertrag|Vertrages|Abkommen|Abkommens|Übereinkommens"
            r"|Beschluss|Beschlusses|Richtlinie|Verfassung|Bundesverfassung|Statuten|Konkordat|Konkordats"
            r"|[A-ZÄÖÜ][a-zäöüß]*(?:abkommens|übereinkommens|verfassung|richtlinie))\b")
# After the citation, the act it belongs to: «des Bankengesetzes», «der FINMA-Verordnung», «BankG»,
# «Bundesverfassung» (MWSTG Art. 25 Abs. 4: «Artikel 196 Ziffer 14 Absatz 1 Bundesverfassung»; the
# parser stops after «Ziffer 14», so a paragraph may stand before the act).
# An article, paragraph or other word after «des/der» is no act: «Artikel 68 Absatz 1 der
# Positionsklasse Banken».
OTHER_ACT = re.compile(r"^\s*,?\s*(?:(?:Absatz|Abs\.)\s+\d+[a-z]*\s+)?(?:(?:des|der|vom|im|in der|in dem|gemäss dem|gemäss der)\s+(?!vorliegenden)"
                       r"(?:(?:[a-zäöü]+|Schweizerischen)\s+)?(?:[A-ZÄÖÜ][a-zäöüß]*-\s+(?:und|oder)\s+)?"
                       r"(?=" + ACT_NAME + "|" + ACT_WORD + r")"
                       # «… mit Ausnahme der Artikel 63 … sowie 77 Absatz 4 das VStrR anwendbar» (MWSTG
                       # Art. 103 Abs. 1): the act in the nominative; an authority is no act.
                       r"|das\s+(?!(?:FINMA|SNB|MROS|EFD|EBK|UEK|ESTV|EFK|WEKO|SECO|EDA|EJPD|BJ|BAZG|OAK)\b)(?=" + ACT_NAME + r")"
                       r"|(?=" + ACT_NAME + r"))")
# «… des neuen Rechts» in a transitional provision: the citing act as amended.
SAME_ACT = re.compile(r"^\s*,?\s*(?:dieses|dieser|des vorliegenden|der vorliegenden|des neuen Rechts)\b")
# «Im Sinne des Bankengesetzes gelten:»: the act stands at the end of the introduction. An act
# cited in the middle («… und Artikel 4 der Verordnung vom 13. November 1985 … können im Rahmen
# der Anrechenbarkeit nach Artikel 61 berücksichtigt werden, wenn:») does not name the items' act.
# Authorities written in capitals are no acts: «die Aufsichtstätigkeit der FINMA (Art. 7–23)».
AUTHORITY = r"(?!(?:FINMA|SNB|MROS|EFD|EBK|UEK|ESTV|BAZG|EFK|WEKO|SECO|EDA|EJPD|BJ|fedpol|OAK)\b(?!-))"
# «… muss die steuerpflichtige Person für die Abrechnung mit der ESTV die folgenden Werte …
# festhalten:» (MWSTV Art. 127 Abs. 1): an authority names no act.
INTRO_NAMES_ACT = re.compile(r"(?:des|der|im|nach dem|gemäss dem)\s+" + AUTHORITY + ACT_NAME
                             + r"(?:(?!Artikel|Art\.)[^:])*:?\s*$")
# A finite verb in between ends the act's phrase: «Banken nach FINIG können … (Art. 14 Abs. 1)».
FINITE = r"\b(?:kann|können|muss|müssen|ist|sind|wird|werden|hat|haben|gilt|gelten|darf|dürfen|soll|sollen)\b"
# A right or a part of an act is no act: «gilt das Mietrecht (Art. 259d und 259e)», «das gleiche
# Retentionsrecht wie der Vermieter für Mietzinsforderungen (Art. 268 ff.)» (OR Art. 287, 299c).
# Of the «…recht» names only these name acts.
NOT_A_RIGHT = r"(?!(?!Obligationen|Verwaltungsstraf)[A-ZÄÖÜ][a-zäöüß]*rechte?s?\b)"
PAREN_AFTER_ACT = re.compile(r"(?<![\wÄÖÜäöü-])" + AUTHORITY + NOT_A_RIGHT + ACT_NAME
                             + r"(?:(?!" + FINITE + r")[^;]){0,160}\($")
# «Artikel 4 in der Fassung vom 1. März 2013»: an earlier version, neither checked nor counted.
EARLIER_VERSION = re.compile(r"^\s*,?\s*(?:\S+\s+){0,8}?in der (?:bis \S+ \S+ \S+ geltenden )?Fassung (?:vom|gemäss)")
# A list of what a clause repeals cites provisions that are repealed by it: «Mit dem Inkrafttreten
# dieses Gesetzes werden aufgehoben: 1. Artikel 159 und 463 des Obligationenrechts» (OR Art. 6 SchlB X).
REPEAL_INTRO = re.compile(r"\b(?:werden|wird)\s+aufgehoben\s*:\s*$")
# A repealed act named with its date in the parenthesis: «(BG vom 14. Juni 1881 über das
# Obligationenrecht, Art. 552–715 und 720–880)» (OR Art. 18 SchlB XXIV).
EARLIER_ACT_BEFORE = re.compile(r"\((?:BG|Bundesgesetz(?:es)?)\s+vom\s+\d{1,2}\.\s+\S+\s+\d{4}[^()]{0,120},\s*$")
# In a commencement clause, provisions of an act amended in an annex:
# «Anhang Ziffer 4 (Verwaltungsgerichtsgesetz), Gliederungstitel vor Artikel 31».
ANNEX_ACT = re.compile(r"Anhang\s+Ziff(?:er|\.)\s*\d+\s*\([^)]*\)[^;:]*$")
# Words that join a citation to the next one, which then names the act for
# both: «… in Verbindung mit Artikel 13 BankG», «… oder nach Artikel 5 FIDLEG»,
# «Artikel 25–37 … mit Ausnahme von Artikel 37g … des Bankengesetzes».
CHAIN = re.compile(r"^\s*,?\s*(?:in Verbindung mit|i\.\s*V\.\s*m\.|mit Ausnahme von|(?:und|oder|sowie|bzw\.|beziehungsweise)"
                   r"(?:\s+(?:nach|gemäss|von|im Sinne von|den|der|die))*"
                   r"|(?:und|oder|sowie)\b[^.;:()]{0,80}?\b(?:nach|gemäss|im Sinne von))"
                   r"\s*(?:den\s+|der\s+|des\s+)?(?:Artikel[ns]?\b|Art\.)")
TITLE_FOLLOWS = re.compile(r"^\s*,?\s*(?:des|der|dem)\s+(?:Verordnung|Bundesgesetz|Bundesbeschluss)")
ART_START = re.compile(r"\bArtikel[ns]?\b|\bArt\.")  # «des Artikels 1042» (OR Art. 1051)


def citations(abbrev, arts_by_id, words, intro="", external=None, chained=None):
    """Citations of this act in `words`: ([(text, article, path)], external count).

    If `external` is a list, each citation of another act is appended to it as
    (text, [(article, path)], words after, words before, list introduction), so
    that tools/enrich.py can identify the act it names. If `chained` is a set, the text of each
    citation of another act that takes its act from the citation it is chained to is added."""
    def paths_of(aid):
        a = arts_by_id.get(aid)
        return None if a is None else {p.split("/")[0] for p, _ in a.subs}

    def all_paths(aid):
        a = arts_by_id.get(aid)
        return None if a is None else {p for p, _ in a.subs}

    groups, pos = [], 0
    while True:
        m = ART_START.search(words, pos)
        if not m:
            break
        p = Parser(words, m.start(), paths_of, all_paths)
        if not p.group():
            pos = m.end()
            continue
        pos = p.end
        rest = words[p.end:p.end + 80]
        before = words[max(0, m.start() - 160):m.start()]
        own = r"\s*,?\s*" + re.escape(abbrev) + r"(?![\w-])"
        if EARLIER_VERSION.match(rest) and (re.match(own, rest) or not OTHER_ACT.match(rest)):
            cls = "earlier"
        elif (intro and REPEAL_INTRO.search(intro)) or EARLIER_ACT_BEFORE.search(before):
            cls = "earlier"
        elif SAME_ACT.match(rest) or re.match(own, rest):
            cls = "same"
        elif CHAIN.match(rest):
            cls = "chain"
        elif OTHER_ACT.match(rest) or PAREN_AFTER_ACT.search(before) or ANNEX_ACT.search(before):
            cls = "other"
        elif intro and INTRO_NAMES_ACT.search(intro) and not re.search(re.escape(abbrev) + r"(?![\w-])", intro) \
                and not re.search(r"\b(?:dieser Verordnung|dieses Gesetzes)\b", intro) \
                and not before.rstrip().endswith("("):
            # A list introduced by «… des BankG:» cites that act, unless the citation is a
            # parenthetical cross-reference «(Art. 42i Abs. 1)» within the item.
            cls = "other"
        else:
            cls = "same"
        if cls == "other" and TITLE_FOLLOWS.match(rest):
            # «… der Verordnung der FINMA vom 6. März 2024 über die Kreditrisiken der Banken und
            # Wertpapierhäuser (KreV-FINMA)»: the title runs past the window; keep it whole, up to
            # its parenthesis, so that the act can be named by it.
            t = re.match(r"[^()]{0,300}\([^()]{1,60}\)", words[p.end:])
            if t and len(t.group(0)) > len(rest):
                rest = t.group(0)
        groups.append((norm_space(words[m.start():p.end]), p.targets, cls, rest, before))
    # A chained citation takes the classification of the one it is joined to.
    resolved = "same"
    out, ext = [], 0
    for text, targets, cls, rest, before in reversed(groups):
        was_chain = cls == "chain"
        if was_chain:
            cls = resolved
        resolved = cls
        if cls == "earlier":
            continue
        if cls == "other":
            ext += len(targets)
            if external is not None:
                external.insert(0, (text, list(dict.fromkeys(targets)), rest, before, intro))
            if was_chain and chained is not None:
                chained.add(text)
        else:
            out[:0] = [(text, t, sub) for t, sub in dict.fromkeys(targets)]
    return out, ext


def resolve(arts, target, sub):
    """Positions of the cited article and subdivision; out of range if absent."""
    ids = [a.id for a in arts]
    if target not in ids:
        return len(ids), None
    i = ids.index(target)
    if not sub:
        return i, None
    paths = [p for p, _ in arts[i].subs]
    return i, (paths.index(sub) if sub in paths else len(paths))


def fault_of(status):
    """`Status.fault`: citing a provision not in force."""
    return "notYetInForce" if status == "notYetInForce" else "repealed"


def check(arts, ai, si, target, sub):
    """Python mirror of `Ref.check`, for the expected fault list."""
    if ai >= len(arts) or arts[ai].id != target:
        return "noArticle"
    a = arts[ai]
    # `Article.missingSub`: a repealed article keeps no subdivisions; citing one is citing the repeal.
    missing = "noSubdivision" if a.status == "inForce" else fault_of(a.status)
    if si is None:
        if sub:
            return missing
        return None if a.status == "inForce" else fault_of(a.status)
    if si >= len(a.subs) or a.subs[si][0] != sub:
        return missing
    if a.status == "inForce" and a.subs[si][1] == "inForce":
        return None
    return fault_of(a.subs[si][1] if a.status == "inForce" else a.status)


# ---------------------------------------------------------------------------
# Lean output

def lstr(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def lean_act(act, arts, refs, fault_list, dup_arts, dup_subs, ns="SwissLaw.Gen", annexes=(), headings=False):
    mod = lean_ident(act["abbrev"])
    L = []
    L.append(f"-- Generated by tools/{'generate' if ns == 'SwissLaw.Gen' else 'upcoming'}.py from the Fedlex "
             "Akoma Ntoso XML. Do not edit by hand.")
    L.append("import SwissLaw.Kernel.Structure")
    L.append("")
    L.append("set_option maxRecDepth 100000")
    L.append("set_option maxHeartbeats 0")
    L.append("")
    L.append(f"namespace {ns}.{mod}")
    L.append("open SwissLaw.Fedlex")
    L.append("")
    L.append(f"/-- {act['title']} ({act['abbrev']}, SR {act['sr']}), consolidated version of {act['version']}. -/")
    L.append("def act : Act :=")
    L.append(f"  {{ short := {lstr(act['abbrev'])}, sr := {lstr(act['sr'])}, eli := {lstr('eli/cc/' + act['eli'])},")
    L.append(f"    version := {lstr(act['version'])},")
    L.append("    articles := [")
    for k, a in enumerate(arts):
        subs = ", ".join(f"({lstr(p)}, .{s})" for p, s in a.subs)
        sep = "," if k < len(arts) - 1 else ""
        head = f", heading := {lstr(a.heading)}" if headings and a.heading else ""
        L.append(f"      {{ id := {lstr(a.id)}, status := .{a.status}, subs := [{subs}]{head} }}{sep}")
    if annexes:
        L.append("    ],")
        L.append("    annexes := [")
        for k, a in enumerate(annexes):
            subs = ", ".join(f"({lstr(p)}, .{s})" for p, s in a.subs)
            sep = "," if k < len(annexes) - 1 else ""
            L.append(f"      {{ id := {lstr(a.id)}, status := .{a.status}, subs := [{subs}] }}{sep}")
    L.append("    ] }")
    L.append("")
    L.append("/-- Citations of provisions of this act, as found in its words. -/")
    L.append("def refs : List Ref := [")
    for k, (site, text, target, sub, ai, si) in enumerate(refs):
        sep = "," if k < len(refs) - 1 else ""
        sis = "none" if si is None else f"some {si}"
        L.append(f"  {{ site := {lstr(site)}, text := {lstr(text)}, art := {lstr(target)}, path := {lstr(sub)},"
                 f" artIdx := {ai}, subIdx := {sis} }}{sep}")
    L.append("]")
    L.append("")
    fl = ", ".join(f"({lstr(s)}, {lstr(t)}, .{f})" for s, t, f in fault_list)
    L.append("/-- The citations that do not resolve to a provision in force: exactly these. -/")
    L.append(f"theorem ref_faults : faults act refs = [{fl}] := by decide +kernel")
    L.append("")
    if dup_arts:
        da = ", ".join(lstr(x) for x in dup_arts)
        L.append("/-- Article designations used more than once. -/")
        L.append(f"theorem duplicate_articles : duplicateArticles act = [{da}] := by decide +kernel")
    else:
        L.append("/-- No article designation is used twice. -/")
        L.append("theorem ids_distinct : act.idsDistinct = true := by decide +kernel")
        L.append("")
        L.append("theorem ids_nodup : act.ids.Nodup := Act.idsDistinct_nodup ids_distinct")
    L.append("")
    if dup_subs:
        ds = ", ".join(lstr(x) for x in dup_subs)
        L.append("/-- Subdivision designations used more than once within an article. -/")
        L.append(f"theorem duplicate_subs : duplicateSubs act = [{ds}] := by decide +kernel")
    else:
        L.append("/-- No subdivision designation is used twice within an article. -/")
        L.append("theorem subs_distinct : act.subsDistinct = true := by decide +kernel")
    L.append("")
    L.append(f"end {ns}.{mod}")
    return "\n".join(L) + "\n"


def internal(abbrev, arts, implicit_rows=None):
    """An act's citations of itself: (refs, external count, faults, duplicate article ids,
    duplicate subdivision ids)."""
    refs, ext = [], 0
    by_id = {x.id: x for x in arts}
    for a in arts:
        for path, words, intro in a.texts:
            found, e = citations(abbrev, by_id, words, intro)
            ext += e
            for text, target, sub in found:
                if target not in by_id and re.search(ACT_NAME, a.basis or ""):
                    # The act is not named; the article's basis line names
                    # another act, in which the cited article is to be read.
                    ext += 1
                    if implicit_rows is not None:
                        implicit_rows.append((abbrev, a.id + ("/" + path if path else ""),
                                              norm_space(text), a.basis))
                    continue
                ai, si = resolve(arts, target, sub)
                site = a.id + ("/" + path if path else "")
                refs.append((site, norm_space(text), target, sub, ai, si))
    fault_list = []
    for site, text, target, sub, ai, si in refs:
        f = check(arts, ai, si, target, sub)
        if f:
            fault_list.append((site, text, f))
    ids = [a.id for a in arts]
    dup_arts = list(dict.fromkeys(i for i in ids if ids.count(i) > 1))
    dup_subs = []
    for a in arts:
        ps = [p for p, _ in a.subs]
        dup_subs += [f"{a.id}/{p}" for p in dict.fromkeys(p for p in ps if ps.count(p) > 1)]
    return refs, ext, fault_list, dup_arts, dup_subs


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    GEN.mkdir(parents=True, exist_ok=True)
    RESULTS.mkdir(exist_ok=True)
    summary, fault_rows, mods, implicit_rows = {}, [], [], []
    site_acts = []
    for act in acts:
        xml = CACHE / f"{act['abbrev']}.xml"
        if not xml.exists():
            sys.exit(f"{act['abbrev']}: no XML (run tools/fetch.py); nothing written for it would leave a stale module")
        arts = parse_act(xml)
        refs, ext, fault_list, dup_arts, dup_subs = internal(act["abbrev"], arts, implicit_rows)
        site_acts.append({
            "abbrev": act["abbrev"], "sr": act["sr"], "title": act["title"], "version": act["version"],
            "eli": "https://fedlex.data.admin.ch/eli/cc/" + act["eli"],
            "externalCitations": ext,
            "articles": [{"id": a.id, "heading": a.heading, "status": a.status,
                          "subs": [[p, st] for p, st in a.subs]} for a in arts],
            "citations": [{"site": site, "text": text, "art": target, "path": sub,
                           "fault": check(arts, ai, si, target, sub)}
                          for site, text, target, sub, ai, si in refs],
        })
        mod = lean_ident(act["abbrev"])
        annexes = parse_annexes(CACHE / f"{act['abbrev']}.xml")
        (GEN / f"{mod}.lean").write_text(lean_act(act, arts, refs, fault_list, dup_arts, dup_subs, annexes=annexes,
                                                             headings=True))
        mods.append(mod)
        summary[act["abbrev"]] = {
            "sr": act["sr"], "version": act["version"],
            "articles": len(arts),
            "articlesRepealed": sum(a.status == "repealed" for a in arts),
            "subdivisions": sum(len(a.subs) for a in arts),
            "subdivisionsRepealed": sum(s == "repealed" for a in arts for _, s in a.subs),
            "internalCitations": len(refs),
            "internalCitationFaults": len(fault_list),
            "externalCitations": ext,
            "duplicateArticles": len(dup_arts),
            "duplicateSubdivisions": len(dup_subs),
        }
        for site, text, f in fault_list:
            fault_rows.append((act["abbrev"], site, text, f))
        print(f"{act['abbrev']:10} {len(arts):4} articles, {len(refs):4} citations, "
              f"{len(fault_list):3} faults, {ext:4} external", flush=True)
    (ROOT / "SwissLaw" / "Gen.lean").write_text(
        "-- Generated by tools/generate.py. Do not edit by hand.\n"
        + "".join(f"import SwissLaw.Gen.{m}\n" for m in mods))
    docs = ROOT / "docs" / "data"
    docs.mkdir(parents=True, exist_ok=True)
    (docs / "structure.json").write_text(
        json.dumps({"generated": "tools/generate.py", "acts": site_acts}, ensure_ascii=False,
                   separators=(",", ":")) + "\n", encoding="utf-8")
    (RESULTS / "structure.json").write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n")
    with open(RESULTS / "implicit-act-refs.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "site", "citation", "basis line"])
        w.writerows(dict.fromkeys(implicit_rows))
    with open(RESULTS / "ref-faults.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "site", "citation", "fault"])
        w.writerows(fault_rows)


if __name__ == "__main__":
    main()
