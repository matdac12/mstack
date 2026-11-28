# Sub-tracers: a single-session tracer per epic

Read this file when an epic has 3+ tracker tickets.

A **sub-tracer** is a worker thread running `/tracer` for one bounded epic. It spawns its own workers, merges them into its epic branch, and reports to the parent Tracer only at the end. It stays **single-session** (never runs `/tracer-handoff`: only the main Tracer hands off across a workday).

## When & sizing

- **3–5 tracker tickets** (`to-tickets`, or a superpowers plan turned into tickets) that form one hand-offable unit, or when Mattia asks. A superpowers plan without tickets is one execution thread (`kinds.md`). Two tasks or parallel front/back on one small change stay plain workers (no sub-tracer proposal).
- **6+ tracker tickets (keep sub-tracers out of the dumb zone):** propose splitting into **two sequential or disjoint waves** (3–5 tickets each) so each sub-tracer finishes cleanly inside one session instead of bloating past 50+ turns.
- **You propose, Mattia chooses:** state in one line with a recommendation ("delegate to a sub-tracer — hosted on Linux — or manage workers here?"). Never launch unasked. In away mode, you choose and note why.

## Where to host the sub-tracer

- **Linux-hosted (default recommendation for pure-code epics):** when a linked Linux machine is approved for the session and the epic needs no Windows VPN or Windows-only client resources, launch the sub-tracer **on the Linux machine** (`environmentId`, `projectId`, `baseRef: "local/<defaultBranch>"`). All its workers, merges, and fast Docker/test runs stay local to Linux; main Tracer fetches the finished epic branch once at the end.
- **Windows-hosted:** when the epic needs Windows-only apps, client VPNs, or local-only Windows data (it may still dispatch pure-code workers to Linux per `remote.md`).

## Launch

`t3_thread_launch`, `runtimeMode: "full-access"`, model picked by Mattia, title `<EPIC-ID> · epic <slug>`, and a worktree on a new epic branch: `{"type":"worktree","baseRef":"<baseRef>","branch":"<epic-slug>","startFromOrigin":false}` (`baseRef` = commit holding approved spec/plan/tickets, or `local/<defaultBranch>` on Linux, or `<epic>-base` below). Record path and branch on the epic issue; the sub-tracer creates no extra checkouts of its own and its workers branch from `<epic>`. Seed the worktree (`workers.md` or `remote.md`). Always put the full brief in a handoff doc (`handoff.md`) and pass only the pointer after `/tracer` + overrides:

```
/tracer

You are the sub-tracer for <EPIC-ID>, epic branch `<epic>`. Parent thread: <PARENT_THREAD_ID><, environmentId <WINDOWS_ENV_ID> if Linux-hosted>. These overrides win over the skill:
- Your worktree is your "main checkout" and `<epic>` is your `<defaultBranch>`; preflight accepts that. Your workers branch from `<epic>`; you merge them into it following merge.md (SHA-pinned verdict review, full checks, rebase notices), running `land.sh` as `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh merge ...`.
- You never push to origin, open PRs, merge into `<realDefaultBranch>`, or run `/tracer-handoff` (stay single-session). merge.md's Push section does not apply.
- Hosting & linked machine: <running locally on Linux (spawn local workers here) | Windows-hosted with linked machine <label> (sync `<epic>` with `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh prep-remote ...`, branch remote workers from `local/<epic>`, pass `local/<epic>` to `remove-worktree.sh`, never fast-forward remote main onto `<epic>`) | local Windows only>.
- Model and skills are decided: workers run <model> and use <skill from kinds.md, e.g. /implement on line 1>. Do not ask again.
- Epic and sub-issues: <IDS>. Sub-issue goes In Review when merged into `<epic>`, Done once hand-checked (or at merge if none). Leave the epic In Progress; parent closes it.
- Grants and away mode from parent: <none | restated>.
- Order and parallelism follow issue `blockedBy` edges. Grant the machine lock one worker at a time for timed runs or app swaps.
- Ask Mattia directly in this thread for hand checks and decisions. Start his hand-check preview only after every ticket is merged, the full test suite (including service-gated variants) is green, and any independent epic review + fix round are merged and verified.
- Report to the parent only when all tickets are done or blocked on the parent, via `t3_thread_send` (mode `queue`) as one message and your last act: final branch + SHA, worktree clean, per-ticket summary, checks with real output, hand-check results, open decisions, unfixed findings filed as issues.
- AGENTS.md product rules still hold.
```

## Parent's job afterwards

- Never `t3_thread_wait` on a sub-tracer: its report wakes your turn. If only a pointer arrives, `t3_thread_read` (`view:"messages"`) before reviewing.
- Review the epic via SHA-pinned verdict (`merge.md`, Review) focused on shared hot paths + `git merge-tree --write-tree <defaultBranch> <epic>` (for a Linux-hosted sub-tracer, fetch `+<epic>:refs/remotes/<label>/<epic>` first or let `land.sh merge` fetch on merge).
- Verify any claims about Mattia's machine/environment independently.
- Report to Mattia, merge on yes/grant, push on separate yes/grant, close the epic, settle the sub-tracer, and clean up worktree/remote ref (`land.sh drop-remote-ref` if a `local/<epic>` sync ref was used).

## Rebase notice to a sub-tracer

When `<defaultBranch>` moves under it: `t3_thread_send` (mode per `workers.md`, stable `clientRequestId`): `"<defaultBranch> moved. Between tickets, merge it into your epic branch, rerun checks, and tell running workers to rebase onto the epic branch."` (If Linux-hosted, sync `local/<defaultBranch>` first and name `local/<defaultBranch>`.)

## Starting on unmerged work

If the epic touches code with branches awaiting hand checks, synthesize its base without a worktree:

```bash
T=$(git merge-tree --write-tree A B)        # conflicts: stop, rehearse in int- (merge.md)
C=$(git commit-tree $T -p A -p B -m "<epic> base: A + B")
git branch <epic>-base $C
```

Launch with `baseRef` `<epic>-base` and note in the brief that the epic contains A and B (merge only after they land).
