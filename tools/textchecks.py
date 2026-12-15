#!/usr/bin/env python3
"""General checks of the source texts in German, French and Italian.

  python3 -I tools/textchecks.py        (report; tools/findings.py imports it)
  python3 -I tools/textchecks.py --pdf  (also compare the typography with the official PDFs)

HazardAnalysis.md: the earlier checks searched for listed defects (outdated
terms, deadlines, numbering gaps) and compared the language versions only by
their structure. These checks read every in-force provision of every act, in
all three languages, whether formalized or not:

* doubled words («die Gemeinden Gemeinden»). Words that can repeat in correct
  text are exempt: German articles and pronouns («mit dem dem Belehnungsgrad
  … zugewiesenen Risikogewicht», «auf einer einer unabhängigen Drittperson …
  in Rechnung gestellten Miete»), French clitics («en en appliquant»);
* dates that do not exist («31. Juni», «31 juin», «31 giugno»);
* cited article numbers compared between the versions, subdivision by
  subdivision. Where each version cites a number the other lacks
  (German «Artikel 40», French «art. 39»), the difference is a finding,
  quoting the deciding words of both. Where only one version cites a number,
  it is usually phrasing, and is a flag for reading;
* percentages and franc amounts compared in the same way;
* hyphens left from a line break inside a German word («Risi-kokontrolle»,
  «Wertpapierfinanzierungs-vehikeln»), in articles and annexes, in force and
  of the next step ahead: the joined word is written elsewhere in the texts, or the hyphen
  stands before a lowercase tail that ends other compounds («Spar-gelder»).
  English loans («Bail-in», «Risk-based») and «nicht-» compounds are exempt.
  Participles split by a space («fällig werden den Beträge») are found by a
  narrow pattern: a general one flags mostly correct German («werden den
  einzelnen Konsorten»). `--pdf` compares each form with the official PDF and
  records whether the print has it mid-line (the official text is wrong) or
  only at a line end (data/typography-pdf.json);
* the bound of an amount: where both versions state the same amount and one
  bounds it from above («höchstens jedoch 20 Millionen Franken») and the other
  from below («ma almeno 20 milioni di franchi»), the difference is a finding.

* abbreviations used before they are introduced: an act introduces «Bankenverordnung
  vom 30. April 2014 (BankV)» in Art. 14, but an article before it, inserted later,
  already writes «BankV». The ingress counts, the title does not (it writes «FINMA»
  for the authority by convention); a quoted name («L-QIF» among protected names)
  and a pointer to the introducing article («SST-Modell (Art. 9)») are no use.

Not checked: modal verbs. Compared paragraph by paragraph, a German «kann»
and a French «doit» are mostly in different clauses of a restructured
sentence: of 60 flags, none of 10 sampled was a real difference. Comparing
modal verbs needs the sentences aligned first.

Findings go into the record (tools/findings.py). Flags go to
results/language-checks.csv.
"""
import collections, csv, decimal, json, re, sys

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import steps  # noqa: E402

ROOT = g.ROOT
LANGS = ["DE", "FRA", "ITA"]
NAMES = {"DE": "German", "FRA": "French", "ITA": "Italian"}

# Words that repeat in correct text.
REPEATABLE = {
    # Indefinite articles too: «auf einer einer unabhängigen Drittperson … in Rechnung gestellten
    # Miete» (MWSTG Art. 31 Abs. 4, 32 Abs. 3).
    "DE": {"die", "der", "das", "dem", "den", "des", "sie", "es", "er", "ihr", "ihre", "ihrer", "ihren", "ihrem",
           "einer", "einem", "eines"},
    "FRA": {"en", "nous", "vous", "le", "les"},
    "ITA": set(),
}
DOUBLED = re.compile(r"\b(\w{2,})\s+(\1)\b", re.I)

MONTHS = {
    "DE": ["januar", "februar", "märz", "april", "mai", "juni", "juli", "august", "september", "oktober",
           "november", "dezember"],
    "FRA": ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre",
            "novembre", "décembre"],
    "ITA": ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre",
            "ottobre", "novembre", "dicembre"],
}
DAYS = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

