#!/usr/bin/env python3
"""Second pass over the Fedlex XML: what lies between the acts.

Run after tools/generate.py (and tools/srindex.py for the act names):
  python3 -I tools/enrich.py

1. Citations of other acts are attributed to the act they name: by its
   abbreviation (BankG), its short title (des Bankengesetzes) or its date
   (des Bundesgesetzes vom 22. März 1974), using .cache/sr-index.json (tools/srindex.py).
   Citations of the acts formalized here are checked against their structure:
   SwissLaw/Gen/CrossRefs.lean states the faults as kernel-checked theorems.
2. Delegations: the preamble of each ordinance («gestützt auf Artikel …») and
   the basis lines of its articles «(Art. 73f FinfraG)» become edges to the
   enabling act, checked the same way.
3. Defined terms: the terms of every «Begriffe» article, with where they are
   used in the act and in its ordinances.
4. Amendment history: each footnote «Eingefügt durch / Fassung gemäss /
   Aufgehoben durch … in Kraft seit …» becomes a dated event of the article and of the
   subdivision it stands in («Abs. 2 Bst. c»: path «2/c»; empty for the article as a whole).
5. The hierarchy of titles, chapters and sections, for the treemap.

Outputs: SwissLaw/Gen/CrossRefs.lean, results/external-refs.csv,
results/delegations.csv, results/terms.csv, docs/data/links.json,
docs/data/history.json, docs/data/hierarchy.json.
"""
import csv, json, re, sys, xml.etree.ElementTree as ET
from collections import defaultdict

sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parent))
import generate as g  # noqa: E402

A, ROOT, CACHE = g.A, g.ROOT, g.CACHE
RESULTS, DOCS = ROOT / "results", ROOT / "docs" / "data"

# The ordinances that belong to each act, for the scope of defined terms.
FAMILY = {"BankG": ["BankV", "ERV", "LiqV", "RelV-FINMA", "ABV-FINMA", "OffV-FINMA", "HBEV-FINMA", "LROV-FINMA",
                    "KreV-FINMA", "MarV-FINMA", "InsV-FINMA"], "GwG": ["GwV", "GwV-FINMA"],
          "FIDLEG": ["FIDLEV"], "FinfraG": ["FinfraV", "FinfraV-FINMA"], "FINIG": ["FINIV", "FINIV-FINMA"],
          "KAG": ["KKV", "KKV-FINMA"], "FINMAG": ["FINMAG-V", "FINMA-GebV", "FINMA-PV", "AOV", "FINMA-PersV", "APV-FINMA",
                     "DatV-FINMA", "PDV-FINMA"], "BV": []}

MONTHS = {"Jan": 1, "Febr": 2, "Feb": 2, "März": 3, "April": 4, "Apr": 4, "Mai": 5, "Juni": 6, "Juli": 7,
          "Aug": 8, "Sept": 9, "Sep": 9, "Okt": 10, "Nov": 11, "Dez": 12, "Januar": 1, "Februar": 2,
          "August": 8, "September": 9, "Oktober": 10, "November": 11, "Dezember": 12}
DATE = re.compile(r"(\d{1,2})\.\s*(" + "|".join(sorted(MONTHS, key=len, reverse=True)) + r")\.?\s+(\d{4})")


# «… zum Emissionsprospekt in der Fassung vom 16. Dezember 2005 (Art. 652a)» (FIDLEV Art. 109 Abs. 2):
# the version named before the parenthesis.
HISTORICAL_BEFORE = re.compile(r"in der Fassung vom\s+\d{1,2}\.\s+\S+\s+\d{4}\s*\($")
HISTORICAL = re.compile(r"^\s*,?\s*(?:\S+\s+){0,8}?(?:in der (?:bis \S+ \S+ \S+ geltenden )?Fassung vom"
                        r"|in der Fassung gemäss|des bisherigen Rechts|nach bisherigem Recht)")


def iso(m):
    return f"{int(m.group(3)):04d}-{MONTHS[m.group(2)]:02d}-{int(m.group(1)):02d}"


# ---------------------------------------------------------------------------
# Act names

