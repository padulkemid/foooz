package main

// Returns true when two axis-aligned rectangles overlap (AABB test).
// Equivalent to "do these two Rects intersect?" — no rotation, no physics
// engine, just the classic four-edge check used in most 2D arcade games.
rect_overlaps :: proc(a: Rect, b: Rect) -> bool {
	return a.pos.x < b.pos.x + b.width &&
		a.pos.x + a.width > b.pos.x &&
		a.pos.y < b.pos.y + b.height &&
		a.pos.y + a.height > b.pos.y
}

// True when a circle overlaps an AABB (closest-point distance test).
circle_rect_overlaps :: proc(circle: Circle, rect: Rect) -> bool {
	closest_x := circle.pos.x

	if closest_x < rect.pos.x {
		closest_x = rect.pos.x
	}

	if closest_x > rect.pos.x + rect.width {
		closest_x = rect.pos.x + rect.width
	}

	closest_y := circle.pos.y

	if closest_y < rect.pos.y {
		closest_y = rect.pos.y
	}

	if closest_y > rect.pos.y + rect.height {
		closest_y = rect.pos.y + rect.height
	}

	dx := circle.pos.x - closest_x
	dy := circle.pos.y - closest_y

	return dx * dx + dy * dy <= circle.radius * circle.radius
}

// Spawns a Pickup at the centre of a destroyed Violet or Beige Block. Kind
// matches the power that Block grants (Violet → Double Shot, Beige → Orbit Pulse).
spawn_pickup_at_block :: proc(state: ^Game_State, block: Block) {
	power: Power_Up = .Double_Shot

	if block.kind == .Beige {
		power = .Orbit_Pulse
	}

	append(&state.pickups, Pickup{
		kind = power,
		pos  = Position{
			x = block.pos.x + (block_width(block.kind) / 2),
			y = block.pos.y + (block_height(block.kind) / 2),
		},
	})
}

// Applies kill side-effects for one destroyed Block: score, green-kill count,
// Violet / Beige pickup drop, hit ring.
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

	case .Violet, .Beige:
		spawn_pickup_at_block(state, block)
	}
}

// Detects projectile/Block overlaps, removes both, and runs destroy side-effects.
// Nested `#reverse` keeps removals index-safe. `break` so one shot kills one Block.
projectile_block_hits :: proc(state: ^Game_State) {
	#reverse for proj, pi in state.projectiles {
		#reverse for block, bi in state.blocks {
			proj_rect := Rect{
				pos    = proj.pos,
				width  = PROJECTILE_WIDTH,
				height = PROJECTILE_HEIGHT,
			}
			block_rect := Rect{
				pos    = block.pos,
				width  = block_width(block.kind),
				height = block_height(block.kind),
			}

			if rect_overlaps(proj_rect, block_rect) {
				destroyed := block

				ordered_remove(&state.blocks, bi)
				ordered_remove(&state.projectiles, pi)
				on_block_destroyed(state, destroyed)

				break
			}
		}
	}
}

// Starts or refreshes a timed power: add it to the bit-set and reset its TTL.
grant_power :: proc(state: ^Game_State, power: Power_Up) {
	state.power_ups += {power}

	switch power {
	case .Double_Shot:
		state.double_shot_ttl = POWER_DOUBLE_SHOT_DURATION_FRAMES
	case .Orbit_Pulse:
		state.orbit_pulse_ttl = POWER_ORBIT_PULSE_DURATION_FRAMES
		state.orbit_fire_cd = 0
	}
}

// Collects pickups that overlap the player and grants / refreshes that pickup's
// power duration. The pickup is always removed.
player_pickup_hits :: proc(state: ^Game_State) {
	#reverse for pickup, i in state.pickups {
		circle := Circle{
			pos    = pickup.pos,
			radius = PICKUP_RADIUS,
		}
		player_rect := Rect{
			pos    = state.player,
			width  = RECT_WIDTH,
			height = RECT_HEIGHT,
		}

		if circle_rect_overlaps(circle, player_rect) {
			grant_power(state, pickup.kind)
			ordered_remove(&state.pickups, i)
		}
	}
}

// Detects orbit-orb / Block overlaps, removes both, and runs destroy side-effects.
// Same one-hit semantics as rect projectiles — no piercing.
orbit_orb_block_hits :: proc(state: ^Game_State) {
	#reverse for orb, oi in state.orbit_orbs {
		#reverse for block, bi in state.blocks {
			circle := Circle{
				pos    = orb.pos,
				radius = ORBIT_ORB_RADIUS,
			}
			block_rect := Rect{
				pos    = block.pos,
				width  = block_width(block.kind),
				height = block_height(block.kind),
			}

			if circle_rect_overlaps(circle, block_rect) {
				destroyed := block

				ordered_remove(&state.blocks, bi)
				ordered_remove(&state.orbit_orbs, oi)
				on_block_destroyed(state, destroyed)

				break
			}
		}
	}
}

// Collision step in the Playing pipeline: shots vs Blocks, orbs vs Blocks, then
// player vs pickups.
resolve_collisions :: proc(state: ^Game_State) {
	projectile_block_hits(state)
	orbit_orb_block_hits(state)
	player_pickup_hits(state)
}
