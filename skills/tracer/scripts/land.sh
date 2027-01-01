#!/usr/bin/env bash
# The mechanical part of landing a reviewed branch (merge.md, Merge).
#   land.sh merge <repo-root> <branch> <reviewed-sha> <message-file> <review> [<ssh> <remote-root> <label>]
#     <review> says why this SHA may merge; without it nothing merges:
#       clean:<review thread id>@<SHA>  the last verdict there is clean
#       filed:<review thread id>@<SHA>  no block open; open Fix now findings filed as issues
#       own:<reason>                    no independent review needed, in words
#     Checks the main checkout is on its default branch, clean, with no merge
#     or rebase in progress; with the remote arguments fetches the branch from
#     the linked machine into refs/remotes/<label>/<branch>; checks it is the
#     reviewed commit; runs leak-check.sh on <default>..<branch>; merges --no-ff
#     with the message file. On conflicts it aborts the merge. A fetched ref is
#     deleted once merged. tree-match says whether the merged tree equals the
#     branch tip's.
#   land.sh sync <repo-root> <ssh> <remote-root> [<branch>]
#     Pushes <branch> (default: the default branch) to local/<branch> there
#     (never forced).
#   land.sh drop-remote-ref <repo-root> <ssh> <remote-root> <branch> <merged-into>
#     Deletes refs/heads/<branch> (such as local/<epic>) on <ssh>:<remote-root>
#     once it is merged into <merged-into> there.
# TRACER_DEFAULT=<branch> selects a preview, integration or epic target.
# Verifying the merged result stays yours. Exit 0 done, 1 stopped, 2 usage.
set -u

stop() { echo "stopped: $*"; exit 1; }
usage() { sed -n '2,22p' "$0"; exit 2; }

