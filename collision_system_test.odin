package main

import "core:testing"

// Odin testing primer (shared by all `*_test.odin` in this package):
//
// - `@(test)` marks a proc for the runner. Run with `odin test .` from the
//   package root — same idea as `./gradlew test` or `flutter test`, but the
//   attribute (not a naming convention) is what registers the case.
// - `testing.expect` = bool assertion with a message (JUnit assertTrue).
// - `testing.expect_value` = equality check (assertEquals).
// - `testing.expectf` = formatted failure message when you need printf-style
//   detail (like assert with string interpolation).
// - Fixtures below build their own `[dynamic]` arrays so cases stay isolated;
//   always `defer delete_test_state` (≈ try/finally cleanup).

// Shared fixtures for the suite. Named once so tests do not reinvent the same
// coordinates, and so retuning a fixture updates every case that depends on it.
TEST_POS_ORIGIN :: Position{x = 0, y = 0}
TEST_POS_ON_SCREEN :: Position{x = 100, y = 100}
TEST_POS_INSIDE :: Position{x = 200, y = 150}
TEST_POS_FAR :: Position{x = 500, y = 400}
TEST_POS_OFF_TOP_LEFT :: Position{x = -100, y = -100}
TEST_POS_OFF_BOTTOM_RIGHT :: Position {
	x = SCREEN_WIDTH + 100,
	y = SCREEN_HEIGHT + 100,
}
TEST_POS_OFF_BOTTOM :: Position{x = 100, y = SCREEN_HEIGHT + 1}
TEST_POS_OFF_TOP :: Position{x = 100, y = -BLOCK_GREEN_HEIGHT - BLOCK_SPAWN_MARGIN - 1}
TEST_POS_OFF_LEFT :: Position{x = -BLOCK_GREEN_WIDTH - 1, y = 100}
TEST_POS_OFF_RIGHT :: Position{x = SCREEN_WIDTH + 1, y = 100}
TEST_POS_HIT_OVERLAP :: Position{x = 110, y = 110}
// Inside the centre spawn gate, so gate clamping leaves it alone.
TEST_POS_IN_GATE :: Position{x = SCREEN_WIDTH / 2, y = 100}
TEST_DRIFT_VEL_X :: f32(-1.5)
TEST_DRIFT_VEL_Y :: f32(0.5)

// Builds an empty gameplay state with its own allocations, so no test depends on
// another. Every caller must `delete_test_state` when finished.
make_test_state :: proc() -> Game_State {
	return Game_State {
		projectiles = make([dynamic]Projectile),
		orbit_orbs = make([dynamic]Orbit_Orb),
		blocks = make([dynamic]Block),
		clouds = make([dynamic]Cloud),
		hits = make([dynamic]Hit_Effect),
		pickups = make([dynamic]Pickup),
		violet_threshold = BLOCK_VIOLET_GREEN_KILLS_MAX,
		beige_threshold = BLOCK_BEIGE_GREEN_KILLS_MAX,
		drift_min = BLOCK_DRIFT_SPEED_MIN,
		drift_max = BLOCK_DRIFT_SPEED_MAX,
	}
}

// Releases everything `make_test_state` allocated.
delete_test_state :: proc(state: ^Game_State) {
	delete(state.projectiles)
	delete(state.orbit_orbs)
	delete(state.blocks)
	delete(state.clouds)
	delete(state.hits)
	delete(state.pickups)
}

// Builds a projectile at `pos`.
test_projectile :: proc(pos: Position) -> Projectile {
	return Projectile{pos = pos}
}

// Builds a visual-only cloud at `pos` with a fixed small size.
test_cloud :: proc(pos: Position) -> Cloud {
	return Cloud{pos = pos, width = 30, height = 20}
}

// Builds a hit effect at `pos` with the given remaining lifetime.
test_hit :: proc(pos: Position, ttl: i32) -> Hit_Effect {
	return Hit_Effect{pos = pos, ttl = ttl}
}

// Builds a pickup centred at `pos`.
test_pickup :: proc(pos: Position) -> Pickup {
	return Pickup{kind = .Double_Shot, pos = pos}
}

