#!/usr/bin/env bash
# Prints the exact text of the three review messages, so nothing gets added
# to them from memory (merge.md, Review).
# Usage:
#   review-msg.sh brief                               the Review thread brief; fill every <...>
#   review-msg.sh fix <review thread id>              pointer sent to the worker
#   review-msg.sh recheck <old SHA> <new SHA> [rejected numbers and reasons]
# Send the fix and recheck output word for word. Exit 2 on usage.
set -euo pipefail

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

case "${1:-}" in
  brief)
    cat <<'EOF'
Review <ISSUE-ID> in the <project> repo: branch `<branch>`, range `<defaultBranch>...<branch>`, base <SHA>, reviewed SHA <SHA>.
First step: read ~/.claude/skills/tracer/reviewer-rules.md and follow it.

Report: your last act is one VERDICT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (reviewer-rules.md, Verdict).

Intent: <one paragraph>
Docs touched: <paths | none>
Invariants backed by constraints, contracts or tests: <list>
Owns: <files the branch may change>
Repo: <personal | client>
Scale: <who uses it, how many users, records or messages a day, from private notes>
Stage: <before production, test data only | production with real data>
EOF
    ;;
  fix)
    [ $# -eq 2 ] || usage
    printf '%s\n' "Read review thread $2 (t3_thread_read, view messages): fix its Fix now findings test-first, push back with evidence on any you think wrong, then report with the new SHA (worker-rules.md, Review findings)."
    ;;
  recheck)
    [ $# -ge 3 ] || usage
    old=$2; new=$3; shift 3
    printf '%s\n' "Recheck (reviewer-rules.md, Recheck): old SHA $old, new SHA $new. Rejected by the worker: ${*:-none}."
    ;;
  *) usage ;;
esac
