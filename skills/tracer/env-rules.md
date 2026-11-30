# Environment rules: dependencies, Windows / Git Bash, shared machine

Read this file when handling dependency installs, Windows/Git Bash commands, or shared-machine locks.

## Dependencies (first thread of a task)

The worker runs `seed-worktree.sh` first (`worker-rules.md`) and installs only what its `tracer-seed` note leaves to it:
- **Link-based or location-bound, known tool** (pnpm, bun, yarn berry, uv): never copied. The seed runs the tool's frozen install from its global cache (`pnpm install --frozen-lockfile --prefer-offline`, `bun install --frozen-lockfile`, `yarn install --immutable`, `uv sync --frozen`). pnpm's `node_modules` is junctions into the checkout that installed it, so a copy is slow and points back at main.
- **Copyable, same lockfile** (npm, yarn classic, composer; byte-identical to main checkout, and main has the installed directory): bulk-copy (`node_modules`, `vendor`) with `robocopy /E /MT:16` on Windows or `cp -a` elsewhere (never a junction or symlink, which lets one worker corrupt main/peers), then run offline verify. Failed verify removes the copy. Default verify is the ecosystem's own (`npm ls`; on Windows `npm install --prefer-offline --no-audit --no-fund` to relink workspace junctions copied by robocopy), overridden by `git config tracer.depsVerify` from private notes.
- **Anything else** (Rust `target`, other baked-path directories, different lockfile, no install in main, unfamiliar ecosystem, a seed install that failed): worker runs the normal install once with cache/offline flags (`--prefer-offline`, ...).
- An install that only rewrites lockfile metadata (`libc` fields, peer flags across npm versions) is not a change: restore the lockfile. Keep Node/npm aligned across machines (`~/.t3/machines.md`).
- Later threads in the same worktree install nothing unless the lockfile changed.

## Windows / Git Bash (you and the workers)

- Use `git -C <repo>` instead of `cd` in compound commands so your shell cwd does not drift.
- `robocopy` from Git Bash: prefix `MSYS_NO_PATHCONV=1` and pass Windows paths (`$(cygpath -w <path>)`); `/c/...` paths fail with exit 16.
- PowerShell from bash: wrap in single quotes so bash does not expand `$env:...`; build paths with `Join-Path $env:APPDATA ...`.
- **Commands handed to Mattia on Windows:** his terminal is PowerShell, not Git Bash. Write valid PowerShell: `$HOME` instead of unquoted `~` (`& "$env:ProgramFiles\Git\bin\bash.exe" "$HOME/.claude/skills/tracer/scripts/cleanup-task.sh" ...`), `taskkill /T /F /PID <pid>` with single slashes (never `//T //F`), and `$root = "..."` instead of `ROOT="..."`.
- **Wildcards:** `settings.json.*` also matches `settings.json` (trailing `.*` matches empty extension). Always list exact matches before deleting, or name each file.
- **Running app locks its exe:** release builds into the same target fail at final copy (`Access denied, os error 5`), which `| tail` can hide. Stop the app, build, restart, check exe timestamp.
- Denied `rm` or blocked command: never retry the same thing; ask Mattia.

## Shared machine

Workers share Mattia's laptop, often while he is using it.
- **One machine lock**, granted by you to one worker at a time: timed runs, anything stopping/swapping/driving his apps, GUI tests. Grant by message (`steer`); workers wait instead of polling. While a timed run holds it, run no other builds. `AGENTS.md` may name a lock file.
- Stop only processes you started, by PID or process tree (`taskkill /T /PID <pid>`); never by image name (`node`, `cargo`).
- Throwaway test containers (e.g., Postgres) and test servers must bind a unique or ephemeral loopback port (`127.0.0.1:0`) and unique container name, and be removed when finished.
- Synthetic keystrokes/clicks go only to the test app's own window, never whatever has focus.
- With peer workers active, throttle test runners (`--maxWorkers=4` for vitest/jest).
- Swapping his running app: verify which exe runs first, back up settings and restore byte-identical, restart his normal app from its shortcut, report final machine state truthfully.
- **Away mode** frees the laptop for full CPU, parallel builds, stopping/restarting apps without asking, and real-input GUI tests. The timed-run lock, own-process kill rule, and settings restore still apply.
