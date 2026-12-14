#!/usr/bin/env python3
"""The law on dates ahead: what breaks when the versions Fedlex already lists enter into force.

  python3 -I tools/upcoming.py

tools/upcoming.json lists steps, each a date with the later version of each act that
changes on it, the acts adopted that enter into force on it, and the FINMA circulars
repealed on it. The steps are cumulative: the law of a step is the law of the step before
with that step's changes. The XML comes from `tools/fetch.py --upcoming`; a version
Fedlex lists without text yet is built by tools/consolidate.py (`built`). Each check of
the project is run on the law of each step and compared with the law of the step before
(for the first, the law in force):

1. each changed or new act's citations of itself;
2. the citations between the acts, and the delegation norms named in ingresses and basis
   lines (tools/enrich.py);
3. the citations in FINMA's circulars that stay in force;
4. the provisions the hand-written modules formalize (their `allInForce` lists) and the
   quotations they make (tools/check_quotes.py);
5. FINMA's rule-making tasks and the ordinances and circulars that name them.

For each step, writes SwissLaw/Gen/<ns>/<Act>.lean (the structure of the later versions)
and SwissLaw/Gen/<ns>.lean (the citations into them, checked by the kernel), where <ns>
is `Upcoming<year>` (tools/steps.py); and docs/data/upcoming-<year>.json (with the list of
the steps in docs/data/upcoming.json) and results/upcoming-<year>.csv. The texts of all
steps go to sources/upcoming/, with one manifest.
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
import steps  # noqa: E402

ROOT = g.ROOT
GEN = ROOT / "SwissLaw" / "Gen"
SRC = ROOT / "sources" / "upcoming"
# `Gen.ERV.act.allInForce [...]`, `Gen.Upcoming2027.ERV.act…`, `Gen.Upcoming2029.ERV.act…`
LIST = re.compile(r"Gen\.(?:(Upcoming\d*)\.)?(\w+)\.act\.allInForce\s*\[([^\]]*)\]\s*=\s*true", re.S)
# The pattern of tools/findings.py for a transitional deadline.
DEADLINE = re.compile(r"(?:bis (?:zum|spätestens)?|spätestens (?:am|bis)?|innert[^.;]{0,40}?bis)\s*" + en.DATE.pattern)
PAIR = re.compile(r'\("([^"]*)",\s*"([^"]*)"\)')


def load():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    return acts, up


def step_ns(k, step):
    return steps.namespace(step)


def step_suffix(k, step):
    return steps.suffix(step)


class World:
    """The acts as they stand on a date: each with its version, XML, parsed structure, the
    namespace of the step that last changed it (None: the version in force) and the SR index."""

    def __init__(self, acts, xml, owner, index, repealed, date=None):
        self.acts, self.xml, self.owner, self.index, self.repealed, self.date = acts, xml, owner, index, repealed, date
        self._parsed, self._roots = {}, {}

    @property
    def by(self):
        return {a["abbrev"]: a for a in self.acts}

    def parsed(self, ab):
        if ab not in self._parsed:
            self._parsed[ab] = g.parse_act(self.xml[ab])
        return self._parsed[ab]

    def all_parsed(self):
        return {a["abbrev"]: self.parsed(a["abbrev"]) for a in self.acts}

    def roots(self):
        for a in self.acts:
            if a["abbrev"] not in self._roots:
                self._roots[a["abbrev"]] = ET.parse(self.xml[a["abbrev"]]).getroot()
        return self._roots

    def qual(self, ab):
        """The Lean name of the act's structure in this world."""
        m = g.lean_ident(ab)
        return f"SwissLaw.Gen.{self.owner[ab]}.{m}" if self.owner.get(ab) else f"SwissLaw.Gen.{m}"


