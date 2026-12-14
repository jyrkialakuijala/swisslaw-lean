#!/usr/bin/env bash
# Checks that every claim in the library is a real proof. Run from anywhere.
#   * no `sorry`, `admit`, `native_decide`, or new `axiom` in the Lean sources;
#   * every theorem depends only on Lean's standard axioms;
#   * the statute texts under sources/ stay below 10 MB and match sources/manifest.json;
#   * every «…» quotation in the hand-written modules is in the source texts, and in the
#     text of a step the module's in-force theorems name (tools/check_steps.py);
#   * every module is imported by a root, so nothing silently goes unbuilt.
set -euo pipefail
cd "$(dirname "$0")/.."
status=0

if ! python3 -I - <<'PY'
import pathlib, re, sys

pat = re.compile(r"\b(sorry|admit|native_decide)\b|^\s*axiom\s", re.M)

def strip_comments(s):
    out = []
    i, n, depth = 0, len(s), 0
    in_str = False
    while i < n:
        c = s[i]
        if depth > 0:
            if s[i:i+2] == "/-":
                depth += 1; i += 2; continue
            if s[i:i+2] == "-/":
                depth -= 1; i += 2; continue
            if c == "\n":
                out.append("\n")
            i += 1
        elif in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(s[i+1]); i += 2; continue
            if c == '"':
                in_str = False
            i += 1
        else:
            if s[i:i+2] == "--":
                while i < n and s[i] != "\n":
                    i += 1
            elif s[i:i+2] == "/-":
                depth += 1; i += 2
            else:
                if c == '"':
                    in_str = True
                out.append(c); i += 1
    return "".join(out)

bad = False
for p in sorted([pathlib.Path("SwissLaw.lean"), *pathlib.Path("SwissLaw").rglob("*.lean")]):
    stripped = strip_comments(p.read_text(encoding="utf-8"))
    for m in pat.finditer(stripped):
        line = stripped[:m.start()].count("\n") + 1
        print(f"{p}:{line}: {m.group(0).strip()}")
        bad = True
sys.exit(1 if bad else 0)
PY
then
  echo "audit: forbidden construct found (above)" >&2
  status=1
fi

out=$(lake env lean tools/AuditAxioms.lean 2>&1) || true
echo "$out"
if ! grep -q 'standard axioms only' <<<"$out"; then
  echo "audit: axiom check failed" >&2
  status=1
fi

limit=$((10 * 1024 * 1024))
size=$(du -sb sources | cut -f1)
if (( size > limit )); then
  echo "audit: sources/ is $size bytes, above the 10 MB limit" >&2
  status=1
else
  echo "audit: sources/ is $size bytes (limit $limit)"
fi
python3 -I tools/results.py --check || status=1
python3 -I tools/check_quotes.py | tail -1
python3 -I tools/check_quotes.py > /dev/null || { echo "audit: quotation not found (run tools/check_quotes.py)" >&2; status=1; }
python3 -I tools/check_steps.py | tail -1
python3 -I tools/check_steps.py > /dev/null || { echo "audit: a module quotes a step its theorems do not name (run tools/check_steps.py)" >&2; status=1; }
python3 -I tools/check_steps.py --selftest > /dev/null || { echo "audit: tools/check_steps.py --selftest failed" >&2; status=1; }
python3 -I tools/moves.py --selftest > /dev/null || { echo "audit: tools/moves.py --selftest failed" >&2; status=1; }
python3 -I tools/thresholds.py --selftest > /dev/null || { echo "audit: tools/thresholds.py --selftest failed" >&2; status=1; }
python3 -I tools/rng.py --selftest > /dev/null || { echo "audit: tools/rng.py --selftest failed" >&2; status=1; }
python3 -I tools/worked_examples.py > /dev/null || { echo "audit: tools/worked_examples.py failed (a definition without a worked example, or the list to shrink)" >&2; status=1; }
python3 -I tools/lint.py > /dev/null || { echo "audit: tools/lint.py failed (an unused hypothesis, or an unused definition not on the list)" >&2; status=1; }
python3 -I tools/golden_examples.py > /dev/null || { echo "audit: tools/golden_examples.py failed (a worked example's figure changed, or is new: --update and say why in CHANGELOG.md)" >&2; status=1; }
python3 -I tools/proposals.py --selftest > /dev/null || { echo "audit: tools/proposals.py --selftest failed" >&2; status=1; }
python3 -I tools/readings.py --selftest > /dev/null || { echo "audit: tools/readings.py --selftest failed" >&2; status=1; }
python3 -I tools/doc_score.py --selftest > /dev/null || { echo "audit: tools/doc_score.py --selftest failed" >&2; status=1; }
python3 -I tools/consolidate.py --selftest > /dev/null || { echo "audit: tools/consolidate.py --selftest failed" >&2; status=1; }

# Every module must be reachable from a root (SwissLaw.lean, Gen.lean, Gen/Dated.lean, Gen/Historical.lean, Gen/Findings.lean).
missing=$(find SwissLaw -name '*.lean' | sed 's#\.lean$##; s#/#.#g' | sort | while read -r m; do
  case "$m" in SwissLaw.Gen.Findings) continue;; esac
  grep -qx "import $m" SwissLaw.lean SwissLaw/Gen.lean SwissLaw/Gen/Dated.lean SwissLaw/Gen/Historical.lean || echo "$m"
done)
if [ -n "$missing" ]; then
  echo "audit: modules not imported by any root:" $missing >&2
  status=1
else
  echo "audit: every module is imported by a root"
fi
exit $status
