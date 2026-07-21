# UI and shooting polish

This note captures the follow-up MVP polish pass for readability and game feel.
It keeps scope small while preserving the existing endless-loop direction.

## Decisions

- Branding text moves to lower-left and uses smaller text size.
- Version label is shown as `v0.0.1-alpha` below branding text.
- Score moves to top-right with a smaller UI font.
- Space shooting supports press-and-hold behavior with a frame cooldown.
- Projectile speed is reduced for more readable collisions.
- Enemy hit now produces short visual feedback before disappearing.

## Language

**Press-and-hold fire**:
Holding `SPACE` continuously emits projectiles at fixed cooldown intervals.
_Avoid_: tap-only fire, burst fire

**Hit feedback**:
A short-lived visual cue shown at the impact point when enemy is destroyed.
_Avoid_: silent despawn, invisible collision