SUF = r"(?:bis|ter|quater|quinquies|sexies|septies|octies|novies|decies|[a-z])?"
NUM = r"\d+" + SUF
SEP = r"(?:\s*(?:,|–|‒|-|und|oder|bis|sowie|et|ou|à|e|o|ed|od|a|nonché)\s*)"
KEYWORD = {"DE": r"\b(?:Art\.|Artikel[ns]?)", "FRA": r"\b(?:art\.|articles?)",
           "ITA": r"\b(?:art\.|articol[oi])"}
# «1.5 Prozent» (AVO Art. 121 Abs. 4 Bst. c): a decimal point, read as the decimal comma, not as «5».
PERCENT = {"DE": r"(?<![\d,.])(\d+(?:[,.]\d+)?)\s*(?:Prozent(?!punkt)|%)", "FRA": r"(?<![\d,.])(\d+(?:[,.]\d+)?)\s*(?:%|pour cent)",
           "ITA": r"(?<![\d,.])(\d+(?:[,.]\d+)?)\s*(?:%|per cento)"}   # «8.5 %» (DBG Art. 68, French)
# A whole amount: digits with optional thousands groups, not the tail of a
# longer number (lookbehinds), so that «7500» and «7 500» compare equal.
# Only a group of exactly three digits can be such a tail: «Absatz 1 15 000 Franken» is 15 000.
AMOUNT = (r"(?<![\d,])(?:(?<!\d[' ’\u00a0\u202f])(?=\d{3}(?!\d))|(?!\d{3}(?!\d)))"
          r"(\d+(?:[' ’\u00a0\u202f]\d{3})*(?:,\d+)?)")
FRANCS = {"DE": AMOUNT + r"\s*(?P<unit>Million(?:en)? |Milliarden? )?Franken",
          "FRA": AMOUNT + r"\s*(?P<unit>millions? de |milliards? de )?francs",
          "ITA": AMOUNT + r"\s*(?P<unit>milion[ei] di |miliard[io] di )?franchi"}


def acts():
    return json.loads((ROOT / "tools" / "acts.json").read_text())


def next_version(ab):
    """The act's version of the next step of tools/upcoming.json, if that step changes it."""
    ahead = steps_ahead()
    return [p for s, p in steps.ahead(ab, ahead) if s is ahead[0]]


def steps_ahead(_cache=[]):
    if not _cache:
        _cache.append(steps.load())
    return _cache[0]


def texts(ab, lang):
    """{article: {path: words}} of the in-force articles of one language version."""
    p = g.CACHE / (f"{ab}.xml" if lang == "DE" else f"{ab}.{lang}.xml")
    if not p.exists():
        return {}
    return {a.id: {path: words for path, words, _ in a.texts} for a in g.parse_act(p) if a.status == "inForce"}


def excerpt(words, start, end, width=60):
    """The words around a match, cut at word boundaries."""
    a = words.rfind(" ", 0, max(0, start - width)) + 1 if start > width else 0
    b = words.find(" ", end + width)
    b = len(words) if b < 0 else b
    return ("… " if a else "") + words[a:b].strip() + (" …" if b < len(words) else "")


def site(art, path):
    return art + ("/" + path if path else "")


def cite(art, path):
    from findings import cite_path
    return f"Art. {art}{cite_path(path)}"


def doubled(ab, lang, t):
    out = []
    for art, paths in t.items():
        for path, words in paths.items():
            for m in DOUBLED.finditer(words):
                if m.group(1).lower() in REPEATABLE[lang]:
                    continue
                out.append({"id": f"{ab}-{site(art, path)}-{lang}-doubled-{m.group(1).lower()}",
                            "family": "wording", "basis": "mechanical", "act": ab, "site": site(art, path),
                            "summary": f"{cite(art, path)}, {NAMES[lang]} version: the word «{m.group(1)}» "
                                       f"is doubled: «{excerpt(words, m.start(), m.end(), 40)}»."})
    return out


