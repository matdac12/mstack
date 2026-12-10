#!/usr/bin/env bash
# Seed a worktree with what git does not bring (worker-rules.md, Code work).
# Usage: seed-worktree.sh <worktree-path>
#   The worker runs it on its own worktree before any install; running it
#   again is safe. Waits up to SEED_WAIT seconds (default 120) for the
#   worktree. Then, from the main checkout (at the repo root and in 1-level
#   subfolders such as frontend/):
#   - .claude/settings.local.json when the project has a .mcp.json;
#   - untracked .env* files and mise.local.toml at the same relative paths,
#     each made ignored there (and mise.local.toml trusted when mise exists);
#   - dependencies. Link-based or location-bound ones (pnpm, bun, yarn berry,
#     uv) are installed with the tool's frozen install from its global cache,
#     never copied. Copyable ones (npm, yarn classic, composer) are copied
#     from the main checkout when the lockfile is byte-identical, then the
#     project's verify (`git config tracer.depsVerify`, else the ecosystem's
#     own); a failed verify removes the copy. With uv, a folder with
#     requirements-dev.txt (else requirements.txt), no uv.lock, and a
#     .python-version there or at the root gets a .venv. Install output goes
#     to <git-dir>/tracer-seed.log.
#   Existing files in the worktree are kept. Env contents are never printed.
#   The outcome goes to <git-dir>/tracer-seed. The file appears only when
#   seeding is done (written elsewhere, then renamed into place).
# Exit 0 seeded, 1 failed, 2 usage.
set -euo pipefail

[ $# -eq 1 ] || { sed -n '2,23p' "$0"; exit 2; }
wt=$1
note=""; note_tmp=""
finish() {
  rc=$?
  trap - EXIT
  if [ "$rc" -ne 0 ] && [ -n "$note_tmp" ]; then
    # Replace progress with a terminal state, including unexpected set -e exits.
    printf 'seed failed: exit %s; report to the orchestrator before installing\n' "$rc" > "$note_tmp" \
      && mv -f "$note_tmp" "$note" \
      || echo "seed failed: could not publish outcome; report this exit" >&2
  fi
  [ -z "$note_tmp" ] || rm -f "$note_tmp"
  exit "$rc"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
fail() {
  echo "seed failed: $*" >&2
  if [ -n "$note_tmp" ]; then
    echo "seed failed: $*; install per env-rules.md, Dependencies" >> "$note_tmp"
    # Published: finish() must not replace the reason with the bare exit code.
    mv -f "$note_tmp" "$note" 2>/dev/null && note_tmp=""
  fi
  exit 1
}

case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) win=1 ;; *) win=0 ;; esac
for p in "$HOME/.local/bin" "$HOME/.local/share/mise/shims"; do
  [ -d "$p" ] && PATH="$p:$PATH"
done
export PATH

wait=${SEED_WAIT:-120}; waited=0
until git -C "$wt" rev-parse --git-dir >/dev/null 2>&1; do
  [ "$waited" -lt "$wait" ] || fail "no worktree at $wt after ${wait}s"
  sleep 2; waited=$((waited + 2))
done

common=$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir)
main=$(dirname "$common")
[ "$(git -C "$main" rev-parse --show-toplevel 2>/dev/null)" = "$main" ] || fail "no main checkout at $main"
wt=$(git -C "$wt" rev-parse --show-toplevel)
[ "$wt" != "$main" ] || fail "$wt is the main checkout, not a worktree"
note="$(git -C "$wt" rev-parse --path-format=absolute --git-dir)/tracer-seed"
note_tmp="$note.tmp.$$"
: > "$note_tmp"
rm -f "$note"
say() { echo "$*"; echo "$*" >> "$note_tmp"; }

# MCP approval: without it the worker stalls on "New MCP servers found".
if [ -f "$main/.mcp.json" ] && [ ! -e "$wt/.claude/settings.local.json" ]; then
  mkdir -p "$wt/.claude"
  if [ -f "$main/.claude/settings.local.json" ]; then
    cp -p "$main/.claude/settings.local.json" "$wt/.claude/" || fail "could not copy .claude/settings.local.json"
  else
    echo '{"enableAllProjectMcpServers": true}' > "$wt/.claude/settings.local.json"
  fi
  say "mcp: settings.local.json in place"
