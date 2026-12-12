#!/usr/bin/env python3
"""General checks of the source texts in German, French and Italian.

  python3 -I tools/textchecks.py        (report; tools/findings.py imports it)

HazardAnalysis.md: the earlier checks searched for listed defects (outdated
terms, deadlines, numbering gaps) and compared the language versions only by
their structure. These checks read every in-force provision of every act, in
all three languages, whether formalized or not:

* doubled words («die Gemeinden Gemeinden»). Words that can repeat in correct
  text are exempt: German articles and pronouns («mit dem dem Belehnungsgrad
  … zugewiesenen Risikogewicht»), French clitics («en en appliquant»);
* dates that do not exist («31. Juni», «31 juin», «31 giugno»);
* cited article numbers compared between the versions, subdivision by
  subdivision. Where each version cites a number the other lacks
  (German «Artikel 40», French «art. 39»), the difference is a finding,
  quoting the deciding words of both. Where only one version cites a number,
  it is usually phrasing, and is a flag for reading;
* percentages and franc amounts compared in the same way;
* the bound of an amount: where both versions state the same amount and one
  bounds it from above («höchstens jedoch 20 Millionen Franken») and the other
  from below («ma almeno 20 milioni di franchi»), the difference is a finding.

Not checked: modal verbs. Compared paragraph by paragraph, a German «kann»
and a French «doit» are mostly in different clauses of a restructured
sentence: of 60 flags, none of 10 sampled was a real difference. Comparing
modal verbs needs the sentences aligned first.

Findings go into the record (tools/findings.py). Flags go to
results/language-checks.csv.
"""
import collections, csv, json, re, sys

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT
LANGS = ["DE", "FRA", "ITA"]
NAMES = {"DE": "German", "FRA": "French", "ITA": "Italian"}

# Words that repeat in correct text.
REPEATABLE = {
    "DE": {"die", "der", "das", "dem", "den", "des", "sie", "es", "er", "ihr", "ihre", "ihrer", "ihren", "ihrem"},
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
SEP = r"(?:\s*(?:,|–|-|und|oder|bis|sowie|et|ou|à|e|o|ed|od|a|nonché)\s*)"
KEYWORD = {"DE": r"\b(?:Art\.|Artikel[ns]?)", "FRA": r"\b(?:art\.|articles?)",
           "ITA": r"\b(?:art\.|articol[oi])"}
PERCENT = {"DE": r"(?<![\d,])(\d+(?:,\d+)?)\s*(?:Prozent|%)", "FRA": r"(\d+(?:,\d+)?)\s*(?:%|pour cent)",
           "ITA": r"(\d+(?:,\d+)?)\s*(?:%|per cento)"}
# A whole amount: digits with optional thousands groups, not the tail of a
# longer number (lookbehinds), so that «7500» and «7 500» compare equal.
AMOUNT = r"(?<![\d,])(?<!\d[' ’\u00a0\u202f])(\d+(?:[' ’\u00a0\u202f]\d{3})*(?:,\d+)?)"
FRANCS = {"DE": AMOUNT + r"\s*(?:Millionen |Milliarden )?Franken",
          "FRA": AMOUNT + r"\s*(?:millions? de |milliards? de )?francs",
          "ITA": AMOUNT + r"\s*(?:milioni di |miliardi di )?franchi"}


def acts():
    return json.loads((ROOT / "tools" / "acts.json").read_text())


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
    return findings, flags


def main():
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
