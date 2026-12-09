# Away mode and its heartbeat

Read this file when entering or leaving away mode, on a `/goal`, or on a heartbeat wakeup. Grants still bind: `SKILL.md`, Grants. The mission is usually already planned (spec, tickets, roadmap); Mattia may read from his phone or not at all.

**Away mode:** Mattia is away from his desk, often for hours. Enter it when he asks, says he is stepping away, or puts it in `/goal`, and read `away.md` then. It ends only when he says he is back ("sono tornato", "I'm at my desk", "end away mode") or "stop"/"conclude"; any other message gets a brief answer and away mode continues.

**`/goal`:** acknowledge in one line listing what only Mattia can close. When only those remain, post one "waiting on you" note and run `/goal clear`.

## Entering

Tell every active worker away mode is on.
- **Departure reply:** walk through the plan step by step, state the finish line and boundaries, bundle only decisions needed now (each with a recommendation and what proceeds while waiting), and name any deploy destination/live services.
- **Keep independent work moving:** choose reversible implementation details inside scope and list them as "Decided alone"; park actions requiring approval on the issue with your recommendation (`assignee: "you"`). A question about what he wants that the plan did not settle: park only that piece, finish everything else. Pick models yourself (`workers.md`, Choosing); the laptop is free for full-speed work (`env-rules.md`). Start the heartbeat (below). Report only recoveries, blockers and milestones, one short line each.
- **Finish line:** one ready-to-use summary (preview URL, verified version, first Guide check, or last verified state + unblocking decision; include a restart prompt before any scheduled shutdown).

When it ends, tell active workers and delete the heartbeat.

## Heartbeat

Workers always report, and at his desk Mattia sees the threads himself, so a heartbeat runs **only in away mode while a worker or sub-tracer needs watching**: until its report, or its wait for Mattia, is recorded in the work map. It catches the rare worker that stops without reporting while nobody is watching.
- **Start** when away mode begins (or at the first launch during it): call `list_scheduled_tasks` first and reuse a heartbeat bound to this thread (after a compaction you may not remember its id). None: one `schedule_task` bound to this thread, `schedule {"type":"interval","everyMs":1800000}` (30 min), prompt `"Tracer heartbeat: check unreported workers (away.md)"`. Keep its id.
- **Sub-tracers run no heartbeat of their own:** yours watches each one like a worker. One past 2× its estimate, or idle without a report, gets `t3_thread_send` (`mode: "auto"`): `"Heartbeat from the parent: check your unreported workers once (away.md, Each heartbeat run), then carry on."`
- **Delete** (`delete_scheduled_task`) when away mode ends or no worker needs watching. Never touch heartbeats bound to another orchestrator's thread; never use `sleep` timers.

At each launch, note an expected report time in the work map.

### Each heartbeat run (silent)

1. One `t3_thread_list` (`settled:false`, `titleContains` for this project's issue keys, `limit: 10`), then for each watched worker:
   - **Running, within 2× its estimate:** nothing.
   - **Running, past 2× its estimate:** read its last messages (`runLimit: 1`, `limit: 2`). Quiet since the last run: check `git -C <worktree> log -1 --format=%cr` and `git -C <worktree> status --porcelain` (over SSH on the Linux machine). Moving: nothing. Still quiet: apply the stuck rule (`merge.md`, Stuck rule).
   - **Idle, last message has the report fields:** treat it as its report and record it.
   - **Idle without a report:** read its last messages. Ends on a question only Mattia can answer: park it on the issue (`assignee: "you"`). Otherwise check `includeSubagents`; if nothing runs, ask once for the report via `t3_thread_send` (`mode: "auto"`).
   - **Waiting on a request** (`t3_pending_request {"action":"list"}`): park it and continue independent work. That list omits permission prompts: a running worker with no new activity for 30 min gets its `activity` view checked.
   - **Dead or failed:** `rare-cases.md`, Failed or dead workers. Review threads count too: one failed on a Codex usage limit is relaunched on Gemini at once (`merge.md`, Reviewer).
2. Update the work map and end the turn **without a message** when nothing changed. Surface only recoveries, blockers and milestones.
