#!/bin/sh
# Rehearse the roll-over (tools/rollover.py) before its date, in a copy of the tree.
#
#   tools/rehearse.sh /path/to/an/empty/place
#
# Makes a git worktree of the commit checked out here (uncommitted changes are not in it),
# copies the cache and the build into it, applies the roll-over there and runs every step
# of tools/pipeline.sh and the build, going on after a failure. What fails is the list of
# work the day will bring; this tree is not touched. Remove the copy afterwards with
#   git worktree remove --force /path/to/the/place
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
copy="${1:?usage: tools/rehearse.sh /path/to/an/empty/place}"
git -C "$here" worktree add --detach "$copy" HEAD > /dev/null || exit 1
cp -r "$here/.cache" "$copy/.cache"
[ -d "$here/.lake" ] && cp -r --reflink=auto "$here/.lake" "$copy/.lake"
cd "$copy" || exit 1
python3 -I tools/rollover.py --apply --rehearse || exit 1
start=$(date +%s); failed=0; n=0
# One line per step of the pipeline; its loop over the acts (the source texts) is joined into one.
sed 's/  *#.*//' tools/pipeline.sh | awk '
  /^for /  { loop = $0; next }
  loop != "" { loop = loop " " $0 (/^done/ ? "" : ";"); if (/^done/) { print loop; loop = "" } next }
  /^(python3|node) / { print }' > .rehearsal-steps
total=$(wc -l < .rehearsal-steps)
while read -r cmd; do
  n=$((n + 1))
  if out=$(sh -c "$cmd" 2>&1); then
    echo "rehearse: $n of $total, $(( $(date +%s) - start )) s: ok    $cmd"
  else
    failed=$((failed + 1))
    echo "rehearse: $n of $total, $(( $(date +%s) - start )) s: FAILS $cmd"
    echo "$out" | tail -8 | cut -c1-400 | sed 's/^/    /'
  fi
done < .rehearsal-steps
rm -f .rehearsal-steps
echo "rehearse: lake build (the first error lines of each module that fails)"
lake build 2>&1 | grep -E '^(error|✖)' | cut -c1-300 | sort | uniq -c | sort -rn | head -80
echo "rehearse: the checks of tools/audit.sh that read the modules"
python3 -I tools/check_quotes.py 2>&1 | tail -12 | cut -c1-300
python3 -I tools/check_steps.py 2>&1 | tail -12 | cut -c1-300
echo "rehearse: $failed of $total pipeline steps fail; the copy is $copy"
