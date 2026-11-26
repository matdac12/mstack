# Workers: models, briefs, pitfalls

## Models

Only these seven. Another model only when Mattia names it.

| Worker | `modelSelection` | Use for |
| --- | --- | --- |
| Claude Sonnet 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-sonnet-5-5","options":[{"id":"effort","value":"medium"}]}` | Implementation, execute-a-plan, fixes, refactors. The default. |
| Claude Opus 5.5 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-opus-5-5","options":[{"id":"effort","value":"high"}]}` | Design, hard refactors, anything Sonnet struggled with. |
| GPT 6.2 Sol | `{"instanceId":"codex","provider":"codex","model":"gpt-6.2-sol","options":[{"id":"reasoningEffort","value":"medium"},{"id":"serviceTier","value":"default"}]}` | **A review model, and nothing else**: second-model reviews (kinds.md, Review), read-only, with `reasoningEffort` set by risk there. Never code work: Mattia's OpenAI plan is small. `serviceTier` is always `default`. When he moves to a newer OpenAI model, only this row changes. |
| Claude Fable 5.2 | `{"instanceId":"claudeAgent","provider":"claudeAgent","model":"claude-fable-5-2","options":[{"id":"effort","value":"<effort>"}]}` | **A review model**: second-model reviews (kinds.md, Review), read-only, with `effort` set by risk there. Code work only when Mattia picks it. Never set its `ultracode` option: it starts many-agent workflows. |
| DeepSeek 4.1 Flash | `{"instanceId":"opencode","provider":"opencode","model":"opencode-go/deepseek-v4.1-flash","options":[{"id":"variant","value":"high"}]}` | Guide, tests, docs. The only OpenCode model. |
| Grok 4.7 | `{"instanceId":"grok","provider":"grok","model":"grok-4.7","options":[{"id":"reasoningEffort","value":"<effort>"}]}` | Any task, only when Mattia picks it. Offer it in your proposal; when he picks it, ask the effort (`low`, `medium`, `high`, `xhigh`) unless he gave one. Always the `grok` instance (xAI), never Grok through `cursor`. The only Grok model. Grok hides MCP tools until it searches for them: its brief says to search its tools for `t3_thread_send` (server `t3-code`) first and to report with it. |
| Gemini 4 Neon | `{"instanceId":"antigravity","provider":"antigravity","model":"gemini-4-neon","options":[{"id":"thought_level","value":"<effort>"}]}` | Any task, only when Mattia picks it. Offer it in your proposal; when he picks it, ask the effort (`low`, `medium`, `high`, `xhigh`) unless he gave one. Always the `antigravity` instance (his Google AI Pro plan, a modest quota), never Neon through `cursor`, `opencode` or OpenRouter. The only Gemini model. It sees the linked skills only through the `skills.json` that mstack's `scripts/antigravity-skills.mjs` writes, and never a skill marked `disable-model-invocation` (unslop, tracer, close-the-day): for those its brief gives the path to read (`~/.claude/skills/<name>/SKILL.md`). It has no guard hook. Runs only in a `full-access` thread: Antigravity's Windows sandbox (auto mode) kills Git Bash at start (`0xC0000142`). On Windows, as tracer or worker (its brief says so), it runs bash as one foreground `cmd /c C:\PROGRA~1\Git\bin\bash.exe -lc "..."` command, never `& "$env:ProgramFiles\Git\bin\bash.exe"` and never backgrounded: that form left a Neon tracer's turn open with reports queued (2026-11-26). |

Check a model's option ids in the capabilities file from preflight (`jq '.providers[]|select(.providerInstanceId=="<id>")|.models[]|select(.id=="<model>")|.options'`). Claude models take only `effort` (no `contextWindow`).

**Choosing:**
- **At his desk:** before the first spawn, propose a model per task with a one-line reason and wait for his pick. A model he names for a kind of task ("Sonnet for implementation") holds for the session: record it as a tracker comment and do not re-ask until a different kind of task comes up. A model named for one issue covers that issue only, and "like the last one" is not his choice.
- **Away mode:** you choose, Claude only (Sonnet, Opus for hard work), unless Mattia named models for the session.
- **Design or Guide** threads are his: always ask.
- `t3_thread_configure` changes a running thread's model, only when he asks.

