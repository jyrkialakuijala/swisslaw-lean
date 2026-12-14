#!/usr/bin/env python3
"""The roll-over: the first step of tools/upcoming.json enters into force.

  python3 -I tools/rollover.py            # says what it would do, changes nothing
  python3 -I tools/rollover.py --apply    # does it; refuses before the step's date
  python3 -I tools/rollover.py --apply --rehearse     # before the date: only in a copy of the tree

On the date of the first step its versions are the law in force. This makes the project say so:

1. tools/acts.json: the acts the step changes get its versions; the acts it brings are added.
2. .cache/fedlex: the text in force of each such act becomes an earlier version
   (<abbrev>@<its date>.xml, what `tools/fetch.py --since` would fetch) and the step's version
   becomes <abbrev>.xml, in the three languages. No download: fetch again afterwards
   (`tools/fetch.py --force <abbrev>`, and `--lang FRA`, `--lang ITA`) and compare, because Fedlex
   may have corrected a text between its publication and its entry into force; the hashes this
   prints are those of the texts the project was checked against.
3. data/circulars.json: the circulars the step repeals leave the register and are recorded in
   data/repealed-circulars.json with the date and the ordinance that replaced them, so that
   tools/check_document.py still says why a citation of one fails. .cache/sr-index.json gets the
   acts the step brings (tools/srindex.py writes the same once Fedlex lists them as in force).
4. tools/upcoming.json: the step is removed. The later steps keep their names (tools/steps.py
   names them by year), so nothing that names them changes.
5. The hand-written modules and documents: `Gen.Upcoming<year>.<Act>` becomes `Gen.<Act>`,
   `Gen.AnnexTables.<table><year>` becomes `Gen.AnnexTables.<table>`; an import of a step module
   becomes the import of the module in force.
6. The generated files of the step are deleted (SwissLaw/Gen/Upcoming<year>*, its data and results),
   and the source texts of the outgoing versions (sources/SR-…-<date>.txt; the pipeline writes the new).

What it cannot do is printed at the end as the list of work by hand: run the pipeline and the
build; every in-force theorem that fails names a provision the step changed or repealed, and the
module either follows the new text or moves to the dated version (`Gen.Dated.<Act>_<date>`).
"""
import datetime, hashlib, json, pathlib, re, shutil, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import steps  # noqa: E402

ROOT = steps.ROOT
CACHE = steps.CACHE
LANGUAGES = ("", "FRA", "ITA")
# Hand-written text that names the step: Lean outside SwissLaw/Gen, the root import file, documents.
DOCUMENTS = ["SwissLaw.lean", "README.md", "DECISIONS.md", "CONTRIBUTING.md", "VERIFICATION.md", "docs/views.html"]


