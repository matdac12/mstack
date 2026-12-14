# Preflight and opening move

Read this file once, at session start. The goal: know the checkout, default branch, repo type, machines, tracker and project scale at the lowest context cost, then show Mattia what is open.

Launched as a sub-tracer? The overrides in your first message replace steps 1–2. Started from a tracer-handoff note (`~/.t3/handoffs/<repo>/tracer-handoff-*.md`)? Follow `~/.claude/skills/tracer-handoff/pickup.md` instead of steps 4–5 and the opening move.

Use Git Bash (Gemini Neon as Tracer on Windows: `workers.md`, Models) and load needed MCP tools via ToolSearch (`mcp__t3-code__*`, Traccia).

**Work within the current permissions.** Planning, triage and status checks can start without full access. Defer unavailable writes, including thread renames, tracker updates and Git configuration. Mark any pending updates and complete them when allowed. Before an action that requires more access (such as creating a T3 project), explain the specific need and ask only for that action. Continue independent work. Guard blocks and permission prompts still follow `SKILL.md`, Hard rules.

0. When permitted, rename this thread: `t3_thread_update {"action":"rename","title":"TRACER"}` (sub-tracers keep the title their parent gave).
1. Run `bash ~/.claude/skills/tracer/scripts/preflight-snapshot.sh` once. Verify its `repo:` line says `main`, not `worktree` (else stop). Note `<repo root>`, `<defaultBranch>`, `personal|client`, `umbrella` (if `yes`, read `rare-cases.md`), unpushed commits, and `config` status.
2. Call `orchestrator_capabilities` once with a narrow `search` (e.g. `"claude-opus-5-5"`): you need only `runtimeMode`, `parentThreadId` and the ids of models you launch (the full list is ~9 KB). Keep the current mode, `parentThreadId` and model ids. Launch threads with inherited permissions (`workers.md`).
3. Call `t3_environment_links` once and keep `label -> environmentId`. If the Linux machine is reachable, it takes the heavy work this session (`remote.md`, read when you first place work there).
4. Load Traccia (real status names).
5. Read the project's `AGENTS.md`/`CLAUDE.md` and private notes (parent `CLAUDE.md`, `CLAUDE.local.md`, project memory). Confirm project **scale** in private notes (ask in one line if missing; keep it private). Client repo: ensure `git config tracer.projectKeys` is nonempty (from the real Traccia keys).

## Opening move

If the snapshot shows a `close-of-day.md`, read it. Run `git fetch origin` when permitted. Otherwise label remote state as unverified and fetch before relying on it. List open/in-progress Traccia issues and unsettled threads (`t3_thread_list {"settled":false}`, filtered to this project: unfiltered it lists every project). Show Mattia a short picture + what looks next, and ask what he wants (or start his goal).
