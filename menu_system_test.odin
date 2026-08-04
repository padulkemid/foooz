package main

import "core:testing"

@(test)
next_option_wraps_forward :: proc(t: ^testing.T) {
	testing.expect_value(t, next_option(.Start, 1), Menu_Option.Quit)
	testing.expect_value(t, next_option(.Quit, 1), Menu_Option.Start)
}

// Negative deltas are the reason `next_option` adds `count` before the modulo:
// Odin's `%` keeps the sign of the left operand, so a bare `-1` would index out
// of range.
@(test)
next_option_wraps_backward :: proc(t: ^testing.T) {
	testing.expect_value(t, next_option(.Quit, -1), Menu_Option.Start)
	testing.expect_value(t, next_option(.Start, -1), Menu_Option.Quit)
}

@(test)
next_option_stays_in_range :: proc(t: ^testing.T) {
	count := len(Menu_Option)

	for delta in -4 ..= 4 {
		result := int(next_option(.Start, delta))

		testing.expectf(
			t,
			result >= 0 && result < count,
			"delta %d escaped the enum range with %d",
			delta,
			result,
		)
	}
}

@(test)
reset_game_clears_everything :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.projectiles, Projectile{pos = Position{x = 1, y = 2}})
	append(&state.enemies, Enemy{pos = Position{x = 3, y = 4}})
	append(&state.clouds, Cloud{pos = Position{x = 5, y = 6}, width = 10, height = 10})
	append(&state.hits, Hit_Effect{pos = Position{x = 7, y = 8}, ttl = 5})
	state.score = 999
	state.frame = 4321
	state.shot_cd = 3
	state.player = Position{x = 0, y = 0}

	reset_game(&state)

	testing.expect_value(t, len(state.projectiles), 0)
	testing.expect_value(t, len(state.enemies), 0)
	testing.expect_value(t, len(state.clouds), 0)
	testing.expect_value(t, len(state.hits), 0)
	testing.expect_value(t, state.score, 0)
	testing.expect_value(t, state.frame, 0)
	testing.expect_value(t, state.shot_cd, 0)
	testing.expect_value(t, state.player.x, f32((SCREEN_WIDTH / 2) - RECT_WIDTH))
	testing.expect_value(t, state.player.y, f32((SCREEN_HEIGHT / 2) - RECT_HEIGHT))
}
