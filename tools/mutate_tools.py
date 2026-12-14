#!/usr/bin/env python3
"""Mutation test of the Python tools: change one comparison, constant or rule in a tool, run
the test that should notice, and require that it fails. A mutation the test still passes means
the test does not pin that part of the tool down (ROADMAP 177; tools/mutate.py does the same for
the Lean models).

Each run happens in a scratch copy of the repository: tools/, data/, docs/ and results/ are
copied (the tests may write there), everything else is linked, so a mutated tool never writes
into the working tree.

  python3 -I tools/mutate_tools.py            (all mutations; needs the Fedlex cache)
  python3 -I tools/mutate_tools.py --list     (the mutations, without running them)
"""
import os, pathlib, shutil, subprocess, sys, tempfile, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
COPIED = ("tools", "data", "docs", "results")

DOC = (["check_document.py", "--selftest"], None)
MOVES = (["moves.py", "--selftest"], None)
THRESH = (["thresholds.py", "--selftest"], None)
RNG = (["rng.py", "--selftest"], None)
CONS = (["consolidate.py", "--selftest"], None)
STEPS = (["check_steps.py", "--selftest"], None)
SCORE = (["doc_score.py", "--selftest"], None)
BENCH = (["check_benchmark.py"], None)

# (tool, original text, mutated text, what the mutation means, (test, text its output must hold))
MUTATIONS = [
    ("check_document.py", "if 0 <= m.start() - end <= 60 and", "if 0 <= m.start() - end <= 6 and",
     "a quotation more than 6 characters after the citation is not read", DOC),
    ("check_document.py", "if 0 <= i - m.end() <= 25 and", "if 0 <= i - m.end() <= 0 and",
     "a quotation before the citation is not read", DOC),
    ("check_document.py", 'if len(x.split()) >= 3]', 'if len(x.split()) >= 30]',
     "only fragments of 30 words or more of a quotation are compared", DOC),
    ("check_document.py", ".strip().lower().rstrip", ".strip().rstrip",
     "quotations compared with case", DOC),
    ("check_document.py", 'return re.sub(r"\\s+", " ", re.sub(r"[«»„“”\\"]", "", s))',
     'return re.sub(r"\\s+", " ", s)', "quotation marks inside a quotation kept", DOC),
    ("check_document.py", "for v, arts in versions if v <= day]", "for v, arts in versions if v < day]",
     "a version is not yet in force on the day it enters into force", DOC),
    ("check_document.py", '"failsNow": 3,', '"failsNow": 2,', "a citation that fails now is of medium severity", DOC),
    ("check_document.py", "novies|decies)?(?![a-z])\"", "novies|decies)?\"",
     "«art. 5bis» read as «art. 5b» and left untranslated", DOC),
    ("check_document.py", "{'_' + m.group(2) if m.group(2) else ''}", "{m.group(2)}",
     "Fedlex anchor «art_42b» in place of «art_42_b»", DOC),
    ("check_document.py", 'v in keys["text"]) for k, v', 'v == keys["text"]) for k, v',
     "an ignore rule's text must be the whole citation", DOC),
    ("check_document.py", 'f"{sr_names[m.group(1)]} " if m.group(1) in sr_names',
     'm.group(0) if m.group(1) in sr_names', "«SR 952.0, Art. 3» not read as the act", DOC),
    ("check_document.py", 'f"{m.group(1)} {sr_names[m.group(2)]}" if m.group(2) in sr_names',
     'm.group(0) if m.group(2) in sr_names', "«Art. 3 SR 952.0» not read as the act", DOC),
    ("check_document.py", 'AN_ART = re.compile(r"(?<![\\wÄÖÜäöü])[an](?=Art\\.)")',
     'AN_ART = re.compile(r"(?<![\\wÄÖÜäöü])[n](?=Art\\.)")', "«aArt.» not read as the former text", DOC),
    ("check_document.py", 'return f"Art. {m.group(2)}{m.group(3) or \'\'} {ab}" if ab else m.group(0)',
     'return m.group(0)', "Fedlex links not read as citations", DOC),
    ("moves.py", "THRESHOLD = 0.7 ", "THRESHOLD = 0.4 ", "provisions sharing boilerplate matched as moved", MOVES),
    ("moves.py", "if r >= threshold and i not in used", "if r > 2 * threshold and i not in used",
     "a moved provision with some rewording not found", MOVES),
    ("thresholds.py", "return (x > lo or (lc and x == lo))", "return (x >= lo or (lc and x == lo))",
     "an open lower bound includes its end", THRESH),
    ("thresholds.py", "and (x < hi or (hc and x == hi))", "and (x <= hi or (hc and x == hi))",
     "an open upper bound includes its end", THRESH),
    ("rng.py", "state = (state + 0x9E3779B97F4A7C15) & MASK", "state = (state + 0x9E3779B97F4A7C17) & MASK",
     "splitmix64 with another increment", RNG),
    ("rng.py", "result = (_rotl((s[1] * 5) & MASK, 7) * 9) & MASK", "result = (_rotl((s[1] * 5) & MASK, 8) * 9) & MASK",
     "xoshiro256** scrambler rotating by 8", RNG),
    ("rng.py", "t = (s[1] << 17) & MASK", "t = (s[1] << 16) & MASK", "xoshiro256** shift of 16", RNG),
    ("rng.py", "limit = MASK - (MASK + 1) % n", "limit = MASK", "below(n) biased (no rejection)", RNG),
    ("consolidate.py", "num = int(base) if base.isdigit()", "num = int(base[0]) if base.isdigit()",
     "paragraph 10 ordered as paragraph 1", CONS),
    ("consolidate.py", "pos = list(parent).index(after) + 1 if after", "pos = list(parent).index(after) if after",
     "an inserted subdivision placed before its predecessor", CONS),
    ("check_steps.py", "if len(q.split()) <= 2 or", "if len(q.split()) <= 99 or",
     "no quotation checked against the steps", STEPS),
    ("doc_score.py", "tp = sum(a and b for a, b in zip(flag_l, flag_t))",
     "tp = sum(a or b for a, b in zip(flag_l, flag_t))", "true positives counted as either flag", SCORE),
    ("check_benchmark.py", 'or f["site"].startswith(case["site"] + "/"))', "or False)",
     "a finding about a subdivision does not count for its article", BENCH),
]


