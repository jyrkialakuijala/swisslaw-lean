#!/usr/bin/env python3
"""Golden figures of the worked examples (ROADMAP 187).

Each one-line worked example of a hand-written module whose result is a literal
(`#guard f x == 1234`, `example : f x = .compliant := by decide`) is recorded in
data/golden-examples.json. The kernel already checks each example against the rule. This
check adds a second lock: changing a rule and its example's figure together must also change
this file, with the reason in CHANGELOG.md. A new example is recorded with --update; a figure
that changes, or an example that disappears, fails the check.

  python3 -I tools/golden_examples.py            check
  python3 -I tools/golden_examples.py --update   record the current figures
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "data" / "golden-examples.json"
LINE = re.compile(r"^(?:#guard|example\s*:)\s*(.+?)\s*(?:==|=)\s*"
                  r"([0-9][0-9_]*|true|false|\.[a-zA-Z]\w*|some [0-9][0-9_]*|none)\s*(?::=.*)?$", re.M)


def collect():
    out = {}
    for f in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in f.relative_to(ROOT).parts:
            continue
        mod = str(f.relative_to(ROOT))
        for m in LINE.finditer(f.read_text(encoding="utf-8")):
            key, k = f"{mod} | {re.sub(r'\\s+', ' ', m.group(1))}", 2
            while key in out:                       # the same expression twice in a module
                key = f"{mod} | {re.sub(r'\\s+', ' ', m.group(1))} #{k}"
                k += 1
            out[key] = m.group(2).replace("_", "")
    return out


def main():
    now = collect()
    if "--update" in sys.argv:
        GOLDEN.write_text(json.dumps(now, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"golden_examples: recorded {len(now)} figures")
        return
    golden = json.loads(GOLDEN.read_text(encoding="utf-8"))
    changed = [k for k in golden if k in now and now[k] != golden[k]]
    gone = [k for k in golden if k not in now]
    new = [k for k in now if k not in golden]
    for k in changed:
        print(f"golden_examples: {k}: recorded {golden[k]}, now {now[k]}")
    for k in gone:
        print(f"golden_examples: {k}: recorded {golden[k]}, the example is gone")
    for k in new:
        print(f"golden_examples: {k}: new example ({now[k]}), not recorded (--update)")
    print(f"golden_examples: {len(golden) - len(changed) - len(gone)} of {len(golden)} figures unchanged"
          + (f", {len(new)} new" if new else ""))
    sys.exit(1 if changed or gone or new else 0)


if __name__ == "__main__":
    main()
