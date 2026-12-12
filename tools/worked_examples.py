"""Every definition reached by a worked example (ROADMAP 178).

A worked example is an `example`, `#guard` or `#eval` with concrete figures. A definition is
reached if an example names it, or names a definition whose body reaches it (so a helper is
covered by the examples of the rule that uses it). Theorems do not count: they state
properties, not figures a reader can check against the statute.

The definitions not reached are listed in data/worked-examples-missing.txt. The check fails on
a definition missing from that list (a new rule without an example) and on a listed one that an
example now reaches (shrink the list with --update). The list can only get shorter.

  python3 -I tools/worked_examples.py            check
  python3 -I tools/worked_examples.py --update   rewrite the list
"""
import argparse, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MISSING = ROOT / "data" / "worked-examples-missing.txt"
DEF = re.compile(r"^(?:private |protected |noncomputable )*(?:def|abbrev) ([\w.']+)", re.M)
BLOCK_END = re.compile(r"\n\s*\n|\n(?=\S)")   # a blank line, or a line starting at column 0


def scan():
    defs, bodies, examples = {}, {}, []
    for f in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in f.relative_to(ROOT).parts:
            continue
        t = f.read_text(encoding="utf-8")
        ns = re.findall(r"^namespace ([\w.]+)", t, re.M)
        rel = str(f.relative_to(ROOT))
        for m in DEF.finditer(t):
            name = m.group(1)
            key = f"{rel} {name}"
            end = BLOCK_END.search(t, m.end())
            defs[key] = name.split(".")[-1]
            bodies[key] = t[m.end(): end.start() if end else len(t)]
        for m in re.finditer(r"^(?:example|#guard|#eval)\b", t, re.M):
            end = BLOCK_END.search(t, m.end())
            examples.append(t[m.end(): end.start() if end else len(t)])
    return defs, bodies, examples


def mentions(text, short):
    return re.search(r"(?<![\w'])" + re.escape(short) + r"(?![\w'])", text) is not None


def reached():
    defs, bodies, examples = scan()
    ex = "\n".join(examples)
    by_short = {}
    for k, s in defs.items():
        by_short.setdefault(s, []).append(k)
    seen = {k for k, s in defs.items() if mentions(ex, s)}
    todo = list(seen)
    while todo:
        k = todo.pop()
        for w in set(re.findall(r"[A-Za-z_][\w']*", bodies[k])):
            for k2 in by_short.get(w, []):
                if k2 not in seen:
                    seen.add(k2)
                    todo.append(k2)
    return sorted(defs), seen


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--update", action="store_true")
    a = ap.parse_args()
    keys, seen = reached()
    missing = [k for k in keys if k not in seen]
    if a.update:
        MISSING.write_text("# Definitions no worked example reaches (tools/worked_examples.py). Shrink only.\n" +
                           "\n".join(missing) + "\n", encoding="utf-8")
        print(f"worked_examples: {MISSING.relative_to(ROOT)} written, {len(missing)} definitions")
        return
    listed = {l for l in MISSING.read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")}
    new = [k for k in missing if k not in listed]
    done = sorted(listed - set(missing))
    for k in new:
        print(f"  no worked example reaches {k}")
    for k in done:
        print(f"  now reached (remove from the list): {k}")
    print(f"worked_examples: {len(seen)} of {len(keys)} definitions reached by a worked example; "
          f"{len(missing)} listed as missing" + (f"; {len(new)} new without one" if new else "") +
          (f"; {len(done)} to remove from the list" if done else ""))
    sys.exit(1 if new or done else 0)


if __name__ == "__main__":
    main()
