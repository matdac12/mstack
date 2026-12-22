# Sub-tracers: a single-session tracer per group of related tickets

Read this file when 3+ tickets are related, or you would run more than 3 workers of your own.

The goal: one report per group reaches the main tracer instead of one per worker, so Mattia's messages do not wait behind them.

A **sub-tracer** is a worker thread running `/tracer` for one bounded epic. It spawns its own workers, merges them into its epic branch, and reports to the parent Tracer only at the end. It stays **single-session** (never runs `/tracer-handoff`).

## When & sizing

- **3–5 related tickets:** an epic, a milestone, or loose tickets on the same topic or area, or when Mattia asks. Loose tickets get a parent issue once he says yes; it is the epic everywhere below.
- **More than 3 workers of your own** running or about to start: look for a group among the tickets not started yet and propose it. Unrelated tickets stay plain workers. A superpowers plan without tickets is one execution thread (`kinds.md`). Two tasks, or front/back on one small change, stay plain workers.
- **6+ tickets:** propose two sequential or disjoint waves (3–5 tickets each) so each sub-tracer finishes cleanly inside one session.
- **You propose, Mattia chooses.** One line while planning, before any of the group's workers start: the tickets, why they belong together, your recommendation ("ABC-4, 6 and 9 are all the editor: one sub-tracer?"). Launch only on his yes. In away mode, propose in the departure reply; if the need comes up later, use plain workers and note it.

## Where it runs (no question)

- **The Linux machine** when the epic needs nothing Windows-only (`remote.md`, Where work runs): launch with `environmentId`, `projectId`, `baseRef: "local/<defaultBranch>"`. Its workers, merges and test runs stay there; you fetch the finished epic branch once at the end.
- **Windows** when the epic needs a client VPN, client data, MCP connectors or Windows apps. Its workers still run on the Linux machine where they can, and send heavy commands there with `remote-run.sh`.

## Launch

`t3_thread_launch`, omit `runtimeMode` to inherit permissions, model picked by Mattia (Opus 5.6 high unless he says otherwise), title `<EPIC-ID> · epic <slug>`, and a worktree on a new epic branch: `{"type":"worktree","baseRef":"<baseRef>","branch":"<epic-slug>","startFromOrigin":false}` (`baseRef` = commit holding the approved spec/plan/tickets, or `local/<defaultBranch>` on Linux, or `<epic>-base` from `rare-cases.md`). Record path, branch and machine on the epic issue; the sub-tracer creates no extra checkouts and its workers branch from `<epic>`. Always put the full brief in a handoff doc (`handoff.md`) and pass only the pointer after `/tracer` + overrides:

```
/tracer

You are the sub-tracer for <EPIC-ID>, epic branch `<epic>`. Parent thread: <PARENT_THREAD_ID><, environmentId <WINDOWS_ENV_ID> if on the Linux machine>. These overrides win over the skill:
- Your worktree is your "main checkout" and `<epic>` is your `<defaultBranch>`; preflight accepts that. First seed it: `bash ~/.claude/skills/tracer/scripts/seed-worktree.sh <your worktree>`. Your workers branch from `<epic>`; you merge them into it following merge.md (review, full checks, rebase notices), running `land.sh` as `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh merge ...`.
- You never push to origin, open PRs, merge into `<realDefaultBranch>`, or run `/tracer-handoff`. merge.md's Push section does not apply.
- Machine: <you run on the Linux machine: spawn your workers here | you run on Windows with the Linux machine <label> at <ssh> <remote root>: sync `<epic>` with `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh sync ...`, branch workers there from `local/<epic>`, pass `local/<epic>` to `remove-worktree.sh`, never fast-forward its main checkout onto `<epic>` | Windows only>.
- Model and skills are decided: workers run <model> and use <skill from kinds.md, e.g. /implement on line 1>. Do not ask again.
- Epic and sub-issues: <IDS>. A sub-issue goes In Review when merged into `<epic>`, Done once hand-checked (or at merge if none). Leave the epic In Progress; the parent closes it.
- Grants and away mode from the parent: <none | restated>. You run no heartbeat: the parent watches you, and on its nudge you check your workers once (away.md, Each heartbeat run).
- Order and parallelism follow issue `blockedBy` edges. Grant the machine lock one worker at a time for timed runs or app swaps.
- Ask Mattia directly in this thread for hand checks and decisions. Start his hand-check preview only after every ticket is merged or stuck, the full suite (including service-gated variants) is green, and any epic review + fix round are merged and verified.
- A stuck ticket holds up only itself and what depends on it: leave its branch out of `<epic>`, finish the rest, and list it in the report with its branch and what it needs.
- Report to the parent only when every ticket is done or stuck, via `t3_thread_send` (mode `queue`) as one message and your last act: final branch + SHA, worktree clean, per-ticket summary, checks with real output, hand-check results, open decisions, Backlog findings filed in Nice to have (merge.md, Backlog filing); the parent does not file them again.
- AGENTS.md product rules still hold.
```

## Parent's job afterwards

- Never `t3_thread_wait` on a sub-tracer: its report wakes your turn. If only a pointer arrives, `t3_thread_read` (`view:"messages"`) before reviewing.
- Review the epic (`merge.md`, Review) focused on shared hot paths + `git merge-tree --write-tree <defaultBranch> <epic>` (on the Linux machine, fetch `+<epic>:refs/remotes/<label>/<epic>` first or let `land.sh merge` fetch it).
- Verify any claims about Mattia's machine or environment yourself.
- Report to Mattia, merge on yes/grant, push on a separate yes/grant, close the epic (it stays open while a left-out ticket is unfinished; that branch is now yours), settle the sub-tracer, and clean up its worktree and any `local/<epic>` ref (`land.sh drop-remote-ref`).

## Rebase notice to a sub-tracer

When `<defaultBranch>` moves under it: `t3_thread_send` (mode per `workers.md`): `"<defaultBranch> moved. Between tickets, merge it into your epic branch, rerun checks, and tell running workers to rebase onto the epic branch."` (On the Linux machine: sync `local/<defaultBranch>` first and name it.)