def worlds(acts=None, up=None):
    """[(step, ns, world before, world after, acts changed or new)] for each step, in order."""
    if acts is None:
        acts, up = load()
    index = json.loads((ROOT / ".cache" / "sr-index.json").read_text())
    cur = World(list(acts), {a["abbrev"]: g.CACHE / f"{a['abbrev']}.xml" for a in acts},
                {a["abbrev"]: None for a in acts}, index, set())
    out = []
    for k, step in enumerate(up["steps"]):
        ns = step_ns(k, step)
        later = dict(step["versions"])
        new_acts, xml, owner = [], dict(cur.xml), dict(cur.owner)
        for a in cur.acts:
            if a["abbrev"] in later:
                a = {**a, "version": later[a["abbrev"]]}
                xml[a["abbrev"]] = g.CACHE / f"{a['abbrev']}@{a['version']}.xml"
                owner[a["abbrev"]] = ns
            new_acts.append(a)
        for n in step["new"]:
            a = {kk: v for kk, v in n.items() if kk != "fullTitle"}
            new_acts.append(a)
            xml[a["abbrev"]] = g.CACHE / f"{a['abbrev']}@{a['version']}.xml"
            owner[a["abbrev"]] = ns
        idx = cur.index + [{"sr": n["sr"], "eli": n["eli"], "abbrev": n["abbrev"], "short": "",
                            "title": n["fullTitle"]} for n in step["new"]]
        rep = cur.repealed | {c["id"] for c in step.get("repealedCirculars", [])}
        nxt = World(new_acts, xml, owner, idx, rep, step["date"])
        for ab in cur._parsed:      # an unchanged act keeps its parse
            if ab not in later:
                nxt._parsed[ab] = cur._parsed[ab]
        moved = set(later) | {n["abbrev"] for n in step["new"]}
        out.append((step, ns, cur, nxt, moved))
        cur = nxt
    return out


def fault_map(cross, parsed):
    """(target act, site, text, article, path) → fault, for every cross-act citation."""
    out = {}
    for tgt, rs in cross.items():
        for site, text, target, sub, ai, si in rs:
            out[(tgt, site, text, target, sub)] = g.check(parsed[tgt], ai, si, target, sub) or ""
    return out


def wording(arts, art, path):
    a = next((x for x in arts if x.id == art), None)
    if a is None:
        return None
    return " ".join(w for q, w, _ in a.texts if not path or q == path or q.startswith(path + "/"))


def lean_lines_header(ns, date, imports):
    return (["-- Generated by tools/upcoming.py. Do not edit by hand.", "import SwissLaw.Gen"]
            + [f"import {m}" for m in imports]
            + ["", "set_option maxRecDepth 100000", "set_option maxHeartbeats 0", "",
               f"/-! The law on {date}: the acts that change or enter into force on that date",
               f"(`SwissLaw.Gen.{ns}.<Act>`), and the citations into them, or from them, as they",
               "will read. Each act is named in full: the version of this date, of an earlier step",
               "(`SwissLaw.Gen.Upcoming…`), or the one in force (`SwissLaw.Gen.<Act>`). -/", "",
               f"namespace SwissLaw.Gen.{ns}", "open SwissLaw.Fedlex", ""])


