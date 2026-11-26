# Readiness, worktrees, task kinds

## 1. Readiness

Before choosing a kind, judge the task (read the issue and, unless obviously fresh, the code it touches: part of it may already be done) and tell Mattia the bucket in a line:

- **Ready:** clear outcome, bounded scope, nameable files, no decision needed from him → Implement, Fix, Review or Investigate.
- **Needs discussion:** several approaches, product or design decisions, unclear scope, needs a spec → a **Design thread** with him in it.
- **Needs triage:** vague, old, duplicate or maybe done → you read the code yourself, read-only (or via an `Agent`), no thread; then you recommend (do it, backlog and what would promote it, or drop) and talk it over with him **here**, with no thread. He decides.

Unsure between ready and discussion: say which you lean to and why, and let him choose.

Before spawning a ready task, check what the brief will claim:
- Behaviour the issue describes: confirm it in the code first.
- Owned files: derive them from what actually imports the code you will touch (grep its importers), not from folder names.
- An issue another thread created or edited in the last few minutes: confirm its text with Mattia in one line.

## 2. One worktree per task

A task = one issue = one branch = **one worktree**. Its threads (design, then execution, then a review fix) run in it one after another, so the spec, plan and installed dependencies are already there.

- The first thread creates it: `workspaceStrategy {"type":"worktree","baseRef":"<defaultBranch>","branch":"<branch>","startFromOrigin":false}`, named per trackers.md (a client repo names it by the change, with no issue key). Record the path and branch on the issue.
- Later threads: `{"type":"existing_worktree","worktreePath":"<path>","branch":"<branch>"}` (path from `t3_worktree_list`, never guessed).
- **One active thread per worktree.** Before the next, check the previous is idle and its work committed.
- **Resuming existing work:** `git fetch origin` and compare the local and remote branch before briefing. The branch exists but its worktree is gone: attach a worktree to that branch (`existing_worktree` or `t3_worktree_list`), never retry the create and never pick another branch name silently.
- Seed it once, right after the first thread's launch: `bash ~/.claude/skills/tracer/scripts/seed-worktree.sh <path>` (workers.md, Worktree seeding).
- Any thread that writes files gets a worktree. `{"type":"root"}` is only for threads that write nothing (Investigate, a review of another branch, Q&A).

## 3. Kinds

