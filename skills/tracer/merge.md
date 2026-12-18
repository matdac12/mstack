# Review, merge, push, settle

Read this file at the first review, merge, push, settle, or worktree cleanup.

## Review

Start with the worker's branch review (`worker-rules.md`). Choose whether to add an independent review from the actual changes and risk, even for a one-line patch. Keep full diffs out of your context.

1. **Deterministic check (small output only):** `git log --oneline <defaultBranch>..<branch>`, `git diff --stat <defaultBranch>...<branch>`, `git -C <path> status --porcelain`, and overlap against recent merges (`git diff --stat $(git merge-base <defaultBranch> <branch>)..<defaultBranch>`).
   - Disjoint from what merged since + clean `git merge-tree --write-tree`: merge directly after review. Otherwise ask the worker to rebase first.
   - The skill in the report's Changed line matches the brief's `Skill:` (a swap goes to Mattia); docs match user-visible changes; any rejected command or workaround goes straight to Mattia.
   - **Fix work:** verify `Red first` failed on the fix's parent commit when cheap; a fix marked "hypothesis, not verified on <where>" merges only after telling Mattia.
2. **Choose review depth** from the report and diff stat.
   - **Independent review required** if Mattia or the project requests it, scope is unclear, or the change affects shared behavior, security, data, safety, deployment or the strength of checks. A one-line permissions change qualifies.
   - **Worker review alone** for docs, tests or CI config only, or an isolated presentation change such as adjusting spacing or fixing a label. For app code the worker must confirm the change is presentation-only, with no change to behavior or contracts. If in doubt, use independent review.
   - To skip independent review, verify the worker reviewed the current branch tip, the full suite passed and no Fix now remains. Record the reason and SHA in the usual report. Use that SHA for landing, run steps 3–4 and proceed to the usual merge and hand-check rules. Steps 5–7 require an independent verdict.

   **Independent review:** launch its own read-only Review thread, `{"type":"root"}` workspace, title `<ISSUE-ID> · Review`, launched per `workers.md`, on the machine where the branch lives (on the Linux machine the range is `local/<defaultBranch>...<branch>`); never a `delegate_task` child or subagent of yours, whatever the model. Its findings stay in its thread, out of your context; its verdict wakes you like any report. The author rewrites no history while it runs.
   - **Reviewer:** GPT 6.2 Sol by default. When 3 or more reviews would run at the same time (a batch of 3, or a third while 2 run), alternate: every other one goes to Gemini 4 Neon, so the Codex quota lasts the day. Before each Codex review run `bash ~/.claude/skills/tracer/scripts/codex-quota.sh` on the machine where the review will run (Linux machine: `ssh <ssh> bash -s < ~/.claude/skills/tracer/scripts/codex-quota.sh`); `low` or `blocked` means Gemini 4 Neon for this review, and `blocked` means Gemini until the time it names. A Review thread that failed on a usage limit gets relaunched on Gemini at once, same brief. When Codex is unavailable for another reason, switch to Gemini 4 Neon for the rest of the session; Claude Fable 5.2 only when both are unavailable (it is expensive). Record the switch on the issue and tell Mattia in one line, without asking. **Gemini is a fallback, never the first choice for orders, money, data or security:** those reviews go to GPT 6.2 Sol and stay out of the alternation. If Codex is `low` or `blocked` for one, ask Mattia in one line (wait for Codex, or Gemini); in away mode use Gemini and say so in the report.
   - **Effort by risk, your call:** `medium` by default (normal changes, additive migrations, shared code, epics); `low` for small changes; `high` only for security, patient or user safety, destructive or data-rewriting migrations, DB create/drop, and a change about to be deployed.
   - **Two reviewers in parallel** (same brief, blind to each other) only when Mattia asks.
   - **Brief:** `bash ~/.claude/skills/tracer/scripts/review-msg.sh brief` prints it: fill every `<...>` and add nothing else, because extra hints (Fix now categories of your own, lists of things to attack) steer the reviewer away from `reviewer-rules.md`'s buckets.
