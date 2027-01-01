# Setup audit

A report on a project's **setup**: how easy it is for an agent to make a mistake here, and what the repo could enforce so the mistake fails a check instead of relying on prose. The aim is to push judgment into determinism: types, lint, boundaries, tests and gates the project owns. The audit changes nothing: no code, no branch, no install. Mattia picks what becomes work.

It runs on a project's first pulizia run, or when Mattia asks (`/pulizia-codebase audit`).

## Steps

Finish each step before the next.

1. **Scope and scale.** The repo, its Traccia project, its real scale (users, data volume) and stage (before production, or production with real data), from the project's private notes; ask Mattia in one line what they do not say. Done when each has one line.
2. **Stack and tools.** From manifests, lockfiles, CI config and scripts: the languages, then for each the type checker, linter, formatter, dead-code or unused-export tool, test runner, coverage tool, and the one command that runs the whole fast check, if there is one. Before running anything, confirm from the env files and config that no check can reach a live service (mail, paid APIs, a production database); a check that could, or that needs secrets, is recorded as "not run: needs <what>". Run the others once, offline, with `bash ~/.claude/skills/pulizia-codebase/audit-data.sh checks <repo> "<name>=<command>"...`: it prints the time and exit code of each; a variant worth knowing (without the database, in parallel) gets its own row. Stop every process you start. Build output in ignored folders is fine. Done when this table is complete:

   | Tool or variant | Exists | Runs locally (time, exit) | Runs in CI on the default branch |

3. **Failure history.** Tracker first: bug, fix and follow-up issues of the last three months in the repo's Traccia project (the whole history when shorter). Then git: `audit-data.sh history <repo> [<since>]` lists the reverts, the fix commits and the files they touch most; add the commits that closed those issues, since wording varies by repo and language and a keyword search alone misses most. Then the repo's pulizia history: its `Aperti` and `Registro` rows. Git and tracker only, never agent threads. One occurrence is one fix: a tracker issue, a finding inside a bug-hunt issue, or a fix commit with no issue. Group them into classes; a class counts once it happened twice. Also read what Mattia decided not to do (parked or canceled issues, `Decisioni` rows): those are not recommended again unless the evidence changed. Note who saw each failure: a person using the product (it cost something), or a review or check before landing. Done when every class has its count, its evidence (SHAs, issue keys) and who saw it.
4. **The seven points.** Judge each at the scale from step 1: recommend only what pays off for this project. Findings carry `file:line` evidence.
   1. **Architecture:** two ways to do one task, state with more than one owner, unclear module boundaries, legacy code an agent would copy as the right pattern.
   2. **Static analysis:** a missing type checker, linter or formatter, or one that runs nowhere; import or dependency rules worth enforcing; dead code and unused exports.
   3. **Testing:** keep-list behaviours (`~/.claude/skills/pulizia-test/SKILL.md`, Keep list) that no test guards, and a failure class from step 3 that one test would stop. Count the tests outside the keep list and their share of suite time; deleting them is `pulizia-test`'s work. Recommend a test only for a keep-list item.
   4. **Formal methods:** only for a concrete piece of logic that clearly deserves a model or a proof. Usually "none at this scale".
   5. **Runtime:** invariants worth asserting at a boundary; how a failure in production would be noticed (logs, alerts, health checks), and how long it would take.
   6. **Feedback loop:** the one fast-check command, the CI gate, the time from a mistake to a red signal. Then what an agent lacks to verify a change end to end, judged from what you yourself could not check in step 2: running and driving the app, realistic data (a seed, or a copy of real data in a test database), a bench for anything it will be asked to make faster.
   7. **Agent instructions:** prose rules a check could enforce; rules that truly need judgment. Cleaning the text is `pulizia-documenti`'s work.

   For each failure class from step 3, name the cheapest point above that would have stopped it. Done when every point has findings or one "already fine" line with the reason, and every failure class is mapped.
5. **Report.** Write it in the format below, save it as a Traccia document `pulizia-audit-<repo>-<YYYY-MM-DD>.md` in the repo's project, and set the history's `Ultimo audit` row (`storico.md`). In the chat: the top five of the roadmap and the document's link, under one screen.
6. **Notes on the report.** Close the report with 1 to 3 suggestions on the report itself: what was too long, what Mattia skipped or asked again, what was missing, what a script could have computed. Then add them to the shared document `pulizia-audit-note.md` in the Traccia project `MSTACK`, following its own header: the same idea already there gets this project's Traccia key added to `Visto in` (the key, never the client's name), never a second row. Read it fully first and write with `expectedUpdatedAt`.

## Report format

```markdown
# Audit setup · <repo> · <YYYY-MM-DD>
Scale: <one line>   Stage: <one line>   HEAD: <sha>

## Strumenti
<the table from step 2>

## Errori passati
| Classe | Volte | Chi l'ha visto | Evidenza | L'avrebbe fermato |

## Rischi aperti
<serious risks that never happened yet, such as a server call open to anyone: what, `file:line`, what it would cost, the recommendation that closes it | none>

## Già a posto
<one line per point with no recommendation, and why>

## Raccomandazioni
### R1 · <title>
- File: <paths, file:line>
- Problema: <what goes wrong today, with the evidence>
- Tecnica: <the tool or technique, from this stack>
- Sforzo: S | M | L
- Verifica: <an observable result: the new check goes red on a named past mistake and green on the fix, a time drops below a number>

## Roadmap
<recommendations ranked by the failures they stop (count and cost), then by effort; one line each. A serious open risk goes on top even with no failure yet>

## Come migliorare questo report
<1 to 3 suggestions>
```

## Rules

- Names come from the repo: use the stack's own tools, and when one is missing recommend the stack's usual choice.
- Every recommendation states how to verify it with something observable, not "fewer bugs".
- Each recommendation is a proposal. Picked ones become tracker issues on Mattia's yes, or input for a normal pulizia run.
- The report is in Italian. Client repos: it lives only in Traccia; nothing is written in the repo.
