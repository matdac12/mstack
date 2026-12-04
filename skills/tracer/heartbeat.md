# Away heartbeat & failed workers

Read this file when entering or leaving away mode with workers running, on a heartbeat wakeup, or when relaunching a dead or failed worker.

## Away heartbeat

Workers always report, and at his desk Mattia sees the threads himself, so a heartbeat runs **only in away mode while a worker or sub-tracer needs watching**: until its report, or its wait for Mattia, is recorded in the work map. It catches the rare worker that stops without reporting while nobody is watching.
- **Start** when away mode begins (or at the first launch during it): call `list_scheduled_tasks` first and reuse a heartbeat bound to this thread (after a compaction you may not remember its id). None: one `schedule_task` bound to this thread, `schedule {"type":"interval","everyMs":1800000}` (30 min), prompt `"Tracer heartbeat: check unreported workers (heartbeat.md)"`. Keep its id.
- **Sub-tracers run no heartbeat of their own:** yours watches each one like a worker. One past 2× its estimate, or idle without a report, gets `t3_thread_send` (`mode: "auto"`): `"Heartbeat from the parent: check your unreported workers once (heartbeat.md, Each heartbeat run), then carry on."`
- **Delete** (`delete_scheduled_task`) when away mode ends or no worker needs watching. Never touch heartbeats bound to another orchestrator's thread; never use `sleep` timers.

At each launch, note an expected report time in the work map.

### Each heartbeat run (silent)

1. For each watched worker:
   - **Running, within 2× its estimate:** nothing.
   - **Running, past 2× its estimate:** read its last messages (`limit: 5`). Quiet since the last run: check `git -C <worktree> log -1 --format=%cr` and `git -C <worktree> status --porcelain` (over SSH on the Linux machine). Moving: nothing. Still quiet: apply `SKILL.md`'s stuck rule.
   - **Idle, last message has the report fields:** treat it as its report and record it.
   - **Idle without a report:** read its last messages. Ends on a question only Mattia can answer: park it on the issue (`assignee: "you"`). Otherwise check `includeSubagents`; if nothing runs, ask once for the report via `t3_thread_send` (`mode: "auto"`).
   - **Waiting on a request** (`t3_pending_request {"action":"list"}`): park it and continue independent work. That list omits permission prompts: a running worker with no new activity for 30 min gets its `activity` view checked.
2. Update the work map and end the turn **without a message** when nothing changed. Surface only recoveries, blockers and milestones.

## Failed or dead workers

A worker that died or failed gets a fresh thread in the **same worktree**, chosen by cause:
- **Context limit:** smaller scope (split the task, or hand off what is already committed).
- **Tool or provider error:** another model (propose to Mattia at his desk; pick in away mode).
- **Unknown:** retry the same brief once.

Two failed relaunches: stop, tell Mattia, and replan the task.
