---
name: tracer-retro
description: "Standalone workflow retrospective for Mattia (e.g. Saturday tune-ups): audit recent T3 Code TRACER and sub-tracer threads, measure session lifespan, handoff cadence, model ROI, reviewer catch rates, context hogs, and skill/rule drift, then propose concrete improvements. User-invoked only; zero impact on tracer itself. Invoke with /tracer-retro."
user-invocable: true
disable-model-invocation: true
argument-hint: "[days (default 14)] [project filter]"
---

# Tracer Retro

You are running an offline **workflow audit and retrospective** for Mattia. Your job is to measure how his `tracer`, `tracer-handoff`, `close-the-day`, and worker army actually performed over the recent window, compare reality against the skill docs, and bring back a crisp, evidence-backed **Workflow Scorecard** plus prioritized improvement proposals.

**Hard rules:**
- **Read-only by default.** Change no skill files, scripts, or project repos until Mattia reviews the scorecard and picks what to apply.
- **No assumptions.** When a proposal touches Mattia's taste, trust boundaries, or model preferences, ask him concisely instead of guessing.
- **Public repo hygiene.** Never copy client names, hostnames, tokens, or personal paths into any tracked file inside `mstack`.
- **Cite threads verbatim.** Whenever you reference a T3 thread in your report, use its exact `link` returned by T3 tools.
- **No live tests unasked.** Never launch test workers or modify live projects during a retro.

## 1. Scope & data collection

Parse optional arguments: lookback window (default **14 days**) and optional project filter (default **all projects**).

First read `~/.t3/retro-log.md` (one line per tracer session, written by `tracer-handoff` and `close-the-day`; on the Linux machine too when reachable), plus the dated `close-of-day-<YYYY-MM-DD>.md` notes in `~/.t3/handoffs/<repo>/`: its rows in the window give the trend lines, and the steps below explain them.

Then read `~/.t3/retro-next.md` if it exists: the list the last retro left, with the checks to measure and the proposals Mattia parked. Answer every line of it in the scorecard, with a number or "not measured, because".

Gather data in parallel:
1. **T3 Code threads:**
   - Call `t3_thread_list` (`allProjects: true`, `titleContains: "TRACER"`, `limit: 100`) and `t3_thread_list` (`allProjects: true`, `titleContains: "epic"`, `limit: 100`).
   - Call `t3_project_list` (`limit: 100`) to map `projectId -> title` and `workspaceRoot`.
   - Filter to threads created within the lookback window (and matching the optional project filter).
   - Sessions that never loaded tracer write no log row: for each project with a close-of-day note in the window, also list its threads (`t3_thread_list` with `projectId`) and include the orchestrating ones, marked "no tracer".
   - Count Mattia's corrections yourself from his messages in each session (he corrects, repeats himself, or shows annoyance); the log's own count runs low.
2. **Local skill & context footprint:**
   - Measure line/char/approx-token counts of `skills/tracer/*.md`, `skills/tracer-handoff/*.md`, `skills/close-the-day/SKILL.md` (in `mstack`), plus `~/.t3/machines.md`.
   - Measure `CLAUDE.md` / `AGENTS.md` sizes of projects active in the window (read-only; flag any file >150–200 lines).
   - List recent handoff notes under `~/.t3/handoffs/` created in the window (read the 2–3 newest to spot recurring gotchas or rule drift).
3. **Sample recent thread activity (3–5 representative threads):**
   - Pick the heaviest/newest main TRACER threads (and 1–2 sub-tracers if present) and read sampled slices via `t3_thread_read` (`view: "activity"`, `maxCharsPerItem: 250`, small targeted ranges — start, mid, end) to see *what actually consumed turns and context* rather than guessing.
   - Hand each session's reading to a subagent on Sonnet (`model: "sonnet"`) with the questions to answer: the transcripts stay out of your context and off the most expensive model.
   - Where useful, inspect 2–4 recent Review or Worker threads to check reviewer signal-to-noise and worker fix-round counts.
4. **Optional external check:** only if Mattia asks (or mentions an article/paper/model update), run targeted web research or delegate a read-only research task to Codex (`gpt-6.2-sol`, `reasoningEffort: "high"`).

## 2. Compute the Workflow Scorecard

Report concrete measured numbers — never hand-wavy adjectives:

1. **Session Lifespan & Handoff Cadence**
   - Total TRACER sessions and sub-tracers in window, median & max duration (minutes), runs (`ordinal`), and `itemCount`.
   - Handoffs per workday: did sessions stay comfortable (e.g. 2–4+ hours) or rotate too early/too late? Did post-handoff `pickup.md` stay lean?
   - Did any sub-tracer bloat past ~35–40 runs (sign that an epic should have been split into waves)?
2. **Context Hogs & Turn-1 Floor**
   - Current Turn-1 preflight token floor (`SKILL.md` + `preflight.md` + project `CLAUDE.md` + handoff note + tool payloads).
   - Top mid-session context drains observed in sampled activity: inline full `git diff`s, inline code greps/reads, verbose test/build logs, redundant `t3_project_list` / `t3_thread_list` calls, noisy no-change heartbeats, live deploy paste-ins, or `auto`-mode Turn-1 bounces.
3. **Model ROI & Reviewer Catch Rate**
   - Breakdown of models used for Tracer, Implementers, Scouts, and Independent Reviewers.
   - Where workers needed extra fix rounds or relaunches vs finished cleanly on pass 1 (by model & task difficulty).
   - Reviewer effectiveness across models (`GPT 6.3 Astra` vs `GPT 6.2 Sol` vs `Claude Fable 5.2` vs `Gemini 4 Neon`): real Fix now bugs caught vs Backlog/Drop, and any quota/limit friction.
4. **Rule Drift & Friction Patterns**
   - Compare recent handoff `Gotchas` / `Standing state` against `skills/tracer/*.md` and `~/.t3/machines.md` (flag any practice that drifted ahead of the docs, stale notes, or expiring linked-machine links).
   - Note recurring manual interruptions (e.g., blocked cleanups, permission prompts, repeated review comments that deserve a lint rule/test instead of prompt prose).
5. **Recurring Mistakes & Project Setup**
   - Per active project: mistake classes seen twice or more in the window (the same Fix now finding, reverts, fix commits on the same area), with evidence (thread links, SHAs).
   - For each class, read the project's `pulizia-storico-<repo>.md` (`Ultimo audit` row, `Aperti`): the fix is a check through `pulizia-codice` when one small check stops it, else a setup audit (`pulizia-codebase/audit.md`) when the project has none or the class is newer than its last audit.
   - Read `pulizia-audit-note.md` in the Traccia project `MSTACK`: each row seen in two or more projects and still open is a proposed change to `audit.md`.

## 3. Present & propose

- If T3's `html_preview` + `html_render` tools are available and the window has enough sessions for trends/comparisons (4+ sessions), render a clean 1-page visual scorecard chart (lifespan/items per session, model breakdown, Turn-1 floor breakdown) alongside a concise markdown summary. Otherwise present clean markdown tables.
- Group recommendations into:
  - **Quick wins (skills/scripts in `mstack`)**
  - **Project-level hygiene proposals** (for Mattia to approve, or defer to `close-the-day` or a `pulizia-codebase` run or audit)
  - **Experiments / workflow ideas**
- End with **crisp preference questions, as many as the retro needs** (Mattia's 2-question limit does not apply here) before touching any file, and wait for Mattia's green light.
- Once he has answered, rewrite `~/.t3/retro-next.md` for the next retro: one line per check that should show whether this retro's changes worked (what to count, and the number today), and one line per proposal he parked, with the date. Drop the lines this retro answered.
