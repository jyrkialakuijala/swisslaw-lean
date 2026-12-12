#!/usr/bin/env python3
"""The register of readings adopted (HazardAnalysis.md, ROADMAP 179).

  python3 -I tools/readings.py

Where a provision allows more than one reading, a module says which it adopts,
in a doc comment paragraph beginning «Reading adopted». This collects every such
paragraph, with its module, the declaration it documents and the provisions
the comment names, so that the readings can be reviewed together and by
someone working from the source text.

Outputs: docs/data/readings.json, results/readings.csv. Each entry has a
`review` field taken from data/readings-review.json (absent: «not reviewed»).
"""
import csv, json, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent.parent
# A doc comment (not running into the next one) and what it documents: a
# declaration, or a structure field («name : type»).
DOC = re.compile(r"/--((?:(?!-/).)*)-/\s*(?:@\[[^\]]*\]\s*)?(?:private\s+|protected\s+|noncomputable\s+)*"
                 r"(?:(def|theorem|structure|inductive|abbrev|instance|example)\s+([^\s:(\[{]*)|"
                 r"\|?\s*([\w.]+)[^\n]*?(?::|=>|$))", re.S | re.M)
# Module and section comments carry readings too.
SECTION = re.compile(r"/-!((?:(?!-/).)*)-/", re.S)
NS = re.compile(r"^(namespace|end)\s+(\S+)", re.M)
CITE = re.compile(r"\*\*([^*]+?)\.?\*\*")


def entries():
    out = []
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        text = p.read_text(encoding="utf-8")
        mod = ".".join(p.relative_to(ROOT).with_suffix("").parts)
        found = [(m, None) for m in DOC.finditer(text)] + [(m, "section") for m in SECTION.finditer(text)]
        for m, kind in sorted(found, key=lambda x: x[0].start()):
            body = m.group(1)
            starts = [x.start() for x in re.finditer("Reading adopted", body)]
            if not starts:
                continue
            stack = []
            for n in NS.finditer(text, 0, m.start()):
                if n.group(1) == "namespace":
                    stack.append(n.group(2))
                elif stack and stack[-1] == n.group(2):
                    stack.pop()
            if kind == "section":
                head = body.strip().split("\n")[0].lstrip("# ").strip()
                name = f"(section: {head[:60]})" if body.lstrip().startswith("#") else "(module)"
            else:
                name = m.group(3) or m.group(4) or m.group(2)
            for i, k in enumerate(starts):   # one comment may state several readings
                end = starts[i + 1] if i + 1 < len(starts) else len(body)
                reading = body[k:end].split("\n\n")[0]
                out.append({
                    "module": mod,
                    "declaration": ".".join(stack + [name]),
                    "line": text[:m.start() + len(m.group(0)[:3]) + k].count("\n") + 1,
                    "provisions": [re.sub(r"\s+", " ", c).strip() for c in CITE.findall(body)],
                    "reading": re.sub(r"\s+", " ", reading).strip().rstrip("*").strip(),
                })
    return out


def main():
    rows = entries()
    rp = ROOT / "data" / "readings-review.json"
    review = json.loads(rp.read_text()) if rp.exists() else {}
    for r in rows:
        r["review"] = review.get(r["declaration"], "not reviewed")
    (ROOT / "docs" / "data" / "readings.json").write_text(
        json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    with open(ROOT / "results" / "readings.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["module", "declaration", "line", "provisions", "reading", "review"])
        for r in rows:
            w.writerow([r["module"], r["declaration"], r["line"], "; ".join(r["provisions"]), r["reading"],
                        r["review"]])
    print(f"readings: {len(rows)} readings adopted in {len({r['module'] for r in rows})} modules, "
          f"{sum(r['review'] != 'not reviewed' for r in rows)} reviewed")


if __name__ == "__main__":
    main()
