package main

import rl "vendor:raylib"

// Builds a raylib `Rectangle` from our world `Rect` (adapter for Draw* APIs).
world_rect :: proc(r: Rect) -> rl.Rectangle {
	return rl.Rectangle{
		x      = r.pos.x,
		y      = r.pos.y,
		width  = r.width,
		height = r.height,
	}
}

// Fill + black outline for one AABB (player, Blocks, rect projectiles).
Stroked_Rect_Draw :: struct {
	rect:  Rect,
	fill:  rl.Color,
	line:  f32,
}

// Fill + black outline for one circle (Orbit orbs).
Stroked_Circle_Draw :: struct {
	pos:    Position,
	radius: f32,
	fill:   rl.Color,
	line:   f32,
}

// Draws a filled rect then a black stroke so it reads on skyblue.
draw_stroked_rect :: proc(s: Stroked_Rect_Draw) {
	r := world_rect(s.rect)

	rl.DrawRectangleRec(r, s.fill)
	rl.DrawRectangleLinesEx(r, s.line, rl.BLACK)
}

// Draws a filled circle then a black stroke so it reads on skyblue.
// Uses a thin ring (no DrawCircleLinesEx in this raylib bind) for controllable
// thickness while staying one pixel-ish visually.
draw_stroked_circle :: proc(s: Stroked_Circle_Draw) {
	center := rl.Vector2{s.pos.x, s.pos.y}
	inner := s.radius - s.line
	if inner < 0 {
		inner = 0
	}

	rl.DrawCircleV(center, s.radius, s.fill)
	rl.DrawRing(center, inner, s.radius, 0, 360, 32, rl.BLACK)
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
		draw_stroked_rect(Stroked_Rect_Draw{
			rect = Rect{
				pos    = block.pos,
				width  = block_width(block.kind),
				height = block_height(block.kind),
			},
			fill = block_color(block.kind),
			line = BLOCK_STROKE,
		})
	}

	draw_stroked_rect(Stroked_Rect_Draw{
		rect = Rect{pos = state.player, width = RECT_WIDTH, height = RECT_HEIGHT},
		fill = rl.RED,
		line = BLOCK_STROKE,
	})

	for p in state.projectiles {
		draw_stroked_rect(Stroked_Rect_Draw{
			rect = Rect{
				pos    = p.pos,
				width  = PROJECTILE_WIDTH,
				height = PROJECTILE_HEIGHT,
			},
			fill = rl.YELLOW,
			line = PROJECTILE_STROKE,
		})
	}

	for orb in state.orbit_orbs {
		draw_stroked_circle(Stroked_Circle_Draw{
			pos    = orb.pos,
			radius = ORBIT_ORB_RADIUS,
			fill   = rl.BEIGE,
			line   = PROJECTILE_STROKE,
		})
	}

	for pickup in state.pickups {
		rl.DrawCircleV(
			rl.Vector2{pickup.pos.x, pickup.pos.y},
			PICKUP_RADIUS,
			pickup_color(pickup.kind),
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