Co-Authored-By trailer matches the model: `Claude Sonnet 5.5 <noreply@anthropic.com>`, `DeepSeek <noreply@opencode.ai>`; for others use the model's name.

## Tools

- A thread Mattia sees: `t3_thread_launch` (`runtimeMode: "full-access"`). Quick child work you consume yourself: `Agent` or `delegate_task`. No retry key on launch: after an error, check `t3_thread_list` before retrying.
- Talk: `t3_thread_send`, mode chosen per message (Talking to a worker).
- Read: `t3_thread_read` with `view:"messages"`, `limit` about 5, `maxCharsPerItem` about 1500. The `activity` view only to diagnose a stuck worker, with a small limit.
- List: `t3_thread_list` filtered (`titleContains`, `statuses`, `settled:false`); `includeSubagents` only when settling or checking a worker that looks done.
- Big tracker issues: read recent comments with a limit, not the whole issue.
- Your thread id: `parentThreadId` from preflight.

## Talking to a worker

A worker's turn often runs 10 to 20 minutes, often the whole task, and a `queue` message waits for that turn to end: it can land after the worker has already reported. Before each send to a running worker, read its last messages and weigh them against this chat, then ask: **would this message lose value by arriving only after the current turn?**

- **Yes: `steer`.** It reaches the running turn at its next step. Corrections to the approach, a changed or clarified requirement, an answer it is waiting on or working around, a `<defaultBranch>` move near its files, a machine-lock grant or release, a stop. Anything Mattia just asked to change is urgent for the worker it touches.
- **No: `queue`.** It belongs after the current turn: a follow-up task, a nudge to a worker already writing its report.
- **Unsure: `steer`.** Put the timing in the words ("when your current step is committed, rebase…"); arriving early costs nothing, arriving late costs the work in between.
- Always name the mode. `auto` follows Mattia's T3 setting (queue for him), so an urgent message to a running worker says `steer`.
- **Idle worker:** a steer fails (`thread_not_sendable`); `auto` starts a new turn, and the worker acts on whatever it reads. Send an idle worker only work you want done; no rebase notice to one with nothing unmerged.
- `restart` only when Mattia asks.

A queued message that turns urgent: find it with `t3_queue {"action":"list","threadId":"<worker>"}`, then `t3_queue {"action":"promote_to_steer",...}`. Reports queued on your own thread: SKILL.md, The loop, step 3.

## Heartbeat

One scheduled check, owned by this thread, for a worker that forgets to report or stops moving. A worker **needs watching** until its report is recorded or its wait for Mattia is recorded in the work map.
- **Exists only while a worker needs watching.** At such a launch, `list_scheduled_tasks` first: reuse the heartbeat bound to this thread (after a compaction you no longer know its id). None: one `schedule_task`, bound to this thread (the default), `schedule {"type":"interval","everyMs":<interval>}`, prompt "Tracer heartbeat: check unreported workers (workers.md, Heartbeat)". Choose the interval once, at creation: 600000 (10 minutes) when every watched task is small, 1800000 (30) when design, a big build or a sub-tracer is among them. It stays fixed until the heartbeat is deleted. Keep its id.
- **Deleted** (`delete_scheduled_task`) as soon as no worker needs watching (check at each run and after each recorded report); the next launch that needs one creates it again.
- Heartbeats bound to another orchestrator's thread are theirs: you reuse and delete only your own. One heartbeat for all your workers, and no `sleep` timers.

At each launch, note on the work map when you expect the report (about N minutes). Agents are fast: a clear small task often takes minutes, not half an hour. After recording any report, run one `t3_thread_list` of your workers: one that went idle with no report gets the Idle-without-a-report step below now.

Each run:
1. **Read the current work map.** Use its current workers, dependencies and finish line. Keep the scheduled prompt generic so it stays valid when the plan changes. A gap longer than twice the interval is a missed check. Verify the cause before naming it and assess workers using fresh activity before deciding they are stuck.
2. For every worker that needs watching:
   - **Running, within its estimate:** nothing.
   - **Running, past twice its estimate:** read its last messages and activity first. Quiet since the last run: also check `git -C <worktree> log -1 --format=%cr` and `git -C <worktree> status --porcelain` (over SSH for a remote worker, remote.md). Moving by either: nothing. Not moving: tell Mattia what you see (away mode: SKILL.md, stuck).
   - **Idle, and its last message has the report fields:** that is its report; record it.
   - **Idle without a report:** read its last messages. If it ends on a question only Mattia can answer, record the wait and park it in away mode. Otherwise check `includeSubagents` (its review subagents may still be running). If nothing runs, ask it once for the report with `t3_thread_send`.
   - **Waiting on a request** (`t3_pending_request {"action":"list"}`): tell Mattia if he is at his desk. In away mode, park any request that needs him and continue independent work. That list omits permission prompts. For a running worker with no new activity item for 10 minutes, read its `activity` view to check for one.
