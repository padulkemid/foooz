# Beige Block and Orbit Pulse

Scope agreed 2026-08-05 after grill. Extends the Blocks / Power_Up model from
`2026-08-05-blocks-powerups-speed.md`. This note holds shared understanding only —
no task lists.

**Supersedes** the Double Shot “lasts for the rest of the run” decision in that
note: Double Shot is now a **timed** power (8s) with a HUD duration bar. Orbit
Pulse introduces a second timed power (6s) that stacks with it.

## Language

**Beige Block**:
The rarest Block — 60×60, `rl.BEIGE`, +30 score, drops an Orbit Pulse Pickup on
death. Each drift axis gets +0.35 px/frame on top of the normal roll (a little
faster than Violet’s +0.25).
_Avoid_: boss, tan block, third enemy as a type name

**Orbit Pulse**:
A timed `Power_Up` (6s). While active, every 12 frames (~200ms at 60 FPS) the
player automatically emits four uncontrolled circular orbs in an alternating
pattern: cardinal (up/down/left/right), then corner (diagonals), then cardinal
again. Not the main weapon — SPACE still fires rect shots (± Double Shot).
_Avoid_: destroys everything, circular projectiles as the power name, main gun

**Orbit orb**:
A small filled circle (radius 8, speed 30 px/frame, `rl.BEIGE`) spawned by Orbit
Pulse. Uncontrolled; damages Blocks like a normal projectile (one hit consumes
the orb and runs the normal destroy path). Orbs already in flight keep going after
the power expires; the timer only stops new pulses.
_Avoid_: bullet as a second name, piercing shot

**Power duration**:
How long a collected power stays in `power_ups` before it is removed. Double Shot
= 8s; Orbit Pulse = 6s. Collecting the matching Pickup starts or refreshes that
timer. Both can be active at once (stack).
_Avoid_: permanent unlock this MVP, ammo count

**Power bar**:
A filled rectangle under the score that shows remaining power duration. Double
Shot bar is `rl.VIOLET`; Orbit Pulse bar is `rl.BEIGE`. Drawn only while that
power is active; the fill shrinks as time runs out (full → empty).
_Avoid_: icon row, text-only timer

**Pickup kind**:
Which power a Pickup grants. Same circle radius as today; tinted Violet or Beige
so the drop is readable. Collect grants / refreshes that power’s duration.
_Avoid_: one pickup type that always grants Double Shot

**Beige-kill cadence**:
Beige spawn eligibility after a rolled number of *additional* Green Block kills,
drawn per cycle in 13–28 (Violet’s 11–26 band shifted +2). Both kinds read the
same rising `green_kills` total and store an **absolute** target
(`green_kills + roll`). Spawning one kind only reschedules that kind — it never
resets the counter — so Violet cannot starve Beige. At most one Beige alive. If
both are eligible on the same spawn tick, prefer Beige.
_Avoid_: resetting green_kills on power-Block spawn, separate counters per kind,
time-only beige spawn

## Decisions

- Add `Block_Kind.Beige` with size 60×60, `rl.BEIGE`, score +30, drift bonus
  +0.35 per axis.
- Add `Power_Up.Orbit_Pulse`. Double Shot remains the SPACE dual-rect behaviour
  but is now timed (8s / 480 frames at 60 FPS), not run-long.
- Orbit Pulse lasts 6s (360 frames): pulse every 12 frames, four orbs, alternate
  cardinal ↔ corner from the player. Orb radius 8, speed 30, color BEIGE.
- Orb–Block collision matches rect projectiles: destroy one Block, award that
  Block’s score / drops, remove the orb. No piercing.
- When the Orbit Pulse timer ends, stop spawning new pulses; leftover orbs stay
  until they hit or leave the screen.
- `Pickup` gains a kind (Double Shot vs Orbit Pulse) and matching tint. Collect
  adds the power to the bit-set and starts/refreshes its duration timer.
- HUD: stack two duration bars under the score (Double Shot VIOLET above, Orbit
  Pulse BEIGE below); omit a bar when that power is inactive.
- Beige cadence 13–28 additional green kills; Violet 11–26; both read one rising
  `green_kills` total with absolute targets. **Revised 2026-08-05 (bug fix):**
  spawning a power Block no longer resets `green_kills` — that let Violet (lower
  band) always fire first and wipe progress before Beige could ever qualify.
  Each kind now sets `threshold = green_kills + roll(band)` only for itself.
  Max one of each power Block alive; Beige preferred if both eligible.
- `reset_game` clears both powers, both timers, beige threshold, and orbit orbs.
- Work split: (1) Beige Block kind + cadence, (2) timed powers + Pickup kind +
  HUD bars (includes Double Shot 4s change), (3) Orbit Pulse orbs + collision.
  (2) and (3) depend on (1) for the Beige drop; (3) depends on (2) for the timer.
