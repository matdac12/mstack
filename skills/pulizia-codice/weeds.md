# Weed catalog (pass step 1)

A weed is a defect that will be copied, reintroduced or left unenforced if only the instance is patched. Prefer classes over one-off nits. Not every ugly line is a weed.

## Repeated mistakes and unenforced rules
- The same correction in commits, reverts or review comments more than once.
- A rule in an agent instruction file with nothing that enforces it.
- An exception without a reason, an expiry date and a human's approval on the offending line.

## Architecture and sources of truth
- More than one owner for a piece of state, or more than one supported way to do a task.
- Internals importable from the wrong place.
- Hand-synced lists, flags or catalogs that should be one source of truth.
- Old APIs, dead code or compatibility layers an agent would copy.
- Shared mutable state between actors where a concurrent write is not harmless.
- A new requirement bolted onto the old design with another workaround.

## Invalid states and weak types
- Impossible states, mismatched primitives or unhandled variants that still compile.
- Two arguments sharing a primitive type but meaning different things.
- External data (JSON, payloads, CLI args, config, env vars, DB rows) used before a parse at the boundary.
- A hand-rolled type parallel to an authoritative schema.
- Validation or nil checks repeated inside after the boundary narrowed the type.
- Transport or framework types leaking into the public surface; business logic coupled to a framework.

## Scattered domain and reader load
- Domain rules scattered across conditionals; an if/else chain that grows one branch per feature; a second boolean that must stay in sync with the first.
- An abstraction that adds indirection without removing branches or invalid states.
- Wrappers with one caller, adapters with no second implementation, pass-through methods.
- Synced or mutable state that could be derived; an invariant restated in every consumer.
- The reader test: can a new reader answer "where does X come from?" and "what can change X?" in under 30 seconds?

## Symptom patches
- Guards, retries, swallowed errors, clamped values or discarded state hiding a bug.
- A check rejecting a state that should never have been produced, where the symptom surfaced.
- A fix for one instance that leaves the same fault elsewhere.
- A named workaround left in place; a comment papering over a shape problem; a correctness or safety suppression left as a comment.

## Prose that should have been structure
- An agent-facing claim restating code, types, scripts or an existing check.
- A mechanically enforceable claim left as prose; duplicate prose beside a check.
- Task-specific judgment parked in an always-on root file.

## Process weeds in the pass itself
- A large batch of similar edits with no per-unit check.
- Construction before subtraction; polish before the minimum.
- Speculative validators, parsers or guards beyond what the code needs.
- A wide "elegant" diff where a smaller change solved it.
- Completion claimed from proxies: file times, self-reports, cached output, "it compiles", an old test run.
- A blast-radius writeup with no proof of its safety fact, or a risk with no `file:line`.
