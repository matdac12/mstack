#!/usr/bin/env bash
# Run a verbose test or build command, save full output to ~/.t3/logs/, and
# print only the compact summary (preserving exit code, skipped/warn alerts,
# and failure tracebacks). Works identically on Windows Git Bash and Linux.
# Usage: run-quiet.sh <command> [args...]
# Exit: exact exit code of <command> (2 on usage error).
set -u

[ $# -gt 0 ] || { echo "usage: run-quiet.sh <command> [args...]"; exit 2; }

log_dir="$HOME/.t3/logs"
mkdir -p "$log_dir"
find "$log_dir" -maxdepth 1 -name 'run-*.log' -mtime +7 -delete 2>/dev/null || true
log="$log_dir/run-$(date +%Y%m%d-%H%M%S)-$$.log"

"$@" >"$log" 2>&1
rc=$?

total=$(wc -l < "$log" | tr -d ' ')
echo "exit=$rc ($total lines, log: $log)"

if [ "$rc" -eq 0 ]; then
  if [ "$total" -le 30 ]; then
    cat "$log"
  else
    head_n=$((total - 20))
    alerts=$(head -n "$head_n" "$log" | grep -inE '\b(skip|skipped|xfail|warn|warning|denied|error|fail|failed)\b' | head -n 15 || true)
    if [ -n "$alerts" ]; then
      echo "--- alerts (before tail, up to 15) ---"
      printf '%s\n' "$alerts"
    fi
    echo "--- tail (last 20 lines) ---"
    tail -n 20 "$log"
  fi
else
  if [ "$total" -le 120 ]; then
    cat "$log"
  else
    echo "--- tail (last 120 lines; read full log if earlier context needed) ---"
    tail -n 120 "$log"
  fi
fi

exit "$rc"
