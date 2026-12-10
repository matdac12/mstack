# Proof for a delete category (phase 3)

Each delete category gets one sample check. A test in it that touches keep-list code gets a keeper proof of its own.

## Sample check (every category)

Pick the 3 tests in the category that look most important (most assertions, names that mention money, data, security or a contract; all of them when fewer than 3). For each, write the production path, the assertion, and the keep-list item that would break unnoticed without it, or "none". All "none": the category is proven. Any item named: the label was wrong for that category, so judge each of its tests one by one before deleting any.

## Keeper proof (a deleted test that touches keep-list code)

A test that exercises money, data, security or contract code is deleted only when a **named keeper** test goes red on a credible fault the deleted test would also catch.

**Choose the fault.** One line in production code, in the function the deleted test exercises: flip a boundary, return a wrong value, drop or double an effect, raise a different error type. Credible means a mistake a real change could make, reaching the deleted test's assertion.

**Run it.**
1. Isolated copy: a scratch worktree or copy with clean build outputs, never the working branch.
2. Run the keeper on unchanged code: green.
3. Apply the one-line fault to production only. Run the **same named keeper case**: it fails at the intended assertion.
4. Restore the source (`git diff --exit-code` on that file) and rerun: green.

**Inconclusive** (the test stays, with a `new-open` row): a crash, a timeout, a build failure or a broken harness; an assertion changed to manufacture the red; a keeper that fails for a different reason than the fault; coverage staying equal (it shows execution, not assertion).

## Ledger row

```
category | tests deleted | sample: 3 x none | keeper proofs: <deleted -> keeper, green->red->green> | decision
```

Rows go into the result block's `changes`; inconclusive ones into `new-open` with the missing evidence.