def run_step(k, step, ns, base, then, moved, all_steps, src_texts, manifest, built_info):
    date = step["date"]
    label = "the law in force" if base.date is None else f"the law of {base.date}"
    order = list(then.xml)
    moved_sorted = sorted(moved, key=order.index)
    parsed, parsed27 = base.all_parsed(), then.all_parsed()
    roots, roots27 = base.roots(), then.roots()
    by27 = then.by
    rows = []   # kind, citing, site, text, act, article, path, before, then

    # 1. Each changed or new act's citations of itself. -----------------------------------
    internal, internal_new = {}, {}
    for ab in moved_sorted:
        refs, _, fl, da, ds = g.internal(ab, parsed27[ab])
        internal[ab] = (refs, fl, da, ds)
        before = {(s, t) for s, t, _ in g.internal(ab, parsed[ab])[2]} if ab in parsed else set()
        internal_new[ab] = {(s, t) for s, t, _ in fl if (s, t) not in before}
        for s, t, f in fl:
            if (s, t) not in before:
                rows.append(("internal", ab, s, t, ab, "", "", "", f))

    # 2. Citations between the acts. -------------------------------------------------------
    _, cross_now, _, _, deleg_now = en.cross_citations(base.acts, parsed, roots, en.Names(base.index))
    _, cross27, _, _, deleg27 = en.cross_citations(then.acts, parsed27, roots27, en.Names(then.index))
    f_now, f27 = fault_map(cross_now, parsed), fault_map(cross27, parsed27)
    cross_new = []
    for key, f in f27.items():
        tgt, site, text, target, sub = key
        if f and not f_now.get(key):
            cross_new.append(key + (f,))
            rows.append(("cross", site.split(":")[0], site, text, tgt, target, sub, f_now.get(key, "absent"), f))
    cross_fixed = [key + (f,) for key, f in f_now.items() if f and key in f27 and not f27[key]]
    # Faults that go because the citation itself changes or goes: the citing provision now
    # cites something else (an amendment correcting it) or is repealed.
    cross_gone = [key + (f,) for key, f in f_now.items() if f and key not in f27]

    # 3. FINMA's circulars that stay in force. ---------------------------------------------
    repealed = {c["id"]: c for c in step.get("repealedCirculars", [])}
    circ_rows = list(csv.DictReader(open(ROOT / "results" / "circular-refs.csv")))
    circ_into = defaultdict(list)
    circ_new = []
    for r in circ_rows:
        ab = r["act"]
        if ab not in moved or ab not in parsed27 or not r["article"] \
                or r["fault"] in ("noAct", "paragraphOmitted") or r["circular"] in then.repealed:
            continue
        before = en.check_into(parsed[ab], r["article"], r["path"])[2] if ab in parsed else "absent"
        ai, si, f = en.check_into(parsed27[ab], r["article"], r["path"])
        site = f"FINMA-RS {r['circular']}:{r['at']}"
        circ_into[ab].append((site, r["text"], r["article"], r["path"], ai, si))
        if f and not before:
            circ_new.append({"circular": r["circular"], "at": r["at"], "text": r["text"], "act": ab,
                             "art": r["article"], "path": r["path"], "fault": f})
            rows.append(("circular", "FINMA-RS " + r["circular"], r["at"], r["text"], ab, r["article"], r["path"], "", f))
    circs = json.loads((ROOT / "docs" / "data" / "circulars.json").read_text())["circulars"]
    repealed_out = [{**repealed[c["id"]], "title": c["title"],
                     "faultsNow": len(c["faults"])} for c in circs if c["id"] in repealed]

    # 4. The hand-written modules. ---------------------------------------------------------
    ident = {g.lean_ident(a["abbrev"]): a["abbrev"] for a in then.acts}
    earlier_ns = {None} | {step_ns(j, s) for j, s in enumerate(all_steps[:k])}
    formalized = defaultdict(list)     # act → [(article, path, module)]: the wording before
    ahead = defaultdict(set)           # act → {(article, path)}: formalized for this date
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        for m in LIST.finditer(p.read_text(encoding="utf-8")):
            ab = ident.get(m.group(2))
            if ab is None:
                continue
            pairs = PAIR.findall(m.group(3))
            if m.group(1) == ns:
                ahead[ab].update(pairs)
            elif m.group(1) in earlier_ns and ab in moved and ab in parsed:
                formalized[ab] += [(x, y, str(p.relative_to(ROOT))) for x, y in pairs]
    formal_changed = []
    for ab, items in formalized.items():
        for art, path, mod in dict.fromkeys(items):
            if en.check_into(parsed[ab], art, path)[2]:
                continue          # formalized for another date: not in force before this step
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
            if not en.check_into(parsed[ab], art, path)[2] and en.check_into(parsed27[ab], art, path)[2]:
                formal_gone.append({"act": ab, "art": art, "path": path, "module": mod})
                rows.append(("formalized", mod, "", "", ab, art, path, "", "notInForce"))

    # Texts of the later versions, and the quotations they no longer contain.
    texts27 = {}
    for ab in moved_sorted:
        a = by27[ab]
        text = tt.render_text(a, then.xml[ab])
        if then.xml[ab].name in built_info:
            # Not a text Fedlex publishes: say so in the file itself, not only in the manifest.
            b = built_info[then.xml[ab].name]
            text = text.replace("rendered from the Fedlex Akoma Ntoso XML",
                                "built by tools/consolidate.py from "
                                + " and ".join(x.get("as") and f"AS {x['as']}" or x["file"] for x in b["from"])
                                + "; Fedlex has not published this version", 1)
        name = f"SR-{a['sr']}-{ab}-de-{a['version'].replace('-', '')}.txt"
        (SRC / name).write_text(text, encoding="utf-8")
        texts27[ab] = cq.norm(text)
        e = {"abbrev": ab, "sr": a["sr"], "eli": f"https://fedlex.data.admin.ch/eli/cc/{a['eli']}",
             "version": a["version"], "language": "de", "file": name,
             "sha256": hashlib.sha256((SRC / name).read_bytes()).hexdigest(),
             "xmlSha256": hashlib.sha256(then.xml[ab].read_bytes()).hexdigest()}
        if then.xml[ab].name in built_info:
            e["builtFrom"] = built_info[then.xml[ab].name]["from"]
        manifest.append(e)
    # The texts of the law before this step, by act.
    src_base = {ab: src_texts[f"{ab}@{base.by[ab]['version']}" if base.owner.get(ab) else ab]
                for ab in base.by if (f"{ab}@{base.by[ab]['version']}" if base.owner.get(ab) else ab) in src_texts}
    act_re = re.compile(r"\b(" + "|".join(map(re.escape, sorted(src_base, key=len, reverse=True))) + r")\b")
    quotes_changed = []
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        text = p.read_text(encoding="utf-8")
        default = next((part for part in reversed(p.parts) if part in src_base), None)
        for start, raw in cq.quotes(text):
            q = cq.norm(raw.replace("\n--", " ").replace("‹", "«").replace("›", "»"))
            q = re.sub(r"\s*\n\s*", " ", q)
            if len(q.split()) <= 2 or not re.search(r"[a-zäöü]", q):
                continue
            named = act_re.findall(text[max(0, start - 400):start])
            cands = ([named[-1]] if named else []) + ([default] if default else []) + list(src_base)
            home = next((c for c in dict.fromkeys(cands) if cq.found_in(q, src_base[c])), None)
            if home in texts27 and not cq.found_in(q, texts27[home]):
                line = text[:start].count("\n") + 1
                quotes_changed.append({"act": home, "module": str(p.relative_to(ROOT)), "line": line,
                                       "quote": q if len(q) < 300 else q[:297] + "…"})
                rows.append(("quotation", str(p.relative_to(ROOT)), str(line), q[:200], home, "", "", "", "changed"))
    for ab in moved_sorted:
        src_texts[f"{ab}@{by27[ab]['version']}"] = texts27[ab]

    # The French and Italian texts of the later versions, compared as tools/compare.py does.
    lang_rows, lang_sum = cmp.compare_languages([by27[ab] for ab in moved_sorted],
                                                {ab: by27[ab]["version"] for ab in moved})
    for r in lang_rows:
        rows.append(("language", r[0], r[1], r[4], r[0], r[2], r[3], "", "differs"))

    # 5. FINMA's tasks. ----------------------------------------------------------------------
    def dl(rows_):
        return [dict(zip(["ordinance", "where", "sr", "act", "art", "path", "fault"], x)) for x in rows_]
    nonf = lambda P, A: {a["abbrev"]: P[a["abbrev"]] for a in A if not a["abbrev"].endswith("-FINMA")}
    _, cl_now, _ = ft.tasks(base.acts, nonf(parsed, base.acts), dl(deleg_now), ft.circular_bases(skip=base.repealed))
    _, cl27, _ = ft.tasks(then.acts, nonf(parsed27, then.acts), dl(deleg27), ft.circular_bases(skip=then.repealed))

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
    gone_tasks = [{"act": c["act"], "site": c["site"], "now": "ordinance" if c["by"] else "circular" if c["circulars"]
                   else "wholeAct" if c["wholeAct"] else "neither", "then": "absent", "by": [], "sentence": c["sentence"]}
                  for c in cl_now if key(c) not in {key(x) for x in cl27}]
    task_moves += gone_tasks
    new_bases = [d for d in dl(deleg27) if d["ordinance"] in {n["abbrev"] for n in step["new"]}]

    # Lean. ----------------------------------------------------------------------------------
    gen_dir = GEN / ns
    gen_dir.mkdir(parents=True, exist_ok=True)
    for old in gen_dir.glob("*.lean"):
        old.unlink()
    mods = []
    for ab in moved_sorted:
        refs, fl, da, ds = internal[ab]
        mod = g.lean_ident(ab)
        src = g.lean_act(by27[ab], parsed27[ab], refs, fl, da, ds, ns=f"SwissLaw.Gen.{ns}",
                         annexes=g.parse_annexes(then.xml[ab]))
        if then.xml[ab].name in built_info:
            b = built_info[then.xml[ab].name]
            src = src.replace("from the Fedlex Akoma Ntoso XML.",
                              "from XML built by tools/consolidate.py (Fedlex has not published this version yet).", 1)
            src = src.replace(f"consolidated version of {by27[ab]['version']}. -/",
                              f"consolidated version of {by27[ab]['version']}, built from "
                              + ", ".join(s.get("as") and f"AS {s['as']}" or s["file"] for s in b["from"])
                              + ": Fedlex lists the version but has not published its text. -/", 1)
        (gen_dir / f"{mod}.lean").write_text(src)
        mods.append(mod)
    imports = [f"SwissLaw.Gen.{step_ns(j, s)}" for j, s in enumerate(all_steps[:k])] + \
              [f"SwissLaw.Gen.{ns}.{m}" for m in mods]
    L = lean_lines_header(ns, date, imports)
    n_cross = n_circ = 0
    for a in then.acts:
        tgt = a["abbrev"]
        rs = [r for r in dict.fromkeys(cross27.get(tgt, []))
              if tgt in moved or r[0].split(":")[0] in moved]
        mod = g.lean_ident(tgt)
        q = then.qual(tgt)
        for name, items, what in ((f"into{mod}", rs, "in the acts"),
                                  (f"circularsInto{mod}", list(dict.fromkeys(circ_into.get(tgt, []))),
                                   "in the FINMA circulars that stay in force")):
            if not items:
                continue
            L.append(f"/-- Citations of the {tgt} of {date} {what}"
                     + (" (only those from an act that changes)" if what == "in the acts" and tgt not in moved else "")
                     + ". -/")
            L.append(f"def {name} : List Ref := [")
            for j, (site, text, target, sub, ai, si) in enumerate(items):
                sis = "none" if si is None else f"some {si}"
                L.append(f"  {{ site := {g.lstr(site)}, text := {g.lstr(text)}, art := {g.lstr(target)}, "
                         f"path := {g.lstr(sub)}, artIdx := {ai}, subIdx := {sis} }}"
                         + ("," if j < len(items) - 1 else ""))
            L.append("]")
            fl = [(s, t, f) for s, t, target, sub, ai, si in items
                  if (f := g.check(parsed27[tgt], ai, si, target, sub))]
            if what == "in the acts":
                n_cross += len(fl)
            else:
                n_circ += len(fl)
            L.append("")
            L.append("/-- The ones that will not resolve: exactly these. -/")
            L.append(f"theorem {name}_faults : faults {q}.act {name} = "
                     f"[{', '.join(f'({g.lstr(s)}, {g.lstr(t)}, .{f})' for s, t, f in fl)}] := by decide +kernel")
            L.append("")
    for ab, items in formalized.items():
        mod = g.lean_ident(ab)
        pairs = [(x, y) for x, y in dict.fromkeys((x, y) for x, y, _ in items)
                 if not en.check_into(parsed[ab], x, y)[2]]
        gone = list(dict.fromkeys((x["art"], x["path"]) for x in formal_gone if x["act"] == ab))
        L.append(f"/-- The provisions of the {ab} the hand-written modules formalize, in force before {date}. -/")
        L.append(f"def formalized{mod} : List (String × String) := [" +
                 ", ".join(f"({g.lstr(x)}, {g.lstr(y)})" for x, y in pairs) + "]")
        L.append("")
        L.append(f"/-- Those that are not in force in the {ab} of {date}: exactly these. -/")
        L.append(f"theorem formalized{mod}_gone : formalized{mod}.filter (fun c => !{then.qual(ab)}.act.inForce c.1 c.2) = [" +
                 ", ".join(f"({g.lstr(x)}, {g.lstr(y)})" for x, y in gone) + "] := by decide +kernel")
        L.append("")
    L.append(f"end SwissLaw.Gen.{ns}")
    (GEN / f"{ns}.lean").write_text("\n".join(L) + "\n")

    # Data. ------------------------------------------------------------------------------------
    cited = cmp.cited_by_models()
    # Deadlines that have passed by the step's date (ROADMAP 135): «bis zum 31. Dezember 2019» in a
    # changed act. `new` marks one the amendment wrote; the others are carried over unchanged.
    deadlines = []
    for ab in moved_sorted:
        before = {(x.id, p): w for x in parsed.get(ab, []) for p, w, _ in x.texts}
        for x in parsed27[ab]:
            if x.status != "inForce":
                continue
            for p, w, _ in x.texts:
                for m in DEADLINE.finditer(w):
                    d = en.iso(re.search(en.DATE, m.group(0)))
                    if d < date:
                        deadlines.append({"act": ab, "site": x.id + ("/" + p if p else ""), "date": d,
                                          "text": g.norm_space(m.group(0)),
                                          "new": m.group(0) not in before.get((x.id, p), "")})
    out = {
        "date": date,
        "steps": [s["date"] for s in all_steps],
        "baseline": base.date or "",
        "note": f"The law on this date as Fedlex already lists it, checked like the law in force and compared with {label}.",
        "changes": [{"act": ab, "sr": by27[ab]["sr"], "now": base.by[ab]["version"] if ab in base.by else "",
                     "then": by27[ab]["version"], "new": ab not in parsed,
                     "articles": len(parsed27[ab]),
                     "built": (built_explained(ab, step["built"][ab], built_info[then.xml[ab].name])
                               if ab in step.get("built", {}) else None),
                     "internalFaults": [{"site": s, "text": t, "fault": f, "new": (s, t) in internal_new[ab]}
                                        for s, t, f in internal[ab][1]]}
                    for ab in moved_sorted],
        "crossNew": [dict(zip(["act", "site", "text", "art", "path", "fault"], x)) for x in cross_new],
        "crossFixed": [dict(zip(["act", "site", "text", "art", "path", "fault"], x)) for x in cross_fixed],
        "crossGone": [dict(zip(["act", "site", "text", "art", "path", "fault"], x)) for x in cross_gone],
        "circularsRepealed": repealed_out,
        "circularsNew": circ_new,
        "formalizedGone": formal_gone,
        "formalizedChanged": formal_changed,
        "provisions": {ab: cmp.article_changes({x.id: x for x in parsed.get(ab, [])},
                                               {x.id: x for x in parsed27[ab]}, ab, cited, 4000, True)
                       for ab in moved_sorted if ab in parsed},      # a new act is new as a whole
        "formalizedAhead": {ab: sorted(v) for ab, v in ahead.items()},
        "quotesChanged": quotes_changed,
        "tasks": {"now": tally(cl_now), "then": tally(cl27), "moves": task_moves},
        "newActBases": new_bases,
        "deadlinesPassed": deadlines,
        "languages": {"summary": lang_sum, "differences": [dict(zip(["act", "lang", "art", "path", "what"], r))
                                                           for r in lang_rows]},
    }
    sfx = step_suffix(k, step)
    (ROOT / "docs" / "data" / f"upcoming{sfx}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    with open(ROOT / "results" / f"upcoming{sfx}.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["kind", "citing", "site", "text", "act", "article", "path", "before", "then"])
        w.writerows(rows)
    print(f"upcoming {date} (against {label}): {len(moved)} acts change or enter into force; "
          f"{sum(len(v[1]) for v in internal.values())} internal faults in them; "
          f"{len(cross_new)} cross-act citations newly fail ({n_cross} fail in all), {len(cross_fixed)} resolve again, {len(cross_gone)} go with the citation; "
          f"{len(circ_new)} circular citations newly fail; {len(formal_gone)} formalized provisions repealed, "
          f"{len(formal_changed)} reworded ({sum(x['formalizedAhead'] for x in formal_changed)} formalized ahead), "
          f"{len(quotes_changed)} quotations change; tasks {tally(cl_now)} → {tally(cl27)}; "
          f"{len(deadlines)} deadlines passed by then in the changed acts, "
          f"{sum(x['new'] for x in deadlines)} of them written by the amendments")


