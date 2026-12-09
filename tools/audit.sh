#!/usr/bin/env bash
# Checks that every claim in the library is a real proof. Run from anywhere.
#   * no `sorry`, `admit`, `native_decide`, or new `axiom` in the Lean sources;
#   * every theorem depends only on Lean's standard axioms;
#   * the statute texts under sources/ stay below 10 MB.
set -euo pipefail
cd "$(dirname "$0")/.."
status=0

if grep -rnE '\b(sorry|admit|native_decide)\b|^\s*axiom\s' --include='*.lean' SwissLaw SwissLaw.lean \
     | grep -v '^\s*--'; then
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
exit $status
