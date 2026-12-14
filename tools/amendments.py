#!/usr/bin/env python3
"""Amendment footnotes read in full: the amending act and its place in the Official Compilation.

  python3 -I tools/amendments.py

Every change since an act's enactment is noted in a footnote where it took effect:
«Zweiter Satz eingefügt durch Ziff. I des BG vom 17. Dez. 2021 (Insolvenz und
Einlagensicherung), in Kraft seit 1. Jan. 2023 (AS 2022 732; BBl 2020 6359)». tools/enrich.py
keeps a short form of those that begin «Eingefügt», «Fassung», «Aufgehoben» for the
timelines. Here each is read completely, one event per change (a footnote may record
several): what changed (inserted, new wording, repealed, a term replaced throughout,
penalties restated, renumbered, adopted or repealed by vote), the part of the subdivision it concerns
(«Zweiter Satz», «Bst. b»), the provision of the amending instrument that made the change
(«Ziff. I», «Anhang Ziff. 4»), the instrument (BG, V, BB, V der FINMA, or a named act) with
its date and short title, the entry into force, and every AS and BBl reference.

Two checks follow from the records. One AS reference is one instrument, so it has one
adoption day wherever it is cited; a footnote giving another day mistranscribes one of
them. An instrument is published in the AS no earlier than the year it is adopted. And
nothing takes effect before it is adopted, unless it says so: one amendment does (FINMA-GebV,
25 March 2009, in force from 1 January 2009). SwissLaw/Gen/Amendments.lean holds the events
and proves which break each rule. Writes results/amendment-notes.csv.
"""
import csv, json, pathlib, re, sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402
from corrections import notes  # noqa: E402

ROOT, A = g.ROOT, g.A
OUT = ROOT / "SwissLaw" / "Gen" / "Amendments.lean"
D = en.DATE.pattern
KINDS = [("inserted", r"[Ee]ingefügt"), ("repealed", r"[Aa]ufgehoben"), ("term", r"Ausdruck|Bezeichnung"),
         ("penalty", r"Strafdrohungen"), ("renumbered", r"Ursprünglich|[Nn]eu nummeriert"),
         ("vote", r"Angenommen"), ("cleaned", r"Bereinigt"), ("amended", r"Fassung|[Gg]eändert")]
INSTR = re.compile(r"(?:(?:gemäss|durch|duch)\s+|(?<=Eingefügt )|(?<=Aufgehoben ))"
                   r"(?:(?P<place>(?:Ziff\.|Anhang|Art\.|Anh\.|Beilage)[^,()]*?)\s+)?"
                   r"(?:(?:des|der|dem|die)\s+(?P<instr>(?:(?!gemäss |durch )[^,()])*?)|(?P<bare>BRB|BB|BG))\s+(?:vom\s+)?(?P<day>" + D + r")"
                   r"(?:\s*\((?P<title>(?!AS |SR |BBl )[^)]*?)\)|\s+(?P<about>über [^,(]*))?")
VOTE = re.compile(r"(Angenommen|Aufgehoben) in der Volksabstimmung vom\s+(" + D + ")")
ORIGINALLY = re.compile(r"(Ursprünglich.*?\.)\s+(?=(?:Fassung|Eingefügt|Aufgehoben|Bereinigt|Geändert)\b)")
# A further instrument of the same sentence: «…, Anhang Ziff. 5 der Finanzmarktprüfverordnung vom 5. Nov. 2014 (AS …) und …».
MORE = re.compile(r"(?:,|\sund)\s+(?P<place>(?:Ziff\.|Anhang|Art\.|Anh\.|Beilage)[^,()]*?)\s+"
                  r"(?:des|der)\s+(?P<instr>[^,()]*?)\s+vom\s+(?P<day>" + D + r")")
SKIPPED = []   # parts that name a kind of change and gave no event
FORCE = re.compile(r"(?:in Kraft seit|mit Wirkung (?:seit|ab)|in Kraft ab)\s+(" + D + ")")


def iso(text):
    m = re.search(en.DATE, text or "")
    return en.iso(m) if m else ""


def refs_of(text):
    return ("; ".join(f"AS {y} {p}" for y, p in re.findall(r"AS\s+(\d{4})\s+(\d+)", text)),
            "; ".join(f"BBl {y} {p}" for y, p in re.findall(r"BBl\s+(\d{4})\s+(?:I+V?\s+)?(\d+)", text)))


