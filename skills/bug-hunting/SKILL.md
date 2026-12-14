---
name: bug-hunting
description: "Run a bug hunt on an app: a team of hunter agents tries to break it like users would, in a disposable arena; findings are merged, scored and fixed in waves, then the next pass attacks the fixes. Invoke with /bug-hunting."
user-invocable: true
disable-model-invocation: true
argument-hint: "[app or area to hunt, time budget]"
---

# Bug hunting

You run the hunt: you set up the arena, brief the hunters, merge what they find, and drive the fixes. The hunters do the breaking. Their goal is to make the app fail, the way a careless, impatient or creative user would: clicking through the UI with a real browser, and poking at the data underneath. This is meant to be fun: say so in the briefs, and keep a scoreboard.

A hunt is a few **passes**. Each pass: hunt, merge, triage, fix wave. The next pass attacks the fixes and whatever nobody covered.

## 1. Agree the hunt

With the user, in a few lines: what to hunt (whole app or areas), the time and token budget, which models hunt and which fix, and whether you may run fix waves on your own (away) or ask before each.

Done when you can write the hunt's goal in one sentence, in the user's words.

## 2. Build the arena

The **arena** is a disposable copy of the app the hunters may break freely: fake data, no live services, no real customers, nothing shared with production.
- One database and server per hunter (own ports, own container names), so one hunter's wreckage never shows up in another's findings.
- A small helper script per arena: start, stop, reset the database, run SQL, read the last outgoing email, tail the logs. Hunters use it instead of improvising.
- **Bait data** in the seed: names with HTML, emoji and 300 characters, prices at 0 and at the maximum, blocked and deleted users, empty lists, very long lists.
- External systems (payments, ERP, email) are fakes or sandboxes. A write to a real external system is out of bounds.

Done when you started one arena yourself, logged in, and reset it once.

## 3. Split the hunts

Split by **attack type**, not by page, so each hunter thinks one way: navigation and clicks, money and quantities, offline and many tabs, roles and permissions, data and concurrency, speed. Adapt the list to the app. Put recently changed areas first (`git diff --stat` since the last release): new code breaks most.

Each hunt gets:
- a list of attacks to start from (double click, back button, refresh mid-save, two tabs, two users at once, slow or dropped network, server killed mid-request, clock change, paste of huge text);
- 3 to 5 **invariants** to try to break ("an order is never sent twice", "a user never sees another account's data");
- a **gold** line naming the prize ("gold: an order lost, doubled or sent to the wrong customer").

Mix models across hunters when you can: different models have different blind spots.

## 4. Brief and launch

Write one shared rules file from `hunter-rules.md` (in this folder), outside the repo, with this hunt's goal, arena, hunts and known issues. Each hunter's brief is three lines: its number, its hunt, and the path of the rules file. Launch each hunter in its own thread (in T3: its own sidebar thread, never a subagent), read-only on the code.

Known issues go in the rules file, so nobody spends time re-finding them. In pass 2 and later, also list what was left open on purpose.

Done when every hunter confirmed its arena runs.

## 5. Merge and score

When the hunters report:
- Read every finding. Check the key claims against the code, and the behaviour against the docs and specs: intended behaviour is not a bug.
- **De-dup**: the same bug from two hunters is one bug, confirmed twice.
- Rank by **severity** times **frequency** (definitions in `hunter-rules.md`). A finding only possible by hand-editing data or requests is tagged `by hand` and ranks last.
- **Scoreboard**: severity 1 = 5 points, severity 2 = 2, severity 3 = 1; a duplicate gives the first reporter 1 bonus point. Name the hunter of the pass. Keep the "held up best" notes too: they tell the user what is solid.

Done when every finding is unique, ranked, and verified or marked as hypothesis.

## 6. Triage and file

- **Fix now**: severity 1, and severity 2 that happens often. Group them by area into one issue each, with a checklist.
- **Later**: everything else in one "rare cases" issue. Pick it up only if the user asks.
- **Questions**: a fix that changes agreed behaviour, or needs a migration or a product choice, goes to the user with your recommendation.

Tell the user the pass in a few lines: counts by severity, the top 3 in plain words, the scoreboard, your fix plan.

## 7. Fix wave

One fixer per area, with disjoint files. Each fix takes the simplest route: reproduce it red first, fix, rerun the checks. A fix that needs a rewrite is skipped with a reason. Each fix gets an independent review before merge (under the tracer, its normal review and merge rules apply). Every severity 1 fix leaves one regression test behind.

Speed fixes: a number before and after, same machine, median of 5 runs, and the limits stated. No measured gain means revert.

## 8. Next pass, or stop

The next pass is smaller: fewer hunters and less time. It attacks the fixes (a bug that still reproduces gets `AGAIN` in its title) and the areas nobody covered.

Stop when a pass finds no severity 1 and no frequent severity 2, or the budget ends. Expect fewer bugs each pass (one hunt went 30, then 7, then 1): compare severity, not counts. No hunt proves there are none left, so the next step is real use. Tell the user that plainly.