def dump(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def hand_written():
    out = [p for p in sorted((ROOT / "SwissLaw").rglob("*.lean")) if p.relative_to(ROOT).parts[1] != "Gen"]
    return out + [ROOT / d for d in DOCUMENTS if (ROOT / d).exists()]


def rewrite(text, ns, year):
    """The text with the step's names replaced by those of the law in force."""
    lines, seen = [], set()
    for line in text.split("\n"):
        m = re.fullmatch(rf"import SwissLaw\.Gen\.{ns}(?:\.(\w+))?", line)
        if m:
            # The step's own check file has no successor; an act the step brought is not in
            # SwissLaw/Gen.lean's imports until tools/generate.py has run, so it is named.
            line = f"import SwissLaw.Gen.{m.group(1)}" if m.group(1) else "import SwissLaw.Gen"
        if line.startswith("import "):
            if line in seen:
                continue
            seen.add(line)
        lines.append(line)
    text = "\n".join(lines)
    text = re.sub(rf"Gen([./]){ns}(?=[./])", r"Gen", text)
    text = re.sub(rf"(AnnexTables\.[a-z]\w*?){year}\b", r"\1", text)
    return text


def plan(step):
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    by = {a["abbrev"]: a for a in acts}
    moves, missing = [], []
    for ab, v in steps.moved(step).items():
        for lang in LANGUAGES:
            src = steps.path(ab, v, lang)
            cur = CACHE / f"{ab}{'.' + lang if lang else ''}.xml"
            if not src.exists():
                missing.append(src.name)
            old = steps.path(ab, by[ab]["version"]) if ab in by and not lang else None
            moves.append((src, cur, old))
    return acts, by, moves, missing


def main():
    apply, rehearse = "--apply" in sys.argv, "--rehearse" in sys.argv
    all_steps = steps.check()
    if not all_steps:
        sys.exit("rollover: tools/upcoming.json has no step")
    step = all_steps[0]
    date, ns, year = step["date"], steps.namespace(step), step["date"][:4]
    today = datetime.date.today().isoformat()
    built = sorted(step.get("built", {}))
    acts, by, moves, missing = plan(step)
    print(f"rollover: the step of {date} (Gen.{ns}); today is {today}")
    if apply and today < date and not rehearse:
        sys.exit(f"rollover: {date} has not come. To rehearse, copy the tree and run there with --apply --rehearse.")
    if apply and rehearse and today >= date:
        sys.exit("rollover: the date has come; --rehearse is for before it")
    if missing:
        sys.exit("rollover: not in .cache/fedlex (run tools/fetch.py --upcoming): " + ", ".join(missing))
    if built:
        # A built text is the project's own consolidation, not Fedlex's: it cannot become the law in force.
        msg = f"rollover: {', '.join(built)} of {date} are built by tools/consolidate.py, not published by Fedlex"
        if apply:
            sys.exit(msg + "; fetch the published texts first (tools/fetch.py --upcoming says how)")
        print(msg + ": --apply will refuse")

    # 1. The acts.
    changed = [(ab, by[ab]["version"], v) for ab, v in step["versions"].items()]
    for ab, old, v in changed:
        print(f"  {ab:12} {old} → {v}")
    for n in step["new"]:
        print(f"  {n['abbrev']:12} new, in force from {n['version']}")
    new_acts = [{**a, "version": step["versions"].get(a["abbrev"], a["version"])} for a in acts] + \
               [{k: n[k] for k in ("abbrev", "sr", "eli", "version", "title")} for n in step["new"]]

    # 3. The circulars.
    circ_path = ROOT / "data" / "circulars.json"
    circulars = json.loads(circ_path.read_text())
    gone = {c["id"]: c["by"] for c in step.get("repealedCirculars", [])}
    for cid, by_act in gone.items():
        print(f"  FINMA-RS {cid} repealed (replaced by {by_act})"
              + ("" if any(c["id"] == cid for c in circulars) else ": not in data/circulars.json"))

    # 5. The hand-written text.
    edits = []
    for p in hand_written():
        t = p.read_text(encoding="utf-8")
        u = rewrite(t, ns, year)
        if u != t:
            edits.append((p, u, sum(a != b for a, b in zip(t.split("\n"), u.split("\n"))) or 1))
    print(f"  {len(edits)} hand-written files name Gen.{ns} or its tables: "
          + ", ".join(str(p.relative_to(ROOT)) for p, _, _ in edits[:6]) + (" …" if len(edits) > 6 else ""))

    # 6. The step's generated files.
    stale = [ROOT / "SwissLaw" / "Gen" / ns, ROOT / "SwissLaw" / "Gen" / f"{ns}.lean",
             ROOT / "docs" / "data" / f"upcoming{steps.suffix(step)}.json",
             ROOT / "results" / f"upcoming{steps.suffix(step)}.csv"]
    stale += [ROOT / "sources" / f"SR-{by[ab]['sr']}-{ab}-de-{old.replace('-', '')}.txt" for ab, old, _ in changed]
    stale = [p for p in stale if p.exists()]
    print("  deleted: " + ", ".join(str(p.relative_to(ROOT)) for p in stale))

    if not apply:
        print("rollover: nothing changed (run with --apply" + (" --rehearse in a copy of the tree" if today < date else "") + ")")
        return

    dump(ROOT / "tools" / "acts.json", new_acts)
    print("  the texts that become the law in force (sha256 of the XML):")
    for src, cur, old in moves:
        if old is not None and cur.exists() and not old.exists():
            shutil.copyfile(cur, old)
        shutil.move(src, cur)
        print(f"    {cur.name:28} {hashlib.sha256(cur.read_bytes()).hexdigest()}")
    dump(circ_path, [c for c in circulars if c["id"] not in gone])
    past_path = ROOT / "data" / "repealed-circulars.json"
    past = json.loads(past_path.read_text()) if past_path.exists() else []
    titles = {c["id"]: c["title"] for c in circulars}
    dump(past_path, past + [{**c, "date": date, "title": titles.get(c["id"], "")} for c in step.get("repealedCirculars", [])])
    index_path = ROOT / ".cache" / "sr-index.json"
    if index_path.exists():
        index = json.loads(index_path.read_text())
        known = {a["sr"] for a in index}
        index_path.write_text(json.dumps(index + [
            {"sr": n["sr"], "eli": n["eli"], "abbrev": n["abbrev"], "short": "", "title": n["fullTitle"]}
            for n in step["new"] if n["sr"] not in known], ensure_ascii=False) + "\n", encoding="utf-8")
    up_path = ROOT / "tools" / "upcoming.json"
    up = json.loads(up_path.read_text())
    up["steps"] = up["steps"][1:]
    dump(up_path, up)
    for p, u, _ in edits:
        p.write_text(u, encoding="utf-8")
    for p in stale:
        shutil.rmtree(p) if p.is_dir() else p.unlink()
    left = [str(p.relative_to(ROOT)) for p in hand_written() if year in p.name]
    print(f"""rollover: done. By hand, in this order:
  python3 -I tools/fetch.py --force {' '.join(steps.moved(step))}     # and --lang FRA, --lang ITA: Fedlex's texts of today
  python3 -I tools/srindex.py           # the SR index of today (the acts the step brought are in it now)
  tools/pipeline.sh           # a tool that stops names what still expects the law of before
  lake build                  # each in-force theorem that fails: a provision of the step; follow it or date it
  python3 -I tools/check_document.py --selftest --update     # after reading what changed in the example's findings
  tools/audit.sh
  python3 -I tools/check_golden.py      # read the list before --update: many numbers move at once
Modules and documents whose name or prose says {year} ({', '.join(left) or 'none'}), the labels
«(from {year})» in README.md, and the findings whose summary says «(from {date})» are prose: read them.""")


if __name__ == "__main__":
    main()
