#!/usr/bin/env python3
"""Build a consolidated version that Fedlex lists but has not published yet.

Fedlex lists a consolidation for every date on which an act changes, but its text
(the XML) appears only shortly before that date. For a date further ahead the
project builds the version itself, from a published consolidation and the act
that changes it, as the Federal Chancellery would:

  amendments  the `mod`s of an amending act (AS), whose quoted paragraphs and items
              replace or are inserted into the articles of the base version
              (matched by their eId: art_32/para_2_bis, art_32/para_1/lbl_c);
              A quoted paragraph or item that reads only «Aufgehoben» («Abrogé»,
              «Abrogato») repeals it: its content becomes «…», as the
              consolidations print a repealed paragraph. A quoted article is a new
              article (or replaces the article of that number), placed among the
              articles of its chapter in printed order;
  renumber    eIds to rename before the amendments apply ({"art_5": "art_6",
              "art_7/para_2": "art_7/para_3"}): the article or paragraph moves to
              its new number, and its <num> is rewritten;
  lapse       an amendment limited in time («in Kraft vom 1. Jan. 2024 bis zum
              31. Dez. 2028»): its provisions are removed and the ones it replaced
              are restored from the version before it.

tools/upcoming.json says, per step, which versions are built and how
(`built`). The result goes to .cache/fedlex/<abbrev>[.FRA|.ITA]@<date>.xml, as a
fetched version would, and .cache/fedlex/built.json records which files were built
and from what. `tools/fetch.py --upcoming` asks Fedlex again each time and replaces
a built version once Fedlex publishes the real one.

  python3 -I tools/consolidate.py     (run by tools/fetch.py --upcoming)
  python3 -I tools/consolidate.py --selftest   (the cases on an invented act)
"""
import copy, hashlib, json, pathlib, re, sys, urllib.request
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import fetch as f  # noqa: E402

ROOT = f.ROOT
CACHE = f.CACHE
OC = CACHE / "oc"
BUILT = CACHE / "built.json"
AKN = "http://docs.oasis-open.org/legaldocml/ns/akn/3.0"
A = "{" + AKN + "}"
LANGS = ("DEU", "FRA", "ITA")
SUFFIX = {"DEU": "", "FRA": ".FRA", "ITA": ".ITA"}
OC_QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <https://fedlex.data.admin.ch/eli/oc/{eli}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/{lang}> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(STRENDS(STR(?url), ".xml")) }}"""

ET.register_namespace("", AKN)


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def amending_act(eli, lang):
    """The XML of an amending act (AS), fetched once into .cache/fedlex/oc/."""
    OC.mkdir(parents=True, exist_ok=True)
    out = OC / f"{eli.replace('/', '-')}{SUFFIX[lang]}.xml"
    if not out.exists():
        urls = f.sparql(OC_QUERY.format(eli=eli, lang=lang))
        if not urls:
            raise RuntimeError(f"AS {eli}: Fedlex lists no XML in {lang}")
        with urllib.request.urlopen(sorted(urls)[-1], timeout=300) as r:
            out.write_bytes(r.read())
    return out


def version_file(act, version, lang):
    """The cached XML of a version: '' is the one in force (tools/acts.json)."""
    if not version or version == act["version"]:
        return CACHE / f"{act['abbrev']}{SUFFIX[lang]}.xml"
    p = CACHE / f"{act['abbrev']}{SUFFIX[lang]}@{version}.xml"
    if not p.exists():
        f.fetch(act, version=version, lang=lang)
    return p


def index(root):
    """eId → (element, parent)."""
    out = {}
    for parent in root.iter():
        for ch in parent:
            e = ch.get("eId")
            if e:
                out[e] = (ch, parent)
    return out


LATIN = ["", "bis", "ter", "quater", "quinquies", "sexies", "septies", "octies", "novies", "decies"]
LATIN_RE = "|".join(sorted(LATIN[1:], key=len, reverse=True))


def order_key(eid_tail):
    """«para_2_bis» → (2, 1), «lbl_d_bis» and «lbl_dbis» → (d, 1): printed order."""
    m = re.match(r"(?:para|lbl|art)_(\d+|[a-z])?_?(" + LATIN_RE + r")?$", eid_tail)
    if not m or not (m.group(1) or m.group(2)):
        return (0, 0, eid_tail)
    base = m.group(1) or ""
    num = int(base) if base.isdigit() else (ord(base) - ord("a") + 1 if base else 0)
    return (num, LATIN.index(m.group(2) or ""), "")


