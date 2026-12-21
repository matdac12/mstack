---
name: pulizia-codice
description: "Use when code needs weeding: a mistake that happened twice, a repeated review comment, a rule that exists only as prose, dead code or legacy paths agents copy, wrappers that only forward, symptom patches, or a periodic cleanup run from pulizia-codebase over recently changed code."
argument-hint: "[path or scope]"
---

# Pulizia codice

A gardener, not a style nitpicker. Every later contributor is an agent that sees only the files it opened, copies the nearest example and takes the shortest path that compiles: make that path the correct one. Every weed pulled becomes structure, so it cannot grow back.

The loop:
1. Find a weed, or a class of weeds.
2. Pull it at the root, not at the symptom.
3. Encode the lesson in structure so the weed cannot come back.
4. Prove the new check fails on a real past mistake.
5. Record the rule next to what enforces it. Drop the rule once the mistake cannot happen.

Default to subtraction: leave the design slightly simpler, behind the same or a smaller surface.

## Input

From `pulizia-codebase` you receive the input block (repo, `part: codice`, base, head, changed, decisions, open). Run alone (`/pulizia-codice [path]`): follow `~/.claude/skills/pulizia-codebase/storico.md`, Running one part alone; first confirm with Mattia, one question at a time, the repo, the scope (a branch or PR, a folder, or the whole repo), and that he wants fixes and not only a report; take the base from the `codice` row of the Traccia history document, or `full`. A decision in the input stays decided unless its file's hash and the covered lines changed.

**One class mode (a Tracer brief naming one bug kind and its past fixes):** skip the pass's steps 1 and 3 (no audit, no table, no wait for a yes: the tracer already has Mattia's standing OK). Pick the fix level for that one class (step 2); here a Level 4 behaviour test is applied too, when the class is on the Keep list. Then steps 4 to 7, and report like any Tracer worker.

## What this skill changes itself

It **applies** only small, proven fixes:
- dead code, with proof that nothing uses it (below);
- wrappers with one caller, adapters with no second implementation, pass-through methods: inline them;
- comments outside the keep list in [comments.md](comments.md), as one comment-only commit;
- a small lint or CI check whose error names what to use instead, for a mistake class or for comments (comments.md, Keep them from coming back): a rule in the project's existing linter, or one short script wired into the test suite or CI. A new tool or a check that needs its own framework is a proposal.

Everything structural goes to `proposals`, one line each with the evidence and the risk (low, medium or high, and what could break): the code fix behind a comment, migrations of callers, branded or new types, parsing at a boundary, state machines, redesigns, splitting modules. Each becomes separate work only on Mattia's yes.

## The pass

1. **Find the weeds.** Done when every file in scope has been read against [weeds.md](weeds.md) and every dead-code candidate has a verdict: removed, proposal, open, or kept with its reason.
   - **Measure first:** lines of production code in scope, the finding count of the stack's dead-code or unused-export tool (knip, vulture, `deadcode`, cargo-udeps and the like) and the linter's warning count. These are the report's before numbers. No dead-code tool in the stack: one proposal row, and search by hand.
   - **Dead-code candidates:** the tool's output, plus symbols whose only callers are tests (Dead code proof). A scope over about 50 files: split it by top folder among cheap read-only subagents (Haiku or the like) that return candidates with `file:line`; you prove each candidate yourself.
   - **Mistake classes:** read commits, reverts and review comments since the base (`full`: the last three months), agent instruction files, and comments that explain workarounds. Group the mistakes into classes; a class counts once it happened twice, or when an existing rule is broken because nothing enforces it. Then inspect the changed files (`full`: the scope) for weeds of the same classes.
   - **Comments:** run the comment pass in [comments.md](comments.md).

   Taste-only differences are not weeds.
2. **Pick the fix level for each class**, top first; stop at the highest level that prevents the mistake:

   | Level | Fix | Here |
   | --- | --- | --- |
   | 1 | Architecture: one owner per piece of state, one way per task, internals hidden so the wrong import fails, dead and legacy paths deleted | apply only dead code and forward-only layers; the rest is a proposal |
   | 2 | Types: the compiler rejects the bad state; external data parsed at the boundary | proposal |
   | 3 | Lint or CI check whose error names the file, type or function to use instead; if the pattern is common, fail only when a change adds more | apply when small |
   | 4 | Behaviour test, only for an item on `~/.claude/skills/pulizia-test/SKILL.md`, Keep list | proposal |
   | 5 | Prose rule, only for a judgment call: made prominent, with an example of the failure | hand to `pulizia-documenti` |

   Never leave a prose restatement beside a check you just added.
3. **Show the table** to Mattia: class, evidence (commits, `file:line`), level, what you will apply, what goes to proposals. Wait for his yes. (Under `pulizia-codebase` you ask in the same conversation; as a Tracer worker you send the table to the tracer, which asks him.) Every "leave it" becomes a `new-decisions` row.
4. **Apply in small units** on a branch. Each unit: known-good state, one change, run the check, proceed only when green. Subtraction before construction. Smallest diff that solves it. One commit per class.
5. **Fix the root, not the symptom.** The root cause is the first place the system did something it should not. Guards, retries, swallowed errors, clamped values and discarded state hide a bug: they are never the fix. Fix the pattern in every place it appears within scope; report the rest as open.
6. **Prove** each unit with [proof.md](proof.md): a new check fails on a real past mistake (one of the commits that fixed it), fresh full commands, blast radius for anything shared. Then the project's full gate.
7. **Rule table.** In the repo's agent instruction file keep a table: rule | what enforces it. Add the row for each new check; drop a rule whose mistake can no longer happen. Name the check, never this skill.
8. **Return** the result block (`branch`, `proof`, `changes`, `new-decisions`, `new-open`, `registro`, `proposals`). Run alone, write the Traccia history document yourself per `~/.claude/skills/pulizia-codebase/storico.md`.

## Dead code proof

Remove a symbol only when a search of the whole tracked tree, strings included, finds no import outside tests, no dynamic dispatch (getattr, registries, routes, handlers by name), no script, eval, config or CI use, and no caller in another language reading it, and it is not part of a published interface (package exports, public endpoints, a CLI, a documented API). Tests that exercise only the removed symbol go with it; list each one in `changes` with the symbol it covered. A test that also covers live behaviour goes to `pulizia-test` instead. Unclean proof: remove nothing, add a `new-open` row with what you found. Planned-but-unused code is Mattia's call: ask, then record the answer as a decision.

## Report

First the numbers, before and after: production lines in scope, dead-code findings, lint warnings. Then per class: evidence, the level you picked and why a higher one did not work, the units changed with their proof (command, output, the past mistake the check now catches), the updated rule table, open work, proposals, and an Attention list for weak evidence, skipped checks or risky choices ("No flags" is valid). An audit-only request stays a report.

## Rules

- Stay inside the agreed fence: land the smallest in-scope fix, report the rest.
- Boring code that is clear, local and unlikely to grow stays.
- Never write a skill name, tracker name or issue key into a client repo.
