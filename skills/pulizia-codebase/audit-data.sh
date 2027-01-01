#!/usr/bin/env bash
# Raw numbers for the setup audit (audit.md, steps 2 and 3). Changes nothing itself.
#   audit-data.sh checks <repo> "<name>=<command>"...
#     Runs each command once in <repo>, one at a time, and prints a table row:
#     time and exit code. Confirm first that none can reach a live service.
#   audit-data.sh history <repo> [<since>]       (default: 3 months ago)
#     Commits on HEAD since then: total, reverts, fix commits (by subject, so a
#     lower bound), and the files fix commits touch most.
# Exit 0 done (a red check is a result, not an error), 2 usage.
set -uo pipefail

usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
[ $# -ge 2 ] || usage
cmd=$1; repo=$2; shift 2
git -C "$repo" rev-parse -q --verify HEAD >/dev/null || { echo "not a repo: $repo" >&2; exit 2; }

case "$cmd" in
checks)
  [ $# -gt 0 ] || usage
  for c in "$@"; do case "$c" in ?*=?*) ;; *) usage ;; esac; done
  log=$(mktemp); trap 'rm -f "$log"' EXIT
  echo "| Check | Time | Exit |"; echo "| --- | --- | --- |"
  for c in "$@"; do
    start=$(date +%s)
    (cd "$repo" && bash -c "${c#*=}") >"$log" 2>&1 </dev/null; code=$?
    echo "| ${c%%=*} | $(( $(date +%s) - start ))s | $code |"
    [ "$code" = 0 ] || tail -n 5 "$log" | sed 's/^/    /' >&2
  done
  ;;
history)
  [ $# -le 1 ] || usage
  since=${1:-3 months ago}
  list() { git -C "$repo" log --no-merges --since="$since" --format='%h %ad %s' --date=short -i -E "$@"; }
  reverts=$(list --grep='^revert')
  fixes=$(git -C "$repo" log --no-merges --since="$since" --format='%h %ad %s' --date=short |
    grep -iE '^[^ ]+ [^ ]+ ([a-z]+-[0-9]+:? )?(fix|hotfix|bugfix|corregg|corrett|correzion|sistema)' || true)
  count() { [ -z "$1" ] && echo 0 || printf '%s\n' "$1" | wc -l | tr -d ' '; }
  echo "since $since: $(git -C "$repo" rev-list --no-merges --count --since="$since" HEAD) commits, $(count "$reverts") reverts, $(count "$fixes") fix commits"
  [ -z "$reverts" ] || printf '\nReverts\n%s\n' "$reverts"
  [ -z "$fixes" ] || {
    printf '\nFix commits\n%s\n\nFiles they touch most\n' "$fixes"
    printf '%s\n' "$fixes" | cut -d' ' -f1 | while read -r s; do
      git -C "$repo" show --format= --name-only "$s"; done | sort | uniq -c | sort -rn | awk '$1 > 1' | head -15
  }
  ;;
*) usage ;;
esac
