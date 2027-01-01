# The Linux machine and the spare laptop

Read this file + `~/.t3/machines.md` the first time you place work on a linked machine, sync to it, or start a preview there (not during preflight).

The Linux machine is much faster for builds, test suites, Docker and databases; Windows has the MCP connectors, client data and Windows apps.

## Where work runs (your call, no per-session question)

Tests and builds run in the fastest place that can do them: the Linux machine, else a cloud worker (`cloud.md`) when the project has an environment, else WSL, and Windows last. A preference, not a ban: Windows apps, client VPNs and local client data stay on Windows, and a project's private notes can be stricter.

When `t3_environment_links` shows it reachable and `~/.t3/machines.md` lists it:
- **On the Linux machine:** code workers, sub-tracers for epics with no Windows-only needs (`subtracer.md`), builds, full suites, Docker/DB tests, E2E, and the review of a branch that lives there.
- **On Windows:** the Tracer, merges, pushes, Windows apps and their final checks, and anything needing a client VPN, client data, production credentials or MCP connectors that only Windows has (private notes say which). A Windows worker still sends its heavy commands to the Linux machine with `remote-run.sh`: put the `Linux machine:` line in its brief (`workers.md`, Brief).
- Unreachable, expired or not in `machines.md`: workers stay on Windows, and heavy commands (full suites, builds, DB tests) go to WSL on this laptop instead: `remote-run.sh run wsl '<wsl root>' <command...>` (quote the root so Git Bash keeps the `~`; the WSL clone and its root are in `machines.md`, WSL section). Once per session, first update mstack there (command in `machines.md`). No WSL clone of the repo: run on Windows and propose one to Mattia. Say which machine once in the work map. Never work around it otherwise.
- Note the machine for every task in the work map and on the issue.
- **You run on the Linux machine yourself:** it is your local machine, so its work needs no sync. Windows gets only what needs Windows.

### The spare laptop

A small extra (`machines.md` says which machine is the spare laptop): a little help when it is reachable, and the plan must hold without it. Launch, sync and clean up as for the Linux machine.
- **Good for:** small coding tasks, type checks, builds, small test files, long work in away mode. Up to 4 workers.
- **Keep on a faster machine:** final checks before a merge, urgent or heavy work, and anything that needs client secrets or `.env` files (skip the `.env*` copy of Session setup).
- **One full test suite at a time** there, under the machine lock (`env-rules.md`). A test that fails only on its time limit counts as a failure once it also fails on a faster machine.

**Places that are off:** an unreachable spare laptop, or a project with no cloud environment, is not part of this session. Plan with the others and leave it out of what you tell Mattia.

## Session setup (once)

- `orchestrator_capabilities({ environmentId, search })` once before the first launch there, `search` narrowed to the model you launch; keep its model ids. Missing/constrained provider: tell Mattia, never swap silently.
- **Project id:** check `cached-ids` from `preflight-snapshot.sh` (`~/.t3/private/<repo>/ids.json`) first. Only if absent, call `t3_project_list({ environmentId })` once (match `repositoryIdentity.canonicalKey`, else folder name) and save `{"remoteProjectId":"<id>","remoteRoot":"<path>"}` there.
- **Skills and guard:** mstack there pulls itself every 15 minutes; after pushing a skill change a worker needs now, run `ssh <ssh> git -C <mstack root> pull --ff-only`. Check the guard hook once: `ssh <ssh> grep -q guard-destructive .claude/settings.json` (missing: tell Mattia before launching a Claude worker; Codex/OpenCode/Grok/Gemini Neon have no guard on any machine).
- **Repo not there yet:** on Mattia's yes, create it over SSH (never from GitHub): `git init -b <defaultBranch> <root>`, `land.sh sync`, `git -C <root> merge --ff-only local/<defaultBranch>`, `git remote add origin <origin url>`, then `t3_project_create` with `environmentId`, and cache the returned `projectId`.
- **First time for a project:** machine-specific worker rules and the `mise` pin live in `~/.t3/worktrees/<repo>/CLAUDE.md` and `mise.toml` there (trusted once); `t3code.service`'s PATH must put `~/.local/share/mise/shims` before `/usr/bin` (if not, tell Mattia). Copy private notes and handoff briefs into `~/.t3/private/<repo>/` there (one-way). Unless private notes forbid it, copy untracked `.env*` files into the main checkout there via `tar` over SSH and verify each is ignored (`git -C <root> check-ignore -q <path>`, else add to `.git/info/exclude`). Never print secrets.

