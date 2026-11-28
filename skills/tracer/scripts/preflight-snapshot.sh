#!/usr/bin/env bash
# Compact read-only state snapshot for Tracer preflight and handoff pickup.
# Usage: preflight-snapshot.sh [<repo-root>] [--ssh <ssh> <remote-root>]
# Exit 0 ok, 1 not a repo / error, 2 usage.
set -u

repo_arg="."
ssh_host=""
remote_root=""

if [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; then
  repo_arg=$1; shift
fi
while [ $# -gt 0 ]; do
  case "$1" in
    --ssh)
      [ $# -ge 3 ] || { echo "usage: preflight-snapshot.sh [<repo-root>] [--ssh <ssh> <remote-root>]"; exit 2; }
      ssh_host=$2; remote_root=$3; shift 3
      ;;
    *)
      echo "usage: preflight-snapshot.sh [<repo-root>] [--ssh <ssh> <remote-root>]"; exit 2
      ;;
  esac
done

repo=$(git -C "$repo_arg" rev-parse --show-toplevel 2>/dev/null) || { echo "error: not a git repo: $repo_arg"; exit 1; }
git_dir=$(git -C "$repo" rev-parse --path-format=absolute --git-dir 2>/dev/null)
common_dir=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
main_root=$(dirname "$common_dir")
checkout_kind="worktree"
[ "$git_dir" = "$common_dir" ] && checkout_kind="main"

repo_kind="client"
umbrella="no"
if [ -f "$main_root/tools.json" ]; then
  repo_kind="personal"; umbrella="yes"
elif [ -f "$(dirname "$main_root")/tools.json" ]; then
  repo_kind="personal"
fi

default=${TRACER_DEFAULT:-$(git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)}
default=${default#origin/}
default_note=""
if [ -z "$default" ]; then
  default="main"; default_note=" (fallback)"
fi

head_branch=$(git -C "$repo" symbolic-ref --short HEAD 2>/dev/null || echo "DETACHED")
head_sha=$(git -C "$repo" rev-parse --short=7 HEAD 2>/dev/null || echo "none")
origin_url=$(git -C "$repo" remote get-url origin 2>/dev/null || echo "none")

tracked_dirty=$(git -C "$repo" status --porcelain --untracked-files=no 2>/dev/null | wc -l | tr -d ' ')
untracked_cnt=$(git -C "$repo" status --porcelain 2>/dev/null | grep -c '^??' || true)

echo "repo: $repo ($checkout_kind, $repo_kind, umbrella=$umbrella)"
echo "origin: $origin_url"
echo "branch: $head_branch @ $head_sha | default: $default$default_note | dirty: tracked=$tracked_dirty untracked=$untracked_cnt"

if git -C "$repo" rev-parse -q --verify "refs/remotes/origin/$default" >/dev/null 2>&1; then
  unpushed_cnt=$(git -C "$repo" rev-list --count "origin/$default..$default" 2>/dev/null || echo 0)
  echo "unpushed($default): $unpushed_cnt"
  if [ "$unpushed_cnt" -gt 0 ]; then
    git -C "$repo" log --oneline -n 8 "origin/$default..$default" 2>/dev/null | sed 's/^/  /'
  fi
else
  echo "unpushed($default): unknown (no origin/$default)"
fi

proj_keys=$(git -C "$repo" config --get tracer.projectKeys 2>/dev/null || true)
drop_db=$(git -C "$repo" config --get tracer.dropDbCommand 2>/dev/null || true)
scratch_prefix=$(git -C "$repo" config --get tracer.scratchDbPrefix 2>/dev/null || true)
echo "config: projectKeys=${proj_keys:-UNSET} | dropDb=$([ -n "$drop_db" ] && echo set || echo unset) | scratchPrefix=${scratch_prefix:-unset}"

unmerged=$(git -C "$repo" branch --no-merged "$default" --format='%(refname:short)' 2>/dev/null | grep -vxF "$default" | tr '\n' ' ' | sed 's/ $//')
echo "unmerged: ${unmerged:-none}"

wt_lines=$(git -C "$repo" worktree list --porcelain 2>/dev/null | awk '
  /^worktree / { p=substr($0,10); b="(detached)" }
  /^branch /   { b=substr($0,8); sub(/^refs\/heads\//,"",b) }
  /^$/         { if (p!="") { print "  " b " -> " p; p="" } }
  END          { if (p!="") print "  " b " -> " p }
')
wt_cnt=$(printf '%s\n' "$wt_lines" | grep -c ' -> ' || true)
echo "worktrees($wt_cnt):"
[ "$wt_cnt" -gt 0 ] && printf '%s\n' "$wt_lines"

repo_name=$(basename "$main_root")
ids_file="$HOME/.t3/private/$repo_name/ids.json"
if [ -f "$ids_file" ]; then
  echo "cached-ids($ids_file):"
  head -n 10 "$ids_file" | sed 's/^/  /'
fi

handoff_dir="$HOME/.t3/handoffs/$repo_name"
if [ -d "$handoff_dir" ]; then
  [ -f "$handoff_dir/close-of-day.md" ] && echo "close-of-day: $handoff_dir/close-of-day.md"
  latest_ho=$(ls -1t "$handoff_dir"/tracer-handoff-*.md 2>/dev/null | head -n 1 || true)
  [ -n "$latest_ho" ] && echo "latest-handoff: $latest_ho"
fi

if [ -n "$ssh_host" ]; then
  case "$remote_root" in *"'"*) echo "remote-worktrees: skipped (quote in path)"; exit 0 ;; esac
  r_wt=$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$ssh_host" "git -C '$remote_root' worktree list --porcelain" 2>/dev/null || true)
  if [ -n "$r_wt" ]; then
    echo "remote-worktrees($ssh_host):"
    printf '%s\n' "$r_wt" | awk '
      /^worktree / { p=substr($0,10); b="(detached)" }
      /^branch /   { b=substr($0,8); sub(/^refs\/heads\//,"",b) }
      /^$/         { if (p!="") { print "  " b " -> " p; p="" } }
      END          { if (p!="") print "  " b " -> " p }
    '
  else
    echo "remote-worktrees($ssh_host): unreachable"
  fi
fi
