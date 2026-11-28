# Readiness, worktrees, task kinds

Read this file when classifying a task, picking an implementing skill, launching a scout, or launching design, guide, release, or second-model review threads.

## 1. Readiness & read-only scouts

Before choosing a kind, judge the task and tell Mattia the bucket in one line:
- **Ready:** clear outcome, bounded scope, nameable files, no decision needed from him -> Implement, Fix, Review, Operational/Release, or Investigate.
- **Needs discussion:** several approaches, product/design decisions, unclear scope, needs a spec -> a **Design thread** with him in it.
- **Needs triage:** vague, old, duplicate, or maybe already done -> inspect via a **read-only scout** (below), no visible thread; then recommend (do it, backlog + promotion trigger, or drop) and decide with Mattia here.

Unsure between ready and discussion: state which you lean to and why, and let him choose.

**Use a fast read-only scout instead of reading code inline in Tracer.** Whenever readiness or triage requires grepping importers, checking if behavior already exists, or reading multiple source files, launch an internal read-only subagent (`Claude Haiku 5.5` at `low`/`medium`, `Gemini 4 Hydrogen` at `low`/`medium`, or a native read-only subagent; no user approval needed per scout) with a strict **5-line return contract**:
1. `State:` exists | partially done | missing (with exact `file:line` evidence)
2. `Owns:` files to touch + actual importers (from grep, not folder guesses)
3. `Risks/constraints:` 1 line (shared hot paths, migrations, test harness)
4. `Bucket:` Ready | Needs discussion | Backlog/Drop (1-line reason)
5. `Unknowns:` anything only Mattia or a deeper check can settle

An issue another thread created or edited in the last few minutes: confirm its text with Mattia in one line before spawning.

## 2. One worktree per task

A task = one issue = one branch = **one worktree**. Its threads (design -> execution -> review fix) run in it sequentially so specs, plans and dependencies stay intact.
- First thread creates it: `workspaceStrategy {"type":"worktree","baseRef":"<defaultBranch>","branch":"<branch>","startFromOrigin":false}` (named per `trackers.md`; client repo names it by the change, no issue key). Record path and branch on the issue.
- Later threads: `{"type":"existing_worktree","worktreePath":"<path>","branch":"<branch>"}` (path from `t3_worktree_list`, never guessed).
- **One active thread per worktree.** Confirm the previous thread is idle and committed before starting the next.
- **Resuming existing work:** `git fetch origin` and compare local vs remote branch before briefing. Branch exists without a worktree: attach a worktree to it; never silently pick a new branch name.
- Seed once right after the first thread's launch (`workers.md`, Worktree seeding).
- Every writing thread gets a worktree. `{"type":"root"}` is only for read-only threads (Investigate, Review of another branch, Q&A, read-only Guide).

## 3. Kinds

State the kind to Mattia in a word. Skills below are assumed installed across worker models (Gemini Neon sees linked skills via `scripts/antigravity-skills.mjs`; for `disable-model-invocation` skills, pass the `~/.claude/skills/<name>/SKILL.md` path in its brief).

**User-only skills** (`disable-model-invocation: true`: `implement`, `grill-with-docs`, `grill-me`, `to-spec`, `to-tickets`, `wayfinder`) are hidden from `<available_skills>` and reject the `Skill` tool. Put the slash command on line 1 of the launch message (`/implement TRC-42`, `/grill-with-docs`), then the brief/pointer. If an existing thread needs one later (`/to-spec`, `/to-tickets`) or it failed to load, the worker stops and asks Mattia to type `/<skill>` (or reports blocked if Mattia is not in the thread) — never approximate it by hand.

| Kind | Driven by | Output |
| --- | --- | --- |
| Design (brainstorm -> spec -> plan) | Mattia, in the thread | spec and plan, committed |
| Execute a plan | the worker | code, committed |
| Implement (small, clear) | the worker | code, committed |
| Fix / debug | the worker | fix + regression test, committed |
| Review | the worker | SHA-pinned verdict, no edits |
| Investigate | the worker | findings report |
| Operational / Release | worker + Mattia approval gates | executed runbook, verified checks, short summary |
| Guide (interview) | Mattia, in the thread | decisions, committed |
| Guide (hand check) | Mattia, in the thread | results by check and preview version |

### Operational / Release worker

