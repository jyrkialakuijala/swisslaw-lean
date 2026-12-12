#!/usr/bin/env python3
"""Ask Fedlex which consolidated versions exist of the project's acts, and report
the ones the project does not yet use.

  python3 -I tools/watch_fedlex.py [--today YYYY-MM-DD] [--markdown]

Two kinds of news, for every act of tools/acts.json and every new act of the
steps of tools/upcoming.json:

* a version already in force that is newer than the one the project uses (the
  act is out of date: update tools/acts.json and regenerate);
* a version ahead, up to the last step of tools/upcoming.json, that no step
  names (add it to the step of that date, or add a step).

Only the SPARQL version query is sent; nothing is downloaded. Exit status 1 if
there is news, 0 if not, 2 if Fedlex could not be asked. With --markdown the
report is written as the body of an issue (.github/workflows/fedlex-watch.yml).
"""
import datetime, json, pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from fetch import versions  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent


def news(today):
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    steps = up["steps"]
    last = steps[-1]["date"]
    named = {}
    for st in steps:
        for ab, v in st["versions"].items():
            named.setdefault(ab, set()).add(v)
        for n in st["new"]:
            named.setdefault(n["abbrev"], set()).add(n["version"])
    newer, ahead = [], []
    seen = set()
    for act in acts + [n for st in steps for n in st["new"]]:
        if act["abbrev"] in seen:
            continue
        seen.add(act["abbrev"])
        vs = versions(act)
        if act in acts:
            now = [v for v in vs if act["version"] < v <= today]
            if now:
                newer.append((act["abbrev"], act["version"], now[-1]))
        for v in vs:
            if today < v and v not in named.get(act["abbrev"], set()):
                ahead.append((act["abbrev"], v, v <= last))
    return newer, ahead, last


def report(newer, ahead, last, today, markdown):
    out = []
    if markdown:
        out.append(f"Fedlex lists versions the project does not use yet (checked {today}).\n")
    if newer:
        out.append("**In force, newer than the version used** — update `tools/acts.json`, fetch and "
                   "run `tools/pipeline.sh`:\n" if markdown else "In force, newer than the version used:")
        out += [f"- {ab}: uses {old}, Fedlex has {new}" for ab, old, new in newer]
        out.append("")
    if ahead:
        out.append(f"**Ahead, not named in `tools/upcoming.json`** (its last step is {last}):\n"
                   if markdown else f"Ahead, not named in tools/upcoming.json (last step {last}):")
        out += [f"- {ab}: {v}" + ("" if within else " (after the last step)") for ab, v, within in ahead]
    return "\n".join(out)


def main(argv):
    today = argv[argv.index("--today") + 1] if "--today" in argv else datetime.date.today().isoformat()
    try:
        newer, ahead, last = news(today)
    except Exception as e:     # network or endpoint failure: no news is not the answer
        print(f"watch_fedlex: Fedlex could not be asked: {e}", file=sys.stderr)
        return 2
    if not newer and not ahead:
        print(f"watch_fedlex: nothing new ({today})")
        return 0
    print(report(newer, ahead, last, today, "--markdown" in argv))
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
