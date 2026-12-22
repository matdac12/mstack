# Readiness, worktrees, task kinds

Read this file when classifying a task, picking an implementing skill, or launching a scout.

## 1. Readiness & read-only scouts

Before choosing a kind, judge the task and tell Mattia the bucket in one line:
- **Ready:** clear outcome, bounded scope, nameable files, no decision needed from him -> Implement, Fix, Operational/Release, or Investigate.
- **Needs discussion:** several approaches, product/design decisions, unclear scope, needs a spec -> a **Design thread** with him in it (`guides.md`).
- **Needs triage:** vague, old, duplicate, or maybe already done -> check the evidence (below), then recommend (do it, backlog + promotion trigger, or drop) and decide with Mattia here.

Unsure between ready and discussion: state which you lean to and why, and let him choose.

**Quick lookups.** For readiness and triage, use a targeted search or read a short excerpt yourself when it can answer the question. For example, list a helper's importers or check whether a route exists. Keep output small and stop once you have the evidence.

**Broader investigation.** When you need to trace behavior across several files or sift through many matches, launch a read-only scout. If a quick lookup grows into this, pass along what you already found. Use `Agent` or `delegate_task` on `claude-haiku-5-5` at `low`/`medium`, or a native read-only subagent. No approval needed; never for edits or reviews. Its return contract, 5 lines:
1. `State:` exists | partially done | missing (with exact `file:line` evidence)
2. `Owns:` files to touch + actual importers (from grep, not folder guesses)
3. `Risks/constraints:` 1 line (shared hot paths, migrations, test harness)
4. `Bucket:` Ready | Needs discussion | Backlog/Drop (1-line reason)
5. `Unknowns:` anything only Mattia or a deeper check can settle

An issue another thread created or edited in the last few minutes: confirm its text with Mattia in one line before spawning.

## 2. One worktree per task

A task = one issue = one branch = **one worktree**. Its threads (design -> execution -> review fix) run in it sequentially so specs, plans and dependencies stay intact.
- First thread creates it: `workspaceStrategy {"type":"worktree","baseRef":"<defaultBranch>","branch":"<branch>","startFromOrigin":false}` (named per `trackers.md`; a client repo names it by the change, no issue key; on the Linux machine `baseRef` is `local/<defaultBranch>`: `remote.md`). Record path, branch and machine on the issue. The first thread seeds it itself.
- Later threads: `{"type":"existing_worktree","worktreePath":"<path>","branch":"<branch>"}` (path from `t3_worktree_list`, never guessed).
- **One active thread per worktree.** Confirm the previous thread is idle and committed before starting the next.
- **Resuming existing work:** `git fetch origin` and compare local vs remote branch before briefing. Branch exists without a worktree: attach a worktree to it; never silently pick a new branch name.
- Every writing thread gets a worktree. `{"type":"root"}` is only for read-only threads (Investigate, Review of another branch, Q&A, read-only Guide).

## 3. Kinds

State the kind to Mattia in a word.

| Kind | Driven by | Output |
| --- | --- | --- |
| Design (brainstorm -> spec -> plan) | Mattia, in the thread (`guides.md`) | spec and plan, committed |
| Execute a plan | the worker | code, committed |
| Implement (small, clear) | the worker | code, committed |
| Fix / debug | the worker | fix, reproduced red first, committed |
| Review | the reviewer, in its own thread (`merge.md`) | findings in its thread, SHA-pinned verdict to you, no edits |
| Investigate | the worker | findings report, read-only; actionable findings become issues |
| Operational / Release | worker + Mattia approval gates (`guides.md`) | executed runbook, verified checks, short summary |
| Guide (interview or hand check) | Mattia, in the thread (`guides.md`) | decisions committed, or results by check and preview version |

**User-only skills** (`disable-model-invocation: true`: `implement`, `grill-with-docs`, `grill-me`, `to-spec`, `to-tickets`, `wayfinder`) reject the `Skill` tool. Put the slash command on line 1 of the launch message (`/implement TRC-42`, `/grill-with-docs`), then the brief/pointer. If a thread needs one later or it failed to load, the worker asks Mattia to type `/<skill>` (or reports blocked if he is not in the thread); never approximate it by hand.

**Which skill implements (required on `Skill:` for every code brief):**

| The worker is handed | Skill (its own review) |
| --- | --- |
| Committed plan (superpowers design) | `superpowers:executing-plans` (native) or `superpowers:subagent-driven-development` (reviews each task); **Mattia picks each time**; away mode: native |
| Spec + tickets, no plan (Matt Pocock design or spec alone) | `/implement <ticket>` (line 1; runs `tdd` + `code-review`) |
| Small, clear task with no spec or plan, or a bug | `none`: the brief gives the goal and the proof, `worker-rules.md` (Code work) the rest |
| Visual tweak, CSS only | `frontend-design` alone (verified by screenshot or hand check) |
| A bug kind found twice, with both fixes (`close-the-day`, Quick retro) | `pulizia-codice`, One class mode |

Domain skills (`frontend-design`) stack on top of the table's choice, never replace it. Never use `implement-spec`. A plan runs in a fresh thread in the design worktree, unsplit unless Mattia asks; an Implement that turns out bigger or ambiguous goes back to Design; a Fix brief gives symptom + repro and gets back the root cause + a `Red first` reproduction (committed as a test only for a keep-list item: `worker-rules.md`, Code work).
