---
name: pulizia-test
description: "Use when a test suite needs cleaning: too many tests, a slow or flaky suite, tests that guard nothing important, duplicate, misplaced or skipped tests, or a periodic cleanup run from pulizia-codebase over tests touching recently changed code."
argument-hint: "[path or test folder]"
---

# Pulizia test

Few tests, each one important. A test earns its place only by guarding an item on the keep list below; every other test is clutter that costs suite time, flakes and agent attention, and this skill deletes it, one category at a time. The burden of proof sits on the test: it stays when you can name the keep-list item it guards.

## Keep list

A test stays only when it guards one of these, at the project's scale and stage:

1. **Money:** prices, payments, invoices, billing, anything whose bug costs money.
2. **Data:** storage, migrations, imports and exports, anything whose bug loses or corrupts saved data.
3. **Security:** login, permissions, secrets, input crossing a trust boundary.
4. **Contracts:** what other systems rely on: public APIs, webhooks, file and wire formats, CLI flags others script against.
5. **Repeat bugs:** a bug that happened twice (two fixes in git or the tracker).

Guarding means the test goes red when that behaviour breaks. Two tests guarding the same item: the cheaper one stays. This list is the single home of the rule; other skills point here.

## Input

Run from `pulizia-codebase`, you receive the input block (repo, `part: test`, base, head, changed, decisions, open). Run alone (`/pulizia-test [path]`): derive it yourself, following `~/.claude/skills/pulizia-codebase/storico.md`, Running one part alone. The base is the `test` row's SHA in the Traccia history document, or `full` when there is none or it is not an ancestor of `main`; ask Mattia only for what you cannot derive. A decision in the input that covers a test stays decided: skip that test unless its file's hash and the covered lines changed.

## Phases

Finish each phase before the next.

| Phase | Done when |
| --- | --- |
| 1. Scope | every test in scope is listed with the production path it exercises |
| 2. Baseline and judge | the baseline is recorded and every test in scope names its keep-list item with evidence, or carries a delete category |
| 3. Prove and apply | every category is proven (proof.md), deleted in its own commit, and the full gate is green |
| 4. Return | the result block is sent |

### 1. Scope

- `base: full`: every test file in the given path (default: the whole suite).
- Otherwise: verify that base and head exist and base is an ancestor of head. List production paths changed `base..head`, both sides of renames, plus changed config, schema and package files. Then find the tests that **exercise** those paths, directly or through callers, including test files that did not change. Use the runner's own tools first (per-test coverage contexts, dependency queries, import graphs); a name match or a folder only seeds the search.
- Test-only changes that touch no changed production path are out of scope.
- An unclear link (dynamic loading, subprocesses, shared harnesses) goes to `new-open`, never to a verdict.

### 2. Baseline and judge

**Baseline**, with the project's own commands, in a clean environment. Record each command and its exit code:
- test count: declarations and executed cases (parameter rows included), kept separate;
- lines of test code;
- suite time, and per-test time from the runner (`--durations=0`, a JSON reporter, `go test -json`);
- flake rate: test jobs on the default branch's CI in the last 30 days that failed and then passed on the same commit, per test where the log names it. No CI history: `unknown`; never loop the suite to measure it;
- skips and failures;
- when a coverage tool is already set up: per-file coverage of the production files behind keep-list items.

**Judge, cost first:** slowest and flakiest tests first, then the rest. For each test, name the keep-list item it guards, with the production path and the assertion that goes red when it breaks. No item: give it a **delete category**, for example:
- types or the compiler already prove it;
- framework, DOM or language behaviour (a click calls its handler, a map maps);
- timers, sleeps and waits around behaviour no keep-list item needs;
- snapshots and layout;
- internals and call shapes (`toHaveBeenCalledWith` on a private helper);
- mocks that implement what they assert, assertions on data the test built itself, self-comparisons, assertion-free probes;
- a one-off bug regression;
- a duplicate of another test's assertion.

A keep-list test with a weak assertion: **repair** it when no other test guards the item; otherwise it is a duplicate. A keep-list test in the wrong owner's suite: **move** it.

**Failing and skipped tests:** a test that fails on the baseline is a possible product bug: report it, never delete it. Unskip a skipped test and run it: failing, report it the same way; passing, judge it like any other. A conditional skip with a real platform reason is fine.

Show Mattia one table **by category**: category, test count, suite time it saves, 2-3 sample test IDs, and why none guards a keep-list item. Below it, one row each for deletes that touch keep-list code (proof.md), repairs, moves and failing tests. Wait for his yes before phase 3, unless the input says he already approved. Every "leave it" becomes a `new-decisions` row.

### 3. Prove and apply

On a branch, one category at a time:
1. **Prove** the category with [proof.md](proof.md).
2. **Delete** its tests in one commit. Remove a production seam only those tests used, with evidence that no caller, export or config needs it.
3. **Run** the project's full gate (the command the repo's docs name). Green: next category. Red: put back the tests the failure points to, list them in `new-open` with the failure, rerun until green, then carry on.

Last, rerun the baseline commands: every keep-list test still executes, and keep-list coverage did not drop.

### 4. Return

Send the result block (`branch`, `proof`, `changes`, `new-decisions`, `new-open`, `registro`, `proposals`). `changes` has one line per category: name, tests removed, proof. Before and after: tests (declarations, executed), lines of test code, suite time, flake rate, the five slowest tests. Run alone, also write the Traccia history document yourself, following `~/.claude/skills/pulizia-codebase/storico.md` (it creates the document when missing, and moves the `test` SHA only once the branch is merged into `main`; until then the branch is recorded as pending).

## Rules

- Keep-list tests keep every valid assertion; expected product behaviour and the gate stay as they are.
- Mutation edits never reach a commit: check the source is restored, even after an interruption.
- A test edit is a test-only change: production code changes only to delete a seam that only tests used.
- Test-writing rules for the repo's `AGENTS.md` go to `proposals` as checks first; prose only for what no check can catch.
- Client repos: no skill names, tracker names or issue keys in commits, test names or comments.
