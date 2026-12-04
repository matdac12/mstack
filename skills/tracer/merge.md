# Review, merge, push, settle

Read this file at the first review, merge, push, settle, or worktree cleanup.

## Review

Every code branch gets two reviews: the one in the worker's thread (`worker-rules.md`: its skill's review, or one `code-review` pass) and one **independent SHA-pinned verdict** you launch. Keep raw full diffs out of your context.

1. **Deterministic check (small output only):** `git log --oneline <defaultBranch>..<branch>`, `git diff --stat <defaultBranch>...<branch>`, `git -C <path> status --porcelain`, and overlap against recent merges (`git diff --stat $(git merge-base <defaultBranch> <branch>)..<defaultBranch>`).
   - Disjoint from what merged since + clean `git merge-tree --write-tree`: merge directly after review. Otherwise ask the worker to rebase first.
   - The skill in the report's Changed line matches the brief's `Skill:` (a swap goes to Mattia); docs match user-visible changes; any rejected command or workaround goes straight to Mattia.
   - **Fix work:** verify `Red first` failed on the fix's parent commit when cheap; a fix marked "hypothesis, not verified on <where>" merges only after telling Mattia.
2. **Independent review:** always its own read-only Review thread (`kinds.md`; launch per `workers.md`, title `<ISSUE-ID> · Review`), on the machine where the branch lives (on the Linux machine the range is `local/<defaultBranch>...<branch>`). You stay free while it runs, and its findings live in its thread, out of your context. Its verdict wakes you like any report. A review is never a `delegate_task` child or subagent of yours, whatever the model.
   - **Reviewer:** GPT 6.2 Sol by default. When Codex hits its limit or is unavailable, switch to Gemini 4 Neon for the rest of the session; Claude Fable 5.2 only when both are unavailable (it is expensive). Record the switch on the issue and tell Mattia in one line, without asking.
   - **Effort by risk, your call:** `medium` by default (normal changes, additive migrations, shared code, epics); `low` for small changes; `high` only for security, patient or user safety, destructive or data-rewriting migrations, DB create/drop, and a change about to be deployed.
   - **Skip it** only for trivial changes (a few lines of docs or config with no behavior), and say so in one line.
   - **Two reviewers in parallel** (same brief, blind to each other) only when Mattia asks.
   - **Brief:** branch, diff range (`<defaultBranch>...<branch>`), base + reviewed SHA, one paragraph of intent, docs touched, invariants backed by constraints/contracts/tests, the project's real scale from private notes (who uses it, how many users, records or messages a day), and the **act-now bar** verbatim: "Act-now means a blocker (P0/P1): a bug this diff introduces or makes reachable that can really happen at this project's scale and usage. Cite the changed line and name the trigger in one line: who does what, and what breaks. Before reporting one, verify it: trace the real caller and its guards, check the code before the change, and give a small reproduction or the code path that proves it. Drop what you cannot prove and merge duplicates. Security, safety and data-loss risks are act-now when the trigger is plausible, even if rare. Pre-existing problems and worthwhile hardening go to Follow-up; style and implausible cases are Dismissed. No blocker left: the outcome is clean." The author rewrites no history while the review runs. The reviewer inspects the full diff in its fresh context and writes every finding in its own thread, numbered, each with severity, file:line, evidence and the fix it expects. Its brief's `Report:` paragraph sends you only this verdict instead of a REPORT (no praise; `clean` is valid):
     ```
     VERDICT <ISSUE-ID>
     - Reviewed SHA: <full or 12-char SHA>
     - Outcome: clean | act-now
     - Owned files: pass | violations (<paths>)
     - Weakened checks: pass | hits (<skipped/deleted tests, loosened asserts, raised timeouts, new lint-disable/allowlist>)
     - Client/docs hygiene: pass | hits (<issue keys, tracker names, machine names, personal skills in tracked files/commits>)
     - Act-now: <count + finding numbers, each with a 1-line title and its trigger; details in the review thread> | none
     - Follow-up: <count + 1-line list> | 0
     - Dismissed: <count>
     ```
