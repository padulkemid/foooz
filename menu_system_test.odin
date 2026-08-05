package main

import "core:testing"

// Test runner / expect helpers / fixture ownership: see the primer at the top
// of `collision_system_test.odin`.

// Locks: menu selection wraps forward Start → Quit → Start.
@(test)
next_option_wraps_forward :: proc(t: ^testing.T) {
	testing.expect_value(t, next_option(Menu_Option.Start, 1), Menu_Option.Quit)
	testing.expect_value(t, next_option(Menu_Option.Quit, 1), Menu_Option.Start)
}

// Negative deltas are the reason `next_option` folds with `+ count` before the
// final modulo: Odin's `%` keeps the sign of the left operand.
@(test)
next_option_wraps_backward :: proc(t: ^testing.T) {
	testing.expect_value(t, next_option(Menu_Option.Quit, -1), Menu_Option.Start)
	testing.expect_value(t, next_option(Menu_Option.Start, -1), Menu_Option.Quit)
}

// Locks: any delta in a small band still lands inside the enum range.
@(test)
next_option_stays_in_range :: proc(t: ^testing.T) {
	count := len(Menu_Option)

	for delta in -4 ..= 4 {
		result := int(next_option(Menu_Option.Start, delta))

		testing.expectf(
			t,
			result >= 0 && result < count,
			"delta %d escaped the enum range with %d",
			delta,
			result,
		)
	}
}

// Locks: the same wrap helper works for Pause_Option, not only Menu_Option.
@(test)
next_option_works_for_pause_enum :: proc(t: ^testing.T) {
	testing.expect_value(t, next_option(Pause_Option.Continue, 1), Pause_Option.Quit)
	testing.expect_value(t, next_option(Pause_Option.Quit, 1), Pause_Option.Continue)
}

// Locks: reset clears gameplay + counters but keeps the shared sky clouds.
@(test)
reset_game_clears_gameplay_keeps_clouds :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.projectiles, test_projectile(Position{x = 1, y = 2}))
	append(&state.enemies, test_enemy(Position{x = 3, y = 4}))
	append(&state.clouds, test_cloud(Position{x = 5, y = 6}))
	append(&state.hits, test_hit(Position{x = 7, y = 8}, 5))
	state.score = 999
	state.frame = 4321
	state.shot_cd = 3
	state.player = TEST_POS_ORIGIN

	reset_game(&state)

	testing.expect_value(t, len(state.projectiles), 0)
	testing.expect_value(t, len(state.enemies), 0)
	testing.expect_value(t, len(state.clouds), 1)
	testing.expect_value(t, state.clouds[0].pos.x, f32(5))
	testing.expect_value(t, state.clouds[0].pos.y, f32(6))
	testing.expect_value(t, len(state.hits), 0)
	testing.expect_value(t, state.score, 0)
	testing.expect_value(t, state.frame, 0)
	testing.expect_value(t, state.shot_cd, 0)
	testing.expect_value(t, state.player.x, f32((SCREEN_WIDTH / 2) - RECT_WIDTH))
	testing.expect_value(t, state.player.y, f32((SCREEN_HEIGHT / 2) - RECT_HEIGHT))
}