// Locks: overlapping AABBs must report a hit.
@(test)
rect_overlaps_detects_overlap :: proc(t: ^testing.T) {
	a := Rect{pos = Position{x = 0, y = 0}, width = 10, height = 10}
	b := Rect{pos = Position{x = 5, y = 5}, width = 10, height = 10}

	testing.expect(
		t,
		rect_overlaps(a, b),
		"rectangles sharing a quadrant must overlap",
	)
}

// Locks: distant AABBs must not report a hit.
@(test)
rect_overlaps_rejects_separate :: proc(t: ^testing.T) {
	a := Rect{pos = Position{x = 0, y = 0}, width = 10, height = 10}
	b := Rect{pos = Position{x = 100, y = 100}, width = 10, height = 10}

	testing.expect(
		t,
		!rect_overlaps(a, b),
		"distant rectangles must not overlap",
	)
}

// Touching edges are not an overlap: the comparison is strict on purpose, so a
// projectile grazing a Block's boundary does not score a hit.
@(test)
rect_overlaps_rejects_shared_edge :: proc(t: ^testing.T) {
	a := Rect{pos = Position{x = 0, y = 0}, width = 10, height = 10}
	b := Rect{pos = Position{x = 10, y = 0}, width = 10, height = 10}

	testing.expect(
		t,
		!rect_overlaps(a, b),
		"rectangles sharing exactly one edge must not overlap",
	)
}

// Locks: one overlapping shot removes both entities, awards Green score, spawns a hit ring.
@(test)
projectile_hit_removes_both_and_scores :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{pos = TEST_POS_ON_SCREEN})
	append(&state.projectiles, test_projectile(TEST_POS_HIT_OVERLAP))

	projectile_block_hits(&state)

	testing.expect_value(t, len(state.blocks), 0)
	testing.expect_value(t, len(state.projectiles), 0)
	testing.expect_value(t, state.score, BLOCK_GREEN_SCORE)
	testing.expect_value(t, len(state.hits), 1)
	testing.expect_value(t, state.green_kills, 1)
}

// One projectile may only ever consume one Block, even when several overlap it.
@(test)
projectile_hit_consumes_one_block :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{pos = TEST_POS_ON_SCREEN})
	append(&state.blocks, Block{pos = Position{x = 105, y = 100}})
	append(&state.projectiles, test_projectile(TEST_POS_HIT_OVERLAP))

	projectile_block_hits(&state)

	testing.expect_value(t, len(state.blocks), 1)
	testing.expect_value(t, state.score, BLOCK_GREEN_SCORE)
}

// Locks: a miss leaves Blocks, projectiles, score, and hit effects unchanged.
@(test)
projectile_miss_changes_nothing :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{pos = TEST_POS_ORIGIN})
	append(&state.projectiles, test_projectile(TEST_POS_FAR))

	projectile_block_hits(&state)

	testing.expect_value(t, len(state.blocks), 1)
	testing.expect_value(t, len(state.projectiles), 1)
	testing.expect_value(t, state.score, 0)
	testing.expect_value(t, len(state.hits), 0)
}

// Locks: Violet kill awards +20 and drops a pickup at its centre.
@(test)
violet_hit_scores_and_drops_pickup :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.blocks, Block{kind = .Violet, pos = TEST_POS_ON_SCREEN})
	append(&state.projectiles, test_projectile(TEST_POS_HIT_OVERLAP))

	projectile_block_hits(&state)

	testing.expect_value(t, state.score, BLOCK_VIOLET_SCORE)
	testing.expect_value(t, len(state.pickups), 1)
	testing.expect_value(t, state.pickups[0].kind, Power_Up.Double_Shot)
	testing.expect_value(t, state.pickups[0].pos.x, TEST_POS_ON_SCREEN.x + BLOCK_VIOLET_WIDTH / 2)
	testing.expect_value(t, state.pickups[0].pos.y, TEST_POS_ON_SCREEN.y + BLOCK_VIOLET_HEIGHT / 2)
	testing.expect_value(t, state.green_kills, 0)
}