def rebase(elem, old, new):
    """Rewrite the eIds of a quoted element from the amending act's (mod_u2/para_1) to the act's (art_32/para_1)."""
    for e in elem.iter():
        if e.get("eId", "").startswith(old):
            e.set("eId", new + e.get("eId")[len(old):])


def place(parent, elem, kind):
    """Insert elem among parent's children of the same kind, in printed order."""
    tail = elem.get("eId").split("/")[-1]
    sibs = [c for c in parent if c.tag == elem.tag]
    after = None
    for c in sibs:
        if order_key(c.get("eId", "").split("/")[-1]) < order_key(tail):
            after = c
    pos = list(parent).index(after) + 1 if after is not None else (
        list(parent).index(sibs[0]) if sibs else len(parent))
    parent.insert(pos, elem)


def article_of(mod):
    """«Art. 32 Abs. 1 Bst. c und 2bis» → art_32; «Art. 41a» → art_41_a."""
    return article_of_text("".join(mod.find(A + "ref").itertext()))


def article_of_text(ref):
    m = re.match(r"\s*(?:Art|art)\.\s*(\d+)\s*(bis|ter|quater|quinquies|sexies|septies|octies|[a-z])?(?![a-z])", ref)
    if not m:
        raise RuntimeError(f"cannot read the article of «{ref}»")
    return "art_" + m.group(1) + ("_" + m.group(2) if m.group(2) else "")


REPEALED_WORDS = re.compile(r"^\s*(?:Aufgehoben|Abrogé|Abrogée|Abrogato|Abrogata)\s*$")


def repealed(q):
    """A quoted paragraph or item whose whole text is «Aufgehoben»."""
    content = [c for c in q if c.tag not in (A + "num",)]
    text = "".join("".join(c.itertext()) for c in content)
    return bool(REPEALED_WORDS.match(text))


def mark_repealed(q):
    """Keep the number, replace the content by «…», as a consolidation prints it."""
    for c in list(q):
        if c.tag != A + "num":
            q.remove(c)
    content = ET.SubElement(q, A + "content")
    ET.SubElement(content, A + "p").text = "…"


def article_key(eid):
    """«art_41_a» → printed order of articles."""
    m = re.match(r"art_(\d+)(?:_([a-z]+))?$", eid)
    if not m:
        return (10 ** 6, 0, eid)
    latin = ["", "bis", "ter", "quater", "quinquies", "sexies", "septies", "octies", "novies", "decies"]
    suf = m.group(2) or ""
    return (int(m.group(1)), latin.index(suf) if suf in latin else 10 + ord(suf[0]) - ord("a"), suf)


def insert_article(root, art):
    """Put a new article after the last article that precedes it in printed order,
    in that article's parent; replace an article of the same number."""
    ix = index(root)
    eid = art.get("eId")
    if eid in ix:
        old, par = ix[eid]
        par[list(par).index(old)] = art
        return
    before = [(article_key(e), el, par) for e, (el, par) in ix.items()
              if el.tag == A + "article" and article_key(e) < article_key(eid)]
    if not before:
        raise RuntimeError(f"no article precedes {eid}")
    _, prev, par = max(before, key=lambda x: x[0])
    par.insert(list(par).index(prev) + 1, art)


def renumber(root, mapping):
    """Rename eIds (and everything below them) and rewrite the <num> of the element."""
    for old, new in mapping.items():
        ix = index(root)
        if old not in ix:
            raise RuntimeError(f"renumber: {old} is not in the base version")
        el = ix[old][0]
        rebase(el, old, new)
        num = el.find(A + "num")
        tail = new.split("/")[-1]
        m = re.match(r"(?:art|para|lbl)_(\d+|[a-z])(?:_([a-z]+))?$", tail)
        if num is not None and m:
            base, suf = m.group(1), m.group(2) or ""
            for ch in list(num):
                num.remove(ch)
            if tail.startswith("art_"):
                num.text = f"Art. {base}" + (" " if suf else "")
            elif tail.startswith("lbl_"):
                num.text = base
            else:
                num.text = base
            if suf:
                sup = ET.SubElement(num, A + "sup")
                sup.text = suf
                sup.tail = ". " if tail.startswith("lbl_") else ""
            elif tail.startswith("lbl_"):
                num.text += ". "


