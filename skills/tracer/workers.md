# Workers: models, briefs, messaging

Read this file at the first worker spawn or when messaging a worker. For heartbeats and failed-worker relaunches, read `heartbeat.md`. For Windows/Git Bash quirks, dependency reuse, and the shared-machine lock, read `env-rules.md`.

## Models

Only these seven for visible worker/review threads (another model only when Mattia names it):

| Worker | `modelSelection` | Use for |
| --- | --- | --- |
| Claude Sonnet 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-sonnet-5-5","options":[{"id":"effort","value":"medium"}]}` | Straightforward implementation, clear specs, fixes, refactors. |
| Claude Opus 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-opus-5-5","options":[{"id":"effort","value":"high"}]}` | Design, hard/sensitive refactors, migrations, anything Sonnet struggled with, or fallback reviewer. |
| GPT 6.2 Sol | `{"instanceId":"codex","provider":"codex","model":"gpt-6.2-sol","options":[{"id":"reasoningEffort","value":"<effort>"},{"id":"serviceTier","value":"default"}]}` | **1st-choice independent review model** (read-only, `kinds.md`) while OpenAI credits last. Never code work (small OpenAI plan). `serviceTier` is always `default`. |
| Claude Fable 5.2 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-fable-5-2","options":[{"id":"effort","value":"<effort>"}]}` | **Independent review model** (especially when Codex is unavailable or on high-risk diffs); code work when Mattia picks it. Never set `ultracode` (spawns many-agent workflows). |
| Gemini 4 Neon | `{"instanceId":"antigravity","provider":"antigravity","model":"gemini-4-neon","options":[{"id":"thought_level","value":"<effort>"}]}` | **Independent review model** (when Codex is unavailable or as chosen reviewer), or any task when Mattia picks it. Always `antigravity` instance (modest Google AI Pro quota), never via `cursor`/`opencode`/OpenRouter. Sees linked skills via `scripts/antigravity-skills.mjs` (never `disable-model-invocation` skills: pass their `~/.claude/skills/<name>/SKILL.md` path in the brief). No guard hook. Runs only in `full-access` (sandbox kills Git Bash with `0xC0000142`). On Windows (as tracer or worker; state this in its brief), run bash as one foreground `cmd /c C:\PROGRA~1\Git\bin\bash.exe -lc "..."`, never `& "$env:ProgramFiles\Git\bin\bash.exe"` and never backgrounded. |
| DeepSeek 4.1 Flash | `{"instanceId":"opencode","provider":"opencode","model":"opencode-go/deepseek-v4.1-flash","options":[{"id":"variant","value":"high"}]}` | Hand-check guide, tests, docs. The only OpenCode model. |
| Grok 4.7 | `{"instanceId":"grok","provider":"grok","model":"grok-4.7","options":[{"id":"reasoningEffort","value":"<effort>"}]}` | Any task when Mattia picks it (ask effort `low`/`medium`/`high`/`xhigh` unless given). Always `grok` (xAI) instance, never `cursor`. Brief must tell it to search MCP tools for `t3_thread_send` (`t3-code`) first and report with it. |

**Read-only internal scouts (no user approval needed per scout):** for fast codebase triage/readiness (`kinds.md`) and low-risk diff audits (`merge.md`) that you consume yourself via `delegate_task` or native read-only subagent, use a fast/cheap model (`claude-haiku-5-5` at `low`/`medium`, `gemini-4-hydrogen` via `antigravity` at `low`/`medium`, or a native read-only subagent) with a strict 5-to-10-line return contract. Never use scouts for edits or high-risk reviews.

Check option ids in the preflight capabilities output (`jq '.providers[]|select(.providerInstanceId=="<id>")|.models[]|select(.id=="<model>")|.options'`). Claude models take only `effort` (no `contextWindow`).

**Choosing (propose by difficulty, no blind defaults):**
- **At his desk:** before spawning any visible worker, design, guide, or second-model review thread, **propose a model matched to the task's difficulty/risk** with a one-line reason and wait for Mattia's pick. A model he names for a kind of task ("Opus for migrations", "Sonnet for UI filters") holds for the session: record it as a tracker comment and do not re-ask for that kind. A model named for one issue covers only that issue.
- **Independent review priority:** propose **GPT 6.2 Sol** first while OpenAI credits are available; when Codex hits a limit or is unavailable, propose **Claude Fable 5.2** or **Gemini 4 Neon** (one reviewer by default; never stack reviews unless Mattia asks or `kinds.md` requires two).
- **Away mode:** you choose (Claude Sonnet/Opus by difficulty, unless Mattia already named session models).
- **Design or Guide** threads are his: always ask. Never switch a running thread's model (`t3_thread_configure`) unless he asks.

