package main

import "core:testing"

// Test runner / expect helpers / fixture ownership: see the primer at the top
// of `collision_system_test.odin`.

// Locks: spawn interval starts at the configured start value and shrinks later.
@(test)
spawn_interval_shrinks_with_time :: proc(t: ^testing.T) {
	early := block_spawn_interval(0)
	later := block_spawn_interval(BLOCK_SPAWN_STEP_EVERY_FRAMES * 2)

	testing.expect_value(t, early, BLOCK_SPAWN_START_FRAMES)
	testing.expect(t, later < early, "spawn interval must shrink as frames grow")
}

// The floor is what stops difficulty growth from reaching an interval of zero,
// which would make `frame % interval` divide by zero in `spawn_block`.
@(test)
spawn_interval_never_below_floor :: proc(t: ^testing.T) {
	for frame in 0 ..= 100 {
		interval := block_spawn_interval(i32(frame) * BLOCK_SPAWN_STEP_EVERY_FRAMES)

		testing.expectf(
			t,
			interval >= BLOCK_SPAWN_MIN_FRAMES,
			"interval %d fell below the floor",
			interval,
		)
	}
}

// Locks: player pushed past every screen edge snaps back onto that edge.
@(test)
clamp_player_holds_every_edge :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_OFF_TOP_LEFT
	clamp_player(&state)
	testing.expect_value(t, state.player.x, 0)
	testing.expect_value(t, state.player.y, 0)

	state.player = TEST_POS_OFF_BOTTOM_RIGHT
	clamp_player(&state)
	testing.expect_value(t, state.player.x, f32(SCREEN_WIDTH - RECT_WIDTH))
	testing.expect_value(t, state.player.y, f32(SCREEN_HEIGHT - RECT_HEIGHT))
}

// Locks: an already in-bounds player is left untouched.
@(test)
clamp_player_leaves_inside_alone :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_INSIDE
	clamp_player(&state)

	testing.expect_value(t, state.player.x, TEST_POS_INSIDE.x)
	testing.expect_value(t, state.player.y, TEST_POS_INSIDE.y)
}

// Locks: projectiles move up by speed and ones past the top edge are removed.
@(test)
projectiles_rise_and_expire :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	alive_y: f32 = 300
	append(&state.projectiles, test_projectile(Position{x = 10, y = alive_y}))
	append(&state.projectiles, test_projectile(Position{x = 20, y = -PROJECTILE_HEIGHT}))

	projectile_system(&state)

	testing.expect_value(t, len(state.projectiles), 1)
	testing.expect_value(t, state.projectiles[0].pos.y, alive_y - PROJECTILE_SPEED)
}

// Locks: one drift tick adds vel_x / vel_y independently on both axes once the
// Block is on screen.
@(test)
block_drift_moves_both_axes :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{pos = TEST_POS_IN_GATE, vel_x = TEST_DRIFT_VEL_X, vel_y = TEST_DRIFT_VEL_Y})

	block_drift(&state)

	testing.expect_value(t, state.blocks[0].pos.x, TEST_POS_IN_GATE.x + TEST_DRIFT_VEL_X)
	testing.expect_value(t, state.blocks[0].pos.y, TEST_POS_IN_GATE.y + TEST_DRIFT_VEL_Y)
}

// Locks: a Block reaching either gate edge turns around instead of stopping — the
// position snaps to the edge and the sideways speed keeps its magnitude.
@(test)
block_drift_bounces_off_gate :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	right_limit := f32(BLOCK_GATE_RIGHT) - BLOCK_GREEN_WIDTH

	append(&state.blocks, Block{pos = Position{x = BLOCK_GATE_LEFT, y = 100}, vel_x = -2})
	append(&state.blocks, Block{pos = Position{x = right_limit, y = 100}, vel_x = 2})

	block_drift(&state)

	testing.expect_value(t, state.blocks[0].pos.x, f32(BLOCK_GATE_LEFT))
	testing.expect_value(t, state.blocks[0].vel_x, 2)

	testing.expect_value(t, state.blocks[1].pos.x, right_limit)
	testing.expect_value(t, state.blocks[1].vel_x, -2)
}

// Locks: vertical drift is always downward, so world scroll plus drift can never
// cancel out into a hovering or crawling Block.
@(test)
spawn_velocity_always_descends :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.drift_min = BLOCK_DRIFT_RAMP_MIN_CAP
	state.drift_max = BLOCK_DRIFT_RAMP_MAX_CAP

	for _ in 0 ..< 200 {
		_, vel_y := block_spawn_velocity(&state, .Violet)

		testing.expectf(
			t,
			vel_y >= state.drift_min,
			"vertical drift %f was not downward inside the band",
			vel_y,
		)
	}
}

