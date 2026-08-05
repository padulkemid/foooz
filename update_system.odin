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
// advance the shared sky without moving the player or enemies.
apply_world_scroll :: proc(state: ^Game_State) {
	state.player.y += WORLD_SCROLL_SPEED

	for &proj in state.projectiles {
		proj.pos.y += WORLD_SCROLL_SPEED
	}
	for &enemy in state.enemies {
		enemy.pos.y += WORLD_SCROLL_SPEED
	}
	for &hit in state.hits {
		hit.pos.y += WORLD_SCROLL_SPEED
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

// Returns how many frames to wait between enemy spawns at this `frame` count.
// Starts slow (`ENEMY_SPAWN_START_FRAMES`) and steps down over time — difficulty
// is "spawn denser", not "enemies get faster".
enemy_spawn_interval :: proc(frame: i32) -> i32 {
	steps := frame / ENEMY_SPAWN_STEP_EVERY_FRAMES
	interval := ENEMY_SPAWN_START_FRAMES - (steps * ENEMY_SPAWN_STEP_FRAMES)
	if interval < ENEMY_SPAWN_MIN_FRAMES {
		return ENEMY_SPAWN_MIN_FRAMES
	}
	return interval
}

// Picks one drift component for a freshly spawned enemy: random side, random
// speed inside the configured band, so enemies never move in lockstep. Called
// once per axis, so the two axes are independent and the motion looks jumbled.
// `sides` is a local copy because Odin cannot index a constant array with a
// variable index.
random_drift :: proc() -> f32 {
	sides := ENEMY_DRIFT_SIDES
	steps := rl.GetRandomValue(
		i32(ENEMY_DRIFT_SPEED_MIN * ENEMY_DRIFT_SCALE),
		i32(ENEMY_DRIFT_SPEED_MAX * ENEMY_DRIFT_SCALE),
	)
	side := sides[rl.GetRandomValue(0, len(sides) - 1)]

	return side * (f32(steps) / ENEMY_DRIFT_SCALE)
}

// Maybe spawns one drifting enemy just above the top edge at a random x.
// Retries a few times if the roll would overlap the player (spawn-on-top feels
// unfair). Only runs when `frame % interval == 0`.
spawn_enemy :: proc(state: ^Game_State) {
	interval := enemy_spawn_interval(state.frame)
	if interval <= 0 || state.frame % interval != 0 {
		return
	}

	for _ in 0 ..< 8 {
		x := f32(rl.GetRandomValue(0, SCREEN_WIDTH - ENEMY_WIDTH))
		y: f32 = -ENEMY_HEIGHT
		overlaps_player := rect_overlaps(
			x,
			y,
			ENEMY_WIDTH,
			ENEMY_HEIGHT,
			state.player.x,
			state.player.y,
			RECT_WIDTH,
			RECT_HEIGHT,
		)

		if !overlaps_player {
			append(&state.enemies, Enemy{
				pos   = Position{x = x, y = y},
				vel_x = random_drift(),
				vel_y = random_drift(),
			})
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

// Applies each enemy's own drift on both axes. Deliberately unbounded: leaving
// the screen is the intended behaviour, and `enemy_cleanup` reaps them after.
// Vertical drift stacks on top of the shared world scroll, so an enemy can fall
// faster than the world or climb against it.
enemy_drift :: proc(state: ^Game_State) {
	for &enemy in state.enemies {
		enemy.pos.x += enemy.vel_x
		enemy.pos.y += enemy.vel_y
	}
}

// Removes enemies that leave the screen on any edge. The horizontal bounds are
// required, not cosmetic: without them a drifting enemy stays in the array
// forever once it exits sideways. The top bound is currently unreachable because
// the world scroll cancels the fastest upward drift, but it keeps retuning the
// drift band safe.
enemy_cleanup :: proc(state: ^Game_State) {
	#reverse for enemy, i in state.enemies {
		off_bottom := enemy.pos.y > SCREEN_HEIGHT
		off_top := enemy.pos.y < -ENEMY_HEIGHT
		off_left := enemy.pos.x < -ENEMY_WIDTH
		off_right := enemy.pos.x > SCREEN_WIDTH

		if off_bottom || off_top || off_left || off_right {
			ordered_remove(&state.enemies, i)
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

// Runs the non-collision world simulation for a single Playing frame: time,
// scroll, move, spawn, cleanup. Collisions are a separate step so hit logic
// stays isolated (like separating domain services from controllers).
update_world :: proc(state: ^Game_State) {
	state.frame += 1
	if state.shot_cd > 0 {
		state.shot_cd -= 1
	}
	apply_world_scroll(state)
	projectile_system(state)
	enemy_drift(state)
	spawn_enemy(state)
	update_clouds(state)
	hit_cleanup(state)
	enemy_cleanup(state)
	clamp_player(state)
}
