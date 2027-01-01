---
name: tracer-handoff
description: "Move a context-heavy main tracer session to a fresh one: flush its state to Traccia, write a handoff note, and launch the successor TRACER thread automatically (or print a paste prompt on `manual`), which re-points running workers and sub-tracers to itself and settles this thread. Invoke explicitly with /tracer-handoff."
user-invocable: true
disable-model-invocation: true
argument-hint: "[what the next session should focus on | manual]"
---

# Tracer handoff

You are the main tracer, and Mattia is moving this session to a fresh one instead of compacting it, because compaction loses context. Leave a note the new tracer resumes from with nothing lost, launch the successor TRACER thread automatically (unless Mattia passed `manual`), then retire. The new session does the switch-over (`pickup.md`); you launch nothing else.

Arguments, if any, name what the next session should focus on: put them in the note's Focus line and order Next around them. If the arguments include `manual`, skip auto-launching and print the paste-in prompt instead.

## 0. Main tracer, or no tracer

A sub-tracer (its first message says `You are the sub-tracer for`) does not hand off: tell Mattia in one line to run `/tracer-handoff` in the main tracer, and stop. A session that is not a tracer (a planning session, say) may hand off: write `Old tracer thread: none` in the note and skip step 3.

## 1. Flush to the tracker

Record in Traccia everything only this conversation holds: unrecorded reports, Mattia's decisions, grants, model picks per kind of task, hand-check outcomes, stuck reports (tracer SKILL.md, Tracker discipline). One comment per real state change: comment only on an issue whose state changed or that holds an unrecorded decision or grant, in the same `save_issue` as its status; the other issues get no recap comment. Durable lessons go to project memory (tracer trackers.md). Reports still queued on this thread: handle them first (tracer SKILL.md, The loop, step 3).

Done when someone reading only the tracker would miss no decision taken in this session.

## 2. Read the live state

Read live state via one snapshot instead of trusting memory: `bash ~/.claude/skills/tracer/scripts/preflight-snapshot.sh` (pass `--ssh <ssh> <remote-root>` when a linked machine is active), plus `t3_thread_list {"settled":false}` (filtered per active project/linked machine), `t3_pending_request {"action":"list"}`, and `list_scheduled_tasks`.

Done when every thread you launched is one of: running, idle and waiting on something named, reported and recorded, or settled.

## 3. Stop the heartbeat

If an away heartbeat is bound to this thread, delete it (`delete_scheduled_task`): it would otherwise keep waking a retired thread. The new session recreates it if away mode continues.

## 4. Write the note

Path: `~/.t3/handoffs/<repo name>/tracer-handoff-<YYYY-MM-DD>-<HHMM>.md` (create the folder; time from `date +%H%M`). Write it with the Write tool, not a heredoc: the guard hook reads heredoc text as part of the command, so a note naming a guarded command gets blocked. It sits outside the repo, so client repos stay clean.

Reference issues, commits, specs and handoff docs by id or path instead of copying them. No secrets or tokens: name where a credential lives. Write only what the live state and the tracker confirm. Thread ids keep their `mcp:` prefix.

```markdown
# Tracer handoff: <repo> · <YYYY-MM-DD HH:MM>

Old tracer thread: <mcp:id | none> · Project id: <t3 project id> · Repo: <personal | client> · Default branch: <name> · Tracker: <Traccia project key(s)>
Focus: <the invocation arguments, or "continue as planned">

## Pickup
Read ~/.claude/skills/tracer-handoff/pickup.md and follow it before anything else.

## Where we are
2-4 plain sentences: the goal and the finish line.

## Standing state
- Grant: <restated in one line, as recorded on <issue>> | none
- Away mode: <on, with its finish line | off> · `/goal`: <text | none>
- Models: <Mattia's picks per kind of task, as recorded>
- Linux machine: <label, environmentId, remote projectId, remote root, ssh> | unreachable
- Reviewer: <Astra for risky work, Sol for the rest | fallback in use since <when>, and why>.
- Machine lock: <held by which thread, for what | free>
- Away heartbeat: <deleted | none existed>

## Work map
| Issue | Purpose | Kind | Thread (id, environment) | Worktree · branch | Owns | State | Report expected |
One row per unsettled thread you launched: workers, sub-tracers (Kind: sub-tracer, with its epic), guide and design threads.

## Waiting on Mattia
- <each `list_issues(status: ["Todo","In Progress","In Review"], assignee: "you", limit: 10)` issue, then any call not on an issue: with your recommendation and guide thread>

## Not pushed
<commits on <defaultBranch> not on origin, or "nothing">

## Next
1. <the first concrete action>

## Gotchas
- <facts from this session the next hours depend on and no tracker or memory holds: a preview PID, a flaky check named as baseline, a worker that needs nudging>
```

**Retro log:** if this is a tracer session, add this thread's line to `~/.t3/retro-log.md` in the format of close-the-day SKILL.md (Retro log), counted from this thread only, `handoffs 1`.

## 5. Launch successor, hand back, and retire

Unless Mattia passed `manual`, launch the new top-level `TRACER` thread directly with `t3_thread_launch`:
- `title`: `"TRACER"`
- `workspaceStrategy`: `{"type":"root"}`
- `clientRequestId`: `"tracer-handoff-<YYYY-MM-DD>-<HHMM>"`
- **Omit** `projectId`, `modelSelection`, `runtimeMode`, and `interactionMode` so the successor inherits this exact project, model, effort and runtime mode (pass `modelSelection` only if Mattia explicitly asked to switch models for the next session).
- `message`:

```
/tracer
Resume <repo> from a tracer handoff. If `/tracer` did not load automatically, read ~/.claude/skills/tracer/SKILL.md first. Then read ~/.t3/handoffs/<repo name>/tracer-handoff-<...>.md and follow its Pickup section.
```

Reply to Mattia:
- Line 1 says what waits on him, or that nothing does.
- Give the note's path and the clickable `link` of the new TRACER thread returned by `t3_thread_launch` (verbatim).
- If Mattia passed `manual`, or if `t3_thread_launch` failed (quote the error), print the paste-in prompt above in a code block instead.

This thread is now retired; end your turn immediately so the successor can settle it cleanly. Any later message here (a worker report, a nudge) gets a one-line reply, "Handed off: the new tracer picks this up from <note path>", and no action: the new tracer collects it from this thread and settles it. Only Mattia saying to continue here brings this thread back. A session that handed off with `Old tracer thread: none` is the exception: the successor neither collects from nor settles it, so it stays open for Mattia to settle, and it hands off only once no worker reports to it.
