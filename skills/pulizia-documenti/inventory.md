# Inventory and classification (phases 1 and 2)

## Phase 1: Inventory

List every text an agent reads in this project, with its size in bytes (`wc -c`):

- Startup docs: `CLAUDE.md`, `AGENTS.md`, `CLAUDE.local.md`, and nested copies in subfolders (`git ls-files '*CLAUDE.md' '*AGENTS.md'`, plus untracked ones).
- `README*`, `docs/**`, ADRs, glossaries.
- Repo skills (`.claude/skills/**`, `skills/**`), agent and command files, cursor rules (`.cursor/rules/**`, `.cursorrules`), Copilot instructions.
- Code comments written as instructions to agents (grep for `AGENT`, `NOTE FOR`, `IMPORTANT:`, `Claude`).
- The agent's local memories for this project (Claude: the project's `MEMORY.md` and the files it indexes under `~/.claude/projects/<project>/memory/`).
- The tracker's project memories and documents, when the session has a tracker (Traccia: `list_memories`, `list_documents`).

**Usage, where transcripts exist** (`~/.claude/projects/<project>/*.jsonl`): count which of these files agents actually opened (Read calls and `cat`/`sed`/`head` in Bash) and how often, per kind of session. A prior retro's data file in private notes counts as a source. Files no session opened go in their own list.

Output: one table, file | bytes | always loaded or by pointer | reads (sessions / total). Keep it in private notes, not in the repo.

## Phase 2: Classify every claim

A claim is one instruction, fact or rule. Give each claim in scope exactly one class:

| Class | Test | Action in phase 4 |
| --- | --- | --- |
| **Restates** | An agent finds it by reading the code, types, config, `--help` or a script's header | Delete |
| **Enforceable** | A lint, type check, typed API, script check or test could reject the violation | Build the check with a test, wire it where the docs say to run it, then delete the prose |
| **Stale** | The code, a script or a newer decision contradicts it | Fix it or delete it |
| **Duplicate** | The same meaning lives in another file | Keep one home, point to it from the others |
| **Private** | It names something colleagues must not see (list below) | Move to untracked local notes |
| **Judgment** | Only a person or agent deciding in context can apply it | Keep, only if concise |
| **Rare path** | Correct and needed, but only on an uncommon branch | Move behind a pointer (a rare-case file) |

Verify a Restates or Stale class against the code itself (read the script, run `--help`), never against another doc.

**Private** means, in tracked files and commits: tracker issue keys and tracker names in client repos; machine names (every name in `~/.t3/machines.md`); personal paths; personal skill names. The full list lives in `~/.claude/skills/tracer/worker-rules.md` (Every worker) and `~/.claude/skills/close-the-day/SKILL.md` (step 3, README and docs); follow those, do not copy them.

**Enforceable, small or big:** build it in phase 4 only when it is small and testable (a format checker, a grep in an existing test script). A bigger conversion goes in the report as a proposal.

Output: the classification table, file | claim (short quote) | class | action. This is what Mattia approves before phase 4.
