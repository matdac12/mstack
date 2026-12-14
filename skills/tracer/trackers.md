# Trackers

Traccia is the only tracker. Its MCP instructions, loaded with its tools, cover the basics; this file holds only what they do not say.

- Find the project key with `list_projects`; never assume one. The MCP URL takes `?profile=worker` (no deletes, no project, milestone or label writes) or `?profile=readonly` (the read tools).
- Never predict an issue id: another thread may take it first.
- A tracker error (a 502, a timeout): retry once after about 45 seconds. Still failing: tell Mattia, and keep the report in this chat until it can be written.
- `list_issues`: never a project-wide list above `limit: 30`; plan with `parentId`, `milestone` or `unblockedOnly` instead.
- `get_issue`: pass `include: ["comments"]` unless you need relations or children, and don't re-read an issue you already read this session unless it changed. Statuses, `assignee: "you"` and how many comments to write: `SKILL.md`, Tracker discipline.
- No "blocked" status: use the `needs-info` label if the project has it, plus a comment saying what blocks it.
- Memories hold only must-know project facts; read the relevant memories and documents before briefing a worker. `update_document` replaces a text document in place (same id and URL). Agents may purge only memories and documents.
- Read a milestone's "Rules for agents" (`get_project`, `list_milestones`) before briefing a worker on that milestone, and point the brief at them.
- Triage with Mattia: for each `needs-triage` issue give a recommendation (do, backlog with what would promote it, drop), apply his answer with a short decision comment, remove `needs-triage`.
- Branch naming: `<key>-<n>-slug` in personal repos, and commit messages mention the issue key (personal repos only). Client repos name the branch by the change (`euro-format`), with no key, and the issue records the branch (SKILL.md, Hard rules).
- Project description: `save_project` with the project's `id` (from `get_project`). Without `id` it creates a new project, even when you pass the key.