Multi-step live deploys, server/VM runbooks, and post-deploy cycle monitoring should run in a dedicated **Operational / Release worker** thread (`root`, read/write only on the approved target runbook) rather than pasting multi-page VM/SSH logs into main Tracer. Brief it with the runbook path, exact approved scope/destination, per-step approval gates (any production write or migration still requires Mattia's explicit yes), and the verbatim `Report:` line. It sends one concise final report (verified version, check counts, any anomalies).

### Hand-check guide

Launch a separate read-only Guide thread for manual/visual checks. Brief it with exact preview URL, verified serving version, issues + acceptance criteria, prior check results, `"Mattia works with you in this thread."`, and the verbatim `Report:` line. Give Mattia the thread link. In away mode, prepare the brief and park the hand check until he returns.

The guide verifies the serving version first, gives Mattia the exact page link, one action and expected result, waits for his answer, and records behavior, result and serving version. If the preview changes or its version is uncertain, pause and confirm before resuming. At the end, send one report with passed, failed, unverified checks and resume point. On preview updates, give the guide the diff/affected behaviors so unaffected passes carry forward while affected/shared paths recheck.

### Design and implementation

**Design.** Mattia's thread; do not steer it, wait for its report. Ask model and skill family (default superpowers):
- **superpowers:** `superpowers:brainstorming` -> spec -> `superpowers:writing-plans`.
- **Matt Pocock:** `/grill-with-docs` or `/grill-me` (line 1), then `/to-spec` (and `/to-tickets` if he wants tickets); `/wayfinder` for multi-session scope. Tell the worker which tracker to target.
- **Visual design:** recommend `/prototype` (line 1: throwaway prototypes) over superpowers brainstorming with visual feedback. Prototype issue closes when its decision note merges; building is a separate issue.

Design brief: goal, issue, skill family, spec/plan paths (project convention, else `docs/superpowers/specs/` and `plans/`), owned files, `worker-rules.md` line, commit docs only (unless gitignored by project), implement nothing, report only after Mattia approves the plan, and include: *"Before asking Mattia any question, inspect the relevant code, docs, and data first so you never ask what the codebase already answers."* Route execution by output:
- **Superpowers plan, no tickets:** one execution thread; always ask native vs subagent-driven (never pick for him).
- **3+ tracker tickets (`to-tickets`):** propose a sub-tracer in the same message (`subtracer.md`).
- **Away mode:** never start a design thread; park it.

**Which skill implements (required on `Skill:` for every code brief):**

| The worker is handed | Skill |
| --- | --- |
| Committed plan (superpowers design) | `superpowers:executing-plans` (native) or `superpowers:subagent-driven-development` (**Mattia picks each time**; away mode: native) |
| Spec + tickets, no plan (Matt Pocock design or spec alone) | `/implement <ticket>` (line 1 of launch message; runs `tdd` + `code-review`) |
| Small, clear task with no spec or plan | `superpowers:test-driven-development` |
| Bug | `superpowers:systematic-debugging` |
| Visual tweak, CSS only | `frontend-design` alone (verified by screenshot or hand check) |

Domain skills (`frontend-design`) stack on top of the table skill, never replace it. Never use `implement-spec` (use a sub-tracer with `/implement` workers for 3+ tickets).

**Execute a plan:** fresh thread in the design worktree (`existing_worktree`) once idle/committed; follow the plan, flag deviations, run full checks, finish with one in-thread review pass. Do not split a plan unless Mattia asks.
**Implement:** inline brief + table skill + full suite + one in-thread review pass (`/implement` already runs it). If bigger/ambiguous, stop and reclassify as Design.
**Fix:** table skill; brief gives symptom + repro, report gives root cause + `Red first` regression test committed before the fix (real code path, not a stub).
**Review:** `code-review` or `simplify` on a named branch; findings only.
**Investigate:** read-only; actionable findings become issues.
**Guide:** one question at a time, 2–3 options with a recommendation.

### Review layers & second-model review

Every code branch gets one in-thread pass by its worker (`code-review`, or `simplify` for cleanup-only diffs). A **risky diff** adds **one** independent review (never stack extra reviews unless Mattia asks, or for the riskiest diffs below):
- **Risky means:** migrations/data writes, security, DB/connection code, shared code other tasks depend on, or a sub-tracer's epic diff.
- **Model priority (pick ONE, do not overkill):**
  1. **GPT 6.2 Sol** (Codex) first while OpenAI credits are available.
  2. **Claude Fable 5.2** or **Gemini 4 Neon** when Codex is unavailable/rate-limited, or when Mattia picks one. (Fallback if neither available: Claude Opus 5.5.)
  - Run **two** in parallel (same brief, blind to each other) **only** when Mattia asks for a thorough review, or for destructive/data-rewriting migrations or security code.
- **Effort by risk:** `high` for destructive/rewriting migrations, DB create/drop, security, or production-bound changes; `medium` for additive migrations, shared code, and epics.
- **Where it runs:** when the branch lives on a reachable linked machine and the review model is available there, run the Review thread there against `local/<defaultBranch>...<branch>` (fetch to Windows only once review-clean).
- **Review brief & SHA-pinned verdict:** pass branch, diff range (`<defaultBranch>...<branch>`), 1 paragraph of intent, `Docs touched`, and project invariants/volumes from private notes (`merge.md`, Review). Author rewrites no history while review runs. Reviewer inspects the full diff in its fresh context and returns the **compact SHA-pinned verdict contract** (`merge.md`, Review) — no praise, `"clean"` is valid. Complete every review, fix round, and full test suite (including service-gated variants) **before** starting a hand-check preview.

**Review inside the worker's thread (when Mattia prefers it):** `steer` the worker: `"Before your report, run one read-only review of <defaultBranch>...<branch> as a delegate_task child on <model>, <effort>, with 1 paragraph of intent and merge.md project context. Require the SHA-pinned verdict contract (reviewed SHA, owned files, weakened checks, findings with severity/location/evidence). Verify each finding in code, fix real ones test-first, rerun checks, and fill Reviews in your report. Model unavailable: say so, swap nothing."` Read skipped findings before merge.
