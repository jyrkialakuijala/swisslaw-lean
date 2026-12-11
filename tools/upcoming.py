#!/usr/bin/env python3
"""The law on a date ahead: what breaks when the versions Fedlex already lists enter into force.

  python3 -I tools/upcoming.py

tools/upcoming.json names the date, the later version of each act that changes by then,
the acts adopted but not yet in force, and the FINMA circulars repealed on that date. The
XML comes from `tools/fetch.py --upcoming`. Each check of the project is run on the law of
that date and compared with the law in force:

1. each changed or new act's citations of itself;
2. the citations between the acts, and the delegation norms named in ingresses and basis
   lines (tools/enrich.py);
3. the citations in FINMA's circulars that stay in force;
4. the provisions the hand-written modules formalize (their `allInForce` lists) and the
   quotations they make (tools/check_quotes.py);
5. FINMA's rule-making tasks and the ordinances and circulars that name them.

Writes SwissLaw/Gen/Upcoming/<Act>.lean (the structure of the later versions),
SwissLaw/Gen/Upcoming.lean (the citations into them, checked by the kernel),
sources/upcoming/ (their text, with a manifest), docs/data/upcoming.json and
results/upcoming.csv.
"""
import csv, hashlib, json, pathlib, re, sys
from collections import defaultdict
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import enrich as en  # noqa: E402
import totext as tt  # noqa: E402
import check_quotes as cq  # noqa: E402
import finma_tasks as ft  # noqa: E402
import compare as cmp  # noqa: E402

ROOT = g.ROOT
UPGEN = ROOT / "SwissLaw" / "Gen" / "Upcoming"
SRC = ROOT / "sources" / "upcoming"
IN_FORCE_LIST = re.compile(r"Gen\.(\w+)\.act\.allInForce\s*\[(.*?)\]\s*=\s*true", re.S)
UPCOMING_LIST = re.compile(r"Gen\.Upcoming\.(\w+)\.act\.allInForce\s*\[(.*?)\]\s*=\s*true", re.S)
PAIR = re.compile(r'\("([^"]*)",\s*"([^"]*)"\)')


def load():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    return acts, up


def world(acts, up):
    """The acts as they stand on the date: (acts, xml path of each, changed or new)."""
    later = dict(up["versions"])
    out, xml = [], {}
    for a in acts:
        if a["abbrev"] in later:
            a = {**a, "version": later[a["abbrev"]]}
            xml[a["abbrev"]] = g.CACHE / f"{a['abbrev']}@{a['version']}.xml"
        else:
            xml[a["abbrev"]] = g.CACHE / f"{a['abbrev']}.xml"
        out.append(a)
    for n in up["new"]:
        a = {k: v for k, v in n.items() if k != "fullTitle"}
        out.append(a)
        xml[a["abbrev"]] = g.CACHE / f"{a['abbrev']}@{a['version']}.xml"
    moved = set(later) | {n["abbrev"] for n in up["new"]}
    return out, xml, moved


def fault_map(cross, parsed):
    """(target act, site, text, article, path) → fault, for every cross-act citation."""
    out = {}
    for tgt, rs in cross.items():
        for site, text, target, sub, ai, si in rs:
            out[(tgt, site, text, target, sub)] = g.check(parsed[tgt], ai, si, target, sub) or ""
    return out


