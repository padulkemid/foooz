package main

import rl "vendor:raylib"

rect_overlaps :: proc(
	ax, ay, aw, ah: i32,
	bx, by, bw, bh: i32,
) -> bool {
	return ax < bx + bw &&
		ax + aw > bx &&
		ay < by + bh &&
		ay + ah > by
}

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

projectile_system :: proc(state: ^Game_State) {
	#reverse for &proj, i in state.projectiles {
		proj.pos.y -= PROJECTILE_SPEED
		if proj.pos.y < -PROJECTILE_HEIGHT {
			ordered_remove(&state.projectiles, i)
		}
	}
}

enemy_spawn_interval :: proc(frame: i32) -> i32 {
	steps := frame / ENEMY_SPAWN_STEP_EVERY_FRAMES
	interval := ENEMY_SPAWN_START_FRAMES - (steps * ENEMY_SPAWN_STEP_FRAMES)
	if interval < ENEMY_SPAWN_MIN_FRAMES {
		return ENEMY_SPAWN_MIN_FRAMES
	}
	return interval
}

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
			append(&state.enemies, Enemy{pos = Position{x = x, y = y}})
			return
		}
	}
}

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

projectile_enemy_hits :: proc(state: ^Game_State) {
	#reverse for proj, pi in state.projectiles {
		#reverse for enemy, ei in state.enemies {
			hit := rect_overlaps(
				proj.pos.x,
				proj.pos.y,
				PROJECTILE_WIDTH,
				PROJECTILE_HEIGHT,
				enemy.pos.x,
				enemy.pos.y,
				ENEMY_WIDTH,
				ENEMY_HEIGHT,
			)
			if hit {
				append(&state.hits, Hit_Effect{
					pos = Position{
						x = enemy.pos.x + (ENEMY_WIDTH / 2),
						y = enemy.pos.y + (ENEMY_HEIGHT / 2),
					},
					ttl = 12,
				})
				ordered_remove(&state.enemies, ei)
				ordered_remove(&state.projectiles, pi)
				state.score += ENEMY_SCORE
				break
			}
		}
	}
}

hit_cleanup :: proc(state: ^Game_State) {
	#reverse for &hit, i in state.hits {
		hit.ttl -= 1
		if hit.ttl <= 0 {
			ordered_remove(&state.hits, i)
		}
	}
}

enemy_cleanup :: proc(state: ^Game_State) {
	#reverse for enemy, i in state.enemies {
		if enemy.pos.y > SCREEN_HEIGHT {
			ordered_remove(&state.enemies, i)
		}
	}
}

cloud_cleanup :: proc(state: ^Game_State) {
	#reverse for cloud, i in state.clouds {
		if cloud.pos.y > SCREEN_HEIGHT + cloud.height {
			ordered_remove(&state.clouds, i)
		}
	}
}

update_world :: proc(state: ^Game_State) {
	state.frame += 1
	if state.shot_cd > 0 {
		state.shot_cd -= 1
	}
	apply_world_scroll(state)
	projectile_system(state)
	spawn_enemy(state)
	spawn_cloud(state)
	projectile_enemy_hits(state)
	hit_cleanup(state)
	enemy_cleanup(state)
	cloud_cleanup(state)
	clamp_player(state)
}
