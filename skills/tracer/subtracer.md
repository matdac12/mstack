# Sub-tracers: a single-session tracer per group of related tickets

The goal: one report per group reaches the main tracer instead of one per worker, so Mattia's messages do not wait behind them.

A **sub-tracer** is a worker thread running `/tracer` for one bounded epic. It spawns its own workers, merges them into its epic branch, and reports to the parent Tracer only at the end.

## When & sizing

- **3–5 related tickets:** an epic, a milestone, or loose tickets on the same topic or area, or when Mattia asks. Loose tickets get a parent issue once he says yes; it is the epic everywhere below.
- **More than 3 workers of your own** running or about to start: look for a group among the tickets not started yet and propose it. Unrelated tickets stay plain workers. A superpowers plan without tickets is one execution thread (`kinds.md`). Two tasks, or front/back on one small change, stay plain workers.
- **6+ tickets:** propose two sequential or disjoint waves (3–5 tickets each) so each sub-tracer finishes cleanly inside one session.
- **You propose, Mattia chooses.** One line while planning, before any of the group's workers start: the tickets, why they belong together, your recommendation ("ABC-4, 6 and 9 are all the editor: one sub-tracer?"). Launch only on his yes. In away mode, propose in the departure reply; if the need comes up later, use plain workers and note it.

## Where it runs (no question)

- **The Linux machine** when the epic needs nothing Windows-only (`remote.md`, Where work runs): launch with `environmentId`, `projectId`, `baseRef: "local/<defaultBranch>"`.
- **Windows** when the epic needs a client VPN, client data, MCP connectors or Windows apps.

## Launch

`t3_thread_launch`, omit `runtimeMode` to inherit permissions, model picked by Mattia (Opus 5.6 high unless he says otherwise), title `<EPIC-ID> · epic <slug>`, and a worktree on a new epic branch: `{"type":"worktree","baseRef":"<baseRef>","branch":"<epic-slug>","startFromOrigin":false}` (`baseRef` = commit holding the approved spec/plan/tickets, or `local/<defaultBranch>` on Linux, or `<epic>-base` from `rare-cases.md`). Record path, branch and machine on the epic issue; the sub-tracer creates no extra checkouts and its workers branch from `<epic>`. Always put the full brief in a handoff doc (`handoff.md`) and pass only the pointer after the message `bash ~/.claude/skills/tracer/scripts/brief.sh subtracer` prints (`/tracer` + overrides).

## Parent's job afterwards

- Never `t3_thread_wait` on a sub-tracer: its report wakes your turn. If only a pointer arrives, `t3_thread_read` (`view:"messages"`) before reviewing.
- Review the epic (`merge.md`, Review) focused on shared hot paths + `git merge-tree --write-tree <defaultBranch> <epic>` (on the Linux machine, fetch `+<epic>:refs/remotes/<label>/<epic>` first or let `land.sh merge` fetch it).
- Verify any claims about Mattia's machine or environment yourself.
- Report to Mattia, merge on yes/grant, push on a separate yes/grant, close the epic (it stays open while a left-out ticket is unfinished; that branch is now yours), settle the sub-tracer, and clean up its worktree and any `local/<epic>` ref (`land.sh drop-remote-ref`).

## Rebase notice to a sub-tracer

When `<defaultBranch>` moves under it: `t3_thread_send` (mode per `workers.md`): `"<defaultBranch> moved. Between tickets, merge it into your epic branch, rerun checks, and tell running workers to rebase onto the epic branch."` (On the Linux machine: sync `local/<defaultBranch>` first and name it.)
