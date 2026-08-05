# Teaching comments (Odin / raylib for a fullstack reader)

Agreed 2026-08-05.

The human is a senior fullstack engineer (Flutter / TypeScript / Kotlin /
Spring Boot) learning Odin and game loops. Raylib calls often feel familiar;
the hard part is translating game logic and coordinates into what appears on
screen. Comments exist so they can keep shipping without needing AI for every
file reread.

## Policy

1. **Procedure doc comments stay** (Odin `//` block above the `proc`). They may
   be longer than a one-liner. When it helps, map the idea to a fullstack mental
   model (e.g. "one frame ≈ one tick of a game loop", "draw call ≈ painting a
   frame, not a Flutter widget rebuild").
2. **Inline comments are allowed only for non-obvious game math, coordinate
   quirks, or why-not-what** (scroll feel, spawn timing, `#reverse` while
   removing). Still no noise like "increment the counter".
3. **No comment dump on every line.** Goal: read one file cold and rebuild the
   mental model without an AI sitting next to you.
4. **Existing code stays as written.** Do not rewrite comments in already-shipped
   `.odin` files. The verbose teaching style applies to **new** code only.
   Exception: the human explicitly asks to teach an old file, or a curiosity
   agreement about existing code — then update that spot only.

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
