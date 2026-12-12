"""The slowest declarations of the library, with the time Lean spends on each (ROADMAP 185).

Runs `lean --json -Dprofiler=true` on every module, in parallel, and keeps the profiler's
messages above a threshold («type checking took 390ms», «elaboration took …»). Each is placed
at the declaration that starts at or before the line Lean reports. Kernel checking of
`decide +kernel` proofs over the generated acts is the usual cost.

  python3 -I tools/slow_theorems.py [--threshold MS] [--top N] [--csv FILE]

Timings differ from run to run and machine to machine, so nothing is written into the
repository; --csv writes elsewhere. Needs a built library (lake build).
"""
import argparse, concurrent.futures as cf, csv, json, os, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LAKE = pathlib.Path.home() / ".elan" / "bin" / "lake"
TOOK = re.compile(r"^(.+?) took ([\d.]+)(ms|s)\s*$")
DECL = re.compile(r"^\s*(?:@\[[^\]]*\]\s*)?(?:private |protected |noncomputable )*"
                  r"(theorem|lemma|def|abbrev|instance|example|structure|inductive)\b\s*([^\s:({\[]*)")


def profile(path, threshold):
    r = subprocess.run([str(LAKE), "env", "lean", "--json", "-Dprofiler=true", f"-Dprofiler.threshold={threshold}",
                        str(path)], cwd=ROOT, capture_output=True, text=True)
    lines = path.read_text(encoding="utf-8").splitlines()
    out = []
    for raw in r.stdout.splitlines():
        if not raw.startswith("{"):
            continue
        m = json.loads(raw)
        t = TOOK.match(m.get("data", "").strip())
        if not t or not m.get("pos"):
            continue
        ms = float(t.group(2)) * (1000 if t.group(3) == "s" else 1)
        line = m["pos"]["line"]
        # Lean reports a declaration's steps at its start (the docstring or attribute, if any) and a
        # tactic's at the tactic: look forward from a docstring or attribute, backward otherwise.
        kind, name, k0 = "", "", min(line, len(lines)) - 1
        ahead = lines[k0].lstrip().startswith(("/--", "@[")) if k0 >= 0 else False
        start = k0
        if ahead and lines[k0].lstrip().startswith("/--"):
            while start < len(lines) - 1 and "-/" not in lines[start]:
                start += 1
            start += 1
        for k in (range(start, min(len(lines), start + 40)) if ahead else range(k0, -1, -1)):
            d = DECL.match(lines[k])
            if d:
                kind, name = d.group(1), d.group(2) or "(anonymous)"
                break
        out.append((str(path.relative_to(ROOT)), line, kind, name, t.group(1), round(ms)))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--threshold", type=int, default=500, help="milliseconds (default 500)")
    ap.add_argument("--top", type=int, default=25)
    ap.add_argument("--csv", type=pathlib.Path)
    ap.add_argument("files", nargs="*", type=pathlib.Path)
    a = ap.parse_args()
    if a.csv and a.csv.resolve().is_relative_to(ROOT):
        sys.exit("slow_theorems: timings change from run to run; write the CSV outside the repository")
    files = [ROOT / f for f in a.files] or sorted((ROOT / "SwissLaw").rglob("*.lean"))
    rows = []
    with cf.ThreadPoolExecutor(max_workers=max(1, (os.cpu_count() or 2) // 2)) as ex:
        for res in ex.map(lambda p: profile(p, a.threshold), files):
            rows += res
    rows.sort(key=lambda r: -r[5])
    for r in rows[:a.top]:
        print(f"{r[5]:>7} ms  {r[4]:<16} {r[2]} {r[3]}  ({r[0]}:{r[1]})")
    total = sum(r[5] for r in rows)
    print(f"slow_theorems: {len(files)} modules, {len(rows)} steps over {a.threshold} ms, {total / 1000:.0f} s in all")
    if a.csv:
        with open(a.csv, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["file", "line", "kind", "name", "step", "ms"])
            w.writerows(rows)


if __name__ == "__main__":
    main()