SENTENCE = re.compile(r"\b(?:(erster|zweiter|dritter|vierter|fünfter|letzter)\s+Satz"
                      r"|(1re|2e|3e|4e|5e)\s+phrase|(primo|secondo|terzo|quarto|quinto)\s+periodo)")
ORDINAL = {"erster": 1, "zweiter": 2, "dritter": 3, "vierter": 4, "fünfter": 5, "letzter": -1,
           "1re": 1, "2e": 2, "3e": 3, "4e": 4, "5e": 5,
           "primo": 1, "secondo": 2, "terzo": 3, "quarto": 4, "quinto": 5}
INTRO = re.compile(r"Einleitungssatz|phrase introductive|frase introduttiva")
PART = re.compile(r"\b(?:Abs\.|al\.|cpv\.|Bst\.|let\.|lett\.|Ziff\.|ch\.|n\.)|Satz|phrase|periodo"
                  r"|Einleitungssatz|introductive|introduttiva")
ABBREV = re.compile(r"(?:Art|Abs|Bst|Ziff|Nr|al|art|let|lett|ch|cpv|n|vgl|bzw|z\.\s?B|ff|lit|Rz|cf|etc)\.$")


def text_of(el):
    """Text of an element without its footnotes."""
    el = copy.deepcopy(el)
    for parent in list(el.iter()):
        for ch in list(parent):
            if ch.tag == A + "authorialNote":
                tail = ch.tail
                parent.remove(ch)
                if tail:
                    parent.text = (parent.text or "") + tail
    return re.sub(r"\s+", " ", "".join(el.itertext())).strip()


def sentences(text):
    """Split at «. X», not after an abbreviation such as «Art.»."""
    out, start = [], 0
    for m in re.finditer(r"(?<=[.!?])\s+(?=[A-ZÄÖÜÀ-ÝL«])", text):
        last = text[start:m.start()].split(" ")[-1].lstrip("(")
        if ABBREV.fullmatch(last):
            continue
        out.append(text[start:m.start()])
        start = m.end()
    out.append(text[start:])
    return out


def set_text(p, text):
    for ch in list(p):
        p.remove(ch)
    p.text = text


def replace_sentence(target, quoted, n):
    """«Art. 115 Abs. 3 dritter Satz»: the quoted «... X.» replaces the n-th sentence."""
    p_old = target.find(f".//{A}content/{A}p")
    new = re.sub(r"^\s*(?:\.\.\.|…)\s*", "", text_of(quoted.find(f".//{A}content")))
    ss = sentences(text_of(p_old))
    i = n - 1 if n > 0 else len(ss) - 1
    if i >= len(ss):
        ss.append(new)
    else:
        ss[i] = new
    set_text(p_old, " ".join(ss))


def replace_intro(target, quoted):
    """«Art. 17c Abs. 5 Einleitungssatz»: only the sentence before the list changes."""
    new = text_of(quoted.find(f".//{A}content"))
    intro = target.find(f".//{A}listIntroduction")
    if intro is None:
        set_text(target.find(f".//{A}content/{A}p"), new)
    else:
        set_text(intro, new)


def number_single_paragraph(art):
    """An article with one unnumbered paragraph that gets a second: the first becomes 1."""
    single = [c for c in art if c.tag == A + "paragraph" and c.get("eId", "").endswith("/para")]
    if single:
        p = single[0]
        rebase(p, p.get("eId"), p.get("eId") + "_1")
        num = ET.Element(A + "num")
        num.text = "1"
        p.insert(0, num)


def whole_article(root, mod, art_id, ref):
    """«Art. 42b Privilegierter Betrag»: the quoted paragraphs are the whole article; the
    heading is in the reference, the basis line in a first unnumbered paragraph."""
    ix = index(root)
    m = re.match(r"\s*Art\.\s*\d+\s*(?:" + LATIN_RE + r"|[a-z])?(?![a-z])\s*(.*)$", ref)
    heading = m.group(1).strip() if m else ""
    old = ix.get(art_id, (None, None))[0]
    art = ET.Element(A + "article", {"eId": art_id})
    if old is not None and old.find(A + "num") is not None:
        art.append(copy.deepcopy(old.find(A + "num")))
    else:
        num = ET.SubElement(art, A + "num")
        mm = re.match(r"art_(\d+)(?:_(\w+))?$", art_id)
        num.text = f"Art. {mm.group(1)}"
        if mm.group(2):
            ET.SubElement(num, A + "sup").text = mm.group(2)
    if heading:
        ET.SubElement(art, A + "heading").text = heading
    mod_id = mod.get("eId")
    for q in mod.find(A + "quotedStructure"):
        q = copy.deepcopy(q)
        sub = q.find(f".//{A}subheading")
        if q.find(A + "num") is None and sub is not None:
            art.append(sub)
            continue
        rebase(q, mod_id, art_id)
        art.append(q)
    insert_article(root, art)


