# ADR format (`.cursor/context/`)

Record architectural decisions only when warranted (see skill: hard to reverse + surprising + real trade-off).

## Location

Prefer:

```text
.cursor/context/adr-NNNN-slug.md
```

Create lazily when the first ADR is needed. Scan existing `adr-*.md` files for the highest `NNNN` and increment.

If the team already uses `docs/adr/` in a module, match **that module’s** convention instead (global rule: same convention inside the module you are writing in).

## Template

```md
# {Short title of the decision}

{1-3 sentences: context, what we decided, and why.}
```

A single paragraph is enough. Value is recording *that* a decision was made and *why*.

## Optional sections

Only when they add value:

- **Status** — `proposed | accepted | deprecated | superseded by adr-NNNN`
- **Considered options** — when rejected alternatives are worth remembering
- **Consequences** — non-obvious downstream effects

## What qualifies

- Architectural shape (e.g. monorepo boundaries, event-sourced write model)
- Integration patterns between contexts
- High lock-in technology choices (not every library)
- Boundary/ownership decisions (“context A owns X; others use IDs only”)
- Deliberate deviations from the obvious path
- Constraints not visible in code (compliance, partner SLAs)
- Non-obvious rejected alternatives

## What does not

- Easy-to-reverse choices
- Naming-only issues → use the glossary ([CONTEXT-FORMAT.md](CONTEXT-FORMAT.md))
- “We did the obvious thing” with no real alternative
