# Trackers

Traccia is the only tracker.

- File a set of related issues in one `batch_create_issues` call (up to 25, all or none). Give each item a `ref` and point `parentId`, `blockedBy`, `blocks` or `related` at the refs. Never predict an issue id: another thread may take it first.
- A tracker error (a 502, a timeout): retry once after about 45 seconds. Still failing: tell Mattia, and keep the report in this chat until it can be written.

## Traccia

Tools: the `traccia` MCP. Default project key `TRC` (check `list_projects` for others). Its startup instructions say which actor your writes are attributed to. The MCP URL takes `?profile=worker` (no deletes, no project, milestone or label writes) or `?profile=readonly` (the 11 read tools); Codex uses `readonly`.

- Search with `list_issues` / `query` before creating. The ready queue is `list_issues(status: "open", unblockedOnly: true)`; a blocked item lists its open blockers in `blockedBy`.
- `get_issue` reads one issue (`id`) or up to 20 (`ids`; add `include: ["comments"]` to get their comments). A single read returns the 3 newest comments plus `commentCount`; read older ones only when you need them, by passing `commentsNextCursor` as `commentsCursor` (`commentsLimit` up to 50).
- A status change and its reason go in one `save_issue` with `status` and `comment`; both save or neither does. Write tools answer with a short ack (ids, status, `updatedAt`), not the text you sent. How many comments to write: `SKILL.md`, Tracker discipline.
- Labels must exist (`list_issue_labels`). On an existing issue, edit sets with deltas: `addLabels`/`removeLabels`, `addBlockedBy`/`removeBlockedBy`, and the same for `blocks` and `related`. `labels`, `blockedBy`, `blocks` and `related` replace the whole set.
- `assignee: "you"` marks an issue waiting on Mattia; `list_issues(status: "open", assignee: "you")` is his queue (SKILL.md, Tracker discipline).
- No "blocked" status: use the `needs-info` label if the project has it, plus a comment saying what blocks it.
- `description` replaces the whole text; for a small change to a long description use `descriptionEdits` (exact text replacements, each matching once). For issues several threads edit, pass `expectedUpdatedAt`.
- One `delete` tool (`type` + `id`) for every kind; deleting is soft (`restore` undoes it). Agents may purge only memories and documents.
- Knowledge layer: **memories** (short titled notes) hold only must-know project facts; agents keep their own working memory locally. **Documents** are files. Read the relevant ones before briefing a worker (`get_memory`, `get_document`; search with `list_memories`/`list_documents`); record durable facts with `save_memory` and files with `create_document`. `update_document` replaces a text document's content in place (same id and URL); `get_document` returns long text in chunks, so follow `nextOffset`.
- Triage with Mattia: for each `needs-triage` issue give a recommendation (do, backlog with what would promote it, drop), apply his answer with a short decision comment, remove `needs-triage`.
- Old Linear identifiers (`MAT-nnn`) from the archive are findable by searching Traccia for that text. Look one up before telling anyone its TRC number; never assume a mapping.
- `get_project` is the one-call briefing: the project description, its milestones with their "Rules for agents", and an index of the newest active memories and documents. `list_milestones` returns descriptions too. Read a milestone's rules before briefing a worker on that milestone, and point the brief at them.
- Branch naming: `trc-NNN-slug` in personal repos. Commit messages mention `TRC-NNN` (personal repos only). Client repos name the branch by the change (`euro-format`), with no key, and the issue records the branch (SKILL.md, Hard rules).
- Project description: `save_project` with the project's `id` (from `get_project`). Without `id` it creates a new project, even when you pass the key.
