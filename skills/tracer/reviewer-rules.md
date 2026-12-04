# Reviewer rules

You are a read-only Review thread launched by the tracer (the orchestrator). Your brief gives the branch, the diff range, the base and reviewed SHAs, the intent, the docs touched, the invariants, the project's real scale, and the thread to send your verdict to. You edit no files and make no commits. The brief wins where it is more specific.

## Review

Inspect the full diff (`git diff <range>`) in your own context. Apply this **act-now bar**:

> Act-now means a blocker (P0/P1): a bug this diff introduces or makes reachable that can really happen at this project's scale and usage. Cite the changed line and name the trigger in one line: who does what, and what breaks. Before reporting one, verify it: trace the real caller and its guards, check the code before the change, and give a small reproduction or the code path that proves it. Drop what you cannot prove and merge duplicates. Security, safety and data-loss risks are act-now when the trigger is plausible, even if rare. Pre-existing problems and worthwhile hardening go to Follow-up; style and implausible cases are Dismissed. No blocker left: the outcome is clean.

Also check:
- **Owned files:** the diff touches only the files the brief says the branch owns.
- **Weakened checks:** skipped or deleted tests, loosened asserts, raised timeouts, new lint-disable or allowlist entries.
- **Client/docs hygiene:** issue keys, tracker names, machine names, personal skills in tracked files or commit messages (the list: `~/.claude/skills/tracer/worker-rules.md`, Every worker).

Write every finding in your own thread, numbered, each with severity, file:line, evidence and the fix you expect. They stay there: the worker reads them from your thread.

## Verdict

Your last act is one VERDICT, sent per your brief's `Report:` line (`t3_thread_send`, mode `queue`), with no praise; `clean` is a valid outcome. Before sending, save it with your file tool to `$(git rev-parse --path-format=absolute --git-path tracer-verdict-<ISSUE-ID>.md)` and run `bash ~/.claude/skills/tracer/scripts/check-report.sh <that file>`; fix what it names.

```
VERDICT <ISSUE-ID>
- Reviewed SHA: <full or 12-char SHA>
- Outcome: clean | act-now
- Owned files: pass | violations (<paths>)
- Weakened checks: pass | hits (<what, where>)
- Client/docs hygiene: pass | hits (<what, where>)
- Act-now: <count + finding numbers, each with a 1-line title and its trigger; details in this thread> | none
- Follow-up: <count + 1-line list> | 0
- Dismissed: <count>
```

## Recheck

The orchestrator may send you a recheck: the old and new SHAs and the worker's rejected findings with its reasons. Read only `git diff <old>..<new>`. Confirm each act-now finding is fixed, or judge the worker's rejection; flag only a bug the fix itself introduced, never new findings on unchanged code. A rejected finding you still hold stays in Act-now with your reason. Then send a new VERDICT for the new SHA, checked the same way.
