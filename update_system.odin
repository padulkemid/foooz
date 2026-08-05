package main

import rl "vendor:raylib"

// Forces the player rectangle back inside the screen after movement + scroll.
// Input already tries to clamp, but world scroll can push the player down past
// the bottom — this is the safety net (like validating a DTO after mutation).
clamp_player :: proc(state: ^Game_State) {
	if state.player.x < 0 {
		state.player.x = 0
	}

	if state.player.x > SCREEN_WIDTH - RECT_WIDTH {
		state.player.x = SCREEN_WIDTH - RECT_WIDTH
	}

	if state.player.y < 0 {
		state.player.y = 0
	}

	if state.player.y > SCREEN_HEIGHT - RECT_HEIGHT {
		state.player.y = SCREEN_HEIGHT - RECT_HEIGHT
	}
}

// Fakes "flying upward" by shifting gameplay entities **down** the screen each
// frame. Camera stays fixed; the world slides (common 2D trick — not a real
// camera transform). Clouds use `update_clouds` instead so the Main Menu can
// advance the shared sky without moving the player or Blocks.
apply_world_scroll :: proc(state: ^Game_State) {
	state.player.y += WORLD_SCROLL_SPEED

	for &proj in state.projectiles {
		proj.pos.y += WORLD_SCROLL_SPEED
	}
	for &block in state.blocks {
		block.pos.y += WORLD_SCROLL_SPEED
	}
	for &hit in state.hits {
		hit.pos.y += WORLD_SCROLL_SPEED
	}
	for &pickup in state.pickups {
		pickup.pos.y += WORLD_SCROLL_SPEED
	}
	for &orb in state.orbit_orbs {
		orb.pos.y += WORLD_SCROLL_SPEED
	}
}

// Moves every projectile toward the top (`y -= speed`) and deletes ones that
// leave the screen. `#reverse` walks the dynamic array backward so
// `ordered_remove` does not skip the next item when indices shift — same idea
// as removing from a Kotlin/TS list while iterating reverse.
projectile_system :: proc(state: ^Game_State) {
	#reverse for &proj, i in state.projectiles {
		proj.pos.y -= PROJECTILE_SPEED
		if proj.pos.y < -PROJECTILE_HEIGHT {
			ordered_remove(&state.projectiles, i)
		}
	}
}

// Returns how many frames to wait between Block spawns at this `frame` count.
// Starts slow and steps down over time — "spawn denser" difficulty.
block_spawn_interval :: proc(frame: i32) -> i32 {
	steps := frame / BLOCK_SPAWN_STEP_EVERY_FRAMES
	interval := BLOCK_SPAWN_START_FRAMES - (steps * BLOCK_SPAWN_STEP_FRAMES)
	if interval < BLOCK_SPAWN_MIN_FRAMES {
		return BLOCK_SPAWN_MIN_FRAMES
	}
	return interval
}

// Raises the live drift band used by new Block rolls. Already-alive Blocks keep
// their spawn-time velocity. Caps stop the band from becoming unreadable.
advance_drift_band :: proc(state: ^Game_State) {
	if state.frame <= 0 || state.frame % BLOCK_DRIFT_RAMP_EVERY_FRAMES != 0 {
		return
	}

	state.drift_min += BLOCK_DRIFT_RAMP_STEP
	state.drift_max += BLOCK_DRIFT_RAMP_STEP
	if state.drift_min > BLOCK_DRIFT_RAMP_MIN_CAP {
		state.drift_min = BLOCK_DRIFT_RAMP_MIN_CAP
	}
	if state.drift_max > BLOCK_DRIFT_RAMP_MAX_CAP {
		state.drift_max = BLOCK_DRIFT_RAMP_MAX_CAP
	}
}

// Picks one drift component inside the state's current band: random side,
// random speed. Called once per axis so motion looks jumbled. `sides` is a
// local copy because Odin cannot index a constant array with a variable index.
random_drift :: proc(state: ^Game_State) -> f32 {
	sides := BLOCK_DRIFT_SIDES
	steps := rl.GetRandomValue(
		i32(state.drift_min * BLOCK_DRIFT_SCALE),
		i32(state.drift_max * BLOCK_DRIFT_SCALE),
	)
	side := sides[rl.GetRandomValue(0, len(sides) - 1)]

	return side * (f32(steps) / BLOCK_DRIFT_SCALE)
}

