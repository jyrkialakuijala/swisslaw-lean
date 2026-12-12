#!/usr/bin/env python3
"""Check the legal citations in a document: a policy, a procedure, a contract, a memo.

  python3 -I tools/check_document.py DOCUMENT... [--all] [--csv FILE] [--json FILE]
  python3 -I tools/check_document.py --selftest       the invented example in data/document-example

Reads PDF (with pdftotext), Word (.docx, body and footnotes) and plain text (.txt, .md).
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
  circular         a FINMA circular that is not in force, or that is repealed on a date ahead;
                   for a margin number («FINMA-RS 2015/2 Rz 104–110») of one the FINMA
                   ordinances replace, the provisions that take it over (tools/concordance.py)

Citations of acts outside this project's set are counted, not checked. With --all,
every citation found is listed, including those that resolve and the articles no act
could be assigned to.

German citations only: the parser reads «Art./Artikel, Abs., Bst., Ziff.».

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


def read_pdf(path):
    # The reading order, not the layout: a page set in columns or sideways stays in order.
    out = subprocess.run(["pdftotext", str(path), "-"], capture_output=True, text=True, check=True).stdout
    # pdftotext joins a hyphen at the end of a line: «AVO-⏎FINMA» comes out «AVOFINMA».
    return [(f"S. {no}", re.sub(r"(?<=[a-zäöüA-Z])FINMA\b", "-FINMA", dehyphen(pg.splitlines())))
            for no, pg in enumerate(out.split("\f"), 1) if pg.strip()]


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


def read_document(path):
    ext = path.suffix.lower()
    if ext == ".pdf":
        return read_pdf(path)
    if ext == ".docx":
        return read_docx(path)
    if ext in (".txt", ".md", ".text"):
        return read_text(path)
    sys.exit(f"check_document: {path.name}: not a PDF, .docx or text file")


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

    rows = []    # document, at, text, act, article, path, finding, detail
    tally = Counter()
    for doc in documents:
        units = read_document(doc)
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
                elif f_now:
                    finding = "notYetInForce"
                    detail = f"in force from {new_on[ab]}" + (f"; {f_then[1]} on {f_then[0]}" if f_then else "")
                elif f_then:
                    finding, detail = "failsThen", f"{f_then[1]} on {f_then[0]}"
                elif reworded:
                    finding, detail = "rewordedThen", f"wording changes on {reworded}"
                else:
                    finding, detail = "ok", ""
                tally[finding] += 1
                rows.append((doc.name, loc, text, ab, target, sub, finding, detail))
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
    provs = []
    for k in keys[keys.index(lo):keys.index(hi) + 1]:
        provs += [p for p in margins[k] if p not in provs]
    return f"{label} → {', '.join(provs)}" if provs else f"{label}: in no row of FINMA's concordance"


def selftest(update=False):
    """The invented example document against its expected findings."""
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
    ap.add_argument("--selftest", action="store_true", help="check the example in data/document-example")
    ap.add_argument("--update", action="store_true", help="with --selftest: accept the example's findings")
    args = ap.parse_args()
    if args.selftest:
        return selftest(args.update)
    if not args.documents:
        ap.error("no document given")
    for out in (args.csv, args.json):
        if out is None:
            continue
        r = out.resolve()
        if r.is_relative_to(ROOT) and not r.is_relative_to(ROOT / ".cache"):
            sys.exit(f"check_document: {out}: inside the repository; write the results elsewhere")
    for doc in args.documents:
        if not doc.is_file():
            sys.exit(f"check_document: {doc}: no such file")
    rows, tally, dates = check(args.documents)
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
          f"{tally['notChecked']} into other acts not checked, {tally['none']} without an act")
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