def eli_article(eid):
    """«art_41_a» → «41a»."""
    m = re.fullmatch(r"art_(\d+)(?:_([a-z]+))?", eid)
    return m.group(1) + (m.group(2) or "") if m else None


def built_explained(ab, spec, info):
    """How tools/consolidate.py built a version Fedlex has not published: from which
    version, by which act (with its Fedlex address), changing which articles, and how the
    builder fared on the amendments whose result Fedlex has published."""
    amending = [a["as"] for a in spec.get("amendments", [])] + ([spec["lapse"]["as"]] if "lapse" in spec else [])
    tests = {}
    rec = ROOT / "results" / "builder-tests.json"
    if rec.exists():
        for r in json.loads(rec.read_text()).values():
            d = r.get("DEU", {})
            tests["provisions"] = tests.get("provisions", 0) + d.get("provisions", 0)
            tests["agree"] = tests.get("agree", 0) + d.get("agree", 0)
    arts = sorted({a for a in map(eli_article, (c.split("/")[0] for c in info.get("changed", []))) if a},
                  key=lambda x: (int(re.match(r"\d+", x).group()), x))
    if "lapse" in spec:
        how = ("the version in force without the provisions whose validity ends"
               + "".join(f", with Art. {eli_article(k)} as in the version of {v}" for k, v in spec["lapse"].get("restore", {}).items()))
        method = "lapse"
    else:
        how = (f"the version of {spec['base'] or 'today'} with the amendment instructions of "
               + ", ".join(f"AS {a}" for a in amending) + " that take effect on this date")
        method = "amended"
    return {"why": spec.get("why", ""), "method": method, "how": how,
            "from": [s.get("as") and f"AS {s['as']}" or s["file"] for s in info["from"]],
            "amending": [{"as": a, "url": f"https://www.fedlex.admin.ch/eli/oc/{a}/de"} for a in amending],
            "articles": arts, "builderTests": tests}


