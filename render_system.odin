package main

import rl "vendor:raylib"

// Builds a raylib `Rectangle` from a world `Position` plus size.
// Sizes stay integer constants in config, so they are widened to `f32` here
// rather than at every call site (small adapter, like a ViewModel mapper).
world_rect :: proc(pos: Position, width, height: f32) -> rl.Rectangle {
	return rl.Rectangle{x = pos.x, y = pos.y, width = width, height = height}
}

// Draws one cloud as three overlapping ellipses. Purely visual — no hitbox.
draw_cloud :: proc(cloud: Cloud) {
	x := cloud.pos.x
	y := cloud.pos.y
	w := f32(cloud.width)
	h := f32(cloud.height)

	rl.DrawEllipse(i32(x + (w / 3)), i32(y + (h / 2)), w / 3, h / 2, rl.WHITE)
	rl.DrawEllipse(i32(x + (w / 2)), i32(y + (h / 3)), w / 3, h / 2, rl.WHITE)
	rl.DrawEllipse(i32(x + (w * 2 / 3)), i32(y + (h / 2)), w / 3, h / 2, rl.WHITE)
}

// Draws every cloud in the shared sky. Used by both the Main Menu and gameplay
// so the same field stays visible across screens.
draw_clouds :: proc(state: ^Game_State) {
	for cloud in state.clouds {
		draw_cloud(cloud)
	}
}

// Paints gameplay layers (clouds → Blocks → player → projectiles → pickups →
// hits) without opening/closing a drawing pass. Pause calls this, then tints.
// Painter's algorithm: later draws sit above earlier ones.
draw_world_layers :: proc(state: ^Game_State) {
	draw_clouds(state)

	for block in state.blocks {
		rl.DrawRectangleRec(
			world_rect(block.pos, block_width(block.kind), block_height(block.kind)),
			block_color(block.kind),
		)
	}

	rl.DrawRectangleRec(world_rect(state.player, RECT_WIDTH, RECT_HEIGHT), rl.RED)

	for p in state.projectiles {
		rl.DrawRectangleRec(
			world_rect(p.pos, PROJECTILE_WIDTH, PROJECTILE_HEIGHT),
			rl.YELLOW,
		)
	}

	for pickup in state.pickups {
		rl.DrawCircleV(
			rl.Vector2{pickup.pos.x, pickup.pos.y},
			PICKUP_RADIUS,
			rl.VIOLET,
		)
	}

	for hit in state.hits {
		center := rl.Vector2{hit.pos.x, hit.pos.y}
		age := f32(HIT_EFFECT_TTL - hit.ttl)

		rl.DrawCircleLinesV(center, HIT_RING_INNER_RADIUS + age, rl.WHITE)
		rl.DrawCircleLinesV(center, HIT_RING_OUTER_RADIUS + age, rl.YELLOW)
	}
}

// Opens a Playing-frame draw pass, clears to sky blue, then draws world layers.
// HUD/`EndDrawing` happen in `draw_ui` so the pass stays open for overlays.
// (`BeginDrawing`/`EndDrawing` ≈ "start/end painting this frame's canvas".)
draw_world :: proc(state: ^Game_State) {
	rl.BeginDrawing()
	rl.ClearBackground(rl.SKYBLUE)
	draw_world_layers(state)
}
