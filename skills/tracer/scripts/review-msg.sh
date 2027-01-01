#!/usr/bin/env bash
# Prints the exact text of the three review messages, so nothing gets added
# to them from memory (merge.md, Review).
# Usage:
#   review-msg.sh brief                               the Review thread brief; fill every <...>
#   review-msg.sh fix <review thread id> [decision]   pointer sent to the worker, plus one line
#   review-msg.sh recheck <old SHA> <new SHA> [rejected numbers and reasons]
#   review-msg.sh milestone                           description of the Nice to have milestone
# Send the fix and recheck output word for word. Exit 2 on usage.
set -euo pipefail

usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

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
    [ $# -eq 2 ] || [ $# -eq 3 ] || usage
    case "${3:-}" in *$'\n'*) echo "the decision must be one line" >&2; exit 2 ;; esac
    printf '%s\n' "Read review thread $2 (t3_thread_read, view messages): fix its Fix now findings test-first, push back with evidence on any you think wrong, then report with the new SHA (worker-rules.md, Review findings)."
    [ -z "${3:-}" ] || printf 'Decision: %s\n' "$3"
    ;;
  recheck)
    [ $# -ge 3 ] || usage
    old=$2; new=$3; shift 3
    printf '%s\n' "Recheck (reviewer-rules.md, Recheck): old SHA $old, new SHA $new. Rejected by the worker: ${*:-none}."
    ;;
  milestone)
    cat <<'EOF'
Findings from code reviews that are real but not urgent at today's scale: hardening, performance with headroom, old bugs found nearby, missing edge-case tests, cleanup. One issue per task or area, its findings as a checklist, linked to the task that found them.
Rules for agents: search before filing and add to a matching open issue instead of opening a duplicate. Keep it simple: group what belongs together. Pick the smallest item that still matters; it goes through the normal flow (branch, review, merge). Close an item that no longer applies with a one-line reason.
EOF
    ;;
  *) usage ;;
esac
