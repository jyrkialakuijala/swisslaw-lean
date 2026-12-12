#!/usr/bin/env python3
"""The generated files do not depend on Python's hash seed.

  python3 -I tools/check_determinism.py

Runs tools/pipeline.sh twice, with PYTHONHASHSEED 1 and 2, and compares every file it
writes under docs/data, results and SwissLaw/Gen. A difference means some output follows
the iteration order of a set (sort it): the committed files would then change from run to
run without any change in the law. It takes two pipeline runs (a few minutes), so it
is not part of the routine check.
"""
import hashlib, os, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIRS = ["docs/data", "results", "SwissLaw/Gen"]


def snapshot():
    return {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
            for d in DIRS for p in sorted((ROOT / d).rglob("*")) if p.is_file()}


def run(seed):
    env = dict(os.environ, PYTHONHASHSEED=str(seed))
    subprocess.run(["bash", "tools/pipeline.sh"], cwd=ROOT, env=env, check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return snapshot()


def main():
    a, b = run(1), run(2)
    differ = sorted(k for k in a.keys() | b.keys() if a.get(k) != b.get(k))
    for k in differ:
        print(f"check_determinism: {k} differs between hash seeds")
    print(f"check_determinism: {len(a)} generated files, {len(differ)} depend on the hash seed")
    sys.exit(1 if differ else 0)


if __name__ == "__main__":
    main()