3. **Inline hunk inspection (exception only):** open specific hunks yourself only for a merge conflict, a destructive migration or security change, a weakened-check hit, or a Fix now finding that needs your call.
4. **Leaks, every repo:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh <repo root> <defaultBranch>..<branch>` (`land.sh merge` runs it again). A hit goes back to the worker to rewrite branch history (amend/rebase), never a fix commit on top.
5. **Triage:** on the first verdict, `clean` clears review, even with a weakened-check hit the reviewer kept out of Fix now (it is Backlog). Report hygiene or security hits to Mattia before merge. A bug kind found twice is caught at close of day (`close-the-day`, Quick retro), not here.
6. **One fix round: findings go straight to the worker.** For Fix now, send the worker a pointer, never the findings: the output of `review-msg.sh fix <REVIEW_THREAD_ID>`, word for word. The worker's report lists fixed and rejected findings. Then send the **recheck** to the same Review thread (mode `auto`): the output of `review-msg.sh recheck <old SHA> <new SHA> [rejected numbers and reasons]`, word for word with nothing added.
7. **Final decision, including away mode.** Never start a second fix round or fresh review. Apply the consequential bug test in `reviewer-rules.md` to the recheck evidence. A label or disagreement alone cannot block merge. A finding the worker rejected as `fix too large` is Mattia's call: tell him in one line with the worker's proposed shape, whether the recheck marks it `block` (parked) or `follow-up` (filed).
   - Any proven consequential bug: park the branch unmerged. Record the SHA, trigger, proof, impact and recommendation on the issue, assign it to Mattia (`assignee: "you"`) and notify him. Continue independent work.
   - Clean or only non-consequential findings: review is complete. Merge under the usual approvals and checks. File each remaining Fix now as a priority 2 Todo at merge (Backlog filing). Never describe an open finding as fixed.

Report to Mattia in a few lines, opening with the problem this solves in his words, not a list of changes: then what changed, verification status, Fix now findings, Backlog and Drop counts, and your recommendation. A hand-check Guide thread (`guides.md`) starts only once the suite is green, review has cleared merge and fixes are integrated.

### Backlog filing

Backlog findings go to the tracker, grouped, so they stay pickable after review threads are settled without burying the tracker in small issues. Use common sense: efficiency, speed, clarity, simplicity. Drop findings are never filed: their count in the verdict is enough.

- **When:** once per task, when it merges: the worker's, the reviewer's and the recheck's Backlog together. Until then the work map row holds `Backlog: <count>`, and the lines stay in the worker's report and the verdicts. A handoff or close of day before the merge files them then, so nothing is lost.
- **Where:** the project's milestone **Nice to have**, the same name in every project. The first time a project needs it, create it with `save_milestone` and this description, whose rules for agents bind your filing too (a milestone with the older "one issue per finding" text gets this one with `save_milestone`):
  > Findings from code reviews that are real but not urgent at today's scale: hardening, performance with headroom, old bugs found nearby, missing edge-case tests, cleanup. One issue per task or area, its findings as a checklist, linked to the task that found them.
  > Rules for agents: search before filing and add to a matching open issue instead of opening a duplicate. Keep it simple: group what belongs together. Pick the smallest item that still matters; it goes through the normal flow (branch, review, merge). Close an item that no longer applies with a one-line reason.
- **One issue per task:** status Backlog, priority 4 (low), title `<area>: follow-ups from <ISSUE-ID>`; description: one checklist line per finding (what, where as file:line at the reviewed SHA, why it matters, the suggested fix) and the sources (review thread, worker report, branch@SHA). `related` links it to the task issue. First search Nice to have (`list_issues` with `query` on the area): findings that match an open issue go there as a comment, not in a new one. A finding big enough to be a task of its own gets its own issue.
- **Fix now still open after the recheck** (non-consequential, step 7): an issue of its own, priority 2 (high), status Todo, outside Nice to have, written like a Backlog issue; tell Mattia in one line.
- **Dropped branch:** file only findings that still apply to `<defaultBranch>`.
- **Picking from it:** when Mattia asks, or in away mode only when his away goal names Nice to have.

### Stuck rule

**Stuck rule (any mode):** after two failed fix rounds for the same check, stop fixing: write the shared wrong premise on the issue and send an Investigate worker (or park it and move on).

## Merge

**Merge gate.** A branch merges when all of this is true for the reviewed SHA:
- Review is complete (Review, steps 2 and 7): the worker reviewed this SHA, the independent verdict is in when the depth needs one, and no `block` finding is open.
- The worker's full check is green on this SHA, and `leak-check.sh` exits 0.
- It merges cleanly into a clean `<targetBranch>`: disjoint from what merged since, or rebased.
- Mattia's yes names it ("merge all three"), or a grant or "full send" covers it (`SKILL.md`, Grants).

A gate that cannot pass (dirty target, red checks, out-of-boundary conflicts) means stop and ask. Under "full stop" a branch that passes stays unmerged, reported as `ready to merge`. A yes to merge is never a yes to push. Merge one branch at a time (Mattia's order or dependency order, else larger first). `t3_thread_wait` until the worker is idle before touching its branch; never interrupt it.

1. Save the merge message with your file tool to a new temp file (`mktemp` gives a unique path; not a heredoc, whose text the guard hook reads; no issue keys in client repos; it opens with the problem solved, then the fix). Run `bash ~/.claude/skills/tracer/scripts/land.sh merge "<target checkout>" "<source branch>" "<reviewed SHA>" "<message file>"` as its own command and check the exit status (prefix `TRACER_DEFAULT="<target branch>"` for a non-default target; append `<ssh> <root> <label>` for a branch on the Linux machine). It refuses a dirty or wrong target and a moved source; a dirty target means ask Mattia commit vs stash, a moved source means review the new commits first.
2. **Conflicts:** `land.sh` aborts on conflict so the target stays clean. Resolve in the worker's idle, clean worktree: merge `<targetBranch>` into the branch, resolve only conflicting hunks preserving both intents, confirm no markers, rerun checks, commit, retry. Unclear intent or out-of-boundary files: stop and ask.
3. **Verify** the merged result (full required suite: typecheck, lint, service-gated variants touched):
   - **Reuse a check** only if real log output proves it passed on a clean checkout of the identical Git tree (`git rev-parse <commit>^{tree}`) with the required command, toolchain, config and service variants (exact commit if history-dependent; skipped variants prove nothing). A run on the Linux machine counts for platform-independent code (web, API, libraries); a Windows app's final check runs on Windows. `land.sh` prints `tree-match: yes` when the merged tree equals the branch tip's: then the worker's full check on that tree (its report's Checks names the tree hash when the project's check prints one) can be reused.
   - **Run uncovered checks** on the merged tree: heavy suites on the Linux machine, or WSL when it is off (`bash ~/.claude/skills/tracer/scripts/remote-run.sh run <ssh | wsl> <remote root> <command...>` from the main checkout), quick or Windows-only ones locally through `run-quiet.sh`. Record reused evidence + source, or command + exit code + machine.
   - **Safe setup:** on a lockfile change, run a frozen install before checks. Confirm DB tests target a disposable DB with a unique container name + loopback port.
   - **Known-red baseline:** only failures listed by name on a tracker issue count as baseline locally; they still count as red for push (ask Mattia explicitly and name them). No lenient wrapper scripts.
4. **Green:** set the issue `Done` (or `In Review` with "hand check owed" and `assignee: "you"`), file its Backlog (Backlog filing), then send rebase notices. **Red:** `git revert -m 1 --no-edit HEAD` + `git commit --amend -F "<message file>"` saying why (never `reset --hard`, never fix-forward on a red target), issue back to `In Review`/blocked, tell Mattia, and tell that worker `"your merge was reverted; fix on your branch and do not rebase"` (no rebase notice: it would drop its commits). To re-merge, revert the revert (or cherry-pick) and confirm `git diff <targetBranch>...<branch>` is nonempty. Twice reverted for the same check: Stuck rule (above). Still red after the revert: find the culprit among recent merges.
5. Only then proceed to the next branch. Two finished branches touching the same files: rehearse them together first (`rare-cases.md`).

## Rebase notice (after each green merge)

Settle the merged worker first so it gets no notice. A worker that has already reported gets no notice: its branch waits as it is and rebases only if its own merge needs it (Review step 1), so it never re-reports just for a rebase. Notice only still-working workers whose changed files (`git diff --name-only <targetBranch>...<branch>`) overlap the files the merge touched, lockfiles and migration files included: the others need no rebase, since Review step 1 merges a disjoint branch with a clean `git merge-tree` directly. One notice at a time: a worker told to rebase that has not yet reported the rebase gets no second notice, since its rebase picks up the newest `<targetBranch>` anyway. For every active worker based on `<targetBranch>` with unmerged commits (`git log --oneline <targetBranch>..<branch>` nonempty) and that overlap, except a just-reverted one, send via `t3_thread_send` (mode per `workers.md`): `"<targetBranch> moved: <ISSUE> is merged. When your current step is committed, rebase onto <targetBranch> and rerun your checks (worker-rules.md: which conflicts you resolve, and when you report)."` Workers on the Linux machine: sync first (`remote.md`) and name `local/<targetBranch>`. Launch no new worker from `<targetBranch>` until verified green. Sub-tracers use `subtracer.md`'s wording.

## Push

Merge and verify locally first. Use the approved remote/branch. Landing a wave of several verified branches: push once, at the tip of the wave (one CI run instead of one per branch). Prefer direct local merges over opening a PR and then pushing the merge, which runs CI twice. Once a push is approved, the green full check on the merged tree (on the Linux machine, or reused through `tree-match: yes`) is the green light: push and move on, without waiting for remote CI. Remote CI is a safety net and a log: read its result at the next push or heartbeat, and investigate a red run like any red check.
1. Fetch the destination remote, resolve the verified local tip SHA, show outgoing commits against the remote-tracking tip (or the remote default branch for a new branch).
2. **Standalone leak check before every push:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh "<repo root>" "<base>..<verified SHA>"` as its own command; confirm exit 0. Any hit stops the push for local history rewrite.
3. Push explicitly: `git push <remote> <verified SHA>:refs/heads/<destination branch>`. Never force.

