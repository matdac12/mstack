# Remote machines

Read this file + `~/.t3/machines.md` at the first linked-machine proposal, sync, or remote worker launch (not during preflight). For remote previews and live mode, read `remote-previews.md` only when starting one.

A reachable Linux build machine is the **default recommendation** for development (coding workers, sub-tracers on pure-code epics, builds, `npm ci`, full test suites, Docker/Postgres containers, E2E runs, big refactors) so heavy work stays off Windows. Keep on Windows: main Tracer orchestration, Windows-only apps, pushes to origin, and tasks needing local-only resources (Windows VPNs, `.env` secrets, production DB or client data that private notes keep on Windows). Machine labels, hostnames, `local/<defaultBranch>`, local setup, and personal skills stay out of all tracked files, commit messages, and tracker text (`leak-check.sh` catches hostnames).

## Checking & proposing

- Preflight already ran `t3_environment_links` and kept `label -> environmentId`. Check silently again before launching; never hardcode an id across sessions (re-linking changes it).
- Unreachable/expired or missing from `~/.t3/machines.md`: say nothing, propose nothing, run locally. Never work around it.
- **At his desk:** before the first spawn, propose in one line ("The Linux machine is reachable; run coding/test workers there and keep merges/hand checks here?"). Note any blocker (missing provider, repo not cloned yet). Once Mattia approves (or sets his split), record it as a Traccia comment: **it holds for the session and passes to sub-tracers**, no re-asking per ticket.
- **Away mode:** default to the reachable Linux machine for code/builds/tests and note what ran where; park blockers (`SKILL.md`). Never hide failed syncs/launches or missing providers.

## Reaching it & caching `projectId`

- Call `orchestrator_capabilities({ environmentId })` **once** before the first remote launch and keep its model ids. Missing/constrained provider -> tell Mattia, never swap silently.
- **Project lookup (avoid repeating 26 KB `t3_project_list`):** check `cached-ids` from `preflight-snapshot.sh` (`~/.t3/private/<repo>/ids.json`) first. Only if absent, call `t3_project_list({ environmentId })` once (match `repositoryIdentity.canonicalKey`, else folder name) and save `{"remoteProjectId":"<id>","remoteRoot":"<path>"}` into `~/.t3/private/<repo>/ids.json` so future sessions and handoffs skip `t3_project_list`.
- Repo not on remote yet: on Mattia's yes, seed over SSH (never from GitHub): `git init -b <defaultBranch> <root>`, sync (`land.sh sync`), `git -C <root> merge --ff-only local/<defaultBranch>`, `git remote add origin <origin url>`, then `t3_project_create` with `environmentId`, and cache the returned `projectId`.
- Every remote `t3_thread_launch` passes `environmentId`, `projectId`, `runtimeMode: "full-access"`, and an **explicit `modelSelection`** (remote projects often have no default model). Use `scratch: true` for repo-less work; use `delegate_task` with `target.environmentId` for short parented checks.
- Every T3 call targeting a remote thread (`read`, `list`, `wait`, `send`, `pending_request`, `settle`) carries `environmentId` (`t3_thread_list` also needs `projectId`).

## Before each launch (one bundled check)

Code and files move over SSH (`<ssh>` and `<root>` from `~/.t3/machines.md`), never through origin. Any failure -> stop and tell Mattia.

1. **Bundled sync + clean check + mstack pull + guard check (one command):**
   ```bash
   bash ~/.claude/skills/tracer/scripts/land.sh prep-remote "<repo root>" "<ssh>" "<remote root>" "<remote mstack root>" [<branch>]
   ```
   - Rejects if `local/<branch>` diverged (never force) or if remote main checkout has tracked changes (Mattia resolves, never stash/reset) or if mstack pull fails.
   - Prints `guard=ok` or `guard=MISSING` (tell Mattia before launching a Claude worker if missing; Codex/OpenCode/Grok/Gemini Neon have no guard on any machine).
   - If `lockfile=changed` when syncing the real default branch, fast-forward remote main checkout (`git -C <root> merge --ff-only local/<defaultBranch>`, clean only; never onto feature/epic branches) and run the frozen install there so workers reuse it.
2. **First-time/changed project setup on remote:**
   - Machine-specific worker rules and `mise` pin live in `~/.t3/worktrees/<repo>/CLAUDE.md` and `mise.toml` (trusted once) so tracked repo docs stay clean. Ensure `t3code.service` PATH puts `~/.local/share/mise/shims` before `/usr/bin` (if not, tell Mattia).
   - Copy private notes and any big task's handoff file into `~/.t3/private/<repo>/` there (one-way; lessons go to Traccia).
   - Unless private notes forbid sending `.env` files to the remote, copy untracked `.env*` files via `tar` over SSH and verify each is ignored (`git -C <root> check-ignore -q <path>`, else add to `.git/info/exclude`). Never print secrets.

## Remote workers & Linux-hosted sub-tracers

- **Remote workers:** same brief (`workers.md`) + machine label + your thread id + **this (Windows) machine's `environmentId`** (top level of `t3_environment_links`) so reports route back + `~/.t3/private/<repo>/` for private notes. Workspace strategy: `{"type":"worktree","baseRef":"local/<defaultBranch>","branch":"<branch>","startFromOrigin":false}`.
- **Seeding a remote worktree:** get actual path from `t3_worktree_list({ environmentId })`, run `ssh <ssh> "bash -s -- $(printf '%q' "$path")" < ~/.claude/skills/tracer/scripts/seed-worktree.sh` as its own command, check exit status, and verify `tracer-seed` over SSH.
- **Linux-hosted Sub-Tracers (recommended for pure-code epics):** when an epic needs no Windows VPN or Windows-only client data and the Linux machine is approved for the session, propose launching the sub-tracer itself **on the Linux machine** (`environmentId` + `projectId`, `baseRef: "local/<defaultBranch>"`). Its workers, merges, and fast test suites stay local on Linux with zero per-ticket SSH chatter; it reports once at the end, and Windows main Tracer fetches the finished epic branch once (`subtracer.md`).
- **Tracker:** use Traccia if configured on that machine (`~/.t3/machines.md`); otherwise state no tracker calls in the brief and record for it.
- **Rebase / conflicts / heartbeat:** sync `local/<defaultBranch>` first; worker rebases onto it (or resolve in its worktree over SSH); heartbeat checks git over SSH (`heartbeat.md`).

## Bringing work back & cleanup

- Remote workers and Linux sub-tracers never push to origin.
- Fetch into a remote-tracking ref, never a local branch (`land.sh merge` with `<ssh> <root> <label>` fetches, checks SHA, runs `leak-check.sh`, merges, and deletes the ref for you; for pre-merge inspection, `git fetch <ssh>:<root> +<branch>:refs/remotes/<label>/<branch>`).
- Remove merged remote worktrees via `remove-worktree.sh` over SSH (`merge.md`, Clean up). Remove merged `local/<epic>` helper refs via `land.sh drop-remote-ref <repo root> <ssh> <root> local/<branch> local/<defaultBranch>` (no origin-delete approval needed).
- Leave no background server/watcher running there unless Mattia asked or a preview awaits his look (`remote-previews.md`). Always name the machine and output path/branch/URL when reporting.
- Never move a client repo's source of truth to the linked machine (except during an explicitly approved live-mode session: `remote-previews.md`).