# Kinds of act, which name no act on their own.
GENERIC = {"Bundesgesetz", "Gesetz", "Verordnung", "Bundesbeschluss", "Bundesverordnung", "Reglement",
           "Vertrag", "Abkommen", "Übereinkommen", "Recht", "Ordnung"}


def subject_key(words):
    """The first words of a title's subject, normalised for comparison: «die berufliche
    Alters-, Hinterlassenen- und Invalidenvorsorge (BVG)» → «die berufliche alters hinterlassenen»."""
    w = re.findall(r"[a-zäöüß]+", words.lower().split("(")[0])
    return " ".join(w[:5])


# A citation followed by an act's title: «… des Bundesgesetzes vom …», «… der Verordnung über …».
# An act named by a name word right after the citation.
# With its date and abbreviation, if given: «des Zollgesetzes vom 18. März 2005 (ZG)».
NAMED_HERE = re.compile(r"^\s*,?\s*(?:des|der|dem)\s+((?:[A-ZÄÖÜ][a-zäöüß]*-\s+(?:und|oder)\s+)?[A-ZÄÖÜ][a-zäöüß-]*"
                        r"(?:gesetz|gesetzes|gesetzbuch|gesetzbuches|gesetzbuchs|verordnung|reglement|reglements)\b)"
                        r"(?:\s+vom\s+" + DATE.pattern + r")?(?:\s*\([^)]*\))?")
GENERIC_KINDS = ("Verordnung", "Bundesgesetz", "Gesetz")
UNKNOWN_ACT = re.compile(r"^\s*,?\s*(?:des|der)\s+((?:Bundesgesetz|Verordnung|Bundesbeschluss)(?:es|s)?)\s+(?:vom|über)\b")