def apply_mod(root, mod):
    """Merge one `mod` of an amending act into the act."""
    ref = text_of(mod.find(A + "ref"))
    if not PART.search(re.sub(r"^\s*Art\.\s*\S+", "", ref)) and not any(
            q.tag == A + "article" for q in mod.find(A + "quotedStructure")):
        whole_article(root, mod, article_of(mod), ref)
        return
    mod_id = mod.get("eId")
    qs = mod.find(A + "quotedStructure")
    arts = [q for q in qs if q.tag == A + "article"]
    for q in arts:
        q = copy.deepcopy(q)
        new_id = article_of(mod) if len(arts) == 1 else None
        if new_id is None:
            n = "".join(q.find(A + "num").itertext())
            new_id = article_of_text(n)
        old_id = q.get("eId")
        rebase(q, old_id, new_id)
        insert_article(root, q)
    if arts:
        return
    ix = index(root)
    art_id = article_of(mod)
    if art_id not in ix:
        raise RuntimeError(f"{art_id} is not in the base version")
    art = ix[art_id][0]
    sentence = SENTENCE.search(ref)
    for q in list(qs):
        q = copy.deepcopy(q)
        rebase(q, mod_id, art_id)
        target = ix.get(q.get("eId"))
        if sentence and target is not None:
            replace_sentence(target[0], q, ORDINAL[next(g for g in sentence.groups() if g)])
            continue
        if INTRO.search(ref) and target is not None and not q.findall(f".//{A}item"):
            # Only the introductory sentence is quoted. With items quoted as well («Abs. 1 Bst. g
            # und i Einleitungssatz sowie Ziff. 2», AS 2026/748), the intro is an item's: merged below.
            replace_intro(target[0], q)
            continue
        if repealed(q):
            mark_repealed(q)
        if q.tag == A + "paragraph" and target is None and q.find(A + "num") is not None:
            number_single_paragraph(art)
            ix = index(root)
        target = ix.get(q.get("eId"))
        items = q.findall(f".//{A}item")
        if target is not None and items and len(items) < len(target[0].findall(f".//{A}item")):
            # Only some items of the paragraph are quoted («Abs. 1 Bst. c»): each replaces
            # or is inserted into the list; the rest of the paragraph stays.
            merge_items(target[0], q)
        elif target is not None:
            old, par = target
            par[list(par).index(old)] = q
        else:
            place(art, q, q.tag)


def own_list(el):
    """The list directly below an element (its first blockList), or None."""
    return next(iter(el.iter(A + "blockList")), None)


def merge_items(old, new):
    """Merge the quoted list of `new` into that of `old`: a quoted introductory sentence and
    each quoted item replace theirs, a new item is placed in order; an item quoted with only
    some of its own items (Bst. i: «Einleitungssatz sowie Ziff. 2») is merged in turn, so that
    its other items (Ziff. 1) stay."""
    olist, nlist = own_list(old), own_list(new)
    li = nlist.find(A + "listIntroduction")
    oli = olist.find(A + "listIntroduction")
    if li is not None and oli is not None:
        olist[list(olist).index(oli)] = li
    for it in nlist.findall(A + "item"):
        if repealed(it):
            mark_repealed(it)
        here = [x for x in olist.findall(A + "item") if x.get("eId") == it.get("eId")]
        if not here:
            place(olist, it, "item")
        elif own_list(it) is not None and own_list(here[0]) is not None and \
                len(own_list(it).findall(A + "item")) < len(own_list(here[0]).findall(A + "item")):
            merge_items(here[0], it)
        else:
            olist[list(olist).index(here[0])] = it


def note(root, text):
    """Record in the document's own metadata that this version was built, not published."""
    meta = root.find(f".//{A}meta")
    if meta is not None:
        p = ET.SubElement(meta, A + "proprietary", {"source": "#swisslaw-lean"})
        p.text = text


