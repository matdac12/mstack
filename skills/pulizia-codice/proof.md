# Proof and blast radius (pass step 6)

## Prove the work

Check the real thing: run the code, read the actual value, inspect the diff. File times, self-reports, cached output and "it compiles" are proxies. When a check fails, suspect the observation before the system.

Before any status claim:
1. Name the command that proves it.
2. Run it fresh and complete.
3. Read the full output, the exit code, the failure count.
4. Confirm the output shows the claim; otherwise state the real status with the evidence.

- **A new check** (lint, CI script): run it on the commit before one of the past fixes (or re-apply the past mistake in a scratch copy): it fails, and its message names the fix. Run it on the fixed tree: it passes. Run the same command locally and as CI runs it.
- **Dead code removed:** the dead-code search output, then the full gate green.
- **A layer inlined:** the full gate green; the diff shows the caller now calls the target directly.
- A helper or subagent saying "success" is not evidence: read the diff and run the proof.

Script a check when you can; a rerunnable script beats a one-time look.

## Blast radius (for anything shared: a public symbol, a config key, a wire format)

Find the one or two facts the change is safe because of, and push each as far down this list as is cheap; say where it stopped:
1. Said so: worthless alone.
2. Pointed at the line: a real `file:line`, or the library's source.
3. Walked the failure step by step and it does not reach.
4. Ran it: a small script or test that calls the real code and fails loud if the fact is false.
5. Reproduced it in the running app.

Steps:
1. Read the change: symbols added, changed, deleted, and what now behaves differently beyond the diff.
2. Find the one fact it is safe because of.
3. Look where search stops: the library source at its pinned version, JSON an API returns, a DB column, a wire format, another language reading the same bytes, a feature flag, code three hops downstream.
4. Each risk: real chance and real cost. Confirmed risks with `file:line`; cleared ones listed apart. A search that finds nothing is an answer; never invent a caller.
5. Prove the one fact by running code, and paste what happened.
