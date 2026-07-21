package main

import rl "vendor:raylib"

draw_cloud :: proc(cloud: Cloud) {
	x := cloud.pos.x
	y := cloud.pos.y
	w := cloud.width
	h := cloud.height

	rl.DrawEllipse(x + (w / 3), y + (h / 2), f32(w / 3), f32(h / 2), rl.WHITE)
	rl.DrawEllipse(x + (w / 2), y + (h / 3), f32(w / 3), f32(h / 2), rl.WHITE)
	rl.DrawEllipse(x + (w * 2 / 3), y + (h / 2), f32(w / 3), f32(h / 2), rl.WHITE)
}

spawn_drawing :: proc(state: ^Game_State) {
	MOVT_INFO :: "WASD to move"
	PROJ_INFO :: "Hold SPACE to shoot"
	MAKER :: "foooz by padulkemid"
	score_label := rl.TextFormat("Score: %d", state.score)
	score_x := SCREEN_WIDTH - rl.MeasureText(score_label, UI_FONT_SMALL) - UI_PADDING
	maker_y: i32 = SCREEN_HEIGHT - (UI_FONT_SMALL * 2) - UI_PADDING
	version_y: i32 = SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING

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

	rl.DrawText(MOVT_INFO, UI_PADDING, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(PROJ_INFO, UI_PADDING, UI_PADDING + 16, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(score_label, score_x, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(MAKER, UI_PADDING, maker_y, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(VERSION_LABEL, UI_PADDING, version_y, UI_FONT_SMALL, rl.DARKGRAY)

	rl.EndDrawing()
}

game :: proc(state: ^Game_State) {
	register_input(state)
	update_world(state)
	spawn_drawing(state)
}
