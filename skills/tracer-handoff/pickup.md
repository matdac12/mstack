# Tracer pickup (fast-path resume)

You are the new main tracer taking over from the old tracer thread named in the handoff note. Its workers, sub-tracers and guide threads are yours now: you message, merge and settle them as if you had launched them.

When the note says `Old tracer thread: none` (a planning session handed off), skip steps 2-5: there is nothing to re-point, collect, settle or carry a heartbeat for.

Keep Turn 1 lean: trust the fresh handoff note for standing state and work map, verify only the live delta, and open each tracer reference file (and `machines.md`) only when your next action enters its branch (`SKILL.md`, Reference map).

1. **Lean preflight (no full roll call):**
   - Rename this thread `TRACER` (`t3_thread_update {"action":"rename","title":"TRACER"}`).
   - Call `orchestrator_capabilities` **once** with a narrow `search` (e.g. `"claude-opus-5-5"`): you need only `runtimeMode`, `parentThreadId` and the ids of models you launch (the full list is ~9 KB) (confirm `runtimeMode: full-access`, keep `parentThreadId` as `<NEW_ID>`).
   - Run `bash ~/.claude/skills/tracer/scripts/preflight-snapshot.sh` once (skip `close-of-day.md` and skip `t3_project_list` — use the project ids in the note or `cached-ids`). Report only what disagrees with the note; git and live thread state win.
   - Load the Traccia tools.
2. **Re-point every thread that reports to the old tracer:** each unsettled thread in the note's work map, plus any unsettled thread from a quick filtered `t3_thread_list {"settled":false}` whose brief names `<OLD_ID>`. Send one `t3_thread_send` each (with `environmentId` on a linked machine, `clientRequestId: "handoff-<thread id>"`; mode `steer` if running, `auto` if idle):
   - Worker, guide, release, or design thread: `"The tracer moved to a new thread. Send your REPORT, and anything else for the orchestrator, to thread <NEW_ID> instead of <OLD_ID>. Nothing else changes: carry on, and if you are idle, reply with nothing."`
   - Sub-tracer: `"Your parent tracer moved: your parent thread is now <NEW_ID> (was <OLD_ID>). Report there. Your own workers are unaffected: they still report to you."`
3. **Collect late messages from `<OLD_ID>`:** call `t3_thread_read` (`view:"messages"`, `runLimit: 1`, `limit: 2`, `maxCharsPerItem: 1500`) and `t3_queue {"action":"list","threadId":"<OLD_ID>"}`. Record any report that landed after the note was written (`SKILL.md`, Tracker discipline), run `merge.md`'s SHA-pinned verdict review on any collected code report before proposing merge, and cancel handled queued items on `<OLD_ID>`.
4. **Settle `<OLD_ID>`:** if `<OLD_ID>` is still wrapping up its handoff turn (common when auto-launched), `t3_thread_wait {"threadId":"<OLD_ID>"}` first, repeat step 3 for anything that landed in the meantime, then call `t3_thread_organize {"action":"settle","threadId":"<OLD_ID>"}` (only that thread and its own subagents; workers stay open).
5. **Heartbeat:** in away mode with a worker still unreported, start the away heartbeat (`away.md`).
6. **Standing state:** carry forward grants (restate in one line), away mode, `/goal`, model picks, and the reviewer fallback in use without re-asking.
7. **Report to Mattia (concise):** line 1 = `"Took over from the old tracer: <N> threads re-pointed, old thread settled."` (with `Old tracer thread: none`: `"Took over from a planning session: nothing to re-point or settle."`). Then what waits on him (`list_issues(status: ["Todo","In Progress","In Review"], assignee: "you", limit: 10)`, or nothing), any delta found in step 1, and start the note's next step unless it waits on his call.
