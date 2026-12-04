#!/usr/bin/env bash
# Run a heavy command (full test suite, build, Docker) on the linked Linux
# machine, never through origin (worker-rules.md, Code work; merge.md, Verify).
#   remote-run.sh run <ssh> <remote-root> <command...>
#     From a worker's worktree: snapshots the working tree (commits, staged,
#     unstaged and new untracked files; your branch and index are untouched).
#     From a main checkout: the committed HEAD only. Pushes it to
#     refs/tracer-run/<name> on <ssh>:<remote-root>, updates a scratch
#     worktree there (~/.t3/worktrees/run-<repo>-<hash>/<branch>-<hash>), seeds
#     it with seed-worktree.sh, installs what the seed leaves (dependencies
#     are reset when a lockfile changed), and runs the command through
#     run-quiet.sh under a per-worktree lock. Prints the summary and exits
#     with the command's exit code.
#   remote-run.sh clean <ssh> <remote-root> <branch>
#     Removes that branch's scratch worktree and ref there. Task cleanup
#     only, once its worker is done: a run started meanwhile loses its ref.
# <ssh> and <remote-root> come from the brief (the machine card). <ssh> may be
# `wsl` or `wsl:<distro>` (default Ubuntu): the WSL Linux on this Windows
# laptop, the fallback when the Linux machine is off. <remote-root> is then a
# clone inside WSL (e.g. ~/Progetti/<client>/<repo>), and the snapshot travels
# through a temporary refs/tracer-run/ ref here that WSL fetches.
# Exit 2 usage, 3 snapshot, transfer or setup failed; otherwise the command's
# own exit code.
set -euo pipefail

usage() { sed -n '2,24p' "$0"; exit 2; }
fail() { echo "remote-run failed: $*" >&2; exit 3; }

mode=${1:-}; ssh=${2:-}; root=${3:-}
[ -n "$mode" ] && [ -n "$ssh" ] && [ -n "$root" ] || usage
shift 3