def bad_dates(ab, lang, t):
    pat = re.compile(r"\b(\d{1,2})(?:\.|er)?\s+(" + "|".join(MONTHS[lang]) + r")\b", re.I)
    out = []
    for art, paths in t.items():
        for path, words in paths.items():
            for m in pat.finditer(words):
                d, mo = int(m.group(1)), MONTHS[lang].index(m.group(2).lower())
                if d == 0 or d > DAYS[mo]:
                    out.append({"id": f"{ab}-{site(art, path)}-{lang}-date-{d}-{mo + 1}",
                                "family": "wording", "basis": "mechanical", "act": ab, "site": site(art, path),
                                "summary": f"{cite(art, path)}, {NAMES[lang]} version: «{m.group(0)}» is not a "
                                           f"date: «{excerpt(words, m.start(), m.end(), 40)}»."})
    return out


def cited(words, lang):
    """Cited article numbers, each with the words that cite it."""
    out = {}
    for m in re.finditer(KEYWORD[lang] + r"\s*(" + NUM + r"(?:" + SEP + NUM + r")*)(?!\d)", words, re.I):
        for n in re.findall(NUM, m.group(1)):
            out.setdefault(n, m.group(0))
    return out


def quantities(words, lang):
    out = {}
    for kind, table in (("percent", PERCENT), ("francs", FRANCS)):
        for m in re.finditer(table[lang], words, re.I):
            v = re.sub(r"[' ’\u00a0\u202f]", "", m.group(1)).replace(",", ".")
            unit = (m.groupdict().get("unit") or "").lower()
            if unit:   # «50 Millionen Franken» is not «50 Franken»
                v = format(decimal.Decimal(v) * (10 ** 9 if "milliard" in unit or "miliard" in unit else 10 ** 6), "f")
            v = v.rstrip("0").rstrip(".") if "." in v else v
            out.setdefault(f"{kind}:{v}", m.group(0))
    return out


# Words that bound an amount from above or below, standing just before it.
BOUND = {
    "DE": {"max": r"höchstens|maximal|nicht mehr als|bis zu|bis höchstens",
           "min": r"mindestens|wenigstens|minimal|nicht weniger als"},
    "FRA": {"max": r"au plus|au maximum|maximum|pas plus de|jusqu'à|jusqu’à|jusqu'au|jusqu’au",
            "min": r"au moins|au minimum|minimum|pas moins de"},
    "ITA": {"max": r"al massimo|al più|massimo|non oltre|fino al?|fino all[ae]|non più di",
            "min": r"almeno|minimo|al minimo|non meno di"},
}


def bounds(words, lang):
    """{quantity key: (max|min, words)} for each amount preceded closely by a
    bound word (at most three words between)."""
    out = {}
    q = quantities(words, lang)
    for key, phrase in q.items():
        i = words.find(phrase)
        before = words[max(0, i - 40):i]
        after = words[i + len(phrase):i + len(phrase) + 20]
        if lang != "DE":
            # «de 3000 francs au plus»: in French and Italian the bound may follow the amount.
            post = [(kind, m) for kind in ("max", "min")
                    for m in [re.match(r"\s*(?:" + BOUND[lang][kind] + r")\b", after, re.I)] if m]
            if post:
                kind, m = post[0]
                out[key] = (kind, phrase + " " + m.group(0).strip())
                continue
        best = None   # the bound word nearest to the amount decides
        for kind in ("max", "min"):
            for m in re.finditer(r"\b(?:" + BOUND[lang][kind] + r")\b(?=(?:\s+\S+){0,3}\s*$)", before, re.I):
                # «30 francs au moins et de 3000 francs»: a bound word right after another
                # amount belongs to that amount.
                if lang != "DE" and re.search(r"(?:\d|francs?|franchi|franco|%|cent[o]?)\s*$", before[:m.start()], re.I):
                    continue
                if best is None or m.start() > best[1]:
                    best = (kind, m.start())
        if best:
            out[key] = (best[0], before[best[1]:].strip() + " " + phrase)
    return out