// Adds a signed drift bonus to one axis while keeping the roll's sign.
boost_drift_axis :: proc(value: f32, bonus: f32) -> f32 {
	if value < 0 {
		return value - bonus
	}

	return value + bonus
}

// Rolls vel_x / vel_y for a new Block. Violet / Beige get their kind bonus per
// axis. Sideways drift keeps the roll's random side, but vertical drift takes the
// magnitude only: a negative vel_y would fight the world scroll and leave the
// Block crawling or hovering. Net fall is therefore scroll + band, never less.
block_spawn_velocity :: proc(state: ^Game_State, kind: Block_Kind) -> (f32, f32) {
	vel_x := random_drift(state)
	vel_y := abs(random_drift(state))

	switch kind {
	case .Green:
	case .Violet:
		vel_x = boost_drift_axis(vel_x, BLOCK_VIOLET_DRIFT_BONUS)
		vel_y = boost_drift_axis(vel_y, BLOCK_VIOLET_DRIFT_BONUS)
	case .Beige:
		vel_x = boost_drift_axis(vel_x, BLOCK_BEIGE_DRIFT_BONUS)
		vel_y = boost_drift_axis(vel_y, BLOCK_BEIGE_DRIFT_BONUS)
	}

	return vel_x, vel_y
}

// True when a Violet is already in the blocks list (max one alive).
violet_alive :: proc(state: ^Game_State) -> bool {
	for block in state.blocks {
		if block.kind == .Violet {
			return true
		}
	}

	return false
}

// True when a Beige is already in the blocks list (max one alive).
beige_alive :: proc(state: ^Game_State) -> bool {
	for block in state.blocks {
		if block.kind == .Beige {
			return true
		}
	}

	return false
}

// Rolls how many *additional* green kills until the next Violet (inclusive band).
roll_violet_threshold :: proc() -> i32 {
	return rl.GetRandomValue(
		BLOCK_VIOLET_GREEN_KILLS_MIN,
		BLOCK_VIOLET_GREEN_KILLS_MAX,
	)
}

// Rolls how many *additional* green kills until the next Beige (inclusive band).
roll_beige_threshold :: proc() -> i32 {
	return rl.GetRandomValue(
		BLOCK_BEIGE_GREEN_KILLS_MIN,
		BLOCK_BEIGE_GREEN_KILLS_MAX,
	)
}

// Sets the next Violet absolute target from the current green-kill total.
schedule_violet :: proc(state: ^Game_State) {
	state.violet_threshold = state.green_kills + roll_violet_threshold()
}

// Sets the next Beige absolute target from the current green-kill total.
schedule_beige :: proc(state: ^Game_State) {
	state.beige_threshold = state.green_kills + roll_beige_threshold()
}

// Chooses Green normally. Prefers Beige over Violet when both absolute targets
// are met and not already alive. `green_kills` only goes up (and resets on a new
// run) — spawning a power Block never wipes the other kind's progress.
block_spawn_kind :: proc(state: ^Game_State) -> Block_Kind {
	if state.green_kills >= state.beige_threshold && !beige_alive(state) {
		return .Beige
	}

	if state.green_kills >= state.violet_threshold && !violet_alive(state) {
		return .Violet
	}

	return .Green
}

// Maybe spawns one drifting Block above the top edge at a random x inside the
// gate, `BLOCK_SPAWN_MARGIN` clear of the edge so it glides into view rather than
// popping in. Retries if the roll would overlap the player. Only runs on cadence.
spawn_block :: proc(state: ^Game_State) {
	interval := block_spawn_interval(state.frame)
	if interval <= 0 || state.frame % interval != 0 {
		return
	}

	kind := block_spawn_kind(state)
	width := block_width(kind)
	height := block_height(kind)

	for _ in 0 ..< 8 {
		x := f32(rl.GetRandomValue(BLOCK_GATE_LEFT, i32(BLOCK_GATE_RIGHT - width)))
		y := -height - BLOCK_SPAWN_MARGIN
		spawn_rect := Rect{
			pos    = Position{x = x, y = y},
			width  = width,
			height = height,
		}
		player_rect := Rect{
			pos    = state.player,
			width  = RECT_WIDTH,
			height = RECT_HEIGHT,
		}

		if !rect_overlaps(spawn_rect, player_rect) {
			vel_x, vel_y := block_spawn_velocity(state, kind)
			append(&state.blocks, Block{
				kind  = kind,
				pos   = Position{x = x, y = y},
				vel_x = vel_x,
				vel_y = vel_y,
			})
			if kind == .Violet {
				schedule_violet(state)
			}

			if kind == .Beige {
				schedule_beige(state)
			}

			return
		}
	}
}