cmd=${1:-}; repo=${2:-}
[ -n "$cmd" ] && [ -n "$repo" ] || usage
default=${TRACER_DEFAULT:-$(git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)}
default=${default#origin/}; default=${default:-main}

case "$cmd" in
merge)
  [ $# -eq 6 ] || [ $# -eq 9 ] || usage
  branch=$3; sha=$4; msg=$5; review=$6
  [ -s "$msg" ] || stop "message file $msg is empty or missing"
  [ "$(git -C "$repo" symbolic-ref --short HEAD 2>/dev/null)" = "$default" ] || stop "main checkout is not on $default"
  gd=$(git -C "$repo" rev-parse --git-dir)
  case "$gd" in /*|?:*) ;; *) gd="$repo/$gd" ;; esac
  [ -e "$gd/MERGE_HEAD" ] || [ -d "$gd/rebase-merge" ] || [ -d "$gd/rebase-apply" ] && stop "a merge or rebase is in progress"
  [ -z "$(git -C "$repo" status --porcelain --untracked-files=no)" ] || stop "tracked changes in the main checkout: commit or stash first (ask Mattia)"
  ref=$branch
  if [ $# -eq 9 ]; then
    ssh=$7; root=$8; label=$9; ref="refs/remotes/$label/$branch"
    git -C "$repo" fetch -q "$ssh:$root" "+$branch:$ref" || stop "fetch from $ssh failed"
  fi
  want=$(git -C "$repo" rev-parse -q --verify "$sha^{commit}") || stop "unknown commit $sha"
  have=$(git -C "$repo" rev-parse -q --verify "$ref^{commit}") || stop "no branch $ref"
  [ "$have" = "$want" ] || stop "$ref is at ${have:0:12}, you reviewed ${want:0:12}: review the new commits first"
  case "$review" in
    clean:?*@?*|filed:?*@?*)
      seen=$(git -C "$repo" rev-parse -q --verify "${review##*@}^{commit}") || stop "unknown reviewed commit in '$review'"
      [ "$seen" = "$want" ] || stop "the verdict is for ${seen:0:12}, not ${want:0:12}: get a recheck, or own:<reason> when only the base moved" ;;
    own:*[[:alpha:]]*' '*[[:alpha:]]*) ;;
    *) stop "no finished review for ${want:0:12}: give clean:<thread>@<SHA>, filed:<thread>@<SHA> or own:<reason in words>" ;;
  esac
  before=$(git -C "$repo" rev-parse --verify HEAD) || stop "cannot resolve the target commit"
  bash "$(dirname "$0")/leak-check.sh" "$repo" --message-file "$msg" "$before..$want" \
    || stop "leak check failed on $branch; rewrite the branch before merging"
  [ "$(git -C "$repo" symbolic-ref --short HEAD)" = "$default" ] &&
    [ "$(git -C "$repo" rev-parse HEAD)" = "$before" ] || stop "target moved during the leak check; recheck before merging"
  if ! git -C "$repo" merge -q --no-ff -F "$msg" "$want"; then
    git -C "$repo" merge --abort
    stop "conflicts merging $branch; main is back at ${before:0:12}. Resolve them in the worker's worktree (merge.md, Conflict)"
  fi
  echo "merged $branch (${want:0:12}) into $default: ${before:0:12} -> $(git -C "$repo" rev-parse --short=12 HEAD)"
  if [ "$(git -C "$repo" rev-parse HEAD^{tree})" = "$(git -C "$repo" rev-parse "$want^{tree}")" ]; then
    echo "tree-match: yes (a check on ${want:0:12} with a clean tree is reusable)"
  else
    echo "tree-match: no (run the checks on the merged tree)"
  fi
  echo "review: $review"
  echo "now verify; red means: git revert -m 1 --no-edit HEAD"
  if [ "$ref" != "$branch" ]; then
    if git -C "$repo" update-ref -d "$ref" "$want"; then
      echo "deleted fetched ref $ref"
    else
      echo "warning: merge succeeded; retained fetched ref $ref" >&2
    fi
  fi
  ;;
sync)
  [ $# -eq 4 ] || [ $# -eq 5 ] || usage
  ssh=$3; root=$4; b=${5:-$default}
  git -C "$repo" push -q "$ssh:$root" "$b:refs/heads/local/$b" \
    || stop "sync rejected: local/$b there moved; ask Mattia, never force it"
  echo "synced $b ($(git -C "$repo" rev-parse --short=12 "$b")) to local/$b on $ssh"
  ;;
drop-remote-ref)
  [ $# -eq 6 ] || usage
  ssh=$3; root=$4; branch=$5; into=$6
  case "$branch" in local/?*) ;; *) stop "only local/ helper refs may be removed" ;; esac
  git check-ref-format "refs/heads/$branch" || stop "invalid helper ref"
  git check-ref-format "refs/heads/$into" || stop "merged-into must be a branch"
  # Single-quoted remote arguments must not contain shell quotes.
  case "$root$branch$into" in *"'"*) stop "unsupported quote in remote arguments" ;; esac
  ssh "$ssh" "bash -s -- '$root' '$branch' '$into'" <<'REMOTE' \
    || stop "remote helper ref cleanup refused"
set -eu
root=$1; branch=$2; into=$3
ref="refs/heads/$branch"
[ "$branch" != "$into" ] || { echo "cannot delete the merge target"; exit 1; }
tip=$(git -C "$root" rev-parse --verify "$ref")
base=$(git -C "$root" rev-parse --verify "refs/heads/$into")
git -C "$root" merge-base --is-ancestor "$tip" "$base"
worktrees=$(git -C "$root" worktree list --porcelain)
if printf '%s\n' "$worktrees" | grep -qxF "branch $ref"; then
  echo "helper ref is checked out in a worktree"; exit 1
fi
# Compare-and-delete refuses a tip advanced since the ancestry check.
git -C "$root" update-ref -d "$ref" "$tip"
REMOTE
  echo "deleted merged ref $branch on $ssh (merged into $into)"
  ;;
*) usage ;;
esac