fi

exclude=$(git -C "$wt" rev-parse --path-format=absolute --git-path info/exclude)
while IFS= read -r f; do
  [ -f "$main/$f" ] || continue
  if [ -e "$wt/$f" ]; then
    say "env: kept existing $f"
  else
    mkdir -p "$(dirname "$wt/$f")"
    cp -p "$main/$f" "$wt/$f" || fail "could not copy $f"
    say "env: copied $f"
  fi
  if ! git -C "$wt" check-ignore -q "$f"; then
    mkdir -p "$(dirname "$exclude")"
    echo "/$f" >> "$exclude"
    say "env: $f was not ignored in the worktree; added to info/exclude"
  fi
done < <(git -C "$main" ls-files -oi --exclude-standard --directory | grep -E '(^|/)(\.env[^/]*|mise\.local\.toml)$' || true)
if [ -f "$wt/mise.local.toml" ] && command -v mise >/dev/null 2>&1; then
  mise trust -q "$wt/mise.local.toml" >/dev/null 2>&1 || true
fi

# Dependencies: lockfile -> mode|directory|command (root and 1-level subfolders).
#   install: link-based or location-bound (pnpm junctions, .venv paths): the
#            tool's frozen install from its global cache, never a copy.
#   copy:    location-independent: copy from the main checkout, then verify.
log="$note.log"
deps() {
  case $2 in
    package-lock.json)
      if [ "$win" = 1 ]; then echo "copy|node_modules|npm install --prefer-offline --no-audit --no-fund"
      else echo "copy|node_modules|npm ls"; fi ;;
    pnpm-lock.yaml)   echo "install|node_modules|pnpm install --frozen-lockfile --prefer-offline" ;;
    bun.lock|bun.lockb) echo "install|node_modules|bun install --frozen-lockfile" ;;
    yarn.lock)
      if [ -f "$1/.yarnrc.yml" ]; then echo "install|node_modules|yarn install --immutable"
      else echo "copy|node_modules|yarn install --offline --frozen-lockfile"; fi ;;
    uv.lock)          echo "install|.venv|uv sync --frozen" ;;
    composer.lock)    echo "copy|vendor|composer validate --no-check-publish" ;;
  esac
}
seed_dir() {
  local sub=$1 mdir="$main" wdir="$wt" pfx="" lock spec mode dir cmd verify tmp rc done_dirs=" "
  if [ "$sub" != "." ]; then
    mdir="$main/$sub"; wdir="$wt/$sub"; pfx="$sub/"
  fi
  [ -d "$wdir" ] || return 0
  for lock in package-lock.json pnpm-lock.yaml bun.lock bun.lockb yarn.lock uv.lock composer.lock; do
    [ -f "$wdir/$lock" ] || continue
    spec=$(deps "$wdir" "$lock"); mode=${spec%%|*}; spec=${spec#*|}; dir=${spec%%|*}; cmd=${spec#*|}
    case $done_dirs in *" $dir "*) continue ;; esac
    done_dirs="$done_dirs$dir "
    if [ -e "$wdir/$dir" ]; then
      say "${pfx}${dir}: kept the existing one"
      continue
    elif [ "$mode" = install ]; then
      if ! command -v "${cmd%% *}" >/dev/null 2>&1; then
        say "${pfx}${dir}: left to the worker (${cmd%% *} not found)"
      elif (cd "$wdir" && echo "== $pfx: $cmd" && sh -c "$cmd") >>"$log" 2>&1; then
        say "${pfx}${dir}: installed ($cmd)"
      else
        say "${pfx}${dir}: left to the worker ('$cmd' failed; output in $log)"
      fi
      git -C "$wt" diff --quiet -- "${pfx}${lock}" || { git -C "$wt" checkout -q -- "${pfx}${lock}"; say "${pfx}${lock}: restored after the install rewrote it"; }
      continue
    fi
    [ "$mode" = copy ] || continue
    verify=$(git -C "$main" config --get tracer.depsVerify || echo "$cmd")
    if ! cmp -s "$mdir/$lock" "$wdir/$lock"; then
      say "${pfx}${dir}: left to the worker (${pfx}${lock} differs from the main checkout's)"
    elif [ ! -d "$mdir/$dir" ]; then
      say "${pfx}${dir}: left to the worker (the main checkout has no ${pfx}${dir})"
    else
      tmp="$wdir/.$dir.seeding"
      rm -rf -- "$tmp"
      if [ "$win" = 1 ]; then
        rc=0; MSYS_NO_PATHCONV=1 robocopy "$(cygpath -w "$mdir/$dir")" "$(cygpath -w "$tmp")" /E /MT:16 /NFL /NDL /NJH /NJS /NP >/dev/null || rc=$?
        [ "$rc" -lt 8 ] || { rm -rf -- "$tmp"; fail "robocopy of ${pfx}${dir} failed (exit $rc)"; }
      else
        { cp -a --reflink=auto "$mdir/$dir" "$tmp" 2>/dev/null || cp -a "$mdir/$dir" "$tmp"; } \
          || { rm -rf -- "$tmp"; fail "copy of ${pfx}${dir} failed"; }
      fi
      # Renamed into place in one step, so a worker never sees half a copy.
      mv -T "$tmp" "$wdir/$dir" 2>/dev/null || { rm -rf -- "$tmp"; fail "$wdir/$dir appeared during the copy"; }
      if (cd "$wdir" && sh -c "$verify") >/dev/null 2>&1; then
        say "${pfx}${dir}: copied from the main checkout, verified ($verify)"
      else
        rm -rf -- "${wdir:?}/$dir"
        say "${pfx}${dir}: left to the worker (the copy failed '$verify' and was removed)"
      fi
      # A verify that only rewrote lockfile metadata is not a change.
      git -C "$wt" diff --quiet -- "${pfx}${lock}" || { git -C "$wt" checkout -q -- "${pfx}${lock}"; say "${pfx}${lock}: restored after the verify rewrote it"; }
    fi
  done
  # Python without uv.lock: requirements-dev.txt (else requirements.txt) get a
  # .venv from uv, on the .python-version here or at the root. No uv: skipped.
  local req pyver pyfile=$wdir/.python-version vpy=.venv/bin/python
  case $done_dirs in *" .venv "*) return 0 ;; esac
  [ -f "$pyfile" ] || pyfile=$wt/.python-version
  [ -f "$pyfile" ] && command -v uv >/dev/null 2>&1 || return 0
  [ "$win" = 0 ] || vpy=.venv/Scripts/python.exe
  if [ -f "$wdir/requirements-dev.txt" ]; then req=requirements-dev.txt
  elif [ -f "$wdir/requirements.txt" ]; then req=requirements.txt
  else return 0; fi
  if [ -e "$wdir/.venv" ]; then
    say "${pfx}.venv: kept the existing one"
    return 0
  fi
  pyver=$(head -n 1 "$pyfile" | tr -d '[:space:]')
  if (cd "$wdir" && echo "== $pfx: uv venv + $req" && uv venv -q --python "$pyver" .venv \
      && uv pip install -q --python "$vpy" -r "$req") >>"$log" 2>&1; then
    say "${pfx}.venv: installed (uv venv --python $pyver; uv pip install -r $req)"
  else
    rm -rf -- "${wdir:?}/.venv"
    say "${pfx}.venv: left to the worker (uv failed for $req; output in $log)"
  fi
}
seed_dir "."
for sub in $(cd "$wt" && for d in */; do [ -d "$d" ] && echo "${d%/}"; done); do
  case $sub in .*|node_modules|vendor|venv|.venv|target|dist|build) continue ;; esac
  seed_dir "$sub"
done
say "seed done"
mv -f "$note_tmp" "$note"