3. **Inline hunk inspection (exception only):** open specific hunks yourself only for a merge conflict, a destructive migration or security change, a weakened-check hit, or an act-now finding that needs your call.
4. **Leaks, every repo:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh <repo root> <defaultBranch>..<branch>` (`land.sh merge` also runs it). A hit goes back to the worker to rewrite branch history (amend/rebase), never a fix commit on top.
5. **Triage:** the reviewer has already sorted findings into act-now, follow-up and dismissed. Follow-ups go on the task's follow-up issue. Any weakened-check, hygiene or security hit goes to Mattia before merge.
6. **One fix round: findings go straight to the worker.** For act-now, send the worker a pointer, never the findings: `"Read review thread <REVIEW_THREAD_ID> (t3_thread_read, view messages): fix its act-now findings test-first, push back with evidence on any you think wrong, then report with the new SHA (worker-rules.md, Review findings)."` The worker's report lists fixed and rejected findings. Then send the **recheck** to the same Review thread (mode `auto`): old + new SHAs and the worker's rejections with their reasons. The recheck reads only `git diff <old>..<new>`: it confirms each fix and flags only a bug the fix itself introduced, never new findings on unchanged code. After it, merge; anything left becomes a follow-up issue. Exception: an act-now still open in security, safety, data loss or a change about to be deployed goes to Mattia, never dismissed by you; so does a finding the reviewer still holds after the worker rejected it. Complete every review, fix round and full suite before starting a hand-check preview.

Report to Mattia in a few lines: what changed, verification status, act-now findings, follow-up/dismissed counts, and your recommendation. Route manual checks to a Guide thread (`kinds.md`) only once the suite and review are green and fixes are integrated.

## Merge

A yes naming the branches ("merge all three"), or a covering grant (`SKILL.md`), counts once reviewed with no alarms; dirty target, red checks, or out-of-boundary conflicts mean stop and ask. A yes to merge is never a yes to push. Merge one branch at a time (Mattia's order or dependency order, else larger first). `t3_thread_wait` until the worker is idle before touching its branch; never interrupt it.

1. **Preconditions:** checkout on `<targetBranch>`, clean tracked tree, no merge/rebase in progress (if dirty, ask commit vs stash). Confirm the source tip still equals the reviewed SHA; if it moved, review the new commits first.
2. Write the merge message to a file (`m=$(mktemp)`, quoted heredoc; no issue keys in client repos). Run `bash ~/.claude/skills/tracer/scripts/land.sh merge "<target checkout>" "<source branch>" "<reviewed SHA>" "$m"` (prefix `TRACER_DEFAULT="<target branch>"` for a non-default target; append `<ssh> <root> <label>` for a branch on the Linux machine). Run as its own command and check the exit status.
3. **Conflicts:** `land.sh` aborts on conflict so the target stays clean. Resolve in the worker's idle, clean worktree: merge `<targetBranch>` into the branch, resolve only conflicting hunks preserving both intents, confirm no markers, rerun checks, commit, retry. Unclear intent or out-of-boundary files: stop and ask.
4. **Verify** the merged result (full required suite: typecheck, lint, service-gated variants touched):
   - **Reuse a check** only if real log output proves it passed on a clean checkout of the identical Git tree (`git rev-parse <commit>^{tree}`) with the required command, toolchain, config and service variants (exact commit if history-dependent; skipped variants prove nothing). A run on the Linux machine counts for platform-independent code (web, API, libraries); a Windows app's final check runs on Windows.
   - **Run uncovered checks** on the merged tree: heavy suites on the Linux machine, or WSL when it is off (`bash ~/.claude/skills/tracer/scripts/remote-run.sh run <ssh | wsl> <remote root> <command...>` from the main checkout, which sends the committed tree only), quick or Windows-only ones locally through `run-quiet.sh`. Record reused evidence + source, or command + exit code + machine.
   - **Safe setup:** on a lockfile change, run a frozen install before checks. Confirm DB tests target a disposable DB with a unique container name + loopback port.
   - **Known-red baseline:** only failures listed by name on a tracker issue count as baseline locally; they still count as red for push (ask Mattia explicitly and name them). No lenient wrapper scripts.
5. **Green:** set the issue `Done` (or `In Review` with "hand check owed" and `assignee: "you"`), then send rebase notices. **Red:** `git revert -m 1 --no-edit HEAD` + `git commit --amend -F "$m"` saying why (never `reset --hard`, never fix-forward on a red target), issue back to `In Review`/blocked, tell Mattia, and tell that worker `"your merge was reverted; fix on your branch and do not rebase"` (no rebase notice: it would drop its commits). To re-merge, revert the revert (or cherry-pick) and confirm `git diff <targetBranch>...<branch>` is nonempty. Twice reverted for the same check: `SKILL.md`'s stuck rule. Still red after the revert: find the culprit among recent merges.
6. Only then proceed to the next branch. Two finished branches touching the same files: rehearse them together first (`rare-cases.md`).

## Rebase notice (after each green merge)

Settle the merged worker first so it gets no notice. For every active worker based on `<targetBranch>` with unmerged commits (`git log --oneline <targetBranch>..<branch>` nonempty), except a just-reverted one, send via `t3_thread_send` (mode per `workers.md`): `"<targetBranch> moved: <ISSUE> is merged. When your current step is committed, rebase onto <targetBranch> and rerun your checks (worker-rules.md: which conflicts you resolve, and when you report)."` Workers on the Linux machine: sync first (`remote.md`) and name `local/<targetBranch>`. Launch no new worker from `<targetBranch>` until verified green. Sub-tracers use `subtracer.md`'s wording.

## Push

Merge and verify locally first. Use the approved remote/branch.
1. Fetch the destination remote, resolve the verified local tip SHA, show outgoing commits against the remote-tracking tip (or the remote default branch for a new branch).
2. **Standalone leak check before every push:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh "<repo root>" "<base>..<verified SHA>"` as its own command; confirm exit 0. Any hit stops the push for local history rewrite.
3. Push explicitly: `git push <remote> <verified SHA>:refs/heads/<destination branch>`. Never force.