def main():
    acts, up = load()
    steps.check(up["steps"])
    ws = worlds(acts, up)
    for step, ns, base, then, moved in ws:
        for ab in moved:
            if not then.xml[ab].exists():
                sys.exit(f"upcoming: {then.xml[ab].name} missing (run tools/fetch.py --upcoming)")
    built_path = g.CACHE / "built.json"
    built_info = json.loads(built_path.read_text()) if built_path.exists() else {}
    src_texts = {k: v for k, v in cq.sources().items() if "@" not in k}
    SRC.mkdir(parents=True, exist_ok=True)
    for old in SRC.glob("*.txt"):
        old.unlink()
    manifest = []
    for k, (step, ns, base, then, moved) in enumerate(ws):
        run_step(k, step, ns, base, then, moved, up["steps"], src_texts, manifest, built_info)
    # The list of the steps, for the website and tools/results.py: each step has a file of its own.
    (ROOT / "docs" / "data" / "upcoming.json").write_text(json.dumps(
        {"steps": [{"date": s["date"], "file": "upcoming" + steps.suffix(s)} for s in up["steps"]]}, indent=1) + "\n")
    for stale in [ROOT / "results" / "upcoming.csv"]:      # the name of the first step before the steps were named by year
        stale.unlink(missing_ok=True)
    (SRC / "manifest.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