// Locks: first Violet pickup grants Double Shot with a full 4s timer; a second
// collect refreshes the timer instead of no-oping.
@(test)
pickup_grants_double_shot_once :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_ON_SCREEN
	append(&state.pickups, test_pickup(Position{x = 125, y = 125}))

	player_pickup_hits(&state)

	testing.expect(t, .Double_Shot in state.power_ups, "first pickup must grant Double Shot")
	testing.expect_value(t, len(state.pickups), 0)
	testing.expect_value(t, state.double_shot_ttl, POWER_DOUBLE_SHOT_DURATION_FRAMES)

	state.double_shot_ttl = 10
	append(&state.pickups, test_pickup(Position{x = 125, y = 125}))
	player_pickup_hits(&state)

	testing.expect(t, .Double_Shot in state.power_ups, "power must remain after second pickup")
	testing.expect_value(t, state.double_shot_ttl, POWER_DOUBLE_SHOT_DURATION_FRAMES)
	testing.expect_value(t, len(state.pickups), 0)
}

// Locks: Beige pickup grants Orbit Pulse and refreshes its 2s timer.
@(test)
pickup_grants_orbit_pulse :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = TEST_POS_ON_SCREEN
	append(&state.pickups, Pickup{kind = .Orbit_Pulse, pos = Position{x = 125, y = 125}})

	player_pickup_hits(&state)

	testing.expect(t, .Orbit_Pulse in state.power_ups, "Beige pickup must grant Orbit Pulse")
	testing.expect_value(t, state.orbit_pulse_ttl, POWER_ORBIT_PULSE_DURATION_FRAMES)
	testing.expect(t, .Double_Shot not_in state.power_ups, "Orbit Pulse must not grant Double Shot")
}

// Locks: timed powers fall off the bit-set when their TTL reaches zero.
@(test)
tick_power_timers_expire_powers :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	grant_power(&state, .Double_Shot)
	grant_power(&state, .Orbit_Pulse)
	state.double_shot_ttl = 1
	state.orbit_pulse_ttl = 2

	tick_power_timers(&state)
	testing.expect(t, .Double_Shot not_in state.power_ups, "Double Shot must expire at ttl 0")
	testing.expect(t, .Orbit_Pulse in state.power_ups, "Orbit Pulse must still be active")
	testing.expect_value(t, state.orbit_pulse_ttl, 1)

	tick_power_timers(&state)
	testing.expect(t, .Orbit_Pulse not_in state.power_ups, "Orbit Pulse must expire at ttl 0")
}

// Locks: Violet spawn needs its absolute kill target and no living Violet; Beige
// wins when both targets are met and neither power Block is alive.
@(test)
block_spawn_kind_respects_green_kill_cadence :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Green)

	state.green_kills = state.violet_threshold
	state.beige_threshold = state.violet_threshold + 10
	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Violet)

	append(&state.blocks, Block{kind = .Violet, pos = TEST_POS_ON_SCREEN})
	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Green)

	clear(&state.blocks)
	state.beige_threshold = state.violet_threshold
	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Beige)

	append(&state.blocks, Block{kind = .Beige, pos = TEST_POS_ON_SCREEN})
	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Violet)
}

// Locks: scheduling a Violet advances only its absolute target; green_kills and
// the Beige target stay put so Beige can still catch up on the shared total.
@(test)
schedule_violet_keeps_green_kills_and_beige_target :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.green_kills = 40
	state.beige_threshold = 55
	schedule_violet(&state)

	testing.expect_value(t, state.green_kills, 40)
	testing.expect_value(t, state.beige_threshold, 55)
	testing.expectf(
		t,
		state.violet_threshold >= 40 + BLOCK_VIOLET_GREEN_KILLS_MIN &&
		state.violet_threshold <= 40 + BLOCK_VIOLET_GREEN_KILLS_MAX,
		"violet target %d not green_kills + band",
		state.violet_threshold,
	)
}

// Locks: spawning a Violet does not wipe green_kills, so a pending Beige target
// can still be reached on the same rising counter.
@(test)
spawn_violet_does_not_wipe_beige_progress :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.player = Position{x = 0, y = SCREEN_HEIGHT - RECT_HEIGHT}
	state.green_kills = 20
	state.violet_threshold = 20
	state.beige_threshold = 30
	state.frame = BLOCK_SPAWN_START_FRAMES

	spawn_block(&state)

	testing.expect_value(t, len(state.blocks), 1)
	testing.expect_value(t, state.blocks[0].kind, Block_Kind.Violet)
	testing.expect_value(t, state.green_kills, 20)
	testing.expect_value(t, state.beige_threshold, 30)
	testing.expect(t, state.violet_threshold > 20, "violet must reschedule past current kills")
}

