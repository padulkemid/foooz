package main

import rl "vendor:raylib"

// Emits projectiles while SPACE is held, limited by a frame cooldown.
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

// Applies vertical movement with top and bottom screen bounds.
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

// Applies horizontal movement with left and right screen bounds.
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

// Collects and applies per-frame player input and shooting intent.
register_input :: proc(state: ^Game_State) {
	player_pos := &state.player

	vertical_control(player_pos)
	horizontal_control(player_pos)
	projectile_control(state)
}
