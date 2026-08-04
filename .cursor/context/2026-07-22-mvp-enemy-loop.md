# MVP enemy loop

This note captures the agreed first gameplay MVP extension after the base demo.
It is the shared scope for implementation and future iterations.

## Language

**Static enemy** (retired 2026-08-04):
A spawned green block that does not move by its own velocity.
Superseded by **Drifting enemy** in `2026-08-04-menu-and-drifting-enemies.md`.

**Spawn-rate difficulty**:
Difficulty growth implemented only by reducing time between enemy spawns.
_Avoid_: speed scaling, AI scaling

**World scroll upward**:
A continuous upward-travel feel produced by shifting world objects each frame.
_Avoid_: level transition, camera cut

**Visual-only cloud**:
A background-only rendered object with no collision or scoring behavior.
_Avoid_: obstacle cloud, interactable cloud

## Decisions

- Enemies spawn repeatedly at random positions, can exist in multiple count.
- Enemy spawn must not overlap the player at spawn time.
- One projectile hit removes exactly one enemy and the hit projectile.
- Each enemy destroyed gives `+10` score.
- World scroll feel is active; enemies are removed when clipped at bottom.
- Clouds are rendered using raylib primitives only (no external asset files).
