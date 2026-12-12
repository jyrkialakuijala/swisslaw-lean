#!/usr/bin/env python3
"""A timeline per formalized provision: every version and its dates.

  python3 -I tools/timeline.py

For each provision the hand-written modules formalize (their `Gen.<Act>.act.allInForce`
lists), the events from four sources, oldest first:

* `amended`, `inserted`, `repealed`, …: the amendments the act's footnotes record for the
  article (docs/data/history.json): adopted, in force, AS reference;
* `text`: each version of the act in the cache (the earlier ones, the one in force) and of
  the law ahead (tools/upcoming.json), with the provision's status there (absent, in force,
  repealed) and whether its wording differs from the version before;
* `proposed`: the consultation drafts that would change it (results/proposed.json).

`since` is the day the wording in force applies from: exact when the cached versions show
the wording changing and the article has a single amendment in that interval; otherwise an
upper bound (`sinceAtLatest`), the latest such amendment or the first cached version with
this wording.

Writes docs/data/timeline.json, results/timeline.csv and SwissLaw/Gen/Timeline.lean, which
proves that each provision's dated events are in order and its `since` is no later than
the version in force.
"""
import csv, json, pathlib, re, sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import proposed as pr  # noqa: E402

ROOT = g.ROOT
DOCS = ROOT / "docs" / "data"


def wording(arts, art, path):
    a = arts.get(art)
    if a is None:
        return None, "absent"
    if path and not any(q == path for q, _ in a.subs):
        return None, "absent"
    status = a.status if not path else ("repealed" if a.status != "inForce" else dict(a.subs)[path])
    text = " ".join(w for q, w, _ in a.texts if not path or q == path or q.startswith(path + "/"))
    return text, status