// Locks: the rolled Violet cadence always lands inside its kill band.
@(test)
roll_violet_threshold_stays_inside_band :: proc(t: ^testing.T) {
	for _ in 0 ..< 100 {
		value := roll_violet_threshold()

		testing.expectf(
			t,
			value >= BLOCK_VIOLET_GREEN_KILLS_MIN &&
			value <= BLOCK_VIOLET_GREEN_KILLS_MAX,
			"threshold %d fell outside the configured band",
			value,
		)
	}
}

// Locks: the rolled Beige cadence always lands inside its kill band.
@(test)
roll_beige_threshold_stays_inside_band :: proc(t: ^testing.T) {
	for _ in 0 ..< 100 {
		value := roll_beige_threshold()

		testing.expectf(
			t,
			value >= BLOCK_BEIGE_GREEN_KILLS_MIN &&
			value <= BLOCK_BEIGE_GREEN_KILLS_MAX,
			"threshold %d fell outside the configured band",
			value,
		)
	}
}

// Locks: an unkilled Violet leaving the screen keeps green-kill progress, so the
// next spawn tick can offer another Violet (the "violet never came back" bug).
@(test)
block_cleanup_keeps_green_kills_on_violet_exit :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	state.green_kills = state.violet_threshold
	state.beige_threshold = state.violet_threshold + 10
	append(&state.blocks, Block{kind = .Violet, pos = TEST_POS_OFF_BOTTOM})

	block_cleanup(&state)

	testing.expect_value(t, len(state.blocks), 0)
	testing.expect_value(t, state.green_kills, state.violet_threshold)
	testing.expect_value(t, block_spawn_kind(&state), Block_Kind.Violet)
}

// Locks: signed drift bonus keeps sign and adds the configured magnitude.
@(test)
boost_drift_axis_adds_bonus :: proc(t: ^testing.T) {
	testing.expect_value(t, boost_drift_axis(1.0, BLOCK_VIOLET_DRIFT_BONUS), 1.0 + BLOCK_VIOLET_DRIFT_BONUS)
	testing.expect_value(t, boost_drift_axis(-1.0, BLOCK_VIOLET_DRIFT_BONUS), -1.0 - BLOCK_VIOLET_DRIFT_BONUS)
	testing.expect_value(t, boost_drift_axis(1.0, BLOCK_BEIGE_DRIFT_BONUS), 1.0 + BLOCK_BEIGE_DRIFT_BONUS)
}

// Locks: Beige kill awards +30 and drops a pickup at its centre.
@(test)
beige_hit_scores_and_drops_pickup :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.projectiles, test_projectile(TEST_POS_ON_SCREEN))
	append(&state.blocks, Block{kind = .Beige, pos = TEST_POS_ON_SCREEN})

	projectile_block_hits(&state)

	testing.expect_value(t, len(state.projectiles), 0)
	testing.expect_value(t, len(state.blocks), 0)
	testing.expect_value(t, state.score, BLOCK_BEIGE_SCORE)
	testing.expect_value(t, state.green_kills, 0)
	testing.expect_value(t, len(state.pickups), 1)
	testing.expect_value(t, state.pickups[0].kind, Power_Up.Orbit_Pulse)
}

// Locks: an orbit orb destroys one Block on contact and is consumed (no pierce).
@(test)
orbit_orb_hit_destroys_one_block :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.orbit_orbs, Orbit_Orb{pos = TEST_POS_ON_SCREEN})
	append(&state.blocks, Block{kind = .Green, pos = TEST_POS_ON_SCREEN})
	append(&state.blocks, Block{kind = .Green, pos = Position{x = 300, y = 300}})

	orbit_orb_block_hits(&state)

	testing.expect_value(t, len(state.orbit_orbs), 0)
	testing.expect_value(t, len(state.blocks), 1)
	testing.expect_value(t, state.score, BLOCK_GREEN_SCORE)
	testing.expect_value(t, state.green_kills, 1)
}
