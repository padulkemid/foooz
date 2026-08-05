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
TEST_POS_OFF_TOP :: Position{x = 100, y = -ENEMY_HEIGHT - 1}
TEST_POS_OFF_LEFT :: Position{x = -ENEMY_WIDTH - 1, y = 100}
TEST_POS_OFF_RIGHT :: Position{x = SCREEN_WIDTH + 1, y = 100}
TEST_POS_HIT_OVERLAP :: Position{x = 110, y = 110}
TEST_DRIFT_VEL_X :: f32(-1.5)
TEST_DRIFT_VEL_Y :: f32(0.5)

// Builds an empty gameplay state with its own allocations, so no test depends on
// another. Every caller must `delete_test_state` when finished.
make_test_state :: proc() -> Game_State {
	return Game_State {
		projectiles = make([dynamic]Projectile),
		enemies = make([dynamic]Enemy),
		clouds = make([dynamic]Cloud),
		hits = make([dynamic]Hit_Effect),
	}
}

// Releases everything `make_test_state` allocated.
delete_test_state :: proc(state: ^Game_State) {
	delete(state.projectiles)
	delete(state.enemies)
	delete(state.clouds)
	delete(state.hits)
}

// Builds an enemy at `pos` with optional drift. Defaults leave it stationary.
test_enemy :: proc(pos: Position, vel_x: f32 = 0, vel_y: f32 = 0) -> Enemy {
	return Enemy{pos = pos, vel_x = vel_x, vel_y = vel_y}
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

// Locks: overlapping AABBs must report a hit.
@(test)
rect_overlaps_detects_overlap :: proc(t: ^testing.T) {
	testing.expect(
		t,
		rect_overlaps(0, 0, 10, 10, 5, 5, 10, 10),
		"rectangles sharing a quadrant must overlap",
	)
}

// Locks: distant AABBs must not report a hit.
@(test)
rect_overlaps_rejects_separate :: proc(t: ^testing.T) {
	testing.expect(
		t,
		!rect_overlaps(0, 0, 10, 10, 100, 100, 10, 10),
		"distant rectangles must not overlap",
	)
}

// Touching edges are not an overlap: the comparison is strict on purpose, so a
// projectile grazing an enemy's boundary does not score a hit.
@(test)
rect_overlaps_rejects_shared_edge :: proc(t: ^testing.T) {
	testing.expect(
		t,
		!rect_overlaps(0, 0, 10, 10, 10, 0, 10, 10),
		"rectangles sharing exactly one edge must not overlap",
	)
}

// Locks: one overlapping shot removes both entities, awards score, spawns a hit ring.
@(test)
projectile_hit_removes_both_and_scores :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, test_enemy(TEST_POS_ON_SCREEN))
	append(&state.projectiles, test_projectile(TEST_POS_HIT_OVERLAP))

	projectile_enemy_hits(&state)

	testing.expect_value(t, len(state.enemies), 0)
	testing.expect_value(t, len(state.projectiles), 0)
	testing.expect_value(t, state.score, ENEMY_SCORE)
	testing.expect_value(t, len(state.hits), 1)
}

// One projectile may only ever consume one enemy, even when several overlap it.
@(test)
projectile_hit_consumes_one_enemy :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, test_enemy(TEST_POS_ON_SCREEN))
	append(&state.enemies, test_enemy(Position{x = 105, y = 100}))
	append(&state.projectiles, test_projectile(TEST_POS_HIT_OVERLAP))

	projectile_enemy_hits(&state)

	testing.expect_value(t, len(state.enemies), 1)
	testing.expect_value(t, state.score, ENEMY_SCORE)
}

// Locks: a miss leaves enemies, projectiles, score, and hit effects unchanged.
@(test)
projectile_miss_changes_nothing :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, test_enemy(TEST_POS_ORIGIN))
	append(&state.projectiles, test_projectile(TEST_POS_FAR))

	projectile_enemy_hits(&state)

	testing.expect_value(t, len(state.enemies), 1)
	testing.expect_value(t, len(state.projectiles), 1)
	testing.expect_value(t, state.score, 0)
	testing.expect_value(t, len(state.hits), 0)
}
