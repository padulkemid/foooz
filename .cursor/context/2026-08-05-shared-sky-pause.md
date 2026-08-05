# Shared sky and pause overlay

Scope agreed 2026-08-05. Two beads issues carry the work: `foooz-ikk` (shared
sky) and `foooz-mhv` (pause overlay). This note holds the shared understanding
only.

## Language

**Shared sky**:
The visual-only cloud field that keeps running on the Main Menu and while
Playing, as one continuous background rather than a per-screen decoration.
_Avoid_: menu-only clouds, gameplay-only clouds, restarting the sky on Start

**Pause overlay**:
The pause UI drawn on top of a frozen render of the current run, with a
semi-transparent dark tint so the game state stays visible behind the menu.
_Avoid_: opaque pause screen that clears the world, live simulation under pause

**Memory save**:
Keeping the live `Game_State` in `App_State.game` untouched while paused so
Continue resumes exactly where ESC was pressed. No deep copy and no disk write.
_Avoid_: disk save, save slot, freeze-frame copy buffer

## Decisions

- Clouds are one shared list across Menu and Playing. They keep drifting on the
  Main Menu and carry into the run without resetting when Start is pressed.
- `reset_game` (and Quit from Pause → Menu) clears gameplay entities and counters
  but leaves the shared sky alone.
- While Paused: no simulation tick for clouds or gameplay. Draw the frozen world,
  then a dark translucent overlay, then the pause menu on top (highest z).
- “Save everything” while paused means memory save only. Disk persistence is out
  of scope for this MVP.
- Quit from Pause still returns to the Main Menu and resets the run (simple path).
  Keeping an abandoned run for later resume is deferred to a future bead.

## Supersedes

`2026-08-04-menu-and-drifting-enemies.md` defined **Pause screen** with
`_Avoid_: freeze-frame render requirement`. That avoid is retired: pause now
requires drawing the frozen current game state under the overlay. Memory-only
Continue (no deep-copy save slot) still holds.