def compare(ab, de, other, lang):
    """Findings (substitutions) and flags (one-sided differences)."""
    findings, flags = [], []
    for art in sorted(de.keys() & other.keys()):   # a set: sorted, or the order follows PYTHONHASHSEED
        if de[art].keys() != other[art].keys():
            # Structured differently (a structure finding of its own): a path holds different
            # words in the two versions («c. …» run into Abs. 1, StG Art. 17a French), so its
            # citations and amounts are not compared.
            continue
        for path in sorted(de[art].keys() & other[art].keys()):
            w1, w2 = de[art][path], other[art][path]
            for kind, f in (("citation", cited), ("quantity", quantities)):
                a, b = f(w1, "DE"), f(w2, lang)
                only1, only2 = sorted(a.keys() - b.keys()), sorted(b.keys() - a.keys())
                if not only1 and not only2:
                    continue
                if only1 and only2:
                    what = "cites" if kind == "citation" else "states"
                    findings.append({
                        "id": f"{ab}-{site(art, path)}-{lang}-{kind}-{'-'.join(only1)}-{'-'.join(only2)}"
                              .replace(":", "").replace(" ", ""),
                        "family": "reference" if kind == "citation" else "wording",
                        "basis": "mechanical", "act": ab, "site": site(art, path),
                        "summary": f"{cite(art, path)}: the German version {what} "
                                   + ", ".join(f"«{a[k]}»" for k in only1)
                                   + f", the {NAMES[lang]} version "
                                   + ", ".join(f"«{b[k]}»" for k in only2) + "."})
                else:
                    flags.append({"act": ab, "language": lang, "site": site(art, path), "check": kind,
                                  "german": "; ".join(a[k] for k in only1),
                                  "other": "; ".join(b[k] for k in only2)})
            # The same amount bounded the other way: «höchstens 20 Millionen» against «almeno 20 milioni».
            a, b = bounds(w1, "DE"), bounds(w2, lang)
            for key in sorted(a.keys() & b.keys()):
                if a[key][0] != b[key][0]:
                    word = {"max": "at most", "min": "at least"}
                    findings.append({
                        "id": f"{ab}-{site(art, path)}-{lang}-bound-{key}".replace(":", "").replace(" ", ""),
                        "family": "wording", "basis": "mechanical", "act": ab, "site": site(art, path),
                        "summary": f"{cite(art, path)}: the German version says {word[a[key][0]]} "
                                   f"(«{a[key][1]}»), the {NAMES[lang]} version {word[b[key][0]]} "
                                   f"(«{b[key][1]}»)."})
    return findings, flags


# ---------------------------------------------------------------------------
# Typography (German): hyphens left over from line breaks, and split words.
# These read the annexes as well as the articles, of the version in force and
# of the versions of the next step of tools/upcoming.json.

# Hyphenated forms that are correct: English loans, «nicht-» compounds and
# «öffentlich-rechtlich».
NOT_RESIDUE_LEFT = {"nicht", "non", "öffentlich", "internal", "external"}
ENGLISH_TAIL = {"on", "in", "out", "up", "down", "off", "to", "by", "of", "at", "the", "and", "based", "plus"}
HYPHEN = re.compile(r"\b([A-ZÄÖÜa-zäöü][a-zäöüß]{2,})-([a-zäöü][a-zäöüß]+)\b")
# Participles split by a space: «innert 30 Kalendertagen fällig werden den Beträge».
SPLIT = re.compile(r"\b(fällig|wirksam|anwendbar|ausstehend) (werden) (den|der|des|dem|de) (?=[A-ZÄÖÜ])")
PDF_VERDICTS = ROOT / "data" / "typography-pdf.json"


