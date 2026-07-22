package main

import rl "vendor:raylib"

// Draws HUD text overlays and closes the frame drawing pass.
draw_ui :: proc(state: ^Game_State) {
	MOVT_INFO :: "WASD to move"
	PROJ_INFO :: "Hold SPACE to shoot"
	MAKER :: "foooz by padulkemid"
  SCORE :: "Score: %d"

	score_label := rl.TextFormat(SCORE, state.score)
	score_x := SCREEN_WIDTH - rl.MeasureText(score_label, UI_FONT_SMALL) - UI_PADDING
	maker_y: i32 = SCREEN_HEIGHT - (UI_FONT_SMALL * 2) - UI_PADDING
	version_y: i32 = SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING

	rl.DrawText(MOVT_INFO, UI_PADDING, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(PROJ_INFO, UI_PADDING, UI_PADDING + 16, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(score_label, score_x, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(MAKER, UI_PADDING, maker_y, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(VERSION_LABEL, UI_PADDING, version_y, UI_FONT_SMALL, rl.DARKGRAY)

	rl.EndDrawing()
}
