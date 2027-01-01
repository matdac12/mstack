#!/usr/bin/env bash
# Prints the launch messages, so none is written from memory. Fill every <...>.
#   brief.sh worker      any worker thread (workers.md, Brief)
#   brief.sh handoff     the document for a brief longer than a screen (handoff.md)
#   brief.sh pointer     the message that points a worker at that document
#   brief.sh subtracer   a sub-tracer's first message (subtracer.md, Launch)
#   brief.sh cloud       a cloud worker's brief (cloud.md, Launch)
# Exit 2 on usage.
set -euo pipefail

case "${1:-}" in
  worker)
    cat <<'EOF'
Do <ISSUE-ID> in the <project> repo (this worktree, branch `<branch>`, based on the local <defaultBranch>).

First step: load your tracker's tools (Traccia); missing means say so in your report. Then read ~/.claude/skills/tracer/worker-rules.md and follow it (sections: Every worker, plus Code work or Design, prototype and docs).

Report: when the work is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID><, environmentId <ID>, on a linked machine>, mode `queue` (worker-rules.md, Report back). Send it without waiting for anyone's approval, unless this brief says Mattia works with you in this thread; then send it once he approves the outcome. Until then, progress stays in this thread.

## The issue
<title, expected result and what proves it, constraints; leave the how open>
Images: <absolute paths of Mattia's sketches, screenshots or drawings, copied to the worker's machine: pass the file, not a description | none>
Mattia's words: "<verbatim, when from his feedback or a hand check>"
Owns: <files you may change; in a parallel wave, your section of each shared doc>. Do NOT touch: <files owned by another worker, and who>.
Checks: <the smallest set that proves this change, and where it runs. A fork or a thin layer on someone else's code: only our own tests and one build, never their suite. Linux when a Linux machine is on, not Windows>
Hand check data: <when Mattia checks by hand: which test data must be real>
Skill: <kinds.md's choice, `none` included, plus any domain skill; required for code work>
Repo: <personal | client>. Tracker: <Traccia | none>. Away mode: <on | off>.
Linux machine: <`<ssh>` `<remote root>` for remote-run.sh, Windows workers only; `wsl` `'<wsl root>'` when the Linux machine is off | none (also for a worker that already runs on it)>
Private project notes: <paths, if any; read first>
Scale: <project scale from private notes; keep out of every committed file>
Preview: <when running: URL and login (never commit)>
EOF
    ;;
  handoff)
    cat <<'EOF'
# Task: <title>
**Date** · **Repo** (personal | client) · **Issue** · **Branch** (based on <defaultBranch>) · **Kind** (kinds.md; name the skill) · **Away mode** (on | off) · **Linux machine** (`<ssh>` `<remote root>` for remote-run.sh | none)

## What to do
First step: load your tracker's tools, or say in the report they are missing. Then 2-5 plain sentences.
## Context you need
Why, and background not obvious from the code.
## Read first
- `path` or URL: what to look for (Mattia's sketches and screenshots as files, not described)
## Ownership
Owns: <files; in a parallel wave, its own section of each shared doc>. Do NOT touch: <files, and who owns them>.
## Constraints
## Definition of done
Checklist with the commands to verify, ending with the in-thread review pass (worker-rules.md, Code work). A hand check: which test data must be real (files that must open, a real account).
## Out of scope
## Reporting
<the line: read ~/.claude/skills/tracer/worker-rules.md first and follow it; then the Report: paragraph of `brief.sh worker`, word for word, with thread <ORCHESTRATOR_THREAD_ID> (and its environmentId on a linked machine)>
## Skill
<kinds.md's choice, `none` included, plus any domain skill; required when the task writes code>
EOF
    ;;
  pointer)
    cat <<'EOF'
Your task for <ISSUE-ID> is in /abs/path/.t3/private/<repo>/<file>.md (outside your worktree; never commit it).
Read it first, then carry out the task. When it is done, your last act is one REPORT sent with `t3_thread_send` to thread <ORCHESTRATOR_THREAD_ID>, mode `queue` (its Reporting section).
EOF
    ;;
  subtracer)
    cat <<'EOF'
