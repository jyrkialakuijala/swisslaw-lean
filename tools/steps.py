#!/usr/bin/env python3
"""The steps of tools/upcoming.json, read in one place.

A step is a date ahead with the versions of the acts that change on it and the acts that
enter into force on it. Every tool that needs the date of a step, the Lean namespace of
its generated modules or the file of one of its versions asks here, so that no tool names
a year: when a step enters into force (tools/rollover.py) it leaves tools/upcoming.json
and nothing else has to be told.

  key(step)         `2027` for a step on 1 January, `202707` for one on 1 July
  namespace(step)   `Upcoming2027`: the modules are SwissLaw/Gen/Upcoming2027/<Act>.lean
  suffix(step)      `-2027`: docs/data/upcoming-2027.json, results/upcoming-2027.csv
  moved(step)       {abbrev: version} of the acts the step changes or brings
  ahead(abbrev)     [(step, cache path)] of the act's versions ahead, in order
  at(abbrev, step)  the act's text in the law of a step (the step that last changed it, path)
  first(abbrev)     the cache path of the earliest text of the act: the one in force, or
                    for an act not yet in force the version of the step that brings it

  python3 -I tools/steps.py     prints the steps
"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex"


def load():
    return json.loads((ROOT / "tools" / "upcoming.json").read_text())["steps"]


def key(step):
    """`2027` for a step on 1 January, `202707` for one on another day (the OR of 1 July 2027)."""
    d = step["date"]
    return d[:4] if d[5:] == "01-01" else d[:4] + d[5:7]


def namespace(step):
    return f"Upcoming{key(step)}"


def suffix(step):
    return f"-{key(step)}"


def moved(step):
    return {**step["versions"], **{n["abbrev"]: n["version"] for n in step["new"]}}


def path(abbrev, version, language=""):
    """The cache file of a later version (`language`: "", "FRA" or "ITA")."""
    return CACHE / f"{abbrev}{'.' + language if language else ''}@{version}.xml"


def ahead(abbrev, steps=None):
    return [(s, path(abbrev, moved(s)[abbrev])) for s in (load() if steps is None else steps) if abbrev in moved(s)]


def at(abbrev, step):
    """(step that last changed the act or None, cache path) of the act's text in the law of
    `step`; with `step` None, the text in force."""
    last = (None, CACHE / f"{abbrev}.xml")
    if step is not None:
        for s, p in ahead(abbrev):
            if s["date"] <= step["date"]:
                last = (s, p)
    return last


def module(abbrev, step):
    """`SwissLaw.Gen.ERV` or `SwissLaw.Gen.Upcoming2027.ERV`: the generated module of the text `at` gives."""
    owner, _ = at(abbrev, step)
    ident = abbrev.replace("-", "_")
    return f"SwissLaw.Gen.{namespace(owner)}.{ident}" if owner else f"SwissLaw.Gen.{ident}"


def long(date):
    """«1 January 2027» for 2027-01-01."""
    import datetime
    d = datetime.date.fromisoformat(date)
    return f"{d.day} {d:%B} {d.year}"


def in_force():
    return {a["abbrev"] for a in json.loads((ROOT / "tools" / "acts.json").read_text())}


def first(abbrev):
    if abbrev in in_force():
        return None, CACHE / f"{abbrev}.xml"
    later = ahead(abbrev)
    if not later:
        raise KeyError(f"{abbrev}: neither in tools/acts.json nor in a step of tools/upcoming.json")
    return later[0]


def check(steps=None):
    """The namespaces are told apart by `key`: two steps with one key (two on one day) would share one."""
    steps = load() if steps is None else steps
    keys = [key(s) for s in steps]
    if len(set(keys)) != len(keys):
        raise SystemExit("steps: two steps of tools/upcoming.json have one key; their modules would share a namespace")
    if [s["date"] for s in steps] != sorted(s["date"] for s in steps):
        raise SystemExit("steps: the steps of tools/upcoming.json are not in order of date")
    return steps


if __name__ == "__main__":
    for s in check():
        print(f"{s['date']}  Gen.{namespace(s)}  changes {', '.join(s['versions']) or 'none'}"
              + (f"; brings {', '.join(n['abbrev'] for n in s['new'])}" if s["new"] else "")
              + (f"; built {', '.join(s['built'])}" if s.get("built") else ""))