def ldate(s):
    y, m, d = s.split("-")
    return f"⟨{int(y)}, {int(m)}, {int(d)}⟩"


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    by = {a["abbrev"]: a for a in acts}
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    hist = json.loads((DOCS / "history.json").read_text())
    prop = json.loads((ROOT / "results" / "proposed.json").read_text())
    formal = pr.formalized(acts)
    modules = defaultdict(set)
    for ab, art, path, mod in formal:
        modules[(ab, art, path)].add(mod)
    wanted = sorted({ab for ab, *_ in formal})
    # The versions of each act: earlier, in force, ahead.
    versions = {}
    for ab in wanted:
        vs = [(d, p, "earlier") for d, p in g.earlier_versions(by[ab])]
        vs.append((by[ab]["version"], g.CACHE / f"{ab}.xml", "inForce"))
        for s in up["steps"]:
            if ab in s["versions"]:
                vs.append((s["date"], g.CACHE / f"{ab}@{s['versions'][ab]}.xml", "ahead"))
        versions[ab] = [(d, {a.id: a for a in g.parse_act(p)}, w) for d, p, w in vs if p.exists()]
    events_by_art = defaultdict(list)
    for ab, evs in hist.items():
        for e in evs:
            events_by_art[(ab, e["art"])].append(e)
    proposed_by = defaultdict(list)
    for t in prop["formalizedTouched"]:
        proposed_by[(t["act"], t["art"], t["path"])].append(t)
    steps = {s["id"]: s for s in prop["steps"]}
    out, rows = [], []
    for (ab, art, path), mods in sorted(modules.items()):
        now = by[ab]["version"]
        evs = []
        for e in events_by_art.get((ab, art), []):
            evs.append({"date": e.get("inForce") or e.get("adopted") or "", "kind": e["kind"],
                        "adopted": e.get("adopted", ""), "as": e.get("as", "")})
        prev, texts = None, []
        for d, arts, which in versions[ab]:
            text, status = wording(arts, art, path)
            changed = prev is not None and text != prev[0]
            texts.append({"date": d, "kind": "text", "which": which, "status": status,
                          "changed": changed, "first": prev is None})
            prev = (text, status)
        for t in proposed_by.get((ab, art, path), []):
            s = steps[t["step"]]
            evs.append({"date": s["opened"], "kind": "proposed", "stage": s["stage"], "step": s["id"],
                        "heading": t["heading"]})
        dated = sorted([e for e in evs if e["date"]] + texts, key=lambda e: (e["date"], e["kind"] != "text"))
        # since. The wording in force has applied without a break since a day S. The cached
        # versions give S ≤ hi, the first of the unbroken run of versions with this wording,
        # and S > lo, the version before the run if there is one. Every change of the
        # provision is an amendment of its article, so S is the day of one of the article's
        # amendments in (lo, hi] if there is one; it is known exactly when there is just one
        # and lo exists. Otherwise the latest of them (or hi) is an upper bound.
        text_now = next(wording(arts, art, path)[0] for d, arts, w in versions[ab] if w == "inForce")
        lo, run = "", []
        for d, arts, w in versions[ab]:
            if w == "ahead":
                break
            if wording(arts, art, path)[0] == text_now:
                run.append(d)
            else:
                lo, run = d, []
        hi = run[0] if run else now
        cands = sorted({e["date"] for e in evs if e["kind"] != "proposed" and e["date"]
                        and lo < e["date"] <= hi})
        if lo and len(cands) == 1:
            since, at_latest = cands[0], False
        else:
            since, at_latest = (cands[-1] if cands else hi), True
        nxt = next((x["date"] for x in texts if x["which"] == "ahead" and x["changed"]), "")
        out.append({"act": ab, "art": art, "path": path, "modules": sorted(mods), "since": since,
                    "sinceAtLatest": at_latest, "nextChange": nxt, "events": dated})
        for e in dated:
            rows.append([ab, art, path, e["date"], e["kind"],
                         e.get("status", ""), "yes" if e.get("changed") else "", e.get("as", "") or e.get("step", "")])
    (DOCS / "timeline.json").write_text(json.dumps({"provisions": out}, ensure_ascii=False, separators=(",", ":")) + "\n")
    with open(ROOT / "results" / "timeline.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["act", "article", "path", "date", "kind", "status", "changed", "reference"])
        w.writerows(rows)
    # Lean: per provision, since / next change, and the dated wording changes.
    L = ["-- Generated by tools/timeline.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "/-!", "# A timeline per formalized provision", "",
         "For each provision the hand-written modules formalize: the day its wording in force",
         "applies from (`since`; `atLatest` when the sources only show it was in force then),",
         "the next change the law ahead makes to it, and the days of every recorded change.",
         "See tools/timeline.py.", "-/", "", "namespace SwissLaw.Gen.Timeline", "", "open SwissLaw", "",
         "structure Entry where", "  act : String", "  art : String", "  path : String",
         "  /-- The version in force. -/", "  version : Date",
         "  since : Date", "  atLatest : Bool", "  next : Option Date",
         "  /-- Days of the amendments and wording changes recorded, oldest first. -/",
         "  changes : List Date", "  deriving Repr", "",
         "def Date.le' (a b : Date) : Bool := decide (a ≤ b)", "",
         "def sorted : List Date → Bool", "  | a :: b :: r => decide (a ≤ b) && sorted (b :: r)", "  | _ => true", "",
         "def entries : List Entry := ["]
    items = []
    for p in out:
        ch = sorted({e["date"] for e in p["events"] if e["date"] and (e["kind"] not in ("text", "proposed") or e.get("changed"))})
        nx = f"some {ldate(p['nextChange'])}" if p["nextChange"] else "none"
        items.append(f"  ⟨{json.dumps(p['act'])}, {json.dumps(p['art'])}, {json.dumps(p['path'])}, "
                     f"{ldate(by[p['act']]['version'])}, {ldate(p['since'])}, {str(p['sinceAtLatest']).lower()}, {nx}, "
                     f"[{', '.join(ldate(d) for d in ch)}]⟩")
    L.append(",\n".join(items))
    L += ["]", "",
          "/-- Every entry's changes are in order, its wording applies from no later than the",
          "version in force, and the next change comes after it. -/",
          "theorem well_dated : entries.all (fun e => sorted e.changes && decide (e.since ≤ e.version) &&",
          "    (match e.next with | some n => decide (e.version < n) | none => true)) = true := by decide +kernel", "",
          f"/-- {len(out)} formalized provisions. -/",
          f"theorem count : entries.length = {len(out)} := by decide +kernel", "",
          "/-- The entries whose wording changes on a day. -/",
          "def changingOn (d : Date) : List Entry := entries.filter (fun e => e.next == some d)", "",
          "end SwissLaw.Gen.Timeline", ""]
    (ROOT / "SwissLaw" / "Gen" / "Timeline.lean").write_text("\n".join(L), encoding="utf-8")
    nxt = sum(1 for p in out if p["nextChange"])
    print(f"timeline: {len(out)} formalized provisions, {sum(len(p['events']) for p in out)} events; "
          f"{sum(1 for p in out if not p['sinceAtLatest'])} with the day of their wording from an amendment, "
          f"{nxt} change ahead, {sum(1 for p in out if any(e['kind'] == 'proposed' for e in p['events']))} in a draft")


if __name__ == "__main__":
    main()
