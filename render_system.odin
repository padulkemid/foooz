package main

import rl "vendor:raylib"

// Draws a simple multi-ellipse cloud primitive at world position.
draw_cloud :: proc(cloud: Cloud) {
	x := cloud.pos.x
	y := cloud.pos.y
	w := cloud.width
	h := cloud.height

	rl.DrawEllipse(x + (w / 3), y + (h / 2), f32(w / 3), f32(h / 2), rl.WHITE)
	rl.DrawEllipse(x + (w / 2), y + (h / 3), f32(w / 3), f32(h / 2), rl.WHITE)
	rl.DrawEllipse(x + (w * 2 / 3), y + (h / 2), f32(w / 3), f32(h / 2), rl.WHITE)
}

// Draws gameplay layers in order: background, clouds, actors, and hit effects.
draw_world :: proc(state: ^Game_State) {
	rl.BeginDrawing()
	rl.ClearBackground(rl.SKYBLUE)

	for cloud in state.clouds {
		draw_cloud(cloud)
	}

	for enemy in state.enemies {
		rl.DrawRectangle(enemy.pos.x, enemy.pos.y, ENEMY_WIDTH, ENEMY_HEIGHT, rl.GREEN)
	}

	rl.DrawRectangle(state.player.x, state.player.y, RECT_WIDTH, RECT_HEIGHT, rl.RED)

	for p in state.projectiles {
		rl.DrawRectangle(p.pos.x, p.pos.y, PROJECTILE_WIDTH, PROJECTILE_HEIGHT, rl.YELLOW)
	}

	for hit in state.hits {
		rl.DrawCircleLines(hit.pos.x, hit.pos.y, f32(4 + (12 - hit.ttl)), rl.WHITE)
		rl.DrawCircleLines(hit.pos.x, hit.pos.y, f32(6 + (12 - hit.ttl)), rl.YELLOW)
	}
}
