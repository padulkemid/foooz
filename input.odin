package main

import rl "vendor:raylib"

projectile_control :: proc(state: ^Game_State) {
	if rl.IsKeyDown(.SPACE) && state.shot_cd <= 0 {
		p := Projectile {
			pos = Position{
				x = state.player.x + (RECT_WIDTH / 2) - (PROJECTILE_WIDTH / 2),
				y = state.player.y - PROJECTILE_HEIGHT,
			},
		}

		append(&state.projectiles, p)
		state.shot_cd = PROJECTILE_SHOT_COOLDOWN_FRAMES
	}
}

vertical_control :: proc(pos: ^Position) {
	top_limit := pos.y > 0
	bottom_limit := pos.y < SCREEN_HEIGHT - RECT_HEIGHT

	if rl.IsKeyDown(.W) && top_limit {
		pos.y -= RECT_MOVE_SPEED
	}

	if rl.IsKeyDown(.S) && bottom_limit {
		pos.y += RECT_MOVE_SPEED
	}
}

horizontal_control :: proc(pos: ^Position) {
	left_limit := pos.x > 0
	right_limit := pos.x < SCREEN_WIDTH - RECT_WIDTH

	if rl.IsKeyDown(.A) && left_limit {
		pos.x -= RECT_MOVE_SPEED
	}

	if rl.IsKeyDown(.D) && right_limit {
		pos.x += RECT_MOVE_SPEED
	}
}

register_input :: proc(state: ^Game_State) {
	player_pos := &state.player

	vertical_control(player_pos)
	horizontal_control(player_pos)
	projectile_control(state)
}

