---
name: tracer-handoff
description: "Move a context-heavy main tracer session to a fresh one: flush its state to Traccia, write a handoff note, and give Mattia a /tracer prompt to paste into a new session, which re-points the running workers and sub-tracers to itself and settles this thread. Invoke explicitly with /tracer-handoff."
user-invocable: true
disable-model-invocation: true
argument-hint: "[what the next session should focus on]"
---

# Tracer handoff

You are the main tracer, and Mattia is moving this session to a fresh one instead of compacting it, because compaction loses context. Leave a note the new tracer resumes from with nothing lost, give Mattia the paste prompt, then retire. The new session does the switch-over (`pickup.md`); you launch nothing.

Arguments, if any, name what the next session should focus on: put them in the note's Focus line and order Next around them.

## 0. Main tracer only

A sub-tracer (its first message says `You are the sub-tracer for`) does not hand off: tell Mattia in one line to run `/tracer-handoff` in the main tracer, and stop. In a session that is not a tracer, say so and stop.

## 1. Flush to the tracker

Record in Traccia everything only this conversation holds: unrecorded reports, Mattia's decisions, grants, model picks per kind of task, hand-check outcomes, stuck reports (tracer SKILL.md, Tracker discipline). Durable lessons go to project memory (tracer trackers.md). Reports still queued on this thread: handle them first (tracer SKILL.md, The loop, step 3).

Done when someone reading only the tracker would miss no decision taken in this session.

## 2. Read the live state

Read it now instead of trusting the conversation: `git status`, `git worktree list` (and on each reachable linked machine over SSH), unmerged branches, unpushed commits (`git log --oneline origin/<defaultBranch>..<defaultBranch>`), `t3_thread_list {"settled":false}` (per linked machine with its `environmentId`), `t3_pending_request {"action":"list"}`, `list_scheduled_tasks`.

Done when every thread you launched is one of: running, idle and waiting on something named, reported and recorded, or settled.

## 3. Stop the heartbeat

Delete the heartbeat bound to this thread (`delete_scheduled_task`) and note its interval: it would otherwise keep waking a retired thread. The new session recreates it.

## 4. Write the note

Path: `~/.t3/handoffs/<repo name>/tracer-handoff-<YYYY-MM-DD>-<HHMM>.md` (create the folder; time from `date +%H%M`). It sits outside the repo, so client repos stay clean.

Reference issues, commits, specs and handoff docs by id or path instead of copying them. No secrets or tokens: name where a credential lives. Write only what the live state and the tracker confirm. Thread ids keep their `mcp:` prefix.

```markdown
# Tracer handoff: <repo> · <YYYY-MM-DD HH:MM>

Old tracer thread: <mcp:id> · Project id: <t3 project id> · Repo: <personal | client> · Default branch: <name> · Tracker: <Traccia project key(s)>
Focus: <the invocation arguments, or "continue as planned">

## Pickup
Read ~/.claude/skills/tracer-handoff/pickup.md and follow it before anything else.

## Where we are
2-4 plain sentences: the goal and the finish line.

## Standing state
- Grant: <restated in one line, as recorded on <issue>> | none
- Away mode: <on, with its finish line | off> · `/goal`: <text | none>
- Models: <Mattia's picks per kind of task, as recorded>
- Linked machine: <label, environmentId, approved for the session> | none
- Machine lock: <held by which thread, for what | free>
- Heartbeat: <deleted, interval was N ms | none existed>

## Work map
| Issue | Purpose | Kind | Thread (id, environment) | Worktree · branch | Owns | State | Report expected |
One row per unsettled thread you launched: workers, sub-tracers (Kind: sub-tracer, with its epic), guide and design threads.

## Waiting on Mattia
- <call or hand check, with your recommendation and guide thread>

## Not pushed
<commits on <defaultBranch> not on origin, or "nothing">

## Next
1. <the first concrete action>

## Gotchas
- <facts from this session the next hours depend on and no tracker or memory holds: a preview PID, a flaky check named as baseline, a worker that needs nudging>
```

## 5. Hand back and retire

Reply to Mattia: the first line says what waits on him, or that nothing does. Then the note's path, then the prompt in a code block:

```
/tracer
Resume <repo> from a tracer handoff. Read ~/.t3/handoffs/<repo name>/tracer-handoff-<...>.md first and follow its Pickup section.
```

This thread is now retired; end your turn. Any later message here (a worker report, a nudge) gets a one-line reply, "Handed off: the new tracer picks this up from <note path>", and no action: the new tracer collects it from this thread and settles it. Only Mattia saying to continue here brings this thread back.