Rejected or origin moved: integrate locally, re-verify, show the revised set, re-ask. Timeout: fetch and inspect before retrying. No PRs unless asked. Then write the one **landed** comment on the issue: verdict + merge + push (+ deploy) together (`SKILL.md`, Tracker discipline).

## Deploy

Only on Mattia's explicit request (never covered by a grant). Multi-step live deploys or VM cycle monitoring run in an Operational/Release worker (`kinds.md`). Verify health and report the serving version.

## Settle and clean up

Automatic (without asking) for threads **you** launched only (never another orchestrator's).

**Settle** (`t3_thread_organize {"action":"settle","threadId":"<id>"}`; archive only if asked) as soon as unneeded:
- Code threads: once the merge is verified (if it owns an active hand-check preview, wait until Mattia finishes that area).
- Review threads: once the branch merges or is dropped (fix rounds and rechecks need its findings).
- Investigate threads: once the report is recorded.
- Design / Interview guide threads: once execution launches from their plan or the design is dropped (keep the worktree until merge).
- Hand-check guides: once the outcome is recorded and the preview is finished.
- Cancelled/abandoned threads: immediately.

Settle subagents together (`t3_thread_list {"settled":false,"includeSubagents":true}`, parallel batches). Never settle a running thread (`t3_thread_wait` first), a pending-request thread, an unrecorded-report thread, or the owner of an unmerged branch. Tell Mattia in one line what you settled.

**Clean up** each finished task's worktree in order (a running thread, server or `agent-browser` locks Windows folders):
1. Settle its threads; stop any dev server or orphaned browser daemon (`agent-browser`, headless `chrome`/`chromium`) running from that worktree (match the path in `Win32_Process`, never stop `claude.exe`).
2. `git -C <path> status --ignored`: copy out any gitignored backups/artifacts named in the report.
3. Run the one cleanup path: `bash ~/.claude/skills/tracer/scripts/cleanup-task.sh <repo root> <path> <branch> <defaultBranch>` (copies new `.env*` to the main checkout first; enforces `tracer.sharedEnvKeys`; removes the worktree, dependency folders and branch). Pass `--drop-db <name>` for every merged task with no hand check owed (uses git config `tracer.dropDbCommand` + `tracer.scratchDbPrefix`; if private notes name scratch DBs and these are empty, give Mattia the two `git config` lines once and never set the drop command yourself). Only on Mattia's yes: `--force-unmerged`, or `--drop-db` for unmerged/hand-check-owed tasks.
4. On the Linux machine: sync first (`land.sh sync`, so `local/<defaultBranch>` holds the merge), then a merged worker worktree goes with `ssh <ssh> bash -s -- <root> <path> <branch> local/<defaultBranch> < ~/.claude/skills/tracer/scripts/remove-worktree.sh`; a task whose worker used `remote-run.sh` also gets `bash ~/.claude/skills/tracer/scripts/remote-run.sh clean <ssh> <remote root> <branch>`.
5. On refusal, report its one line and leave the worktree; hand Mattia the exact valid PowerShell command (`env-rules.md`) and repeat any remaining blocked cleanups in `close-of-day.md`. Delete merged origin branches only with his OK.