def build(act, date, spec, lang):
    """Build <abbrev>@<date>.xml in one language from spec; returns (path, sources)."""
    sources = []
    if "amendments" in spec:
        base = version_file(act, spec.get("base", ""), lang)
        tree = ET.parse(base)
        sources.append({"file": base.name, "sha256": sha(base)})
        if spec.get("renumber"):
            renumber(tree.getroot(), spec["renumber"])
        for am in spec["amendments"]:
            if am.get("languages") and lang not in am["languages"]:
                continue        # «Betrifft nur den französischen Text»
            oc = amending_act(am["as"], lang)
            sources.append({"file": f"oc/{oc.name}", "sha256": sha(oc), "as": am["as"], "mods": am.get("mods", []),
                            **({"table": am["table"]} if "table" in am else {})})
            mods = index(ET.parse(oc).getroot())
            for mid in am.get("mods", []):
                apply_mod(tree.getroot(), mods[mid][0])
            if "table" in am:
                apply_table(tree.getroot(), mods, am["table"]["level"], am["table"]["paragraphs"])
        what = "; ".join(f"AS {am['as']} ({', '.join(am.get('mods', []) or am.get('table', {}).get('paragraphs', {}))})"
                         for am in spec["amendments"])
    elif "lapse" in spec:
        lp = spec["lapse"]
        base = version_file(act, spec.get("base", ""), lang)
        tree = ET.parse(base)
        sources.append({"file": base.name, "sha256": sha(base)})
        root = tree.getroot()
        ix = index(root)
        for eid in lp["remove"]:
            el, par = ix[eid]
            par.remove(el)
        for eid, ver in lp["restore"].items():
            src = version_file(act, ver, lang)
            sources.append({"file": src.name, "sha256": sha(src)})
            old = index(ET.parse(src).getroot())[eid][0]
            el, par = index(root)[eid]
            par[list(par).index(el)] = old
        what = f"the lapse of AS {lp['as']}"
    else:
        raise RuntimeError(f"{act['abbrev']}: nothing to build from")
    note(tree.getroot(), f"Built by tools/consolidate.py for {date} from {base.name} and {what}; "
                         "not published by Fedlex.")
    out = CACHE / f"{act['abbrev']}{SUFFIX[lang]}@{date}.xml"
    tree.write(out, encoding="utf-8", xml_declaration=True)
    return out, sources


def apply_table(root, oc_index, level, paragraphs):
    """An annex printed as a layout table, without `mod` elements (AS 2026/663 Anhang Ziff. 5):
    in the level `level`, the row after the one whose «modification-reference» reads `key` holds
    the new text of the paragraph `paragraphs[key]` (an eId of the act), after its number."""
    rows = list(oc_index[level][0].iter(A + "tr"))
    for key, eid in paragraphs.items():
        at = [i for i, row in enumerate(rows) for p in row.iter(A + "p")
              if any(k.endswith("}role") and v == "modification-reference" for k, v in p.attrib.items())
              and text_of(p) == key]
        if len(at) != 1 or at[0] + 1 >= len(rows):
            raise RuntimeError(f"{level}: no single row «{key}»")
        new = text_of(rows[at[0] + 1].find(f".//{A}p"))
        num = eid.rsplit("_", 1)[-1]
        new = re.sub(r"^" + re.escape(num) + r"\s+", "", new)
        ix = index(root)
        if eid not in ix:
            raise RuntimeError(f"{eid} is not in the base version")
        set_text(ix[eid][0].find(f".//{A}content/{A}p"), new)


def changed(base, out):
    """The eIds of articles, paragraphs and items whose text differs between two versions,
    or that only one of them has."""
    def texts(path):
        return {e: flat(el) for e, (el, _) in index(ET.parse(path).getroot()).items()
                if el.tag in (A + "article", A + "paragraph", A + "item")}
    a, b = texts(base), texts(out)
    return sorted(e for e in a.keys() | b.keys() if a.get(e) != b.get(e))


