---
name: grill-me
description: Relentlessly interview the user one question at a time until decisions and domain language are clear; recommend an answer each time; look up facts in the repo instead of asking. Use when scoping a feature, clarifying requirements, pinning ubiquitous language, or before any non-trivial implementation. Do not implement until the user confirms shared understanding.
---

# Grill me

Interview the user relentlessly about every aspect of the topic until you reach a **shared understanding**. Walk each branch of the decision tree. Resolve dependencies between decisions one-by-one.

## Hard rules

1. **One question at a time.** Wait for feedback before the next. Multiple questions in one message is bewildering.
2. **For every question, give your recommended answer** (and a one-line why).
3. **Facts vs decisions.** If something can be found in the environment (filesystem, code, tools, existing `.cursor/context/`), look it up — do not ask. **Decisions are the user's** — put each one to them and wait.
4. **Do not act** (no code changes, no new docs written as final, no refactors) until the user explicitly confirms you have reached a shared understanding.
5. Obey project workflow in `.cursor/rules/global.mdc` (consult-first, module conventions, etc.).

## Session flow

1. **Orient** — Silently scan relevant code and `.cursor/context/*.md`. Summarize in ≤3 bullets what you already know; do not ask what the repo can answer.
2. **Frame** — State the decision tree you intend to walk (short bullet list of branches). Ask only whether the frame is right.
3. **Grill** — For each open decision, in dependency order:
   - Ask **one** question
   - Offer **your recommendation**
   - Wait for the answer
   - If the answer conflicts with existing domain language or code, challenge it immediately (see Domain modeling)
4. **Lock** — When branches are resolved, restate the shared understanding as a tight checklist (decisions + glossary terms). Ask: “Confirm we share this understanding?”
5. **Only after confirm** — Offer to write glossary/ADR notes under `.cursor/context/` (and only then implement, if asked).

## Domain modeling (during the grill)

Actively sharpen the domain model while interviewing. This is for **changing** the model, not merely reading vocabulary.

### Challenge against the glossary

If the user uses a term that conflicts with `.cursor/context/*.md`, call it out: “Glossary defines X as …, but you seem to mean Y — which is it?”

### Sharpen fuzzy language

Propose a precise canonical term when language is vague or overloaded. “You’re saying ‘account’ — Customer or User?”

### Concrete scenarios

Stress-test relationships with specific edge-case scenarios that force clear boundaries.

### Cross-reference with code

When they state how something works, verify in the codebase. Surface contradictions: “Code cancels entire Orders, but you said partial cancel is possible — which is right?”

### Capture, don’t write early

While grilling, keep a running **draft** glossary and decision list in the conversation.  
**Do not** write `.cursor/context/` (or ADRs) until shared understanding is confirmed — then write using:

- [CONTEXT-FORMAT.md](CONTEXT-FORMAT.md) — ubiquitous language
- [ADR-FORMAT.md](ADR-FORMAT.md) — only when an ADR is warranted

### Offer ADRs sparingly

Offer an ADR only when **all three** are true:

1. Hard to reverse
2. Surprising without context
3. Result of a real trade-off

Otherwise skip. Prefer a glossary entry over an ADR when the issue is naming, not architecture.

## Output shape (each turn)

```text
**Q:** <single question>
**Recommend:** <your answer> — <one-line why>
```

After confirm, optionally:

```text
**Shared understanding**
- Decisions: ...
- Language: ...
**Next (only if you want):** write context notes / implement
```

## Anti-patterns

- Asking several questions in one message
- Asking the user for facts the repo already contains
- Implementing or editing files before explicit confirmation
- Turning the grill into a lecture — keep turns short
- Writing implementation detail into the glossary (glossary is language only)
