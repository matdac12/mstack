# Review, merge, push, settle

Read this file at the first review triage, merge, push, settle, or worktree cleanup.

## Review (SHA-pinned verdict by default)

Keep raw full diffs out of the main Tracer context. Review by combining **deterministic checks** with a **fresh-context SHA-pinned verdict**:

1. **Deterministic check (small output only):** run `git log --oneline <defaultBranch>..<branch>`, `git diff --stat <defaultBranch>...<branch>`, `git -C <path> status --porcelain`, and overlap against recent merges (`git diff --stat $(git merge-base <defaultBranch> <branch>)..<defaultBranch>`).
   - Disjoint from what merged since + clean `git merge-tree --write-tree`: merge directly (step 4 verifies). Otherwise ask the worker to rebase first.
   - Check `Skill used` matches the brief's `Skill:` line (a swap goes to Mattia), `Docs touched` matches user-visible changes, and any rejected command/workaround goes straight to Mattia.
   - For **fix work**, verify `Red first` failed on the fix's parent commit when cheap; a fix marked `"hypothesis, not verified on <where>"` merges only after telling Mattia.
2. **Fresh-context SHA-pinned verdict:**
   - **Risky diffs** (migrations, security, DB/connection, shared code, epics): already covered by the independent second-model reviewer (`kinds.md`).
   - **Low-risk diffs** (no second-model review): run one fast read-only diff-audit subagent (`Claude Haiku 5.5` / `Gemini 4 Hydrogen` / native read-only subagent) inspecting `<defaultBranch>...<branch>` against the brief/plan and returning the exact contract below.
   - **Required verdict contract (max ~10 lines):**
     ```
     VERDICT <ISSUE-ID>
     - Reviewed SHA: <full or 12-char SHA>
     - Outcome: clean | act-now
     - Owned files: pass | violations (<paths>)
     - Weakened checks: pass | hits (<skipped/deleted tests, loosened asserts, raised timeouts, new lint-disable/allowlist>)
     - Client/docs hygiene: pass | hits (<issue keys, tracker names, machine names, personal skills in tracked files/commits>)
     - Act-now: <severity, file:line, 1-line evidence> | none
     - Follow-up: <count + 1-line list> | 0
     - Dismissed: <count>
     ```
