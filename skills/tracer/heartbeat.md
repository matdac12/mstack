# Heartbeat & failed workers

Read this file when creating/deleting a heartbeat, handling a heartbeat wakeup, or relaunching a died/failed worker.

## Heartbeat

One scheduled check, owned by this thread, for a worker that forgets to report or stops moving. A worker **needs watching** until its report or wait-for-Mattia is recorded in the work map.
- **Exists only while a worker needs watching.** At launch, call `list_scheduled_tasks` first and reuse any heartbeat bound to this thread (after a compaction you may not remember its id). None: create one `schedule_task` bound to this thread with `schedule {"type":"interval","everyMs":<interval>}`, prompt `"Tracer heartbeat: check unreported workers (heartbeat.md)"`. Pick the interval once at creation: `600000` (10 min) when every watched task is small, `1800000` (30 min) when design, a big build, or a sub-tracer is among them. Keep its id.
- **Delete** (`delete_scheduled_task`) as soon as no worker needs watching (check after each recorded report and each heartbeat run); recreate at the next launch that needs one.
- Never touch heartbeats bound to another orchestrator's thread. One heartbeat for all your workers; never use `sleep` timers.

At each launch, note an expected report time (about N minutes) in the work map. After recording any report, run one filtered `t3_thread_list` of your workers; any worker that went idle without reporting gets the idle step below immediately.

### Each heartbeat run

1. **Read the current work map.** A gap longer than twice the interval is a missed check: verify cause and fresh activity before calling a worker stuck.
2. For each watched worker:
   - **Running, within estimate:** do nothing.
   - **Running, past 2× estimate:** read its last messages and activity (`limit: 5`). Quiet since last run: check `git -C <worktree> log -1 --format=%cr` and `git -C <worktree> status --porcelain` (over SSH for remote workers). Moving by either: do nothing. Still quiet: report what you see to Mattia (in away mode, apply `SKILL.md`'s stuck rule).
   - **Idle, last message has the report fields:** treat it as its report and record it.
   - **Idle without a report:** read its last messages. If it ends on a question only Mattia can answer, record the wait (park in away mode). Otherwise check `includeSubagents` (review subagents may still be running). If nothing runs, ask once for the report via `t3_thread_send` (`mode: "auto"`).
   - **Waiting on a request** (`t3_pending_request {"action":"list"}`): tell Mattia at his desk; park in away mode and continue independent work. That list omits permission prompts — if a running worker has no new activity for 10 min, inspect its `activity` view.
3. **Keep heartbeat turns silent when nothing changed:** in away mode (and on routine no-change checks), update the work map and end the turn without a noisy user message. Surface recoveries, blockers, and milestones only.

## Failed or dead workers

A worker that died or failed gets a fresh thread in the **same worktree**, chosen by cause:
- **Context limit:** smaller scope (split the task, or hand off what is already committed).
- **Tool or provider error:** another model (propose to Mattia at his desk; pick in away mode).
- **Unknown:** retry the same brief once.

Two failed relaunches: stop, tell Mattia, and replan the task.
