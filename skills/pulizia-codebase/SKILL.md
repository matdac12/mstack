---
name: pulizia-codebase
description: "Periodic cleanup of a whole project for agents: docs, code and tests, each in its own small reviewed change, picking up where the last run ended and never re-asking past decisions; plus a report-only setup audit. Invoke explicitly with /pulizia-codebase."
user-invocable: true
disable-model-invocation: true
argument-hint: "[repo or scope] | audit [repo]"
---

# Pulizia codebase

Keeps a project clean, deterministic and cheap in tokens for the agents that maintain it. Each run picks up where the last one ended, trusts it, and never asks Mattia again what he already decided. The work is done by three parts, each a skill of its own, each landing as its own small change:

| Part | Skill | Cleans |
| --- | --- | --- |
| documenti | `~/.claude/skills/pulizia-documenti/SKILL.md` | agent-facing text: instructions, docs, skills, memories |
| codice | `~/.claude/skills/pulizia-codice/SKILL.md` | dead code, forward-only layers, comments, mistake classes turned into checks |
| test | `~/.claude/skills/pulizia-test/SKILL.md` | tests outside its keep list (money, data, security, contracts, repeat bugs), slowest and flakiest first |

State between runs lives in one Traccia document per repo; its layout and read/write rules are in [storico.md](storico.md).

**Setup audit:** a report on what the project could enforce so agents make fewer mistakes (types, lint, tests, gates, past failures). It changes no code. Run it with `/pulizia-codebase audit`, or offer it on a project's first run; follow [audit.md](audit.md).

## The run

1. **Read the history** (storico.md, Read). No Traccia MCP: stop and say so. No document: this is the first run, every part `full`; in step 2's question, also offer the setup audit first.
2. **Set up, in one question** to Mattia with the answers pre-filled from the history: the repo, the scope (whole repo, a folder, or a branch or PR), which parts run (default all three), and that he wants fixes, not only a report. Wait for his answer.
3. **Pending branches first.** For each part with a `Branch in attesa`: merged into `main` since? Move its SHA and clear it. Not landed (storico.md, Pending branch)? Ask Mattia whether to finish it, drop it, or leave it. Left: that part is skipped this run. Dropped: delete the pending entry; the part starts from its old SHA.
4. **Base per part:** the part's SHA if it is an ancestor of `main`, else `full` with the reason. `head` is current `main` at this step (the audited revision), or the PR's head commit when the scope is a PR. `changed` is `git diff --name-status <base>..<head>`, renames included, limited to the agreed scope.
5. **Whole-repo checks, every run** (cheap, they catch rot outside the diff): broken links and paths in the active docs, docs no transcript opened (pulizia-documenti, inventory.md, Phase 1), and the leak check (`leak-check.sh <repo> <oldest base>..<head>`, or `HEAD` alone when any base is `full`) plus a grep of the working tree for the names in `~/.t3/machines.md`. Their findings go into the documenti part's input.
6. **Run the parts in order:** documenti, codice, test. For each, read its SKILL.md and follow it with this input block:
   ```
   repo: <path>   part: <documenti|codice|test>
   base: <sha>|full   head: <sha>
   changed: <paths changed base..head, or "all">
   decisions: <Decisioni rows for this part>
   open: <Aperti rows for this part>
   ```
   Each part shows its own approval table and waits for Mattia's yes, works on its own branch from `main` in its own worktree (`git worktree add`; never switch branches in the repo's main checkout, where other sessions may be working), and returns:
   ```
   branch: <name>|none   proof: <commands run, exit codes>
   changes: <one line per unit on the branch>
   new-decisions: <rows>   new-open: <rows>   registro: <rows>
   proposals: <bigger changes not made, one line each>
   ```
   Every "leave it" Mattia says is a `new-decisions` row, kept even if the run stops early.
7. **Review each branch independently** before it lands. Inside a Tracer: its review rules. Otherwise: `bash ~/.claude/skills/tracer/scripts/codex-quota.sh`; `ok` or `unknown` -> a Codex review via `delegate_task`; `low` or `blocked` -> Gemini Neon via `delegate_task`. Brief: the branch range, the part's skill, the project's `Scale:` and `Stage:` lines (from its private notes, else ask Mattia: the buckets depend on them), "no behaviour change, every removal proven" (for the test part also: "deleting tests outside `~/.claude/skills/pulizia-test/SKILL.md`, Keep list, is the intent; only a deleted keep-list guard is a finding"), and "sort findings into the buckets of `~/.claude/skills/tracer/reviewer-rules.md`, Buckets". One fix round on Fix now, then it is Mattia's call. File the review's Backlog in the project's Nice to have milestone yourself (`~/.claude/skills/tracer/merge.md`, Backlog filing); `Aperti` keeps only each part's own unresolved items, never review findings. Then `leak-check.sh <repo> main..<branch>` on the final branch: clean before it lands.
8. **Land** each reviewed branch the project's normal way (merge to `main` only on Mattia's yes, or a PR). Landed: after a whole-repo run its SHA moves to the `head` it audited; a folder or PR run leaves it (storico.md, SHA main). Not landed yet: `Branch in attesa` gets `<branch>@<reviewed sha>`.
9. **Report:** one scorecard, a section per part (what changed with its proof, sizes before and after, decisions taken, open items, proposals), then the whole-repo check results. Under one screen; details in the branches.
10. **Write the history** once (storico.md, Write).

## In a Tracer session

An epic with one issue per part that runs, each done by a worker on its own branch under the tracer's rules; the tracer asks Mattia the approval tables and writes the history at the end.

## Rules

- Product behaviour never changes. Every removal carries its proof.
- Parts run one at a time; a part's branch never mixes in another part's changes.
- Decisions hold until their file changes where they apply (storico.md).
- Client repos: no skill name, history document name, tracker name or issue key in commits, code or docs.
- Blinded ablation is not part of a run; it happens only when Mattia asks for it (pulizia-documenti, ablation.md).
