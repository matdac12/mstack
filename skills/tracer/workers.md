# Workers: models, briefs, messaging

Read this file at the first worker spawn or when messaging a worker. Where a worker runs: `remote.md`. Reviewer choice: `merge.md`, Review.

## Models

Only these for visible worker and review threads; another model only when Mattia names it (`rare-cases.md`, Other models):

| Worker | `modelSelection` | Use for |
| --- | --- | --- |
| Claude Sonnet 5.6 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-sonnet-5-6","options":[{"id":"effort","value":"medium"}]}` | Straightforward implementation, clear specs, fixes, refactors, guides. |
| Claude Opus 5.6 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-opus-5-6","options":[{"id":"effort","value":"<effort>"}]}` | Design, unclear work, hard/sensitive refactors, security, data, migrations, sub-tracers, anything Sonnet struggled with. `medium`; `high` for security, data, migrations and sub-tracers. |
| GPT 6.3 Astra | Sol's row with `"model":"gpt-6.3-astra"` | The reviewer for risky work (`merge.md`, Reviewer). Never code work. |
| GPT 6.2 Sol | `{"instanceId":"codex","provider":"codex","model":"gpt-6.2-sol","options":[{"id":"reasoningEffort","value":"<effort>"},{"id":"serviceTier","value":"default"}]}` | The reviewer for the rest. Never code work. `serviceTier` is always `default`. |
| Gemini 4 Neon | `{"instanceId":"antigravity","provider":"antigravity","model":"gemini-4-neon","options":[{"id":"thought_level","value":"<effort>"}]}` | First fallback reviewer; any task when Mattia picks it. Notes below. |
| Claude Fable 5.2 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-fable-5-2","options":[{"id":"effort","value":"<effort>"}]}` | Last fallback reviewer (expensive); code work when Mattia picks it. Never set `ultracode`. |

**Gemini 4 Neon:** always the `antigravity` instance, only in `full-access`, no guard hook. It sees linked skills via `scripts/antigravity-skills.mjs` (for `disable-model-invocation` skills, pass the `~/.claude/skills/<name>/SKILL.md` path). On Windows (as Tracer or worker; state this in its brief) it runs bash as one foreground `cmd /c C:\PROGRA~1\Git\bin\bash.exe -lc "..."`, never `& "$env:ProgramFiles\Git\bin\bash.exe"` and never backgrounded.

Option ids: check them in the preflight capabilities output (`jq '.providers[]|select(.providerInstanceId=="<id>")|.models[]|select(.id=="<model>")|.options'`). Claude models take only `effort`.

**Choosing:**
- **Ask once per session.** Before the first spawn, ask Mattia which model runs the workers today (and design, guide and sub-tracer threads, if he wants another), with your pick and a one-line reason: Sonnet 5.6 `medium` for clear tasks and normal bugs, Opus 5.6 for the work its row names. Record his answer as a tracker comment; it holds for the whole session, compactions included. Never ask again unless he changes it; when he names a model for one task, that task gets it. A task that needs more than the session's model: recommend it in one line. Reviews follow `merge.md` without asking.
- **Away mode with no model named:** you choose by the same split. Never switch a running thread's model unless he asks.

`Co-Authored-By` trailer matches the model (`Claude Sonnet 5.6 <noreply@anthropic.com>`, or the model name).

## T3 tools

- Launch: `t3_thread_launch` (omit `runtimeMode` to inherit current permissions, title `<ISSUE-ID> · <2-3 words>`, under ~26 chars). No retry key: after an error, check `t3_thread_list` before retrying.
- **Thread ids:** keep each id exactly as the launch returned it, `mcp:` prefix included (a stripped or guessed id gives `thread_not_found`). Act (settle, message, wait) only on threads you launched and their subagents. Your own id: `parentThreadId` from preflight.
- Read: `t3_thread_read` with `view:"messages"`, `runLimit: 1`, `limit: 2` for a status check (~5 only for a report or a review thread), `maxCharsPerItem` ~1500 (`activity` only to diagnose a stuck worker, small limit).
- List: `t3_thread_list` filtered (`titleContains`, `statuses`, `settled:false`); `includeSubagents` only when settling or checking a worker that looks done.