// Locks: spawns start clear of the top edge by the margin, so `block_cleanup`
// cannot reap them on their first frame.
@(test)
spawn_block_starts_above_top_edge :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = 0, y = SCREEN_HEIGHT - RECT_HEIGHT}
	state.frame = BLOCK_SPAWN_START_FRAMES
	spawn_block(&state)

	testing.expect_value(t, len(state.blocks), 1)

	block := state.blocks[0]
	testing.expect_value(t, block.pos.y, -block_height(block.kind) - BLOCK_SPAWN_MARGIN)

	block_cleanup(&state)
	testing.expect_value(t, len(state.blocks), 1)
}

// Locks: spawns always enter through the centre gate, never the far edges.
@(test)
spawn_block_stays_inside_gate :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = 0, y = SCREEN_HEIGHT - RECT_HEIGHT}

	for _ in 0 ..< 20 {
		clear(&state.blocks)
		state.frame = BLOCK_SPAWN_START_FRAMES
		spawn_block(&state)

		testing.expect_value(t, len(state.blocks), 1)

		block := state.blocks[0]
		right_limit := f32(BLOCK_GATE_RIGHT) - block_width(block.kind)

		testing.expectf(
			t,
			block.pos.x >= BLOCK_GATE_LEFT && block.pos.x <= right_limit,
			"spawn x %f fell outside the gate",
			block.pos.x,
		)
	}
}

// Locks: a Block still above the top edge already slides sideways (and stays
// inside the gate), so entry does not look paused.
@(test)
block_drift_moves_horizontal_above_screen :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	start := Position{x = f32(BLOCK_GATE_LEFT + 40), y = -BLOCK_GREEN_HEIGHT}
	append(&state.blocks, Block{pos = start, vel_x = TEST_DRIFT_VEL_X, vel_y = TEST_DRIFT_VEL_Y})

	block_drift(&state)

	testing.expect_value(t, state.blocks[0].pos.x, start.x + TEST_DRIFT_VEL_X)
	testing.expect_value(t, state.blocks[0].pos.y, start.y + TEST_DRIFT_VEL_Y)
}

// Sub-pixel speeds are the whole reason `Position` is `f32`, so the drawn
// magnitude must land inside the configured band and never be zero.
@(test)
random_drift_stays_inside_band :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	for _ in 0 ..< 200 {
		value := random_drift(&state)
		magnitude := abs(value)

		testing.expectf(
			t,
			magnitude >= state.drift_min && magnitude <= state.drift_max,
			"drift %f fell outside the configured band",
			value,
		)
	}
}

// Five Blocks on purpose: one past each screen edge, plus one still on screen.
// After cleanup only the on-screen survivor must remain — that is how we know
// every edge path fired and nothing over-deleted.
@(test)
block_cleanup_reaps_all_four_edges :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{pos = TEST_POS_OFF_BOTTOM})
	append(&state.blocks, Block{pos = TEST_POS_OFF_TOP})
	append(&state.blocks, Block{pos = TEST_POS_OFF_LEFT})
	append(&state.blocks, Block{pos = TEST_POS_OFF_RIGHT})
	append(&state.blocks, Block{pos = TEST_POS_ON_SCREEN})

	block_cleanup(&state)

	testing.expect_value(t, len(state.blocks), 1)
	testing.expect_value(t, state.blocks[0].pos.x, TEST_POS_ON_SCREEN.x)
	testing.expect_value(t, state.blocks[0].pos.y, TEST_POS_ON_SCREEN.y)
}

// Locks: clouds past the bottom are removed; still-visible clouds stay.
@(test)
cloud_cleanup_reaps_below_screen :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.clouds, test_cloud(Position{x = 10, y = SCREEN_HEIGHT + 40}))
	append(&state.clouds, test_cloud(Position{x = 10, y = 100}))

	cloud_cleanup(&state)

	testing.expect_value(t, len(state.clouds), 1)
}

// Locks: ttl hits zero → effect removed; survivors decrement by one.
@(test)
hit_cleanup_expires_effects :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.hits, test_hit(Position{x = 1, y = 1}, 1))
	append(&state.hits, test_hit(Position{x = 2, y = 2}, 5))

	hit_cleanup(&state)

	testing.expect_value(t, len(state.hits), 1)
	testing.expect_value(t, state.hits[0].ttl, 4)
}

