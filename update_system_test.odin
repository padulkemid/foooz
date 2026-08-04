package main

import "core:testing"

@(test)
spawn_interval_shrinks_with_time :: proc(t: ^testing.T) {
	early := enemy_spawn_interval(0)
	later := enemy_spawn_interval(ENEMY_SPAWN_STEP_EVERY_FRAMES * 2)

	testing.expect_value(t, early, ENEMY_SPAWN_START_FRAMES)
	testing.expect(t, later < early, "spawn interval must shrink as frames grow")
}

// The floor is what stops difficulty growth from reaching an interval of zero,
// which would make `frame % interval` divide by zero in `spawn_enemy`.
@(test)
spawn_interval_never_below_floor :: proc(t: ^testing.T) {
	for frame in 0 ..= 100 {
		interval := enemy_spawn_interval(i32(frame) * ENEMY_SPAWN_STEP_EVERY_FRAMES)

		testing.expectf(
			t,
			interval >= ENEMY_SPAWN_MIN_FRAMES,
			"interval %d fell below the floor",
			interval,
		)
	}
}

@(test)
clamp_player_holds_every_edge :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = -100, y = -100}
	clamp_player(&state)
	testing.expect_value(t, state.player.x, 0)
	testing.expect_value(t, state.player.y, 0)

	state.player = Position{x = SCREEN_WIDTH + 100, y = SCREEN_HEIGHT + 100}
	clamp_player(&state)
	testing.expect_value(t, state.player.x, f32(SCREEN_WIDTH - RECT_WIDTH))
	testing.expect_value(t, state.player.y, f32(SCREEN_HEIGHT - RECT_HEIGHT))
}

@(test)
clamp_player_leaves_inside_alone :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = 200, y = 150}
	clamp_player(&state)

	testing.expect_value(t, state.player.x, 200)
	testing.expect_value(t, state.player.y, 150)
}

@(test)
projectiles_rise_and_expire :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.projectiles, Projectile{pos = Position{x = 10, y = 300}})
	append(&state.projectiles, Projectile{pos = Position{x = 20, y = -PROJECTILE_HEIGHT}})

	projectile_system(&state)

	testing.expect_value(t, len(state.projectiles), 1)
	testing.expect_value(t, state.projectiles[0].pos.y, f32(300 - PROJECTILE_SPEED))
}

@(test)
enemy_drift_moves_both_axes :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, Enemy{
		pos   = Position{x = 100, y = 100},
		vel_x = -1.5,
		vel_y = 0.5,
	})

	enemy_drift(&state)

	testing.expect_value(t, state.enemies[0].pos.x, 98.5)
	testing.expect_value(t, state.enemies[0].pos.y, 100.5)
}

// Sub-pixel speeds are the whole reason `Position` is `f32`, so the drawn
// magnitude must land inside the configured band and never be zero.
@(test)
random_drift_stays_inside_band :: proc(t: ^testing.T) {
	for _ in 0 ..< 200 {
		value := random_drift()
		magnitude := abs(value)

		testing.expectf(
			t,
			magnitude >= ENEMY_DRIFT_SPEED_MIN && magnitude <= ENEMY_DRIFT_SPEED_MAX,
			"drift %f fell outside the configured band",
			value,
		)
	}
}

@(test)
enemy_cleanup_reaps_all_four_edges :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, Enemy{pos = Position{x = 100, y = SCREEN_HEIGHT + 1}})
	append(&state.enemies, Enemy{pos = Position{x = 100, y = -ENEMY_HEIGHT - 1}})
	append(&state.enemies, Enemy{pos = Position{x = -ENEMY_WIDTH - 1, y = 100}})
	append(&state.enemies, Enemy{pos = Position{x = SCREEN_WIDTH + 1, y = 100}})
	append(&state.enemies, Enemy{pos = Position{x = 100, y = 100}})

	enemy_cleanup(&state)

	testing.expect_value(t, len(state.enemies), 1)
	testing.expect_value(t, state.enemies[0].pos.x, 100)
}

@(test)
cloud_cleanup_reaps_below_screen :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.clouds, Cloud{
		pos    = Position{x = 10, y = SCREEN_HEIGHT + 40},
		width  = 30,
		height = 20,
	})
	append(&state.clouds, Cloud{
		pos    = Position{x = 10, y = 100},
		width  = 30,
		height = 20,
	})

	cloud_cleanup(&state)

	testing.expect_value(t, len(state.clouds), 1)
}

@(test)
hit_cleanup_expires_effects :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.hits, Hit_Effect{pos = Position{x = 1, y = 1}, ttl = 1})
	append(&state.hits, Hit_Effect{pos = Position{x = 2, y = 2}, ttl = 5})

	hit_cleanup(&state)

	testing.expect_value(t, len(state.hits), 1)
	testing.expect_value(t, state.hits[0].ttl, 4)
}

@(test)
world_scroll_shifts_every_entity :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = 0, y = 0}
	append(&state.projectiles, Projectile{pos = Position{x = 0, y = 0}})
	append(&state.enemies, Enemy{pos = Position{x = 0, y = 0}})
	append(&state.clouds, Cloud{pos = Position{x = 0, y = 0}, width = 10, height = 10})
	append(&state.hits, Hit_Effect{pos = Position{x = 0, y = 0}, ttl = 3})

	apply_world_scroll(&state)

	testing.expect_value(t, state.player.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.projectiles[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.enemies[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.clouds[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.hits[0].pos.y, f32(WORLD_SCROLL_SPEED))
}
