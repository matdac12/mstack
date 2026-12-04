# Workers: models, briefs, messaging

Read this file at the first worker spawn or when messaging a worker. Where a worker runs (Windows or the Linux machine) is `remote.md`; reviews and reviewer models are `merge.md`, Review.

## Models

Only these for visible worker/review threads (another model only when Mattia names it):

| Worker | `modelSelection` | Use for |
| --- | --- | --- |
| Claude Sonnet 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-sonnet-5-5","options":[{"id":"effort","value":"medium"}]}` | Straightforward implementation, clear specs, fixes, refactors, guides. |
| Claude Opus 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-opus-5-5","options":[{"id":"effort","value":"high"}]}` | Design, hard/sensitive refactors, migrations, sub-tracers, anything Sonnet struggled with. |
| GPT 6.2 Sol | `{"instanceId":"codex","provider":"codex","model":"gpt-6.2-sol","options":[{"id":"reasoningEffort","value":"<effort>"},{"id":"serviceTier","value":"default"}]}` | The reviewer (`merge.md`, Review). Never code work. `serviceTier` is always `default`. |
| Gemini 4 Neon | `{"instanceId":"antigravity","provider":"antigravity","model":"gemini-4-neon","options":[{"id":"thought_level","value":"<effort>"}]}` | First fallback reviewer; any task when Mattia picks it. Always the `antigravity` instance. Sees linked skills via `scripts/antigravity-skills.mjs` (for `disable-model-invocation` skills, pass the `~/.claude/skills/<name>/SKILL.md` path). No guard hook. Runs only in `full-access`. On Windows (as Tracer or worker; state this in its brief) it runs bash as one foreground `cmd /c C:\PROGRA~1\Git\bin\bash.exe -lc "..."`, never `& "$env:ProgramFiles\Git\bin\bash.exe"` and never backgrounded. |
| Claude Fable 5.2 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-fable-5-2","options":[{"id":"effort","value":"<effort>"}]}` | Last fallback reviewer, only when Codex and Gemini Neon are both unavailable (expensive); code work when Mattia picks it. Never set `ultracode`. |
| Grok 4.7 | `{"instanceId":"grok","provider":"grok","model":"grok-4.7","options":[{"id":"reasoningEffort","value":"<effort>"}]}` | Any task when Mattia picks it (ask effort unless given). Always the `grok` instance. Its brief tells it to search MCP tools for `t3_thread_send` (`t3-code`) first and report with it. |
| DeepSeek 4.1 Flash | `{"instanceId":"opencode","provider":"opencode","model":"opencode-go/deepseek-v4.1-flash","options":[{"id":"variant","value":"high"}]}` | Only when Mattia asks for it. |

**Read-only scouts** you consume yourself (triage in `kinds.md`): `claude-haiku-5-5` at `low`/`medium` or a native read-only subagent, with a strict 5-line return contract. Never for edits or reviews.

Check option ids in the preflight capabilities output (`jq '.providers[]|select(.providerInstanceId=="<id>")|.models[]|select(.id=="<model>")|.options'`). Claude models take only `effort`.

**Choosing:**
- **At his desk:** before spawning a worker, design, guide or sub-tracer thread, propose a model matched to difficulty/risk with a one-line reason and wait for his pick. A model he names for a kind of task ("Opus for migrations") holds for the session: record it as a tracker comment and do not re-ask for that kind. Reviews follow `merge.md` without asking.
- **Away mode:** you choose (Sonnet/Opus by difficulty, unless he already named session models).
- **Design or Guide** threads are his: always ask. Never switch a running thread's model unless he asks.

`Co-Authored-By` trailer matches the model (`Claude Sonnet 5.5 <noreply@anthropic.com>`, or the model name).

## T3 tools

- Launch: `t3_thread_launch` (`runtimeMode: "full-access"`, title `<ISSUE-ID> · <2-3 words>`, under ~26 chars). No retry key: after an error, check `t3_thread_list` before retrying.
- **Thread ids:** keep each id exactly as the launch returned it, `mcp:` prefix included (a stripped or guessed id gives `thread_not_found`). Act (settle, message, wait) only on threads you launched and their subagents. Your own id: `parentThreadId` from preflight.
- Read: `t3_thread_read` with `view:"messages"`, `limit` ~5, `maxCharsPerItem` ~1500 (`activity` only to diagnose a stuck worker, small limit).
- List: `t3_thread_list` filtered (`titleContains`, `statuses`, `settled:false`); `includeSubagents` only when settling or checking a worker that looks done.
- Internal read-only scout/check you consume yourself: `Agent` or `delegate_task`. Code reviews always get their own Review thread (`merge.md`, Review).
- `t3_background_wait` is only for a background Bash or Monitor task you started, with its task id; never for threads (their reports wake you).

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

Paste the `Report:` paragraph **word for word** into every launch message (including design, guide, hand-check, and research threads), filling in your thread id. Add `"Mattia works with you in this thread."` only for threads where Mattia collaborates directly (never in away mode).

```
Do <ISSUE-ID> in the <project> repo (this worktree, branch `<branch>`, based on the local <defaultBranch>).

First step: load your tracker's tools (Traccia); missing means say so in your report. Then read ~/.claude/skills/tracer/worker-rules.md and follow it (sections: Every worker, plus Code work or Design, prototype and docs).

Report: when the work is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (worker-rules.md, Report back). Send it without waiting for anyone's approval, unless this brief says Mattia works with you in this thread; then send it once he approves the outcome. Until then, progress stays in this thread.

## The issue
<title, expected result, constraints>
Mattia's words: "<verbatim, when from his feedback or a hand check>"
Owns: <files you may change; in a parallel wave, your section of each shared doc>. Do NOT touch: <files owned by another worker, and who>.
Hand check data: <when Mattia checks by hand: which test data must be real>
Skill: <implementing skill from kinds.md, plus any domain skill; required for code work>
Repo: <personal | client>. Tracker: <Traccia | none>. Away mode: <on | off>.
Linux machine: <`<ssh>` `<remote root>` for remote-run.sh, Windows workers only; `wsl` `'<wsl root>'` when the Linux machine is off | none (also for a worker that already runs on it)>
Private project notes: <paths, if any; read first>
Scale: <project scale from private notes; keep out of every committed file>
Preview: <when running: URL and login (never commit)>
```