def main(only=None):
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    built = json.loads(BUILT.read_text()) if BUILT.exists() else {}
    disagree = []
    for step in up["steps"]:
        for ab, spec in step.get("built", {}).items():
            if only is not None and (ab, step["date"]) not in only:
                continue
            per_lang = {}
            for lang in LANGS:
                out, src = build(acts[ab], step["date"], spec, lang)
                per_lang[lang] = changed(CACHE / src[0]["file"], out)
                built[out.name] = {"date": step["date"], "from": src, "sha256": sha(out),
                                   "changed": per_lang[lang]}
                print(f"{ab:10} {step['date']} {lang} built from {', '.join(s['file'] for s in src)}; "
                      f"{len(per_lang[lang])} provisions changed", flush=True)
            # The French and Italian builds must change the same provisions as the German one,
            # but for an amendment of some languages only (and the articles of its paragraphs).
            some = {x for am in spec.get("amendments", []) if am.get("languages")
                    for e in am.get("table", {}).get("paragraphs", {}).values() for x in (e, e.split("/")[0])}
            for lang in ("FRA", "ITA"):
                if set(per_lang[lang]) - some != set(per_lang["DEU"]) - some:
                    d, o = set(per_lang["DEU"]) - some, set(per_lang[lang]) - some
                    disagree.append(f"{ab} {step['date']} {lang}: only German {sorted(d - o)}, "
                                    f"only {lang} {sorted(o - d)}")
    BUILT.write_text(json.dumps(built, indent=1) + "\n")
    # What each build changed, per language (committed: results/built-changes.json).
    summary = {}
    for name, b in sorted(built.items()):
        if "changed" in b:
            ab = re.split(r"[.@]", name)[0]
            lang = "FRA" if ".FRA@" in name else "ITA" if ".ITA@" in name else "DEU"
            summary.setdefault(f"{ab}@{b['date']}", {})[lang] = b["changed"]
    (ROOT / "results" / "built-changes.json").write_text(json.dumps(summary, indent=1) + "\n")
    for x in disagree:
        print("consolidate: languages disagree:", x, file=sys.stderr)
    if disagree:
        sys.exit(1)


SELFTEST_ACT = f"""<akomaNtoso xmlns="{AKN}"><act><body><chapter eId="chap_1">
<article eId="art_1"><num>Art. 1</num><paragraph eId="art_1/para_1"><num>1</num><content><p>Eins.</p></content></paragraph>
<paragraph eId="art_1/para_2"><num>2</num><content><p>Zwei.</p></content></paragraph></article>
<article eId="art_2"><num>Art. 2</num><paragraph eId="art_2/para_1"><num>1</num><content><p>Alt.</p></content></paragraph></article>
<article eId="art_5"><num>Art. 5</num><paragraph eId="art_5/para_1"><num>1</num><content><p>Fünf.</p></content></paragraph></article>
</chapter></body></act></akomaNtoso>"""

SELFTEST_AS = f"""<akomaNtoso xmlns="{AKN}"><act><body>
<mod eId="mod_u1"><ref>Art. 1 Abs. 2</ref><quotedStructure><paragraph eId="mod_u1/para_2"><num>2</num>
<content><p>Aufgehoben</p></content></paragraph></quotedStructure></mod>
<mod eId="mod_u2"><ref>Art. 2a</ref><quotedStructure><article eId="mod_u2/art_2_a"><num>Art. 2<sup>a</sup></num>
<paragraph eId="mod_u2/art_2_a/para_1"><num>1</num><content><p>Neu.</p></content></paragraph></article></quotedStructure></mod>
<mod eId="mod_u3"><ref>Art. 6 Abs. 2</ref><quotedStructure><paragraph eId="mod_u3/para_2"><num>2</num>
<content><p>Zusatz.</p></content></paragraph></quotedStructure></mod>
</body></act></akomaNtoso>"""


SELFTEST_TABLE = f"""<akomaNtoso xmlns="{AKN}" xmlns:fedlex="http://fedlex.admin.ch/"><act><body>
<level eId="lvl_I/lvl_5"><table><tr><td><p fedlex:role="modification-reference">Art. 2, al. 1</p></td></tr>
<tr><td><p><sup>1</sup> Nouveau texte.</p></td></tr></table></level></body></act></akomaNtoso>"""


def flat(e):
    return re.sub(r"\s+", " ", "".join(e.itertext())).strip()


def placed_order():
    """Paragraphs 1, 2 and 3 with 2bis placed among them."""
    art = ET.Element(A + "article")
    for n in ("para_1", "para_2", "para_3"):
        ET.SubElement(art, A + "paragraph", eId="art_1/" + n)
    place(art, ET.Element(A + "paragraph", eId="art_1/para_2_bis"), "paragraph")
    return [c.get("eId").split("/")[-1] for c in art]


