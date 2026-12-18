# Rare cases

Read only the section you need.

## Failed or dead workers

A worker that died or failed gets a fresh thread in the **same worktree**, chosen by cause:
- **Context limit:** smaller scope (split the task, or hand off what is already committed).
- **Tool or provider error:** another model (propose to Mattia at his desk; pick in away mode).
- **Unknown:** retry the same brief once.

Two failed relaunches: stop, tell Mattia, and replan the task.

## Other models

Only when Mattia names them; never as a default or fallback.

| Worker | `modelSelection` | Notes |
| --- | --- | --- |
| Grok 4.7 | `{"instanceId":"grok","provider":"grok","model":"grok-4.7","options":[{"id":"reasoningEffort","value":"<effort>"}]}` | Any task he picks it for (ask effort unless given). Always the `grok` instance. Its brief tells it to search MCP tools for `t3_thread_send` (`t3-code`) first and report with it. |
| DeepSeek 4.1 Flash | `{"instanceId":"opencode","provider":"opencode","model":"opencode-go/deepseek-v4.1-flash","options":[{"id":"variant","value":"high"}]}` | Only when he asks for it. |

## Integration rehearsal

When two finished branches touch the same files, do not hand-test them separately:
1. Detached scratch worktree (`git worktree add --detach ~/.t3/worktrees/<repo>/int-<ids> <defaultBranch>`, rerere on); merge both `--no-ff` and resolve conflicts as in `merge.md`, Merge, Conflict.
2. Re-check compilation + full checks (rerere misses semantic additions outside hunks) and build the release artifact (prototype builds only when Mattia asks).
3. One Guide thread runs the combined hand check. On Mattia's yes, run `merge.md`, Merge, Land with the rehearsal commit SHA as both source and reviewed SHA, verify as it says, then remove the scratch worktree.

## An epic on unmerged work

If an epic touches code with branches still awaiting hand checks, synthesize its base without a worktree:

```bash
T=$(git merge-tree --write-tree A B)        # conflicts: stop, rehearse (above)
C=$(git commit-tree $T -p A -p B -m "<epic> base: A + B")
git branch <epic>-base $C
```

Launch the sub-tracer with `baseRef` `<epic>-base` and note in its brief that the epic contains A and B (merge it only after they land).

## Multi-repo (umbrella) checkout

A main checkout that holds several tool repos, each its own git repo, listed in a `tools.json` manifest (mstack).
- Run `preflight.md` steps 1-2 for each tool repo the work touches, and keep a table: repo path, T3 `projectId`, default branch, unpushed commits.
- Find each tool's T3 project by matching `workspaceRoot` across every page of `t3_project_list` (follow the cursor) before concluding it is missing. Creating one needs full-access.
- Launch each worker in its own tool's T3 project; issue keys say which tool (the manifest and AGENTS.md map them).
- Every git command names its repo: `git -C <repo> ...`.
- Merge, verify and push per repo, with that repo's own checks and AGENTS.md.