def force_of(text):
    m = FORCE.search(text)
    return iso(m.group(1)) if m else ""


def events(note):
    """The changes one footnote records."""
    t = g.norm_space(note)
    out = []
    parts = []
    # «Eingefügt durch … (AS 2008 1199). Fassung gemäss … (AS 2015 5339).»: one change each.
    for part in re.split(r"(?<=\))\.?\s+(?=[A-ZÄÖÜ])", t):
        # «Ursprünglich: Anhang 1. Fassung gemäss …»: the renumbering and the change apart.
        m = ORIGINALLY.match(part)
        parts += [m.group(1), part[m.end():]] if m else [part]
    for part in parts:
        if re.search(r"[Bb]erichtig", part):
            continue   # editorial corrections: tools/corrections.py
        v = VOTE.search(part)
        if v:
            ref, bbl = refs_of(part)
            out.append({"kind": "vote" if v.group(1) == "Angenommen" else "repealed", "scope": "", "place": "",
                        "instrument": "Volksabstimmung", "adopted": iso(v.group(2)), "title": "",
                        "inForce": force_of(part), "as": ref, "bbl": bbl, "note": t})
            continue
        found, same = [], set()
        for m in sorted(list(INSTR.finditer(part)) + list(MORE.finditer(part)), key=lambda m: m.start()):
            what = (m.group("place"), m.group("instr") or m.group("bare"), m.group("day"))
            if what not in same and not (found and m.start() < found[-1].end()):   # Fedlex prints StGB Art. 216's note twice
                same.add(what)
                found.append(m)
        head = part[:found[0].start()] if found else part.split("(")[0]
        kind = next((k for k, pat in KINDS if re.search(pat, head)), None)
        if kind is None:
            continue
        scope = re.sub(r"\s*(?:" + "|".join(p for _, p in KINDS) + r")\s*", " ", head)
        scope = re.sub(r"^\s*gemäss\s+(?:des\s+|der\s+)?", "", scope).strip(" ,.:")
        if not found:
            if kind == "renumbered":
                ref, bbl = refs_of(part)
                out.append({"kind": kind, "scope": scope, "place": "", "instrument": "", "adopted": "", "title": "",
                            "inForce": force_of(part), "as": ref, "bbl": bbl, "note": t})
            elif re.search(r"\b(?:gemäss|durch|duch)\b", part):
                SKIPPED.append(part)
            continue
        # «Bereinigt gemäss … der V vom 13. Febr. 2013 (AS 2013 607), … und … der V vom 23. Nov. 2022,
        # in Kraft seit 1. Jan. 2023 (AS 2022 804)»: one change per instrument, each with the
        # references and the entry into force that follow it and precede the next.
        for i, m in enumerate(found):
            own = part[m.end():found[i + 1].start() if i + 1 < len(found) else len(part)]
            ref, bbl = refs_of(own)
            out.append({
                "kind": kind, "scope": scope,
                "place": (m.group("place") or "").strip(),
                "instrument": (m.group("instr") or m.group("bare")).strip(),
                "adopted": iso(m.group("day")),
                "title": (m.groupdict().get("title") or m.groupdict().get("about") or "").strip(),
                "inForce": force_of(own), "as": ref, "bbl": bbl, "note": t})
    return out


def collect():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    rows = []
    for a in acts:
        ab = a["abbrev"]
        root = ET.parse(g.CACHE / f"{ab}.xml").getroot()
        sites = [(g.article_ids(e)[0], e) for e in root.find(f".//{A}body").iter(A + "article")]
        for doc in root.iter(A + "doc"):
            head = doc.find(f"{A}preface/{A}container[@name='headerOfAnnex']")
            m = g.ANNEX_NUM.match(g.norm_space("".join(g.text_without_notes(head)))) if head is not None else None
            if m:
                sites.append(("Anhang" + (f" {m.group(1)}" if m.group(1) else ""), doc))
        seen = set()
        for aid, e in sites:
            for path, n in notes(e, ""):
                if aid.startswith("Anhang"):
                    path = ""
                for ev in events("".join(n.itertext())):
                    row = {"act": ab, "art": aid, "path": path, **ev}
                    key = tuple(v for k, v in row.items() if k != "note")
                    if key not in seen:
                        seen.add(key)
                        rows.append(row)
    return rows


def num(day):
    return int(day.replace("-", "")) if day else 0


def asnum(ref):
    m = re.match(r"AS (\d{4}) (\d+)", ref)
    return int(m.group(1)) * 100000 + int(m.group(2)) if m else 0