class Names:
    """Find the act a stretch of text names, using the SR index."""

    def __init__(self, index):
        self.index = index
        self.by_abbrev, self.by_name, self.by_date = {}, {}, defaultdict(list)
        self.by_subject = defaultdict(list)
        self.by_name_all = defaultdict(list)     # several acts share a name: «Aufsichtsverordnung»
        for a in index:
            if a["abbrev"] and not a["abbrev"].startswith("0."):
                self.by_abbrev.setdefault(a["abbrev"], a)
            names = {a["short"]} if a["short"] else set()
            m = re.search(r"\(([A-ZÄÖÜ][a-zäöüß]+(?:gesetz|verordnung|ordnung|recht|buch|vertrag))\b", a["title"])
            if m:
                names.add(m.group(1))
            # A one-word name that opens the title: «Finanzmarktprüfverordnung vom 5. November 2014
            # (FINMA-PV)», «Zollgesetz vom 18. März 2005 (ZG)».
            m = re.match(r"([A-ZÄÖÜ][a-zäöüß]+(?:gesetz|verordnung|gesetzbuch)) vom ", a["title"])
            if m:
                names.add(m.group(1))
            for n in names:
                # «(Bundesgesetz gegen die Schwarzarbeit, BGSA)» gives «Bundesgesetz»: a kind of
                # act, not a name. Taken as a name, every «des Bundesgesetzes vom …» was this act.
                if len(n) < 6 or " " in n or n in GENERIC:
                    continue
                for form in (n, n + "es", n + "s"):
                    self.by_name.setdefault(form, a)
                    self.by_name_all[form].append(a)
            kind = a["title"].split(" vom ")[0]
            d = DATE.search(a["title"])
            if d and " vom " in a["title"] and len(kind) < 40:
                self.by_date[(kind, iso(d))].append(a)
            # «Bundesgesetz vom 25. Juni 1982 über die berufliche Alters-, …»: the subject words
            # after «über», for titles that a date alone does not single out.
            t = re.match(r"(Bundesgesetz|Verordnung|Bundesbeschluss)\b(?: vom [^ü]*?\d{4})? über (.+)", a["title"])
            if t and not a["sr"].startswith("0."):
                self.by_subject[(t.group(1), subject_key(t.group(2)))].append(a)
        for n, ab in [("Bundesverfassung", "BV"), ("Obligationenrecht", "OR"), ("Obligationenrechts", "OR"),
                      ("Zivilgesetzbuch", "ZGB"), ("Zivilgesetzbuches", "ZGB"), ("Zivilgesetzbuchs", "ZGB"),
                      ("Strafgesetzbuch", "StGB"), ("Strafgesetzbuches", "StGB"), ("Strafgesetzbuchs", "StGB"),
                      ("Mehrwertsteuergesetz", "MWSTG"), ("Mehrwertsteuergesetzes", "MWSTG"),
                      ("Mehrwertsteuerverordnung", "MWSTV")]:
            if ab in self.by_abbrev:
                self.by_name[n] = self.by_abbrev[ab]
        words = sorted(set(self.by_abbrev) | set(self.by_name), key=len, reverse=True)
        self.word_re = re.compile(r"(?<![\wÄÖÜäöü-])(" + "|".join(map(re.escape, words)) + r")(?![\wÄÖÜäöü-])")
        self.date_re = re.compile(r"\b(Bundesgesetz|Verordnung|Bundesbeschluss)(?:es|s)?\s+vom\s+" + DATE.pattern)
        self.subject_re = re.compile(r"\b(Bundesgesetz|Verordnung|Bundesbeschluss)(?:es|s)?\s+(?:vom\s+"
                                     + DATE.pattern + r"\s+)?über\s+(.{0,120})")

    def _hits(self, text):
        hits = []
        for m in self.word_re.finditer(text):
            w = m.group(1)
            hits.append((m.start(), self.by_abbrev.get(w) or self.by_name_dated(w, text[m.end():]), 1))
        for m in self.date_re.finditer(text):
            kind = m.group(1)
            cands = self.by_date.get((kind, f"{int(m.group(4)):04d}-{MONTHS[m.group(3)]:02d}-{int(m.group(2)):02d}"), [])
            if len(cands) == 1:
                hits.append((m.start(), cands[0], 0))
        # The subject decides where the date does not: two federal acts are of 25 June 1982.
        for m in self.subject_re.finditer(text):
            key = subject_key(m.group(5))
            cands = [a for (kind, k), lst in self.by_subject.items() if kind == m.group(1)
                     and (k.startswith(key) or key.startswith(k)) and min(len(k), len(key)) >= 20 for a in lst]
            if m.group(2):
                day = f"{int(m.group(4)):04d}-{MONTHS[m.group(3)]:02d}-{int(m.group(2)):02d}"
                dated = [a for a in cands if (d := DATE.search(a["title"])) and iso(d) == day]
                cands = dated or cands
            if len({a["eli"] for a in cands}) == 1:
                hits.append((m.start(), cands[0], 0))
        # At the same position a dated title («Bundesgesetz vom 11. April 1889») is more
        # specific than a word: it sorts first.
        return sorted(hits, key=lambda h: (h[0], h[2]))

    def by_name_dated(self, word, after):
        """The act of this name; where several share it, the one whose date follows the name:
        «der Aufsichtsverordnung vom 9. November 2005» (FinfraV Art. 103 Abs. 5) is the AVO."""
        cands = self.by_name_all.get(word, [])
        d = re.match(r"\s+vom\s+" + DATE.pattern, after)
        if d and len(cands) > 1:
            same = [a for a in cands if (t := DATE.search(a["title"])) and iso(t) == iso(DATE.search(d.group(0)))]
            if len(same) == 1:
                return same[0]
        return self.by_name.get(word)

    def dated_other(self, text):
        """«der Bankenverordnung vom 17. Mai 1972 (BankV)»: the act named is identified by
        abbreviation, but the date it gives is not that act's date: an earlier act of the
        same name, which is no longer in force. Returns (name and date as written, the act
        in force by that name), or None."""
        m = re.match(r"^\s*,?\s*(?:(?:des|der|dem|im|in der)\s+)?([A-ZÄÖÜ][\wäöüß-]*\s+vom\s+" + DATE.pattern
                     + r")(?:\s*\(([^)]+)\))?", text)
        if not m:
            return None
        # Without an abbreviation in parentheses, the name itself: «des Mehrwertsteuergesetzes vom
        # 2. September 1999» (MWSTV Art. 165 Bst. b), the act replaced by the one of 2009.
        key = (m.group(5) or m.group(1).split()[0]).strip()
        a = self.by_abbrev.get(key) or self.by_name_dated(key, m.group(1)[len(m.group(1).split()[0]):])
        d = DATE.search(a["title"]) if a else None
        if a and d and iso(d) != iso(re.search(DATE, m.group(1))):
            return g.norm_space(m.group(1)), a
        return None

    def after(self, text):
        h = self._hits(text)
        # «… Absatz 2 der Verordnung über die Anlagefonds (Art. 10 Abs. 5 KAG)»: the act named
        # right after the citation is not in force; an act named later is not the one cited.
        m = UNKNOWN_ACT.match(text)
        if m and not (h and h[0][0] <= m.end(1)):
            return None
        return h[0][1] if h else None

    def before(self, text):
        h = self._hits(text)
        return h[-1][1] if h else None


