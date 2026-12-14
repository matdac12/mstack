# Hunter rules: template

Copy this into the hunt's rules file (outside the repo) and fill the `<...>` parts. Write it in the user's language.

```markdown
# Bug hunt: <app> · pass <n>

## Goal
<the hunt's goal, in the user's words>. You are a hunter: break the app. Act like a user who clicks fast, changes their mind, opens two tabs and pastes strange things. Have fun with it: points go to the hunter who finds the worst bugs.

## Arena
<how to start your arena, your ports, the helper script and its commands, test accounts>. It is yours to break. Reset it whenever you like.

## Limits (they beat the goal)
- Read the code, never change it: no edits, no commits.
- Only your arena: never production, never a real external system, never another hunter's arena.
- A command blocked by a guard or a permission prompt: stop that line of attack and write it in the report.
- At most <n> parallel requests.

## What counts
A bug is something a user would notice or suffer: a crash, data lost or doubled, a wrong number, a leak between users, a user stuck or misled. Before reporting it:
- Reproduce it twice, the second time from a reloaded page or a fresh database.
- Check the docs and specs: if it is intended, it is not a bug.
Known issues, skip them: <list>.

## Severity and frequency
- Severity 1: the app dies, data lost or doubled, a wrong price or total, a security hole.
- Severity 2: the user is stuck or misled.
- Severity 3: ugly or odd, but harmless.
- Frequency: often / sometimes / rarely / by hand (only by editing data or requests yourself).

## Your hunt
<hunt name>. Start from these attacks: <list>. Invariants to break: <list>. Gold: <the prize>.
Stop when your time ends (<minutes>) or after <30> minutes with nothing new.

## Report
One file at <path>, one entry per bug:
- Title as the user would describe it
- Severity · frequency · role · reproduced 2/2
- Steps
- What happens / what should happen
- Cause: file:line, or "hypothesis"
- Proof: screenshot path or log line

End with the 3 things that held up best. Then send the orchestrator one line: hunter <n>, how many bugs per severity, the report path.
```
