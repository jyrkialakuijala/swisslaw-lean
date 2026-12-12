#!/usr/bin/env python3
"""The parameter register under the text of each step.

  python3 -I tools/step_params.py

`SwissLaw/Params.lean` registers the figures the modules use, each with its act,
provision and the quotation that states it. For each step (the law in force and the
steps of tools/upcoming.json; an act a step leaves unchanged keeps its text) this checks
whether the quotation is still in the act's text. A figure whose quotation is gone at a
step has changed or moved there: the modules that use it need the new figure.

Writes results/step-params.json; prints the figures that change. Exit status 0: a
change is news, not an error (tools/upcoming.py reports the provisions themselves).
"""
import json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import check_quotes as cq  # noqa: E402
import check_steps as cs  # noqa: E402

ROOT = cq.ROOT
ROW = re.compile(r'⟨"(\w+)",\s*"([^"]+)",\s*"([^"]+)",\s*(\d+),\s*\.(\w+),\s*"((?:[^"\\]|\\.)*)"⟩', re.S)


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    steps = cs.step_texts(cq.sources(), acts, up)
    text = (ROOT / "SwissLaw" / "Params.lean").read_text(encoding="utf-8")
    out, changed = [], []
    for name, act, site, value, unit, quote in ROW.findall(text):
        q = cq.norm(quote.strip("«»"))
        found = {("inForce" if ns is None else ns): cq.found_in(q, t) for ns, t in steps.get(act, [])}
        out.append({"name": name, "act": act, "site": site, "value": int(value), "unit": unit,
                    "quote": q, "found": found})
        gone = [k for k, v in found.items() if not v]
        if gone:
            changed.append(f"{name} ({act} {site}): not in the text of {', '.join(gone)}")
    (ROOT / "results" / "step-params.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    for c in changed:
        print("step_params:", c)
    print(f"step_params: {len(out)} figures; {len(out) - len(changed)} hold at every step")


if __name__ == "__main__":
    main()
