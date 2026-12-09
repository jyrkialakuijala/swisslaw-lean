#!/usr/bin/env python3
"""Golden numbers: the headline counts of results/counts.json are recorded in
data/golden.json. A change to the generator or the sources that moves any of
them fails this check until the change is understood and recorded:

  python3 -I tools/check_golden.py            check
  python3 -I tools/check_golden.py --update   record the current numbers
                                              (say why in CHANGELOG.md)
"""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def flat(d, prefix=""):
    for k, v in d.items():
        if isinstance(v, dict):
            yield from flat(v, f"{prefix}{k}.")
        else:
            yield f"{prefix}{k}", v


def main():
    now = dict(flat(json.loads((ROOT / "results" / "counts.json").read_text())))
    golden_path = ROOT / "data" / "golden.json"
    if "--update" in sys.argv:
        golden_path.write_text(json.dumps(now, indent=1, ensure_ascii=False) + "\n")
        print(f"golden: recorded {len(now)} numbers")
        return
    golden = json.loads(golden_path.read_text())
    diffs = [(k, golden.get(k), now.get(k)) for k in sorted(set(golden) | set(now)) if golden.get(k) != now.get(k)]
    for k, a, b in diffs:
        print(f"golden: {k}: recorded {a}, now {b}")
    print(f"golden: {len(golden) - len(diffs)} of {len(golden)} numbers unchanged")
    sys.exit(1 if diffs else 0)


if __name__ == "__main__":
    main()
