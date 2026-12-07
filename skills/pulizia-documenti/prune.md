# Leak sweep and prune (phases 3 and 4)

## Phase 3: Leak sweep

1. **Repo history:** `bash ~/.claude/skills/tracer/scripts/leak-check.sh <repo root> <range>`. `base: full`: a bare `HEAD` scans the whole history (add other branches the same way). Otherwise the range is `base..head`. A client repo needs `git config tracer.projectKeys` set first; the script says so.
2. **Working tree:** grep the tracked files for the same names (machine names from `~/.t3/machines.md`, any case; in a client repo also issue keys and the tracker name).
3. **Tracker text:** search the project description, open issues and comments since the base date for the names in `~/.t3/machines.md`, in any case (as `close-the-day` step 2 does).

A hit already listed in the input's open items is not reported again. For each new hit give the exact location: commit SHA and file, or issue id. Run `git fetch --all --prune` first, then say whether it is pushed (`git branch -r --contains <sha>`). Phase 3 only reports: it changes nothing. The fixes happen in phase 4, after Mattia's yes:
- Not pushed: rewrite your own local commits to remove it.
- Pushed: rewrite pushed history only on his explicit yes for that commit.
- Tracker text: rewrite it without the name.

Done when every scan has run and every new hit is listed with its location.

## Phase 4: Prune and enforce

Only after Mattia approved the classification (or said to go ahead). Work on a branch, in this order, so no rule is ever unenforced and unwritten at once:

1. **Enforceable first:** build each small check with a test that goes red on a real past violation (a commit that broke the rule, or the violation re-applied in a scratch copy) and green on the fixed text. Its failure message names the fix. Wire it where the docs say to run it (a script the agent already runs, the test suite, CI, a pre-commit hook). Run it. Only then delete the prose it replaces, and add a row to the rule table in the root instruction file: rule | what enforces it (name the check, never this skill). When changing an existing checker, keep its old pattern and add the new one, so it never checks less than before.
2. **Restates, Stale, Duplicate:** delete, fix, or keep one home and point to it.
3. **Rare path:** move it into the rare-case file, a path-scoped rule or an on-demand skill, and keep a pointer whose wording names the branch that needs it. Task-specific judgment leaves always-on root files.
4. **Private:** move each fact into untracked local notes (`CLAUDE.local.md`, `~/.t3/worktrees/<repo>/CLAUDE.md`, `~/.t3/private/<repo>/`) and delete it from the tracked file.
5. **Memories:** retire stale entries, merge duplicates into one, and fix the index line. Never only append. The same for the tracker's project memories.
6. **References:** grep for every file you merged, renamed or deleted, and for section names you changed; fix each pointer, including other skills' pointer maps.

Measure each file's bytes before and after; the report needs them.

Done when every claim in the classification is handled, every new check fails on its past violation and passes on the fix, the leak check is clean on your commits, and no pointer is broken.