def german_docs():
    """(act, version, site, words) of every in-force subdivision and annex, German,
    in force («now») and in the versions of the next step ahead."""
    import annex_refs
    out = []
    for a in acts():
        ab = a["abbrev"]
        for p in [g.CACHE / f"{ab}.xml"] + next_version(ab):
            if not p.exists():
                continue
            ver = p.stem.split("@")[1] if "@" in p.stem else "now"
            for art in g.parse_act(p):
                if art.status == "inForce":
                    out += [(ab, ver, site(art.id, path), words) for path, words, _ in art.texts]
            out += [(ab, ver, k, s) for k, s in annex_refs.annex_texts(p)]
    return out


def typography_candidates(docs):
    """{(act, site, form, joined, kind): sorted versions}."""
    vocab = collections.Counter(w.lower() for d in docs for w in re.findall(r"\w+", d[3]))
    suffixes = {w[i:] for w in vocab if len(w) > 8 for i in range(3, len(w) - 4)}
    out = collections.defaultdict(set)
    for ab, ver, st, words in docs:
        for m in HYPHEN.finditer(words):
            left, right = m.group(1), m.group(2)
            if left.lower() in NOT_RESIDUE_LEFT or right in ENGLISH_TAIL:
                continue
            joined = (left + right).lower()
            # The joined word is written elsewhere, or (a noun) the tail ends other compounds.
            if vocab[joined] or (left[0].isupper() and len(right) >= 5 and right in suffixes):
                out[(ab, st, m.group(0), left + right, "hyphen")].add(ver)
        for m in SPLIT.finditer(words):
            out[(ab, st, m.group(0).strip(), f"{m.group(1)} {m.group(2)}{m.group(3)}", "split")].add(ver)
    return {k: sorted(v) for k, v in out.items()}


def source_date(ab):
    """The date of the version in force, from the name of its source text."""
    for p in sorted((ROOT / "sources").glob(f"SR-*-{ab}-de-*.txt")):
        d = p.stem.rsplit("-", 1)[1]
        return f"{d[:4]}-{d[4:6]}-{d[6:]}"
    return None


def flexible(s):
    """A pattern for s that also matches it hyphenated at a line end of the PDF
    («vehi- keln», whitespace collapsed)."""
    return "(?:- )?".join(re.escape(c) for c in s)


_PDF_TEXT = {}


def pdf_text(ab, version):
    import subprocess
    import fetch
    if (ab, version) not in _PDF_TEXT:
        act = next(a for a in acts() if a["abbrev"] == ab)
        raw = subprocess.run(["pdftotext", str(fetch.fetch_pdf(act, version)), "-"],
                             capture_output=True, text=True, check=True).stdout
        _PDF_TEXT[(ab, version)] = re.sub(r"\s+", " ", raw)
    return _PDF_TEXT[(ab, version)]


def pdf_verdict(ab, version, form, kind, before, after):
    """How the official PDF prints the form, found by the words around it:
    «mid-line» (the official text has it), «line-break» (the hyphen stands at a
    line end, where it reads as the print's own hyphenation), «whole» (the PDF
    writes the word whole) or «absent» (not located)."""
    text = pdf_text(ab, version)
    if kind == "hyphen":
        left, right = form.split("-", 1)
        shapes = {"mid-line": flexible(left) + "-" + flexible(right),
                  "line-break": flexible(left) + "- " + flexible(right),
                  "whole": flexible(left + right)}
    else:
        w = form.split()
        shapes = {"mid-line": r"\s".join(map(flexible, w)), "whole": flexible(w[0]) + " " + flexible(w[1] + w[2])}
    # Closest context first: two words either side, then one, then none.
    for n in (2, 1, 0):
        # Between words: punctuation, brackets, footnote numbers.
        pre = "".join(flexible(x) + r"[^\wäöüÄÖÜß]{0,3}\d{0,3}[^\wäöüÄÖÜß]{0,3} " for x in before[len(before) - n:])
        post = "".join(r"[^\wäöüÄÖÜß]{0,3} [^\wäöüÄÖÜß]{0,2}" + flexible(x) for x in after[:n])
        for verdict, shape in shapes.items():
            # Without context the joined word proves nothing: it is written elsewhere.
            if (n or verdict != "whole") and re.search(pre + shape + post, text):
                return verdict
    return "absent"


