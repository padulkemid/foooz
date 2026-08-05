package main

import rl "vendor:raylib"

// Builds a raylib rectangle from a world position and a size.
// Sizes stay integer constants, so they are widened here rather than at every
// call site.
world_rect :: proc(pos: Position, width, height: f32) -> rl.Rectangle {
	return rl.Rectangle{x = pos.x, y = pos.y, width = width, height = height}
}

// Draws a simple multi-ellipse cloud primitive at world position.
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

// Draws gameplay actors and effects over the shared sky. Does not open or close
// a drawing pass so pause can composite an overlay on top.
draw_world_layers :: proc(state: ^Game_State) {
	draw_clouds(state)

	for enemy in state.enemies {
		rl.DrawRectangleRec(world_rect(enemy.pos, ENEMY_WIDTH, ENEMY_HEIGHT), rl.GREEN)
	}

	rl.DrawRectangleRec(world_rect(state.player, RECT_WIDTH, RECT_HEIGHT), rl.RED)

	for p in state.projectiles {
		rl.DrawRectangleRec(
			world_rect(p.pos, PROJECTILE_WIDTH, PROJECTILE_HEIGHT),
			rl.YELLOW,
		)
	}

	for hit in state.hits {
		center := rl.Vector2{hit.pos.x, hit.pos.y}
		age := f32(HIT_EFFECT_TTL - hit.ttl)

		rl.DrawCircleLinesV(center, HIT_RING_INNER_RADIUS + age, rl.WHITE)
		rl.DrawCircleLinesV(center, HIT_RING_OUTER_RADIUS + age, rl.YELLOW)
	}
}

// Draws gameplay layers in order: background, clouds, actors, and hit effects.
draw_world :: proc(state: ^Game_State) {
	rl.BeginDrawing()
	rl.ClearBackground(rl.SKYBLUE)
	draw_world_layers(state)
}