def sandbox():
    d = pathlib.Path(tempfile.mkdtemp(prefix="mutate-tools-"))
    for p in ROOT.iterdir():
        if p.name in COPIED:
            shutil.copytree(p, d / p.name, symlinks=True, ignore=shutil.ignore_patterns("__pycache__"))
        elif p.name != ".git":
            (d / p.name).symlink_to(p)
    return d


def run(box, test):
    cmd, must = test
    r = subprocess.run([sys.executable, "-I", str(box / "tools" / cmd[0])] + cmd[1:], cwd=box,
                       capture_output=True, text=True, timeout=600)
    return r.returncode == 0 and (must is None or must in r.stdout)


def main():
    if "--list" in sys.argv:
        for tool, _, _, meaning, test in MUTATIONS:
            print(f"{tool:<20} {meaning}  [{' '.join(test[0])}]")
        return
    box = sandbox()
    t0, last = time.time(), time.time()
    try:
        for test in {(tuple(m[4][0]), m[4][1]): m[4] for m in MUTATIONS}.values():
            if not run(box, test):
                sys.exit(f"mutate_tools: {' '.join(test[0])} fails without a mutation")
        survived = []
        for k, (tool, old, new, meaning, test) in enumerate(MUTATIONS, 1):
            f = box / "tools" / tool
            text = f.read_text(encoding="utf-8")
            if text.count(old) != 1:
                sys.exit(f"mutate_tools: the text to mutate is not once in tools/{tool}: {old!r}")
            f.write_text(text.replace(old, new), encoding="utf-8")
            try:
                if run(box, test):
                    survived.append(f"{tool}: {meaning}")
            finally:
                f.write_text(text, encoding="utf-8")
            if time.time() - last >= 60 or k == len(MUTATIONS):
                spent = time.time() - t0
                print(f"  {k} of {len(MUTATIONS)} mutations, {spent:.0f} s, about "
                      f"{spent / k * (len(MUTATIONS) - k):.0f} s left, {len(survived)} survived", flush=True)
                last = time.time()
    finally:
        shutil.rmtree(box)
    print(f"mutate_tools: {len(MUTATIONS) - len(survived)} of {len(MUTATIONS)} mutations caught by the tests")
    for s in survived:
        print(f"  survived: {s}")
    sys.exit(1 if survived else 0)


if __name__ == "__main__":
    main()
