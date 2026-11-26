# Remote machines

Linked T3 environments are Mattia's other machines. A reachable Linux build machine is the **default recommendation** for development (coding workers, builds, `npm ci`, full test suites, Docker and throwaway Postgres containers, E2E runs, big refactors) so work stays off Windows whenever possible. Planning, review, merge and every push to origin stay with you, here, along with tasks that need Windows-only apps or local-only resources (MCPs, `.env` secrets, production DB or client data that the project's private notes keep on Windows). What each machine is good at, its SSH target and where its repos live: `~/.t3/machines.md`, private and local. Its names (labels, host names, `local/<defaultBranch>`), local setup and personal skills stay out of every tracked file (`CLAUDE.md`, `AGENTS.md`, `README.md`, `docs/**`), commit message and tracker issue text: they mean nothing to anyone else. merge.md's leak check catches the host names.

## When

Recommend the reachable Linux build machine by default for:
- Coding workers, refactors, full builds, test suites, CI-style and Docker runs, E2E runs, dependency-heavy installs.
- Reproducing a bug Mattia only sees on that machine.
- A dev server running somewhere Mattia can open a URL for a hand check (unless the hand check needs real client data that stays on Windows; then code and tests run on Linux and the hand check runs here after fetch/merge).

Keep on Windows only: orchestration, Windows-specific apps, and tasks that directly read or write resources kept only on Windows (such as production credentials, `.env` secrets, client data in `experiments/`, or Windows-only MCPs). A hand check without restricted client data never keeps work off a linked machine: the preview reaches Mattia as a tailnet link (Previews).

## Checking it

- Preflight calls `t3_environment_links` once and keeps label → `environmentId`. Check again, silently, right before each launch or proposal.
- Resolve a machine by its label every session. Never hardcode or save an id: re-linking changes it.
- Not `reachable` (expired, unreachable), or no SSH target in machines.md: say nothing, propose nothing, run the work here. Never work around it.

## Proposing

- **At his desk:** before the first spawn, propose running the session's development workers on the reachable Linux machine in one line ("The Linux box is reachable; run the coding and test workers there and keep merges/hand checks here?"). Once Mattia says yes (or states his split for the session, such as "develop on Linux, visual check here"), record it as a tracker comment: **it holds for the rest of the session and passes to every sub-tracer you launch**, so you do not re-ask per ticket.
- Name in the same line anything in the way: a provider you would pick is missing there, or the repo is not cloned there yet (offer to clone it).
- **Away mode:** you decide (defaulting to the reachable Linux build machine for code, builds and tests), and your summary says what ran where. Anything in the way is parked (SKILL.md, Away mode).
- Never anything silently: a failed launch or sync, a missing provider, a machine that drops mid-task. Tell Mattia; he fixes it.

## Reaching it

- That machine has its own logins and provider list. Before the first launch there, call `orchestrator_capabilities({ environmentId })` once and keep its model ids. A provider absent or listed with a constraint (not authenticated, disabled) is missing: tell Mattia. Never swap the model yourself.
- The guard hook protects Claude workers there only if that machine's `~/.claude/settings.json` runs mstack's `hooks/guard-destructive.js` (machines.md says how). Before the first launch, check it over SSH (`grep -c guard-destructive ~/.claude/settings.json`); missing: tell Mattia before launching. Codex, OpenCode, Grok and Gemini Neon workers have no guard on any machine.
- Models: the workers.md table and choosing rules. `instanceId` is that machine's `providerInstanceId`.
- Project: find it with `t3_project_list({ environmentId })`, matching `repositoryIdentity.canonicalKey` (paths differ between machines), else the `workspaceRoot` folder name: a just-created project has no identity yet. Its `workspaceRoot` is the remote checkout. Not there: on Mattia's yes, seed it over SSH, never from GitHub: `git init -b <defaultBranch> <root>` there, sync (Before each launch, step 1), `git -C <root> merge --ff-only local/<defaultBranch>` and `git remote add origin <your origin url>` there, then `t3_project_create` with the same `environmentId`, and keep the `projectId` it returns.
- A thread Mattia sees: `t3_thread_launch` with `environmentId`, the project's `projectId`, `runtimeMode: "full-access"` and always an explicit `modelSelection`. A project there may have no default model, and the launch then fails with "the project has no default model".
- Work with no repo: `scratch: true`.
- Short parented jobs you consume yourself (one build, one test run, a repro): `delegate_task` with `target.environmentId`.
- Every T3 call about a remote thread (read, list, wait, send, pending requests, settle) carries that machine's `environmentId`; without it the call looks here. `t3_thread_list` there also needs the `projectId`. `t3_project_list` is unfiltered and large: look the project up once and keep its id. The work map names the machine per task.