def nested_case():
    """Bst. a quoted with its intro and Ziff. 2 only: Ziff. 1 stays, Ziff. 2 and the intro change."""
    act = ET.fromstring(f"""<akomaNtoso xmlns="{AKN}"><act><body><article eId="art_5"><num>Art. 5</num>
<paragraph eId="art_5/para_1"><num>1</num><content><blockList><listIntroduction>Ausgenommen:</listIntroduction>
<item eId="art_5/para_1/lbl_a"><num>a.</num><blockList><listIntroduction>Alt, die:</listIntroduction>
<item eId="art_5/para_1/lbl_a/lbl_1"><num>1.</num><p>Eins;</p></item>
<item eId="art_5/para_1/lbl_a/lbl_2"><num>2.</num><p>bis 2026.</p></item></blockList></item>
<item eId="art_5/para_1/lbl_b"><num>b.</num><p>Be.</p></item></blockList></content></paragraph></article></body></act></akomaNtoso>""")
    oc = ET.fromstring(f"""<akomaNtoso xmlns="{AKN}"><act><body><mod eId="mod_u1"><ref>Art. 5 Abs. 1 Bst. a Einleitungssatz sowie Ziff. 2</ref>
<quotedStructure><paragraph eId="mod_u1/para_1"><num>1</num><content><blockList><listIntroduction>Ausgenommen:</listIntroduction>
<item eId="mod_u1/para_1/lbl_a"><num>a.</num><blockList><listIntroduction>Neu, die:</listIntroduction>
<item eId="mod_u1/para_1/lbl_a/lbl_2"><num>2.</num><p>bis 2031.</p></item></blockList></item></blockList></content></paragraph>
</quotedStructure></mod></body></act></akomaNtoso>""")
    apply_mod(act, index(oc)["mod_u1"][0])
    ix = index(act)
    return [flat(ix[e][0]) for e in ("art_5/para_1/lbl_a/lbl_1", "art_5/para_1/lbl_a/lbl_2", "art_5/para_1/lbl_b")] + \
        [flat(next(ix["art_5/para_1/lbl_a"][0].iter(A + "listIntroduction")))]


def table_case():
    """Art. 2 Abs. 1 replaced by the row after «Art. 2, al. 1»."""
    root = ET.fromstring(SELFTEST_ACT)
    apply_table(root, index(ET.fromstring(SELFTEST_TABLE)), "lvl_I/lvl_5", {"Art. 2, al. 1": "art_2/para_1"})
    return flat(index(root)["art_2/para_1"][0].find(f".//{A}content"))


def selftest():
    root = ET.fromstring(SELFTEST_ACT)
    renumber(root, {"art_5": "art_6"})
    mods = index(ET.fromstring(SELFTEST_AS))
    for mid in ("mod_u1", "mod_u2", "mod_u3"):
        apply_mod(root, mods[mid][0])
    ix = index(root)
    order = [e.get("eId") for e in root.iter(A + "article")]
    checks = [
        ("repealed paragraph prints «…»", flat(ix["art_1/para_2"][0]) == "2 …"),
        ("new article inserted after Art. 2", order == ["art_1", "art_2", "art_2_a", "art_6"]),
        ("new article's paragraphs rebased", "art_2_a/para_1" in ix),
        ("renumbered article has its new number", "".join(ix["art_6"][0].find(A + "num").itertext()) == "Art. 6"),
        ("renumbered paragraphs follow", "art_6/para_1" in ix and "art_5/para_1" not in ix),
        ("amendment applies to the new number", flat(ix["art_6/para_2"][0]) == "2 Zusatz."),
        ("printed order of numbers, letters and Latin suffixes",
         sorted(["para_10", "para_2_bis", "para_9", "para_2", "para_1"], key=order_key)
         == ["para_1", "para_2", "para_2_bis", "para_9", "para_10"]
         and sorted(["lbl_b", "lbl_a_bis", "lbl_a"], key=order_key) == ["lbl_a", "lbl_a_bis", "lbl_b"]),
        ("a paragraph inserted after its predecessor", placed_order() == ["para_1", "para_2", "para_2_bis", "para_3"]),
        ("a paragraph replaced from an annex table", table_case() == "Nouveau texte."),
        ("an item quoted with some of its points is merged",
         nested_case() == ["1.Eins;", "2.bis 2031.", "b.Be.", "Neu, die:"]),
    ]
    for what, ok in checks:
        print(("ok   " if ok else "FAIL ") + what)
    return all(ok for _, ok in checks)


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        sys.exit(0 if selftest() else 1)
    main()