// Spawns one visual-only cloud on a fixed frame cadence. No gameplay effect —
// decoration for the shared sky.
spawn_cloud :: proc(state: ^Game_State) {
	if state.frame % CLOUD_SPAWN_EVERY_FRAMES != 0 {
		return
	}

	width := rl.GetRandomValue(CLOUD_WIDTH_MIN, CLOUD_WIDTH_MAX)
	height := rl.GetRandomValue(CLOUD_HEIGHT_MIN, CLOUD_HEIGHT_MAX)
	x := f32(rl.GetRandomValue(-width / 2, SCREEN_WIDTH - width / 2))
	y := f32(-height)

	append(&state.clouds, Cloud{
		pos    = Position{x = x, y = y},
		width  = width,
		height = height,
	})
}

// Counts down hit-effect lifetimes and removes expired rings. `#reverse` for
// safe removal while iterating (see `projectile_system`).
hit_cleanup :: proc(state: ^Game_State) {
	#reverse for &hit, i in state.hits {
		hit.ttl -= 1
		if hit.ttl <= 0 {
			ordered_remove(&state.hits, i)
		}
	}
}

// Reflects a Block off the centre gate edges: the position is pushed back to the
// edge and `vel_x` flips sign, so the Block turns around and keeps sliding.
// Pinning it to the edge instead (the old behaviour) killed the sideways motion
// for good and made the Block look frozen mid-screen.
bounce_block_off_gate :: proc(block: ^Block) {
	right_limit := f32(BLOCK_GATE_RIGHT) - block_width(block.kind)

	if block.pos.x < BLOCK_GATE_LEFT {
		block.pos.x = BLOCK_GATE_LEFT
		block.vel_x = abs(block.vel_x)
	}

	if block.pos.x > right_limit {
		block.pos.x = right_limit
		block.vel_x = -abs(block.vel_x)
	}
}

// Applies each Block's own drift. Vertical drift stacks on top of world scroll
// and is deliberately unbounded downward — falling off the bottom is intended and
// `block_cleanup` reaps them after.
//
// Horizontal drift always runs, including while the Block is still above the top
// edge, and bounces off the gate. Every Block is therefore in motion on both axes
// from its first frame to its last.
block_drift :: proc(state: ^Game_State) {
	for &block in state.blocks {
		block.pos.x += block.vel_x
		block.pos.y += block.vel_y

		bounce_block_off_gate(&block)
	}
}

// Removes Blocks that leave any screen edge. The top bound allows for
// `BLOCK_SPAWN_MARGIN`, otherwise a fresh spawn would be reaped on the same frame
// it appears. The side bounds are unreachable now that drift bounces off the
// centre gate; they stay as a safety net in case the gate is widened or removed
// later. An unkilled Violet keeps the green-kill progress, so the next spawn tick
// offers another Violet instead of making the player earn the whole cadence again.
block_cleanup :: proc(state: ^Game_State) {
	#reverse for block, i in state.blocks {
		w := block_width(block.kind)
		h := block_height(block.kind)
		off_bottom := block.pos.y > SCREEN_HEIGHT
		off_top := block.pos.y < -h - BLOCK_SPAWN_MARGIN
		off_left := block.pos.x < -w
		off_right := block.pos.x > SCREEN_WIDTH

		if off_bottom || off_top || off_left || off_right {
			ordered_remove(&state.blocks, i)
		}
	}
}

// Removes pickups that scrolled past the bottom so the list does not grow forever.
pickup_cleanup :: proc(state: ^Game_State) {
	#reverse for pickup, i in state.pickups {
		if pickup.pos.y - PICKUP_RADIUS > SCREEN_HEIGHT {
			ordered_remove(&state.pickups, i)
		}
	}
}

// Removes clouds that have scrolled past the bottom of the screen so the
// dynamic array does not grow forever.
cloud_cleanup :: proc(state: ^Game_State) {
	#reverse for cloud, i in state.clouds {
		if cloud.pos.y > SCREEN_HEIGHT + f32(cloud.height) {
			ordered_remove(&state.clouds, i)
		}
	}
}

// Advances the shared sky for one frame: scroll, spawn, and reap. Called from
// both the Main Menu and Playing so the cloud field is continuous. Caller owns
// `state.frame` (used by spawn cadence). Pause does **not** call this — sky
// freezes with the run.
update_clouds :: proc(state: ^Game_State) {
	for &cloud in state.clouds {
		cloud.pos.y += WORLD_SCROLL_SPEED
	}

	spawn_cloud(state)
	cloud_cleanup(state)
}