# ---------------------------------------------------------------------------
# Helpers over the XML

def notes_inline(elem):
    """Text with footnotes kept, each as ⟦…⟧, so that «SR 952.0» stays in place."""
    out = []

    def rec(e):
        if e.tag == A + "authorialNote":
            out.append(" ⟦" + g.norm_space("".join(e.itertext())) + "⟧ ")
            if e.tail:
                out.append(e.tail)
            return
        if e.text:
            out.append(e.text)
        for c in e:
            rec(c)
        if e.tail:
            out.append(e.tail)
    rec(elem)
    return g.norm_space("".join(out))


def parse_targets(text, arts):
    """Re-read a citation with the structure of the act it cites."""
    by_id = {a.id: a for a in arts}

    def paths_of(aid):
        a = by_id.get(aid)
        return None if a is None else {p.split("/")[0] for p, _ in a.subs}
    def all_paths(aid):
        a = by_id.get(aid)
        return None if a is None else {p for p, _ in a.subs}
    m = g.ART_START.search(text)
    if not m:
        return []
    p = g.Parser(text, m.start(), paths_of, all_paths)
    return list(dict.fromkeys(p.targets)) if p.group() else []


def check_into(arts, target, sub):
    ai, si = g.resolve(arts, target, sub)
    return ai, si, g.check(arts, ai, si, target, sub)


# ---------------------------------------------------------------------------

