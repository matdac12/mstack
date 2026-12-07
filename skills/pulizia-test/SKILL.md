---
name: pulizia-test
description: "Use when a test suite needs cleaning: tests that prove nothing, duplicate or misplaced tests, skipped tests, tests pinned to internals, or a periodic cleanup run from pulizia-codebase over tests touching recently changed code."
argument-hint: "[path or test folder]"
---

# Pulizia test

A test earns its place by failing when a behaviour users can observe breaks, and by passing when only the internals change. This skill removes, merges or repairs tests that fail that bar, and **proves** every removal: a named keeper test goes red on a one-line production fault. Zero removals is a valid result. There is no target count.

## Input

Run from `pulizia-codebase`, you receive the input block (repo, `part: test`, base, head, changed, decisions, open). Run alone (`/pulizia-test [path]`): derive it yourself, following `~/.claude/skills/pulizia-codebase/storico.md`, Running one part alone. The base is the `test` row's SHA in the Traccia history document, or `full` when there is none or it is not an ancestor of `main`; ask Mattia only for what you cannot derive. A decision in the input that covers a test stays decided: skip that test unless its file's hash and the covered lines changed.

## Phases

Finish each phase before the next.

| Phase | Done when |
| --- | --- |
| 1. Scope | every test in scope is listed with the changed production path it exercises and the evidence for that link |
| 2. Baseline and judge | the baseline is recorded and every test in scope has a verdict with its evidence |
| 3. Prove, apply, verify | every removal has its proof, the changed suite and the project's full gate are green, coverage reconciles |
| 4. Return | the result block is sent |

### 1. Scope

- `base: full`: every test file in the given path (default: the whole suite).
- Otherwise: verify that base and head exist and base is an ancestor of head. List production paths changed `base..head`, both sides of renames, plus changed config, schema and package files. Then find the tests that **exercise** those paths, directly or through callers, including test files that did not change. Use the runner's own tools first (per-test coverage contexts, dependency queries, import graphs); a name match or a folder only seeds the search.
- Test-only changes that touch no changed production path are out of scope.
- An unclear link (dynamic loading, subprocesses, shared harnesses) goes to `new-open`, never to a verdict.

### 2. Baseline and judge

**Baseline**, with the project's own commands, in a clean environment: test IDs including parameter rows, counts of declarations and executed cases kept separate, per-file line and branch coverage of the production files in scope, skips, failures, suite time. Record each command and its exit code.

**No coverage tool?** Add one row to the approval table proposing it (the tool the stack already supports: pytest-cov, c8, `go test -cover`, ...). Without Mattia's yes, skip every coverage step and say so in the report; proofs in phase 3 still run.

**Judge each test** against two imagined edits:
- Break the behaviour (a wrong value, a skipped or doubled effect). A test that still passes proves nothing.
- Change the internals and keep every observable result. A test that fails is pinned to the implementation.

Look for: assertion-free probes; "does not throw" on a path that cannot throw; self-comparisons and expected values computed by the code under test; assertions on data the test built itself; mocks that implement the asserted behaviour; duplicate invocations of one contract; call-shape assertions on internals; error message asserted where callers branch on the error type; names that promise more than the assertions check; tests whose only purpose is keeping a test-only export alive.

**Keep** a test that independently guards a public API, protocol, config, migration, storage, security, platform or default-value contract; observable call ordering; a regression with a credible failure mode. A test that fails on the baseline is a possible product bug: report it, never delete it.

**Skipped tests:** unskip and run before judging. Passing: judge it like any other. Failing: report as a possible product bug. A conditional skip with a real platform reason is fine.

**Verdict per test:** keep, repair (tighten a weak assertion), consolidate (merge into a keeper, every distinct case preserved, parametrize when the bodies match), move (to the owner's suite), or delete. For each non-keep verdict record: the contract, the input, the assertion, a credible defect, and the keeper with its distinct assertion. Coverage, duplication, flakiness or runtime never authorise a deletion alone: two tests with identical coverage can assert different things.

Show Mattia the verdict table (only non-keep rows, plus any proposal rows) and wait for his yes before phase 3, unless the input says he already approved. Every "leave it" becomes a `new-decisions` row.

### 3. Prove, apply, verify

Work in small batches, one owner area at a time, on a branch. Each batch: known-good state, one change, run the check, proceed only when green.

- **Prove** each delete or consolidate verdict with the procedure in [proof.md](proof.md) before editing the test, an exact duplicate included (its proof is quick). A proof that is inconclusive keeps the test and adds a `new-open` row.
- **Apply:** consolidate assertions into the keeper first, then remove. Remove a production seam that only tests used only with evidence that no caller, export or config needs it.
- **Verify:** rerun the changed tests and their neighbours, then the project's full gate (the command the repo's docs name). Remeasure per-file coverage with the baseline settings; investigate any drop. Check that every intended case still executes.

### 4. Return

Send the result block (`branch`, `proof`, `changes`, `new-decisions`, `new-open`, `registro`, `proposals`). Each removal line names: removed test, contract, keeper and assertion, fault, result. Before and after: declarations, executed cases, per-file coverage, suite time. Run alone, also write the Traccia history document yourself, following `~/.claude/skills/pulizia-codebase/storico.md` (it creates the document when missing, and moves the `test` SHA only once the branch is merged into `main`; until then the branch is recorded as pending).

## Rules

- No removal without proof (above). Unclear cases stay, with the missing evidence named.
- Never weaken a valid assertion, change expected product behaviour, or adjust a gate to hide a failure.
- Mutation edits never reach a commit: check the source is restored, even after an interruption.
- A test edit is a test-only change: production code changes only to delete a seam that only tests used.
- Test-writing rules for the repo's `AGENTS.md` go to `proposals` as checks first; prose only for what no check can catch.
- Client repos: no skill names, tracker names or issue keys in commits, test names or comments.

Sources: lessons distilled from public test-audit skills (openclaw/openclaw, garrytan/gstack, simstudioai/sim, mblode/agent-skills), cursor/plugins pstack, obra/superpowers, mattpocock/skills, Kent Beck's Test Desiderata and Google's testing guidance.
