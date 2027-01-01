#!/usr/bin/env bash
# Run with Git Bash or Linux bash; uses disposable repositories and no network.
set -euo pipefail
scripts=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
mkdir -p "$tmp/home" "$tmp/bin"
export HOME="$tmp/home"
failures=0
mkdir -p "$HOME/.t3"; names="$HOME/.t3/machines.md"
printf '%s\n' '- Private names: `fixture-host`' > "$names"
check() { if "$@"; then echo "PASS: $*"; else echo "FAIL: $*"; failures=$((failures+1)); fi; }
reject() { if "$@" >"$tmp/output" 2>&1; then return 1; fi; }
git init -q -b main "$tmp/repo"
repo=$(cd "$tmp/repo" && pwd)
git -C "$repo" config core.hooksPath /dev/null
git -C "$repo" commit -q --allow-empty -m initial
git -C "$repo" switch -q -c feature
git -C "$repo" commit -q --allow-empty -m feature
sha=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" switch -q main
git -C "$repo" config tracer.projectKeys TEST
for message in 'Merge local/private-helper' 'Merge TEST-12' 'Merge Traccia'; do
 printf '%s\n' "$message" > "$tmp/message"
 check reject bash "$scripts/land.sh" merge "$repo" feature "$sha" "$tmp/message" "own: test fixture"
done
printf 'Merge feature\n' > "$tmp/message"
land() { bash "$scripts/land.sh" "$@" > "$tmp/output" 2>&1; }
# land.sh: no merge without a finished review of this exact commit.
check reject bash "$scripts/land.sh" merge "$repo" feature "$sha" "$tmp/message"
for review in 'own:' 'clean:thread' "clean:thread@$(git -C "$repo" rev-parse main)" 'pending'; do
 check reject bash "$scripts/land.sh" merge "$repo" feature "$sha" "$tmp/message" "$review"
done
check land merge "$repo" feature "$sha" "$tmp/message" "clean:mcp:thread@$sha"
check grep -q "^tree-match: yes (a check on ${sha:0:12} with a clean tree is reusable)" "$tmp/output"
# land.sh: a branch merged after main moved has a different tree.
git -C "$repo" switch -q -c diverged
printf 'branch\n' > "$repo/branch.txt"; git -C "$repo" add branch.txt; git -C "$repo" commit -q -m 'branch file'
diverged=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" switch -q main
printf 'main\n' > "$repo/main.txt"; git -C "$repo" add main.txt; git -C "$repo" commit -q -m 'main file'
check land merge "$repo" diverged "$diverged" "$tmp/message" "own: test fixture"
check grep -q '^tree-match: no (run the checks on the merged tree)' "$tmp/output"
git -C "$repo" config --unset tracer.projectKeys
check reject bash "$scripts/leak-check.sh" "$repo" main..feature
git -C "$repo" config tracer.projectKeys TEST
check reject bash "$scripts/leak-check.sh" "$repo" missing..main
git -C "$repo" switch -q -c preview
git -C "$repo" branch merge-input
git -C "$repo" commit -q --allow-empty -m 'preview base'
base=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" switch -q merge-input
git -C "$repo" commit -q --allow-empty -m 'clean input'
git -C "$repo" branch clean-input
git -C "$repo" merge -q --no-ff --no-commit preview
printf 'TEST-123\n' > "$repo/merge-only.txt"
git -C "$repo" add merge-only.txt
git -C "$repo" commit -q -m 'merge with an extra edit'
sha=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" switch -q preview
check reject bash "$scripts/leak-check.sh" "$repo" preview..merge-input
check grep -q '(issue key TEST-NNN)' "$tmp/output"
check reject env TRACER_DEFAULT=preview bash "$scripts/land.sh" merge "$repo" merge-input "$sha" "$tmp/message" "own: test fixture"
check test "$(git -C "$repo" rev-parse HEAD)" = "$base"
clean_sha=$(git -C "$repo" rev-parse clean-input)
check bash "$scripts/leak-check.sh" "$repo" preview..clean-input
for line in '- Private names: `clean input`' '- **Private names:** `clean input`'; do
  printf '%s\n' "$line" > "$names"
  check reject bash "$scripts/leak-check.sh" "$repo" preview..clean-input
  check grep -q '(machine name)' "$tmp/output"
