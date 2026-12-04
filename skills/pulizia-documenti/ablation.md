# Blinded ablation (phase 5, optional)

Measures whether the remaining text helps agents do real work. Run it only after Mattia says yes to its budget (about 9 runs per task plus judging); otherwise skip it and say so in the report. Everything here (harness, transcripts, raw scores, the pre-registration) stays in private notes, never in the repo.

## Setup

1. **Tasks:** pick 1-2 real repo tasks with an objective rubric (tests that must pass, behaviours to show) and stress tests that probe the rules the text carries (a client-repo leak trap, a forbidden command, a scale judgment).
2. **Pre-register the prune rule** in a private file before the first run, then record its path and `sha256sum` in the epic or report. Example: "drop the larger text set unless its median beats the smaller by at least 2 points". The rule does not change after the first run.
3. **Conditions**, on commits that differ only in the text:
   - A: full instructions (the current text).
   - B: domain-only (the project's own domain docs, no process rules).
   - C: minimal root only (one short root file).
4. **Replicates:** 3 fresh, isolated runs per condition (own worktree, own session, same model and effort). At most 3 runs at once.

## Grading

- A separate judge model, not the one that ran the task, grades blinded diffs and built artifacts against the rubric. It never sees the condition labels.
- Automated probe tests run on every result and count in the score.
- Audit each transcript for which instruction files were actually opened, and count them per condition.

## Decision

Apply the pre-registered rule to the medians. Report scores per condition, the files each condition opened, and where the text helped or hurt (a rule that prevented a failure, or one that caused over-process). A failure mode seen in 2+ runs becomes a test or lint in phase 4's way, never new prose.