3. In away mode, surface recoveries, blockers and completed milestones only. For a routine check, update the work map as needed and end the turn without a user-facing update.

**A worker that died or failed** gets a fresh thread in the same worktree, picked by cause: context limit → a smaller scope (split the task, or a handoff of what is done); tool or provider error → another model; unknown → the same brief once. At his desk, propose the relaunch to Mattia; in away mode, do it. Two failed relaunches: stop, tell him, and replan the task.

## Worktree seeding (first thread of a task)

Treat launch and seed as one operation for every fresh code worktree, including small fixes.

1. After launch, take the actual worktree path from `t3_worktree_list` on the worker's environment. Keep its casing and spaces. In Git Bash use forward slashes for a Windows path.
2. Run this as one command on the worktree's machine. For a linked machine use the SSH form in remote.md.

   ```bash
   bash ~/.claude/skills/tracer/scripts/seed-worktree.sh "$path" &&
     git_dir=$(git -C "$path" rev-parse --path-format=absolute --git-dir) &&
     grep -q '^seed done$' "$git_dir/tracer-seed"
   ```

3. Record the exit status for each path. In a parallel wave, run the operation for each path concurrently, save each PID, and use `if wait "$pid"; then ...; else rc=$?; ...; fi` for each. Read the error output on failure. Keep these commands out of output-filter pipelines.

The script copies the MCP approval, ignored local configuration and reusable dependencies at the root and one level down. The worker reads `tracer-seed` before installing. An absent note means the outcome is unknown. A note starting with `seed failed` means stop and report. Shortly after launch, use `t3_thread_read` (activity view) and `t3_pending_request {"action":"list"}` to catch trust or MCP prompts and tell Mattia if he needs to act. The worker checks that its Git common directory is the intended repo's `.git`. Report missing tracker tools to Mattia and keep to the chosen tracker.

## Dependencies (first thread of a task)

