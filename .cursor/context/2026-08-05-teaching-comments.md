# Teaching comments (Odin / raylib for a fullstack reader)

Agreed 2026-08-05; scope widened the same day: one-time full pass on all
non-test `.odin` sources because the tree is still small.

The human is a senior fullstack engineer (Flutter / TypeScript / Kotlin /
Spring Boot) learning Odin and game loops. Raylib calls often feel familiar;
the hard part is translating game logic and coordinates into what appears on
screen. Comments exist so they can keep shipping without needing AI for every
file reread.

## Policy

1. **Every procedure gets a doc comment that says what it does.** That part is
   mandatory — name the job in plain language (inputs/side effects when useful).
   Teaching is additive, not a replacement: after the what, you may explain *how
   it fits the game loop*, *why the math looks weird*, or map to a fullstack
   mental model (e.g. "one frame ≈ one tick of a game loop", "draw call ≈
   painting a frame, not a Flutter widget rebuild").
2. **Inline comments are allowed only for non-obvious game math, coordinate
   quirks, or why-not-what** (scroll feel, spawn timing, `#reverse` while
   removing). Still no noise like "increment the counter".
3. **No comment dump on every line.** Goal: read one file cold and rebuild the
   mental model without an AI sitting next to you.
4. **Non-test sources** use what + teaching. A one-time pass over the existing
   tree was done 2026-08-05; keep the same bar for every new non-test proc.
5. **Tests:** every `@(test)` gets a one-line **what** doc naming the rule
   locked (not a restatement of the asserts). Keep "why" comments for tricky
   setup/math. Odin runner basics (`@(test)`, expect helpers, `odin test .`,
   fixture ownership) live once at the top of `collision_system_test.odin`;
   other test files point there. Same bar for new tests.

## Curiosity path

When the human says they do not understand something (or digs deep and we reach
an agreement), persist that understanding:

- Fits one procedure or a few lines → write it into that proc's doc comment
  (and a short inline only if the math itself is the confusing bit).
- Bigger than one proc (screen flow, coordinate system, shared sky, etc.) →
  also (or instead) update / add a `.cursor/context/YYYY-MM-DD-*.md` note.

Do not leave agreed explanations only in chat scrollback.

## Related

- Beads labels / priorities: `.cursor/context/2026-08-04-beads-jj-workflow.md`
- Agent rule: `.cursor/rules/global.mdc` rule 4
