# Trackers

Traccia is the only tracker. Its MCP instructions, loaded with its tools, cover the basics; this file holds only what they do not say.

- Default project key `TRC` (check `list_projects` for others). The MCP URL takes `?profile=worker` (no deletes, no project, milestone or label writes) or `?profile=readonly` (the read tools); Codex uses `readonly`.
- Never predict an issue id: another thread may take it first.
- A tracker error (a 502, a timeout): retry once after about 45 seconds. Still failing: tell Mattia, and keep the report in this chat until it can be written.
- `list_issues`: never a project-wide list above `limit: 30`; plan with `parentId`, `milestone` or `unblockedOnly` instead.
- `get_issue`: pass `include: ["comments"]` unless you need relations or children, and don't re-read an issue you already read this session unless it changed. It returns the 3 newest comments plus `commentCount`; read older ones only when you need them (`commentsCursor`, `commentsLimit` up to 50). Statuses, `assignee: "you"` and how many comments to write: `SKILL.md`, Tracker discipline.
- No "blocked" status: use the `needs-info` label if the project has it, plus a comment saying what blocks it.
- Knowledge layer: **memories** (short titled notes) hold only must-know project facts; agents keep their own working memory locally. **Documents** are files. Read the relevant ones before briefing a worker. `update_document` replaces a text document's content in place (same id and URL); `get_document` returns long text in chunks, so follow `nextOffset`. Agents may purge only memories and documents.
- Read a milestone's "Rules for agents" (`get_project`, `list_milestones`) before briefing a worker on that milestone, and point the brief at them.
- Triage with Mattia: for each `needs-triage` issue give a recommendation (do, backlog with what would promote it, drop), apply his answer with a short decision comment, remove `needs-triage`.
- Old Linear identifiers (`MAT-nnn`) from the archive are findable by searching Traccia for that text. Look one up before telling anyone its TRC number; never assume a mapping.
- Branch naming: `trc-NNN-slug` in personal repos. Commit messages mention `TRC-NNN` (personal repos only). Client repos name the branch by the change (`euro-format`), with no key, and the issue records the branch (SKILL.md, Hard rules).
- Project description: `save_project` with the project's `id` (from `get_project`). Without `id` it creates a new project, even when you pass the key.
