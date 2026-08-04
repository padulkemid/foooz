package main

import rl "vendor:raylib"

// Keeps the player rectangle inside screen bounds after movement and scroll.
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

// Applies the global upward-travel feel by shifting entities down the screen.
apply_world_scroll :: proc(state: ^Game_State) {
	state.player.y += WORLD_SCROLL_SPEED

	for &proj in state.projectiles {
		proj.pos.y += WORLD_SCROLL_SPEED
	}
	for &enemy in state.enemies {
		enemy.pos.y += WORLD_SCROLL_SPEED
	}
	for &cloud in state.clouds {
		cloud.pos.y += WORLD_SCROLL_SPEED
	}
	for &hit in state.hits {
		hit.pos.y += WORLD_SCROLL_SPEED
	}
}

// Moves projectiles upward and removes them once they leave the top edge.
projectile_system :: proc(state: ^Game_State) {
	#reverse for &proj, i in state.projectiles {
		proj.pos.y -= PROJECTILE_SPEED
		if proj.pos.y < -PROJECTILE_HEIGHT {
			ordered_remove(&state.projectiles, i)
		}
	}
}

// Computes the current enemy spawn interval based on elapsed frame count.
enemy_spawn_interval :: proc(frame: i32) -> i32 {
	steps := frame / ENEMY_SPAWN_STEP_EVERY_FRAMES
	interval := ENEMY_SPAWN_START_FRAMES - (steps * ENEMY_SPAWN_STEP_FRAMES)
	if interval < ENEMY_SPAWN_MIN_FRAMES {
		return ENEMY_SPAWN_MIN_FRAMES
	}
	return interval
}

// Picks a horizontal velocity for a freshly spawned enemy: random side, random
// speed inside the configured band, so enemies never move in lockstep.
// `sides` is a local copy because Odin cannot index a constant array with a
// variable index.
random_drift :: proc() -> i32 {
	sides := ENEMY_DRIFT_SIDES
	speed := rl.GetRandomValue(ENEMY_DRIFT_SPEED_MIN, ENEMY_DRIFT_SPEED_MAX)
	side := sides[rl.GetRandomValue(0, len(sides) - 1)]

	return side * speed
}

// Spawns a drifting enemy near the top at random x without overlapping player.
spawn_enemy :: proc(state: ^Game_State) {
	interval := enemy_spawn_interval(state.frame)
	if interval <= 0 || state.frame % interval != 0 {
		return
	}

	for _ in 0 ..< 8 {
		x := rl.GetRandomValue(0, SCREEN_WIDTH - ENEMY_WIDTH)
		y: i32 = -ENEMY_HEIGHT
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
			})
			return
		}
	}
}

// Spawns visual-only clouds at a fixed frame cadence.
spawn_cloud :: proc(state: ^Game_State) {
	if state.frame % CLOUD_SPAWN_EVERY_FRAMES != 0 {
		return
	}

	width := rl.GetRandomValue(CLOUD_WIDTH_MIN, CLOUD_WIDTH_MAX)
	height := rl.GetRandomValue(CLOUD_HEIGHT_MIN, CLOUD_HEIGHT_MAX)
	x := rl.GetRandomValue(-width / 2, SCREEN_WIDTH - width / 2)
	y := -height

	append(&state.clouds, Cloud{
		pos    = Position{x = x, y = y},
		width  = width,
		height = height,
	})
}

// Ticks hit effect lifetimes and removes expired entries.
hit_cleanup :: proc(state: ^Game_State) {
	#reverse for &hit, i in state.hits {
		hit.ttl -= 1
		if hit.ttl <= 0 {
			ordered_remove(&state.hits, i)
		}
	}
}

// Applies each enemy's own horizontal velocity. Deliberately unbounded: leaving
// the screen is the intended behaviour, and `enemy_cleanup` reaps them after.
enemy_drift :: proc(state: ^Game_State) {
	for &enemy in state.enemies {
		enemy.pos.x += enemy.vel_x
	}
}

// Removes enemies that leave the screen on any edge. The horizontal bounds are
// required, not cosmetic: without them a drifting enemy stays in the array
// forever once it exits sideways.
enemy_cleanup :: proc(state: ^Game_State) {
	#reverse for enemy, i in state.enemies {
		off_bottom := enemy.pos.y > SCREEN_HEIGHT
		off_left := enemy.pos.x < -ENEMY_WIDTH
		off_right := enemy.pos.x > SCREEN_WIDTH

		if off_bottom || off_left || off_right {
			ordered_remove(&state.enemies, i)
		}
	}
}

// Removes clouds that scroll past the bottom of the screen.
cloud_cleanup :: proc(state: ^Game_State) {
	#reverse for cloud, i in state.clouds {
		if cloud.pos.y > SCREEN_HEIGHT + cloud.height {
			ordered_remove(&state.clouds, i)
		}
	}
}

// Runs the non-collision world simulation for a single frame.
update_world :: proc(state: ^Game_State) {
	state.frame += 1
	if state.shot_cd > 0 {
		state.shot_cd -= 1
	}
	apply_world_scroll(state)
	projectile_system(state)
	enemy_drift(state)
	spawn_enemy(state)
	spawn_cloud(state)
	hit_cleanup(state)
	enemy_cleanup(state)
	cloud_cleanup(state)
	clamp_player(state)
}
