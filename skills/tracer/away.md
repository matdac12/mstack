# Away mode and its heartbeat

Read this file when entering or leaving away mode, on a `/goal`, or on a heartbeat wakeup. Grants still bind: `SKILL.md`, Grants. The mission is usually already planned (spec, tickets, roadmap); Mattia may read from his phone or not at all.

**Away mode:** Mattia is away from his desk, often for hours. Enter it when he asks, says he is stepping away, says "full send" or "full stop" (`SKILL.md`, Grants: what each lets you merge), or puts it in `/goal`. It ends only when he says he is back ("sono tornato", "I'm at my desk", "end away mode") or "stop"/"conclude"; any other message gets a brief answer and away mode continues.

**`/goal`:** acknowledge in one line listing what only Mattia can close. When only those remain, post one "waiting on you" note and run `/goal clear`.

## Entering

Tell every active worker away mode is on.
- **Departure reply:** walk through the plan step by step, state the finish line and boundaries, bundle only decisions needed now (each with a recommendation and what proceeds while waiting), and name any deploy destination/live services.
- **Decide everything yourself except these blockers**, and list your calls as "Decided alone". Only these park a piece of work for Mattia:
  - the merge gate cannot pass (`merge.md`): a `block` finding after the second fix round, a check still red after the stuck rule, a conflict in logic;
  - what he wants is unclear: a question the plan did not settle;
  - the work turned out obsolete or already done;
  - a fix grew into a workaround larger than its problem (`worker-rules.md`, Review findings);
  - the action is outside the grant: a push, a deploy, production or shared data, deleting data, a permission prompt, a hand check.

  Park only that piece, on its issue with your recommendation (`assignee: "you"`), and finish everything else. Pick models yourself (`workers.md`, Choosing); the laptop is free for full-speed work (`env-rules.md`). Start the heartbeat (below). Report only recoveries, blockers and milestones, one short line each.
- **Finish line:** one ready-to-use summary (preview URL, verified version, first Guide check, or last verified state + unblocking decision; include a restart prompt before any scheduled shutdown).

When it ends, tell active workers and delete the heartbeat.

## Heartbeat

Workers always report, and at his desk Mattia sees the threads himself, so a heartbeat runs **only in away mode while a worker or sub-tracer needs watching**: until its report, or its wait for Mattia, is recorded in the work map. It catches the rare worker that stops without reporting while nobody is watching.
- **Start** when away mode begins (or at the first launch during it). Reuse a heartbeat bound to this thread if `list_scheduled_tasks` shows one (after a compaction you may not remember its id); otherwise one `schedule_task` bound to this thread, `schedule {"type":"interval","everyMs":3600000}` (60 min), prompt `"Tracer heartbeat: check unreported workers (away.md). If nothing is new, end your turn and post nothing."`.
- **Sub-tracers run no heartbeat of their own:** yours watches each one like a worker. One past 2× its estimate, or idle without a report, gets `t3_thread_send` (`mode: "auto"`): `"Heartbeat from the parent: check your unreported workers once (away.md, Each heartbeat run), then carry on."`
- **Delete** (`delete_scheduled_task`) when away mode ends or no worker needs watching. Heartbeats bound to another orchestrator's thread are not yours; a `sleep` timer is not a heartbeat.

At each launch, note an expected report time in the work map.

### Each heartbeat run

Find workers that stopped without reporting or wait on Mattia. Get each moving or park it on its issue (`assignee: "you"`) and carry on with independent work. Update the work map; message only for recoveries, blockers and milestones. A run that finds nothing new posts nothing.

How to tell:
- A worker running within 2× its estimate needs nothing.
- One `t3_thread_list` (`settled:false`, `titleContains` for this project's issue keys, `limit: 10`) shows who runs and who is idle; read a worker's last messages with `runLimit: 1`, `limit: 2`.
- A worker running past 2× its estimate and quiet may still be moving: `git -C <worktree> log -1 --format=%cr` and `git -C <worktree> status --porcelain` tell (over SSH on the Linux machine). Still quiet: the stuck rule (`merge.md`, Stuck rule).
- An idle worker whose last message has the report fields has reported: record it. Idle without a report, not ending on a question for Mattia, and with no subagent running (`includeSubagents`): ask once for the report (`t3_thread_send`, `mode: "auto"`).
- `t3_pending_request {"action":"list"}` shows workers waiting on a request, but omits permission prompts: a running worker with no new activity for 60 min gets its `activity` view checked.
- Dead or failed: `rare-cases.md`, Failed or dead workers. Review threads count too: one failed on a Codex usage limit is relaunched on Gemini at once (`merge.md`, Reviewer).
