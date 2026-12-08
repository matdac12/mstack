# The history document

One Traccia document per repo, in that repo's Traccia project: `pulizia-storico-<repo>.md`, where `<repo>` is the repo's folder name. It carries state from one run to the next. It lives in Traccia, never in the repo.

## Layout

```markdown
# Pulizia storico · <repo>

## Ultimo giro
| Parte | SHA main | Data | Branch in attesa |
| --- | --- | --- | --- |
| documenti | <sha or -> | <YYYY-MM-DD> | <branch or -> |
| codice | <sha or -> | <YYYY-MM-DD> | <branch or -> |
| test | <sha or -> | <YYYY-MM-DD> | <branch or -> |

## Ultimo audit
| Data | HEAD | Report |
| --- | --- | --- |
| <YYYY-MM-DD or -> | <sha or -> | <pulizia-audit-<repo>-<date>.md or -> |

## Decisioni
| Data | Parte | File | Decisione | Perché | Hash file |
| --- | --- | --- | --- | --- | --- |

## Aperti
| Data | Parte | Cosa | Dove | Perché aperto |
| --- | --- | --- | --- | --- |

## Registro
| ts | parte | decisione | perché | evidenza | esito |
| --- | --- | --- | --- | --- | --- |
```

## Rules

- **Ultimo audit** has one row, replaced by each setup audit (`audit.md`); the report itself is its own document in the same project. A history document that does not exist yet is created with this layout and only that row filled.
- **SHA main** is the commit a part's last whole-repo run audited (its `head`). It moves to that `head` only after the part's branch landed in `main`, and only after a run whose scope was the whole repo; a run scoped to a folder or a PR never moves it. Until the branch lands, **Branch in attesa** holds `<branch>@<reviewed sha>` and the SHA stays.
- **Pending branch:** landed when `git merge-base --is-ancestor <reviewed sha> main` succeeds, or, after a squash, when the PR shows merged or Mattia confirms it. A part whose branch stays pending is skipped in later runs until it lands or is dropped.
- **Base for the next run:** the part's SHA, if `git merge-base --is-ancestor <sha> main` succeeds. Otherwise (squash, rebase, a different repo) the part runs `full` and the report says why. No row or `-`: `full`.
- **Decisioni** are Mattia's "leave it" answers. **File** is one path, a file or a folder (never a pattern). **Hash file** is `git rev-parse <head>:<path>` at the audited `head` when decided (a blob id for a file, a tree id for a folder). At each run compute the same at the new `head`: equal, the decision holds; the path is gone, ask again; different, run `git diff <stored hash> <current hash>` and ask again only if it touches the text or code the decision covers. Otherwise it holds, with no time limit: refresh its hash to the current one and add a Registro row saying it still holds, so the next run diffs from there.
- **Aperti** are deferred items: a candidate not removed, a proof that was inconclusive, an unmerged branch, a leak waiting on Mattia. A row leaves Aperti when it is done or becomes a decision; record that in Registro.
- **Registro** is append-only. One row per decision point or finished unit (not every action). Cells stay on one line. **evidenza** is a pointer (commit SHA, `file:line`, issue id), never prose. A wrong row stays and a new row supersedes it. Keep the rows of the last 10 runs; older rows are dropped whole runs at a time.

## Read

`list_documents` with `query: "pulizia-storico-<repo>"` in the project, then `get_document`, following `nextOffset` until the whole text is read (it comes in chunks). Note its `updatedAt`.

## Write (once, at the end of the run)

1. `get_document` again, every chunk. If `updatedAt` changed since you read it, another run wrote: merge your rows into the new content, never overwrite theirs.
2. Update the rows: SHAs (only for merged branches), pending branches, decisions, open items, registro rows.
3. `update_document` with `content` and `expectedUpdatedAt` set to the `updatedAt` you just read. On a conflict, repeat from step 1.
4. No document yet: `create_document` with the layout above, `filename: pulizia-storico-<repo>.md`, `project: <key>`.

Before any work, check that the Traccia tools `get_document`, `create_document` and `update_document` are available to you (some profiles are read-only). Missing: stop and say so; never start changes you cannot record.

## Running one part alone

`/pulizia-documenti`, `/pulizia-codice` or `/pulizia-test` without the orchestrator does the same around its own work:
1. Check the Traccia tools (above) and read the history.
2. A pending branch for this part: ask Mattia as `pulizia-codebase` step 3 says (left: stop, nothing to run). Otherwise base is the part's SHA if an ancestor of `main`, else `full`; `head` is current `main`.
3. Work in its own worktree on a branch from `main`, never in the repo's main checkout. Before landing: an independent review and `leak-check.sh <repo> main..<branch>`, as `pulizia-codebase` steps 7 and 8 say.
4. Write only that part's rows, per Write above.
