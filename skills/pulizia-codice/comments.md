# Comment pass (pass step 1, every comment in scope)

Read **every** comment in the files in scope, one by one: line and block comments, docstrings, commented-out code, banners, lint and type suppressions. Scope is the run's changed files (`full`: the whole repo), never vendored, generated or third-party code.

## The keep list

Only these stay:
- Legal or license headers.
- Non-obvious behaviour forced by something outside our control: an external dependency, platform, vendor or protocol.
- Formatter directives (`prettier-ignore`, `fmt: off`). A lint suppression stays only when its rule is faulty, pedantic or style-only.
- Doc comments that define a public API contract.
- Issue or RFC links that explain a constraint the code cannot express.

Everything else goes, except a true warning about our own code (next section): narration of what the code does, banners, commented-out code, restated names. **When unsure whether a keep-list item applies, the comment goes.**

## Our own surprises

A comment explaining a surprise in **our** code is not a keeper: the code should make it obvious. Flag the exact symbol `MUST KILL` with one line: the reshape that makes the behaviour obvious without prose (rename, extract, a type, a restructure). Every `MUST KILL` fix, however small, goes to `proposals` with its risk, and Mattia picks. The comment stays until its fix lands, so the warning never goes before the trap does; a fix he turns down keeps its comment and becomes a `new-decisions` row.

## Suppressions

`eslint-disable`, `@ts-ignore`, `@ts-expect-error`, `# type: ignore`, `# noqa`, `#[allow(...)]` and the like: look up the rule. If it catches real bugs or protects correctness or safety, flag the guilty symbol `MUST KILL`: the code fix is a proposal, and the suppression stays until that fix lands, so the gate stays green.

## Warnings and long justifications

`IMPORTANT`, `do not remove`, `too risky`, `fine for now` and long justifications are a lead, not proof. Read the nearby code; if the claim is not obvious there, trace the named symbol or call. It stays only when it is a keep-list item proven true today on a live path. Proof is the code path plus a test, a recorded fixture or the vendor's documentation; never a live call to a paid or production service. True today but about our own code: Our own surprises, above. Otherwise delete it. Never shorten a non-keeper into a smaller excuse.

## Keep them from coming back

Turn on two rules in the project's existing linter, even with no past mistake to show: no commented-out code, and no suppression without a written reason (ruff `ERA001`; typescript-eslint `ban-ts-comment` with `allow-with-description`; clippy `allow_attributes_without_reason`; or the stack's equivalent). Kept suppressions get their reason in the same commit. A rule that needs a new dependency is a proposal. Whether a comment is useful stays a judgment for this pass: lint cannot make it.

## Output

In the approval table: per file, how many comments go, plus each kept warning with the proof that it holds, each `MUST KILL` flag with its one line and risk, and the lint rules to turn on. After the yes, the deletions land as one commit of comment-only changes (`git diff` shows only comment lines), then the full gate; the lint rules land as a second commit, proven per [proof.md](proof.md).

Source: the comment-sicko agent of cursor/plugins pstack.
