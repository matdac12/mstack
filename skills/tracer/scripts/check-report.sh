#!/usr/bin/env bash
# Check a worker REPORT or a reviewer VERDICT before it is sent.
# Usage: check-report.sh <file | ->            check the message in <file> (- = stdin)
#        check-report.sh --template REPORT|VERDICT   print the format
# The formats are read from worker-rules.md (REPORT) and reviewer-rules.md
# (VERDICT), so the docs stay the one source. Checks: the header line, every
# field present in order with a value, fixed choices (Status, Outcome, pass |
# hits ...), SHAs, and that a clean VERDICT lists no Fix now finding. A REPORT
# whose second line says "Supersedes earlier reports" needs only its header.
# Exit 0 ok, 1 problems (each named), 2 usage.
set -u

here=$(cd "$(dirname "$0")/.." && pwd)
usage() { sed -n '2,10p' "$0"; exit 2; }

template() { # $1 = REPORT | VERDICT: the fenced block that starts with "$1 <ISSUE-ID>"
  local doc
  case $1 in REPORT) doc=$here/worker-rules.md ;; VERDICT) doc=$here/reviewer-rules.md ;; *) return 1 ;; esac
  [ -f "$doc" ] || { echo "missing $doc" >&2; return 1; }
  tr -d '\r' < "$doc" | awk -v h="$1 <ISSUE-ID>" '
    $0 == h { on = 1 }
    on && /^```/ { exit }
    on { print }'
}

[ $# -ge 1 ] || usage
if [ "$1" = "--template" ]; then
  [ $# -eq 2 ] || usage
  t=$(template "$2") && [ -n "$t" ] || usage
  printf '%s\n' "$t"; exit 0
fi
[ $# -eq 1 ] || usage
if [ "$1" = "-" ]; then msg=$(cat); else [ -f "$1" ] || { echo "no such file: $1"; exit 2; }; msg=$(cat "$1"); fi
msg=$(printf '%s\n' "$msg" | tr -d '\r' | sed '/./,$!d')

header=$(printf '%s\n' "$msg" | head -n 1)
kind=${header%% *}
case $kind in REPORT|VERDICT) ;; *) echo "problem: first line must be 'REPORT <ISSUE-ID>' or 'VERDICT <ISSUE-ID>', found: $header"; exit 1 ;; esac
[[ $header =~ ^(REPORT|VERDICT)\ [A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || { echo "problem: header must be '$kind <ISSUE-ID>' and nothing else, found: $header"; exit 1; }
if [ "$kind" = REPORT ] && printf '%s\n' "$msg" | sed -n '2p' | grep -qiE '^(- )?supersedes earlier reports'; then
  echo "ok: $header (supersedes earlier reports)"; exit 0
fi
tpl=$(template "$kind") || exit 2
[ -n "$tpl" ] || { echo "no $kind template found in the docs"; exit 2; }

printf '%s\n' "$msg" | TPL=$tpl KIND=$kind awk '
  function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
  function bad(s) { print "problem: " s; n++ }
  BEGIN {
    kind = ENVIRON["KIND"]; nt = split(ENVIRON["TPL"], tl, "\n")
    for (i = 2; i <= nt; i++) {
      if (tl[i] !~ /^- [^:]+:/) continue
      lab = substr(tl[i], 3, index(tl[i], ":") - 3)
      f[++nf] = lab; spec[lab] = trim(substr(tl[i], index(tl[i], ":") + 1))
    }
  }
  /^- [^:]+:/ {
    lab = substr($0, 3, index($0, ":") - 3); cur = ""
    if (!(lab in val)) { val[lab] = trim(substr($0, index($0, ":") + 1)); pos[lab] = NR; cur = lab }
    next
  }
  # Indented lines under an empty field are its value, only where the template
  # allows several lines ("one line each", "list", "lines", "steps"), such as Backlog.
  /^[ \t]+[^ \t]/ { if (cur != "" && val[cur] == "" && spec[cur] ~ /one line each|list|lines|steps/) val[cur] = trim($0); next }
  { cur = "" }
  END {
    last = 0
    for (i = 1; i <= nf; i++) {
      lab = f[i]
      if (!(lab in val)) { bad("missing field \"- " lab ":\""); continue }
      if (val[lab] == "") { bad("empty field \"" lab "\""); continue }
      if (pos[lab] < last) bad("field \"" lab "\" is out of order")
      last = pos[lab]
      # Fixed choices: every alternative of the template value starts with a literal word.
      na = split(spec[lab], alt, / \| /); fixed = 1; ok = 0; list = ""
      for (j = 1; j <= na; j++) {
        w = alt[j]; sub(/ *\(.*$/, "", w); w = trim(w)
        if (w == "" || w ~ /^</) fixed = 0
        list = list (j > 1 ? " | " : "") w
        if (index(val[lab], w) == 1) { c = substr(val[lab], length(w) + 1, 1); if (c == "" || c ~ /[ (,;:.]/) ok = 1 }
      }
      if (fixed && !ok) bad("\"" lab "\" must start with one of: " list)
    }
    if (kind == "REPORT" && ("Branch" in val)) {
      if (!match(val["Branch"], /@ [0-9a-f]+/) || RLENGTH < 9) bad("\"Branch\" needs \"<branch> @ <commit SHA>\"")
      if (val["Branch"] !~ /worktree clean: (yes|no)/) bad("\"Branch\" needs \"worktree clean: yes | no\"")
    }
    if (kind == "VERDICT") {
      r = val["Reviewed SHA"]
      if (("Reviewed SHA" in val) && (r !~ /^[0-9a-f]+$/ || length(r) < 7 || length(r) > 40)) bad("\"Reviewed SHA\" must be a 7-40 character hex SHA")
      a = tolower(val["Fix now"])
      if (val["Outcome"] == "clean" && a != "none" && a !~ /^0([^0-9]|$)/) bad("Outcome is clean but Fix now lists findings")
      if (val["Outcome"] == "fix-now" && (a == "none" || a ~ /^0([^0-9]|$)/)) bad("Outcome is fix-now but Fix now is none")
    }
    exit n > 0
  }' || exit 1
echo "ok: $header"