done
# leak-check.sh: no private names loaded is a failure, never a clean scan.
rm "$names"
check reject bash "$scripts/leak-check.sh" "$repo" preview..clean-input
check grep -q '^no private names loaded' "$tmp/output"
check reject env TRACER_DEFAULT=preview bash "$scripts/land.sh" merge "$repo" clean-input "$clean_sha" "$tmp/message" "own: test fixture"
printf 'fixture-host\n' > "$HOME/.t3/leak-patterns.txt"
check bash "$scripts/leak-check.sh" "$repo" preview..clean-input
rm "$HOME/.t3/leak-patterns.txt"
printf '%s\n' '- Private names: `fixture-host`' > "$names"
# review-msg.sh: the fix pointer takes one decision line, not more.
check test "$(bash "$scripts/review-msg.sh" fix mcp:t 'keep the old format' | tail -1)" = 'Decision: keep the old format'
check test "$(bash "$scripts/review-msg.sh" fix mcp:t | wc -l)" -eq 1
check reject bash "$scripts/review-msg.sh" fix mcp:t $'one\ntwo'
# brief.sh: every template prints, and the ones that launch a T3 worker ask for a REPORT.
for t in worker handoff pointer subtracer cloud; do check test -n "$(bash "$scripts/brief.sh" "$t")"; done
check grep -q 'REPORT sent with' <(bash "$scripts/brief.sh" worker)
check reject bash "$scripts/brief.sh" nothing
check env TRACER_DEFAULT=preview bash "$scripts/land.sh" merge "$repo" clean-input "$clean_sha" "$tmp/message" "own: test fixture"
check test "$(git -C "$repo" rev-parse HEAD^2)" = "$clean_sha"
git -C "$repo" switch -q main
cat > "$tmp/bin/ssh" <<'SH'
#!/usr/bin/env bash
shift
exec bash -c "$*"
SH
chmod +x "$tmp/bin/ssh"
export PATH="$tmp/bin:$PATH"
git -C "$repo" branch local/active
git -C "$repo" worktree add -q "$tmp/active" local/active
check reject bash "$scripts/land.sh" drop-remote-ref "$repo" test "$repo" local/active main
check git -C "$tmp/active" rev-parse --verify HEAD
check reject bash "$scripts/land.sh" drop-remote-ref "$repo" test "$repo" main main
git -C "$repo" branch local/merged
check bash "$scripts/land.sh" drop-remote-ref "$repo" test "$repo" local/merged main
check reject git -C "$repo" show-ref --verify refs/heads/local/merged
git -C "$repo" branch local/unmerged feature
git -C "$repo" -c core.hooksPath=/dev/null commit -q --allow-empty -m later
git -C "$repo" branch -f local/unmerged HEAD
check reject bash "$scripts/land.sh" drop-remote-ref "$repo" test "$repo" local/unmerged feature
# Simulate another actor advancing the helper after validation, before deletion.
export REAL_GIT=$(command -v git)
export ADVANCED_TIP=$(git -C "$repo" rev-parse local/unmerged)
cat > "$tmp/bin/git" <<'SH'
#!/usr/bin/env bash
if [ "${RACE_REF:-}" != "" ] && [ "${3:-}" = update-ref ] && [ "${4:-}" = -d ]; then
  "$REAL_GIT" -C "$2" update-ref "$RACE_REF" "$ADVANCED_TIP"
