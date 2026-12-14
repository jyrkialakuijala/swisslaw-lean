#!/usr/bin/env python3
"""Unused hypotheses and unused definitions (ROADMAP 184).

Runs tools/Lint.lean on the built library, which reports for the hand-written modules:

* a hypothesis of a theorem that its proof term never mentions (Lean's own linter is
  syntactic and silent on `_h` and on a hypothesis automation had at hand). A proof by
  `omega` or `simp_all` mentions every hypothesis in context, needed or not, so those are
  not caught;
* a definition that no other declaration refers to.

A definition is used if code names it (comments and strings removed): a worked example, a
`#guard`, another module, or the command-line tools (tools/*.lean, docs/calc.js do not count:
they transcribe). The unused ones are listed in data/unused-definitions.txt, which may only
shrink, like data/worked-examples-missing.txt. Any unused hypothesis fails the check.

  python3 -I tools/lint.py            check (needs: lake build)
  python3 -I tools/lint.py --update   rewrite the list
"""
import argparse, os, pathlib, re, shutil, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LIST = ROOT / "data" / "unused-definitions.txt"
COMMENT = re.compile(r"/-.*?-/|--[^\n]*|\"(?:[^\"\\]|\\.)*\"", re.S)


def lean_report():
    lake = shutil.which("lake") or str(pathlib.Path.home() / ".elan" / "bin" / "lake")
    r = subprocess.run([lake, "env", "lean", "--run", "tools/Lint.lean"], cwd=ROOT,
                       capture_output=True, text=True, timeout=1200)
    if r.returncode != 0:
        sys.exit("lint: tools/Lint.lean failed:\n" + r.stderr[-2000:] + r.stdout[-2000:])
    return [l.split() for l in r.stdout.splitlines() if l.strip()]


def code_words():
    """How often each identifier occurs in code (comments and strings removed)."""
    count = {}
    files = list((ROOT / "SwissLaw").rglob("*.lean")) + list((ROOT / "tools").glob("*.lean"))
    for f in files:
        if f.name == "Lint.lean":
            continue
        for w in re.findall(r"[\w.']+", COMMENT.sub(" ", f.read_text(encoding="utf-8"))):
            for part in {w, w.split(".")[-1]}:
                count[part] = count.get(part, 0) + 1
    return count


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--update", action="store_true")
    args = ap.parse_args()
    rows = lean_report()
    hyps = [r for r in rows if r[0] == "hyp"]
    words = code_words()
    # The definition itself is one occurrence of its name; a use is a second one.
    unused = sorted(f"{r[1]} ({r[2]})" for r in rows if r[0] == "def" and words.get(r[1].split(".")[-1], 0) <= 1)
    for h in hyps:
        print(f"lint: {h[1]}: hypothesis {h[2]} is not used by the proof ({h[3]})")
    if args.update:
        LIST.write_text("# Definitions nothing refers to (tools/lint.py). The list may only shrink.\n"
                        + "".join(u + "\n" for u in unused), encoding="utf-8")
        print(f"lint: {LIST.relative_to(ROOT)} written, {len(unused)} definitions")
        sys.exit(1 if hyps else 0)
    listed = [l for l in LIST.read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")]
    new = sorted(set(unused) - set(listed))
    gone = sorted(set(listed) - set(unused))
    for u in new:
        print(f"lint: {u}: defined but never used (use it in a rule or a worked example, or remove it)")
    for u in gone:
        print(f"lint: {u}: now used or removed; shrink the list (--update)")
    print(f"lint: {len(hyps)} unused hypotheses; {len(unused)} unused definitions, all listed"
          if not new and not gone else f"lint: {len(new)} new unused, {len(gone)} to drop from the list")
    sys.exit(1 if hyps or new or gone else 0)


if __name__ == "__main__":
    main()
