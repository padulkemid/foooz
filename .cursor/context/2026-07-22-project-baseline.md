# Project baseline (initial scan)

## Snapshot

- Repo is a tiny Odin + raylib game prototype.
- Entry point is `main.odin`; runtime logic is split across 4 root `.odin` files.
- Working copy is clean in Jujutsu (`jj status` shows no changes).
- Run/build commands from `README.md`:
  - `odin run .`
  - `odin build .` then `./foooz`

## File map

- `main.odin`
  - Defines global constants for window, player rectangle, and projectile.
  - Defines shared data structures: `Position`, `Projectile`, `Game_State`.
  - Initializes raylib window/FPS, creates initial state, and runs main game loop.
- `game.odin`
  - Orchestrates one frame in `game(state)`.
  - Handles drawing in `spawn_drawing(state)` (player, projectiles, UI text).
- `input.odin`
  - Handles player movement (`WASD`) with boundary checks.
  - Spawns projectiles on `SPACE` key press.
- `update.odin`
  - Advances projectile Y position every frame.
  - Removes off-screen projectiles with `ordered_remove`.

## Current gameplay behavior

- Player is a red rectangle moving inside window bounds.
- `SPACE` creates yellow projectile rectangles originating near player position.
- Projectiles move upward and are deleted once above top screen bound.
- HUD text displays controls and creator label.
- No enemies, collisions, score, or win/lose state yet.

## Data model and flow

- Central mutable state:
  - `Game_State.player: Position`
  - `Game_State.projectiles: [dynamic]Projectile`
- Per-frame order in `game(state)`:
  1. `register_input(state)`
  2. `spawn_drawing(state)`
  3. `projectile_system(state)`
- Main loop:
  - `for !rl.WindowShouldClose() { game(&state) }`

## Notes for next work

- `main.odin` includes debug prints and a `log` proc that is currently unused.
- `register_input` binds `projectile_pos := state.projectiles` but does not use it.
- Projectile spawn offset is hardcoded (`+10`, `+10`) instead of deriving from rectangle/projectile size constants.
- `projectile_system` updates after drawing, so motion appears one frame behind rendered position (small but notable if we polish feel).

## Suggested first cleanup targets

1. Remove dead code/debug output and keep one consistent logging approach.
2. Normalize formatting/indentation to one style across files.
3. Extract projectile spawn origin from existing constants.
4. Decide update/draw ordering rule and keep it consistent.