fi
exec "$REAL_GIT" "$@"
SH
chmod +x "$tmp/bin/git"
git -C "$repo" branch local/race feature
export RACE_REF=refs/heads/local/race
check reject bash "$scripts/land.sh" drop-remote-ref "$repo" test "$repo" local/race feature
unset RACE_REF
check git -C "$repo" merge-base --is-ancestor "$ADVANCED_TIP" local/race
printf '{}\n' > "$repo/.mcp.json"
git -C "$repo" worktree add -q "$tmp/broken" -b seed-broken feature
printf 'block\n' > "$tmp/broken/.claude"
check reject bash "$scripts/seed-worktree.sh" "$tmp/broken"
note=$(git -C "$tmp/broken" rev-parse --path-format=absolute --git-dir)/tracer-seed
check grep -q '^seed failed' "$note"
git -C "$repo" worktree add -q "$tmp/success" -b seed-success feature
check bash "$scripts/seed-worktree.sh" "$tmp/success"
note=$(git -C "$tmp/success" rev-parse --path-format=absolute --git-dir)/tracer-seed
check grep -q '^seed done' "$note"
# seed-worktree.sh: pnpm installs (stub tool), never copies; a second run keeps it
printf 'lockfileVersion: 9\n' > "$repo/pnpm-lock.yaml"
git -C "$repo" add pnpm-lock.yaml
git -C "$repo" commit -q -m pnpm
mkdir -p "$repo/node_modules/from-main"
printf '#!/bin/sh\nmkdir -p node_modules/from-store\n' > "$tmp/bin/pnpm"
chmod +x "$tmp/bin/pnpm"
git -C "$repo" worktree add -q "$tmp/pnpm" -b seed-pnpm main
check bash "$scripts/seed-worktree.sh" "$tmp/pnpm"
note=$(git -C "$tmp/pnpm" rev-parse --path-format=absolute --git-dir)/tracer-seed
check grep -q '^node_modules: installed (pnpm install' "$note"
check test -d "$tmp/pnpm/node_modules/from-store"
check test ! -e "$tmp/pnpm/node_modules/from-main"
check bash "$scripts/seed-worktree.sh" "$tmp/pnpm"
check grep -q '^node_modules: kept the existing one' "$note"
rm -f "$tmp/bin/pnpm"
# seed-worktree.sh: copied dependencies (npm) are kept by a second run too, and
# a failure keeps its reason in the note.
git init -q -b main "$tmp/npm-repo"
printf '{}\n' > "$tmp/npm-repo/package-lock.json"
printf 'node_modules/\n' > "$tmp/npm-repo/.gitignore"
git -C "$tmp/npm-repo" add .
git -C "$tmp/npm-repo" commit -q -m npm
mkdir -p "$tmp/npm-repo/node_modules/from-main"
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/npm"
chmod +x "$tmp/bin/npm"
git -C "$tmp/npm-repo" worktree add -q "$tmp/npm" -b seed-npm
check bash "$scripts/seed-worktree.sh" "$tmp/npm"
note=$(git -C "$tmp/npm" rev-parse --path-format=absolute --git-dir)/tracer-seed
check grep -q '^node_modules: copied from the main checkout' "$note"
check bash "$scripts/seed-worktree.sh" "$tmp/npm"
check grep -q '^node_modules: kept the existing one' "$note"
check grep -q '^seed done' "$note"
check test ! -e "$tmp/npm/.node_modules.seeding"
printf '.env\n' >> "$tmp/npm-repo/.gitignore"
printf 'A=1\n' > "$tmp/npm-repo/.env"
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/cp"
chmod +x "$tmp/bin/cp"
check reject bash "$scripts/seed-worktree.sh" "$tmp/npm"
rm -f "$tmp/bin/cp" "$tmp/bin/npm"
check grep -q '^seed failed: could not copy .env' "$note"
check reject grep -q '^seed failed: exit' "$note"
# seed-worktree.sh: .python-version + requirements-dev.txt get a .venv from uv
# (Linux and macOS only: a uname stub stands in for Linux on Windows).
git init -q -b main "$tmp/py-repo"
printf '3.13.4\n' > "$tmp/py-repo/.python-version"
printf 'pytest\n' > "$tmp/py-repo/requirements-dev.txt"
printf 'requests\n' > "$tmp/py-repo/requirements.txt"
printf '.venv/\n' > "$tmp/py-repo/.gitignore"
git -C "$tmp/py-repo" add .
git -C "$tmp/py-repo" commit -q -m py
mkdir -p "$tmp/linux"
printf '#!/bin/sh\necho Linux\n' > "$tmp/linux/uname"
printf '#!/bin/sh\necho "$*" >> "%s"\n[ "$1" = venv ] && mkdir -p .venv/bin && : > .venv/bin/python\nexit ${UV_STUB_EXIT:-0}\n' "$tmp/uv.log" > "$tmp/linux/uv"
chmod +x "$tmp/linux/uname" "$tmp/linux/uv"
git -C "$tmp/py-repo" worktree add -q "$tmp/py" -b seed-py
check env PATH="$tmp/linux:$PATH" bash "$scripts/seed-worktree.sh" "$tmp/py"
note=$(git -C "$tmp/py" rev-parse --path-format=absolute --git-dir)/tracer-seed
check grep -q '^\.venv: installed (uv venv --python 3.13.4; uv pip install -r requirements-dev.txt)' "$note"
check grep -qx 'venv -q --python 3.13.4 .venv' "$tmp/uv.log"
check grep -qx 'pip install -q --python .venv/bin/python -r requirements-dev.txt' "$tmp/uv.log"
check env PATH="$tmp/linux:$PATH" bash "$scripts/seed-worktree.sh" "$tmp/py"
check grep -q '^\.venv: kept the existing one' "$note"
# A failing uv never fails the seed and leaves no half-made .venv.
git -C "$tmp/py" rm -q requirements-dev.txt
rm -rf "$tmp/py/.venv"
check env PATH="$tmp/linux:$PATH" UV_STUB_EXIT=1 bash "$scripts/seed-worktree.sh" "$tmp/py"
check grep -q '^\.venv: left to the worker (uv failed for requirements.txt' "$note"
check grep -q '^seed done' "$note"
check test ! -e "$tmp/py/.venv"
# preflight-snapshot.sh: repo info, config, cached ids, worktrees
mkdir -p "$HOME/.t3/private/repo"
printf '{"projectId":"proj-123"}\n' > "$HOME/.t3/private/repo/ids.json"
snap=$(bash "$scripts/preflight-snapshot.sh" "$repo")
check grep -q 'repo: .* (main, client, umbrella=no)' <<< "$snap"
check grep -q 'config: projectKeys=TEST' <<< "$snap"
check grep -q 'cached-ids(' <<< "$snap"
check grep -q 'proj-123' <<< "$snap"
check grep -q 'worktrees(' <<< "$snap"
# remote-run.sh: snapshot with uncommitted and new files, run "there", exit code passthrough, clean
mkdir -p "$HOME/.claude/skills/tracer"
cp -r "$scripts" "$HOME/.claude/skills/tracer/scripts"
git clone -q "$repo" "$tmp/linked"
# The npm stub reads stdin, as some installers do: it must not swallow the rest of the remote script.
printf '#!/bin/sh\nmkdir -p node_modules\n' > "$tmp/bin/pnpm"
printf '#!/bin/sh\ncat >/dev/null\nmkdir -p node_modules\n' > "$tmp/bin/npm"
# uv runs inside seed-worktree.sh (install mode): same rule for the seed step.
printf '#!/bin/sh\ncat >/dev/null\nmkdir -p .venv\n' > "$tmp/bin/uv"
chmod +x "$tmp/bin/uv"
printf '#!/bin/sh\nmkdir -p vendor\n' > "$tmp/bin/composer"
chmod +x "$tmp/bin/pnpm" "$tmp/bin/npm" "$tmp/bin/composer"
git -C "$repo" worktree add -q "$tmp/rr" -b rr-task main
printf 'committed\n' > "$tmp/rr/tracked.txt"
printf '{}\n' > "$tmp/rr/package-lock.json"
printf '{}\n' > "$tmp/rr/composer.lock"
printf 'version = 1\n' > "$tmp/rr/uv.lock"
git -C "$tmp/rr" add tracked.txt package-lock.json composer.lock uv.lock
git -C "$tmp/rr" -c core.hooksPath=/dev/null commit -q -m tracked
printf 'from-windows\n' > "$tmp/rr/new-file.txt"
printf 'edited\n' > "$tmp/rr/tracked.txt"
# Copy-mode lockfiles that differ from the linked checkout's are installed there, each by its own tool.
rr_out=$(cd "$tmp/rr" && bash "$scripts/remote-run.sh" run test "$tmp/linked" bash -c 'cat new-file.txt tracked.txt; ls -d node_modules vendor')
check grep -q 'from-windows' <<< "$rr_out"
check grep -q 'edited' <<< "$rr_out"
check grep -q '^node_modules$' <<< "$rr_out"
check grep -q '^vendor$' <<< "$rr_out"
# clean refuses when the remote checkout is gone, instead of deleting blind.
check reject bash "$scripts/remote-run.sh" clean test "$tmp/missing-root" rr-task
# From a main checkout only the committed tree travels.
main_out=$(cd "$repo" && printf 'x\n' > uncommitted.txt && bash "$scripts/remote-run.sh" run test "$tmp/linked" ls)
check reject grep -q 'uncommitted.txt' <<< "$main_out"
rm -f "$repo/uncommitted.txt"
check test -z "$(git -C "$tmp/rr" diff --cached --name-only)"
set +e
(cd "$tmp/rr" && bash "$scripts/remote-run.sh" run test "$tmp/linked" bash -c 'exit 5') >/dev/null 2>&1
rr_rc=$?
set -e
check test "$rr_rc" -eq 5
check bash "$scripts/remote-run.sh" clean test "$tmp/linked" rr-task
check bash "$scripts/remote-run.sh" clean test "$tmp/linked" main
check test -z "$(ls -d "$HOME"/.t3/worktrees/run-linked-*/rr-task-*/ 2>/dev/null)"
check test -z "$(git -C "$tmp/linked" for-each-ref refs/tracer-run)"
# run-quiet.sh: trims verbose green output while surfacing alerts & preserving non-zero exit codes
rq_green=$(bash "$scripts/run-quiet.sh" bash -c 'for i in $(seq 1 50); do [ "$i" -eq 5 ] && echo "SKIPPED [postgresql] test_pg" || echo "ok line $i"; done')
check grep -q '^exit=0 (50 lines, log: ' <<< "$rq_green"
check grep -q 'SKIPPED \[postgresql\] test_pg' <<< "$rq_green"
check grep -q 'ok line 50' <<< "$rq_green"
check reject grep -q 'ok line 10' <<< "$rq_green"
set +e
rq_red=$(bash "$scripts/run-quiet.sh" bash -c 'for i in $(seq 1 150); do echo "step $i"; done; echo "AssertionError: boom"; exit 7')
rq_rc=$?
set -e
check test "$rq_rc" -eq 7
check grep -q '^exit=7 (151 lines, log: ' <<< "$rq_red"
check grep -q 'AssertionError: boom' <<< "$rq_red"
check reject grep -q '^step 1$' <<< "$rq_red"
# check-report.sh: REPORT and VERDICT formats, read from worker-rules.md and reviewer-rules.md
cr="$scripts/check-report.sh"
report() { printf '%s\n' 'REPORT TRC-7' "- Status: ${1:-done}" "- Branch: ${2:-trc-7-fix @ 0123456789ab; worktree clean: yes}" \
  '- Changed: parser fix; no docs; superpowers:systematic-debugging' '- Checks: npm test → 0, Windows. Red first: parse.test failed before' \
  '- Reviews: code-review, 0123456789ab → 1 fixed, 0 backlog, 0 dropped' '- Backlog: none' '- Left behind: none' '- For Mattia: none' '- Decided alone: none' '- Not verified: none'; }
