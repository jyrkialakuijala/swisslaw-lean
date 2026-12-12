#!/usr/bin/env python3
"""Test the consolidation builder against versions Fedlex has published.

  python3 -I tools/builder_test.py [--update]

For each case of data/builder-tests.json, tools/consolidate.py builds the
version from a published base and the `mod`s of an amending act, as it would
for a date whose text Fedlex has not published yet, and the result is compared
with the version Fedlex did publish: provision by provision (articles,
paragraphs, items), for the provisions the mods touch.

The differences found are recorded in results/builder-tests.json. With
--update the record is rewritten; without it, the run fails (exit 1) if the
differences are not the ones recorded, so that a change of the builder that
makes it better or worse is seen. Cases come from two sources: amendments
whose result Fedlex published before the project built them, and versions the
project built (tools/upcoming.json, `built`) once Fedlex publishes them.
"""
import copy, json, pathlib, re, sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import consolidate as c  # noqa: E402

ROOT = c.ROOT
CASES = ROOT / "data" / "builder-tests.json"
RECORD = ROOT / "results" / "builder-tests.json"


def without_notes(el):
    """The element's text without footnotes (authorialNote): the consolidation adds its
    own («Fassung gemäss … (AS 2026 207)»), the amending act has others."""
    el = copy.deepcopy(el)
    for parent in list(el.iter()):
        for ch in list(parent):
            if ch.tag == c.A + "authorialNote":
                tail = ch.tail
                parent.remove(ch)
                if tail:
                    parent.text = (parent.text or "") + tail
    return re.sub(r"\s+", " ", "".join(el.itertext())).strip()


def texts(root):
    """Text per provision, without footnotes and without spaces: «d<sup>bis</sup>. » and
    «d <sup>bis</sup>.» are the same designation."""
    return {e: re.sub(r"\s+", "", without_notes(el)) for e, (el, _) in c.index(root).items()
            if el.tag in (c.A + "article", c.A + "paragraph", c.A + "item")}


def run_case(case, acts):
    act = acts[case["act"]]
    out = {}
    for lang in case.get("languages", c.LANGS):
        base = ET.parse(c.version_file(act, case.get("base", ""), lang)).getroot()
        built = copy.deepcopy(base)
        oc = c.amending_act(case["as"], lang)
        mods = c.index(ET.parse(oc).getroot())
        for mid in case["mods"]:
            c.apply_mod(built, mods[mid][0])
        published = ET.parse(c.version_file(act, case["target"], lang)).getroot()
        tb, tbuilt, tpub = texts(base), texts(built), texts(published)
        ids = sorted(e for e in tb.keys() | tbuilt.keys() if tb.get(e) != tbuilt.get(e))
        diffs = []
        for e in ids:
            if tbuilt.get(e) != tpub.get(e):
                diffs.append({"eId": e, "built": tbuilt.get(e), "published": tpub.get(e)})
        out[lang] = {"provisions": len(ids), "agree": len(ids) - len(diffs), "differences": diffs}
    return out


def main(argv):
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    cases = json.loads(CASES.read_text())["cases"]
    result = {}
    for case in cases:
        key = f"{case['act']}@{case['target']} AS {case['as']}"
        result[key] = run_case(case, acts)
        for lang, r in result[key].items():
            print(f"{key} {lang}: {r['agree']} of {r['provisions']} provisions as published")
    if "--update" in argv or not RECORD.exists():
        RECORD.write_text(json.dumps(result, indent=1, ensure_ascii=False) + "\n")
        return 0
    if json.loads(RECORD.read_text()) != result:
        print("builder_test: the differences are not the ones recorded in results/builder-tests.json "
              "(run with --update if the change is intended)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