## Before each launch

Code and files move over SSH (`<ssh>` and `<root>`: machines.md and the project's `workspaceRoot`), never through origin. Any step failing: stop and tell Mattia.
1. Sync your `<defaultBranch>`, as its own command: `bash ~/.claude/skills/tracer/scripts/land.sh sync <repo root> <ssh> <root> [<branch>]` (a `git push` to `local/<branch>` there, never forced; `<branch>` defaults to `TRACER_DEFAULT`, else `<defaultBranch>`). This is a sync, not a publish: no yes needed, unpushed commits included. Rejected: something moved `local/<branch>` there; stop and ask Mattia. When syncing the repo's real default branch and the sync brought a lockfile change, fast-forward that machine's main checkout (`merge --ff-only local/<defaultBranch>`, only if clean; never onto a feature or epic branch) and run the frozen install there (`npm ci` in the root or `frontend/`), so its workers can reuse it. That checkout must stay clean (workers use worktrees): `git -C <root> status --porcelain --untracked-files=no` empty before every launch; a dirty one is Mattia's to resolve, never yours to stash or reset.
2. Private notes and worktree defaults: place the machine-specific worker rules (privacy rules, toolchain prefix such as `mise exec --`, no-secrets rule) in `~/.t3/worktrees/<repo>/CLAUDE.md` on that machine, and any `mise` toolchain/venv pin in `~/.t3/worktrees/<repo>/mise.toml`, trusted once with `mise trust ~/.t3/worktrees/<repo>/mise.toml`. Because they sit in the parent folder of every worktree for `<repo>`, Claude Code and `mise` load them automatically at turn 0 in every worktree, while the repo's tracked `CLAUDE.md` stays completely free of machine names, local setup and personal skills. Check once that the machine's service puts its toolchain first, so a worker's bare `node`/`python` is the project's pin and `mise exec --` is only needed outside a repo: `tr '\0' '\n' < /proc/$(systemctl --user show -p MainPID --value t3code.service)/environ | grep '^PATH='` must list `~/.local/share/mise/shims` before `/usr/bin`; if not, that is a unit change plus a service restart, so tell Mattia. Also copy the project's private notes (SKILL.md, Preflight 5) and any big task's handoff file (handoff.md) into `~/.t3/private/<repo>/` there, and name that path in the launch pointer. One-way: lessons go to the tracker, not into the copy.
3. Env files: unless the project's private notes forbid sending `.env` files to that machine (client repos where secrets stay on Windows), copy the repo's untracked `.env*` files into `<root>` at the same relative paths (`git ls-files -oi --exclude-standard --directory | grep -E '(^|/)\.env[^/]*$'`, piped through `tar` over SSH). Then each must be ignored there: `git -C <root> check-ignore -q <path>`, else append the path to `<root>/.git/info/exclude`, so no worker commits it. Never print them. Other data (dumps, fixtures) only when Mattia asks for that task.
4. Skills: `git -C <mstack checkout there> pull --ff-only` (machines.md gives the path), so `worker-rules.md`, the scripts and the guard match yours. A failed pull: tell Mattia.

## Still a worker

- Same brief (workers.md, Brief), same fixed report. The brief names the machine (worker-rules.md keeps that name out of everything committed), gives your thread id plus this machine's `environmentId` (top level of `t3_environment_links`) so the report reaches you, and points to `~/.t3/private/<repo>/` for private notes. Use workers.md's launch-and-seed recipe with the linked environment's actual worktree path in `path`. Run `ssh <ssh> "bash -s -- $(printf '%q' "$path")" < ~/.claude/skills/tracer/scripts/seed-worktree.sh` as its own command. Check its exit status, then verify `tracer-seed` in that worktree's Git directory over SSH, as in the local recipe. If its report send fails, it posts the report as its last message with the exact error: read it there, and tell Mattia the error.
- Tracker: the session's tracker, if that agent has it on that machine (machines.md); otherwise its brief says no tracker calls, and you record for it.
- One worktree per issue in that machine's checkout, branch named as here (trackers.md; a client repo names it by the change): `{"type":"worktree","baseRef":"local/<defaultBranch>","branch":"<branch>","startFromOrigin":false}`. It owns its files, never merges, never publishes.
- Rebase notices and merge conflicts (merge.md, step 3): sync `local/<defaultBranch>` first; the worker rebases onto it, or you resolve in its worktree there over SSH against `local/<defaultBranch>`. Then fetch again.
- Heartbeat: as for a local worker, with git run over SSH (workers.md, Heartbeat).

## Bringing work back

- A remote worker never pushes to origin. It commits on its branch and reports.
- Fetch it into its own ref, never onto a local branch: `git fetch <ssh>:<root> +<branch>:refs/remotes/<label>/<branch>`. Check it matches the reported SHA, then review and merge from that ref (merge.md; `land.sh merge` with the remote arguments fetches, checks and deletes the ref for you).
- At cleanup, remove its worktree and branch on that machine with the cleanup script over SSH (merge.md, Clean up). When a sub-tracer's epic or helper `local/<branch>` ref on that machine has been merged into `local/<defaultBranch>`, remove it with `bash ~/.claude/skills/tracer/scripts/land.sh drop-remote-ref <repo root> <ssh> <root> local/<branch> local/<defaultBranch>`. merge.md's "Mattia's OK" for branches on origin does not apply here.

## Previews

- A preview runs from its own detached worktree on that machine (`git worktree add --detach ~/.t3/worktrees/<repo>/preview-<what> <ref>`), never from a main checkout: cleanup fast-forwards the main checkout, and new code would hot-reload under Mattia's hand check. Remove that worktree when the preview stops. Live mode (below) is the one exception.
- After a merge that adds a migration, the preview's database lacks it. Migrating it is a migration on shared data: ask Mattia first.
- The dev server listens on the tailnet address only (`tailscale ip -4` there), not `0.0.0.0`, which also exposes it to the home network. The link is `http://<tailscale name>:<port>`; machines.md gives the name.
- Plain http by default. Use `tailscale serve` (https) only when the app needs a secure origin (login redirects, clipboard, camera, service workers), and say so in the report.
- A dev server that checks the Host header must allow the tailscale name: Vite `server.allowedHosts`, Next.js `allowedDevOrigins`. Use an untracked config where the tool allows one; otherwise name the one-line change in the report instead of committing it.
- Web plus API: the page runs in Mattia's browser, where `localhost` is his laptop. Point the API URL at the tailscale name too, in the same untracked config, and allow that origin in the API's CORS.
- Before you hand Mattia the link, open it from here (`curl`): that is the real tailnet test. Then have a worker load it in a real browser (agent-browser, about 30 seconds: the page renders and its data loads). A worker on that same machine pins the tailnet IP (`curl --resolve`, agent-browser `--host-resolver-rules`): there the tailnet name resolves to loopback. Only then send it.
- A design thread there keeps its visual companion: served on the tailnet address the same way, and the thread gives Mattia the link.
- A worker asked for a preview leaves it running past its turn (its brief exempts it from the no-background-job rule) and reports its PID. It stays up while the hand check is owed. When you settle that thread (merge.md, Settle), stop the preview by that PID, `tailscale serve` included.

## Live mode

Only on Mattia's yes. For a session of small visual tweaks on a running preview, ask once: "quick iteration in live mode?" Otherwise the normal flow. Never in away mode: live mode exists for him to watch.
- Start: no other worker on that repo, both checkouts clean. Sync, then `git -C <root> merge --ff-only local/<defaultBranch>` there; a divergence means stop and ask. Your `<defaultBranch>` takes no commits until the end.
- One preview, served from that checkout. Workers edit and commit there directly; this overrides the brief's worktree and branch lines. Usually one worker; two only on disjoint files, each committing only its own files by path.
- Mattia checks live; there is no per-task merge.
- End: fetch that `<defaultBranch>` into `refs/remotes/<label>/<defaultBranch>`, review the diff since the start, fast-forward yours to it, verify the build here, push on his yes.

## Never

- SKILL.md's hard rules apply on that machine too.
- Move a client repo's source of truth to that machine, except for a live mode session Mattia said yes to.

## Reporting and hygiene

- When you report, name the machine in one clause and say where the output lives: a path there, a branch there, or a URL.
- Scratch threads land under that machine's "No project" scratch root. Settle remote threads when done (merge.md, Settle).
- Leave no server or watcher running there unless Mattia asked for it or a preview still waits for his look (Previews).