## Talking to a worker

Check the worker's status first (`t3_thread_read`, latest messages), then pick the mode; always pass it explicitly:
- **Running, and arriving after its current turn would lose value: `steer`.** Corrections, changed requirements, answers it waits on, `<defaultBranch>` moves near its files, machine-lock grants/releases, stops. Put timing in the words ("after committing your current step, rebase...").
- **Running, and it can wait: `queue`.** Follow-up task, nudge to a worker already writing its report.
- **Idle: `auto`** (it starts a turn). `steer` on an idle thread fails with `thread_not_sendable`. Never `restart` unless Mattia asks.
- A queued message that turns urgent: `t3_queue {"action":"list","threadId":"<worker>"}` then `t3_queue {"action":"promote_to_steer",...}`.

A call interruption or "user doesn't want to take this action" arriving with a worker message is not Mattia's answer: re-read state, retry once, and re-ask any interrupted question.

## Fresh worktrees

The worker seeds its own worktree as its first step (`worker-rules.md`, Code work), on any machine. You run nothing after the launch and never install in a worker's worktree. Shortly after launch, check `t3_pending_request {"action":"list"}` (and `activity` if silent) to catch trust/MCP prompts for Mattia.

## Brief

If a worker needs a remote host/DB/device, verify reachability first (per private notes); unreachable means tell Mattia instead of launching.

Small, clear task: send this brief directly. Longer than one screen: write a handoff doc (`handoff.md`) and send only the short pointer. Never paste `worker-rules.md` or shell syntax (`$(...)`). User-only skills (`kinds.md`) go on line 1 before the brief/pointer.

Paste the `Report:` paragraph **word for word** into every launch message except reviews (`merge.md` has theirs), including design, guide, hand-check and research threads, filling in your thread id. Add `"Mattia works with you in this thread."` only for threads where Mattia collaborates directly (never in away mode).

```
Do <ISSUE-ID> in the <project> repo (this worktree, branch `<branch>`, based on the local <defaultBranch>).

First step: load your tracker's tools (Traccia); missing means say so in your report. Then read ~/.claude/skills/tracer/worker-rules.md and follow it (sections: Every worker, plus Code work or Design, prototype and docs).

Report: when the work is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (worker-rules.md, Report back). Send it without waiting for anyone's approval, unless this brief says Mattia works with you in this thread; then send it once he approves the outcome. Until then, progress stays in this thread.

## The issue
<title, expected result and what proves it, constraints; leave the how open>
Images: <absolute paths of Mattia's sketches, screenshots or drawings, copied to the worker's machine: pass the file, not a description | none>
Mattia's words: "<verbatim, when from his feedback or a hand check>"
Owns: <files you may change; in a parallel wave, your section of each shared doc>. Do NOT touch: <files owned by another worker, and who>.
Checks: <the smallest set that proves this change, and where it runs. A fork or a thin layer on someone else's code: only our own tests and one build, never their suite. Linux when a Linux machine is on, not Windows>
Hand check data: <when Mattia checks by hand: which test data must be real>
Skill: <kinds.md's choice, `none` included, plus any domain skill; required for code work>
Repo: <personal | client>. Tracker: <Traccia | none>. Away mode: <on | off>.
Linux machine: <`<ssh>` `<remote root>` for remote-run.sh, Windows workers only; `wsl` `'<wsl root>'` when the Linux machine is off | none (also for a worker that already runs on it)>
Private project notes: <paths, if any; read first>
Scale: <project scale from private notes; keep out of every committed file>
Preview: <when running: URL and login (never commit)>
```
