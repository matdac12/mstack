# Comment pass (pass step 1, every comment in scope)

Read **every** comment in the files in scope, one by one: line and block comments, docstrings, commented-out code, banners, lint and type suppressions. Scope is the run's changed files (`full`: the whole repo), never vendored, generated or third-party code.

## The keep list

Only these stay:
- Legal or license headers.
- Non-obvious behaviour forced by something outside our control: an external dependency, platform, vendor or protocol.
- Formatter directives (`prettier-ignore`, `fmt: off`). A lint suppression stays only when its rule is faulty, pedantic or style-only.
- Doc comments that define a public API contract.
- Issue or RFC links that explain a constraint the code cannot express.

Everything else goes: narration of what the code does, banners, commented-out code, restated names, workaround explanations. **When unsure whether a keep-list item applies, the comment goes.**

## Our own surprises

A comment explaining a surprise in **our** code is not a keeper: the code should make it obvious. Delete the comment and flag the exact symbol `MUST KILL` with one line: the reshape that makes the behaviour obvious without prose (rename, extract, a type, a restructure). `MUST KILL` flags go to `proposals`; this skill does not reshape the code itself.

## Suppressions

`eslint-disable`, `@ts-ignore`, `@ts-expect-error`, `# type: ignore`, `# noqa`, `#[allow(...)]` and the like: look up the rule. If it catches real bugs or protects correctness or safety, flag the guilty symbol `MUST KILL`: the code fix is a proposal (unless it is a small fix inside this skill's limits), and the suppression stays until that fix lands, so the gate stays green.

## Warnings and long justifications

`IMPORTANT`, `do not remove`, `too risky`, `fine for now` and long justifications are a lead, not proof. Read the nearby code; if the claim is not obvious there, trace the named symbol or call. It stays only when it is a keep-list item proven true today on a live path. Proof is the code path plus a test, a recorded fixture or the vendor's documentation; never a live call to a paid or production service. Otherwise delete it, with a `MUST KILL` flag when it guards our own code. Never shorten a non-keeper into a smaller excuse.

## Output

In the approval table: per file, how many comments go, plus each kept warning with the proof that it holds, and each `MUST KILL` flag with its one line. After the yes, the deletions land as one commit of comment-only changes (`git diff` shows only comment lines), then the full gate.

Source: the comment-sicko agent of cursor/plugins pstack.