wsl=""
case $ssh in wsl) wsl=Ubuntu ;; wsl:*) wsl=${ssh#wsl:} ;; esac
# remote <args...> < script: runs the script with bash on the target. wsl.exe
# -e passes each argument as is (no shell re-parse, no MSYS path rewriting).
remote() {
  if [ -n "$wsl" ]; then
    MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' wsl.exe -d "$wsl" -e bash -s -- "$@"
  else
    ssh "$ssh" "bash -s -- $(printf '%q ' "$@")"
  fi
}

h8() { printf '%s' "$1" | md5sum | cut -c1-8; }
slug() { printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '-'; }
# Unique per remote checkout and per branch: two repos with the same folder
# name, or branches that slug alike (feature/a, feature-a), never share one.
base="run-$(slug "$(basename "$root")")-$(h8 "$root")"
key() { echo "$(slug "$1")-$(h8 "$1")"; }

case "$mode" in
run)
  [ $# -ge 1 ] || usage
  top=$(git rev-parse --show-toplevel) || fail "not inside a git checkout"
  branch=$(git -C "$top" symbolic-ref --short -q HEAD || echo "detached-$(git -C "$top" rev-parse --short HEAD)")
  name=$(key "$branch")
  gd=$(git -C "$top" rev-parse --path-format=absolute --git-dir)
  cd_=$(git -C "$top" rev-parse --path-format=absolute --git-common-dir)
  if [ "$gd" = "$cd_" ]; then
    # Main checkout (merge verification): the committed tree, nothing local.
    snap=$(git -C "$top" rev-parse HEAD) || fail "no HEAD"
  else
    # New untracked files travel too; a folder that should be ignored would
    # ship gigabytes, so stop on more than a worker's worth of them.
    n=$(git -C "$top" ls-files -o --exclude-standard | wc -l)
    if [ "$n" -gt "${REMOTE_RUN_MAX_UNTRACKED:-300}" ]; then
      { git -C "$top" ls-files -o --exclude-standard | cut -d/ -f1 | sort | uniq -c | sort -rn | head -5 >&2; } || true
      fail "$n untracked files would be sent; ignore or remove them first (REMOTE_RUN_MAX_UNTRACKED overrides)"
    fi
    # Snapshot through a copy of the index so the real one stays as it is.
    tmpd=$(mktemp -d); idx="$tmpd/index"
    cp "$(git -C "$top" rev-parse --path-format=absolute --git-path index)" "$idx" || fail "cannot copy the index"
    GIT_INDEX_FILE=$idx git -C "$top" add -A || fail "snapshot: git add failed"
    tree=$(GIT_INDEX_FILE=$idx git -C "$top" write-tree) || fail "snapshot: write-tree failed"
    snap=$(git -C "$top" commit-tree "$tree" -p HEAD -m "remote-run snapshot of $branch") || fail "snapshot: commit-tree failed"
  fi
  src=""
  if [ -n "$wsl" ]; then
    # WSL fetches the snapshot from this repo through a temporary ref.
    git -C "$top" update-ref "refs/tracer-run/$name" "$snap" || fail "cannot set refs/tracer-run/$name"
    trap 'git -C "$top" update-ref -d "refs/tracer-run/$name" 2>/dev/null || true; rm -rf "${tmpd:-}"' EXIT
    case $cd_ in [A-Za-z]:/*) d=${cd_%%:*}; src="/mnt/${d,,}${cd_#?:}" ;; *) fail "cannot map $cd_ into WSL" ;; esac
  else
    trap 'rm -rf "${tmpd:-}"' EXIT
    git -C "$top" push -q "$ssh:$root" "+$snap:refs/tracer-run/$name" || fail "push to $ssh:$root failed"
  fi
  cmd=$(printf '%q ' "$@")
  remote "$root" "$base" "$name" "$snap" "$cmd" "$src" <<'REMOTE'
# One brace group: bash reads the whole script before running any of it, so
# a child that reads stdin cannot swallow the commands after it.
{
set -u
root=$1; base=$2; name=$3; snap=$4; cmd=$5; src=${6:-}
case $root in "~/"*) root="$HOME/${root#"~/"}" ;; esac
fail() { echo "remote-run failed: $*"; exit 3; }
# Stdin is this script: a git retry prompt must answer no, never wait.
export GIT_ASK_YESNO=false
for p in "$HOME/.local/bin" "$HOME/.local/share/mise/shims"; do [ -d "$p" ] && PATH="$p:$PATH"; done
export PATH
if [ -n "$src" ]; then
  git -C "$root" fetch -q "$src" "+refs/tracer-run/$name:refs/tracer-run/$name" </dev/null     || fail "fetch of the snapshot from $src into $root"
fi
wt="$HOME/.t3/worktrees/$base/$name"
mkdir -p "$(dirname "$wt")"
# One run (or clean) at a time per scratch worktree. Children get no fd 9
# (9>&-), so a daemon they leave behind cannot keep holding the lock.
if command -v flock >/dev/null; then
  exec 9>"$wt.lock"
  flock -w 1800 9 || fail "another run holds $wt for 30 minutes"
fi
if [ -e "$wt/.git" ]; then
  old=$(git -C "$wt" rev-parse HEAD) || fail "cannot read $wt"
  git -C "$wt" checkout -q -f --detach "$snap" </dev/null || fail "checkout in $wt"
  # Untracked leftovers of the previous snapshot go; ignored files (deps, .env) stay.
  git -C "$wt" clean -fdq || fail "git clean in $wt"
  if ! git -C "$wt" diff --quiet "$old" "$snap" -- '*package-lock.json' '*pnpm-lock.yaml' '*yarn.lock' '*bun.lock' '*bun.lockb' '*uv.lock' '*composer.lock'; then
    # Only ignored dependency folders, never a tracked vendor/.
    while IFS= read -r d; do
      rel=${d#"$wt"/}
      if git -C "$wt" check-ignore -q "$rel"; then rm -rf -- "$d" || fail "could not reset $rel"; fi
    done < <(find "$wt" -maxdepth 2 -type d \( -name node_modules -o -name .venv -o -name vendor \) -prune)
    echo "lockfile changed: dependencies reset"
  fi
else
  git -C "$root" worktree add -q --detach "$wt" "$snap" </dev/null || fail "worktree add $wt"
fi
note="$(git -C "$wt" rev-parse --path-format=absolute --git-dir)/tracer-seed" || fail "cannot read $wt"
bash "$HOME/.claude/skills/tracer/scripts/seed-worktree.sh" "$wt" </dev/null >/dev/null 2>&1 9>&- \
  || fail "seed (see $note)"
grep -v -e '^seed done$' -e 'kept the existing one' -e ': left to the worker' "$note" || true
# What the seed leaves to "the worker" is this script's job here.
while IFS= read -r line; do
  dep=${line%%: left to the worker*}; sub=$(dirname "$dep"); d="$wt/$sub"; c=""
  case $(basename "$dep") in
    node_modules)
      if [ -f "$d/package-lock.json" ]; then c="npm ci --prefer-offline --no-audit --no-fund"
      elif [ -f "$d/pnpm-lock.yaml" ]; then c="pnpm install --frozen-lockfile --prefer-offline"
      elif [ -f "$d/bun.lock" ] || [ -f "$d/bun.lockb" ]; then c="bun install --frozen-lockfile"
      elif [ -f "$d/yarn.lock" ] && [ -f "$d/.yarnrc.yml" ]; then c="yarn install --immutable"
      elif [ -f "$d/yarn.lock" ]; then c="yarn install --frozen-lockfile"
      fi ;;
    vendor) [ -f "$d/composer.lock" ] && c="composer install --no-interaction" ;;
    .venv) [ -f "$d/uv.lock" ] && c="uv sync --frozen" ;;
  esac
  [ -n "$c" ] || continue
  command -v "${c%% *}" >/dev/null || { echo "$dep: not installed (${c%% *} not found here)"; continue; }
  if ! (cd "$d" && echo "== $dep: $c" && sh -c "$c") </dev/null >>"$note.log" 2>&1 9>&-; then
    # A half-installed folder would be kept by the next seed: remove it.
    rm -rf -- "${wt:?}/$dep"
    fail "'$c' for $dep (log: $note.log)"
  fi
  echo "$dep: installed ($c)"
done < <(grep ': left to the worker' "$note")
echo "running on $(hostname) in $wt @ ${snap:0:12}"
cd "$wt" || fail "cannot enter $wt"
eval "bash \"\$HOME/.claude/skills/tracer/scripts/run-quiet.sh\" $cmd" </dev/null 9>&-
exit $?
}
REMOTE
  ;;
clean)
  [ $# -eq 1 ] || usage
  name=$(key "$1")
  remote "$root" "$base" "$name" <<'REMOTE'
set -u
root=$1; base=$2; name=$3
case $root in "~/"*) root="$HOME/${root#"~/"}" ;; esac
fail() { echo "remote-run failed: $*"; exit 3; }
wt="$HOME/.t3/worktrees/$base/$name"
if command -v flock >/dev/null && [ -d "$(dirname "$wt")" ]; then
  exec 9>"$wt.lock"
  flock -w 1800 9 || fail "a run still holds $wt"
fi
mine=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
  && [ -n "$mine" ] || fail "no git checkout at $root"
if [ -e "$wt/.git" ]; then
  theirs=$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  [ -n "$theirs" ] && [ "$theirs" = "$mine" ] || fail "$wt does not belong to $root; left in place"
  git -C "$root" worktree remove --force "$wt" 2>/dev/null
fi
if [ -e "$wt" ]; then
  if ! rm -rf -- "$wt" 2>/dev/null && command -v docker >/dev/null; then
    # Docker tests can leave root-owned files: hand them back, then delete.
    docker run --rm -v "$wt:/w" busybox sh -c "chown -R $(id -u):$(id -g) /w && chmod -R u+w /w" >/dev/null 2>&1
    rm -rf -- "$wt"
  fi
  [ ! -e "$wt" ] || fail "could not delete $wt"
  echo "removed $wt"
fi
# The lock file stays: unlinking it while held would let two runs lock
# different files at the same path.
git -C "$root" worktree prune
if git -C "$root" show-ref -q --verify "refs/tracer-run/$name"; then
  git -C "$root" update-ref -d "refs/tracer-run/$name" || fail "could not delete refs/tracer-run/$name"
  echo "deleted refs/tracer-run/$name"
fi
REMOTE
  ;;
*) usage ;;
esac