Say the kind to Mattia in a word. Skills named below are assumed installed for every worker model (Mattia keeps Claude, OpenCode and Codex stocked; Grok reads `~/.claude/skills`; Gemini Neon sees them through mstack's `scripts/antigravity-skills.mjs`, except user-invoked ones, whose path its brief gives); if a worker reports one missing, tell him.

**User-only skills** (`disable-model-invocation: true`: `implement`, `grill-with-docs`, `grill-me`, `to-spec`, `to-tickets`, `wayfinder`) are hidden from `<available_skills>` and reject the `Skill` tool. Never conclude one is missing because it is not in your skill list. Put the slash command as the first line of the launch message (`/implement TRC-42`, `/grill-with-docs`), then the brief or the handoff pointer. When an existing thread needs one later (such as `/to-spec` or `/to-tickets` after a design or prototype), or if the slash command did not load it, the worker must not approximate it by hand: it stops and asks Mattia in its thread to type `/<skill>` in the message box (a worker with no Mattia in its thread reports blocked so you or Mattia can invoke it).

| Kind | Driven by | Output |
| --- | --- | --- |
| Design (brainstorm → spec → plan) | Mattia, in the thread | spec and plan, committed |
| Execute a plan | the worker | code, committed |
| Implement (small, clear) | the worker | code, committed |
| Fix / debug | the worker | fix + regression test, committed |
| Review | the worker | findings, no edits |
| Investigate | the worker | findings report |
| Guide (interview) | Mattia, in the thread | decisions, committed |
| Guide (hand check) | Mattia, in the thread | results by check and preview version |

### Hand-check guide

Launch a separate read-only Guide thread for manual or visual checks. Brief it with the exact preview URL, verified serving version, issues and acceptance criteria, and any prior check results. Include `Mattia works with you in this thread.` and the standard report line (workers.md). Give Mattia the guide's thread link. During away mode, prepare the brief and leave the hand check parked until he returns.

The guide owns the walkthrough. It verifies the serving version using the project's normal procedure, gives Mattia the exact page link, one action and the expected result, then waits for his answer. It records each check's behavior, result and serving version. If the preview changes or the serving version is uncertain, pause and confirm the version before resuming with the affected checks. Leave an in-flight check unverified if its version cannot be established. At the end, send the orchestrator one report with passed, failed and unverified checks and where to resume. The orchestrator keeps the results on the issue.

For a preview update, the orchestrator gives the guide the diff or affected behavior between the previously checked version and the new one. The guide queues new checks and rechecks for affected behavior, including shared paths like login or navigation when the change reaches them. Carry forward unaffected passes with their original version if their relevant environment and data still match. If impact is unclear, recheck that behavior.

### Design and implementation

**Design.** The thread is his: he talks to the agent in the sidebar; you do not steer it and wait for its report. Ask him which model and which skill family (default superpowers):
- **superpowers:** `superpowers:brainstorming` through the spec, then `superpowers:writing-plans`.
- **Matt Pocock:** `/grill-with-docs` or `/grill-me` (as the first line of the launch message), then `/to-spec` (and `/to-tickets` if he wants tickets); `/wayfinder` for something too big for one session. All five are user-only: when the thread is ready for `/to-spec` or `/to-tickets`, the agent stops and asks Mattia to type `/to-spec` or `/to-tickets` in the message box. Tell the worker which tracker to target. `to-tickets` creates tracker issues, so only if he asks; those issues are then the tasks, and you file nothing extra.
- **Visual design** (a page, a table, a layout): ask which route, recommending the first: a **prototype** session (`/prototype` as the first line of the launch message: throwaway prototypes he looks at and discusses), or superpowers brainstorming with visual feedback. A prototype's issue goes Done when its decision note merges; building the chosen version is its own issue.

Brief: goal and issue, skill family, where spec and plan go (project convention, else `docs/superpowers/specs/` and `plans/`), owned files, and the worker-rules.md line. Add: commit the spec and plan on your branch (unless the project keeps planning docs local and gitignored: follow its policy), do not implement, and **report only when Mattia has approved the plan** (a draft is not a report). Report: spec and plan (paths, or tracker references), branch and commit, task count, open decisions. Then record it, tell Mattia in two lines, and propose the execution, routed by what the design produced:
- **A superpowers plan, no tickets:** one execution thread. Always ask him native or subagent-driven (table below); never pick for him. If he wants it run in parallel, turn the plan into tickets first (`to-tickets`), then the next line applies.
- **3+ tickets in the tracker** (`to-tickets`): propose a sub-tracer in that same message and let him choose (subtracer.md).

**Away mode:** no design thread starts. Design decisions are Mattia's alone, so a task that needs one is parked (SKILL.md, Away mode) until he is back.

**Which skill implements.** Every thread that writes code gets one, named on the brief's `Skill:` line; a brief without it does not launch. Pick it by what the worker is handed, not by how big the task is:

| The worker is handed | Skill |
| --- | --- |
| A committed plan (superpowers design) | `superpowers:executing-plans` (native, inline) or `superpowers:subagent-driven-development` (subagents inside the thread: more checks, slower). **Mattia picks each time**, never you; in away mode, native. |
| A spec and tickets, no plan (Matt Pocock design, or a spec alone) | `/implement <ticket>` (user-only: first line of the launch message). It runs `tdd` and `code-review` itself. |
| A small, clear task with no spec or plan | `superpowers:test-driven-development` |
| A bug | `superpowers:systematic-debugging` |
| A visual tweak, CSS only (colors, spacing, sizes) | `frontend-design` alone; checked by a screenshot or Mattia's hand check, not a test |

Otherwise a domain skill (`frontend-design`) is added on top of that skill, never instead of it. Never use `implement-spec`: it runs subagents inside one session; a spec with 3+ tickets is proposed as a sub-tracer (his choice), whose workers each get `/implement`. "The spec is detailed enough" is not a reason to skip the skill.

**Execute a plan.** A fresh thread in the design thread's worktree (`existing_worktree`), once that thread is idle and the plan committed. Brief: the skill chosen above on `<repo-relative plan path>`, issue, boundaries from the plan, rules; follow the plan as written, flag deviations in the report, run the project's checks, finish with one in-thread review pass (below). **Do not split a plan into several tasks** unless Mattia asks; then each part is its own issue and worktree branching from the design branch, in dependency order.

**Implement:** the inline brief, with the skill from the table; finish with the full suite and one in-thread review pass (below; `/implement` already runs it). If it proves bigger or ambiguous, the worker stops and reports and you reclassify as Design. **Fix:** the skill from the table; the brief gives symptom and repro, the report gives the root cause. The regression test is committed before the fix and shown failing in the report's `Red first` line, so you can rerun it on the fix's parent. It must fail against the real code path with the bug; a stub written to fail proves nothing. **Review:** `code-review` or `simplify` on a named branch; findings only. **Investigate:** read-only; findings you will act on become issues. **Guide:** one question at a time, 2 or 3 options with a recommendation.

**Review layers.** Every code branch gets one in-thread pass by its worker: `code-review`, or `simplify` for a cleanup-only diff, one of the two. A risky diff adds one independent review, below (two only in the cases it names); nothing more is stacked.

**Second-model review.** A risky diff gets one Review thread before merge, on one of the two review models (workers.md, Models): GPT 6.2 Sol or Claude Fable 5.2. Pick the one that fits the diff and name it in one line to Mattia. Both, in parallel and with the same brief, only when Mattia asks for a thorough review, or for the riskiest diffs: a migration that drops, renames or rewrites data, or security code. Neither reviewer sees the other's findings. Risky means: migrations or data writes, security, database or connection code, shared code other tasks depend on, a sub-tracer's epic diff. Effort follows risk: `high` for migrations that drop, rename or rewrite data, code that creates or drops databases, security, and anything that reaches production; `medium` for additive migrations (a new table or nullable column), shared code and epics. When the worker's branch lives on a reachable linked machine and the chosen review model is available there, launch the Review thread on that linked machine against `local/<defaultBranch>...<branch>` (and fetch the branch to Windows only once it is review-clean and ready to merge). The brief names the branch and diff range (`<defaultBranch>...<branch>`), gives one paragraph of intent and the author's `Docs touched` line, adds the project context specified in merge.md (Review), and tells the reviewer to record the tip SHA it reviewed. The author's thread rewrites no history (amend, rebase) while the review runs. The reviewer judges the code and docs against that intent and reports each finding with severity, location and evidence; it praises nothing, and "no findings" is a valid answer. You triage the findings (merge.md, Review). Complete every review, its fix round, and the full test suite (including service-gated variants like PostgreSQL) **before** starting a preview for Mattia's hand check, so he never hand-checks a moving target. Mattia's OpenAI usage is small: if GPT 6.2 Sol hits a usage limit (session or five-hour), relaunch the review on Fable 5.2 with the same effort, or, when both were running, let Fable's review stand alone. Fable 5.2 unavailable: Claude Opus 5.5.

**Review asked for inside the worker's thread** (Mattia's usual way): instead of a Review thread, `steer` the worker: "Before your report, run one read-only review of `<defaultBranch>...<branch>` as a `delegate_task` child on <model>, <effort>, with one paragraph of intent and the project context in merge.md (Review). It records the tip SHA and reports findings with severity, location and evidence. Verify each finding in the code, fix the real ones test-first, rerun the checks, and fill your report's `Reviews` line. Model unavailable: say so, swap nothing." Read its skipped findings yourself before merge.
