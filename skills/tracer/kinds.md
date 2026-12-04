# Readiness, worktrees, task kinds

Read this file when classifying a task, picking an implementing skill, launching a scout, or launching design, guide, release or review threads.

## 1. Readiness & read-only scouts

Before choosing a kind, judge the task and tell Mattia the bucket in one line:
- **Ready:** clear outcome, bounded scope, nameable files, no decision needed from him -> Implement, Fix, Review, Operational/Release, or Investigate.
- **Needs discussion:** several approaches, product/design decisions, unclear scope, needs a spec -> a **Design thread** with him in it.
- **Needs triage:** vague, old, duplicate, or maybe already done -> inspect via a **read-only scout** (below), no visible thread; then recommend (do it, backlog + promotion trigger, or drop) and decide with Mattia here.

Unsure between ready and discussion: state which you lean to and why, and let him choose.

**Scouts instead of reading code inline.** When readiness or triage needs grepping importers, checking whether behavior already exists, or reading several source files, launch a read-only scout (`workers.md`, Models; no approval needed) with this return contract:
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

**User-only skills** (`disable-model-invocation: true`: `implement`, `grill-with-docs`, `grill-me`, `to-spec`, `to-tickets`, `wayfinder`) reject the `Skill` tool. Put the slash command on line 1 of the launch message (`/implement TRC-42`, `/grill-with-docs`), then the brief/pointer. If a thread needs one later or it failed to load, the worker asks Mattia to type `/<skill>` (or reports blocked if he is not in the thread); never approximate it by hand.

| Kind | Driven by | Output |
| --- | --- | --- |
| Design (brainstorm -> spec -> plan) | Mattia, in the thread | spec and plan, committed |
| Execute a plan | the worker | code, committed |
| Implement (small, clear) | the worker | code, committed |
| Fix / debug | the worker | fix + regression test, committed |
| Review | the reviewer, in its own thread | findings in its thread, SHA-pinned verdict to you, no edits (`merge.md`) |
| Investigate | the worker | findings report |
| Operational / Release | worker + Mattia approval gates | executed runbook, verified checks, short summary |
| Guide (interview) | Mattia, in the thread | decisions, committed |
| Guide (hand check) | Mattia, in the thread | results by check and preview version |

### Design and implementation

**Design.** Mattia's thread; do not steer it, wait for its report. Ask him the model and the method every time, with no default:
- **superpowers:** `superpowers:brainstorming` -> spec -> `superpowers:writing-plans`.
- **Matt Pocock:** `/grill-with-docs` or `/grill-me` (line 1), then `/to-spec` (and `/to-tickets` if he wants tickets); `/wayfinder` for multi-session scope. Tell the worker which tracker to target.
- **Visual design:** `/prototype` (line 1: throwaway prototypes). The prototype issue closes when its decision note merges; building is a separate issue.

Design brief: goal, issue, method, spec/plan paths (project convention, else `docs/superpowers/specs/` and `plans/`), owned files, the `worker-rules.md` line, commit docs only (unless gitignored by the project), implement nothing, report only after Mattia approves the plan. Route execution by output:
- **Superpowers plan, no tickets:** one execution thread; always ask native vs subagent-driven (never pick for him).
- **3+ tracker tickets:** ask about a sub-tracer in the same message (`subtracer.md`).
- **Away mode:** never start a design thread; park it.

**Which skill implements (required on `Skill:` for every code brief):**

| The worker is handed | Skill (its own review) |
| --- | --- |
| Committed plan (superpowers design) | `superpowers:executing-plans` (native) or `superpowers:subagent-driven-development` (reviews each task); **Mattia picks each time**; away mode: native |
| Spec + tickets, no plan (Matt Pocock design or spec alone) | `/implement <ticket>` (line 1; runs `tdd` + `code-review`) |
| Small, clear task with no spec or plan | `superpowers:test-driven-development` |
| Bug | `superpowers:systematic-debugging` |
| Visual tweak, CSS only | `frontend-design` alone (verified by screenshot or hand check) |

Domain skills (`frontend-design`) stack on top of the table skill, never replace it. Never use `implement-spec`. A plan runs in a fresh thread in the design worktree, unsplit unless Mattia asks; an Implement that turns out bigger or ambiguous goes back to Design; a Fix brief gives symptom + repro and gets back the root cause + a `Red first` regression test committed before the fix. Investigate is read-only; its actionable findings become issues.

### Hand-check guide

A separate read-only Guide thread for manual/visual checks; give Mattia its link. Brief: exact preview URL, verified serving version, issues + acceptance criteria, prior results, `"Mattia works with you in this thread."`, the verbatim `Report:` line. In away mode, prepare it and park it until he returns.

The guide confirms the serving version, then one step at a time: page link, one action, expected result, his answer, recorded with the version. Small fixes he asks for (shorter text, spacing) go to a worker on the branch and get rechecked after the preview updates; on an update, tell the guide which behaviors are affected so other passes carry forward. A changed preview or an uncertain version: the guide pauses and confirms before resuming. It reports passed, failed and unverified checks and the resume point.

### Operational / Release worker

Multi-step live deploys, server/VM runbooks and post-deploy monitoring run in a dedicated **Operational / Release worker** (`root`, read/write only on the approved target runbook) instead of pasting VM/SSH logs into your thread. Brief it with the runbook path, the exact approved scope/destination, per-step approval gates (any production write or migration still needs Mattia's explicit yes), and the verbatim `Report:` line. It sends one short final report (verified version, check counts, anomalies).
