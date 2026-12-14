# Design, guide and release threads

Read this file when launching a Design thread, a Guide thread (interview or hand check), or an Operational/Release worker. Every launch message still carries `workers.md`'s verbatim `Report:` paragraph.

## Design

Mattia's thread; do not steer it, wait for its report. Ask him the model and the method every time, with no default:
- **superpowers:** `superpowers:brainstorming` -> spec -> `superpowers:writing-plans`.
- **Matt Pocock:** `/grill-with-docs` or `/grill-me` (line 1), then `/to-spec` (and `/to-tickets` if he wants tickets); `/wayfinder` for multi-session scope. Tell the worker which tracker to target.
- **Visual design:** `/prototype` (line 1: throwaway prototypes). The prototype issue closes when its decision note merges; building is a separate issue.

Design brief: goal, issue, method, spec/plan paths (project convention, else `docs/superpowers/specs/` and `plans/`), owned files, the `worker-rules.md` line, commit docs only (unless gitignored by the project), implement nothing, report only after Mattia approves the plan. Route execution by output:
- **Superpowers plan, no tickets:** one execution thread; always ask native vs subagent-driven (never pick for him).
- **3+ tracker tickets:** ask about a sub-tracer in the same message (`subtracer.md`).
- **Away mode:** never start a design thread; park it.

## Hand-check guide

A separate read-only Guide thread for manual/visual checks; give Mattia its link. Start it only once the suite is green, review has cleared merge and fixes are integrated (`merge.md`). Brief: exact preview URL, verified serving version, issues + acceptance criteria, prior results, `"Mattia works with you in this thread."`, the verbatim `Report:` line. In away mode, prepare it and park it until he returns.

The guide confirms the serving version, then one step at a time: page link, one action, expected result, his answer, recorded with the version. Small fixes he asks for (shorter text, spacing) go to a worker on the branch and get rechecked after the preview updates; on an update, tell the guide which behaviors are affected so other passes carry forward. A changed preview or an uncertain version: the guide pauses and confirms before resuming. It reports passed, failed and unverified checks and the resume point.

## Operational / Release worker

Multi-step live deploys, server/VM runbooks and post-deploy monitoring run in a dedicated **Operational / Release worker** (`root`, read/write only on the approved target runbook) instead of pasting VM/SSH logs into your thread. Brief it with the runbook path, the exact approved scope/destination, per-step approval gates (any production write or migration still needs Mattia's explicit yes), and the verbatim `Report:` line. It sends one short final report (verified version, check counts, anomalies).
