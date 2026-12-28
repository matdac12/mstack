# The waiting list

Mattia's "Waiting on you" page in T3 Code reads one file per project and sends his answer to this thread as a normal message. The goal: at any moment the page shows exactly what he owes, so he never has to ask.

**File:** `~/.t3/waiting/<T3 project id>.json`, on the machine that hosts this Tracer's project (`projectId` from `t3_thread_read` on your own thread, URI-encoded). Only the main Tracer writes it, with the file tool; a sub-tracer reports its needs to its parent.

```json
{"version": 1, "updatedAt": "<ISO now>", "tracer": "<your thread id>", "items": [
  {"id": "<stable id>", "kind": "decide", "title": "<one plain sentence>", "detail": "<optional: impact, risk>",
   "recommendation": "<optional>", "issue": "<optional key>", "url": "<optional http(s) link>", "askedAt": "<ISO, always>"}]}
```

- **Kinds:** `decide` (Yes, No, Reply), `try` (Works, Not right), `do` (Done: something only he can do). One question per item, clear without this chat.
- **Add** an item in the same step that sets `assignee: "you"` or asks him a question that can outlive the chat. A question he is answering right now stays in chat only.
- **On an answer** (`<issue>, <title>: yes`), or when he answers in chat: remove the item first, then act. Two different answers to one item: the latest wins; ask him if work on the first has started.
- **Ask again** with a new `askedAt`: the same item with the old one counts as answered.
- An answer is his word for that item only. The yeses `SKILL.md` (Grants) keeps separate stay separate, so name the exact action in the title ("Push main to GitHub?").
- No secrets. At session start and close of day, make the file match what he really owes; nothing owed means an empty `items`.