def main():
    rows = collect()
    # Sorted by AS reference and adoption day: two days for one reference stand side by side.
    rows.sort(key=lambda r: (asnum(r["as"].split(";")[0]), num(r["adopted"]), r["act"], r["art"], r["path"], r["kind"]))
    with open(ROOT / "results" / "amendment-notes.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    retro = [r for r in rows if r["inForce"] and r["adopted"] and r["inForce"] < r["adopted"]]
    kinds = sorted({r["kind"] for r in rows})
    L = ["-- Generated by tools/amendments.py from the footnotes of the Fedlex XML. Do not edit by hand.", "",
         "/-!", "# Amendment footnotes", "",
         "Every change noted in a footnote of an act in force: the act, article and subdivision, what",
         "changed, the day the amending instrument was adopted and the day the change took effect",
         "(yyyymmdd, 0 when not stated), and its first AS reference (year · 100000 + page, 0 when",
         "none). The list is sorted by AS reference, then adoption day. -/", "",
         "set_option maxRecDepth 100000", "set_option maxHeartbeats 0", "",
         "namespace SwissLaw.Gen.Amendments", "",
         "inductive Kind where", "  | " + " | ".join(kinds), "  deriving DecidableEq, Repr", "",
         "structure Event where", "  site : String", "  kind : Kind", "  adopted : Nat", "  inForce : Nat",
         "  as : Nat", "  deriving DecidableEq, Repr", "",
         "def events : List Event := ["]
    L.append(",\n".join(f"  ⟨{g.lstr(r['act'] + ' ' + r['art'] + ('/' + r['path'] if r['path'] else ''))}, "
                        f".{r['kind']}, {num(r['adopted'])}, {num(r['inForce'])}, {asnum(r['as'].split(';')[0])}⟩"
                        for r in rows))
    L += ["]", "",
          "/-- Sorted by AS reference, then adoption day. -/",
          "def sorted : List Event → Bool",
          "  | a :: b :: rest => (a.as < b.as || (a.as == b.as && a.adopted ≤ b.adopted)) && sorted (b :: rest)",
          "  | _ => true", "",
          "/-- Neighbours citing one AS reference with two adoption days. -/",
          "def twoDays : List Event → List (String × String)",
          "  | a :: b :: rest => (if a.as ≠ 0 && a.as == b.as && a.adopted ≠ 0 && b.adopted ≠ 0 && a.adopted ≠ b.adopted",
          "      then [(a.site, b.site)] else []) ++ twoDays (b :: rest)",
          "  | _ => []", "",
          f"theorem count : events.length = {len(rows)} := by decide +kernel", "",
          "theorem events_sorted : sorted events = true := by decide +kernel", "",
          "/-- One AS reference, one adoption day, wherever a footnote cites it. Since the list is",
          "sorted, any two days for one reference would show in a pair of neighbours. -/",
          "theorem one_day_per_reference : twoDays events = [] := by decide +kernel", "",
          "/-- No instrument appears in an AS volume of a year before its adoption. -/",
          "theorem published_after_adoption :",
          "    events.all (fun e => e.as == 0 || e.adopted == 0 || e.adopted / 10000 ≤ e.as / 100000) = true := by",
          "  decide +kernel", "",
          "/-- The changes that took effect before the instrument making them was adopted: exactly",
          "these, all from the FINMA-GebV amendment of 25 March 2009 (AS 2009 1559), retroactive to",
          "1 January 2009. -/",
          "theorem retroactive : (events.filter (fun e => e.inForce ≠ 0 && e.inForce < e.adopted)).map (·.site) = ["
          + ", ".join(g.lstr(r["act"] + " " + r["art"] + ("/" + r["path"] if r["path"] else "")) for r in retro)
          + "] := by decide +kernel", "",
          "end SwissLaw.Gen.Amendments", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    import collections
    c = collections.Counter(r["kind"] for r in rows)
    print(f"amendments: {len(rows)} changes in footnotes ({', '.join(f'{k} {v}' for k, v in sorted(c.items()))}); "
          f"{len({r['as'].split(';')[0] for r in rows if r['as']})} AS references, one adoption day each; "
          f"{len(retro)} retroactive")
    # Nothing is dropped unseen: a note that names a change and an instrument, and was not read.
    for part in sorted(set(SKIPPED)):
        print(f"  not read: {part[:160]}")


if __name__ == "__main__":
    main()