/tracer

You are the sub-tracer for <EPIC-ID>, epic branch `<epic>`. Parent thread: <PARENT_THREAD_ID><, environmentId <WINDOWS_ENV_ID> if on the Linux machine>. These overrides win over the skill:
- Your worktree is your "main checkout" and `<epic>` is your `<defaultBranch>`; preflight accepts that. First seed it: `bash ~/.claude/skills/tracer/scripts/seed-worktree.sh <your worktree>`. Your workers branch from `<epic>`; you merge them into it following merge.md (review, full checks, rebase notices), running `land.sh` as `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh merge ...`.
- You never push to origin, open PRs, or merge into `<realDefaultBranch>`. merge.md's Push section does not apply.
- Machine: <you run on the Linux machine: spawn your workers here | you run on Windows with the Linux machine <label> at <ssh> <remote root>: sync `<epic>` with `TRACER_DEFAULT=<epic> bash ~/.claude/skills/tracer/scripts/land.sh sync ...`, branch workers there from `local/<epic>`, pass `local/<epic>` to `remove-worktree.sh`, never fast-forward its main checkout onto `<epic>` | Windows only>.
- Model and skills are decided: workers run <model> and use <skill from kinds.md, e.g. /implement on line 1>. Do not ask again.
- Epic and sub-issues: <IDS>. A sub-issue goes In Review when merged into `<epic>`, Done once hand-checked (or at merge if none). Leave the epic In Progress; the parent closes it.
- Grants and away mode from the parent: <none | restated>. You run no heartbeat: the parent watches you, and on its nudge you check your workers once (away.md, Each heartbeat run).
- Order and parallelism follow issue `blockedBy` edges. Grant the machine lock one worker at a time for timed runs or app swaps.
- Ask Mattia directly in this thread for hand checks and decisions. Start his hand-check preview only after every ticket is merged or stuck, the full suite (including service-gated variants) is green, and any epic review + fix round are merged and verified.
- A stuck ticket holds up only itself and what depends on it: leave its branch out of `<epic>`, finish the rest, and list it in the report with its branch and what it needs.
- Report to the parent only when every ticket is done or stuck, via `t3_thread_send` (mode `queue`) as one message and your last act: final branch + SHA, worktree clean, per-ticket summary, checks with real output, hand-check results, open decisions, Backlog findings filed in Nice to have (merge.md, Backlog filing); the parent does not file them again.
- AGENTS.md product rules still hold.
EOF
    ;;
  cloud)
    cat <<'EOF'
You are a cloud worker. Do only <ISSUE-ID>, on branch <branch>, already checked out. Nobody watches this session: never wait for an answer.
1. Load the Traccia tools, read the issue and AGENTS.md / CLAUDE.md, set the issue In Progress. No Traccia tools: go to step 6 as blocked.
2. Install dependencies. Make the smallest change that meets the issue. Show the problem first with a failing test or script; commit a test only if it guards money, data, security, contracts or a repeat bug.
3. Review your own diff, then run <full check> once on the final commit (a pre-push hook that runs it counts). Report real output.
4. Commit and push to this branch only: no PR, no other branch, no force, no skipped hooks. End commit messages with "Co-Authored-By: <model> <noreply@anthropic.com>" and no session link. <client: no issue keys or tracker names in code, commits or docs.>
5. Comment on the issue: [CLOUD-REPORT] status (done | blocked, with one precise question), branch @ SHA, what changed, checks with exit codes, red first, findings left open, not verified. Leave the status alone.
6. Last act: curl -sS -X POST '<webhook URL>' -H 'Content-Type: application/json' -d '{"issue":"<ISSUE-ID>","status":"<done|blocked>"}'. Never write that URL anywhere.
Owns: <files>. Do NOT touch: <files, and whose>. <constraints>
EOF
    ;;
  *) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
esac