`Co-Authored-By` trailer matches the model (`Claude Sonnet 5.5 <noreply@anthropic.com>`, `DeepSeek <noreply@opencode.ai>`, or model name).

## Tools

- Visible thread: `t3_thread_launch` (`runtimeMode: "full-access"`, title `<ISSUE-ID> · <2-3 words>`, under ~26 chars). Keep the ids of threads you launch; settle/message/wait only on yours and their subagents. No retry key on launch: after an error, check `t3_thread_list` before retrying.
- Internal read-only scout/check you consume yourself: `Agent` or `delegate_task`.
- Read: `t3_thread_read` with `view:"messages"`, `limit` ~5, `maxCharsPerItem` ~1500 (`activity` only to diagnose a stuck worker, small limit).
- List: `t3_thread_list` filtered (`titleContains`, `statuses`, `settled:false`); `includeSubagents` only when settling or checking a worker that looks done.
- Big tracker issues: read recent comments with a limit, not the entire history.
- Your thread id: `parentThreadId` from preflight.

## Talking to a worker

Worker turns often run 10–20 minutes; a `queue` message waits until the turn ends and may land after the report. Before sending to a running worker, check its latest messages and ask: **would arriving after the current turn lose value?**
- **Yes (or unsure): `steer`** — corrections, changed requirements, answers it waits on, `<defaultBranch>` moves near its files, machine-lock grants/releases, stops. Put timing in the words ("after committing your current step, rebase...").
- **No: `queue`** — follow-up task, nudge to a worker already writing its report.
- Always pass an explicit mode (`auto` follows Mattia's queue setting). On an **idle** worker, `steer` fails (`thread_not_sendable`); use `auto` only when you want it to act (no rebase notice with nothing unmerged). Never `restart` unless Mattia asks.
- A queued message that turns urgent: `t3_queue {"action":"list","threadId":"<worker>"}` then `t3_queue {"action":"promote_to_steer",...}`.

A call interruption or "user doesn't want to take this action" arriving with a worker message is not Mattia's answer: re-read state, retry once, and re-ask any interrupted question.

## Worktree seeding (first thread of a task)

Treat launch and seed as one operation for every fresh code worktree:
1. Get the actual path from `t3_worktree_list` on the worker's environment (forward slashes in Git Bash; preserve casing/spaces).
2. Run as one command (for a linked machine, see `remote.md`):
   ```bash
   bash ~/.claude/skills/tracer/scripts/seed-worktree.sh "$path" &&
     git_dir=$(git -C "$path" rev-parse --path-format=absolute --git-dir) &&
     grep -q '^seed done$' "$git_dir/tracer-seed"
   ```
3. In a parallel wave, seed concurrently, save PIDs, and `if wait "$pid"; then ...; else rc=$?; ...; fi` for each. Keep out of output-filter pipelines.
4. Shortly after launch, check `t3_pending_request {"action":"list"}` (and `activity` if silent) to catch trust/MCP prompts for Mattia.

## Brief

If a worker needs a remote host/DB/device, verify reachability first (per private notes); unreachable means tell Mattia instead of launching.

Small, clear task: send this brief directly. Longer than one screen: write a handoff doc (`handoff.md`) and send only the short pointer. Never paste `worker-rules.md` or shell syntax (`$(...)`). User-only skills (`kinds.md`) go on line 1 before the brief/pointer.

Paste the `Report:` paragraph **word for word** into every launch message (including design, guide, hand-check, and research threads), filling in your thread id. Add `"Mattia works with you in this thread."` only for threads where Mattia collaborates directly (never in away mode).

```
Do <ISSUE-ID> in the <project> repo (this worktree, branch `<branch>`, based on the local <defaultBranch>).

First step: load your tracker's tools (Traccia: then `whoami`); missing means say so in your report. Then read ~/.claude/skills/tracer/worker-rules.md and follow it (sections: Every worker, plus Code work or Design, prototype and docs).

Report: when the work is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (worker-rules.md, Report back). Send it without waiting for anyone's approval, unless this brief says Mattia works with you in this thread; then send it once he approves the outcome. Until then, progress stays in this thread.

## The issue
<title, expected result, constraints>
Mattia's words: "<verbatim, when from his feedback or a hand check>"
Owns: <files you may change; in a parallel wave, your section of each shared doc>. Do NOT touch: <files owned by another worker, and who>.
Hand check data: <when Mattia checks by hand: which test data must be real>
Skill: <implementing skill from kinds.md, plus any domain skill; required for code work>
Repo: <personal | client>. Tracker: <Traccia | none>. Away mode: <on | off>.
Private project notes: <paths, if any; read first>
Scale: <project scale from private notes; keep out of every committed file>
Preview: <when running: URL and login (never commit)>
```