// Counts down timed powers and removes them from the bit-set when TTL hits zero.
// Double Shot then falls back to a single SPACE shot; Orbit Pulse stops new pulses.
tick_power_timers :: proc(state: ^Game_State) {
	if .Double_Shot in state.power_ups {
		state.double_shot_ttl -= 1

		if state.double_shot_ttl <= 0 {
			state.power_ups -= {.Double_Shot}
			state.double_shot_ttl = 0
		}
	}

	if .Orbit_Pulse in state.power_ups {
		state.orbit_pulse_ttl -= 1

		if state.orbit_pulse_ttl <= 0 {
			state.power_ups -= {.Orbit_Pulse}
			state.orbit_pulse_ttl = 0
		}
	}
}

// Appends one orbit orb at the player centre with the given velocity.
append_orbit_orb :: proc(state: ^Game_State, vel: Position) {
	append(&state.orbit_orbs, Orbit_Orb{
		pos = Position{
			x = state.player.x + (RECT_WIDTH / 2),
			y = state.player.y + (RECT_HEIGHT / 2),
		},
		vel_x = vel.x,
		vel_y = vel.y,
	})
}

// Spawns one Orbit Pulse: four orbs in cardinal or corner directions, then flips
// the pattern for the next pulse. Only called while Orbit Pulse is active.
spawn_orbit_pulse :: proc(state: ^Game_State) {
	speed := f32(ORBIT_ORB_SPEED)
	diag := f32(ORBIT_ORB_DIAG_SPEED)

	if state.orbit_next_corner {
		append_orbit_orb(state, Position{x = -diag, y = -diag})
		append_orbit_orb(state, Position{x = diag, y = -diag})
		append_orbit_orb(state, Position{x = -diag, y = diag})
		append_orbit_orb(state, Position{x = diag, y = diag})
	} else {
		append_orbit_orb(state, Position{x = 0, y = -speed})
		append_orbit_orb(state, Position{x = 0, y = speed})
		append_orbit_orb(state, Position{x = -speed, y = 0})
		append_orbit_orb(state, Position{x = speed, y = 0})
	}

	state.orbit_next_corner = !state.orbit_next_corner
}

// While Orbit Pulse is active, fires a pulse every ORBIT_PULSE_EVERY_FRAMES.
// When the power expires, this stops — leftover orbs keep moving via orbit_orb_system.
orbit_pulse_fire :: proc(state: ^Game_State) {
	if .Orbit_Pulse not_in state.power_ups {
		return
	}

	if state.orbit_fire_cd > 0 {
		state.orbit_fire_cd -= 1
		return
	}

	spawn_orbit_pulse(state)
	state.orbit_fire_cd = ORBIT_PULSE_EVERY_FRAMES
}

// Moves every orbit orb by its velocity and removes ones that leave the screen.
orbit_orb_system :: proc(state: ^Game_State) {
	#reverse for &orb, i in state.orbit_orbs {
		orb.pos.x += orb.vel_x
		orb.pos.y += orb.vel_y

		off_left := orb.pos.x < -ORBIT_ORB_RADIUS
		off_right := orb.pos.x > SCREEN_WIDTH + ORBIT_ORB_RADIUS
		off_top := orb.pos.y < -ORBIT_ORB_RADIUS
		off_bottom := orb.pos.y > SCREEN_HEIGHT + ORBIT_ORB_RADIUS

		if off_left || off_right || off_top || off_bottom {
			ordered_remove(&state.orbit_orbs, i)
		}
	}
}

// Runs the non-collision world simulation for a single Playing frame: time,
// scroll, move, spawn, cleanup. Collisions are a separate step so hit logic
// stays isolated (like separating domain services from controllers).
update_world :: proc(state: ^Game_State) {
	state.frame += 1
	if state.shot_cd > 0 {
		state.shot_cd -= 1
	}

	tick_power_timers(state)
	advance_drift_band(state)
	apply_world_scroll(state)
	projectile_system(state)
	orbit_pulse_fire(state)
	orbit_orb_system(state)
	block_drift(state)
	spawn_block(state)
	update_clouds(state)
	hit_cleanup(state)
	block_cleanup(state)
	pickup_cleanup(state)
	clamp_player(state)
}
