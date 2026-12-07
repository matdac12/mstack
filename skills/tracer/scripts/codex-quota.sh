#!/usr/bin/env bash
# Is there enough Codex quota for a review? Reads the usage snapshots Codex
# writes in its local session logs (${CODEX_HOME:-~/.codex}/sessions), so it
# sees this machine's latest Codex call only. Run it on the machine where the
# review will run (Linux machine: ssh <ssh> bash -s < this file).
# Usage: codex-quota.sh
# Prints one line:
#   ok 5h=52% week=26%
#   low 5h=87% week=40% (5h resets 15:53)   5h >= 85% or week >= 90%
#   blocked until 15:53                       last call hit the usage limit
#   unknown (no Codex usage data)             no snapshot in the last 7 days
# Exit 0 ok or unknown, 3 low or blocked, 2 usage.
set -u
[ $# -eq 0 ] || { sed -n '2,13p' "$0"; exit 2; }

dir=${CODEX_HOME:-$HOME/.codex}/sessions
now=${TRACER_NOW:-$(date +%s)}
off=$(date +%z)   # local offset, +HHMM or -HHMM
off_s=$(( (10#${off:1:2} * 3600 + 10#${off:3:2} * 60) * (${off:0:1}1) ))
hhmm() { awk -v t="$1" -v o="$off_s" 'BEGIN { l = (t + o) % 86400; printf "%02d:%02d", int(l / 3600), int(l % 3600 / 60) }'; }

files=$( [ -d "$dir" ] && find "$dir" -name 'rollout-*.jsonl' -mtime -7 -exec ls -t {} + 2>/dev/null | head -20)
[ -n "$files" ] || { echo "unknown (no Codex usage data)"; exit 0; }

# Newest usage-limit error: blocked until the time it names, if still ahead.
err=$(printf '%s\n' "$files" | while IFS= read -r f; do grep -h 'usage_limit_exceeded' "$f"; done |
  sed -n 's/.*try again at \([0-9]\{1,2\}\):\([0-9][0-9]\) \([AP]M\).*"completed_at":\([0-9]*\).*/\4 \1 \2 \3/p' | sort -n | tail -1)
if [ -n "$err" ]; then
  until=$(echo "$err" | awk -v o="$off_s" '{
    h = $2 % 12; if ($4 == "PM") h += 12
    l = $1 + o; u = l - l % 86400 + h * 3600 + $3 * 60
    if (u < l) u += 86400
    print u - o }')
  [ "$until" -gt "$now" ] && { echo "blocked until $(hhmm "$until")"; exit 3; }
fi

# Newest snapshot with numbers (files are newest first).
snap=
for f in $files; do
  snap=$(grep -o '"primary":{"used_percent":[0-9.]*,"window_minutes":[0-9]*,"resets_at":[0-9]*},"secondary":{"used_percent":[0-9.]*,"window_minutes":[0-9]*,"resets_at":[0-9]*}' "$f" | tail -1)
  [ -n "$snap" ] && break
done
[ -n "$snap" ] || { echo "unknown (no Codex usage data)"; exit 0; }

set -- $(echo "$snap" | grep -o '"used_percent":[0-9.]*\|"resets_at":[0-9]*' | cut -d: -f2)
p5=${1%.*}; r5=$2; pw=${3%.*}; rw=$4
[ "$r5" -le "$now" ] && p5=0   # window already reset
[ "$rw" -le "$now" ] && pw=0
if [ "$p5" -ge 85 ] || [ "$pw" -ge 90 ]; then
  echo "low 5h=$p5% week=$pw% (5h resets $(hhmm "$r5"))"; exit 3
fi
echo "ok 5h=$p5% week=$pw%"