Rejected or origin moved: integrate locally, re-verify, show the revised set, re-ask. Timeout: fetch and inspect before retrying. No PRs unless asked. Then write the one **landed** comment on the issue (`SKILL.md`, Tracker discipline).

**Deploy:** only on Mattia's explicit request (never covered by a grant). Multi-step live deploys or VM cycle monitoring run in an Operational/Release worker (`guides.md`). Verify health and report the serving version.

## Settle and clean up

Automatic (without asking) for threads **you** launched only (never another orchestrator's).

**Settle** (`t3_thread_organize {"action":"settle","threadId":"<id>"}`; archive only if asked) each thread as soon as nothing needs it: a code thread once its merge is verified (one owning an active hand-check preview waits until Mattia finishes that area); a Review thread once its branch merges or is dropped (fix rounds and rechecks need its findings); an Investigate thread once its report is recorded; a Design or Interview guide once execution launches from its plan or the design is dropped (keep the worktree until merge); a hand-check guide once the outcome is recorded and the preview is finished; a cancelled or abandoned thread immediately.

Settle subagents together (`t3_thread_list {"settled":false,"includeSubagents":true}`, parallel batches). Never settle a running thread (`t3_thread_wait` first), a pending-request thread, an unrecorded-report thread, or the owner of an unmerged branch. Tell Mattia in one line what you settled.

**Clean up** each finished task's worktree in order (a running thread, server or `agent-browser` locks Windows folders):
1. Settle its threads; stop any dev server or orphaned browser daemon (`agent-browser`, headless `chrome`/`chromium`) running from that worktree (match the path in `Win32_Process`, never stop `claude.exe`).
2. `git -C <path> status --ignored`: copy out any gitignored backups/artifacts named in the report.
3. `bash ~/.claude/skills/tracer/scripts/cleanup-task.sh <repo root> <path> <branch> <defaultBranch>`, the one cleanup path. Pass `--drop-db <name>` for every merged task with no hand check owed; if it refuses because the git config is empty while private notes name scratch DBs, give Mattia the two `git config` lines once and never set the drop command yourself. Only on Mattia's yes: `--force-unmerged`, or `--drop-db` for unmerged/hand-check-owed tasks.
4. On the Linux machine: `remote.md`, Bringing work back & cleanup.
5. On refusal, report its one line and leave the worktree; hand Mattia the exact valid PowerShell command (`env-rules.md`) and repeat any remaining blocked cleanups in `close-of-day.md`. Delete merged origin branches only with his OK.
