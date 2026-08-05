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

// True when a circle centred at (cx,cy) with radius r overlaps an AABB.
circle_rect_overlaps :: proc(cx, cy, r, rx, ry, rw, rh: f32) -> bool {
	closest_x := cx
	if closest_x < rx {
		closest_x = rx
	}
	if closest_x > rx + rw {
		closest_x = rx + rw
	}
	closest_y := cy
	if closest_y < ry {
		closest_y = ry
	}
	if closest_y > ry + rh {
		closest_y = ry + rh
	}
	dx := cx - closest_x
	dy := cy - closest_y
	return dx * dx + dy * dy <= r * r
}

// Spawns a Pickup at the centre of a destroyed Violet Block.
spawn_pickup_at_block :: proc(state: ^Game_State, block: Block) {
	append(&state.pickups, Pickup{
		pos = Position{
			x = block.pos.x + (block_width(block.kind) / 2),
			y = block.pos.y + (block_height(block.kind) / 2),
		},
	})
}

// Applies kill side-effects for one destroyed Block: score, green-kill count,
// Violet pickup drop, hit ring.
on_block_destroyed :: proc(state: ^Game_State, block: Block) {
	state.score += block_score(block.kind)
	append(&state.hits, Hit_Effect{
		pos = Position{
			x = block.pos.x + (block_width(block.kind) / 2),
			y = block.pos.y + (block_height(block.kind) / 2),
		},
		ttl = HIT_EFFECT_TTL,
	})

	switch block.kind {
	case .Green:
		state.green_kills += 1
	case .Violet:
		spawn_pickup_at_block(state, block)
	}
}

// Detects projectile/Block overlaps, removes both, and runs destroy side-effects.
// Nested `#reverse` keeps removals index-safe. `break` so one shot kills one Block.
projectile_block_hits :: proc(state: ^Game_State) {
	#reverse for proj, pi in state.projectiles {
		#reverse for block, bi in state.blocks {
			w := block_width(block.kind)
			h := block_height(block.kind)
			hit := rect_overlaps(
				proj.pos.x,
				proj.pos.y,
				PROJECTILE_WIDTH,
				PROJECTILE_HEIGHT,
				block.pos.x,
				block.pos.y,
				w,
				h,
			)
			if hit {
				destroyed := block
				ordered_remove(&state.blocks, bi)
				ordered_remove(&state.projectiles, pi)
				on_block_destroyed(state, destroyed)
				break
			}
		}
	}
}

// Collects pickups that overlap the player. First Double Shot grants the power;
// later collects are no-ops but still remove the pickup.
player_pickup_hits :: proc(state: ^Game_State) {
	#reverse for pickup, i in state.pickups {
		hit := circle_rect_overlaps(
			pickup.pos.x,
			pickup.pos.y,
			PICKUP_RADIUS,
			state.player.x,
			state.player.y,
			RECT_WIDTH,
			RECT_HEIGHT,
		)
		if hit {
			if .Double_Shot not_in state.power_ups {
				state.power_ups += {.Double_Shot}
			}
			ordered_remove(&state.pickups, i)
		}
	}
}

// Collision step in the Playing pipeline: shots vs Blocks, then player vs pickups.
resolve_collisions :: proc(state: ^Game_State) {
	projectile_block_hits(state)
	player_pickup_hits(state)
}
