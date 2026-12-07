# Report (phase 5)

Under `pulizia-codebase`, return the result block too (`branch`, `proof`, `changes`, `new-decisions`, `new-open`, `registro`, `proposals`); the scorecard becomes the docs section of the orchestrator's report.

Send Mattia one scorecard. Keep it under one screen; the full classification table stays in private notes.

```markdown
# Pulizia documenti: <scope> · <YYYY-MM-DD>

## Sizes
| File | Bytes before | Bytes after | Read by (from transcripts) |
Total always loaded: <before> -> <after>. Typical session reads: <before> -> <after>.

## Deleted, by class
- Restates (<n>): <one line each, or grouped>
- Enforceable -> check (<n>): <rule> -> <script/test, how it runs>
- Stale (<n>), Duplicate (<n>), Rare path moved (<n>), Private moved (<n>)

## Checks added
<script or test, what it rejects, test result (command -> exit code)>

## Never opened
<files no transcript opened, with a recommendation: delete, merge, or keep and why>

## Where text helped or hurt
<from transcripts or the ablation: a rule that prevented a failure, or one that caused extra work>

## Leaks
<each hit with location and state: fixed locally | waiting on Mattia>

## Proposals not built
<bigger conversions to checks, each with its cost>

## Unsure
<claims you kept or changed without certainty>
```

Every recurring failure mode in "helped or hurt" has a matching line under "Checks added" or "Proposals", never a new prose rule.