def main():
    acts, up = load()
    date = up["date"]
    acts27, xml27, moved = world(acts, up)
    for ab in moved:
        if not xml27[ab].exists():
            sys.exit(f"upcoming: {xml27[ab].name} missing (run tools/fetch.py --upcoming)")
    parsed = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts}
    roots = {a["abbrev"]: ET.parse(g.CACHE / f"{a['abbrev']}.xml").getroot() for a in acts}
    parsed27 = {ab: (g.parse_act(xml27[ab]) if ab in moved else parsed[ab]) for ab in xml27}
    roots27 = {ab: (ET.parse(xml27[ab]).getroot() if ab in moved else roots[ab]) for ab in xml27}
    by27 = {a["abbrev"]: a for a in acts27}
    index = json.loads((ROOT / ".cache" / "sr-index.json").read_text())
    index27 = index + [{"sr": n["sr"], "eli": n["eli"], "abbrev": n["abbrev"], "short": "",
                        "title": n["fullTitle"]} for n in up["new"]]
    rows = []   # kind, citing, site, text, act, article, path, now, then

    # 1. Each changed or new act's citations of itself. -----------------------------------
    internal, internal_new = {}, {}
    for ab in sorted(moved, key=list(xml27).index):
        refs, _, fl, da, ds = g.internal(ab, parsed27[ab])
        internal[ab] = (refs, fl, da, ds)
        before = {(s, t) for s, t, _ in g.internal(ab, parsed[ab])[2]} if ab in parsed else set()
        internal_new[ab] = {(s, t) for s, t, _ in fl if (s, t) not in before}
        for s, t, f in fl:
            if (s, t) not in before:
                rows.append(("internal", ab, s, t, ab, "", "", "", f))

    # 2. Citations between the acts. -------------------------------------------------------
    _, cross_now, _, _, deleg_now = en.cross_citations(acts, parsed, roots, en.Names(index))
    _, cross27, _, _, deleg27 = en.cross_citations(acts27, parsed27, roots27, en.Names(index27))
    f_now, f27 = fault_map(cross_now, parsed), fault_map(cross27, parsed27)
    cross_new = []
    for k, f in f27.items():
        tgt, site, text, target, sub = k
        if f and not f_now.get(k):
            cross_new.append(k + (f,))
            rows.append(("cross", site.split(":")[0], site, text, tgt, target, sub, f_now.get(k, "absent"), f))
    cross_fixed = [k + (f,) for k, f in f_now.items() if f and k in f27 and not f27[k]]

    # 3. FINMA's circulars that stay in force. ---------------------------------------------
    repealed = {c["id"]: c for c in up.get("repealedCirculars", [])}
    circ_rows = list(csv.DictReader(open(ROOT / "results" / "circular-refs.csv")))
    circ_into = defaultdict(list)
    circ_new = []
    for r in circ_rows:
        ab = r["act"]
        if ab not in up["versions"] or not r["article"] or r["fault"] in ("noAct", "paragraphOmitted") \
                or r["circular"] in repealed:
            continue
        ai, si, f = en.check_into(parsed27[ab], r["article"], r["path"])
        site = f"FINMA-RS {r['circular']}:{r['at']}"
        circ_into[ab].append((site, r["text"], r["article"], r["path"], ai, si))
        if f and not r["fault"]:
            circ_new.append({"circular": r["circular"], "at": r["at"], "text": r["text"], "act": ab,
                             "art": r["article"], "path": r["path"], "fault": f})
            rows.append(("circular", "FINMA-RS " + r["circular"], r["at"], r["text"], ab, r["article"], r["path"], "", f))
    circs = json.loads((ROOT / "docs" / "data" / "circulars.json").read_text())["circulars"]
    repealed_out = [{**repealed[c["id"]], "title": c["title"],
                     "faultsNow": len(c["faults"])} for c in circs if c["id"] in repealed]

    # 4. The hand-written modules. ---------------------------------------------------------
    ident = {g.lean_ident(a["abbrev"]): a["abbrev"] for a in acts}
    formalized = defaultdict(list)     # act → [(article, path, module)]
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        for m in IN_FORCE_LIST.finditer(p.read_text(encoding="utf-8")):
            ab = ident.get(m.group(1))
            if ab in up["versions"]:
                for art, path in PAIR.findall(m.group(2)):
                    formalized[ab].append((art, path, str(p.relative_to(ROOT))))
    # Formalizations of the later versions: `Gen.Upcoming.<Act>.act.allInForce [...]`.
    ahead = defaultdict(set)
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        for m in UPCOMING_LIST.finditer(p.read_text(encoding="utf-8")):
            ab = ident.get(m.group(1)) or next((n["abbrev"] for n in up["new"]
                                                if g.lean_ident(n["abbrev"]) == m.group(1)), None)
            for art, path in PAIR.findall(m.group(2)):
                ahead[ab].add((art, path))

    def wording(arts, art, path):
        a = next((x for x in arts if x.id == art), None)
        if a is None:
            return None
        return " ".join(w for q, w, _ in a.texts if not path or q == path or q.startswith(path + "/"))
    formal_changed = []
    for ab, items in formalized.items():
        for art, path, mod in dict.fromkeys(items):
            before, after = wording(parsed[ab], art, path), wording(parsed27[ab], art, path)
            if before != after:
                covered = any(x == art and (not y or not path or y == path or y.startswith(path + "/")
                                            or path.startswith(y + "/")) for x, y in ahead.get(ab, ()))
                formal_changed.append({"act": ab, "art": art, "path": path, "module": mod,
                                       "formalizedAhead": covered})
                rows.append(("formalizedChanged", mod, "", "", ab, art, path, "", "ahead" if covered else "notYet"))
    formal_gone = []
    for ab, items in formalized.items():
        for art, path, mod in dict.fromkeys(items):
            if en.check_into(parsed27[ab], art, path)[2]:
                formal_gone.append({"act": ab, "art": art, "path": path, "module": mod})
                rows.append(("formalized", mod, "", "", ab, art, path, "", "notInForce"))

    # Texts of the later versions, and the quotations they no longer contain.
    SRC.mkdir(parents=True, exist_ok=True)
    for old in SRC.glob("*.txt"):
        old.unlink()
    texts27, manifest = {}, []
    for ab in sorted(moved, key=list(xml27).index):
        a = by27[ab]
        text = tt.render_text(a, xml27[ab])
        name = f"SR-{a['sr']}-{ab}-de-{a['version'].replace('-', '')}.txt"
        (SRC / name).write_text(text, encoding="utf-8")
        texts27[ab] = cq.norm(text)
        manifest.append({"abbrev": ab, "sr": a["sr"], "eli": f"https://fedlex.data.admin.ch/eli/cc/{a['eli']}",
                         "version": a["version"], "language": "de", "file": name,
                         "sha256": hashlib.sha256((SRC / name).read_bytes()).hexdigest(),
                         "xmlSha256": hashlib.sha256(xml27[ab].read_bytes()).hexdigest()})
    (SRC / "manifest.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
    src_now = cq.sources()
    act_re = re.compile(r"\b(" + "|".join(map(re.escape, sorted(src_now, key=len, reverse=True))) + r")\b")
    quotes_changed = []
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        text = p.read_text(encoding="utf-8")
        default = next((part for part in reversed(p.parts) if part in src_now), None)
        for start, raw in cq.quotes(text):
            q = cq.norm(raw.replace("\n--", " ").replace("‹", "«").replace("›", "»"))
            q = re.sub(r"\s*\n\s*", " ", q)
            if len(q.split()) <= 2 or not re.search(r"[a-zäöü]", q):
                continue
            named = act_re.findall(text[max(0, start - 400):start])
            cands = ([named[-1]] if named else []) + ([default] if default else []) + list(src_now)
            home = next((c for c in dict.fromkeys(cands) if cq.found_in(q, src_now[c])), None)
            if home in texts27 and not cq.found_in(q, texts27[home]):
                line = text[:start].count("\n") + 1
                quotes_changed.append({"act": home, "module": str(p.relative_to(ROOT)), "line": line,
                                       "quote": q if len(q) < 300 else q[:297] + "…"})
                rows.append(("quotation", str(p.relative_to(ROOT)), str(line), q[:200], home, "", "", "", "changed"))

    # The French and Italian texts of the later versions, compared as tools/compare.py does.
    lang_rows, lang_sum = cmp.compare_languages([by27[ab] for ab in sorted(moved, key=list(xml27).index)],
                                                {ab: by27[ab]["version"] for ab in moved})
    for r in lang_rows:
        rows.append(("language", r[0], r[1], r[4], r[0], r[2], r[3], "", "differs"))

    # 5. FINMA's tasks. ----------------------------------------------------------------------
    def dl(rows_):
        return [dict(zip(["ordinance", "where", "sr", "act", "art", "path", "fault"], x)) for x in rows_]
    nonf = lambda P, A: {a["abbrev"]: P[a["abbrev"]] for a in A if not a["abbrev"].endswith("-FINMA")}
    _, cl_now, _ = ft.tasks(acts, nonf(parsed, acts), dl(deleg_now), ft.circular_bases())
    _, cl27, _ = ft.tasks(acts27, nonf(parsed27, acts27), dl(deleg27), ft.circular_bases(skip=set(repealed)))

    def tally(cl):
        return {"clauses": len(cl), "namedByOrdinance": sum(bool(c["by"]) for c in cl),
                "circularOnly": sum(bool(c["circulars"]) and not c["by"] for c in cl),
                "wholeActOnly": sum(bool(c["wholeAct"]) and not c["by"] and not c["circulars"] for c in cl),
                "neither": sum(not c["by"] and not c["circulars"] and not c["wholeAct"] for c in cl)}
    key = lambda c: (c["act"], c["site"])
    now_by = {key(c): c for c in cl_now}
    task_moves = []
    for c in cl27:
        o = now_by.get(key(c))
        st = lambda x: "absent" if x is None else ("ordinance" if x["by"] else "circular" if x["circulars"]
                                                   else "wholeAct" if x["wholeAct"] else "neither")
        if st(o) != st(c):
            task_moves.append({"act": c["act"], "site": c["site"], "now": st(o), "then": st(c),
                               "by": sorted({b["ordinance"] for b in c["by"]} | set(c["wholeAct"])), "sentence": c["sentence"]})
    new_bases = [d for d in dl(deleg27) if d["ordinance"] in {n["abbrev"] for n in up["new"]}]

    # Lean. ----------------------------------------------------------------------------------
    UPGEN.mkdir(parents=True, exist_ok=True)
    for old in UPGEN.glob("*.lean"):
        old.unlink()
    mods = []
    for ab in sorted(moved, key=list(xml27).index):
        refs, fl, da, ds = internal[ab]
        mod = g.lean_ident(ab)
        (UPGEN / f"{mod}.lean").write_text(g.lean_act(by27[ab], parsed27[ab], refs, fl, da, ds,
                                                      ns="SwissLaw.Gen.Upcoming"))
        mods.append(mod)
    L = ["-- Generated by tools/upcoming.py. Do not edit by hand.", "import SwissLaw.Gen"]
    L += [f"import SwissLaw.Gen.Upcoming.{m}" for m in mods]
    L += ["", "set_option maxRecDepth 100000", "set_option maxHeartbeats 0", "",
          f"/-! The law on {date}: the acts that change or enter into force by then",
          "(`SwissLaw.Gen.Upcoming.<Act>`), and the citations into them, or from them, as they",
          "will read. Inside this namespace `ERV.act` is the ERV of that date; an act that does",
          "not change is the one in force (`SwissLaw.Gen.<Act>`). -/", "",
          "namespace SwissLaw.Gen.Upcoming", "open SwissLaw.Fedlex", ""]
    n_cross = n_circ = 0
    for a in acts27:
        tgt = a["abbrev"]
        rs = [r for r in dict.fromkeys(cross27.get(tgt, []))
              if tgt in moved or r[0].split(":")[0] in moved]
        mod = g.lean_ident(tgt)
        for name, items, what in ((f"into{mod}", rs, "in the acts"),
                                  (f"circularsInto{mod}", list(dict.fromkeys(circ_into.get(tgt, []))),
                                   "in the FINMA circulars that stay in force")):
            if not items:
                continue
            L.append(f"/-- Citations of the {tgt} of {date} {what}"
                     + (" (only those from an act that changes)" if what == "in the acts" and tgt not in moved else "")
                     + ". -/")
            L.append(f"def {name} : List Ref := [")
            for k, (site, text, target, sub, ai, si) in enumerate(items):
                sis = "none" if si is None else f"some {si}"
                L.append(f"  {{ site := {g.lstr(site)}, text := {g.lstr(text)}, art := {g.lstr(target)}, "
                         f"path := {g.lstr(sub)}, artIdx := {ai}, subIdx := {sis} }}"
                         + ("," if k < len(items) - 1 else ""))
            L.append("]")
            fl = [(s, t, f) for s, t, target, sub, ai, si in items
                  if (f := g.check(parsed27[tgt], ai, si, target, sub))]
            if what == "in the acts":
                n_cross += len(fl)
            else:
                n_circ += len(fl)
            L.append("")
            L.append("/-- The ones that will not resolve: exactly these. -/")
            L.append(f"theorem {name}_faults : faults {mod}.act {name} = "
                     f"[{', '.join(f'({g.lstr(s)}, {g.lstr(t)}, .{f})' for s, t, f in fl)}] := by decide +kernel")
            L.append("")
    for ab, items in formalized.items():
        mod = g.lean_ident(ab)
        pairs = list(dict.fromkeys((x, y) for x, y, _ in items))
        gone = [(x["art"], x["path"]) for x in formal_gone if x["act"] == ab]
        gone = list(dict.fromkeys(gone))
        L.append(f"/-- The provisions of the {ab} the hand-written modules formalize. -/")
        L.append(f"def formalized{mod} : List (String × String) := [" +
                 ", ".join(f"({g.lstr(x)}, {g.lstr(y)})" for x, y in pairs) + "]")
        L.append("")
        L.append(f"/-- Those that are not in force in the {ab} of {date}: exactly these. -/")
        L.append(f"theorem formalized{mod}_gone : formalized{mod}.filter (fun c => !{mod}.act.inForce c.1 c.2) = [" +
                 ", ".join(f"({g.lstr(x)}, {g.lstr(y)})" for x, y in gone) + "] := by decide +kernel")
        L.append("")
    L.append("end SwissLaw.Gen.Upcoming")
    (ROOT / "SwissLaw" / "Gen" / "Upcoming.lean").write_text("\n".join(L) + "\n")

    # Data. ------------------------------------------------------------------------------------
    out = {
        "date": date,
        "note": "The law on this date as Fedlex already lists it, checked like the law in force.",
        "changes": [{"act": ab, "sr": by27[ab]["sr"], "now": next((a["version"] for a in acts if a["abbrev"] == ab), ""),
                     "then": by27[ab]["version"], "new": ab not in parsed,
                     "articles": len(parsed27[ab]),
                     "internalFaults": [{"site": s, "text": t, "fault": f, "new": (s, t) in internal_new[ab]}
                                        for s, t, f in internal[ab][1]]}
                    for ab in sorted(moved, key=list(xml27).index)],
        "crossNew": [dict(zip(["act", "site", "text", "art", "path", "fault"], k)) for k in cross_new],
        "crossFixed": [dict(zip(["act", "site", "text", "art", "path", "fault"], k)) for k in cross_fixed],
        "circularsRepealed": repealed_out,
        "circularsNew": circ_new,
        "formalizedGone": formal_gone,
        "formalizedChanged": formal_changed,
        "formalizedAhead": {ab: sorted(v) for ab, v in ahead.items()},
        "quotesChanged": quotes_changed,
        "tasks": {"now": tally(cl_now), "then": tally(cl27), "moves": task_moves},
        "newActBases": new_bases,
        "languages": {"summary": lang_sum, "differences": [dict(zip(["act", "lang", "art", "path", "what"], r))
                                                           for r in lang_rows]},
    }
    (ROOT / "docs" / "data" / "upcoming.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    with open(ROOT / "results" / "upcoming.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["kind", "citing", "site", "text", "act", "article", "path", "now", "then"])
        w.writerows(rows)
    print(f"upcoming {date}: {len(moved)} acts change or enter into force; "
          f"{sum(len(v[1]) for v in internal.values())} internal faults in them; "
          f"{len(cross_new)} cross-act citations newly fail ({n_cross} fail in all), {len(cross_fixed)} resolve again; "
          f"{len(circ_new)} circular citations newly fail; {len(formal_gone)} formalized provisions repealed, "
          f"{len(formal_changed)} reworded ({sum(x['formalizedAhead'] for x in formal_changed)} formalized ahead), "
          f"{len(quotes_changed)} quotations change; tasks {tally(cl_now)} → {tally(cl27)}")


if __name__ == "__main__":
    main()
