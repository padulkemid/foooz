package main

import "core:testing"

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

@(test)
rect_overlaps_detects_overlap :: proc(t: ^testing.T) {
	testing.expect(
		t,
		rect_overlaps(0, 0, 10, 10, 5, 5, 10, 10),
		"rectangles sharing a quadrant must overlap",
	)
}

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

@(test)
projectile_hit_removes_both_and_scores :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, Enemy{pos = Position{x = 100, y = 100}})
	append(&state.projectiles, Projectile{pos = Position{x = 110, y = 110}})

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

	append(&state.enemies, Enemy{pos = Position{x = 100, y = 100}})
	append(&state.enemies, Enemy{pos = Position{x = 105, y = 100}})
	append(&state.projectiles, Projectile{pos = Position{x = 110, y = 110}})

	projectile_enemy_hits(&state)

	testing.expect_value(t, len(state.enemies), 1)
	testing.expect_value(t, state.score, ENEMY_SCORE)
}

@(test)
projectile_miss_changes_nothing :: proc(t: ^testing.T) {
	state := make_test_state()
	defer delete_test_state(&state)

	append(&state.enemies, Enemy{pos = Position{x = 0, y = 0}})
	append(&state.projectiles, Projectile{pos = Position{x = 500, y = 400}})

	projectile_enemy_hits(&state)

	testing.expect_value(t, len(state.enemies), 1)
	testing.expect_value(t, len(state.projectiles), 1)
	testing.expect_value(t, state.score, 0)
	testing.expect_value(t, len(state.hits), 0)
}
