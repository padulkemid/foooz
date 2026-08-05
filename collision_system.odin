package main

// Returns true when two axis-aligned rectangles overlap (AABB test).
// Equivalent to "do these two Rects intersect?" — no rotation, no physics
// engine, just the classic four-edge check used in most 2D arcade games.
rect_overlaps :: proc(
	ax, ay, aw, ah: f32,
	bx, by, bw, bh: f32,
) -> bool {
	return ax < bx + bw &&
		ax + aw > bx &&
		ay < by + bh &&
		ay + ah > by
}

// Detects projectile/enemy overlaps, removes both, spawns a hit ring, and
// awards score. Nested `#reverse` loops keep removals index-safe. `break`
// after a hit so one projectile cannot kill multiple enemies in the same frame.
projectile_enemy_hits :: proc(state: ^Game_State) {
	#reverse for proj, pi in state.projectiles {
		#reverse for enemy, ei in state.enemies {
			hit := rect_overlaps(
				proj.pos.x,
				proj.pos.y,
				PROJECTILE_WIDTH,
				PROJECTILE_HEIGHT,
				enemy.pos.x,
				enemy.pos.y,
				ENEMY_WIDTH,
				ENEMY_HEIGHT,
			)
			if hit {
				append(&state.hits, Hit_Effect{
					pos = Position{
						x = enemy.pos.x + (ENEMY_WIDTH / 2),
						y = enemy.pos.y + (ENEMY_HEIGHT / 2),
					},
					ttl = HIT_EFFECT_TTL,
				})
				ordered_remove(&state.enemies, ei)
				ordered_remove(&state.projectiles, pi)
				state.score += ENEMY_SCORE
				break
			}
		}
	}
}

// Collision step in the Playing pipeline. Today only projectile↔enemy; keep
// this as the single entry so future hit types do not scatter across systems.
resolve_collisions :: proc(state: ^Game_State) {
	projectile_enemy_hits(state)
}
