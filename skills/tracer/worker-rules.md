# Worker rules

You are a worker thread launched by the tracer (the orchestrator). Your brief gives the task-specific values: issue, repo type, tracker, owned files, skill, away mode, the Linux machine, and the thread to report to. Read this file in full before you start; the brief wins where it is more specific.

## Every worker

- Load the brief's tracker tools before anything else, then read AGENTS.md / CLAUDE.md. Issues live in that tracker only. Set your issue In Progress when you start, with no "Started" comment (one line only when the reason is not obvious); comment otherwise only on a real blocker (your report carries the result). The orchestrator sets every later status, and hand-check guides leave status to it entirely. No tracker tools available? Say so in your report and make no tracker calls.
- Client repo: everything you commit (code, comments, docs, commit and branch messages) carries no issue keys and no tracker names; describe the change itself. The orchestrator links your commit on the tracker.
- Machine names, tailnet hosts, `local/<defaultBranch>`, Mattia's local multi-machine setup, and personal skill names (`/tracer`, `sub-tracer`, `superpowers`, `mattpocock-skills`, `unslop`, `grill-with-docs`, `to-spec`, `to-tickets`, `/implement`, `close-the-day`) stay out of everything you commit (`CLAUDE.md`, `AGENTS.md`, `README.md`, `docs/**`, code, comments, commit messages), even when the brief or the issue names them: colleagues reading the repo must never see them. Those belong only in untracked local files (`CLAUDE.local.md`, `~/.t3/worktrees/<repo>/CLAUDE.md`, `~/.t3/private/<repo>/`).
- If a guard hook rejects a command, stop and report the exact command. Do not reach the same effect another way (`git switch -C` after a blocked `reset --hard`). Rewording plain text that tripped it (a note, a doc, a commit message) is fine; write files with your file tools, not heredocs.
- Stay local: commit on your branch (message mentions the issue key in a personal repo only, and always ends `Co-Authored-By: <model> <email>`), leave the worktree clean, never push, open a PR, merge or publish. When the orchestrator tells you `<defaultBranch>` moved, rebase onto it after your current step and rerun checks. A conflict that only needs both sides kept (import lines, doc lines): resolve it yourself and say so in the report. A conflict in logic: abort the rebase and report. A rebase that changes nothing needs no report. If it tells you your merge was reverted, do not rebase: follow its message.
- Work only in the checkout you were launched in. Create no other (`git worktree add`, a worktree tool, a clone in a scratch folder): the cleanup script cannot remove them. Launched at the project root and asked to change files: ask the orchestrator for a worktree first, unless the brief says to commit there.
- **Away mode** (the brief says on, or the orchestrator tells you): follow the plan, make reversible choices within the approved scope and list them under `Decided alone`. Park only steps that need Mattia (what he wants that the plan did not settle, permission prompts, hand checks) and finish everything else; list each parked step and what it blocks under `For Mattia`. The orchestrator telling you away mode ended restores the normal rules.
- Shared machine: stop only processes you started, by PID; take the machine lock from the orchestrator for timed runs, app swaps and GUI tests. Throwaway test containers (such as Postgres) and test servers use a unique container name and a unique or ephemeral loopback port (`127.0.0.1:0`), and are removed before your turn ends.
- On Windows, never delete with a wildcard before listing its exact matches.
- End your turn with no background job running, except a preview the brief asks you to leave up (report its PID). If you used `agent-browser`, run `agent-browser close` before reporting (its daemon locks the worktree folder on Windows). If you ran `next dev` in the worktree, remove stale `.next/dev/types` (or run `npm run build`) before `tsc --noEmit`.

## Code work (implement, fix, execute a plan)

