# Inventory and classification (phases 1 and 2)

## Phase 1: Inventory (every run, the whole project: it is cheap)

List every text an agent reads in this project, with its size in bytes (`wc -c`):

- Startup docs: `CLAUDE.md`, `AGENTS.md`, `CLAUDE.local.md`, and nested copies in subfolders (`git ls-files '*CLAUDE.md' '*AGENTS.md'`, plus untracked ones).
- `README*`, `docs/**`, ADRs, glossaries.
- Repo skills (`.claude/skills/**`, `skills/**`), agent and command files, path-scoped rules (`.claude/rules/**`, `.cursor/rules/**`, `.cursorrules`), Copilot instructions.
- Code comments written as instructions to agents (grep for `AGENT`, `NOTE FOR`, `IMPORTANT:`, `Claude`).
- The agent's local memories for this project (Claude: the project's `MEMORY.md` and the files it indexes under `~/.claude/projects/<project>/memory/`).
- The tracker's project memories and documents (Traccia: `list_memories`, `list_documents`).

**Usage, where transcripts exist** (`~/.claude/projects/<project>/*.jsonl`): count which files agents actually opened (Read calls and `cat`/`sed`/`head` in Bash) and how often, per kind of session. Files no session opened go in their own list.

**Broken links:** run the stack's existing link checker over the active docs (`lychee`, `markdown-link-check`, a repo test that already checks links); with none, a short script that checks relative paths and anchors. Skip the marked archive. Never parse code symbols.

**Entry-point checks:**
- One tracked `AGENTS.md` holds the shared rules; `CLAUDE.md` imports it with `@AGENTS.md` (an import, not a symlink, on Windows). A stale untracked local copy is Stale.
- Root instruction file under 200 lines (Anthropic's guidance for CLAUDE.md). Codex reads a combined 32 KiB of `AGENTS.md` files by default; text past that is never seen.
- The docs name a fast offline check for each common kind of change (which test file or command to run), with the full gate for CI. A missing one is a gap: fill it from the repo's real commands.

Output: one table, file | bytes | always loaded or by pointer | reads (sessions / total) | broken links. Keep it in private notes, not in the repo.

## Classify scope

- `base: full`: every claim in scope.
- Otherwise: claims in agent-facing files changed `base..head`, plus claims in any file that names something changed in the code since base (grep the docs for identifiers, flags, paths and commands removed or renamed in `git diff base..head`), plus files the inventory flagged (broken links, never opened).

## Phase 2: Classify every claim in the classify scope

A claim is one instruction, fact or rule. Give each claim exactly one class:

| Class | Test | Action in phase 4 |
| --- | --- | --- |
| **Restates** | An agent finds it by reading the code, types, config, `--help` or a script's header | Delete |
| **Enforceable** | A lint, type check, typed API, script check or test could reject the violation | Build the check with a test, wire it where the docs say to run it, then delete the prose |
| **Stale** | The code, a script or a newer decision contradicts it | Fix it or delete it |
| **Duplicate** | The same meaning lives in another file | Keep one home, point to it from the others |
| **Private** | It names something colleagues must not see (list below) | Move to untracked local notes |
| **Judgment** | Only a person or agent deciding in context can apply it | Keep, only if concise |
| **Rare path** | Correct and needed, but only on an uncommon branch | Move behind a pointer (a rare-case file, a path-scoped rule, an on-demand skill) |

Verify a Restates or Stale class against the code itself (read the script, run `--help`), never against another doc.

**Pointers and history.** A pointer must say when to follow it ("Preparing a release? Read `docs/release.md`"); one that does not is Stale wording to fix. Historical docs are marked as archive and left out of the active indexes.

**Gaps worth filling, only when found:** an ambiguous project-specific term used two ways in code and docs gets a short glossary entry; a hard-to-reverse trade-off with no recorded reason anywhere gets a short decision record. Never routine glossaries or ADR templates.

**Private** means, in tracked files and commits: tracker issue keys and tracker names in client repos; machine names (every name in `~/.t3/machines.md`); personal paths; personal skill names. The full list lives in `~/.claude/skills/tracer/worker-rules.md` (Every worker) and `~/.claude/skills/close-the-day/SKILL.md` (step 3, README and docs); follow those, do not copy them.

**Enforceable, small or big:** build it in phase 4 only when it is small and testable (a format checker, a grep in an existing test script). A bigger conversion goes in the report as a proposal.

Output: the classification table, file | claim (short quote) | class | action. This is what Mattia approves before phase 4.
