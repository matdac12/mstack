# Proof for a removal (phase 3)

A removal is proven when a **named keeper** test goes red on a credible production fault that the removed test would also catch. One proof per distinct behaviour the removed test asserted.

## Choose the fault

- One line in production code, in the function the removed test exercises: flip a boundary, return a wrong value, drop or double an effect, raise a different error type.
- Credible: a mistake a real change could make, reaching the removed test's assertion. Name the removed test's expected outcome and the keeper's.
- Independent guards of one fix get one fault each: revert each guard separately.
- If the removed test protects no real contract (it only checks data it built, or a mock it configured), there is no keeper to mutate. Record the input, the assertion, the execution path, its setup effects and any exception it could raise uncaught, and why no production fault can reach its assertion. Show it in the approval table as its own row, marked **no contract**: it is removed only when Mattia approves that row.

## Run it

1. Isolated copy: a scratch worktree or copy with clean build outputs, never the working branch.
2. Run the keeper on unchanged code: green.
3. Apply the one-line fault to production only. Run the **same named keeper case**: it must fail at the intended assertion.
4. Restore the source (check with `git diff --exit-code` on that file) and rerun: green.
5. Optional: run the removed test on the fault too. When both fail, the proof is strongest.

Record per proof: removed test ID, keeper test ID, the fault (patch or its hash), the commands, and the observed results green -> red -> green.

## What does not count

- A crash, a timeout, a build failure or a broken harness: inconclusive, the test stays.
- An assertion changed to manufacture the red.
- Coverage staying equal: it shows execution, not assertion.
- A keeper that fails for a different reason than the fault (another guard, a setup error).

## Ledger row

```
removed | contract | keeper::assertion | fault | green->red->green | decision
```

Rows go into the result block's `changes`; inconclusive ones into `new-open` with the missing evidence.
