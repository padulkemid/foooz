# Main menu and drifting enemies

Scope agreed 2026-08-04. Two beads issues carry the work: `foooz-jjm` (menu) and
`foooz-5an` (enemy drift). This note holds the shared understanding only.

## Language

**Screen layer**:
The layer above gameplay that decides *which* screen runs this frame. Lives in
`menu_system.odin` as `Screen :: enum { Menu, Playing }` wrapped by `App_State`.
_Avoid_: scene manager, state machine

**App_State**:
`struct { screen: Screen, game: Game_State }`. Wraps gameplay rather than
extending it, so `Game_State` stays purely gameplay data.
_Avoid_: adding `screen` or `quit` fields to `Game_State`

**Menu_Action**:
What the menu reports back for this frame: `None`, `Start`, or `Quit`. The main
loop reacts to it. There is no stored quit flag anywhere.
_Avoid_: quit boolean, direct `rl.CloseWindow()` from the menu

**Drifting enemy**:
A green block with its own horizontal velocity, assigned once at spawn, that is
free to travel out of screen bounds and is then removed.
_Avoid_: bouncing enemy, chasing enemy, clamped enemy

## Decisions

- Boot goes to the Main Menu, not straight into gameplay.
- Menu offers exactly two options: Start Game and Quit.
- Navigation is W/S or UP/DOWN; confirm is SPACE or ENTER.
- Arrow keys become an exact mirror of WASD for the red block too, both mappings
  active at the same time.
- Quit works by returning `Menu_Action.Quit` and breaking the main loop, so
  `defer rl.CloseWindow()` and every `defer delete` in `main` still run.
- Start Game always resets to a fresh run: score, frame, and shot cooldown to
  zero, entity arrays cleared, player back to centre.
- Enemy horizontal direction and speed are randomised per enemy at spawn, inside
  a configured min/max band.
- Enemies are never clamped and never bounce. `enemy_cleanup` gains left/right
  bounds, otherwise enemies that exit sideways stay in the dynamic array forever.
- Everything else — spawn-overlap guard, one-hit-one-kill, `+10` score,
  spawn-rate difficulty — is unchanged.

## Supersedes

`2026-07-22-mvp-enemy-loop.md` defined **Static enemy** as a block that does not
move under its own velocity. That term is retired by this note; enemies now
drift horizontally. The rest of that note still holds.
