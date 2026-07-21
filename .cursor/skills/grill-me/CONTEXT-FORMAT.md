# Domain language format (`.cursor/context/`)

In this repo, lasting notes live under `.cursor/context/<feature>.md` (`feature` = 2–3 words split by `-`), per `.cursor/rules/global.mdc`.

For **ubiquitous language**, prefer a dedicated file such as:

- `.cursor/context/domain-<area>.md` — bounded context / feature language
- or a `## Language` section inside an existing feature context file if the glossary is tiny

Create files **lazily** — only after shared understanding is confirmed and you have at least one resolved term.

## Structure

```md
# {Context Name}

{One or two sentences: what this context is and why it exists.}

## Language

**Order**:
{A one or two sentence description of the term}
_Avoid_: Purchase, transaction

**Invoice**:
A request for payment sent to a customer after delivery.
_Avoid_: Bill, payment request

**Customer**:
A person or organization that places orders.
_Avoid_: Client, buyer, account
```

## Rules

- **Be opinionated.** One canonical term; list rivals under `_Avoid_`.
- **Keep definitions tight.** One or two sentences. What it *is*, not how it is implemented.
- **Domain terms only.** No general programming concepts (timeouts, error types, utils).
- **No implementation details.** Not a spec, scratch pad, or ADR dump — glossary only.
- **Group under subheadings** when clusters emerge; otherwise keep a flat list.

## Multi-context map (optional)

If several bounded contexts appear, add `.cursor/context/context-map.md`:

```md
# Context Map

## Contexts

- [Ordering](./domain-ordering.md) — receives and tracks customer orders
- [Billing](./domain-billing.md) — invoices and payments

## Relationships

- **Ordering → Billing**: …
```

Infer which context the current grill relates to; if unclear, that is itself a single grill question.