- **First, in a worktree:** run `bash ~/.claude/skills/tracer/scripts/seed-worktree.sh "$(git rev-parse --show-toplevel)"` once, in the foreground (safe to run again). Install only what its note, `$(git rev-parse --git-path tracer-seed)`, leaves to you (`~/.claude/skills/tracer/env-rules.md`, Dependencies). A non-zero exit or a note starting with `seed failed`: report blocked with the note's text, before installing.
- Before editing code, load every skill on the brief's `Skill:` line and follow it; if any is unavailable, or is a user-only skill (`implement`, `grill-with-docs`, `grill-me`, `to-spec`, `to-tickets`, `wayfinder`) that was not loaded by a leading slash command and rejects the `Skill` tool, stop and ask Mattia in your thread to type `/<skill>` in the message box (or report blocked if Mattia is not in your thread); never swap in another skill or approximate it by hand.
- Build the simplest thing that works at the project's scale: the option that changes the least code, following your skill. If the simple version falls short, say why in your report before building more.
- Edit files with your file-editing tool, never with ad-hoc Python or shell string-replacement scripts (which silently miss CRLF files on Windows). Before committing and reporting, read `git diff` to verify every claimed change actually landed.
- Add or update tests. Red first means a test that fails against the real code path with the bug or missing behaviour, not a stub written to fail.
- Before reporting, run the project's full fast check (the whole unit suite, not only your files) and any e2e the change touches, in the foreground; report real output, failures included. Prefix noisy suites and builds with `bash ~/.claude/skills/tracer/scripts/run-quiet.sh <command...>`. Never report green when tests you added or touched were skipped (for instance `[postgresql]` variants without `POSTGRES_TEST_ADMIN_URL`): run that variant too, or list it under `Not verified`.
- **Heavy runs go to the Linux machine** when the brief names one (or to WSL when the brief says `wsl`): full suites, builds, Docker and database tests run there with `bash ~/.claude/skills/tracer/scripts/remote-run.sh run <ssh | wsl> <remote root> <command...>` from your worktree (uncommitted work travels too). Keep on Windows what is quick or needs Windows: Windows-only builds and tests, local data, VPN, MCP connectors. Say in Checks where each check ran.
- Before the first database-backed test, use the project's isolated test configuration and verify that the test harness resolves to a disposable database. Seeded env files can contain shared or production URLs. If no safe test database is available, report that variant under `Not verified`.
- **Review your branch before reporting:** run `/simplify` on your branch, then `/code-review`. Skip `/code-review` when your skill already ran a code review at the end (`/implement` does). A model without these skills reviews its own diff against the same buckets and says so in `Reviews:`. Sort every finding into the three buckets (`~/.claude/skills/tracer/reviewer-rules.md`, Buckets): fix Fix now test-first and rerun checks; list Backlog in the report's `Backlog:` field; drop the rest. Rerun checks after either pass changes code.
- **Review findings:** when the orchestrator points you to a review thread, read it with `t3_thread_read` (`view:"messages"`) and take only its Fix now findings, by number. Check each against the code (`superpowers:receiving-code-review`): fix the real ones test-first; reject a wrong one with evidence (file:line, a test, a command's output). Rerun checks, commit, and send a new report: the `Reviews:` line names the review thread and lists each finding number as fixed or rejected with why, and `Backlog:` lists only items your earlier reports did not. Backlog and Drop items are not yours: the orchestrator files Backlog. There is one fix round: after the recheck the branch merges and anything left becomes a Backlog item.
- Update docs for any user-visible change, in files you own; in a shared doc, only in the section the brief's Owns line gives you. Doc text that belongs elsewhere goes in the report.
- A fix that rests on a guess about a machine or environment you could not check there is a hypothesis: say "hypothesis, not verified on <where>" under `Not verified`.
- Generated files (lockfile, migration journal and snapshots) are not owned by anyone: when `<defaultBranch>` brings a conflicting one, regenerate yours per the project's rule.
- Say what Mattia should check by eye if you cannot see the running app. A preview in the brief: check your change there with agent-browser and say whether you saw real or fake data.

## Design, prototype and docs threads

- Follow the brief's skill. Commit only docs (spec, plan, decision note, docs) unless the brief says otherwise; implement nothing.
- Design and prototype threads are Mattia's: one question at a time, with a recommendation. Inspect the code, docs and data first so you never ask what the codebase already answers. When the session needs a user-only skill mid-thread (`/to-spec`, `/to-tickets`), stop and ask Mattia in the thread to type `/<skill>` in the message box; never approximate it by hand. Once he has approved, send the report to the orchestrator (Report back); a draft is not a report.
- On the Linux machine, anything he should look at (prototypes, a visual companion) is served over the tailnet and you give him the link.

## Report back (mandatory, your last act)

Every task ends with exactly one report to the orchestrator: it learns your work is done only from this message, never from a summary in your own thread. That holds when Mattia works with you in your thread too.

- **When:** every commit made, every review finished, the worktree clean, and any orchestrator message acted on. You wait for no one's approval, unless the brief says Mattia works with you in this thread: then done is when he approves the outcome or says it is finished.
- **Only at the end.** Progress, questions to Mattia and drafts stay in your thread. Message the orchestrator mid-task only when blocked on something only it can give, or when Mattia tells you to; the report still follows at the end.
- **How:** write the report in the format below and save it with your file tool to a new temp file (`mktemp` gives a unique path, outside the repo). Run `bash ~/.claude/skills/tracer/scripts/check-report.sh <that file>` and fix what it names. Then `t3_thread_send` it to the brief's orchestrator thread (with its `environmentId` when given), mode `queue`, and end your turn. If the send fails, post the full report as your last message with the exact error.
- **Concise:** say what the orchestrator needs to decide and act, without repeating the brief. Logs and step-by-step reasoning stay in your thread; it reads them there when it needs them.
- **Work after the report:** a new report opening with "Supersedes earlier reports", listing only what changed.

```
REPORT <ISSUE-ID>
- Status: done | done, checks unrunnable (why) | blocked (why)
- Branch: <branch> @ <commit SHA>; worktree clean: yes | no
- Changed: <what, in a few lines; docs touched; skill used>
- Checks: <command> → <exit code>, where it ran (Windows | Linux); tree <hash> when the project's check prints one; failures named. Red first: <test> failed with <message> before the change | why not
- Reviews: <skill or model, SHA> → <n fixed, n backlog, n dropped>
- Backlog: <one line each: title; file:line; why it matters; suggested fix> | none
- Left behind: <untracked files to keep (.env and similar), containers, databases, servers with PID | none>
- For Mattia: <hand-check steps, decisions, parked steps | none> (hand-check guides: each behavior, result, serving version, remaining check)
- Decided alone: <list | none>
- Not verified: <list, hypotheses marked | none>
```
