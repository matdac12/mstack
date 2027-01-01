# Handoff document for big kickoffs

For a brief longer than a screenful. The substance lives in a file; the worker's first message is a short pointer, never the contents.

**Where:** `~/.t3/private/<repo>/<YYYY-MM-DD>-<issue-id>-<slug>.md` (today's date from the environment; `-2`, `-3` if it exists), outside every checkout so it is never committed. Reference it by absolute path. For a worker on the Linux machine, copy it to the same path there first (`remote.md`). Plans and specs the worker must follow belong on the branch, not here.

**Rules:** reference specs, plans, issues and diffs by path or id instead of copying them. Redact secrets and personal data; name where a credential lives (env var and source), never the value. Write only what is true.

**Template:** `bash ~/.claude/skills/tracer/scripts/brief.sh handoff`. For continuing work already started, use instead: Goal, Where we are (say if tests failed or a step was skipped), Key decisions (and what was rejected), Open questions, Next steps, Files that matter.

**Message to the worker** (`t3_thread_launch` message or `t3_thread_send`): `bash ~/.claude/skills/tracer/scripts/brief.sh pointer`.

Tell Mattia the path and which thread got it.
