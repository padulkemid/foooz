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
A green block with its own velocity on both axes, assigned once at spawn, that
is free to travel out of screen bounds and is then removed. Vertical drift
stacks on top of the shared world scroll, so an enemy can fall faster than the
world or climb against it.
_Avoid_: bouncing enemy, chasing enemy, clamped enemy

**Pause screen**:
A screen over a live run that offers Continue or Quit to Menu. The `Game_State`
stays in `App_State.game` untouched; Continue just switches `screen` back to
Playing. There is no separate save copy.
_Avoid_: deep-copy save slot, freeze-frame render requirement

## Decisions

- Boot goes to the Main Menu, not straight into gameplay.
- Menu offers exactly two options: Start Game and Quit.
- Navigation is W/S or UP/DOWN; confirm is SPACE or ENTER.
- Arrow keys become an exact mirror of WASD for the red block too, both mappings
  active at the same time.
- Quit from the menu (or ESC on the menu) returns from `main` so
  `defer rl.CloseWindow()` and every `defer delete` still run.
- `rl.SetExitKey(.KEY_NULL)` disables raylib's default "ESC closes the window".
  Window X / OS close still ends the loop via `WindowShouldClose`.
- ESC while Playing opens Pause. ESC while Paused resumes (same as Continue).
- Quit from Pause returns to the Main Menu and runs `reset_game` (fresh run).
- Continue leaves `Game_State` exactly as it was when ESC was pressed.
- Start Game always resets to a fresh run: score, frame, and shot cooldown to
  zero, entity arrays cleared, player back to centre.
- Enemy direction and speed are randomised per enemy at spawn on each axis
  independently, inside a configured min/max band.
- `Position` is `f32`, not `i32`. First playtest showed integer velocity has no
  room below 1 pixel per frame, which is already 60 px/s at 60 FPS and looked far
  too fast. Floating point positions make sub-pixel drift expressible, so the
  band is now 0.5 to 2.0 px/frame. This is why every system takes floats.
- Drift is drawn in hundredths through `rl.GetRandomValue`, which only returns
  integers, and scaled down by `ENEMY_DRIFT_SCALE`.
- Enemies are never clamped and never bounce. `enemy_cleanup` gains left/right
  bounds, otherwise enemies that exit sideways stay in the dynamic array forever.
- Everything else — spawn-overlap guard, one-hit-one-kill, `+10` score,
  spawn-rate difficulty — is unchanged.

## Supersedes

`2026-07-22-mvp-enemy-loop.md` defined **Static enemy** as a block that does not
move under its own velocity. That term is retired by this note; enemies now
drift horizontally. The rest of that note still holds.
