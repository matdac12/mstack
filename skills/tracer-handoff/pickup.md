# Tracer pickup

You are the new main tracer, taking over from the old tracer thread the handoff note names. Its workers, sub-tracers and guide threads are yours now: you message, merge and settle them as if you had launched them.

1. **Preflight** as tracer SKILL.md says (it renames this thread `TRACER`); your new thread id is `parentThreadId`. Then run the opening move's roll call, but skip the close-of-day note and the "ask what he wants": this note sets the next step. Git and live thread state win over the note; say what disagrees.
2. **Re-point every thread that reports to the old tracer**: each unsettled thread in the work map, plus any unsettled thread whose brief names the old id. One `t3_thread_send` each, with the thread's `environmentId` on a linked machine and a `clientRequestId` of `handoff-<thread id>`. Mode: `steer` when it is running, `auto` when it is idle (a steer fails on an idle thread).
   - Worker, guide or design thread: "The tracer moved to a new thread. Send your REPORT, and anything else for the orchestrator, to thread <NEW_ID> instead of <OLD_ID>. Nothing else changes: carry on, and if you are idle, reply with nothing."
   - Sub-tracer: "Your parent tracer moved: your parent thread is now <NEW_ID> (was <OLD_ID>). Report there. Your own workers are unaffected: they still report to you."

   Done when every such thread got its message; list them in your first reply.
3. **Collect what reached the old thread** after the note was written: `t3_thread_read` it (`view:"messages"`, small limit) and `t3_queue {"action":"list","threadId":"<OLD_ID>"}`. Record each report as in tracer SKILL.md, The loop, step 4, and cancel the queued ones on the old thread.
4. **Settle the old thread**: `t3_thread_organize {"action":"settle","threadId":"<OLD_ID>"}`. Only that thread and its own subagents; the workers it launched stay open. A settle fails while its turn runs: `t3_thread_wait` it, repeat step 3 for anything new, then settle.
5. **Heartbeat:** if any worker needs watching, create it with the note's interval (tracer workers.md, Heartbeat).
6. **Standing state:** a grant, away mode or `/goal` in the note carries on; restate the grant to Mattia in one line. Use the model picks and linked machine as recorded, without re-asking.
7. **Report to Mattia**, first line: "Took over from the old tracer: <N> threads re-pointed, old thread settled." Then what waits on him, then the next step from the note; start it unless it is his call.