3. **Inline hunk inspection (exception only):** Main Tracer opens specific hunks inline **only** when there is a merge conflict, a destructive migration/security change, a weakened-check hit, or an act-now finding that needs your call.
4. **Leaks, every repo:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh <repo root> <defaultBranch>..<branch>` (`land.sh merge` also runs it automatically). A hit goes back to the worker to rewrite branch history (amend/rebase), never a fix commit on top.
5. **Pin & triage:** record the reviewed branch SHA in the Traccia review comment. Triage findings into **act now** (back to worker before merge), **follow-up** (task's follow-up issue), or **dismissed** (1-line reason: untouched code, ruled out by types/callers, or pure taste). Any weakened-check hit goes to Mattia before merge.

**Independent review brief details:** include base + reviewed SHA, supported inputs, invariants backed by constraints/contracts/tests, and realistic volumes/limits from private notes. For a recheck, give old + new SHAs, accepted findings, and unresolved questions (widen only if fixes changed scope/invariants).

Report to Mattia in a few lines: what changed, verification status, act-now findings, follow-up/dismissed counts, and your recommendation. Route manual checks to a Guide thread (`kinds.md`) only once required suite + review are green and fixes are integrated.

## Merge

A yes naming the branches ("merge all three"), or a covering grant (`SKILL.md`), counts once reviewed with no alarms; dirty target, red checks, or out-of-boundary conflicts mean stop and ask. A yes to merge is never a yes to push. Merge one branch at a time (Mattia's order or dependency order, else larger first). `t3_thread_wait` until the worker is idle before touching its branch; never interrupt it.

1. **Preconditions:** checkout on `<targetBranch>`, clean tracked tree, no merge/rebase in progress (if dirty, ask commit vs stash). Confirm source tip still equals the reviewed SHA; if it moved, review new commits first.
2. Write merge message to a file (`m=$(mktemp)`, quoted heredoc; no issue keys in client repos). Run `bash ~/.claude/skills/tracer/scripts/land.sh merge "<target checkout>" "<source branch>" "<reviewed SHA>" "$m"` (prefix `TRACER_DEFAULT="<target branch>"` for non-default target; append `<ssh> <root> <label>` for remote source). Run as its own command and check exit status.
3. **Conflicts:** `land.sh` aborts on conflict so target stays clean. Resolve in the worker's idle, clean worktree: merge `<targetBranch>` into the branch, resolve only conflicting hunks preserving both intents, confirm no markers, rerun checks, commit, retry. Unclear intent or out-of-boundary files: stop and ask.
4. **Verify** the merged result (full required suite: typecheck, lint, service-gated variants touched):
   - **Reuse a check** only if actual log/CI output proves it passed on a clean checkout of the identical Git tree (`git rev-parse <commit>^{tree}`) with the required command, platform, toolchain, config and service variants (exact commit if history-dependent; skipped variants prove nothing).
   - **Run uncovered checks** on a different tree (full required suite unless the project defines an affected-check policy covering the diff). Prefix noisy suites/builds with `bash ~/.claude/skills/tracer/scripts/run-quiet.sh <command...>` to keep raw logs out of Tracer context while preserving exit codes, skipped/warning alerts, and failure tracebacks. Record reused evidence + source, or command + exit code for fresh runs.
   - **Safe setup:** on lockfile change, run frozen install before checks and refresh the linked machine's main checkout after syncing the real default branch. For remote verification, test in a detached scratch worktree on synced `local/<targetBranch>`, then remove it. Confirm DB tests target a disposable DB with unique container name + loopback port.
   - **Known-red baseline:** only failures listed by name on a tracker issue count as baseline locally; they still count as red for push (ask Mattia explicitly and name them). No lenient wrapper scripts.
   - **Project-declared remote CI gate:** if it requires a pushed ref, push only temporary `ci/<short-sha>` (needs yes/grant), merge only when target tree equals tested tree, delete `ci/` ref after, never push `<targetBranch>` to test.
5. **Green:** set issue `Done` (or `In Review` with "hand check owed" and `assignee: "you"`), then send rebase notices. **Red:** undo with `git revert -m 1 --no-edit HEAD` + `git commit --amend -F "$m"` explaining why (never `reset --hard`, never fix-forward on a red target), set issue back to `In Review`/blocked, tell Mattia. Do NOT send a rebase notice to the reverted worker (rebase would drop its commits); tell it `"your merge was reverted; fix on your branch and do not rebase"`. To re-merge later, revert the revert on `<targetBranch>` (or cherry-pick onto it) and confirm `git diff <targetBranch>...<branch>` is nonempty. Twice reverted for the same check -> stop fixing, write the shared premise on the issue, send an Investigate worker. Still red after revert -> stop and find the culprit among recent merges.
6. Only then proceed to the next branch.

## Integration rehearsal

When two finished branches touch the same files, do not hand-test them separately:
1. Detached scratch worktree (`git worktree add --detach ~/.t3/worktrees/<repo>/int-<ids> <defaultBranch>`, rerere on); merge both `--no-ff` and resolve conflicts as in Merge step 3.
2. Re-check compilation + full checks (rerere misses semantic additions outside hunks) and build release artifact (prototype builds only when Mattia asks).
3. One Guide thread runs the combined hand check. On Mattia's yes, run Merge step 2 with the rehearsal commit SHA as both source and reviewed SHA, verify per step 4, then remove the scratch worktree.

## Rebase notice (after each green merge)

Settle the merged worker first so it gets no notice. For every active worker based on `<targetBranch>` with unmerged commits (`git log --oneline <targetBranch>..<branch>` nonempty), except a just-reverted one, send via `t3_thread_send` (mode per `workers.md`): `"<targetBranch> moved: <ISSUE> is merged. When your current step is committed, rebase onto <targetBranch> and rerun your checks (worker-rules.md: which conflicts you resolve, and when you report)."` Launch no new worker from `<targetBranch>` until verified green. Sub-tracers use `subtracer.md`'s wording.

## Push

Merge and verify locally first. Use the approved remote/branch (and confirmed deploy environment if pushing deploys: `SKILL.md`, Grants).
1. Fetch destination remote, resolve verified local tip SHA, show outgoing commits against remote-tracking tip (or remote default branch for a new branch).
2. **Standalone leak check before every push** (including feature and `ci/` branches): run `bash ~/.claude/skills/tracer/scripts/leak-check.sh "<repo root>" "<base>..<verified SHA>"` as its own command; confirm exit 0 before pushing. Any hit stops the push for local history rewrite.
3. Push explicitly: `git push <remote> <verified SHA>:refs/heads/<destination branch>`. Never force.

Recommend CI when native/platform code changed. Rejected or origin moved: integrate locally, re-verify, show revised set, re-ask. Timeout: fetch and inspect before retrying. Feature branches may be pushed freely after `leak-check.sh` (unless they trigger CI/deploy); no PRs unless asked.
`"Push without CI"` = `[skip ci]` via an empty commit (`git commit --allow-empty -m "<IDS>: push ... [skip ci]"`, no `<IDS>` in client repos) rather than amending merge commits.

## Settle and clean up

Automatic (without asking) for threads **you** launched only (never another orchestrator's).

**Settle** (`t3_thread_organize {"action":"settle","threadId":"<id>"}`; archive only if asked) as soon as unneeded:
- Code threads: once merge is verified (if it owns an active hand-check preview, wait until Mattia finishes that area; systemd-unit previews don't hold the thread).
- Review / Investigate threads: once report is recorded.
- Design / Interview guide threads: once execution launches from their plan or design is dropped (keep worktree until merge).
- Hand-check guides: once outcome is recorded and preview is finished.
- Cancelled/abandoned threads: immediately.

Settle subagents together (`t3_thread_list {"settled":false,"includeSubagents":true}`, parallel batches). `t3_thread_wait` first if running. Never settle a running thread, pending-request thread, unrecorded-report thread, or owner of an unmerged branch. Tell Mattia in one line what you settled.

**Clean up** each finished task's worktree in order (running thread/server/`agent-browser` locks Windows folders):
1. Settle its threads; stop any dev server or orphaned browser daemon (`agent-browser`, headless `chrome`/`chromium`) running from that worktree (match path in `Win32_Process`, never stop `claude.exe`).
2. `git -C <path> status --ignored`: copy out any gitignored backups/artifacts named in the report.
3. Run the one cleanup path: `bash ~/.claude/skills/tracer/scripts/cleanup-task.sh <repo root> <path> <branch> <defaultBranch>` (copies new `.env*` to main checkout first; enforces `tracer.sharedEnvKeys`; removes worktree, dependency folders safely, and branch). Pass `--drop-db <name>` for every merged task with no hand check owed (uses git config `tracer.dropDbCommand` + `tracer.scratchDbPrefix`, never typed inline). Only on Mattia's yes: `--force-unmerged`, or `--drop-db` for unmerged/hand-check-owed tasks. Remote merged branches: `ssh <ssh> bash -s -- <root> <path> <branch> local/<defaultBranch> < ~/.claude/skills/tracer/scripts/remove-worktree.sh`.
4. On refusal, report its one line and leave the worktree; hand Mattia the exact valid PowerShell command (`env-rules.md`) and repeat any remaining blocked cleanups in `close-of-day.md`. Delete merged origin branches only with his OK.

## Deploy

Only on Mattia's explicit request (never covered by a grant). For multi-step live deploys or VM cycle monitoring, launch a dedicated Operational/Release worker (`kinds.md`). Verify health and report the serving version.
