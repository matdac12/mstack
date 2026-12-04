---
name: pulizia-documenti
description: "Clean a project's agent-facing text (CLAUDE.md, AGENTS.md, docs, skills, rules, comments, memories): inventory, classify every claim, sweep leaks, prune or turn rules into checks, optionally run a blinded ablation, report a scorecard. Invoke explicitly with /pulizia-documenti."
user-invocable: true
disable-model-invocation: true
argument-hint: "[path or scope to clean]"
---

# Pulizia documenti

Every byte an agent reads at startup costs context on every session. This skill makes the project's agent-facing text **lean and true**: each claim either earns its place, becomes a check the machine enforces, moves to private notes, or goes. The scope is the argument (a folder, a skill), else the whole project.

## How it runs

- **In a Tracer session:** run it as an epic, one tracker issue per phase. With 3+ issues, propose a sub-tracer (`~/.claude/skills/tracer/subtracer.md`).
- **Standalone:** this session runs the phases itself.
- **Approval gate:** phases 4 and 5 change files. Show Mattia the classification table from phase 2 and wait for his yes before phase 4, unless he already said to go ahead.

Run the phases in order and finish each before the next. Open each reference file only when its phase starts.

| Phase | Done when | Read |
| --- | --- | --- |
| 1. Inventory | every agent-facing text is listed with its byte size and, where transcripts exist, how often agents opened it | `inventory.md` |
| 2. Classify | every claim in scope carries exactly one class | `inventory.md`, Classes |
| 3. Leak sweep | history and tracker text are scanned, and every hit is reported with its exact location | `prune.md`, Leak sweep |
| 4. Prune and enforce | every claim is handled per its class, and every new check passes its test | `prune.md`, Prune |
| 5. Blinded ablation | only on Mattia's explicit yes to its budget; otherwise skip it and say so in the report | `ablation.md` |
| 6. Report | the scorecard is sent | `report.md` |

## Rules for every phase

- **Behaviour stays.** Remove words, never decisions: a rule the user set stays, shortened only when its meaning is identical. Safety rules (pushes, grants, deploys, guard hooks, permission prompts, leak checks, client-repo hygiene, history rewrites) are never deleted.
- **A recurring failure becomes a test, lint or script, never new prose.**
- **Pushed history is the user's call.** A leak already pushed goes to Mattia with its location; rewrite pushed history only on his yes.
- Every file you merge, rename or delete: grep for references to it and fix each one, including the pointer maps of other skills.
