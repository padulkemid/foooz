package main

import rl "vendor:raylib"

// Appends one projectile at `pos` into the open shot list.
append_projectile :: proc(state: ^Game_State, pos: Position) {
	append(&state.projectiles, Projectile{pos = pos})
}

// Spawns shots while SPACE is held, gated by `shot_cd`. Single shot centres on
// the player top; Double Shot places two inset from left/right (`PROJECTILE_DOUBLE_PAD`).
projectile_control :: proc(state: ^Game_State) {
	if rl.IsKeyDown(.SPACE) && state.shot_cd <= 0 {
		y := state.player.y - PROJECTILE_HEIGHT

		if .Double_Shot in state.power_ups {
			left_x := state.player.x + PROJECTILE_DOUBLE_PAD
			right_x :=
				state.player.x + RECT_WIDTH - PROJECTILE_DOUBLE_PAD - PROJECTILE_WIDTH

			append_projectile(state, Position{x = left_x, y = y})
			append_projectile(state, Position{x = right_x, y = y})
		} else {
			x := state.player.x + (RECT_WIDTH / 2) - (PROJECTILE_WIDTH / 2)

			append_projectile(state, Position{x = x, y = y})
		}

		state.shot_cd = PROJECTILE_SHOT_COOLDOWN_FRAMES
	}
}

// Moves the player up/down by `RECT_MOVE_SPEED`, clamped to the screen.
// Arrow keys mirror WASD; both bindings are live at once (like multiple
// `KeyListener`s on the same action).
vertical_control :: proc(pos: ^Position) {
	top_limit := pos.y > 0
	bottom_limit := pos.y < SCREEN_HEIGHT - RECT_HEIGHT

	if (rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)) && top_limit {
		pos.y -= RECT_MOVE_SPEED
	}

	if (rl.IsKeyDown(.S) || rl.IsKeyDown(.DOWN)) && bottom_limit {
		pos.y += RECT_MOVE_SPEED
	}
}

// Moves the player left/right by `RECT_MOVE_SPEED`, clamped to the screen.
// Same dual WASD/arrows mapping as vertical.
horizontal_control :: proc(pos: ^Position) {
	left_limit := pos.x > 0
	right_limit := pos.x < SCREEN_WIDTH - RECT_WIDTH

	if (rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)) && left_limit {
		pos.x -= RECT_MOVE_SPEED
	}

	if (rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT)) && right_limit {
		pos.x += RECT_MOVE_SPEED
	}
}

// Collects this frame's player intent: move then shoot. Runs at the start of
// the Playing pipeline so later systems see the new position.
register_input :: proc(state: ^Game_State) {
	player_pos := &state.player

	vertical_control(player_pos)
	horizontal_control(player_pos)
	projectile_control(state)
}
