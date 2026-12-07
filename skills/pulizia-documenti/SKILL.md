---
name: pulizia-documenti
description: "Clean a project's agent-facing text (CLAUDE.md, AGENTS.md, docs, skills, rules, comments, memories): inventory, classify every claim, sweep leaks, prune or turn rules into checks, report a scorecard. Runs alone with /pulizia-documenti or as the docs part of /pulizia-codebase."
user-invocable: true
disable-model-invocation: true
argument-hint: "[path or scope to clean]"
---

# Pulizia documenti

Every byte an agent reads at startup costs context on every session. This skill makes the project's agent-facing text **lean and true**: each claim either earns its place, becomes a check the machine enforces, moves to private notes, or goes. The scope is the argument (a folder, a skill), else the whole project.

## How it runs

- **Under `pulizia-codebase`:** you receive the input block (repo, `part: documenti`, base, head, changed, decisions, open) and return the result block. The orchestrator writes the history.
- **Alone:** take the base from the `documenti` row of the project's Traccia history document (`~/.claude/skills/pulizia-codebase/storico.md`), or `full` when there is none or it is not an ancestor of `main`; at the end write the history yourself per that file.
- **In a Tracer session:** an epic, one tracker issue per phase. With 3+ issues, propose a sub-tracer (`~/.claude/skills/tracer/subtracer.md`).
- **Approval gate:** phase 4 changes files. Show Mattia the classification table from phase 2 and wait for his yes, unless he already said to go ahead. Every "leave it" becomes a decision row.
- **Decisions hold:** a decision in the input is not asked again unless its file's hash and the covered text changed.

Run the phases in order and finish each before the next. Open each reference file only when its phase starts.

| Phase | Done when | Read |
| --- | --- | --- |
| 1. Inventory | every agent-facing text is listed with its bytes, its reads from transcripts, and its broken links; the entry-point checks have run | `inventory.md` |
| 2. Classify | every claim in the classify scope carries exactly one class | `inventory.md`, Classes |
| 3. Leak sweep | the scans for this base have run and every new hit is reported with its exact location | `prune.md`, Leak sweep |
| 4. Prune and enforce | every claim is handled per its class, and every new check fails on a real past violation and passes on the fixed text | `prune.md`, Prune |
| 5. Report | the scorecard and the result block are sent | `report.md` |

The blinded ablation (`ablation.md`) runs only when Mattia asks for it by name; a normal run never proposes it.

## Rules for every phase

- **Behaviour stays.** Remove words, never decisions: a rule the user set stays, shortened only when its meaning is identical. Safety rules (pushes, grants, deploys, guard hooks, permission prompts, leak checks, client-repo hygiene, history rewrites) are never deleted until a check enforces them and passes.
- **A recurring failure becomes a test, lint or script, never new prose.**
- **Pushed history is the user's call.** A leak already pushed goes to Mattia with its location; rewrite pushed history only on his yes.
- Every file you merge, rename or delete: grep for references to it and fix each one, including the pointer maps of other skills.
- Client repos: never write a skill name, tracker name or issue key into tracked files.
