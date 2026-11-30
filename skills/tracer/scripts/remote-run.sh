#!/usr/bin/env bash
# Run a heavy command (full test suite, build, Docker) for this worktree on the
# linked Linux machine, never through origin (worker-rules.md, Code work).
#   remote-run.sh run <ssh> <remote-root> <command...>
#     From inside your worktree. Snapshots the working tree (commits, staged,
#     unstaged and new untracked files; your branch and index are untouched),
#     pushes it to refs/tracer-run/<branch> on <ssh>:<remote-root>, updates a
#     scratch worktree there (~/.t3/worktrees/<repo>/run-<branch>), seeds it
#     with seed-worktree.sh (dependencies are reinstalled when a lockfile
#     changed), and runs the command through run-quiet.sh. Prints the summary
#     and exits with the command's exit code.
#   remote-run.sh clean <ssh> <remote-root> <branch>
#     Removes that branch's scratch worktree and ref there (task cleanup).
# <ssh> and <remote-root> come from the brief (the machine card). Exit 2 usage,
# 3 transfer or setup failed; otherwise the command's own exit code.
set -euo pipefail

usage() { sed -n '2,15p' "$0"; exit 2; }
fail() { echo "remote-run failed: $*" >&2; exit 3; }

mode=${1:-}; ssh=${2:-}; root=${3:-}
[ -n "$mode" ] && [ -n "$ssh" ] && [ -n "$root" ] || usage
shift 3

slug() { printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '-'; }

case "$mode" in
run)
  [ $# -ge 1 ] || usage
  top=$(git rev-parse --show-toplevel) || fail "not inside a git worktree"
  branch=$(git -C "$top" symbolic-ref --short -q HEAD || echo "detached-$(git -C "$top" rev-parse --short HEAD)")
  name=$(slug "$branch")
  # New untracked files travel too; a folder that should be ignored would ship
  # gigabytes, so stop on more than a worker's worth of them.
  n=$(git -C "$top" ls-files -o --exclude-standard | wc -l)
  if [ "$n" -gt "${REMOTE_RUN_MAX_UNTRACKED:-300}" ]; then
    git -C "$top" ls-files -o --exclude-standard | cut -d/ -f1 | sort | uniq -c | sort -rn | head -5 >&2
    fail "$n untracked files would be sent; ignore or remove them first (REMOTE_RUN_MAX_UNTRACKED overrides)"
  fi
  # Snapshot through a copy of the index so the real one stays as it is.
  tmpd=$(mktemp -d); idx="$tmpd/index"
  trap 'rm -rf "$tmpd"' EXIT
  cp "$(git -C "$top" rev-parse --path-format=absolute --git-path index)" "$idx"
  GIT_INDEX_FILE=$idx git -C "$top" add -A
  tree=$(GIT_INDEX_FILE=$idx git -C "$top" write-tree)
  snap=$(git -C "$top" commit-tree "$tree" -p HEAD -m "remote-run snapshot of $branch")
  git -C "$top" push -q "$ssh:$root" "+$snap:refs/tracer-run/$name" || fail "push to $ssh:$root failed"
  repo=$(basename "$root")
  cmd=$(printf '%q ' "$@")
  ssh "$ssh" "bash -s -- $(printf '%q ' "$root" "$repo" "$name" "$snap" "$cmd")" <<'REMOTE'
set -u
root=$1; repo=$2; name=$3; snap=$4; cmd=$5
case $root in "~/"*) root="$HOME/${root#"~/"}" ;; esac
# Stdin is this script: a git retry prompt must answer no, never wait.
export GIT_ASK_YESNO=false
for p in "$HOME/.local/bin" "$HOME/.local/share/mise/shims"; do [ -d "$p" ] && PATH="$p:$PATH"; done
export PATH
wt="$HOME/.t3/worktrees/$repo/run-$name"
if [ -e "$wt/.git" ]; then
  old=$(git -C "$wt" rev-parse HEAD)
  git -C "$wt" checkout -q -f --detach "$snap" || { echo "remote-run failed: checkout in $wt"; exit 3; }
  # Untracked leftovers of the previous snapshot go; ignored files (deps, .env) stay.
  git -C "$wt" clean -fdq
  if ! git -C "$wt" diff --quiet "$old" "$snap" -- '*package-lock.json' '*pnpm-lock.yaml' '*yarn.lock' '*bun.lock' '*bun.lockb' '*uv.lock' '*composer.lock'; then
    for d in node_modules .venv vendor; do
      find "$wt" -maxdepth 2 -type d -name "$d" -prune -exec rm -rf {} + 2>/dev/null
    done
    echo "lockfile changed: dependencies reinstalled"
  fi
else
  mkdir -p "$(dirname "$wt")"
  git -C "$root" worktree add -q --detach "$wt" "$snap" || { echo "remote-run failed: worktree add $wt"; exit 3; }
fi
bash "$HOME/.claude/skills/tracer/scripts/seed-worktree.sh" "$wt" >/dev/null 2>&1 \
  || { echo "remote-run failed: seed (see $(git -C "$wt" rev-parse --path-format=absolute --git-dir)/tracer-seed)"; exit 3; }
grep -v '^seed done$' "$(git -C "$wt" rev-parse --path-format=absolute --git-dir)/tracer-seed" | grep -v 'kept the existing one' || true
echo "running on $(hostname) in $wt @ ${snap:0:12}"
cd "$wt" && eval "bash \"\$HOME/.claude/skills/tracer/scripts/run-quiet.sh\" $cmd"
REMOTE
  ;;
clean)
  [ $# -eq 1 ] || usage
  name=$(slug "$1"); repo=$(basename "$root")
  ssh "$ssh" "bash -s -- $(printf '%q ' "$root" "$repo" "$name")" <<'REMOTE'
set -u
root=$1; repo=$2; name=$3
case $root in "~/"*) root="$HOME/${root#"~/"}" ;; esac
wt="$HOME/.t3/worktrees/$repo/run-$name"
if [ -e "$wt" ]; then
  git -C "$root" worktree remove --force "$wt" 2>/dev/null
  if [ -e "$wt" ] && ! rm -rf -- "$wt" 2>/dev/null && command -v docker >/dev/null; then
    # Docker tests can leave root-owned files: hand them back, then delete.
    docker run --rm -v "$wt:/w" busybox chown -R "$(id -u):$(id -g)" /w >/dev/null 2>&1
    rm -rf -- "$wt"
  fi
  [ ! -e "$wt" ] || { echo "remote-run failed: could not delete $wt"; exit 3; }
  echo "removed $wt"
fi
git -C "$root" worktree prune
git -C "$root" update-ref -d "refs/tracer-run/$name" 2>/dev/null && echo "deleted refs/tracer-run/$name"
exit 0
REMOTE
  ;;
*) usage ;;
esac