A fresh install in every worktree repeats identical work, so the main checkout's install is reused when it is provably the same. The seed script applies this; the worker installs whatever its `tracer-seed` note leaves to it.
- **Same lockfile** (byte-identical to the main checkout's, and main has the installed directory): a location-independent directory (`node_modules`, `vendor`) is bulk-copied (`robocopy /E /MT:16` on Windows, `cp -a` elsewhere; never a junction or symlink, a shared directory lets one worker corrupt main and the others), then the project's offline verify runs. A failed verify removes the copy. The verify is the ecosystem's own (`npm ls`; on Windows `npm install --prefer-offline --no-audit --no-fund`, which relinks workspace junctions robocopy copied as stale folders) unless the repo's git config sets `tracer.depsVerify`, set from the project's private notes.
- **Location-bound directory** (Python `.venv`, `target`, anything with absolute paths baked in), a different lockfile, no install in main, or an unfamiliar ecosystem: the worker runs the normal install once, with the tool's cache and offline flags (`--prefer-offline`, `uv sync`, ...).
- An install that only rewrites lockfile metadata (`libc` fields, peer flags; different npm versions do this) is not a change: restore the lockfile. Keep Node and npm the same on every machine (machines.md).
- Later threads of the task reuse the worktree and install nothing unless the lockfile changed.

## Windows / Git Bash (you and the workers)

- `git -C <repo>` instead of `cd` in compound commands: a `cd` moves the session's working directory.
- `robocopy` from Git Bash: prefix `MSYS_NO_PATHCONV=1`, or `/E` is mangled, and pass Windows paths (`$(cygpath -w <path>)`): with `/c/...` paths it fails with exit 16, which is easy to miss.
- PowerShell from bash: wrap the command in single quotes so bash does not expand `$env:...`; build paths with `Join-Path $env:APPDATA ...`.
- **Commands you give Mattia to run on Windows:** his terminal is PowerShell, not Git Bash. Write valid PowerShell: `$HOME` instead of unquoted `~` (`& "$env:ProgramFiles\Git\bin\bash.exe" "$HOME/.claude/skills/tracer/scripts/cleanup-task.sh" ...`), `taskkill /T /F /PID <pid>` with single slashes (never `//T //F`), and `$root = "..."` instead of `ROOT="..."`.
- **Wildcards:** `settings.json.*` also matches `settings.json` (a trailing `.*` matches an empty extension). That deleted a live settings file with API keys. List the exact matches before deleting, or name each file.
- **A running app locks its exe:** a release build into the same target dir fails at the final copy ("Access denied, os error 5"), and `| tail` can hide it. Stop the app, build, restart it, check the exe timestamp.
- A denied `rm` or a blocked command: do not retry the same thing; ask Mattia.

## Shared machine

Workers share Mattia's laptop, often while he is using it.
- **One lock**, handed out by you to one worker at a time: timed runs, anything that stops, swaps or drives his apps, GUI tests. Grant it by message; the worker waits for your message instead of polling. While a timed run holds it, launch no build worker and run no build yourself. The project's AGENTS.md may name a lock file.
- Workers stop only processes they started, by PID or process tree (`taskkill /T /PID <pid>`); never by image name (`node`, `cargo`).
- Throwaway test containers (such as Postgres) and test servers (yours and every worker's) must bind a unique or ephemeral loopback port (`127.0.0.1:0`) and a unique container name, and be removed when the run finishes, so parallel runs never share a database or port.
- Synthetic keystrokes and clicks go only to the test app's own window, never to whatever has focus.
- With other workers active, throttle test runners (`--maxWorkers=4` for vitest or jest).
- Swapping his running app: check which exe runs before stopping it; back up its settings and restore them byte-identical; restart his normal app from its usual shortcut; report the final machine state truthfully.
- **Away mode** (SKILL.md) frees the machine for the work: full CPU, parallel builds, stopping and restarting his apps without asking, GUI tests with real input. The lock for timed runs, own-process kills and the settings restore still hold.

## Brief

A worker that needs a remote host (a server, a database, a test device): check the host is reachable before the launch, as the project's private notes say which host and how; unreachable means tell Mattia instead of launching.

Small, clear task: this brief as the launch message. Big task: write a handoff document (handoff.md) containing it and send only the short pointer. The fixed rules and the report format live in `worker-rules.md`, which every worker reads; never paste them, and never put shell syntax (`$(...)`) in a launch message: tool parameters are not a shell. A user-only skill (kinds.md) goes as the first line of the launch message, before the brief or the pointer.

**The report line** (the `Report:` paragraph below) goes into every launch message word for word, with your thread id filled in, however else the brief is shaped: the template, a handoff pointer, or a free-form brief for a thread that works with Mattia (a hand check, a guide, a design, a research he decides on). The worker's own thread is not yours: "report here" or "present it to Mattia" leaves you with no report. A brief for a thread that works with Mattia (never in away mode) also carries the line "Mattia works with you in this thread."; every other worker reports without waiting for anyone.

```
Do <ISSUE-ID> in the <project> repo (this worktree, branch `<branch>`, based on the local <defaultBranch>).

First step: load your tracker's tools (Traccia: then `whoami`); missing means say so in your report. Then read ~/.claude/skills/tracer/worker-rules.md and follow it (sections: Every worker, plus Code work or Design, prototype and docs).

Report: when the work is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (worker-rules.md, Report back). Send it without waiting for anyone's approval, unless this brief says Mattia works with you in this thread; then send it once he approves the outcome. Until then, progress stays in this thread.

## The issue
<title, expected result, constraints>
Mattia's words: "<verbatim, when the issue comes from his feedback or a hand check>"
Owns: <files you may change; in a parallel wave, your own section of each shared doc>. Do NOT touch: <files owned by another worker, and who>.
Hand check data: <when Mattia will check by hand: which test data must be real, such as files that must open>.
Skill: <the implementing skill from kinds.md, plus any domain skill; required for any thread that writes code>
Repo: <personal | client>. Tracker: <Traccia | none>. Away mode: <on | off>.
Private project notes: <paths, if the project has them; read them first>.
Scale: <the project's scale from its private notes; keep it out of every file you commit>
Preview: <when one with data is running: its link and a login (never commit them)>
```
