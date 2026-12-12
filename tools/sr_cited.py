#!/usr/bin/env python3
"""The part of the SR index the project uses, published with it.

  python3 -I tools/sr_cited.py

The citation resolver reads the index of the whole federal collection
(.cache/sr-index.json, tools/srindex.py), which stays in the untracked cache. Published
here is only what the project's results refer to: the acts of the project, and every act
its acts, ordinances and FINMA's circulars cite or are based on, as the resolver
identified them (results/external-refs.csv, results/delegations.csv, the circulars'
bases, the treaties of results/foreign-refs.csv). For each: SR number, official
abbreviation, short title, title and ELI. With it a reader can follow every SR number in
the results without asking Fedlex.

Writes docs/data/sr-index.json and checks that every SR number in those results is in it.
"""
import csv, json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent


def cited():
    srs = {a["sr"] for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    for name, col in (("external-refs.csv", "cited SR"), ("delegations.csv", "enabling SR"), ("foreign-refs.csv", "sr")):
        p = ROOT / "results" / name
        if p.exists():
            with open(p, encoding="utf-8") as f:
                srs |= {r[col] for r in csv.DictReader(f) if r.get(col)}
    circ = ROOT / "docs" / "data" / "circulars.json"
    if circ.exists():
        srs |= {b["sr"] for c in json.loads(circ.read_text())["circulars"] for b in c["bases"] if b.get("sr")}
    return srs


def main():
    index = {a["sr"]: a for a in json.loads((ROOT / ".cache" / "sr-index.json").read_text())}
    want = cited()
    missing = sorted(want - set(index))
    rows = [[sr, index[sr]["abbrev"], index[sr]["short"], index[sr]["title"], index[sr]["eli"]]
            for sr in sorted(want & set(index), key=lambda s: [(0, int(x), "") if x.isdigit() else (1, 0, x) for x in s.split(".")])]
    head = json.dumps({"source": "Fedlex SPARQL (tools/srindex.py), the entries the project's results refer to",
                       "fields": ["sr", "abbrev", "short", "title", "eli"]}, ensure_ascii=False)[:-1]
    body = ",\n".join(json.dumps(r, ensure_ascii=False) for r in rows)
    (ROOT / "docs" / "data" / "sr-index.json").write_text(head + ',\n"rows": [\n' + body + "\n]}\n")
    print(f"sr_cited: {len(rows)} acts the project refers to → docs/data/sr-index.json"
          + (f"; not in the index: {missing}" if missing else ""))
    if missing:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