def cross_citations(acts, parsed, roots, names):
    """The citations of other acts in each act and the delegation norms its ingress and
    basis lines name. Returns (ext_rows, cross, repealed_acts, stats, deleg_rows), where
    cross[target abbrev] = [(site, text, art, path, ai, si)]."""
    ours = {a["sr"]: a["abbrev"] for a in acts}
    index = names.index
    # 1. external citations --------------------------------------------------
    ext_rows, cross, repealed_acts = [], defaultdict(list), []    # cross[target abbrev] = [(site, text, art, path, ai, si)]
    stats = defaultdict(lambda: {"external": 0, "resolved": 0, "intoFormalized": 0, "historical": 0})
    for act in acts:
        ab = act["abbrev"]
        arts = parsed[ab]
        by_id = {x.id: x for x in arts}
        # An abbreviation the act defines for an earlier act of that name («der Bankenverordnung
        # vom 17. Mai 1972 (BankV)») keeps that meaning throughout the act.
        earlier_abbrevs = {}
        for a in arts:
            for _, words, _ in a.texts:
                for m in re.finditer(r"(?:des|der|dem|im|in der)\s+[A-ZÄÖÜ][\wäöüß-]*\s+vom\s+" + DATE.pattern
                                     + r"\s*\(([^)]+)\)", words):
                    d = names.dated_other(" " + m.group(0))
                    if d:
                        earlier_abbrevs[m.group(4).strip()] = d
        for a in arts:
            for path, words, intro in a.texts:
                external, chained = [], set()
                g.citations(ab, by_id, words, intro, external, chained)
                # The implicit ones: the article is absent here and the basis line names the act.
                found, _ = g.citations(ab, by_id, words, intro)
                for text, target, sub in found:
                    if target not in by_id and a.basis:
                        external.append((text, [(target, sub)], "", a.basis, "", True))
                for text, targets, rest, before, intro_, *implicit in external:
                    # A citation of an earlier version is history, not a reference to check.
                    historical = bool(HISTORICAL.match(rest) or HISTORICAL_BEFORE.search(before))
                    site = a.id + ("/" + path if path else "")
                    dated = None if implicit else names.dated_other(rest)
                    if not dated and not implicit and earlier_abbrevs:
                        m = re.match(r"\s*,?\s*(?:(?:des|der|dem|im|in der)\s+)?([A-Za-zÄÖÜäöü-]+)", rest)
                        if m and m.group(1) in earlier_abbrevs:
                            dated = earlier_abbrevs[m.group(1)]
                    if dated:
                        # An earlier act of the same name: not the act in force, so not checked
                        # against it; recorded as a citation of an act no longer in force.
                        repealed_acts.append({"act": ab, "site": site, "text": text, "named": dated[0],
                                              "current": dated[1]["abbrev"], "currentTitle": dated[1]["title"]})
                        stats[ab]["external"] += len(targets)
                        for target, sub in targets:
                            ext_rows.append((ab, site, text, "", "", "", target, sub, "earlierAct"))
                        continue
                    if rest.lstrip().startswith(")"):
                        # «… das BankG, mit Ausnahme … (Art. 4bis), sowie die BankV»: a bare
                        # parenthetical belongs to the act named before it, not to the next one.
                        named = names.before(before) or names.before(intro_)
                    elif g.OTHER_ACT.match(rest) and re.match(r"\s*,?\s*(?:\w+\s+){0,2}?[A-ZÄÖÜ][A-Za-z]*[A-Z]", rest) \
                            and not names.after(rest):
                        # Named right after by an abbreviation that is not in force (BEHV): unknown,
                        # not the act named earlier in the sentence.
                        named = None
                    elif (mm := NAMED_HERE.match(rest)) and not mm.group(1).startswith(GENERIC_KINDS) \
                            and not any(pos <= mm.end() and act for pos, act, _ in names._hits(rest)[:1]):
                        # «… des Bundesstatistikgesetzes», «… des Regierungs- und
                        # Verwaltungsorganisationsgesetzes» (MWSTV Art. 135, 157): an act named right
                        # after that is not in the index; unknown, not the act of the basis line.
                        named = None
                    elif UNKNOWN_ACT.match(rest) and not names.after(rest):
                        # «… der Verordnung über die Anlagefonds»: named right after by a title
                        # that is not in force; unknown, not an act named elsewhere.
                        named = None
                    else:
                        named = names.after(rest) or names.before(before) or names.before(intro_) \
                            or (names.after(a.basis) if a.basis else None)
                    stats[ab]["external"] += len(targets)
                    tgt = ours.get(named["sr"]) if named else None
                    if named:
                        stats[ab]["resolved"] += len(targets)
                    if tgt and not implicit and not historical and text in chained and all(
                            t in by_id and (not sub or sub in {q for q, _ in by_id[t].subs}) for t, sub in targets) \
                            and any(check_into(parsed[tgt], t, sub)[2] for t, sub in parse_targets(text, parsed[tgt]) or targets):
                        # «falls ein Tatbestand der Artikel 96 Absatz 4, 97 Absatz 2 oder 99 oder nach den
                        # Artikeln 14–17 VStrR erfüllt ist» (MWSTG Art. 105 Abs. 3 Bst. b): the act named
                        # after the chain is not this citation's if the provisions are this act's and not
                        # that one's. Read as this act's own.
                        stats[ab]["external"] -= len(targets)
                        if named:
                            stats[ab]["resolved"] -= len(targets)
                        continue
                    if tgt and not implicit:
                        # Only the one missing target of an implicit citation is the other act's.
                        targets = parse_targets(text, parsed[tgt]) or targets
                    for target, sub in targets:
                        fault = ""
                        if tgt and historical:
                            fault = "historical"
                            stats[ab]["historical"] += 1
                        elif tgt:
                            ai, si, f = check_into(parsed[tgt], target, sub)
                            fault = f or ""
                            cross[tgt].append((f"{ab}:{site}", text, target, sub, ai, si))
                            stats[ab]["intoFormalized"] += 1
                        ext_rows.append((ab, site, text, named["sr"] if named else "",
                                         named["abbrev"] if named else "", tgt or "", target, sub, fault))

    # 2. delegations ---------------------------------------------------------
    deleg_rows = []
    for act in acts:
        ab = act["abbrev"]
        pre = roots[ab].find(f".//{A}preamble")
        if pre is None:
            continue
        text = notes_inline(pre)
        # Each «… ⟦SR x⟧» stretch names one act; the citations before it belong to it.
        start = 0
        for m in re.finditer(r"⟦([^⟧]*)⟧", text):
            srm = re.search(r"SR\s+([\d.]+)", m.group(1))
            chunk = text[start:m.start()]
            start = m.end()
            if not srm or re.search(r"\bentspr\w*\s+heute\b", m.group(1)):
                # «[BS 1 3 …]. Den genannten Bestimmungen entsprechen heute Art. 132 Abs. 2 und 134
                # der BV vom 18. April 1999 (SR 101).» (VStG): the citation is of the Constitution
                # of 1874; the SR number only says what corresponds to it today.
                continue
            sr = srm.group(1).rstrip(".")
            tgt = ours.get(sr)
            entry = next((x for x in index if x["sr"] == sr), None)
            arts_t = parsed[tgt] if tgt else []
            found = False
            last_end = -1
            for cm in g.ART_START.finditer(chunk):
                if cm.start() < last_end:
                    continue   # a second «Artikel» inside a list already read
                p = g.Parser(chunk, cm.start(), (lambda aid, at=arts_t: next(
                    ({q.split("/")[0] for q, _ in x.subs} for x in at if x.id == aid), None)) if tgt else (lambda aid: None))
                if not p.group():
                    continue
                last_end = p.end
                for target, sub in dict.fromkeys(p.targets):
                    found = True
                    fault = ""
                    if tgt:
                        ai, si, f = check_into(arts_t, target, sub)
                        fault = f or ""
                        cross[tgt].append((f"{ab}:Ingress", g.norm_space(chunk[cm.start():p.end]), target, sub, ai, si))
                    deleg_rows.append((ab, "Ingress", sr, entry["abbrev"] if entry else "", target, sub, fault))
            if not found:
                deleg_rows.append((ab, "Ingress", sr, entry["abbrev"] if entry else "", "", "", ""))
        # Basis lines of single articles: «(Art. 73f FinfraG)».
        for a in parsed[ab]:
            if not a.basis:
                continue
            named = names.after(a.basis)
            if not named:
                continue
            tgt = ours.get(named["sr"])
            for target, sub in parse_targets(a.basis, parsed[tgt] if tgt else []):
                fault = ""
                if tgt:
                    ai, si, f = check_into(parsed[tgt], target, sub)
                    fault = f or ""
                    cross[tgt].append((f"{ab}:{a.id}:basis", a.basis, target, sub, ai, si))
                deleg_rows.append((ab, f"Art. {a.id}", named["sr"], named["abbrev"], target, sub, fault))

    return ext_rows, cross, repealed_acts, stats, deleg_rows


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    index = json.loads((ROOT / ".cache" / "sr-index.json").read_text())
    names = Names(index)
    ours = {a["sr"]: a["abbrev"] for a in acts}
    parsed, roots = {}, {}
    for act in acts:
        parsed[act["abbrev"]] = g.parse_act(CACHE / f"{act['abbrev']}.xml")
        roots[act["abbrev"]] = ET.parse(CACHE / f"{act['abbrev']}.xml").getroot()

    ext_rows, cross, repealed_acts, stats, deleg_rows = cross_citations(acts, parsed, roots, names)

    # Lean: the cross-act citations into each formalized act, with their faults.
    L = ["-- Generated by tools/enrich.py from the Fedlex Akoma Ntoso XML. Do not edit by hand.",
         "import SwissLaw.Gen", "", "set_option maxRecDepth 100000", "set_option maxHeartbeats 0", "",
         "/-! Citations between the acts: each act's provisions as cited by the other acts",
         "(including the delegation norms named in ordinance preambles and basis lines).",
         "Sites read `CITING:article/path`. -/", "", "namespace SwissLaw.Gen.CrossRefs",
         "open SwissLaw.Fedlex", ""]
    cross_faults = []
    for act in acts:
        tgt = act["abbrev"]
        rs = list(dict.fromkeys(cross.get(tgt, [])))
        if not rs:
            continue
        mod = g.lean_ident(tgt)
        L.append(f"/-- Citations of the {tgt} in the other acts. -/")
        L.append(f"def into{mod} : List Ref := [")
        for k, (site, text, target, sub, ai, si) in enumerate(rs):
            sis = "none" if si is None else f"some {si}"
            sep = "," if k < len(rs) - 1 else ""
            L.append(f"  {{ site := {g.lstr(site)}, text := {g.lstr(text)}, art := {g.lstr(target)}, "
                     f"path := {g.lstr(sub)}, artIdx := {ai}, subIdx := {sis} }}{sep}")
        L.append("]")
        fl = []
        for site, text, target, sub, ai, si in rs:
            f = g.check(parsed[tgt], ai, si, target, sub)
            if f:
                fl.append((site, text, f))
                cross_faults.append((tgt, site, text, target, sub, f))
        L.append("")
        L.append(f"/-- The citations of the {tgt} from other acts that do not resolve: exactly these. -/")
        L.append(f"theorem into{mod}_faults : faults {mod}.act into{mod} = "
                 f"[{', '.join(f'({g.lstr(s)}, {g.lstr(t)}, .{f})' for s, t, f in fl)}] := by decide +kernel")
        L.append("")
    L.append("end SwissLaw.Gen.CrossRefs")
    (ROOT / "SwissLaw" / "Gen" / "CrossRefs.lean").write_text("\n".join(L) + "\n")

    # 3. defined terms -------------------------------------------------------
    term_rows, terms_json = [], []
    texts_of = {ab: [(a.id + ("/" + p if p else ""), w) for a in arts for p, w, _ in a.texts]
                for ab, arts in parsed.items()}
    for act in acts:
        ab = act["abbrev"]
        for a in parsed[ab]:
            if not re.match(r"Begriff", a.heading or ""):
                continue
            for p, w, _ in a.texts:
                m = re.match(r"^([A-ZÄÖÜ«][^:;]{1,70}?):\s", w)
                if not m or "/" not in p and not re.match(r"^[a-z]", p.split("/")[-1]):
                    continue
                term = m.group(1).strip("« »")
                words = term.split()
                if len(words) > 6:
                    continue
                pat = re.compile(r"\s+".join(re.escape(x[:-1] if len(x) > 5 else x) + r"[\wäöü]*"
                                             for x in words))
                own = f"{a.id}/{p}"
                uses = {}
                for scope in [ab] + FAMILY.get(ab, []):
                    n = sum(len(pat.findall(t)) for site, t in texts_of.get(scope, []) if site != own)
                    uses[scope] = n
                term_rows.append((ab, f"Art. {a.id} {p}", term, uses.get(ab, 0),
                                  sum(v for k, v in uses.items() if k != ab)))
                terms_json.append({"act": ab, "art": a.id, "path": p, "term": term, "uses": uses})

    # 4. amendment history ---------------------------------------------------
    import amendments   # here, not at the top: tools/amendments.py imports this module
    history = {}
    for act in acts:
        ab = act["abbrev"]
        events = []
        body = roots[ab].find(f".//{A}body")
        def notes(elem, path):
            """(path, note) of every footnote under elem: the path of the subdivision it stands in."""
            for c in elem:
                if c.tag == A + "authorialNote":
                    yield path, c
                    continue
                seg = g.segment(c) if c.tag in (A + "paragraph", A + "item", A + "point", A + "level",
                                                 A + "subdivision", A + "blockList") else None
                yield from notes(c, f"{path}/{seg}".lstrip("/") if seg else path)

        for e in body.iter(A + "article"):
            aid = g.article_ids(e)[0]
            seen = set()
            for path, n in notes(e, ""):
                t = g.norm_space("".join(n.itertext()))
                # One reading of the footnotes for all: tools/amendments.py splits a note into its
                # changes, each with its own instrument, day, entry into force and AS reference.
                found = [{"art": aid, "path": path, "kind": x["kind"], "adopted": x["adopted"],
                          "inForce": x["inForce"], "as": x["as"].split(";")[0]}
                         for x in amendments.events(t) if x["kind"] in ("inserted", "amended", "repealed", "vote")]
                if t.startswith("Berichtigt"):
                    vom = DATE.search(t)
                    asref = re.search(r"AS\s+(\d{4})\s+(\d+)", t)
                    found.append({"art": aid, "path": path, "kind": "corrected", "adopted": iso(vom) if vom else "",
                                  "inForce": "", "as": f"AS {asref.group(1)} {asref.group(2)}" if asref else ""})
                for ev in found:
                    key = tuple(ev.values())
                    if key not in seen:
                        seen.add(key)
                        events.append(ev)
        history[ab] = sorted(events, key=lambda x: (x["inForce"] or x["adopted"], x["art"], x["path"]))

    # 5. hierarchy -----------------------------------------------------------
    def tree(elem):
        out = []
        for c in elem:
            tag = c.tag.replace(A, "")
            if tag in ("part", "title", "chapter", "subchapter", "section", "level", "subtitle", "book", "subsection"):
                num = c.find(A + "num")
                head = c.find(A + "heading")
                label = g.norm_space(" ".join(filter(None, [
                    "".join(g.text_without_notes(num)) if num is not None else "",
                    "".join(g.text_without_notes(head)) if head is not None else ""])))
                out.append({"kind": tag, "label": label, "children": tree(c)})
            elif tag == "article":
                for aid in g.article_ids(c):
                    out.append({"kind": "article", "id": aid})
            else:
                out.extend(tree(c))
        return out
    hierarchy = {a["abbrev"]: tree(roots[a["abbrev"]].find(f".//{A}body")) for a in acts}

    # outputs ----------------------------------------------------------------
    with open(RESULTS / "external-refs.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "site", "citation", "cited SR", "cited act", "formalized act", "article", "path", "fault"])
        w.writerows(ext_rows)
    with open(RESULTS / "delegations.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["ordinance", "where", "enabling SR", "enabling act", "article", "path", "fault"])
        w.writerows(deleg_rows)
    with open(RESULTS / "terms.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "defined in", "term", "uses in the act", "uses in its ordinances"])
        w.writerows(term_rows)
    by_sr = {x["sr"]: x for x in index}
    links = {"acts": {a["abbrev"]: dict(stats[a["abbrev"]]) for a in acts},
             "edges": defaultdict(int)}
    for row in ext_rows:
        if row[4]:
            links["edges"][f"{row[0]}→{row[4]}"] += 1
    links["edges"] = dict(sorted(links["edges"].items(), key=lambda x: -x[1]))
    links["crossFaults"] = [dict(zip(["act", "site", "text", "art", "path", "fault"], x)) for x in cross_faults]
    links["earlierActs"] = repealed_acts
    links["delegations"] = [dict(zip(["ordinance", "where", "sr", "act", "art", "path", "fault"], x))
                            for x in deleg_rows]
    links["terms"] = terms_json
    # Sorted: a set's order changes from run to run (PYTHONHASHSEED), and the file is committed.
    links["names"] = {sr: by_sr[sr]["abbrev"] or by_sr[sr]["short"] for sr in sorted({r[3] for r in ext_rows if r[3]})
                      if sr in by_sr}
    for name, data in [("links.json", links), ("history.json", history), ("hierarchy.json", hierarchy)]:
        (DOCS / name).write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n",
                                 encoding="utf-8")
    tot = sum(s["external"] for s in stats.values())
    res = sum(s["resolved"] for s in stats.values())
    print(f"external citations: {tot}, act identified: {res} ({100 * res / max(tot, 1):.1f} %), "
          f"into formalized acts: {sum(s['intoFormalized'] for s in stats.values())}, faults: {len(cross_faults)}")
    print(f"delegations: {len(deleg_rows)}, with faults: {sum(1 for r in deleg_rows if r[-1])}")
    print(f"defined terms: {len(term_rows)}, unused in act and ordinances: "
          f"{sum(1 for r in term_rows if r[3] == 0 and r[4] == 0)}")
    print(f"amendment events: {sum(len(v) for v in history.values())}")


if __name__ == "__main__":
    main()
