# Blocks, pickups, and speed ramp

Scope agreed 2026-08-05 after grill. Work is epic `foooz-jwi` with children
`foooz-jwi.1` (kinds), `foooz-jwi.2` (pickup + Double Shot), `foooz-jwi.3`
(speed ramp). This note holds shared understanding only — no task lists.

Supersedes the **spawn-rate difficulty** “avoid speed scaling” rule from
`2026-07-22-mvp-enemy-loop.md` / `2026-08-04-menu-and-drifting-enemies.md`: this
MVP keeps spawn denser **and** raises drift speed over time.

## Language

**Block**:
A drifting hostile rectangle in the run. Code type renamed from `Enemy`, with a
kind that chooses size, color, score, and drop behaviour.
_Avoid_: Enemy (retired as the type name), Block for the player

**Green Block**:
The common Block — 40×40, `rl.GREEN`, +10 score, no pickup on death. Same drift
band as today’s enemies.
_Avoid_: normal enemy, basic enemy, default block

**Violet Block**:
The rarer Block — 50×50, `rl.VIOLET`, +20 score, drops a Pickup on death. Each
drift axis gets +0.25 px/frame on top of the normal roll (slightly faster).
_Avoid_: boss, power enemy, purple block (say Violet)

**Pickup**:
A small filled circle (~radius 12) spawned at a Violet Block’s death centre.
World-scrolls with the run; no own drift. Player overlap collects it; leaving
the bottom despawns it.
_Avoid_: power orb as a second name in docs (Pickup is canonical), magnet item

**Power_Up**:
One unlockable run ability, named in an enum. Active powers live in a
`bit_set[Power_Up]` on `Game_State` so later powers can stack.
_Avoid_: boolean flags per power, single exclusive enum for “current power”

**Double Shot**:
The first `Power_Up`. While active, each fire appends two projectiles on the
player’s top edge (left/right inset ~8px) into the same projectile list.
**Revised 2026-08-05** (see `2026-08-05-beige-orbit-pulse.md`): lasts **4s** per
collect/refresh, shown on a VIOLET power bar under the score — no longer
run-long. Cleared when the timer ends or by `reset_game`.
_Avoid_: dual gun, twin fire as type names

**Green-kill cadence**:
Violet spawn eligibility after a rolled number of *additional* Green Block kills,
drawn per cycle in 11–26, stored as an absolute target on a rising `green_kills`
total. At most one Violet alive. Only Green kills count; progress is kept if a
Violet leaves unkilled, and spawning Violet no longer zeroes the counter (see
Beige note — shared absolute targets).
_Avoid_: time-only violet spawn, random every spawn roll, fixed 25-kill cadence,
resetting green_kills on Violet spawn

**Spawn gate**:
The centred corridor Blocks enter and drift inside — 840 of 960px. Spawn x is
drawn inside it and sideways drift **bounces** off its edges, so a Block turns
around and keeps sliding instead of parking on the edge. Blocks enter view already
moving on both axes.
_Avoid_: full-width spawns, clamping/pinning at the gate edge, blocks exiting
sideways, holding horizontal drift until `y >= 0`

**Spawn margin**:
Extra headroom above the top edge (`BLOCK_SPAWN_MARGIN`, 80px) that a Block is
spawned into so it glides into view. `block_cleanup`'s off-top bound must allow
for it or a fresh spawn is reaped on its first frame.
_Avoid_: spawning at exactly `-height` (Blocks pop into view)

**Drift-band ramp**:
Difficulty lever that raises the min/max drift speeds used when **new** Blocks
roll velocity. Already-alive Blocks keep spawn-time vel. Runs alongside spawn-rate
difficulty.
_Avoid_: rewriting living Blocks’ velocity each frame, replacing spawn denser

## Decisions

- Rename `Enemy` → `Block` with `Block_Kind :: enum { Green, Violet }`. Player
  stays the red player rect, not a Block kind.
- Green +10 / Violet +20; Violet always awards +20 even after Double Shot is on.
- Violet eligible after a per-cycle rolled Green-kill cadence; max one Violet
  alive. **Revised 2026-08-05 (bug fix):** an unkilled Violet leaving the screen
  no longer resets the count. The original "reset on exit" rule, combined with
  full horizontal drift while a Block was still clipped above the top edge, let
  Violets slide out of bounds unseen and wipe the player's progress — so after the
  first Violet none ever appeared again.
- **Revised 2026-08-05:** Blocks spawn inside a centred gate and their horizontal
  drift is bounded by it, including above the top edge. Entry no longer holds
  sideways motion — that felt like early stopping. Falling off the bottom is still
  how a Block leaves.
- Opening spawn interval shortened to 45 frames; base drift band raised to
  1.0–2.5.
- **Revised 2026-08-05 (fluid motion pass):** three "Blocks stop moving" reports
  traced to the same two causes, both fixed:
  - The gate **pinned** `pos.x` at its edge, so a Block that reached one lost its
    sideways motion permanently and looked frozen. Now it **bounces**: position
    snaps to the edge and `vel_x` flips sign. This reverses the earlier "clamp,
    not bounce" decision.
  - `vel_y` was rolled with a random sign, so it fought the world scroll and left
    Blocks crawling. Vertical drift now takes the roll's **magnitude only**, so net
    fall is always `WORLD_SCROLL_SPEED + band` (3.0–4.5 px/frame at base). The
    `BLOCK_MIN_FALL_SPEED` floor and `limit_upward_drift` this replaced are gone —
    an always-downward roll needs no floor.
  - Gate widened 480 → 840px, and spawns start `BLOCK_SPAWN_MARGIN` (80px) further
    above the top edge so they glide in rather than pop in. `block_cleanup`'s
    off-top bound had to grow by the same margin or every spawn was reaped
    instantly.
- Cadence band set to 11–26 green kills (was briefly 5–8 for debugging, earlier
  10–23, originally a fixed 25).
- Violet death spawns one Pickup at centre. Collect grants / refreshes Double
  Shot for 4s (supersedes “first collect only / rest of run”; see beige note).
- Double Shot uses the existing `[dynamic]Projectile` — append two shots, no
  second array.
- Keep current spawn-interval shrinking. Add drift-band ramp: every 360 frames,
  +0.1 to min and max; caps min 2.0 / max 4.0; new rolls only.
- `reset_game` clears power_ups, green-kill counter, and ramp progress; shared
  sky still kept.
- Work split: (1) rename + kinds + Violet visuals/score/speed bonus, (2) Pickup +
  Double Shot + green-kill cadence, (3) drift-band ramp. (2) and (3) depend on (1).
