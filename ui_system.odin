package main

import rl "vendor:raylib"

// Draws the in-game HUD (controls, score, maker, version) into the open draw
// pass. Does not call `EndDrawing` — pause reuses this over a frozen world.
draw_hud :: proc(state: ^Game_State) {
	score_label := rl.TextFormat(SCORE, state.score)
	score_x := SCREEN_WIDTH - rl.MeasureText(score_label, UI_FONT_SMALL) - UI_PADDING
	maker_y: i32 = SCREEN_HEIGHT - (UI_FONT_SMALL * 2) - UI_PADDING
	version_y: i32 = SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING

	rl.DrawText(MOVT_INFO, UI_PADDING, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(PROJ_INFO, UI_PADDING, UI_PADDING + 16, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(score_label, score_x, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(MAKER, UI_PADDING, maker_y, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(VERSION_LABEL, UI_PADDING, version_y, UI_FONT_SMALL, rl.DARKGRAY)
}

// Draws the Playing HUD and closes the frame's drawing pass (`EndDrawing`).
// Pair with `draw_world`, which opened `BeginDrawing`.
draw_ui :: proc(state: ^Game_State) {
	draw_hud(state)
	rl.EndDrawing()
}
