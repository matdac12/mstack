# Remote previews & live mode

Read this file only when starting a tailnet preview or an approved live-mode visual iteration session on a linked machine.

## Previews

- Run a preview from its own detached worktree on the linked machine (`git worktree add --detach ~/.t3/worktrees/<repo>/preview-<what> <ref>`), never from the main checkout (cleanup fast-forwards main and hot-reloads under Mattia's hand check). Remove that worktree when the preview stops. Live mode (below) is the one exception.
- After a merge adding a migration, migrating the preview's shared DB is a migration on shared data: ask Mattia first.
- Bind the dev server to the tailnet IP only (`tailscale ip -4` there), never `0.0.0.0` (which exposes it to the LAN). Link: `http://<tailscale name>:<port>` (`~/.t3/machines.md`).
- Plain `http` by default; use `tailscale serve` (`https`) only when the app requires a secure origin (login redirects, clipboard, camera, service workers), and note it in the report.
- Allow the tailscale hostname in Host-header checks (Vite `server.allowedHosts`, Next.js `allowedDevOrigins`) via untracked config where possible, else name the one-line change in the report without committing it.
- Web + API: the page runs in Mattia's laptop browser (`localhost` is Windows). Point the API URL at the tailscale hostname in the same untracked config and allow that origin in API CORS.
- **Verify before handing the link to Mattia:** `curl` it from Windows (real tailnet check), then have a worker verify page render + data load in `agent-browser` (~30s; a worker on the same machine pins the tailnet IP with `curl --resolve` / `agent-browser --host-resolver-rules` since the tailnet name resolves to loopback there).
- Design visual companions on a linked machine serve over the tailnet the same way.
- A worker asked for a preview leaves it running past its turn (exempt its brief from the no-background-job rule) and reports its PID. Stop the preview by PID (plus `tailscale serve`) when settling that thread.

## Live mode

Only on Mattia's explicit yes — for quick visual iteration on a running preview ("quick iteration in live mode?"). Never in away mode.
- **Start:** no other worker on that repo, both checkouts clean. Sync (`land.sh sync`), then `git -C <root> merge --ff-only local/<defaultBranch>` there (divergence -> stop and ask). Windows `<defaultBranch>` takes no commits until the end.
- One preview served from that checkout. Workers edit and commit directly there (overriding worktree/branch rules). Usually one worker; two only on disjoint files committing by path.
- Mattia checks live; no per-task merge.
- **End:** fetch remote `<defaultBranch>` into `refs/remotes/<label>/<defaultBranch>`, review the diff since start, fast-forward local `<defaultBranch>`, verify the build, and push on Mattia's yes.