## Before each launch

Code moves over SSH, never through origin. Any failure: stop and tell Mattia.
1. `bash ~/.claude/skills/tracer/scripts/land.sh sync "<repo root>" "<ssh>" "<remote root>"` (a rejection means `local/<defaultBranch>` there moved: ask, never force).
2. If a lockfile changed since the last sync, fast-forward the main checkout there (`git -C <root> merge --ff-only local/<defaultBranch>`, only when its tracked tree is clean; never onto feature/epic branches) and run its frozen install, so worker seeds copy current dependencies.
- Check reachability again (`t3_environment_links`) right before each launch; never reuse an `environmentId` across sessions.
3. Launch with `environmentId`, `projectId`, and an explicit `modelSelection` (projects there often have no default model), workspace `{"type":"worktree","baseRef":"local/<defaultBranch>","branch":"<branch>","startFromOrigin":false}`. Omit `runtimeMode` to inherit permissions. The brief adds this (Windows) machine's `environmentId` (top level of `t3_environment_links`) so the report routes back, and `~/.t3/private/<repo>/` for private notes. Every later T3 call on that thread carries `environmentId` (`t3_thread_list` also `projectId`). Short parented checks: `delegate_task` with `target.environmentId`.
- **Rebase notices:** sync `local/<defaultBranch>` first; the worker rebases onto it.

## Bringing work back & cleanup

- Merge with `land.sh merge ... <ssh> <root> <label>` (`merge.md`, Merge). For inspection before merge: `git fetch <ssh>:<root> +<branch>:refs/remotes/<label>/<branch>`.
- **Cleanup** (after `merge.md`, Clean up steps 1-2): sync first (`land.sh sync`, so `local/<defaultBranch>` holds the merge), then remove a merged worker worktree with `ssh <ssh> bash -s -- <root> <path> <branch> local/<defaultBranch> < ~/.claude/skills/tracer/scripts/remove-worktree.sh`. A task whose worker used `remote-run.sh` also gets `bash ~/.claude/skills/tracer/scripts/remote-run.sh clean <ssh> <remote root> <branch>`. Remove merged `local/<epic>` helper refs with `land.sh drop-remote-ref <repo root> <ssh> <root> local/<branch> local/<defaultBranch>`.
- Leave no background server or watcher running there unless Mattia asked or a preview awaits his look. Always name the machine and the output path/branch/URL when reporting.
- Never move a client repo's source of truth to the Linux machine.

## Previews for Mattia

- Serve from its own detached worktree there (`git worktree add --detach ~/.t3/worktrees/<repo>/preview-<what> <ref>`), never from the main checkout; remove it when the preview stops.
- Bind the dev server to the tailnet IP only (`tailscale ip -4` there), never `0.0.0.0`. Link: `http://<tailscale name>:<port>`. Use `tailscale serve` (https) only when the app needs a secure origin, and say so.
- Allow the tailscale hostname in Host-header checks (Vite `server.allowedHosts`, Next.js `allowedDevOrigins`) and point the web app's API URL at it, with that origin allowed in API CORS, via untracked config where possible (else name the one-line change in the report without committing it).
- Before handing him the link: `curl` it from Windows, then have a worker check page render + data load with `agent-browser` (a worker on the same machine pins the tailnet IP with `curl --resolve` / `agent-browser --host-resolver-rules`).
- A worker asked for a preview leaves it running past its turn and reports its PID; stop it by PID (plus `tailscale serve`) when settling that thread. After a merge that adds a migration, migrating the preview's shared DB is a migration on shared data: ask Mattia first.
