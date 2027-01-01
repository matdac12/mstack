# Review, merge, push, settle

Read this file at the first review, merge, push, settle, or worktree cleanup.

## Review

The goal: only code with no proven serious bug reaches `<defaultBranch>`, at the lowest review cost, with full diffs kept out of your context. You read reports, stats and verdicts. Open a hunk yourself only for a merge conflict, a destructive migration, a security change, a weakened check, or a Fix now that needs your call.

- **Check the report against the branch** with small-output git (`log --oneline`, `diff --stat`, `status --porcelain`): the reported SHA is the tip, the worktree is clean, the skill used is the brief's (a swap goes to Mattia), docs match user-visible changes, a fix shows a credible `Red first`. A rejected command or a workaround goes straight to Mattia. A fix marked "hypothesis, not verified" merges only after telling him.
- **Depth by risk.** The worker's own review (`worker-rules.md`) is enough for docs, tests or CI config, and for a presentation-only change the worker confirms leaves behavior and contracts alone: record the reason and the SHA. A change to shared behavior, security, data, safety, deployment or the strength of checks gets an independent review however small, as does unclear scope or Mattia's ask. In doubt: independent. "Light reviews" from Mattia means one independent review of the combined work before it is pushed, in place of one per branch, never none: each branch lands as `own:light review, combined review before the push`.
- **Independent review** is its own read-only sidebar thread (`workers.md`; `{"type":"root"}`, title `<ISSUE-ID> · Review`, on the machine where the branch lives, range `local/<defaultBranch>...<branch>` on the Linux machine), never a `delegate_task` child or a subagent. Its findings stay in its thread and its verdict wakes you. The author rewrites no history while it runs.
- **Reviewer:** GPT 6.3 Astra for risky work (orders, money, data, security, migrations, a change about to be deployed), GPT 6.2 Sol for the rest. Trial until 2027-01-15, then ask Mattia whether it stays. They share the Codex quota. Gemini 4 Neon only when the Codex quota is finished or Mattia asks; Claude Fable 5.2 only when both are unavailable. Before each Codex review run `bash ~/.claude/skills/tracer/scripts/codex-quota.sh` where the review will run (Linux machine: `ssh <ssh> bash -s < ~/.claude/skills/tracer/scripts/codex-quota.sh`): `low` means tell Mattia in one line and carry on, `blocked` means Gemini until the time it names. A review that died on a usage limit is relaunched on Gemini with the same brief. For orders, money, data or security, ask Mattia before using Gemini (away mode: use it and say so in the report). Record a switch on the issue. Two reviewers at once only when he asks.
- **Effort:** `medium` by default, `low` for small changes, `high` for security, user safety, destructive or data-rewriting migrations, and a change about to be deployed.
- **Messages:** `bash ~/.claude/skills/tracer/scripts/review-msg.sh brief | fix <review thread id> | recheck <old SHA> <new SHA> [rejected numbers and reasons]` prints the brief, the pointer for the worker and the recheck. Fill the brief's `<...>` and send the brief and the recheck with nothing added: extra hints steer the reviewer off `reviewer-rules.md`'s buckets. `fix` takes one optional line for a decision the worker needs (yours or Mattia's). The worker reads the findings in the review thread; you never relay them (cloud worker: `cloud.md`).
- **One fix round, then decide:** verdict, the worker fixes or rejects with evidence, recheck in the same Review thread (mode `auto`), final call. Only in away mode, a `block` still open gets one second round, aimed at a simpler design, with its own recheck. Never a third round or a fresh review. A `block` left after that (a proven consequential bug, `reviewer-rules.md`) parks the branch unmerged: SHA, trigger, proof, impact and your recommendation on the issue, `assignee: "you"`, tell him, carry on with other work. Anything else completes the review: merge, and file each Fix now still open as its own issue (Backlog filing), never described as fixed. A finding rejected as `fix too large` is Mattia's call either way. A `clean` first verdict clears review, even with a weakened-check hit the reviewer left in Backlog; report hygiene or security hits to him before merge.
- **Leaks:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh <repo root> <defaultBranch>..<branch>` on every branch. A hit goes back to the worker to rewrite history, never a fix commit on top.

Report to Mattia in a few lines, opening with the problem this solves in his words: then what changed, verification, Fix now findings, Backlog and Drop counts, your recommendation. A hand-check Guide thread (`guides.md`) starts only when the suite is green and review has cleared.

### Backlog filing

The goal: every real but non-urgent finding stays pickable after its threads are settled, without burying the tracker in small issues.

- **One grouped issue per task**, filed when it merges, or at a close of day that comes first: the worker's, the reviewer's and the recheck's Backlog together. It goes in the project's **Nice to have** milestone: status Backlog, priority 4, title `<area>: follow-ups from <ISSUE-ID>`, `related` to the task. Search the milestone first, and add to an open issue on the same area instead of opening another.
- **Each finding is a checklist line someone can pick up cold:** what, file:line at the reviewed SHA, why it matters, the suggested fix. Add the sources (review thread, report, branch@SHA). A finding big enough to be a task gets its own issue.
- **Milestone missing, or still saying "one issue per finding":** `save_milestone` with the text `review-msg.sh milestone` prints. Its rules bind your filing too.
- **Fix now still open after the recheck:** its own issue, priority 2, status Todo, outside Nice to have, written the same way; tell Mattia in one line.
- Drop findings are never filed. A dropped branch files only what still applies to `<defaultBranch>`. Pick from Nice to have when Mattia asks, or in away mode when his goal names it.

### Stuck rule

Two failed fix rounds for the same check, or two reverts for it: stop fixing, write the shared wrong premise on the issue, and send an Investigate worker or park it.

## Merge

**Merge gate.** A branch merges when all of this holds for the reviewed SHA:
- review is complete (above), with no `block` open;
- the brief's `Checks:` are green on it, and `leak-check.sh` exits 0;
- it merges cleanly into a clean `<targetBranch>`: disjoint from what merged since (`git merge-tree --write-tree` clean), else the worker rebases first;
- Mattia's yes names it, or a grant or "full send" covers it (`SKILL.md`, Grants).

A gate that cannot pass means stop and ask. Under "full stop" a passing branch stays unmerged, reported as `ready to merge`. A yes to merge is never a yes to push.

One branch at a time (his order, else dependency order), each verified before the next. `t3_thread_wait` until its worker is idle; never interrupt it. Two finished branches on the same files: `rare-cases.md`.

- **Land:** write the merge message with your file tool to a `mktemp` file (the guard hook reads a heredoc's text; no issue keys in client repos; the problem first, then the fix). Then run `bash ~/.claude/skills/tracer/scripts/land.sh merge "<target checkout>" "<source branch>" "<reviewed SHA>" "<message file>" "<review>"` as its own command (prefix `TRACER_DEFAULT="<target branch>"` for a non-default target; append `<ssh> <root> <label>` for a branch on the Linux machine). `<review>` is `clean:<review thread id>@<SHA>`, `filed:<review thread id>@<SHA>` (no `block` open, every open Fix now filed) or `own:<reason>` (the worker's own review is enough, or only the base moved): copy it from a verdict you have read, never from one still running. The script refuses a missing one, a dirty or wrong target (ask Mattia: commit or stash) and a moved source (review the new commits first), and aborts on a conflict with the target left clean.
- **Conflict:** resolve it in the worker's idle, clean worktree by merging `<targetBranch>` into the branch: only the conflicting hunks, both intents kept, checks rerun. Unclear intent, or files outside its boundary: ask.
- **Verify** the merged tree with the brief's `Checks:` (without that line, the project's full required suite). `land.sh` printing `tree-match: yes` means the tree equals the branch tip's, so the worker's run on it counts. Otherwise reuse a run only when real output proves it passed on the identical tree with the same command and variants: a skipped variant proves nothing, and a Windows app's final check runs on Windows. Run the rest yourself: heavy suites with `bash ~/.claude/skills/tracer/scripts/remote-run.sh run <ssh | wsl> <remote root> <command...>`, quick or Windows-only ones through `run-quiet.sh`, a frozen install first after a lockfile change, DB tests on a disposable DB. Record the evidence. Only failures listed by name on a tracker issue are a known-red baseline, and they still count as red for a push.
- **Green:** set the issue `Done` (or `In Review` with "hand check owed" and `assignee: "you"`), file its Backlog, settle the worker, send rebase notices.
- **Red:** `git revert -m 1 --no-edit HEAD`, then amend the message to say why. Never `reset --hard`, never fix forward on the target. Issue back to `In Review`, tell Mattia, and tell the worker `"your merge was reverted; fix on your branch and do not rebase"`. Re-merge by reverting the revert. Still red after the revert: the culprit is another recent merge.

## Rebase notice

The goal: nobody builds on a stale base, and nobody is interrupted for nothing. After a green merge, tell only a worker that is still working and whose changed files overlap the merge (lockfiles and migrations count), once until it reports the rebase: `"<targetBranch> moved: <ISSUE> is merged. When your current step is committed, rebase onto <targetBranch> and rerun your checks (worker-rules.md: which conflicts you resolve, and when you report)."` A worker that has reported, or was just reverted, gets none: its branch rebases only if its own merge needs it. On the Linux machine sync first and name `local/<targetBranch>` (`remote.md`); sub-tracers use `subtracer.md`'s wording. Launch nothing new from `<targetBranch>` until it is verified green.

## Push

Only on Mattia's yes or a grant that names it, from a merged and verified local tip, once per wave: one CI run, and no PR unless he asks.

1. Fetch, and show him the outgoing commits against the remote tip. Any landed under a light review: their combined independent review (Depth by risk) is complete first.
2. `bash ~/.claude/skills/tracer/scripts/leak-check.sh "<repo root>" "<base>..<verified SHA>"` as its own command, exit 0. A hit means rewriting local history first; "no private names loaded" means `~/.t3/machines.md` is missing here: tell Mattia.
3. `git push <remote> <verified SHA>:refs/heads/<destination branch>`. Never force.

The local green check is the green light: do not wait for remote CI. Read its result at the next push or heartbeat and treat red like any red check. Rejected, or origin moved: integrate locally, verify again, show the new set, ask again. A timeout: fetch and look before retrying. Then write the one **landed** comment on the issue (`SKILL.md`, Tracker discipline).

**Deploy:** only on Mattia's explicit request, never under a grant. A multi-step deploy runs in an Operational/Release worker (`guides.md`). Verify health and report the serving version.

## Settle and clean up

Yours to do without asking, for threads you launched and their subagents only (`includeSubagents`). Tell Mattia in one line what you settled.

**Settle** (`t3_thread_organize {"action":"settle","threadId":"<id>"}`; archive only if asked) a thread as soon as nothing needs it: its merge is verified, its report is recorded, its preview or hand check is finished, its design has launched execution (keep that worktree until the merge). A Review thread lives until its branch merges or is dropped, since the fix round reads it. Never settle a running thread, one with a pending request or an unrecorded report, or the owner of an unmerged branch.

**Clean up** each finished task's worktree:
1. Settle its threads and stop what runs from that folder (a dev server, an `agent-browser` or headless browser daemon, matched by path; never `claude.exe`): on Windows they lock it.
2. Copy out any gitignored artifact the report names (`git -C <path> status --ignored`).
3. `bash ~/.claude/skills/tracer/scripts/cleanup-task.sh <repo root> <path> <branch> <defaultBranch>`, the only cleanup path, with `--drop-db <name>` for a merged task that owes no hand check. Only on Mattia's yes: `--force-unmerged`, `--drop-db` for unmerged or hand-check-owed work, deleting merged origin branches. If it refuses for an empty git config while private notes name scratch DBs, give him the two `git config` lines once.
4. On the Linux machine: `remote.md`, Bringing work back & cleanup.
5. On a refusal, leave the worktree, hand him the exact PowerShell command (`env-rules.md`) and list it in the close-of-day note.
