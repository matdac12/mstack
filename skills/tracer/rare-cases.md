# Rare cases

Read only the section you need.

## Integration rehearsal

When two finished branches touch the same files, do not hand-test them separately:
1. Detached scratch worktree (`git worktree add --detach ~/.t3/worktrees/<repo>/int-<ids> <defaultBranch>`, rerere on); merge both `--no-ff` and resolve conflicts as in `merge.md`, Merge step 3.
2. Re-check compilation + full checks (rerere misses semantic additions outside hunks) and build the release artifact (prototype builds only when Mattia asks).
3. One Guide thread runs the combined hand check. On Mattia's yes, run `merge.md` Merge step 2 with the rehearsal commit SHA as both source and reviewed SHA, verify per step 4, then remove the scratch worktree.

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
- Run preflight steps 1-2 for each tool repo the work touches, and keep a table: repo path, T3 `projectId`, default branch, unpushed commits.
- Find each tool's T3 project by matching `workspaceRoot` across every page of `t3_project_list` (follow the cursor) before concluding it is missing. Creating one needs full-access.
- Launch each worker in its own tool's T3 project; issue keys say which tool (the manifest and AGENTS.md map them).
- Every git command names its repo: `git -C <repo> ...`.
- Merge, verify and push per repo, with that repo's own checks and AGENTS.md.