// Locks: world scroll shifts player, projectiles, orbit orbs, Blocks, hits, and pickups down.
@(test)
world_scroll_shifts_gameplay_entities :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_ORIGIN
	append(&state.projectiles, test_projectile(TEST_POS_ORIGIN))
	append(&state.orbit_orbs, Orbit_Orb{pos = TEST_POS_ORIGIN})
	append(&state.blocks, Block{pos = TEST_POS_ORIGIN})
	append(&state.hits, test_hit(TEST_POS_ORIGIN, 3))
	append(&state.pickups, test_pickup(TEST_POS_ORIGIN))

	apply_world_scroll(&state)

	testing.expect_value(t, state.player.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.projectiles[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.orbit_orbs[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.blocks[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.hits[0].pos.y, f32(WORLD_SCROLL_SPEED))
	testing.expect_value(t, state.pickups[0].pos.y, f32(WORLD_SCROLL_SPEED))
}

// Locks: update_clouds scrolls survivors and reaps clouds already below screen.
@(test)
update_clouds_scrolls_and_reaps :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.clouds, test_cloud(TEST_POS_ORIGIN))
	append(&state.clouds, test_cloud(Position{x = 10, y = SCREEN_HEIGHT + 40}))
	state.frame = 1

	update_clouds(&state)

	testing.expect_value(t, len(state.clouds), 1)
	testing.expect_value(t, state.clouds[0].pos.y, f32(WORLD_SCROLL_SPEED))
}

// Locks: every ramp step raises the band; caps clamp min/max.
// Compared with a tolerance because adding 0.1 in binary floating point lands a
// hair off the decimal literal (0.70000005, not 0.7).
@(test)
drift_band_ramps_and_caps :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.frame = BLOCK_DRIFT_RAMP_EVERY_FRAMES
	advance_drift_band(&state)

	testing.expect(
		t,
		abs(state.drift_min - (BLOCK_DRIFT_SPEED_MIN + BLOCK_DRIFT_RAMP_STEP)) < 0.0001,
		"one ramp step must raise the band minimum",
	)
	testing.expect(
		t,
		abs(state.drift_max - (BLOCK_DRIFT_SPEED_MAX + BLOCK_DRIFT_RAMP_STEP)) < 0.0001,
		"one ramp step must raise the band maximum",
	)

	state.drift_min = BLOCK_DRIFT_RAMP_MIN_CAP
	state.drift_max = BLOCK_DRIFT_RAMP_MAX_CAP
	state.frame = BLOCK_DRIFT_RAMP_EVERY_FRAMES * 2
	advance_drift_band(&state)

	testing.expect_value(t, state.drift_min, BLOCK_DRIFT_RAMP_MIN_CAP)
	testing.expect_value(t, state.drift_max, BLOCK_DRIFT_RAMP_MAX_CAP)
}

// Locks: pickups past the bottom are removed.
@(test)
pickup_cleanup_reaps_below_screen :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.pickups, test_pickup(Position{x = 10, y = SCREEN_HEIGHT + PICKUP_RADIUS + 1}))
	append(&state.pickups, test_pickup(Position{x = 10, y = 100}))

	pickup_cleanup(&state)

	testing.expect_value(t, len(state.pickups), 1)
}

// Locks: Orbit Pulse alternates cardinal then corner, four orbs each time.
@(test)
spawn_orbit_pulse_alternates_cardinal_corner :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_INSIDE
	state.orbit_next_corner = false

	spawn_orbit_pulse(&state)
	testing.expect_value(t, len(state.orbit_orbs), 4)
	testing.expect_value(t, state.orbit_orbs[0].vel_x, f32(0))
	testing.expect_value(t, state.orbit_orbs[0].vel_y, f32(-ORBIT_ORB_SPEED))
	testing.expect_value(t, state.orbit_next_corner, true)

	clear(&state.orbit_orbs)
	spawn_orbit_pulse(&state)
	testing.expect_value(t, len(state.orbit_orbs), 4)
	testing.expect(
		t,
		abs(state.orbit_orbs[0].vel_x) > 0 && abs(state.orbit_orbs[0].vel_y) > 0,
		"corner pulse must move on both axes",
	)
	testing.expect_value(t, state.orbit_next_corner, false)
}

// Locks: orbit_pulse_fire only pulses while the power is active.
@(test)
orbit_pulse_fire_requires_power :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	orbit_pulse_fire(&state)
	testing.expect_value(t, len(state.orbit_orbs), 0)

	grant_power(&state, .Orbit_Pulse)
	orbit_pulse_fire(&state)
	testing.expect_value(t, len(state.orbit_orbs), 4)
	testing.expect_value(t, state.orbit_fire_cd, ORBIT_PULSE_EVERY_FRAMES)
}