def refresh_pdf_verdicts(docs):
    """Fetch the PDFs and record the verdicts in data/typography-pdf.json."""
    out = {}
    for (ab, st, form, joined, kind), vers in sorted(typography_candidates(docs).items()):
        words = next(d[3] for d in docs if d[0] == ab and d[2] == st and form in d[3])
        i = words.index(form)
        before = re.findall(r"[\wäöüÄÖÜß]+", words[:i])[-2:]
        after = re.findall(r"[\wäöüÄÖÜß]+", words[i + len(form):])[:2]
        for ver in vers:
            date = source_date(ab) if ver == "now" else ver
            if date:
                out[f"{ab}|{date}|{form}"] = pdf_verdict(ab, date, form, kind, before, after)
    PDF_VERDICTS.write_text(json.dumps(out, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    return out


PDF_SAYS = {"mid-line": "the official PDF prints it so",
            "line-break": "the official PDF has the hyphen only at the end of a line, where it reads as "
                          "the print's own hyphenation, so the XML probably took it over",
            "across lines": "the official PDF prints it so, across a line break",
            "whole": "the official PDF writes the word whole, so the hyphen came in with the XML",
            "absent": "the form could not be located in the text of the official PDF"}


def typography(docs=None, verdicts=None):
    docs = german_docs() if docs is None else docs
    if verdicts is None:
        verdicts = json.loads(PDF_VERDICTS.read_text()) if PDF_VERDICTS.exists() else {}
    out = []
    for (ab, st, form, joined, kind), vers in sorted(typography_candidates(docs).items()):
        where = " and ".join("in force" if v == "now" else f"from {v}" for v in vers)
        pdf = sorted({verdicts.get(f"{ab}|{source_date(ab) if v == 'now' else v}|{form}") for v in vers} - {None})
        said = "; ".join(PDF_SAYS[p] for p in pdf) if pdf else "not compared with the PDF"
        art, _, path = st.partition("/")
        cit = st if st.startswith("Anhang") else cite(art, path)
        what = (f"«{form}» keeps a hyphen inside the word «{joined}»" if kind == "hyphen"
                else f"«{form}» splits the participle «{joined}»")
        out.append({"id": f"{ab}-{st.replace(' ', '')}-DE-{kind}-{joined.replace(' ', '')}",
                    "family": "wording", "basis": "mechanical", "act": ab, "site": st,
                    "summary": f"{ab} {cit} ({where}): {what}; {said}."})
    return out


# «… vom 30. April 2014 (BankV)», «… (KmGK, Art. 98–109)», «… (OR; SR 220)».
INTRO = re.compile(r"\(([A-ZÄÖÜ][A-Za-zÄÖÜäöü]*(?:-[A-Za-zÄÖÜäöü]+)*)(?:[;,][^)]*)?\)")
AKN = "{http://docs.oasis-open.org/legaldocml/ns/akn/3.0}"


def ingress_text(path):
    import xml.etree.ElementTree as ET
    e = ET.parse(path).getroot().find(f".//{AKN}preamble")
    if e is None:
        return ""
    for fn in e.iter(f"{AKN}authorialNote"):
        fn.clear()
    return g.norm_space(" ".join(e.itertext()))


def amendment_notes():
    """{(act, article, subdivision): the latest amendment note}, from results/amendment-notes.csv."""
    p = ROOT / "results" / "amendment-notes.csv"
    out = {}
    if not p.exists():
        sys.exit("textchecks: results/amendment-notes.csv is missing (run tools/amendments.py first)")
    for r in csv.DictReader(p.open(encoding="utf-8")):
        if r["kind"] in ("inserted", "amended"):
            was = out.get((r["act"], r["art"], r["path"]))
            if was is None or (r["inForce"] or r["adopted"]) >= (was["inForce"] or was["adopted"]):
                out[(r["act"], r["art"], r["path"])] = r
    return out


def early_abbreviations(ab, path):
    """[(abbreviation, used at, introduced at, excerpt)] in one version of an act."""
    seq = [("Ingress", ingress_text(path))]
    for a in g.parse_act(path):
        if a.status == "inForce":
            seq += [(site(a.id, p), w) for p, w, _ in a.texts]
    first = {}
    for i, (st, w) in enumerate(seq):
        for m in INTRO.finditer(w):
            x = m.group(1)
            if sum(c.isupper() for c in x) >= 2 and len(x) <= 15:
                first.setdefault(x, (i, m.start()))
    out = []
    for x, (i, pos) in first.items():
        if x == ab:
            continue
        pat = re.compile(r"(?<![\w-])" + re.escape(x) + r"(?![\w-])")
        intro_art = seq[i][0].split("/")[0]
        for j in range(i + 1):
            t = re.sub(r"«[^»]*»", lambda m: " " * len(m.group(0)), seq[j][1])
            if j == i:
                t = t[:max(0, pos - 80)]          # not the long form itself
            m = pat.search(t)
            if m and not re.match(r"\s*\(Art\. " + re.escape(intro_art) + r"\b", t[m.end():]):
                out.append((x, seq[j][0], seq[i][0], excerpt(seq[j][1], m.start(), m.end())))
                break
    return out


def abbreviations():
    notes = amendment_notes()
    found = {}
    for a in acts():
        ab = a["abbrev"]
        for p in [g.CACHE / f"{ab}.xml"] + next_version(ab):
            if not p.exists():
                continue
            ver = p.stem.split("@")[1] if "@" in p.stem else "now"
            for x, used, intro, ex in early_abbreviations(ab, p):
                found.setdefault((ab, x, used, intro), [ex, []])[1].append(ver)
    out = []
    for (ab, x, used, intro), (ex, vers) in sorted(found.items()):
        art, _, path = used.partition("/")
        iart, _, ipath = intro.partition("/")
        where = " and ".join("in force" if v == "now" else f"from {v}" for v in vers)
        n = notes.get((ab, art, path)) or notes.get((ab, art, ""))
        how = (f"; {cite(art, path)} was {n['kind']} in {n['inForce'][:4]} ({n['as']})"
               if n and n.get("inForce") else "")
        out.append({"id": f"{ab}-{used}-DE-abbreviation-{x}", "family": "wording", "basis": "mechanical",
                    "act": ab, "site": used,
                    "summary": f"{ab} {cite(art, path)} ({where}) writes «{x}» («{ex}»), which the act "
                               f"introduces only in {cite(iart, ipath)}{how}."})
    return out


def run():
    findings, flags = [], []
    for a in acts():
        ab = a["abbrev"]
        t = {lang: texts(ab, lang) for lang in LANGS}
        for lang in LANGS:
            findings += doubled(ab, lang, t[lang]) + bad_dates(ab, lang, t[lang])
        for lang in ("FRA", "ITA"):
            if t[lang]:
                f, fl = compare(ab, t["DE"], t[lang], lang)
                findings += f
                flags += fl
    findings += typography()
    findings += abbreviations()
    return findings, flags


def main():
    if "--pdf" in sys.argv:
        v = refresh_pdf_verdicts(german_docs())
        print(f"textchecks: {len(v)} PDF comparisons ({collections.Counter(v.values())})")
    findings, flags = run()
    with open(ROOT / "results" / "language-checks.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, ["act", "language", "site", "check", "german", "other"])
        w.writeheader()
        w.writerows(flags)
    print(f"textchecks: {len(findings)} findings, {len(flags)} flags for reading "
          f"({collections.Counter(x['check'] for x in flags)})")
    for f in findings:
        print(" ", f["summary"][:160])


if __name__ == "__main__":
    main()