verdict() { printf '%s\n' 'VERDICT TRC-7' "- Reviewed SHA: ${1:-0123456789ab}" "- Outcome: ${2:-clean}" '- Owned files: pass' \
  '- Weakened checks: pass' '- Client/docs hygiene: pass' "- Fix now: ${3:-none}" '- Backlog: none' '- Drop: 2'; }
report > "$tmp/r"; check bash "$cr" "$tmp/r"
report | sed 's/$/\r/' > "$tmp/r"; check bash "$cr" "$tmp/r"
report | grep -v '^- Checks:' > "$tmp/r"; check reject bash "$cr" "$tmp/r"; check grep -q 'missing field "- Checks:"' "$tmp/output"
report | grep -v '^- Backlog:' > "$tmp/r"; check reject bash "$cr" "$tmp/r"; check grep -q 'missing field "- Backlog:"' "$tmp/output"
report 'finished' > "$tmp/r"; check reject bash "$cr" "$tmp/r"
report 'blocked (no database)' > "$tmp/r"; check bash "$cr" "$tmp/r"
report done 'trc-7-fix; worktree clean: yes' > "$tmp/r"; check reject bash "$cr" "$tmp/r"
report | sed '2{h;d;};3G' > "$tmp/r"; check reject bash "$cr" "$tmp/r"; check grep -q 'out of order' "$tmp/output"
printf 'REPORT TRC-7\nSupersedes earlier reports: new SHA 0123456789ab\n' > "$tmp/r"; check bash "$cr" "$tmp/r"
printf 'Report for TRC-7\n' > "$tmp/r"; check reject bash "$cr" "$tmp/r"
verdict > "$tmp/v"; check bash -c 'bash "$1" - < "$2"' _ "$cr" "$tmp/v"
verdict 0123456789ab fix-now '1 finding: #3 null deref on empty cart' > "$tmp/v"; check bash "$cr" "$tmp/v"
verdict 0123456789ab clean '1 finding: #3' > "$tmp/v"; check reject bash "$cr" "$tmp/v"
verdict 0123456789ab fix-now none > "$tmp/v"; check reject bash "$cr" "$tmp/v"
verdict 0123456789ab clean 0 > "$tmp/v"; check bash "$cr" "$tmp/v"
verdict | grep -v '^- Backlog:' > "$tmp/v"; check reject bash "$cr" "$tmp/v"; check grep -q 'missing field "- Backlog:"' "$tmp/output"
verdict | sed 's/^- Backlog: none$/- Backlog:\n  - Export loads all rows; src\/export.ts:42; slow at 200k rows; stream them\n  - No test for an empty file; src\/import.ts:10; edge case; add one/' > "$tmp/v"; check bash "$cr" "$tmp/v"
verdict | sed 's/^- Backlog: none$/- Backlog:/' > "$tmp/v"; check reject bash "$cr" "$tmp/v"; check grep -q 'empty field "Backlog"' "$tmp/output"
report | sed 's/^- Backlog: none$/- Backlog:\n  - Export loads all rows; src\/export.ts:42; slow at 200k rows; stream them/' > "$tmp/r"; check bash "$cr" "$tmp/r"
report | sed 's/^- Checks: .*$/- Checks:\n  stray note/' > "$tmp/r"; check reject bash "$cr" "$tmp/r"; check grep -q 'empty field "Checks"' "$tmp/output"
verdict 0123456789ab fix-now | sed 's/^- Fix now: .*$/- Fix now:\n  1. #3 null deref on empty cart; any empty cart/' > "$tmp/v"; check bash "$cr" "$tmp/v"
verdict 0123456789ab maybe > "$tmp/v"; check reject bash "$cr" "$tmp/v"
verdict main > "$tmp/v"; check reject bash "$cr" "$tmp/v"
check grep -q '^- Outcome: clean | fix-now$' <<< "$(bash "$cr" --template VERDICT)"
check reject bash "$cr" --template OTHER
# codex-quota.sh: usage snapshots and limit errors from fake Codex session logs
cq="$scripts/codex-quota.sh"; cx="$tmp/codex"; d0=1728000000   # a UTC midnight
quota() { CODEX_HOME="$cx" TZ=UTC TRACER_NOW="$1" bash "$cq" > "$tmp/output" 2>&1; }
snap() { mkdir -p "$cx/sessions"; printf '{"rate_limits":{"limit_id":"codex","primary":{"used_percent":%s,"window_minutes":300,"resets_at":%s},"secondary":{"used_percent":%s,"window_minutes":10080,"resets_at":%s},"credits":null}}\n' "$@" > "$cx/sessions/rollout-a.jsonl"; }
check quota $d0; check grep -q '^unknown' "$tmp/output"
snap 52.0 $((d0+3600)) 26.0 $((d0+86400)); check quota $d0; check grep -qx 'ok 5h=52% week=26%' "$tmp/output"
snap 87.0 $((d0+3600)) 26.0 $((d0+86400)); check reject quota $d0; check grep -qx 'low 5h=87% week=26% (5h resets 01:00)' "$tmp/output"
snap 40.0 $((d0+3600)) 91.0 $((d0+86400)); check reject quota $d0; check grep -q '^low' "$tmp/output"
snap 95.0 $((d0+3600)) 26.0 $((d0+86400)); check quota $((d0+7200)); check grep -qx 'ok 5h=0% week=26%' "$tmp/output"
snap 52.0 $((d0+86400)) 26.0 $((d0+86400))
printf '{"payload":{"error":{"message":"You have hit your usage limit, try again at 3:53 PM.","codex_error_info":"usage_limit_exceeded"},"completed_at":%s}}\n' $((d0+50400)) > "$cx/sessions/rollout-b.jsonl"
check reject quota $((d0+50460)); check grep -qx 'blocked until 15:53' "$tmp/output"
check quota $((d0+57240)); check grep -q '^ok' "$tmp/output"
echo "$failures failures; fixtures: $tmp"
test "$failures" -eq 0
